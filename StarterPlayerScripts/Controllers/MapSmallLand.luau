--!strict
-- The land, sea and scenery of the small copy that weak devices see (MapStage says why). Terrain can't be that small,
-- so the ground is plates that follow the same heights. Built only on a device that needs it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local FogGround = require(script.Parent.MapFogGround)
local Stage = require(script.Parent.MapStage)
local Small = {}

local CELL = Shape.CellUnits * Shape.StudsPerUnit
-- Plates split until the ground is this close to flat, in studs.
local BLOCK, FLAT = 16, 1
local THICK = 14
-- Tiny plates vanish from far away, so a wide one waits under them.
local UNDER, UNDER_DROP = 4, 0.9
local SAND = -1
local TRACK_STEP, TRACK_WIDTH, TRACK_TALL = 5, 3.6, 2.4
-- As wide in the copy whatever the map's size, so the sea always reaches as far.
local SEA_TILE_DRAWN, SEA_TILES = 132, 6
-- How far drawn ground stands above its worked-out height, like terrain does.
local RISE = 2

-- Returns what paints a province, and what darkens land in the fog. `bares` are the colors of land in the fog, and `fog` says
-- how much shows; here each plate blends smoothly.
function Small.Build(land: Shape.Land, meadows: { Color3 }, bares: { Color3 }, fog: any, scenery: Folder, folder: Folder, pause: () -> ()): ((number, Color3) -> (), (number) -> ())
	local columns, rows = land.columns, land.rows
	type Plate = { part: BasePart, kind: number, x: number, y: number, share: number }
	local plates: { { Plate } } = {}
	local colors = table.clone(meadows)
	-- By the block of the fog they lie in.
	local inBlock: { [number]: { Plate } } = {}
	for index in meadows do plates[index] = {} end
	local layer = Instance.new("Folder")
	layer.Name = "SmallLand"
	local corner = Shape.Origin + Vector3.new(land.left * Shape.StudsPerUnit, 0, land.top * Shape.StudsPerUnit)

	local function block(name: string, color: Color3, material: Enum.Material, size: Vector3, place: CFrame): Part
		local part = Instance.new("Part")
		part.Name = name; part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CanQuery = false; part.CastShadow = false
		part.Color = color; part.Material = material
		part.Size = size * Stage.Scale; part.CFrame = Stage.Small(place)
		part.Parent = layer
		return part
	end
	local function kindOf(i: number): number
		return if land.province[i] == 0 then 0 elseif land.coast[i] < 4.5 then SAND else land.province[i]
	end
	local made = 0
	-- `slopeX` and `slopeZ` are how much the ground rises per cell.
	local function plate(column: number, row: number, cells: number, kind: number, height: number, slopeX: number, slopeZ: number)
		local x, z = slopeX / CELL, slopeZ / CELL
		local up = Vector3.new(-x, 1, -z).Unit
		local middle = corner + Vector3.new((column + cells / 2) * CELL, height + RISE, (row + cells / 2) * CELL)
		local part = block("Ground", if kind == SAND then Color3.fromRGB(176, 160, 122) else meadows[kind], if kind == SAND then Enum.Material.Sand else Enum.Material.Grass,
			Vector3.new(cells * CELL * math.sqrt(1 + x * x) + 0.4, THICK, cells * CELL * math.sqrt(1 + z * z) + 0.4),
			CFrame.fromMatrix(middle - up * THICK / 2, Vector3.new(1, x, 0).Unit, up))
		if kind ~= SAND then
			local x, y = land.left + (column + cells / 2) * Shape.CellUnits, land.top + (row + cells / 2) * Shape.CellUnits
			local item = { part = part, kind = kind, x = x, y = y, share = 1 }
			table.insert(plates[kind], item)
			local block = fog.BlockAt(x, y)
			local list = inBlock[block]
			if not list then list = {}; inBlock[block] = list end
			table.insert(list, item)
		end
		made += 1
		if made % 100 == 0 then pause() end
	end
	local function split(column: number, row: number, cells: number)
		if column >= columns or row >= rows then return end
		local counts: { [number]: number } = {}
		local total, lowest = 0, math.huge
		for z = row, math.min(rows, row + cells) - 1 do
			for x = column, math.min(columns, column + cells) - 1 do
				local i = z * columns + x + 1
				local kind = kindOf(i)
				counts[kind] = (counts[kind] or 0) + 1
				total += 1
				if kind ~= 0 then lowest = math.min(lowest, land.height[i]) end
			end
		end
		local most, best = 0, 0
		for kind, number in counts do if number > best then most, best = kind, number end end
		if best == total and most == 0 then return end
		local first = row * columns + column + 1
		if cells == 1 then plate(column, row, 1, most, land.height[first], 0, 0); return end
		if best == total and total == cells * cells then
			local a, b = land.height[first], land.height[first + cells - 1]
			local c, d = land.height[first + (cells - 1) * columns], land.height[first + (cells - 1) * (columns + 1)]
			local slopeX, slopeZ, middle = (b + d - a - c) / 2 / (cells - 1), (c + d - a - b) / 2 / (cells - 1), (a + b + c + d) / 4
			local flat = true
			for z = 0, cells - 1 do
				for x = 0, cells - 1 do
					local wanted = middle + slopeX * (x - (cells - 1) / 2) + slopeZ * (z - (cells - 1) / 2)
					if math.abs(land.height[first + z * columns + x] - wanted) > FLAT then flat = false; break end
				end
				if not flat then break end
			end
			if flat then plate(column, row, cells, most, middle, slopeX, slopeZ); return end
		end
		local sea = counts[0] or 0
		-- Between two provinces a few cells more or less don't show; along the shore they do.
		if cells == 2 and sea == 0 and best >= 2 and most ~= SAND then
			local a, b, c, d = land.height[first], land.height[first + 1], land.height[first + columns], land.height[first + columns + 1]
			plate(column, row, 2, most, (a + b + c + d) / 4, (b + d - a - c) / 2, (c + d - a - b) / 2)
			return
		end
		if cells == UNDER and sea < total / 2 then
			local under, number = SAND, 0
			for kind, times in counts do if kind ~= 0 and times > number then under, number = kind, times end end
			plate(column, row, cells, under, lowest - UNDER_DROP, 0, 0)
		end
		local half = cells / 2
		split(column, row, half); split(column + half, row, half); split(column, row + half, half); split(column + half, row + half, half)
	end
	for row = 0, rows - 1, BLOCK do
		for column = 0, columns - 1, BLOCK do split(column, row, BLOCK) end
		pause()
	end

	-- The tracks. Many share the same way, which is drawn once.
	local laid: { [number]: boolean } = {}
	for _, track in land.tracks do
		local from = track.points[1]
		local next = TRACK_STEP
		for index, along in track.along do
			if along < next and index < #track.points then continue end
			next = along + TRACK_STEP
			local to = track.points[index]
			local key = math.round((from.x + to.x) / 6) * 4096 + math.round((from.y + to.y) / 6)
			local a, b = Shape.ToWorld(land, from.x, from.y), Shape.ToWorld(land, to.x, to.y)
			from = to
			local cell = Shape.CellAt(land, to.x, to.y)
			if laid[key] or (b - a).Magnitude < 0.5 or not cell or land.coast[cell] < 4.5 then continue end
			laid[key] = true
			block("Track", Color3.fromRGB(196, 170, 122), Enum.Material.Ground, Vector3.new(TRACK_WIDTH, TRACK_TALL, (b - a).Magnitude + 3), CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, 0.85 - TRACK_TALL / 2, 0))
		end
		pause()
	end

	local middle = corner + Vector3.new(columns * CELL / 2, 0, rows * CELL / 2)
	local SEA_TILE, SEA_TALL = SEA_TILE_DRAWN / Stage.Scale, 4
	for x = -SEA_TILES, SEA_TILES do
		for z = -SEA_TILES, SEA_TILES do
			block("Sea", Color3.fromRGB(24, 74, 96), Enum.Material.Fabric, Vector3.new(SEA_TILE, SEA_TALL, SEA_TILE), CFrame.new(middle + Vector3.new(x * SEA_TILE, Stage.SmallSea - SEA_TALL / 2, z * SEA_TILE)))
		end
	end
	for number, item in scenery:GetChildren() do
		if not item:IsA("BasePart") then continue end
		local copy = item:Clone()
		copy.CanQuery = false; copy.CastShadow = false
		copy.Size = item.Size * Stage.Scale; copy.CFrame = Stage.Small(item.CFrame)
		copy.Parent = layer
		if number % 100 == 0 then pause() end
	end
	layer.Parent = folder

	local shaded = table.clone(bares)
	fog.Add(function(index: number, block: FogGround.Block, shares: { number }?, all: number)
		for _, item in inBlock[index] or {} do
			-- In steps, so a plate is only touched when it looks different.
			local share = if fog.Lit[item.kind] then 1 else math.round(fog.ShareAt(block, shares, all, item.x, item.y) * 12) / 12
			if share == item.share then continue end
			item.share = share
			item.part.Color = shaded[item.kind]:Lerp(colors[item.kind], share)
		end
	end)
	return function(index: number, color: Color3)
		colors[index] = color
		for _, item in plates[index] do
			if item.share > 0 then item.part.Color = shaded[index]:Lerp(color, item.share) end
		end
	end, function(shade: number)
		for index, color in bares do
			shaded[index] = color:Lerp(Color3.new(0, 0, 0), shade)
			for _, item in plates[index] do if item.share < 1 then item.part.Color = shaded[index]:Lerp(colors[index], item.share) end end
		end
	end
end

return Small
