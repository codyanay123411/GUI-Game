--!strict
-- Independent AI rulers: when they appear and what they decide. They act only through the calls players use,
-- so Warfare, Military, Travel, Economy and Buildings keep every rule. Appointed AI lords belong to LordService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Economy = require(script.Parent.EconomyService)
local Buildings = require(script.Parent.BuildingService)
local Warfare = require(script.Parent.WarfareService)
local Military = require(script.Parent.MilitaryService)
local Neutral = require(script.Parent.NeutralDefenseService)
local Travel = require(script.Parent.RulerTravelService)
local Lords = require(script.Parent.LordService)
local Match = require(script.Parent.MatchState)
local Sight = require(script.Parent.SightService)
local Policy = require(script.Parent.AIRulerPolicy)
local Settings = require(script.Parent.MatchSettings)
local Config = require(ReplicatedStorage.Shared.Config.AIRulerConfig)
local BuildingConfig = require(ReplicatedStorage.Shared.Config.BuildingConfig)
local MilitaryConfig = require(ReplicatedStorage.Shared.Config.MilitaryConfig)
local RecruitmentPolicy = require(ReplicatedStorage.Shared.Util.RecruitmentPolicy)
local Service = {}

-- `lost`: provinces to take back, by id. `tried`: one attempt each, for the whole match.
type Loss = { takerId: string, readyAt: number, endsAt: number }
type AIRuler = { nextAttackAt: number, lost: { [string]: Loss }, tried: { [string]: boolean }, spokeAt: number }

local THINK_SECONDS = 1
local started = false
local rulers: { [string]: AIRuler } = {}
-- The match they were last created for.
local filledGeneration: number? = nil
local countOverride: number? = nil
-- Kept after a ruler is gone, so their fall can still be told.
local names: { [string]: string } = {}

-- One short line from an AI ruler (Director ruling 2026-12-20). Words only, and at most one per ruler in SpeakSeconds.
local function speak(rulerId: string, toIds: { string }, message: string)
	local ruler = rulers[rulerId]
	if not ruler or os.clock() - ruler.spokeAt < Config.SpeakSeconds then return end
	ruler.spokeAt = os.clock()
	for _, id in toIds do Warfare.NotifyRuler(id, message) end
end

local function attackDelay(): number
	return Config.AttackEverySeconds * (0.7 + math.random() * 0.6)
end

local function unclaimed(): { any }
	local free = {}
	for _, province in Territory.GetMapDefinition().territories do
		if province.conquerable ~= false and not Territory.GetOwnerRulerId(province.id) then table.insert(free, province) end
	end
	return free
end

local function pickStart(): string?
	return Territory.PickStart(function(province) return province.conquerable ~= false and not Warfare.IsContested(province.id) end)
end

-- After the players have their land, so nobody loses a start to an AI ruler.
local function fill()
	filledGeneration = Match.GetGeneration()
	for _ = 1, countOverride or Settings.Get("aiRulers") do
		local start = pickStart()
		if not start then return end
		local name = Lords.PickName()
		local rulerId = Hierarchy.CreateAIRuler(name)
		names[rulerId] = name
		rulers[rulerId] = { nextAttackAt = os.clock() + Config.FirstMoveSeconds + math.random() * Config.AttackEverySeconds, lost = {}, tried = {}, spokeAt = -math.huge }
		assert(Territory.SetOwner(start, rulerId))
	end
end

local function canGrow(rulerId: string): boolean
	return #Territory.GetOwnedTerritoryIds(rulerId) < Config.MaxProvinces and #unclaimed() > Config.KeepUnclaimed
end

-- Where they stand, or nil on the road and in battles elsewhere.
local function standingIn(rulerId: string): string?
	for _, id in Territory.GetOwnedTerritoryIds(rulerId) do if not Travel.MustGo(rulerId, id) then return id end end
	return nil
end

-- Buys one thing where they are. Returns the province to ride to when the next thing they can afford is elsewhere.
local function spend(rulerId: string): string?
	local provinces: { Policy.Province } = {}
	for _, id in Territory.GetOwnedTerritoryIds(rulerId) do
		local levels, damaged = {}, {}
		for _, kind in { "Farm", "Town", "Castle" } do
			levels[kind] = Buildings.GetLevel(id, kind)
			damaged[kind] = Buildings.IsDamaged(id, kind)
		end
		table.insert(provinces, { id = id, levels = levels, damaged = damaged })
	end
	local troops, limit, gold = Military.GetTotalTroops(rulerId), Buildings.GetArmyCap(rulerId), Economy.GetBalance(rulerId)
	local goal = Policy.Goal({ growing = canGrow(rulerId) or next(rulers[rulerId].lost) ~= nil, troops = troops, limit = limit, here = standingIn(rulerId), provinces = provinces })
	if not goal or gold < goal.price then return nil end
	if Travel.MustGo(rulerId, goal.provinceId) then return goal.provinceId end
	if goal.action == "Recruit" then
		local batches = RecruitmentPolicy.Batches(gold, troops, limit, Buildings.GetEffectiveLevel(goal.provinceId, "Town"))
		if batches > 0 then Military.Recruit(rulerId, batches * BuildingConfig.RecruitBatchTroops, goal.provinceId) end
	elseif goal.building then
		Buildings.PurchaseForRuler(rulerId, goal.building, goal.provinceId, if goal.action == "Repair" then "Repair" else "Purchase")
	end
	return nil
end

-- Leads one defense at a time: the one that ends soonest among those they can reach. True while anything of theirs is attacked.
local function defend(rulerId: string, wars: { any }): boolean
	local attacks = {}
	for _, war in wars do
		if Territory.GetOwnerRulerId(war.targetTerritoryId) ~= rulerId then continue end
		local battle: any = Military.GetEngagementInspect(war.warId)
		if not battle then continue end
		local deadline = if battle.travel then battle.travel.arrivesAt + MilitaryConfig.CommitWindowSeconds else battle.windowEndsAt
		table.insert(attacks, { warId = war.warId, target = war.targetTerritoryId, deadline = deadline, sailing = battle.travel ~= nil,
			open = not battle.mechanicallyResolved and not battle.defender.locked })
	end
	table.sort(attacks, function(a, b) return if a.deadline == b.deadline then a.warId < b.warId else a.deadline < b.deadline end)
	local leading = false
	for _, attack in attacks do
		if not attack.open then continue end
		if Travel.IsPresent(rulerId, attack.target) then
			if not leading and not attack.sailing then Military.CommitAll(rulerId, attack.warId) end
			leading = true
		elseif not leading and not Travel.IsFighting(rulerId) then
			local seconds = Travel.SecondsTo(rulerId, attack.target)
			if seconds and workspace:GetServerTimeNow() + seconds < attack.deadline then
				leading = Travel.Go(rulerId, attack.target)
			elseif not attack.sailing then
				-- Too far: the locals fight alone, and the attacker doesn't have to wait.
				Military.CommitAll(rulerId, attack.warId)
			end
		end
	end
	return #attacks > 0
end

local function rootOf(rulerId: string?): string?
	for _, ruler in Hierarchy.GetSnapshot().rulers do if ruler.rulerId == rulerId then return ruler.rootRulerId end end
	return nil
end

-- One try for each province lost, only against the realm that took it and only with a fair chance.
local function retake(rulerId: string)
	local ruler = rulers[rulerId]
	local now = os.clock()
	local ready = {}
	for id, loss in ruler.lost do
		local holder = rootOf(Territory.GetOwnerRulerId(id))
		if now >= loss.endsAt or not holder or holder ~= rootOf(loss.takerId) then ruler.lost[id] = nil
		elseif now >= loss.readyAt then table.insert(ready, id) end
	end
	table.sort(ready)
	local position = Travel.GetPosition(rulerId)
	local army: any = Military.GetInspect(rulerId)
	if not position or position.trip or Travel.IsFighting(rulerId) or not army then return end
	for _, id in ready do
		local seconds = Travel.SecondsTo(rulerId, id)
		if not seconds or not Warfare.CheckDeclaration(rulerId, id) or army.available < Military.ExpectedDefense(id, seconds) * Config.RetakeMargin then continue end
		if not Warfare.Attack(rulerId, id) then continue end
		ruler.lost[id] = nil
		ruler.tried[id] = true
		ruler.nextAttackAt = now + attackDelay()
		local name, place = "An AI ruler", id
		for _, row in Hierarchy.GetSnapshot().rulers do if row.rulerId == rulerId then name = row.displayName end end
		for _, province in Territory.GetMapDefinition().territories do if province.id == id then place = province.displayName end end
		Warfare.NotifyDefenders(id, string.format("%s is riding to retake %s!", name, place))
		return
	end
end

local function grow(rulerId: string)
	local position = Travel.GetPosition(rulerId)
	if not position or position.trip or Travel.IsFighting(rulerId) or not canGrow(rulerId) then return end
	local army: any = Military.GetInspect(rulerId)
	if not army then return end
	local byId = {}
	for _, province in Territory.GetMapDefinition().territories do byId[province.id] = province end
	local best, bestDefenders, bestSeconds = nil, math.huge, math.huge
	for _, ownedId in Territory.GetOwnedTerritoryIds(rulerId) do
		for _, id in byId[ownedId].adjacentIds do
			local militia = Neutral.Get(id)
			if not militia or army.available < militia.current * Config.AttackMargin or not Warfare.CheckDeclaration(rulerId, id) then continue end
			local seconds = Travel.SecondsTo(rulerId, id)
			if not seconds then continue end
			if militia.current < bestDefenders or (militia.current == bestDefenders and seconds < bestSeconds) then
				best, bestDefenders, bestSeconds = id, militia.current, seconds
			end
		end
	end
	if best and Warfare.Attack(rulerId, best) then rulers[rulerId].nextAttackAt = os.clock() + attackDelay() end
end

local function act(rulerId: string)
	local ruler = rulers[rulerId]
	if not ruler or Match.IsEnded() then return end
	local wars = Warfare.GetSnapshot().wars
	for _, war in wars do
		-- An attack begun without choosing troops: everyone goes.
		if war.attackerRootId == rulerId then Military.CommitAll(rulerId, war.warId) end
	end
	local attacked = defend(rulerId, wars)
	local errand = spend(rulerId)
	if attacked then return end
	if next(ruler.lost) then retake(rulerId)
	elseif os.clock() >= ruler.nextAttackAt then grow(rulerId) end
	-- An attack comes first; a ride to spend waits until they are free.
	local position = if errand then Travel.GetPosition(rulerId) else nil
	if errand and position and not position.trip and not Travel.IsFighting(rulerId) then Travel.Go(rulerId, errand) end
end

local function step()
	if Match.IsEnded() or Match.IsResetting() or #Match.GetConnectedPlayers() == 0 then return end
	if filledGeneration ~= Match.GetGeneration() then fill() end
	for rulerId in table.clone(rulers) do task.spawn(act, rulerId) end
end

function Service.IsAIRuler(rulerId: string): boolean
	return rulers[rulerId] ~= nil
end

function Service.ResetMatch()
	assert(Match.IsResetting())
	rulers, filledGeneration, names = {}, nil, {}
end

-- Tests only, and never reachable from a client. Replaces the AI rulers now; nil returns to the match's number.
function Service.DebugSetCount(count: number?)
	countOverride = count
	for rulerId in table.clone(rulers) do Hierarchy.DebugRemoveRuler(rulerId) end
	rulers, filledGeneration = {}, nil
end
-- Tests only: their next attack needs no more waiting, on empty land or to take land back.
function Service.DebugHurry()
	for _, ruler in rulers do
		ruler.nextAttackAt = 0
		for _, loss in ruler.lost do loss.readyAt = 0 end
	end
end

function Service.Start()
	if started then return end
	started = true
	Hierarchy.RulerRemoving:Connect(function(rulerId: string) rulers[rulerId] = nil end)
	Warfare.Captured:Connect(function(territoryId: string, previousId: string?, takerId: string)
		local snapshot = Hierarchy.GetSnapshot().rulers
		local place, neighbors = territoryId, {}
		for _, province in Territory.GetMapDefinition().territories do
			if province.id == territoryId then place, neighbors = province.displayName, province.adjacentIds end
		end
		local function nameOf(id: string): string
			for _, row in snapshot do if row.rulerId == id then return row.displayName end end
			return names[id] or "Someone"
		end
		if not previousId then
			-- They claimed empty land: the rulers next to it hear.
			local near, to = {}, {}
			for _, id in neighbors do
				local owner = Territory.GetOwnerRulerId(id)
				if owner and owner ~= takerId and not near[owner] and Sight.Sees(owner, territoryId) then near[owner] = true; table.insert(to, owner) end
			end
			if rulers[takerId] and #to > 0 then speak(takerId, to, string.format("%s claimed %s, next to your land.", nameOf(takerId), place)) end
		elseif names[previousId] and #Territory.GetOwnedTerritoryIds(previousId) == 0 then
			for _, row in snapshot do
				if row.hasUser and Sight.Follows(row.rulerId, territoryId, { takerId }) then Warfare.NotifyRuler(row.rulerId, string.format("%s's realm has fallen to %s.", names[previousId], nameOf(takerId))) end
			end
			names[previousId] = nil
		elseif names[previousId] then
			speak(previousId, { takerId }, string.format("%s wants %s back.", names[previousId], place))
		end
		local ruler = if previousId then rulers[previousId] else nil
		if not ruler or ruler.tried[territoryId] then return end
		local now = os.clock()
		ruler.lost[territoryId] = { takerId = takerId, readyAt = now + Config.RetakeAfterSeconds, endsAt = now + Config.RetakeWindowSeconds }
	end)
	task.spawn(function()
		while true do
			task.wait(THINK_SECONDS)
			step()
		end
	end)
	_G.__AIRulersV01 = Service
end

return Service
