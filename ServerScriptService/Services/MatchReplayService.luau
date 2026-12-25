--!strict
-- Same-server restart coordinator. Historical filename; no teleport route remains.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Match = require(script.Parent.MatchState)
local Votes = require(script.Parent.RestartVotes)
local Settings = require(script.Parent.MatchSettings)
local Setup = require(script.Parent.MatchSetupService)
local Recorder = require(script.Parent.MatchRecorder)
local Service = {}
local started = false
local ledger = Votes.New()
local push: RemoteEvent
local revision = 0
local failure: string? = nil
local function membership(excluded: Player?)
	local ids = {};for _, player in Match.GetConnectedPlayers() do if player ~= excluded then table.insert(ids, player.UserId) end end
	Votes.Update(ledger, ids)
end
local function publish()
	revision += 1
	for _, player in Players:GetPlayers() do Service.SendStatus(player) end
end
function Service.SendStatus(player: Player)
	local row = Votes.Snapshot(ledger, player.UserId)
	row.revision = revision;row.generation = Match.GetGeneration()
	row.description = "When half of you want to play again, everyone goes back to the waiting room."
	row.failure = failure
	row.opensAt = Recorder.PlayedAt()
	row.message = failure or string.format("%d / %d votes · %d connected · %d more needed", row.votes, row.required, row.connected, row.needed)
	Match.Send(push, player, "ReplayStatus", HttpService:JSONEncode(row))
end
function Service.GetSnapshot(player: Player?): any
	return Votes.Snapshot(ledger, if player then player.UserId else nil)
end
-- Into the waiting room when `gather` is true, and otherwise straight into a new match.
local function restart(gather: boolean): boolean
	local card = Match.GetFinal()
	ledger.restarting = true;publish()
	if not Match.BeginReset(gather) then return false end
	-- No yields: observers/requests cannot enter a partially reset match.
	local ok, err = pcall(function()
		local function reset(name: string) require(script.Parent[name]).ResetMatch() end
		for _, name in { "CouncilVoteService", "LandPurchaseService", "CommunicationsService", "WarfareService", "DiplomacyService", "BetrayalService",
			"PoliticalPermissionsService", "PoliticalCouncilService", "NeutralDefenseService" } do reset(name) end
		-- Before anything counts provinces for the new match.
		require(script.Parent.TerritoryMapService).ChooseMap()
		reset("PoliticalHierarchyService")
		reset("TitleProgressionService")
		reset("BuildingService")
		reset("TerritoryMapService")
		reset("RegionService")
		reset("EconomyService")
		reset("MilitaryService")
		reset("LordService")
		reset("AIRulerService")
		reset("LandGrantService")
		reset("ArmyService")
		reset("RulerTravelService")
		reset("LandlessJoinService")
	end)
	if not ok then
		failure = "Restart could not complete. The match remains frozen; staff must inspect the server error."
		warn("[MatchRestart] reset failed", tostring(err))
		-- Retain the already-public result card and display a failed-closed status.
		-- Do not resume a partially reset match or claim another vote can repair it.
		if card then
			local final = table.clone(card);final.generation = Match.GetGeneration()
			push:FireAllClients("State", HttpService:JSONEncode(final), Match.GetGeneration())
		end
		publish();return false
	end
	ledger = Votes.New();membership();failure = nil
	Match.FinishReset()
	require(script.Parent.WarRoomService).Refresh()
	Match.Send(push, nil, "MatchReset", Match.GetGeneration())
	for _, name in { "PoliticalHierarchyService", "TerritoryMapService", "TitleProgressionService", "EconomyService",
		"MilitaryService", "WarfareService", "DiplomacyService", "PoliticalCouncilService", "CommunicationsService", "BuildingService", "LordService", "LandGrantService", "RulerTravelService", "LandlessJoinService",
		"CouncilVoteService", "LandPurchaseService" } do
		local service = require(script.Parent[name])
		if service.PublishMatch then service.PublishMatch() else service.RefreshPublicState() end
	end
	require(script.Parent.PoliticalPermissionsService).Refresh()
	require(script.Parent.VictoryService).Restarted()
	Setup.Publish()
	publish()
	return true
end
-- Every screen covers itself for this long before the map is rebuilt, so nobody watches it happen.
local COVER_SECONDS = 0.5
local covering = false
-- Covers every screen, then restarts if `due` still holds. A screen that was covered for nothing is told so.
local function coverThen(gather: boolean, due: () -> boolean, after: ((boolean) -> ())?)
	if covering then return end
	covering = true
	Match.Send(push, nil, "Cover", if gather then "Waiting" else "Match")
	task.delay(COVER_SECONDS, function()
		covering = false
		local ok = due() and restart(gather)
		if not ok then Match.Send(push, nil, "Uncover", "") end
		if after then after(ok) end
	end)
end
-- The replay gets to play once first, unless everyone still here has voted.
local function voted(): boolean
	if not Match.IsEnded() or Match.IsWaiting() or Match.IsResetting() or not Votes.ShouldRestart(ledger) then return false end
	local row, played = Votes.Snapshot(ledger), Recorder.PlayedAt()
	return row.votes >= row.connected or played == nil or workspace:GetServerTimeNow() >= played
end
local function evaluate()
	if voted() then coverThen(true, voted) end
end
-- VictoryService: the votes so far may be enough once the replay has played.
function Service.Ended()
	publish()
	local played = Recorder.PlayedAt()
	if played then task.delay(played - workspace:GetServerTimeNow() + 0.1, evaluate) end
end
local function waiting(): boolean
	return Match.IsWaiting() and not Match.IsResetting() and not Match.IsLobby()
end
-- The host pressed Start.
function Service.Begin()
	if not waiting() then return end
	coverThen(false, waiting, function(ok)
		if ok then print("[MatchSetup] match started; generation", Match.GetGeneration(), HttpService:JSONEncode(Settings.GetAll())) end
	end)
end
-- Restart without a winner or a vote.
-- An unfinished match is closed the way a victory closes it, so wars unwind before the reset.
local function closeAndRestart(gather: boolean): boolean
	if not Match.IsEnded() then
		local current = require(script.Parent.VictoryService).GetSnapshot()
		-- Players see this card only if the reset below fails and the match stays frozen.
		Match.End({ ended = true, type = "Restart", winnerRootId = "", winnerUserId = 0, winnerName = "failed",
			winnerTitle = "Restart", realmName = "No winner", controlled = 0, total = current.total, required = current.required,
			threshold = current.threshold, controlPercent = 0, members = {}, endedAt = workspace:GetServerTimeNow(), durationSeconds = 0 })
		require(script.Parent.MilitaryService).FreezeMatch()
		require(script.Parent.WarfareService).FreezeMatch()
		require(script.Parent.ArmyService).FreezeMatch()
	end
	return restart(gather)
end
-- Tester restart: straight into a new match with the same settings. Reached only through AdminBridge.
function Service.ForceRestart(): (boolean, string)
	if Match.IsLobby() then return false, "This is the lobby. Join a match first." end
	if Match.IsResetting() then return false, "An earlier restart failed. Start a new server." end
	if covering then return false, "A restart is already under way." end
	covering = true
	Match.Send(push, nil, "Cover", "Match")
	task.wait(COVER_SECONDS)
	covering = false
	if not closeAndRestart(false) then
		Match.Send(push, nil, "Uncover", "")
		return false, "Restart failed. Check the server output, then start a new server."
	end
	print("[MatchRestart] forced by tester; generation", Match.GetGeneration())
	return true, "Map restarted for everyone."
end
-- An empty server starts over, so whoever joins next gets a waiting room with the normal settings.
-- Someone joining in the same moment is included.
local function restartEmptied()
	if Match.IsResetting() then return end
	Settings.Reset()
	require(script.Parent.MatchDoorService).Reset()
	if Match.IsWaiting() then Setup.Publish();return end
	if closeAndRestart(true) then print("[MatchRestart] everyone left; generation", Match.GetGeneration()) end
end
function Service.Start(serverPush: RemoteEvent)
	if started then return end
	started = true;push = serverPush;membership()
	Recorder.Start(serverPush)
	Match.OnAdmission(function() membership();publish();evaluate() end)
	Players.PlayerRemoving:Connect(function(player)
		membership(player);publish();evaluate()
		-- Deferred so every other service finishes removing this player first.
		if next(ledger.connected) == nil then task.defer(restartEmptied) end
	end)
end
function Service.Request(player: Player)
	if not Match.IsEnded() or Match.IsWaiting() or Match.IsResetting() then Service.SendStatus(player);return end
	membership()
	Votes.Cast(ledger, player.UserId)
	publish();evaluate()
end
return Service
