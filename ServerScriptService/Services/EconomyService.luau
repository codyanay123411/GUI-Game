--!strict

--[[
	Economy / Resources V0.1 — server-authoritative Gold.

	Reads Hierarchy ruler lifecycle and Territory ownership/config.
	Does not own those systems. Does not grant titles, Prestige or wars.
	Land over a ruler's limit earns nothing; AI lords pay their direct liege a share.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EconomyConfig = require(ReplicatedStorage.Shared.Config.EconomyConfig)
local EconomyPayout = require(ReplicatedStorage.Shared.Util.EconomyPayout)
local LandLimit = require(ReplicatedStorage.Shared.Util.LandLimit)
local Hierarchy = require(ServerScriptService.Services.PoliticalHierarchyService)
local Territory = require(ServerScriptService.Services.TerritoryMapService)

local MatchState = require(script.Parent.MatchState)
local EconomyService = {}

local buildingIncome: ((string) -> number)? = nil
function EconomyService.SetBuildingIncomeProvider(provider: (string) -> number)
	assert(buildingIncome == nil, "Building provider already installed")
	buildingIncome = provider
end

local started = false
local goldByRuler: { [string]: number } = {}
local remainderByRuler: { [string]: number } = {}
local nextPayoutAt = 0
local payoutLoopRunning = false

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
	lordCount: number,
	fromLords: number,
	parts: number,
}

-- What every ruler earns right now. Payouts and screens both read this.
local function allEarnings(): { [string]: Earnings }
	local result: { [string]: Earnings } = {}
	local byId = definitionById()
	local mapProvinces = 0
	for _, t in Territory.GetMapDefinition().territories do
		if t.conquerable ~= false then mapProvinces += 1 end
	end
	local rulers = Hierarchy.GetSnapshot().rulers
	local divisor = EconomyConfig.LordShareDivisor
	for _, ruler in rulers do
		if goldByRuler[ruler.rulerId] == nil then continue end
		local rows: { LandLimit.Row } = {}
		for _, territoryId in Territory.GetOwnedTerritoryIds(ruler.rulerId) do
			local def = byId[territoryId]
			if def then
				table.insert(rows, { id = territoryId, gold = def.baseGoldIncome + (if buildingIncome then buildingIncome(territoryId) else 0) })
			end
		end
		local limit = LandLimit.Limit(ruler.titleRank, mapProvinces)
		local paying, base = LandLimit.Split(rows, limit)
		local land, payingCount, unpaid = 0, 0, {}
		for _, row in rows do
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
			share = 0, lordCount = 0, fromLords = 0,
			parts = EconomyPayout.Units(base, ruler.titleRank) * divisor,
		}
	end
	-- Shares come from what lords earn on their own land, so they never pass further up.
	for _, ruler in rulers do
		local lord, liege = result[ruler.rulerId], result[ruler.liegeId]
		if ruler.isAI and lord and liege then
			local paid = EconomyPayout.Units(lord.base, lord.rank)
			lord.parts -= paid
			lord.share = lord.own / divisor
			liege.parts += paid
			liege.fromLords += lord.share
			liege.lordCount += 1
		end
	end
	return result
end

local function netIncome(earnings: Earnings): number
	return earnings.own - earnings.share + earnings.fromLords
end

function EconomyService.GetIncomeGoldPerMinute(rulerId: string): number
	local earnings = allEarnings()[rulerId]
	return if earnings then netIncome(earnings) else 0
end

-- Gold per minute this AI lord pays their direct liege.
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
		lordCount = earnings.lordCount,
		lordIncomeGoldPerMinute = earnings.fromLords,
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
		lordIncomeGoldPerMinute = if earnings then earnings.fromLords else 0,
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

local function payoutTick()
	if MatchState.IsEnded() then return end
	for rulerId, earnings in allEarnings() do
		local paid, remainder = EconomyPayout.Credit(earnings.parts, remainderByRuler[rulerId] or 0)
		goldByRuler[rulerId] += paid
		remainderByRuler[rulerId] = remainder
	end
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
	goldByRuler, remainderByRuler = {}, {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do ensureGold(ruler.rulerId) end
	nextPayoutAt = workspace:GetServerTimeNow() + EconomyConfig.PayoutIntervalSeconds
end

return EconomyService
