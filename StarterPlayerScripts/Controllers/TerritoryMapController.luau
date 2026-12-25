--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)

--[[
	Map window, names and input. MapViewLand and MapViewFlat draw the land itself. Displays server ownership; never mutates it.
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
local MapRegions = require(ReplicatedStorage.Shared.Util.MapRegions)
local Resolver = require(ReplicatedStorage.Shared.Util.ContextActionResolver)
local State = require(script.Parent.MapContextState)
local Device = require(script.Parent.DeviceController)
local CornerMap = require(script.Parent.CornerMap)
local Scope = require(script.Parent.MapScope)
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local TerritoryMapController = {}
-- Set by ArmyDrag: picking up your ruler, and pressing a badge.
TerritoryMapController.Grab = nil :: any
TerritoryMapController.PressBadge = nil :: ((Vector2) -> boolean)?
TerritoryMapController.SelectionChanged = Instance.new("BindableEvent")
-- Whatever sits on top of the map asks to be called each time the view moves, in the same frame.
-- Not an event: a handler would run after the frame is drawn, leaving its marks one frame behind the map.
local followers: { () -> () } = {}
function TerritoryMapController.Follow(callback: () -> ())
	table.insert(followers, callback)
end

local SELECT_COLOR = Color3.fromRGB(255, 214, 64)
local REGION_COLOR = Color3.fromRGB(236, 240, 245)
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
	local borderSwatch = swatch(legendItem(3, "BorderOwner", "Border: who holds it"))
	borderSwatch.BackgroundTransparency = 1
	local borderStroke = Instance.new("UIStroke"); borderStroke.Thickness = 2; borderStroke.Parent = borderSwatch
	borderSwatch.Size = UDim2.fromOffset(10, 10)
	-- The same gold ring as your crest.
	local crestSwatch = swatch(legendItem(4, "YourCrest", "You"))
	crestSwatch.BackgroundTransparency = 1; crestSwatch.Size = UDim2.fromOffset(11, 11)
	local crestRound = crestSwatch:FindFirstChildWhichIsA("UICorner") :: UICorner
	crestRound.CornerRadius = UDim.new(0.5, 0)
	local crestStroke = Instance.new("UIStroke"); crestStroke.Thickness = 2; crestStroke.Color = Theme.Colors.accentGold; crestStroke.Parent = crestSwatch
	local decision = caption("ProvinceDecision")
	decision.Position = UDim2.new(0, 8, 1, -92); decision.Size = UDim2.new(1, -16, 0, 88)
	decision.TextSize = 12; decision.Text = "Select a province to see who rules it and what you can do."
	local recenter = Instance.new("TextButton")
	recenter.Name = "RecenterMap"; recenter.Text = "Recenter"; recenter.TextSize = 11; recenter.Font = Enum.Font.Gotham
	recenter.AnchorPoint = Vector2.new(1, 0); recenter.Position = UDim2.new(1, -8, 0, 8); recenter.Size = UDim2.fromOffset(74, 28)
	recenter.ZIndex = 4; recenter:SetAttribute("BlocksMapInput", true); recenter.Parent = mapStage
	Theme.applyPrimaryButton(recenter, true)
	-- For anyone without a keyboard: the same as V.
	local findMe = recenter:Clone()
	findMe.Name = "FindMe"; findMe.Text = "Find me"; findMe.Visible = false; findMe.Parent = mapStage
	-- Caption height follows supported font/scale settings and the drawer's width.
	-- Keep this space outside the map viewport so text never becomes a map hitbox.
	local function layoutCaptions()
		local width = mapStage.AbsoluteSize.X
		if width <= 0 then return end
		local function height(label: TextLabel, inset: number, minimum: number): number
			return math.max(minimum, TextService:GetTextSize(label.Text, label.TextSize, label.Font,
				Vector2.new(math.max(1, width - inset), 100000)).Y + 4)
		end
		-- Recenter fits its text at every font size, and the key stops short of it.
		local words = TextService:GetTextSize(recenter.Text, recenter.TextSize, recenter.Font, Vector2.new(1000, 1000))
		local recenterWidth = math.ceil(words.X) + 24
		local phone = Device.IsPhone() or Device.New(gui)
		recenter.Size = UDim2.fromOffset(recenterWidth, math.max(if phone then 40 else 28, math.ceil(words.Y) + 12))
		recenter.Position = UDim2.new(1, if phone then -4 else -8, 0, if phone then 0 else 8)
		findMe.Size = recenter.Size
		findMe.Position = recenter.Position - UDim2.fromOffset(recenterWidth + 6, 0)
		local legendHeight = math.max(24, math.ceil(legendLayout.AbsoluteContentSize.Y))
		if phone then
			-- The map gets the whole window. The province text, or the key while Menu is open, lies over its bottom edge.
			local tall = height(decision, 32, 16)
			decision.Position = UDim2.new(0, 16, 1, -tall - 8); decision.Size = UDim2.new(1, -32, 0, tall)
			legend.Position = UDim2.new(0, 16, 1, -legendHeight - 10); legend.Size = UDim2.new(1, -32, 0, legendHeight)
			viewport.Position = UDim2.new(); viewport.Size = UDim2.fromScale(1, 1)
			return
		end
		legend.Position = UDim2.fromOffset(10, 10)
		-- Reserve three lines so ordinary selections never resize the map under the pointer.
		local reserved = TextService:GetTextSize("A\nA\nA", decision.TextSize, decision.Font, Vector2.new(1000, 1000)).Y + 4
		local decisionHeight = height(decision, 16, reserved)
		legend.Size = UDim2.new(1, -recenterWidth - 28 - (if findMe.Visible then recenterWidth + 6 else 0), 0, legendHeight)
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
	for _, property in { "TextSize", "FontFace" } do
		recenter:GetPropertyChangedSignal(property):Connect(layoutCaptions)
	end
	task.defer(layoutCaptions)
	local selectedValue = gui:WaitForChild("PresentationState"):WaitForChild("SelectedTerritoryId") :: StringValue

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local territoryIntent = remotes:WaitForChild("TerritoryClientEvent") :: RemoteEvent
	local territoryPush = remotes:WaitForChild("TerritoryServerEvent") :: RemoteEvent
	local hierarchyPush = remotes:WaitForChild("HierarchyServerEvent") :: RemoteEvent

	-- What belongs to one map is made in openMap and let go through this.
	local scope = Scope.New()
	local mapDef: any = nil
	local byId: { [string]: any } = {}
	local ownership: { [string]: string } = {}
	local colorIndex: { [string]: number } = {}
	local hierarchyById: { [string]: any } = {}
	local selectedId: string? = nil

	local dragging = false
	local dragMoved = false
	local dragStart: Vector2? = nil
	local turningFrom: number? = nil
	-- The map being shown: the flat one first, then the 3D land once it stands.
	local view: any
	-- Noninteractive province names use the same projection as map picking.
	local provinceLabels: { [string]: TextLabel } = {}
	local function nameLabel(t: any)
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
		label.BackgroundColor3 = Theme.Colors.panel
		label.BorderSizePixel = 0
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0.25, 0); corner.Parent = label
		label.Active = false
		label.ZIndex = 2
		label.Parent = mapStage
		scope.Add(function() label:Destroy() end)
		provinceLabels[t.id] = label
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
	-- For anything that shows whose something is: the crest, the dot beside a person.
	function TerritoryMapController.ColorOf(rulerId: string): Color3 return ownerColor(rulerId) end
	-- A darker shade of the holder's color keeps neighboring lands of one realm visibly separate.
	local function borderColor(holderId: string): Color3
		return ownerColor(holderId):Lerp(Color3.new(0, 0, 0), 0.35)
	end

	local function battleColors(id: string): (Color3, Color3)
		local ruler = rulerOf(id)
		return borderColor(id), ownerColor(if ruler then ruler.rootRulerId else id)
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
	local middles: { [string]: { x: number, y: number, width: number } } = {}
	local function landWidth(t: any): number
		local middle = middles[t.id]
		return middle.width * view.Scale(middle.x, middle.y)
	end
	-- One size for the whole map. A crowded name shifts down or up, and hides only if it would still collide.
	local function layoutNames()
		local size, mapTop = viewport.AbsoluteSize, viewport.Position.Y.Offset
		local placed: { Rect } = {}
		local base = 12
		for _, t in mapDef.territories do
			if nameWidth(provinceLabels[t.id], Theme.AppliedTextSize(12)) > landWidth(t) then base = 10; break end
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
			local middle = middles[t.id]
			local point, inFront = view.ToScreen(middle.x, middle.y)
			local px, py = point.X, point.Y
			local width = nameWidth(label, applied)
			local visible, offset = false, 0
			if inFront and Theme.Presentation.ProvinceLabelsEnabled and (width <= landWidth(t) * 1.35 or selectedId == t.id) then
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
			-- Over 3D land the name needs its own plate to stay readable.
			label.Size = if view.IsLand then UDim2.fromOffset(width + 10, applied + 5) else UDim2.fromOffset(width + 4, 24)
			label.BackgroundTransparency = if view.IsLand then 0.3 else 1
			label.TextSize = base
			label.Visible = visible
		end
		if selectedId and byId[selectedId] then place(byId[selectedId]) end
		for _, t in mapDef.territories do if t.id ~= selectedId then place(t) end end
	end

	-- Everything on top of the map follows the view from here, in order: names, building icons, then the rest.
	local placeBuildings: (() -> ())? = nil
	local cornerMap: any = nil
	local function moved()
		if not view then return end
		layoutNames()
		-- Building icons lift names clear of them, in this same frame so a name never shows in two places.
		if placeBuildings then placeBuildings() end
		if cornerMap then cornerMap.Outline(view.Corners()) end
		for _, follow in followers do follow() end
	end
	function TerritoryMapController.Project(territoryId: string): Vector2?
		local label = provinceLabels[territoryId]
		if not label then return nil end
		return mapStage.AbsolutePosition + Vector2.new(label.Position.X.Offset, label.Position.Y.Offset)
	end
	-- How far out the view is and what it looks at, for the ambience.
	function TerritoryMapController.Look(): (number?, number?, number?)
		if not view or not view.Look then return nil, nil, nil end
		return view.Look()
	end
	function TerritoryMapController.ProjectMapPoint(x: number,y: number): Vector2?
		local size = viewport.AbsoluteSize
		if size.X < 1 or size.Y < 1 then return nil end
		local point, inFront = view.ToScreen(x, y)
		return if inFront then viewport.AbsolutePosition - mapStage.AbsolutePosition + point else nil
	end
	-- Up close the buildings stand on the 3D land; their icons take over from far out and on the flat map.
	local function buildingsStand(): boolean
		return view.BuildingsStand ~= nil and view.BuildingsStand()
	end
	local function buildingAt(cursor: Vector2): (string?, string?)
		local from = cursor - viewport.AbsolutePosition
		if from.X < 0 or from.Y < 0 or from.X > viewport.AbsoluteSize.X or from.Y > viewport.AbsoluteSize.Y then return nil, nil end
		return view.BuildingAt(from)
	end
	local flat, land = nil :: any, nil :: any
	-- Names, the flat map, the corner map and building icons for the match's map. The land follows in prepare.
	local function openMap()
		mapDef = MapCatalog.Current()
		land = nil
		table.clear(byId); table.clear(provinceLabels); table.clear(middles)
		for _, t in mapDef.territories do
			byId[t.id] = t
			local x1, _, x2 = MapGeometry.PolygonBounds(t.polygon)
			local cx, cy = MapGeometry.Centroid(t.polygon)
			middles[t.id] = { x = cx, y = cy, width = x2 - x1 }
			nameLabel(t)
		end
		flat = require(script.Parent.MapViewFlat).Start(viewport, mapDef, gui, battleColors, moved, scope)
		view = flat
		cornerMap = CornerMap.Start(mapStage, viewport, gui, mapDef, function(x, y)
			dragging = false; dragStart = nil
			view.Focus(x, y)
		end, scope)
		placeBuildings = require(script.Parent.MapBuildingMarkers).Start(mapStage,mapDef,gui,TerritoryMapController.ProjectMapPoint,buildingsStand,buildingAt,scope)
	end
	openMap()
	view.Show(true)
	-- Crests ride above the 3D figures, when there are any.
	local function riderHead(rulerId: string): (Vector2?, boolean)
		if not view.RiderHead then return nil, false end
		local point, moving = view.RiderHead(rulerId)
		return if point then viewport.AbsolutePosition - mapStage.AbsolutePosition + point else nil, moving
	end
	require(script.Parent.MapRulerCrests).Start(mapStage, gui, TerritoryMapController.ProjectMapPoint, TerritoryMapController.Follow, ownerColor, riderHead)
	function TerritoryMapController.Focus(territoryId: string): boolean
		local definition = byId[territoryId]
		if not definition then return false end
		dragging = false; dragStart = nil
		view.Focus(MapGeometry.Centroid(definition.polygon))
		return true
	end
	function TerritoryMapController.Recenter()
		if gui:GetAttribute("RealmOverviewOpen") or gui:GetAttribute("VictoryOverlayOpen") then return end
		dragging = false; dragStart = nil
		view.Reset()
	end
	-- To your ruler; the flat map, which has none, shows everything instead.
	function TerritoryMapController.FindMe() if view.Follow then view.Follow() else TerritoryMapController.Recenter() end end
	recenter.Activated:Connect(function() TerritoryMapController.Recenter() end)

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

	-- While you drag your ruler: the lands in reach. The others go dark.
	local lit: { [string]: boolean }? = nil
	local function colorize()
		colorLegend()
		local looks = {}
		for _, t in mapDef.territories do
			local ownerId = ownership[t.id]
			local fill = RealmColors.Unclaimed
			local rim = Color3.fromRGB(40, 44, 50)
			local nameColor = Theme.Colors.textPrimary
			local held = ownerId ~= nil and ownerId ~= ""
			local realm: string? = nil
			if held then
				local owner = rulerOf(ownerId)
				local rootId = if owner and typeof(owner.rootRulerId) == "string" and owner.rootRulerId ~= "" then owner.rootRulerId else ownerId
				realm = rootId
				fill = ownerColor(rootId)
				rim = borderColor(ownerId)
				if view.IsLand then nameColor = RealmColors.Readable(colorIndex[rootId] or 1):Lerp(Color3.new(1, 1, 1), 0.35) end
			end
			looks[t.id] = { fill = fill, rim = rim, held = held, holder = ownerId, realm = realm, lit = if lit then lit[t.id] == true else nil }
			provinceLabels[t.id].TextColor3 = nameColor
		end
		cornerMap.Colorize(looks)
		view.Colorize(looks, selectedId, SELECT_COLOR, if selectedId then MapRegions.ForProvince(mapDef, selectedId) else nil, REGION_COLOR)
		view.Refresh()
		if selectedValue and selectedValue:IsA("StringValue") then
			selectedValue.Value = selectedId or ""
		end
	end
	function TerritoryMapController.Light(lands: { [string]: boolean }?)
		if lit == lands then return end
		lit = lands
		colorize()
	end
	-- The land under a screen point.
	function TerritoryMapController.PickAt(point: Vector2): string?
		return view.Pick(point - viewport.AbsolutePosition)
	end
	-- Moves the map by this many screen points.
	function TerritoryMapController.Slide(by: Vector2)
		local middle = viewport.AbsolutePosition + viewport.AbsoluteSize / 2
		view.BeginDrag(middle)
		view.DragTo(middle + by)
	end
	local function updateDecision()
		local ended = gui:GetAttribute("MatchEnded") == true
		local now = workspace:GetServerTimeNow()
		local context = selectedId and Resolver.Resolve(State, mapDef.territories, selectedId, player.UserId, ended, now, mapDef)
		decision.Text = if context then Resolver.SelectionText(context) else (if ended then "Match ended · Select a province to see who held it." else "Select a province to see who rules it and what you can do.")
		view.Refresh()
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
	-- Fingers on the map: one drags or taps, two zoom and turn.
	local touches: { InputObject } = {}
	local touchStart = Vector2.zero
	local touchMoved = false
	-- This press picked up your ruler instead of the map.
	local grabbed = false
	local spread, angle = 1, 0

	-- Press must start on the map surface (MapStage / MapView), not on higher panels.
	-- Drag uses inset-corrected cursor position so GuiObject vs UIS coordinates cannot cancel pan.
	gui:GetAttributeChangedSignal("RealmOverviewOpen"):Connect(function()
		if gui:GetAttribute("RealmOverviewOpen") then table.clear(touches); mapPress = false; dragging = false; dragStart = nil end
	end)
	gui:GetAttributeChangedSignal("VictoryOverlayOpen"):Connect(function()
		if gui:GetAttribute("VictoryOverlayOpen") then table.clear(touches); mapPress = false; dragging = false; dragStart = nil end
	end)
	local function tap(pos: Vector2)
		if pointerOnHigherGui(pos) then return end
		local from = pos - viewport.AbsolutePosition
		if from.X < 0 or from.Y < 0 or from.X > viewport.AbsoluteSize.X or from.Y > viewport.AbsoluteSize.Y then return end
		local badge = TerritoryMapController.PressBadge
		if badge and badge(pos) then return end
		selectedId = view.Pick(from)
		colorize()
		TerritoryMapController.SelectionChanged:Fire(selectedId, pos)
	end
	local function fingerAt(input: InputObject): Vector2 return Vector2.new(input.Position.X, input.Position.Y) end
	local function twoFingers(): (Vector2, number, number)
		local a, b = fingerAt(touches[1]), fingerAt(touches[2])
		local gap = b - a
		return (a + b) / 2, math.max(20, gap.Magnitude), math.atan2(gap.Y, gap.X)
	end
	local function beginTouch(input: InputObject)
		if table.find(touches, input) or #touches >= 2 then return end
		if gui:GetAttribute("RealmOverviewOpen") or pointerOnHigherGui(fingerAt(input)) then return end
		table.insert(touches, input)
		if #touches == 1 then
			touchMoved = false
			touchStart = fingerAt(input)
			local grab = TerritoryMapController.Grab
			grabbed = grab ~= nil and grab.Press(touchStart)
			return
		end
		if grabbed then grabbed = false; TerritoryMapController.Grab.Cancel() end
		touchMoved = true
		local middle
		middle, spread, angle = twoFingers()
		view.BeginDrag(middle)
	end
	local function moveTouch()
		if #touches == 2 then
			local middle, wide, turned = twoFingers()
			view.Pinch(wide / spread, (turned - angle + math.pi) % (2 * math.pi) - math.pi)
			spread, angle = wide, turned
			view.DragTo(middle)
			return
		end
		local now = fingerAt(touches[1])
		-- Fingers wobble more than a mouse.
		if not touchMoved and (now - touchStart).Magnitude > 10 then
			touchMoved = true
			if grabbed then TerritoryMapController.Grab.Begin(now) else view.BeginDrag(touchStart) end
		end
		if grabbed then
			if touchMoved then TerritoryMapController.Grab.Move(now) end
			return
		end
		if touchMoved then view.DragTo(now) end
	end
	local function endTouch(input: InputObject)
		local index = table.find(touches, input)
		if not index then return end
		table.remove(touches, index)
		if grabbed then
			grabbed = false
			if touchMoved then
				if input.UserInputState == Enum.UserInputState.Cancel then TerritoryMapController.Grab.Cancel() else TerritoryMapController.Grab.Drop(fingerAt(input)) end
				return
			end
		end
		if #touches == 1 then view.BeginDrag(fingerAt(touches[1]))
		elseif not touchMoved and input.UserInputState ~= Enum.UserInputState.Cancel then tap(fingerAt(input)) end
	end
	local function beginMapPress(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then beginTouch(input); return end
		local turning = input.UserInputType == Enum.UserInputType.MouseButton2
		if not turning and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if gui:GetAttribute("RealmOverviewOpen") or pointerOnHigherGui(pointerScreen()) then
			return
		end
		if turning then turningFrom = pointerScreen().X; return end
		mapPress = true
		dragging = true
		dragMoved = false
		dragStart = pointerScreen()
		local grab = TerritoryMapController.Grab
		grabbed = grab ~= nil and grab.Press(dragStart)
	end

	mapStage.InputBegan:Connect(beginMapPress)
	viewport.InputBegan:Connect(beginMapPress)

	UserInputService.InputChanged:Connect(function(input, _gameProcessed)
		if input.UserInputType == Enum.UserInputType.Touch then
			if table.find(touches, input) then moveTouch() end
		elseif turningFrom and input.UserInputType == Enum.UserInputType.MouseMovement then
			local x = pointerScreen().X
			view.Turn(x - turningFrom)
			turningFrom = x
		elseif dragging and mapPress and input.UserInputType == Enum.UserInputType.MouseMovement and dragStart then
			local now = pointerScreen()
			if not dragMoved and (now - dragStart).Magnitude > 6 then
				dragMoved = true
				if grabbed then TerritoryMapController.Grab.Begin(now) else view.BeginDrag(dragStart) end
			end
			if dragMoved then if grabbed then TerritoryMapController.Grab.Move(now) else view.DragTo(now) end end
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			-- Active MapStage marks wheel as gameProcessed. That is the map surface, not a higher panel.
			local pos = pointerScreen()
			if gui:GetAttribute("RealmOverviewOpen") or not mouseOverMap(pos) or pointerOnHigherGui(pos) then
				return
			end
			view.Zoom(if input.Position.Z > 0 then 1 else -1)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then endTouch(input); return end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then turningFrom = nil; return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local wasMapPress = mapPress
		local wasDrag = dragMoved
		mapPress = false
		dragging = false
		dragMoved = false
		if grabbed then
			grabbed = false
			if wasDrag then TerritoryMapController.Grab.Drop(pointerScreen()); return end
		end
		if not wasMapPress or wasDrag then
			return
		end
		tap(pointerScreen())
	end)
	function TerritoryMapController.Select(territoryId: string?, contextWorkflow: string?)
		if territoryId and not byId[territoryId] then return end
		selectedId = territoryId
		colorize()
		TerritoryMapController.SelectionChanged:Fire(selectedId, if territoryId then TerritoryMapController.Project(territoryId) else nil, contextWorkflow)
	end

	mapStage:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() view.Refresh() end)
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() view.Refresh() end)
	Theme.PresentationChanged.Event:Connect(function() view.Refresh() end)
	view.Refresh()

	-- The 3D land fills the screen behind every panel; the key and the province text get their own backing.
	local stroke = mapStage:FindFirstChildWhichIsA("UIStroke")
	mapStage:SetAttribute("SemanticColor", true)
	local function backing(name: string): Frame
		local frame = Instance.new("Frame")
		frame.Name = name; frame.Active = false; frame.BorderSizePixel = 0; frame.ZIndex = 2; frame.Visible = false
		frame.BackgroundColor3 = Theme.Colors.panel; frame.BackgroundTransparency = 0.25
		frame:SetAttribute("SemanticColor", true)
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 8); corner.Parent = frame
		frame.Parent = mapStage
		return frame
	end
	local keyBacking, textBacking = backing("KeyBacking"), backing("TextBacking")
	local function layoutBackings()
		if Device.IsPhone() or Device.New(gui) then
			for backed, item in { [keyBacking] = legend :: GuiObject, [textBacking] = decision :: GuiObject } do
				backed.Position = item.Position - UDim2.fromOffset(8, 5)
				backed.Size = item.Size + UDim2.fromOffset(16, 10)
			end
			return
		end
		keyBacking.Position = UDim2.new()
		keyBacking.Size = UDim2.new(1, 0, 0, viewport.Position.Y.Offset - 4)
		local height = mapStage.AbsoluteSize.Y - viewport.Position.Y.Offset - viewport.AbsoluteSize.Y - 4
		textBacking.Position = UDim2.new(0, 0, 1, -height); textBacking.Size = UDim2.new(1, 0, 0, height)
	end
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutBackings)
	for _, item in { legend :: GuiObject, decision :: GuiObject } do
		for _, property in { "Position", "Size" } do item:GetPropertyChangedSignal(property):Connect(layoutBackings) end
	end
	-- In the waiting room the map is only a view: no key, no province text and no Recenter.
	local function showKeys()
		local shown = gui:GetAttribute("WaitingRoom") ~= true
		local phone = Device.IsPhone()
		local menu = gui:GetAttribute("MenuOpen") == true
		local new = Device.New(gui)
		legend.Visible = shown and not new and (not phone or menu)
		-- What the land is stands on its card.
		decision.Visible = shown and not new and (not phone or (selectedId ~= nil and not menu))
		recenter.Visible = shown and not new
		findMe.Visible = shown and not new and view.IsLand and (phone or Device.UsesTouch())
		keyBacking.Visible = legend.Visible and (view.IsLand or phone); textBacking.Visible = decision.Visible and (view.IsLand or phone)
	end
	gui:GetAttributeChangedSignal("MenuOpen"):Connect(showKeys)
	gui:GetAttributeChangedSignal("NewPlaces"):Connect(function() showKeys(); layoutCaptions(); layoutBackings() end)
	TerritoryMapController.SelectionChanged.Event:Connect(showKeys)
	findMe.Activated:Connect(function() TerritoryMapController.FindMe() end)
	Device.Changed.Event:Connect(function()
		showKeys()
		layoutCaptions()
		layoutBackings()
	end)
	gui:GetAttributeChangedSignal("WaitingRoom"):Connect(showKeys)
	showKeys()
	local paused = false
	local function hideBackdrops()
		local art = player.PlayerGui:FindFirstChild("StrategyBackground")
		if art and art:IsA("ScreenGui") then art.Enabled = not view.IsLand and not paused end
		local fill = gui:FindFirstChild("StrategyBackground")
		if fill and fill:IsA("GuiObject") then fill.Visible = not view.IsLand and not paused end
	end
	gui.ChildAdded:Connect(function(item) if item.Name == "StrategyBackground" then hideBackdrops() end end)
	local function dress()
		dragging = false; dragStart = nil; turningFrom = nil
		mapStage.BackgroundTransparency = if view.IsLand then 1 else 0
		viewport.BackgroundTransparency = if view.IsLand then 1 else 0
		if stroke then stroke.Enabled = not view.IsLand end
		showKeys()
		layoutBackings()
		hideBackdrops()
		gui:SetAttribute("LandMap", view.IsLand)
		if not paused then view.Show(true) end
		colorize()
	end
	local function choose()
		-- Server-owned admin switch; every player sees the same map.
		local wanted = if land and workspace:GetAttribute("FlatMap") ~= true then land else flat
		if wanted == view then return end
		local last = view
		view = wanted
		last.Show(false)
		dress()
	end
	-- Puts the map away while the player stands in a room, and brings it back as it was.
	function TerritoryMapController.SetPaused(on: boolean)
		if paused == on then return end
		paused = on
		mapStage.Visible = not on
		view.Show(not on)
		hideBackdrops()
		if not on then colorize() end
	end
	local building = false
	local prepare: () -> ()
	-- A match on another map: takes the old one down and starts over with the new one.
	local function changeMap()
		-- A half-built land is finished first; prepare then comes back here.
		if building or MapCatalog.Current() == mapDef then return end
		selectedId = nil
		view.Show(false)
		scope.Clean()
		openMap()
		dress()
		TerritoryMapController.SelectionChanged:Fire(nil, nil, nil)
		task.spawn(prepare)
	end
	prepare = function()
		if not land and not building and workspace:GetAttribute("FlatMap") ~= true then
			building = true
			local ok, result = pcall(require(script.Parent.MapViewLand).Start, viewport, mapDef, gui, battleColors, moved, ownerColor, scope)
			building = false
			if ok then land = result else warn("[Territory] 3D land failed; keeping the flat map:", result) end
			if MapCatalog.Current() ~= mapDef then changeMap(); return end
		end
		choose()
	end
	-- Whether the match's own map is up, so a cover over it can go.
	function TerritoryMapController.IsReady(): boolean
		return not building and MapCatalog.Current() == mapDef
	end
	MapCatalog.OnChanged(changeMap)
	workspace:GetAttributeChangedSignal("FlatMap"):Connect(prepare)
	task.spawn(prepare)
	MatchIntent.OnChanged(function()
		selectedId = nil;ownership = {};hierarchyById = {};colorIndex = {}
		gui.PresentationState.SelectedTerritoryId.Value = ""
		dragging = false;dragStart = nil;colorize()
	end)
	MatchIntent.Send(territoryIntent, "Ready")
	print("[Territory] controller started; Ready sent")
	colorize()
	updateDecision()
end

return TerritoryMapController
