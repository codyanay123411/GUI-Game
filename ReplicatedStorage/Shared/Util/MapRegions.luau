--!strict
-- Named groups of provinces, authored with the map. A region is held when one ruler and the
-- vassals below them own all of it; the lowest such ruler in the chain holds it.
-- Pure: the server's payout and every screen use the same answer.
local MapRegions = {}

type Point = { x: number, y: number }
type Lookup = (string) -> string?
export type Region = { id: string, displayName: string, provinces: { string } }

function MapRegions.Validate(mapDef: any)
	local known, taken, seen = {}, {}, {}
	for _, province in mapDef.territories do known[province.id] = true end
	for _, region in mapDef.regions or {} do
		assert(typeof(region.id) == "string" and not seen[region.id], "Regions need unique IDs")
		seen[region.id] = true
		assert(typeof(region.displayName) == "string" and region.displayName ~= "", region.id .. " needs a name")
		assert(#region.provinces >= 2, region.id .. " needs at least 2 provinces")
		for _, id in region.provinces do
			assert(known[id], region.id .. " lists missing province " .. tostring(id))
			assert(not taken[id], tostring(id) .. " is in two regions")
			taken[id] = true
		end
	end
end

function MapRegions.ForProvince(mapDef: any, provinceId: string): Region?
	for _, region in mapDef.regions or {} do
		if table.find(region.provinces, provinceId) then return region end
	end
	return nil
end

-- Every island as one big region. Whoever holds it is named after it, but it pays nothing.
function MapRegions.Islands(mapDef: any): { Region }
	local list, byName = {}, {}
	for _, province in mapDef.territories do
		local name = province.island
		if not name then continue end
		if not byName[name] then
			byName[name] = { id = "island:" .. name, displayName = name, provinces = {} }
			table.insert(list, byName[name])
		end
		table.insert(byName[name].provinces, province.id)
	end
	return list
end

local function parent(id: string, liegeOf: Lookup): string?
	local liege = liegeOf(id)
	return if liege == "" then nil else liege
end

-- Whether `ownerId` is this ruler or someone below them.
local function within(ownerId: string?, rulerId: string, liegeOf: Lookup): boolean
	local seen = {}
	local cursor = ownerId
	while cursor and cursor ~= "" and not seen[cursor] do
		if cursor == rulerId then return true end
		seen[cursor] = true
		cursor = parent(cursor, liegeOf)
	end
	return false
end

function MapRegions.Count(region: Region, rulerId: string, ownerOf: Lookup, liegeOf: Lookup): number
	local count = 0
	for _, id in region.provinces do
		if within(ownerOf(id), rulerId, liegeOf) then count += 1 end
	end
	return count
end

function MapRegions.Holder(region: Region, ownerOf: Lookup, liegeOf: Lookup): string?
	local seen = {}
	local cursor = ownerOf(region.provinces[1])
	while cursor and cursor ~= "" and not seen[cursor] do
		if MapRegions.Count(region, cursor, ownerOf, liegeOf) == #region.provinces then return cursor end
		seen[cursor] = true
		cursor = parent(cursor, liegeOf)
	end
	return nil
end

-- The region's outer edges. Provinces share exact corners, so an edge used twice is inside it.
function MapRegions.Outline(mapDef: any, region: Region): { { a: Point, b: Point } }
	local edges, uses = {}, {}
	local function key(a: Point, b: Point): string return a.x .. "," .. a.y .. ">" .. b.x .. "," .. b.y end
	for _, province in mapDef.territories do
		if not table.find(region.provinces, province.id) then continue end
		for i, a in province.polygon do
			local b = province.polygon[i % #province.polygon + 1]
			uses[key(a, b)] = true
			table.insert(edges, { a = a, b = b })
		end
	end
	local outer = {}
	for _, edge in edges do
		if not uses[key(edge.b, edge.a)] then table.insert(outer, edge) end
	end
	return outer
end

return MapRegions
