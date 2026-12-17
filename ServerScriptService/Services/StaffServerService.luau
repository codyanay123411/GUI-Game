--!strict
-- Staff server list and joining, plus the GameTester-only fresh server. No match mutations; server IDs of matches never reach clients/logs.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Auth = require(script.Parent.AdminConfig)
local Policy = require(script.Parent.StaffServerPolicy)
local Match = require(script.Parent.MatchState)
local Moves = require(script.Parent.ServerMoves)
local Directory = require(script.Parent.MatchDirectory)
local Service = {}
local started = false
local registry = MemoryStoreService:GetSortedMap("StrategyActiveServers_v1_" .. tostring(game.GameId))
local ROOM_TOPIC = "StrategyMakeRoom_v1"
local ROOM_SECONDS = 12
local lastRequest: { [Player]: number } = {}
local lastList: { [Player]: number } = {}
local arrivals: { Player } = {}
local room: string? = nil -- The last request to make room that this server answered.
-- Kept until the requester leaves: retrying after a failed transfer must not split a group across two servers.
local newServerIds: { [Player]: string } = {}
local function admit(player: Player, last: { [Player]: number }): (boolean, string)
	if player.Parent ~= Players or not Auth.IsStaff(player.UserId) then return false, "Staff authorization required." end
	if RunService:IsStudio() then return false, "Server discovery and joins require the published Roblox client; Studio has no routable JobId." end
	if os.clock()-(last[player] or -math.huge)<3 then return false, "Please wait before requesting servers again." end
	last[player] = os.clock()
	return true, ""
end
function Service.List(player: Player): (boolean, any)
	local ok, message = admit(player, lastList);if not ok then return false, message end
	local success, entries = pcall(function() return registry:GetRangeAsync(Enum.SortDirection.Descending, 100) end)
	if not success then return false, "Active-server registry is unavailable. Try again later." end
	if player.Parent ~= Players or not Auth.IsStaff(player.UserId) then return false, "Staff authorization changed." end
	local rows = {}
	for _, entry in entries do
		if Policy.Fresh(entry.value, os.time()) then table.insert(rows, Policy.Public(entry.value)) end
	end
	return true, rows
end
-- Asks a full server to free a place, and waits until it says there is one.
local function makeRoom(id: string): boolean
	local token = HttpService:GenerateGUID(false)
	if not pcall(function() MessagingService:PublishAsync(ROOM_TOPIC, { id = id, token = token }) end) then return false end
	local deadline = os.clock() + ROOM_SECONDS
	repeat
		task.wait(1)
		local ok, row = pcall(function() return registry:GetAsync(id) end)
		if ok and typeof(row) == "table" and row.room == token then return true end
	until os.clock() >= deadline
	return false
end
-- Staff get in anywhere. Their ticket opens a match's door, whatever its rules, and a server with no place left frees one.
function Service.Join(player: Player, id: string): (boolean, string)
	local ok, message = admit(player, lastRequest);if not ok then return false, message end
	if Moves.IsMoving(player) then return false, "A server join is already pending." end
	if typeof(id) ~= "string" or #id > 100 or id == "" then return false, "Use an instance ID from strategyservers." end
	if id == game.JobId then return false, "You are already in that server." end
	local success, row = pcall(function() return registry:GetAsync(id) end)
	if not success then return false, "Couldn't look that server up. Try again." end
	if not Policy.Fresh(row, os.time()) then return false, "That server has closed." end
	if typeof(row.placeId) ~= "number" or row.placeId <= 0 or row.placeId % 1 ~= 0 or row.placeId == math.huge then return false, "That server has no usable address." end
	local route, reason = Policy.Route(row);if not route then return false, reason end
	if Policy.NearlyFull(row) and not makeRoom(id) then return false, "That server is full and couldn't make room. Try again." end
	if route == "Reserved" and not Directory.WriteTicket(player.UserId, { staff = true }) then return false, "Couldn't reach that match. Try again." end
	-- Recheck authorization after every yielding lookup.
	if player.Parent ~= Players or not Auth.IsStaff(player.UserId) then return false, "Staff authorization changed." end
	if Moves.IsMoving(player) then return false, "A server join is already pending." end
	local options = Instance.new("TeleportOptions")
	if route == "Reserved" then options.ReservedServerId = row.privateId
	elseif route == "Private" then options.VipServerId = row.privateId
	else options.ServerInstanceId = id end
	if not Moves.Send({ player }, row.placeId, options, "Joining that server…", "Couldn't join that server. It may have just closed.") then
		return false, "Roblox couldn't start the move. Try again."
	end
	return true, "Joining…"
end
-- Opens a brand-new match for the requester and any guests they named. Open to friends, so strangers don't wander in.
-- Reached only through AdminBridge; the server makes the ID and it is never sent to clients.
function Service.CreateAndJoin(player: Player, guests: { Player }?): (boolean, string)
	if player.Parent ~= Players or not Auth.IsGameTester(player.UserId) then return false, "Not a GameTester." end
	if Moves.IsMoving(player) then return false, "You are already joining a server." end
	local travelers = { player }
	for _, guest in guests or {} do
		if table.find(travelers, guest) then continue end
		if guest.Parent ~= Players then return false, "Someone you named just left. Nobody was moved." end
		if Moves.IsMoving(guest) then return false, guest.Name .. " is already joining a server. Nobody was moved." end
		table.insert(travelers, guest)
	end
	if os.clock() - (lastRequest[player] or -math.huge) < 3 then return false, "Wait a few seconds, then try again." end
	lastRequest[player] = os.clock()
	-- Written before anyone moves, so the match knows its host and guests whoever lands first.
	for _, traveler in travelers do
		local ticket = if traveler == player then { host = true, invited = true, settings = { join = "friends" } } else { invited = true }
		if not Directory.WriteTicket(traveler.UserId, ticket) then return false, "Couldn't open a new server. Try again." end
	end
	for index = #travelers, 1, -1 do
		if travelers[index].Parent == Players then continue end
		if index == 1 then return false, "You left." end
		table.remove(travelers, index)
	end
	newServerIds[player] = newServerIds[player] or HttpService:GenerateGUID(false)
	if not Moves.ToMatch(travelers, newServerIds[player], player.DisplayName .. " is opening a new match…", "The new server didn't open. You are still here.") then
		return false, "Roblox couldn't open a new server. Try again."
	end
	return true, if #travelers == 1 then "Opening a new server and taking you there." else string.format("Opening a new server and taking %d players there.", #travelers)
end
local function heartbeat()
	if RunService:IsStudio() or game.JobId == "" then return end
	local kind = Policy.Kind(game.PrivateServerId, game.PrivateServerOwnerId)
	local row = { id = game.JobId, placeId = game.PlaceId, kind = kind, privateId = game.PrivateServerId, players = #Players:GetPlayers(), capacity = Players.MaxPlayers,
		updatedAt = os.time(), ended = Match.IsEnded() and not Match.IsWaiting(), joinable = true, room = room,
		note = if Match.IsLobby() then (if kind == "Private" then "Private lobby" else "Lobby")
			elseif Match.IsWaiting() then "Match · waiting" elseif Match.IsEnded() then "Match · ended" else "Match · playing" }
	local ok = pcall(function() registry:SetAsync(game.JobId, row, Policy.ExpirySeconds, row.updatedAt) end)
	if not ok then warn("[StaffServers] heartbeat unavailable; entry will expire") end
end
-- Staff elsewhere need a place here. Only game servers can send this, after checking who asked.
-- Only Roblox's own limit counts: a match lets staff in above its player limit, so nobody loses their realm.
local function giveRoom(token: string)
	if #Players:GetPlayers() >= Players.MaxPlayers then
		local leaving = Policy.GivesWay(arrivals, function(other) return Auth.IsStaff(other.UserId) end)
		if not leaving then return end
		leaving:Kick("This server was full and staff had to come in. Please join again.")
		local deadline = os.clock() + 5
		while #Players:GetPlayers() >= Players.MaxPlayers and os.clock() < deadline do task.wait(0.2) end
	end
	if #Players:GetPlayers() < Players.MaxPlayers then
		room = token
		heartbeat()
	end
end
local function listen()
	while started do
		if pcall(function()
			MessagingService:SubscribeAsync(ROOM_TOPIC, function(message)
				local ask = message.Data
				if typeof(ask) == "table" and ask.id == game.JobId and typeof(ask.token) == "string" and #ask.token <= 64 then giveRoom(ask.token) end
			end)
		end) then return end
		task.wait(30)
	end
end
function Service.Start()
	if started then return end;started = true
	for _, player in Players:GetPlayers() do table.insert(arrivals, player) end
	Players.PlayerAdded:Connect(function(player) if not table.find(arrivals, player) then table.insert(arrivals, player) end end)
	if not RunService:IsStudio() and game.JobId ~= "" then task.spawn(listen) end
	-- Safe browser metadata; join authority stays server-only.
	game:GetService("ReplicatedStorage"):SetAttribute("_CurrentServerJobId", game.JobId)
	game:GetService("ReplicatedStorage"):SetAttribute("_CurrentServerStudio", RunService:IsStudio())
	game:GetService("ReplicatedStorage"):SetAttribute("_CurrentServerKind", Policy.Kind(game.PrivateServerId, game.PrivateServerOwnerId))
	game:GetService("ReplicatedStorage"):SetAttribute("_CurrentServerStartedAt", os.time() - math.floor(workspace.DistributedGameTime))
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil;lastList[player] = nil;newServerIds[player] = nil
		local index = table.find(arrivals, player);if index then table.remove(arrivals, index) end
	end)
	task.spawn(function() while started do heartbeat();task.wait(Policy.HeartbeatSeconds) end end)
	game:BindToClose(function() started = false;if not RunService:IsStudio() and game.JobId ~= "" then pcall(function() registry:RemoveAsync(game.JobId) end) end end)
end
return Service
