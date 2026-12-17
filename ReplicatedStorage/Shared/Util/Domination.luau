--!strict
-- Pure public-count calculation; no match authority or private statistics.
local RulerWeight = require(script.Parent.RulerWeight)
local Domination = {}

-- `share` replaces the map's own part of the land needed, for matches that ask for less near the end.
function Domination.Evaluate(map: any, rulers: { any }, ownership: { any }, share: number?): any
	local config = map.victory
	assert(config and config.type == "Domination", "Map must configure Domination victory")
	local percent = share or config.territoryControlPercent
	assert(typeof(percent) == "number" and percent == percent and percent > 0 and percent <= 1, "Invalid domination threshold")
	local conquerable, total = {}, 0
	for _, territory in map.territories do
		if territory.conquerable ~= false then conquerable[territory.id] = true; total += 1 end
	end
	assert(total > 0, "Map needs conquerable territory")
	local byId, thirds, counts = {}, {}, {}
	for _, ruler in rulers do byId[ruler.rulerId] = ruler end
	for _, land in ownership do
		local owner = byId[land.ownerRulerId]
		local root = owner and byId[owner.rootRulerId]
		if conquerable[land.territoryId] and root and root.independent then thirds[root.rulerId] = (thirds[root.rulerId] or 0) + RulerWeight.Thirds(owner) end
	end
	for id, sum in thirds do counts[id] = RulerWeight.FromThirds(sum) end
	local required = math.ceil(total * percent)
	local candidates = {}
	for id, count in counts do
		if count >= required and not byId[id].isAI then table.insert(candidates, { rootId = id, controlled = count }) end
	end
	-- The biggest wins. A tie wins nothing: play goes on until one pulls ahead.
	table.sort(candidates, function(a, b) return if a.controlled ~= b.controlled then a.controlled > b.controlled else a.rootId < b.rootId end)
	local tied = candidates[2] ~= nil and candidates[2].controlled == candidates[1].controlled
	return { total = total, required = required, threshold = percent, counts = counts, winner = if tied then nil else candidates[1] }
end

return Domination
