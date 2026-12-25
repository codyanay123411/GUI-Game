--!strict
-- Every ruler's crest on the map. The server owns each trip; this only draws it, and clicks pass through.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local TravelConfig = require(ReplicatedStorage.Shared.Config.TravelConfig)
local TravelPath = require(ReplicatedStorage.Shared.Util.TravelPath)
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local Fog = require(script.Parent.MapFog)
local Look = require(script.Parent.ScreenLook)
local State = require(script.Parent.MapContextState)
local Crests = {}

local REFRESH_SECONDS = 0.5
local STEP = "CampaignMapCrests"
-- How big a sent army is, as far as anyone else may know.
local SIZE_MARKS, SIZE_NAMES = { "I", "II", "III", "IV" }, { "small", "medium", "large", "huge" }

-- A small gold crown worn by a badge: a band and three points, drawn from plain frames so it stays sharp at any size.
local CROWN_GOLD, CROWN_EDGE = Color3.fromRGB(255, 206, 84), Color3.fromRGB(58, 38, 10)
-- The crown's height for a badge of `size`, without the part that sits over the badge.
local function crownHeight(size: number): number return math.round(size * 0.42) end
local function crown(badge: TextLabel): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Crown"; holder.Active = false; holder.BackgroundTransparency = 1; holder.Visible = false
	holder.AnchorPoint = Vector2.new(0.5, 1); holder.Position = UDim2.fromScale(0.5, 0.14)
	-- The dark copy behind gives the gold an edge against any land.
	Look.Crown(holder, CROWN_GOLD, CROWN_EDGE)
	holder.Parent = badge
	return holder
end

local function sizeName(size: number): string
	local from, to = TravelConfig.ArmySizes[size - 1], TravelConfig.ArmySizes[size]
	return string.format("%s (%s)", SIZE_NAMES[size], if not from then "under " .. to elseif to then string.format("%d to %d", from, to - 1) else from .. " or more")
end

-- `riderHead` is the point above a ruler's 3D figure and whether it is moving, or nothing without one.
function Crests.Start(stage: Frame, gui: ScreenGui, project: (number, number) -> Vector2?, follow: (() -> ()) -> (), colorOf: (string) -> Color3, riderHead: (string) -> (Vector2?, boolean))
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

	local function viewFor(id: string, army: boolean): any
		if views[id] then return views[id] end
		local badge = Instance.new("TextLabel")
		badge.Name = "Crest_" .. id; badge.Active = false; badge.BorderSizePixel = 0; badge.ZIndex = 3
		-- The ruler's own color and the shape (round for a ruler, square for an army) are meaningful here, so the theme leaves them alone.
		badge:SetAttribute("SemanticColor", true)
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Font = Enum.Font.GothamBold; badge.TextColor3 = Color3.new(1, 1, 1)
		badge.TextStrokeColor3 = Color3.new(0, 0, 0); badge.TextStrokeTransparency = 0.35
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(if army then 0.15 else 0.5, 0); corner.Parent = badge
		local stroke = Instance.new("UIStroke"); stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = badge
		badge.Parent = layer
		-- The size of an army its ruler is leading, like a sent army's own badge, above the crest.
		local mark: TextLabel? = nil
		local worn = if army then nil else crown(badge)
		if not army then
			local made = Instance.new("TextLabel")
			made.Name = "ArmySize"; made.Active = false; made.BorderSizePixel = 0; made.Visible = false
			made:SetAttribute("SemanticColor", true)
			made.AnchorPoint = Vector2.new(0.5, 1); made.Position = UDim2.new(0.5, 0, 0, -2)
			made.Font = Enum.Font.GothamBold; made.TextColor3 = Color3.new(1, 1, 1)
			made.TextStrokeColor3 = Color3.new(0, 0, 0); made.TextStrokeTransparency = 0.35
			local edge = Instance.new("UICorner"); edge.CornerRadius = UDim.new(0.15, 0); edge.Parent = made
			local line = Instance.new("UIStroke"); line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; line.Color = Theme.Colors.textPrimary; line.Parent = made
			made.Parent = badge
			mark = made
		end
		views[id] = { badge = badge, stroke = stroke, name = "", mark = mark, crown = worn }
		return views[id]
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
		local crowds: { [string]: { any } } = {}
		local shown: { [string]: boolean } = {}
		traveling = false
		countdown.Visible = false
		for _, row in State.figures do
			local ruler = rulers[row.rulerId]
			-- Comes and goes with its figure.
			local share = Fog.FigureShare(row.id)
			if not ruler or share <= 0 then continue end
			if share < 1 then traveling = true end
			shown[row.id] = true
			local army = row.army == true
			local view = viewFor(row.id, army)
			local mine = tonumber(ruler.userId) == Players.LocalPlayer.UserId
			local size = math.round((if army then 17 elseif mine then 22 elseif ruler.isLord then 15 else 18) * density)
			view.size = size; view.mine = mine; view.name = if army then string.format("%s army: %s", if mine then "Your" else ruler.displayName .. "'s", sizeName(row.size))
				else ruler.displayName .. (if mine then " (you)" else "") .. (if row.leads then " leads an army: " .. sizeName(row.leads) else "")
			local badge = view.badge
			badge.Text = if army then SIZE_MARKS[row.size] else string.upper(string.sub(ruler.displayName, 1, (utf8.offset(ruler.displayName, 2) or 2) - 1))
			badge.TextSize = math.round(size * 0.6)
			badge.Size = UDim2.fromOffset(size, size)
			badge.BackgroundColor3 = colorOf(row.rulerId)
			badge.ZIndex = if mine then 4 else 3
			-- Kings and Emperors, so everyone who sees the ruler sees their rank.
			local crowned = view.crown ~= nil and (tonumber(ruler.titleRank) or 0) >= RankRules.King
			if view.crown then
				view.crown.Visible = crowned
				view.crown.Size = UDim2.fromOffset(math.round(size * 0.86), crownHeight(size) + math.round(size * 0.14))
				for _, piece in view.crown:GetChildren() do piece.ZIndex = badge.ZIndex end
			end
			if view.mark then
				view.mark.Visible = row.leads ~= nil
				if row.leads then
					local side = math.round(size * 0.8)
					view.mark.Text = SIZE_MARKS[row.leads]; view.mark.TextSize = math.round(side * 0.65)
					view.mark.Size = UDim2.fromOffset(side, side)
					-- Above the crown, when there is one.
					view.mark.Position = UDim2.new(0.5, 0, 0, if crowned then -crownHeight(size) - 2 else -2)
					view.mark.BackgroundColor3 = badge.BackgroundColor3; view.mark.ZIndex = badge.ZIndex
				end
			end
			badge.BackgroundTransparency = 1 - share; badge.TextTransparency = 1 - share
			badge.TextStrokeTransparency = 1 - 0.65 * share; view.stroke.Transparency = 1 - share
			if view.crown and share < 0.5 then view.crown.Visible = false end
			if view.mark and share < 0.5 then view.mark.Visible = false end
			view.stroke.Thickness = if mine then 2 else 1
			view.stroke.Color = if mine then Theme.Colors.accentGold else Theme.Colors.textPrimary
			local head, moving = riderHead(row.id)
			if head then
				head -= offset + Vector2.new(0, size / 2 + 2)
				if moving then traveling = true end
			end
			if row.trip then
				traveling = true
				local x, y = TravelPath.At(row.trip.points, now - row.trip.startedAt)
				local flat = if head then nil else project(x, y)
				local point = head or (if flat then flat - offset else nil)
				badge.Visible = point ~= nil
				if point then
					badge.Position = UDim2.fromOffset(point.X, point.Y)
					if mine and not army and row.trip.arrivesAt then
						countdown.Text = string.format(" %ds ", math.max(0, math.ceil(row.trip.arrivesAt - now)))
						countdown.Size = UDim2.fromOffset(0, countdown.TextSize + 2)
						-- Beside the crest when a rider is under it.
						countdown.AnchorPoint = if head then Vector2.new(0, 0.5) else Vector2.new(0.5, 0)
						countdown.Position = if head then UDim2.fromOffset(point.X + size / 2 + 4, point.Y) else UDim2.fromOffset(point.X, point.Y + size / 2 + 2)
						countdown.Visible = true
					end
				end
			elseif head then
				view.at = head
				crowds[row.provinceId] = crowds[row.provinceId] or {}
				table.insert(crowds[row.provinceId], view)
			else
				groups[row.provinceId] = groups[row.provinceId] or {}
				table.insert(groups[row.provinceId], if mine and not army then 1 else #groups[row.provinceId] + 1, view)
			end
		end
		for rulerId, view in views do
			if not shown[rulerId] then view.badge:Destroy(); views[rulerId] = nil end
		end
		-- Above their riders, moved apart where riders stand closer than crests are wide.
		for provinceId, crowd in crowds do
			table.sort(crowd, function(a, b) return a.at.X < b.at.X end)
			local gap, pushed = 3 * density, 0
			local places = {}
			for index, view in crowd do
				local x = view.at.X
				if index > 1 then x = math.max(x, places[index - 1] + (crowd[index - 1].size + view.size) / 2 + gap) end
				places[index] = x; pushed += x - view.at.X
			end
			-- The province's name stays readable: if a crest would cover it, the group lines up above it.
			local name = stage:FindFirstChild("ProvinceName_" .. provinceId) :: TextLabel?
			local row: number? = nil
			for index, view in crowd do
				places[index] -= pushed / #crowd
				if not name or not name.Visible then continue end
				local nameX, nameY = name.Position.X.Offset - offset.X, name.Position.Y.Offset - offset.Y
				local top, bottom = nameY - name.Size.Y.Offset / 2, nameY + name.Size.Y.Offset / 2
				local across = math.abs(places[index] - nameX) < (view.size + name.Size.X.Offset) / 2
				if across and view.at.Y + view.size / 2 > top and view.at.Y - view.size / 2 < bottom then row = top - 2 end
			end
			for index, view in crowd do
				view.badge.Visible = true
				view.badge.Position = UDim2.fromOffset(places[index], if row then row - view.size / 2 else view.at.Y)
			end
		end
		for provinceId, group in groups do
			local name = stage:FindFirstChild("ProvinceName_" .. provinceId) :: TextLabel?
			if not name then continue end
			local gap = 3 * density
			local width = -gap
			for _, view in group do width += view.size + gap end
			-- Just above the province's name.
			local center = name.Position.X.Offset - offset.X
			local left = center - width / 2
			local edge = name.Position.Y.Offset - offset.Y - nameHeight / 2 - 2
			for _, view in group do
				view.badge.Visible = true
				view.badge.Position = UDim2.fromOffset(left + view.size / 2, edge - view.size / 2)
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
	follow(mark)
	Theme.PresentationChanged.Event:Connect(mark)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then hover() end
	end)
	-- After the camera, riders, names and alerts, so crests never trail behind them.
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value + 1, function(dt)
		elapsed += dt
		if not dirty and not traveling and elapsed < REFRESH_SECONDS then return end
		dirty = false; elapsed = 0
		render()
		if hoverName.Visible then hover() end
	end)
end

return Crests
