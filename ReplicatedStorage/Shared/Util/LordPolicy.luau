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

return Policy
