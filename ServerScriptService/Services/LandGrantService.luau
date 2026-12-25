--!strict
-- Provinces offered and given to player vassals, and who gave each one.
-- Territory still owns the land; Economy owns the gold each one pays back.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Economy = require(script.Parent.EconomyService)
local Buildings = require(script.Parent.BuildingService)
local Warfare = require(script.Parent.WarfareService)
local Match = require(script.Parent.MatchState)
local Config = require(ReplicatedStorage.Shared.Config.PoliticalHierarchyConfig)
local LordPolicy = require(ReplicatedStorage.Shared.Util.LordPolicy)
local Service = {}

type Offer = { requestId: string, fromRulerId: string, toRulerId: string, territoryId: string, revision: number, endsAt: number }
-- Ends for good when the land changes hands or the holder stops being the giver's vassal.
type Gift = { giverId: string, holderId: string, revision: number }

local started = false
local offers: { [string]: Offer } = {}
local gifts: { [string]: Gift } = {}
local push: RemoteEvent

local function findRuler(rulerId: any): any?
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId == rulerId then return ruler end
	end
	return nil
end

local function placeOf(territoryId: string): any?
	for _, province in Territory.GetMapDefinition().territories do
		if province.id == territoryId then return province end
	end
	return nil
end

local function notice(rulerId: string, message: string)
	local ruler = findRuler(rulerId)
	local player = if ruler and ruler.hasUser then Players:GetPlayerByUserId(ruler.userId) else nil
	if player then Match.Send(push, player, "Notice", message) end
end

-- Each player sees only offers they made or received.
function Service.GetForPlayer(player: Player): any
	local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
	local rows = {}
	if rulerId and not Match.IsEnded() then
		for _, offer in offers do
			if offer.fromRulerId ~= rulerId and offer.toRulerId ~= rulerId then continue end
			local row: any = { requestId = offer.requestId, fromRulerId = offer.fromRulerId, toRulerId = offer.toRulerId, territoryId = offer.territoryId, endsAt = offer.endsAt }
			if offer.toRulerId == rulerId then
				local place = placeOf(offer.territoryId)
				row.gold = (if place then place.baseGoldIncome else 0) + Buildings.GetProvinceIncome(offer.territoryId)
				row.overLimit = not Economy.WouldPay(rulerId, offer.territoryId)
			end
			table.insert(rows, row)
		end
	end
	table.sort(rows, function(a, b) return a.requestId < b.requestId end)
	return { requests = rows }
end

function Service.PublishMatch()
	if not started then return end
	for _, player in Players:GetPlayers() do
		Match.Send(push, player, "State", HttpService:JSONEncode(Service.GetForPlayer(player)))
	end
end

function Service.GetGiver(territoryId: string): string?
	local gift = gifts[territoryId]
	if not gift or Territory.GetOwnerRulerId(territoryId) ~= gift.holderId or Territory.GetOwnershipRevision(territoryId) ~= gift.revision then return nil end
	return gift.giverId
end

-- The same rules at the offer and again when it's accepted.
local function refusal(liegeId: string, territoryId: string, vassalId: any, revision: any): string?
	local vassal = findRuler(vassalId)
	if not vassal or vassal.liegeId ~= liegeId then return "They aren't your vassal." end
	if vassal.isAI then return "AI lords can't be given more land." end
	local reason = LordPolicy.Reason({
		ended = Match.IsEnded(),
		owned = Territory.GetOwnerRulerId(territoryId) == liegeId,
		holdings = #Territory.GetOwnedTerritoryIds(liegeId),
		capital = Buildings.GetCapital(liegeId) == territoryId,
		contested = Warfare.IsContested(territoryId),
		sailing = Warfare.HasFleetFrom(territoryId),
	})
	if reason then return reason end
	return if revision ~= Territory.GetOwnershipRevision(territoryId) then "This province changed. Try again." else nil
end

function Service.Offer(liegeId: string, territoryId: any, vassalId: any, revision: any): (boolean, string)
	if typeof(territoryId) ~= "string" or not placeOf(territoryId) then return false, "Choose one of your provinces." end
	local reason = refusal(liegeId, territoryId, vassalId, revision)
	if reason then return false, reason end
	for _, offer in offers do
		if offer.territoryId == territoryId then
			-- A repeated click gets the same answer without a second offer.
			if offer.fromRulerId == liegeId and offer.toRulerId == vassalId then return true, offer.requestId end
			return false, "You've already offered this province."
		end
		if offer.toRulerId == vassalId then return false, "They already have a land offer to answer." end
	end
	local requestId = HttpService:GenerateGUID(false)
	offers[requestId] = { requestId = requestId, fromRulerId = liegeId, toRulerId = vassalId, territoryId = territoryId, revision = revision,
		endsAt = workspace:GetServerTimeNow() + Config.LandOfferLifetimeSeconds }
	task.delay(Config.LandOfferLifetimeSeconds, function()
		if not offers[requestId] then return end
		offers[requestId] = nil
		notice(liegeId, "Your land offer ran out.")
		Service.PublishMatch()
	end)
	Service.PublishMatch()
	return true, requestId
end

function Service.Accept(requestId: any, actorId: string): (boolean, string)
	local offer = offers[requestId]
	if not offer or offer.toRulerId ~= actorId then return false, "That offer is no longer open." end
	offers[requestId] = nil
	local reason = refusal(offer.fromRulerId, offer.territoryId, actorId, offer.revision)
	if reason then
		Service.PublishMatch()
		notice(offer.fromRulerId, "Your land offer fell through. " .. reason)
		return false, "The offer fell through. The province can't change hands right now."
	end
	-- Recorded first, so every update sent by the transfer already shows the payment.
	gifts[offer.territoryId] = { giverId = offer.fromRulerId, holderId = actorId, revision = offer.revision + 1 }
	local moved, message = Territory.SetOwner(offer.territoryId, actorId)
	if not moved then gifts[offer.territoryId] = nil end
	Service.PublishMatch()
	if not moved then return false, message end
	local place, vassal = placeOf(offer.territoryId), findRuler(actorId)
	local name = if place then place.displayName else offer.territoryId
	notice(offer.fromRulerId, string.format("%s now rules %s.", if vassal then vassal.displayName else "Your vassal", name))
	return true, "You now rule " .. name .. "."
end

function Service.Decline(requestId: any, actorId: string): (boolean, string)
	local offer = offers[requestId]
	if not offer or offer.toRulerId ~= actorId then return false, "That offer is no longer open." end
	offers[requestId] = nil
	Service.PublishMatch()
	local vassal = findRuler(actorId)
	notice(offer.fromRulerId, (if vassal then vassal.displayName else "Your vassal") .. " declined your land offer.")
	return true, "Land offer declined."
end

function Service.Cancel(requestId: any, actorId: string): (boolean, string)
	local offer = offers[requestId]
	if not offer or offer.fromRulerId ~= actorId then return false, "That offer is no longer open." end
	offers[requestId] = nil
	Service.PublishMatch()
	return true, "Land offer canceled."
end

-- Drops offers and payments whose land or bond no longer stands.
local function prune()
	if Match.IsEnded() then return end
	local liegeOf = {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do liegeOf[ruler.rulerId] = ruler.liegeId end
	for territoryId, gift in gifts do
		if liegeOf[gift.holderId] ~= gift.giverId or Service.GetGiver(territoryId) == nil then gifts[territoryId] = nil end
	end
	local open = next(offers) ~= nil
	for requestId, offer in offers do
		if liegeOf[offer.toRulerId] ~= offer.fromRulerId or Territory.GetOwnerRulerId(offer.territoryId) ~= offer.fromRulerId
			or Territory.GetOwnershipRevision(offer.territoryId) ~= offer.revision then
			offers[requestId] = nil
			notice(offer.fromRulerId, "Your land offer ended.")
		end
	end
	if open then Service.PublishMatch() end
end

function Service.ResetMatch()
	assert(Match.IsResetting())
	offers, gifts = {}, {}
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
	push = remote("GrantsServerEvent")
	Match.ConnectIntent(remote("GrantsClientEvent"), function(player: Player, action: any, a: any, b: any, c: any)
		if action == "Ready" then
			Match.Send(push, player, "State", HttpService:JSONEncode(Service.GetForPlayer(player)))
			return
		end
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		if not rulerId then return end
		if action == "Offer" then
			local ok, message = Service.Offer(rulerId, a, b, c)
			if not ok then Match.Send(push, player, "Notice", message) end
		elseif typeof(a) == "string" and (action == "Accept" or action == "Decline" or action == "Cancel") then
			local _, message = (Service :: any)[action](a, rulerId)
			Match.Send(push, player, "Notice", message)
		end
	end)
	Economy.SetLandGiver(Service.GetGiver)
	Hierarchy.StateChanged:Connect(prune)
	Territory.OwnershipChanged:Connect(prune)
	_G.__LandGrantsV01 = Service
end

return Service
