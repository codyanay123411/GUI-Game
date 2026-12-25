--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local MatchState = require(script.Parent.MatchState)
local Sight = require(script.Parent.SightService)
local Domination = require(ReplicatedStorage.Shared.Util.Domination)
local Clock = require(ReplicatedStorage.Shared.Util.MatchClock)
local Regions = require(ReplicatedStorage.Shared.Util.MapRegions)
local Replay = require(script.Parent.MatchReplayService)
local Recorder = require(script.Parent.MatchRecorder)
local Room = require(script.Parent.WarRoomService)
local Settings = require(script.Parent.MatchSettings)
local Setup = require(script.Parent.MatchSetupService)
local Service = {}
local started = false
local transactionDepth = 0
local captureDirty = false
function Service.BeginCaptureBatch() transactionDepth += 1 end
function Service.EndCaptureBatch() assert(transactionDepth > 0);transactionDepth -= 1;if transactionDepth == 0 and captureDirty then captureDirty = false;Service.Evaluate() end end
local startedAt = 0
local push: RemoteEvent
-- The part of the land that wins, when it was last checked. It drops late in a match with a time limit.
local checkedShare = 0

local function share(): number
	local base = Territory.GetMapDefinition().victory.territoryControlPercent
	if MatchState.IsWaiting() then return base end
	return Clock.Share(base, Settings.Get("length"), workspace:GetServerTimeNow() - startedAt)
end

local function evaluate(): any
	return Domination.Evaluate(Territory.GetMapDefinition(), Hierarchy.GetSnapshot().rulers, Territory.GetSnapshot().territories, share())
end

-- In the last minutes before winning takes less land, everyone hears who already has enough and where their land is.
-- Each screen says it at two minutes, so it is sent a moment before.
local WARN_SECONDS = 123
local function leading(result: any): any
	local length = if MatchState.IsWaiting() then 0 else Settings.Get("length")
	local map = Territory.GetMapDefinition()
	local elapsed = workspace:GetServerTimeNow() - startedAt
	local at, nextShare = Clock.Next(map.victory.territoryControlPercent, length, elapsed)
	if not at or not nextShare or at - elapsed > WARN_SECONDS then return nil end
	local best, held, second = nil, 0, 0
	for id, count in result.counts do
		if count > held then best, held, second = id, count, held else second = math.max(second, count) end
	end
	if not best or held < Clock.Required(result.total, nextShare) or held <= second then return nil end
	local roots, name = {}, nil
	for _, ruler in Hierarchy.GetSnapshot().rulers do
		roots[ruler.rulerId] = ruler.rootRulerId
		if ruler.rulerId == best then
			if ruler.isAI then return nil end
			name = ruler.displayName
		end
	end
	local groups = Regions.Islands(map)
	if #groups < 2 then groups = map.regions or {} end
	local places = {}
	for _, group in groups do
		for _, id in group.provinces do
			local owner = Territory.GetOwnerRulerId(id)
			if owner and roots[owner] == best then table.insert(places, group.displayName); break end
		end
	end
	return { rootId = best, name = name, places = places }
end

function Service.GetSnapshot(): any
	local waiting = MatchState.IsWaiting()
	if MatchState.IsEnded() and not waiting then return MatchState.GetFinal() end
	local result = evaluate()
	return { ended = false, waiting = waiting, startedAt = startedAt, length = if waiting then 0 else Settings.Get("length"), type = "Domination", total = result.total, required = result.required, threshold = result.threshold, counts = result.counts, leader = leading(result) }
end

local function build(): any
	local snapshot = table.clone(Service.GetSnapshot())
	snapshot.generation = MatchState.GetGeneration()
	return snapshot
end
local function send(player: Player?) Sight.Publish("victory", push, build, player) end

function Service.Restarted()
	startedAt = workspace:GetServerTimeNow()
	Recorder.Restarted()
	Service.Evaluate()
end

function Service.Evaluate(): any
	if transactionDepth > 0 then captureDirty = true;return MatchState.GetFinal() end
	if not started then return nil end
	if MatchState.IsWaiting() then send(nil);return nil end
	if MatchState.IsEnded() then return MatchState.GetFinal() end
	local rulers = Hierarchy.GetSnapshot().rulers
	checkedShare = share()
	local result = evaluate()
	if result.winner then
		local root, members = nil, {}
		for _, ruler in rulers do
			if ruler.rulerId == result.winner.rootId then root = ruler end
			if ruler.rootRulerId == result.winner.rootId then
				table.insert(members, { rulerId = ruler.rulerId, userId = ruler.userId, displayName = ruler.displayName, titleName = ruler.titleName })
			end
		end
		assert(root)
		local final = { ended = true, type = "Domination", winnerRootId = root.rulerId, winnerUserId = root.userId,
			winnerName = root.displayName, winnerTitle = root.titleName, realmName = root.displayName .. "'s realm",
			controlled = result.winner.controlled, total = result.total, required = result.required, threshold = result.threshold,
			controlPercent = result.winner.controlled / result.total, members = members, endedAt = workspace:GetServerTimeNow(),
			durationSeconds = workspace:GetServerTimeNow() - startedAt }
		if MatchState.End(final) then
			require(script.Parent.MilitaryService).FreezeMatch()
			require(script.Parent.WarfareService).FreezeMatch()
			require(script.Parent.ArmyService).FreezeMatch()
			local map = Territory.GetMapDefinition()
			Recorder.Finish(final, Clock.Required(result.total, map.victory.territoryControlPercent))
			Replay.Ended()
			Room.Ended()
			print("[Victory] Domination", final.winnerRootId, final.controlled, final.total)
		end
	end
	send(nil)
	return MatchState.GetFinal()
end

-- Tester only, through AdminBridge: moves the clock, so the last minutes can be tried right away.
function Service.SetElapsed(seconds: number): (boolean, string)
	if MatchState.IsEnded() then return false, if MatchState.IsWaiting() then "Start the match first." else "Match ended." end
	if Settings.Get("length") == 0 then return false, "This match has no time limit." end
	startedAt = workspace:GetServerTimeNow() - seconds
	Service.Evaluate()
	return true, string.format("The match is now %s minutes in.", tostring(math.round(seconds / 6) / 10))
end

function Service.Start()
	if started then return end
	startedAt = workspace:GetServerTimeNow()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	push = remotes:WaitForChild("VictoryServerEvent") :: RemoteEvent
	local intent = remotes:WaitForChild("VictoryClientEvent") :: RemoteEvent
	evaluate()
	started = true
	Setup.Start(push)
	Replay.Start(push)
	MatchState.ConnectIntent(intent, function(player, action, key, value)
		if action == "Ready" then send(player); Setup.Publish(player); Replay.SendStatus(player); Recorder.Send(player)
		elseif action == "PlayAgain" then Replay.Request(player)
		else Setup.Handle(player, action, key, value) end
	end)
	task.spawn(function()
		local warned = false
		while true do
			task.wait(0.5)
			if MatchState.IsEnded() then warned = false; continue end
			if share() ~= checkedShare then Service.Evaluate() end
			local warning = leading(evaluate()) ~= nil
			if warning ~= warned then warned = warning; send(nil) end
		end
	end)
	Hierarchy.StateChanged:Connect(Service.Evaluate)
	Territory.OwnershipChanged:Connect(Service.Evaluate)
	Players.PlayerAdded:Connect(function(player) task.defer(function() if player.Parent then send(player) end end) end)
	Service.Evaluate()
end

return Service
