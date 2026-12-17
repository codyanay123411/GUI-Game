--!strict
-- The waiting room before a match: who hosts, the settings and the start. MatchState owns the phase itself,
-- and MatchDoorService decides who comes in.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Match = require(script.Parent.MatchState)
local Settings = require(script.Parent.MatchSettings)
local Service = {}
local started = false
local push: RemoteEvent
local order: { number } = {} -- Longest in this match first.
local hostId: number? = nil
local notice: string? = nil

local function payload(): string
	local people = {}
	for _, userId in order do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(people, { userId = userId, name = player.DisplayName, here = player.Presence == Enum.PlayerPresence.Connected })
		end
	end
	return HttpService:JSONEncode({ waiting = Match.IsWaiting(), hostId = hostId or 0, settings = Settings.GetAll(), people = people, notice = notice })
end

-- To one player, or to everyone.
function Service.Publish(player: Player?)
	Match.Send(push, player, "Setup", payload())
end

function Service.GetHostId(): number? return hostId end
function Service.SetHost(userId: number) hostId = userId end
function Service.SetNotice(text: string) notice = text end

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
	if Match.IsLobby() or not Match.IsAdmitted(player) then return end
	if action == "Leave" then require(script.Parent.MatchDoorService).Leave(player);return end
	if not Match.IsWaiting() or player.UserId ~= hostId then return end
	if action == "ChooseSetting" then
		-- The limit can't go below the people already here.
		if key == "players" and typeof(value) == "number" and value < #order then return end
		if Settings.Get(key) ~= value and Settings.Set(key, value) then Service.Publish() end
	elseif action == "RemovePlayer" then
		if typeof(key) == "number" and key ~= hostId then require(script.Parent.MatchDoorService).Remove(key) end
	elseif action == "StartMatch" then
		notice = nil
		require(script.Parent.MatchReplayService).Begin()
	end
end

function Service.Start(serverPush: RemoteEvent)
	if started then return end
	started = true
	push = serverPush
	Match.OnAdmission(function(player, inside) if inside then joined(player) else left(player) end end)
	Players.PlayerRemoving:Connect(left)
end

return Service
