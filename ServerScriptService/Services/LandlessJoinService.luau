--!strict
-- A player who joins when no land is free picks a ruler to serve, or waits for land when no player holds any.
-- Hierarchy owns the oath, Territory the land, RulerTravel where they stand; this only runs the choice.
-- Design: docs/superpowers/specs/2026-12-20-lieges-and-landless-joiners-design.md
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Buildings = require(script.Parent.BuildingService)
local Travel = require(script.Parent.RulerTravelService)
local Match = require(script.Parent.MatchState)
local Service = {}

local PICK_SECONDS = 30

-- Rulers who joined with no land, until they hold some. deadline is set while they are choosing.
type Entry = { deadline: number?, token: number }

local started = false
local scheduled = false
local watched: { [string]: Entry } = {}
local push: RemoteEvent

local function findRuler(rulerId: string): any?
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId == rulerId then return ruler end
	end
	return nil
end

-- Player rulers with land who may take this one, fewest vassals first.
local function candidates(rulerId: string): { any }
	local rows = {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		local provinces = #Territory.GetOwnedTerritoryIds(ruler.rulerId)
		if ruler.isAI or provinces == 0 or not Hierarchy.CanServe(rulerId, ruler.rulerId) then continue end
		table.insert(rows, { rulerId = ruler.rulerId, name = ruler.displayName, rank = ruler.titleName, provinces = provinces,
			vassals = #ruler.vassalIds, color = Territory.GetColorIndex(ruler.rulerId) or 0 })
	end
	table.sort(rows, function(a, b)
		if a.vassals ~= b.vassals then return a.vassals < b.vassals end
		if a.provinces ~= b.provinces then return a.provinces < b.provinces end
		if a.name ~= b.name then return a.name < b.name end
		return a.rulerId < b.rulerId
	end)
	return rows
end

local function stateFor(rulerId: string?): any
	local entry = if rulerId then watched[rulerId] else nil
	local ruler = if rulerId and entry then findRuler(rulerId) else nil
	if not rulerId or not entry or not ruler or ruler.liegeId ~= "" then return {} end
	if entry.deadline then return { choosing = true, endsAt = entry.deadline, rulers = candidates(rulerId) } end
	return { waiting = true }
end

local function send(rulerId: string)
	local userId = Hierarchy.GetUserId(rulerId)
	local player = if userId then Players:GetPlayerByUserId(userId) else nil
	if player then Match.Send(push, player, "State", HttpService:JSONEncode(stateFor(rulerId))) end
end

local consider: (string) -> ()

-- nil picks the first row, which is what the timer does.
function Service.Choose(rulerId: string, liegeId: any): (boolean, string)
	local entry = watched[rulerId]
	if Match.IsEnded() or not entry or not entry.deadline then return false, "Nothing to choose." end
	local rows = candidates(rulerId)
	local pick = if liegeId == nil then rows[1] else nil
	for _, row in rows do if row.rulerId == liegeId then pick = row end end
	if not pick then consider(rulerId); return false, "They can't take you now. Pick again." end
	local ok, message = Hierarchy.JoinAsVassal(rulerId, pick.rulerId)
	if not ok then consider(rulerId); return false, message end
	entry.deadline = nil
	local home = Buildings.GetCapital(pick.rulerId) or Territory.GetOwnedTerritoryIds(pick.rulerId)[1]
	if home then Travel.Place(rulerId, home) end
	send(rulerId)
	return true, ""
end

consider = function(rulerId: string)
	local entry = watched[rulerId]
	if not entry then return end
	local ruler = findRuler(rulerId)
	if not ruler or Match.IsEnded() then watched[rulerId] = nil; return end
	if #Territory.GetOwnedTerritoryIds(rulerId) > 0 then watched[rulerId] = nil; send(rulerId); return end
	if ruler.liegeId ~= "" then
		if entry.deadline then entry.deadline = nil; send(rulerId) end
		return
	end
	if Territory.AssignStart(rulerId) then watched[rulerId] = nil; send(rulerId); return end
	if #candidates(rulerId) == 0 then entry.deadline = nil; send(rulerId); return end
	if not entry.deadline then
		entry.deadline = workspace:GetServerTimeNow() + PICK_SECONDS
		entry.token += 1
		local token = entry.token
		task.delay(PICK_SECONDS, function()
			local current = watched[rulerId]
			if current and current.token == token and current.deadline then Service.Choose(rulerId, nil) end
		end)
	end
	send(rulerId)
end

local function watch(rulerId: string)
	if Match.IsEnded() or watched[rulerId] or not findRuler(rulerId) or #Territory.GetOwnedTerritoryIds(rulerId) > 0 then return end
	watched[rulerId] = { token = 0 }
	consider(rulerId)
end

local function refresh()
	if scheduled then return end
	scheduled = true
	task.defer(function()
		scheduled = false
		if Match.IsResetting() then return end
		local ids = {}
		for rulerId in watched do table.insert(ids, rulerId) end
		for _, rulerId in ids do consider(rulerId) end
	end)
end

function Service.GetForPlayer(player: Player): any
	return stateFor(Hierarchy.GetRulerIdForUserId(player.UserId))
end

function Service.PublishMatch()
	if not started then return end
	if not Match.IsEnded() then
		for _, ruler in Hierarchy.GetSnapshot().rulers do
			if ruler.hasUser and ruler.liegeId == "" then watch(ruler.rulerId) end
		end
	end
	for _, player in Players:GetPlayers() do
		Match.Send(push, player, "State", HttpService:JSONEncode(Service.GetForPlayer(player)))
	end
end

function Service.ResetMatch()
	assert(Match.IsResetting())
	watched = {}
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
	push = remote("JoinServerEvent")
	Match.ConnectIntent(remote("JoinClientEvent"), function(player: Player, action: any, liegeId: any)
		if action == "Ready" then
			Match.Send(push, player, "State", HttpService:JSONEncode(Service.GetForPlayer(player)))
			return
		end
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		if action ~= "Choose" or not rulerId or typeof(liegeId) ~= "string" then return end
		local ok, message = Service.Choose(rulerId, liegeId)
		if not ok then Match.Send(push, player, "Notice", message) end
	end)
	-- Territory hears of a new ruler too, and may give them land first; look once it has.
	Hierarchy.RulerCreated:Connect(function(rulerId: string, userId: number?)
		if typeof(userId) == "number" then task.defer(watch, rulerId) end
	end)
	Hierarchy.RulerRemoving:Connect(function(rulerId: string) watched[rulerId] = nil end)
	Hierarchy.StateChanged:Connect(refresh)
	Territory.OwnershipChanged:Connect(refresh)
	_G.__LandlessJoinV01 = Service
end

return Service
