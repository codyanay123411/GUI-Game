--!strict
-- What is drawn on the campaign map's land: borders, the selected province, its region, ships and battles.
-- Cosmetic. Only actor-scoped Military results drive battles; public travel contains no force count.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Geometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local MapRegions = require(ReplicatedStorage.Shared.Util.MapRegions)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local State = require(script.Parent.MapContextState)
local Marks = {}

local PIECE = 7
type Point = { x: number, y: number }
type Strip = { from: Vector3, to: Vector3, shore: boolean }

-- `showBattle(provinceId, color, share)` colors land a battle is taking; no color ends it.
function Marks.Start(map: any, land: Shape.Land, folder: Folder, gui: ScreenGui, colors: (string) -> (Color3, Color3), showBattle: (string, Color3?, number) -> ())
	local layer = Instance.new("Folder")
	layer.Name = "Marks"; layer.Parent = folder
	local byId = {}
	for _, province in map.territories do byId[province.id] = province end

	local function block(name: string, color: Color3, glow: boolean, parent: Instance): Part
		local part = Instance.new("Part")
		part.Name = name; part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
		part.CastShadow = false; part.Color = color
		part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Parent = parent
		return part
	end
	-- An authored edge as short pieces that follow the drawn land. `inset` moves them off the line.
	local function strips(a: Point, b: Point, insetX: number, insetY: number): { Strip }
		local out = {}
		local length = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
		local pieces = math.max(1, math.ceil(length / PIECE))
		local function at(index: number): (Vector3, boolean)
			local t = index / pieces
			local x, y = Shape.OnLand(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
			x += insetX; y += insetY
			local cell = Shape.CellAt(land, x, y)
			return Shape.ToWorld(land, x, y), cell ~= nil and land.coast[cell] < 6
		end
		local from, shoreA = at(0)
		for index = 1, pieces do
			local to, shoreB = at(index)
			table.insert(out, { from = from, to = to, shore = shoreA and shoreB })
			from, shoreA = to, shoreB
		end
		return out
	end
	local function lay(part: Part, strip: Strip, width: number, lift: number, tall: number)
		local along = strip.to - strip.from
		part.Size = Vector3.new(width, tall, along.Magnitude + width * 0.6)
		part.CFrame = CFrame.lookAt((strip.from + strip.to) / 2 + Vector3.new(0, lift, 0), strip.to + Vector3.new(0, lift, 0))
	end
	local function around(polygon: { Point }, inset: number): { Strip }
		local out = {}
		local sign = if Geometry.Area2(polygon) > 0 then 1 else -1
		for index, a in polygon do
			local b = polygon[index % #polygon + 1]
			local length = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2)
			if length < 1e-3 then continue end
			for _, strip in strips(a, b, -(b.y - a.y) * sign / length * inset, (b.x - a.x) * sign / length * inset) do table.insert(out, strip) end
		end
		return out
	end

	-- Thin borders: each side of a line has its realm's color. Shores need none.
	local borders: { [string]: { { part: Part, across: string? } } } = {}
	local borderFolder = Instance.new("Folder")
	borderFolder.Name = "Borders"; borderFolder.Parent = layer
	for _, province in map.territories do
		borders[province.id] = {}
		for _, strip in around(province.polygon, 1.1) do
			if strip.shore then continue end
			local part = block("Border", Color3.new(1, 1, 1), false, borderFolder)
			lay(part, strip, 2.4, 0.5, 1.2)
			local across: string? = nil
			for _, side in { -4, 4 } do
				local id = Shape.ProvinceAt(land, Shape.ToMap((part.CFrame * CFrame.new(side * Shape.StudsPerUnit, 0, 0)).Position))
				if id and id ~= province.id then across = id end
			end
			table.insert(borders[province.id], { part = part, across = across })
		end
	end

	local api = {}
	-- Strong between realms, lighter between a liege and vassal, faint inside one ruler's land.
	function api.SetBorders(looks: { [string]: any })
		for id, list in borders do
			local look = looks[id]
			for _, item in list do
				local other = if item.across then looks[item.across] else nil
				local clear = 0
				if not look.held then clear = if other and other.held then 1 else 0.7
				elseif other and other.holder == look.holder then clear = 0.7
				elseif other and other.realm == look.realm then clear = 0.35 end
				item.part.Color = if other and other.realm == look.realm then look.rim else look.fill
				item.part.Transparency = clear
			end
		end
	end

	local outlines: { [string]: Folder } = {}
	local shown: { [string]: Folder? } = {}
	local function outline(slot: string, key: string?, build: ((Folder) -> ())?)
		local nextOne = if key then outlines[key] else nil
		if key and not nextOne and build then
			local made = Instance.new("Folder")
			made.Name = key
			build(made)
			outlines[key] = made; nextOne = made
		end
		if shown[slot] == nextOne then return end
		local last = shown[slot]
		if last then last.Parent = nil end
		if nextOne then nextOne.Parent = layer end
		shown[slot] = nextOne
	end
	local function ring(parent: Folder, list: { Strip }, color: Color3, width: number, lift: number)
		for _, strip in list do lay(block("Outline", color, false, parent), strip, width, lift, 1) end
	end
	function api.Select(provinceId: string?, color: Color3)
		outline("selected", if provinceId then "Selected_" .. provinceId else nil, function(made)
			ring(made, around(byId[provinceId :: string].polygon, 1.6), color, 4.5, 1.6)
		end)
	end
	function api.SelectRegion(region: MapRegions.Region?, color: Color3)
		outline("region", if region then "Region_" .. region.id else nil, function(made)
			for _, edge in MapRegions.Outline(map, region :: MapRegions.Region) do ring(made, strips(edge.a, edge.b, 0, 0), color, 4, 1.1) end
		end)
	end

	-- A small ship: hull, mast and a sail in its ruler's color.
	local ships: { [string]: { hull: Part, mast: Part, sail: Part } } = {}
	local function sail(war: any, at: number)
		local ship = ships[war.warId]
		if not ship then
			local made = Instance.new("Folder")
			made.Name = "Ship_" .. war.warId; made.Parent = layer
			ship = { hull = block("Hull", Color3.fromRGB(92, 64, 42), false, made), mast = block("Mast", Color3.fromRGB(70, 50, 34), false, made), sail = block("Sail", Theme.Colors.accentGold, false, made) }
			ship.hull.Size = Vector3.new(7, 4, 18); ship.mast.Size = Vector3.new(0.8, 16, 0.8); ship.sail.Size = Vector3.new(11, 9, 0.6)
			for _, part in ship do part.CastShadow = true end
			ships[war.warId] = ship
		end
		if war.attackerRootId then ship.sail.Color = colors(war.attackerRootId) end
		local trip = war.travel
		local progress = if Theme.Presentation.AnimationsEnabled then math.clamp((at - trip.launchedAt) / (trip.arrivesAt - trip.launchedAt), 0, 1) else 0
		local a, b = trip.from, trip.to
		local from, to = Shape.ToWorld(land, a.x, a.y), Shape.ToWorld(land, b.x, b.y)
		local point = from:Lerp(to, progress)
		point = Vector3.new(point.X, Shape.Origin.Y + 1.5 + math.sin(at * 1.6) * 0.3, point.Z)
		local frame = CFrame.lookAt(point, Vector3.new(to.X, point.Y, to.Z) + Vector3.new(0, 0, 0.01)) * CFrame.Angles(0, 0, math.sin(at * 1.1) * 0.05)
		ship.hull.CFrame = frame
		ship.mast.CFrame = frame * CFrame.new(0, 8, 0)
		ship.sail.CFrame = frame * CFrame.new(0, 10, -0.8)
	end

	-- A battle: the taken land turns the attacker's color behind a bright moving line. A failed one flashes the border red.
	local fronts: { [string]: { folder: Folder, parts: { Part }, provinceId: string } } = {}
	local function fight(war: any, at: number)
		local result, province = war.visualResult, byId[war.targetTerritoryId]
		if not province or not result.entry then return end
		local front = fronts[war.warId]
		if not front then
			local made = Instance.new("Folder")
			made.Name = "Battle_" .. war.warId; made.Parent = layer
			front = { folder = made, parts = {}, provinceId = province.id }
			fronts[war.warId] = front
			if result.winner == "Defender" then ring(made, around(province.polygon, 1.6), Theme.Colors.danger, 6, 2) end
		end
		if result.winner == "Defender" then return end
		local direct, realm = colors(result.attackerId)
		local progress = if Theme.Presentation.AnimationsEnabled then math.clamp((at - result.startedAt) / (result.endsAt - result.startedAt), 0, 1) else 1
		showBattle(province.id, realm, progress)
		local line = Geometry.FrontBoundary(result.entry, province.polygon, progress)
		local used = 0
		if progress < 1 then
			for index, a in line do
				local b = line[index % #line + 1]
				local pieces = math.ceil(math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2) / 5)
				for piece = 1, pieces do
					local x1, y1 = a.x + (b.x - a.x) * (piece - 1) / pieces, a.y + (b.y - a.y) * (piece - 1) / pieces
					local x2, y2 = a.x + (b.x - a.x) * piece / pieces, a.y + (b.y - a.y) * piece / pieces
					if not Geometry.PointInPolygon((x1 + x2) / 2, (y1 + y2) / 2, province.polygon) then continue end
					used += 1
					local part = front.parts[used]
					if not part then part = block("Front", direct, true, front.folder); front.parts[used] = part end
					lay(part, { from = Shape.ToWorld(land, x1, y1), to = Shape.ToWorld(land, x2, y2), shore = false }, 2.5, 2.5, 5)
					part.Color = direct; part.Transparency = 0.2
				end
			end
		end
		for index = used + 1, #front.parts do front.parts[index].Transparency = 1 end
	end

	local function clear(alive: { [string]: boolean }, marching: { [string]: boolean })
		for id, ship in ships do if not alive[id] then (ship.hull.Parent :: Instance):Destroy(); ships[id] = nil end end
		for id, front in fronts do
			if not marching[id] then front.folder:Destroy(); fronts[id] = nil; showBattle(front.provinceId, nil, 0) end
		end
	end
	local active = false
	local function render()
		if not active then return end
		local at = workspace:GetServerTimeNow()
		local alive, marching = {}, {}
		if gui:GetAttribute("MatchEnded") ~= true then
			for _, war in State.warfare.wars or {} do if war.travel then alive[war.warId] = true; sail(war, at) end end
			for _, war in State.military.wars or {} do
				if war.phase == "present" and war.visualResult and at < war.visualResult.endsAt then marching[war.warId] = true; fight(war, at) end
			end
		end
		clear(alive, marching)
	end
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		-- Ships glide; battle lines only need a few steps a second.
		if elapsed < (if next(ships) then 1 / 30 else 0.1) then return end
		elapsed = 0
		render()
	end)
	require(ReplicatedStorage.Shared.Util.MatchIntent).OnChanged(function() clear({}, {}) end)
	function api.SetActive(on: boolean)
		active = on
		if not on then clear({}, {}) end
	end
	return api
end

return Marks
