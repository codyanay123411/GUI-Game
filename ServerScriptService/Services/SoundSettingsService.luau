--!strict
-- Each player's own sound levels, remembered between visits. Nothing here changes the game.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AdminConfig = require(script.Parent.AdminConfig)

type Levels = { music: number, effects: number, interface: number, muted: boolean }
local Service = {}
local STORE_NAME = "PlayerSoundLevels_v1"
local REQUEST_GAP = 0.2
local WRITE_GAP = 20
local started = false
local saved: { [Player]: Levels } = {}
local loaded: { [Player]: boolean } = {}
local dirty: { [Player]: boolean } = {}
local waiting: { [Player]: boolean } = {}
local last: { [Player]: number } = {}

local function clean(payload: any): Levels?
	if typeof(payload) ~= "table" then return nil end
	local numbers = {}
	for _, key in { "music", "effects", "interface" } do
		local value = payload[key]
		if typeof(value) ~= "number" or value ~= value or value < 0 or value > 1 then return nil end
		numbers[key] = math.round(value * 100) / 100
	end
	if typeof(payload.muted) ~= "boolean" then return nil end
	return { music = numbers.music, effects = numbers.effects, interface = numbers.interface, muted = payload.muted }
end

local function key(player: Player): string
	return "u_" .. tostring(player.UserId)
end

local function write(player: Player)
	local levels = saved[player]
	-- Studio's made-up test players have no account to save under.
	if not dirty[player] or not levels or player.UserId <= 0 then return end
	dirty[player] = nil
	local ok, problem = pcall(function()
		DataStoreService:GetDataStore(STORE_NAME):SetAsync(key(player), levels, { player.UserId })
	end)
	if not ok then warn("[SoundSettings] save failed:", problem) end
end

local function read(player: Player): Levels?
	if loaded[player] then return saved[player] end
	loaded[player] = true
	if player.UserId <= 0 then return nil end
	local ok, value = pcall(function() return DataStoreService:GetDataStore(STORE_NAME):GetAsync(key(player)) end)
	if not ok then warn("[SoundSettings] load failed:", value); return nil end
	-- A change made while the load was running wins.
	if saved[player] then return saved[player] end
	local levels = clean(value)
	if levels then saved[player] = levels end
	return levels
end

function Service.Start()
	if started then return end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:FindFirstChild("SoundLevelsEvent") or Instance.new("RemoteEvent")
	assert(remote:IsA("RemoteEvent"))
	remote.Name = "SoundLevelsEvent"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
		local now = os.clock()
		if now - (last[player] or -math.huge) < REQUEST_GAP then return end
		last[player] = now
		if action == "Ready" then
			-- The sound check is a test tool: only testers are told it exists.
			remote:FireClient(player, "State", read(player), AdminConfig.IsGameTester(player.UserId))
		elseif action == "Save" then
			local levels = clean(payload)
			if not levels then return end
			saved[player] = levels
			loaded[player] = true
			dirty[player] = true
			if waiting[player] then return end
			waiting[player] = true
			task.delay(WRITE_GAP, function()
				waiting[player] = nil
				if player.Parent then write(player) end
			end)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		write(player)
		saved[player], loaded[player], dirty[player], waiting[player], last[player] = nil, nil, nil, nil, nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do task.spawn(write, player) end
		task.wait(1)
	end)
end

return Service
