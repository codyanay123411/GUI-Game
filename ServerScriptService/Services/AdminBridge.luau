--!strict

--[[
	Project Admin Bridge V0.1.

	Kohl's Admin (and Studio debug) call this module. Gameplay services do not
	require Kohl. All mutations go through existing authoritative APIs.
]]

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdminConfig = require(script.Parent.AdminConfig)
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Title = require(script.Parent.TitleProgressionService)
local Warfare = require(script.Parent.WarfareService)
local Economy = require(script.Parent.EconomyService)
local Military = require(script.Parent.MilitaryService)
local Communications = require(script.Parent.CommunicationsService)
local Travel = require(script.Parent.RulerTravelService)

local MatchState = require(script.Parent.MatchState)
local AdminBridge = {}

export type ExecuteResult = {
	ok: boolean,
	message: string,
}

local function fail(message: string): (boolean, string)
	return false, message
end

function AdminBridge.IsGameTester(userId: number): boolean
	return AdminConfig.IsGameTester(userId)
end

function AdminBridge.HelpText(): string
	return table.concat({
		"GameTester commands (authorized UserIds or Kohl SuperAdmin+).",
		"Studio Local Server only: synthetic UserIds < 0 are allowed for testing.",
		";adminhelp",
		";inspectvictory / ;checkvictory",
		";inspectneutral <territoryId>",
		";setneutraldefense <territoryId> <defenders>",
		";inspectwars",
		";inspectterritory <territoryId>",
		";inspectruler <player|rulerId>",
		";setposition <player|rulerId> <territoryId>",
		";setloyalty <territoryId> <0..100> — that province's AI lord; 0 starts their warning unless their liege is there",
		";setowner <territoryId> <player|rulerId|unclaimed>",
		";setprestige <player|rulerId> <number>",
		";inspectgold <player|rulerId>",
		";setgold <player|rulerId> <number>",
		";addgold <player|rulerId> <number>",
		";spendgold <player|rulerId> <number>",
		";inspecttroops <player|rulerId>",
		";settroops <player|rulerId> <number>",
		";addtroops <player|rulerId> <number>",
		";inspectmilitary <warId>",
		";inspectcomms",
		";observer [on|off] — every chat in this server shows in your Logs with its chat, title and relationship",
		";inspectcontest",
		";resolvewar <warId> attacker|defender",
		";inspectrealm <player|rulerId> — read realm membership, personal land and victory progress",
		";checkledgers — read troop reservations and territory-index invariants; no mutation",
		";seedbattle <integer 0..2147483647|clear> — DEBUG future battle RNG; clear restores normal randomness",
		";restartmap — DEBUG restart the match for everyone in this server with the same settings; skips the waiting room",
		";matchtime <minutes> — DEBUG jump to this many minutes into a match that has a time limit",
		";flatmap [on|off] — show everyone in this server the old flat map, or the 3D one again",
		";smallmap [on|off] — let weak devices in this server use the small copy of the 3D map, or give everyone the usual one",
		";newscreens [on|off] — show everyone in this server the new match screen, or the old one again",
		";fillmap [on|off] — DEBUG test rulers take all free land and keep the map full, so the next player to join picks a ruler to serve; off removes them",
		";newserver [names] — make a new private server and go there, alone or with players you name (Name1,Name2); this match keeps running",
		"All inspections are admin-only and remain available after match end. Mutations except restartmap are blocked after match end.",
		"DEBUG setowner bypasses conquest and can trigger final victory; setgold/settroops/setprestige replace test values.",
		"DEBUG resolvewar overrides combat only before mechanical resolution; commitments unwind with zero casualties.",
		"checkvictory evaluates normal rules and may end/freeze the match; it never forces a winner.",
		"Studio fallback: ServerScriptService.AdminDebug.Invoke",
	}, "\n")
end

local function rulerLabel(rulerId: string): string
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId == rulerId then
			return string.format("%s (%s)", ruler.displayName, rulerId)
		end
	end
	return rulerId
end

local function firstPlayer(value: any): Player?
	if typeof(value) == "Instance" and value:IsA("Player") then
		return value
	end
	if typeof(value) == "table" then
		local first = (value :: any)[1]
		if typeof(first) == "Instance" and first:IsA("Player") then
			return first
		end
	end
	return nil
end

function AdminBridge.ResolveRulerId(ref: any): (string?, string?)
	if ref == nil then
		return nil, "Need a player, rulerId, or unclaimed."
	end
	local player = firstPlayer(ref)
	if player then
		local mapped = Hierarchy.GetRulerIdForUserId(player.UserId)
		if mapped then
			return mapped, nil
		end
		return nil, "No ruler for player " .. player.Name
	end
	if typeof(ref) ~= "string" then
		ref = tostring(ref)
	end
	local s = ref :: string
	if s == "" then
		return nil, "Need a player, rulerId, or unclaimed."
	end
	local snap = Hierarchy.GetSnapshot()
	for _, ruler in snap.rulers do
		if ruler.rulerId == s then
			return s, nil
		end
	end
	local asUser = tonumber(s)
	if asUser then
		local mapped = Hierarchy.GetRulerIdForUserId(asUser)
		if mapped then
			return mapped, nil
		end
	end
	local lower = string.lower(s)
	for _, p in Players:GetPlayers() do
		if string.lower(p.Name) == lower or string.lower(p.DisplayName) == lower then
			local mapped = Hierarchy.GetRulerIdForUserId(p.UserId)
			if mapped then
				return mapped, nil
			end
			return nil, "No ruler for player " .. p.Name
		end
	end
	for _, ruler in snap.rulers do
		if typeof(ruler.displayName) == "string" and string.lower(ruler.displayName) == lower then
			return ruler.rulerId, nil
		end
	end
	return nil, "Could not resolve ruler: " .. s
end

-- Whole names only, separated by commas. Any bad name fails the whole list, so nobody is moved by a typo.
local function resolvePlayers(value: any): ({ Player }?, string)
	local found: { Player } = {}
	for _, part in string.split(if value == nil then "" else tostring(value), ",") do
		local name = string.lower(string.match(part, "^%s*(.-)%s*$") :: string)
		if name == "" then continue end
		local match, shared: Player?, boolean = nil, false
		for _, p in Players:GetPlayers() do
			if string.lower(p.Name) == name then match, shared = p, false; break end
			if string.lower(p.DisplayName) == name then
				if match then shared = true else match = p end
			end
		end
		if not match then return nil, "No player here named " .. name .. ". Nobody was moved." end
		if shared then return nil, "More than one player is called " .. name .. ". Use the username." end
		table.insert(found, match :: Player)
	end
	return found, ""
end

local function inspectWars(): (boolean, string)
	local snap = Warfare.GetSnapshot()
	local wars = snap.wars or {}
	local cooldowns = snap.cooldowns or {}
	local lines = { string.format("Active wars: %d", #wars) }
	for _, war in wars do
		table.insert(
			lines,
			string.format(
				"%s\n  attacker: %s\n  defender: %s\n  target: %s",
				tostring(war.warId),
				rulerLabel(war.attackerRootId),
				if war.targetKind == "Unclaimed" then "Unclaimed militia" else rulerLabel(war.defenderRootId),
				tostring(war.targetTerritoryId)
			)
		)
	end
	if #cooldowns > 0 then
		table.insert(lines, string.format("Post-war cooldowns: %d", #cooldowns))
		for _, row in cooldowns do
			table.insert(lines, string.format("  %s until %s", tostring(row.territoryId), tostring(row.endsAt)))
		end
	end
	if #wars == 0 and #cooldowns == 0 then
		return true, "No active wars."
	end
	return true, table.concat(lines, "\n")
end

local function inspectTerritory(territoryId: string): (boolean, string)
	if typeof(territoryId) ~= "string" or territoryId == "" then
		return fail("Need territoryId.")
	end
	territoryId = string.lower(territoryId)
	local known = false
	for _, definition in Territory.GetMapDefinition().territories do
		if definition.id == territoryId then known = true; break end
	end
	if not known then return fail("Unknown territory: " .. territoryId) end
	local owner = Territory.GetOwnerRulerId(territoryId)
	return true, HttpService:JSONEncode({
		territoryId = territoryId,
		hasOwner = owner ~= nil,
		ownerRulerId = owner or "",
	})
end

local function inspectRuler(ref: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(ref)
	if not rulerId then
		return fail(err or "Ruler not found.")
	end
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		if ruler.rulerId == rulerId then
			local row = table.clone(ruler)
			row.position = Travel.GetPosition(rulerId)
			return true, HttpService:JSONEncode(row)
		end
	end
	return fail("Ruler not found.")
end

local function setPosition(ref: any, territoryId: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(ref)
	if not rulerId then return fail(err or "Ruler not found.") end
	if typeof(territoryId) ~= "string" then return fail("Need territoryId.") end
	return Travel.DebugPlace(rulerId, string.lower(territoryId))
end

local function setLoyalty(territoryId: any, value: any): (boolean, string)
	if typeof(territoryId) ~= "string" then return fail("Need territoryId.") end
	return require(script.Parent.LordService).DebugSetLoyalty(string.lower(territoryId), tonumber(value))
end

local function moveLand(territoryId: string, rulerId: string?): (boolean, string)
	local ok, message = Territory.SetOwner(territoryId, rulerId)
	if ok and not MatchState.IsEnded() then require(script.Parent.BuildingService).RecheckBlockers() end
	return ok, message
end

local function setOwner(territoryId: string, ownerRef: any): (boolean, string)
	if typeof(territoryId) ~= "string" or territoryId == "" then
		return fail("Need territoryId.")
	end
	territoryId = string.lower(territoryId)
	if ownerRef == nil then
		return fail("Need player, rulerId, or unclaimed.")
	end
	if typeof(ownerRef) == "string" then
		local lower = string.lower(ownerRef)
		if lower == "" or lower == "unclaimed" then
			return moveLand(territoryId, nil)
		end
	end
	local rulerId, err = AdminBridge.ResolveRulerId(ownerRef)
	if not rulerId then
		return fail(err or "Could not resolve owner.")
	end
	return moveLand(territoryId, rulerId)
end

local function setPrestige(rulerRef: any, valueAny: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(rulerRef)
	if not rulerId then
		return fail(err or "Need player or rulerId.")
	end
	local value = tonumber(valueAny)
	if value == nil then
		return fail("Need numeric Prestige.")
	end
	local ok, callErr = pcall(function()
		Title.DebugSetPrestige(rulerId, value)
	end)
	if not ok then
		return fail(tostring(callErr))
	end
	return true, string.format("Prestige set to %s for %s.", tostring(value), rulerLabel(rulerId))
end

local function inspectGold(rulerRef: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(rulerRef)
	if not rulerId then
		return fail(err or "Need player or rulerId.")
	end
	local snap = Economy.GetInspect(rulerId)
	if not snap then
		return fail("No economy state for " .. rulerLabel(rulerId))
	end
	return true, HttpService:JSONEncode(snap)
end

local function setGold(rulerRef: any, valueAny: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(rulerRef)
	if not rulerId then
		return fail(err or "Need player or rulerId.")
	end
	local value = tonumber(valueAny)
	if value == nil then
		return fail("Need numeric Gold.")
	end
	return Economy.DebugSetGold(rulerId, value)
end

local function addGold(rulerRef: any, valueAny: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(rulerRef)
	if not rulerId then
		return fail(err or "Need player or rulerId.")
	end
	local value = tonumber(valueAny)
	if value == nil then
		return fail("Need numeric Gold.")
	end
	return Economy.AddGold(rulerId, value)
end

local function spendGold(rulerRef: any, valueAny: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(rulerRef)
	if not rulerId then
		return fail(err or "Need player or rulerId.")
	end
	local value = tonumber(valueAny)
	if value == nil then
		return fail("Need numeric Gold.")
	end
	return Economy.TrySpend(rulerId, value)
end

local function inspectTroops(rulerRef: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(rulerRef)
	if not rulerId then
		return fail(err or "Need player or rulerId.")
	end
	local snap = Military.GetInspect(rulerId)
	if not snap then
		return fail("No troop state for " .. rulerLabel(rulerId))
	end
	return true, HttpService:JSONEncode(snap)
end

local function setTroops(rulerRef: any, valueAny: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(rulerRef)
	if not rulerId then
		return fail(err or "Need player or rulerId.")
	end
	local value = tonumber(valueAny)
	if value == nil then
		return fail("Need numeric Troops.")
	end
	return Military.DebugSetTroops(rulerId, value)
end

local function addTroops(rulerRef: any, valueAny: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(rulerRef)
	if not rulerId then
		return fail(err or "Need player or rulerId.")
	end
	local value = tonumber(valueAny)
	if value == nil then
		return fail("Need numeric Troops.")
	end
	return Military.DebugAddTroops(rulerId, value)
end

local function inspectMilitary(warId: any): (boolean, string)
	if typeof(warId) ~= "string" or warId == "" then
		return fail("Need warId.")
	end
	local snap = Military.GetEngagementInspect(warId)
	if not snap then
		return fail("No military engagement.")
	end
	return true, HttpService:JSONEncode(snap)
end

local function inspectContest(): (boolean, string)
	return true, HttpService:JSONEncode(Warfare.GetContestInspect())
end

local function resolveWar(warId: string, outcome: string): (boolean, string)
	if typeof(warId) ~= "string" or warId == "" then
		return fail("Need warId.")
	end
	if typeof(outcome) ~= "string" then
		return fail("Need Attacker or Defender.")
	end
	local normalized = outcome
	local lower = string.lower(outcome)
	if lower == "attacker" then
		normalized = "Attacker"
	elseif lower == "defender" then
		normalized = "Defender"
	end
	return Warfare.DebugResolveWar(warId, normalized)
end

local function inspectRealm(ref: any): (boolean, string)
	local rulerId, err = AdminBridge.ResolveRulerId(ref)
	if not rulerId then return fail(err or "Ruler not found.") end
	local rulers = Hierarchy.GetSnapshot().rulers
	local rootId = ""
	for _, ruler in rulers do
		if ruler.rulerId == rulerId then rootId = ruler.rootRulerId; break end
	end
	local members, holdings = {}, 0
	for _, ruler in rulers do
		if ruler.rootRulerId == rootId then
			local personal = Territory.GetOwnedTerritoryIds(ruler.rulerId)
			holdings += #personal
			table.insert(members, string.format("%s: %d personal territories", rulerLabel(ruler.rulerId), #personal))
		end
	end
	table.sort(members)
	local victory = require(script.Parent.VictoryService).GetSnapshot()
	local progress = require(ReplicatedStorage.Shared.Util.Domination).Evaluate(Territory.GetMapDefinition(), rulers, Territory.GetSnapshot().territories, victory.threshold)
	return true, string.format("Realm root: %s\nRequested ruler: %s\nMembers: %d; all holdings: %d\nDomination conquerable holdings: %s / %d required (%d total)\nMatch: %s\n%s",
		rulerLabel(rootId), rulerLabel(rulerId), #members, holdings, require(ReplicatedStorage.Shared.Util.RulerWeight).Text(progress.counts[rootId] or 0), progress.required, progress.total,
		if victory.ended then "ENDED — final result frozen" else "ACTIVE", table.concat(members, "\n"))
end

local function checkLedgers(): (boolean, string)
	local rulers = Hierarchy.GetSnapshot().rulers
	if #rulers == 0 then return fail("No rulers yet; ledger check unavailable before initialization.") end
	local failures, indexed, rulerIds = {}, {}, {}
	local function whole(value: any): boolean
		return typeof(value) == "number" and value == value and value < math.huge and value >= 0 and value == math.floor(value)
	end
	for _, ruler in rulers do
		local id = ruler.rulerId
		rulerIds[id] = true
		local ledger = Military.GetInspect(id)
		if not ledger then
			table.insert(failures, "Missing troop state: " .. id)
		else
			local reserved = 0
			for _, war in ledger.wars do
				if whole(war.reserved) then reserved += war.reserved
				else table.insert(failures, "Invalid troop reservation: " .. id) end
			end
			if not whole(ledger.total) or not whole(ledger.available) or not whole(ledger.committed)
				or ledger.total ~= ledger.available + ledger.committed or ledger.ledgerOk ~= true or reserved ~= ledger.committed then
				table.insert(failures, "Troop total/available/reservations mismatch: " .. id)
			end
		end
		for _, territoryId in Territory.GetOwnedTerritoryIds(id) do
			if indexed[territoryId] or Territory.GetOwnerRulerId(territoryId) ~= id then
				table.insert(failures, "Ownership index mismatch: " .. territoryId)
			end
			indexed[territoryId] = id
		end
	end
	for _, land in Territory.GetSnapshot().territories do
		local owner = land.ownerRulerId
		if owner and owner ~= "" and (not rulerIds[owner] or indexed[land.territoryId] ~= owner) then
			table.insert(failures, "Missing owner/index: " .. land.territoryId)
		end
	end
	table.sort(failures)
	return #failures == 0, if #failures == 0 then string.format("Ledger check OK: %d rulers; troop totals/reservations and territory indexes agree. Read-only current snapshot; not a full gameplay test.", #rulers)
		else "Ledger check FAILED:\n" .. table.concat(failures, "\n")
end

local function seedBattle(value: any): (boolean, string)
	if typeof(value) == "string" and string.lower(value) == "clear" then
		Military.DebugSetSeed(nil :: any)
		return true, "DEBUG battle seed cleared; future battles use normal randomness. Existing resolved outcomes unchanged."
	end
	local seed = if typeof(value) == "string" or typeof(value) == "number" then tonumber(value) else nil
	if not seed or seed ~= seed or seed < 0 or seed > 2147483647 or seed ~= math.floor(seed) then
		return fail("Need integer seed 0..2147483647 or clear. No seed changed.")
	end
	Military.DebugSetSeed(seed)
	return true, string.format("DEBUG battle seed %d set for future rolls; resolved outcomes unchanged. Use seedbattle clear after testing.", seed)
end

--[[
	actorUserId: Player.UserId for Kohl/live commands.
	nil = Studio/server BindableFunction (already server-only).
]]
local function pushFeedback(actorUserId: number?, operation: string, ok: boolean, message: string)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local event = remotes and remotes:FindFirstChild("AdminFeedbackEvent")
	if not (event and event:IsA("RemoteEvent")) then
		return
	end
	local payload = {
		ok = ok,
		operation = operation,
		message = message,
	}
	if actorUserId ~= nil then
		local player = Players:GetPlayerByUserId(actorUserId)
		if player then
			event:FireClient(player, payload)
		end
		return
	end
	for _, player in Players:GetPlayers() do
		if AdminConfig.IsGameTester(player.UserId) then
			event:FireClient(player, payload)
		end
	end
end

function AdminBridge.Execute(actorUserId: number?, operation: string, a: any, b: any, c: any): (boolean, string)
	local function done(ok: boolean, message: string): (boolean, string)
		pushFeedback(actorUserId, if typeof(operation) == "string" then operation else "Unknown", ok, message)
		return ok, message
	end
	if actorUserId ~= nil then
		if not AdminConfig.IsGameTester(actorUserId) then
			print("[Admin] denied userId", actorUserId, operation)
			return done(fail("Not a GameTester."))
		end
	end
	if typeof(operation) ~= "string" then
		return done(fail("Need operation."))
	end
	local op = operation
	if MatchState.IsEnded() and ({ SetOwner = true, SetPosition = true, SetLoyalty = true, SetPrestige = true, SetGold = true, AddGold = true, SpendGold = true, SetTroops = true, AddTroops = true, ResolveWar = true, SetNeutralDefense = true, SeedBattle = true })[op] then return done(false, if MatchState.IsWaiting() then "Start the match first." else "Match ended.") end
	print("[Admin] Execute", actorUserId or "studio", op, a, b, c)
	if op == "Help" then
		return done(true, AdminBridge.HelpText())
	elseif op == "InspectRealm" then
		return done(inspectRealm(a))
	elseif op == "CheckLedgers" then
		return done(checkLedgers())
	elseif op == "RestartMap" then
		return done(require(script.Parent.MatchReplayService).ForceRestart())
	elseif op == "MatchTime" then
		local minutes = tonumber(a)
		if not minutes or minutes ~= minutes or minutes < 0 or minutes > 600 then return done(false, "Use matchtime and a number of minutes, such as matchtime 19.") end
		return done(require(script.Parent.VictoryService).SetElapsed(minutes * 60))
	elseif op == "FlatMap" then
		local word = if a == nil then "" else string.lower(tostring(a))
		if word ~= "" and word ~= "on" and word ~= "off" then return done(false, "Use flatmap on or flatmap off.") end
		local flat = if word == "" then workspace:GetAttribute("FlatMap") ~= true else word == "on"
		workspace:SetAttribute("FlatMap", flat)
		return done(true, if flat then "Everyone here now sees the flat map." else "Everyone here now sees the 3D map.")
	elseif op == "SmallMap" then
		local word = if a == nil then "" else string.lower(tostring(a))
		if word ~= "" and word ~= "on" and word ~= "off" then return done(false, "Use smallmap on or smallmap off.") end
		local allowed = if word == "" then workspace:GetAttribute("SmallMapCopy") == false else word == "on"
		workspace:SetAttribute("SmallMapCopy", allowed)
		return done(true, if allowed then "Weak devices here now use the small map copy." else "Everyone here now uses the usual 3D map.")
	elseif op == "NewScreens" then
		local word = if a == nil then "" else string.lower(tostring(a))
		if word ~= "" and word ~= "on" and word ~= "off" then return done(false, "Use newscreens on or newscreens off.") end
		local new = if word == "" then workspace:GetAttribute("NewScreens") ~= true else word == "on"
		workspace:SetAttribute("NewScreens", new)
		return done(true, if new then "Everyone here now sees the new screens." else "Everyone here now sees the old screens.")
	elseif op == "FillMap" then
		local word = if a == nil then "" else string.lower(tostring(a))
		if word ~= "" and word ~= "on" and word ~= "off" then return done(false, "Use fillmap on or fillmap off.") end
		return done(require(script.Parent.LandlessJoinService).DebugFill(if word == "" then nil else word == "on"))
	elseif op == "Observer" then
		local player = if actorUserId ~= nil then Players:GetPlayerByUserId(actorUserId) else nil
		if not player then return done(false, "Run this as a player in the game.") end
		local word = if a == nil then "" else string.lower(tostring(a))
		if word ~= "" and word ~= "on" and word ~= "off" then return done(false, "Use observer on or observer off.") end
		return done(Communications.SetObserver(player, if word == "" then nil else word == "on"))
	elseif op == "NewServer" then
		local player = if actorUserId ~= nil then Players:GetPlayerByUserId(actorUserId) else nil
		if not player then return done(false, "Run this as a player in the game.") end
		local guests, problem = resolvePlayers(a)
		if not guests then return done(false, problem) end
		return done(require(script.Parent.StaffServerService).CreateAndJoin(player, guests))
	elseif op == "SeedBattle" then
		return done(seedBattle(a))
	elseif op == "InspectVictory" then
		return done(true, HttpService:JSONEncode(require(script.Parent.VictoryService).GetSnapshot()))
	elseif op == "CheckVictory" then
		require(script.Parent.VictoryService).Evaluate()
		return done(true, HttpService:JSONEncode(require(script.Parent.VictoryService).GetSnapshot()))
	elseif op == "InspectNeutral" then
		local state = require(script.Parent.NeutralDefenseService).Get(tostring(a))
		return done(state ~= nil, HttpService:JSONEncode(state or { error = "Not Unclaimed" }))
	elseif op == "SetNeutralDefense" then
		return done(require(script.Parent.NeutralDefenseService).DebugSet(tostring(a), tonumber(b)))
	elseif op == "InspectWars" then
		return done(inspectWars())
	elseif op == "InspectTerritory" then
		return done(inspectTerritory(a))
	elseif op == "InspectRuler" then
		return done(inspectRuler(a))
	elseif op == "SetPosition" then
		return done(setPosition(a, b))
	elseif op == "SetLoyalty" then
		return done(setLoyalty(a, b))
	elseif op == "SetOwner" then
		return done(setOwner(a, b))
	elseif op == "SetPrestige" then
		return done(setPrestige(a, b))
	elseif op == "InspectGold" then
		return done(inspectGold(a))
	elseif op == "SetGold" then
		return done(setGold(a, b))
	elseif op == "AddGold" then
		return done(addGold(a, b))
	elseif op == "SpendGold" then
		return done(spendGold(a, b))
	elseif op == "InspectTroops" then
		return done(inspectTroops(a))
	elseif op == "SetTroops" then
		return done(setTroops(a, b))
	elseif op == "AddTroops" then
		return done(addTroops(a, b))
	elseif op == "InspectComms" then
		return done(true, HttpService:JSONEncode(Communications.DebugInspect()))
	elseif op == "InspectMilitary" then
		return done(inspectMilitary(a))
	elseif op == "InspectContest" then
		return done(inspectContest())
	elseif op == "ResolveWar" then
		return done(resolveWar(a, b))
	end
	local _ = c
	return done(fail("Unknown operation."))
end

-- Moderation has its own trusted staff gate; never relax the gameplay/GameTester gate.
function AdminBridge.ExecuteModeration(player: Player, operation: string, ticket: any): any
	local moderation = require(script.Parent.ModerationService)
	assert((operation == "Warn" or operation == "RemoveWarn" or operation == "RemoveReport") and moderation.Can(player, operation), "Moderation permission required.")
	if operation=="RemoveReport" then return moderation.RemoveReport(player,ticket) end
	if operation=="RemoveWarn" then return moderation.RemoveWarning(player,ticket) end
	return moderation.IssueWarning(player, ticket)
end

return AdminBridge
