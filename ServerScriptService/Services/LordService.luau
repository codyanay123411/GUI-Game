--!strict
-- AI lords: appointment, the lord's own record, their loyalty and what they do with their gold. Hierarchy, Territory, Economy and
-- Military keep owning the ruler, land, gold and troops they already own.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Economy = require(script.Parent.EconomyService)
local Buildings = require(script.Parent.BuildingService)
local Warfare = require(script.Parent.WarfareService)
local Military = require(script.Parent.MilitaryService)
local Travel = require(script.Parent.RulerTravelService)
local Match = require(script.Parent.MatchState)
local Sight = require(script.Parent.SightService)
local Config = require(ReplicatedStorage.Shared.Config.LordConfig)
local Policy = require(ReplicatedStorage.Shared.Util.LordPolicy)
local RecruitmentPolicy = require(ReplicatedStorage.Shared.Util.RecruitmentPolicy)
local BuildingConfig = require(ReplicatedStorage.Shared.Config.BuildingConfig)
local Service = {}

type Lord = {
	-- 0 to 100. Never sent to anyone; the direct liege sees a word and a reason.
	loyalty: number,
	-- Server times. nearAt is when their liege was last in or next to their province.
	nearAt: number,
	abandonedAt: number?,
	giftAt: number?,
	-- Seconds until they break away. Runs down only while nobody is attacking them.
	leavesIn: number?,
	-- A recent battle or gift, shown as the reason for a while.
	event: string?,
	eventAt: number?,
	-- Where the lord is now. They start at home and do not travel yet.
	provinceId: string,
	nextThoughtAt: number,
	-- "Build" or "Arm" once their liege has chosen; until then the lord judges by their borders.
	focus: string?,
	-- When they last told their liege something, and last warned of a rival at the border.
	reportAt: number?,
	borderAt: number?,
	-- Rival rulers standing next door right now, so each visit is told once.
	rivals: { [string]: boolean }?,
}

local REFRESH_SECONDS = 1
local started = false
local lords: { [string]: Lord } = {}
local receipts: { [Player]: any } = {}
local lastPayload: { [Player]: string } = {}
local push: RemoteEvent

local function placeName(territoryId: string): string
	for _, province in Territory.GetMapDefinition().territories do
		if province.id == territoryId then return province.displayName end
	end
	return territoryId
end

-- A name nobody in this match has yet.
function Service.PickName(): string
	local used, free = {}, {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do used[ruler.displayName] = true end
	for _, name in Config.Names do if not used[name .. " (AI)"] then table.insert(free, name) end end
	if #free > 0 then return free[math.random(1, #free)] .. " (AI)" end
	local number = 2
	while used[Config.Names[1] .. " " .. number .. " (AI)"] do number += 1 end
	return Config.Names[1] .. " " .. number .. " (AI)"
end

function Service.Get(rulerId: string): Lord?
	local lord = lords[rulerId]
	return if lord then table.clone(lord) else nil
end

local function notice(rulerId: string, message: string)
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId ~= rulerId or not ruler.hasUser then continue end
		local player = Players:GetPlayerByUserId(ruler.userId)
		if player then Match.Send(push, player, "Notice", message) end
	end
end

local function nameOf(rulerId: string): string
	for _, ruler in Hierarchy.GetSnapshot().rulers do if ruler.rulerId == rulerId then return ruler.displayName end end
	return "A lord"
end

local function since(at: number?): number
	return if at then workspace:GetServerTimeNow() - at else math.huge
end

local function changeLoyalty(lord: Lord, amount: number, event: string?)
	lord.loyalty = math.clamp(lord.loyalty + amount, 0, 100)
	if event then lord.event, lord.eventAt = event, workspace:GetServerTimeNow() end
end

-- Something their liege did. It also ends a warning.
local function please(rulerId: string, liegeId: string, amount: number, event: string)
	local lord = lords[rulerId]
	changeLoyalty(lord, amount, event)
	if not lord.leavesIn then return end
	lord.leavesIn = nil
	lord.loyalty = math.max(lord.loyalty, Config.Loyalty.KeptAt)
	notice(liegeId, nameOf(rulerId) .. " will stay.")
end

-- Their liege link is all that changes: land, buildings, gold and troops stay with the lord.
local function breakAway(rulerId: string, liegeId: string)
	local lord = lords[rulerId]
	local name, liegeName, place = nameOf(rulerId), nameOf(liegeId), placeName(lord.provinceId)
	if not Hierarchy.ReleaseLord(rulerId) then return end
	lord.leavesIn, lord.event, lord.eventAt = nil, nil, nil
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.hasUser and Sight.Follows(ruler.rulerId, lord.provinceId, { rulerId, liegeId }) then
			notice(ruler.rulerId, if ruler.rulerId == liegeId then string.format("%s left your realm and kept %s.", name, place)
				else string.format("%s broke away from %s.", name, liegeName))
		end
	end
end

-- Lords whose direct liege has fewer troops than all of that liege's lords together.
local function outnumberedLieges(liegeOf: { [string]: string? }): { [string]: boolean }
	local troops, result = {}, {}
	for rulerId in lords do
		local liegeId = liegeOf[rulerId]
		if liegeId then troops[liegeId] = (troops[liegeId] or 0) + Military.GetTotalTroops(rulerId) end
	end
	for liegeId, total in troops do result[liegeId] = Military.GetTotalTroops(liegeId) < total end
	return result
end

local function lieges(): { [string]: string? }
	local result = {}
	-- A snapshot writes "" for a ruler without a liege.
	for _, ruler in Hierarchy.GetSnapshot().rulers do if ruler.liegeId ~= "" then result[ruler.rulerId] = ruler.liegeId end end
	return result
end

-- A short line to their liege (Director ruling 2026-12-20). Words only, and never more often than ReportSeconds.
local function report(rulerId: string, message: string, border: boolean?)
	local lord = lords[rulerId]
	local liegeId = lieges()[rulerId]
	if not lord or not liegeId or Match.IsEnded() then return end
	if since(if border then lord.borderAt else lord.reportAt) < Config.ReportSeconds then return end
	if border then lord.borderAt = workspace:GetServerTimeNow() else lord.reportAt = workspace:GetServerTimeNow() end
	notice(liegeId, message)
end

-- A lord tells their liege when a rival ruler comes to stand next door, if the lord can see them there.
local function watchBorders()
	if Match.IsEnded() or Match.IsResetting() or next(lords) == nil then return end
	local liegeOf = lieges()
	local roots, names = {}, {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do roots[ruler.rulerId] = ruler.rootRulerId; names[ruler.rulerId] = ruler.displayName end
	local standing: { [string]: { string } } = {}
	for _, row in Travel.GetSnapshot().rulers do
		if row.trip then continue end
		standing[row.provinceId] = standing[row.provinceId] or {}
		table.insert(standing[row.provinceId], row.rulerId)
	end
	local neighbors = {}
	for _, province in Territory.GetMapDefinition().territories do neighbors[province.id] = province.adjacentIds end
	for lordId, lord in lords do
		if not liegeOf[lordId] then continue end
		local seen = {}
		for _, id in neighbors[lord.provinceId] or {} do
			for _, rulerId in standing[id] or {} do
				-- Lords never leave home, so only rulers who travel are news.
				if lords[rulerId] or roots[rulerId] == roots[lordId] or not Sight.SeesFigure(lordId, rulerId) then continue end
				seen[rulerId] = true
				if not (lord.rivals and lord.rivals[rulerId]) then
					report(lordId, string.format("%s: %s is near %s.", names[lordId] or "Your lord", names[rulerId] or "A rival", placeName(lord.provinceId)), true)
				end
			end
		end
		lord.rivals = seen
	end
end

local function updateLoyalty(seconds: number)
	if Match.IsEnded() or Match.IsResetting() or next(lords) == nil then return end
	local liegeOf = lieges()
	local outnumbered = outnumberedLieges(liegeOf)
	-- Only rulers standing or fighting somewhere. Riding or sailing past doesn't count.
	local standing = {}
	for _, row in Travel.GetSnapshot().rulers do if not row.trip then standing[row.rulerId] = row.provinceId end end
	local neighbors = {}
	for _, province in Territory.GetMapDefinition().territories do neighbors[province.id] = province.adjacentIds end
	local warning: { [string]: { string } }, leaving: { string } = {}, {}
	for rulerId, lord in lords do
		local liegeId = liegeOf[rulerId]
		if not liegeId then continue end
		local at = standing[liegeId]
		local here = at == lord.provinceId
		if at and (here or table.find(neighbors[lord.provinceId], at)) then lord.nearAt = workspace:GetServerTimeNow() end
		local contested = Warfare.IsContested(lord.provinceId)
		if lord.leavesIn then
			if here then please(rulerId, liegeId, 0, "You came to them")
			elseif not contested then
				lord.leavesIn -= seconds
				if lord.leavesIn <= 0 then table.insert(leaving, rulerId) end
			end
			continue
		end
		if lord.loyalty > 0 or contested then
			changeLoyalty(lord, Policy.LoyaltyDrift(since(lord.nearAt) < Config.Loyalty.NearSeconds, outnumbered[liegeId]) * seconds / 60)
		end
		if lord.loyalty > 0 or contested then continue end
		if here then
			-- Nobody walks out while their liege is standing there.
			lord.loyalty = Config.Loyalty.KeptAt
		else
			lord.leavesIn = Config.Loyalty.WarningSeconds
			warning[liegeId] = warning[liegeId] or {}
			table.insert(warning[liegeId], rulerId)
		end
	end
	for liegeId, ids in warning do
		notice(liegeId, string.format("%s will leave in %ds. Visit or send gold.", if #ids == 1 then nameOf(ids[1]) else #ids .. " lords", Config.Loyalty.WarningSeconds))
	end
	for _, rulerId in leaving do
		local liegeId = liegeOf[rulerId]
		if liegeId then breakAway(rulerId, liegeId) end
	end
end

-- A lord's province was held. `sent` has an entry for every ruler who could have sent troops.
local function onHeld(territoryId: string, sent: { [string]: number })
	local owner = Territory.GetOwnerRulerId(territoryId)
	local lord = if owner then lords[owner] else nil
	local liegeId = if owner then lieges()[owner] else nil
	if not lord or not liegeId then return end
	local present = Travel.IsPresent(liegeId, territoryId)
	local troops = sent[liegeId]
	-- A liege who isn't the defending ruler can't send troops, so being there is all the help they can give.
	if (troops or 0) > 0 or (troops == nil and present) then
		please(owner :: string, liegeId, Config.Loyalty.Helped, "You fought beside them")
	elseif troops and not present and since(lord.abandonedAt) >= Config.Loyalty.AbandonedSeconds then
		lord.abandonedAt = workspace:GetServerTimeNow()
		changeLoyalty(lord, Config.Loyalty.Abandoned, "They fought off an attack alone")
	end
end

-- Moves gold from the liege to their lord. Nothing is created.
function Service.Gift(liegeId: string, lordId: any): (boolean, string)
	if Match.IsEnded() then return false, "The match is over." end
	local lord = if typeof(lordId) == "string" then lords[lordId] else nil
	if not lord or lieges()[lordId] ~= liegeId then return false, "They aren't your lord." end
	if since(lord.giftAt) < Config.Loyalty.GiftSeconds then return false, "You just sent them gold." end
	if not Economy.TrySpend(liegeId, Config.Loyalty.GiftGold) then return false, string.format("You need %d gold.", Config.Loyalty.GiftGold) end
	assert(Economy.AddGold(lordId, Config.Loyalty.GiftGold))
	lord.giftAt = workspace:GetServerTimeNow()
	please(lordId, liegeId, Config.Loyalty.Gift, "You sent them gold")
	return true, "Gift sent."
end

-- Tester tool, reached only through AdminBridge.
function Service.DebugSetLoyalty(territoryId: any, loyalty: any): (boolean, string)
	if Match.IsEnded() then return false, "Match ended." end
	local owner = if typeof(territoryId) == "string" then Territory.GetOwnerRulerId(territoryId) else nil
	local lord = if owner then lords[owner] else nil
	if not lord or not owner or not lieges()[owner] then return false, "No AI vassal rules that province." end
	if typeof(loyalty) ~= "number" or loyalty ~= loyalty or loyalty < 0 or loyalty > 100 then return false, "Need loyalty from 0 to 100." end
	lord.loyalty, lord.leavesIn, lord.event, lord.eventAt = loyalty, nil, nil, nil
	return true, string.format("%s's loyalty is now %g.", nameOf(owner), loyalty)
end

-- Tests only, and never reachable from a client: lets loyalty run ahead of the clock.
function Service.DebugPassTime(seconds: number)
	for _ = 1, math.floor(seconds / 10) do
		for _, lord in lords do
			lord.nearAt -= 10
			if lord.abandonedAt then lord.abandonedAt -= 10 end
			if lord.giftAt then lord.giftAt -= 10 end
			if lord.eventAt then lord.eventAt -= 10 end
		end
		updateLoyalty(10)
	end
end

local function bordersRival(rulerId: string, territoryId: string): boolean
	local roots = {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do roots[ruler.rulerId] = ruler.rootRulerId end
	for _, province in Territory.GetMapDefinition().territories do
		if province.id ~= territoryId then continue end
		for _, neighborId in province.adjacentIds do
			local owner = Territory.GetOwnerRulerId(neighborId)
			if owner and roots[owner] and roots[owner] ~= roots[rulerId] then return true end
		end
	end
	return false
end

-- What the lord wants next. Choosing is separate from acting, so new choices can be added here.
local function goalOf(rulerId: string, lord: Lord): Policy.Goal?
	local levels, damaged = {}, {}
	for _, kind in { "Farm", "Town", "Castle" } do
		levels[kind] = Buildings.GetLevel(lord.provinceId, kind)
		damaged[kind] = Buildings.IsDamaged(lord.provinceId, kind)
	end
	return Policy.Goal({ threatened = if lord.focus == "Arm" then true elseif lord.focus == "Build" then false else bordersRival(rulerId, lord.provinceId), levels = levels, damaged = damaged,
		troops = Military.GetTotalTroops(rulerId), limit = Buildings.GetArmyCap(rulerId) })
end

-- One thought: buy the next thing if they can pay, through the same rules players use.
function Service.Think(rulerId: string)
	local lord = lords[rulerId]
	-- A removed lord keeps their land until the next event runs, so ask Hierarchy first.
	if not lord or Match.IsEnded() or not Hierarchy.IsAI(rulerId) or Territory.GetOwnerRulerId(lord.provinceId) ~= rulerId then return end
	local goal = goalOf(rulerId, lord)
	local gold = Economy.GetBalance(rulerId)
	if not goal or gold < goal.price then return end
	if goal.action == "Recruit" then
		local batches = RecruitmentPolicy.Batches(gold, Military.GetTotalTroops(rulerId), Buildings.GetArmyCap(rulerId),
			Buildings.GetEffectiveLevel(lord.provinceId, "Town"))
		if batches > 0 and Military.Recruit(rulerId, batches * BuildingConfig.RecruitBatchTroops, lord.provinceId)
			and Buildings.GetArmyCap(rulerId) - Military.GetTotalTroops(rulerId) < BuildingConfig.RecruitBatchTroops then
			report(rulerId, nameOf(rulerId) .. "'s army is full.")
		end
	elseif goal.building then
		if Buildings.PurchaseForRuler(rulerId, goal.building, lord.provinceId, if goal.action == "Repair" then "Repair" else "Purchase") then
			local name, place = nameOf(rulerId), placeName(lord.provinceId)
			report(rulerId, if goal.action == "Repair" then string.format("%s repaired the %s in %s.", name, goal.building, place)
				else string.format("%s built %s %d in %s.", name, goal.building, goal.level or 1, place))
		end
	end
end

-- A lord's loyalty, troops, gold, share and plan are for their direct liege only.
function Service.GetForPlayer(player: Player): any
	local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
	local rows = {}
	if rulerId then
		local outnumbered = outnumberedLieges(lieges())[rulerId] == true
		for _, ruler in Hierarchy.GetSnapshot().rulers do
			local lord = lords[ruler.rulerId]
			if lord and ruler.liegeId == rulerId then
				table.insert(rows, { rulerId = ruler.rulerId, provinceId = lord.provinceId, loyalty = Policy.LoyaltyWord(lord.loyalty),
					leavesIn = if lord.leavesIn then math.max(1, math.ceil(lord.leavesIn)) else nil,
					reason = if since(lord.eventAt) < Config.Loyalty.EventSeconds then lord.event
						else Policy.LoyaltyReason(since(lord.nearAt) < Config.Loyalty.NearSeconds, outnumbered),
					giftReady = since(lord.giftAt) >= Config.Loyalty.GiftSeconds, plan = Policy.GoalText(goalOf(ruler.rulerId, lord)), troops = Military.GetTotalTroops(ruler.rulerId),
					limit = Buildings.GetArmyCap(ruler.rulerId), gold = Economy.GetBalance(ruler.rulerId), share = Economy.GetShare(ruler.rulerId), focus = lord.focus })
			end
		end
	end
	table.sort(rows, function(a, b) return a.rulerId < b.rulerId end)
	return { lords = rows }
end

local function pushPlayer(player: Player, force: boolean?)
	local payload = HttpService:JSONEncode(Service.GetForPlayer(player))
	if force or lastPayload[player] ~= payload then
		lastPayload[player] = payload
		Match.Send(push, player, "State", payload)
	end
end

function Service.PublishMatch()
	if not started then return end
	for _, player in Players:GetPlayers() do pushPlayer(player, true) end
end

-- Checks everything first, then changes ruler, troops and land together without yielding.
function Service.Appoint(liegeId: string, territoryId: any, troops: any, revision: any): (boolean, string, string?)
	if typeof(territoryId) ~= "string" then return false, "Choose one of your provinces." end
	local reason = Policy.Reason({
		ended = Match.IsEnded(),
		owned = Territory.GetOwnerRulerId(territoryId) == liegeId,
		holdings = #Territory.GetOwnedTerritoryIds(liegeId),
		capital = Buildings.GetCapital(liegeId) == territoryId,
		contested = Warfare.IsContested(territoryId),
		sailing = Warfare.HasFleetFrom(territoryId),
	})
	if reason then return false, reason end
	if Hierarchy.IsAI(liegeId) then return false, "AI lords can't appoint lords." end
	if revision ~= Territory.GetOwnershipRevision(territoryId) then return false, "This province changed. Try again." end
	if Travel.MustGo(liegeId, territoryId) then return false, "You have to be there." end
	local army = Military.GetInspect(liegeId)
	if not army then return false, "You have no army yet." end
	if typeof(troops) ~= "number" or troops ~= troops or troops < 0 or troops % 1 ~= 0 then return false, "Choose how many troops to leave." end
	if troops > army.available then return false, "You don't have that many troops ready." end
	if troops > Policy.MaxTroops(army.available, Buildings.GetEffectiveLevel(territoryId, "Town")) then return false, "That's more troops than they can lead." end

	local name = Service.PickName()
	local lordId = Hierarchy.StageLord(liegeId, name)
	-- A random first thought keeps lords from all acting at once.
	lords[lordId] = { loyalty = Config.Loyalty.Start, nearAt = workspace:GetServerTimeNow(), provinceId = territoryId, nextThoughtAt = os.clock() + math.random() * Config.ThinkSeconds }
	Economy.AdmitLord(lordId, Config.StartingGold)
	assert(Military.AdmitLord(liegeId, lordId, troops))
	Hierarchy.PublishLord(lordId)
	assert(Territory.SetOwner(territoryId, lordId))
	Military.PublishTroopTransfer(liegeId, lordId)
	return true, name .. " now rules " .. placeName(territoryId) .. ".", lordId
end

-- The liege picks what their lord spends on first (Director ruling 2026-12-20). Prices, limits and the lord's gold are unchanged.
function Service.Focus(liegeId: string, lordId: any, focus: any): (boolean, string)
	if Match.IsEnded() then return false, "The match is over." end
	local lord = if typeof(lordId) == "string" then lords[lordId] else nil
	if not lord or lieges()[lordId] ~= liegeId then return false, "They aren't your lord." end
	if focus ~= "Build" and focus ~= "Arm" and focus ~= "Own" then return false, "Choose buildings, the army or their choice." end
	-- "Own" hands the choice back to the lord.
	lord.focus = if focus == "Own" then nil else focus
	return true, ""
end

-- Runs a numbered request once. Asking again gets the same answer.
local function answer(player: Player, kind: string, requestId: any, run: (string) -> (boolean, string), territoryId: any?)
	if typeof(requestId) ~= "number" or requestId % 1 ~= 0 or requestId < 1 or requestId > 2147483647 then return end
	local result = receipts[player]
	if not result or requestId > result.requestId then
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		local ok, message = false, "You're not ruling anyone in this match."
		if rulerId then ok, message = run(rulerId) end
		result = { kind = kind, requestId = requestId, accepted = ok, message = message,
			territoryId = if typeof(territoryId) == "string" then string.sub(territoryId, 1, 128) else "" }
		receipts[player] = result
	elseif requestId < result.requestId then
		return -- An older request already has its answer.
	end
	Match.Send(push, player, result.kind, HttpService:JSONEncode(result))
end

function Service.ResetMatch()
	assert(Match.IsResetting())
	lords, receipts, lastPayload = {}, {}, {}
end

function Service.Start()
	if started then return end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local function remote(name: string): RemoteEvent
		local item = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
		assert(item:IsA("RemoteEvent"))
		item.Name = name
		item.Parent = remotes
		return item
	end
	push = remote("LordsServerEvent")
	Match.ConnectIntent(remote("LordsClientEvent"), function(player, action, target, second, revision, requestId)
		if action == "Ready" then pushPlayer(player, true)
		elseif action == "Appoint" then
			answer(player, "AppointResult", requestId, function(rulerId) return Service.Appoint(rulerId, target, second, revision) end, target)
		elseif action == "Gift" then
			answer(player, "GiftResult", second, function(rulerId) return Service.Gift(rulerId, target) end)
			pushPlayer(player)
		elseif action == "Focus" then
			local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
			if rulerId then Service.Focus(rulerId, target, second) end
			pushPlayer(player)
		end
	end)
	Military.SetHeldObserver(onHeld)
	Hierarchy.RulerRemoving:Connect(function(rulerId: string) lords[rulerId] = nil end)
	Players.PlayerRemoving:Connect(function(player) receipts[player] = nil; lastPayload[player] = nil end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(REFRESH_SECONDS)
			local at, due = os.clock(), {}
			updateLoyalty(at - last)
			watchBorders()
			last = at
			for rulerId, lord in lords do if at >= lord.nextThoughtAt then table.insert(due, rulerId) end end
			for _, rulerId in due do
				lords[rulerId].nextThoughtAt = at + Config.ThinkSeconds
				task.spawn(Service.Think, rulerId)
			end
			if not Match.IsResetting() then for _, player in Players:GetPlayers() do pushPlayer(player) end end
		end
	end)
	_G.__LordsV01 = Service
end

return Service
