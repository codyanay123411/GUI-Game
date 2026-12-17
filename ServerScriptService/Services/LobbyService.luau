--!strict
-- The lobby: Play, the list of open matches, hosting one, joining one and going back to one. No match runs here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Moves = require(script.Parent.ServerMoves)
local Directory = require(script.Parent.MatchDirectory)
local Policy = require(script.Parent.MatchListPolicy)
local Config = require(ReplicatedStorage.Shared.Config.MatchSettingsConfig)
local Service = {}
local REFRESH_SECONDS = 6
local started = false
local push: RemoteEvent
local rows: { any }? = {}
local visitors: { [Player]: any } = {}

local function fail(player: Player, text: string)
	push:FireClient(player, "Move", { state = "failed", text = text })
end

-- Friends-only matches show only to the host's friends. Yields the first time it meets a host.
local function friend(player: Player, hostId: number): boolean
	local visitor = visitors[player]
	if not visitor then return false end
	if visitor.friends[hostId] == nil then
		local ok, yes = pcall(function() return (player :: any):IsFriendsWithAsync(hostId) end)
		if not ok then return false end -- Asked again on the next refresh.
		visitor.friends[hostId] = yes == true
	end
	return visitor.friends[hostId]
end

local function refresh(player: Player)
	local visitor = visitors[player]
	if not visitor or visitor.busy then return end
	visitor.busy = true
	local now = workspace:GetServerTimeNow()
	local list, back = {}, nil
	if visitor.seat then
		local _, row = Directory.Read(visitor.seat)
		if row and row.phase == "playing" then
			back = Policy.Public(row, now)
			back.full = Policy.Refuse(row, { returning = true }) ~= nil
		elseif row then
			visitor.seat = nil -- That match is over. A row that's only missing may come back.
		end
	end
	for _, row in rows or {} do
		if row.key == visitor.seat or row.key == visitor.avoid then continue end
		local known = row.join ~= "friends" or friend(player, row.hostId)
		if Policy.Refuse(row, { friend = known }) == nil then table.insert(list, Policy.Public(row, now)) end
	end
	visitor.busy = false
	if player.Parent == Players then
		push:FireClient(player, "Lobby", { matches = list, back = back, note = visitor.note, reachable = rows ~= nil })
	end
end

local function carried(extra: any?): any
	local ticket = extra or {}
	-- A player-bought private server has its own lobby to come back to.
	if game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0 then ticket.private = game.PrivateServerId end
	return ticket
end

local function host(player: Player, visitor: any, join: any)
	if Config.Text("join", join) == nil then return end
	local failed = "Your match didn't open. Try again."
	if not Directory.WriteTicket(player.UserId, carried({ host = true, settings = { join = join } })) then
		fail(player, failed)
		return
	end
	if player.Parent ~= Players then return end
	-- The same ID on every try, so a slow first try and a second one end in the same match.
	visitor.hostId = visitor.hostId or HttpService:GenerateGUID(false)
	Moves.ToMatch({ player }, visitor.hostId, "Opening your match…", failed)
end

-- Someone else's match if one fits, and otherwise a new one without a host.
local function play(player: Player, visitor: any)
	local failed = "Couldn't find a match. Try again."
	local found = Directory.List()
	local skip = {}
	if visitor.seat then skip[visitor.seat] = true end
	if visitor.avoid then skip[visitor.avoid] = true end
	local row = if found then Policy.Pick(found, workspace:GetServerTimeNow(), skip) else nil
	-- Also for a match that exists: everyone may leave it while this player is on the way.
	if not found or not Directory.WriteTicket(player.UserId, carried({ play = true })) then fail(player, failed);return end
	local matchId = if row then row.matchId else Directory.ClaimOpen(HttpService:GenerateGUID(false))
	if player.Parent ~= Players then return end
	Moves.ToMatch({ player }, matchId, if row then "Joining a match…" else "Opening a match…", failed)
end

local function join(player: Player, visitor: any, key: any, invited: boolean?)
	if typeof(key) ~= "string" or key == "" or #key > 64 then return end
	local ok, row = Directory.Read(key)
	local reason: string? = nil
	if not ok then reason = "Couldn't reach that match. Try again."
	elseif not row then reason = "That match is gone."
	else
		reason = Policy.Refuse(row, { friend = row.join == "friends" and friend(player, row.hostId), invited = invited, returning = key == visitor.seat and row.phase == "playing" })
	end
	if reason then
		fail(player, reason)
		refresh(player)
		return
	end
	local failed = "You couldn't join that match. Try again."
	local ticket = carried({ invited = invited })
	-- Without it the match wouldn't know about the invitation.
	if next(ticket) and not Directory.WriteTicket(player.UserId, ticket) and invited then fail(player, failed);return end
	if player.Parent ~= Players then return end
	Moves.ToMatch({ player }, row.matchId, if row.hostless then "Joining a match…" else "Joining " .. Policy.Title(row) .. "…", failed)
end

-- Someone who opened the game from a friend's invitation goes straight to that match.
function Service.FollowInvite(player: Player, invite: string)
	local visitor = visitors[player]
	if not visitor or visitor.asking or #invite > 64 then return end
	visitor.asking = true
	local ok, key = Directory.ReadInvite(invite)
	if key then join(player, visitor, key, true)
	elseif player.Parent == Players then fail(player, if ok then "That invitation has ended." else "Couldn't reach that match. Try again.") end
	visitor.asking = false
end

local function arrive(player: Player)
	if visitors[player] then return end
	local visitor: any = { friends = {}, busy = false, lastAsk = -math.huge }
	visitors[player] = visitor
	local _, ticket = Directory.TakeTicket(player.UserId)
	if ticket and typeof(ticket.note) == "string" then visitor.note = ticket.note end
	if ticket and typeof(ticket.avoid) == "string" then visitor.avoid = ticket.avoid end
	visitor.seat = Directory.ReadSeat(player.UserId)
	refresh(player)
	-- Only on the way in from outside the game, so nobody is sent back to a match they just left.
	if ticket or player:GetJoinData().SourcePlaceId then return end
	while player.Parent == Players and player.Presence ~= Enum.PlayerPresence.Connected do player:GetPropertyChangedSignal("Presence"):Wait() end
	local invite = player:GetJoinData().LaunchData
	if typeof(invite) == "string" and invite ~= "" then Service.FollowInvite(player, invite) end
end

function Service.Start()
	if started then return end
	started = true
	push = Moves.GetRemote()
	local intent = Instance.new("RemoteEvent")
	intent.Name = "LobbyClientEvent"
	intent.OnServerEvent:Connect(function(player, action, value)
		local visitor = visitors[player]
		if not visitor or (action ~= "Play" and action ~= "Host" and action ~= "Join") then return end
		if visitor.asking or Moves.IsMoving(player) or os.clock() - visitor.lastAsk < 1 then return end
		visitor.asking, visitor.lastAsk, visitor.note = true, os.clock(), nil
		if action == "Play" then play(player, visitor)
		elseif action == "Host" then host(player, visitor, value)
		else join(player, visitor, value) end
		visitor.asking = false
	end)
	intent.Parent = ReplicatedStorage:WaitForChild("Remotes")
	Players.PlayerAdded:Connect(arrive)
	Players.PlayerRemoving:Connect(function(player) visitors[player] = nil end)
	task.spawn(function()
		while true do
			if next(visitors) ~= nil or rows == nil then
				rows = Directory.List()
				for player in visitors do task.spawn(refresh, player) end
			end
			task.wait(REFRESH_SECONDS)
		end
	end)
	for _, player in Players:GetPlayers() do task.spawn(arrive, player) end
end

return Service
