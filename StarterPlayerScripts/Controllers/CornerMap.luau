--!strict
-- The small flat map in the corner of the big one: every realm's color, an outline of what the big map shows,
-- and a press moves the big map there. Draws what TerritoryMapController gives it and never changes anything else.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local MapSheet = require(script.Parent.MapSheet)
local Scope = require(script.Parent.MapScope)
local Places = require(script.Parent.ScreenPlaces)
local Corner = {}

local shown: Frame? = nil
-- Another box on the screen the map's marks and cards keep clear of: what waits for an answer. In screen pixels.
Corner.Also = nil :: Rect?

-- For anything else on the map: moves a box (in screen pixels) out of the way, if it would lie over the corner map.
function Corner.Avoid(at: Vector2, size: Vector2): Vector2
	local also = Corner.Also
	if also and at.X + size.X > also.Min.X - 6 and at.X < also.Max.X and at.Y < also.Max.Y + 6 and at.Y + size.Y > also.Min.Y then
		local left, under = also.Min.X - 6 - size.X, also.Max.Y + 6
		local camera = workspace.CurrentCamera
		-- Whichever is nearer; under it only when there is room.
		if camera and under + size.Y < camera.ViewportSize.Y - 70 and under - at.Y < at.X - left then at = Vector2.new(at.X, under) else at = Vector2.new(left, at.Y) end
	end
	local frame = shown
	if not frame or not frame.Visible then return at end
	local low, high = frame.AbsolutePosition - Vector2.one * 6, frame.AbsolutePosition + frame.AbsoluteSize + Vector2.one * 6
	if at.X >= high.X or at.Y >= high.Y or at.X + size.X <= low.X or at.Y + size.Y <= low.Y then return at end
	-- It sits top left, so things move right of it or under it.
	local across, along = Vector2.new(high.X, at.Y), Vector2.new(at.X, high.Y)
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
function Corner.Start(stage: Frame, window: ViewportFrame, gui: ScreenGui, map: any, go: (number, number) -> (), scope: Scope.Scope)
	local shape = MapSheet.Shape(map)
	local minX, minY, span = shape.left, shape.top, Vector2.new(shape.wide, shape.tall)

	local frame = Instance.new("Frame")
	frame.Name = "CornerMap"; frame.Active = true; frame.ZIndex = 8; frame.BorderSizePixel = 0
	frame.BackgroundColor3 = MapSheet.Sea; frame.Visible = false
	frame:SetAttribute("SemanticColor", true); frame:SetAttribute("BlocksMapInput", true)
	local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0, 6); round.Parent = frame
	local rim = Instance.new("UIStroke"); rim.Color = Theme.Colors.accentGold; rim.Thickness = 1.5; rim.Parent = frame
	local paint = MapSheet.Draw(frame, map, 9)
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
	scope.Add(function() frame:Destroy(); shown = nil end)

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
	api.Colorize = paint

	local function layout()
		-- Off since the "touch the thing" GUI. The one switch that brings it back: the attribute CornerMap on Workspace.
		frame.Visible = workspace:GetAttribute("CornerMap") == true and gui:GetAttribute("WaitingRoom") ~= true and gui:GetAttribute("InLobby") ~= true and gui:GetAttribute("InRoom") ~= true
		local place = Places.For(gui).SmallMap
		local at = Vector2.new(place.Min.X, Places.For(gui).News.Max.Y + Places.For(gui).gap) + gui.AbsolutePosition - window.AbsolutePosition
		frame.Position = window.Position + UDim2.fromOffset(at.X, at.Y)
		frame.Size = UDim2.fromOffset(place.Width, math.floor(place.Width * span.Y / span.X))
		draw()
	end
	scope.Connect(window:GetPropertyChangedSignal("AbsoluteSize"), layout)
	scope.Connect(window:GetPropertyChangedSignal("Position"), layout)
	for _, attribute in { "WaitingRoom", "InLobby", "InRoom" } do scope.Connect(gui:GetAttributeChangedSignal(attribute), layout) end
	scope.Connect(workspace:GetAttributeChangedSignal("CornerMap"), layout)
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(draw)
	scope.Connect(Device.Changed.Event, layout)
	scope.Connect(Theme.PresentationChanged.Event, layout)
	layout()

	local held: InputObject? = nil
	local function press(position: Vector3)
		local share = (Vector2.new(position.X, position.Y) - frame.AbsolutePosition) / frame.AbsoluteSize
		go(minX + math.clamp(share.X, 0, 1) * span.X, minY + math.clamp(share.Y, 0, 1) * span.Y)
	end
	frame.InputBegan:Connect(function(input)
		if held or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then return end
		if gui:GetAttribute("VictoryOverlayOpen") then return end
		held = input
		press(input.Position)
	end)
	scope.Connect(UserInputService.InputChanged, function(input)
		if not held then return end
		if input == held or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then press(input.Position) end
	end)
	scope.Connect(UserInputService.InputEnded, function(input) if input == held then held = nil end end)
	return api
end

return Corner
