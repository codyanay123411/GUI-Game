--!strict

--[[
	Authoritative territory ownership for Territory / Map Foundation V0.1.

	Match state only. Map geometry lives in MapConfiguration.
	Does not own political hierarchy; listens to hierarchy ruler lifecycle.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local MapCatalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local TitleRequirements = require(ReplicatedStorage.Shared.Util.TitleRequirements)
local MapAdjacency = require(ReplicatedStorage.Shared.Util.MapAdjacency)
local MapRegions = require(ReplicatedStorage.Shared.Util.MapRegions)
local Hierarchy = require(ServerScriptService.Services.PoliticalHierarchyService)

local MatchState = require(script.Parent.MatchState)
local MatchSettings = require(script.Parent.MatchSettings)
local Neutral = require(script.Parent.NeutralDefenseService)
local TerritoryMapService = {}
local revisionByTerritory: { [string]: number } = {}

local ownerChangedBindable = Instance.new("BindableEvent")
TerritoryMapService.OwnershipChanged = ownerChangedBindable.Event

local started = false
local mapDef
local resolvedTitleRequirements: { TitleRequirements.TitleRequirement } = {}
local ownershipAccounting: ((string, string?, string?, number) -> ())? = nil

-- One synchronous, non-yielding Title-service accounting observer, before ownership writes.
function TerritoryMapService.SetOwnershipAccounting(callback: (string, string?, string?, number) -> ())
	assert(ownershipAccounting == nil, "Ownership accounting already installed")
	ownershipAccounting = callback
end

local function accountOwnership(id: string, previous: string?, nextOwner: string?)
	if previous ~= nextOwner and ownershipAccounting then
		ownershipAccounting(id, previous, nextOwner, workspace:GetServerTimeNow())
	end
end
local mapChosen: { (any) -> () } = {}
-- For anything worked out from the map's own data: called now, and again each time a match gets another map.
function TerritoryMapService.OnMapChosen(callback: (any) -> ())
	table.insert(mapChosen, callback)
	if mapDef then callback(mapDef) end
end
local ownerByTerritory: { [string]: string } = {}
local territoriesByRuler: { [string]: { string } } = {}
local colorIndexByRuler: { [string]: number } = {}
local nextColorIndex = 1

local remotesFolder: Folder
local clientIntent: RemoteEvent
local serverPush: RemoteEvent
local debugSnapshot: StringValue?

local function definitionById()
	local byId = {}
	for _, t in mapDef.territories do
		byId[t.id] = t
	end
	return byId
end

-- A random free province for a new ruler, away from everyone when there is room. When there isn't, the fewest
-- neighbors, and AI rulers before players: a player's realm next door blocks a Capital for the whole match.
function TerritoryMapService.PickStart(allowed: ((any) -> boolean)?): string?
	local roots = {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do roots[ruler.rulerId] = ruler.rootRulerId end
	local choices, fewest = {}, math.huge
	for _, province in mapDef.territories do
		if ownerByTerritory[province.id] or (allowed and not allowed(province)) then continue end
		local crowding = 0
		for _, id in province.adjacentIds do
			local owner = ownerByTerritory[id]
			if owner then crowding += if Hierarchy.IsAI(roots[owner] or owner) then 1 else 100 end
		end
		if crowding < fewest then choices, fewest = {}, crowding end
		if crowding == fewest then table.insert(choices, province.id) end
	end
	return if #choices > 0 then choices[math.random(1, #choices)] else nil
end

local function ensureColor(rulerId: string)
	if colorIndexByRuler[rulerId] == nil then
		colorIndexByRuler[rulerId] = nextColorIndex
		nextColorIndex += 1
	end
end

local function buildSnapshot()
	local territories = {}
	for _, t in mapDef.territories do
		local owner = ownerByTerritory[t.id]
		table.insert(territories, {
			territoryId = t.id,
			ownerRulerId = owner or "",
			hasOwner = owner ~= nil,
			neutralDefense = if not owner then Neutral.Get(t.id) else nil,
		})
	end
	table.sort(territories, function(a, b)
		return a.territoryId < b.territoryId
	end)
	local rulerColors = {}
	for rulerId, index in colorIndexByRuler do
		table.insert(rulerColors, {
			rulerId = rulerId,
			colorIndex = index,
		})
	end
	table.sort(rulerColors, function(a, b)
		return a.rulerId < b.rulerId
	end)
	return {
		mapId = mapDef.mapId,
		territories = territories,
		rulerColors = rulerColors,
	}
end

local councilRefresh: (() -> ())? = nil
function TerritoryMapService.SetCouncilRefresh(callback: () -> ())
	assert(councilRefresh == nil, "Council refresh already installed")
	councilRefresh = callback
end

local function pushState(toPlayer: Player?)
	local payload = buildSnapshot()
	local encoded = HttpService:JSONEncode(payload)
	if debugSnapshot then
		debugSnapshot.Value = encoded
	end
	if toPlayer then
		print("[Territory] push State to", toPlayer.Name)
		MatchState.Send(serverPush, toPlayer, "State", encoded)
	else
		print("[Territory] push State all clients")
		MatchState.Send(serverPush, nil, "State", encoded)
	end
	if councilRefresh then councilRefresh() end
	ownerChangedBindable:Fire()
end

local function unclaimRuler(rulerId: string)
	if MatchState.IsEnded() then return end
	local owned = territoriesByRuler[rulerId]
	if not owned then
		colorIndexByRuler[rulerId] = nil
		return
	end
	for _, territoryId in owned do
		if ownerByTerritory[territoryId] == rulerId then
			accountOwnership(territoryId, rulerId, nil)
			revisionByTerritory[territoryId] = (revisionByTerritory[territoryId] or 0) + 1
			ownerByTerritory[territoryId] = nil
			print("[Territory] unclaimed", territoryId, "from", rulerId)
		end
	end
	territoriesByRuler[rulerId] = nil
	colorIndexByRuler[rulerId] = nil
	pushState()
end

local function assignStartingTerritory(rulerId: string, resetting: boolean?)
	if MatchState.IsEnded() and not (resetting and MatchState.IsResetting()) then return end
	local existing = territoriesByRuler[rulerId]
	if existing and #existing > 0 then
		return
	end
	local pick = TerritoryMapService.PickStart()
	if not pick then
		warn("[Territory] no free starting territory for", rulerId)
		return
	end
	accountOwnership(pick, nil, rulerId)
	ensureColor(rulerId)
	revisionByTerritory[pick] = (revisionByTerritory[pick] or 0) + 1
	ownerByTerritory[pick] = rulerId
	territoriesByRuler[rulerId] = { pick }
	print("[Territory] assigned", pick, "to", rulerId)
	pushState()
end

-- For a ruler who joined when no land was free, once some is (LandlessJoinService).
function TerritoryMapService.AssignStart(rulerId: string): boolean
	if not TerritoryMapService.PickStart() then return false end
	assignStartingTerritory(rulerId)
	local owned = territoriesByRuler[rulerId]
	return owned ~= nil and #owned > 0
end

function TerritoryMapService.GetOwnershipRevision(territoryId: string): number
	return revisionByTerritory[territoryId] or 0
end

function TerritoryMapService.RefreshPublicState()
	pushState()
end

function TerritoryMapService.GetSnapshot()
	return buildSnapshot()
end

function TerritoryMapService.GetMapId(): string
	return mapDef.mapId
end

function TerritoryMapService.GetTitleRequirements(): { TitleRequirements.TitleRequirement }
	return resolvedTitleRequirements
end

function TerritoryMapService.GetMapDefinition()
	return mapDef
end

function TerritoryMapService.GetOwnerRulerId(territoryId: string): string?
	return ownerByTerritory[territoryId]
end

-- Nil until a ruler first holds land.
function TerritoryMapService.GetColorIndex(rulerId: string): number?
	return colorIndexByRuler[rulerId]
end

function TerritoryMapService.GetOwnedTerritoryIds(rulerId: string): { string }
	local owned = territoriesByRuler[rulerId]
	if not owned then
		return {}
	end
	local copy = table.clone(owned)
	table.sort(copy)
	return copy
end

function TerritoryMapService.AreAdjacent(territoryA: string, territoryB: string): boolean
	if territoryA == territoryB then
		return false
	end
	local byId = definitionById()
	local def = byId[territoryA]
	if not def then
		return false
	end
	for _, adj in def.adjacentIds do
		if adj == territoryB then
			return true
		end
	end
	return false
end

-- Authoritative ownership change for conquest / debug. Not a client remote.
function TerritoryMapService.SetOwner(territoryId: string, rulerId: string?): (boolean, string)
	if MatchState.IsEnded() then return false, "Match ended." end
	local byId = definitionById()
	if not byId[territoryId] then
		return false, "Unknown territory."
	end
	local previous = ownerByTerritory[territoryId]
	accountOwnership(territoryId, previous, if rulerId == "" then nil else rulerId)
	revisionByTerritory[territoryId] = (revisionByTerritory[territoryId] or 0) + 1
	if previous then
		local list = territoriesByRuler[previous]
		if list then
			local nextList = {}
			for _, id in list do
				if id ~= territoryId then
					table.insert(nextList, id)
				end
			end
			territoriesByRuler[previous] = nextList
		end
	end
	if rulerId == nil or rulerId == "" then
		ownerByTerritory[territoryId] = nil
	else
		ensureColor(rulerId)
		ownerByTerritory[territoryId] = rulerId
		local list = territoriesByRuler[rulerId] or {}
		local already = false
		for _, id in list do
			if id == territoryId then
				already = true
				break
			end
		end
		if not already then
			table.insert(list, territoryId)
		end
		territoriesByRuler[rulerId] = list
	end
	pushState()
	-- A lord who loses their last province is gone before the realm is counted.
	if previous and previous ~= rulerId and #territoriesByRuler[previous] == 0 then Hierarchy.RemoveLord(previous) end
	require(script.Parent.VictoryService).Evaluate()
	return true, "Ownership updated."
end

-- Prototype/debug only. Not a client remote.
function TerritoryMapService.DebugSetOwner(territoryId: string, rulerId: string?)
	local ok, err = TerritoryMapService.SetOwner(territoryId, rulerId)
	assert(ok, err)
end

local function onClientIntent(player: Player, action: any)
	if action == "Ready" then
		print("[Territory] Ready from", player.Name)
		pushState(player)
	end
end

-- Takes the map from the match settings. Only between matches, while nobody holds land.
function TerritoryMapService.ChooseMap()
	assert(not started or MatchState.IsWaiting() or MatchState.IsResetting(), "The map can't change during a match")
	local wanted = MapCatalog.Get(MatchSettings.Get("map")) or MapCatalog.GetDefault()
	if wanted == mapDef then return end
	local ok, err = MapAdjacency.Validate(wanted.territories)
	assert(ok, err)
	MapRegions.Validate(wanted)
	resolvedTitleRequirements = TitleRequirements.Resolve(wanted)
	mapDef = wanted
	for _, callback in mapChosen do callback(mapDef) end
	ReplicatedStorage:SetAttribute("MapId", mapDef.mapId)
	print("[Territory] map:", mapDef.displayName)
end

function TerritoryMapService.Start()
	if started then
		return
	end
	TerritoryMapService.ChooseMap()
	started = true
	-- As soon as the host picks it, so every screen can prepare the land before the start.
	MatchSettings.OnChanged(function(key)
		if key == "map" and MatchState.IsWaiting() and not MatchState.IsResetting() then TerritoryMapService.ChooseMap() end
	end)

	remotesFolder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	clientIntent = remotesFolder:WaitForChild("TerritoryClientEvent") :: RemoteEvent
	serverPush = remotesFolder:WaitForChild("TerritoryServerEvent") :: RemoteEvent

	MatchState.ConnectIntent(clientIntent, onClientIntent)

	local debugFolder = ServerScriptService:FindFirstChild("TerritoryMapDebug")
	if debugFolder then
		debugFolder:Destroy()
	end
	debugFolder = Instance.new("Folder")
	debugFolder.Name = "TerritoryMapDebug"
	debugFolder.Parent = ServerScriptService
	debugSnapshot = Instance.new("StringValue")
	debugSnapshot.Name = "LastSnapshot"
	debugSnapshot.Parent = debugFolder
	debugFolder:GetAttributeChangedSignal("SetOwner"):Connect(function()
		local raw = debugFolder:GetAttribute("SetOwner")
		if typeof(raw) ~= "string" then
			return
		end
		local territoryId, rulerId = string.match(raw, "^(.-)=(.*)$")
		if not territoryId then
			warn("[Territory] debug SetOwner expected territoryId=rulerId")
			return
		end
		if rulerId == nil or rulerId == "" then
			TerritoryMapService.DebugSetOwner(territoryId, nil)
		else
			TerritoryMapService.DebugSetOwner(territoryId, rulerId)
		end
	end)

	Hierarchy.RulerCreated:Connect(function(rulerId: string, userId: number?)
		if typeof(userId) == "number" then
			assignStartingTerritory(rulerId)
		end
	end)
	Hierarchy.RulerRemoving:Connect(function(rulerId: string)
		unclaimRuler(rulerId)
	end)

	local snap = Hierarchy.GetSnapshot()
	for _, ruler in snap.rulers do
		if ruler.hasUser == true then
			assignStartingTerritory(ruler.rulerId)
		end
	end

	-- Prototype/debug: running instance for Command Bar / MCP. Not a client remote.
	_G.__TerritoryMapV01 = TerritoryMapService
end

function TerritoryMapService.ResetMatch()
	assert(MatchState.IsResetting())
	ownerByTerritory, territoriesByRuler, colorIndexByRuler, revisionByTerritory = {}, {}, {}, {}
	nextColorIndex = 1
	for _, ruler in Hierarchy.GetSnapshot().rulers do if ruler.hasUser then assignStartingTerritory(ruler.rulerId, true) end end
end

return TerritoryMapService
