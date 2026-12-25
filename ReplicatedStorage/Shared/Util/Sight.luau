--!strict
--!native
-- Fog of war: who sees with whom, and how far into view a place is. Pure, so the server's choice of what to send and
-- the fog a player's own device draws always agree. SightConfig has the distances.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.SightConfig)
local Geometry = require(script.Parent.MapGeometry)
local Sight = {}

export type Point = { x: number, y: number }
type Shape = { id: string, polygon: { Point }, x1: number, y1: number, x2: number, y2: number, cx: number, cy: number }
-- What a map looks like to someone looking around. `gaps` remembers the distance between two provinces.
export type Ground = { unit: number, list: { Shape }, byId: { [string]: Shape }, gaps: { [string]: { [string]: number } } }
export type Eyes = { ground: Ground, lands: { { shape: Shape, range: number } }, points: { Point }, reach: number }

local function toSegment(px: number, py: number, a: Point, b: Point): number
	local dx, dy = b.x - a.x, b.y - a.y
	local length = dx * dx + dy * dy
	local t = if length > 0 then math.clamp(((px - a.x) * dx + (py - a.y) * dy) / length, 0, 1) else 0
	return (px - a.x - t * dx) ^ 2 + (py - a.y - t * dy) ^ 2
end

local function toPolygon(px: number, py: number, polygon: { Point }): number
	if Geometry.PointInPolygon(px, py, polygon) then return 0 end
	local best = math.huge
	local a = polygon[#polygon]
	for _, b in polygon do
		best = math.min(best, toSegment(px, py, a, b))
		a = b
	end
	return math.sqrt(best)
end

function Sight.Ground(map: any): Ground
	local ground: Ground = { unit = map.provinceSize, list = {}, byId = {}, gaps = {} }
	for _, province in map.territories do
		local x1, y1, x2, y2 = Geometry.PolygonBounds(province.polygon)
		local cx, cy = Geometry.Centroid(province.polygon)
		local shape = { id = province.id, polygon = province.polygon, x1 = x1, y1 = y1, x2 = x2, y2 = y2, cx = cx, cy = cy }
		table.insert(ground.list, shape)
		ground.byId[province.id] = shape
		ground.gaps[province.id] = {}
	end
	return ground
end

-- The shortest way from anywhere in one province to anywhere in another.
local function gap(ground: Ground, a: Shape, b: Shape): number
	if a == b then return 0 end
	local known = ground.gaps[a.id][b.id]
	if known then return known end
	local best = math.huge
	for _, pair in { { a, b }, { b, a } } do
		for _, corner in pair[1].polygon do best = math.min(best, toPolygon(corner.x, corner.y, pair[2].polygon)) end
	end
	ground.gaps[a.id][b.id] = best; ground.gaps[b.id][a.id] = best
	return best
end

local function rootOf(rulers: { [string]: any }, id: string): string
	local current, steps = id, 0
	while steps < 64 do
		local ruler = rulers[current]
		if not ruler or not ruler.liegeId or ruler.liegeId == "" or not rulers[ruler.liegeId] then break end
		current = ruler.liegeId
		steps += 1
	end
	return current
end
Sight.RootOf = rootOf

local function serves(rulers: { [string]: any }, id: string, above: string): boolean
	local current, steps = id, 0
	while steps < 64 do
		if current == above then return true end
		local ruler = rulers[current]
		if not ruler or not ruler.liegeId or ruler.liegeId == "" then return false end
		current = ruler.liegeId
		steps += 1
	end
	return false
end

-- The realms this ruler sees with: their own, and the realm of every ally of theirs or of someone above them.
-- Never what those allies get from others. An alliance that is ending still counts.
function Sight.Realms(rulers: { [string]: any }, agreements: { any }, id: string): { [string]: boolean }
	local realms = { [rootOf(rulers, id)] = true }
	for _, deal in agreements do
		if not deal.alliance then continue end
		if serves(rulers, id, deal.leftRulerId) then realms[rootOf(rulers, deal.rightRulerId)] = true
		elseif serves(rulers, id, deal.rightRulerId) then realms[rootOf(rulers, deal.leftRulerId)] = true end
	end
	return realms
end

-- `castles` has the level of each province's working castle. `points` are the rulers, armies and ships that look around.
function Sight.Eyes(ground: Ground, lands: { string }, castles: { [string]: number }, points: { Point }): Eyes
	local eyes: Eyes = { ground = ground, lands = {}, points = points, reach = Config.Figure * ground.unit }
	for _, id in lands do
		local shape = ground.byId[id]
		if shape then table.insert(eyes.lands, { shape = shape, range = (Config.Land + (Config.Castle[castles[id] or 0] or 0)) * ground.unit }) end
	end
	return eyes
end

-- How far inside the view a place is, in map units: above zero is in view, below it is in the fog. Stops looking at `enough`.
function Sight.At(eyes: Eyes, x: number, y: number, enough: number?): number
	local best = -math.huge
	local stop = enough or math.huge
	for _, point in eyes.points do
		best = math.max(best, eyes.reach - math.sqrt((x - point.x) ^ 2 + (y - point.y) ^ 2))
	end
	if best >= stop then return best end
	for _, land in eyes.lands do
		local shape = land.shape
		-- Its box is never farther away than its border.
		local dx, dy = math.max(shape.x1 - x, 0, x - shape.x2), math.max(shape.y1 - y, 0, y - shape.y2)
		if land.range - math.sqrt(dx * dx + dy * dy) <= best then continue end
		best = math.max(best, land.range - toPolygon(x, y, shape.polygon))
		if best >= stop then return best end
	end
	return best
end

-- The same for the part of a province that is best in view.
function Sight.Province(eyes: Eyes, id: string, enough: number?): number
	local ground = eyes.ground
	local shape = ground.byId[id]
	local best = -math.huge
	if not shape then return best end
	local stop = enough or math.huge
	for _, land in eyes.lands do
		best = math.max(best, land.range - gap(ground, land.shape, shape))
		if best >= stop then return best end
	end
	for _, point in eyes.points do
		local dx, dy = math.max(shape.x1 - point.x, 0, point.x - shape.x2), math.max(shape.y1 - point.y, 0, point.y - shape.y2)
		if eyes.reach - math.sqrt(dx * dx + dy * dy) <= best then continue end
		best = math.max(best, eyes.reach - toPolygon(point.x, point.y, shape.polygon))
		if best >= stop then return best end
	end
	return best
end

-- How much of a place's color shows through the soft edge, from 0 to 1.
function Sight.Share(ground: Ground, strength: number): number
	local soft = Config.Soft * ground.unit
	return math.clamp(strength / soft + 0.5, 0, 1)
end

-- Whether something whole is shown, given whether it was.
function Sight.Shown(ground: Ground, strength: number, was: boolean): boolean
	return strength > (if was then -Config.Hold * ground.unit else 0)
end

return Sight
