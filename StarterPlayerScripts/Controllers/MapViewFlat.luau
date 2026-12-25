--!strict
-- The original flat political map, drawn inside the map window. Kept until the Director accepts the 3D map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapGeometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local MapTriangles = require(ReplicatedStorage.Shared.Util.MapTriangles)
local MapRegions = require(ReplicatedStorage.Shared.Util.MapRegions)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Scope = require(script.Parent.MapScope)
local View = {}

local MIN_ZOOM = 0.7
local MAX_ZOOM = 2.8
local FOV = 25
local THICK = 6
local REGION_WIDTH = 5

local function scaleFromCentroid(polygon: { { x: number, y: number } }, towardCenter: number)
	local cx, cy = MapGeometry.Centroid(polygon)
	local out = {}
	for _, p in polygon do
		table.insert(out, {
			x = p.x + (cx - p.x) * towardCenter,
			y = p.y + (cy - p.y) * towardCenter,
		})
	end
	return out
end

function View.Start(viewport: ViewportFrame, mapDef: any, gui: ScreenGui, colors: (string) -> (Color3, Color3), moved: () -> (), scope: Scope.Scope)
	local polygons = {}
	for _, t in mapDef.territories do table.insert(polygons, t.polygon) end
	local minX, minY, maxX, maxY = MapGeometry.MapBounds(polygons)
	local spanX = math.max(maxX - minX, 1)
	local spanY = math.max(maxY - minY, 1)
	local midX = (minX + maxX) * 0.5
	local midY = (minY + maxY) * 0.5
	local zoom = 1
	local lookX = midX
	local lookZ = midY
	local dragStart: Vector2? = nil
	local lookStart = Vector2.zero
	local shown = false

	local world = Instance.new("WorldModel")
	world.Parent = viewport
	scope.Add(function() world:Destroy() end)
	require(script.Parent.MapGeography).Start(world, mapDef, scope)
	local folder = Instance.new("Folder")
	folder.Name = "Territories"
	folder.Parent = world
	local fillParts: { [string]: { WedgePart } } = {}
	local rimParts: { [string]: { WedgePart } } = {}
	local selectParts: { [string]: { WedgePart } } = {}
	for _, t in mapDef.territories do
		local function group(name: string): Folder
			local made = Instance.new("Folder")
			made.Name = t.id .. "_" .. name; made.Parent = folder
			return made
		end
		-- Gold outline above fill/holder so selection does not replace political colors.
		selectParts[t.id] = MapTriangles.DrawRing(group("select"), t.polygon, RealmColors.Unclaimed, t.id .. "select", THICK, 10, THICK * 0.75, true)
		for _, p in selectParts[t.id] do
			p.Transparency = 1
			p.Material = Enum.Material.Neon
		end
		rimParts[t.id] = MapTriangles.DrawQuad(group("rim"), t.polygon, RealmColors.Unclaimed, t.id .. "rim", THICK, THICK * 0.2)
		fillParts[t.id] = MapTriangles.DrawQuad(group("fill"), scaleFromCentroid(t.polygon, 0.08), RealmColors.Unclaimed, t.id .. "fill", THICK, THICK * 0.55)
	end

	-- The selected province's whole region. Built once, when first needed.
	-- Well above the land: at this camera distance, closer layers hide parts of each other.
	local regionOutlines: { [string]: Folder } = {}
	local shownOutline: Folder? = nil
	local function showRegion(region: MapRegions.Region?, color: Color3)
		local outline = if region then regionOutlines[region.id] else nil
		if region and not outline then
			local created = Instance.new("Folder")
			created.Name = region.id .. "_region"
			for i, edge in MapRegions.Outline(mapDef, region) do
				local along = Vector2.new(edge.b.x - edge.a.x, edge.b.y - edge.a.y)
				if along.Magnitude < 1e-3 then continue end
				-- Running past each end fills the corners.
				local tip = along.Unit * REGION_WIDTH * 0.4
				local side = Vector2.new(-along.Unit.Y, along.Unit.X) * REGION_WIDTH * 0.5
				local a, b = Vector2.new(edge.a.x, edge.a.y) - tip, Vector2.new(edge.b.x, edge.b.y) + tip
				local strip = {}
				for _, p in { a + side, b + side, b - side, a - side } do table.insert(strip, { x = p.X, y = p.Y }) end
				for _, part in MapTriangles.DrawQuad(created, strip, color, "Edge" .. i, THICK, THICK * 2) do
					part.Material = Enum.Material.Neon
				end
			end
			regionOutlines[region.id] = created
			outline = created
		end
		if outline == shownOutline then return end
		if shownOutline then shownOutline.Parent = nil end
		if outline then outline.Parent = folder end
		shownOutline = outline
	end

	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.Parent = viewport
	scope.Add(function() camera:Destroy() end)
	viewport.CurrentCamera = camera
	require(script.Parent.MapBattleEffects).Start(world, mapDef, gui, colors, scope)

	local function halves(): (number, number, number)
		local size = viewport.AbsoluteSize
		local aspect = if size.Y > 0 then size.X / size.Y else 1
		local halfZ = math.max(spanX / aspect, spanY) * 0.55 / zoom
		return halfZ * aspect, halfZ, halfZ / math.tan(math.rad(FOV * 0.5))
	end
	local function applyCamera()
		if not shown then return end
		local halfX, halfZ, h = halves()
		local pad = 20
		local loX, hiX = minX - pad + halfX, maxX + pad - halfX
		lookX = if loX <= hiX then math.clamp(lookX, loX, hiX) else midX
		local loZ, hiZ = minY - pad + halfZ, maxY + pad - halfZ
		lookZ = if loZ <= hiZ then math.clamp(lookZ, loZ, hiZ) else midY
		camera.CFrame = CFrame.lookAt(Vector3.new(lookX, h, lookZ), Vector3.new(lookX, 0, lookZ), Vector3.new(0, 0, -1))
		moved()
	end

	local view = { IsLand = false, Refresh = applyCamera }
	function view.ToScreen(x: number, y: number): (Vector2, boolean)
		local halfX, halfZ = halves()
		local size = viewport.AbsoluteSize
		return Vector2.new((0.5 + (x - lookX) / (2 * halfX)) * size.X, (0.5 + (y - lookZ) / (2 * halfZ)) * size.Y), true
	end
	function view.Corners(): { Vector2 }
		local halfX, halfZ = halves()
		return { Vector2.new(lookX - halfX, lookZ - halfZ), Vector2.new(lookX + halfX, lookZ - halfZ), Vector2.new(lookX + halfX, lookZ + halfZ), Vector2.new(lookX - halfX, lookZ + halfZ) }
	end
	function view.Scale(_x: number, _y: number): number
		local halfX = halves()
		return viewport.AbsoluteSize.X / (2 * halfX)
	end
	function view.Pick(point: Vector2): string?
		local size = viewport.AbsoluteSize
		if point.X < 0 or point.Y < 0 or point.X > size.X or point.Y > size.Y then return nil end
		local halfX, halfZ = halves()
		local x, y = lookX + (point.X / size.X - 0.5) * 2 * halfX, lookZ + (point.Y / size.Y - 0.5) * 2 * halfZ
		for _, t in mapDef.territories do if MapGeometry.PointInPolygon(x, y, t.polygon) then return t.id end end
		return nil
	end
	function view.Colorize(looks: { [string]: any }, selectedId: string?, selectColor: Color3, region: any, regionColor: Color3)
		showRegion(region, regionColor)
		for id, look in looks do
			local fill = if look.lit == nil then look.fill elseif look.lit then look.fill:Lerp(Color3.fromRGB(255, 226, 140), 0.45) else look.fill:Lerp(Color3.new(0, 0, 0), 0.5)
			for _, p in fillParts[id] do p.Color = fill end
			for _, p in rimParts[id] do p.Color = look.rim end
			for _, p in selectParts[id] do p.Color = selectColor; p.Transparency = if id == selectedId then 0 else 1 end
		end
	end
	local dragAt = Vector2.zero
	function view.BeginDrag(point: Vector2) dragStart = point; dragAt = point; lookStart = Vector2.new(lookX, lookZ) end
	function view.DragTo(point: Vector2)
		dragAt = point
		local size = viewport.AbsoluteSize
		if not dragStart or size.X < 1 or size.Y < 1 then return end
		local halfX, halfZ = halves()
		lookX = lookStart.X - (point.X - dragStart.X) / size.X * 2 * halfX
		lookZ = lookStart.Y - (point.Y - dragStart.Y) / size.Y * 2 * halfZ
		applyCamera()
	end
	function view.Zoom(steps: number) zoom = math.clamp(zoom * 1.12 ^ steps, MIN_ZOOM, MAX_ZOOM); applyCamera() end
	function view.Turn(_pixels: number) end
	function view.Pinch(ratio: number, _twist: number)
		view.Zoom(math.log(ratio) / math.log(1.12))
		if dragStart then view.BeginDrag(dragAt) end
	end
	function view.Focus(x: number, y: number)
		lookX, lookZ = x, y
		zoom = math.clamp(math.max(zoom, 1.6), MIN_ZOOM, MAX_ZOOM)
		dragStart = nil
		applyCamera()
	end
	function view.Reset() zoom = 1; lookX = midX; lookZ = midY; dragStart = nil; applyCamera() end
	-- Same as the 3D view's: 1 is the whole map, 0 the nearest zoom.
	function view.Look(): (number, number, number)
		return math.clamp(1 - math.log(math.max(zoom, 1)) / math.log(MAX_ZOOM), 0, 1), lookX, lookZ
	end
	function view.Show(on: boolean)
		shown = on
		world.Parent = if on then viewport else nil
		applyCamera()
	end
	return view
end

return View
