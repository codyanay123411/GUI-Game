--!strict
-- What an AI ruler buys next. Pure: the service supplies the facts and does the buying.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuildingConfig = require(ReplicatedStorage.Shared.Config.BuildingConfig)
local Buildings = require(ReplicatedStorage.Shared.Util.BuildingPolicy)
local Policy = {}

export type Province = { id: string, levels: { [string]: number }, damaged: { [string]: boolean } }
export type Facts = { growing: boolean, troops: number, limit: number, provinces: { Province } }
export type Goal = { action: "Repair" | "Purchase" | "Recruit", building: string?, provinceId: string, price: number }

-- Each step is finished in every province before the next one starts. No Towns, so their army limit stays at the start value;
-- one Castle level, because more made matches much harder to win in simulation.
local STEPS = table.freeze({ { "Farm", 2 }, { "Recruit", 0 }, { "Castle", 1 }, { "Farm", 5 } })

function Policy.Goal(facts: Facts): Goal?
	if #facts.provinces == 0 then return nil end
	local repair: Goal? = nil
	for _, province in facts.provinces do
		for _, kind in { "Farm", "Castle", "Town" } do
			local price = if province.damaged[kind] then Buildings.RepairCost(kind, province.levels[kind] or 0) else nil
			if price and (not repair or price < repair.price) then repair = { action = "Repair", building = kind, provinceId = province.id, price = price } end
		end
	end
	if repair then return repair end
	local recruit: Goal? = nil
	if facts.limit - facts.troops >= BuildingConfig.RecruitBatchTroops then
		for _, province in facts.provinces do
			local price = Buildings.PriceTenths(province.levels.Town or 0) / 10
			if not recruit or price < recruit.price then recruit = { action = "Recruit", provinceId = province.id, price = price } end
		end
	end
	-- An army wins land, and land pays better than farms.
	if facts.growing and recruit then return recruit end
	for _, step in STEPS do
		local kind, level = step[1] :: string, step[2] :: number
		if kind == "Recruit" then
			if recruit then return recruit end
			continue
		end
		local best: Goal? = nil
		for _, province in facts.provinces do
			local has = province.levels[kind] or 0
			local price = if has < level then (BuildingConfig :: any)[kind .. "Costs"][has + 1] else nil
			if price and (not best or price < best.price) then best = { action = "Purchase", building = kind, provinceId = province.id, price = price } end
		end
		if best then return best end
	end
	return nil
end

return Policy
