--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local MatchState = require(script.Parent.MatchState)
local Domination = require(ReplicatedStorage.Shared.Util.Domination)
local Clock = require(ReplicatedStorage.Shared.Util.MatchClock)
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

function Service.GetSnapshot(): any
	local waiting = MatchState.IsWaiting()
	if MatchState.IsEnded() and not waiting then return MatchState.GetFinal() end
	local result = evaluate()
	return { ended = false, waiting = waiting, startedAt = startedAt, length = if waiting then 0 else Settings.Get("length"), type = "Domination", total = result.total, required = result.required, threshold = result.threshold, counts = result.counts }
end

local function send(player: Player?)
	local snapshot = table.clone(Service.GetSnapshot())
	snapshot.generation = MatchState.GetGeneration()
	local payload = HttpService:JSONEncode(snapshot)
	if player then MatchState.Send(push, player, "State", payload) else MatchState.Send(push, nil, "State", payload) end
end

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
		while true do
			task.wait(0.5)
			if not MatchState.IsEnded() and share() ~= checkedShare then Service.Evaluate() end
		end
	end)
	Hierarchy.StateChanged:Connect(Service.Evaluate)
	Territory.OwnershipChanged:Connect(Service.Evaluate)
	Players.PlayerAdded:Connect(function(player) task.defer(function() if player.Parent then send(player) end end) end)
	Service.Evaluate()
end

return Service
