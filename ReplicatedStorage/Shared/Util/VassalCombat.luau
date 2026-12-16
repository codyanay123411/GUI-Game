--!strict
-- Pure hierarchy modifiers. Call with authoritative relationships at resolution.
local Config = require(script.Parent.Parent.Config.MilitaryConfig)
local RulerWeight = require(script.Parent.RulerWeight)
local VassalCombat = {}

-- Vassals counted in players: an AI lord is one third.
local function weigh(vassalIds: { string }, rulers: { any }): number
	local byId, thirds = {}, 0
	for _, ruler in rulers do byId[ruler.rulerId] = ruler end
	for _, id in vassalIds do thirds += RulerWeight.Thirds(byId[id]) end
	return RulerWeight.FromThirds(thirds)
end

-- Two decimals only when needed: "10" or "9.33".
local function percent(value: number): string
	return (string.gsub(string.format("%.2f", value * 100), "%.?0+$", ""))
end

function VassalCombat.Bonuses(rulerId: string, rulers: { any }): any
	local me, liege = nil, nil
	for _, ruler in rulers do
		if ruler.rulerId == rulerId then me = ruler; break end
	end
	if me and me.liegeId ~= "" then
		for _, ruler in rulers do
			if ruler.rulerId == me.liegeId then liege = ruler; break end
		end
	end
	local ownCount = if me then weigh(me.vassalIds, rulers) else 0
	return {
		subjectBonus = if liege then Config.SubjectCombatBase + Config.SubjectCombatPerLiegeSubject * weigh(liege.vassalIds, rulers) else 0,
		personalDefenseBonus = Config.PersonalDefensePerSubject * ownCount,
	}
end

function VassalCombat.Multiplier(bonuses: any, defending: boolean, personallyOwned: boolean): number
	return (1 + bonuses.subjectBonus) * (1 + (if defending and personallyOwned then bonuses.personalDefenseBonus else 0))
end

function VassalCombat.Describe(bonuses: any): string
	local lines = {}
	if bonuses.subjectBonus ~= 0 then table.insert(lines, "Vassal bonus: +" .. percent(bonuses.subjectBonus) .. "% combat") end
	if bonuses.personalDefenseBonus ~= 0 then table.insert(lines, "Defending your own land: +" .. percent(bonuses.personalDefenseBonus) .. "%") end
	return table.concat(lines, "\n")
end

return VassalCombat
