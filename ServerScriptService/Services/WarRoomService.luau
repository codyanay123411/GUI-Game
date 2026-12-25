--!strict
-- The war room: one room for the whole match. Everyone who has a place in the match waits here before it starts, and
-- comes back to it afterwards. RoomService does the walking in and out; this decides who belongs inside and when.
-- Off when the attribute WarRoom on Workspace is false: then the older waiting screen shows instead.
-- The finished pieces are in ReplicatedStorage.RoomKit, made in Blender. Without them the room is plain blocks.
local Players = game:GetService("Players")
local RankRules = require(game:GetService("ReplicatedStorage").Shared.Util.PoliticalRankRules)
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local MatchState = require(script.Parent.MatchState)
local Territory = require(script.Parent.TerritoryMapService)
local Recording = require(game:GetService("ReplicatedStorage").Shared.Util.MatchRecording)
local Rooms = require(script.Parent.RoomService)
local Service = {}

local WIDE, LONG, HIGH = 48, 36, 18
local STONE, WOOD, DARK = Color3.fromRGB(116, 112, 106), Color3.fromRGB(96, 66, 42), Color3.fromRGB(58, 42, 30)
local CLOTH, CARPET = Color3.fromRGB(206, 184, 138), Color3.fromRGB(120, 40, 38)
-- Far from the campaign map and its small copy, so neither is ever in the other's view.
local PLACE = CFrame.new(-6000, 200, 0)

-- What the room looks like: a 12-stud grid of walls, floor and ceiling, then the furniture.
local CLOTH_RED = Color3.fromRGB(150, 34, 34)
local function pieces(): { Rooms.Piece }
	local list: { Rooms.Piece } = {}
	local function add(piece: string, x: number, y: number, z: number, turn: number?, color: Color3?)
		table.insert(list, { piece = piece, at = Vector3.new(x, y, z), turn = turn, color = color,
			solid = piece == "Wall" or piece == "WallWindow" or piece == "Ceiling" or piece == "Door" })
	end
	for _, x in { -18, -6, 6, 18 } do
		add("Wall", x, 0, -18); add("Wall", x, 0, 18, math.pi)
		for _, z in { -12, 0, 12 } do add("Floor", x, 0, z); add("Ceiling", x, HIGH, z) end
	end
	for _, x in { -12, 0, 12 } do for _, z in { -12, 0, 12 } do add("Beam", x, 17.2, z) end end
	for _, side in { -1, 1 } do
		local turn = -side * math.pi / 2
		for _, z in { -12, 0, 12 } do add(if z == 0 then "WallWindow" else "Wall", side * 24, 0, z, turn) end
		for _, z in { -6, 6 } do add("Post", side * 24, 0, z, turn) end
		for _, z in { -9.2, 9.2 } do add("Torch", side * 23.4, 8.5, z, turn) end
		for _, z in { -14.4, 14.4 } do
			add("Banner", side * 23.4, 15.6, z, turn, CLOTH_RED); add("BannerRod", side * 23.4, 15.7, z, turn)
		end
		add("Bench", side * 21.6, 0, 0, math.pi / 2)
		add("BoardFrame", side * 18, 8.6, -17.6)
	end
	add("MapFrame", 0, 8.8, -17.6); add("Table", 0, 0, -12); add("TableThings", 0, 3.28, -12); add("Rug", 0, 0, 4); add("Door", 0, 0, 17.5, math.pi)
	for _, spot in { { -19.4, 16.2 }, { -21.9, 16 }, { 21.9, 16.2 } } do add("Barrel", spot[1], 0, spot[2]) end
	return list
end
-- Under the finished pieces: what stops people, what gives light, and the three boards the screens draw on.
local function frame(): { any }
	local list = {}
	local function solid(name: string, size: Vector3, at: Vector3) table.insert(list, { name = name, size = size, at = at, color = STONE, unseen = true }) end
	local function shown(name: string, size: Vector3, at: Vector3, color: Color3) table.insert(list, { name = name, size = size, at = at, color = color }) end
	solid("Floor", Vector3.new(WIDE, 1, LONG), Vector3.new(0, -0.5, 0))
	for _, side in { -1, 1 } do
		solid("Bench", Vector3.new(1.6, 6, 8), Vector3.new(side * 21.6, 3, 0))
		for _, z in { -9.2, 9.2 } do
			table.insert(list, { name = "TorchLight", size = Vector3.one, at = Vector3.new(side * 21.6, 10.8, z), color = STONE, unseen = true, light = 34 })
		end
		shown(if side < 0 then "BoardLeft" else "BoardRight", Vector3.new(9, 10.5, 0.2), Vector3.new(side * 18, 8.6, -17.3), CLOTH)
	end
	shown("Map", Vector3.new(21.5, 12, 0.2), Vector3.new(0, 8.8, -17.3), Color3.fromRGB(22, 61, 78))
	solid("TableBlock", Vector3.new(16, 8, 5.2), Vector3.new(0, 4, -12))
	solid("Barrels", Vector3.new(6, 6, 3.4), Vector3.new(-20.8, 3, 16.2)); solid("Barrels", Vector3.new(2.8, 6, 3.4), Vector3.new(21.9, 3, 16.2))
	return list
end
-- Everything as plain blocks, for when the pieces are missing.
local function blocks(): { any }
	local list = {}
	local function add(name: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, light: number?)
		table.insert(list, { name = name, size = size, at = at, color = color, material = material, light = light })
	end
	add("Floor", Vector3.new(WIDE, 1, LONG), Vector3.new(0, -0.5, 0), WOOD, Enum.Material.WoodPlanks)
	add("Carpet", Vector3.new(20, 0.12, 22), Vector3.new(0, 0.02, 4), CARPET, Enum.Material.Fabric)
	add("Ceiling", Vector3.new(WIDE, 1, LONG), Vector3.new(0, HIGH + 0.5, 0), DARK, Enum.Material.WoodPlanks)
	for _, side in { -1, 1 } do
		add("Wall", Vector3.new(1, HIGH, LONG), Vector3.new(side * (WIDE + 1) / 2, HIGH / 2, 0), STONE, Enum.Material.Cobblestone)
		add("Wall", Vector3.new(WIDE, HIGH, 1), Vector3.new(0, HIGH / 2, side * (LONG + 1) / 2), STONE, Enum.Material.Cobblestone)
		add("BoardFrame", Vector3.new(9.8, 11.3, 0.4), Vector3.new(side * 18, 8.6, -LONG / 2 + 0.2), DARK, Enum.Material.Wood)
		add(if side < 0 then "BoardLeft" else "BoardRight", Vector3.new(9, 10.5, 0.4), Vector3.new(side * 18, 8.6, -LONG / 2 + 0.4), CLOTH)
		for _, along in { -1, 1 } do add("Torch", Vector3.new(0.5, 1.6, 0.5), Vector3.new(side * (WIDE / 2 - 0.6), 9, along * 9), Color3.fromRGB(255, 170, 80), Enum.Material.Neon, 34) end
	end
	for index = -2, 2 do add("Beam", Vector3.new(1.2, 1.4, LONG), Vector3.new(index * 10, HIGH - 0.7, 0), DARK, Enum.Material.Wood) end
	add("MapFrame", Vector3.new(23, 13.5, 0.4), Vector3.new(0, 8.8, -LONG / 2 + 0.2), DARK, Enum.Material.Wood)
	add("Map", Vector3.new(21.5, 12, 0.4), Vector3.new(0, 8.8, -LONG / 2 + 0.4), Color3.fromRGB(22, 61, 78))
	add("TableTop", Vector3.new(16, 0.6, 5), Vector3.new(0, 3, -LONG / 2 + 6), WOOD, Enum.Material.Wood)
	for _, x in { -7, 7 } do for _, z in { -2, 2 } do add("TableLeg", Vector3.new(0.7, 2.7, 0.7), Vector3.new(x, 1.35, -LONG / 2 + 6 + z), DARK, Enum.Material.Wood) end end
	-- Keeps people from walking through the table.
	table.insert(list, { name = "TableBlock", size = Vector3.new(16, 8, 5), at = Vector3.new(0, 4, -LONG / 2 + 6), color = WOOD, unseen = true })
	add("Door", Vector3.new(6, 10, 0.4), Vector3.new(0, 5, LONG / 2 - 0.2), DARK, Enum.Material.WoodPlanks)
	return list
end

local room: Rooms.Room? = nil
-- After a match the final map says who won for a moment, and then the room opens again.
local afterwards = false

-- Kings and Emperors wear a crown, so everyone sees their rank.
local function crown(player: Player)
	local character, rulerId = player.Character, Hierarchy.GetRulerIdForUserId(player.UserId)
	if not character or not Rooms.IsInside(player) then return end
	local rank = 0
	for _, ruler in Hierarchy.GetSnapshot().rulers do if ruler.rulerId == rulerId then rank = ruler.titleRank end end
	Rooms.SetCrowned(character, rank >= RankRules.King)
end

-- Puts everyone where they belong now.
function Service.Refresh()
	local here = room
	if not here then return end
	if not MatchState.GetFinal() or MatchState.IsWaiting() then afterwards = false end
	local open = (MatchState.IsWaiting() or afterwards) and not MatchState.IsResetting()
	for _, player in Players:GetPlayers() do
		if open and MatchState.IsAdmitted(player) then
			local came = Rooms.Enter(here, player)
			-- After a match they wear the color their realm had on the map.
			local color = if came and afterwards then Territory.GetColorIndex(Hierarchy.GetRulerIdForUserId(player.UserId) or "") else nil
			if color and player.Character then player.Character:SetAttribute("RoomColor", color) end
		else Rooms.Leave(player) end
		crown(player)
	end
end

-- VictoryService: everyone comes back here once the winner has been shown.
function Service.Ended()
	local final = MatchState.GetFinal()
	task.delay(Recording.WinnerSeconds, function()
		if MatchState.GetFinal() ~= final or MatchState.IsResetting() then return end
		afterwards = true
		Service.Refresh()
	end)
end

function Service.Start()
	if MatchState.IsLobby() or workspace:GetAttribute("WarRoom") == false then return end
	-- Facing the map, with the door behind, far enough from it that the camera has room.
	local looks = pieces()
	local finished = Rooms.HasPieces(looks)
	room = Rooms.Build("WarRoom", PLACE, CFrame.new(0, 3.5, 3), if finished then frame() else blocks(), if finished then looks else nil)
	MatchState.OnAdmission(function() Service.Refresh() end)
	Hierarchy.StateChanged:Connect(function() for _, player in Players:GetPlayers() do crown(player) end end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			if character:WaitForChild("Humanoid", 10) then Service.Refresh() end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do watch(player) end
	Service.Refresh()
	require(script.Parent.WarRoomBots).Start(room :: Rooms.Room, PLACE, Vector2.new(WIDE, LONG))
end

return Service
