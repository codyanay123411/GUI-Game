--!strict
-- Farms, towns, castles and Capitals on the 3D land. Draws public building state only: level, damage, ruin and holder.
-- The pieces come from Blender. Without them the flat icons stay.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Looks = require(ReplicatedStorage.Shared.Config.SettlementLooks)
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Fog = require(script.Parent.MapFog)
local Stage = require(script.Parent.MapStage)
local State = require(script.Parent.MapContextState)
local Scope = require(script.Parent.MapScope)
local Settlements = {}

-- From here up, icons with level numbers take over. Riders give way to crests at the same height.
local HIDE_LEVEL = 0.78
local RISE_SECONDS = 1.1
local SAIL_SPEED = 0.55
-- Trodden earth reaches this many studs past each piece, and fills a castle's courtyard.
local YARD_EDGE, COURTYARD = 2.5, 9

type Building = {
	folder: Folder, look: string, level: number,
	-- In the fog it is gone, whatever this device still remembers of it: whether it shows, and how far it has faded in.
	shown: boolean, share: number, spot: Shape.Spot, court: boolean,
	parts: { [string]: MeshPart }, cloths: { MeshPart }, poles: { MeshPart }, smoke: { ParticleEmitter },
}

function Settlements.Start(map: any, land: Shape.Land, folder: Folder, setYard: (Shape.Spot, (number, number) -> boolean) -> (), scope: Scope.Scope)
	local api = { Layer = Instance.new("Folder") }
	api.Layer.Name = "Settlements"
	local kit = ReplicatedStorage:WaitForChild("MapSettlements", 10)
	local meshes: { [string]: MeshPart } = {}
	local complete = kit ~= nil
	for name in Looks.Middles do
		local mesh = kit and kit:FindFirstChild(name)
		if mesh and mesh:IsA("MeshPart") then meshes[name] = mesh else complete = false end
	end
	if not complete then
		warn("[Territory] MapSettlements is missing pieces; buildings show as icons only")
		function api.Stand(): boolean return false end
		function api.SetHolders(_: { [string]: Color3 }) end
		function api.SetLevel(_: number) end
		function api.SetActive(_: boolean) end
		return api
	end

	local buildings: { [string]: Building } = {}
	local holders: { [string]: Color3 } = {}
	local rising: { [MeshPart]: { goal: CFrame, depth: number, at: number } } = {}
	local sails: { [MeshPart]: CFrame } = {}
	-- Where every piece really stands once it has risen, and its real size.
	local places: { [MeshPart]: { goal: CFrame, size: Vector3, scale: number } } = {}
	local active, level, known = false, 1, false

	function api.Stand(): boolean
		return active and level < HIDE_LEVEL
	end

	local function fly(id: string, building: Building)
		-- Land nobody holds flies no banner.
		local color = holders[id]
		for _, cloth in building.cloths do
			if color then cloth.Color = color end
			cloth.Transparency = if color then 0 else 1
		end
		for _, pole in building.poles do pole.Transparency = if color then 0 else 1 end
	end

	-- The ground follows the pieces, so a new hut's yard is small and a full town has streets.
	local function yard(spot: Shape.Spot, building: Building?, court: boolean)
		local floors = {}
		for name, part in if building then building.parts else {} do
			if name:sub(1, 6) == "Banner" or Looks.Cloth[name:match("^%a+%d?") :: string] or name:sub(-5) == "sails" then continue end
			local place = places[part]
			table.insert(floors, { at = place.goal, x = place.size.X / 2 + YARD_EDGE, z = place.size.Z / 2 + YARD_EDGE })
		end
		local middle = Shape.ToWorld(land, spot.x, spot.y)
		setYard(spot, function(x, z)
			if court and (x - middle.X) ^ 2 + (z - middle.Z) ^ 2 < (COURTYARD * spot.scale) ^ 2 then return true end
			for _, floor in floors do
				local from = floor.at:PointToObjectSpace(Vector3.new(x, floor.at.Y, z))
				if math.abs(from.X) < floor.x and math.abs(from.Z) < floor.z then return true end
			end
			return false
		end)
	end

	local function drop(key: string)
		local building = buildings[key]
		if not building then return end
		yard(land.spots[building.folder:GetAttribute("Territory") :: string][building.folder:GetAttribute("Kind") :: string], nil, false)
		for _, part in building.parts do rising[part] = nil; sails[part] = nil; places[part] = nil end
		building.folder:Destroy()
		buildings[key] = nil
	end

	-- How much of it shows.
	local function veil(building: Building)
		local clear = 1 - building.share
		for _, part in building.parts do part.LocalTransparencyModifier = clear end
		for _, smoke in building.smoke do smoke.Enabled = building.share > 0.5 and Theme.Presentation.AnimationsEnabled end
		building.folder.Parent = if building.share > 0 then api.Layer else nil
	end

	local function sizeSmoke(smoke: ParticleEmitter, scale: number, tall: number)
		local drawn = scale * (if Stage.IsSmall then Stage.Scale else 1)
		;(smoke.Parent :: Attachment).Position = Vector3.new(0, tall * drawn / scale * 0.25, 0)
		smoke.Size = NumberSequence.new(3.5 * drawn, 12 * drawn)
		smoke.Speed = NumberRange.new(6 * drawn, 8 * drawn)
		smoke.Acceleration = Vector3.new(0.9, 0.5, 0) * drawn / scale
	end
	local function smokeOn(part: MeshPart, scale: number): ParticleEmitter
		local at = Instance.new("Attachment")
		at.Parent = part
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromRGB(58, 54, 52), Color3.fromRGB(120, 116, 114))
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.2), NumberSequenceKeypoint.new(0.55, 0.5), NumberSequenceKeypoint.new(1, 1) })
		smoke.Lifetime = NumberRange.new(3.5, 5); smoke.Rate = 7
		smoke.SpreadAngle = Vector2.new(9, 9); smoke.RotSpeed = NumberRange.new(-20, 20)
		smoke.LightInfluence = 1
		smoke.Enabled = Theme.Presentation.AnimationsEnabled
		smoke.Parent = at
		sizeSmoke(smoke, scale, places[part].size.Y)
		return smoke
	end

	-- Provinces that were in view the last time buildings changed.
	local open: { [string]: boolean } = {}
	local function build(id: string, kind: string, wanted: number, damaged: boolean, ruin: boolean)
		local key = id .. "|" .. kind
		if wanted <= 0 and not ruin then drop(key); return end
		local look = if ruin then "ruin" else wanted .. (if damaged then " damaged" else "")
		local old = buildings[key]
		if old and old.look == look then return end
		local spot = land.spots[id][kind]
		local pieces: { Looks.Piece }, wrecked: { [number]: boolean } = Looks.Ruin(), {}
		if not ruin then pieces, wrecked = Looks.Pieces(kind, wanted, damaged) end
		local folder = if old then old.folder else Instance.new("Folder")
		if not old then
			folder.Name = id .. "_" .. kind
			folder:SetAttribute("Territory", id); folder:SetAttribute("Kind", kind)
		end
		-- A new level rises out of the ground. Nothing rises for what already stood when you arrived, or first saw the place.
		local shown = if old then old.shown else Fog.Shown(spot.x, spot.y, false) and (not known or open[id] == true)
		local grew = known and shown and not ruin and wanted > (if old then old.level else 0) and api.Stand() and Theme.Presentation.AnimationsEnabled
		local made: Building = { folder = folder, look = look, level = if ruin then 0 else wanted, parts = {}, cloths = {}, poles = {}, smoke = {},
			shown = shown, share = if old then old.share elseif shown then 1 else 0, spot = spot, court = kind == "Castle" }
		local base = CFrame.new(Shape.ToWorld(land, spot.x, spot.y) - Vector3.new(0, 0.3, 0))
		local function put(mesh: string, root: CFrame, size: number, name: string): MeshPart
			local part = if old then old.parts[name] else nil
			if part and old then
				old.parts[name] = nil
			else
				-- A fence gets longer, not taller.
				local stretch = (if mesh == "Palisade" then Vector3.new(size, 1, 1) else Vector3.one * size) * spot.scale
				local new = meshes[mesh]:Clone()
				local size = meshes[mesh].Size * stretch
				new.Size = Stage.Size(size)
				local goal = root * CFrame.new(Looks.Middles[mesh] * stretch) * Shape.ModelTurn
				places[new] = { goal = goal, size = size, scale = spot.scale }
				new.CFrame = Stage.At(goal)
				if grew then
					rising[new] = { goal = goal, depth = size.Y + 1, at = os.clock() }
					new.CFrame = Stage.At(goal - Vector3.new(0, size.Y + 1, 0))
				end
				if mesh == "WindmillSails" then sails[new] = goal end
				new.Parent = folder
				part = new
			end
			made.parts[name] = part :: MeshPart
			return part :: MeshPart
		end
		local function at(x: number, z: number, turn: number): CFrame
			return base * CFrame.new(x * spot.scale, 0, z * spot.scale) * CFrame.Angles(0, math.rad(turn), 0)
		end
		for index, piece in pieces do
			local mesh, x, z, turn, size = piece[1], piece[2], piece[3], piece[4], piece[5]
			local name = mesh .. "|" .. x .. "|" .. z .. "|" .. size
			local part = put(mesh, at(x, z, turn), size, name)
			if Looks.Cloth[mesh] then table.insert(made.cloths, part) end
			if mesh == "Windmill" then
				put("WindmillSails", at(x, z, turn) * CFrame.new(Looks.SailHub * size * spot.scale), size, name .. "|sails")
			end
			if wrecked[index] then
				local smoke = part:FindFirstChildWhichIsA("ParticleEmitter", true)
				if not smoke and #made.smoke < 2 then smoke = smokeOn(part, spot.scale) end
				if smoke then table.insert(made.smoke, smoke) end
			end
		end
		if not ruin then
			for _, banner in Looks.Banners(kind, wanted) do
				local name = "|" .. banner[1] .. "|" .. banner[2]
				table.insert(made.poles, put("BannerPole", at(banner[1], banner[2], 0), 1, "BannerPole" .. name))
				table.insert(made.cloths, put("BannerCloth", at(banner[1], banner[2], 0), 1, "BannerCloth" .. name))
			end
		end
		if old then
			for _, part in old.parts do rising[part] = nil; sails[part] = nil; places[part] = nil; part:Destroy() end
		end
		buildings[key] = made
		if shown then yard(spot, made, made.court) end
		fly(id, made)
		veil(made)
	end

	local function refresh()
		local rows = {}
		for _, row in State.buildings.provinces or {} do rows[row.territoryId] = row end
		for _, province in map.territories do
			local row = rows[province.id]
			for _, entry in Looks.Kinds do
				local kind = entry.kind
				build(province.id, kind, if row then row[kind:lower() .. "Level"] or 0 else 0,
					row ~= nil and row.damage ~= nil and row.damage[kind] == true, row ~= nil and kind == "Capital" and row.ruin == true)
			end
		end
		known = #(State.buildings.provinces or {}) > 0
		table.clear(open)
		for id in rows do open[id] = true end
	end
	scope.Connect(State.Changed.Event, function(system)
		if system == "buildings" or system == "match" then refresh() end
	end)
	scope.Connect(Theme.PresentationChanged.Event, function()
		for _, building in buildings do
			veil(building)
		end
	end)

	function api.SetHolders(colors: { [string]: Color3 })
		for _, province in map.territories do
			local id = province.id
			if holders[id] == colors[id] then continue end
			holders[id] = colors[id]
			for _, entry in Looks.Kinds do
				local building = buildings[id .. "|" .. entry.kind]
				if building then fly(id, building) end
			end
		end
	end

	local moving: RBXScriptConnection? = nil
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local sinceLook = 0
	local function step(dt: number)
		sinceLook += dt
		local look = sinceLook > 0.1
		if look then sinceLook = 0 end
		for _, building in buildings do
			if look then
				local shown = Fog.Shown(building.spot.x, building.spot.y, building.shown)
				if shown ~= building.shown then
					building.shown = shown
					-- The bare earth would give it away, so the grass grows back with the fog.
					yard(building.spot, if shown then building else nil, shown and building.court)
				end
			end
			local share = Fog.Fade(building.share, building.shown, dt)
			if share ~= building.share then building.share = share; veil(building) end
		end
		if not api.Stand() then return end
		local now, animated = os.clock(), Theme.Presentation.AnimationsEnabled
		table.clear(parts); table.clear(frames)
		for part, rise in rising do
			local share = if animated then math.clamp((now - rise.at) / RISE_SECONDS, 0, 1) else 1
			if share >= 1 then rising[part] = nil end
			if sails[part] and share < 1 then continue end
			table.insert(parts, part); table.insert(frames, rise.goal - Vector3.new(0, rise.depth * (1 - share) ^ 3, 0))
		end
		if animated then
			for part, hub in sails do
				if rising[part] then continue end
				table.insert(parts, part); table.insert(frames, hub * CFrame.Angles(0, 0, -now * SAIL_SPEED % (2 * math.pi)))
			end
		end
		if #parts > 0 then Stage.Move(parts, frames) end
	end
	Stage.OnSwitch(function()
		for part, place in places do
			part.Size = Stage.Size(place.size); part.CFrame = Stage.At(place.goal)
			local smoke = part:FindFirstChildWhichIsA("ParticleEmitter", true)
			if smoke then sizeSmoke(smoke, place.scale, place.size.Y) end
		end
	end)
	local function show()
		local on = api.Stand()
		api.Layer.Parent = if on then folder else nil
		-- The fog moves over them from far out too.
		if active and not moving then
			moving = RunService.PreRender:Connect(step)
		elseif not active and moving then
			moving:Disconnect(); moving = nil
		end
		if not on then
			for part, rise in rising do part.CFrame = Stage.At(rise.goal) end
			table.clear(rising)
		end
	end
	function api.SetLevel(now: number)
		level = now
		show()
	end
	function api.SetActive(on: boolean)
		active = on
		show()
	end
	refresh()
	return api
end

return Settlements
