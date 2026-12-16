--!strict
-- AI lords: appointment, the lord's own record and what they do with their gold. Hierarchy, Territory, Economy and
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
local Match = require(script.Parent.MatchState)
local Config = require(ReplicatedStorage.Shared.Config.LordConfig)
local Policy = require(ReplicatedStorage.Shared.Util.LordPolicy)
local RecruitmentPolicy = require(ReplicatedStorage.Shared.Util.RecruitmentPolicy)
local BuildingConfig = require(ReplicatedStorage.Shared.Config.BuildingConfig)
local Service = {}

type Lord = {
	-- Every lord is loyal today. Betrayal would change this value, not the code around it.
	loyalty: "Loyal",
	-- Where the lord is now. They start at home and do not travel yet.
	provinceId: string,
	nextThoughtAt: number,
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

local function pickName(): string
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
	return Policy.Goal({ threatened = bordersRival(rulerId, lord.provinceId), levels = levels, damaged = damaged,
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
		if batches > 0 then Military.Recruit(rulerId, batches * BuildingConfig.RecruitBatchTroops, lord.provinceId) end
	elseif goal.building then
		Buildings.PurchaseForRuler(rulerId, goal.building, lord.provinceId, if goal.action == "Repair" then "Repair" else "Purchase")
	end
end

-- A lord's troops, gold, share and plan are for their direct liege only.
function Service.GetForPlayer(player: Player): any
	local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
	local rows = {}
	if rulerId then
		for _, ruler in Hierarchy.GetSnapshot().rulers do
			local lord = lords[ruler.rulerId]
			if lord and ruler.liegeId == rulerId then
				table.insert(rows, { rulerId = ruler.rulerId, plan = Policy.GoalText(goalOf(ruler.rulerId, lord)), troops = Military.GetTotalTroops(ruler.rulerId),
					limit = Buildings.GetArmyCap(ruler.rulerId), gold = Economy.GetBalance(ruler.rulerId), share = Economy.GetShare(ruler.rulerId) })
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
	local army = Military.GetInspect(liegeId)
	if not army then return false, "You have no army yet." end
	if typeof(troops) ~= "number" or troops ~= troops or troops < 0 or troops % 1 ~= 0 then return false, "Choose how many troops to leave." end
	if troops > army.available then return false, "You don't have that many troops ready." end
	if troops > Policy.MaxTroops(army.available, Buildings.GetEffectiveLevel(territoryId, "Town")) then return false, "That's more troops than they can lead." end

	local name = pickName()
	local lordId = Hierarchy.StageLord(liegeId, name)
	-- A random first thought keeps lords from all acting at once.
	lords[lordId] = { loyalty = "Loyal", provinceId = territoryId, nextThoughtAt = os.clock() + math.random() * Config.ThinkSeconds }
	Economy.AdmitLord(lordId, Config.StartingGold)
	assert(Military.AdmitLord(liegeId, lordId, troops))
	Hierarchy.PublishLord(lordId)
	assert(Territory.SetOwner(territoryId, lordId))
	Military.PublishTroopTransfer(liegeId, lordId)
	return true, name .. " now rules " .. placeName(territoryId) .. ".", lordId
end

local function onAppoint(player: Player, territoryId: any, troops: any, revision: any, requestId: any)
	if typeof(requestId) ~= "number" or requestId % 1 ~= 0 or requestId < 1 or requestId > 2147483647 then return end
	local result = receipts[player]
	if not result or requestId > result.requestId then
		local liegeId = Hierarchy.GetRulerIdForUserId(player.UserId)
		local ok, message = false, "You're not ruling anyone in this match."
		if liegeId then ok, message = Service.Appoint(liegeId, territoryId, troops, revision) end
		result = { requestId = requestId, accepted = ok, message = message,
			territoryId = if typeof(territoryId) == "string" then string.sub(territoryId, 1, 128) else "" }
		receipts[player] = result
	elseif requestId < result.requestId then
		return -- An older request already has its answer.
	end
	Match.Send(push, player, "AppointResult", HttpService:JSONEncode(result))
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
	Match.ConnectIntent(remote("LordsClientEvent"), function(player, action, territoryId, troops, revision, requestId)
		if action == "Ready" then pushPlayer(player, true)
		elseif action == "Appoint" then onAppoint(player, territoryId, troops, revision, requestId) end
	end)
	Hierarchy.RulerRemoving:Connect(function(rulerId: string) lords[rulerId] = nil end)
	Players.PlayerRemoving:Connect(function(player) receipts[player] = nil; lastPayload[player] = nil end)
	task.spawn(function()
		while true do
			task.wait(REFRESH_SECONDS)
			local at, due = os.clock(), {}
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
