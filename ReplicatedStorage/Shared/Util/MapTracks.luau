--!strict
-- The campaign map's tracks: every way a ruler can ride, led around mountains and buildings.
-- The server times each ride along a straight line. A track bends that line for the eye only:
-- the same share of the way, at the same moment, so nobody arrives sooner or later.
local TravelPath = require(script.Parent.TravelPath)
local MilitaryConfig = require(script.Parent.Parent.Config.MilitaryConfig)
local Tracks = {}

export type Point = { x: number, y: number }
-- `points` run from `a` to `b`; `along` is the length ridden at each of them.
export type Track = { a: Point, b: Point, points: { Point }, along: { number }, length: number }
export type Leg = { a: Point, b: Point, shore: boolean }

local NODE = 4
local SPACING = 1
-- How much corners are rounded, roundest first. Less when rounding would cut through something of this cost or more.
local SMOOTHING = { 14, 6, 2, 0 }
Tracks.Blocked = 60
-- Joining a track that is already there is cheaper than making a new one beside it.
local SHARED = 0.85

local function apart(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

-- Every ride the travel rules allow on this map: between neighbors, and down to each shore ships leave from.
function Tracks.Legs(map: any, pause: () -> ()): { Leg }
	local graph = TravelPath.Build(map, 1)
	while TravelPath.AddNextSea(graph, map, MilitaryConfig) do pause() end
	local legs: { Leg } = {}
	for _, province in map.territories do
		local center = graph.centers[province.id]
		for _, id in province.adjacentIds do
			if province.id < id then table.insert(legs, { a = center, b = graph.centers[id], shore = false }) end
		end
		local shores: { Point } = {}
		for _, link in graph.links[province.id] do
			if not link.stops[2] then continue end
			local shore = link.stops[1]
			local known = false
			for _, other in shores do if apart(other, shore) < 0.01 then known = true; break end end
			if not known then table.insert(shores, { x = shore.x, y = shore.y }) end
		end
		for _, shore in shores do table.insert(legs, { a = center, b = shore, shore = true }) end
	end
	return legs
end

local function measure(a: Point, b: Point, points: { Point }): Track
	local along, length = { 0 }, 0
	for index = 2, #points do
		length += apart(points[index - 1], points[index])
		along[index] = length
	end
	return { a = a, b = b, points = points, along = along, length = length }
end

-- The same track without the ends that aren't clear, such as a ship's first moments against the shore.
function Tracks.Trim(track: Track, isClear: (number, number) -> boolean): Track
	local points = track.points
	local first, last, most = 1, #points, #points // 3
	while first < most and not isClear(points[first].x, points[first].y) do first += 1 end
	while last > #points - most and not isClear(points[last].x, points[last].y) do last -= 1 end
	if last <= first then return track end
	return measure(track.a, track.b, table.move(points, first, last, 1, {}))
end

-- Evenly spaced points with the corners rounded off. The ends never move.
local function smooth(rough: { Point }, rounds: number): { Point }
	local line = measure(rough[1], rough[#rough], rough)
	local count = math.max(2, math.ceil(line.length / SPACING))
	local points: { Point } = {}
	local index = 1
	for step = 0, count do
		local want = line.length * step / count
		while index < #rough - 1 and line.along[index + 1] < want do index += 1 end
		local from, to = rough[index], rough[index + 1]
		local share = math.clamp((want - line.along[index]) / math.max(1e-6, line.along[index + 1] - line.along[index]), 0, 1)
		points[step + 1] = { x = from.x + (to.x - from.x) * share, y = from.y + (to.y - from.y) * share }
	end
	for _ = 1, rounds do
		local last = points[1]
		for i = 2, #points - 1 do
			local here, next = points[i], points[i + 1]
			points[i] = { x = (last.x + here.x * 2 + next.x) / 4, y = (last.y + here.y * 2 + next.y) / 4 }
			last = here
		end
	end
	return points
end

-- The cheapest way for each leg, shortest legs first. `cost` is 1 for open ground and more for anything in the way,
-- never endless, so every leg gets a track whatever the map looks like.
function Tracks.Lay(legs: { Leg }, left: number, top: number, width: number, depth: number, cost: (number, number) -> number, pause: () -> ()): { Track }
	local columns, rows = math.ceil(width / NODE), math.ceil(depth / NODE)
	local price: { [number]: number } = {}
	local worn: { [number]: boolean } = {}
	local function priceAt(node: number): number
		local known = price[node]
		if not known then
			known = math.max(1, cost(left + ((node - 1) % columns + 0.5) * NODE, top + (math.floor((node - 1) / columns) + 0.5) * NODE))
			price[node] = known
		end
		return if worn[node] then known * SHARED else known
	end
	local function nodeAt(point: Point): number
		local column = math.clamp(math.floor((point.x - left) / NODE), 0, columns - 1)
		local row = math.clamp(math.floor((point.y - top) / NODE), 0, rows - 1)
		return row * columns + column + 1
	end

	local order = table.create(#legs, 0)
	for index in legs do order[index] = index end
	table.sort(order, function(one, two)
		local a, b = apart(legs[one].a, legs[one].b), apart(legs[two].a, legs[two].b)
		return if a ~= b then a < b else one < two
	end)

	local tracks: { Track } = {}
	for _, index in order do
		local leg = legs[index]
		local start, goal = nodeAt(leg.a), nodeAt(leg.b)
		local goalColumn, goalRow = (goal - 1) % columns, math.floor((goal - 1) / columns)
		local function guess(node: number): number
			return math.sqrt(((node - 1) % columns - goalColumn) ^ 2 + (math.floor((node - 1) / columns) - goalRow) ^ 2) * SHARED
		end
		local best: { [number]: number }, from: { [number]: number }, closed: { [number]: boolean } = { [start] = 0 }, {}, {}
		local heap: { number }, rank: { number } = { start }, { guess(start) }
		local function push(node: number, value: number)
			local at = #heap + 1
			while at > 1 do
				local parent = at // 2
				if rank[parent] <= value then break end
				heap[at], rank[at] = heap[parent], rank[parent]
				at = parent
			end
			heap[at], rank[at] = node, value
		end
		local function pop(): number
			local first = heap[1]
			local node, value = table.remove(heap) :: number, table.remove(rank) :: number
			local size, at = #heap, 1
			if size == 0 then return first end
			while true do
				local child = at * 2
				if child > size then break end
				if child < size and rank[child + 1] < rank[child] then child += 1 end
				if rank[child] >= value then break end
				heap[at], rank[at] = heap[child], rank[child]
				at = child
			end
			heap[at], rank[at] = node, value
			return first
		end
		local visited = 0
		while #heap > 0 do
			local node = pop()
			if node == goal then break end
			if closed[node] then continue end
			closed[node] = true
			visited += 1
			if visited % 200 == 0 then pause() end
			local column, row = (node - 1) % columns, (node - 1) // columns
			for stepRow = -1, 1 do
				for stepColumn = -1, 1 do
					if stepRow == 0 and stepColumn == 0 then continue end
					if column + stepColumn < 0 or column + stepColumn >= columns or row + stepRow < 0 or row + stepRow >= rows then continue end
					local beside = node + stepRow * columns + stepColumn
					if closed[beside] then continue end
					local far = if stepRow ~= 0 and stepColumn ~= 0 then 1.4142 else 1
					local total = best[node] + far * (priceAt(node) + priceAt(beside)) / 2
					if best[beside] == nil or total < best[beside] then
						best[beside] = total; from[beside] = node
						push(beside, total + guess(beside))
					end
				end
			end
		end
		local rough: { Point } = { leg.b }
		local node: number? = from[goal]
		while node and node ~= start do
			table.insert(rough, { x = left + ((node - 1) % columns + 0.5) * NODE, y = top + ((node - 1) // columns + 0.5) * NODE })
			worn[node] = true
			node = from[node]
		end
		table.insert(rough, leg.a)
		for i = 1, #rough // 2 do rough[i], rough[#rough + 1 - i] = rough[#rough + 1 - i], rough[i] end
		local points: { Point }, fewest = rough, math.huge
		for _, rounds in SMOOTHING do
			local tried, cuts = smooth(rough, rounds), 0
			for _, point in tried do if cost(point.x, point.y) >= Tracks.Blocked then cuts += 1 end end
			if cuts < fewest then points, fewest = tried, cuts end
			if cuts == 0 then break end
		end
		tracks[index] = measure(leg.a, leg.b, points)
		pause()
	end
	return tracks
end

local function onLine(track: Track, x: number, y: number): (number, number)
	local dx, dy = track.b.x - track.a.x, track.b.y - track.a.y
	local share = math.clamp(((x - track.a.x) * dx + (y - track.a.y) * dy) / math.max(1e-6, dx * dx + dy * dy), 0, 1)
	return share, math.sqrt((x - track.a.x - dx * share) ^ 2 + (y - track.a.y - dy * share) ^ 2)
end

-- The track for one leg of a trip. Every leg on land ends at one of a track's ends, but after turning around
-- it can begin anywhere along the way. Nothing at sea.
function Tracks.For(tracks: { Track }, from: Point, to: Point): Track?
	local found: Track?, nearest = nil, 0.5
	for _, track in tracks do
		if apart(track.a, to) > 0.05 and apart(track.b, to) > 0.05 then continue end
		local _, off = onLine(track, from.x, from.y)
		if off < nearest then found, nearest = track, off end
	end
	return found
end

-- Where someone at this point of the straight line is on the track.
function Tracks.At(track: Track, x: number, y: number): (number, number)
	local share = onLine(track, x, y)
	local want = share * track.length
	local low, high = 1, #track.points
	while high - low > 1 do
		local middle = (low + high) // 2
		if track.along[middle] <= want then low = middle else high = middle end
	end
	local from, to = track.points[low], track.points[high]
	local part = math.clamp((want - track.along[low]) / math.max(1e-6, track.along[high] - track.along[low]), 0, 1)
	return from.x + (to.x - from.x) * part, from.y + (to.y - from.y) * part
end

return Tracks
