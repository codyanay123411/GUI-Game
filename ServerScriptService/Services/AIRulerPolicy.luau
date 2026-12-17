--!strict
-- What an AI ruler buys next. Pure: the service supplies the facts and does the buying.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuildingConfig = require(ReplicatedStorage.Shared.Config.BuildingConfig)
local Buildings = require(ReplicatedStorage.Shared.Util.BuildingPolicy)
local Policy = {}

export type Province = { id: string, levels: { [string]: number }, damaged: { [string]: boolean } }
-- `here`: the province they are in, if any. They finish a step there before riding on.
export type Facts = { growing: boolean, troops: number, limit: number, here: string?, provinces: { Province } }
export type Goal = { action: "Repair" | "Purchase" | "Recruit", building: string?, provinceId: string, price: number }

-- Each step is finished in every province before the next one starts. No Towns, so their army limit stays at the start value;
-- one Castle level, because more made matches much harder to win in simulation.
local STEPS = table.freeze({ { "Farm", 2 }, { "Recruit", 0 }, { "Castle", 1 }, { "Farm", 5 } })

function Policy.Goal(facts: Facts): Goal?
	if #facts.provinces == 0 then return nil end
	-- Work where they stand comes first, then the cheapest.
	local function nearer(price: number, id: string, best: Goal?): boolean
		if not best then return true end
		if (id == facts.here) ~= (best.provinceId == facts.here) then return id == facts.here end
		return price < best.price
	end
	local repair: Goal? = nil
	for _, province in facts.provinces do
		for _, kind in { "Farm", "Castle", "Town" } do
			local price = if province.damaged[kind] then Buildings.RepairCost(kind, province.levels[kind] or 0) else nil
			if price and nearer(price, province.id, repair) then repair = { action = "Repair", building = kind, provinceId = province.id, price = price } end
		end
	end
	if repair then return repair end
	local recruit: Goal? = nil
	if facts.limit - facts.troops >= BuildingConfig.RecruitBatchTroops then
		for _, province in facts.provinces do
			local price = Buildings.PriceTenths(province.levels.Town or 0) / 10
			-- Troops are only worth a ride where they are cheaper.
			if not recruit or price < recruit.price or (price == recruit.price and province.id == facts.here) then recruit = { action = "Recruit", provinceId = province.id, price = price } end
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
			if price and nearer(price, province.id, best) then best = { action = "Purchase", building = kind, provinceId = province.id, price = price } end
		end
		if best then return best end
	end
	return nil
end

return Policy
