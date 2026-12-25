--!strict
--!native
-- The soft edge of the fog on the ground. The map is cut into blocks; when the view changes, only the blocks under its
-- edge are painted again, a few each frame. MapLand and MapSmallLand say how a block is painted. Presentation only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.SightConfig)
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local Geometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local Fog = require(script.Parent.MapFog)
local Ground = {}

-- Cells along a block, and along a node: the squares the view is worked out for.
local BLOCK, NODE = 16, 2
local ACROSS = BLOCK // NODE
local NONE = -1000
-- Seconds of painting a frame, at most.
local BUDGET = 0.002
-- A ruler moves this far, in map units, before the edge around them is painted again.
local STEP = 2

export type Block = { column: number, row: number, x1: number, y1: number, x2: number, y2: number, low: number, high: number }
-- `shares` has how much shows at each node of the block, row by row; nothing means the same everywhere, in `all`.
export type Painter = (index: number, block: Block, shares: { number }?, all: number) -> ()

function Ground.Start(map: any, land: Shape.Land)
	local units = Shape.CellUnits
	local across, down = math.ceil(land.columns / BLOCK), math.ceil(land.rows / BLOCK)
	local nodesAcross, nodesDown = across * ACROSS, down * ACROSS
	local size = NODE * units
	local soft = Config.Soft * map.provinceSize
	local most = Config.Land
	for _, more in Config.Castle do most = math.max(most, Config.Land + more) end
	most = most * map.provinceSize + soft / 2 + size
	local blocks: { Block } = {}
	for row = 0, down - 1 do
		for column = 0, across - 1 do
			local x, y = land.left + column * BLOCK * units, land.top + row * BLOCK * units
			table.insert(blocks, { column = column, row = row, x1 = x, y1 = y, x2 = x + BLOCK * units, y2 = y + BLOCK * units, low = NONE, high = NONE })
		end
	end
	-- What the land alone shows, for every node.
	local still = buffer.create(nodesAcross * nodesDown * 4)
	for i = 0, nodesAcross * nodesDown - 1 do buffer.writef32(still, i * 4, NONE) end

	-- How far each node near a province is from its border. Worked out once, the first time that land looks around.
	type Field = { column: number, row: number, wide: number, tall: number, away: buffer }
	local fields: { [string]: Field } = {}
	local polygons = {}
	for _, province in map.territories do polygons[province.id] = province.polygon end
	local function fieldOf(id: string, pause: () -> ()): Field
		local known = fields[id]
		if known then return known end
		local polygon = polygons[id]
		local x1, y1, x2, y2 = Geometry.PolygonBounds(polygon)
		local column, row = math.max(0, math.floor((x1 - most - land.left) / size)), math.max(0, math.floor((y1 - most - land.top) / size))
		local wide = math.min(nodesAcross, math.ceil((x2 + most - land.left) / size)) - column
		local tall = math.min(nodesDown, math.ceil((y2 + most - land.top) / size)) - row
		local away = buffer.create(wide * tall * 4)
		local count = #polygon
		for r = 0, tall - 1 do
			local y = land.top + (row + r + 0.5) * size
			for c = 0, wide - 1 do
				local x = land.left + (column + c + 0.5) * size
				local best = 1e9
				local inside = false
				local a = polygon[count]
				for index = 1, count do
					local b = polygon[index]
					local sideX, sideY = b.x - a.x, b.y - a.y
					local t = math.clamp(((x - a.x) * sideX + (y - a.y) * sideY) / (sideX * sideX + sideY * sideY), 0, 1)
					local gapX, gapY = x - a.x - t * sideX, y - a.y - t * sideY
					best = math.min(best, gapX * gapX + gapY * gapY)
					if (a.y > y) ~= (b.y > y) and x < sideX * (y - a.y) / sideY + a.x then inside = not inside end
					a = b
				end
				buffer.writef32(away, (r * wide + c) * 4, if inside then 0 else math.sqrt(best))
			end
			pause()
		end
		local made = { column = column, row = row, wide = wide, tall = tall, away = away }
		fields[id] = made
		return made
	end

	local painters: { Painter } = {}
	local waiting: { number }, isWaiting: { [number]: boolean } = {}, {}
	local first = 1
	local function mark(index: number)
		if isWaiting[index] then return end
		isWaiting[index] = true
		table.insert(waiting, index)
	end
	local function markAll() for index in blocks do mark(index) end end
	local function markAround(x: number, y: number, reach: number)
		local c1, c2 = math.max(0, math.floor((x - reach - land.left) / (BLOCK * units))), math.min(across - 1, math.floor((x + reach - land.left) / (BLOCK * units)))
		local r1, r2 = math.max(0, math.floor((y - reach - land.top) / (BLOCK * units))), math.min(down - 1, math.floor((y + reach - land.top) / (BLOCK * units)))
		for r = r1, r2 do for c = c1, c2 do mark(r * across + c + 1) end end
	end

	local drawn: { { x: number, y: number } } = {}
	local revision, working = -1, false
	local fogged = false
	local function relight()
		working = true
		revision = Fog.Revision()
		local eyes = Fog.Eyes()
		local last = os.clock()
		local function pause() if os.clock() - last > BUDGET then task.wait(); last = os.clock() end end
		if eyes then
			local lands = {}
			for _, item in eyes.lands do table.insert(lands, { field = fieldOf(item.shape.id, pause), range = item.range }) end
			local fresh = buffer.create(buffer.len(still))
			for i = 0, nodesAcross * nodesDown - 1 do buffer.writef32(fresh, i * 4, NONE) end
			for _, item in lands do
				local field, range = item.field, item.range
				for r = 0, field.tall - 1 do
					local from, to = r * field.wide * 4, ((field.row + r) * nodesAcross + field.column) * 4
					for c = 0, field.wide - 1 do
						local value = range - buffer.readf32(field.away, from + c * 4)
						if value > buffer.readf32(fresh, to + c * 4) then buffer.writef32(fresh, to + c * 4, value) end
					end
				end
				pause()
			end
			for index, block in blocks do
				local low, high, changed = math.huge, -math.huge, false
				for r = 0, ACROSS - 1 do
					local at = ((block.row * ACROSS + r) * nodesAcross + block.column * ACROSS) * 4
					for c = 0, ACROSS - 1 do
						local value = buffer.readf32(fresh, at + c * 4)
						low = math.min(low, value); high = math.max(high, value)
						if value ~= buffer.readf32(still, at + c * 4) then changed = true end
					end
				end
				block.low, block.high = low, high
				if changed then mark(index) end
				if index % 40 == 0 then pause() end
			end
			still = fresh
		end
		if (eyes ~= nil) ~= fogged then fogged = eyes ~= nil; markAll() end
		working = false
	end

	local shares: { number } = table.create(ACROSS * ACROSS, 0)
	local function paint(index: number)
		local block = blocks[index]
		local eyes = Fog.Eyes()
		local all: number? = nil
		if not fogged or not eyes then all = 1
		else
			local low, high = block.low, block.high
			local points = {}
			for _, point in eyes.points do
				local dx, dy = math.max(block.x1 - point.x, 0, point.x - block.x2), math.max(block.y1 - point.y, 0, point.y - block.y2)
				local best = eyes.reach - math.sqrt(dx * dx + dy * dy)
				if best <= math.max(low, -soft / 2) then continue end
				table.insert(points, point)
				high = math.max(high, best)
				local farX, farY = math.max(block.x2 - point.x, point.x - block.x1), math.max(block.y2 - point.y, point.y - block.y1)
				low = math.max(low, eyes.reach - math.sqrt(farX * farX + farY * farY))
			end
			if low >= soft / 2 then all = 1 elseif high <= -soft / 2 then all = 0
			else
				local reach = eyes.reach
				for r = 0, ACROSS - 1 do
					local at = ((block.row * ACROSS + r) * nodesAcross + block.column * ACROSS) * 4
					local y = block.y1 + (r + 0.5) * size
					for c = 0, ACROSS - 1 do
						local value = buffer.readf32(still, at + c * 4)
						local x = block.x1 + (c + 0.5) * size
						for _, point in points do value = math.max(value, reach - math.sqrt((x - point.x) ^ 2 + (y - point.y) ^ 2)) end
						shares[r * ACROSS + c + 1] = math.clamp(value / soft + 0.5, 0, 1)
					end
				end
			end
		end
		for _, painter in painters do painter(index, block, if all then nil else shares, all or 0) end
	end

	local api = { Blocks = blocks, Mark = mark, MarkAll = markAll }
	-- Provinces shown whole for a moment, in the fog or not: where your ruler can go while you drag them.
	api.Lit = {} :: { [number]: boolean }
	function api.SetLit(lit: { [number]: boolean })
		local same = true
		for index in lit do if not api.Lit[index] then same = false end end
		for index in api.Lit do if not lit[index] then same = false end end
		if same then return end
		api.Lit = lit
		if fogged then markAll() end
	end
	-- Everyone who paints: ground, borders. Each is told about every block that changed.
	function api.Add(painter: Painter) table.insert(painters, painter); markAll() end
	-- The block a map point is in.
	function api.BlockAt(x: number, y: number): number
		local c = math.clamp(math.floor((x - land.left) / (BLOCK * units)), 0, across - 1)
		local r = math.clamp(math.floor((y - land.top) / (BLOCK * units)), 0, down - 1)
		return r * across + c + 1
	end
	-- How much shows at a map point, from the shares a painter was given.
	function api.ShareAt(block: Block, list: { number }?, all: number, x: number, y: number): number
		if not list then return all end
		local c = math.clamp(math.floor((x - block.x1) / size), 0, ACROSS - 1)
		local r = math.clamp(math.floor((y - block.y1) / size), 0, ACROSS - 1)
		return list[r * ACROSS + c + 1]
	end
	-- Once a frame while the map shows.
	function api.Step()
		if not working and revision ~= Fog.Revision() then task.spawn(relight) end
		local eyes = Fog.Eyes()
		local points = if eyes then eyes.points else {}
		local reach = (if eyes then eyes.reach else 0) + soft / 2 + STEP
		for index = 1, math.max(#points, #drawn) do
			local now, last = points[index], drawn[index]
			if now and last and math.abs(now.x - last.x) + math.abs(now.y - last.y) < STEP then continue end
			if last then markAround(last.x, last.y, reach) end
			if now then
				markAround(now.x, now.y, reach)
				if last then last.x, last.y = now.x, now.y else drawn[index] = { x = now.x, y = now.y } end
			else
				drawn[index] = nil :: any
			end
		end
		local from = os.clock()
		while first <= #waiting do
			local index = waiting[first]
			first += 1
			isWaiting[index] = nil
			paint(index)
			if os.clock() - from > BUDGET then break end
		end
		if first > #waiting and first > 1 then table.clear(waiting); first = 1 end
	end
	return api
end

return Ground
