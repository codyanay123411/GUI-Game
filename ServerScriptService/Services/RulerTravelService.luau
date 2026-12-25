--!strict
-- Where every ruler is, and the trips they are on. SightService decides who sees which. Of troops only an army's size group is, never a number.
-- Territory and Hierarchy own the land and the realm. WarfareService owns attacks and MilitaryService
-- owns battles; they ask here who is present, and tell us when a battle takes or frees a ruler.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Match = require(script.Parent.MatchState)
local Diplomacy = require(script.Parent.DiplomacyService)
local Sight = require(script.Parent.SightService)
local Domain = require(ReplicatedStorage.Shared.Util.PoliticalDomain)
local Path = require(ReplicatedStorage.Shared.Util.TravelPath)
local Routes = require(ReplicatedStorage.Shared.Util.NavalRoutes)
local TravelConfig = require(ReplicatedStorage.Shared.Config.TravelConfig)
local MilitaryConfig = require(ReplicatedStorage.Shared.Config.MilitaryConfig)
local Service = {}

-- What a ruler set out to do. It repeats every check on arrival and may refuse.
type OnArrive = () -> (boolean, string)
-- What the ruler hears before the reason, when that is refused.
-- `dropped` is told when the ruler turns away before acting. `leads` is the size group of the army they take along.
type Plan = { act: OnArrive, refused: string, dropped: (() -> ())?, leads: number? }
-- A voyage carries an attack's warId and ends when MilitaryService lands it.
type Trip = { destinationId: string, startedAt: number, arrivesAt: number, stops: { Path.Stop }, plan: Plan?, warId: string?, leads: number? }
-- Standing in a province, on a trip, or attacking: their own attack, or an ally's they joined. Until an attack is won, provinceId is where it began.
-- `arriving` is the size group of an army that has just arrived, for the battle its ruler may now enter.
type Position = { provinceId: string, trip: Trip?, battle: { warId: string, territoryId: string, leads: number? }?, arriving: number? }

local REQUEST_SECONDS = 0.25
local PLAN_SECONDS = 0.1
local started = false
local positions: { [string]: Position } = {}
local lastRequest: { [Player]: number } = {}
local lastPlan: { [Player]: number } = {}
local graph: Path.Graph
-- The same map at a sent army's speed, made the first time one marches.
local armyGraph: Path.Graph? = nil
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

local function graphFor(sending: boolean?): Path.Graph
	-- Sea routes are still loading only in the first seconds of a new map.
	while Path.AddNextSea(graph, Territory.GetMapDefinition(), MilitaryConfig) do end
	if not sending then return graph end
	local made = armyGraph or Path.AtSpeed(graph, TravelConfig.SentArmyMapUnitsPerSecond)
	armyGraph = made
	return made
end

-- The trip ends without its plan: whatever was set aside for it is free again.
local function drop(position: Position)
	local plan = if position.trip then position.trip.plan else nil
	if position.trip then position.trip.plan = nil end
	if plan and plan.dropped then plan.dropped() end
end

-- Which size group an army is in: all that other players may know of it.
function Service.SizeOf(amount: number): number
	local size = 1
	for _, atLeast in TravelConfig.ArmySizes do if amount >= atLeast then size += 1 end end
	return size
end

-- The size group of everyone ready to march now, for a ruler who chooses their troops only on arrival.
local function readySize(rulerId: string): number?
	local ready = require(script.Parent.MilitaryService).ReadyToMarch(rulerId)
	return if ready > 0 then Service.SizeOf(ready) else nil
end

function Service.GetSnapshot(): any
	local rows = {}
	for rulerId, position in positions do
		local row: any = { rulerId = rulerId, provinceId = if position.battle then position.battle.territoryId else position.provinceId, fighting = position.battle ~= nil,
			leads = if position.battle then position.battle.leads else nil }
		local trip = position.trip
		if trip then
			local points = {}
			for _, stop in trip.stops do table.insert(points, { x = stop.x, y = stop.y, seconds = stop.seconds, sea = stop.sea }) end
			row.trip = { destinationId = trip.destinationId, startedAt = trip.startedAt, arrivesAt = trip.arrivesAt, points = points }
			row.leads = if trip.plan then trip.plan.leads else trip.leads
		end
		table.insert(rows, row)
	end
	table.sort(rows, function(a, b) return a.rulerId < b.rulerId end)
	return { rulers = rows, armies = require(script.Parent.ArmyService).GetRows() }
end

function Service.PublishMatch()
	if not started then return end
	local snapshot = Service.GetSnapshot()
	require(script.Parent.MatchRecorder).Travel(snapshot)
	Sight.Publish("travel", push, Service.GetSnapshot)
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

-- Provinces by owner, and by the ruler at the top of their realm.
local function lands(rulers: { any }): ({ [string]: string }, { [string]: { string } }, { [string]: { string } })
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
	return rootOf, own, realm
end

-- A ruler may stop anywhere in their realm, and on the land of an ally and the ally's vassals.
local function mayStop(ruler: any, territoryId: string): boolean
	local owner = Territory.GetOwnerRulerId(territoryId)
	local holder = if owner then findRuler(owner) else nil
	if not holder then return false end
	return holder.rootRulerId == ruler.rootRulerId
		or Domain.AllyOf(Hierarchy.GetSnapshot().rulers, Diplomacy.GetSnapshot().agreements, ruler.rulerId, holder.rulerId) ~= nil
end

-- Keeps every ruler somewhere they may stand. Trips and attacks are left alone until they end.
local function settle(): boolean
	local rulers = Hierarchy.GetSnapshot().rulers
	local rootOf, own, realm = lands(rulers)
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
			-- A player vassal with no land of their own starts on their liege's land.
			local start = mine[1] or (if not ruler.isAI then (own[ruler.liegeId] or allowed)[1] else nil)
			if start then positions[id] = { provinceId = start }; changed = true end
		elseif position.battle or (position.trip and position.trip.warId) then
			continue
		elseif #allowed == 0 then
			drop(position)
			positions[id] = nil; changed = true
		elseif not position.trip and not table.find(allowed, position.provinceId) and (ruler.isAI or not mayStop(ruler, position.provinceId)) then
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
	position.trip = nil
	local plan, ruler = trip.plan, findRuler(rulerId)
	local rootOf, _, realm = lands(Hierarchy.GetSnapshot().rulers)
	local home = realm[rootOf[rulerId] or ""] or {}
	local welcome = plan == nil or (ruler ~= nil and mayStop(ruler, trip.destinationId))
	if welcome then position.provinceId = trip.destinationId end
	if plan then
		position.arriving = plan.leads
		local ok, message = plan.act()
		position.arriving = nil
		if not ok then
			if not welcome and #home > 0 then position.provinceId = nearest(trip.destinationId, home) end
			if not Match.IsEnded() then notice(rulerId, plan.refused .. message) end
		end
	end
	if not Match.IsEnded() then settle() end
	Service.PublishMatch()
end

-- Leading an attack, or defending with troops already sent.
function Service.IsFighting(rulerId: string): boolean
	local position = positions[rulerId]
	return (position ~= nil and position.battle ~= nil) or require(script.Parent.MilitaryService).IsFighting(rulerId)
end

-- AI lords never leave their own land. AI rulers travel like players.
function Service.IsPresent(rulerId: string, territoryId: string): boolean
	local position = positions[rulerId]
	if position and position.battle then return position.battle.territoryId == territoryId end
	if position and not position.trip and position.provinceId == territoryId then return true end
	return Territory.GetOwnerRulerId(territoryId) == rulerId and Hierarchy.IsLord(rulerId)
end

function Service.IsHeadingTo(rulerId: string, territoryId: string): boolean
	local position = positions[rulerId]
	return position ~= nil and position.trip ~= nil and position.trip.destinationId == territoryId
end

-- Recruiting, building and appointing happen in person, for players and AI rulers alike.
function Service.MustGo(rulerId: string, territoryId: string): boolean
	return not Service.IsPresent(rulerId, territoryId)
end

-- Where a new trip would begin, or why the ruler can't leave.
-- With `sending` it is an army without its ruler, so a battle doesn't hold it: it leaves from where the ruler set out.
local function setOut(rulerId: string, sending: boolean?): (Path.Point?, any, string)
	local graph = graphFor(sending)
	local position = positions[rulerId]
	if not position then return nil, nil, "You have no land to travel from." end
	local trip = position.trip
	if trip then
		local origin, starts = Path.Turning(graph, trip.stops, workspace:GetServerTimeNow() - trip.startedAt)
		if #starts == 0 then return nil, nil, if sending then "You can't send an army from a ship." else "You can't turn a ship around." end
		return origin, starts, ""
	end
	if not sending and Service.IsFighting(rulerId) then return nil, nil, "You're in a battle." end
	local origin, starts = Path.Standing(graph, position.provinceId)
	return origin, starts, ""
end

local function find(origin: Path.Point, starts: any, territoryId: string, sending: boolean?): { Path.Stop }?
	return Path.Find(graphFor(sending), origin, starts, territoryId)
end

-- Travels, then acts. Already there means acting now. A new trip replaces the old one and its plans.
-- `leads` is the size group of an army taken along on a ride that has no plan.
local function travelTo(rulerId: string, territoryId: string, plan: Plan?, leads: number?): (boolean, string)
	local position = positions[rulerId]
	if not position then return false, "You have no land to travel from." end
	local trip = position.trip
	if trip and trip.destinationId == territoryId and not trip.warId then
		-- A second click on the same place keeps the trip going.
		drop(position)
		trip.plan = plan
		trip.leads = leads
		Service.PublishMatch()
		return true, "On the way."
	end
	if not trip and not plan and not position.battle and position.provinceId == territoryId then return true, "You're already there." end
	local origin, starts, reason = setOut(rulerId)
	if not origin then return false, reason end
	if not trip and plan and position.provinceId == territoryId then
		position.arriving = plan.leads
		local ok, message = plan.act()
		position.arriving = nil
		return ok, message
	end
	local stops = find(origin, starts, territoryId)
	if not stops then return false, "There's no way there." end
	local seconds = stops[#stops].seconds
	local now = workspace:GetServerTimeNow()
	local nextTrip: Trip = { destinationId = territoryId, startedAt = now, arrivesAt = now + seconds, stops = stops, plan = plan, leads = leads }
	drop(position)
	position.trip = nextTrip
	task.delay(seconds, arrive, rulerId, nextTrip)
	Service.PublishMatch()
	return true, "On the way."
end

-- An ally's attack is the one place to ride to on enemy land. Arriving puts the ruler in that battle until it ends.
local function joinAttack(rulerId: string, territoryId: string): (boolean, string)
	local warId, reason = require(script.Parent.MilitaryService).FindAttackToJoin(rulerId, territoryId)
	if not warId then return false, reason or "You can't join the attack on " .. placeName(territoryId) .. " anymore." end
	Service.EnterBattle(rulerId, warId, territoryId)
	return true, ""
end

function Service.Go(rulerId: string, territoryId: any): (boolean, string)
	if Match.IsEnded() then return false, "The match is over." end
	local ruler = findRuler(rulerId)
	if not ruler or not positions[rulerId] then return false, "You have no land to travel from." end
	if ruler.isLord then return false, "AI lords stay home." end
	if typeof(territoryId) ~= "string" or not graph.centers[territoryId] then return false, "Choose a province." end
	-- Everyone sees that an ally is bringing an army, and how big a group it is in.
	if mayStop(ruler, territoryId) then
		local helping = require(script.Parent.MilitaryService).CanHelpAt(rulerId, territoryId)
		return travelTo(rulerId, territoryId, nil, if helping then readySize(rulerId) else nil)
	end
	local warId, reason = require(script.Parent.MilitaryService).FindAttackToJoin(rulerId, territoryId)
	if not warId then return false, reason or "You can only stop in your own realm or an ally's." end
	return travelTo(rulerId, territoryId, { act = function() return joinAttack(rulerId, territoryId) end, refused = "", leads = readySize(rulerId) })
end

-- For attacks only: may end outside the realm, because the caller's action decides what happens there.
-- `amount` is the army the ruler leads. Without one they choose on arrival, and everyone ready rides along.
function Service.March(rulerId: string, territoryId: string, onArrive: OnArrive, dropped: (() -> ())?, amount: number?): (boolean, string)
	if Match.IsEnded() then return false, "Match ended." end
	return travelTo(rulerId, territoryId, { act = onArrive, refused = "Attack called off. ", dropped = dropped, leads = if amount then Service.SizeOf(amount) else readySize(rulerId) })
end

-- For ArmyService: an army leaves from where its ruler is, or from where it already is, at a sent army's speed.
function Service.ArmyRoute(rulerId: string, territoryId: string): ({ Path.Stop }?, string)
	local origin, starts, reason = setOut(rulerId, true)
	if not origin then return nil, reason end
	return find(origin, starts, territoryId, true), "There's no way there."
end
function Service.ArmyRouteFrom(fromId: string, territoryId: string): { Path.Stop }?
	local origin, starts = Path.Standing(graphFor(true), fromId)
	return find(origin, starts, territoryId, true)
end
function Service.ArmyRouteTurning(stops: { Path.Stop }, elapsed: number, territoryId: string): { Path.Stop }?
	local origin, starts = Path.Turning(graphFor(true), stops, elapsed)
	return if #starts > 0 then find(origin, starts, territoryId, true) else nil
end

-- Where an army looks for its ruler: where they stand, or where a plain ride is taking them.
-- A ruler in an attack is looked for where they set out from until they win it.
function Service.HomeOf(rulerId: string): string?
	local position = positions[rulerId]
	if not position then return nil end
	local trip = position.trip
	return if trip and not trip.plan and not trip.warId then trip.destinationId else position.provinceId
end

function Service.SecondsTo(rulerId: string, territoryId: string, sending: boolean?): number?
	local position = positions[rulerId]
	if position and not position.trip and not position.battle and position.provinceId == territoryId then return 0 end
	local origin, starts = setOut(rulerId, sending)
	local stops = if origin then find(origin, starts, territoryId, sending) else nil
	return if stops then stops[#stops].seconds else nil
end

-- The personal coast that reaches the target soonest, counting the way to it, for a ruler or for an army they send.
function Service.BestPort(rulerId: string, targetId: string, sending: boolean?): (string?, number, number)
	local best, bestRide, bestSail = nil, 0, 0
	local origin, starts = setOut(rulerId, sending)
	if not origin then return nil, 0, 0 end
	local ids = table.clone(Territory.GetOwnedTerritoryIds(rulerId))
	table.sort(ids)
	for _, id in ids do
		local route = Routes.Find(Territory.GetMapDefinition(), id, targetId)
		local stops = if route then find(origin, starts, id, sending) else nil
		if not route or not stops then continue end
		local ride, sail = stops[#stops].seconds, Routes.TravelSeconds(route, MilitaryConfig)
		if not best or ride + sail < bestRide + bestSail then best, bestRide, bestSail = id, ride, sail end
	end
	return best, bestRide, bestSail
end

-- Without an `amount`, an army keeps the size group it came with.
function Service.EnterBattle(rulerId: string, warId: string, territoryId: string, amount: number?)
	local position = positions[rulerId]
	if not position then return end
	drop(position)
	local leads = if amount then Service.SizeOf(amount) elseif position.trip and position.trip.warId == warId then position.trip.leads else position.arriving
	position.trip = nil
	position.battle = { warId = warId, territoryId = territoryId, leads = leads }
	Service.PublishMatch()
end

-- The ruler is on the warship. MilitaryService lands it, so this trip has no arrival of its own.
function Service.Sail(rulerId: string, warId: string, territoryId: string, travel: any, amount: number?)
	local position = positions[rulerId]
	if not position then return end
	drop(position)
	position.trip = { destinationId = territoryId, startedAt = travel.launchedAt, arrivesAt = travel.arrivesAt, warId = warId, leads = if amount then Service.SizeOf(amount) else nil, stops = {
		{ x = travel.from.x, y = travel.from.y, seconds = 0, sea = false, turns = {} },
		{ x = travel.to.x, y = travel.to.y, seconds = travel.arrivesAt - travel.launchedAt, sea = true, turns = {} },
	} }
	Service.PublishMatch()
end

local function leave(position: Position, warId: string, wonId: string?): boolean
	if position.battle and position.battle.warId == warId then position.battle = nil
	elseif position.trip and position.trip.warId == warId then position.trip = nil
	else return false end
	if wonId then position.provinceId = wonId end
	return true
end

-- The attack is over. Winners stay in the new province; anyone else is back where they set out from.
function Service.EndBattle(warId: string, wonId: string?)
	local changed = false
	for _, position in positions do changed = leave(position, warId, wonId) or changed end
	if not changed then return end
	Service.PublishMatch()
	-- Land and realms may still be changing in this same step.
	task.defer(refresh)
end

-- One ruler goes home while the attack goes on.
function Service.LeaveBattle(rulerId: string, warId: string): boolean
	local position = positions[rulerId]
	if not position or not leave(position, warId) then return false end
	Service.PublishMatch()
	task.defer(refresh)
	return true
end

-- Where a landless joiner starts: their liege's Capital. The realm rule still applies.
function Service.Place(rulerId: string, territoryId: string): boolean
	local ruler = findRuler(rulerId)
	if not ruler or ruler.isLord or Service.IsFighting(rulerId) or not graph.centers[territoryId] or not mayStop(ruler, territoryId) then return false end
	if positions[rulerId] then drop(positions[rulerId]) end
	positions[rulerId] = { provinceId = territoryId }
	Service.PublishMatch()
	return true
end

-- Tester tool, reached only through AdminBridge. The realm rule still applies.
function Service.DebugPlace(rulerId: string, territoryId: any): (boolean, string)
	if Match.IsEnded() then return false, "Match ended." end
	local ruler, position = findRuler(rulerId), positions[rulerId]
	if not ruler or not position then return false, "That ruler has no position." end
	if ruler.isLord then return false, "AI lords stay home." end
	if Service.IsFighting(rulerId) then return false, "They're in a battle." end
	if typeof(territoryId) ~= "string" or not graph.centers[territoryId] or not mayStop(ruler, territoryId) then return false, "That province isn't in their realm or an ally's." end
	drop(position)
	position.provinceId = territoryId
	position.trip = nil
	Service.PublishMatch()
	return true, ruler.displayName .. " is now in " .. placeName(territoryId) .. "."
end

-- Each trip is sent to everyone, so one player can't flood the server with them.
function Service.TooSoon(player: Player): boolean
	local now = os.clock()
	if now - (lastRequest[player] or 0) < REQUEST_SECONDS then return true end
	lastRequest[player] = now
	return false
end

-- Travel times for the asking player's own attack screen.
local function sendPlan(player: Player, targetId: any)
	local now = os.clock()
	if now - (lastPlan[player] or 0) < PLAN_SECONDS then return end
	lastPlan[player] = now
	local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
	if not rulerId or typeof(targetId) ~= "string" or not graph.centers[targetId] then return end
	local origin, _, reason = setOut(rulerId)
	local armyOrigin, _, armyReason = setOut(rulerId, true)
	local portId, portSeconds, sailSeconds = Service.BestPort(rulerId, targetId)
	local armyPortId, armyPortSeconds, armySailSeconds = Service.BestPort(rulerId, targetId, true)
	-- For land in the fog the screen can't tell by itself whether an attack is possible. Only yes or no.
	local Warfare = require(script.Parent.WarfareService)
	local canAttack = Warfare.CheckDeclaration(rulerId, targetId)
	local bySea = not canAttack and portId ~= nil and Warfare.CheckDeclaration(rulerId, targetId, nil, portId)
	Match.Send(push, player, "Plan", HttpService:JSONEncode({ targetId = targetId, canAttack = canAttack, bySea = bySea, blocked = if origin then nil else reason,
		sendBlocked = if armyOrigin then nil else armyReason, sendSeconds = Service.SecondsTo(rulerId, targetId, true),
		seconds = Service.SecondsTo(rulerId, targetId),
		portId = portId, portSeconds = portSeconds, sailSeconds = sailSeconds,
		armySeconds = if armyPortId then armyPortSeconds + armySailSeconds else nil }))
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
	Territory.OnMapChosen(function(map)
		local made = Path.Build(map, TravelConfig.LandMapUnitsPerSecond)
		graph, armyGraph = made, nil
		task.spawn(function()
			while graph == made and Path.AddNextSea(made, map, MilitaryConfig) do RunService.Heartbeat:Wait() end
		end)
	end)
	push = remote("TravelServerEvent")
	Match.ConnectIntent(remote("TravelClientEvent"), function(player: Player, action: any, territoryId: any)
		if action == "Ready" then
			Sight.Publish("travel", push, Service.GetSnapshot, player)
			return
		end
		if action == "Plan" then sendPlan(player, territoryId); return end
		if (action ~= "Go" and action ~= "Recall") or Service.TooSoon(player) then return end
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		if not rulerId then return end
		if action == "Recall" then
			local _, answer = require(script.Parent.ArmyService).Recall(rulerId)
			Match.Send(push, player, "Notice", answer)
			return
		end
		local ok, message = Service.Go(rulerId, territoryId)
		if not ok then Match.Send(push, player, "Notice", message) end
	end)
	Players.PlayerRemoving:Connect(function(player) lastRequest[player], lastPlan[player] = nil, nil end)
	Hierarchy.StateChanged:Connect(refresh)
	Territory.OwnershipChanged:Connect(refresh)
	Diplomacy.StateChanged:Connect(refresh)
	refresh()
	_G.__RulerTravelV01 = Service
end

return Service
