--!strict
-- Draws the campaign map's land on this player's machine: ground, sea and scenery. Presentation only.
-- Each province has its own terrain color slot, so its ground can be recolored at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local Land = {}

local VOXEL = 4
local BOTTOM = -16
local LAYERS = 12
-- Slots 1-22 belong to Roblox. The last two free ones are the beach and the tracks.
local FIRST_SLOT, LAST_SLOT = 23, 61
local SAND_SLOT, TRACK_SLOT = 62, 63
-- Far enough that the waiting room, which views the map from further back, never shows where the sea stops.
-- At least this far, and farther around a larger map.
local SEA_REACH, SEA_SHARE = 3200, 1.7
Land.Meadow = { Plain = Color3.fromRGB(128, 132, 76), Forest = Color3.fromRGB(104, 120, 66), Mountain = Color3.fromRGB(118, 118, 82) }

local function slotOf(land: Shape.Land, i: number): number
	return if land.coast[i] < 4.5 then SAND_SLOT elseif land.road[i] then TRACK_SLOT else FIRST_SLOT + land.province[i] - 1
end
local function cornerOf(land: Shape.Land): Vector3
	return Shape.Origin + Vector3.new(land.left * Shape.StudsPerUnit, BOTTOM, land.top * Shape.StudsPerUnit)
end

-- `pause` is called often, so the game keeps running while the land is built.
function Land.Build(map: any, kit: Folder, pause: () -> ()): (Shape.Land, Folder)
	assert(#map.territories <= LAST_SLOT - FIRST_SLOT + 1, "Too many provinces for terrain colors")
	local land = Shape.Build(map, pause)
	local terrain = workspace.Terrain
	-- Another map's land may still lie there.
	terrain:Clear()
	for index, province in map.territories do
		terrain:SetMaterialSlot(FIRST_SLOT + index - 1, Enum.Material.Grass, "", Land.Meadow[province.terrain])
	end
	terrain:SetMaterialSlot(SAND_SLOT, Enum.Material.Sand, "", Color3.fromRGB(176, 160, 122))
	terrain:SetMaterialSlot(TRACK_SLOT, Enum.Material.Ground, "", Color3.fromRGB(196, 170, 122))
	local corner = cornerOf(land)
	for startRow = 0, land.rows - 1, 32 do
		for startColumn = 0, land.columns - 1, 32 do
			local index, solid, water = table.create(32), table.create(32), table.create(32)
			for x = 1, 32 do
				index[x], solid[x], water[x] = table.create(LAYERS), table.create(LAYERS), table.create(LAYERS)
				for layer = 1, LAYERS do
					index[x][layer], solid[x][layer] = table.create(32, 0), table.create(32, 0)
					water[x][layer] = table.create(32, if BOTTOM + (layer - 1) * VOXEL < 0 then 1 else 0)
				end
				for z = 1, 32 do
					local i = (startRow + z - 1) * land.columns + startColumn + x
					local height = land.height[i]
					local slot = slotOf(land, i)
					for layer = 1, LAYERS do
						local fill = math.clamp((height - BOTTOM) / VOXEL - (layer - 1), 0, 1)
						if fill <= 0 then break end
						index[x][layer][z] = slot
						solid[x][layer][z] = fill
						if fill >= 1 then water[x][layer][z] = 0 end
					end
				end
			end
			local from = corner + Vector3.new(startColumn * VOXEL, 0, startRow * VOXEL)
			terrain:WriteVoxelChannels(Region3.new(from, from + Vector3.new(32 * VOXEL, LAYERS * VOXEL, 32 * VOXEL)), VOXEL,
				{ SolidMaterialIndex = index, SolidOccupancy = solid, LiquidOccupancy = water })
			pause()
		end
	end
	-- Open sea around the land, with a floor so it never looks empty.
	local width, depth = land.columns * VOXEL, land.rows * VOXEL
	local SEA_REACH = math.max(SEA_REACH, math.ceil((math.max(width, depth) - 256) * SEA_SHARE / VOXEL) * VOXEL)
	local function sea(x: number, z: number, w: number, d: number)
		terrain:FillBlock(CFrame.new(corner + Vector3.new(x + w / 2, -BOTTOM / 2, z + d / 2)), Vector3.new(w, -BOTTOM, d), Enum.Material.Water)
		pause()
	end
	sea(-SEA_REACH, -SEA_REACH, width + 2 * SEA_REACH, SEA_REACH)
	sea(-SEA_REACH, depth, width + 2 * SEA_REACH, SEA_REACH)
	sea(-SEA_REACH, 0, SEA_REACH, depth)
	sea(width, 0, SEA_REACH, depth)

	local folder = Instance.new("Folder")
	folder.Name = "CampaignMap"
	local floor = Instance.new("Part")
	floor.Name = "SeaFloor"; floor.Anchored = true; floor.CanCollide = false; floor.CanTouch = false; floor.CanQuery = false
	floor.CastShadow = false; floor.Material = Enum.Material.SmoothPlastic; floor.Color = Color3.fromRGB(26, 62, 72)
	floor.Size = Vector3.new(2048, 2, 2048)
	local middle = corner + Vector3.new(width / 2, 0, depth / 2)
	local tiles = math.floor((math.max(width, depth) / 2 + SEA_REACH) / 2048)
	for x = -tiles, tiles do
		for z = -tiles, tiles do
			local tile = floor:Clone()
			tile.Position = Vector3.new(middle.X + x * 2048, -18, middle.Z + z * 2048)
			tile.Parent = folder
		end
	end
	folder.Parent = workspace
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"; scenery.Parent = folder
	for number, item in land.scenery do
		local source = kit:FindFirstChild(item.model) :: MeshPart?
		if not source then continue end
		local part = source:Clone()
		part.Size = source.Size * item.scale * (if part.CanQuery then Vector3.new(1, 1.2, 1) else Vector3.one)
		local ground = Shape.ToWorld(land, item.x, item.y)
		local sink = 0.3 * item.scale
		if part.CanQuery then
			-- Mountain shadows turn whole blocks of land black in Roblox's light grid.
			part.CastShadow = false
			-- A mountain's foot must stay under the ground all the way around.
			local lowest = ground.Y
			local reach = item.scale / Shape.StudsPerUnit * 0.8
			for angle = 0, 315, 45 do
				lowest = math.min(lowest, Shape.HeightAt(land, item.x + math.cos(math.rad(angle)) * reach, item.y + math.sin(math.rad(angle)) * reach))
			end
			sink = ground.Y - lowest + part.Size.Y * 0.07
		end
		part.CFrame = CFrame.new(ground + Vector3.new(0, part.Size.Y / 2 - sink, 0)) * CFrame.Angles(0, item.turn, 0)
		part.Parent = scenery
		if number % 150 == 0 then pause() end
	end
	return land, folder
end

-- Bare earth around a building, where `isYard` holds for a spot in the world. Everything else there grows back.
function Land.SetYard(land: Shape.Land, spot: Shape.Spot, isYard: (number, number) -> boolean)
	local reach = spot.half + 3
	local column1 = math.max(0, math.floor((spot.x - reach - land.left) / Shape.CellUnits))
	local column2 = math.min(land.columns, math.ceil((spot.x + reach - land.left) / Shape.CellUnits))
	local row1 = math.max(0, math.floor((spot.y - reach - land.top) / Shape.CellUnits))
	local row2 = math.min(land.rows, math.ceil((spot.y + reach - land.top) / Shape.CellUnits))
	if column2 <= column1 or row2 <= row1 then return end
	local corner = cornerOf(land)
	local region = Region3.new(corner + Vector3.new(column1 * VOXEL, 0, row1 * VOXEL), corner + Vector3.new(column2 * VOXEL, LAYERS * VOXEL, row2 * VOXEL))
	local terrain = workspace.Terrain
	local voxels = terrain:ReadVoxelChannels(region, VOXEL, { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" })
	local changed = false
	for x, layers in voxels.SolidMaterialIndex do
		for z = 1, row2 - row1 do
			local slot = slotOf(land, (row1 + z - 1) * land.columns + column1 + x)
			if slot ~= SAND_SLOT and isYard(corner.X + (column1 + x - 0.5) * VOXEL, corner.Z + (row1 + z - 0.5) * VOXEL) then slot = TRACK_SLOT end
			for layer = 1, LAYERS do
				if voxels.SolidOccupancy[x][layer][z] > 0 and layers[layer][z] ~= slot then layers[layer][z] = slot; changed = true end
			end
		end
	end
	if not changed then return end
	terrain:WriteVoxelChannels(region, VOXEL,
		{ SolidMaterialIndex = voxels.SolidMaterialIndex, SolidOccupancy = voxels.SolidOccupancy, LiquidOccupancy = voxels.LiquidOccupancy })
end

function Land.Paint(index: number, color: Color3)
	workspace.Terrain:SetMaterialSlot(FIRST_SLOT + index - 1, Enum.Material.Grass, "", color)
end

return Land
