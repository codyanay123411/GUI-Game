--!strict
-- The waiting room before a match: who hosts, the settings and the start. MatchState owns the phase itself.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Match = require(script.Parent.MatchState)
local Settings = require(script.Parent.MatchSettings)
local Service = {}
local started = false
local push: RemoteEvent
local order: { number } = {} -- Longest in this server first.
local hostId: number? = nil

local function payload(): string
	local people = {}
	for _, userId in order do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(people, { userId = userId, name = player.DisplayName, here = player.Presence == Enum.PlayerPresence.Connected })
		end
	end
	return HttpService:JSONEncode({ waiting = Match.IsWaiting(), hostId = hostId or 0, settings = Settings.GetAll(), people = people })
end

-- To one player, or to everyone.
function Service.Publish(player: Player?)
	Match.Send(push, player, "Setup", payload())
end

local function joined(player: Player)
	if table.find(order, player.UserId) then return end
	table.insert(order, player.UserId)
	hostId = hostId or player.UserId
	player:GetPropertyChangedSignal("Presence"):Connect(function() Service.Publish() end)
	Service.Publish()
end

local function left(player: Player)
	local index = table.find(order, player.UserId)
	if index then table.remove(order, index) end
	if hostId == player.UserId then hostId = order[1] end
	Service.Publish()
end

function Service.Handle(player: Player, action: any, key: any, value: any)
	if not Match.IsWaiting() or player.UserId ~= hostId then return end
	if action == "ChooseSetting" then
		if Settings.Get(key) ~= value and Settings.Set(key, value) then Service.Publish() end
	elseif action == "StartMatch" then
		require(script.Parent.MatchReplayService).Begin()
	end
end

function Service.Start(serverPush: RemoteEvent)
	if started then return end
	started = true
	push = serverPush
	Players.PlayerAdded:Connect(joined)
	Players.PlayerRemoving:Connect(left)
	for _, player in Players:GetPlayers() do joined(player) end
end

return Service
