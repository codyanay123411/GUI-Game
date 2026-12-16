--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)

--[[
	Prototype map renderer and input. Displays server ownership; never mutates it.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local MapCatalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local MapGeometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local MapTriangles = require(ReplicatedStorage.Shared.Util.MapTriangles)
local MapRegions = require(ReplicatedStorage.Shared.Util.MapRegions)
local Resolver = require(ReplicatedStorage.Shared.Util.ContextActionResolver)
local State = require(script.Parent.MapContextState)
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local TerritoryMapController = {}
TerritoryMapController.SelectionChanged = Instance.new("BindableEvent")
TerritoryMapController.CameraChanged = Instance.new("BindableEvent")

local MIN_ZOOM = 0.7
local MAX_ZOOM = 2.8
local FOV = 25
local THICK = 6
local SELECT_COLOR = Color3.fromRGB(255, 214, 64)
local REGION_COLOR = Color3.fromRGB(236, 240, 245)
local REGION_WIDTH = 5
local SEA_COLOR = Color3.fromRGB(22, 61, 78)

local started = false

local function decodeState(payload: any): any?
	if typeof(payload) == "string" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(payload)
		end)
		if ok and typeof(decoded) == "table" then
			return decoded
		end
		return nil
	elseif typeof(payload) == "table" then
		return payload
	end
	return nil
end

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

function TerritoryMapController.Start()
	if started or _G.__TerritoryMapV01Started == true then
		return
	end
	started = true
	_G.__TerritoryMapV01Started = true

	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui", 12)
	if not (gui and gui:IsA("ScreenGui")) then
		warn("[Territory] HierarchyPrototypeGui missing; map idle.")
		started = false
		_G.__TerritoryMapV01Started = nil
		return
	end

	local mapStage = gui:WaitForChild("MapStage") :: Frame
	local viewport = mapStage:FindFirstChild("MapView")
	if not (viewport and viewport:IsA("ViewportFrame")) then
		if viewport then
			viewport:Destroy()
		end
		viewport = Instance.new("ViewportFrame")
		viewport.Name = "MapView"
		-- The backdrop is the open sea, so wide windows have no empty bars beside the map.
		viewport.BackgroundColor3 = SEA_COLOR
		viewport:SetAttribute("SemanticColor", true)
		viewport.BorderSizePixel = 0
		viewport.Size = UDim2.fromScale(1, 1)
		viewport.ZIndex = 1
		viewport.Active = false
		-- Flat light: a directional light glares into the top-down camera and washes out realm colors.
		viewport.Ambient = Color3.new(1, 1, 1)
		viewport.LightColor = Color3.new(0, 0, 0)
		viewport.Parent = mapStage
	end
	viewport.Active = false
	viewport.Position = UDim2.fromOffset(0, 48)
	viewport.Size = UDim2.new(1, 0, 1, -144)
	local function caption(name: string): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name; label.Active = false; label.BackgroundTransparency = 1
		label.TextWrapped = true; label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top; label.Font = Enum.Font.Gotham
		label.TextSize = 11; label.TextColor3 = Theme.Colors.textPrimary; label.ZIndex = 3
		label.Parent = mapStage
		return label
	end
	local legend = Instance.new("Frame")
	legend.Name = "OwnershipLegend"; legend.Active = false; legend.BackgroundTransparency = 1; legend.ZIndex = 3
	legend.Position = UDim2.fromOffset(10, 10); legend.Size = UDim2.new(1, -104, 0, 24)
	legend.Parent = mapStage
	local legendLayout = Instance.new("UIListLayout")
	legendLayout.FillDirection = Enum.FillDirection.Horizontal; legendLayout.Wraps = true
	legendLayout.SortOrder = Enum.SortOrder.LayoutOrder; legendLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	legendLayout.Padding = UDim.new(0, 12); legendLayout.Parent = legend
	local function legendItem(order: number, name: string, text: string): Frame
		local item = Instance.new("Frame")
		item.Name = name; item.LayoutOrder = order; item.BackgroundTransparency = 1; item.Active = false
		item.AutomaticSize = Enum.AutomaticSize.XY; item.ZIndex = 3; item.Parent = legend
		local row = Instance.new("UIListLayout")
		row.FillDirection = Enum.FillDirection.Horizontal; row.VerticalAlignment = Enum.VerticalAlignment.Center
		row.SortOrder = Enum.SortOrder.LayoutOrder; row.Padding = UDim.new(0, 6); row.Parent = item
		local label = caption("Label")
		label.LayoutOrder = 2; label.TextSize = 12; label.TextWrapped = false
		label.AutomaticSize = Enum.AutomaticSize.XY; label.Size = UDim2.fromOffset(0, 18)
		label.TextYAlignment = Enum.TextYAlignment.Center; label.Text = text; label.Parent = item
		return item
	end
	local function swatch(item: Frame): Frame
		local chip = Instance.new("Frame")
		chip.Name = "Swatch"; chip.LayoutOrder = 1; chip.Size = UDim2.fromOffset(14, 14); chip.BorderSizePixel = 0
		chip.Active = false; chip.ZIndex = 3; chip:SetAttribute("SemanticColor", true)
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0.2, 0); corner.Parent = chip
		chip.Parent = item
		return chip
	end
	local realmSwatch = swatch(legendItem(1, "YourRealm", "Your realm"))
	local unclaimedSwatch = swatch(legendItem(2, "Unclaimed", "Unclaimed"))
	local attackCue = caption("Cue")
	attackCue.LayoutOrder = 1; attackCue.Text = "+"; attackCue.TextSize = 16; attackCue.Size = UDim2.fromOffset(14, 18)
	attackCue.TextXAlignment = Enum.TextXAlignment.Center; attackCue.TextYAlignment = Enum.TextYAlignment.Center
	attackCue.TextColor3 = Color3.fromRGB(123, 245, 174)
	attackCue.Parent = legendItem(3, "CanAttack", "Can attack")
	local borderSwatch = swatch(legendItem(4, "BorderOwner", "Border: who holds it"))
	borderSwatch.BackgroundTransparency = 1
	local borderStroke = Instance.new("UIStroke"); borderStroke.Thickness = 2; borderStroke.Parent = borderSwatch
	borderSwatch.Size = UDim2.fromOffset(10, 10)
	-- The same gold ring as your crest.
	local crestSwatch = swatch(legendItem(5, "YourCrest", "You"))
	crestSwatch.BackgroundTransparency = 1; crestSwatch.Size = UDim2.fromOffset(11, 11)
	local crestRound = crestSwatch:FindFirstChildWhichIsA("UICorner") :: UICorner
	crestRound.CornerRadius = UDim.new(0.5, 0)
	local crestStroke = Instance.new("UIStroke"); crestStroke.Thickness = 2; crestStroke.Color = Theme.Colors.accentGold; crestStroke.Parent = crestSwatch
	local decision = caption("ProvinceDecision")
	decision.Position = UDim2.new(0, 8, 1, -92); decision.Size = UDim2.new(1, -16, 0, 88)
	decision.TextSize = 12; decision.Text = "Select a province to see who rules it and what you can do."
	-- Caption height follows supported font/scale settings and the drawer's width.
	-- Keep this space outside the map viewport so text never becomes a map hitbox.
	local function layoutCaptions()
		local width = mapStage.AbsoluteSize.X
		if width <= 0 then return end
		local function height(label: TextLabel, inset: number, minimum: number): number
			return math.max(minimum, TextService:GetTextSize(label.Text, label.TextSize, label.Font,
				Vector2.new(math.max(1, width - inset), 100000)).Y + 4)
		end
		local legendHeight = math.max(24, math.ceil(legendLayout.AbsoluteContentSize.Y))
		-- Reserve three lines so ordinary selections never resize the map under the pointer.
		local reserved = TextService:GetTextSize("A\nA\nA", decision.TextSize, decision.Font, Vector2.new(1000, 1000)).Y + 4
		local decisionHeight = height(decision, 16, reserved)
		legend.Size = UDim2.new(1, -104, 0, legendHeight)
		decision.Position = UDim2.new(0, 8, 1, -decisionHeight - 4)
		decision.Size = UDim2.new(1, -16, 0, decisionHeight)
		local mapTop = legendHeight + 20
		viewport.Position = UDim2.fromOffset(0, mapTop)
		viewport.Size = UDim2.new(1, 0, 1, -mapTop - decisionHeight - 12)
	end
	mapStage:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutCaptions)
	legendLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(layoutCaptions)
	for _, property in { "Text", "TextSize", "FontFace" } do
		decision:GetPropertyChangedSignal(property):Connect(layoutCaptions)
	end
	task.defer(layoutCaptions)
	local recenter = Instance.new("TextButton")
	recenter.Name = "RecenterMap"; recenter.Text = "Recenter"; recenter.TextSize = 11; recenter.Font = Enum.Font.Gotham
	recenter.Position = UDim2.new(1, -82, 0, 8); recenter.Size = UDim2.fromOffset(74, 28)
	recenter.ZIndex = 4; recenter:SetAttribute("BlocksMapInput", true); recenter.Parent = mapStage
	Theme.applyPrimaryButton(recenter, true)
	local selectedValue = gui:WaitForChild("PresentationState"):WaitForChild("SelectedTerritoryId") :: StringValue

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local territoryIntent = remotes:WaitForChild("TerritoryClientEvent") :: RemoteEvent
	local territoryPush = remotes:WaitForChild("TerritoryServerEvent") :: RemoteEvent
	local hierarchyPush = remotes:WaitForChild("HierarchyServerEvent") :: RemoteEvent

	local mapDef = MapCatalog.GetDefault()
	local polygons = {}
	local byId = {}
	for _, t in mapDef.territories do
		byId[t.id] = t
		table.insert(polygons, t.polygon)
	end
	local minX, minY, maxX, maxY = MapGeometry.MapBounds(polygons)
	local spanX = math.max(maxX - minX, 1)
	local spanY = math.max(maxY - minY, 1)
	local midX = (minX + maxX) * 0.5
	local midY = (minY + maxY) * 0.5

	local ownership: { [string]: string } = {}
	local colorIndex: { [string]: number } = {}
	local hierarchyById: { [string]: any } = {}
	local selectedId: string? = nil

	local zoom = 1
	local lookX = midX
	local lookZ = midY
	local dragging = false
	local dragMoved = false
	local dragStart: Vector2? = nil
	local lookStart = Vector2.zero

	local world = Instance.new("WorldModel")
	world.Parent = viewport
	require(script.Parent.MapGeography).Start(world,mapDef)
	local folder = Instance.new("Folder")
	folder.Name = "Territories"
	folder.Parent = world
	local fillParts: { [string]: { WedgePart } } = {}
	local rimParts: { [string]: { WedgePart } } = {}
	local selectParts: { [string]: { WedgePart } } = {}

	for _, t in mapDef.territories do
		local selectFolder = Instance.new("Folder")
		selectFolder.Name = t.id .. "_select"
		selectFolder.Parent = folder
		local rim = Instance.new("Folder")
		rim.Name = t.id .. "_rim"
		rim.Parent = folder
		local fill = Instance.new("Folder")
		fill.Name = t.id .. "_fill"
		fill.Parent = folder
		-- Gold outline above fill/holder so selection does not replace political colors.
		selectParts[t.id] = MapTriangles.DrawRing(
			selectFolder,
			t.polygon,
			SELECT_COLOR,
			t.id .. "select",
			THICK,
			10,
			THICK * 0.75,
			true
		)
		for _, p in selectParts[t.id] do
			p.Transparency = 1
			p.Material = Enum.Material.Neon
			p.Color = SELECT_COLOR
		end
		rimParts[t.id] = MapTriangles.DrawQuad(rim, t.polygon, RealmColors.Unclaimed, t.id .. "rim", THICK, THICK * 0.2)
		fillParts[t.id] = MapTriangles.DrawQuad(
			fill,
			scaleFromCentroid(t.polygon, 0.08),
			RealmColors.Unclaimed,
			t.id .. "fill",
			THICK,
			THICK * 0.55
		)
	end

	-- The selected province's whole region. Built once, when first needed.
	-- Well above the land: at this camera distance, closer layers hide parts of each other.
	local regionOutlines: { [string]: Folder } = {}
	local shownOutline: Folder? = nil
	local function showRegion(region: MapRegions.Region?)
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
				for _, part in MapTriangles.DrawQuad(created, strip, REGION_COLOR, "Edge" .. i, THICK, THICK * 2) do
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
	viewport.CurrentCamera = camera
	-- Noninteractive province names use the same projection as map picking.
	local provinceLabels = {}
	local eligibilityLabels = {}
	for _, t in mapDef.territories do
		local label = Instance.new("TextLabel")
		label.Name = "ProvinceName_" .. t.id
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Text = t.displayName
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 12
		label.TextColor3 = Theme.Colors.textPrimary
		label.TextStrokeColor3 = Theme.Colors.mapStage
		label.TextStrokeTransparency = 0.1
		label.Active = false
		label.ZIndex = 2
		label.Parent = mapStage
		provinceLabels[t.id] = label
		local cue = caption("Eligibility_" .. t.id)
		cue.Text = "+"; cue.TextSize = 16; cue.TextColor3 = Color3.fromRGB(123, 245, 174)
		cue.TextStrokeTransparency = 0.2; cue.TextStrokeColor3 = Color3.fromRGB(15, 30, 25)
		cue.AnchorPoint = Vector2.new(0.5, 1); cue.TextXAlignment = Enum.TextXAlignment.Center
		cue.Size = UDim2.fromOffset(20, 20); cue.Visible = false
		eligibilityLabels[t.id] = cue
	end

	local function rulerOf(rulerId: string?): any?
		if not rulerId or rulerId == "" then
			return nil
		end
		return hierarchyById[rulerId]
	end

	local function ownerColor(ownerId: string): Color3
		local idx = colorIndex[ownerId]
		if typeof(idx) == "number" then
			return RealmColors.ByIndex(idx)
		end
		return RealmColors.ByIndex(1)
	end
	-- A darker shade of the holder's color keeps neighboring lands of one realm visibly separate.
	local function borderColor(holderId: string): Color3
		return ownerColor(holderId):Lerp(Color3.new(0, 0, 0), 0.35)
	end

	require(script.Parent.MapBattleEffects).Start(world,mapDef,gui,function(id)
		local ruler = rulerOf(id)
		return borderColor(id), ownerColor(if ruler then ruler.rootRulerId else id)
	end)

	local function cameraHeight(): number
		local size = viewport.AbsoluteSize
		local aspect = if size.Y > 0 then size.X / size.Y else 1
		local half = math.max(spanX / aspect, spanY) * 0.55 / zoom
		return half / math.tan(math.rad(FOV * 0.5))
	end

	local nameWidths: { [string]: number } = {}
	local function nameWidth(label: TextLabel, textSize: number): number
		local font = if label.Font == Enum.Font.Unknown then Enum.Font.GothamMedium else label.Font
		local key = label.Text .. "|" .. font.Name .. "|" .. textSize
		local width = nameWidths[key]
		if not width then
			width = TextService:GetTextSize(label.Text, textSize, font, Vector2.new(1000, 1000)).X
			nameWidths[key] = width
		end
		return width
	end
	local function landWidth(t: any, size: Vector2, halfX: number): number
		local x1, _, x2 = MapGeometry.PolygonBounds(t.polygon)
		return (x2 - x1) / (2 * halfX) * size.X
	end
	-- One size for the whole map. A crowded name shifts down or up, and hides only if it would still collide.
	local function layoutNames(size: Vector2, mapTop: number, halfX: number, halfZ: number)
		local placed: { Rect } = {}
		local base = 12
		for _, t in mapDef.territories do
			if nameWidth(provinceLabels[t.id], Theme.AppliedTextSize(12)) > landWidth(t, size, halfX) then base = 10; break end
		end
		local applied = Theme.AppliedTextSize(base)
		local function isFree(rect: Rect): boolean
			if rect.Min.X <= 0 or rect.Min.Y <= 0 or rect.Max.X >= size.X or rect.Max.Y >= size.Y then return false end
			for _, other in placed do
				if rect.Min.X < other.Max.X and rect.Max.X > other.Min.X and rect.Min.Y < other.Max.Y and rect.Max.Y > other.Min.Y then return false end
			end
			return true
		end
		local function place(t: any)
			local label = provinceLabels[t.id]
			local cx, cy = MapGeometry.Centroid(t.polygon)
			local px = (0.5 + (cx - lookX) / (2 * halfX)) * size.X
			local py = (0.5 + (cy - lookZ) / (2 * halfZ)) * size.Y
			local width = nameWidth(label, applied)
			local visible, offset = false, 0
			if Theme.Presentation.ProvinceLabelsEnabled and (width <= landWidth(t, size, halfX) * 1.35 or selectedId == t.id) then
				for _, shift in { 0, applied, -applied } do
					local rect = Rect.new(px - width / 2 - 1, py + shift - applied / 2, px + width / 2 + 1, py + shift + applied / 2)
					if isFree(rect) then
						visible, offset = true, shift
						table.insert(placed, rect)
						break
					end
				end
			end
			-- Building markers re-center names on the same event, so they read this shift too.
			label:SetAttribute("OffsetY", offset)
			label.Position = UDim2.fromOffset(px, py + mapTop + offset)
			label.Size = UDim2.fromOffset(width + 4, 24)
			label.TextSize = base
			label.Visible = visible
		end
		if selectedId and byId[selectedId] then place(byId[selectedId]) end
		for _, t in mapDef.territories do if t.id ~= selectedId then place(t) end end
	end

	local function applyCamera()
		local h = cameraHeight()
		local size = viewport.AbsoluteSize
		local mapTop = viewport.Position.Y.Offset
		local aspect = if size.Y > 0 then size.X / size.Y else 1
		local halfZ = h * math.tan(math.rad(FOV * 0.5))
		local halfX = halfZ * aspect
		local pad = 20
		local loX = minX - pad + halfX
		local hiX = maxX + pad - halfX
		if loX <= hiX then
			lookX = math.clamp(lookX, loX, hiX)
		else
			lookX = midX
		end
		local loZ = minY - pad + halfZ
		local hiZ = maxY + pad - halfZ
		if loZ <= hiZ then
			lookZ = math.clamp(lookZ, loZ, hiZ)
		else
			lookZ = midY
		end
		camera.CFrame = CFrame.lookAt(Vector3.new(lookX, h, lookZ), Vector3.new(lookX, 0, lookZ), Vector3.new(0, 0, -1))
		for _, t in mapDef.territories do
			local cx, cy = MapGeometry.Centroid(t.polygon)
			local px = (0.5 + (cx - lookX) / (2 * halfX)) * size.X
			local py = (0.5 + (cy - lookZ) / (2 * halfZ)) * size.Y
			local cue = eligibilityLabels[t.id]
			cue.Position = UDim2.fromOffset(px, py + mapTop - 8)
			cue.Visible = cue:GetAttribute("Eligible") == true and px > 10 and py > 20 and px < size.X - 10 and py < size.Y - 10
		end
		layoutNames(size, mapTop, halfX, halfZ)
		TerritoryMapController.CameraChanged:Fire()
	end
	function TerritoryMapController.Project(territoryId: string): Vector2?
		local label = provinceLabels[territoryId]
		if not label then return nil end
		return mapStage.AbsolutePosition + Vector2.new(label.Position.X.Offset, label.Position.Y.Offset)
	end
	function TerritoryMapController.ProjectMapPoint(x: number,y: number): Vector2?
		local size = viewport.AbsoluteSize
		if size.X < 1 or size.Y < 1 then return nil end
		local halfZ = cameraHeight() * math.tan(math.rad(FOV * .5))
		local halfX = halfZ * (if size.Y > 0 then size.X / size.Y else 1)
		return viewport.AbsolutePosition-mapStage.AbsolutePosition + Vector2.new((.5+(x-lookX)/(2*halfX))*size.X,(.5+(y-lookZ)/(2*halfZ))*size.Y)
	end
	require(script.Parent.MapBuildingMarkers).Start(mapStage,mapDef,gui,TerritoryMapController.ProjectMapPoint,TerritoryMapController.CameraChanged)
	require(script.Parent.MapRulerCrests).Start(mapStage, gui, TerritoryMapController.ProjectMapPoint, TerritoryMapController.CameraChanged, ownerColor)
	function TerritoryMapController.Focus(territoryId: string): boolean
		local definition = byId[territoryId]
		if not definition then return false end
		lookX, lookZ = MapGeometry.Centroid(definition.polygon)
		zoom = math.clamp(math.max(zoom, 1.6), MIN_ZOOM, MAX_ZOOM)
		dragging = false; dragStart = nil
		applyCamera()
		return true
	end
	recenter.Activated:Connect(function()
		if gui:GetAttribute("RealmOverviewOpen") or gui:GetAttribute("VictoryOverlayOpen") then return end
		zoom = 1; lookX = midX; lookZ = midY; dragging = false; dragStart = nil
		applyCamera()
	end)

	local function screenToMap(screen: Vector2): (number?, number?)
		local abs = viewport.AbsolutePosition
		local size = viewport.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return nil, nil
		end
		local u = (screen.X - abs.X) / size.X
		local v = (screen.Y - abs.Y) / size.Y
		if u < 0 or v < 0 or u > 1 or v > 1 then
			return nil, nil
		end
		local h = cameraHeight()
		local aspect = size.X / size.Y
		local halfZ = h * math.tan(math.rad(FOV * 0.5))
		local halfX = halfZ * aspect
		local mx = lookX + (u - 0.5) * 2 * halfX
		local my = lookZ + (v - 0.5) * 2 * halfZ
		return mx, my
	end

	local function hitTerritory(mx: number, my: number): string?
		for _, t in mapDef.territories do
			if MapGeometry.PointInPolygon(mx, my, t.polygon) then
				return t.id
			end
		end
		return nil
	end

	local function colorLegend()
		local me = rulerOf(tostring(player.UserId))
		for _, ruler in hierarchyById do if tonumber(ruler.userId) == player.UserId then me = ruler end end
		local item = realmSwatch.Parent :: Frame
		item.Visible = me ~= nil
		if me then
			local rootId = if typeof(me.rootRulerId) == "string" and me.rootRulerId ~= "" then me.rootRulerId else me.rulerId
			realmSwatch.BackgroundColor3 = ownerColor(rootId)
		end
		unclaimedSwatch.BackgroundColor3 = RealmColors.Unclaimed
		borderStroke.Color = if me then borderColor(me.rulerId) else Theme.Colors.textSecondary
	end

	local function colorize()
		colorLegend()
		showRegion(if selectedId then MapRegions.ForProvince(mapDef, selectedId) else nil)
		for _, t in mapDef.territories do
			local ownerId = ownership[t.id]
			local fill = RealmColors.Unclaimed
			local rim = Color3.fromRGB(40, 44, 50)
			if ownerId and ownerId ~= "" then
				local owner = rulerOf(ownerId)
				local rootId = if owner and typeof(owner.rootRulerId) == "string" and owner.rootRulerId ~= "" then owner.rootRulerId else ownerId
				fill = ownerColor(rootId)
				rim = borderColor(ownerId)
			end
			for _, p in fillParts[t.id] do
				p.Color = fill
				p.Material = Enum.Material.SmoothPlastic
			end
			for _, p in rimParts[t.id] do
				p.Color = rim
			end
			local selected = selectedId == t.id
			for _, p in selectParts[t.id] do
				p.Color = SELECT_COLOR
				p.Material = Enum.Material.Neon
				p.Transparency = if selected then 0 else 1
			end
		end
		applyCamera()
		if selectedValue and selectedValue:IsA("StringValue") then
			selectedValue.Value = selectedId or ""
		end
	end
	local function updateDecision()
		local ended = gui:GetAttribute("MatchEnded") == true
		local now = workspace:GetServerTimeNow()
		for _, definition in mapDef.territories do
			local context = Resolver.Resolve(State, mapDef.territories, definition.id, player.UserId, ended, now, mapDef)
			eligibilityLabels[definition.id]:SetAttribute("Eligible", context and (context.canDeclare == true or context.canNaval == true))
		end
		local context = selectedId and Resolver.Resolve(State, mapDef.territories, selectedId, player.UserId, ended, now, mapDef)
		decision.Text = if context then Resolver.SelectionText(context) else (if ended then "Match ended · Select a province to see who held it." else "Select a province to see who rules it and what you can do.")
		applyCamera()
	end
	State.Changed.Event:Connect(function(_, kind) if kind == "State" then updateDecision() end end)
	gui:GetAttributeChangedSignal("MatchEnded"):Connect(updateDecision)
	local decisionElapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		decisionElapsed += dt
		if decisionElapsed >= 1 then decisionElapsed = 0; updateDecision() end
	end)
	TerritoryMapController.SelectionChanged.Event:Connect(updateDecision)

	local function applyTerritoryState(data: any)
		ownership = {}
		if typeof(data.territories) == "table" then
			for _, row in data.territories do
				if typeof(row.territoryId) == "string" then
					ownership[row.territoryId] = if row.hasOwner == true then (tostring(row.ownerRulerId)) else ""
				end
			end
		end
		colorIndex = {}
		if typeof(data.rulerColors) == "table" then
			for _, row in data.rulerColors do
				if typeof(row.rulerId) == "string" and typeof(row.colorIndex) == "number" then
					colorIndex[row.rulerId] = row.colorIndex
				end
			end
		end
		print("[Territory] State received map=", tostring(data.mapId))
		colorize()
	end

	local function applyHierarchyState(data: any)
		hierarchyById = {}
		if typeof(data.rulers) == "table" then
			for _, ruler in data.rulers do
				if typeof(ruler.rulerId) == "string" then
					hierarchyById[ruler.rulerId] = ruler
				end
			end
		end
		colorize()
	end

	MatchIntent.ConnectPush(territoryPush, function(kind: any, payload: any)
		if kind == "State" then
			local data = decodeState(payload)
			if data then
				applyTerritoryState(data)
			else
				warn("[Territory] State decode failed")
			end
		end
	end)

	MatchIntent.ConnectPush(hierarchyPush, function(kind: any, payload: any)
		if kind == "State" then
			local data = decodeState(payload)
			if data then
				applyHierarchyState(data)
			end
		end
	end)

	local function pointerScreen(): Vector2
		return UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	end

	local function mouseOverMap(screen: Vector2): boolean
		local abs = mapStage.AbsolutePosition
		local size = mapStage.AbsoluteSize
		return screen.X >= abs.X and screen.Y >= abs.Y and screen.X <= abs.X + size.X and screen.Y <= abs.Y + size.Y
	end

	-- Map is the lowest input layer. Higher project GUI at this point owns the pointer.
	-- ResultToast is informational and is not treated as a blocking layer.
	-- AdminInspectPanel, EconomyPanel, MilitaryPanel, and visible Kohl command/dashboard chrome block the map.
	local function isKohlBlockingGui(obj: GuiObject): boolean
		local screenGui = obj:FindFirstAncestorWhichIsA("ScreenGui")
		if not screenGui then
			return false
		end
		local guiName = screenGui.Name
		if
			guiName ~= "FluxUILayerTopbar"
			and guiName ~= "FluxUILayerTop"
			and guiName ~= "FluxUILayerDefault"
			and guiName ~= "FluxUILayerBottom"
		then
			return false
		end
		local current: Instance? = obj
		while current and current ~= screenGui do
			if current:IsA("GuiObject") and current.Visible then
				local n = current.Name
				if n == "CommandBar" or n == "Window" or n == "Dialog" or n == "Cmdbar2" or n == "KADashboardButton" or n == "KACommandsButton" then
					return true
				end
			end
			current = current.Parent
		end
		return false
	end
	local function isMapDescendant(obj: Instance): boolean
		local current: Instance? = obj
		while current and current ~= gui do
			if current == mapStage then
				return true
			end
			current = current.Parent
		end
		return false
	end

	local function blockingPanelOf(obj: Instance): GuiObject?
		local current: Instance? = obj
		while current and current ~= gui do
			if current:IsA("GuiObject") and current:GetAttribute("BlocksMapInput") then return current end
			if current:IsA("GuiObject") and current.Parent == gui then
				local name = current.Name
				if current:GetAttribute("BlocksMapInput") or name == "VictoryOverlay" or name == "RealmOverviewOverlay" or name == "VassalageOfferOverlay" or name == "DiplomacyOfferOverlay" or name == "TitlePanel" or name == "Main" or name == "AdminInspectPanel" or name == "EconomyPanel" or name == "MilitaryWorkflowPanel" or name == "CommunicationsPanel" or name == "StrategyNavigation" or name == "StrategyTopbar" then
					return current
				end
			end
			current = current.Parent
		end
		return nil
	end

	local function pointerOnHigherGui(screen: Vector2): boolean
		local objects = player.PlayerGui:GetGuiObjectsAtPosition(screen.X, screen.Y)
		for _, obj in objects do
			if obj:IsA("GuiObject") and obj.Visible and (not isMapDescendant(obj) or obj:GetAttribute("BlocksMapInput") == true) then
				if isKohlBlockingGui(obj) then
					return true
				end
				local panel = blockingPanelOf(obj)
				if panel and panel.Visible then
					return true
				end
			end
		end
		return false
	end

	local mapPress = false

	-- Press must start on the map surface (MapStage / MapView), not on higher panels.
	-- Drag uses inset-corrected cursor position so GuiObject vs UIS coordinates cannot cancel pan.
	gui:GetAttributeChangedSignal("RealmOverviewOpen"):Connect(function()
		if gui:GetAttribute("RealmOverviewOpen") then mapPress = false; dragging = false; dragStart = nil end
	end)
	gui:GetAttributeChangedSignal("VictoryOverlayOpen"):Connect(function()
		if gui:GetAttribute("VictoryOverlayOpen") then mapPress = false; dragging = false; dragStart = nil end
	end)
	local function beginMapPress(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if gui:GetAttribute("RealmOverviewOpen") or pointerOnHigherGui(pointerScreen()) then
			return
		end
		mapPress = true
		dragging = true
		dragMoved = false
		dragStart = pointerScreen()
		lookStart = Vector2.new(lookX, lookZ)
	end

	mapStage.InputBegan:Connect(beginMapPress)
	viewport.InputBegan:Connect(beginMapPress)

	UserInputService.InputChanged:Connect(function(input, _gameProcessed)
		if dragging and mapPress and input.UserInputType == Enum.UserInputType.MouseMovement and dragStart then
			local now = pointerScreen()
			if (now - dragStart).Magnitude > 6 then
				dragMoved = true
			end
			if dragMoved then
				local size = viewport.AbsoluteSize
				if size.X < 1 or size.Y < 1 then
					return
				end
				local h = cameraHeight()
				local halfZ = h * math.tan(math.rad(FOV * 0.5))
				local halfX = halfZ * (size.X / size.Y)
				local dx = (now.X - dragStart.X) / size.X * 2 * halfX
				local dz = (now.Y - dragStart.Y) / size.Y * 2 * halfZ
				lookX = lookStart.X - dx
				lookZ = lookStart.Y - dz
				applyCamera()
			end
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			-- Active MapStage marks wheel as gameProcessed. That is the map surface, not a higher panel.
			local pos = pointerScreen()
			if gui:GetAttribute("RealmOverviewOpen") or not mouseOverMap(pos) or pointerOnHigherGui(pos) then
				return
			end
			if input.Position.Z > 0 then
				zoom = math.clamp(zoom * 1.12, MIN_ZOOM, MAX_ZOOM)
			else
				zoom = math.clamp(zoom / 1.12, MIN_ZOOM, MAX_ZOOM)
			end
			applyCamera()
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local wasMapPress = mapPress
		local wasDrag = dragMoved
		mapPress = false
		dragging = false
		dragMoved = false
		if not wasMapPress or wasDrag then
			return
		end
		local pos = pointerScreen()
		if pointerOnHigherGui(pos) then
			return
		end
		local mx, my = screenToMap(pos)
		if not mx or not my then
			return
		end
		selectedId = hitTerritory(mx, my)
		colorize()
		TerritoryMapController.SelectionChanged:Fire(selectedId, pos)
	end)
	function TerritoryMapController.Select(territoryId: string?, contextWorkflow: string?)
		if territoryId and not byId[territoryId] then return end
		selectedId = territoryId
		colorize()
		TerritoryMapController.SelectionChanged:Fire(selectedId, if territoryId then TerritoryMapController.Project(territoryId) else nil, contextWorkflow)
	end

	mapStage:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		applyCamera()
	end)

	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyCamera)
	Theme.PresentationChanged.Event:Connect(applyCamera)
	applyCamera()
	MatchIntent.OnChanged(function()
		selectedId = nil;ownership = {};hierarchyById = {};colorIndex = {}
		gui.PresentationState.SelectedTerritoryId.Value = ""
		dragging = false;dragStart = nil;colorize()
		gui.ResultToast.Visible = false
	end)
	MatchIntent.Send(territoryIntent, "Ready")
	print("[Territory] controller started; Ready sent")
	colorize()
	updateDecision()
end

return TerritoryMapController
