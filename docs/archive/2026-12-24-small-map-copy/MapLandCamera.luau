--!strict
-- The campaign map's camera: move, turn and zoom over the land, aimed at the middle of the map window
-- even when a panel covers part of the screen. Presentation only.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Stage = require(script.Parent.MapStage)
local Camera = {}

local STEP = "CampaignMapCamera"
local FIELD_OF_VIEW = 40
local SLOPE = math.tan(math.rad(FIELD_OF_VIEW / 2))
local NEAREST = 150
local NEAR_TILT, FAR_TILT = math.rad(27), math.rad(80)
-- Above 1, the view stays low over the land for longer while zooming out.
local TILT_CURVE = 1.5
-- Everything turns around one level, so hills never make the view bob.
local LEVEL = Shape.Origin.Y + 4
local ZOOM_STEP = 0.075
local TURN_SPEED = 1.7
local FOLLOW_LEVEL = 0.3

type Place = { x: number, y: number, level: number, turn: number }

-- `rulerAt` is where this player's ruler is. `canUseKeys` is false while a screen covers the map.
function Camera.Start(land: Shape.Land, window: GuiObject, rulerAt: () -> (number?, number?), canUseKeys: () -> boolean, moved: () -> ())
	local midX, midY = (land.minX + land.maxX) / 2, (land.minY + land.maxY) / 2
	local goal: Place = { x = midX, y = midY, level = 1, turn = 0 }
	local now: Place = table.clone(goal)
	local following, active, dirty = false, false, true
	local held: Vector2? = nil
	local api = {}

	-- One action per intent, so gamepad and touch only need more bindings here.
	local keys = Instance.new("InputContext")
	keys.Name = "CampaignMapKeys"; keys.Priority = 2000; keys.Sink = true; keys.Enabled = false
	local function action(name: string, kind: Enum.InputActionType): (InputAction, InputBinding)
		local item, binding = Instance.new("InputAction"), Instance.new("InputBinding")
		item.Name = name; item.Type = kind; binding.Parent = item; item.Parent = keys
		return item, binding
	end
	local pan, panKeys = action("Move", Enum.InputActionType.Direction2D)
	panKeys.Up, panKeys.Down, panKeys.Left, panKeys.Right = Enum.KeyCode.W, Enum.KeyCode.S, Enum.KeyCode.A, Enum.KeyCode.D
	local turn, turnKeys = action("Turn", Enum.InputActionType.Direction1D)
	turnKeys.Up, turnKeys.Down = Enum.KeyCode.E, Enum.KeyCode.Q
	local follow, followKey = action("FollowRuler", Enum.InputActionType.Bool)
	followKey.KeyCode = Enum.KeyCode.V
	keys.Parent = ReplicatedStorage

	local function screen(): Vector2
		local camera = workspace.CurrentCamera
		return if camera then camera.ViewportSize else Vector2.one
	end
	-- A screen point as a direction in front of the camera.
	local function direction(point: Vector2): Vector3
		local size = screen()
		local full = point + GuiService:GetGuiInset()
		return Vector3.new((full.X / size.X * 2 - 1) * SLOPE * size.X / size.Y, (1 - full.Y / size.Y * 2) * SLOPE, -1)
	end
	local function middle(): Vector2 return window.AbsolutePosition + window.AbsoluteSize / 2 end
	local function farthest(): number
		local size, area = screen(), window.AbsoluteSize
		local studs = Shape.StudsPerUnit * 1.1 / (2 * SLOPE)
		return math.max(NEAREST * 2, (land.maxY - land.minY) * studs * size.Y / math.max(1, area.Y), (land.maxX - land.minX) * studs * size.Y / math.max(1, area.X))
	end
	local function distance(level: number): number return NEAREST * (farthest() / NEAREST) ^ level end
	local function facing(place: Place): CFrame
		return CFrame.fromEulerAnglesYXZ(-(NEAR_TILT + (FAR_TILT - NEAR_TILT) * place.level ^ TILT_CURVE), place.turn, 0)
	end
	local function eye(place: Place): CFrame
		local turned = facing(place)
		local target = Vector3.new(Shape.Origin.X + place.x * Shape.StudsPerUnit, LEVEL, Shape.Origin.Z + place.y * Shape.StudsPerUnit)
		return turned + (target - turned * (direction(middle()) * distance(place.level)))
	end
	-- The map point under the cursor, on the level the view turns around.
	local function under(place: Place, point: Vector2): (number?, number?)
		local from = eye(place)
		local ray = from:VectorToWorldSpace(direction(point))
		if ray.Y > -0.05 then return nil, nil end
		return Shape.ToMap(from.Position + ray * ((LEVEL - from.Y) / ray.Y))
	end
	local function clampGoal()
		goal.level = math.clamp(goal.level, 0, 1)
		-- The whole map stays centered; closer in, the view can reach every shore.
		local pull = goal.level ^ 3
		goal.x = math.clamp(goal.x, land.minX + (midX - land.minX) * pull, land.maxX + (midX - land.maxX) * pull)
		goal.y = math.clamp(goal.y, land.minY + (midY - land.minY) * pull, land.maxY + (midY - land.maxY) * pull)
	end

	local lastWindow = Rect.new()
	local function step(dt: number)
		local camera = workspace.CurrentCamera
		if not camera then return end
		keys.Enabled = canUseKeys() and UserInputService:GetFocusedTextBox() == nil
		if keys.Enabled then
			local along = pan:GetState() :: Vector2
			if along.Magnitude > 0.05 then
				following = false
				local reach = distance(now.level) / Shape.StudsPerUnit * 0.75 * dt
				local s, c = math.sin(now.turn), math.cos(now.turn)
				goal.x += (along.X * c - along.Y * s) * reach
				goal.y += (-along.X * s - along.Y * c) * reach
			end
			goal.turn -= (turn:GetState() :: number) * TURN_SPEED * dt
		end
		if following then
			local x, y = rulerAt()
			if x and y then goal.x, goal.y = x, y else following = false end
		end
		clampGoal()
		local share = if Theme.Presentation.AnimationsEnabled then 1 - math.exp(-dt * 11) else 1
		local changed = dirty
		for _, key in { "x", "y", "level", "turn" } do
			local gap = (goal :: any)[key] - (now :: any)[key]
			if gap == 0 then continue end
			changed = true
			local small = if key == "x" or key == "y" then 0.02 else 0.0005
			;(now :: any)[key] = if math.abs(gap) < small then (goal :: any)[key] else (now :: any)[key] + gap * share
		end
		local area = Rect.new(window.AbsolutePosition, window.AbsolutePosition + window.AbsoluteSize)
		if area ~= lastWindow then lastWindow = area; changed = true end
		dirty = false
		if camera.CameraType ~= Enum.CameraType.Scriptable then camera.CameraType = Enum.CameraType.Scriptable end
		camera.FieldOfView = FIELD_OF_VIEW
		camera.CFrame = Stage.At(eye(now))
		camera.Focus = Stage.At(CFrame.new(Shape.Origin.X + now.x * Shape.StudsPerUnit, LEVEL, Shape.Origin.Z + now.y * Shape.StudsPerUnit))
		if changed then moved() end
	end

	function api.Follow()
		following = true
		goal.level = math.min(goal.level, FOLLOW_LEVEL)
	end
	follow.Pressed:Connect(api.Follow)

	function api.Level(): number return now.level end
	function api.Eye(): CFrame return eye(now) end
	-- The map point the view turns around, and how far it is from the camera.
	function api.Middle(): (number, number, number) return now.x, now.y, distance(now.level) end
	-- How far away the farthest land on the screen is.
	function api.FarLand(): number
		local from, size = eye(now), screen()
		local most = 0
		for _, x in { -1, 0, 1 } do
			for _, y in { -1, 1 } do
				local ray = from:VectorToWorldSpace(Vector3.new(x * SLOPE * size.X / size.Y, y * SLOPE, -1))
				local hit = from.Position + ray * math.min(20000, if ray.Y < -0.001 then (LEVEL - from.Y) / ray.Y else 20000)
				local mapX, mapY = Shape.ToMap(hit)
				local land = Shape.Origin + Vector3.new(math.clamp(mapX, land.minX, land.maxX) * Shape.StudsPerUnit, LEVEL, math.clamp(mapY, land.minY, land.maxY) * Shape.StudsPerUnit)
				most = math.max(most, (land - from.Position).Magnitude)
			end
		end
		return most
	end
	-- Where a world point is on the screen, and whether it is in front of the camera.
	function api.Project(position: Vector3): (Vector2, boolean, number)
		local size = screen()
		local at = eye(now):PointToObjectSpace(position)
		local depth = -at.Z
		if depth < 1 then
			local away = Vector2.new(at.X, -at.Y)
			return middle() + (if away.Magnitude > 0.01 then away.Unit else Vector2.yAxis) * 10000, false, 1
		end
		local half = size.Y / 2 / SLOPE
		return Vector2.new(size.X / 2 + at.X / depth * half, size.Y / 2 - at.Y / depth * half) - GuiService:GetGuiInset(), true, half / depth
	end
	function api.BeginDrag(point: Vector2)
		following = false
		goal.x, goal.y = now.x, now.y
		local x, y = under(now, point)
		held = if x and y then Vector2.new(x, y) else nil
	end
	-- The land picked up at BeginDrag stays under the cursor.
	function api.DragTo(point: Vector2)
		if not held then return end
		local x, y = under(now, point)
		if not x or not y then return end
		goal.x += held.X - x; goal.y += held.Y - y
		clampGoal()
		now.x, now.y = goal.x, goal.y
		dirty = true
	end
	function api.Zoom(steps: number) goal.level = math.clamp(goal.level - steps * ZOOM_STEP, 0, 1) end
	function api.Turn(pixels: number) goal.turn -= pixels * 0.006 end
	-- Two fingers: `ratio` is how much farther apart they are, `twist` how far they turned clockwise.
	-- Takes effect at once, so a DragTo right after keeps the land under the fingers.
	function api.Pinch(ratio: number, twist: number)
		goal.level = math.clamp(now.level - math.log(ratio) / math.log(farthest() / NEAREST), 0, 1)
		goal.turn = now.turn + twist
		now.level, now.turn = goal.level, goal.turn
		dirty = true
	end
	function api.Focus(x: number, y: number)
		following = false
		goal.x, goal.y = x, y
		goal.level = math.min(goal.level, 0.45)
	end
	function api.Reset()
		following = false
		goal.x, goal.y, goal.level = midX, midY, 1
		-- North up, by the shorter way around.
		goal.turn = math.round(goal.turn / (2 * math.pi)) * 2 * math.pi
	end
	function api.SetActive(on: boolean)
		if active == on then return end
		active = on
		if on then
			dirty = true
			-- Last, so Roblox's own character camera never takes the view back.
			RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value, step)
		else
			RunService:UnbindFromRenderStep(STEP)
			keys.Enabled = false
			local camera = workspace.CurrentCamera
			if camera then camera.CameraType = Enum.CameraType.Custom; camera.FieldOfView = 70 end
		end
	end
	return api
end

return Camera
