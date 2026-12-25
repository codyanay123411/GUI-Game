--!strict

--[[
	Diplomacy V0.1.

	Server-authoritative Alliance and NAP between independent root rulers.
	Consumes Political Hierarchy; does not duplicate the tree.
	Either one stops attacks between the two sides; WarfareService asks here.
	A broken deal holds for a minute more. No map or title effects.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config.DiplomacyConfig)
local Hierarchy = require(ServerScriptService.Services.PoliticalHierarchyService)

local MatchState = require(script.Parent.MatchState)
local Domain = require(ReplicatedStorage.Shared.Util.PoliticalDomain)
local Permissions = require(script.Parent.PoliticalPermissionsService)
local DiplomacyService = {}

local stateChangedBindable = Instance.new("BindableEvent")
DiplomacyService.StateChanged = stateChangedBindable.Event

type Agreement = {
	leftId: string,
	rightId: string,
	alliance: boolean,
	allianceInstanceId: string?,
	nap: boolean,
	allianceEndsAt: number,
	napEndsAt: number,
	scope: string,
}

type DipRequest = {
	requestId: string,
	agreementType: string,
	fromRulerId: string,
	toRulerId: string,
	createdAt: number,
	expiresAt: number,
	expireThread: thread?,
	fromDomain: string,
	toDomain: string,
}

local started = false
local agreementsByKey: { [string]: Agreement } = {}
local requestsById: { [string]: DipRequest } = {}
local clientIntent: RemoteEvent
local serverPush: RemoteEvent
local debugSnapshot: StringValue?

local function now(): number
	return os.clock()
end

local function pairKey(a: string, b: string): string
	if a < b then
		return a .. "|" .. b
	end
	return b .. "|" .. a
end

local function orderedPair(a: string, b: string): (string, string)
	if a < b then
		return a, b
	end
	return b, a
end

local function lifetime(): number
	local value = Config.RequestLifetimeSeconds
	if typeof(value) ~= "number" or value <= 0 then
		return 30
	end
	return value
end

local function findRuler(rulerId: string): any?
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId == rulerId then
			return ruler
		end
	end
	return nil
end

local function isIndependentRoot(ruler: any?): boolean
	return ruler ~= nil and ruler.independent == true
end

-- `kind` "Waiting": about an offer this player can answer, so a screen that shows it can skip the words.
local function noticePlayer(player: Player, message: string, kind: string?)
	print("[Diplomacy] notice ->", player.Name, message)
	MatchState.Send(serverPush, player, kind or "Notice", message)
end

local function noticeRulerId(rulerId: string, message: string, kind: string?)
	local ruler = findRuler(rulerId)
	local userId = ruler and tonumber(ruler.userId)
	if typeof(userId) == "number" and userId ~= 0 then
		local player = Players:GetPlayerByUserId(userId)
		if player then
			noticePlayer(player, message, kind)
		end
	end
end

local function cancelExpire(request: DipRequest)
	local thread = request.expireThread
	request.expireThread = nil
	if thread then
		pcall(function()
			task.cancel(thread)
		end)
	end
end

local function removeRequest(requestId: string)
	local request = requestsById[requestId]
	if not request then
		return
	end
	cancelExpire(request)
	requestsById[requestId] = nil
end

local function getOrCreateAgreement(a: string, b: string): Agreement
	local key = pairKey(a, b)
	local existing = agreementsByKey[key]
	if existing then
		return existing
	end
	local left, right = orderedPair(a, b)
	local created: Agreement = {
		leftId = left,
		rightId = right,
		alliance = false,
		nap = false,
		allianceEndsAt = 0,
		napEndsAt = 0,
		scope = if isIndependentRoot(findRuler(a)) and isIndependentRoot(findRuler(b)) then "Root" else "Domain",
	}
	agreementsByKey[key] = created
	return created
end

local function pruneEmpty(agreement: Agreement)
	if not agreement.alliance and not agreement.nap then
		agreementsByKey[pairKey(agreement.leftId, agreement.rightId)] = nil
	end
end

local function findPendingSameType(a: string, b: string, agreementType: string): DipRequest?
	local t = now()
	for _, request in requestsById do
		if request.agreementType == agreementType and request.expiresAt > t then
			local same = pairKey(request.fromRulerId, request.toRulerId) == pairKey(a, b)
			if same then
				return request
			end
		end
	end
	return nil
end

local function buildSnapshot()
	local agreements = {}
	for _, agreement in agreementsByKey do
		if agreement.alliance or agreement.nap then
			table.insert(agreements, {
				leftRulerId = agreement.leftId,
				rightRulerId = agreement.rightId,
				alliance = agreement.alliance,
				allianceInstanceId = agreement.allianceInstanceId or "",
				nap = agreement.nap,
				allianceEndsAt = agreement.allianceEndsAt,
				napEndsAt = agreement.napEndsAt,
				scope = agreement.scope,
			})
		end
	end
	table.sort(agreements, function(x, y)
		if x.leftRulerId ~= y.leftRulerId then
			return x.leftRulerId < y.leftRulerId
		end
		return x.rightRulerId < y.rightRulerId
	end)
	local requests = {}
	local t = now()
	for _, request in requestsById do
		if request.expiresAt > t then
			table.insert(requests, {
				requestId = request.requestId,
				agreementType = request.agreementType,
				fromRulerId = request.fromRulerId,
				toRulerId = request.toRulerId,
				expiresAt = request.expiresAt,
				-- The same moment on the clock players share.
				endsAt = workspace:GetServerTimeNow() + request.expiresAt - t,
			})
		end
	end
	return {
		agreements = agreements,
		requests = requests,
	}
end

local function pushState(toPlayer: Player?)
	if not toPlayer then
		stateChangedBindable:Fire()
	end
	local payload = buildSnapshot()
	local encoded = HttpService:JSONEncode(payload)
	if debugSnapshot then
		debugSnapshot.Value = encoded
	end
	if toPlayer then
		print("[Diplomacy] push State to", toPlayer.Name)
		MatchState.Send(serverPush, toPlayer, "State", encoded)
	else
		print("[Diplomacy] push State all clients agreements=", #payload.agreements, "requests=", #payload.requests)
		MatchState.Send(serverPush, nil, "State", encoded)
	end
end

local function typeLabel(agreementType: string): string
	if agreementType == "NAP" then
		return "Non-Aggression Pact"
	end
	return "Alliance"
end

function DiplomacyService.GetSnapshot()
	return buildSnapshot()
end

function DiplomacyService.AreAllied(rulerA: string, rulerB: string): boolean
	local a = findRuler(rulerA)
	local b = findRuler(rulerB)
	if not a or not b then
		return false
	end
	local ra = a.rootRulerId
	local rb = b.rootRulerId
	if ra == rb then
		return false
	end
	local agreement = agreementsByKey[pairKey(ra, rb)]
	return agreement ~= nil and agreement.alliance == true
end

-- An alliance or a pact, including one that is ending.
function DiplomacyService.AtPeace(rulerA: string, targetOwner: string): boolean
	return Domain.Peace(Hierarchy.GetSnapshot().rulers, buildSnapshot().agreements, rulerA, targetOwner) ~= nil
end

local function dissolveInvolving(rulerId: string, reason: string)
	local removedAny = false
	for key, agreement in agreementsByKey do
		if agreement.leftId == rulerId or agreement.rightId == rulerId then
			local other = if agreement.leftId == rulerId then agreement.rightId else agreement.leftId
			if agreement.alliance then
				noticeRulerId(other, "Alliance dissolved (" .. reason .. ").")
			end
			if agreement.nap then
				noticeRulerId(other, "Non-Aggression Pact dissolved (" .. reason .. ").")
			end
			agreementsByKey[key] = nil
			removedAny = true
		end
	end
	local t = now()
	for requestId, request in requestsById do
		if request.fromRulerId == rulerId or request.toRulerId == rulerId then
			if request.expiresAt > t then
				local other = if request.fromRulerId == rulerId then request.toRulerId else request.fromRulerId
				noticeRulerId(other, typeLabel(request.agreementType) .. " offer is no longer valid.", if other == request.toRulerId then "Waiting" else nil)
			end
			removeRequest(requestId)
			removedAny = true
		end
	end
	if removedAny then
		noticeRulerId(rulerId, "External diplomatic agreements ended (" .. reason .. ").")
		pushState()
	end
end

function DiplomacyService.Offer(fromRulerId: string, toRulerId: string, agreementType: string): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if agreementType ~= "Alliance" and agreementType ~= "NAP" then
		return false, "Unknown agreement type."
	end
	if fromRulerId == toRulerId then
		return false, "Cannot conduct diplomacy with yourself."
	end
	local fromRuler = findRuler(fromRulerId)
	local toRuler = findRuler(toRulerId)
	local canFrom, fromReason = Permissions.Can(fromRulerId, "Diplomacy")
	if not canFrom then return false, fromReason end
	if not toRuler then return false, "Ruler no longer exists." end
	if toRuler.isAI then return false, "AI rulers don't make treaties." end
	if fromRuler.rootRulerId == toRuler.rootRulerId then return false, "External diplomacy requires a different greater realm." end
	local agreement = agreementsByKey[pairKey(fromRulerId, toRulerId)]
	if agreementType == "Alliance" and agreement and agreement.alliance then
		return false, if agreement.allianceEndsAt > 0 then "Wait until the old alliance is over." else "Alliance already exists."
	end
	if agreementType == "NAP" and agreement and agreement.nap then
		return false, if agreement.napEndsAt > 0 then "Wait until the old pact is over." else "Non-Aggression Pact already exists."
	end
	if findPendingSameType(fromRulerId, toRulerId, agreementType) then
		return false, "A matching offer is already pending."
	end
	local requestId = HttpService:GenerateGUID(false)
	local created = now()
	local ttl = lifetime()
	local request: DipRequest = {
		requestId = requestId,
		agreementType = agreementType,
		fromRulerId = fromRulerId,
		toRulerId = toRulerId,
		createdAt = created,
		expiresAt = created + ttl,
		expireThread = nil,
		fromDomain = Domain.Signature(Hierarchy.GetSnapshot().rulers, fromRulerId),
		toDomain = Domain.Signature(Hierarchy.GetSnapshot().rulers, toRulerId),
	}
	request.expireThread = task.delay(ttl, function()
		local expired = requestsById[requestId]
		if expired then
			expired.expireThread = nil
			removeRequest(requestId)
			pushState()
			noticeRulerId(expired.fromRulerId, typeLabel(expired.agreementType) .. " offer expired.")
			noticeRulerId(expired.toRulerId, typeLabel(expired.agreementType) .. " offer expired.", "Waiting")
		end
	end)
	requestsById[requestId] = request
	pushState()
	noticeRulerId(toRulerId, typeLabel(agreementType) .. " offered.", "Waiting")
	return true, requestId
end

function DiplomacyService.Decline(requestId: string, actorRulerId: string): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	local request = requestsById[requestId]
	if not request then
		return false, "Request is no longer valid."
	end
	if now() >= request.expiresAt then
		removeRequest(requestId)
		pushState()
		return false, "Request has expired."
	end
	if actorRulerId ~= request.toRulerId then
		return false, "Only the recipient may decline this offer."
	end
	local permitted, reason = Permissions.Can(actorRulerId, "Diplomacy")
	if not permitted then return false, reason end
	local fromId = request.fromRulerId
	local toId = request.toRulerId
	local label = typeLabel(request.agreementType)
	removeRequest(requestId)
	pushState()
	noticeRulerId(toId, label .. " declined.")
	noticeRulerId(fromId, label .. " declined.")
	return true, label .. " declined."
end

function DiplomacyService.Accept(requestId: string, actorRulerId: string): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	local request = requestsById[requestId]
	if not request then
		return false, "Request is no longer valid."
	end
	if now() >= request.expiresAt then
		removeRequest(requestId)
		pushState()
		return false, "Request has expired."
	end
	if actorRulerId ~= request.toRulerId then
		return false, "Only the recipient may accept this offer."
	end
	local fromRuler = findRuler(request.fromRulerId)
	local toRuler = findRuler(request.toRulerId)
	local canFrom, fromReason = Permissions.Can(request.fromRulerId, "Diplomacy")
	local canTo, toReason = Permissions.Can(actorRulerId, "Diplomacy")
	if not canFrom then return false, fromReason end
	if not canTo then return false, toReason end
	local rows = Hierarchy.GetSnapshot().rulers
	if not fromRuler or not toRuler or fromRuler.rootRulerId == toRuler.rootRulerId
		or request.fromDomain ~= Domain.Signature(rows, request.fromRulerId)
		or request.toDomain ~= Domain.Signature(rows, request.toRulerId) then
		removeRequest(requestId); pushState()
		return false, "Offer's political domain changed. Send a new offer."
	end
	local agreement = getOrCreateAgreement(request.fromRulerId, request.toRulerId)
	if request.agreementType == "Alliance" then
		if agreement.alliance then
			removeRequest(requestId)
			pushState()
			return false, "Alliance already exists."
		end
		agreement.alliance = true
		agreement.allianceInstanceId = HttpService:GenerateGUID(false)
	else
		if agreement.nap then
			removeRequest(requestId)
			pushState()
			return false, "Non-Aggression Pact already exists."
		end
		agreement.nap = true
	end
	local label = typeLabel(request.agreementType)
	removeRequest(requestId)
	pushState()
	noticeRulerId(request.toRulerId, label .. " accepted.")
	noticeRulerId(request.fromRulerId, label .. " accepted.")
	return true, label .. " accepted."
end

local function nameOf(rulerId: string): string
	local ruler = findRuler(rulerId)
	return if ruler then ruler.displayName else "them"
end

-- Skipped if the deal ended some other way first.
local function finishBreak(agreement: Agreement, agreementType: string, endsAt: number)
	if MatchState.IsEnded() or agreementsByKey[pairKey(agreement.leftId, agreement.rightId)] ~= agreement then return end
	if agreementType == "Alliance" then
		if agreement.allianceEndsAt ~= endsAt then return end
		agreement.alliance, agreement.allianceInstanceId, agreement.allianceEndsAt = false, nil, 0
	else
		if agreement.napEndsAt ~= endsAt then return end
		agreement.nap, agreement.napEndsAt = false, 0
	end
	pruneEmpty(agreement)
	pushState()
	local label = typeLabel(agreementType)
	noticeRulerId(agreement.leftId, "Your " .. label .. " with " .. nameOf(agreement.rightId) .. " is over.")
	noticeRulerId(agreement.rightId, "Your " .. label .. " with " .. nameOf(agreement.leftId) .. " is over.")
end

-- Either side can break a deal alone, but it holds for the notice time.
function DiplomacyService.Break(fromRulerId: string, toRulerId: string, agreementType: string): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	if agreementType ~= "Alliance" and agreementType ~= "NAP" then
		return false, "Unknown agreement type."
	end
	local permitted, reason = Permissions.Can(fromRulerId, "Diplomacy")
	if not permitted then return false, reason end
	local agreement = agreementsByKey[pairKey(fromRulerId, toRulerId)]
	if not agreement then
		return false, "No such agreement."
	end
	local seconds = Config.BreakNoticeSeconds
	local endsAt = workspace:GetServerTimeNow() + seconds
	if agreementType == "Alliance" then
		if not agreement.alliance then
			return false, "No Alliance with that realm."
		end
		if agreement.allianceEndsAt > 0 then return false, "It's already ending." end
		agreement.allianceEndsAt = endsAt
	else
		if not agreement.nap then
			return false, "No Non-Aggression Pact with that realm."
		end
		if agreement.napEndsAt > 0 then return false, "It's already ending." end
		agreement.napEndsAt = endsAt
	end
	task.delay(seconds, finishBreak, agreement, agreementType, endsAt)
	pushState()
	local label = typeLabel(agreementType)
	local wait = if seconds == 60 then "1 minute" else seconds .. " seconds"
	noticeRulerId(fromRulerId, "Your " .. label .. " with " .. nameOf(toRulerId) .. " ends in " .. wait .. ".")
	noticeRulerId(toRulerId, nameOf(fromRulerId) .. " is ending your " .. label .. ". It's over in " .. wait .. ".")
	return true, label .. " ends in " .. wait .. "."
end

local function onClientIntent(player: Player, action: any, a: any, b: any)
	if typeof(action) ~= "string" then
		noticePlayer(player, "Invalid request.")
		return
	end
	if action == "Ready" then
		print("[Diplomacy] Ready from", player.Name)
		pushState(player)
		return
	end
	local fromId = Hierarchy.GetRulerIdForUserId(player.UserId)
	if not fromId then
		noticePlayer(player, "No ruler record.")
		return
	end
	if action == "OfferAlliance" or action == "OfferNAP" then
		if typeof(a) ~= "string" then
			noticePlayer(player, "Invalid target.")
			return
		end
		local kind = if action == "OfferAlliance" then "Alliance" else "NAP"
		local ok, result = DiplomacyService.Offer(fromId, a, kind)
		if not ok then
			noticePlayer(player, result)
		else
			noticePlayer(player, typeLabel(kind) .. " offered.")
		end
		return
	end
	if action == "Accept" or action == "Decline" then
		if typeof(a) ~= "string" then
			noticePlayer(player, "Invalid request.")
			return
		end
		local ok, result
		if action == "Accept" then
			ok, result = DiplomacyService.Accept(a, fromId)
		else
			ok, result = DiplomacyService.Decline(a, fromId)
		end
		if not ok then
			noticePlayer(player, result)
		end
		return
	end
	if action == "BreakAlliance" or action == "BreakNAP" then
		if typeof(a) ~= "string" then
			noticePlayer(player, "Invalid target.")
			return
		end
		local kind = if action == "BreakAlliance" then "Alliance" else "NAP"
		local ok, result = DiplomacyService.Break(fromId, a, kind)
		if not ok then
			noticePlayer(player, result)
		end
		return
	end
	noticePlayer(player, "Unknown action.")
end

local knownDomains: { [string]: string } = {}
local knownIndependent: { [string]: boolean } = {}
local function syncIndependence()
	if MatchState.IsEnded() then return end
	local rows = Hierarchy.GetSnapshot().rulers
	local byId = Domain.Index(rows)
	local changed = false
	for id, signature in knownDomains do
		local ruler = byId[id]
		if not ruler then dissolveInvolving(id, "ruler removed")
		elseif knownIndependent[id] and not ruler.independent then
			-- Ordinary fealty still clears old root-owned agreements, not subject domains.
			for key, agreement in agreementsByKey do
				if agreement.scope == "Root" and (agreement.leftId == id or agreement.rightId == id) then
					local other = if agreement.leftId == id then agreement.rightId else agreement.leftId
					noticeRulerId(other, "Root-realm agreement dissolved (ruler became a subject).")
					noticeRulerId(id, "Root-realm agreement dissolved (you became a subject).")
					agreementsByKey[key] = nil; changed = true
				end
			end
		end
		if not ruler or Domain.Signature(rows, id) ~= signature then
			for requestId, request in requestsById do
				if request.fromRulerId == id or request.toRulerId == id then
					noticeRulerId(request.fromRulerId, "Diplomatic offer invalidated: endpoint hierarchy/domain changed.")
					noticeRulerId(request.toRulerId, "Diplomatic offer invalidated: endpoint hierarchy/domain changed.")
					removeRequest(requestId); changed = true
				end
			end
		end
	end
	knownDomains, knownIndependent = {}, {}
	for _, ruler in rows do knownDomains[ruler.rulerId] = Domain.Signature(rows, ruler.rulerId); knownIndependent[ruler.rulerId] = ruler.independent end
	if changed then pushState() end
end

function DiplomacyService.Start()
	if started then
		return
	end
	started = true

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	clientIntent = remotesFolder:WaitForChild("DiplomacyClientEvent") :: RemoteEvent
	serverPush = remotesFolder:WaitForChild("DiplomacyServerEvent") :: RemoteEvent
	MatchState.ConnectIntent(clientIntent, onClientIntent)

	local debugFolder = ServerScriptService:FindFirstChild("DiplomacyDebug")
	if debugFolder then
		debugFolder:Destroy()
	end
	debugFolder = Instance.new("Folder")
	debugFolder.Name = "DiplomacyDebug"
	debugFolder.Parent = ServerScriptService
	debugSnapshot = Instance.new("StringValue")
	debugSnapshot.Name = "LastSnapshot"
	debugSnapshot.Parent = debugFolder
	local help = Instance.new("StringValue")
	help.Name = "Help"
	help.Value =
		"Prototype only. Invoke Offer/Accept/Decline/Break; or DipOffer=fromId=toId=Alliance|NAP; Accept=requestId=actorId; Break=fromId=toId=Alliance|NAP"
	help.Parent = debugFolder
	local invoke = Instance.new("BindableFunction")
	invoke.Name = "Invoke"
	invoke.Parent = debugFolder
	invoke.OnInvoke = function(action: any, a: any, b: any, c: any)
		if action == "Offer" then
			local ok, result = DiplomacyService.Offer(a, b, c)
			print("[Diplomacy] debug Invoke Offer", ok, result)
			return ok, result
		elseif action == "Accept" then
			local ok, result = DiplomacyService.Accept(a, b)
			print("[Diplomacy] debug Invoke Accept", ok, result)
			return ok, result
		elseif action == "Decline" then
			local ok, result = DiplomacyService.Decline(a, b)
			print("[Diplomacy] debug Invoke Decline", ok, result)
			return ok, result
		elseif action == "Break" then
			local ok, result = DiplomacyService.Break(a, b, c)
			print("[Diplomacy] debug Invoke Break", ok, result)
			return ok, result
		end
		return false, "Unknown debug action."
	end

	debugFolder:GetAttributeChangedSignal("DipOffer"):Connect(function()
		local raw = debugFolder:GetAttribute("DipOffer")
		if typeof(raw) ~= "string" then
			return
		end
		local fromId, toId, kind = string.match(raw, "^(.-)=(.-)=(Alliance|NAP)$")
		if fromId and toId and kind then
			local ok, result = DiplomacyService.Offer(fromId, toId, kind)
			print("[Diplomacy] debug Offer", ok, result)
		end
	end)
	debugFolder:GetAttributeChangedSignal("Accept"):Connect(function()
		local raw = debugFolder:GetAttribute("Accept")
		if typeof(raw) ~= "string" then
			return
		end
		local requestId, actorId = string.match(raw, "^(.-)=(.+)$")
		if requestId and actorId then
			local ok, result = DiplomacyService.Accept(requestId, actorId)
			print("[Diplomacy] debug Accept", ok, result)
		end
	end)
	debugFolder:GetAttributeChangedSignal("Break"):Connect(function()
		local raw = debugFolder:GetAttribute("Break")
		if typeof(raw) ~= "string" then
			return
		end
		local fromId, toId, kind = string.match(raw, "^(.-)=(.-)=(Alliance|NAP)$")
		if fromId and toId and kind then
			local ok, result = DiplomacyService.Break(fromId, toId, kind)
			print("[Diplomacy] debug Break", ok, result)
		end
	end)

	_G.__DiplomacyV01 = DiplomacyService

	Hierarchy.SetDiplomacyRefresh(syncIndependence)
	syncIndependence()
	Hierarchy.RulerRemoving:Connect(function(rulerId: string)
		dissolveInvolving(rulerId, "left the match")
	end)

	Players.PlayerAdded:Connect(function(player)
		task.defer(function()
			if player.Parent then
				pushState(player)
			end
		end)
	end)

	pushState()
	print("[Diplomacy] service started")
end

function DiplomacyService.PublishMatch() pushState() end

function DiplomacyService.ResetMatch()
	assert(MatchState.IsResetting())
	for _, request in requestsById do cancelExpire(request) end
	agreementsByKey, requestsById = {}, {}
end

return DiplomacyService
