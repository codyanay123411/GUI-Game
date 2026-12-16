--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Transitions = require(ReplicatedStorage.Shared.Util.ContextTransitions)
local Resolver = require(ReplicatedStorage.Shared.Util.ContextActionResolver)
local Map = require(script.Parent.TerritoryMapController)
local Radial = {}
local panel: CanvasGroup
local heading: TextLabel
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
	local buttonWidth, buttonHeight = 104 * scale, 30 * scale
	local headingHeight = math.ceil(heading.TextSize * 2.5)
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
	panel.Position = UDim2.fromOffset(math.clamp(x, low.X, math.max(low.X, high.X)),
		math.clamp(center.Y - height / 2, low.Y, math.max(low.Y, high.Y)))
	heading.Position = UDim2.fromOffset(pad, pad)
	heading.Size = UDim2.fromOffset(width - pad * 2, headingHeight)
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
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Radial.Layout)
	heading:GetPropertyChangedSignal("TextSize"):Connect(Radial.Layout)
	Map.CameraChanged.Event:Connect(Radial.Layout)
	Theme.PresentationChanged.Event:Connect(Radial.Layout)
	Radial.Activate = activate
end
function Radial.Hide()
	if panel then Transitions.Hide(panel) end
end
function Radial.Show(context: any, position: Vector2)
	anchor = position
	territoryId = context.territoryId
	actions = context.actions
	local relation = Resolver.ShortRelation(context.relation)
	heading.Text = context.definition.displayName .. "\n" .. relation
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
		Theme.applyPrimaryButton(button, true)
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 12); corner.Parent = button
		button.Parent = panel
		button.Activated:Connect(function() Radial.Activate(action.id) end)
		table.insert(buttons, button)
	end
	local wasOpen = Transitions.IsOpen(panel)
	panel.Visible = true
	panel:SetAttribute("ContextOpen", true)
	Radial.Layout()
	panel:SetAttribute("ContextOpen", wasOpen)
	Transitions.Show(panel)
end
return Radial
