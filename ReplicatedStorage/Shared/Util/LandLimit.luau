--!strict
-- How many provinces a ruler can run themselves, and which of theirs earn gold.
-- The payout and every screen use this, so they can't disagree.
local Config = require(script.Parent.Parent.Config.EconomyConfig)
local LandLimit = {}

export type Row = { id: string, gold: number }

function LandLimit.Limit(rank: number, mapProvinces: number): number
	return math.max(Config.LandLimitMinimum, math.ceil(mapProvinces * (Config.LandLimitRatios[rank] or Config.LandLimitRatios[1])))
end

-- The best-paying provinces count first; the rest earn nothing.
function LandLimit.Split(rows: { Row }, limit: number): ({ [string]: boolean }, number)
	local sorted = table.clone(rows)
	table.sort(sorted, function(a, b)
		if a.gold ~= b.gold then return a.gold > b.gold end
		return a.id < b.id
	end)
	local paying, total = {}, 0
	for index = 1, math.min(limit, #sorted) do
		paying[sorted[index].id] = true
		total += sorted[index].gold
	end
	return paying, total
end

return LandLimit
