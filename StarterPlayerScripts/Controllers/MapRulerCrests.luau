--!strict
-- Every ruler's crest on the map. The server owns each trip; this only draws it, and clicks pass through.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local TravelPath = require(ReplicatedStorage.Shared.Util.TravelPath)
local State = require(script.Parent.MapContextState)
local Crests = {}

local REFRESH_SECONDS = 0.5

function Crests.Start(stage: Frame, gui: ScreenGui, project: (number, number) -> Vector2?, changed: BindableEvent, colorOf: (string) -> Color3)
	if stage:FindFirstChild("RulerCrests") then return end
	local viewport = stage:WaitForChild("MapView") :: ViewportFrame
	local layer = Instance.new("Frame")
	layer.Name = "RulerCrests"; layer.Active = false; layer.BackgroundTransparency = 1
	layer.ClipsDescendants = true; layer.ZIndex = 3; layer.Parent = stage
	local function text(name: string): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name; label.Active = false; label.ZIndex = 4; label.Visible = false
		label.AutomaticSize = Enum.AutomaticSize.X; label.TextWrapped = false
		Theme.applyText(label, "Caption")
		label.TextColor3 = Theme.Colors.textPrimary
		label.Parent = layer
		return label
	end
	local countdown = text("Countdown")
	local hoverName = text("CrestHover")
	for _, label in { countdown, hoverName } do
		label.BackgroundColor3 = Theme.Colors.panel; label.BackgroundTransparency = 0.08
	end
	local views: { [string]: any } = {}
	local dirty, elapsed, traveling = true, 0, false

	local function viewFor(rulerId: string): any
		if views[rulerId] then return views[rulerId] end
		local badge = Instance.new("TextLabel")
		badge.Name = "Crest_" .. rulerId; badge.Active = false; badge.BorderSizePixel = 0; badge.ZIndex = 3
		-- The ruler's own color and a round shape are meaningful here, so the theme leaves them alone.
		badge:SetAttribute("SemanticColor", true)
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Font = Enum.Font.GothamBold; badge.TextColor3 = Color3.new(1, 1, 1)
		badge.TextStrokeColor3 = Color3.new(0, 0, 0); badge.TextStrokeTransparency = 0.35
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0.5, 0); corner.Parent = badge
		local stroke = Instance.new("UIStroke"); stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = badge
		badge.Parent = layer
		views[rulerId] = { badge = badge, stroke = stroke, name = "" }
		return views[rulerId]
	end

	local function render()
		local offset = viewport.AbsolutePosition - stage.AbsolutePosition
		layer.Position = UDim2.fromOffset(offset.X, offset.Y)
		layer.Size = UDim2.fromOffset(viewport.AbsoluteSize.X, viewport.AbsoluteSize.Y)
		local density = Theme.Presentation.UIScale
		local nameHeight = Theme.AppliedTextSize(12)
		local now = workspace:GetServerTimeNow()
		local rulers = {}
		for _, ruler in State.hierarchy.rulers or {} do rulers[ruler.rulerId] = ruler end
		local groups: { [string]: { any } } = {}
		local shown: { [string]: boolean } = {}
		traveling = false
		countdown.Visible = false
		for _, row in State.travel.rulers or {} do
			local ruler = rulers[row.rulerId]
			if not ruler then continue end
			shown[row.rulerId] = true
			local view = viewFor(row.rulerId)
			local mine = tonumber(ruler.userId) == Players.LocalPlayer.UserId
			local size = math.round((if mine then 22 elseif ruler.isLord then 15 else 18) * density)
			view.size = size; view.mine = mine; view.name = ruler.displayName .. (if mine then " (you)" else "")
			local badge = view.badge
			badge.Text = string.upper(string.sub(ruler.displayName, 1, (utf8.offset(ruler.displayName, 2) or 2) - 1))
			badge.TextSize = math.round(size * 0.6)
			badge.Size = UDim2.fromOffset(size, size)
			badge.BackgroundColor3 = colorOf(row.rulerId)
			badge.ZIndex = if mine then 4 else 3
			view.stroke.Thickness = if mine then 2 else 1
			view.stroke.Color = if mine then Theme.Colors.accentGold else Theme.Colors.textPrimary
			if row.trip then
				traveling = true
				local x, y = TravelPath.At(row.trip.points, now - row.trip.startedAt)
				local point = project(x, y)
				badge.Visible = point ~= nil
				if point then
					badge.Position = UDim2.fromOffset(point.X - offset.X, point.Y - offset.Y)
					if mine then
						countdown.Text = string.format(" %ds ", math.max(0, math.ceil(row.trip.arrivesAt - now)))
						countdown.Size = UDim2.fromOffset(0, countdown.TextSize + 2)
						countdown.AnchorPoint = Vector2.new(0.5, 0)
						countdown.Position = UDim2.fromOffset(point.X - offset.X, point.Y - offset.Y + size / 2 + 2)
						countdown.Visible = true
					end
				end
			else
				groups[row.provinceId] = groups[row.provinceId] or {}
				table.insert(groups[row.provinceId], if mine then 1 else #groups[row.provinceId] + 1, view)
			end
		end
		for rulerId, view in views do
			if not shown[rulerId] then view.badge:Destroy(); views[rulerId] = nil end
		end
		local attention = gui:FindFirstChild("MapAttentionLayer")
		for provinceId, group in groups do
			local name = stage:FindFirstChild("ProvinceName_" .. provinceId) :: TextLabel?
			if not name then continue end
			local gap = 3 * density
			local width = -gap
			for _, view in group do width += view.size + gap end
			-- Just above the province's name. An alert or attack cue already there keeps its place:
			-- one crest fits beside the cue, otherwise crests go below the name.
			local center = name.Position.X.Offset - offset.X
			local left = center - width / 2
			local alert = attention and attention:FindFirstChild("Attention_" .. provinceId)
			local cue = stage:FindFirstChild("Eligibility_" .. provinceId)
			local alerted = alert ~= nil and alert:IsA("GuiObject") and alert.Visible
			local cued = cue ~= nil and cue:IsA("GuiObject") and cue.Visible
			local below = alerted or (cued and #group > 1)
			if cued and not below then left = center + 8 * density end
			local edge = name.Position.Y.Offset - offset.Y + (if below then 1 else -1) * (nameHeight / 2 + 2)
			for _, view in group do
				view.badge.Visible = true
				view.badge.Position = UDim2.fromOffset(left + view.size / 2, edge + (if below then 1 else -1) * view.size / 2)
				left += view.size + gap
			end
		end
	end

	local function hover()
		hoverName.Visible = false
		if not gui.Enabled or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return end
		local cursor = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
		for _, object in Players.LocalPlayer.PlayerGui:GetGuiObjectsAtPosition(cursor.X, cursor.Y) do
			if object ~= stage and not object:IsDescendantOf(stage) and (object:IsA("GuiButton") or object.Active) then return end
		end
		for _, view in views do
			local badge = view.badge :: TextLabel
			local from = cursor - badge.AbsolutePosition
			if badge.Visible and from.X >= 0 and from.Y >= 0 and from.X <= badge.AbsoluteSize.X and from.Y <= badge.AbsoluteSize.Y then
				hoverName.Text = " " .. view.name .. " "
				hoverName.Size = UDim2.fromOffset(0, hoverName.TextSize + 6)
				hoverName.Position = UDim2.fromOffset(cursor.X - layer.AbsolutePosition.X + 12, cursor.Y - layer.AbsolutePosition.Y + 10)
				hoverName.Visible = true
				return
			end
		end
	end

	local function mark() dirty = true end
	State.Changed.Event:Connect(function(system, kind)
		if kind == "Reset" or (kind == "State" and (system == "travel" or system == "hierarchy" or system == "territory")) then mark() end
	end)
	changed.Event:Connect(mark)
	Theme.PresentationChanged.Event:Connect(mark)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then hover() end
	end)
	-- Names and alerts settle first; crests follow them at the end of the same frame.
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if not dirty and not traveling and elapsed < REFRESH_SECONDS then return end
		dirty = false; elapsed = 0
		render()
		if hoverName.Visible then hover() end
	end)
end

return Crests
