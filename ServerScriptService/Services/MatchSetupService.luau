--!strict
-- The waiting room before a match: who hosts, the settings and the start. MatchState owns the phase itself,
-- and MatchDoorService decides who comes in.
-- A match opened by Play has no host. It starts when everyone is ready, or a while after there are two.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Match = require(script.Parent.MatchState)
local Settings = require(script.Parent.MatchSettings)
local Service = {}
local COUNTDOWN_SECONDS = 45
local started = false
local push: RemoteEvent
local order: { number } = {} -- Longest in this match first.
local hostId: number? = nil
local hostless = false
local ready: { [number]: boolean } = {}
local startsAt: number? = nil
local notice: string? = nil

local function payload(): string
	local people = {}
	for _, userId in order do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(people, { userId = userId, name = player.DisplayName, here = player.Presence == Enum.PlayerPresence.Connected, ready = ready[userId] == true })
		end
	end
	return HttpService:JSONEncode({ waiting = Match.IsWaiting(), hostId = hostId or 0, hostless = hostless, startsAt = startsAt,
		settings = Settings.GetAll(), people = people, notice = notice })
end

-- To one player, or to everyone.
function Service.Publish(player: Player?)
	Match.Send(push, player, "Setup", payload())
end

function Service.GetHostId(): number? return hostId end
function Service.SetHost(userId: number) hostId = userId end
function Service.IsHostless(): boolean return hostless end
function Service.SetHostless() hostless = true end
function Service.SetNotice(text: string) notice = text end
function Service.IsEmpty(): boolean return #order == 0 end
-- Everyone left, so whoever comes next decides again what kind of match this is.
function Service.Reset()
	hostless, startsAt, notice = false, nil, nil
	table.clear(ready)
	hostId = order[1]
end

local function joined(player: Player)
	if table.find(order, player.UserId) then return end
	table.insert(order, player.UserId)
	if not hostless then hostId = hostId or player.UserId end
	player:GetPropertyChangedSignal("Presence"):Connect(function() Service.Publish() end)
	Service.Publish()
end

local function left(player: Player)
	local index = table.find(order, player.UserId)
	if index then table.remove(order, index) end
	ready[player.UserId] = nil
	-- Ready meant ready to play with the others, so the last one here chooses again.
	if #order < 2 then table.clear(ready) end
	if hostId == player.UserId then hostId = order[1] end
	Service.Publish()
end

local function begin()
	notice, startsAt = nil, nil
	table.clear(ready)
	require(script.Parent.MatchReplayService).Begin()
end

-- Starts a match without a host once it's time.
local function watch()
	if not hostless or not Match.IsWaiting() or Match.IsResetting() then return end
	local now = workspace:GetServerTimeNow()
	local due = if #order >= 2 then startsAt or now + COUNTDOWN_SECONDS else nil
	if due ~= startsAt then
		startsAt = due
		Service.Publish()
	end
	local everyone = #order > 0
	for _, userId in order do if not ready[userId] then everyone = false end end
	if everyone or (startsAt and now >= startsAt) then begin() end
end

function Service.Handle(player: Player, action: any, key: any, value: any)
	if Match.IsLobby() or not Match.IsAdmitted(player) then return end
	if action == "Leave" then require(script.Parent.MatchDoorService).Leave(player);return end
	if not Match.IsWaiting() then return end
	if action == "Invite" then
		-- Where a host picks who comes in, only the host invites.
		if Settings.Get("join") == "anyone" or player.UserId == hostId then require(script.Parent.MatchDoorService).Invite(player) end
	elseif action == "SetReady" then
		if not hostless or typeof(key) ~= "boolean" or (ready[player.UserId] == true) == key then return end
		ready[player.UserId] = if key then true else nil
		Service.Publish()
	end
	if player.UserId ~= hostId then return end
	if action == "ChooseSetting" then
		-- The limit can't go below the people already here.
		if key == "players" and typeof(value) == "number" and value < #order then return end
		if Settings.Get(key) ~= value and Settings.Set(key, value, #order) then Service.Publish() end
	elseif action == "RemovePlayer" then
		if typeof(key) == "number" and key ~= hostId then require(script.Parent.MatchDoorService).Remove(key) end
	elseif action == "StartMatch" then
		begin()
	end
end

function Service.Start(serverPush: RemoteEvent)
	if started then return end
	started = true
	push = serverPush
	Match.OnAdmission(function(player, inside) if inside then joined(player) else left(player) end end)
	Players.PlayerRemoving:Connect(left)
	task.spawn(function()
		while true do
			task.wait(0.5)
			watch()
		end
	end)
end

return Service
