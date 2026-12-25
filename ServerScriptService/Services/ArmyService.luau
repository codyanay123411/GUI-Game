--!strict
-- The army a ruler sends without them, one each: out to a battle, over the sea, and home to wherever its ruler is.
-- MilitaryService keeps its troops and decides the battle, WarfareService declares it. This owns the road.
-- Everyone sees where an army is and roughly how big; only its ruler ever gets the number.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Match = require(script.Parent.MatchState)
local Territory = require(script.Parent.TerritoryMapService)
local Travel = require(script.Parent.RulerTravelService)
local Path = require(ReplicatedStorage.Shared.Util.TravelPath)
local TravelConfig = require(ReplicatedStorage.Shared.Config.TravelConfig)
local Service = {}

-- What the army does on arrival. It repeats every check and may refuse.
type OnArrive = () -> (boolean, string)
type Trip = { destinationId: string, startedAt: number, arrivesAt: number, stops: { Path.Stop } }
-- `provinceId` is where it stands or fights when it isn't on a trip.
type Army = { phase: "Out" | "Sea" | "Battle" | "Home", amount: number, targetId: string, provinceId: string,
	trip: Trip?, act: OnArrive?, warId: string?, departureId: string? }

local TICK_SECONDS = 0.2
local started = false
local armies: { [string]: Army } = {}
local push: RemoteEvent

local function military(): any
	return require(script.Parent.MilitaryService)
end

local function placeName(territoryId: string): string
	for _, province in Territory.GetMapDefinition().territories do
		if province.id == territoryId then return province.displayName end
	end
	return territoryId
end

local function notice(rulerId: string, message: string)
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId ~= rulerId or not ruler.hasUser then continue end
		local player = Players:GetPlayerByUserId(ruler.userId)
		if player then Match.Send(push, player, "Notice", message) end
	end
end

local function publish()
	Travel.PublishMatch()
	military().PublishMatch()
end

local function sizeOf(amount: number): number
	local size = 1
	for _, atLeast in TravelConfig.ArmySizes do if amount >= atLeast then size += 1 end end
	return size
end

-- Public: part of every player's travel news.
function Service.GetRows(): { any }
	local rows = {}
	for rulerId, army in armies do
		local row: any = { rulerId = rulerId, size = sizeOf(army.amount), provinceId = army.provinceId, fighting = army.phase == "Battle", home = army.phase == "Home" }
		local trip = army.trip
		if trip then
			local points = {}
			for _, stop in trip.stops do table.insert(points, { x = stop.x, y = stop.y, seconds = stop.seconds, sea = stop.sea }) end
			row.trip = { destinationId = trip.destinationId, startedAt = trip.startedAt, arrivesAt = trip.arrivesAt, points = points }
		end
		table.insert(rows, row)
	end
	table.sort(rows, function(a, b) return a.rulerId < b.rulerId end)
	return rows
end

local function sailing(army: Army): boolean
	local trip = army.trip
	return army.phase == "Sea" or (trip ~= nil and Path.IsSailing(trip.stops, workspace:GetServerTimeNow() - trip.startedAt))
end

-- For the army's own ruler only.
function Service.GetOwn(rulerId: string): any?
	local army = armies[rulerId]
	if not army then return nil end
	return { phase = army.phase, amount = army.amount, targetId = army.targetId, provinceId = army.provinceId,
		arrivesAt = if army.trip then army.trip.arrivesAt else nil, homeId = if army.phase == "Home" and army.trip then army.trip.destinationId else nil }
end

local function setTrip(army: Army, stops: { Path.Stop }, destinationId: string)
	local now = workspace:GetServerTimeNow()
	army.trip = { destinationId = destinationId, startedAt = now, arrivesAt = now + stops[#stops].seconds, stops = stops }
end

-- The troops are simply their ruler's again.
local function disband(rulerId: string, message: string?)
	armies[rulerId] = nil
	military().ReleaseMarch(rulerId, true)
	if message then notice(rulerId, message) end
	publish()
end

-- `route` finds the way from where the army is now.
local function goHome(rulerId: string, army: Army, route: (string) -> { Path.Stop }?)
	local home = Travel.HomeOf(rulerId)
	local stops = if home then route(home) else nil
	if not home or not stops then disband(rulerId, "Your army has disbanded and rejoined you."); return end
	army.phase, army.act, army.warId, army.departureId = "Home", nil, nil, nil
	setTrip(army, stops, home)
	publish()
end

-- Back over the water it came by, then on by road.
local function sailBack(army: Army): (string) -> { Path.Stop }?
	local trip, departureId = army.trip :: Trip, army.departureId :: string
	local elapsed = math.clamp(workspace:GetServerTimeNow() - trip.startedAt, 0, trip.arrivesAt - trip.startedAt)
	return function(home: string): { Path.Stop }?
		local rest = Travel.ArmyRouteFrom(departureId, home)
		if not rest then return nil end
		local x, y = Path.At(trip.stops, elapsed)
		local coast = trip.stops[1]
		local stops: { Path.Stop } = { { x = x, y = y, seconds = 0, sea = false, turns = {} }, { x = coast.x, y = coast.y, seconds = elapsed, sea = true, turns = {} } }
		local inland = elapsed + math.sqrt((rest[1].x - coast.x) ^ 2 + (rest[1].y - coast.y) ^ 2) / TravelConfig.SentArmyMapUnitsPerSecond
		for index, stop in rest do
			local later = table.clone(stop)
			later.seconds += inland
			if index == 1 then later.turns = { departureId } end
			table.insert(stops, later)
		end
		return stops
	end
end

-- Sets out from where the ruler is. `placeId` is where it marches: the target, or the port for a sea attack.
function Service.Send(rulerId: string, placeId: string, targetId: string, amount: number, act: OnArrive): (boolean, string)
	if Match.IsEnded() then return false, "Match ended." end
	if armies[rulerId] then return false, "You already have an army out. Wait until it's back." end
	if amount ~= amount or amount % 1 ~= 0 or amount < TravelConfig.SmallestSentArmy then return false, string.format("Send at least %d troops.", TravelConfig.SmallestSentArmy) end
	local stops, reason = Travel.ArmyRoute(rulerId, placeId)
	if not stops then return false, reason end
	if not military().HoldMarch(rulerId, amount, true) then return false, "You don't have that many troops ready." end
	local army: Army = { phase = "Out", amount = amount, targetId = targetId, provinceId = placeId, trip = nil, act = act, warId = nil, departureId = nil }
	setTrip(army, stops, placeId)
	armies[rulerId] = army
	publish()
	return true, "Your army is on its way to " .. placeName(targetId) .. "."
end

function Service.Recall(rulerId: string): (boolean, string)
	if Match.IsEnded() then return false, "Match ended." end
	local army = armies[rulerId]
	if not army then return false, "You have no army out." end
	if army.phase == "Home" then return false, "Your army is already coming back." end
	if army.phase == "Battle" then return false, "Your army is in a battle." end
	local trip = army.trip
	if sailing(army) or not trip then return false, "You can't turn a ship around." end
	goHome(rulerId, army, function(home) return Travel.ArmyRouteTurning(trip.stops, workspace:GetServerTimeNow() - trip.startedAt, home) end)
	return true, "Your army is coming back."
end

-- WarfareService: its battle has begun, on land or after landing.
function Service.EnterBattle(rulerId: string, warId: string, territoryId: string)
	local army = armies[rulerId]
	if not army then return end
	army.phase, army.trip, army.act, army.warId, army.provinceId = "Battle", nil, nil, warId, territoryId
	publish()
end

-- WarfareService: its ships have left. MilitaryService lands them, so this trip has no arrival of its own.
function Service.Sail(rulerId: string, warId: string, travel: any)
	local army = armies[rulerId]
	if not army then return end
	army.phase, army.act, army.warId, army.departureId = "Sea", nil, warId, travel.departureId
	army.trip = { destinationId = army.targetId, startedAt = travel.launchedAt, arrivesAt = travel.arrivesAt, stops = {
		{ x = travel.from.x, y = travel.from.y, seconds = 0, sea = false, turns = {} },
		{ x = travel.to.x, y = travel.to.y, seconds = travel.arrivesAt - travel.launchedAt, sea = true, turns = {} },
	} }
	publish()
end

-- MilitaryService: the battle is over or was called off, and these are left. They have to walk home.
function Service.Returned(rulerId: string, warId: string, survivors: number)
	local army = armies[rulerId]
	if not army or army.warId ~= warId then return end
	if Match.IsEnded() then armies[rulerId] = nil; return end
	if survivors <= 0 or not military().HoldMarch(rulerId, survivors, true) then disband(rulerId, nil); return end
	army.amount = survivors
	if army.phase == "Sea" then goHome(rulerId, army, sailBack(army)); return end
	local from = army.provinceId
	goHome(rulerId, army, function(home) return Travel.ArmyRouteFrom(from, home) end)
end

local function arrive(rulerId: string, army: Army)
	local act = army.act
	army.act, army.trip = nil, nil
	local ok, message = false, ""
	if act then
		-- The battle takes the troops over; if it is refused they march on, homeward.
		military().ReleaseMarch(rulerId, true)
		ok, message = act()
	end
	if ok or armies[rulerId] ~= army then return end
	notice(rulerId, "Your army turned back. " .. message)
	if not military().HoldMarch(rulerId, army.amount, true) then disband(rulerId, nil); return end
	local from = army.provinceId
	goHome(rulerId, army, function(home) return Travel.ArmyRouteFrom(from, home) end)
end

-- Follows its ruler: turns when they settle somewhere else, waits when they aren't back yet.
local function comeHome(rulerId: string, army: Army, now: number)
	local home, trip = Travel.HomeOf(rulerId), army.trip
	if not home then disband(rulerId, "Your army has disbanded and rejoined you."); return end
	if trip and trip.destinationId ~= home then
		if not sailing(army) then goHome(rulerId, army, function(to) return Travel.ArmyRouteTurning(trip.stops, now - trip.startedAt, to) end) end
		return
	end
	if trip then
		if now < trip.arrivesAt then return end
		army.trip = nil; army.provinceId = trip.destinationId
		if not Travel.IsPresent(rulerId, army.provinceId) then publish() end
	end
	if Travel.IsPresent(rulerId, army.provinceId) then
		disband(rulerId, string.format("Your army is back with %d troops.", army.amount))
	elseif home ~= army.provinceId then
		local from = army.provinceId
		goHome(rulerId, army, function(to) return Travel.ArmyRouteFrom(from, to) end)
	end
end

local function step()
	if Match.IsEnded() then return end
	local now = workspace:GetServerTimeNow()
	for rulerId, army in table.clone(armies) do
		if army.phase == "Out" then
			if army.trip and now >= army.trip.arrivesAt then arrive(rulerId, army) end
		elseif army.phase == "Home" then comeHome(rulerId, army, now) end
	end
end

function Service.FreezeMatch()
	table.clear(armies)
	Travel.PublishMatch()
end

function Service.ResetMatch()
	assert(Match.IsResetting())
	table.clear(armies)
end

function Service.Start()
	if started then return end
	started = true
	push = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TravelServerEvent") :: RemoteEvent
	Hierarchy.RulerRemoving:Connect(function(rulerId: string)
		if not armies[rulerId] then return end
		armies[rulerId] = nil
		Travel.PublishMatch()
	end)
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			step()
		end
	end)
	_G.__ArmyV01 = Service
end

return Service
