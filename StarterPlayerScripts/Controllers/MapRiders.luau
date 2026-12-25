--!strict
-- Every ruler as a rider on the 3D land, or a ship while at sea. The server owns each trip; this only draws it.
-- The kit's pieces come from Blender. A missing kit leaves the crests on their own.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Geometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Tracks = require(ReplicatedStorage.Shared.Util.MapTracks)
local TravelPath = require(ReplicatedStorage.Shared.Util.TravelPath)
local State = require(script.Parent.MapContextState)
local Armies = require(script.Parent.MapArmies)
local Fog = require(script.Parent.MapFog)
local Stage = require(script.Parent.MapStage)
local Riders = {}

local STEP = "CampaignMapRiders"
-- Studs per meter of the models: a huge army is most of a castle's width, and a soldier fits under its gate. Like buildings, nobody grows
-- when the view moves out; the crests and badges are what finds them from far away.
local RIDER_SCALE, SHIP_SCALE, LORD_SHARE = 1.75, 1.3, 0.88
local HIDE_LEVEL = 0.78
-- Between rulers standing side by side, from the middle to each side of a battle, and between rulers on one side.
local STAND_GAP, FACE_GAP, FILE_GAP = 3.4, 2.6, 2.6
-- Longer jumps than this many provinces, such as a lost attack across the sea, are not ridden.
local LONGEST_CHARGE = 1.64
local RIDER_TOP, SHIP_TOP = 3.65, 5.9
-- The water is almost flat, so a ship only rocks a little on it, in studs and radians. Its model floats with zero at the waterline.
local SHIP_BOB, SHIP_ROLL, SHIP_PITCH = 0.09, 0.035, 0.012

-- Where each piece hangs on the horse, and its middle measured from that joint, in meters.
type Piece = { mesh: string, joint: Vector3, middle: Vector3, tinted: boolean?, lordless: boolean?, flat: boolean?, part: string }
local function leg(mesh: string, side: number, height: number, along: number, middle: Vector3): Piece
	return { mesh = mesh, joint = Vector3.new(side * 0.16, height, along), middle = middle, part = mesh .. (if side < 0 then "L" else "R") }
end
local PIECES: { Piece } = {
	{ part = "Body", mesh = "HorseBody", joint = Vector3.zero, middle = Vector3.new(0, 1.23, 0.0605) },
	{ part = "Body", mesh = "HorseCloth", joint = Vector3.zero, middle = Vector3.new(0, 1.1991, 0.135), tinted = true },
	{ part = "Body", mesh = "Rider", joint = Vector3.zero, middle = Vector3.new(0.014, 2.194, 0.135) },
	{ part = "Body", mesh = "RiderTabard", joint = Vector3.zero, middle = Vector3.new(-0.1196, 1.8165, -0.0315), tinted = true },
	{ part = "Neck", mesh = "HorseNeck", joint = Vector3.new(0, 1.36, -0.5), middle = Vector3.new(-0.0025, 0.3261, -0.3745) },
	{ part = "Tail", mesh = "HorseTail", joint = Vector3.new(0, 1.43, 0.82), middle = Vector3.new(0, -0.4052, 0.1519) },
	{ part = "Cloak", mesh = "RiderCloak", joint = Vector3.new(0, 2.14, 0.1), middle = Vector3.new(0, -0.3759, 0.2381), tinted = true, lordless = true },
	{ part = "Banner", mesh = "RiderBanner", joint = Vector3.new(0.41, 3.1, -0.3), middle = Vector3.new(-0.0071, -0.0113, 0.46), tinted = true },
}
for _, side in { -1, 1 } do
	table.insert(PIECES, leg("HorseFrontUpper", side, 1.12, -0.5, Vector3.new(0, -0.207, 0.03)))
	table.insert(PIECES, leg("HorseFrontLower", side, 0.63, -0.535, Vector3.new(-0.0063, -0.3214, -0.033)))
	table.insert(PIECES, leg("HorseBackUpper", side, 1.12, 0.58, Vector3.new(0, -0.2177, -0.0107)))
	table.insert(PIECES, leg("HorseBackLower", side, 0.65, 0.755, Vector3.new(-0.0063, -0.3298, -0.0543)))
end
local SHIP: { Piece } = {
	{ part = "Body", mesh = "RoyalShip", joint = Vector3.zero, middle = Vector3.new(0, 2.635, -0.387) },
	{ part = "Body", mesh = "RoyalShipCloth", joint = Vector3.zero, middle = Vector3.new(0, 2.9932, 0.4472), tinted = true },
	-- White water, just above the waves, which stays level while the ship rocks.
	{ part = "Body", mesh = "RoyalShipFoam", joint = Vector3.zero, middle = Vector3.new(0, 0.45, 1.475), flat = true },
}
-- When each leg lands in a gallop.
local BEATS = { BackL = 0, BackR = 0.6, FrontL = 2.9, FrontR = 3.6 }

type Figure = { folder: Folder, items: { { part: MeshPart, piece: Piece, size: Vector3 } }, scale: number, color: Color3?, clear: number }
type Rider = {
	isLord: boolean, rider: Figure, ship: Figure?, sailing: boolean, fresh: boolean, moving: boolean,
	-- `base` is where the server has them, `on` the same place on the track, `off` the few steps beside it.
	baseX: number, baseY: number, onX: number, onY: number, offX: number, offY: number, x: number, y: number,
	-- The leg being ridden, and a charge into battle or home that the server makes at once.
	leg: string, track: Tracks.Track?, charge: { track: Tracks.Track, fromX: number, fromY: number, share: number }?,
	yaw: number, gait: number, phase: number, seed: number, head: Vector3,
	-- Whether soldiers follow, the time since this figure last moved, and its place in line when figures take turns.
	marching: boolean, waited: number, turn: number,
}

-- `seen` says whether a world point is near the map window.
function Riders.Start(map: any, land: Shape.Land, folder: Folder, colorOf: (string) -> Color3, level: () -> number, seen: (Vector3) -> boolean)
	local api = {}
	local found = ReplicatedStorage:WaitForChild("MapRiders", 10)
	local meshes: { [string]: MeshPart } = {}
	local complete = found ~= nil
	for _, list in { PIECES, SHIP } do
		for _, piece in list do
			local mesh = found and found:FindFirstChild(piece.mesh)
			if mesh and mesh:IsA("MeshPart") then meshes[piece.mesh] = mesh else complete = false end
		end
	end
	if not complete then
		warn("[Territory] MapRiders is missing pieces; rulers show as crests only")
		function api.HeadOf(_: string): (Vector3?, boolean) return nil, false end
		function api.PlaceOf(_: string): (number?, number?) return nil, nil end
		function api.SetActive(_: boolean) end
		return api
	end

	local layer = Instance.new("Folder")
	layer.Name = "Riders"
	-- Soldiers behind a leading ruler, or on their own. Without their kit a sent army is a single rider.
	local columns = Armies.Start(land, layer, seen)
	local centers = {}
	for _, province in map.territories do
		local x, y = Geometry.Centroid(province.polygon)
		centers[province.id] = { x = x, y = y }
	end

	local function figure(name: string, pieces: { Piece }, isLord: boolean): Figure
		local made = Instance.new("Folder")
		made.Name = name
		local items = {}
		for _, piece in pieces do
			if isLord and piece.lordless then continue end
			local part = meshes[piece.mesh]:Clone()
			part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CanQuery = false
			-- Close together, their shadows join into one dark patch.
			part.CastShadow = false
			part.Parent = made
			table.insert(items, { part = part, piece = piece, size = part.Size })
		end
		return { folder = made, items = items, scale = 0, color = nil, clear = 0 }
	end
	local function dress(item: Figure, scale: number, color: Color3, clear: number)
		if item.clear ~= clear then
			item.clear = clear
			for _, entry in item.items do entry.part.LocalTransparencyModifier = clear end
		end
		if item.scale ~= scale then
			item.scale = scale
			for _, entry in item.items do entry.part.Size = Stage.Size(entry.size * scale) end
		end
		if item.color ~= color then
			item.color = color
			for _, entry in item.items do if entry.piece.tinted then entry.part.Color = color end end
		end
	end

	-- Ship lanes, worked out over a few frames once a trip needs one. Both ways share a lane.
	local lanes: { [string]: Tracks.Track | false } = {}
	local function laneFor(from: Tracks.Point, to: Tracks.Point): Tracks.Track?
		local a, b = from, to
		if b.x < a.x or (b.x == a.x and b.y < a.y) then a, b = b, a end
		local key = ("%.1f|%.1f|%.1f|%.1f"):format(a.x, a.y, b.x, b.y)
		local lane = lanes[key]
		if lane == nil then
			lanes[key] = false
			task.spawn(function()
				local last = os.clock()
				lanes[key] = Shape.Lane(land, a, b, function()
					if os.clock() - last > 0.004 then task.wait(); last = os.clock() end
				end)
			end)
		end
		return lanes[key] or nil
	end

	local riders: { [string]: Rider } = {}
	local parts: { BasePart }, frames: { CFrame } = {}, {}

	local function pose(rider: Rider, root: CFrame, at: number, animated: boolean)
		local item = rider.rider
		local scale, gait, phase = item.scale, rider.gait, rider.phase
		local still = if animated then 1 - gait else 0
		local breath = math.sin(at * 1.3 + rider.seed)
		local body = root * CFrame.new(0, (1.2 + 0.09 * gait * math.sin(phase + 0.8)) * scale, 0)
			* CFrame.Angles(0.07 * gait * math.sin(phase), 0, 0) * CFrame.new(0, -1.2 * scale, 0)
		local turns: { [string]: CFrame } = {
			Neck = CFrame.Angles(gait * (-0.18 + 0.12 * math.sin(phase + 2)) + still * (-0.06 + 0.07 * breath), 0, 0),
			Tail = CFrame.Angles(gait * (-0.75 + 0.15 * math.sin(phase)) - 0.06, still * 0.25 * math.sin(at * 1.9 + rider.seed), 0),
			Cloak = CFrame.Angles(gait * (-0.42 + 0.1 * math.sin(phase * 1.5)) - still * 0.03 * (1 + breath), 0, 0),
			Banner = CFrame.Angles(0, (if animated then 0.22 else 0) * math.sin(at * (3 + 6 * gait) + rider.seed), 0),
		}
		-- Now and then a standing horse lifts a front hoof.
		local rest = math.clamp(math.sin(at * 0.55 + rider.seed) * 6 - 5, 0, 1) * still
		local uppers: { [string]: CFrame } = {}
		for _, entry in item.items do
			local piece = entry.piece
			local joint = CFrame.new(piece.joint * scale)
			local placed: CFrame
			if piece.part == "Body" then
				placed = body
			elseif turns[piece.part] then
				placed = body * joint * turns[piece.part]
			else
				local front = piece.mesh:sub(6, 6) == "F"
				local side = piece.part:sub(-1)
				local key = (if front then "Front" else "Back") .. side
				local beat = phase + BEATS[key]
				if piece.mesh:sub(-5) == "Upper" then
					local lift = if key == "FrontL" then rest else 0
					placed = body * joint * CFrame.Angles(gait * ((if front then 0.15 else -0.1) + 0.8 * math.sin(beat)) + 0.5 * lift, 0, 0)
					uppers[key] = placed * CFrame.new(-piece.joint * scale)
				else
					local lift = if key == "FrontL" then rest else 0
					-- The leg folds while it swings forward and straightens to land.
					placed = uppers[key] * joint * CFrame.Angles(-gait * (0.15 + (if front then 1.15 else 0.8) * math.max(0, math.cos(beat))) - 0.9 * lift, 0, 0)
				end
			end
			table.insert(parts, entry.part)
			table.insert(frames, placed * CFrame.new(piece.middle * scale) * Shape.ModelTurn)
		end
	end

	-- Where a ruler stands, measured from the middle of the province: beside the name, or facing the enemy.
	type Stand = { x: number, y: number, dirX: number, dirY: number }
	-- The side attackers face from: the one they rode in from.
	local sides: { [string]: number } = {}
	local function stands(): { [string]: Stand }
		local out: { [string]: Stand } = {}
		local groups: { [string]: { attackers: { string }, others: { string } } } = {}
		for _, row in State.figures do
			if row.trip or not centers[row.provinceId] then continue end
			local group = groups[row.provinceId]
			if not group then group = { attackers = {}, others = {} }; groups[row.provinceId] = group end
			-- The server marks only those attacking; anyone else there is holding it.
			table.insert(if row.fighting then group.attackers else group.others, row.id)
		end
		for provinceId, group in groups do
			local camp, center = land.camps[provinceId], centers[provinceId]
			local x, y = camp.x - center.x, camp.y - center.y
			if #group.attackers == 0 then
				sides[provinceId] = nil
				for index, id in group.others do
					out[id] = { x = x + (index - (#group.others + 1) / 2) * STAND_GAP, y = y, dirX = 0.75, dirY = 0.66 }
				end
			else
				local attacker = riders[group.attackers[1]]
				local from = sides[provinceId] or (if attacker and math.sin(attacker.yaw) > 0 then 1 else -1)
				sides[provinceId] = from
				for side, list in { [from] = group.attackers, [-from] = group.others } do
					for index, id in list do
						out[id] = { x = x + side * FACE_GAP, y = y + (index - (#list + 1) / 2) * FILE_GAP, dirX = -side, dirY = 0 }
					end
				end
			end
		end
		return out
	end

	local active = false
	local turns, frame = 0, 0
	-- After a switch every figure moves at once, whoever's turn it is.
	local switched = false
	Stage.OnSwitch(function()
		switched = true
		for _, rider in riders do
			rider.rider.scale = 0
			if rider.ship then rider.ship.scale = 0 end
		end
	end)
	local function step(dt: number)
		frame += 1
		local height = level()
		local hidden = height >= HIDE_LEVEL
		layer.Parent = if hidden then nil else folder
		local animated = Theme.Presentation.AnimationsEnabled
		local at = workspace:GetServerTimeNow()
		local rulers = {}
		for _, ruler in State.hierarchy.rulers or {} do rulers[ruler.rulerId] = ruler end
		local standing = stands()
		local alive: { [string]: boolean } = {}
		local marching: { [string]: boolean } = {}
		if columns then columns.Choose(height, dt) end
		table.clear(parts); table.clear(frames)
		for _, row in State.figures do
			local ruler, id = rulers[row.rulerId], row.id
			if not ruler or not (row.trip or standing[id]) then continue end
			alive[id] = true
			local rider = riders[id]
			-- A sent army is led by a plain captain, dressed like a lord, so the ruler stands out.
			local isLord = ruler.isLord == true or row.army == true
			if not rider or rider.isLord ~= isLord then
				if rider then rider.rider.folder:Destroy(); if rider.ship then rider.ship.folder:Destroy() end end
				rider = { isLord = isLord, rider = figure("Rider_" .. id, PIECES, isLord), ship = nil, sailing = false, fresh = true, moving = false, marching = false, waited = 0, turn = turns,
					baseX = 0, baseY = 0, onX = 0, onY = 0, leg = "", track = nil, charge = nil, offX = 0, offY = 0, x = 0, y = 0, yaw = 0, gait = 0, phase = 0, seed = #id * 1.7 + id:byte(-1), head = Vector3.zero }
				riders[id] = rider
				turns += 1
			end
			rider.waited += dt
			local every = if columns and not rider.fresh and tonumber(ruler.userId) ~= Players.LocalPlayer.UserId then columns.Turns(id, height) else 1
			if every > 1 and not switched and (frame + rider.turn) % every ~= 0 then
				if rider.marching then marching[id] = true end
				continue
			end
			-- From here on, the time since this figure last moved.
			local dt = rider.waited
			rider.waited = 0; rider.marching = false

			-- The trip itself is never smoothed. Only the few steps beside the province's name are.
			local baseX, baseY, wantX, wantY, sailing = 0, 0, 0, 0, false
			local stand = standing[id]
			if row.trip then
				local elapsed, index = at - row.trip.startedAt, 0
				baseX, baseY, index = TravelPath.At(row.trip.points, elapsed)
				local stop = row.trip.points[index]
				sailing = stop.sea == true and elapsed < stop.seconds
				local leg = row.trip.startedAt .. "|" .. index
				if rider.leg ~= leg then
					rider.leg = leg
					rider.track = if stop.sea then nil else Tracks.For(land.tracks, row.trip.points[math.max(1, index - 1)], stop)
					for ahead = math.max(2, index), #row.trip.points do
						if row.trip.points[ahead].sea and not row.trip.points[ahead].open then laneFor(row.trip.points[ahead - 1], row.trip.points[ahead]) end
					end
				end
				-- Only a piece of a stranger's crossing is known, so it has no lane.
				if stop.sea and not stop.open and not rider.track and index > 1 then rider.track = laneFor(row.trip.points[index - 1], stop) end
			else
				rider.leg = ""; rider.track = nil
				local center = centers[row.provinceId]
				baseX, baseY, wantX, wantY = center.x, center.y, stand.x, stand.y
			end
			local jumpX, jumpY = rider.baseX - baseX, rider.baseY - baseY
			local jump = math.sqrt(jumpX ^ 2 + jumpY ^ 2)
			local onX, onY = baseX, baseY
			if rider.track then onX, onY = Tracks.At(rider.track, baseX, baseY) end
			if rider.fresh or not animated or sailing then
				rider.offX, rider.offY = wantX, wantY
				rider.charge = nil
			else
				if jump > 4 then
					-- Joining or leaving a battle moves a ruler at once, so they charge in or ride back.
					local track = if row.trip then nil else Tracks.For(land.tracks, { x = rider.baseX, y = rider.baseY }, { x = baseX, y = baseY })
					local overLand = jump < LONGEST_CHARGE * map.provinceSize and Shape.ProvinceAt(land, baseX + jumpX / 2, baseY + jumpY / 2) ~= nil
					rider.charge = nil
					if track then rider.charge = { track = track, fromX = rider.baseX, fromY = rider.baseY, share = 0 }
					elseif overLand then rider.offX += rider.onX - onX; rider.offY += rider.onY - onY
					else rider.offX, rider.offY = wantX, wantY; rider.fresh = true end
				elseif rider.charge and row.trip then
					-- Off again before getting there.
					rider.offX += rider.onX - onX; rider.offY += rider.onY - onY
					rider.charge = nil
				end
				local charge = rider.charge
				if charge then
					local length = charge.track.length
					charge.share = math.min(1, charge.share + math.max(6, (1 - charge.share) * length * 1.4) * dt / length)
					onX, onY = Tracks.At(charge.track, charge.fromX + (baseX - charge.fromX) * charge.share, charge.fromY + (baseY - charge.fromY) * charge.share)
					if charge.share < 0.9 then wantX, wantY = 0, 0 elseif charge.share >= 1 then rider.charge = nil end
				end
				local gapX, gapY = wantX - rider.offX, wantY - rider.offY
				local gap = math.sqrt(gapX ^ 2 + gapY ^ 2)
				local share = if gap > 0.01 then math.min(1, math.max(6, gap * 1.4) * dt / gap) else 1
				rider.offX += gapX * share; rider.offY += gapY * share
			end
			rider.baseX, rider.baseY = baseX, baseY
			rider.onX, rider.onY = onX, onY
			local x, y = onX + rider.offX, onY + rider.offY
			local stepX, stepY = x - rider.x, y - rider.y
			if rider.fresh or rider.sailing ~= sailing then stepX, stepY = 0, 0 end
			local speed = math.sqrt(stepX ^ 2 + stepY ^ 2) / math.max(dt, 1e-3)
			rider.x, rider.y = x, y
			rider.moving = row.trip ~= nil or speed > 0.5

			local dirX, dirY = stepX, stepY
			if speed < 2 then
				if row.trip then
					local _, _, index = TravelPath.At(row.trip.points, at - row.trip.startedAt)
					local to, from = row.trip.points[index], row.trip.points[math.max(1, index - 1)]
					dirX, dirY = to.x - from.x, to.y - from.y
				else
					dirX, dirY = stand.dirX, stand.dirY
				end
			end
			if dirX ~= 0 or dirY ~= 0 then
				local wanted = math.atan2(-dirX, -dirY)
				local turn = (wanted - rider.yaw + math.pi) % (2 * math.pi) - math.pi
				rider.yaw += turn * (if rider.fresh or not animated or rider.sailing ~= sailing then 1 else 1 - math.exp(-dt * (if speed < 2 then 5 else 10)))
			end
			local appeared = rider.fresh or rider.sailing ~= sailing
			rider.sailing = sailing
			rider.fresh = false

			local share = if isLord then LORD_SHARE else 1
			local scale = (if sailing then SHIP_SCALE else RIDER_SCALE) * share
			local ground = Shape.ToWorld(land, x, y)
			if sailing then ground = Vector3.new(ground.X, Shape.Origin.Y + Stage.Sea() + (if animated then math.sin(at * 1.6 + rider.seed) * SHIP_BOB else 0), ground.Z) end
			rider.head = ground + Vector3.new(0, (if sailing then SHIP_TOP else RIDER_TOP) * scale, 0)
			-- Legs follow the real speed, so hooves never slide.
			rider.gait = if animated then rider.gait + (math.clamp(speed / 14, 0, 1) - rider.gait) * (1 - math.exp(-dt * 9)) else 0
			rider.phase = (rider.phase + dt * 2 * math.pi * math.min(2.6, speed * Shape.StudsPerUnit / (5.2 * scale))) % (200 * math.pi)

			-- Out of sight, or still fading in or out.
			local share = Fog.FigureShare(id)
			local size = if row.army then row.size else row.leads
			if columns and size and not sailing then
				marching[id] = true; rider.marching = true
				local columnScale = RIDER_SCALE
				columns.March(id, size, { x = x, y = y, yaw = rider.yaw, scale = columnScale, led = not row.army, fresh = appeared, speed = speed, gait = rider.gait,
					color = colorOf(row.rulerId), trip = row.trip, elapsed = if row.trip then at - row.trip.startedAt else 0, at = at, dt = dt, animated = animated, hidden = hidden or share <= 0, share = share }, parts, frames)
				if row.army then
					rider.head = ground + Vector3.new(0, Armies.Top * columnScale, 0)
					for _, own in { rider.rider, rider.ship } do if own.folder.Parent then own.folder.Parent = nil end end
					continue
				end
			end

			local shown = if sailing then rider.ship else rider.rider
			if sailing and not shown then shown = figure("Ship_" .. id, SHIP, false); rider.ship = shown end
			local other = if sailing then rider.rider else rider.ship
			if other and other.folder.Parent then other.folder.Parent = nil end
			local current = shown :: Figure
			if hidden or share <= 0 or not seen(rider.head) then
				-- Nothing moves off screen, so nothing may be left standing in the wrong place either.
				if current.folder.Parent then current.folder.Parent = nil end
				continue
			end
			dress(current, scale, colorOf(row.rulerId), 1 - share)
			if not current.folder.Parent then current.folder.Parent = layer end
			local facing = CFrame.new(ground) * CFrame.Angles(0, rider.yaw, 0)
			if sailing then
				local roll = if animated then math.sin(at * 1.1 + rider.seed) * SHIP_ROLL else 0
				local pitch = if animated then math.sin(at * 1.6 + rider.seed + 1) * SHIP_PITCH else 0
				local sea = CFrame.new(ground.X, Shape.Origin.Y + Stage.Sea(), ground.Z) * CFrame.Angles(0, rider.yaw, 0)
				for _, entry in current.items do
					table.insert(parts, entry.part)
					table.insert(frames, (if entry.piece.flat then sea else facing * CFrame.Angles(pitch, 0, roll)) * CFrame.new(entry.piece.middle * scale))
				end
			else
				-- Lean with the hill under the hooves.
				local reach = 0.8 * scale / Shape.StudsPerUnit
				local aheadX, aheadY = -math.sin(rider.yaw) * reach, -math.cos(rider.yaw) * reach
				local front, back = Shape.ToWorld(land, x + aheadX, y + aheadY).Y, Shape.ToWorld(land, x - aheadX, y - aheadY).Y
				local tilt = math.atan2(front - back, 2 * reach * Shape.StudsPerUnit)
				pose(rider, (facing + Vector3.new(0, (front + back) / 2 - ground.Y, 0)) * CFrame.Angles(tilt, 0, 0), at, animated)
			end
		end
		for id, rider in riders do
			if alive[id] then continue end
			rider.rider.folder:Destroy()
			if rider.ship then rider.ship.folder:Destroy() end
			riders[id] = nil
		end
		if columns then columns.Sweep(marching) end
		switched = false
		if #parts > 0 then Stage.Move(parts, frames) end
	end

	-- The top of a ruler's figure, and whether it is moving. Nothing while only crests show.
	function api.HeadOf(rulerId: string): (Vector3?, boolean)
		local rider = riders[rulerId]
		if not active or not rider or level() >= HIDE_LEVEL then return nil, false end
		return rider.head, rider.moving
	end
	-- Where a ruler is drawn, for the camera to follow.
	function api.PlaceOf(rulerId: string): (number?, number?)
		local rider = riders[rulerId]
		if not active or not rider then return nil, nil end
		return rider.onX, rider.onY
	end
	function api.SetActive(on: boolean)
		if active == on then return end
		active = on
		if on then
			for _, rider in riders do rider.fresh = true end
			-- Riders, then the camera, then crests: all settle within one frame.
			RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value - 1, step)
		else
			RunService:UnbindFromRenderStep(STEP)
		end
	end
	return api
end

return Riders
