--!strict
-- A ruler buying a province from a player vassal: at once when they rule alone, otherwise if their council agrees.
-- Economy owns the gold and Territory the land; this makes sure both change or neither does.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Economy = require(script.Parent.EconomyService)
local Buildings = require(script.Parent.BuildingService)
local Warfare = require(script.Parent.WarfareService)
local Council = require(script.Parent.PoliticalCouncilService)
local Votes = require(script.Parent.CouncilVoteService)
local Match = require(script.Parent.MatchState)
local Config = require(ReplicatedStorage.Shared.Config.LandPurchaseConfig)
local Policy = require(ReplicatedStorage.Shared.Util.LandPurchasePolicy)
local Service = {}

local started = false
-- rulerId -> when they may buy again.
local nextAt: { [string]: number } = {}
local push: RemoteEvent

local function findRuler(rulerId: any): any?
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId == rulerId then return ruler end
	end
	return nil
end

local function placeOf(territoryId: any): any?
	for _, province in Territory.GetMapDefinition().territories do
		if province.id == territoryId then return province end
	end
	return nil
end

local function nameOf(rulerId: string): string
	local ruler = findRuler(rulerId)
	return if ruler then ruler.displayName else "They"
end

function Service.GetPrice(territoryId: string): number
	local levels, damaged = {}, {}
	for _, kind in { "Farm", "Town", "Castle" } do
		levels[kind] = Buildings.GetLevel(territoryId, kind)
		damaged[kind] = Buildings.IsDamaged(territoryId, kind)
	end
	return Policy.Price(levels, damaged)
end

local function publish(rulerId: string)
	local userId = Hierarchy.GetUserId(rulerId)
	local player = if userId then Players:GetPlayerByUserId(userId) else nil
	if player then Match.Send(push, player, "State", HttpService:JSONEncode({ nextAt = nextAt[rulerId] or 0 })) end
end

local function wait(rulerId: string, seconds: number)
	nextAt[rulerId] = workspace:GetServerTimeNow() + seconds
	publish(rulerId)
end

-- The land or the bond is no longer what was agreed on.
local function changed(buyerId: string, sellerId: string, territoryId: string, revision: any): string?
	local seller = findRuler(sellerId)
	if not seller or seller.liegeId ~= buyerId then return "They're no longer your vassal." end
	if Territory.GetOwnerRulerId(territoryId) ~= sellerId or Territory.GetOwnershipRevision(territoryId) ~= revision then return "This province changed hands." end
	return nil
end

-- The same rules when asked for and again when it happens.
local function refusal(buyerId: string, sellerId: string, territoryId: string, price: number): string?
	local seller = findRuler(sellerId)
	local at = workspace:GetServerTimeNow()
	return Policy.Reason({
		ended = Match.IsEnded(),
		vassals = seller ~= nil and seller.liegeId == buyerId and not seller.isAI,
		capital = Buildings.GetCapital(sellerId) == territoryId,
		holdings = #Territory.GetOwnedTerritoryIds(sellerId),
		contested = Warfare.IsContested(territoryId),
		sailing = Warfare.HasFleetFrom(territoryId),
		protectedFor = (Hierarchy.GetBeaten(sellerId) or 0) - at,
		waitFor = (nextAt[buyerId] or 0) - at,
		gold = Economy.GetBalance(buyerId),
		price = price,
	})
end

-- Nothing here yields, so nobody can act between the payment and the transfer.
local function complete(buyerId: string, sellerId: string, territoryId: string, revision: any, price: number): string?
	local reason = changed(buyerId, sellerId, territoryId, revision) or refusal(buyerId, sellerId, territoryId, price)
	if reason then return reason end
	local paid, message = Economy.TrySpend(buyerId, price)
	if not paid then return message end
	local received, receiveMessage = Economy.AddGold(sellerId, price)
	if not received then
		Economy.AddGold(buyerId, price)
		return receiveMessage
	end
	local moved, moveMessage = Territory.SetOwner(territoryId, buyerId)
	if not moved then
		Economy.TrySpend(sellerId, price)
		Economy.AddGold(buyerId, price)
		return moveMessage
	end
	wait(buyerId, Config.WaitSeconds)
	return nil
end

local function askCouncil(buyerId: string, sellerId: string, territoryId: string, revision: any, price: number, name: string): (boolean, string)
	local ok, message = Votes.Open(buyerId, {
		topic = { kind = "BuyLand", territoryId = territoryId, sellerId = sellerId, price = price },
		stale = function() return changed(buyerId, sellerId, territoryId, revision) end,
		alsoTell = { sellerId },
		finish = function(passed)
			if not passed then
				wait(buyerId, Config.RefusedWaitSeconds)
				return function(id) return if id == sellerId then "You keep " .. name .. "." else nameOf(sellerId) .. " keeps " .. name .. "." end
			end
			local reason = complete(buyerId, sellerId, territoryId, revision, price)
			if reason then
				-- The buyer's own reasons, such as their gold, stay with the buyer.
				return function(id) return "But the sale fell through." .. (if id == buyerId then " " .. reason else "") end
			end
			return function(id)
				if id == buyerId then return string.format("You bought %s for %d gold.", name, price) end
				if id == sellerId then return string.format("You sold %s for %d gold.", name, price) end
				return nameOf(buyerId) .. " bought " .. name .. "."
			end
		end,
	})
	return ok, if ok then "" else message
end

-- `shownPrice` is what the buyer agreed to; a price that moved is never charged.
function Service.Buy(buyerId: string, territoryId: any, revision: any, shownPrice: any): (boolean, string)
	local place = if typeof(territoryId) == "string" then placeOf(territoryId) else nil
	local sellerId = if place then Territory.GetOwnerRulerId(territoryId) else nil
	if not place or not sellerId then return false, "Choose a vassal's province." end
	local price = Service.GetPrice(territoryId)
	local reason = refusal(buyerId, sellerId, territoryId, price)
	if reason then return false, reason end
	if revision ~= Territory.GetOwnershipRevision(territoryId) then return false, "This province changed. Try again." end
	if shownPrice ~= price then return false, string.format("The price is now %d gold. Try again.", price) end
	if Votes.IsOpen(buyerId) then return false, "Your council is already voting." end
	local name = place.displayName
	if Council.HasSay(buyerId) then return askCouncil(buyerId, sellerId, territoryId, revision, price, name) end
	local failed = complete(buyerId, sellerId, territoryId, revision, price)
	if failed then return false, failed end
	Votes.Notice(sellerId, string.format("%s bought %s from you for %d gold.", nameOf(buyerId), name, price))
	return true, string.format("You bought %s for %d gold.", name, price)
end

function Service.ResetMatch()
	assert(Match.IsResetting())
	nextAt = {}
end

function Service.PublishMatch()
	if not started then return end
	for _, player in Players:GetPlayers() do
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		if rulerId then publish(rulerId) end
	end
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
	push = remote("PurchasesServerEvent")
	Match.ConnectIntent(remote("PurchasesClientEvent"), function(player: Player, action: any, a: any, b: any, c: any)
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		if not rulerId then return end
		if action == "Ready" then
			publish(rulerId)
		elseif action == "Buy" then
			local _, message = Service.Buy(rulerId, a, b, c)
			if message ~= "" then Match.Send(push, player, "Notice", message) end
		elseif action == "CallOff" then
			Votes.CallOff(rulerId)
		end
	end)
end

return Service
