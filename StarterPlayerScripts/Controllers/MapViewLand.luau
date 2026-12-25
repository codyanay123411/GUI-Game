--!strict
-- The map as 3D land. Same functions as MapViewFlat, so the rest of the map never asks which one is showing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local Geometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local TravelPath = require(ReplicatedStorage.Shared.Util.TravelPath)
local Distance = require(script.Parent.MapDrawDistance)
local FogGround = require(script.Parent.MapFogGround)
local Land = require(script.Parent.MapLand)
local LandCamera = require(script.Parent.MapLandCamera)
local Marks = require(script.Parent.MapLandMarks)
local Riders = require(script.Parent.MapRiders)
local Settlements = require(script.Parent.MapSettlements)
local Sky = require(script.Parent.MapSky)
local SmallLand = require(script.Parent.MapSmallLand)
local Stage = require(script.Parent.MapStage)
local Device = require(script.Parent.DeviceController)
local State = require(script.Parent.MapContextState)
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Scope = require(script.Parent.MapScope)
local View = {}

-- Work per frame while the land is built.
local FRAME_BUDGET = 0.01
-- How often to check that the device still draws as far as it did, and only from this high up.
local CHECK_SECONDS, CHECK_LEVEL = 6, 0.4
local STEP = "CampaignMapStage"

-- How far this device draws, measured once and kept when the map changes.
local reach: number? = nil
local measured = false
-- Lowered when the device turns out to draw less during play.
local farthest: number? = nil

-- Yields until the land stands.
function View.Start(viewport: ViewportFrame, map: any, gui: ScreenGui, colors: (string) -> (Color3, Color3), moved: () -> (), rulerColor: (string) -> Color3, scope: Scope.Scope)
	local kit = ReplicatedStorage:WaitForChild("MapScenery", 30) :: Folder?
	assert(kit, "MapScenery is missing from ReplicatedStorage")
	local last = os.clock()
	local function pause()
		if os.clock() - last < FRAME_BUDGET then return end
		task.wait()
		last = os.clock()
	end
	-- Measured while the loading screen still covers everything.
	local asked = measured or not Stage.Allowed()
	if not asked then
		task.spawn(function() reach = Distance.Measure(); measured = true; asked = true end)
	end
	local land, folder = Land.Build(map, kit, pause)
	scope.Add(function() folder:Destroy() end)
	Stage.Fit(land.maxX - land.minX, land.maxY - land.minY)
	scope.Add(Stage.Clear)
	while not asked do task.wait() end
	-- A phone or tablet that can't tell gets the small copy, which always works.
	local far: number = farthest or reach or (if Device.IsPhone() or Device.UsesTouch() then Distance.Shortest else math.huge)
	farthest = far
	local fog = FogGround.Start(map, land)
	local terrain = Land.Start(map, land, fog)
	local smallMeadows: { Color3 }, smallBares: { Color3 } = {}, {}
	local indexOf, meadow, centers = {}, {}, {}
	for index, province in map.territories do
		indexOf[province.id] = index
		meadow[province.id] = Land.Meadow[province.terrain]
		smallMeadows[index] = meadow[province.id]
		smallBares[index] = Land.Bare[province.terrain]
		local x, y = Geometry.Centroid(province.polygon)
		centers[province.id] = { x = x, y = y }
	end
	local shownColors: { [string]: any } = {}
	local battles: { [string]: { color: Color3, share: number } } = {}
	local painted: { [string]: Color3 } = {}
	-- Paints the small copy, once there is one. Whichever map isn't showing falls behind, and catches up on a switch.
	local paintSmall: ((number, Color3) -> ())? = nil
	local shadeSmall: ((number) -> ())? = nil
	local function buildSmall()
		paintSmall, shadeSmall = SmallLand.Build(land, smallMeadows, smallBares, fog, folder:WaitForChild("Scenery") :: Folder, folder, pause)
	end
	-- A weak device needs it at every zoom, so it is ready before the loading screen goes.
	local building = Stage.Allowed() and far <= Distance.Shortest
	if building then buildSmall() end
	local tint = -1
	local function ground(id: string)
		local look = shownColors[id]
		local natural = meadow[id]
		local color = natural
		if look then color = natural:Lerp(look.fill, if look.held then tint else tint * 0.5) end
		local battle = battles[id]
		if battle then color = color:Lerp(natural:Lerp(battle.color, math.max(tint, 0.45)), battle.share) end
		if look and look.lit ~= nil then color = if look.lit then color:Lerp(Color3.fromRGB(255, 226, 140), 0.45) else color:Lerp(Color3.new(0, 0, 0), 0.5) end
		if painted[id] == color then return end
		painted[id] = color
		if Stage.IsSmall and paintSmall then paintSmall(indexOf[id], color) else Land.Paint(indexOf[id], color) end
	end
	local marks = Marks.Start(map, land, folder, gui, colors, function(id, color, share)
		battles[id] = if color then { color = color, share = share } else nil
		ground(id)
	end, fog, scope)

	local riders: any
	local function rulerAt(): (number?, number?)
		for _, ruler in State.hierarchy.rulers or {} do
			if tonumber(ruler.userId) ~= Players.LocalPlayer.UserId then continue end
			for _, row in State.travel.rulers or {} do
				if row.rulerId ~= ruler.rulerId then continue end
				if riders then
					local x, y = riders.PlaceOf(row.rulerId)
					if x then return x, y end
				end
				if row.trip then
					local x, y = TravelPath.At(row.trip.points, workspace:GetServerTimeNow() - row.trip.startedAt)
					return x, y
				end
				local center = centers[row.provinceId]
				if center then return center.x, center.y end
			end
		end
		return nil, nil
	end
	local settlements = Settlements.Start(map, land, folder, terrain.SetYard, scope)
	local active = false
	local camera: any
	camera = LandCamera.Start(land, viewport, rulerAt, function()
		return active and gui.Enabled and not gui:GetAttribute("VictoryOverlayOpen")
	end, function()
		local level = camera.Level()
		Sky.SetHeight(level)
		settlements.SetLevel(level)
		-- Close in the land looks natural; from high up it wears its realm's color.
		-- The small copy is many plates, so it changes in fewer steps.
		local steps = if Stage.IsSmall then 10 else 50
		local wanted = math.round((0.06 + 0.66 * math.clamp((level - 0.35) / 0.45, 0, 1)) * steps) / steps
		if wanted ~= tint then
			tint = wanted
			for id in indexOf do ground(id) end
		end
		moved()
	end, scope)
	riders = Riders.Start(map, land, folder, rulerColor, camera.Level, function(position)
		local point, inFront = camera.Project(position)
		local from = point - viewport.AbsolutePosition
		return inFront and from.X > -120 and from.Y > -120 and from.X < viewport.AbsoluteSize.X + 120 and from.Y < viewport.AbsoluteSize.Y + 220
	end)

	-- Which of the two is drawn: the real map wherever this device can show all of it, or else the small copy.
	local checking, checked = false, os.clock()
	local function decide()
		fog.Step()
		local need = camera.FarLand()
		local small = Stage.Allowed() and need > (if Stage.IsSmall then far * 0.8 else far)
		if small ~= Stage.IsSmall and (not small or paintSmall) then
			Stage.Switch(small)
			terrain.SetOff(small)
			table.clear(painted)
			for id in indexOf do ground(id) end
		elseif small and not building then
			building = true
			task.spawn(buildSmall)
		end
		if not Stage.Allowed() or Stage.IsSmall or checking or os.clock() - checked < CHECK_SECONDS or camera.Level() < CHECK_LEVEL then return end
		checking = true
		task.spawn(function()
			local _, _, middle = camera.Middle()
			local away = middle * 0.8
			-- Twice in a row, so one odd moment never changes the picture.
			if away < far and Distance.StillDraws(away) == false and Distance.StillDraws(away) == false then
				far = math.max(Distance.Shortest, away * 0.6)
				farthest = far
			end
			checking = false; checked = os.clock()
		end)
	end

	local view = { IsLand = true }
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Include
	rays.IgnoreWater = true
	local onLand, onBuildings = { workspace.Terrain, folder:WaitForChild("Scenery") } :: { Instance }, { settlements.Layer } :: { Instance }

	-- Screen points are measured from the map window's corner, like every other map view.
	function view.ToScreen(x: number, y: number): (Vector2, boolean)
		local point, inFront = camera.Project(Shape.ToWorld(land, x, y))
		return point - viewport.AbsolutePosition, inFront
	end
	-- Just above a ruler's rider or ship, and whether it is moving. Nothing while only crests show.
	function view.RiderHead(rulerId: string): (Vector2?, boolean)
		local head, moving = riders.HeadOf(rulerId)
		if not head then return nil, false end
		local point, inFront = camera.Project(head)
		return if inFront then point - viewport.AbsolutePosition else Vector2.new(-1000, -1000), moving
	end
	function view.Scale(x: number, y: number): number
		local _, inFront, scale = camera.Project(Shape.ToWorld(land, x, y))
		return if inFront then scale * Shape.StudsPerUnit else 0
	end
	-- The province's land is always hit in its real place. Only the buildings move with the small copy.
	local function cast(point: Vector2): (RaycastResult?, Vector3?)
		local now = workspace.CurrentCamera
		if not now then return nil, nil end
		local at = point + viewport.AbsolutePosition
		local ray = now:ScreenPointToRay(at.X, at.Y)
		rays.FilterDescendantsInstances = onBuildings
		local building = workspace:Raycast(ray.Origin, ray.Direction * 12000, rays)
		rays.FilterDescendantsInstances = onLand
		local from = Stage.Real(ray.Origin)
		local ground = workspace:Raycast(from, ray.Direction * 12000, rays)
		if building then
			local real = Stage.Real(building.Position)
			if not ground or (real - from).Magnitude < ground.Distance then return building, real end
		end
		return ground, if ground then ground.Position else nil
	end
	-- The building under a screen point: its province and kind.
	local function buildingOf(hit: RaycastResult): (string?, string?)
		local owner = hit.Instance.Parent
		if not owner or owner.Parent ~= settlements.Layer then return nil, nil end
		return owner:GetAttribute("Territory") :: string?, owner:GetAttribute("Kind") :: string?
	end
	function view.BuildingAt(point: Vector2): (string?, string?)
		local hit = cast(point)
		if not hit then return nil, nil end
		return buildingOf(hit)
	end
	-- Whether buildings stand as models now, instead of icons.
	view.BuildingsStand = settlements.Stand
	function view.Pick(point: Vector2): string?
		local hit, at = cast(point)
		if not hit or not at then return nil end
		return buildingOf(hit) or Shape.ProvinceAt(land, Shape.ToMap(at))
	end
	local shaded = false
	function view.Colorize(looks: { [string]: any }, selectedId: string?, selectColor: Color3, region: any, regionColor: Color3)
		shownColors = looks
		-- While you drag your ruler: where they can go stands out of the fog, and everything else goes dark.
		local lit, dragging = {}, false
		for id, look in looks do
			if look.lit ~= nil then dragging = true end
			if look.lit then lit[indexOf[id]] = true end
		end
		fog.SetLit(lit)
		if dragging ~= shaded then
			shaded = dragging
			terrain.PaintBare(if dragging then 0.5 else 0)
			if shadeSmall then shadeSmall(if dragging then 0.5 else 0) end
		end
		for id in looks do ground(id) end
		marks.SetBorders(looks)
		local banners: { [string]: Color3 } = {}
		for id, look in looks do if look.held then banners[id] = rulerColor(look.holder) end end
		settlements.SetHolders(banners)
		marks.Select(selectedId, selectColor)
		marks.SelectRegion(region, regionColor)
	end
	view.BeginDrag = camera.BeginDrag
	view.DragTo = camera.DragTo
	view.Zoom = camera.Zoom
	view.Turn = camera.Turn
	view.Pinch = camera.Pinch
	view.Follow = camera.Follow
	view.Focus = camera.Focus
	view.Reset = camera.Reset
	view.Refresh = moved
	-- The map points at the corners of the map window, for the corner map's outline.
	view.Corners = camera.Corners
	-- How far out the camera is (0 nearest, 1 the whole map) and the map point at the middle of the screen.
	function view.Look(): (number, number, number)
		local x, y = camera.Middle()
		return camera.Level(), x, y
	end

	-- Every match opens on your ruler, like riding out. The waiting room and Recenter show everything.
	local opening = 0
	local function open()
		opening += 1
		local current = opening
		if gui:GetAttribute("WaitingRoom") == true then camera.Reset(); return end
		for _ = 1, 60 do
			-- First a moment for the new match's positions to arrive.
			task.wait(0.5)
			if current ~= opening then return end
			local x, y = rulerAt()
			if x and y then camera.Focus(x, y); return end
		end
	end
	scope.Connect(gui:GetAttributeChangedSignal("WaitingRoom"), open)
	local function again() task.spawn(open) end
	MatchIntent.OnChanged(again)
	scope.Add(function() MatchIntent.Forget(again); opening += 1 end)

	local standing: BasePart? = nil
	local function hold(character: Model?)
		-- The map's keys must not walk the unseen character around.
		local root = character and character:WaitForChild("HumanoidRootPart", 10)
		if root and root:IsA("BasePart") and active then root.Anchored = true; standing = root end
	end
	scope.Connect(Players.LocalPlayer.CharacterAdded, function(character) if active then hold(character) end end)
	function view.Show(on: boolean)
		if active == on then return end
		active = on
		folder.Parent = if on then workspace else nil
		if on then Sky.Show(folder) else Sky.Hide() end
		marks.SetActive(on)
		riders.SetActive(on)
		settlements.SetActive(on)
		camera.SetActive(on)
		if on then
			-- Before the riders and the camera, so a switch is whole within one frame.
			RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value - 2, decide)
		else
			RunService:UnbindFromRenderStep(STEP)
		end
		if on then
			if opening == 0 then task.spawn(open) end
			task.spawn(hold, Players.LocalPlayer.Character)
		elseif standing then
			standing.Anchored = false; standing = nil
		end
	end
	return view
end

return View
