--!strict
-- Presentation and navigation only; gameplay controllers retain their contracts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local Bindings = require(ReplicatedStorage.Shared.Config.PresentationBindings)
local Overview = require(script.Parent.RealmOverviewController)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Transitions = require(ReplicatedStorage.Shared.Util.ContextTransitions)
local Map = require(script.Parent.TerritoryMapController)
local Device = require(script.Parent.DeviceController)
local Controller = {}
local started = false
local Widgets = require(script.Parent.PanelWidgets)
local Look = require(script.Parent.ScreenLook)
local panels = { Realm = "Main", Titles = "TitlePanel", Military = "MilitaryWorkflowPanel", Economy = "EconomyPanel", Communications = "CommunicationsPanel" }
function Controller.Start()
	if started then return end
	started = true
	Overview.Start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local nav = gui:WaitForChild("StrategyNavigation") :: ScrollingFrame
	local top = gui:WaitForChild("StrategyTopbar") :: Frame
	local hint = gui:WaitForChild("MapHint") :: TextLabel
	local map = gui:WaitForChild("MapStage") :: Frame
	local selected = "Map"
	local C = Theme.Colors
	-- Gold and Prestige are separate resources; give each its own authored-style column.
	if not top:FindFirstChild("Prestige") then
		local prestige = top.Gold:Clone()
		prestige.Name = "Prestige"
		prestige.TextColor3 = C.textPrimary
		prestige.Parent = top
	end
	for _, name in { "Gold", "Prestige", "Troops" } do top[name].RichText = true end
	local aligned = {}
	for _, name in { "Brand", "Gold", "Prestige", "Troops" } do aligned[name] = top[name].TextYAlignment end
	-- Numbers and fixed copy only; never pass player-entered text through this markup.
	local function stat(title: string, value: string, detail: string, short: string): string
		if Device.IsPhone() then
			return string.format('<b>%s  %s</b>  <font color="#%s">%s</font>', title, value, C.textSecondary:ToHex(), short)
		end
		return string.format('<b>%s  %s</b>\n<font color="#%s">%s</font>', title, value, C.textSecondary:ToHex(), detail)
	end
	local commsPanel = gui.CommunicationsPanel
	Theme.applyPanel(commsPanel)
	for _, item in commsPanel:GetDescendants() do
		if item:IsA("TextLabel") then
			Theme.applyText(item, if item.Name == "Header" then "Heading" elseif item.Name == "Status" then "Caption" else "Body")
		end
		if item:IsA("TextButton") and item.Parent == commsPanel then
			if item.Name == "SendButton" then Theme.applyPrimaryButton(item, item.Active)
			else Theme.applySecondaryButton(item, item.Active) end
		end
	end
	local buttons = {}
	local touched = false
	local layout: () -> ()
	local function position(item: GuiObject, x: number, y: number, w: number, h: number)
		item.AnchorPoint = Vector2.zero
		item.Position = UDim2.fromOffset(x,y)
		item.Size = UDim2.fromOffset(w,h)
	end
	-- On a phone the tabs live behind one button, which also closes an open panel.
	local menu = Instance.new("TextButton")
	menu.Name = "MenuButton"
	menu.Visible = false
	menu.ZIndex = 30
	menu:SetAttribute("BlocksMapInput", true)
	Theme.applySecondaryButton(menu, true)
	menu.Parent = gui
	-- One x closes any page, always in the page's top right corner.
	local shut, setShut = Look.Act(gui, "PageClose", function() Controller.Back() end)
	shut.Visible = false
	local function showMenu(open: boolean)
		gui:SetAttribute("MenuOpen", open)
		layout()
	end
	local function gotoPanel(name: string)
		if name ~= "Map" and not panels[name] then return end
		selected = name
		gui:SetAttribute("MenuOpen", false)
		gui:SetAttribute("SelectedSystem",name)
		for key, panelName in panels do
			local view = gui:FindFirstChild(panelName) :: GuiObject
			if view:IsA("CanvasGroup") then
				if key ~= name then Transitions.Hide(view, true) end
			else view.Visible = key == name end
		end
		for key, button in buttons do
			button.BackgroundColor3 = if key == name then C.action else C.well
			button.TextColor3 = if key == name then C.actionText else C.textSecondary
		end
		layout()
		if name == "Military" then Transitions.Show(gui.MilitaryWorkflowPanel, true) end
	end
	Controller.OpenSystem = function(name: string)
		if name ~= "Map" then gui:SetAttribute("RoomPanel", nil) end
		gotoPanel(name)
	end
	-- Closes what is open beside the map. Returns whether anything was.
	function Controller.Back(): boolean
		if selected ~= "Map" then
			local battle = selected == "Military"
			gotoPanel("Map")
			if battle then Map.Select(gui.PresentationState.SelectedTerritoryId.Value) end
			return true
		end
		if gui:GetAttribute("RoomPanel") then gui:SetAttribute("RoomPanel", nil); return true end
		if gui.ContextWorkflowPanel:GetAttribute("ContextOpen") ~= true then return false end
		-- Back to the province's card, like the panel's own Close.
		Map.Select(gui.PresentationState.SelectedTerritoryId.Value)
		return true
	end
	-- Before a match there is only the waiting room and its chat.
	local function waitingRoom()
		local waiting = gui:GetAttribute("WaitingRoom") == true
		-- In the war room the chat opens from its button.
		local chat = not gui:GetAttribute("InRoom")
		gotoPanel(if waiting and chat and not gui:GetAttribute("InLobby") then "Communications" else "Map")
	end
	local function layer(item: Instance, z: number)
		if item:IsA("GuiObject") then item.ZIndex = z end
		for _, child in item:GetDescendants() do
			if child:IsA("GuiObject") then child.ZIndex = z + 1 end
		end
	end
	layout = function()
		local size = gui.AbsoluteSize
		local w,h = size.X,size.Y
		if w < 1 or h < 1 then return end
		local density = Theme.Presentation.UIScale
		local phone = Device.IsPhone()
		-- MatchScreen has its own top line, Menu and notices, and the map fills the screen behind them.
		local new = Device.New(gui)
		local waiting = gui:GetAttribute("WaitingRoom") == true
		local menuOpen = gui:GetAttribute("MenuOpen") == true
		local rail = (if w < 760 then 80 else 100) * density
		local drawerX, drawerY, drawer, drawerTall = Device.Drawer(gui)
		local open = selected ~= "Map" or gui.ContextWorkflowPanel:GetAttribute("ContextOpen") == true or gui:GetAttribute("RoomPanel") ~= nil
		local left = if new then 0 elseif phone then 4 else rail + 20
		local mapWidth = if new then (if open then drawerX - 6 else w)
			elseif phone then math.max(180, (if open then drawerX - 6 else w))
			else math.max(180,w-left-12-(if open then drawer+12 else 0))
		nav.Visible = not waiting and not new and (not phone or menuOpen)
		menu.Visible = phone and not waiting and not new
		top.Visible = not waiting and not new
		menu.Text = if open or menuOpen then "Close" else "Menu"
		local barX, barY, barWidth, barHeight, below = Device.Bar(gui)
		local names = { "Map", "Realm", "Titles", "Economy", "Communications", "Players", "MatchResult", "Device", "Lobby" }
		for _, name in { "Brand", "Gold", "Prestige", "Troops" } do
			top[name].TextYAlignment = if phone then Enum.TextYAlignment.Center else aligned[name]
			top[name].TextWrapped = not phone
		end
		top.Ruler.Visible = not phone
		if buttons.Map then buttons.Map.Visible = not phone end
		if phone then
			-- One line of numbers at the very top, then the map with nothing on it but its buttons.
			position(top,barX,barY,barWidth,barHeight)
			local x = 10
			for _, item in { { "Brand", 0.27 }, { "Gold", 0.23 }, { "Prestige", 0.27 }, { "Troops", 0.23 } } do
				local width = math.floor((barWidth-12)*(item[2] :: number))
				position(top[item[1]],x,0,width-6,barHeight)
				top[item[1]].TextSize = if barWidth < 520 then 11 else 12
				x += width
			end
			position(menu,4,below,78*density,40)
			local cell, row = 104*density, 42*density
			local index = 0
			for _, name in names do
				local button = buttons[name]
				if button and button.Visible then
					button.Size = UDim2.fromOffset(cell,row)
					button.Position = UDim2.fromOffset(6+(index%2)*(cell+6),6+math.floor(index/2)*(row+6))
					index += 1
				end
			end
			local rows = math.ceil(index/2)*(row+6)+6
			nav.RequestNotice.Position = UDim2.fromOffset(6,rows)
			local needed = rows + (if nav.RequestNotice.Visible then 52 else 0)
			position(nav,4,below+46,cell*2+26,math.min(needed,h-below-100))
			nav.CanvasSize = UDim2.fromOffset(0,needed)
			layer(nav,30)
			position(map,0,below,mapWidth,h-below)
		else
			position(top,8,4,w-16,64)
			position(nav,8,76,rail,math.max(120,h-108))
			local navY = 4
			for _, name in names do
				local button = buttons[name]
				if button then
					button.Size = UDim2.new(1, -8, 0, 42 * density)
					button.Position = UDim2.fromOffset(4, navY)
					if button.Visible then navY += 42 * density + 8 end
				end
			end
			nav.RequestNotice.Position = UDim2.fromOffset(4, navY)
			nav.CanvasSize = UDim2.fromOffset(0, navY + (if nav.RequestNotice.Visible then 52 else 0))
			local columnStart = math.floor(w*0.36)
			local column = math.floor((w-16-columnStart)/3)
			for index, name in { "Gold", "Prestige", "Troops" } do
				position(top[name],columnStart+(index-1)*column,8,column-8,48)
				top[name].TextSize = if w < 760 then 12 else 14
			end
			top.Ruler.Size = UDim2.fromOffset(math.max(120,columnStart-28),22)
			position(top.Brand,16,7,top.Ruler.Size.X.Offset,22)
			top.Brand.TextSize = if w < 760 then 12 else 16
			position(map,left,76,mapWidth,math.max(160,h-108))
		end
		if new then position(map,0,0,mapWidth,h) end
		-- Before a match there is no top bar, so a short screen gives its room to the panels.
		local short = waiting and h < 500 and not new
		local above = if short then 12 else drawerY
		local tall = if short then h-24 else drawerTall
		local room = gui:FindFirstChild("WaitingRoom")
		if room and room:IsA("GuiObject") then
			-- Waiting room, then the map, then the chat. A small screen keeps the panel and drops the map.
			local space = w-drawer-36
			local roomWidth = if gui:GetAttribute("InRoom") then math.min(w-24, 440*density)
				elseif space < 520 then space else math.clamp(space*0.5, 300*density, 440*density)
			-- In the war room it is a page like any other.
			if gui:GetAttribute("InRoom") and new then position(room,drawerX,above,drawer,tall); layer(room,20) else position(room,12,above,roomWidth,tall) end
			if gui:GetAttribute("WaitingRoom") then position(map,roomWidth+24,above,math.max(180,space-roomWidth-12),tall) end
		end
		local lobby = gui:FindFirstChild("LobbyPanel")
		if lobby and lobby:IsA("GuiObject") then
			-- The lobby, then the map. A small screen gives the lobby everything.
			local width = if w < 700 then w-24 else math.clamp(w*0.42, 360, 520*density)
			position(lobby,12,above,width,tall)
			position(map,width+24,above,math.max(180,w-width-36),tall)
		end
		position(hint,left,h-26,mapWidth,20)
		-- A phone shows the tip until the first tap on the map; after that the province text goes there.
		hint.Visible = not waiting and not new and (not phone or (not touched and not menuOpen and not open))
		hint.Text = if gui:GetAttribute("MatchEnded") then "MATCH ENDED · Inspect map / Match result"
			elseif Device.UsesTouch() then "Tap land to select · Drag to move · Pinch to zoom" .. (if gui:GetAttribute("LandMap") then " · Twist to turn" else "")
			elseif gui:GetAttribute("LandMap") then "Drag or WASD: move · Scroll: zoom · Q / E: turn · V: find you" else "Drag to move · Scroll to zoom"
		hint.TextColor3 = if gui:GetAttribute("LandMap") then C.textPrimary else C.textSecondary
		hint.TextStrokeTransparency = if gui:GetAttribute("LandMap") then 0.4 else 1
		hint.TextSize = 11
		for _, name in panels do
			local panel = gui:FindFirstChild(name) :: GuiObject
			-- While a phone's own keyboard is up, the panel ends above it.
			position(panel,if short then w-drawer-12 else drawerX,above,drawer,math.min(tall,math.max(if new then 50 else 90,Device.KeyboardTop()-above-4)))
			layer(panel,20)
		end
		local military = gui.MilitaryWorkflowPanel.Content
		local function textHeight(label: TextLabel, minimum: number): number
			return math.max(minimum, TextService:GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(math.max(1, drawer - 44), 100000)).Y + 12)
		end
		shut.Visible = new and open
		setShut({ icon = "Close", text = "" })
		local side = math.max(40, 36*density)
		position(shut,drawerX+drawer-side-4,drawerY+4,side,side)
		layer(shut,130)
		-- What a page holds starts under its title and the x.
		for _, name in { "Main", "TitlePanel", "EconomyPanel" } do
			local body = gui[name]:FindFirstChild("Content")
			if body then local from = if new then side - 2 else 30; body.Position = UDim2.fromOffset(0,from); body.Size = UDim2.new(1,0,1,-from) end
		end
		position(military.Header,12,4,drawer-64,40)
		-- What you decide comes first; what there is to know stands under it.
		local recruitment, bar = military:FindFirstChild("RecruitmentBar"), military:FindFirstChild("CommitmentBar")
		local inner, press = drawer-44, math.max(40, 36*density)
		local y = side + 6
		if gui:GetAttribute("MilitaryContextMode") == "Recruit" then
			if recruitment then position(recruitment,12,y,inner,96); y += 98 end
			position(military.RecruitButton,12,y,inner,press)
			y += press + 6
			position(military.CostLabel,12,y,inner,textHeight(military.CostLabel,20))
			y += military.CostLabel.Size.Y.Offset
			local cheaper = military:FindFirstChild("CheaperButton")
			if cheaper then
				position(cheaper,12,y,inner,press)
				if cheaper.Visible then y += press + 6 end
			end
		end
		if bar then
			position(bar,12,y,inner,96)
			if bar.Visible then y += 98 end
		end
		position(military.LockButton,12,y,inner,press)
		if military.LockButton.Visible then y += press + 6 end
		position(military.CommitBody,12,y,inner,textHeight(military.CommitBody,20))
		if military.CommitBody.Text ~= "" then y += military.CommitBody.Size.Y.Offset end
		position(military.Stats,12,y,inner,textHeight(military.Stats,20))
		y += military.Stats.Size.Y.Offset
		military.BackButton.Visible = false
		military.CanvasSize = UDim2.fromOffset(0,y+4)
		for i,name in {"VassalageOfferOverlay","DiplomacyOfferOverlay"} do
			local overlay = gui:FindFirstChild(name) :: GuiObject
			overlay.AnchorPoint = Vector2.new(0.5,0.5)
			overlay.Position = UDim2.new(0.5,0,0,h/2+(if i == 1 then -93 else 93))
			overlay.Size = UDim2.fromOffset(math.min(460,w-48),172)
			if phone then
				-- Two offers stand side by side; one alone takes the middle.
				local both = gui.VassalageOfferOverlay.Visible and gui.DiplomacyOfferOverlay.Visible
				overlay.Position = UDim2.new(if both then (if i == 1 then 0.25 else 0.75) else 0.5,0,0.5,0)
				if both then overlay.Size = UDim2.fromOffset(w/2-8,172) end
			end
			layer(overlay,100+i*4)
		end
		local toast = gui.ResultToast
		toast.AnchorPoint = Vector2.new(0.5,0)
		-- Over the map's key, left of Recenter, clear of panel titles and buttons. Long notices grow down.
		-- On a phone they sit under the map's buttons.
		local corner = if phone then (gui:GetAttribute("CornerMapLeft") or 0) :: number else 0
		local room = if phone then mapWidth-16-corner else mapWidth-98
		local toastWidth = math.min(if phone then 400 else 520,room)
		toast.Position = UDim2.fromOffset(if phone then corner+(mapWidth-corner)/2 else left+8+room/2,if phone then below+46 else 76)
		toast.Size = UDim2.fromOffset(toastWidth,math.max(44,TextService:GetTextSize(toast.Label.Text,toast.Label.TextSize,toast.Label.Font,Vector2.new(math.max(1,toastWidth-28),100000)).Y+16))
		layer(toast,140)
		local inspect = gui:FindFirstChild("AdminInspectPanel")
		if inspect and inspect:IsA("GuiObject") then
			inspect.AnchorPoint = Vector2.new(0.5,0.5)
			inspect.Position = UDim2.fromScale(0.5,0.5)
			inspect.Size = UDim2.fromOffset(math.min(640,w-48),math.min(400,h-48))
			if gui:GetAttribute("NewPlaces") then
				-- Under the top line and the line for answers, beside the cards on a computer.
				local from, top, to = gui:GetAttribute("PlaceLeft") :: number, gui:GetAttribute("PlaceTop") :: number, gui:GetAttribute("PlaceRight") :: number
				inspect.AnchorPoint = Vector2.zero
				inspect.Position = UDim2.fromOffset(from,top)
				inspect.Size = UDim2.fromOffset(math.min(640,to-from),math.min(400,h-top-8))
			end
			layer(inspect,160)
		end
	end
	for _, attribute in { "LandMap", "CornerMapLeft", "NewPlaces", "PlaceTop", "PlaceRight" } do gui:GetAttributeChangedSignal(attribute):Connect(function() layout() end) end
	local device = nav.Players:Clone()
	device.Name = "Device"
	device.Text = "Device"
	device.BackgroundTransparency = 0
	device.Parent = nav
	-- Leaving takes two presses, because it gives up the player's place.
	local leave = nav.Players:Clone()
	leave.Name = "Lobby"
	leave.Text = "Lobby"
	leave.BackgroundTransparency = 0
	leave.Parent = nav
	buttons.Lobby = leave
	local sure = false
	local function styleLeave()
		leave.Text = if sure then "Leave?" else "Lobby"
		leave.BackgroundColor3 = if sure then C.danger else C.well
		leave.TextColor3 = if sure then C.dangerText else C.textSecondary
	end
	leave.Activated:Connect(function()
		if sure then MatchIntent.Send(ReplicatedStorage.Remotes.VictoryClientEvent, "Leave") end
		sure = not sure
		styleLeave()
		task.delay(4, function() sure = false;styleLeave() end)
	end)
	styleLeave()
	for _, button in nav:GetChildren() do
		if button:IsA("TextButton") and button ~= leave then
			local name = button.Name
			buttons[name] = button
			button.Activated:Connect(function()
				if name == "MatchResult" then showMenu(false); return end
				if name == "Players" then showMenu(false); Overview.SetOpen(true); return end
				if name == "Device" then showMenu(false); Device.Open(); return end
				if gui:GetAttribute("RealmOverviewOpen") then return end
				gotoPanel(if selected == name then "Map" else name)
			end)
			button.MouseEnter:Connect(function()
				if selected ~= name then button.BackgroundColor3=C.row end
			end)
			button.MouseLeave:Connect(function()
				button.BackgroundColor3 = if selected == name then C.action else C.well
			end)
		end
	end
	-- Red, so it also stands out on the gold of the open tab.
	local alert = Instance.new("TextLabel")
	alert.Name = "UnreadAlert"
	alert.AnchorPoint = Vector2.new(1, 0)
	alert.Position = UDim2.new(1, -3, 0, 3)
	alert.BackgroundColor3 = C.danger
	alert.BorderSizePixel = 0
	alert.Font = Enum.Font.GothamBold
	alert.Text = "!"
	alert.TextSize = 13
	alert.TextColor3 = C.dangerText
	alert.ZIndex = buttons.Communications.ZIndex + 1
	local alertCorner = Instance.new("UICorner")
	alertCorner.CornerRadius = UDim.new(1, 0)
	alertCorner.Parent = alert
	alert.Parent = buttons.Communications
	-- The phone's Menu button shows it too, while the tabs are hidden.
	local menuAlert = alert:Clone()
	menuAlert.ZIndex = menu.ZIndex + 1
	menuAlert.Parent = menu
	local function showAlert()
		local side = math.ceil(18 * Theme.Presentation.UIScale)
		for _, mark in { alert, menuAlert } do
			mark.Size = UDim2.fromOffset(side, side)
			mark.Visible = gui:GetAttribute("UnreadMessages") == true and (mark == alert or menu.Text == "Menu")
		end
	end
	menu:GetPropertyChangedSignal("Text"):Connect(showAlert)
	menu.Activated:Connect(function()
		if not Controller.Back() then showMenu(gui:GetAttribute("MenuOpen") ~= true) end
	end)
	Map.SelectionChanged.Event:Connect(function()
		touched = true
		showMenu(false)
	end)
	gui:GetAttributeChangedSignal("UnreadMessages"):Connect(showAlert)
	Theme.PresentationChanged.Event:Connect(showAlert)
	showAlert()
	local function summaries()
		local ended = gui:GetAttribute("MatchEnded")
		local gold, goldRate = gui:GetAttribute("PersonalGold"), gui:GetAttribute("PersonalGoldIncome")
		local prestige = gui:GetAttribute("PersonalPrestige")
		local prestigeRate = gui:GetAttribute("PrestigePerMinute") or 0
		top.Gold.Text = stat("Gold", if gold == nil then "—" else Widgets.Number(gold),
			if ended then "Income stopped" elseif goldRate == nil then "Loading…" else "+" .. Widgets.Number(goldRate) .. " per minute",
			if ended or goldRate == nil then "" else "+" .. Widgets.Number(goldRate) .. "/min")
		top.Prestige.Text = stat("Prestige", if prestige == nil then "—" else Widgets.Number(prestige),
			if ended then "Income stopped" elseif prestige == nil then "Loading…" else "+" .. Widgets.Number(prestigeRate) .. " per minute",
			if ended or prestige == nil then "" else "+" .. Widgets.Number(prestigeRate) .. "/min")
		local committed = tonumber(gui:GetAttribute("MilitaryCommitted")) or 0
		local marching = tonumber(gui:GetAttribute("MilitaryMarching")) or 0
		top.Troops.Text = stat("Troops", tostring(gui:GetAttribute("MilitaryAvailable") or "—"),
			if committed == 0 then "All ready" elseif marching == committed then marching .. " on the march"
				elseif marching > 0 then committed .. " more away" else tostring(committed) .. (if gui:GetAttribute("MilitaryPresenting") then " finishing battle" else " more in battle"),
			if committed == 0 then "" else "+" .. tostring(committed) .. (if marching > 0 then " away" else " in battle"))
		local rulerName, rulerTitle = gui:GetAttribute("RulerName"), gui:GetAttribute("RulerTitle")
		top.Ruler.Text = if ended and not rulerName then "Spectator  ·  Match ended"
			else (rulerTitle or "Ruler") .. "  ·  " .. (rulerName or "Connecting")
		local controlled = top:GetAttribute("DominationControlled")
		local provinces = (if controlled then RulerWeight.Text(controlled) else "—") .. " of " .. tostring(top:GetAttribute("DominationRequired") or "—")
		top.Brand.Text = if ended and Device.IsPhone() then "Ended  ·  " .. provinces
			elseif ended then "Final realm: " .. provinces .. " provinces"
			else provinces .. (if Device.IsPhone() then "" else " provinces to win") .. (top:GetAttribute("MatchClock") or "")

	end
	gui:GetAttributeChangedSignal("MatchEnded"):Connect(function() summaries(); layout() end)
	for _, attribute in { "DominationControlled", "DominationRequired", "MatchClock" } do top:GetAttributeChangedSignal(attribute):Connect(summaries) end
	for _, attribute in { "PersonalGold", "PersonalGoldIncome", "RulerName", "RulerTitle" } do gui:GetAttributeChangedSignal(attribute):Connect(summaries) end
	local function style(inst: Instance)
		Theme.StyleControl(inst)
		if (inst.Name == "CommitmentBar" or inst.Name == "CheaperButton") and inst:IsA("GuiObject") then
			inst:GetPropertyChangedSignal("Visible"):Connect(layout)
			task.defer(layout)
		end
	end
	for _, item in gui:GetDescendants() do style(item) end
	gui.DescendantAdded:Connect(style)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	Device.Changed.Event:Connect(function() summaries(); layout() end)
	Theme.PresentationChanged.Event:Connect(layout)
	gui:GetAttributeChangedSignal("MilitaryContextMode"):Connect(layout)
	gui.ContextWorkflowPanel:GetAttributeChangedSignal("ContextOpen"):Connect(layout)
	for _, label in { gui.MilitaryWorkflowPanel.Content.Stats, gui.MilitaryWorkflowPanel.Content.CommitBody, gui.MilitaryWorkflowPanel.Content.CostLabel } do
		for _, property in { "Text", "TextSize", "FontFace" } do label:GetPropertyChangedSignal(property):Connect(layout) end
	end
	for _, property in { "Text", "TextSize", "FontFace" } do gui.ResultToast.Label:GetPropertyChangedSignal(property):Connect(layout) end
	for _, control in { gui.MilitaryWorkflowPanel.Content.LockButton } do control:GetPropertyChangedSignal("Visible"):Connect(layout) end

	gui.ChildAdded:Connect(function() task.defer(layout) end)
	gui:GetAttributeChangedSignal("MilitaryAvailable"):Connect(summaries)
	gui:GetAttributeChangedSignal("MilitaryCommitted"):Connect(summaries)
	gui:GetAttributeChangedSignal("MilitaryMarching"):Connect(summaries)
	gui:GetAttributeChangedSignal("MilitaryPresenting"):Connect(summaries)
	gui:GetAttributeChangedSignal("PersonalPrestige"):Connect(summaries)
	gui:GetAttributeChangedSignal("PrestigePerMinute"):Connect(summaries)
	gui.MilitaryWorkflowPanel.Content.BackButton.Activated:Connect(function()
		gotoPanel("Map")
		Map.Select(gui.PresentationState.SelectedTerritoryId.Value)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.Escape and not processed and selected == "Military" then gotoPanel("Map") end
	end)
	for _, name in {"VassalageOfferOverlay","DiplomacyOfferOverlay"} do
		local overlay=gui[name]
		overlay:GetPropertyChangedSignal("Visible"):Connect(function()
			nav.RequestNotice.Visible=gui.VassalageOfferOverlay.Visible or gui.DiplomacyOfferOverlay.Visible
			layout()
		end)
	end
	nav.MatchResult:GetPropertyChangedSignal("Visible"):Connect(layout)
	local tabHeld = false
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode ~= Bindings.HoldRealmOverview or processed or UserInputService:GetFocusedTextBox()
			or gui:GetAttribute("WaitingRoom") then return end
		if Device.New(gui) then gotoPanel(if selected == "Realm" then "Map" else "Realm"); return end
		tabHeld = true
		Overview.SetOpen(true)
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Bindings.HoldRealmOverview and tabHeld then
			tabHeld = false
			Overview.SetOpen(false)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function() tabHeld = false; Overview.SetOpen(false) end)
	UserInputService.TextBoxFocused:Connect(function() if tabHeld then tabHeld = false; Overview.SetOpen(false) end end)
	gui:GetAttributeChangedSignal("WaitingRoom"):Connect(waitingRoom)
	gui:GetAttributeChangedSignal("RoomPanel"):Connect(function() layout() end)
	for _, attribute in { "InLobby", "InRoom" } do gui:GetAttributeChangedSignal(attribute):Connect(waitingRoom) end
	summaries()
	waitingRoom()
end
return Controller
