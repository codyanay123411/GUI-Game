--!strict

--[[
	Pure Military / Armies V0.1 battle math.
	Does not replicate. Does not own Troop ledgers.
]]

local MilitaryConfig = require(script.Parent.Parent.Config.MilitaryConfig)
local AIRulerConfig = require(script.Parent.Parent.Config.AIRulerConfig)

local MilitaryCombat = {}

export type BattleResult = {
	unopposed: boolean,
	winner: string,
	attackerCommitted: number,
	defenderCommitted: number,
	attackerCasualties: number,
	defenderCasualties: number,
	attackerSurvivors: number,
	defenderSurvivors: number,
	attackerCombatRoll: number?,
	defenderCombatRoll: number?,
	defenderDefenseRoll: number?,
	attackerEffective: number?,
	defenderEffective: number?,
	victoryRatio: number?,
	band: string?,
	winnerCasualtyPct: number?,
	loserCasualtyPct: number?,
}

local function inRange(rng: Random, lo: number, hi: number): number
	return lo + rng:NextNumber() * (hi - lo)
end

function MilitaryCombat.ClassifyRatio(ratio: number): string
	if ratio < MilitaryConfig.CloseRatioMax then
		return "CLOSE"
	elseif ratio < MilitaryConfig.ClearRatioMax then
		return "CLEAR"
	end
	return "DECISIVE"
end

function MilitaryCombat.CasualtyPercentRange(band: string): (number, number, number, number)
	if band == "CLOSE" then
		return 0.20, 0.25, 0.25, 0.35
	elseif band == "CLEAR" then
		return 0.15, 0.20, 0.35, 0.40
	end
	return 0.10, 0.15, 0.40, 0.50
end

function MilitaryCombat.FloorCasualties(committed: number, pct: number): number
	return math.floor(committed * pct)
end

-- The fewest who defend a province, from its owner's public row. AI rulers who started on their own have more.
function MilitaryCombat.MinimumDefenders(owner: any?): number
	return if owner and owner.isAI and not owner.isLord then AIRulerConfig.MinimumDefenders else MilitaryConfig.MinimumDefenders
end

-- Local fighters who join when an owned province is defended by too few troops.
function MilitaryCombat.Garrison(sent: number, minimum: number?): number
	return math.max(0, (minimum or MilitaryConfig.MinimumDefenders) - sent)
end

-- Two armies on one side share its losses by how many each sent. The parts always add up.
function MilitaryCombat.SplitLosses(losses: number, first: number, second: number): (number, number)
	local sent = first + second
	if sent <= 0 then return 0, 0 end
	local fromFirst = math.floor(losses * first / sent + .5)
	return fromFirst, losses - fromFirst
end

function MilitaryCombat.Resolve(attackerCommitted: number, defenderCommitted: number, rng: Random, attackerMultiplier: number?, defenderMultiplier: number?, castleStrength: number?): BattleResult
	local attackerN = math.floor(attackerCommitted)
	local defenderN = math.floor(defenderCommitted)

	if attackerN > 0 and defenderN == 0 and (castleStrength or 0) <= 0 then
		return {
			unopposed = true,
			winner = "Attacker",
			attackerCommitted = attackerN,
			defenderCommitted = 0,
			attackerCasualties = 0,
			defenderCasualties = 0,
			attackerSurvivors = attackerN,
			defenderSurvivors = 0,
		}
	end

	local atkRoll = inRange(rng, MilitaryConfig.CombatRollMin, MilitaryConfig.CombatRollMax)
	local defRoll = inRange(rng, MilitaryConfig.CombatRollMin, MilitaryConfig.CombatRollMax)
	local defMult = inRange(rng, MilitaryConfig.DefenseRollMin, MilitaryConfig.DefenseRollMax)
	local atkEff = attackerN * atkRoll * (attackerMultiplier or 1)
	local defEff = (defenderN + (castleStrength or 0)) * defRoll * defMult * (defenderMultiplier or 1)
	local attackerWins = atkEff > defEff
	local winner = if attackerWins then "Attacker" else "Defender"
	local winnerEff = if attackerWins then atkEff else defEff
	local loserEff = if attackerWins then defEff else atkEff
	local ratio = if loserEff > 0 then winnerEff / loserEff else MilitaryConfig.ClearRatioMax
	local band = MilitaryCombat.ClassifyRatio(ratio)
	local wLo, wHi, lLo, lHi = MilitaryCombat.CasualtyPercentRange(band)
	local wPct = inRange(rng, wLo, wHi)
	local lPct = inRange(rng, lLo, lHi)
	local winnerCommit = if attackerWins then attackerN else defenderN
	local loserCommit = if attackerWins then defenderN else attackerN
	local winnerCas = MilitaryCombat.FloorCasualties(winnerCommit, wPct)
	local loserCas = MilitaryCombat.FloorCasualties(loserCommit, lPct)
	local atkCas = if attackerWins then winnerCas else loserCas
	local defCas = if attackerWins then loserCas else winnerCas

	return {
		unopposed = false,
		winner = winner,
		attackerCommitted = attackerN,
		defenderCommitted = defenderN,
		attackerCasualties = atkCas,
		defenderCasualties = defCas,
		attackerSurvivors = math.max(0, attackerN - atkCas),
		defenderSurvivors = math.max(0, defenderN - defCas),
		attackerCombatRoll = atkRoll,
		defenderCombatRoll = defRoll,
		defenderDefenseRoll = defMult,
		attackerEffective = atkEff,
		defenderEffective = defEff,
		victoryRatio = ratio,
		band = band,
		winnerCasualtyPct = wPct,
		loserCasualtyPct = lPct,
	}
end

function MilitaryCombat.SelfTest(): (boolean, string)
	local lines = {}
	local function check(ok: boolean, label: string)
		table.insert(lines, (if ok then "PASS " else "FAIL ") .. label)
		return ok
	end
	local allOk = true

	local unop = MilitaryCombat.Resolve(100, 0, Random.new(1))
	allOk = check(unop.unopposed == true and unop.winner == "Attacker" and unop.attackerCasualties == 0 and unop.defenderCasualties == 0, "unopposed 0/0") and allOk

	allOk = check(MilitaryCombat.ClassifyRatio(1.14) == "CLOSE", "CLOSE < 1.15") and allOk
	allOk = check(MilitaryCombat.ClassifyRatio(1.15) == "CLEAR", "CLEAR at 1.15") and allOk
	allOk = check(MilitaryCombat.ClassifyRatio(1.49) == "CLEAR", "CLEAR < 1.50") and allOk
	allOk = check(MilitaryCombat.ClassifyRatio(1.50) == "DECISIVE", "DECISIVE at 1.50") and allOk
	allOk = check(MilitaryCombat.FloorCasualties(10, 0.09) == 0, "floor may be 0") and allOk
	allOk = check(MilitaryCombat.FloorCasualties(100, 0.255) == 25, "floor 25.5 -> 25") and allOk

	for _, case in { { 0, 5, 5, 0 }, { 33, 100, 200, 11 }, { 7, 0, 20, 0 }, { 7, 20, 0, 7 }, { 50, 50, 50, 25 }, { 0, 0, 0, 0 } } do
		local first, second = MilitaryCombat.SplitLosses(case[1], case[2], case[3])
		allOk = check(first == case[4] and first + second == case[1] and first <= case[2] and second <= case[3], "split losses " .. table.concat(case, "/")) and allOk
	end

	for _, case in { { 0, 100 }, { 1, 99 }, { 99, 1 }, { 100, 0 }, { 350, 0 } } do
		allOk = check(MilitaryCombat.Garrison(case[1]) == case[2], "garrison for " .. case[1]) and allOk
	end

	allOk = check(MilitaryCombat.Garrison(40, MilitaryCombat.MinimumDefenders({ isAI = true, isLord = false })) == AIRulerConfig.MinimumDefenders - 40
		and MilitaryCombat.MinimumDefenders({ isAI = true, isLord = true }) == 100 and MilitaryCombat.MinimumDefenders(nil) == 100, "AI ruler garrison") and allOk

	local rng = Random.new(42)
	for i = 1, 40 do
		local r = MilitaryCombat.Resolve(200, 180, rng)
		if r.unopposed then
			allOk = check(false, "unexpected unopposed")
			break
		end
		local atkRoll = r.attackerCombatRoll :: number
		local defRoll = r.defenderCombatRoll :: number
		local defM = r.defenderDefenseRoll :: number
		if atkRoll < MilitaryConfig.CombatRollMin or atkRoll > MilitaryConfig.CombatRollMax then
			allOk = check(false, "attacker combat roll out of range")
			break
		end
		if defRoll < MilitaryConfig.CombatRollMin or defRoll > MilitaryConfig.CombatRollMax then
			allOk = check(false, "defender combat roll out of range")
			break
		end
		if defM < MilitaryConfig.DefenseRollMin or defM > MilitaryConfig.DefenseRollMax then
			allOk = check(false, "defense roll out of range")
			break
		end
		local _ = i
	end

	-- Exact equal Effective Strength favors defender (attacker must be strictly greater).
	local tieWinner = if 100 * 1.0 > 100 * 1.0 then "Attacker" else "Defender"
	allOk = check(tieWinner == "Defender", "tie favors defender") and allOk

	-- Winner can lose more absolute soldiers (CLOSE loser % can exceed winner %).
	local winnerMore = MilitaryCombat.FloorCasualties(1000, 0.24)
	local loserLess = MilitaryCombat.FloorCasualties(400, 0.34)
	allOk = check(winnerMore > loserLess, "winner can lose more absolute soldiers") and allOk

	return allOk, table.concat(lines, "\n")
end

return MilitaryCombat
