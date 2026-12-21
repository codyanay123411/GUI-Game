--!strict
-- The sound board's server side: who may open it, saving each tester's picks, and the tally.
-- A test tool. Remove it with the board once the sounds are chosen and built.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AdminConfig = require(script.Parent.AdminConfig)
local Options = require(ReplicatedStorage.Shared.Config.SoundBoardOptions)

local Service = {}
local STORE_NAME = "SoundBoardVotes_v1"
local GAP_SECONDS = 0.5
local MAX_VOTERS = 200
local started = false
local last: { [Player]: number } = {}
local busy: { [Player]: boolean } = {}

-- Every pick a tester may send: slot id, then option id or "none".
local allowed: { [string]: { [string]: boolean } } = {}
for _, section in Options do
	for _, slot in section.slots do
		local set = { none = true }
		for _, option in slot.options do set[option.id] = true end
		allowed[slot.id] = set
	end
end

local function key(userId: number): string
	return "u_" .. tostring(userId)
end

-- Keeps only picks the board really offers. Rows left out stay left out.
local function clean(payload: any): { [string]: string }?
	if typeof(payload) ~= "table" then return nil end
	local picks: { [string]: string } = {}
	local count = 0
	for slot, value in payload do
		count += 1
		if count > 100 then return nil end
		if typeof(slot) == "string" and typeof(value) == "string" and allowed[slot] and allowed[slot][value] then picks[slot] = value end
	end
	return picks
end

local function read(userId: number): { [string]: string }?
	local ok, saved = pcall(function() return DataStoreService:GetDataStore(STORE_NAME):GetAsync(key(userId)) end)
	if not ok or typeof(saved) ~= "table" then return nil end
	return clean(saved.picks)
end

local function tally(): (boolean, any)
	local ok, result = pcall(function()
		local store = DataStoreService:GetDataStore(STORE_NAME)
		local voters = {}
		local pages = store:ListKeysAsync("u_", 50)
		while #voters < MAX_VOTERS do
			for _, item in pages:GetCurrentPage() do
				local saved = store:GetAsync(item.KeyName)
				local picks = if typeof(saved) == "table" then clean(saved.picks) else nil
				if picks then table.insert(voters, { name = if typeof(saved.name) == "string" then saved.name else item.KeyName, picks = picks }) end
				if #voters >= MAX_VOTERS then break end
			end
			if pages.IsFinished then break end
			pages:AdvanceToNextPageAsync()
		end
		return voters
	end)
	if not ok then warn("[SoundBoard] tally failed:", result); return false, "Couldn't read the votes. Try again." end
	return true, result
end

local function handle(player: Player, action: any, payload: any): any
	-- Everyone who is not a tester gets the same empty answer to everything.
	if not AdminConfig.IsGameTester(player.UserId) then return { ok = false } end
	if action == "Open" then
		return { ok = true, tally = AdminConfig.CanConfigureGame(player.UserId), picks = read(player.UserId) or {} }
	end
	if action == "Submit" then
		local picks = clean(payload)
		if not picks then return { ok = false, message = "Those picks couldn't be read." } end
		if not next(picks) then return { ok = false, message = "Pick at least one sound first." } end
		-- Studio's made-up test players have no account to save under.
		if player.UserId <= 0 then return { ok = false, message = "Test players can't save. Use a real account." } end
		local ok, problem = pcall(function()
			DataStoreService:GetDataStore(STORE_NAME):SetAsync(key(player.UserId), { name = player.Name, picks = picks, at = os.time() }, { player.UserId })
		end)
		if not ok then warn("[SoundBoard] save failed:", problem); return { ok = false, message = "Not saved. Try again." } end
		local count = 0
		for _ in picks do count += 1 end
		return { ok = true, message = "Saved " .. count .. " picks." }
	end
	if action == "Tally" then
		if not AdminConfig.CanConfigureGame(player.UserId) then return { ok = false } end
		local ok, result = tally()
		return if ok then { ok = true, voters = result } else { ok = false, message = result }
	end
	return { ok = false }
end

function Service.Start()
	if started then return end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:FindFirstChild("SoundBoardRequest") or Instance.new("RemoteFunction")
	assert(remote:IsA("RemoteFunction"))
	remote.Name = "SoundBoardRequest"
	remote.Parent = remotes
	remote.OnServerInvoke = function(player: Player, action: any, payload: any): any
		local now = os.clock()
		if busy[player] or now - (last[player] or -math.huge) < GAP_SECONDS then return { ok = false, message = "Too fast. Try again." } end
		last[player] = now
		busy[player] = true
		local ok, result = pcall(handle, player, action, payload)
		busy[player] = nil
		if not ok then warn("[SoundBoard] request failed:", result); return { ok = false, message = "Something went wrong. Try again." } end
		return result
	end
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		last[player] = nil
		busy[player] = nil
	end)
end

return Service
