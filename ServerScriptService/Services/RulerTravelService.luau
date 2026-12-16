--!strict
-- Where every ruler is, and the trips they are on. Positions are public; troops never appear here.
-- Territory and Hierarchy own the land and the realm. Nothing in battle reads a position yet.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Match = require(script.Parent.MatchState)
local Path = require(ReplicatedStorage.Shared.Util.TravelPath)
local TravelConfig = require(ReplicatedStorage.Shared.Config.TravelConfig)
local MilitaryConfig = require(ReplicatedStorage.Shared.Config.MilitaryConfig)
local Service = {}

type Trip = { destinationId: string, startedAt: number, arrivesAt: number, stops: { Path.Stop } }
-- Standing in a province, or on a trip. While traveling, provinceId is where the trip began.
type Position = { provinceId: string, trip: Trip? }

local REQUEST_SECONDS = 0.25
local started = false
local positions: { [string]: Position } = {}
local lastRequest: { [Player]: number } = {}
local graph: Path.Graph
local push: RemoteEvent

local function placeName(territoryId: string): string
	for _, province in Territory.GetMapDefinition().territories do
		if province.id == territoryId then return province.displayName end
	end
	return territoryId
end

local function findRuler(rulerId: string): any?
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId == rulerId then return ruler end
	end
	return nil
end

local function notice(rulerId: string, message: string)
	local ruler = findRuler(rulerId)
	local player = if ruler and ruler.hasUser then Players:GetPlayerByUserId(ruler.userId) else nil
	if player then Match.Send(push, player, "Notice", message) end
end

function Service.GetSnapshot(): any
	local rows = {}
	for rulerId, position in positions do
		local row: any = { rulerId = rulerId, provinceId = position.provinceId }
		local trip = position.trip
		if trip then
			local points = {}
			for _, stop in trip.stops do table.insert(points, { x = stop.x, y = stop.y, seconds = stop.seconds, sea = stop.sea }) end
			row.trip = { destinationId = trip.destinationId, startedAt = trip.startedAt, arrivesAt = trip.arrivesAt, points = points }
		end
		table.insert(rows, row)
	end
	table.sort(rows, function(a, b) return a.rulerId < b.rulerId end)
	return { rulers = rows }
end

function Service.PublishMatch()
	if started then Match.Send(push, nil, "State", HttpService:JSONEncode(Service.GetSnapshot())) end
end

function Service.GetPosition(rulerId: string): any?
	for _, row in Service.GetSnapshot().rulers do
		if row.rulerId ~= rulerId then continue end
		if row.trip then
			row.trip.sailing = Path.IsSailing((positions[rulerId].trip :: Trip).stops, workspace:GetServerTimeNow() - row.trip.startedAt)
		end
		return row
	end
	return nil
end

local function nearest(fromId: string, ids: { string }): string
	local from, best, bestDistance = graph.centers[fromId], ids[1], math.huge
	for _, id in ids do
		local center = graph.centers[id]
		local distance = (center.x - from.x) ^ 2 + (center.y - from.y) ^ 2
		if distance < bestDistance then best, bestDistance = id, distance end
	end
	return best
end

-- Keeps every ruler somewhere they may stand. A trip is left alone until it arrives.
local function settle(): boolean
	local rulers = Hierarchy.GetSnapshot().rulers
	local rootOf: { [string]: string } = {}
	for _, ruler in rulers do rootOf[ruler.rulerId] = ruler.rootRulerId end
	local own: { [string]: { string } }, realm: { [string]: { string } } = {}, {}
	for _, province in Territory.GetMapDefinition().territories do
		local owner = Territory.GetOwnerRulerId(province.id)
		local root = owner and rootOf[owner]
		if not owner or not root then continue end
		own[owner] = own[owner] or {}; table.insert(own[owner], province.id)
		realm[root] = realm[root] or {}; table.insert(realm[root], province.id)
	end
	local changed = false
	for rulerId in positions do
		if not rootOf[rulerId] then positions[rulerId] = nil; changed = true end
	end
	for _, ruler in rulers do
		local id = ruler.rulerId
		local mine = own[id] or {}
		-- AI lords stay home; everyone else may stand anywhere in their realm.
		local allowed = if ruler.isAI then mine else realm[ruler.rootRulerId] or {}
		local position = positions[id]
		if not position then
			if #mine > 0 then positions[id] = { provinceId = mine[1] }; changed = true end
		elseif #allowed == 0 then
			positions[id] = nil; changed = true
		elseif not position.trip and not table.find(allowed, position.provinceId) then
			local lost = position.provinceId
			position.provinceId = nearest(lost, if #mine > 0 then mine else allowed)
			changed = true
			notice(id, string.format("%s is outside your realm. You moved to %s.", placeName(lost), placeName(position.provinceId)))
		end
	end
	return changed
end

local function refresh()
	-- A finished match keeps its last picture, and a restart settles everyone itself.
	if not Match.IsEnded() and settle() then Service.PublishMatch() end
end

local function arrive(rulerId: string, trip: Trip)
	local position = positions[rulerId]
	if not position or position.trip ~= trip then return end
	position.provinceId = trip.destinationId
	position.trip = nil
	if not Match.IsEnded() then settle() end
	Service.PublishMatch()
end

function Service.Go(rulerId: string, territoryId: any): (boolean, string)
	if Match.IsEnded() then return false, "The match is over." end
	local ruler, position = findRuler(rulerId), positions[rulerId]
	if not ruler or not position then return false, "You have no land to travel from." end
	if ruler.isAI then return false, "AI lords stay home." end
	if typeof(territoryId) ~= "string" or not graph.centers[territoryId] then return false, "Choose a province." end
	local owner = Territory.GetOwnerRulerId(territoryId)
	local holder = if owner then findRuler(owner) else nil
	if not holder or holder.rootRulerId ~= ruler.rootRulerId then return false, "You can only stop in your own realm." end
	local now = workspace:GetServerTimeNow()
	local origin, starts
	local trip = position.trip
	if trip then
		-- A second click on the same place keeps the trip going.
		if trip.destinationId == territoryId then return true, "On the way." end
		origin, starts = Path.Turning(graph, trip.stops, now - trip.startedAt)
		if #starts == 0 then return false, "You can't turn a ship around." end
	else
		if position.provinceId == territoryId then return true, "You're already there." end
		origin, starts = Path.Standing(graph, position.provinceId)
	end
	-- Sea routes are still loading only in a server's first seconds.
	while Path.AddNextSea(graph, Territory.GetMapDefinition(), MilitaryConfig) do end
	local stops = Path.Find(graph, origin, starts, territoryId)
	if not stops then return false, "There's no way there." end
	local seconds = stops[#stops].seconds
	local nextTrip: Trip = { destinationId = territoryId, startedAt = now, arrivesAt = now + seconds, stops = stops }
	position.trip = nextTrip
	task.delay(seconds, arrive, rulerId, nextTrip)
	Service.PublishMatch()
	return true, "On the way."
end

-- Tester tool, reached only through AdminBridge. The realm rule still applies.
function Service.DebugPlace(rulerId: string, territoryId: any): (boolean, string)
	if Match.IsEnded() then return false, "Match ended." end
	local ruler, position = findRuler(rulerId), positions[rulerId]
	if not ruler or not position then return false, "That ruler has no position." end
	if ruler.isAI then return false, "AI lords stay home." end
	local owner = if typeof(territoryId) == "string" and graph.centers[territoryId] then Territory.GetOwnerRulerId(territoryId) else nil
	local holder = if owner then findRuler(owner) else nil
	if not holder or holder.rootRulerId ~= ruler.rootRulerId then return false, "That province isn't in their realm." end
	position.provinceId = territoryId
	position.trip = nil
	Service.PublishMatch()
	return true, ruler.displayName .. " is now in " .. placeName(territoryId) .. "."
end

function Service.ResetMatch()
	assert(Match.IsResetting())
	positions = {}
	settle()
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
	local map = Territory.GetMapDefinition()
	graph = Path.Build(map, TravelConfig.LandMapUnitsPerSecond)
	task.spawn(function()
		while Path.AddNextSea(graph, map, MilitaryConfig) do RunService.Heartbeat:Wait() end
	end)
	push = remote("TravelServerEvent")
	Match.ConnectIntent(remote("TravelClientEvent"), function(player: Player, action: any, territoryId: any)
		if action == "Ready" then
			Match.Send(push, player, "State", HttpService:JSONEncode(Service.GetSnapshot()))
			return
		end
		if action ~= "Go" then return end
		-- Each trip is sent to everyone, so one player can't flood the server with them.
		local now = os.clock()
		if now - (lastRequest[player] or 0) < REQUEST_SECONDS then return end
		lastRequest[player] = now
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		if not rulerId then return end
		local ok, message = Service.Go(rulerId, territoryId)
		if not ok then Match.Send(push, player, "Notice", message) end
	end)
	Players.PlayerRemoving:Connect(function(player) lastRequest[player] = nil end)
	Hierarchy.StateChanged:Connect(refresh)
	Territory.OwnershipChanged:Connect(refresh)
	refresh()
	_G.__RulerTravelV01 = Service
end

return Service
