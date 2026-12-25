--!strict
-- Armies as columns of soldiers on the 3D land: one to four companies, a banner each, so the size reads at a glance.
-- MapRiders says where the front of each army is; every company walks the same way behind it.
-- The kit's pieces come from Blender. A missing kit leaves sent armies as single riders.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local Tracks = require(ReplicatedStorage.Shared.Util.MapTracks)
local TravelPath = require(ReplicatedStorage.Shared.Util.TravelPath)
local Device = require(script.Parent.DeviceController)
local Stage = require(script.Parent.MapStage)
local Armies = {}

-- For each size group: how many companies, and how many soldiers side by side.
local SIZES = { { companies = 1, abreast = 2 }, { companies = 2, abreast = 3 }, { companies = 3, abreast = 3 }, { companies = 4, abreast = 4 } }
-- Meters: from the front to the middle of the first company, with and without a rider ahead, and from one company to the next.
local FIRST, FIRST_LED, LONG = 1.44, 3.24, 3.55
-- Half of what a company stands on, for its heading and its lean on a hill.
local REACH = 1.2
Armies.Top = 4.8
-- Zoomed in this far soldiers are drawn in full. A phone does that only for the nearest few.
local FULL_LEVEL, PHONE_FULL_LEVEL, PHONE_FULL = 0.3, 0.15, 4
local CHOOSE_SECONDS = 0.5
-- Moving many armies is what costs, so small ones take turns: one frame in this many.
local FAR_TURNS, PHONE_FAR_TURNS, PHONE_NEAR_TURNS = 2, 3, 2
-- Meters walked in one full step of both legs.
local STRIDE = 1.75
local TRAIL_STEP = 0.6
-- A longer move in one frame is not walked.
local LEAP = 30

local HIP, BANNER = 0.88, Vector3.new(0.24, 4.22, -1.44)
-- Each row of legs: how far back it is, and whether it is the lone banner bearer.
local ROWS = { { z = -1.14, alone = true }, { z = 0, alone = false }, { z = 1.2, alone = false } }
-- The middle of each piece, measured from its joint.
local MIDDLES: { [string]: Vector3 } = {
	ArmyBanner = Vector3.new(-0.0057, -0.54, 0.6791),
	Body2 = Vector3.new(-0.0008, 2.4246, 0.0494), Body3 = Vector3.new(-0.0168, 2.4214, 0.066), Body4 = Vector3.new(-0.0062, 2.42, 0.0584),
	Cloth2 = Vector3.new(-0.0529, 1.0571, 0.036), Cloth3 = Vector3.new(-0.0643, 1.0587, 0.0286), Cloth4 = Vector3.new(-0.0564, 1.0476, 0.0357),
	FarBody2 = Vector3.new(0.0555, 2.2893, -0.0038), FarBody3 = Vector3.new(0.0555, 2.2893, -0.0038), FarBody4 = Vector3.new(0.0555, 2.2893, -0.0038),
	FarCloth2 = Vector3.new(-0.0616, 1.05, 0.03), FarCloth3 = Vector3.new(-0.0616, 1.05, 0.03), FarCloth4 = Vector3.new(-0.0616, 1.05, 0.03),
	LegRow1 = Vector3.new(-0.0081, -0.42, -0.0395), LegRow2 = Vector3.new(-0.0081, -0.42, -0.0395),
	LegRow3 = Vector3.new(-0.0081, -0.42, -0.0395), LegRow4 = Vector3.new(-0.0081, -0.42, -0.0395),
}

type Piece = { part: MeshPart, size: Vector3, middle: Vector3, tinted: boolean, kind: "Body" | "Banner" | "Leg", side: number, z: number }
type Block = { folder: Folder, pieces: { Piece }, scale: number, color: Color3?, clear: number }
type Company = { full: Block?, simple: Block? }
type Spot = { x: number, y: number, along: number }
type Army = { size: number, companies: { Company }, trail: { Spot }, phase: number, seed: number, full: boolean, away: number, seen: boolean }
-- `x`, `y` and `yaw` are the front of the army on the map; `scale` is studs per meter.
export type March = { x: number, y: number, yaw: number, scale: number, led: boolean, fresh: boolean, speed: number, gait: number,
	color: Color3, trip: any?, elapsed: number, at: number, dt: number, animated: boolean, hidden: boolean,
	-- How much of it shows, from 0 in the fog to 1.
	share: number }

local function usesPhone(): boolean return Device.IsPhone() or Device.UsesTouch() end

-- Nothing without the whole kit. `seen` says whether a world point is near the map window.
function Armies.Start(land: Shape.Land, layer: Folder, seen: (Vector3) -> boolean): any
	local found = ReplicatedStorage:FindFirstChild("MapArmies")
	local meshes: { [string]: MeshPart } = {}
	for name in MIDDLES do
		local mesh = found and found:FindFirstChild(name)
		if not mesh or not mesh:IsA("MeshPart") then
			warn("[Territory] MapArmies is missing " .. name .. "; sent armies show as single riders")
			return nil
		end
		meshes[name] = mesh
	end

	local api = {}
	local armies: { [string]: Army } = {}
	local sinceChoice = CHOOSE_SECONDS
	local zoomedOut = false
	Stage.OnSwitch(function()
		for _, army in armies do
			for _, company in army.companies do
				if company.full then company.full.scale = 0 end
				if company.simple then company.simple.scale = 0 end
			end
		end
	end)

	local function build(abreast: number, full: boolean): Block
		local folder = Instance.new("Folder")
		folder.Name = if full then "Company" else "CompanyFar"
		local pieces: { Piece } = {}
		local function add(mesh: string, kind: "Body" | "Banner" | "Leg", tinted: boolean, side: number, z: number)
			local part = meshes[mesh]:Clone()
			part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
			-- So close together, their shadows join into one dark patch on the ground.
			part.CastShadow = false
			part.Parent = folder
			table.insert(pieces, { part = part, size = part.Size, middle = MIDDLES[mesh], tinted = tinted, kind = kind, side = side, z = z })
		end
		local prefix = if full then "" else "Far"
		add(prefix .. "Body" .. abreast, "Body", false, 0, 0)
		add(prefix .. "Cloth" .. abreast, "Body", true, 0, 0)
		add("ArmyBanner", "Banner", true, 0, 0)
		if full then
			for _, row in ROWS do
				for _, side in { -1, 1 } do add("LegRow" .. (if row.alone then 1 else abreast), "Leg", false, side, row.z) end
			end
		end
		return { folder = folder, pieces = pieces, scale = 0, color = nil, clear = 0 }
	end
	local function destroy(army: Army)
		for _, company in army.companies do
			if company.full then company.full.folder:Destroy() end
			if company.simple then company.simple.folder:Destroy() end
		end
	end

	-- How far a straight line from here stays on land, up to `need`.
	local function reach(x: number, y: number, dirX: number, dirY: number, need: number): number
		local far = 0
		while far < need do
			if not Shape.ProvinceAt(land, x + dirX * (far + 4), y + dirY * (far + 4)) then return far end
			far += 4
		end
		return need
	end
	-- The way an army came by, for one that has only just appeared: back along its trip, then on over open land.
	local function retrace(march: March, need: number): { Spot }
		local back: { { x: number, y: number } } = { { x = march.x, y = march.y } }
		local walked = 0
		local function add(x: number, y: number)
			local last = back[#back]
			local step = math.sqrt((x - last.x) ^ 2 + (y - last.y) ^ 2)
			if step < TRAIL_STEP then return end
			walked += step
			table.insert(back, { x = x, y = y })
		end
		if march.trip then
			local points, elapsed = march.trip.points, march.elapsed
			local leg, track = 0, nil :: Tracks.Track?
			while elapsed > 0 and walked < need do
				elapsed -= 0.05
				local x, y, index = TravelPath.At(points, math.max(0, elapsed))
				if points[index].sea then break end
				if index ~= leg then leg = index; track = Tracks.For(land.tracks, points[math.max(1, index - 1)], points[index]) end
				if track then x, y = Tracks.At(track, x, y) end
				add(x, y)
			end
		end
		if walked < need then
			local last = back[#back]
			local yaw, best, bestYaw = march.yaw, -1, march.yaw
			if #back > 1 then
				local before = back[#back - 1]
				yaw = math.atan2(last.x - before.x, last.y - before.y)
			end
			for _, turn in { 0, 0.5, -0.5, 1, -1, 1.6, -1.6, 2.3, -2.3 } do
				local far = reach(last.x, last.y, math.sin(yaw + turn), math.cos(yaw + turn), need - walked)
				if far > best then best, bestYaw = far, yaw + turn end
				if far >= need - walked then break end
			end
			local dirX, dirY = math.sin(bestYaw), math.cos(bestYaw)
			for far = 1, math.ceil(need - walked) + 1 do add(last.x + dirX * far, last.y + dirY * far) end
		end
		local trail: { Spot } = {}
		local along = 0
		for index = #back, 1, -1 do
			local spot, last = back[index], trail[#trail]
			if last then along += math.sqrt((spot.x - last.x) ^ 2 + (spot.y - last.y) ^ 2) end
			table.insert(trail, { x = spot.x, y = spot.y, along = along })
		end
		return trail
	end

	-- The place this far back along the trail. The last spot is always the front itself.
	local function behind(trail: { Spot }, back: number): (number, number)
		local want = trail[#trail].along - back
		if want <= trail[1].along then
			-- The trail is too short, right after zooming out: carry on straight.
			local a, b = trail[1], trail[2] or trail[1]
			local gap = b.along - a.along
			if gap <= 0 then return a.x, a.y end
			local over = (a.along - want) / gap
			return a.x + (a.x - b.x) * over, a.y + (a.y - b.y) * over
		end
		local low, high = 1, #trail
		while high - low > 1 do
			local middle = (low + high) // 2
			if trail[middle].along <= want then low = middle else high = middle end
		end
		local a, b = trail[low], trail[high]
		local share = math.clamp((want - a.along) / math.max(1e-6, b.along - a.along), 0, 1)
		return a.x + (b.x - a.x) * share, a.y + (b.y - a.y) * share
	end

	-- Every how many frames this figure needs to move.
	function api.Turns(id: string, level: number): number
		local army = armies[id]
		if not usesPhone() then return if level < FULL_LEVEL then 1 else FAR_TURNS end
		if level >= PHONE_FULL_LEVEL then return PHONE_FAR_TURNS end
		return if army and not army.full then PHONE_NEAR_TURNS else 1
	end

	-- Which armies are drawn in full. Called once a frame, before any of them march.
	function api.Choose(level: number, dt: number)
		zoomedOut = level >= PHONE_FULL_LEVEL
		sinceChoice += dt
		if sinceChoice < CHOOSE_SECONDS then return end
		sinceChoice = 0
		if not usesPhone() then
			for _, army in armies do army.full = level < FULL_LEVEL end
			return
		end
		local near: { Army } = {}
		for _, army in armies do
			army.full = false
			if army.seen and level < PHONE_FULL_LEVEL then table.insert(near, army) end
		end
		table.sort(near, function(a, b) return a.away < b.away end)
		for index = 1, math.min(PHONE_FULL, #near) do near[index].full = true end
	end

	-- Adds this army's pieces and their places to `parts` and `frames`.
	function api.March(id: string, size: number, march: March, parts: { BasePart }, frames: { CFrame })
		local shape = SIZES[size]
		if not shape then return end
		local army = armies[id]
		if army and army.size ~= size then destroy(army); army.companies = {}; army.size = size end
		local scale = march.scale
		local unit = scale / Shape.StudsPerUnit
		local first = if march.led then FIRST_LED else FIRST
		local need = (first + (shape.companies - 1) * LONG + REACH) * unit
		if not army then
			army = { size = size, companies = {}, trail = {}, phase = 0, seed = #id * 1.3 + id:byte(-1), full = false, away = 0, seen = false }
			armies[id] = army
			sinceChoice = CHOOSE_SECONDS
		end
		local trail = army.trail
		local front = trail[#trail]
		if march.fresh or not front or math.abs(march.x - front.x) + math.abs(march.y - front.y) > LEAP then
			trail = retrace(march, need)
			army.trail = trail
		else
			local before = trail[#trail - 1]
			if front.along - before.along >= TRAIL_STEP then
				before = front
				front = { x = 0, y = 0, along = 0 }
				table.insert(trail, front)
			end
			front.x, front.y = march.x, march.y
			front.along = before.along + math.sqrt((march.x - before.x) ^ 2 + (march.y - before.y) ^ 2)
			if #trail > 60 and trail[#trail // 2].along < front.along - need * 1.5 then
				local kept = table.move(trail, #trail // 2, #trail, 1, {})
				trail = kept; army.trail = kept
			end
		end
		army.phase = (army.phase + march.dt * 2 * math.pi * math.min(3, march.speed * Shape.StudsPerUnit / (STRIDE * scale))) % (200 * math.pi)

		army.seen = false
		local camera = workspace.CurrentCamera
		-- Drawn small, a whole army is on screen or off it together.
		local whole: boolean? = nil
		if zoomedOut and not army.full then
			local x, y = behind(trail, (first + (shape.companies - 1) * LONG / 2) * unit)
			whole = seen(Shape.ToWorld(land, x, y) + Vector3.new(0, Armies.Top * scale / 2, 0))
		end
		for number = 1, shape.companies do
			local company = army.companies[number]
			if not company then company = { full = nil, simple = nil }; army.companies[number] = company end
			local full, simple = company.full, company.simple
			local middle = (first + (number - 1) * LONG) * unit
			local aheadX, aheadY = behind(trail, middle - REACH * unit)
			local backX, backY = behind(trail, middle + REACH * unit)
			if march.hidden or whole == false then
				if full and full.folder.Parent then full.folder.Parent = nil end
				if simple and simple.folder.Parent then simple.folder.Parent = nil end
				continue
			end
			local ahead, back = Shape.ToWorld(land, aheadX, aheadY), Shape.ToWorld(land, backX, backY)
			local ground = (ahead + back) / 2
			if not whole and not seen(ground + Vector3.new(0, Armies.Top * scale / 2, 0)) then
				if full and full.folder.Parent then full.folder.Parent = nil end
				if simple and simple.folder.Parent then simple.folder.Parent = nil end
				continue
			end
			if not army.seen then
				army.seen = true
				army.away = (Stage.Real(camera.CFrame.Position) - ground).Magnitude
			end
			local block = if army.full then full else simple
			if not block then
				block = build(shape.abreast, army.full)
				if army.full then company.full = block else company.simple = block end
			end
			local shown = block :: Block
			local other = if army.full then simple else full
			if other and other.folder.Parent then other.folder.Parent = nil end
			if shown.scale ~= scale then
				shown.scale = scale
				for _, piece in shown.pieces do piece.part.Size = Stage.Size(piece.size * scale) end
			end
			if shown.color ~= march.color then
				shown.color = march.color
				for _, piece in shown.pieces do if piece.tinted then piece.part.Color = march.color end end
			end
			if shown.clear ~= 1 - march.share then
				shown.clear = 1 - march.share
				for _, piece in shown.pieces do piece.part.LocalTransparencyModifier = shown.clear end
			end
			if not shown.folder.Parent then shown.folder.Parent = layer end

			local along = ahead - back
			local flat = math.sqrt(along.X ^ 2 + along.Z ^ 2)
			local yaw = if flat > 0.05 then math.atan2(-along.X, -along.Z) else march.yaw
			local phase = army.phase + number * 2.1
			local lift = if march.animated then math.abs(math.sin(phase)) * 0.05 * march.gait * scale else 0
			local root = CFrame.new(ground + Vector3.new(0, lift, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.atan2(along.Y, math.max(flat, 0.05)), 0, 0)
			local swing = 0.55 * march.gait * math.sin(phase)
			local wave = if march.animated then 0.22 * math.sin(march.at * (2 + 2 * march.gait) + army.seed + number * 1.9) else 0
			for _, piece in shown.pieces do
				local placed = root
				if piece.kind == "Banner" then
					placed = root * CFrame.new(BANNER * scale) * CFrame.Angles(0, wave, 0)
				elseif piece.kind == "Leg" then
					placed = root * CFrame.new(piece.side * 0.1 * scale, HIP * scale, piece.z * scale) * CFrame.Angles(piece.side * swing, 0, 0)
				end
				table.insert(parts, piece.part)
				table.insert(frames, placed * CFrame.new(piece.middle * scale) * Shape.ModelTurn)
			end
		end
	end

	-- Every army that did not march this frame is gone, or aboard its ships.
	function api.Sweep(marching: { [string]: boolean })
		for id, army in armies do
			if marching[id] then continue end
			destroy(army)
			armies[id] = nil
		end
	end
	return api
end

return Armies
