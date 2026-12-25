--!strict
-- The small flat map in the corner of the big one: every realm's color, an outline of what the big map shows,
-- and a press moves the big map there. Draws what TerritoryMapController gives it and never changes anything else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local MapGeometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local MapTriangles = require(ReplicatedStorage.Shared.Util.MapTriangles)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Corner = {}

-- To move it, change only this. `side` is which corner of the map window it sits in (0 left or top, 1 right or bottom),
-- `gap` how far from that corner, `width` how wide. It gives way to the sent-army line by itself.
type Spot = { side: Vector2, gap: Vector2, width: number }
local SPOTS: { [string]: Spot } = {
	Computer = { side = Vector2.new(1, 1), gap = Vector2.new(8, 8), width = 240 },
	Phone = { side = Vector2.new(0, 0), gap = Vector2.new(4, 48), width = 150 },
}
-- Never more than this share of the map window.
local MOST = Vector2.new(0.32, 0.5)
local EDGE = 20
local SEA = Color3.fromRGB(22, 61, 78)
local VIEW_ANGLE, THICK = 5, 6

local shown: Frame? = nil

-- For anything else on the map: moves a box (in screen pixels) out of the way, if it would lie over the corner map.
function Corner.Avoid(at: Vector2, size: Vector2): Vector2
	local frame = shown
	if not frame or not frame.Visible then return at end
	local low, high = frame.AbsolutePosition - Vector2.one * 6, frame.AbsolutePosition + frame.AbsoluteSize + Vector2.one * 6
	if at.X >= high.X or at.Y >= high.Y or at.X + size.X <= low.X or at.Y + size.Y <= low.Y then return at end
	local side = SPOTS[if Device.IsPhone() then "Phone" else "Computer"].side
	local across = Vector2.new(if side.X > 0.5 then low.X - size.X else high.X, at.Y)
	local along = Vector2.new(at.X, if side.Y > 0.5 then low.Y - size.Y else high.Y)
	local window = (frame.Parent :: Frame):FindFirstChild("MapView") :: ViewportFrame
	local top, bottom = window.AbsolutePosition.Y, window.AbsolutePosition.Y + window.AbsoluteSize.Y
	if along.Y < top or along.Y + size.Y > bottom then return across end
	return if (along - at).Magnitude <= (across - at).Magnitude then along else across
end

-- What part of the polygon lies inside a box from (0, 0) to `size`.
local function clip(points: { Vector2 }, size: Vector2): { Vector2 }
	for _, axis in { "X", "Y" } do
		for _, far in { false, true } do
			local limit = if far then (size :: any)[axis] else 0
			local function depth(point: Vector2): number return if far then limit - (point :: any)[axis] else (point :: any)[axis] - limit end
			local kept = {}
			for index, point in points do
				local before = points[if index == 1 then #points else index - 1]
				local a, b = depth(before), depth(point)
				if (a < 0) ~= (b < 0) then table.insert(kept, before:Lerp(point, a / (a - b))) end
				if b >= 0 then table.insert(kept, point) end
			end
			points = kept
			if #points == 0 then return points end
		end
	end
	return points
end

-- `go` moves the big map to a map point.
function Corner.Start(stage: Frame, window: ViewportFrame, gui: ScreenGui, map: any, go: (number, number) -> ())
	local polygons = {}
	for _, province in map.territories do table.insert(polygons, province.polygon) end
	local minX, minY, maxX, maxY = MapGeometry.MapBounds(polygons)
	minX -= EDGE; minY -= EDGE; maxX += EDGE; maxY += EDGE
	local span = Vector2.new(maxX - minX, maxY - minY)

	local frame = Instance.new("Frame")
	frame.Name = "CornerMap"; frame.Active = true; frame.ZIndex = 8; frame.BorderSizePixel = 0
	frame.BackgroundColor3 = SEA; frame.Visible = false
	frame:SetAttribute("SemanticColor", true); frame:SetAttribute("BlocksMapInput", true)
	local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0, 6); round.Parent = frame
	local rim = Instance.new("UIStroke"); rim.Color = Theme.Colors.accentGold; rim.Thickness = 1.5; rim.Parent = frame
	local picture = Instance.new("ViewportFrame")
	picture.Name = "Land"; picture.Active = false; picture.ZIndex = 9; picture.Size = UDim2.fromScale(1, 1)
	picture.BackgroundTransparency = 1; picture:SetAttribute("SemanticColor", true)
	picture.Ambient = Color3.new(1, 1, 1); picture.LightColor = Color3.new(0, 0, 0)
	picture.Parent = frame
	local fills: { [string]: { WedgePart } } = {}
	local rims: { [string]: { WedgePart } } = {}
	local painted: { [string]: { Color3 } } = {}
	for _, province in map.territories do
		local x, y = MapGeometry.Centroid(province.polygon)
		local inner = {}
		for _, point in province.polygon do table.insert(inner, { x = point.x + (x - point.x) * 0.07, y = point.y + (y - point.y) * 0.07 }) end
		rims[province.id] = MapTriangles.DrawQuad(picture, province.polygon, RealmColors.Unclaimed, "Rim", THICK, 0)
		fills[province.id] = MapTriangles.DrawQuad(picture, inner, RealmColors.Unclaimed, "Fill", THICK, THICK)
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = VIEW_ANGLE
	local middle = Vector3.new((minX + maxX) / 2, 0, (minY + maxY) / 2)
	camera.CFrame = CFrame.lookAt(middle + Vector3.yAxis * (span.Y / 2 / math.tan(math.rad(VIEW_ANGLE / 2)) + THICK), middle, -Vector3.zAxis)
	camera.Parent = picture; picture.CurrentCamera = camera
	-- White over dark, so it reads on any realm's color.
	local lines = {}
	for index, look in { { Color3.new(0, 0, 0), 4 }, { Color3.new(1, 1, 1), 2 } } :: { { any } } do
		local line = Instance.new("Path2D")
		line.Name = "Outline"; line.Closed = true; line.ZIndex = 9 + index
		line.Color3 = look[1]; line.Thickness = look[2]
		line.Parent = frame
		table.insert(lines, line)
	end
	frame.Parent = stage
	shown = frame

	local api = {}
	local seen: { Vector2 } = {}
	local function draw()
		local size = frame.AbsoluteSize
		if not frame.Visible or size.X < 1 then return end
		local points = {}
		for _, corner in seen do table.insert(points, (corner - Vector2.new(minX, minY)) / span * size - Vector2.one * 2) end
		local places = {}
		for _, point in clip(points, size - Vector2.one * 4) do table.insert(places, Path2DControlPoint.new(UDim2.fromOffset(point.X + 2, point.Y + 2))) end
		for _, line in lines do line.Visible = #places > 2; line:SetControlPoints(places) end
	end
	-- `corners` are the map points at the corners of the big map's window.
	function api.Outline(corners: { Vector2 }) seen = corners; draw() end
	function api.Colorize(looks: { [string]: any })
		for id, look in looks do
			local last = painted[id]
			if last and last[1] == look.fill and last[2] == look.rim then continue end
			painted[id] = { look.fill, look.rim }
			for _, part in fills[id] do part.Color = look.fill end
			for _, part in rims[id] do part.Color = look.rim end
		end
	end

	local army: GuiObject? = nil
	local function layout()
		local phone = Device.IsPhone()
		local spot = SPOTS[if phone then "Phone" else "Computer"]
		local area = window.AbsoluteSize
		frame.Visible = gui:GetAttribute("WaitingRoom") ~= true and gui:GetAttribute("InLobby") ~= true and not (phone and gui:GetAttribute("MenuOpen") == true)
		local width = math.floor(math.min(spot.width * Theme.Presentation.UIScale, area.X * MOST.X, area.Y * MOST.Y * span.X / span.Y))
		local size = Vector2.new(width, math.floor(width * span.Y / span.X))
		local at = spot.side * (area - size) + spot.gap * (Vector2.one - spot.side * 2)
		if army and army.Visible then
			local low = army.AbsolutePosition - window.AbsolutePosition
			if low.X + army.AbsoluteSize.X > at.X - 8 and low.X < at.X + size.X and low.Y < at.Y + size.Y and low.Y + army.AbsoluteSize.Y > at.Y then
				at = Vector2.new(at.X, low.Y - size.Y - 8)
			end
		end
		frame.Position = window.Position + UDim2.fromOffset(at.X, at.Y)
		frame.Size = UDim2.fromOffset(size.X, size.Y)
		-- How much of the map window's left side is taken, for notices on a phone.
		gui:SetAttribute("CornerMapLeft", if frame.Visible and spot.side.X < 0.5 then at.X + size.X + 4 else 0)
		draw()
	end
	local function watch(item: Instance)
		if item.Name ~= "ArmyStatus" or not item:IsA("GuiObject") then return end
		army = item
		for _, property in { "Visible", "AbsoluteSize", "AbsolutePosition" } do item:GetPropertyChangedSignal(property):Connect(layout) end
	end
	stage.ChildAdded:Connect(watch)
	for _, item in stage:GetChildren() do watch(item) end
	window:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	window:GetPropertyChangedSignal("Position"):Connect(layout)
	for _, attribute in { "WaitingRoom", "InLobby", "MenuOpen" } do gui:GetAttributeChangedSignal(attribute):Connect(layout) end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(draw)
	Device.Changed.Event:Connect(layout)
	Theme.PresentationChanged.Event:Connect(layout)
	layout()

	local held: InputObject? = nil
	local function press(position: Vector3)
		local share = (Vector2.new(position.X, position.Y) - frame.AbsolutePosition) / frame.AbsoluteSize
		go(minX + math.clamp(share.X, 0, 1) * span.X, minY + math.clamp(share.Y, 0, 1) * span.Y)
	end
	frame.InputBegan:Connect(function(input)
		if held or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
		if gui:GetAttribute("RealmOverviewOpen") or gui:GetAttribute("VictoryOverlayOpen") then return end
		held = input
		press(input.Position)
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not held then return end
		if input == held or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then press(input.Position) end
	end)
	UserInputService.InputEnded:Connect(function(input) if input == held then held = nil end end)
	return api
end

return Corner
