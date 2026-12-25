--!strict
-- Turns what the player sees happen into sound: the game events, the music state and the ambience.
-- It only listens. Every rule stays on the server; this reads the same state the screens read.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Sounds = require(ReplicatedStorage.Shared.Util.GameSounds)
local Catalog = require(ReplicatedStorage.Shared.Config.SoundCatalog)
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local View = require(ReplicatedStorage.Shared.Util.PlayerRelevantView)
local Geometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local MapCatalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local State = require(script.Parent.MapContextState)
local Map = require(script.Parent.TerritoryMapController)
local Device = require(script.Parent.DeviceController)
local Communications = require(script.Parent.CommunicationsController)
local SoundSettings = require(script.Parent.SoundSettingsPanel)

local Controller = {}
local WAR_HOLD = 20
local FINAL_SECONDS = 300
-- A realm this many provinces short of winning counts as close.
local CLOSE_TO_WIN = 2
-- Sounds that arrive together are sorted before they play, so a big one can push quieter ones out.
local BUNDLE = 0.15
local QUIET_AFTER_START = 5
local started = false
local player = Players.LocalPlayer
-- The sound check takes over the music and ambience while it is open.
local override = false

local pending: { [string]: boolean } = {}
local pendingSoft = false
local flushAt = 0
local lastPlayedAt = -math.huge
local function emit(key: string, soft: boolean?)
	if soft then pendingSoft = true else pending[key] = true end
	if flushAt == 0 then flushAt = os.clock() + BUNDLE end
end
local function flush()
	local keys = {}
	local big = false
	for key in pending do
		table.insert(keys, key)
		if Catalog.Events[key] and Catalog.Events[key].rank >= 3 then big = true end
	end
	local soft = pendingSoft
	table.clear(pending)
	pendingSoft = false
	flushAt = 0
	for _, key in keys do
		local entry = Catalog.Events[key]
		-- When something big plays, quieter sounds that came with it are dropped.
		if entry and (not big or entry.rank >= 3) then Sounds.Play(key) end
	end
	-- A plain notice chimes only when nothing else spoke for it.
	if soft and #keys == 0 and os.clock() - lastPlayedAt > 0.6 then Sounds.Play("Notice") end
end

local function decode(data: any): any
	if typeof(data) == "table" then return data end
	if typeof(data) ~= "string" then return nil end
	local ok, value = pcall(HttpService.JSONDecode, HttpService, data)
	return if ok then value else nil
end

local function me(): any
	for _, ruler in State.hierarchy.rulers or {} do
		if tonumber(ruler.userId) == player.UserId then return ruler end
	end
	return nil
end

-- What was true at the last look, to compare against. Cleared when a match resets.
type Memory = {
	primed: { [string]: boolean },
	owners: { [string]: string },
	trip: number?,
	rank: number?,
	liege: string?,
	vassals: { [string]: boolean },
	vassalLord: { [string]: boolean },
	requests: { [string]: boolean },
	pacts: { [string]: { alliance: boolean, nap: boolean } },
	votes: { [string]: boolean },
	results: { [string]: string },
	leaving: { [string]: boolean },
	phases: { [string]: string },
	wars: { [string]: boolean },
	warTargets: { [string]: boolean },
	mine: { [string]: string },
	capital: string?,
	land: number,
}
local function fresh(): Memory
	return { primed = {}, owners = {}, vassals = {}, vassalLord = {}, requests = {}, pacts = {}, votes = {}, results = {}, leaving = {}, phases = {}, wars = {}, warTargets = {}, mine = {}, land = 0 }
end
local memory = fresh()
local resetAt = os.clock()
local battleAt: { [string]: number } = {}
local beatenAt = -math.huge
local victory: any = nil
-- A new match generation arrived; the next state says whether a match has just begun.
local startPending = false
local finalFired = false
local warUntil = 0
local inLobby = ReplicatedStorage:GetAttribute("InLobby") == true

local function quiet(): boolean return os.clock() - resetAt < QUIET_AFTER_START end

local function onTravel(mine: any)
	if not mine then return end
	local row
	for _, r in State.travel.rulers or {} do if r.rulerId == mine.rulerId then row = r end end
	local trip = row and row.trip
	local stamp = trip and tonumber(trip.startedAt)
	if stamp and stamp ~= memory.trip and memory.primed.travel then
		local second = trip.points and trip.points[2]
		emit(if second and second.sea == true then "SailOut" else "RideOut")
	end
	memory.trip = stamp
	memory.primed.travel = true
end

local function onTerritory(mine: any)
	local myId = mine and mine.rulerId
	local owners, land = {}, 0
	for _, t in State.territory.territories or {} do
		owners[t.territoryId] = t.ownerRulerId or ""
		if myId and t.ownerRulerId == myId then land += 1 end
	end
	if memory.primed.territory and myId and not quiet() then
		for id, owner in owners do
			local was = memory.owners[id]
			local fought = memory.warTargets[id] or os.clock() - (battleAt[id] or -math.huge) < 6
			if owner == myId and was ~= myId and not fought then emit("Land") end
			if was == myId and owner ~= myId and fought then emit("BattleLost") end
		end
		if memory.land > 0 and land == 0 then beatenAt = os.clock(); emit("Beaten") end
	end
	memory.owners, memory.land = owners, land
	memory.primed.territory = true
end

local function onBuildings()
	local capital = State.buildings.capitalProvince
	if memory.primed.buildings and memory.capital and not capital and not quiet() then
		beatenAt = os.clock()
		emit("Beaten")
	end
	memory.capital = capital
	memory.primed.buildings = true
end

local function onHierarchy(mine: any)
	if not mine then return end
	local primed = memory.primed.hierarchy
	local rank = tonumber(mine.titleRank) or 1
	local liege = mine.liegeId or ""
	if primed then
		if memory.rank and rank > memory.rank then emit("Title") end
		if memory.liege == "" and liege ~= "" and os.clock() - beatenAt > 6 then emit("Oath") end
		if memory.liege and memory.liege ~= "" and liege == "" then emit("Betrayal") end
	end
	local vassals, lords = {}, {}
	local stillHere = {}
	for _, ruler in State.hierarchy.rulers or {} do
		stillHere[ruler.rulerId] = ruler
		if ruler.liegeId == mine.rulerId then vassals[ruler.rulerId] = true; lords[ruler.rulerId] = ruler.isLord == true end
	end
	if primed and not quiet() then
		for id in vassals do
			if not memory.vassals[id] then emit(if lords[id] then "Notice" else "Cheer") end
		end
		for id in memory.vassals do
			local ruler = stillHere[id]
			-- A vassal who leaves without being beaten by someone else has turned on you; a lord just goes.
			if ruler and (ruler.liegeId or "") == "" then emit(if memory.vassalLord[id] then "Notice" else "Betrayal") end
		end
	end
	memory.rank, memory.liege, memory.vassals, memory.vassalLord = rank, liege, vassals, lords
	memory.primed.hierarchy = true
end

local function onRequests(mine: any)
	if not mine then return end
	local now = {}
	for _, system in { "diplomacy", "hierarchy", "grants" } do
		for _, request in State[system].requests or {} do
			if request.toRulerId == mine.rulerId then now[system .. ":" .. tostring(request.requestId)] = true end
		end
	end
	if memory.primed.requests then
		for id in now do if not memory.requests[id] then emit("Offer") end end
	end
	memory.requests = now
	memory.primed.requests = true
end

local function onDiplomacy(mine: any)
	onRequests(mine)
	if not mine then return end
	local pacts = {}
	for _, agreement in State.diplomacy.agreements or {} do
		local other = if agreement.leftRulerId == mine.rulerId then agreement.rightRulerId elseif agreement.rightRulerId == mine.rulerId then agreement.leftRulerId else nil
		if other then pacts[other] = { alliance = agreement.alliance == true, nap = agreement.nap == true } end
	end
	if memory.primed.diplomacy then
		for other, pact in pacts do
			local was = memory.pacts[other] or { alliance = false, nap = false }
			if (pact.alliance and not was.alliance) or (pact.nap and not was.nap) then emit("Cheer") end
		end
		for other, was in memory.pacts do
			local pact = pacts[other] or { alliance = false, nap = false }
			if (was.alliance and not pact.alliance) or (was.nap and not pact.nap) then emit("PactEnded") end
		end
	end
	memory.pacts = pacts
	memory.primed.diplomacy = true
end

local function onVotes()
	local votes, results = {}, {}
	for _, vote in State.votes.votes or {} do votes[tostring(vote.voteId)] = true end
	for _, result in State.votes.results or {} do
		results[tostring(result.rulerId)] = HttpService:JSONEncode({ result.topic, result.passed, result.yes, result.no })
	end
	if memory.primed.votes then
		for id in votes do if not memory.votes[id] then emit("VoteCalled") end end
		for id, text in results do if memory.results[id] ~= text then emit("VoteResult") end end
	end
	memory.votes, memory.results = votes, results
	memory.primed.votes = true
end

local function onLords()
	local leaving = {}
	for _, lord in State.lords.lords or {} do if lord.leavesIn then leaving[lord.rulerId] = true end end
	if memory.primed.lords then
		for id in leaving do if not memory.leaving[id] then emit("Notice") end end
	end
	memory.leaving = leaving
	memory.primed.lords = true
end

local function onMilitary()
	local phases = {}
	for _, war in State.military.wars or {} do
		phases[tostring(war.warId)] = war.phase
		if war.phase == "present" and memory.primed.military and memory.phases[tostring(war.warId)] ~= "present" then emit("Clash") end
	end
	memory.phases = phases
	memory.primed.military = true
end

local function onWarfare(mine: any)
	if not mine then return end
	local root = mine.rootRulerId or mine.rulerId
	local wars, targets = {}, {}
	local relevant = {}
	local ours: { [string]: string } = {}
	for _, war in View.FilterWarsForLocalRoot(State.warfare.wars, root, mine.rulerId) do
		relevant[war.warId] = true
		if war.attackerRootId == mine.rulerId or war.defenderRootId == root or memory.owners[war.targetTerritoryId] == mine.rulerId then ours[war.warId] = war.targetTerritoryId end
	end
	-- A battle of yours that ends with the land yours, and no report of your own troops: your castle or army held it.
	for warId, target in memory.mine do
		if not ours[warId] then
			task.delay(1.5, function()
				if os.clock() - (battleAt[target] or -math.huge) < 5 then return end
				local me2 = me()
				if me2 and memory.owners[target] == me2.rulerId then battleAt[target] = os.clock(); emit("BattleWon") end
			end)
		end
	end
	memory.mine = ours
	for _, war in State.warfare.wars or {} do
		wars[war.warId] = true
		targets[war.targetTerritoryId] = true
		if memory.primed.warfare and not memory.wars[war.warId] then
			if war.attackerRootId == mine.rulerId then
				emit("WarDeclare")
			elseif relevant[war.warId] and (war.defenderRootId == root or memory.owners[war.targetTerritoryId] == mine.rulerId) then
				-- War on you: its own horn, never the old Error sound.
				emit("WarOnYou")
			end
		end
	end
	-- Remember last look's targets too: a war has gone by the time its province changes hands.
	for id in targets do memory.warTargets[id] = true end
	task.delay(8, function()
		for id in memory.warTargets do if not targets[id] then memory.warTargets[id] = nil end end
	end)
	memory.wars = wars
	memory.primed.warfare = true
end

local function onState(system: string, kind: string, data: any)
	if system == "match" and kind == "Reset" then
		memory = fresh()
		resetAt = os.clock()
		finalFired = false
		warUntil = 0
		return
	end
	if system == "military" and kind == "BattleResult" and typeof(data) == "table" then
		if data.targetTerritoryId then battleAt[data.targetTerritoryId] = os.clock() end
		emit(if data.won == true then "BattleWon" else "BattleLost")
		return
	end
	if kind:find("Result") then
		local result = decode(data)
		if typeof(result) ~= "table" then return end
		if result.accepted == false then emit("Refuse"); return end
		if system == "buildings" and result.accepted == true and (result.operation == "Purchase" or result.operation == "Repair") then
			emit("BuildStart")
			task.delay(1.4, emit, "BuildDone")
		end
		return
	end
	if kind ~= "State" then return end
	local mine = me()
	if system == "travel" then onTravel(mine)
	elseif system == "territory" then onTerritory(mine)
	elseif system == "buildings" then onBuildings()
	elseif system == "hierarchy" then onHierarchy(mine); onRequests(mine)
	elseif system == "grants" then onRequests(mine)
	elseif system == "diplomacy" then onDiplomacy(mine)
	elseif system == "votes" then onVotes()
	elseif system == "lords" then onLords()
	elseif system == "military" then onMilitary()
	elseif system == "warfare" then onWarfare(mine) end
end

local function timeLeft(): number?
	if not victory or victory.ended or victory.waiting or (tonumber(victory.length) or 0) <= 0 then return nil end
	return victory.length - (workspace:GetServerTimeNow() - (tonumber(victory.startedAt) or 0))
end

local function closeToWinning(): boolean
	if not victory or victory.ended or victory.waiting then return false end
	local required = tonumber(victory.required) or 0
	if required <= 0 then return false end
	for _, count in victory.counts or {} do
		if (tonumber(count) or 0) >= required - CLOSE_TO_WIN then return true end
	end
	return false
end

local function onVictory(kind: string, payload: any)
	if kind == "State" then
		local state = decode(payload)
		if typeof(state) ~= "table" then return end
		local before = victory
		victory = state
		local beginning = startPending or (before ~= nil and before.waiting == true)
		startPending = false
		if beginning and state.waiting == false and not state.ended then
			-- Horns as the loading screen lifts.
			task.spawn(function()
				local cover = player:WaitForChild("PlayerGui"):FindFirstChild("LoadingScreen")
				local waited = 0
				while cover and cover:IsA("ScreenGui") and cover.Enabled and waited < 25 do waited += task.wait(0.2) end
				emit("MatchStart")
			end)
		end
		if not before then return end
		if not state.ended and not state.waiting and (tonumber(state.length) or 0) > 0 and tonumber(before.required) and tonumber(state.required) and state.required < before.required then
			emit("Bell")
		end
		if state.ended == true and before.ended ~= true then
			local member = state.winnerUserId == player.UserId
			for _, ruler in state.members or {} do if ruler.userId == player.UserId then member = true end end
			emit(if member then "Victory" else "Defeat")
		end
	elseif kind == "Setup" then
		local setup = decode(payload)
		if typeof(setup) ~= "table" then return end
		local people = {}
		for _, person in setup.people or {} do people[tostring(person.userId)] = true end
		local before = memory.primed.setup and memory.results.__people
		if before then
			local was = HttpService:JSONDecode(before)
			for id in people do if not was[id] and tonumber(id) ~= player.UserId then emit("Notice") end end
		end
		memory.results.__people = HttpService:JSONEncode(people)
		memory.primed.setup = true
	elseif kind == "ReplayStatus" then
		local status = decode(payload)
		local votes = typeof(status) == "table" and tonumber(status.votes) or 0
		if votes > (memory.results.__replay and tonumber(memory.results.__replay) or 0) then emit("Notice") end
		memory.results.__replay = tostring(votes)
	end
end

-- Music follows how the match feels: Calm, War when you fight, Final near the end.
local function chooseMusic()
	if override then return end
	local gui = player.PlayerGui:FindFirstChild("HierarchyPrototypeGui")
	local waiting = gui and gui:GetAttribute("WaitingRoom") == true
	if inLobby or waiting then Sounds.SetMusic("Calm", 0.6); return end
	if gui and gui:GetAttribute("MatchEnded") == true then Sounds.SetMusic("Calm", 0.6); return end
	local mine = me()
	local fighting = #(State.military.wars or {}) > 0
	if mine and not fighting then
		local root = mine.rootRulerId or mine.rulerId
		for _, war in View.FilterWarsForLocalRoot(State.warfare.wars, root, mine.rulerId) do
			if war.defenderRootId == root or memory.owners[war.targetTerritoryId] == mine.rulerId then fighting = true end
		end
		for _, row in State.travel.rulers or {} do if row.rulerId == mine.rulerId and row.fighting then fighting = true end end
	end
	if fighting then warUntil = os.clock() + WAR_HOLD end
	local left = timeLeft()
	if left and left <= FINAL_SECONDS and left > 0 and not finalFired then
		finalFired = true
		emit("FinalFive")
	end
	if (left and left <= FINAL_SECONDS) or closeToWinning() then Sounds.SetMusic("Final")
	elseif os.clock() < warUntil then Sounds.SetMusic("War")
	else Sounds.SetMusic("Calm") end
end

-- Ambience follows the screen: wind far out; birds, a village or the sea up close; a battle when one is near.
local definitions: { any } = {}
local centres: { [string]: { x: number, y: number } } = {}
local reach = 0
local function learnMap()
	local map = MapCatalog.Current()
	definitions = map.territories
	table.clear(centres)
	for _, definition in definitions do
		local x, y = Geometry.Centroid(definition.polygon)
		centres[definition.id] = { x = x, y = y }
	end
	-- How far a battle carries: a little over a province.
	reach = map.provinceSize * 1.125
end
learnMap()
MapCatalog.OnChanged(learnMap)

local function chooseAmbience()
	if override then return end
	local gui = player.PlayerGui:FindFirstChild("HierarchyPrototypeGui")
	if inLobby or not gui or gui:GetAttribute("WaitingRoom") == true then Sounds.SetAmbience({}); return end
	local level, x, y = Map.Look()
	if not level or not x or not y then Sounds.SetAmbience({ Wind = 0.4 }); return end
	local far = math.clamp((level - 0.35) / 0.4, 0, 1)
	local near = 1 - far
	local here: string? = nil
	for _, definition in definitions do
		if Geometry.PointInPolygon(x, y, definition.polygon) then here = definition.id; break end
	end
	local mix: { [string]: number } = { Wind = 0.25 + 0.75 * far }
	if here then
		mix.Birds = near
		for _, province in State.buildings.provinces or {} do
			if province.territoryId == here and ((province.townLevel or 0) > 0 or (province.capitalLevel or 0) > 0) then mix.Village = near * 0.8 end
		end
	else
		mix.Sea = 0.25 + 0.75 * near
	end
	-- Your own battles carry from anywhere on a computer; anyone's can be heard up close.
	local mine = me()
	local relevant = {}
	if mine then
		for _, war in View.FilterWarsForLocalRoot(State.warfare.wars, mine.rootRulerId or mine.rulerId, mine.rulerId) do relevant[war.warId] = true end
	end
	local battle = 0
	for _, war in State.warfare.wars or {} do
		local centre = centres[war.targetTerritoryId]
		if centre and not war.travel then
			local close = math.clamp(1 - math.sqrt((centre.x - x) ^ 2 + (centre.y - y) ^ 2) / reach, 0, 1) * near
			if relevant[war.warId] and not Sounds.IsPhone() then close = math.max(close, 0.25) end
			battle = math.max(battle, close)
		end
	end
	if Sounds.IsPhone() and near < 0.5 then battle = 0 end
	if battle > 0 then mix.Battle = battle end
	Sounds.SetAmbience(mix)
end

function Controller.SetOverride(on: boolean) override = on end

function Controller.Start()
	if started then return end
	started = true
	Sounds.Start()
	Sounds.SetPhone(Device.IsPhone())
	Device.Changed.Event:Connect(function() Sounds.SetPhone(Device.IsPhone()) end)
	Sounds.Played.Event:Connect(function(_, played) if played then lastPlayedAt = os.clock() end end)
	ReplicatedStorage:GetAttributeChangedSignal("InLobby"):Connect(function() inLobby = ReplicatedStorage:GetAttribute("InLobby") == true end)
	State.Changed.Event:Connect(onState)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	MatchIntent.ConnectPush(remotes:WaitForChild("VictoryServerEvent") :: RemoteEvent, onVictory)
	MatchIntent.OnChanged(function() victory = nil; startPending = true end)
	Communications.Received.Event:Connect(function(message)
		if typeof(message) == "table" and message.userId ~= player.UserId then emit("Message") end
	end)
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local toast = gui:WaitForChild("ResultToast") :: GuiObject
	toast:GetPropertyChangedSignal("Visible"):Connect(function() if toast.Visible then emit("Notice", true) end end)
	SoundSettings.Start(Controller.SetOverride)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		if flushAt > 0 and os.clock() >= flushAt then flush() end
		elapsed += dt
		if elapsed < 0.5 then return end
		elapsed = 0
		chooseMusic()
		chooseAmbience()
	end)
	chooseMusic()
end

-- For the sound check: lets it fire an event exactly as the game would.
function Controller.Emit(key: string) emit(key) end

return Controller
