--!strict
-- A room players stand in as their own Roblox characters. Knows nothing about waiting, winning or lobbies: it builds a
-- room, puts people in, lets them walk and takes them out, so the war room, a lobby or a dungeon can all use it.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local Service = {}

export type Block = { name: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, light: number?, unseen: boolean? }
export type Room = { model: Model, door: CFrame, inside: { [Player]: { jumpPower: number, jumpHeight: number } } }

local PEOPLE = "RoomPeople"
-- Where the unseen characters stand while the campaign map is up.
local OUTSIDE = CFrame.new(0, 4, 0)
local where: { [Player]: Room } = {}
local spots = 0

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

-- `door` is where people arrive, facing into the room. Blocks are placed from `at`.
function Service.Build(name: string, at: CFrame, door: CFrame, blocks: { Block }): Room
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
	model.Parent = workspace
	return { model = model, door = at * door, inside = {} }
end

-- Stands any character in the room, side by side near the door.
function Service.Place(room: Room, character: Model)
	group(character, PEOPLE)
	spots += 1
	character:PivotTo(room.door * CFrame.new((spots % 5 - 2) * 4, 0, (spots // 5 % 3) * 3))
end

function Service.IsInside(player: Player): boolean return where[player] ~= nil end
function Service.Enter(room: Room, player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if where[player] or not character or not humanoid or humanoid.Health <= 0 then return false end
	where[player] = room
	-- No jumping on the table.
	room.inside[player] = { jumpPower = humanoid.JumpPower, jumpHeight = humanoid.JumpHeight }
	humanoid.JumpPower = 0; humanoid.JumpHeight = 0
	Service.Place(room, character)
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
		if before then humanoid.JumpPower = before.jumpPower; humanoid.JumpHeight = before.jumpHeight end
		group(character, "Default")
		character:PivotTo(OUTSIDE)
	end
	return true
end

-- A new body after a reset goes back to the room it was in.
local function watch(player: Player)
	player.CharacterAppearanceLoaded:Connect(function(character)
		local room = where[player]
		if not room then return end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.JumpPower = 0; humanoid.JumpHeight = 0 end
		Service.Place(room, character)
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
