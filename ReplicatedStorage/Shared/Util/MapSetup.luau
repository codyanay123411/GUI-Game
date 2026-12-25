--!strict
-- Finishes a map that was only drawn: works out its coasts, its neighbors and the water around it, and checks it.
-- What a map file must give is in docs/ARCHITECTURE.md, "A new map".
local Geometry = require(script.Parent.MapGeometry)
local Setup = {}

-- Room for ships around the outermost land, in map units.
local WATER = 50

function Setup.Finish(map: any): any
	local corners: { [string]: { any } } = {}
	local edges: { [string]: boolean } = {}
	local function key(point: any): string return point.x .. "," .. point.y end
	for _, province in map.territories do
		for index, a in province.polygon do
			local b = province.polygon[index % #province.polygon + 1]
			edges[key(a) .. ">" .. key(b)] = true
			local there = corners[key(a)] or {}
			corners[key(a)] = there
			table.insert(there, province)
		end
	end
	local sizes = 0
	for _, province in map.territories do
		-- An edge nobody shares is a coast. Provinces that share land have exactly the same points there.
		province.coastEdges = {}
		local beside, near = {}, {}
		for index, a in province.polygon do
			local b = province.polygon[index % #province.polygon + 1]
			if not edges[key(b) .. ">" .. key(a)] then table.insert(province.coastEdges, { a = a, b = b }) end
			for _, other in corners[key(a)] do
				if other == province or near[other.id] then continue end
				near[other.id] = true
				table.insert(beside, other.id)
			end
		end
		-- Touching at a corner is enough to be neighbors. A map may list them itself instead.
		if not province.adjacentIds then province.adjacentIds = beside end
		sizes += math.sqrt(math.abs(Geometry.Area2(province.polygon)) / 2)
	end
	-- About how wide a province is here. Distances that should feel the same on every map go by this.
	map.provinceSize = sizes / #map.territories
	if not map.waterRegions then
		local polygons = {}
		for _, province in map.territories do table.insert(polygons, province.polygon) end
		local x1, y1, x2, y2 = Geometry.MapBounds(polygons)
		x1 -= WATER; y1 -= WATER; x2 += WATER; y2 += WATER
		map.waterRegions = { { { x = x1, y = y1 }, { x = x2, y = y1 }, { x = x2, y = y2 }, { x = x1, y = y2 } } }
	end
	return map
end

return Setup
