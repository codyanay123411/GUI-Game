--!strict
-- The campaign map's land, worked out from map data alone: heights, coast, provinces and scenery spots.
-- Pure, and the same on every machine, so land, clicks and anything standing on it always agree.
-- A new map gets its own land from its polygons; nothing here names a province.
local Geometry = require(script.Parent.MapGeometry)
local Layout = require(script.Parent.BuildingMarkerLayout)
local Looks = require(script.Parent.Parent.Config.SettlementLooks)
local Shape = {}

Shape.StudsPerUnit = 2
-- One terrain voxel (4 studs) covers this many map units.
Shape.CellUnits = 2
-- Well away from where Roblox characters stand. A multiple of the voxel size.
Shape.Origin = Vector3.new(6000, 0, 0)
Shape.SeaFloor = -14
-- Roblox draws terrain half a voxel above its fill.
local SURFACE = 2
local MARGIN_CELLS = 32
local ROAD_CLEARANCE = 4
-- Level ground around a building eases back into the hills over this many map units.
local PAD_SKIRT = 8
-- How to fit a province's buildings, best first: model size, gap between buildings, and room to its border.
local FITS = { { 1, 5, 5 }, { 1, 3, 4 }, { 1, 1, 3 }, { 0.9, 3, 3 }, { 0.8, 2, 3 }, { 0.7, 2, 3 }, { 0.6, 1, 2 }, { 0.5, 1, 2 } }

type Point = { x: number, y: number }
export type Scenery = { model: string, x: number, y: number, turn: number, scale: number }
-- Where a building stands: its middle, half its width in map units, and the size of its models.
export type Spot = { x: number, y: number, half: number, scale: number }
export type Land = {
	columns: number, rows: number, left: number, top: number,
	minX: number, minY: number, maxX: number, maxY: number,
	provinces: { string }, province: { number }, coast: { number }, border: { number }, height: { number }, road: { boolean },
	scenery: { Scenery }, camps: { [string]: Point }, spots: { [string]: { [string]: Spot } },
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
local function spotsFor(info: any, roads: { { a: Point, b: Point } }): { [string]: Spot }
	local polygon = info.polygon
	local track: { Point } = {}
	for _, line in roads do
		local dx, dy = line.b.x - line.a.x, line.b.y - line.a.y
		local steps = math.ceil(math.max(math.abs(dx), math.abs(dy)) / 2)
		for step = 0, steps do
			local x, y = line.a.x + dx * step / steps, line.a.y + dy * step / steps
			if x > info.x1 and x < info.x2 and y > info.y1 and y < info.y2 then table.insert(track, { x = x, y = y }) end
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
						if math.max(math.abs(point.x - place.x), math.abs(point.y - place.y)) < half + 1.5 then clear = false; break end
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
			local score = math.min(edgeDistance(info.polygon, x, y), 14) + 2 * math.min(free, 8) - radius * 0.35 - 4 * math.sin(angle)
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

local ROUGHNESS = { Plain = 3.5, Forest = 5, Mountain = 9 }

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
		local x1, y1, x2, y2 = Geometry.PolygonBounds(province.polygon)
		local cx, cy = Geometry.Centroid(province.polygon)
		local ax, ay, unit = Layout.Anchor(province.polygon)
		names[index] = province.id
		infos[index] = { polygon = province.polygon, terrain = province.terrain, x1 = x1, y1 = y1, x2 = x2, y2 = y2,
			cx = cx, cy = cy, ax = ax, ay = ay, unit = unit, id = province.id }
	end
	pause()

	-- Rulers ride straight from middle to middle; nothing tall may stand in their way.
	local roads = {}
	local byId: { [string]: any } = {}
	for _, info in infos do byId[info.id] = info end
	for _, province in map.territories do
		for _, other in province.adjacentIds do
			if province.id < other then
				local a, b = byId[province.id], byId[other]
				table.insert(roads, { a = { x = a.cx, y = a.cy }, b = { x = b.cx, y = b.cy } })
			end
		end
	end
	local function roadDistance(x: number, y: number): number
		local best = math.huge
		for _, line in roads do best = math.min(best, segmentDistance(x, y, line.a, line.b)) end
		return best
	end
	local spots: { [string]: { [string]: Spot } }, camps: { [string]: Point } = {}, {}
	for _, info in infos do
		spots[info.id] = spotsFor(info, roads)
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
		provinces = names, province = owner, coast = coast, border = border, height = height, road = table.create(count, false), scenery = {}, camps = camps, spots = spots,
	}
	for _, line in roads do
		local length = math.sqrt((line.b.x - line.a.x) ^ 2 + (line.b.y - line.a.y) ^ 2)
		for step = 0, math.ceil(length) do
			local t = math.min(1, step / length)
			local x, y = line.a.x + (line.b.x - line.a.x) * t, line.a.y + (line.b.y - line.a.y) * t
			local bend = 3 * math.sin(t * math.pi)
			x += math.noise(x / 17, y / 17, 9.4) * bend; y += math.noise(x / 17, y / 17, 12.8) * bend
			local i = Shape.CellAt(land, x, y)
			if i and coast[i] > 5 then land.road[i] = true; land.road[i + 1] = true end
		end
	end
	pause()

	local random = Random.new(20261216)
	local function put(model: string, x: number, y: number, scale: number)
		table.insert(land.scenery, { model = model, x = x, y = y, turn = random:NextNumber(0, math.pi * 2), scale = scale })
	end
	local function sample(field: { number }, x: number, y: number): number
		local i = Shape.CellAt(land, x, y)
		return if i then field[i] else 0
	end
	-- Mountains: largest first, close together so they read as a range. `size` is the model's half width in map units.
	local peaks = {}
	local kinds = { "MountainRidge", "MountainPeak", "MountainTwin" }
	for index, info in infos do
		local wanted = if info.terrain == "Mountain" then { 34, 30, 26, 22, 19, 16, 14, 12, 11, 10 } else {}
		for order, size in wanted do
			local bestX, bestY, bestScore = 0, 0, -math.huge
			for _ = 1, 200 do
				local x, y = random:NextNumber(info.x1, info.x2), random:NextNumber(info.y1, info.y2)
				local i = Shape.CellAt(land, x, y)
				if not i or owner[i] ~= index or border[i] < size * 0.2 or coast[i] < size * 0.5 then continue end
				local camp = camps[info.id]
				if math.sqrt((x - camp.x) ^ 2 + (y - camp.y) ^ 2) < size * 0.55 + 8 then continue end
				if roadDistance(x, y) < size * 0.5 then continue end
				local free = true
				for _, beside in spots do
					for _, spot in beside do
						if math.sqrt((x - spot.x) ^ 2 + (y - spot.y) ^ 2) < size * 0.6 + spot.half * 1.1 then free = false end
					end
				end
				if not free then continue end
				local near = math.huge
				for _, peak in peaks do
					near = math.min(near, math.sqrt((x - peak.x) ^ 2 + (y - peak.y) ^ 2) / (size + peak.size))
				end
				if near < 0.48 then continue end
				-- The first peak of all has nothing to stand beside.
				local score = if near == math.huge then 0 else -math.abs(near - 0.6)
				if score > bestScore then bestX, bestY, bestScore = x, y, score end
			end
			if bestScore > -math.huge then
				table.insert(peaks, { x = bestX, y = bestY, size = size })
				put(kinds[(index + order) % 3 + 1], bestX, bestY, size * Shape.StudsPerUnit)
			end
		end
		pause()
	end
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
			if roadDistance(x, y) < ROAD_CLEARANCE then continue end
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

-- A map point in the world, standing on the ground or floating on the sea.
function Shape.ToWorld(land: Land, x: number, y: number): Vector3
	return Shape.Origin + Vector3.new(x * Shape.StudsPerUnit, math.max(0, Shape.HeightAt(land, x, y)), y * Shape.StudsPerUnit)
end

function Shape.ToMap(position: Vector3): (number, number)
	local from = position - Shape.Origin
	return from.X / Shape.StudsPerUnit, from.Z / Shape.StudsPerUnit
end

return Shape
