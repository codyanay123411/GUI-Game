--!strict
-- Draws the campaign map's land on this player's machine: ground, sea and scenery. Presentation only.
-- Each province has its own terrain color slot, so its ground can be recolored at once. Three more are bare land, for the fog.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local FogGround = require(script.Parent.MapFogGround)
local Land = {}

local VOXEL = 4
local BOTTOM = -16
local LAYERS = 12
-- Slots 1-22 belong to Roblox. The last free ones are bare land in the fog, the beach and the tracks.
local FIRST_SLOT, LAST_SLOT = 23, 58
local BARE_SLOTS = { Plain = 59, Forest = 60, Mountain = 61 }
local SAND_SLOT, TRACK_SLOT = 62, 63
-- Far enough that the waiting room, which views the map from further back, never shows where the sea stops.
-- At least this far, and farther around a larger map.
local SEA_REACH, SEA_SHARE = 3200, 1.7
Land.Meadow = { Plain = Color3.fromRGB(128, 132, 76), Forest = Color3.fromRGB(104, 120, 66), Mountain = Color3.fromRGB(118, 118, 82) }
-- Land in the fog: a little dimmer and greyer, whoever holds it.
Land.Bare = {}
for terrain, color in Land.Meadow do Land.Bare[terrain] = color:Lerp(Color3.fromRGB(96, 102, 100), 0.35) end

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
	for name, slot in BARE_SLOTS do terrain:SetMaterialSlot(slot, Enum.Material.Grass, "", Land.Bare[name]) end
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

-- Paints blocks of ground for the fog and for yards. `fog` says how much shows; the squares along the edge are scattered,
-- because one square of ground can only be one color.
function Land.Start(map: any, land: Shape.Land, fog: any)
	local terrain = workspace.Terrain
	local corner = cornerOf(land)
	local cells = land.columns * land.rows
	-- The slot each cell has now, and whether it is bare earth around a building.
	local slots, yards = buffer.create(cells), buffer.create(cells)
	for i = 1, cells do buffer.writeu8(slots, i - 1, slotOf(land, i)) end
	local bare = {}
	for index, province in map.territories do bare[index] = BARE_SLOTS[province.terrain] end
	-- The layers of each block that have a surface in them.
	local layers: { { from: number, to: number } } = {}
	for index, block in fog.Blocks do
		local low, high = math.huge, -math.huge
		for r = block.row * 16, math.min(land.rows, block.row * 16 + 16) - 1 do
			for c = block.column * 16, math.min(land.columns, block.column * 16 + 16) - 1 do
				local i = r * land.columns + c + 1
				if land.province[i] == 0 then continue end
				low = math.min(low, land.height[i]); high = math.max(high, land.height[i])
			end
		end
		layers[index] = { from = math.max(1, math.floor((low - BOTTOM) / VOXEL)), to = if high < low then 0 else math.min(LAYERS, math.ceil((high - BOTTOM) / VOXEL)) }
	end
	local api = { Off = false }
	local missed = false
	fog.Add(function(index: number, block: FogGround.Block, shares: { number }?, all: number)
		local span = layers[index]
		if span.to < span.from then return end
		-- The small copy shows instead; caught up on when the real map comes back.
		if api.Off then missed = true; return end
		local column1, row1 = block.column * 16, block.row * 16
		local wide, deep = math.min(16, land.columns - column1), math.min(16, land.rows - row1)
		local changed = false
		for r = 0, deep - 1 do
			for c = 0, wide - 1 do
				local i = (row1 + r) * land.columns + column1 + c
				local slot = slotOf(land, i + 1)
				if slot < FIRST_SLOT then continue end
				if slot ~= SAND_SLOT and buffer.readu8(yards, i) == 1 then slot = TRACK_SLOT end
				if slot <= LAST_SLOT then
					local share = if shares then shares[(r // 2) * 8 + c // 2 + 1] else all
					-- An even scatter that never makes stripes.
					if share < 1 and not fog.Lit[land.province[i + 1]] and share <= (52.9829189 * ((0.06711056 * (column1 + c) + 0.00583715 * (row1 + r)) % 1)) % 1 then slot = bare[land.province[i + 1]] end
				end
				if buffer.readu8(slots, i) ~= slot then buffer.writeu8(slots, i, slot); changed = true end
			end
		end
		if not changed then return end
		local tall = span.to - span.from + 1
		local voxels = table.create(wide)
		for x = 1, wide do
			local column = table.create(tall)
			for layer = 1, tall do
				local line = table.create(deep, 0)
				local floor = BOTTOM + (span.from + layer - 2) * VOXEL
				for z = 1, deep do
					local i = (row1 + z - 1) * land.columns + column1 + x
					if land.height[i] > floor then line[z] = buffer.readu8(slots, i - 1) end
				end
				column[layer] = line
			end
			voxels[x] = column
		end
		local from = corner + Vector3.new(column1 * VOXEL, (span.from - 1) * VOXEL, row1 * VOXEL)
		terrain:WriteVoxelChannels(Region3.new(from, from + Vector3.new(wide * VOXEL, tall * VOXEL, deep * VOXEL)), VOXEL, { SolidMaterialIndex = voxels })
	end)
	-- Land in the fog goes dark with the rest while you drag your ruler.
	function api.PaintBare(shade: number)
		for name, slot in BARE_SLOTS do terrain:SetMaterialSlot(slot, Enum.Material.Grass, "", Land.Bare[name]:Lerp(Color3.new(0, 0, 0), shade)) end
	end
	-- Whether the small copy is showing instead.
	function api.SetOff(off: boolean)
		api.Off = off
		if not off and missed then missed = false; fog.MarkAll() end
	end
	-- Bare earth around a building, where `isYard` holds for a spot in the world. Everything else there grows back.
	function api.SetYard(spot: Shape.Spot, isYard: (number, number) -> boolean)
		local reach = spot.half + 3
		local column1 = math.max(0, math.floor((spot.x - reach - land.left) / Shape.CellUnits))
		local column2 = math.min(land.columns, math.ceil((spot.x + reach - land.left) / Shape.CellUnits))
		local row1 = math.max(0, math.floor((spot.y - reach - land.top) / Shape.CellUnits))
		local row2 = math.min(land.rows, math.ceil((spot.y + reach - land.top) / Shape.CellUnits))
		for r = row1, row2 - 1 do
			for c = column1, column2 - 1 do
				local i = r * land.columns + c
				local earth = if isYard(corner.X + (c + 0.5) * VOXEL, corner.Z + (r + 0.5) * VOXEL) then 1 else 0
				if buffer.readu8(yards, i) == earth then continue end
				buffer.writeu8(yards, i, earth)
				fog.Mark(fog.BlockAt(land.left + (c + 0.5) * Shape.CellUnits, land.top + (r + 0.5) * Shape.CellUnits))
			end
		end
	end
	return api
end

function Land.Paint(index: number, color: Color3)
	workspace.Terrain:SetMaterialSlot(FIRST_SLOT + index - 1, Enum.Material.Grass, "", color)
end

return Land
