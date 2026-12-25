--!strict

--[[
	Military / Armies V0.1 — Troops, commitments, battle, casualties.

	Does not SetOwner. Does not declare wars.
	Feeds WarfareService.ApplyMilitaryOutcome after presentation.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local MilitaryConfig = require(ReplicatedStorage.Shared.Config.MilitaryConfig)
local MilitaryCombat = require(ReplicatedStorage.Shared.Util.MilitaryCombat)
local VassalCombat = require(ReplicatedStorage.Shared.Util.VassalCombat)
local Hierarchy = require(ServerScriptService.Services.PoliticalHierarchyService)
local Territory = require(ServerScriptService.Services.TerritoryMapService)
local Economy = require(ServerScriptService.Services.EconomyService)
local Warfare = require(ServerScriptService.Services.WarfareService)
local Travel = require(ServerScriptService.Services.RulerTravelService)
local Diplomacy = require(ServerScriptService.Services.DiplomacyService)
local Domain = require(ReplicatedStorage.Shared.Util.PoliticalDomain)

local MatchState = require(script.Parent.MatchState)
local Sight = require(script.Parent.SightService)
local Neutral = require(script.Parent.NeutralDefenseService)
local Buildings = require(script.Parent.BuildingService)
local BuildingPolicy = require(ReplicatedStorage.Shared.Util.BuildingPolicy)
local BuildingConfig = require(ReplicatedStorage.Shared.Config.BuildingConfig)
local RecruitmentPolicy = require(ReplicatedStorage.Shared.Util.RecruitmentPolicy)
local MilitaryService = {}

type SideState = {
	intended: number?,
	interacted: boolean,
	locked: boolean,
	lockedAmount: number?,
}

-- An ally from outside the realm who joined one side: the first to send troops.
type Helper = { rulerId: string, side: SideState }
-- Someone who could be that ally, whom they are allied with, and the side they would join.
type Friend = { allyId: string, role: string }

type Engagement = {
	warId: string,
	attackerRootId: string,
	defenderRootId: string,
	targetTerritoryId: string,
	startedAt: number,
	attacker: SideState,
	defender: SideState,
	-- The vassal who holds the land, when that is not the defending ruler.
	holderId: string?,
	holder: SideState?,
	-- One helper for each side, by "Attacker" or "Defender".
	helpers: { [string]: Helper },
	friends: { [string]: Friend },
	-- Where they are, as last seen.
	friendsSeen: string?,
	-- Local fighters who joined at resolution. Never part of any ruler's army.
	garrison: number?,
	mechanicallyResolved: boolean,
	presentationUntil: number?,
	battle: MilitaryCombat.BattleResult?,
	attackerStrengthMultiplier: number?,
	defenderStrengthMultiplier: number?,
	concluded: boolean,
	travel: any?,
	entry: any?,
	resolvedAt: number?,
	castleSupport: number?,
	castleStrength: number?,
	castleAllocated: boolean?,
	-- Which defenders are there, as last seen.
	presence: string?,
	nextTransportCheck: number?,
	targetKind: string,
	targetRevision: number,
	-- The attacker sent this army and isn't with it. Its survivors have to walk home.
	sent: boolean?,
}

local started = false
local totalByRuler: { [string]: number } = {}
local councilTotalChanged: ((string) -> ())? = nil
function MilitaryService.SetCouncilTotalChanged(callback: (string) -> ())
	assert(councilTotalChanged == nil, "Council troop observer already installed")
	councilTotalChanged = callback
end
-- Told once when owned land is held, with what every ruler who could send troops sent.
local heldObserver: ((string, { [string]: number }) -> ())? = nil
function MilitaryService.SetHeldObserver(callback: (string, { [string]: number }) -> ())
	assert(heldObserver == nil, "Held observer already installed")
	heldObserver = callback
end
local function notifyTotal(rulerId: string)
	if councilTotalChanged then councilTotalChanged(rulerId) end
end

function MilitaryService.GetTotalTroops(rulerId: string): number
	return totalByRuler[rulerId] or 0
end
local reserved: { [string]: { [string]: number } } = {} -- warId -> rulerId -> amount
local engagements: { [string]: Engagement } = {}
local supports: { [string]: { { rulerId: string, amount: number } } } = {}
local clientIntent: RemoteEvent
local serverPush: RemoteEvent
local debugSnapshot: StringValue?
local rngSeed: number? = nil
local diagEnabled = false

local function now(): number
	return workspace:GetServerTimeNow()
end

local function diag(...)
	if diagEnabled then
		print("[Military:diag]", ...)
	end
end

local function findRuler(rulerId: string): any?
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId == rulerId then
			return ruler
		end
	end
	return nil
end

local function minimumDefenders(eng: any): number
	local owner = Territory.GetOwnerRulerId(eng.targetTerritoryId)
	return MilitaryCombat.MinimumDefenders(if owner then findRuler(owner) else nil)
end

local function territoryName(territoryId: string): string
	for _, t in Territory.GetMapDefinition().territories do
		if t.id == territoryId then
			if typeof(t.displayName) == "string" and t.displayName ~= "" then
				return t.displayName
			end
			return territoryId
		end
	end
	return territoryId
end

local function ensurePool(rulerId: string)
	if totalByRuler[rulerId] == nil then
		totalByRuler[rulerId] = MilitaryConfig.StartingTroops
		notifyTotal(rulerId)
	end
end

local function committedTotal(rulerId: string): number
	local sum = 0
	for _, byRuler in reserved do
		local n = byRuler[rulerId]
		if typeof(n) == "number" then
			sum += n
		end
	end
	for _, guards in supports do for _, support in guards do if support.rulerId == rulerId then sum += support.amount end end end
	return sum
end

local function availableOf(rulerId: string): number
	local total = totalByRuler[rulerId]
	if typeof(total) ~= "number" then
		return 0
	end
	return total - committedTotal(rulerId)
end

local function setReserved(warId: string, rulerId: string, amount: number)
	local row = reserved[warId]
	if row == nil then
		row = {}
		reserved[warId] = row
	end
	if amount <= 0 then
		row[rulerId] = nil
		if next(row) == nil then
			reserved[warId] = nil
		end
		return
	end
	row[rulerId] = amount
end

local function getReserved(warId: string, rulerId: string): number
	local row = reserved[warId]
	if not row then
		return 0
	end
	return row[rulerId] or 0
end

-- Troops on the road, before any battle has them: one army led by the ruler and one sent without them.
local function marchKey(rulerId: string, sent: boolean): string
	return (if sent then "army:" else "march:") .. rulerId
end

local function supportTotal(rulerId: string): number
	local amount = 0
	for _, guards in supports do for _, support in guards do if support.rulerId == rulerId then amount += support.amount end end end
	return amount
end
local function allocateCastleSupport(eng: Engagement)
	if eng.castleAllocated then return end
	eng.castleAllocated = true
	local _, requirement = BuildingPolicy.Castle(Buildings.GetEffectiveLevel(eng.targetTerritoryId, "Castle"), 0)
	local needed = if eng.targetKind == "Player" then requirement else 0
	local guards, total = {}, 0
	-- The land's holder guards the Castle first, then the defending ruler. An army elsewhere guards nothing.
	for _, rulerId in if eng.holderId then { eng.holderId, eng.defenderRootId } else { eng.defenderRootId } do
		if not Travel.IsPresent(rulerId, eng.targetTerritoryId) then continue end
		local amount = math.min(needed - total, math.max(0, availableOf(rulerId)))
		if amount > 0 then
			table.insert(guards, { rulerId = rulerId, amount = amount })
			total += amount
		end
	end
	eng.castleSupport = total
	supports[eng.warId] = if total > 0 then guards else nil
end
-- An AI lord sends everyone they have at once, after the Castle is manned. Never resolves by itself.
local function commitLord(eng: Engagement)
	local side, lordId = eng.holder, eng.holderId
	-- A lord without a liege is the defending ruler of their own land.
	if Hierarchy.IsLord(eng.defenderRootId) then side, lordId = eng.defender, eng.defenderRootId end
	if not side or not lordId or side.locked or eng.travel or not Hierarchy.IsLord(lordId) then return end
	local amount = math.max(0, availableOf(lordId))
	setReserved(eng.warId, lordId, amount)
	side.intended, side.lockedAmount = amount, amount
	side.interacted, side.locked = true, true
end
local function recruitmentRows(rulerId: string): any
	local rows = {}
	for _, id in Territory.GetOwnedTerritoryIds(rulerId) do
		table.insert(rows, { territoryId = id, townLevel = Buildings.GetEffectiveLevel(id, "Town"), priceTenths = Buildings.GetRecruitPriceTenths(id), ownershipRevision = Territory.GetOwnershipRevision(id) })
	end
	table.sort(rows, function(a,b) return a.territoryId < b.territoryId end)
	return rows
end

local function noticePlayer(player: Player, message: string)
	print("[Military] notice ->", player.Name, message)
	MatchState.Send(serverPush, player, "Notice", message)
end

local function noticeRulerId(rulerId: string, message: string)
	local ruler = findRuler(rulerId)
	local userId = ruler and tonumber(ruler.userId)
	if typeof(userId) == "number" and userId ~= 0 then
		local player = Players:GetPlayerByUserId(userId)
		if player then
			noticePlayer(player, message)
		end
	end
end

local function sideFor(eng: Engagement, rulerId: string): SideState?
	if rulerId == eng.attackerRootId then
		return eng.attacker
	elseif rulerId == eng.defenderRootId then
		return eng.defender
	elseif rulerId == eng.holderId then
		return eng.holder
	end
	for _, helper in eng.helpers do if helper.rulerId == rulerId then return helper.side end end
	return nil
end

local function roleOf(eng: Engagement, rulerId: string): string
	if rulerId == eng.attackerRootId then return "Attacker" end
	for role, helper in eng.helpers do if helper.rulerId == rulerId then return role end end
	return if eng.friends[rulerId] then eng.friends[rulerId].role else "Defender"
end

local function newSide(): SideState
	return { intended = nil, interacted = false, locked = false, lockedAmount = nil }
end

local function allLocked(eng: Engagement): boolean
	for _, helper in eng.helpers do if not helper.side.locked then return false end end
	return eng.attacker.locked and eng.defender.locked and (eng.holder == nil or eng.holder.locked)
end

local function findHolder(territoryId: string, defenderRootId: string, targetKind: string): string?
	if targetKind == "Unclaimed" then return nil end
	local ownerId = Territory.GetOwnerRulerId(territoryId)
	return if ownerId and ownerId ~= defenderRootId and totalByRuler[ownerId] ~= nil then ownerId else nil
end

-- Nobody helps against their own realm, or against someone they have a deal with. Attacking also takes
-- the same permission from a liege as starting a war. Only the ruler who attacks can be joined, not their vassals.
local function findFriends(eng: Engagement): { [string]: Friend }
	local friends: { [string]: Friend } = {}
	local ownerId = if eng.targetKind == "Unclaimed" then nil else Territory.GetOwnerRulerId(eng.targetTerritoryId)
	if not ownerId then return friends end
	local rows, agreements = Hierarchy.GetSnapshot().rulers, Diplomacy.GetSnapshot().agreements
	local attacker, owner = findRuler(eng.attackerRootId), findRuler(ownerId)
	if not attacker or not owner then return friends end
	for _, ruler in rows do
		local id = ruler.rulerId
		if id == eng.attackerRootId or id == eng.defenderRootId or id == eng.holderId or totalByRuler[id] == nil then continue end
		local defended = Domain.AllyOf(rows, agreements, id, ownerId)
		if defended and ruler.rootRulerId ~= attacker.rootRulerId and not Domain.Peace(rows, agreements, id, eng.attackerRootId) then
			friends[id] = { allyId = defended, role = "Defender" }
		elseif table.find(Domain.Allies(agreements, id), eng.attackerRootId) and ruler.rootRulerId ~= owner.rootRulerId
			and not Domain.Peace(rows, agreements, id, ownerId) and require(script.Parent.PoliticalPermissionsService).Can(id, "War") then
			friends[id] = { allyId = eng.attackerRootId, role = "Attacker" }
		end
	end
	return friends
end

-- Each side sees only its own choices, and an ally sees them once they're there.
local function alliesFor(eng: Engagement, rulerId: string): { any }?
	local role = roleOf(eng, rulerId)
	local joined = sideFor(eng, rulerId) ~= nil
	local sees = joined or Travel.IsPresent(rulerId, eng.targetTerritoryId)
	local allies = {}
	local function add(id: string?, side: SideState?)
		if not id or not side or id == rulerId then return end
		local ruler = findRuler(id)
		table.insert(allies, { name = if ruler then ruler.displayName else "Your ally", present = Travel.IsPresent(id, eng.targetTerritoryId),
			sent = if sees and side.interacted then side.intended else nil, ready = sees and side.locked })
	end
	if role == "Attacker" then
		add(eng.attackerRootId, eng.attacker)
	else
		add(eng.defenderRootId, eng.defender)
		add(eng.holderId, eng.holder)
	end
	local helper = eng.helpers[role]
	if helper then add(helper.rulerId, helper.side) end
	-- Allies who may still join. Nobody waits for them.
	if joined and not helper and not eng.mechanicallyResolved then
		for id, friend in eng.friends do
			if friend.role ~= role then continue end
			local present = Travel.IsPresent(id, eng.targetTerritoryId)
			local ruler = if present or Travel.IsHeadingTo(id, eng.targetTerritoryId) then findRuler(id) else nil
			if ruler then table.insert(allies, { name = ruler.displayName, present = present, ready = false, optional = true }) end
		end
	end
	return if #allies > 0 then allies else nil
end

local function playerPayload(rulerId: string)
	local total = totalByRuler[rulerId] or 0
	local committed = committedTotal(rulerId)
	local wars = {}
	for _, eng in engagements do
		local mine = sideFor(eng, rulerId)
		-- An ally who could still help sees the battle too.
		local role = roleOf(eng, rulerId)
		local friend = eng.friends[rulerId]
		if not mine and friend and not eng.helpers[role] and not eng.mechanicallyResolved then mine = newSide() end
		if mine then
			local helped = if friend and mine ~= eng.attacker and mine ~= eng.defender and mine ~= eng.holder then findRuler(friend.allyId) else nil
			local bothLocked = allLocked(eng)
			local present = rulerId == eng.attackerRootId or Travel.IsPresent(rulerId, eng.targetTerritoryId)
			local opponentState = if eng.targetKind == "Unclaimed" then "Militia ready — lock your commitment" else "Opponent preparing forces"
			if mine.locked and not bothLocked then
				opponentState = "Waiting for opponent"
			end
			-- Ships bound for land the attacker has never seen: who or what waits there stays unknown.
			local unknown = eng.travel ~= nil and role == "Attacker" and not Sight.KnowsLand(rulerId, eng.targetTerritoryId)
			if unknown and not mine.locked then opponentState = "Nobody has seen who holds this land" end
			local row: any = {
				warId = eng.warId,
				targetTerritoryId = eng.targetTerritoryId,
				targetDisplayName = territoryName(eng.targetTerritoryId),
				role = role,
				present = present,
				sent = eng.sent == true and rulerId == eng.attackerRootId,
				rideSeconds = if present or mine.locked then nil else Travel.SecondsTo(rulerId, eng.targetTerritoryId),
				allies = alliesFor(eng, rulerId),
				helping = if helped then helped.displayName else nil,
				ownCastleSupport = if role == "Defender" and (present or not helped) then eng.castleSupport else nil,
				ownCastleStrength = if role == "Defender" then eng.castleStrength else nil,
				ownGarrison = if role == "Defender" then eng.garrison else nil,
				ownResolvedStrengthMultiplier = if role == "Attacker" then eng.attackerStrengthMultiplier else eng.defenderStrengthMultiplier,
				targetKind = if unknown then "Unknown" else eng.targetKind,
				minimumDefenders = if unknown or eng.targetKind == "Unclaimed" then nil else minimumDefenders(eng),
				neutralDefenders = if eng.targetKind == "Unclaimed" and not unknown then eng.defender.lockedAmount else nil,
				intended = if mine.interacted then mine.intended else nil,
				locked = mine.locked,
				windowEndsAt = eng.startedAt + MilitaryConfig.CommitWindowSeconds,
				hardEndsAt = eng.startedAt + MilitaryConfig.HardTimeoutSeconds,
				opponentState = if bothLocked then nil else opponentState,
				travel = if eng.travel and role ~= "Attacker" then { arrivesAt = eng.travel.arrivesAt } else eng.travel,
				visualResult = if eng.battle then { winner = eng.battle.winner, entry = eng.entry,
					attackerId = eng.attackerRootId, startedAt = eng.resolvedAt, endsAt = eng.presentationUntil } else nil,
				phase = if eng.travel then "travel" elseif eng.concluded
					then "done"
					elseif eng.mechanicallyResolved then "present"
					else "commit",
				presentationEndsAt = eng.presentationUntil,
			}
			if bothLocked and eng.battle then
				row.attackerCommitted = eng.battle.attackerCommitted
				row.defenderCommitted = eng.battle.defenderCommitted
			end
			table.insert(wars, row)
		end
	end
	table.sort(wars, function(a, b)
		return a.warId < b.warId
	end)
	return {
		total = total,
		available = availableOf(rulerId),
		committed = committed,
		-- On the road, so not in a battle yet or no longer.
		leading = getReserved(marchKey(rulerId, false), rulerId),
		marching = getReserved(marchKey(rulerId, false), rulerId) + getReserved(marchKey(rulerId, true), rulerId),
		army = require(script.Parent.ArmyService).GetOwn(rulerId),
		combatBonuses = VassalCombat.Bonuses(rulerId, Hierarchy.GetSnapshot().rulers),
		cap = Buildings.GetArmyCap(rulerId),
		castleSupport = supportTotal(rulerId),
		recruitmentProvinces = recruitmentRows(rulerId),
		wars = wars,
	}
end

local function inspectPayload(rulerId: string)
	local wars = {}
	for _, eng in engagements do
		local mine = sideFor(eng, rulerId)
		if mine then
			table.insert(wars, {
				warId = eng.warId,
				reserved = getReserved(eng.warId, rulerId),
				role = roleOf(eng, rulerId),
				intended = mine.intended,
				locked = mine.locked,
				mechanicallyResolved = eng.mechanicallyResolved,
			})
		end
	end
	for _, sent in { false, true } do
		local key = marchKey(rulerId, sent)
		local amount = getReserved(key, rulerId)
		if amount > 0 then table.insert(wars, { warId = key, reserved = amount, role = "Marching", intended = amount, locked = true, mechanicallyResolved = false }) end
	end
	return {
		rulerId = rulerId,
		total = totalByRuler[rulerId] or 0,
		available = availableOf(rulerId),
		committed = committedTotal(rulerId),
		cap = Buildings.GetArmyCap(rulerId), castleSupport = supportTotal(rulerId),
		ledgerOk = (totalByRuler[rulerId] or 0) == availableOf(rulerId) + committedTotal(rulerId),
		wars = wars,
	}
end

local function pushPlayer(player: Player)
	if not started then
		return
	end
	local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
	local payload
	if rulerId and totalByRuler[rulerId] ~= nil then
		payload = playerPayload(rulerId)
	else
		payload = {
			total = 0,
			available = 0,
			committed = 0,
			cap = BuildingConfig.BaseArmyCap, castleSupport = 0, recruitmentProvinces = {},
			wars = {},
		}
	end
	MatchState.Send(serverPush, player, "State", HttpService:JSONEncode(payload))
end

local function pushAllPlayers()
	if debugSnapshot then
		local rows = {}
		for rulerId, total in totalByRuler do
			table.insert(rows, {
				rulerId = rulerId,
				total = total,
				available = availableOf(rulerId),
				committed = committedTotal(rulerId),
			})
		end
		debugSnapshot.Value = HttpService:JSONEncode({
			rulers = rows,
			engagements = (function()
				local list = {}
				for id, eng in engagements do
					table.insert(list, {
						warId = id,
						mechanical = eng.mechanicallyResolved,
						atkLocked = eng.attacker.locked,
						defLocked = eng.defender.locked,
					})
				end
				return list
			end)(),
		})
	end
	for _, player in Players:GetPlayers() do
		pushPlayer(player)
	end
end

local function makeRng(): Random
	if rngSeed ~= nil then
		return Random.new(rngSeed)
	end
	return Random.new()
end

-- What each ruler on a side sent and lost. The parts always add up.
local function sharesFor(eng: Engagement, battle: MilitaryCombat.BattleResult, role: string): { { rulerId: string, sent: number, lost: number } }
	local attacking = role == "Attacker"
	local left, lost = battle.attackerCommitted, battle.attackerCasualties
	if not attacking then
		local garrison = eng.garrison or 0
		left = battle.defenderCommitted - garrison
		-- Local fighters take their share of the losses first; armies pay only for their own.
		local _, theirs = MilitaryCombat.SplitLosses(battle.defenderCasualties, garrison, left)
		lost = theirs
	end
	local shares = {}
	local function take(rulerId: string?, side: SideState?)
		if not rulerId or not side then return end
		local sent = side.lockedAmount or 0
		local own, rest = MilitaryCombat.SplitLosses(lost, sent, left - sent)
		left -= sent; lost = rest
		table.insert(shares, { rulerId = rulerId, sent = sent, lost = own })
	end
	if not attacking then take(eng.holderId, eng.holder) end
	local helper = eng.helpers[role]
	if helper then take(helper.rulerId, helper.side) end
	table.insert(shares, { rulerId = if attacking then eng.attackerRootId else eng.defenderRootId, sent = left, lost = lost })
	return shares
end

local function applyCasualties(eng: Engagement, battle: MilitaryCombat.BattleResult)
	local function apply(rulerId: string, committed: number, casualties: number)
		if totalByRuler[rulerId] == nil then
			return
		end
		local survivors = math.max(0, committed - casualties)
		totalByRuler[rulerId] = math.max(0, totalByRuler[rulerId] - casualties)
		notifyTotal(rulerId)
		setReserved(eng.warId, rulerId, survivors)
	end
	local attackers, defenders = sharesFor(eng, battle, "Attacker"), sharesFor(eng, battle, "Defender")
	for _, side in { attackers, defenders } do
		for _, share in side do apply(share.rulerId, share.sent, share.lost) end
	end
	require(script.Parent.MatchRecorder).Battle(eng.targetTerritoryId, attackers, if eng.targetKind == "Unclaimed" then {} else defenders, battle.attackerCasualties, battle.defenderCasualties,
		if eng.targetKind == "Unclaimed" then nil else eng.holderId or eng.defenderRootId, battle.winner == "Attacker", battle.unopposed == true)
end

local function returnSurvivors(eng: Engagement)
	local walking = if eng.sent then getReserved(eng.warId, eng.attackerRootId) else 0
	setReserved(eng.warId, eng.attackerRootId, 0)
	setReserved(eng.warId, eng.defenderRootId, 0)
	reserved[eng.warId] = nil
	supports[eng.warId] = nil
	if eng.sent then require(script.Parent.ArmyService).Returned(eng.attackerRootId, eng.warId, walking) end
end

local function pushBattleResult(rulerId: string, payload: any)
	local ruler = findRuler(rulerId)
	local userId = ruler and tonumber(ruler.userId)
	if typeof(userId) ~= "number" or userId == 0 then
		return
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		MatchState.Send(serverPush, player, "BattleResult", HttpService:JSONEncode(payload))
	end
end

local function concludeEngagement(eng: Engagement)
	if eng.concluded then
		return
	end
	eng.concluded = true
	local battle = eng.battle
	if battle then
		local function resultFor(role: string)
			local won = (role == "Attacker" and battle.winner == "Attacker") or (role == "Defender" and battle.winner == "Defender")
			local title
			local attacker = findRuler(eng.attackerRootId)
			local staleNeutral = eng.targetKind == "Unclaimed" and (not Warfare.IsTargetCurrent(eng.warId) or not attacker or not Warfare.IsActorCurrent(eng.warId))
			if staleNeutral and role == "Attacker" then
				title = "BATTLE ENDED — TARGET NO LONGER AVAILABLE"
			elseif battle.unopposed then
				title = "UNOPPOSED — " .. string.upper(territoryName(eng.targetTerritoryId)) .. " TAKEN"
			elseif won and role == "Attacker" then
				title = "VICTORY — " .. string.upper(territoryName(eng.targetTerritoryId)) .. " CAPTURED"
			elseif won then
				title = "DEFENDED — " .. string.upper(territoryName(eng.targetTerritoryId)) .. " HELD"
			else
				title = "DEFEAT — " .. string.upper(territoryName(eng.targetTerritoryId))
			end
			local myCommit = if role == "Attacker" then battle.attackerCommitted else battle.defenderCommitted
			local myCas = if role == "Attacker" then battle.attackerCasualties else battle.defenderCasualties
			local mySurv = if role == "Attacker" then battle.attackerSurvivors else battle.defenderSurvivors
			local enemyCommit = if role == "Attacker" then battle.defenderCommitted else battle.attackerCommitted
			return {
				title = title,
				committed = myCommit,
				enemyCommitted = enemyCommit,
				casualties = myCas,
				survivors = mySurv,
				unopposed = battle.unopposed,
				won = won,
				warId = eng.warId,
				targetTerritoryId = eng.targetTerritoryId,
				targetDisplayName = territoryName(eng.targetTerritoryId),
				ownCastleStrength = if role == "Defender" then eng.castleStrength else nil,
				ownCastleSupport = if role == "Defender" then eng.castleSupport else nil,
			}
		end
		for _, share in sharesFor(eng, battle, "Attacker") do
			local result: any = resultFor("Attacker")
			result.committed, result.casualties, result.survivors = share.sent, share.lost, share.sent - share.lost
			if eng.helpers.Attacker then result.sideCommitted = battle.attackerCommitted end
			pushBattleResult(share.rulerId, result)
		end
		local sent: { [string]: number } = {}
		for _, share in sharesFor(eng, battle, "Defender") do
			local result: any = resultFor("Defender")
			result.committed, result.casualties, result.survivors = share.sent, share.lost, share.sent - share.lost
			result.garrison = eng.garrison
			if eng.holder or eng.helpers.Defender then result.sideCommitted = battle.defenderCommitted - (eng.garrison or 0) end
			pushBattleResult(share.rulerId, result)
			sent[share.rulerId] = share.sent
		end
		if heldObserver and battle.winner == "Defender" and eng.targetKind ~= "Unclaimed" then
			for _, guard in supports[eng.warId] or {} do sent[guard.rulerId] = (sent[guard.rulerId] or 0) + guard.amount end
			heldObserver(eng.targetTerritoryId, sent)
		end
	end
	returnSurvivors(eng)
	if battle then
		local outcome = battle.winner
		local ok, err = Warfare.ApplyMilitaryOutcome(eng.warId, outcome)
		print("[Military] ApplyMilitaryOutcome", eng.warId, outcome, ok, err)
	end
	engagements[eng.warId] = nil
	pushAllPlayers()
end

local function tellHelpersItsOff(eng: Engagement)
	for _, helper in eng.helpers do noticeRulerId(helper.rulerId, "The battle for " .. territoryName(eng.targetTerritoryId) .. " was called off. Your troops are back.") end
end

local function cancelEngagement(eng: Engagement, reason: string)
	if eng.mechanicallyResolved then
		return
	end
	tellHelpersItsOff(eng)
	returnSurvivors(eng)
	engagements[eng.warId] = nil
	Warfare.CancelWar(eng.warId, reason)
	pushAllPlayers()
end

-- A player vassal's own land defends as that vassal's land (Director ruling 2026-12-20). AI lords' land is unchanged.
local function vassalHolder(rootId: string, territoryId: string): string?
	local ownerId = Territory.GetOwnerRulerId(territoryId)
	if not ownerId or ownerId == rootId then return nil end
	local holder = findRuler(ownerId)
	return if holder and not holder.isAI then ownerId else nil
end

-- What defending this land is worth to its side's ruler: vassals, and their Capital on their own land.
local function defenseMultiplier(rootId: string, territoryId: string): number
	local holderId = vassalHolder(rootId, territoryId)
	if holderId then
		-- Like an independent ruler with the same Capital: their own vassals and Capital count, the 9% for serving does not.
		local bonuses = VassalCombat.Bonuses(holderId, Hierarchy.GetSnapshot().rulers)
		local holderDefense, holderCombat = BuildingPolicy.Capital(Buildings.GetCapitalLevel(holderId))
		return (1 + bonuses.personalDefenseBonus) * (1 + holderDefense) * (1 + holderCombat)
	end
	local own = Territory.GetOwnerRulerId(territoryId) == rootId
	local multiplier = VassalCombat.Multiplier(VassalCombat.Bonuses(rootId, Hierarchy.GetSnapshot().rulers), true, own)
	local defense, combat = BuildingPolicy.Capital(Buildings.GetCapitalLevel(rootId))
	return if own then multiplier * (1 + defense) * (1 + combat) else multiplier
end

-- Server-only, for AI rulers: how strong the defense would be if everyone who can get there in time does. Never sent to players.
function MilitaryService.ExpectedDefense(territoryId: string, secondsToArrive: number): number
	local ownerId = Territory.GetOwnerRulerId(territoryId)
	local owner = if ownerId then findRuler(ownerId) else nil
	if not ownerId or not owner then return math.huge end
	local troops = 0
	for _, id in if owner.rootRulerId == ownerId then { ownerId } else { ownerId, owner.rootRulerId } do
		local seconds = if Travel.IsPresent(id, territoryId) then 0 elseif Travel.IsFighting(id) then nil else Travel.SecondsTo(id, territoryId)
		if seconds and seconds < secondsToArrive + MilitaryConfig.CommitWindowSeconds then troops += availableOf(id) end
	end
	local castle = BuildingPolicy.Castle(Buildings.GetEffectiveLevel(territoryId, "Castle"), troops)
	return math.max(MilitaryCombat.MinimumDefenders(owner), troops) * defenseMultiplier(owner.rootRulerId, territoryId) + castle
end

local function resolveBattle(eng: Engagement)
	if eng.mechanicallyResolved then
		return
	end
	local atk = eng.attacker.lockedAmount
	local def = eng.defender.lockedAmount
	if typeof(atk) ~= "number" or typeof(def) ~= "number" then
		return
	end
	if eng.holder then
		local holding = eng.holder.lockedAmount
		if typeof(holding) ~= "number" then return end
		def += holding
	end
	for _, helper in eng.helpers do if typeof(helper.side.lockedAmount) ~= "number" then return end end
	if eng.helpers.Defender then def += eng.helpers.Defender.side.lockedAmount :: number end
	-- An attack needs troops from the ruler who started it, whoever helps.
	if atk <= 0 then
		diag("attacker locked 0; cancel", eng.warId)
		cancelEngagement(eng, "attacker committed no force")
		noticeRulerId(eng.attackerRootId, "Attack cancelled: you committed 0 Troops.")
		return
	end
	if not Warfare.IsTargetCurrent(eng.warId) or not Warfare.IsActorCurrent(eng.warId) then
		cancelEngagement(eng, "stale target")
		return
	end
	if eng.helpers.Attacker then atk += eng.helpers.Attacker.side.lockedAmount :: number end
	if eng.targetKind ~= "Unclaimed" then
		eng.garrison = MilitaryCombat.Garrison(def, minimumDefenders(eng))
		def += eng.garrison
	end
	local attackerBonus = VassalCombat.Bonuses(eng.attackerRootId, Hierarchy.GetSnapshot().rulers)
	eng.attackerStrengthMultiplier = VassalCombat.Multiplier(attackerBonus, false, false)
	local _, attackCapital = BuildingPolicy.Capital(Buildings.GetCapitalLevel(eng.attackerRootId))
	if Warfare.HasPersonalAttackOrigin(eng.warId) then eng.attackerStrengthMultiplier *= 1 + attackCapital end
	local ownDefense = Territory.GetOwnerRulerId(eng.targetTerritoryId) == eng.defenderRootId
	eng.defenderStrengthMultiplier = defenseMultiplier(eng.defenderRootId, eng.targetTerritoryId)
	allocateCastleSupport(eng)
	local castle = BuildingPolicy.Castle(Buildings.GetEffectiveLevel(eng.targetTerritoryId, "Castle"), eng.castleSupport or 0)
	eng.castleStrength = castle
	local combatCastle = castle
	-- A player vassal's Capital is already in the defender's strength above; don't count it twice on the Castle.
	if not ownDefense and not vassalHolder(eng.defenderRootId, eng.targetTerritoryId) then
		local owner = Territory.GetOwnerRulerId(eng.targetTerritoryId)
		if owner then
			local localDefense, localCombat = BuildingPolicy.Capital(Buildings.GetCapitalLevel(owner))
			combatCastle *= (1 + localDefense) * (1 + localCombat)
		end
	end
	local battle = MilitaryCombat.Resolve(atk, def, makeRng(), eng.attackerStrengthMultiplier, eng.defenderStrengthMultiplier, combatCastle)
	eng.battle = battle
	eng.mechanicallyResolved = true
	eng.resolvedAt = now()
	eng.presentationUntil = eng.resolvedAt + MilitaryConfig.PresentationSeconds
	applyCasualties(eng, battle)
	if eng.targetKind == "Unclaimed" then Neutral.ApplySurvivors(eng.targetTerritoryId, eng.targetRevision, battle.defenderSurvivors) end
	diag("battle resolved", eng.warId, battle.winner, battle.band or "unopposed")
	pushAllPlayers()
end

local function tryLock(eng: Engagement, side: SideState, amount: number)
	if side.locked then
		return
	end
	side.locked = true
	side.lockedAmount = amount
	side.intended = amount
	side.interacted = true
	if side == eng.attacker and amount <= 0 then
		diag("attacker locked 0; cancel", eng.warId)
		cancelEngagement(eng, "attacker committed no force")
		noticeRulerId(eng.attackerRootId, "Attack cancelled: you committed 0 Troops.")
		return
	end
	if allLocked(eng) then
		resolveBattle(eng)
	else
		pushAllPlayers()
	end
end

-- Land can change hands inside a realm mid-battle. Release the old holder, admit the new one.
local function syncHolders()
	local snapshot = {}
	for _, eng in engagements do table.insert(snapshot, eng) end
	for _, eng in snapshot do
		if eng.concluded or eng.mechanicallyResolved then continue end
		local holderId = findHolder(eng.targetTerritoryId, eng.defenderRootId, eng.targetKind)
		if holderId == eng.holderId then continue end
		if eng.holderId then setReserved(eng.warId, eng.holderId, 0) end
		eng.holderId = holderId
		eng.holder = if holderId then newSide() else nil
		if eng.castleAllocated then
			supports[eng.warId] = nil
			eng.castleAllocated = false
			allocateCastleSupport(eng)
		end
		commitLord(eng)
		if allLocked(eng) then resolveBattle(eng) end
	end
end

-- Deals, realms and land can change mid-battle. An ally who may no longer help takes their troops home
-- and the battle goes on; the next tick resolves it if everyone left is ready.
local function syncHelpers()
	for _, eng in engagements do
		if eng.concluded or eng.mechanicallyResolved then continue end
		local before = eng.friends
		eng.friends = findFriends(eng)
		for id, friend in before do
			local current = eng.friends[id]
			if current and current.role == friend.role then continue end
			local helper = eng.helpers[friend.role]
			local sent = helper ~= nil and helper.rulerId == id
			if sent then
				setReserved(eng.warId, id, 0)
				eng.helpers[friend.role] = nil
			end
			-- An attacker's ally stands on enemy land, so they leave even if they never sent troops.
			local left = Travel.LeaveBattle(id, eng.warId)
			if sent or left then noticeRulerId(id, "You can't help at " .. territoryName(eng.targetTerritoryId) .. " anymore." .. (if sent then " Your troops are back." else "")) end
		end
	end
end

-- Server-only: who could help in this battle, whom they are allied with, and on which side.
function MilitaryService.GetFriends(warId: string): { [string]: Friend }
	local eng = engagements[warId]
	return if eng then table.clone(eng.friends) else {}
end

-- The ally's attack this ruler could join here, or why not. Nothing at all when there is none to join.
function MilitaryService.FindAttackToJoin(rulerId: string, territoryId: string): (string?, string?)
	for _, eng in engagements do
		if eng.targetTerritoryId ~= territoryId or eng.concluded or eng.mechanicallyResolved then continue end
		local friend = eng.friends[rulerId]
		if not friend or friend.role ~= "Attacker" then continue end
		if eng.helpers.Attacker then return nil, "Another ally is already helping." end
		return eng.warId, nil
	end
	return nil, nil
end

-- Whether an ally of this ruler is in a battle here, on either side, that they may come and help in.
function MilitaryService.CanHelpAt(rulerId: string, territoryId: string): boolean
	for _, eng in engagements do
		if eng.targetTerritoryId == territoryId and not eng.concluded and not eng.mechanicallyResolved and eng.friends[rulerId] then return true end
	end
	return false
end

function MilitaryService.FreezeMatch()
	for _, eng in engagements do returnSurvivors(eng) end
	table.clear(engagements)
	table.clear(reserved)
	table.clear(supports)
	pushAllPlayers()
end

-- Sending troops ties a ruler to that battle until it ends. Attackers are tied from the start, unless they sent an army.
function MilitaryService.IsFighting(rulerId: string): boolean
	for _, eng in engagements do
		if eng.concluded or (eng.sent and eng.attackerRootId == rulerId) then continue end
		if eng.attackerRootId == rulerId or getReserved(eng.warId, rulerId) > 0 then return true end
	end
	return false
end

-- Sets troops aside for the road. Holding again replaces the earlier number. False when they don't have that many.
function MilitaryService.HoldMarch(rulerId: string, amount: number, sent: boolean): boolean
	local key = marchKey(rulerId, sent)
	if totalByRuler[rulerId] == nil or amount ~= amount or amount % 1 ~= 0 or amount <= 0 or amount > availableOf(rulerId) + getReserved(key, rulerId) then return false end
	setReserved(key, rulerId, amount)
	pushAllPlayers()
	return true
end

function MilitaryService.ReleaseMarch(rulerId: string, sent: boolean)
	local key = marchKey(rulerId, sent)
	if getReserved(key, rulerId) == 0 then return end
	setReserved(key, rulerId, 0)
	pushAllPlayers()
end

-- What this ruler could take on a march right now, counting an earlier choice they are about to replace.
function MilitaryService.ReadyToMarch(rulerId: string): number
	return availableOf(rulerId) + getReserved(marchKey(rulerId, false), rulerId)
end

function MilitaryService.IsMechanicallyResolved(warId: string): boolean
	local eng = engagements[warId]
	return eng ~= nil and eng.mechanicallyResolved == true
end

function MilitaryService.UnwindPreResolution(warId: string): (boolean, string)
	local eng = engagements[warId]
	if not eng then
		return true, "No military engagement."
	end
	if eng.mechanicallyResolved then
		return false, "War is already resolving."
	end
	tellHelpersItsOff(eng)
	returnSurvivors(eng)
	engagements[warId] = nil
	pushAllPlayers()
	return true, "Military commitments unwound."
end

function MilitaryService.OnWarCreated(war: any)
	if typeof(war) ~= "table" or typeof(war.warId) ~= "string" then
		return
	end
	if engagements[war.warId] then
		return
	end
	local holderId = findHolder(war.targetTerritoryId, war.defenderRootId, war.targetKind or "Player")
	engagements[war.warId] = {
		friends = {},
		helpers = {},
		holderId = holderId,
		holder = if holderId then newSide() else nil,
		warId = war.warId,
		attackerRootId = war.attackerRootId,
		defenderRootId = war.defenderRootId,
		targetTerritoryId = war.targetTerritoryId,
		startedAt = now(),
		travel = war.travel, entry = war.entry, sent = war.sent,
		attacker = { intended = nil, interacted = false, locked = false, lockedAmount = nil },
		defender = if war.targetKind == "Unclaimed"
			then { intended = war.neutralDefenders, interacted = true, locked = true, lockedAmount = war.neutralDefenders }
			else { intended = nil, interacted = false, locked = false, lockedAmount = nil },
		targetKind = war.targetKind or "Player",
		targetRevision = war.targetRevision or 0,
		mechanicallyResolved = false,
		presentationUntil = nil,
		battle = nil,
		concluded = false,
	}
	engagements[war.warId].friends = findFriends(engagements[war.warId])
	if not war.travel then
		allocateCastleSupport(engagements[war.warId])
		commitLord(engagements[war.warId])
	end
	pushAllPlayers()
end

-- The number was chosen before setting out, by land or sea, so the attacker is ready from the start.
function MilitaryService.LockAttack(rulerId: string, warId: string, amount: number): (boolean, string)
	local eng = engagements[warId]
	if not eng or eng.attackerRootId ~= rulerId then return false, "No engagement." end
	-- Same ledger/validation as ordinary commits. It never calls tryLock: a militia battle is decided on the next tick.
	if MatchState.IsEnded() or typeof(amount) ~= "number" or amount ~= amount or amount % 1 ~= 0 or amount <= 0 or amount > availableOf(rulerId) then return false, "Invalid transport commitment." end
	setReserved(warId, rulerId, amount)
	eng.attacker.intended = amount;eng.attacker.interacted = true
	eng.attacker.locked = true;eng.attacker.lockedAmount = amount
	pushAllPlayers()
	return true, "Transport force locked."
end

-- Where this ruler can recruit right now, for calls that don't name a province.
local function recruitingIn(rulerId: string): string?
	for _, row in recruitmentRows(rulerId) do if not Travel.MustGo(rulerId, row.territoryId) then return row.territoryId end end
	return nil
end

function MilitaryService.Recruit(rulerId: string, troopAmount: any, provinceId: any?, revision: any?, expectedTown: any?): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if totalByRuler[rulerId] == nil then return false, "No troop state." end
	if typeof(troopAmount) ~= "number" or troopAmount ~= troopAmount or troopAmount <= 0 or troopAmount == math.huge or troopAmount % BuildingConfig.RecruitBatchTroops ~= 0 then return false, "Recruit in whole 10-Troop batches." end
	-- Server and debug calls may leave the province out; ordinary requests must name it.
	if provinceId == nil then provinceId = recruitingIn(rulerId) end
	if typeof(provinceId) ~= "string" or Territory.GetOwnerRulerId(provinceId) ~= rulerId then return false, "Select a personally owned recruitment province." end
	if revision ~= nil and revision ~= Territory.GetOwnershipRevision(provinceId) then return false, "Recruitment province changed. Review again." end
	if Travel.MustGo(rulerId, provinceId) then return false, "You have to be there." end
	local town = Buildings.GetEffectiveLevel(provinceId, "Town")
	if expectedTown ~= nil and expectedTown ~= town then return false, "Local Town price changed. Review again." end
	local cap = Buildings.GetArmyCap(rulerId)
	if troopAmount > math.max(0, cap - totalByRuler[rulerId]) then return false, "Your army is full." end
	local goldCost = troopAmount / BuildingConfig.RecruitBatchTroops * Buildings.GetRecruitPriceTenths(provinceId) / 10
	local ok, err = Economy.TrySpend(rulerId, goldCost)
	if not ok then return false, err end
	totalByRuler[rulerId] += troopAmount
	require(script.Parent.MatchRecorder).Raised(rulerId, troopAmount)
	notifyTotal(rulerId); pushAllPlayers()
	return true, string.format("Recruited %d troops for %g gold.", troopAmount, goldCost)
end

function MilitaryService.RecruitMax(rulerId: string, provinceId: any?): (boolean, string)
	if provinceId == nil then provinceId = recruitingIn(rulerId) end
	if typeof(provinceId) ~= "string" or Territory.GetOwnerRulerId(provinceId) ~= rulerId then return false, "Personal recruitment province required." end
	local _, amount = RecruitmentPolicy.Preview(Economy.GetBalance(rulerId),100,MilitaryService.GetTotalTroops(rulerId),Buildings.GetArmyCap(rulerId),Buildings.GetEffectiveLevel(provinceId,"Town"))
	if amount == 0 then return false, "No affordable whole batch or army room." end
	return MilitaryService.Recruit(rulerId, amount, provinceId)
end

function MilitaryService.StageTroopTransfer(fromId: string, toId: string, amount: number): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if fromId == toId or totalByRuler[fromId] == nil or totalByRuler[toId] == nil then return false, "Invalid troop owners." end
	if amount ~= amount or math.abs(amount) == math.huge or amount < 0 or amount % 1 ~= 0 then return false, "Invalid transfer amount." end
	if availableOf(fromId) < amount then return false, "Transfer would take reserved troops." end
	totalByRuler[fromId] -= amount
	totalByRuler[toId] += amount
	return true, ""
end
-- A new AI lord starts with only the troops their liege leaves behind.
function MilitaryService.AdmitLord(liegeId: string, lordId: string, troops: number): (boolean, string)
	assert(totalByRuler[lordId] == nil, "Lord already has troops")
	totalByRuler[lordId] = 0
	return MilitaryService.StageTroopTransfer(liegeId, lordId, troops)
end
function MilitaryService.PublishTroopTransfer(fromId: string, toId: string)
	notifyTotal(fromId); notifyTotal(toId)
	pushAllPlayers()
end

function MilitaryService.SetCommit(rulerId: string, warId: string, amountAny: any): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	local eng = engagements[warId]
	if not eng or eng.concluded then
		return false, "No active engagement."
	end
	if eng.travel then return false, "Transport in transit. Defense window starts on arrival." end
	if eng.mechanicallyResolved then
		return false, "Battle is already resolving."
	end
	local side = sideFor(eng, rulerId)
	local role = roleOf(eng, rulerId)
	local joining = side == nil and eng.friends[rulerId] ~= nil
	if joining then
		if eng.helpers[role] then return false, "Another ally is already helping." end
		side = newSide()
	end
	if not side then
		return false, "You can't send troops to this battle."
	end
	if side.locked then
		return false, "Commitment is locked."
	end
	if typeof(amountAny) ~= "number" or amountAny ~= amountAny then
		return false, "Commitment must be a whole number."
	end
	if amountAny ~= math.floor(amountAny) then
		return false, "Commitment must be a whole number."
	end
	if amountAny < 0 then
		return false, "Commitment cannot be negative."
	end
	if amountAny > 0 and side ~= eng.attacker and not Travel.IsPresent(rulerId, eng.targetTerritoryId) then
		return false, "You're not there. Ride there first."
	end
	local current = getReserved(warId, rulerId)
	local available = availableOf(rulerId) + current
	if amountAny > available then
		return false, "Not enough Available Troops."
	end
	if side.interacted == true and side.intended == amountAny and current == amountAny then
		return true, string.format("Commitment set to %d.", amountAny)
	end
	setReserved(warId, rulerId, amountAny)
	side.intended = amountAny
	side.interacted = true
	if joining and amountAny > 0 then
		eng.helpers[role] = { rulerId = rulerId, side = side }
		for id, friend in eng.friends do
			if id ~= rulerId and friend.role == role and (Travel.IsPresent(id, eng.targetTerritoryId) or Travel.IsHeadingTo(id, eng.targetTerritoryId)) then
				Travel.LeaveBattle(id, warId)
				noticeRulerId(id, "Another ally is already helping at " .. territoryName(eng.targetTerritoryId) .. ".")
			end
		end
	elseif amountAny == 0 and eng.helpers[role] and eng.helpers[role].rulerId == rulerId then
		-- Sending nobody frees the place for another ally.
		eng.helpers[role] = nil
	end
	pushAllPlayers()
	return true, string.format("Commitment set to %d.", amountAny)
end

function MilitaryService.LockCommit(rulerId: string, warId: string): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	local eng = engagements[warId]
	if not eng or eng.concluded then
		return false, "No active engagement."
	end
	if eng.travel then return false, "Transport in transit. Defense window starts on arrival." end
	if eng.mechanicallyResolved then
		return false, "Battle is already resolving."
	end
	local side = sideFor(eng, rulerId)
	if not side then
		return false, "You can't send troops to this battle."
	end
	if side.locked then
		return false, "Already locked."
	end
	if not side.interacted or typeof(side.intended) ~= "number" then
		return false, "Submit a commitment first."
	end
	local amount = side.intended
	tryLock(eng, side, amount)
	if side == eng.attacker and amount <= 0 then
		return true, "Attack cancelled: you committed 0 Troops."
	end
	return true, "Forces locked."
end

function MilitaryService.GetInspect(rulerId: string)
	if totalByRuler[rulerId] == nil then
		return nil
	end
	return inspectPayload(rulerId)
end

function MilitaryService.GetEngagementInspect(warId: string)
	local eng = engagements[warId]
	if not eng then
		return nil
	end
	local function helperRow(role: string): any
		local helper = eng.helpers[role]
		return if helper then {
			rulerId = helper.rulerId,
			intended = helper.side.intended,
			interacted = helper.side.interacted,
			locked = helper.side.locked,
			lockedAmount = helper.side.lockedAmount,
			reserved = getReserved(eng.warId, helper.rulerId),
		} else nil
	end
	return {
		warId = eng.warId,
		targetTerritoryId = eng.targetTerritoryId,
		startedAt = eng.startedAt,
		now = now(),
		windowEndsAt = eng.startedAt + MilitaryConfig.CommitWindowSeconds,
		hardEndsAt = eng.startedAt + MilitaryConfig.HardTimeoutSeconds,
		attacker = {
			rulerId = eng.attackerRootId,
			intended = eng.attacker.intended,
			interacted = eng.attacker.interacted,
			locked = eng.attacker.locked,
			lockedAmount = eng.attacker.lockedAmount,
			reserved = getReserved(eng.warId, eng.attackerRootId),
		},
		defender = {
			rulerId = eng.defenderRootId,
			intended = eng.defender.intended,
			interacted = eng.defender.interacted,
			locked = eng.defender.locked,
			lockedAmount = eng.defender.lockedAmount,
			reserved = getReserved(eng.warId, eng.defenderRootId),
		},
		holder = if eng.holder and eng.holderId then {
			rulerId = eng.holderId,
			intended = eng.holder.intended,
			interacted = eng.holder.interacted,
			locked = eng.holder.locked,
			lockedAmount = eng.holder.lockedAmount,
			reserved = getReserved(eng.warId, eng.holderId),
		} else nil,
		helper = helperRow("Defender"),
		attackHelper = helperRow("Attacker"),
		travel = eng.travel,
		entry = eng.entry,
		castleSupport = eng.castleSupport, castleStrength = eng.castleStrength, garrison = eng.garrison,
		mechanicallyResolved = eng.mechanicallyResolved,
		presentationUntil = eng.presentationUntil,
		battle = eng.battle,
	}
end

function MilitaryService.DebugSetTroops(rulerId: string, value: number): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if totalByRuler[rulerId] == nil then
		return false, "No troop state."
	end
	if typeof(value) ~= "number" or value ~= value or value ~= math.floor(value) or value < 0 then
		return false, "Troops must be a whole number >= 0."
	end
	local committed = committedTotal(rulerId)
	if value < committed then
		return false, "Cannot set Total below currently committed Troops."
	end
	totalByRuler[rulerId] = value
	notifyTotal(rulerId)
	pushAllPlayers()
	return true, string.format("Troops set to %d.", value)
end

function MilitaryService.DebugAddTroops(rulerId: string, value: number): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if totalByRuler[rulerId] == nil then
		return false, "No troop state."
	end
	if typeof(value) ~= "number" or value ~= value or value ~= math.floor(value) then
		return false, "Need a whole number."
	end
	local nextTotal = totalByRuler[rulerId] + value
	if nextTotal < committedTotal(rulerId) then
		return false, "Cannot reduce Total below currently committed Troops."
	end
	if nextTotal < 0 then
		return false, "Troops cannot be negative."
	end
	totalByRuler[rulerId] = nextTotal
	notifyTotal(rulerId)
	pushAllPlayers()
	return true, string.format("Troops now %d.", nextTotal)
end

function MilitaryService.DebugSetSeed(seed: number): (boolean, string)
	if typeof(seed) ~= "number" then
		rngSeed = nil
		return true, "RNG seed cleared."
	end
	rngSeed = math.floor(seed)
	return true, "RNG seed set."
end

function MilitaryService.DebugSetDiag(enabled: boolean): (boolean, string)
	diagEnabled = enabled == true
	return true, if diagEnabled then "Diagnostics on." else "Diagnostics off."
end

local function stillOpen(eng: Engagement): boolean
	return engagements[eng.warId] == eng and not eng.concluded and not eng.mechanicallyResolved
end

-- Allies who may still join, as their side sees them: there, on the way, or neither.
local function syncFriends(eng: Engagement)
	local seen = ""
	for id in eng.friends do seen ..= if Travel.IsPresent(id, eng.targetTerritoryId) then "P" elseif Travel.IsHeadingTo(id, eng.targetTerritoryId) then "T" else "-" end
	if (eng.friendsSeen or "") == seen then return end
	eng.friendsSeen = seen
	pushAllPlayers()
end

-- A defender riding in or out changes who can guard the Castle and what each side sees.
local function syncPresence(eng: Engagement)
	if eng.targetKind == "Unclaimed" then return end
	syncFriends(eng)
	local seen = tostring(Travel.IsPresent(eng.defenderRootId, eng.targetTerritoryId)) .. tostring(eng.holderId ~= nil and Travel.IsPresent(eng.holderId, eng.targetTerritoryId))
	if eng.presence == seen then return end
	local first = eng.presence == nil
	eng.presence = seen
	if first then return end
	supports[eng.warId] = nil
	eng.castleAllocated = false
	allocateCastleSupport(eng)
	pushAllPlayers()
end

-- Server-only, for AI rulers: final. Everyone ready fights if their ruler is there, after the Castle is manned; otherwise nobody goes.
function MilitaryService.CommitAll(rulerId: string, warId: string): boolean
	local eng = engagements[warId]
	local side = if eng then sideFor(eng, rulerId) else nil
	if not eng or not side or side.locked or eng.travel or not stillOpen(eng) then return false end
	local going = side == eng.attacker
	if not going then
		syncPresence(eng)
		going = Travel.IsPresent(rulerId, eng.targetTerritoryId)
	end
	local amount = if going then availableOf(rulerId) + getReserved(warId, rulerId) else 0
	if not MilitaryService.SetCommit(rulerId, warId, amount) then return false end
	return (MilitaryService.LockCommit(rulerId, warId))
end

local function tickEngagements()
	if MatchState.IsEnded() then return end
	local t = now()
	local snapshot = {}
	for _, eng in engagements do
		table.insert(snapshot, eng)
	end
	table.sort(snapshot, function(a,b)
		local at = if a.travel then a.travel.arrivesAt else a.startedAt
		local bt = if b.travel then b.travel.arrivesAt else b.startedAt
		local af = if a.mechanicallyResolved then a.presentationUntil or at else at
		local bf = if b.mechanicallyResolved then b.presentationUntil or bt else bt
		return if af == bf then a.warId < b.warId else af < bf
	end)
	local Victory = require(script.Parent.VictoryService)
	Victory.BeginCaptureBatch()
	for _, eng in snapshot do
		if MatchState.IsEnded() then break end
		if not eng.concluded then
			if eng.travel then
				if eng.nextTransportCheck and t < eng.nextTransportCheck then continue end
				eng.nextTransportCheck = t + 0.25
				local valid, reason = Warfare.IsTransportCurrent(eng.warId)
				if not valid then cancelEngagement(eng, reason);continue end
				syncFriends(eng)
				if t < eng.travel.arrivesAt then continue end
				eng.travel = nil;eng.startedAt = t
				allocateCastleSupport(eng)
				commitLord(eng)
				Buildings.NavalLanded(eng.targetTerritoryId)
				Warfare.TransportArrived(eng.warId)
				local told = { eng.defenderRootId, eng.holderId or "" }
				for id, friend in eng.friends do
					if not Travel.IsPresent(id, eng.targetTerritoryId) then continue end
					if friend.role == "Defender" then table.insert(told, id)
					else noticeRulerId(id, "Your ally's ships landed at " .. territoryName(eng.targetTerritoryId) .. "! Choose your troops.") end
				end
				for _, id in told do
					noticeRulerId(id, "Enemy ships landed at " .. territoryName(eng.targetTerritoryId) .. "! "
						.. (if Travel.IsPresent(id, eng.targetTerritoryId) then "Choose your troops." else "Ride there to lead the defense."))
				end
				if allLocked(eng) then resolveBattle(eng) else pushAllPlayers() end
				continue
			end
			if eng.mechanicallyResolved then
				if eng.presentationUntil and t >= eng.presentationUntil then
					concludeEngagement(eng)
				end
			else
				syncPresence(eng)
				if t >= eng.startedAt + MilitaryConfig.CommitWindowSeconds then
					if not eng.attacker.locked and eng.attacker.interacted and typeof(eng.attacker.intended) == "number" then
						tryLock(eng, eng.attacker, eng.attacker.intended)
					end
					if stillOpen(eng) and not eng.defender.locked and eng.defender.interacted and typeof(eng.defender.intended) == "number" then
						tryLock(eng, eng.defender, eng.defender.intended)
					end
					local holder = eng.holder
					if stillOpen(eng) and holder and not holder.locked and holder.interacted and typeof(holder.intended) == "number" then
						tryLock(eng, holder, holder.intended)
					end
					for _, role in { "Attacker", "Defender" } do
						local helper = eng.helpers[role]
						if stillOpen(eng) and helper and not helper.side.locked then tryLock(eng, helper.side, helper.side.intended or 0) end
					end
					-- Time to arrive is up: anyone still away sends nobody.
					if stillOpen(eng) and not eng.defender.locked and not Travel.IsPresent(eng.defenderRootId, eng.targetTerritoryId) then tryLock(eng, eng.defender, 0) end
					if stillOpen(eng) and holder and eng.holderId and not holder.locked and not Travel.IsPresent(eng.holderId, eng.targetTerritoryId) then tryLock(eng, holder, 0) end
				end
				if stillOpen(eng) and t >= eng.startedAt + MilitaryConfig.HardTimeoutSeconds then
					if not eng.attacker.locked then
						cancelEngagement(eng, "attacker did not commit")
					else
						if not eng.defender.locked then tryLock(eng, eng.defender, 0) end
						local holder = eng.holder
						if stillOpen(eng) and holder and not holder.locked then tryLock(eng, holder, 0) end
					end
				end
				-- The last one everybody waited for may have left.
				if stillOpen(eng) and allLocked(eng) then resolveBattle(eng) end
			end
		end
	end
	Victory.EndCaptureBatch()
end

function MilitaryService.DebugAdvance(seconds: number): (boolean, string)
	if typeof(seconds) ~= "number" or seconds ~= seconds then
		return false, "Need seconds."
	end
	for _, eng in engagements do
		eng.startedAt -= seconds
		if eng.travel then eng.travel.arrivesAt -= seconds;eng.travel.launchedAt -= seconds;eng.nextTransportCheck = nil end
		if eng.presentationUntil then
			eng.presentationUntil -= seconds
		end
	end
	tickEngagements()
	pushAllPlayers()
	return true, "Advanced military timers."
end

-- Optional correlated recruitment receipts. Legacy server/admin calls retain their API.
local lastRecruitReceipt: { [Player]: any } = {}
local function sendRecruitReceipt(player: Player, requestId: any, amount: any, ok: boolean, message: string)
	local receipt = { requestId = requestId, amount = amount, accepted = ok, message = message }
	MatchState.Send(serverPush, player, "RecruitResult", HttpService:JSONEncode(receipt))
	return receipt
end

local function onClientIntent(player: Player, action: any, a: any, b: any, c: any, d: any, e: any)
	if typeof(action) ~= "string" then
		noticePlayer(player, "Invalid request.")
		return
	end
	if action == "Ready" then
		pushPlayer(player)
		return
	end
	local fromId = Hierarchy.GetRulerIdForUserId(player.UserId)
	if not fromId then
		if action == "Recruit" and typeof(b) == "number" and b == b and b >= 1 and b <= 2147483647 and b % 1 == 0 then sendRecruitReceipt(player, b, nil, false, "No ruler record.") end
		noticePlayer(player, "No ruler record.")
		return
	end
	if action == "Recruit" then
		if b ~= nil then
			if typeof(b) ~= "number" or b ~= b or b < 1 or b > 2147483647 or b % 1 ~= 0 then
				noticePlayer(player, "Invalid recruitment request.")
				return
			end
			local previous = lastRecruitReceipt[player]
			if previous and b <= previous.requestId then
				if b == previous.requestId and a == previous.amount and c == previous.provinceId and d == previous.revision and e == previous.townLevel then
					MatchState.Send(serverPush, player, "RecruitResult", HttpService:JSONEncode(previous))
				else
					sendRecruitReceipt(player, b, nil, false, "Outdated recruitment request. Try again.")
				end
				return
			end
		end
		local validSelection = typeof(c) == "string" and typeof(d) == "number" and typeof(e) == "number"
		local ok, result = false, "Select a current personal recruitment province."
		if validSelection then ok, result = MilitaryService.Recruit(fromId, a, c, d, e) end
		if b ~= nil then
			local receipt = sendRecruitReceipt(player, b, if typeof(a) == "number" and a == a and math.abs(a) < math.huge then a else nil, ok, result)
			receipt.provinceId = if typeof(c) == "string" then c else nil
			receipt.revision = if typeof(d) == "number" and d == d and math.abs(d) < math.huge then d else nil
			receipt.townLevel = if typeof(e) == "number" and e == e and math.abs(e) < math.huge then e else nil
			lastRecruitReceipt[player] = receipt
		end
		noticePlayer(player, result)
		if not ok then
			return
		end
		return
	end
	if action == "RecruitMax" then
		local ok, result = false, "Select a personally owned recruitment province."
		if typeof(a) == "string" then ok, result = MilitaryService.RecruitMax(fromId, a) end
		noticePlayer(player, result)
		return
	end
	if action == "SetCommit" then
		if typeof(a) ~= "string" then
			noticePlayer(player, "Invalid war.")
			return
		end
		local ok, result = MilitaryService.SetCommit(fromId, a, b)
		-- Receipt only: existing validated integer intent remains the sole mutation path.
		MatchState.Send(serverPush, player, "CommitResult", HttpService:JSONEncode({
			warId = a, amount = if typeof(b) == "number" and b == b and math.abs(b) < math.huge then b else nil, accepted = ok, message = result,
		}))
		if not ok then
			noticePlayer(player, result)
		end
		return
	end
	if action == "LockCommit" then
		if typeof(a) ~= "string" then
			noticePlayer(player, "Invalid war.")
			return
		end
		local ok, result = MilitaryService.LockCommit(fromId, a)
		noticePlayer(player, result)
		return
	end
	noticePlayer(player, "Unknown action.")
end

function MilitaryService.Start()
	if started then
		return
	end
	started = true

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	clientIntent = remotesFolder:WaitForChild("MilitaryClientEvent") :: RemoteEvent
	serverPush = remotesFolder:WaitForChild("MilitaryServerEvent") :: RemoteEvent
	MatchState.ConnectIntent(clientIntent, onClientIntent)
	Buildings.Changed:Connect(pushAllPlayers)
	Sight.OnView(pushPlayer)
	Territory.OwnershipChanged:Connect(function()
		syncHolders()
		syncHelpers()
		pushAllPlayers()
	end)
	for _, changed in { Diplomacy.StateChanged, require(script.Parent.PoliticalPermissionsService).Changed.Event } do
		changed:Connect(function()
			syncHelpers()
			pushAllPlayers()
		end)
	end
	Players.PlayerRemoving:Connect(function(player) lastRecruitReceipt[player] = nil end)

	for _, ruler in Hierarchy.GetSnapshot().rulers do
		ensurePool(ruler.rulerId)
	end

	local debugFolder = ServerScriptService:FindFirstChild("MilitaryDebug")
	if debugFolder then
		debugFolder:Destroy()
	end
	debugFolder = Instance.new("Folder")
	debugFolder.Name = "MilitaryDebug"
	debugFolder.Parent = ServerScriptService
	local help = Instance.new("StringValue")
	help.Name = "Help"
	help.Value =
		"Invoke('Inspect'| 'SetTroops'| 'AddTroops'| 'InspectWar'| 'SelfTest'| 'SetSeed'| 'SetDiag', ...). Prefer AdminBridge/Kohl."
	help.Parent = debugFolder
	debugSnapshot = Instance.new("StringValue")
	debugSnapshot.Name = "LastSnapshot"
	debugSnapshot.Parent = debugFolder
	local invoke = Instance.new("BindableFunction")
	invoke.Name = "Invoke"
	invoke.Parent = debugFolder
	invoke.OnInvoke = function(action: any, a: any, b: any, c: any)
		if action == "Inspect" then
			local snap = MilitaryService.GetInspect(tostring(a))
			local encoded = if snap then HttpService:JSONEncode(snap) else "No troop state."
			print("[Military] debug Inspect", encoded)
			return snap ~= nil, encoded
		elseif action == "InspectWar" then
			local snap = MilitaryService.GetEngagementInspect(tostring(a))
			local encoded = if snap then HttpService:JSONEncode(snap) else "No engagement."
			print("[Military] debug InspectWar", encoded)
			return snap ~= nil, encoded
		elseif action == "SetTroops" then
			local ok, result = MilitaryService.DebugSetTroops(tostring(a), tonumber(b) or -1)
			print("[Military] debug SetTroops", ok, result)
			return ok, result
		elseif action == "AddTroops" then
			local ok, result = MilitaryService.DebugAddTroops(tostring(a), tonumber(b) or 0)
			print("[Military] debug AddTroops", ok, result)
			return ok, result
		elseif action == "SetSeed" then
			local ok, result = MilitaryService.DebugSetSeed(tonumber(a) or 0)
			print("[Military] debug SetSeed", ok, result)
			return ok, result
		elseif action == "SetDiag" then
			local ok, result = MilitaryService.DebugSetDiag(a == true or a == "true" or a == 1)
			print("[Military] debug SetDiag", ok, result)
			return ok, result
		elseif action == "SelfTest" then
			local ok, result = MilitaryCombat.SelfTest()
			print("[Military] SelfTest", ok, result)
			return ok, result
		elseif action == "Advance" then
			local ok, result = MilitaryService.DebugAdvance(tonumber(a) or 0)
			print("[Military] debug Advance", ok, result)
			return ok, result
		elseif action == "Recruit" then
			local amount = if typeof(b) == "number" then b else b
			local ok, result = MilitaryService.Recruit(tostring(a), amount)
			print("[Military] debug Recruit", ok, result)
			return ok, result
		elseif action == "RecruitMax" then
			local ok, result = MilitaryService.RecruitMax(tostring(a))
			print("[Military] debug RecruitMax", ok, result)
			return ok, result
		elseif action == "SetCommit" then
			local ok, result = MilitaryService.SetCommit(tostring(a), tostring(b), c)
			print("[Military] debug SetCommit", ok, result)
			return ok, result
		elseif action == "LockCommit" then
			local ok, result = MilitaryService.LockCommit(tostring(a), tostring(b))
			print("[Military] debug LockCommit", ok, result)
			return ok, result
		end
		return false, "Unknown action."
	end

	_G.__MilitaryV01 = MilitaryService

	Hierarchy.RulerCreated:Connect(function(rulerId: string)
		ensurePool(rulerId)
		pushAllPlayers()
	end)
	Hierarchy.RulerRemoving:Connect(function(rulerId: string)
		totalByRuler[rulerId] = nil
		notifyTotal(rulerId)
		for warId, byRuler in reserved do
			byRuler[rulerId] = nil
			if next(byRuler) == nil then
				reserved[warId] = nil
			end
		end
		for warId, guards in supports do
			for i = #guards, 1, -1 do if guards[i].rulerId == rulerId then table.remove(guards, i) end end
			if #guards == 0 then supports[warId] = nil end
		end
		for _, eng in engagements do
			if eng.mechanicallyResolved then continue end
			eng.friends[rulerId] = nil
			for role, helper in eng.helpers do if helper.rulerId == rulerId then eng.helpers[role] = nil end end
		end
		pushAllPlayers()
	end)

	Hierarchy.StateChanged:Connect(function()
		syncHelpers()
		pushAllPlayers()
	end)
	RunService.Heartbeat:Connect(tickEngagements)

	Players.PlayerAdded:Connect(function(player)
		task.defer(function()
			if player.Parent then
				pushPlayer(player)
			end
		end)
	end)

	pushAllPlayers()
	print("[Military] service started")
end

function MilitaryService.PublishMatch() pushAllPlayers() end

function MilitaryService.ResetMatch()
	assert(MatchState.IsResetting())
	totalByRuler, reserved, supports, engagements, lastRecruitReceipt = {}, {}, {}, {}, {}
	rngSeed, diagEnabled = nil, false
	for _, ruler in Hierarchy.GetSnapshot().rulers do ensurePool(ruler.rulerId) end
end

return MilitaryService
