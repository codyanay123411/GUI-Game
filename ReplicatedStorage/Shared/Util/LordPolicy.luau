--!strict
-- Appointment rules shared by the server's decision and the player's preview.
local Config = require(script.Parent.Parent.Config.LordConfig)
local BuildingConfig = require(script.Parent.Parent.Config.BuildingConfig)
local Buildings = require(script.Parent.BuildingPolicy)
local Policy = {}

-- How much of the most they could hold; 0 is allowed.
Policy.TroopStops = table.freeze({ 0, 25, 50, 75, 100 })

export type Facts = {
	ended: boolean,
	owned: boolean,
	holdings: number,
	capital: boolean,
	contested: boolean,
	sailing: boolean,
}

-- Why this province can't be given to a lord, or nil when it can.
function Policy.Reason(facts: Facts): string?
	if facts.ended then return "The match is over." end
	if not facts.owned then return "You don't own this province." end
	if facts.capital then return "You can't give away your Capital." end
	if facts.holdings < 2 then return "You must keep at least one province." end
	if facts.contested then return "This province is under attack." end
	if facts.sailing then return "Your ships are still sailing from here." end
	return nil
end

function Policy.ArmyLimit(townLevels: { number }): number
	local batch = BuildingConfig.RecruitBatchTroops
	return math.floor(Buildings.Capacity(townLevels) / Config.ArmyLimitDivisor / batch) * batch
end

-- Most troops a ruler can leave with a new lord of one province.
function Policy.MaxTroops(available: number, townLevel: number): number
	return math.max(0, math.min(math.floor(available), Policy.ArmyLimit({ townLevel })))
end

function Policy.LoyaltyWord(loyalty: number): string
	if loyalty >= Config.Loyalty.LoyalFrom then return "Loyal" end
	return if loyalty >= Config.Loyalty.UneasyFrom then "Uneasy" else "Disloyal"
end

-- Change per minute.
function Policy.LoyaltyDrift(near: boolean, outnumbered: boolean): number
	return (if near then Config.Loyalty.NearPerMinute else Config.Loyalty.AwayPerMinute)
		+ (if outnumbered then Config.Loyalty.OutnumberedPerMinute else 0)
end

-- The one thing that matters most right now.
function Policy.LoyaltyReason(near: boolean, outnumbered: boolean): string
	if not near then return "You haven't been near in a while" end
	return if outnumbered then "Your lords' armies outnumber yours" else "You've been near lately"
end

export type GoalFacts = {
	threatened: boolean,
	troops: number,
	limit: number,
	levels: { [string]: number },
	damaged: { [string]: boolean },
}
export type Goal = { action: "Repair" | "Build" | "Recruit", building: string?, level: number?, price: number }

local THREATENED = { "Castle", "Town", "Farm" }
local SAFE = { "Farm", "Castle", "Town" }

-- The one thing a lord wants next. They save for it and never skip ahead.
function Policy.Goal(facts: GoalFacts): Goal?
	local order = if facts.threatened then THREATENED else SAFE
	for _, kind in order do
		if facts.damaged[kind] then
			local price = Buildings.RepairCost(kind, facts.levels[kind] or 0)
			if price then return { action = "Repair", building = kind, price = price } end
		end
	end
	local full = facts.limit - facts.troops < BuildingConfig.RecruitBatchTroops
	local town = if facts.damaged.Town then 0 else facts.levels.Town or 0
	local recruit: Goal = { action = "Recruit", price = Buildings.PriceTenths(town) / 10 }
	if facts.threatened and not full then return recruit end
	for _, kind in order do
		-- A bigger army limit is worth nothing until the army is full.
		if kind == "Town" and not full then return recruit end
		local level = (facts.levels[kind] or 0) + 1
		local price = (BuildingConfig :: any)[kind .. "Costs"][level]
		if price then return { action = "Build", building = kind, level = level, price = price } end
	end
	return if full then nil else recruit
end

function Policy.GoalText(goal: Goal?): string
	if not goal then return "Everything is built" end
	if goal.action == "Recruit" then return "Recruiting troops" end
	if goal.action == "Repair" then return "Saving to repair the " .. goal.building :: string end
	return string.format("Saving for %s level %d", goal.building :: string, goal.level :: number)
end

return Policy
