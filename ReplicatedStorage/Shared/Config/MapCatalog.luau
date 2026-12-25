--!strict
-- Every map a host can pick, and the one this match uses. TerritoryMapService chooses it on the server; the MapId
-- attribute tells every screen. Everything asks Current, so a new map only has to be listed here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = {}

local maps: { any } = { require(script.Parent.ValePrototypeMap) }
-- Studio only: TestMaps puts this folder there before anything asks. The published game never has it.
local testing = ReplicatedStorage:FindFirstChild("TestMaps")
if testing then
	for _, module in testing:GetChildren() do table.insert(maps, require(module) :: any) end
end
local byId: { [string]: any } = {}
for _, map in maps do byId[map.mapId] = map end

function Catalog.Get(mapId: any): any return byId[mapId] end
function Catalog.List(): { any }
	local list = table.clone(maps)
	table.sort(list, function(a, b) return a.displayName < b.displayName end)
	return list
end
-- What a host's settings start with.
function Catalog.GetDefault(): any return maps[1] end

-- The map of the match on this server.
function Catalog.Current(): any
	return byId[ReplicatedStorage:GetAttribute("MapId")] or maps[1]
end
-- Told each time that changes, between matches.
function Catalog.OnChanged(callback: () -> ()): RBXScriptConnection
	return ReplicatedStorage:GetAttributeChangedSignal("MapId"):Connect(callback)
end
-- Every province's name by its ID, on whichever map is current.
local names: { [any]: { [string]: string } } = {}
Catalog.Names = (setmetatable({}, { __index = function(_, id)
	local map = Catalog.Current()
	local known = names[map]
	if not known then
		known = {}
		for _, province in map.territories do known[province.id] = province.displayName end
		names[map] = known
	end
	return known[id]
end }) :: any) :: { [string]: string }

return Catalog
