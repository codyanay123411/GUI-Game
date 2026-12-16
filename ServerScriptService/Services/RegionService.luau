--!strict

-- Who holds each region and island, for how long, and the name that gives them.
-- Holders always come from current land and liege links; only "since when" is stored.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Shared.Config.EconomyConfig)
local MapRegions = require(ReplicatedStorage.Shared.Util.MapRegions)
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local MatchState = require(script.Parent.MatchState)

local RegionService = {}

local started = false
local queued = false
local turn = 0
local held: { [string]: { rulerId: string, since: number } } = {}
local told: { [string]: string } = {} -- Holders at the last announcement.

local function holders(places: { MapRegions.Region }): { [string]: string }
	local lieges, result = {}, {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do lieges[ruler.rulerId] = ruler.liegeId end
	local function liegeOf(id: string): string? return lieges[id] end
	for _, place in places do
		local holder = MapRegions.Holder(place, Territory.GetOwnerRulerId, liegeOf)
		if holder then result[place.id] = holder end
	end
	return result
end

-- Regions only; islands pay nothing.
function RegionService.GetHolders(): { [string]: string }
	return holders(Territory.GetMapDefinition().regions or {})
end

-- An island names its holder before any region does; after that, the one held longest.
local function refresh()
	if MatchState.IsEnded() or MatchState.IsResetting() then return end
	turn += 1
	local names: { [string]: string } = {}
	local function name(places: { MapRegions.Region })
		local now = holders(places)
		local oldest: { [string]: number } = {}
		local found: { [string]: string } = {}
		for _, place in places do
			local holder, record = now[place.id], held[place.id]
			if not holder then held[place.id] = nil; continue end
			if not record or record.rulerId ~= holder then
				record = { rulerId = holder, since = turn }
				held[place.id] = record
			end
			if not oldest[holder] or record.since < oldest[holder] then
				oldest[holder], found[holder] = record.since, place.displayName
			end
		end
		for rulerId, place in found do if not names[rulerId] then names[rulerId] = place end end
	end
	local mapDef = Territory.GetMapDefinition()
	name(MapRegions.Islands(mapDef))
	name(mapDef.regions or {})
	Hierarchy.SetPlaceNames(names)
end

-- Waits until the current change is complete: a capture moves land first, then the beaten ruler.
local function queueRefresh()
	if queued then return end
	queued = true
	task.defer(function() queued = false; refresh() end)
end

-- Called with each payout, so this follows the battle result instead of covering it.
function RegionService.Announce(notice: (Player, string) -> ())
	refresh()
	local mapDef = Territory.GetMapDefinition()
	local regions, islands = mapDef.regions or {}, MapRegions.Islands(mapDef)
	local now = holders(regions)
	for id, holder in holders(islands) do now[id] = holder end
	local rulers = {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do rulers[ruler.rulerId] = ruler end
	for _, player in Players:GetPlayers() do
		local me = rulers[Hierarchy.GetRulerIdForUserId(player.UserId) or ""]
		if not me then continue end
		local lines = {}
		for _, island in islands do
			local holder = now[island.id]
			if holder == told[island.id] then continue end
			if holder == me.rulerId then
				table.insert(lines, "You hold all of " .. island.displayName .. "."
					.. (if me.placeName == island.displayName then " You're now " .. me.titleName .. " of " .. island.displayName .. "." else ""))
			else
				if told[island.id] == me.rulerId then table.insert(lines, "You no longer hold all of " .. island.displayName .. ".") end
				if holder and rulers[holder] then table.insert(lines, rulers[holder].displayName .. " holds all of " .. island.displayName .. ".") end
			end
		end
		for _, region in regions do
			local had, has = told[region.id] == me.rulerId, now[region.id] == me.rulerId
			if has and not had then
				table.insert(lines, string.format("You hold all of %s: +%d gold per minute.", region.displayName, EconomyConfig.RegionGoldPerMinute))
			elseif had and not has then
				table.insert(lines, string.format("You no longer hold all of %s.", region.displayName))
			end
		end
		if #lines > 0 then notice(player, table.concat(lines, "\n")) end
	end
	told = now
end

function RegionService.Start()
	if started then return end
	started = true
	Territory.OwnershipChanged:Connect(queueRefresh)
	Hierarchy.StateChanged:Connect(queueRefresh)
	queueRefresh()
end

function RegionService.ResetMatch()
	assert(MatchState.IsResetting())
	held, told, turn = {}, {}, 0
end

return RegionService
