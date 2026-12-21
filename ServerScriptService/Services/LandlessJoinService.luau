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
-- The clock starts when the card is on the player's screen. A client that never says so is picked for after this long.
local UNSEEN_SECONDS = 120

-- Rulers who joined with no land, until they hold some. deadline is set once their card is on screen.
type Entry = { choosing: boolean, deadline: number?, token: number }

local started = false
local scheduled = false
local watched: { [string]: Entry } = {}
-- Tester tool: the test rulers that keep the map full.
local filler: { ai: string, lords: { string } }? = nil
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
	if entry.choosing then return { choosing = true, endsAt = entry.deadline or 0, rulers = candidates(rulerId) } end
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
	if Match.IsEnded() or not entry or not entry.choosing then return false, "Nothing to choose." end
	local rows = candidates(rulerId)
	local pick = if liegeId == nil then rows[1] else nil
	for _, row in rows do if row.rulerId == liegeId then pick = row end end
	if not pick then consider(rulerId); return false, "They can't take you now. Pick again." end
	local ok, message = Hierarchy.JoinAsVassal(rulerId, pick.rulerId)
	if not ok then consider(rulerId); return false, message end
	entry.choosing, entry.deadline = false, nil
	local home = Buildings.GetCapital(pick.rulerId) or Territory.GetOwnedTerritoryIds(pick.rulerId)[1]
	if home then Travel.Place(rulerId, home) end
	send(rulerId)
	return true, ""
end

-- The card is on the player's screen, with nothing over it: start their clock.
function Service.Shown(rulerId: string)
	local entry = watched[rulerId]
	if Match.IsEnded() or not entry or not entry.choosing or entry.deadline then return end
	entry.deadline = workspace:GetServerTimeNow() + PICK_SECONDS
	local token = entry.token
	task.delay(PICK_SECONDS, function()
		local current = watched[rulerId]
		if current and current.token == token and current.choosing then Service.Choose(rulerId, nil) end
	end)
	send(rulerId)
end

consider = function(rulerId: string)
	local entry = watched[rulerId]
	if not entry then return end
	local ruler = findRuler(rulerId)
	if not ruler or Match.IsEnded() then watched[rulerId] = nil; return end
	if #Territory.GetOwnedTerritoryIds(rulerId) > 0 then watched[rulerId] = nil; send(rulerId); return end
	if ruler.liegeId ~= "" then
		if entry.choosing then entry.choosing, entry.deadline = false, nil; send(rulerId) end
		return
	end
	if Territory.AssignStart(rulerId) then watched[rulerId] = nil; send(rulerId); return end
	if #candidates(rulerId) == 0 then entry.choosing, entry.deadline = false, nil; send(rulerId); return end
	if not entry.choosing then
		entry.choosing = true
		entry.token += 1
		local token = entry.token
		task.delay(UNSEEN_SECONDS, function()
			local current = watched[rulerId]
			if current and current.token == token and current.choosing then Service.Choose(rulerId, nil) end
		end)
	end
	send(rulerId)
end

local function watch(rulerId: string)
	if Match.IsEnded() or watched[rulerId] or not findRuler(rulerId) or #Territory.GetOwnedTerritoryIds(rulerId) > 0 then return end
	watched[rulerId] = { choosing = false, token = 0 }
	consider(rulerId)
end

local function keepFull()
	local current = filler
	if not current then return end
	if Match.IsEnded() or not findRuler(current.ai) then filler = nil; return end
	while true do
		local land = Territory.PickStart()
		if not land or not Territory.SetOwner(land, current.ai) then break end
	end
end

-- Tester tool, reached only through AdminBridge: test rulers take every free province and any that frees up later,
-- so the next player to join has no free land. Two of them are not AI, so there is someone to serve.
function Service.DebugFill(on: boolean?): (boolean, string)
	if Match.IsEnded() then return false, "Match ended." end
	local want = if on == nil then filler == nil else on
	local current = filler
	if not want then
		if not current then return true, "The map is not being filled." end
		filler = nil
		for _, id in current.lords do Hierarchy.DebugRemoveRuler(id) end
		Hierarchy.DebugRemoveRuler(current.ai)
		return true, "Test rulers removed. Their land is free again."
	end
	if current then return true, "The map is already kept full." end
	local lords = {}
	for _, name in { "Test Lord Ash", "Test Lord Birch" } do
		local id = Hierarchy.DebugCreateMockRuler(name, 1, false)
		local land = Territory.PickStart()
		if land then Territory.SetOwner(land, id) end
		table.insert(lords, id)
	end
	filler = { ai = Hierarchy.DebugCreateMockRuler("Test AI", 1, true), lords = lords }
	keepFull()
	return true, "Map filled and kept full. The next player to join picks a ruler to serve. Run fillmap off to undo."
end

local function refresh()
	if scheduled then return end
	scheduled = true
	task.defer(function()
		scheduled = false
		if Match.IsResetting() then return end
		keepFull()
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
	watched, filler = {}, nil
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
		if action == "Shown" then
			if rulerId then Service.Shown(rulerId) end
			return
		end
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
