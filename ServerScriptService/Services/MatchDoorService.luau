--!strict
-- A match server's door: who may come in, who has to go back to the lobby, and this match's row in the list.
-- Nobody has a place in the match until they are let in here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Match = require(script.Parent.MatchState)
local Role = require(script.Parent.ServerRole)
local Moves = require(script.Parent.ServerMoves)
local Directory = require(script.Parent.MatchDirectory)
local Policy = require(script.Parent.MatchListPolicy)
local Settings = require(script.Parent.MatchSettings)
local Setup = require(script.Parent.MatchSetupService)
local Service = {}
local started = false
local key = HttpService:GenerateGUID(false) -- What clients call this match. Says nothing about the server's ID.
local known: { [number]: boolean } = {} -- Has had a place in this match, so may come back.
local removed: { [number]: boolean } = {}
local cameFrom: { [number]: string } = {} -- The player-bought private server someone should go back to.
local hostTaken = false
local invitation: string? = nil -- Roblox carries this to the friends who are invited.
local lastInvite: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

local function row(): any
	local hostId = Setup.GetHostId()
	local host = if hostId then Players:GetPlayerByUserId(hostId) else nil
	local phase = if Match.IsWaiting() then "waiting" elseif Match.IsEnded() then "ended" else "playing"
	local startedAt = if phase == "playing" then require(script.Parent.VictoryService).GetSnapshot().startedAt else 0
	return { key = key, matchId = Role.MatchId(), host = if host then host.DisplayName else "Someone", hostId = hostId or 0, hostless = Setup.IsHostless(),
		players = #Match.GetConnectedPlayers(), capacity = Settings.Get("players"), length = Settings.Get("length"),
		join = Settings.Get("join"), late = Settings.Get("late"), phase = phase, startedAt = math.floor(startedAt), updatedAt = os.time() }
end

local function sendAway(player: Player, reason: string)
	-- The lobby shows this again, because the trip can take a while.
	-- Someone who was removed isn't shown this match again.
	Directory.WriteTicket(player.UserId, { note = reason, avoid = if removed[player.UserId] then key else nil })
	if player.Parent ~= Players then return end
	Moves.ToLobby(player, cameFrom[player.UserId], reason .. " Going back to the lobby…", reason, function() player:Kick(reason) end)
end

-- Roblox's answer, or nil when it gives none.
local function friends(player: Player, hostId: number): boolean?
	local ok, yes = pcall(function() return (player :: any):IsFriendsWithAsync(hostId) end)
	return if ok then yes == true else nil
end

local function arrive(player: Player)
	local userId = player.UserId
	local read, ticket = Directory.TakeTicket(userId)
	ticket = ticket or {}
	if typeof(ticket.private) == "string" then cameFrom[userId] = ticket.private end
	-- The host or the setting can change during a lookup, so ask until the answer fits.
	local asked: number?, friend: boolean? = nil, false
	while Settings.Get("join") == "friends" and not known[userId] and ticket.invited ~= true and ticket.staff ~= true and asked ~= Setup.GetHostId() do
		asked = Setup.GetHostId()
		if asked then friend = friends(player, asked) end
	end
	if player.Parent ~= Players then return end
	-- Nothing below yields, so two people can't take the last place.
	local first = Setup.IsEmpty()
	local reason: string? = nil
	if ticket.staff == true then removed[userId] = nil -- Written by StaffServerService, which checked them. No rule here applies.
	elseif removed[userId] then reason = "The host removed you from that match."
	elseif not first then
		reason = Policy.Refuse(row(), { friend = friend == true, invited = ticket.invited == true, returning = known[userId] == true })
		if reason and friend == nil and Policy.Refuse(row(), { friend = true }) == nil then reason = "Roblox couldn't check the host's friends. Try again." end
	end
	if reason then sendAway(player, reason);return end
	if Match.IsWaiting() and not hostTaken then
		if ticket.host == true then
			hostTaken = true
			Setup.SetHost(userId)
			for setting, value in if typeof(ticket.settings) == "table" then ticket.settings else {} do Settings.Set(setting, value) end
		elseif first and ticket.play == true then
			Setup.SetHostless()
		elseif first and not read and not RunService:IsStudio() then
			-- They may have asked for invite only, so start with the closed door.
			Settings.Set("join", "invite")
			Setup.SetNotice("Your settings didn't come through. Check them before you start.")
		end
	end
	known[userId] = true
	Match.SetAdmitted(player, true)
	if not Match.IsWaiting() then Directory.WriteSeat(userId, key) end
end

-- Asked for by the host, who has already been checked.
function Service.Remove(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if not player or not Match.IsAdmitted(player) then return end
	removed[userId] = true
	Match.SetAdmitted(player, false)
	sendAway(player, "The host removed you from that match.")
end

function Service.Leave(player: Player)
	if Moves.IsMoving(player) then return end
	Moves.ToLobby(player, cameFrom[player.UserId], "Going to the lobby…", "Couldn't reach the lobby. Try again.")
end

-- Gives this player what Roblox's invite window needs. MatchSetupService has checked that they may invite.
function Service.Invite(player: Player)
	if os.clock() - (lastInvite[player] or -math.huge) < 2 then return end
	lastInvite[player] = os.clock()
	local invite = invitation or HttpService:GenerateGUID(false)
	invitation = invite
	local written = Directory.WriteInvite(invite, key)
	if player.Parent == Players and Match.IsAdmitted(player) then
		Moves.GetRemote():FireClient(player, "Invite", { invite = if written then invite else nil })
	end
end

-- Everyone left, so whoever comes next starts fresh.
function Service.Reset()
	Setup.Reset()
	table.clear(known)
	table.clear(removed)
	hostTaken = false
end

-- Keeps the row in the list true. Quick to show a change, and otherwise only often enough to stay listed.
local function advertise()
	local shown, shownAt, seated = "", 0, 0
	while started do
		local current = row()
		if current.phase == "playing" and seated ~= Match.GetGeneration() then
			seated = Match.GetGeneration()
			for _, player in Match.GetConnectedPlayers() do task.spawn(Directory.WriteSeat, player.UserId, key) end
		end
		if current.players == 0 then
			if shown ~= "" then Directory.Remove(key) end
			shown = ""
		else
			local at = current.updatedAt
			current.updatedAt = 0
			local content = HttpService:JSONEncode(current)
			current.updatedAt = at
			if content ~= shown or at - shownAt >= Policy.HeartbeatSeconds then
				if Directory.Publish(current) then shown, shownAt = content, at else warn("[MatchDoor] the match list can't be reached") end
			end
		end
		task.wait(3)
	end
end

function Service.Start()
	if started then return end
	started = true
	Players.PlayerAdded:Connect(arrive)
	for _, player in Players:GetPlayers() do task.spawn(arrive, player) end
	task.spawn(advertise)
	game:BindToClose(function() started = false;Directory.Remove(key) end)
end

return Service
