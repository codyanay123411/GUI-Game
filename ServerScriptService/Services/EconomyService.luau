--!strict

--[[
	Economy / Resources V0.1 — server-authoritative Gold.

	Reads Hierarchy ruler lifecycle and Territory ownership/config.
	Does not own those systems. Does not grant titles, Prestige or wars.
	Land over a ruler's limit earns nothing; AI lords, and players on land their liege gave them, pay that liege a share.
	Holding a whole region pays extra, outside all of those rules.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EconomyConfig = require(ReplicatedStorage.Shared.Config.EconomyConfig)
local EconomyPayout = require(ReplicatedStorage.Shared.Util.EconomyPayout)
local LandLimit = require(ReplicatedStorage.Shared.Util.LandLimit)
local MapRegions = require(ReplicatedStorage.Shared.Util.MapRegions)
local Hierarchy = require(ServerScriptService.Services.PoliticalHierarchyService)
local Territory = require(ServerScriptService.Services.TerritoryMapService)

local MatchState = require(script.Parent.MatchState)
local EconomyService = {}

local buildingIncome: ((string) -> number)? = nil
function EconomyService.SetBuildingIncomeProvider(provider: (string) -> number)
	assert(buildingIncome == nil, "Building provider already installed")
	buildingIncome = provider
end

local landGiver: ((string) -> string?)? = nil
function EconomyService.SetLandGiver(provider: (string) -> string?)
	assert(landGiver == nil, "Land giver already installed")
	landGiver = provider
end

local started = false
local goldByRuler: { [string]: number } = {}
local remainderByRuler: { [string]: number } = {}
local nextPayoutAt = 0
local payoutLoopRunning = false
-- Who held each region at the last payout, only to tell players what changed.
local regionHolders: { [string]: string } = {}

local clientIntent: RemoteEvent
local serverPush: RemoteEvent
local debugSnapshot: StringValue?

local function definitionById()
	local byId = {}
	for _, t in Territory.GetMapDefinition().territories do
		byId[t.id] = t
	end
	return byId
end

local function isWholeNonNegative(value: number): boolean
	return typeof(value) == "number" and value >= 0 and value == math.floor(value) and value == value
end

local function ensureGold(rulerId: string)
	if goldByRuler[rulerId] == nil then
		goldByRuler[rulerId] = EconomyConfig.StartingGold
		remainderByRuler[rulerId] = 0
	end
end

-- A new AI lord's own starting gold; set before the ordinary starting gold could apply.
function EconomyService.AdmitLord(rulerId: string, gold: number)
	assert(goldByRuler[rulerId] == nil, "Lord already has gold")
	goldByRuler[rulerId], remainderByRuler[rulerId] = gold, 0
end

function EconomyService.GetBalance(rulerId: string): number
	local value = goldByRuler[rulerId]
	if typeof(value) == "number" then
		return value
	end
	return 0
end

-- Gold values are per minute. `parts` is one payout in EconomyPayout.Credit's units.
type Earnings = {
	rank: number,
	count: number,
	limit: number,
	payingCount: number,
	unpaid: { string },
	land: number,
	base: number,
	own: number,
	share: number,
	payerCount: number,
	received: number,
	-- Given land only: what this ruler pays their liege for it, or is paid for it.
	landPayments: { { id: string, gold: number, paid: boolean } },
	regionCount: number,
	regions: number,
	parts: number,
}

local function landRows(rulerId: string, byId: { [string]: any }): { LandLimit.Row }
	local rows: { LandLimit.Row } = {}
	for _, territoryId in Territory.GetOwnedTerritoryIds(rulerId) do
		local def = byId[territoryId]
		if def then
			table.insert(rows, { id = territoryId, gold = def.baseGoldIncome + (if buildingIncome then buildingIncome(territoryId) else 0) })
		end
	end
	return rows
end

local function conquerableCount(): number
	local count = 0
	for _, t in Territory.GetMapDefinition().territories do
		if t.conquerable ~= false then count += 1 end
	end
	return count
end

local function currentRegionHolders(): { [string]: string }
	local lieges, holders = {}, {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do lieges[ruler.rulerId] = ruler.liegeId end
	local function liegeOf(id: string): string? return lieges[id] end
	for _, region in Territory.GetMapDefinition().regions or {} do
		local holder = MapRegions.Holder(region, Territory.GetOwnerRulerId, liegeOf)
		if holder then holders[region.id] = holder end
	end
	return holders
end

-- What every ruler earns right now. Payouts and screens both read this.
local function allEarnings(): { [string]: Earnings }
	local result: { [string]: Earnings } = {}
	local byId = definitionById()
	local mapProvinces = conquerableCount()
	local given: { [string]: { { id: string, gold: number, paying: boolean } } } = {}
	local rulers = Hierarchy.GetSnapshot().rulers
	local divisor = EconomyConfig.LordShareDivisor
	for _, ruler in rulers do
		if goldByRuler[ruler.rulerId] == nil then continue end
		local rows = landRows(ruler.rulerId, byId)
		local limit = LandLimit.Limit(ruler.titleRank, mapProvinces)
		local paying, base = LandLimit.Split(rows, limit)
		local land, payingCount, unpaid = 0, 0, {}
		given[ruler.rulerId] = {}
		for _, row in rows do
			if landGiver and ruler.liegeId ~= "" and landGiver(row.id) == ruler.liegeId then
				table.insert(given[ruler.rulerId], { id = row.id, gold = row.gold, paying = paying[row.id] == true })
			end
			if paying[row.id] then
				land += byId[row.id].baseGoldIncome
				payingCount += 1
			else
				table.insert(unpaid, row.id)
			end
		end
		result[ruler.rulerId] = {
			rank = ruler.titleRank, count = #rows, limit = limit, payingCount = payingCount, unpaid = unpaid,
			land = land, base = base, own = EconomyPayout.IncomeWithRank(base, ruler.titleRank),
			share = 0, payerCount = 0, received = 0, landPayments = {}, regionCount = 0, regions = 0,
			parts = EconomyPayout.Units(base, ruler.titleRank) * divisor,
		}
	end
	-- Shares come from what a vassal earns on their own land, so they never pass further up.
	for _, ruler in rulers do
		local vassal, liege = result[ruler.rulerId], result[ruler.liegeId]
		if not vassal or not liege then continue end
		local function pay(goldPerMinute: number): number
			local parts = EconomyPayout.Units(goldPerMinute, vassal.rank)
			local share = EconomyPayout.IncomeWithRank(goldPerMinute, vassal.rank) / divisor
			vassal.parts -= parts
			vassal.share += share
			liege.parts += parts
			liege.received += share
			return share
		end
		if ruler.isAI then
			pay(vassal.base)
			liege.payerCount += 1
		elseif #given[ruler.rulerId] > 0 then
			for _, row in given[ruler.rulerId] do
				local share = if row.paying then pay(row.gold) else 0
				table.insert(vassal.landPayments, { id = row.id, gold = share, paid = true })
				table.insert(liege.landPayments, { id = row.id, gold = share, paid = false })
			end
			liege.payerCount += 1
		end
	end
	for _, holder in currentRegionHolders() do
		local earnings = result[holder]
		if not earnings then continue end
		earnings.regionCount += 1
		earnings.regions += EconomyConfig.RegionGoldPerMinute
		-- Rank 1 has no title bonus.
		earnings.parts += EconomyPayout.Units(EconomyConfig.RegionGoldPerMinute, 1) * divisor
	end
	return result
end

-- Whether this province would be among the ones that pay if the ruler owned it.
function EconomyService.WouldPay(rulerId: string, territoryId: string): boolean
	local byId = definitionById()
	local def = byId[territoryId]
	if not def then return false end
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId ~= rulerId then continue end
		local rows = landRows(rulerId, byId)
		table.insert(rows, { id = territoryId, gold = def.baseGoldIncome + (if buildingIncome then buildingIncome(territoryId) else 0) })
		return LandLimit.Split(rows, LandLimit.Limit(ruler.titleRank, conquerableCount()))[territoryId] == true
	end
	return false
end

local function netIncome(earnings: Earnings): number
	return earnings.own - earnings.share + earnings.received + earnings.regions
end

function EconomyService.GetIncomeGoldPerMinute(rulerId: string): number
	local earnings = allEarnings()[rulerId]
	return if earnings then netIncome(earnings) else 0
end

-- Gold per minute this ruler pays their direct liege.
function EconomyService.GetShare(rulerId: string): number
	local earnings = allEarnings()[rulerId]
	return if earnings then earnings.share else 0
end

local function playerSnapshot(rulerId: string, earnings: Earnings)
	return {
		provinceCount = earnings.count,
		landLimit = earnings.limit,
		payingCount = earnings.payingCount,
		unpaid = earnings.unpaid,
		provinceIncomeGoldPerMinute = earnings.land,
		gold = EconomyService.GetBalance(rulerId),
		incomeGoldPerMinute = netIncome(earnings),
		baseIncomeGoldPerMinute = earnings.base,
		titleBonusGoldPerMinute = earnings.own - earnings.base,
		rankBonusPercent = EconomyPayout.RankBonusPercent(earnings.rank),
		payerCount = earnings.payerCount,
		vassalIncomeGoldPerMinute = earnings.received,
		paidGoldPerMinute = earnings.share,
		landPayments = earnings.landPayments,
		regionCount = earnings.regionCount,
		regionGoldPerMinute = earnings.regions,
		payoutIntervalSeconds = EconomyConfig.PayoutIntervalSeconds,
		nextPayoutAt = nextPayoutAt,
	}
end

local function inspectSnapshot(rulerId: string)
	local earnings = allEarnings()[rulerId]
	return {
		rulerId = rulerId,
		gold = EconomyService.GetBalance(rulerId),
		incomeGoldPerMinute = if earnings then netIncome(earnings) else 0,
		baseIncomeGoldPerMinute = if earnings then earnings.base else 0,
		rankBonusPercent = EconomyPayout.RankBonusPercent(if earnings then earnings.rank else 1),
		ownedTerritoryCount = #Territory.GetOwnedTerritoryIds(rulerId),
		landLimit = if earnings then earnings.limit else 0,
		vassalIncomeGoldPerMinute = if earnings then earnings.received else 0,
		shareGoldPerMinute = if earnings then earnings.share else 0,
	}
end

local function pushPlayer(player: Player, known: { [string]: Earnings }?)
	if not started then
		return
	end
	local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
	local earnings = if rulerId then (known or allEarnings())[rulerId] else nil
	local payload
	if rulerId and earnings then
		payload = playerSnapshot(rulerId, earnings)
	else
		payload = {
			gold = 0,
			incomeGoldPerMinute = 0,
			payoutIntervalSeconds = EconomyConfig.PayoutIntervalSeconds,
			nextPayoutAt = nextPayoutAt,
		}
	end
	MatchState.Send(serverPush, player, "State", HttpService:JSONEncode(payload))
end

local function pushAllPlayers()
	local known = allEarnings()
	if debugSnapshot then
		local rows = {}
		for rulerId, gold in goldByRuler do
			table.insert(rows, {
				rulerId = rulerId,
				gold = gold,
				incomeGoldPerMinute = if known[rulerId] then netIncome(known[rulerId]) else 0,
			})
		end
		table.sort(rows, function(a, b)
			return a.rulerId < b.rulerId
		end)
		debugSnapshot.Value = HttpService:JSONEncode({
			nextPayoutAt = nextPayoutAt,
			rulers = rows,
		})
	end
	for _, player in Players:GetPlayers() do
		pushPlayer(player, known)
	end
end

local function notice(player: Player, message: string)
	MatchState.Send(serverPush, player, "Notice", message)
end

function EconomyService.GetInspect(rulerId: string): any?
	if goldByRuler[rulerId] == nil then
		return nil
	end
	return inspectSnapshot(rulerId)
end

function EconomyService.AddGold(rulerId: string, amount: number): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if goldByRuler[rulerId] == nil then
		return false, "No economy state."
	end
	if not isWholeNonNegative(amount) then
		return false, "Gold amount must be a whole number >= 0."
	end
	if amount == 0 then
		return true, "No change."
	end
	goldByRuler[rulerId] += amount
	pushAllPlayers()
	return true, string.format("Added %d Gold.", amount)
end

function EconomyService.TrySpend(rulerId: string, amount: number): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if goldByRuler[rulerId] == nil then
		return false, "No economy state."
	end
	if typeof(amount) ~= "number" or amount ~= amount or math.abs(amount) == math.huge or math.abs(amount * 10 - math.round(amount * 10)) > .000001 or amount <= 0 then
		return false, "Spend amount must be positive exact tenths of Gold."
	end
	local balance = goldByRuler[rulerId]
	local costTenths = math.round(amount * 10)
	local balanceTenths = math.round(balance * 10)
	if costTenths > balanceTenths then
		return false, "Insufficient Gold."
	end
	goldByRuler[rulerId] = (balanceTenths - costTenths) / 10
	pushAllPlayers()
	return true, string.format("Spent %g Gold.", amount)
end

function EconomyService.DebugSetGold(rulerId: string, value: number): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if goldByRuler[rulerId] == nil then
		return false, "No economy state."
	end
	if not isWholeNonNegative(value) then
		return false, "Gold must be a whole number >= 0."
	end
	goldByRuler[rulerId] = value
	pushAllPlayers()
	return true, string.format("Gold set to %d.", value)
end

-- Told with the payout, so it follows the battle result instead of covering it.
local function tellRegionChanges()
	local now = currentRegionHolders()
	for _, player in Players:GetPlayers() do
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		if not rulerId then continue end
		local lines = {}
		for _, region in Territory.GetMapDefinition().regions or {} do
			local had, has = regionHolders[region.id] == rulerId, now[region.id] == rulerId
			if has and not had then
				table.insert(lines, string.format("You hold all of %s: +%d gold per minute.", region.displayName, EconomyConfig.RegionGoldPerMinute))
			elseif had and not has then
				table.insert(lines, string.format("You no longer hold all of %s.", region.displayName))
			end
		end
		if #lines > 0 then notice(player, table.concat(lines, "\n")) end
	end
	regionHolders = now
end

local function payoutTick()
	if MatchState.IsEnded() then return end
	for rulerId, earnings in allEarnings() do
		local paid, remainder = EconomyPayout.Credit(earnings.parts, remainderByRuler[rulerId] or 0)
		goldByRuler[rulerId] += paid
		remainderByRuler[rulerId] = remainder
	end
	tellRegionChanges()
end

local function runPayoutLoop()
	if payoutLoopRunning then
		return
	end
	payoutLoopRunning = true
	local interval = EconomyConfig.PayoutIntervalSeconds
	nextPayoutAt = workspace:GetServerTimeNow() + interval
	task.spawn(function()
		pushAllPlayers()
		while started do
			local waitFor = nextPayoutAt - workspace:GetServerTimeNow()
			if waitFor > 0 then
				task.wait(waitFor)
			end
			if not started then
				break
			end
			if workspace:GetServerTimeNow() < nextPayoutAt then continue end
			payoutTick()
			nextPayoutAt = workspace:GetServerTimeNow() + interval
			pushAllPlayers()
		end
		payoutLoopRunning = false
	end)
end

local function onClientIntent(player: Player, action: any)
	if typeof(action) ~= "string" then
		return
	end
	if action == "Ready" then
		pushPlayer(player)
		return
	end
	notice(player, "Unknown action.")
end

function EconomyService.Start()
	if started then
		return
	end

	local mapOk, mapErr = EconomyPayout.ValidateMap(Territory.GetMapDefinition())
	if not mapOk then
		error("[Economy] " .. (mapErr or "Invalid map Gold configuration."))
	end

	started = true

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	clientIntent = remotesFolder:WaitForChild("EconomyClientEvent") :: RemoteEvent
	serverPush = remotesFolder:WaitForChild("EconomyServerEvent") :: RemoteEvent
	MatchState.ConnectIntent(clientIntent, onClientIntent)

	for _, ruler in Hierarchy.GetSnapshot().rulers do
		ensureGold(ruler.rulerId)
	end

	local debugFolder = ServerScriptService:FindFirstChild("EconomyDebug")
	if debugFolder then
		debugFolder:Destroy()
	end
	debugFolder = Instance.new("Folder")
	debugFolder.Name = "EconomyDebug"
	debugFolder.Parent = ServerScriptService
	local help = Instance.new("StringValue")
	help.Name = "Help"
	help.Value =
		"Prototype only. Invoke('Inspect'|'SetGold'|'AddGold'|'SpendGold', rulerId, amount). Prefer AdminBridge/Kohl."
	help.Parent = debugFolder
	debugSnapshot = Instance.new("StringValue")
	debugSnapshot.Name = "LastSnapshot"
	debugSnapshot.Parent = debugFolder
	local invoke = Instance.new("BindableFunction")
	invoke.Name = "Invoke"
	invoke.Parent = debugFolder
	invoke.OnInvoke = function(action: any, a: any, b: any)
		if action == "Inspect" then
			local snap = EconomyService.GetInspect(tostring(a))
			local encoded = if snap then HttpService:JSONEncode(snap) else "No economy state."
			print("[Economy] debug Inspect", encoded)
			return snap ~= nil, encoded
		elseif action == "SetGold" then
			local ok, result = EconomyService.DebugSetGold(tostring(a), tonumber(b) or -1)
			print("[Economy] debug SetGold", ok, result)
			return ok, result
		elseif action == "AddGold" then
			local ok, result = EconomyService.AddGold(tostring(a), tonumber(b) or -1)
			print("[Economy] debug AddGold", ok, result)
			return ok, result
		elseif action == "SpendGold" then
			local ok, result = EconomyService.TrySpend(tostring(a), tonumber(b) or -1)
			print("[Economy] debug SpendGold", ok, result)
			return ok, result
		end
		return false, "Unknown action."
	end

	Hierarchy.RulerCreated:Connect(function(rulerId: string)
		ensureGold(rulerId)
		pushAllPlayers()
	end)
	Hierarchy.RulerRemoving:Connect(function(rulerId: string)
		goldByRuler[rulerId] = nil
		remainderByRuler[rulerId] = nil
		pushAllPlayers()
	end)
	Hierarchy.StateChanged:Connect(function()
		pushAllPlayers()
	end)
	Territory.OwnershipChanged:Connect(function()
		pushAllPlayers()
	end)

	Players.PlayerAdded:Connect(function(player)
		task.defer(function()
			if player.Parent then
				pushPlayer(player)
			end
		end)
	end)

	runPayoutLoop()

	_G.__EconomyV01 = EconomyService
	print("[Economy] started. StartingGold", EconomyConfig.StartingGold, "interval", EconomyConfig.PayoutIntervalSeconds)
end

function EconomyService.PublishMatch() pushAllPlayers() end

function EconomyService.ResetMatch()
	assert(MatchState.IsResetting())
	goldByRuler, remainderByRuler, regionHolders = {}, {}, {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do ensureGold(ruler.rulerId) end
	nextPayoutAt = workspace:GetServerTimeNow() + EconomyConfig.PayoutIntervalSeconds
end

return EconomyService
