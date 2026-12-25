--!strict
--!native
-- Fog of war on this device: where the player can see right now, for everything that draws or moves over the map.
-- It hides nothing by itself. The server never sends what is out of view (SightService); this only decides how the edge
-- looks, what fades, and where the camera may go.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Geometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local Path = require(ReplicatedStorage.Shared.Util.TravelPath)
local Sight = require(ReplicatedStorage.Shared.Util.Sight)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local State = require(script.Parent.MapContextState)
local Scope = require(script.Parent.MapScope)
local Fog = {}

Fog.FadeSeconds = 0.5
-- How often each stranger on the map is looked at again.
local LOOK_SECONDS = 0.1

type Figure = { share: number, shown: boolean, own: boolean, live: boolean }
local ground: Sight.Ground? = nil
-- Nothing while there is no fog: before the match, after it, or when a tester turned it off.
local eyes: Sight.Eyes? = nil
local stale = true
local realms: { [string]: boolean } = {}
local watching: { any } = {}
local figures: { [string]: Figure } = {}
local sinceLook = 0
-- Goes up each time the land that looks around changes. What is drawn compares it to know when to start over.
local revision = 0
local lastLands = ""

function Fog.IsOn(): boolean return eyes ~= nil end
function Fog.Revision(): number return revision end
function Fog.Eyes(): Sight.Eyes? return eyes end

local function place(row: any, now: number): (number?, number?)
	if row.trip then
		local x, y = Path.At(row.trip.points, now - row.trip.startedAt)
		return x, y
	end
	local shape = ground and ground.byId[row.provinceId]
	if shape then return shape.cx, shape.cy end
	return nil, nil
end

local function rebuild()
	stale = false
	local land = ground
	local data = State.territory
	table.clear(realms); table.clear(watching)
	if not land or data.fog ~= true then
		if eyes then revision += 1 end
		eyes = nil; lastLands = ""
		return
	end
	for _, root in data.realms or {} do realms[root] = true end
	local roots, castles, lands = {}, {}, {}
	for _, ruler in State.hierarchy.rulers or {} do roots[ruler.rulerId] = ruler.rootRulerId end
	for _, row in State.buildings.provinces or {} do
		if (row.castleLevel or 0) > 0 and not (row.damage and row.damage.Castle) then castles[row.territoryId] = row.castleLevel end
	end
	local marks = {}
	for _, row in data.territories or {} do
		if row.hasOwner and realms[roots[row.ownerRulerId] or ""] then
			table.insert(lands, row.territoryId)
			table.insert(marks, row.territoryId .. (castles[row.territoryId] or 0))
		end
	end
	local points = {}
	for _, row in State.figures do
		if realms[roots[row.rulerId] or ""] then table.insert(watching, row); table.insert(points, { x = -1e5, y = -1e5 }) end
	end
	local key = table.concat(marks, ",")
	if not eyes or key ~= lastLands then revision += 1; lastLands = key end
	eyes = Sight.Eyes(land, lands, castles, points)
end

-- How far inside the view a map point is, in map units. Always in view without fog.
function Fog.At(x: number, y: number): number
	return if eyes then Sight.At(eyes, x, y) else math.huge
end
-- From 0 in the fog to 1 in full view, for a soft edge.
function Fog.Share(x: number, y: number): number
	return if eyes and ground then Sight.Share(ground, Sight.At(eyes, x, y)) else 1
end
-- Whether something whole should show here, given whether it did.
function Fog.Shown(x: number, y: number, was: boolean): boolean
	return if eyes and ground then Sight.Shown(ground, Sight.At(eyes, x, y), was) else true
end
-- How much of a ruler, army or ship shows, from 0 to 1.
function Fog.FigureShare(id: string): number
	local figure = figures[id]
	return if figure then figure.share elseif eyes then 0 else 1
end
-- One step of a fade towards showing or not.
function Fog.Fade(share: number, shown: boolean, dt: number): number
	if not Theme.Presentation.AnimationsEnabled then return if shown then 1 else 0 end
	return math.clamp(share + (if shown then dt else -dt) / Fog.FadeSeconds, 0, 1)
end

-- The nearest map point that is in view; the same point when it already is, or when nothing is.
function Fog.Nearest(x: number, y: number): (number, number)
	local now = eyes
	if not now or (#now.points == 0 and #now.lands == 0) then return x, y end
	local best, atX, atY = -math.huge, x, y
	-- A little inside, so the answer itself counts as in view.
	local reach = now.reach - 1
	for _, point in now.points do
		local away = math.sqrt((x - point.x) ^ 2 + (y - point.y) ^ 2)
		if away <= reach then return x, y end
		if reach - away > best then best = reach - away; atX, atY = point.x + (x - point.x) * reach / away, point.y + (y - point.y) * reach / away end
	end
	for _, land in now.lands do
		local shape, range = land.shape, land.range - 1
		local dx, dy = math.max(shape.x1 - x, 0, x - shape.x2), math.max(shape.y1 - y, 0, y - shape.y2)
		if range - math.sqrt(dx * dx + dy * dy) <= best then continue end
		if Geometry.PointInPolygon(x, y, shape.polygon) then return x, y end
		local nearest, nearX, nearY = math.huge, x, y
		local a = shape.polygon[#shape.polygon]
		for _, b in shape.polygon do
			local sideX, sideY = b.x - a.x, b.y - a.y
			local length = sideX * sideX + sideY * sideY
			local t = if length > 0 then math.clamp(((x - a.x) * sideX + (y - a.y) * sideY) / length, 0, 1) else 0
			local onX, onY = a.x + sideX * t, a.y + sideY * t
			local away = (x - onX) ^ 2 + (y - onY) ^ 2
			if away < nearest then nearest, nearX, nearY = away, onX, onY end
			a = b
		end
		local away = math.sqrt(nearest)
		if away <= range then return x, y end
		if range - away > best then best = range - away; atX, atY = nearX + (x - nearX) * range / away, nearY + (y - nearY) * range / away end
	end
	return atX, atY
end

-- The box around everything in view, or nothing without fog.
function Fog.Box(): (number?, number, number, number)
	local now = eyes
	if not now or (#now.points == 0 and #now.lands == 0) then return nil, 0, 0, 0 end
	local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
	for _, point in now.points do
		x1, y1 = math.min(x1, point.x - now.reach), math.min(y1, point.y - now.reach)
		x2, y2 = math.max(x2, point.x + now.reach), math.max(y2, point.y + now.reach)
	end
	for _, land in now.lands do
		x1, y1 = math.min(x1, land.shape.x1 - land.range), math.min(y1, land.shape.y1 - land.range)
		x2, y2 = math.max(x2, land.shape.x2 + land.range), math.max(y2, land.shape.y2 + land.range)
	end
	return x1, y1, x2, y2
end

local function step(dt: number)
	if stale then rebuild() end
	local now = workspace:GetServerTimeNow()
	local seen = eyes
	if seen then
		for index, row in watching do
			local x, y = place(row, now)
			if x and y then seen.points[index].x, seen.points[index].y = x, y end
		end
	end
	sinceLook += dt
	local look = sinceLook >= LOOK_SECONDS
	if look then sinceLook = 0 end
	for _, figure in figures do figure.live = false end
	for _, row in State.figures do
		local figure = figures[row.id]
		local fresh = figure == nil
		if not figure then
			figure = { share = if seen then 0 else 1, shown = seen == nil, own = false, live = true }
			figures[row.id] = figure
		end
		figure.live = true
		if not seen or not ground then figure.shown = true; figure.share = Fog.Fade(figure.share, true, dt); continue end
		if look or fresh then
			figure.own = table.find(watching, row) ~= nil
			local x, y = place(row, now)
			figure.shown = figure.own or (x ~= nil and y ~= nil and Sight.Shown(ground, Sight.At(seen, x, y), figure.shown))
		end
		-- Your own side is simply there; a stranger comes out of the fog.
		figure.share = if figure.own then 1 else Fog.Fade(figure.share, figure.shown, dt)
	end
	for id, figure in figures do if not figure.live then figures[id] = nil end end
end

-- Starts looking around on this map.
function Fog.Open(map: any, scope: Scope.Scope)
	ground = Sight.Ground(map)
	table.clear(figures)
	rebuild()
	scope.Connect(State.Changed.Event, function(system, kind)
		if kind == "Reset" or (kind == "State" and (system == "territory" or system == "hierarchy" or system == "travel" or system == "buildings")) then stale = true end
	end)
	scope.Connect(RunService.PreRender, step)
end

return Fog
