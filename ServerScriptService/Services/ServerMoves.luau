--!strict
-- Moves players between servers and tells them how it goes. Server IDs stay on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Moves = {}
-- Roblox gives no word when a move quietly dies, so this is when to give up.
local GIVE_UP_SECONDS = 60
local started = false
local push: RemoteEvent
local flights: { [Player]: any } = {}

local function say(player: Player, state: string, text: string)
	push:FireClient(player, "Move", { state = state, text = text })
end

function Moves.IsMoving(player: Player): boolean return flights[player] ~= nil end

local function fail(player: Player, token: string)
	local flight = flights[player]
	if not flight or flight.token ~= token or player.Parent ~= Players then return end
	flights[player] = nil
	say(player, "failed", flight.failed)
	if flight.onFailed then flight.onFailed(player) end
end

-- `going` and `failed` are what the players read. False means nobody was moved, and they have been told.
function Moves.Send(players: { Player }, placeId: number, options: TeleportOptions, going: string, failed: string, onFailed: ((Player) -> ())?, studio: any?): boolean
	local token = HttpService:GenerateGUID(false)
	-- Only ties a failure to its request. Never a permission.
	options:SetTeleportData({ moveToken = token, studio = if RunService:IsStudio() then studio else nil })
	for _, player in players do
		flights[player] = { token = token, failed = failed, onFailed = onFailed }
		say(player, "moving", going)
	end
	local sent, problem = pcall(function() TeleportService:TeleportAsync(placeId, players, options) end)
	if not sent then
		warn("[ServerMoves] move refused:", problem)
		for _, player in players do fail(player, token) end
		return false
	end
	task.delay(GIVE_UP_SECONDS, function() for _, player in players do fail(player, token) end end)
	return true
end

function Moves.ToMatch(players: { Player }, matchId: string, going: string, failed: string, onFailed: ((Player) -> ())?): boolean
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = matchId
	return Moves.Send(players, game.PlaceId, options, going, failed, onFailed, { matchId = matchId })
end

-- `privateServerId` is the player-bought private server they came from, if any.
function Moves.ToLobby(player: Player, privateServerId: string?, going: string, failed: string, onFailed: ((Player) -> ())?): boolean
	local options = Instance.new("TeleportOptions")
	if privateServerId and not RunService:IsStudio() then options.VipServerId = privateServerId end
	return Moves.Send({ player }, game.PlaceId, options, going, failed, onFailed, { lobby = true })
end

function Moves.GetRemote(): RemoteEvent return push end

function Moves.Start()
	if started then return end
	started = true
	push = Instance.new("RemoteEvent")
	push.Name = "LobbyServerEvent"
	push.Parent = ReplicatedStorage:WaitForChild("Remotes")
	TeleportService.TeleportInitFailed:Connect(function(player, result, _, _, options)
		local flight = flights[player]
		if not flight or not options then return end
		local ok, data = pcall(function() return options:GetTeleportData() end)
		if not ok or typeof(data) ~= "table" or data.moveToken ~= flight.token then return end
		-- Kohl's SafeTeleport tries every failed move again except these two, so any other stays pending.
		if result == Enum.TeleportResult.GameNotFound or result == Enum.TeleportResult.Unauthorized then
			fail(player, flight.token)
		elseif not flight.warned then
			flight.warned = true
			say(player, "moving", "Roblox is having trouble. Still trying…")
		end
	end)
	Players.PlayerRemoving:Connect(function(player) flights[player] = nil end)
end

return Moves
