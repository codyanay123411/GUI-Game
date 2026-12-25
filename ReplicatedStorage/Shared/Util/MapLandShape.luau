--!strict
-- The campaign map's land, worked out from map data alone: heights, coast, provinces and scenery spots.
-- Pure, and the same on every machine, so land, clicks and anything standing on it always agree.
-- A new map gets its own land from its polygons; nothing here names a province.
local Geometry = require(script.Parent.MapGeometry)
local Layout = require(script.Parent.BuildingMarkerLayout)
local Tracks = require(script.Parent.MapTracks)
local Looks = require(script.Parent.Parent.Config.SettlementLooks)
local Shape = {}

Shape.StudsPerUnit = 2
-- One terrain voxel (4 studs) covers this many map units.
Shape.CellUnits = 2
-- Well away from where Roblox characters stand. A multiple of the voxel size.
Shape.Origin = Vector3.new(6000, 0, 0)
Shape.SeaFloor = -14
-- Roblox's importer turns every Blender model half a circle. Anything with a front needs this after its position.
Shape.ModelTurn = CFrame.Angles(0, math.pi, 0)
-- Roblox draws terrain half a voxel above its fill.
local SURFACE = 2
local MARGIN_CELLS = 32
-- Room kept beside every track, in map units: from a tree's trunk, and past a mountain's foot or a building's wall.
local TREE_CLEARANCE, SIDE_CLEARANCE = 5, 3
-- A mountain's foot reaches this share of its half width. Smaller than SMALLEST isn't worth keeping.
local FOOT, SMALLEST = 1, 8
-- Level ground around a building eases back into the hills over this many map units.
local PAD_SKIRT = 8
-- How to fit a province's buildings, best first: model size, gap between buildings, room to its border,
-- room to the ways between neighbors, and room to the ways down to the shore (none when they must go around).
local FITS = {
	{ 1, 5, 5, 5, 5 }, { 1, 3, 4, 5, 4 }, { 1, 1, 3, 4, 3 }, { 1, 3, 4, 5 }, { 1, 1, 3, 4 }, { 1, 1, 3, 1.5 },
	{ 0.9, 3, 3, 3 }, { 0.8, 2, 3, 3 }, { 0.7, 2, 3, 2 }, { 0.6, 1, 2, 2 }, { 0.5, 1, 2, 1.5 }, { 0.4, 1, 1, 1.5 }, { 0.3, 0.5, 1, 1.5 },
}

-- How near a ship may come to a coast, and how much room it likes, in map units.
local SHIP_CLEARANCE, SHIP_ROOM = 5, 14

type Point = { x: number, y: number }
export type Scenery = { model: string, x: number, y: number, turn: number, scale: number }
-- Where a building stands: its middle, half its width in map units, and the size of its models.
export type Spot = { x: number, y: number, half: number, scale: number }
export type Land = {
	columns: number, rows: number, left: number, top: number,
	minX: number, minY: number, maxX: number, maxY: number,
	provinces: { string }, province: { number }, coast: { number }, border: { number }, height: { number }, road: { boolean },
	scenery: { Scenery }, camps: { [string]: Point }, spots: { [string]: { [string]: Spot } }, tracks: { Tracks.Track },
}

-- Nudges straight authored edges so coasts and borders look natural.
local function wander(x: number, y: number): (number, number)
	return math.noise(x / 24, y / 24, 1.7) * 4.5 + math.noise(x / 8, y / 8, 4.1) * 1.8,
		math.noise(x / 24, y / 24, 8.3) * 4.5 + math.noise(x / 8, y / 8, 6.9) * 1.8
end

-- Where an authored point ends up on the drawn land.
function Shape.OnLand(x: number, y: number): (number, number)
	local px, py = x, y
	for _ = 1, 4 do
		local dx, dy = wander(px, py)
		px, py = x - dx, y - dy
	end
	return px, py
end

local function segmentDistance(px: number, py: number, a: Point, b: Point): number
	local dx, dy = b.x - a.x, b.y - a.y
	local length2 = dx * dx + dy * dy
	local t = if length2 > 0 then math.clamp(((px - a.x) * dx + (py - a.y) * dy) / length2, 0, 1) else 0
	return math.sqrt((px - a.x - t * dx) ^ 2 + (py - a.y - t * dy) ^ 2)
end

local function edgeDistance(polygon: { Point }, x: number, y: number): number
	local edge = math.huge
	for index, a in polygon do edge = math.min(edge, segmentDistance(x, y, a, polygon[index % #polygon + 1])) end
	return edge
end

-- Room for all four buildings: as near the middle as possible, off every track and never touching each other.
local function spotsFor(info: any, legs: { Tracks.Leg }): { [string]: Spot }
	local polygon = info.polygon
	local track: { { x: number, y: number, shore: boolean } } = {}
	for _, line in legs do
		local dx, dy = line.b.x - line.a.x, line.b.y - line.a.y
		local steps = math.ceil(math.max(math.abs(dx), math.abs(dy)) / 2)
		for step = 0, steps do
			local x, y = line.a.x + dx * step / steps, line.a.y + dy * step / steps
			if x > info.x1 and x < info.x2 and y > info.y1 and y < info.y2 then table.insert(track, { x = x, y = y, shore = line.shore }) end
		end
	end
	local places: { { x: number, y: number, edge: number, far: number } } = {}
	for x = info.x1 :: number, info.x2 :: number, 2 do
		for y = info.y1 :: number, info.y2 :: number, 2 do
			if Geometry.PointInPolygon(x, y, polygon) then
				table.insert(places, { x = x, y = y, edge = edgeDistance(polygon, x, y), far = (x - info.cx) ^ 2 + (y - info.cy) ^ 2 })
			end
		end
	end
	table.sort(places, function(a, b)
		if a.far ~= b.far then return a.far < b.far end
		return if a.x ~= b.x then a.x < b.x else a.y < b.y
	end)
	for _, fit in FITS do
		local scale, gap, room = Looks.Scale * fit[1], fit[2], fit[3]
		local found: { [string]: Spot } = {}
		local count = 0
		for _, entry in Looks.Kinds do
			local half = entry.half * scale / Shape.StudsPerUnit
			for _, place in places do
				if place.edge < half * 1.1 + room then continue end
				local clear = true
				for _, other in found do
					if math.max(math.abs(other.x - place.x), math.abs(other.y - place.y)) < other.half + half + gap then clear = false; break end
				end
				if clear then
					for _, point in track do
						local aside = if point.shore then fit[5] else fit[4]
						if aside and math.max(math.abs(point.x - place.x), math.abs(point.y - place.y)) < half + aside then clear = false; break end
					end
				end
				if clear then
					found[entry.kind] = { x = place.x, y = place.y, half = half, scale = scale }
					count += 1
					break
				end
			end
		end
		if count == #Looks.Kinds then return found end
	end
	-- A province too cramped for that uses the icons' places and lets the tracks run between them.
	local found: { [string]: Spot } = {}
	for index, kind in { "Farm", "Town", "Castle", "Capital" } do
		local x, y = Layout.Slot(info.ax, info.ay, info.unit, index)
		found[kind] = { x = x, y = y, half = info.unit * 0.6, scale = info.unit * 0.6 * Shape.StudsPerUnit / 25.5 }
	end
	return found
end

-- Open ground where rulers stand: behind the province's name and clear of its buildings.
local function campAt(info: any, spots: { [string]: Spot }): Point
	local best, bestScore = { x = info.cx, y = info.cy }, -math.huge
	for radius = 8, 34, 2 do
		for step = 0, 23 do
			local angle = step / 24 * 2 * math.pi
			local x, y = info.cx + math.cos(angle) * radius, info.cy + math.sin(angle) * radius
			if not Geometry.PointInPolygon(x, y, info.polygon) then continue end
			local free = math.huge
			for _, spot in spots do free = math.min(free, math.max(math.abs(x - spot.x) - 6, math.abs(y - spot.y)) - spot.half) end
			-- The walk between here and the tracks must not lead through a building.
			local walk = math.huge
			for part = 1, 7 do
				local wx, wy = info.cx + (x - info.cx) * part / 8, info.cy + (y - info.cy) * part / 8
				for _, spot in spots do walk = math.min(walk, math.max(math.abs(wx - spot.x), math.abs(wy - spot.y)) - spot.half) end
			end
			local score = math.min(edgeDistance(info.polygon, x, y), 14) + 2 * math.min(free, 8) - radius * 0.35 - 4 * math.sin(angle) + 30 * math.min(0, walk - 1.5)
			if score > bestScore then best, bestScore = { x = x, y = y }, score end
		end
	end
	return best
end

-- Distance from every cell to the nearest cell where `isEdge` holds, in map units.
local function distances(columns: number, rows: number, isEdge: (number) -> boolean, pause: () -> ()): { number }
	local far = 1e6
	local out = table.create(columns * rows, far)
	for i = 1, columns * rows do if isEdge(i) then out[i] = 0 end end
	pause()
	local straight, slant = Shape.CellUnits, Shape.CellUnits * 1.4142
	local function sweep(first: number, last: number, step: number)
		for row = first, last, step do
			for k = 1, columns do
				local column = if step > 0 then k else columns + 1 - k
				local i = (row - 1) * columns + column
				local best = out[i]
				if best == 0 then continue end
				local beside = column - step
				if beside >= 1 and beside <= columns then best = math.min(best, out[i - step] + straight) end
				local back = row - step
				if back >= 1 and back <= rows then
					local j = i - step * columns
					best = math.min(best, out[j] + straight)
					if column > 1 then best = math.min(best, out[j - 1] + slant) end
					if column < columns then best = math.min(best, out[j + 1] + slant) end
				end
				out[i] = best
			end
		end
		pause()
	end
	sweep(1, rows, 1)
	sweep(rows, 1, -1)
	return out
end

-- The mountains of one mountainous province, as half widths in map units.
local RANGE = { 34, 30, 26, 22, 19, 16, 14, 12, 11, 10 }
local ROUGHNESS = { Plain = 3.5, Forest = 5, Mountain = 9 }

-- What a province's buildings are fitted around. Kept apart so the server can ask where they stand without building the land.
local function infoOf(province: any): any
	local x1, y1, x2, y2 = Geometry.PolygonBounds(province.polygon)
	local cx, cy = Geometry.Centroid(province.polygon)
	local ax, ay, unit = Layout.Anchor(province.polygon)
	return { polygon = province.polygon, terrain = province.terrain, x1 = x1, y1 = y1, x2 = x2, y2 = y2,
		cx = cx, cy = cy, ax = ax, ay = ay, unit = unit, id = province.id }
end

-- Where every building of a map stands, the same as in its land.
function Shape.Spots(map: any, pause: () -> ()): { [string]: { [string]: Spot } }
	local legs = Tracks.Legs(map, pause)
	local spots = {}
	for _, province in map.territories do
		spots[province.id] = spotsFor(infoOf(province), legs)
		pause()
	end
	return spots
end

function Shape.Build(map: any, pauseOrNil: (() -> ())?): Land
	local pause = pauseOrNil or function() end
	local cell = Shape.CellUnits
	local polygons = {}
	for _, province in map.territories do table.insert(polygons, province.polygon) end
	local minX, minY, maxX, maxY = Geometry.MapBounds(polygons)
	-- Whole chunks of 32 cells, so the land can be written chunk by chunk.
	local function span(low: number, high: number): (number, number)
		local from = math.floor(low / cell) * cell - MARGIN_CELLS * cell
		return from, math.ceil((high - from) / cell / 32) * 32 + MARGIN_CELLS
	end
	local left, columns = span(minX, maxX)
	local top, rows = span(minY, maxY)
	local count = columns * rows
	local names, infos = {}, {}
	for index, province in map.territories do
		names[index] = province.id
		infos[index] = infoOf(province)
	end
	pause()

	-- Buildings and large mountains leave the straight ways between neighbors mostly open; the tracks then find
	-- their way around whatever is left.
	local legs = Tracks.Legs(map, pause)
	local roads = {}
	for _, leg in legs do if not leg.shore then table.insert(roads, leg) end end
	local function roadDistance(x: number, y: number): number
		local best = math.huge
		for _, line in roads do best = math.min(best, segmentDistance(x, y, line.a, line.b)) end
		return best
	end
	local spots: { [string]: { [string]: Spot } }, camps: { [string]: Point } = {}, {}
	for _, info in infos do
		spots[info.id] = spotsFor(info, legs)
		camps[info.id] = campAt(info, spots[info.id])
		pause()
	end

	local owner = table.create(count, 0)
	for row = 1, rows do
		local last = 0
		for column = 1, columns do
			local x, y = left + (column - 0.5) * cell, top + (row - 0.5) * cell
			local dx, dy = wander(x, y)
			x += dx; y += dy
			local found = 0
			local function test(index: number): boolean
				local info = infos[index]
				return x >= info.x1 and x <= info.x2 and y >= info.y1 and y <= info.y2 and Geometry.PointInPolygon(x, y, info.polygon)
			end
			if last > 0 and test(last) then
				found = last
			else
				for index in infos do
					if index ~= last and test(index) then found = index; break end
				end
			end
			owner[(row - 1) * columns + column] = found
			last = found
		end
		if row % 48 == 0 then pause() end
	end

	local toSea = distances(columns, rows, function(i) return owner[i] == 0 end, pause)
	local toLand = distances(columns, rows, function(i) return owner[i] ~= 0 end, pause)
	local border = distances(columns, rows, function(i)
		local mine = owner[i]
		return mine == 0 or (i % columns ~= 0 and owner[i + 1] ~= mine) or (i <= count - columns and owner[i + columns] ~= mine)
	end, pause)
	local coast = table.create(count, 0)
	for i = 1, count do coast[i] = if owner[i] ~= 0 then toSea[i] else -toLand[i] end

	local height = table.create(count, 0)
	for row = 1, rows do
		for column = 1, columns do
			local i = (row - 1) * columns + column
			local c = coast[i]
			if c <= 0 then
				height[i] = math.max(Shape.SeaFloor, 0.4 + c * 0.4)
				continue
			end
			local x, y = left + (column - 0.5) * cell, top + (row - 0.5) * cell
			-- Neighboring kinds of land meet at the same roughness along their border.
			local rough = 4.5 + (ROUGHNESS[infos[owner[i]].terrain] - 4.5) * math.min(1, border[i] / 14)
			local rolling = math.noise(x / 46, y / 46, 3.3) + 0.5 * math.noise(x / 19, y / 19, 5.1) + 0.2 * math.noise(x / 8, y / 8, 2.2)
			height[i] = math.max(0.8, 0.4 + math.min(c, 18) * 0.28 + (rolling + 0.35) * rough * math.min(1, c / 18))
		end
		if row % 48 == 0 then pause() end
	end

	-- Buildings stand on level ground. Skirts first, so no slope cuts into a neighboring building.
	local pads = {}
	for _, kinds in spots do
		for _, spot in kinds do
			local function around(reach: number, visit: (number, number) -> ())
				for row = math.max(1, math.floor((spot.y - reach - top) / cell)), math.min(rows, math.ceil((spot.y + reach - top) / cell) + 1) do
					for column = math.max(1, math.floor((spot.x - reach - left) / cell)), math.min(columns, math.ceil((spot.x + reach - left) / cell) + 1) do
						local far = math.max(math.abs(left + (column - 0.5) * cell - spot.x), math.abs(top + (row - 0.5) * cell - spot.y)) - spot.half - cell
						if far <= reach - spot.half then visit((row - 1) * columns + column, far) end
					end
				end
			end
			local sum, cells = 0, 0
			around(spot.half, function(i) if coast[i] > 0 then sum += height[i]; cells += 1 end end)
			if cells > 0 then table.insert(pads, { around = around, half = spot.half, level = sum / cells }) end
		end
	end
	for _, pad in pads do
		pad.around(pad.half + PAD_SKIRT, function(i, far)
			local share = 1 - math.clamp(far / PAD_SKIRT, 0, 1)
			if coast[i] > 0 then height[i] += (pad.level - height[i]) * share * share * (3 - 2 * share) end
		end)
	end
	for _, pad in pads do
		pad.around(pad.half, function(i, far) if coast[i] > 0 and far <= 0 then height[i] = pad.level end end)
	end
	pause()

	local land: Land = {
		columns = columns, rows = rows, left = left, top = top, minX = minX, minY = minY, maxX = maxX, maxY = maxY,
		provinces = names, province = owner, coast = coast, border = border, height = height, road = table.create(count, false), scenery = {}, camps = camps, spots = spots, tracks = {},
	}

	local random = Random.new(20261216)
	local function put(model: string, x: number, y: number, scale: number)
		table.insert(land.scenery, { model = model, x = x, y = y, turn = random:NextNumber(0, math.pi * 2), scale = scale })
	end
	local function sample(field: { number }, x: number, y: number): number
		local i = Shape.CellAt(land, x, y)
		return if i then field[i] else 0
	end
	-- Mountains: largest first, close together so they read as a range. `size` is the model's half width in map units.
	local peaks: { { x: number, y: number, size: number, model: string, home: number } } = {}
	local kinds = { "MountainRidge", "MountainPeak", "MountainTwin" }
	local ends: { { Point } } = {}
	for index, info in infos do
		ends[index] = {}
		for _, leg in legs do
			for _, stop in { leg.a, leg.b } do
				if stop.x > info.x1 - 60 and stop.x < info.x2 + 60 and stop.y > info.y1 - 60 and stop.y < info.y2 + 60 then table.insert(ends[index], stop) end
			end
		end
	end
	-- `open` says whether a mountain of this size may stand at a spot, as far as tracks are concerned.
	local function raise(index: number, sizes: { number }, tries: number, open: (number, number, number, number) -> boolean)
		local info = infos[index]
		local camp = camps[info.id]
		for order, size in sizes do
			local bestX, bestY, bestScore = 0, 0, -math.huge
			for _ = 1, tries do
				local x, y = random:NextNumber(info.x1, info.x2), random:NextNumber(info.y1, info.y2)
				local i = Shape.CellAt(land, x, y)
				if not i or owner[i] ~= index or border[i] < size * 0.2 or coast[i] < size * 0.5 then continue end
				if math.sqrt((x - camp.x) ^ 2 + (y - camp.y) ^ 2) < size * FOOT + 8 then continue end
				if not open(x, y, size, i) then continue end
				local near = math.huge
				for _, peak in peaks do
					near = math.min(near, math.sqrt((x - peak.x) ^ 2 + (y - peak.y) ^ 2) / (size + peak.size))
				end
				if near < 0.48 then continue end
				local free = true
				for _, beside in spots do
					for _, spot in beside do
						if math.sqrt((x - spot.x) ^ 2 + (y - spot.y) ^ 2) < size * 0.6 + spot.half * 1.1 then free = false end
					end
				end
				if not free then continue end
				-- The first peak of all has nothing to stand beside.
				local score = if near == math.huge then 0 else -math.abs(near - 0.6)
				if score > bestScore then bestX, bestY, bestScore = x, y, score end
			end
			if bestScore > -math.huge then
				table.insert(peaks, { x = bestX, y = bestY, size = size, model = kinds[(index + order) % 3 + 1], home = index })
			end
			pause()
		end
	end
	for index, info in infos do
		if info.terrain ~= "Mountain" then continue end
		raise(index, RANGE, 200, function(x, y, size)
			if roadDistance(x, y) < size * 0.5 then return false end
			for _, stop in ends[index] do
				if math.sqrt((x - stop.x) ^ 2 + (y - stop.y) ^ 2) < size * FOOT + SIDE_CLEARANCE + 2 then return false end
			end
			return true
		end)
	end

	land.tracks = Tracks.Lay(legs, left, top, columns * cell, rows * cell, function(x, y)
		local i = Shape.CellAt(land, x, y)
		if not i or coast[i] <= 0 then return 120 end
		-- Uneven ground, so a track across open land still wanders a little.
		local price = 1.3 + 0.6 * math.noise(x / 19, y / 19, 9.4)
		if coast[i] < 8 then price += 1 end
		-- Worth going around when the way around is short. Otherwise the mountain gives way, below.
		local deepest = 0
		for _, peak in peaks do
			deepest = math.max(deepest, peak.size * FOOT + SIDE_CLEARANCE - math.sqrt((x - peak.x) ^ 2 + (y - peak.y) ^ 2))
		end
		if deepest > 0 then price += 0.4 + deepest * 0.06 end
		for _, spot in spots[names[owner[i]]] do
			local past = math.max(math.abs(x - spot.x), math.abs(y - spot.y)) - spot.half - SIDE_CLEARANCE
			if past < 1 - SIDE_CLEARANCE then price += Tracks.Blocked elseif past < 0 then price += 4 elseif past < 2 then price += 0.5 end
		end
		return price
	end, pause)
	-- Everywhere someone may ride or walk, so that nothing is put there.
	local ridden = {}
	local clear = table.create(count, false)
	local function keepClear(x: number, y: number)
		local i = Shape.CellAt(land, x, y)
		if i then clear[i] = true end
		table.insert(ridden, { x = x, y = y })
	end
	for _, track in land.tracks do
		for _, point in track.points do
			keepClear(point.x, point.y)
			local i = Shape.CellAt(land, point.x, point.y)
			if i and coast[i] > 5 then land.road[i] = true; land.road[i + 1] = true end
		end
	end
	for _, info in infos do
		local camp = camps[info.id]
		for step = 0, 20 do keepClear(info.cx + (camp.x - info.cx) * step / 20, info.cy + (camp.y - info.cy) * step / 20) end
	end
	pause()
	local toTrack = distances(columns, rows, function(i) return clear[i] end, pause)
	-- A mountain a track couldn't get around gives way.
	for index = #peaks, 1, -1 do
		local peak = peaks[index]
		local room = math.huge
		for _, point in ridden do room = math.min(room, (point.x - peak.x) ^ 2 + (point.y - peak.y) ^ 2) end
		peak.size = math.min(peak.size, (math.sqrt(room) - SIDE_CLEARANCE) / FOOT)
		if peak.size < SMALLEST then table.remove(peaks, index) end
		pause()
	end
	-- Then the range fills in again beside the tracks.
	for index, info in infos do
		if info.terrain ~= "Mountain" then continue end
		local missing = #RANGE
		for _, peak in peaks do if peak.home == index then missing -= 1 end end
		raise(index, table.move(RANGE, #RANGE - missing + 1 - math.min(3, #RANGE - missing), #RANGE, 1, {}), 200, function(_, _, size, i)
			-- The field overstates slanted distances a little.
			return toTrack[i] * 0.92 - cell > size * FOOT + SIDE_CLEARANCE
		end)
	end
	for _, peak in peaks do put(peak.model, peak.x, peak.y, peak.size * Shape.StudsPerUnit) end
	pause()
	local DENSITY = { Plain = -0.36, Forest = 0.08, Mountain = -0.16 }
	for row = 1, rows do
		for column = 1, columns do
			local i = (row - 1) * columns + column
			if coast[i] < 5 then continue end
			local x, y = left + (column - 0.5) * cell, top + (row - 0.5) * cell
			local info = infos[owner[i]]
			local groves = math.noise(x / 34, y / 34, 11.5) + 0.35 * math.noise(x / 11, y / 11, 7.7)
			local chance = groves + DENSITY[info.terrain]
			local tree = chance > 0 and random:NextNumber() < 0.5
			local rock = not tree and random:NextNumber() < (if info.terrain == "Mountain" then 0.012 else 0.002)
			if not tree and not rock then continue end
			x += random:NextNumber(-0.9, 0.9); y += random:NextNumber(-0.9, 0.9)
			if toTrack[i] < TREE_CLEARANCE + cell then continue end
			local camp = camps[info.id]
			if math.abs(x - camp.x) < 19 and math.abs(y - camp.y) < 9 then continue end
			local blocked = false
			for _, spot in spots[info.id] do
				if math.max(math.abs(x - spot.x), math.abs(y - spot.y)) < spot.half + 1.5 then blocked = true; break end
			end
			for _, peak in peaks do
				if (x - peak.x) ^ 2 + (y - peak.y) ^ 2 < (peak.size * 0.72) ^ 2 then blocked = true; break end
			end
			if blocked then continue end
			if rock then
				put(if random:NextNumber() < 0.6 then "RockFlat" else "RockTall", x, y, random:NextNumber(0.8, 2))
				continue
			end
			-- Pines in the high country, broad trees in the lowlands, mixed where they meet.
			local pine = random:NextNumber() < (if info.terrain == "Mountain" then 0.95 elseif info.terrain == "Forest" then 0.5 + math.noise(x / 60, y / 60, 2) else 0.12)
			local model = if pine then (if random:NextNumber() < 0.65 then "PineTall" else "PineShort") else (if random:NextNumber() < 0.7 then "OakBroad" else "OakGold")
			put(model, x, y, random:NextNumber(1.2, 1.9))
		end
		if row % 32 == 0 then pause() end
	end
	return land
end

function Shape.CellAt(land: Land, x: number, y: number): number?
	local column = math.floor((x - land.left) / Shape.CellUnits) + 1
	local row = math.floor((y - land.top) / Shape.CellUnits) + 1
	if column < 1 or row < 1 or column > land.columns or row > land.rows then return nil end
	return (row - 1) * land.columns + column
end

function Shape.ProvinceAt(land: Land, x: number, y: number): string?
	local i = Shape.CellAt(land, x, y)
	local index = if i then land.province[i] else 0
	return if index > 0 then land.provinces[index] else nil
end

-- Ground height in studs, smooth between cells.
function Shape.HeightAt(land: Land, x: number, y: number): number
	local u, v = (x - land.left) / Shape.CellUnits - 0.5, (y - land.top) / Shape.CellUnits - 0.5
	local column, row = math.floor(u), math.floor(v)
	if column < 0 or row < 0 or column > land.columns - 2 or row > land.rows - 2 then return Shape.SeaFloor end
	u -= column; v -= row
	local i = row * land.columns + column + 1
	local h = land.height
	return SURFACE + (h[i] * (1 - u) + h[i + 1] * u) * (1 - v) + (h[i + land.columns] * (1 - u) + h[i + land.columns + 1] * u) * v
end

-- A ship's way between two shores, clear of every coast. Like a track, only for the eye.
function Shape.Lane(land: Land, a: Point, b: Point, pause: () -> ()): Tracks.Track
	local function toCoast(x: number, y: number): number
		local i = Shape.CellAt(land, x, y)
		return if i then -land.coast[i] else SHIP_ROOM
	end
	local size = Shape.CellUnits
	local lane = Tracks.Lay({ { a = a, b = b, shore = false } }, land.left, land.top, land.columns * size, land.rows * size, function(x, y)
		local far = toCoast(x, y)
		return if far < SHIP_CLEARANCE then Tracks.Blocked + (SHIP_CLEARANCE - far) * 4 else 1 + math.max(0, SHIP_ROOM - far) * 0.25
	end, pause)[1]
	return Tracks.Trim(lane, function(x, y) return toCoast(x, y) >= SHIP_CLEARANCE * 1.5 end)
end

-- A map point in the world, standing on the ground or floating on the sea.
function Shape.ToWorld(land: Land, x: number, y: number): Vector3
	return Shape.Origin + Vector3.new(x * Shape.StudsPerUnit, math.max(0, Shape.HeightAt(land, x, y)), y * Shape.StudsPerUnit)
end

function Shape.ToMap(position: Vector3): (number, number)
	local from = position - Shape.Origin
	return from.X / Shape.StudsPerUnit, from.Z / Shape.StudsPerUnit
end

return Shape
