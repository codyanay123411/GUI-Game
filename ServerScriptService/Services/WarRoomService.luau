--!strict
-- The war room: one room for the whole match. Everyone who has a place in the match waits here before it starts, and
-- comes back to it afterwards. RoomService does the walking in and out; this decides who belongs inside and when.
-- Off when the attribute WarRoom on Workspace is false: then the older waiting screen shows instead.
-- Plain blocks for now. The finished pieces from Blender will take their place; the names of the blocks stay.
local Players = game:GetService("Players")
local RankRules = require(game:GetService("ReplicatedStorage").Shared.Util.PoliticalRankRules)
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local MatchState = require(script.Parent.MatchState)
local Rooms = require(script.Parent.RoomService)
local Service = {}

local WIDE, LONG, HIGH = 48, 36, 18
local STONE, WOOD, DARK = Color3.fromRGB(116, 112, 106), Color3.fromRGB(96, 66, 42), Color3.fromRGB(58, 42, 30)
local CLOTH, CARPET = Color3.fromRGB(206, 184, 138), Color3.fromRGB(120, 40, 38)
-- Far from the campaign map and its small copy, so neither is ever in the other's view.
local PLACE = CFrame.new(-6000, 200, 0)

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
	local open = MatchState.IsWaiting() and not MatchState.IsResetting()
	for _, player in Players:GetPlayers() do
		if open and MatchState.IsAdmitted(player) then Rooms.Enter(here, player) else Rooms.Leave(player) end
		crown(player)
	end
end

function Service.Start()
	if MatchState.IsLobby() or workspace:GetAttribute("WarRoom") == false then return end
	-- Facing the map, with the door behind.
	room = Rooms.Build("WarRoom", PLACE, CFrame.new(0, 3.5, 6), blocks())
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
