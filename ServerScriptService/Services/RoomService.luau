--!strict
-- A room players walk around in as their ruler. Their Roblox avatar is never shown: it only carries them, unseen, and
-- every screen draws the ruler in its place (RoomFigures). Knows nothing about waiting, winning or lobbies: it builds a
-- room, puts people in, lets them walk and takes them out, so the war room, a lobby or a dungeon can all use it.
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelTurn = require(ReplicatedStorage.Shared.Util.MapLandShape).ModelTurn
local Players = game:GetService("Players")
local Service = {}

export type Block = { name: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, light: number?, unseen: boolean? }
-- A finished piece from ReplicatedStorage.RoomKit, by name. `turn` is about its own foot, in radians. Only cloth takes a color.
-- `solid` ones stop people and the camera; the camera looks straight through unseen blocks.
export type Piece = { piece: string, at: Vector3, turn: number?, color: Color3?, solid: boolean? }
export type Room = { model: Model, door: CFrame, inside: { [Player]: Body } }
type Body = { jumpPower: number, jumpHeight: number, walkSpeed: number }

local PEOPLE = "RoomPeople"
-- Where the unseen characters stand while the campaign map is up.
local OUTSIDE = CFrame.new(0, 4, 0)
local where: { [Player]: Room } = {}
local spots = 0
-- A walk, not a run: a room is small.
local WALK = 10

-- Players walk through each other, so nobody can block a door or trap anyone.
local function people()
	if PhysicsService:IsCollisionGroupRegistered(PEOPLE) then return end
	PhysicsService:RegisterCollisionGroup(PEOPLE)
	PhysicsService:CollisionGroupSetCollidable(PEOPLE, PEOPLE, false)
end
local function group(character: Model, name: string)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then part.CollisionGroup = name end
	end
end

-- Nothing of the avatar shows, also not what loads later.
local function veil(character: Model)
	local function clear(item: Instance)
		if item:IsA("BasePart") or item:IsA("Decal") then item.Transparency = 1 end
		if item:IsA("BasePart") then item.CastShadow = false end
	end
	for _, item in character:GetDescendants() do clear(item) end
	character.DescendantAdded:Connect(clear)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
end
local function walk(humanoid: Humanoid)
	-- No jumping on the table.
	humanoid.JumpPower = 0; humanoid.JumpHeight = 0; humanoid.WalkSpeed = WALK
end
-- The lowest number nobody in the room has, for a color of their own.
local function freeColor(room: Room): number
	local taken: { [any]: boolean } = {}
	for _, person in CollectionService:GetTagged("RoomPerson") do
		if person:GetAttribute("Room") == room.model.Name then taken[person:GetAttribute("RoomColor")] = true end
	end
	local number = 1
	while taken[number] do number += 1 end
	return number
end

-- True when every one of these pieces is there; otherwise a room is built from plain blocks.
function Service.HasPieces(pieces: { Piece }): boolean
	local kit = ReplicatedStorage:FindFirstChild("RoomKit")
	if not kit then return false end
	for _, item in pieces do if not kit:FindFirstChild(item.piece) then return false end end
	return true
end
local function place(model: Model, at: CFrame, item: Piece)
	local part = (ReplicatedStorage:FindFirstChild("RoomKit") :: Instance):FindFirstChild(item.piece):Clone() :: BasePart
	-- Each mesh is centered on itself; Middle says where that is from the piece's foot.
	local middle = part:GetAttribute("Middle")
	part.CFrame = at * CFrame.new(item.at) * CFrame.Angles(0, item.turn or 0, 0) * CFrame.new(if typeof(middle) == "Vector3" then middle else Vector3.zero) * ModelTurn
	local solid = item.solid == true
	part.Anchored = true; part.CanCollide = solid; part.CanQuery = solid; part.CanTouch = false; part.CastShadow = false
	if item.color then part.Color = item.color end
	part.Parent = model
end

-- `door` is where people arrive, facing into the room. Blocks and pieces are placed from `at`.
function Service.Build(name: string, at: CFrame, door: CFrame, blocks: { Block }, pieces: { Piece }?): Room
	people()
	local model = Instance.new("Model")
	model.Name = name
	-- Sent to everyone with the first of the game, so going in never waits.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	for _, block in blocks do
		local part = Instance.new("Part")
		part.Name = block.name; part.Anchored = true; part.Size = block.size; part.CFrame = at * CFrame.new(block.at)
		part.Color = block.color; part.Material = block.material or Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth; part.BottomSurface = Enum.SurfaceType.Smooth
		if block.unseen then part.Transparency = 1; part.CastShadow = false end
		if block.light then
			local light = Instance.new("PointLight")
			light.Range = block.light; light.Brightness = 0.25; light.Color = Color3.fromRGB(255, 196, 128); light.Shadows = false
			light.Parent = part
		end
		part.Parent = model
	end
	for _, item in pieces or {} do place(model, at, item) end
	model.Parent = workspace
	return { model = model, door = at * door, inside = {} }
end

-- Stands any character in the room, side by side near the door. `name` shows above the ruler drawn for it.
function Service.Place(room: Room, character: Model, name: string, userId: number)
	group(character, PEOPLE)
	veil(character)
	character:SetAttribute("PersonName", name)
	character:SetAttribute("PersonId", userId)
	if character:GetAttribute("Room") ~= room.model.Name then
		character:SetAttribute("RoomColor", freeColor(room))
		character:SetAttribute("Room", room.model.Name)
	end
	CollectionService:AddTag(character, "RoomPerson")
	spots += 1
	character:PivotTo(room.door * CFrame.new((spots % 5 - 2) * 4, 0, (spots // 5 % 3) * 3))
end

-- A crown instead of the helm. Kept on the body, so only people who are sent that body learn of it.
function Service.SetCrowned(character: Model, crowned: boolean)
	character:SetAttribute("Crowned", if crowned then true else nil)
end

function Service.IsInside(player: Player): boolean return where[player] ~= nil end
function Service.Enter(room: Room, player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if where[player] or not character or not humanoid or humanoid.Health <= 0 then return false end
	where[player] = room
	room.inside[player] = { jumpPower = humanoid.JumpPower, jumpHeight = humanoid.JumpHeight, walkSpeed = humanoid.WalkSpeed }
	walk(humanoid)
	Service.Place(room, character, player.DisplayName, player.UserId)
	player:SetAttribute("InRoom", room.model.Name)
	return true
end
function Service.Leave(player: Player): boolean
	local room = where[player]
	if not room then return false end
	local before = room.inside[player]
	where[player] = nil; room.inside[player] = nil
	player:SetAttribute("InRoom", nil)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid then
		if before then humanoid.JumpPower = before.jumpPower; humanoid.JumpHeight = before.jumpHeight; humanoid.WalkSpeed = before.walkSpeed end
		CollectionService:RemoveTag(character, "RoomPerson")
		character:SetAttribute("Room", nil)
		group(character, "Default")
		character:PivotTo(OUTSIDE)
	end
	return true
end

-- A new body after a reset goes back to the room it was in.
local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
		local room = where[player]
		if not room or not humanoid or player.Character ~= character or character:GetAttribute("Room") then return end
		walk(humanoid)
		Service.Place(room, character, player.DisplayName, player.UserId)
	end)
end
for _, player in Players:GetPlayers() do watch(player) end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(player)
	local room = where[player]
	if room then room.inside[player] = nil end
	where[player] = nil
end)

return Service
