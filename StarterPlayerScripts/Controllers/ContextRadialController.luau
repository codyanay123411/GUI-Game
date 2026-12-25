--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Transitions = require(ReplicatedStorage.Shared.Util.ContextTransitions)
local Resolver = require(ReplicatedStorage.Shared.Util.ContextActionResolver)
local Map = require(script.Parent.TerritoryMapController)
local Device = require(script.Parent.DeviceController)
local CornerMap = require(script.Parent.CornerMap)
local Radial = {}
local panel: CanvasGroup
local heading: TextLabel
local detail: TextLabel
local buttons: { TextButton } = {}
local anchor = Vector2.zero
local territoryId: string? = nil
local shownActions = ""
local gui: ScreenGui
local actions = {}
function Radial.Layout()
	if not panel or not Transitions.IsOpen(panel) then return end
	local scale = Theme.Presentation.UIScale
	local pad, gap = 8, 6
	local buttonWidth, buttonHeight = 104 * scale, (if Device.IsPhone() or Device.UsesTouch() then 40 else 30) * scale
	local nameHeight = math.ceil(heading.TextSize * 1.25)
	local headingHeight = nameHeight + math.ceil(detail.TextSize * 1.3)
	local rows = math.ceil(#buttons / 2)
	local width = pad * 2 + buttonWidth * 2 + gap
	local height = pad * 2 + headingHeight + rows * (buttonHeight + gap)
	local area = gui.MapStage:FindFirstChildWhichIsA("ViewportFrame") or gui.MapStage
	local low = area.AbsolutePosition - gui.AbsolutePosition + Vector2.new(6, 6)
	local high = low + area.AbsoluteSize - Vector2.new(12 + width, 12 + height)
	local center = (if territoryId then Map.Project(territoryId) else nil) or anchor
	local clearance = 44
	local x = center.X + clearance
	if x > high.X then x = center.X - clearance - width end
	panel.Size = UDim2.fromOffset(width, height)
	local at = Vector2.new(math.clamp(x, low.X, math.max(low.X, high.X)), math.clamp(center.Y - height / 2, low.Y, math.max(low.Y, high.Y)))
	at = CornerMap.Avoid(gui.AbsolutePosition + at, Vector2.new(width, height)) - gui.AbsolutePosition
	panel.Position = UDim2.fromOffset(at.X, at.Y)
	heading.Position = UDim2.fromOffset(pad, pad)
	heading.Size = UDim2.fromOffset(width - pad * 2, nameHeight)
	detail.Position = UDim2.fromOffset(pad, pad + nameHeight)
	detail.Size = UDim2.fromOffset(width - pad * 2, headingHeight - nameHeight)
	for index, button in buttons do
		local row = math.floor((index - 1) / 2)
		local last = index == #buttons and index % 2 == 1
		button.Size = UDim2.fromOffset(if last then buttonWidth * 2 + gap else buttonWidth, buttonHeight)
		button.Position = UDim2.fromOffset(pad + (if index % 2 == 0 then buttonWidth + gap else 0),
			pad + headingHeight + gap + row * (buttonHeight + gap))
	end
end

function Radial.Start(screen: ScreenGui, activate: (string) -> ())
	gui = screen
	panel = gui:WaitForChild("ContextRadialPanel") :: CanvasGroup
	heading = panel:WaitForChild("Heading") :: TextLabel
	-- The card is small and solid, so a click on it never selects land underneath.
	panel:SetAttribute("MapInputThroughBackground", false)
	heading.Active = false
	local corner = panel:FindFirstChildWhichIsA("UICorner")
	if corner then corner.CornerRadius = UDim.new(0, 10) end
	local backing = Instance.new("Frame")
	backing.Name = "Backing"; backing.Active = false; backing.BorderSizePixel = 0
	backing.BackgroundColor3 = Theme.Colors.panel; backing.BackgroundTransparency = 0
	backing.Size = UDim2.fromScale(1, 1); backing.ZIndex = 80
	local backingCorner = Instance.new("UICorner"); backingCorner.CornerRadius = UDim.new(0, 10); backingCorner.Parent = backing
	backing.Parent = panel
	heading.ZIndex = 81
	heading.Font = Enum.Font.GothamBold
	heading.TextWrapped = false; heading.TextTruncate = Enum.TextTruncate.AtEnd
	detail = Instance.new("TextLabel")
	detail.Name = "Detail"; detail.Active = false; detail.BackgroundTransparency = 1; detail.ZIndex = 81
	Theme.applyText(detail, "Caption")
	detail.TextColor3 = Theme.Colors.textSecondary
	detail.TextXAlignment = Enum.TextXAlignment.Center
	detail.TextWrapped = false; detail.TextTruncate = Enum.TextTruncate.AtEnd
	detail.Parent = panel
	detail:GetPropertyChangedSignal("TextSize"):Connect(Radial.Layout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Radial.Layout)
	heading:GetPropertyChangedSignal("TextSize"):Connect(Radial.Layout)
	Map.Follow(Radial.Layout)
	Device.Changed.Event:Connect(Radial.Layout)
	Theme.PresentationChanged.Event:Connect(Radial.Layout)
	Radial.Activate = activate
end
function Radial.Hide()
	if panel then Transitions.Hide(panel) end
end
function Radial.Show(context: any, position: Vector2)
	anchor = position
	territoryId = context.territoryId
	-- The main action comes first and Info last. Gold works from where you are; dark doesn't, and opens to say why.
	local main = Resolver.MainAction(context.actions)
	local function place(action: any): number return if action.id == main then 0 elseif action.id == "Info" then 2 else 1 end
	local order = {}
	for index, action in context.actions do order[action] = place(action) * 100 + index end
	actions = table.clone(context.actions)
	table.sort(actions, function(a, b) return order[a] < order[b] end)
	heading.Text = context.definition.displayName
	detail.Text = Resolver.HolderText(context)
	-- State arrives every few seconds. Keep unchanged buttons so a click is never lost mid-press.
	local signature = context.territoryId
	for _, action in actions do signature ..= "|" .. action.id .. "=" .. action.label end
	local rebuild = signature ~= shownActions
	shownActions = signature
	if rebuild then
		for _, button in buttons do button:Destroy() end
		buttons = {}
	end
	for _, action in if rebuild then actions else {} do
		local button = Instance.new("TextButton")
		button.Name = action.id
		button.Text = action.label
		button.TextWrapped = true
		button.Font = Enum.Font.Gotham
		button.TextSize = 13
		button.BorderSizePixel = 0
		button.ZIndex = 82; button.TextTruncate = Enum.TextTruncate.AtEnd
		button.Active = true
		button:SetAttribute("BlocksMapInput", true)
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 12); corner.Parent = button
		button.Parent = panel
		button.Activated:Connect(function() Radial.Activate(action.id) end)
		table.insert(buttons, button)
	end
	-- Recolored in place, so arriving somewhere never swallows a click.
	for index, action in actions do
		local button = buttons[index]
		if button:GetAttribute("Ready") == action.ready then continue end
		button:SetAttribute("Ready", action.ready)
		if action.id == "Betrayal" then Theme.applyDangerButton(button) else Theme.applyPrimaryButton(button, action.ready) end
		-- Dark buttons still open, and the theme would repaint any pressable Primary button gold.
		if not action.ready then button:SetAttribute("ThemeRole", "Unavailable") end
	end
	local wasOpen = Transitions.IsOpen(panel)
	panel.Visible = true
	panel:SetAttribute("ContextOpen", true)
	Radial.Layout()
	panel:SetAttribute("ContextOpen", wasOpen)
	Transitions.Show(panel)
end
return Radial
