--!strict
local Config = require(script.Parent.Parent.Config.BuildingConfig)
local Policy = {}
function Policy.Income(level: number): number
	return Config.FarmIncome[level] or 0
end
function Policy.Check(level: number, expected: any, revision: number, expectedRevision: any, owned: boolean, ended: boolean, gold: number, costs: any?): (boolean, string, number)
	if ended then return false, "Match ended", 0 end
	if not owned then return false, "You don't own this province", 0 end
	if expected ~= level or expectedRevision ~= revision then return false, "This province changed. Try again.", 0 end
	local cost = (costs or Config.FarmCosts)[level + 1]
	if not cost then return false, "Max level", 0 end
	if gold < cost then return false, string.format("Need %g more gold", cost - gold), cost end
	return true, "Explicit purchase required", cost
end
return Policy
