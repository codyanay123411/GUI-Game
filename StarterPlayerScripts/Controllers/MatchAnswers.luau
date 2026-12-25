--!strict
-- Everything that waits for this player's answer: attacks, offers, votes and calls for help. MatchScreen shows the list.
-- The server owns each one; this only reads what it sent, sends the answer, and remembers what ran out unanswered.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Catalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local MilitaryConfig = require(ReplicatedStorage.Shared.Config.MilitaryConfig)
local Map = require(script.Parent.TerritoryMapController)
local State = require(script.Parent.MapContextState)
local Strategy = require(script.Parent.StrategyPresentationController)
local Look = require(script.Parent.ScreenLook)
local Person = require(script.Parent.PersonCard)
local Answers = {}

-- `brief` says the whole thing in one line, for when a page is open. `endsAt` is when it runs out; `shown` is the time to count down to, if another. `label` names it once it is gone.
export type Item = { id: string, attack: boolean, title: string, brief: string?, detail: string?, endsAt: number, shown: number?, choices: { Look.Choice }, label: string, settled: boolean? }

local player = Players.LocalPlayer
-- An answer the server never acted on comes back after this long.
local RETRY = 2.5
local answered: { [string]: number } = {}
local known: { [string]: { label: string, endsAt: number, settled: boolean } } = {}
type Call = { warId: string, territoryId: string, message: string, endsAt: number, heardAt: number, dismissed: boolean, going: boolean }
local calls: { [string]: Call } = {}

local function gui(): any return (player :: any).PlayerGui.HierarchyPrototypeGui end
local function ruler(rulerId: any): any
	for _, row in State.hierarchy.rulers or {} do if row.rulerId == rulerId then return row end end
	return nil
end
local function me(): any
	for _, row in State.hierarchy.rulers or {} do if tonumber(row.userId) == player.UserId then return row end end
	return nil
end
local function placeName(id: any): string return Catalog.Names[id] or "your land" end
local function ownTrip(rulerId: string): any
	for _, row in State.travel.rulers or {} do if row.rulerId == rulerId then return row.trip end end
	return nil
end
local function send(remote: string, ...: any) MatchIntent.Send(ReplicatedStorage.Remotes[remote], ...) end

-- `before` puts aside whatever covers the battle, and the open page too when its place is needed; `changed` asks for a new look at the list.
local before: (boolean?) -> (), changed: () -> () = function(_) end, function() end
local function show(territoryId: string)
	Map.Focus(territoryId)
	Map.Select(territoryId, "silent")
end
local function choose(territoryId: string)
	before(true)
	show(territoryId)
	gui():SetAttribute("MilitaryContextMode", "Battle")
	Strategy.OpenSystem("Military")
	changed()
end
local function troops(territoryId: string): Look.Choice
	return { text = "Choose troops", gold = true, press = function() choose(territoryId) end }
end
-- From the swords on the map: the battle page when it is yours too, or the land's card.
function Answers.Battle(territoryId: string)
	for _, war in State.military.wars or {} do if war.targetTerritoryId == territoryId then choose(territoryId); return end end
	before()
	Map.Focus(territoryId)
	Map.Select(territoryId)
end
local function look(territoryId: string): Look.Choice
	return { text = "Show", press = function() before(); show(territoryId); changed() end }
end
local function answer(id: string, text: string, gold: boolean?, press: () -> ()): Look.Choice
	return { text = text, gold = gold, press = function() answered[id] = os.clock(); press(); changed() end }
end

local function wars(list: { Item }, mine: any)
	local screen = gui()
	local open = if screen:GetAttribute("SelectedSystem") == "Military" and screen:GetAttribute("MilitaryContextMode") ~= "Recruit"
		then screen.PresentationState.SelectedTerritoryId.Value else nil
	local present: { [string]: any } = {}
	for _, war in State.military.wars or {} do
		present[war.warId] = war
		local id = "war:" .. war.warId
		if war.helping or war.locked or (war.phase ~= "commit" and war.phase ~= "travel") then
			-- The server locks a side that never answered with no troops. That one was missed.
			if known[id] and war.locked and (war.intended or 0) > 0 then known[id].settled = true end
			continue
		end
		local place = war.targetDisplayName or placeName(war.targetTerritoryId)
		-- The open battle panel is the answer; the card would say it twice.
		if open == war.targetTerritoryId then if known[id] then known[id].endsAt = war.windowEndsAt; known[id].settled = war.intended ~= nil end; continue end
		if war.role == "Attacker" then
			if war.sent or war.phase == "travel" then continue end
			table.insert(list, { id = id, attack = false, title = "Attack " .. place, detail = "How many go in?", endsAt = war.windowEndsAt,
				choices = { troops(war.targetTerritoryId) }, label = "troops for " .. place, settled = war.intended ~= nil })
			continue
		end
		local attacker = nil
		for _, row in State.warfare.wars or {} do if row.warId == war.warId then attacker = ruler(row.attackerRootId) end end
		local by = if attacker then "by " .. attacker.displayName else nil
		local sea = war.phase == "travel" and war.travel
		local lands = if sea then sea.arrivesAt else nil
		local ends = if lands then lands + MilitaryConfig.CommitWindowSeconds else war.windowEndsAt
		local trip = if war.present == false then ownTrip(mine.rulerId) else nil
		local choice, detail = troops(war.targetTerritoryId), by
		if war.present == false then
			if trip and trip.destinationId == war.targetTerritoryId then
				choice = look(war.targetTerritoryId)
				detail = string.format("You arrive in %ds", math.max(0, math.ceil(trip.arrivesAt - workspace:GetServerTimeNow())))
			elseif war.rideSeconds and workspace:GetServerTimeNow() + war.rideSeconds < ends then
				choice = { text = string.format("Ride there (%ds)", math.ceil(war.rideSeconds)), gold = true, press = function()
					send("TravelClientEvent", "Go", war.targetTerritoryId)
					before(); show(war.targetTerritoryId); changed()
				end }
			else
				choice = look(war.targetTerritoryId)
				detail = (if by then by .. ". " else "") .. "You're too far away."
			end
		elseif lands then choice = look(war.targetTerritoryId) end
		table.insert(list, { id = id, attack = true, title = if lands then "Ships near " .. place else place .. " attacked", detail = detail, endsAt = ends, shown = lands,
			choices = { choice }, label = "attack on " .. place, settled = war.intended ~= nil })
	end
	for warId, call in calls do
		local war = present[warId]
		-- The call can reach the screen a moment before the battle does.
		local alive = if war then war.helping ~= nil and not war.locked and (war.phase == "commit" or war.phase == "travel") else os.clock() - call.heardAt < 2
		if not alive then calls[warId] = nil; continue end
		local id = "help:" .. warId
		if war and war.helping and not call.dismissed and not (call.going and war.present == false) and open ~= call.territoryId then
			local here = war.present ~= false
			table.insert(list, { id = id, attack = false, title = "Help " .. war.helping .. "?", brief = string.format("Help %s at %s?", war.helping, war.targetDisplayName or placeName(call.territoryId)), detail = call.message, endsAt = call.endsAt, choices = {
				if here then troops(call.territoryId) else { text = "Ride to help", gold = true, press = function()
					call.going = true
					send("TravelClientEvent", "Go", call.territoryId)
					before(); show(call.territoryId); changed()
				end },
				{ text = "Not now", press = function() call.dismissed = true; changed() end },
			}, label = war.helping .. "'s call for help", settled = war.intended ~= nil })
		-- Refused, on the way there, or its panel is open: answered, not missed.
		elseif known[id] then known[id].settled = true end
	end
end

local function requests(list: { Item }, mine: any)
	local function each(system: string, fill: (request: any, name: string, short: string, id: string) -> Item)
		for _, request in State[system].requests or {} do
			if request.toRulerId ~= mine.rulerId then continue end
			local from = ruler(request.fromRulerId)
			local item = fill(request, if from then from.titleName .. " " .. from.displayName else "A ruler", if from then from.displayName else "A ruler", system .. ":" .. request.requestId)
			item.endsAt = request.endsAt or workspace:GetServerTimeNow() + 1
			table.insert(list, item)
		end
	end
	local function pair(id: string, remote: string, requestId: string): { Look.Choice }
		return { answer(id, "Accept", true, function() send(remote, "Accept", requestId) end), answer(id, "Decline", false, function() send(remote, "Decline", requestId) end) }
	end
	each("hierarchy", function(request, name, short, id)
		return { id = id, attack = false, title = "New vassal?", brief = name .. " as your vassal?", detail = name .. " wants to serve you.", endsAt = 0, choices = pair(id, "HierarchyClientEvent", request.requestId), label = short .. "'s vassal offer" }
	end)
	each("diplomacy", function(request, name, short, id)
		local pact = request.agreementType == "NAP"
		local allowed = (State.permissions.self or {}).diplomacy == true
		local choices = pair(id, "DiplomacyClientEvent", request.requestId)
		if not allowed then for _, choice in choices do choice.off = true end end
		return { id = id, attack = false, title = if pact then "Peace pact?" else "Alliance?", brief = (if pact then "Peace pact with " else "Alliance with ") .. name .. "?", detail = "with " .. name .. (if allowed then "" else ". Your liege hasn't allowed you to make treaties."), endsAt = 0,
			choices = choices, label = short .. (if pact then "'s pact offer" else "'s alliance offer"), settled = not allowed }
	end)
	each("grants", function(request, _, short, id)
		local place = placeName(request.territoryId)
		return { id = id, attack = false, title = "Land offer", brief = string.format("%s offers %s", short, place), endsAt = 0, choices = pair(id, "GrantsClientEvent", request.requestId), label = short .. "'s offer of " .. place,
			detail = string.format("%s offers %s. %s", short, place, if request.overLimit then "Over your limit: earns no gold." else string.format("%g gold a minute, you pay half.", tonumber(request.gold) or 0)) }
	end)
	for _, lord in State.lords.lords or {} do
		if not lord.leavesIn then continue end
		local who = ruler(lord.rulerId)
		if not who then continue end
		table.insert(list, { id = "lord:" .. lord.rulerId, attack = false, title = who.displayName .. " may leave", brief = who.displayName .. " may leave your realm", detail = "Visit or send a gift to keep them.",
			endsAt = workspace:GetServerTimeNow() + lord.leavesIn, choices = { { text = "See", gold = true, press = function() before(); Person.Show(lord.rulerId); changed() end } }, label = who.displayName, settled = true })
	end
	for _, vote in State.votes.votes or {} do
		local id = "vote:" .. vote.voteId
		if vote.choice ~= "Open" then if known[id] then known[id].settled = true end; continue end
		local proposer, seller, place = ruler(vote.rulerId), ruler(vote.topic.sellerId), placeName(vote.topic.territoryId)
		local whose = if vote.topic.sellerId == mine.rulerId then "your " elseif seller then seller.displayName .. "'s " else ""
		table.insert(list, { id = id, attack = false, title = "Council vote", brief = string.format("Vote: buy %s for %d gold?", place, vote.topic.price), detail = string.format("%s wants to buy %s%s for %d gold.", if proposer then proposer.displayName else "Your liege", whose, place, vote.topic.price),
			endsAt = vote.endsAt, choices = { answer(id, "Yes", true, function() send("VotesClientEvent", "Yes", vote.voteId) end), answer(id, "No", false, function() send("VotesClientEvent", "No", vote.voteId) end) },
			label = "vote on " .. place })
	end
end

-- What waits now, most urgent first, and what went away unanswered since the last look, in words.
function Answers.Look(): ({ Item }, { string })
	local mine, now = me(), workspace:GetServerTimeNow()
	if not mine or gui():GetAttribute("MatchEnded") == true then
		table.clear(known); table.clear(answered)
		return {}, {}
	end
	local all: { Item } = {}
	wars(all, mine)
	requests(all, mine)
	local list, there, gone = {}, {}, {}
	for _, item in all do
		there[item.id] = true
		local at = answered[item.id]
		if at and os.clock() - at >= RETRY then answered[item.id] = nil; at = nil end
		known[item.id] = { label = item.label, endsAt = item.endsAt, settled = item.settled == true or at ~= nil }
		if not at then table.insert(list, item) end
	end
	for id, was in known do
		if there[id] then continue end
		-- Still going on, only not on the card: its panel is open, or you are riding there.
		local war = nil
		if not was.settled then for _, row in State.military.wars or {} do if id == "war:" .. row.warId and not row.locked and (row.phase == "commit" or row.phase == "travel") then war = row end end end
		if war then
			if war.intended ~= nil then was.settled = true end
			continue
		end
		if not was.settled then table.insert(gone, (if now >= was.endsAt - 2 then "Missed: " else "Over: ") .. was.label) end
		known[id] = nil; answered[id] = nil
	end
	table.sort(list, function(a, b)
		if a.attack ~= b.attack then return a.attack end
		return if a.endsAt == b.endsAt then a.id < b.id else a.endsAt < b.endsAt
	end)
	return list, gone
end

function Answers.Start(putAside: (boolean?) -> (), refresh: () -> ())
	before, changed = putAside, refresh
	local function forget() table.clear(calls); table.clear(known); table.clear(answered) end
	MatchIntent.OnChanged(forget)
	MatchIntent.ConnectPush(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("WarfareServerEvent") :: RemoteEvent, function(kind, payload)
		if kind ~= "Help" then return end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
		if not ok or typeof(data) ~= "table" or typeof(data.message) ~= "string" then return end
		calls[data.warId] = { warId = data.warId, territoryId = data.territoryId, message = data.message, endsAt = data.endsAt, heardAt = os.clock(), dismissed = false, going = false }
		refresh()
	end)
	State.Changed.Event:Connect(function(_, kind) if kind == "State" then refresh() end end)
end

return Answers
