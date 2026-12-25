--!strict
-- Trips between provinces: ride from neighbor to neighbor, sail between islands.
-- Pure geometry and time. RulerTravelService decides who may go where.
local Geometry = require(script.Parent.MapGeometry)
local Routes = require(script.Parent.NavalRoutes)
local Path = {}

export type Point = { x: number, y: number }
-- `seconds` is the time since setting out. `sea` and `turns` describe the leg that ends here;
-- `turns` lists the provinces a ruler on that leg can still head for.
export type Stop = { x: number, y: number, seconds: number, sea: boolean, turns: { string } }
type Link = { to: string, seconds: number, stops: { Stop } }
export type Graph = { speed: number, centers: { [string]: Point }, links: { [string]: { Link } }, pending: { { string } } }
type Start = { id: string, stops: { Stop } }

local function distance(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

local function link(graph: Graph, from: string, to: string, stops: { Stop })
	local total = 0
	for _, stop in stops do total += stop.seconds end
	table.insert(graph.links[from], { to = to, seconds = total, stops = stops })
end

-- In a link, each stop's `seconds` is the length of its own leg. Find adds them up.
local function ride(graph: Graph, from: Point, to: Point, turns: { string }): Stop
	return { x = to.x, y = to.y, seconds = distance(from, to) / graph.speed, sea = false, turns = turns }
end

function Path.Build(map: any, landSpeed: number): Graph
	assert(landSpeed > 0 and landSpeed < math.huge, "Invalid land speed")
	local graph: Graph = { speed = landSpeed, centers = {}, links = {}, pending = {} }
	local byId = {}
	for _, province in map.territories do
		local x, y = Geometry.Centroid(province.polygon)
		graph.centers[province.id] = { x = x, y = y }
		graph.links[province.id] = {}
		byId[province.id] = province
	end
	for _, province in map.territories do
		for _, id in province.adjacentIds do
			link(graph, province.id, id, { ride(graph, graph.centers[province.id], graph.centers[id], { province.id, id }) })
		end
	end
	local island: { [string]: number } = {}
	for index, province in map.territories do
		if island[province.id] then continue end
		local open = { province.id }
		island[province.id] = index
		while #open > 0 do
			for _, id in byId[table.remove(open) :: string].adjacentIds do
				if not island[id] then island[id] = index; table.insert(open, id) end
			end
		end
	end
	for index, a in map.territories do
		for other = index + 1, #map.territories do
			local b = map.territories[other]
			if island[a.id] ~= island[b.id] then table.insert(graph.pending, { a.id, b.id }) end
		end
	end
	return graph
end

-- Finding a sea route is slow, so the caller spreads these out. Returns false when none are left.
function Path.AddNextSea(graph: Graph, map: any, navalConfig: any): boolean
	local pair = table.remove(graph.pending)
	if not pair then return false end
	local a, b = pair[1], pair[2]
	local route = Routes.Find(map, a, b)
	if route then
		local seconds = Routes.TravelSeconds(route, navalConfig)
		local function sail(from: string, to: string, departure: Point, landing: Point)
			link(graph, from, to, {
				ride(graph, graph.centers[from], departure, { from }),
				{ x = landing.x, y = landing.y, seconds = seconds, sea = true, turns = {} },
				ride(graph, landing, graph.centers[to], { to }),
			})
		end
		sail(a, b, route.from, route.to)
		sail(b, a, route.to, route.from)
	end
	return true
end

-- The same roads and crossings at another riding speed. Every sea route must be in place first.
function Path.AtSpeed(graph: Graph, landSpeed: number): Graph
	assert(#graph.pending == 0, "Sea routes are still loading")
	assert(landSpeed > 0 and landSpeed < math.huge, "Invalid land speed")
	local copy: Graph = { speed = landSpeed, centers = graph.centers, links = {}, pending = {} }
	for from, links in graph.links do
		copy.links[from] = {}
		for _, item in links do
			local stops = {}
			for _, stop in item.stops do
				local changed = table.clone(stop)
				if not stop.sea then changed.seconds *= graph.speed / landSpeed end
				table.insert(stops, changed)
			end
			link(copy, from, item.to, stops)
		end
	end
	return copy
end

function Path.Standing(graph: Graph, id: string): (Point, { Start })
	return graph.centers[id], { { id = id, stops = {} } }
end

-- Where a trip is now, and the index of the stop it is heading for.
function Path.At(stops: { Stop }, elapsed: number): (number, number, number)
	for index = 2, #stops do
		local from, to = stops[index - 1], stops[index]
		if elapsed < to.seconds then
			local share = math.clamp((elapsed - from.seconds) / (to.seconds - from.seconds), 0, 1)
			return from.x + (to.x - from.x) * share, from.y + (to.y - from.y) * share, index
		end
	end
	local last = stops[#stops]
	return last.x, last.y, #stops
end

function Path.IsSailing(stops: { Stop }, elapsed: number): boolean
	local _, _, index = Path.At(stops, elapsed)
	return stops[index].sea and elapsed < stops[index].seconds
end

-- Changing your mind on land. No starts means the ruler can't turn right now.
function Path.Turning(graph: Graph, stops: { Stop }, elapsed: number): (Point, { Start })
	local x, y, index = Path.At(stops, elapsed)
	local here, starts = { x = x, y = y }, {}
	for _, id in stops[index].turns do
		table.insert(starts, { id = id, stops = { ride(graph, here, graph.centers[id], stops[index].turns) } })
	end
	return here, starts
end

-- The fastest trip, as points with the time each is reached. The first point is the origin.
function Path.Find(graph: Graph, origin: Point, starts: { Start }, targetId: string): { Stop }?
	local best: { [string]: number } = {}
	local cameBy: { [string]: { from: string?, stops: { Stop } } } = {}
	local open: { [string]: boolean } = {}
	for _, start in starts do
		local seconds = 0
		for _, stop in start.stops do seconds += stop.seconds end
		if best[start.id] == nil or seconds < best[start.id] then
			best[start.id] = seconds; cameBy[start.id] = { from = nil, stops = start.stops }; open[start.id] = true
		end
	end
	while true do
		local current: string? = nil
		for id in open do
			-- Equal times go by name, so the same trip always takes the same road.
			if not current or best[id] < best[current] or (best[id] == best[current] and id < current) then current = id end
		end
		if not current then return nil end
		if current == targetId then break end
		open[current] = nil
		for _, next in graph.links[current] do
			local seconds = best[current] + next.seconds
			if best[next.to] == nil or seconds < best[next.to] then
				best[next.to] = seconds; cameBy[next.to] = { from = current, stops = next.stops }; open[next.to] = true
			end
		end
	end
	local parts, id = {}, targetId :: string?
	while id do
		table.insert(parts, 1, cameBy[id].stops)
		id = cameBy[id].from
	end
	local seconds = 0
	local trip: { Stop } = { { x = origin.x, y = origin.y, seconds = 0, sea = false, turns = {} } }
	for _, stops in parts do
		for _, stop in stops do
			seconds += stop.seconds
			table.insert(trip, { x = stop.x, y = stop.y, seconds = seconds, sea = stop.sea, turns = stop.turns })
		end
	end
	return trip
end

return Path
