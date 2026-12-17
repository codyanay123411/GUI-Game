--!strict
-- Staff server list and joining, plus the GameTester-only fresh server. No match mutations; server IDs of matches never reach clients/logs.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local HttpService = game:GetService("HttpService")
local Auth = require(script.Parent.AdminConfig)
local Policy = require(script.Parent.StaffServerPolicy)
local Match = require(script.Parent.MatchState)
local Moves = require(script.Parent.ServerMoves)
local Directory = require(script.Parent.MatchDirectory)
local Service = {}
local started = false
local registry = MemoryStoreService:GetSortedMap("StrategyActiveServers_v1_" .. tostring(game.GameId))
local lastRequest: { [Player]: number } = {}
-- Kept until the requester leaves: retrying after a failed transfer must not split a group across two servers.
local newServerIds: { [Player]: string } = {}
local function admit(player: Player): (boolean, string)
	if player.Parent ~= Players or not Auth.IsStaff(player.UserId) then return false, "Staff authorization required." end
	if RunService:IsStudio() then return false, "Server discovery and joins require the published Roblox client; Studio has no routable JobId." end
	if os.clock()-(lastRequest[player] or -math.huge)<3 then return false, "Please wait before requesting servers again." end
	lastRequest[player] = os.clock()
	return true, ""
end
function Service.List(player: Player): (boolean, any)
	local ok, message = admit(player);if not ok then return false, message end
	local success, entries = pcall(function() return registry:GetRangeAsync(Enum.SortDirection.Descending, 100) end)
	if not success then return false, "Active-server registry is unavailable. Try again later." end
	if player.Parent ~= Players or not Auth.IsStaff(player.UserId) then return false, "Staff authorization changed." end
	local rows = {}
	for _, entry in entries do
		if Policy.Fresh(entry.value, os.time()) then table.insert(rows, Policy.Public(entry.value)) end
	end
	return true, rows
end
-- A match still checks staff at its own door: full, friends only and already started apply to everyone.
function Service.Join(player: Player, id: string): (boolean, string)
	local ok, message = admit(player);if not ok then return false, message end
	if Moves.IsMoving(player) then return false, "A server join is already pending." end
	if typeof(id) ~= "string" or #id > 100 or id == "" then return false, "Use an instance ID from strategyservers." end
	if id == game.JobId then return false, "You are already in that server." end
	local success, row = pcall(function() return registry:GetAsync(id) end)
	if not success then return false, "Destination lookup failed. Refresh strategyservers." end
	if not Policy.Fresh(row, os.time()) then return false, "Server is closed or its heartbeat expired. Refresh strategyservers." end
	if typeof(row.placeId) ~= "number" or row.placeId <= 0 or row.placeId % 1 ~= 0 or row.placeId == math.huge then return false, "Destination has invalid routing metadata. Refresh strategyservers." end
	local route, reason = Policy.Route(row);if not route then return false, reason end
	-- Recheck authorization after every yielding lookup.
	if player.Parent ~= Players or not Auth.IsStaff(player.UserId) then return false, "Staff authorization changed." end
	if Moves.IsMoving(player) then return false, "A server join is already pending." end
	local options = Instance.new("TeleportOptions")
	if route == "Reserved" then options.ReservedServerId = row.privateId else options.ServerInstanceId = id end
	if not Moves.Send({ player }, row.placeId, options, "Joining that server…", "Server join failed: closed, full or inaccessible. Refresh strategyservers and retry.") then
		return false, "Roblox could not start this join. The destination may be closed, full or inaccessible. Retry after refreshing."
	end
	return true, "Join requested. A closed public server may be replaced by another one. A match still applies its own rules at the door."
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
		updatedAt = os.time(), ended = Match.IsEnded() and not Match.IsWaiting(), joinable = kind ~= "Private",
		note = if Match.IsLobby() then (if kind == "Private" then "Lobby · owner invitation required" else "Lobby")
			elseif kind == "Reserved" then (if Match.IsWaiting() then "Match · waiting room" else "Match") else "Roblox validates destination access" }
	local ok = pcall(function() registry:SetAsync(game.JobId, row, Policy.ExpirySeconds, row.updatedAt) end)
	if not ok then warn("[StaffServers] heartbeat unavailable; entry will expire") end
end
function Service.Start()
	if started then return end;started = true
	-- Safe browser metadata; join authority stays server-only.
	game:GetService("ReplicatedStorage"):SetAttribute("_CurrentServerJobId", game.JobId)
	game:GetService("ReplicatedStorage"):SetAttribute("_CurrentServerStudio", RunService:IsStudio())
	game:GetService("ReplicatedStorage"):SetAttribute("_CurrentServerKind", Policy.Kind(game.PrivateServerId, game.PrivateServerOwnerId))
	game:GetService("ReplicatedStorage"):SetAttribute("_CurrentServerStartedAt", os.time() - math.floor(workspace.DistributedGameTime))
	Players.PlayerRemoving:Connect(function(player) lastRequest[player] = nil;newServerIds[player] = nil end)
	task.spawn(function() while started do heartbeat();task.wait(Policy.HeartbeatSeconds) end end)
	game:BindToClose(function() started = false;if not RunService:IsStudio() and game.JobId ~= "" then pcall(function() registry:RemoveAsync(game.JobId) end) end end)
end
return Service
