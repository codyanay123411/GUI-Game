--!strict
-- Presentation and navigation only; gameplay controllers retain their contracts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Transitions = require(ReplicatedStorage.Shared.Util.ContextTransitions)
local Map = require(script.Parent.TerritoryMapController)
local Device = require(script.Parent.DeviceController)
local Controller = {}
local started = false
local Look = require(script.Parent.ScreenLook)
local panels = { Realm = "Main", Titles = "TitlePanel", Military = "MilitaryWorkflowPanel", Economy = "EconomyPanel", Communications = "CommunicationsPanel" }
function Controller.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local map = gui:WaitForChild("MapStage") :: Frame
	local selected = "Map"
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
	local layout: () -> ()
	local function position(item: GuiObject, x: number, y: number, w: number, h: number)
		item.AnchorPoint = Vector2.zero
		item.Position = UDim2.fromOffset(x,y)
		item.Size = UDim2.fromOffset(w,h)
	end
	-- One x closes any page, always in the page's top right corner.
	local shut, setShut = Look.Act(gui, "PageClose", function() Controller.Back() end)
	shut.Visible = false
	local function gotoPanel(name: string)
		if name ~= "Map" and not panels[name] then return end
		selected = name
		gui:SetAttribute("SelectedSystem",name)
		for key, panelName in panels do
			local view = gui:FindFirstChild(panelName) :: GuiObject
			if view:IsA("CanvasGroup") then
				if key ~= name then Transitions.Hide(view, true) end
			else view.Visible = key == name end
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
		local drawerX, drawerY, drawer, drawerTall = Device.Drawer(gui)
		local open = selected ~= "Map" or gui.ContextWorkflowPanel:GetAttribute("ContextOpen") == true or gui:GetAttribute("RoomPanel") ~= nil
		-- The map fills the screen, or what an open page leaves of it.
		local mapWidth = if open then drawerX - 6 else w
		position(map,0,0,mapWidth,h)
		local room = gui:FindFirstChild("WaitingRoom")
		if room and room:IsA("GuiObject") then
			-- Waiting room, then the map, then the chat. A small screen keeps the panel and drops the map.
			local space = w-drawer-36
			local roomWidth = if gui:GetAttribute("InRoom") then math.min(w-24, 440*density)
				elseif space < 520 then space else math.clamp(space*0.5, 300*density, 440*density)
			-- In the war room it is a page like any other.
			if gui:GetAttribute("InRoom") then position(room,drawerX,drawerY,drawer,drawerTall); layer(room,20) else position(room,12,drawerY,roomWidth,drawerTall) end
			if gui:GetAttribute("WaitingRoom") then position(map,roomWidth+24,drawerY,math.max(180,space-roomWidth-12),drawerTall) end
		end
		local lobby = gui:FindFirstChild("LobbyPanel")
		if lobby and lobby:IsA("GuiObject") then
			-- The lobby, then the map. A small screen gives the lobby everything.
			local width = if w < 700 then w-24 else math.clamp(w*0.42, 360, 520*density)
			position(lobby,12,drawerY,width,drawerTall)
			position(map,width+24,drawerY,math.max(180,w-width-36),drawerTall)
		end
		for _, name in panels do
			local panel = gui:FindFirstChild(name) :: GuiObject
			-- While a phone's own keyboard is up, the panel ends above it.
			position(panel,drawerX,drawerY,drawer,math.min(drawerTall,math.max(50,Device.KeyboardTop()-drawerY-4)))
			layer(panel,20)
		end
		local military = gui.MilitaryWorkflowPanel.Content
		local function textHeight(label: TextLabel, minimum: number): number
			return math.max(minimum, TextService:GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(math.max(1, drawer - 44), 100000)).Y + 12)
		end
		shut.Visible = open
		setShut({ icon = "Close", text = "" })
		local side = math.max(40, 36*density)
		position(shut,drawerX+drawer-side-4,drawerY+4,side,side)
		layer(shut,130)
		-- What a page holds starts under its title and the x.
		for _, name in { "Main", "TitlePanel", "EconomyPanel" } do
			local body = gui[name]:FindFirstChild("Content")
			if body then local from = side - 2; body.Position = UDim2.fromOffset(0,from); body.Size = UDim2.new(1,0,1,-from) end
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
		-- Only what is said before the match screen is up.
		local toast = gui.ResultToast
		local toastWidth = math.min(520,w-16)
		toast.AnchorPoint = Vector2.new(0.5,0)
		toast.Position = UDim2.fromOffset(w/2,drawerY)
		toast.Size = UDim2.fromOffset(toastWidth,math.max(44,TextService:GetTextSize(toast.Label.Text,toast.Label.TextSize,toast.Label.Font,Vector2.new(math.max(1,toastWidth-28),100000)).Y+16))
		layer(toast,140)
		local inspect = gui:FindFirstChild("AdminInspectPanel")
		if inspect and inspect:IsA("GuiObject") then
			-- Under the top line and the line for answers, beside the cards on a computer.
			local from, top, to = gui:GetAttribute("PlaceLeft") or 8, drawerY, gui:GetAttribute("PlaceRight") or w-8
			inspect.AnchorPoint = Vector2.zero
			inspect.Position = UDim2.fromOffset(from,top)
			inspect.Size = UDim2.fromOffset(math.min(640,to-from),math.min(400,h-top-8))
			layer(inspect,160)
		end
	end
	for _, attribute in { "PlaceTop", "PlaceRight" } do gui:GetAttributeChangedSignal(attribute):Connect(function() layout() end) end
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
	Device.Changed.Event:Connect(layout)
	Theme.PresentationChanged.Event:Connect(layout)
	gui:GetAttributeChangedSignal("MilitaryContextMode"):Connect(layout)
	gui.ContextWorkflowPanel:GetAttributeChangedSignal("ContextOpen"):Connect(layout)
	for _, label in { gui.MilitaryWorkflowPanel.Content.Stats, gui.MilitaryWorkflowPanel.Content.CommitBody, gui.MilitaryWorkflowPanel.Content.CostLabel } do
		for _, property in { "Text", "TextSize", "FontFace" } do label:GetPropertyChangedSignal(property):Connect(layout) end
	end
	for _, property in { "Text", "TextSize", "FontFace" } do gui.ResultToast.Label:GetPropertyChangedSignal(property):Connect(layout) end
	for _, control in { gui.MilitaryWorkflowPanel.Content.LockButton } do control:GetPropertyChangedSignal("Visible"):Connect(layout) end

	gui.ChildAdded:Connect(function() task.defer(layout) end)
	gui.MilitaryWorkflowPanel.Content.BackButton.Activated:Connect(function()
		gotoPanel("Map")
		Map.Select(gui.PresentationState.SelectedTerritoryId.Value)
	end)
	gui:GetAttributeChangedSignal("WaitingRoom"):Connect(waitingRoom)
	gui:GetAttributeChangedSignal("RoomPanel"):Connect(function() layout() end)
	for _, attribute in { "InLobby", "InRoom" } do gui:GetAttributeChangedSignal(attribute):Connect(waitingRoom) end
	waitingRoom()
end
return Controller
