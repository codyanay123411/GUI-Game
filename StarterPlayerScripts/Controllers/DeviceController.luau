--!strict
-- Which screen layout this player uses, and the card that asks. It only changes the layout:
-- fingers, mouse and keyboard all work on every layout, at any time.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Settings = require(script.Parent.GameSettingsController)
local Device = {}
-- The layout, or what the player is holding, changed.
Device.Changed = Instance.new("BindableEvent")

local SETTING = "OathboundDevice"
local CHOICES = { "Phone", "Tablet", "Computer" }
local started = false
local overlay: Frame? = nil
local adminButton: GuiObject? = nil

-- A hint for the card. The player decides, so a wrong guess costs one press.
local function guess(): string
	if UserInputService.TouchEnabled and GuiService.ViewportDisplaySize == Enum.DisplaySize.Small then return "Phone" end
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Tablet" else "Computer"
end

-- Roblox carries this between the lobby and matches, and forgets it when the player leaves the game.
local function remembered(): string?
	local ok, value = pcall(function() return TeleportService:GetTeleportSetting(SETTING) end)
	return if ok and typeof(value) == "string" and table.find(CHOICES, value) then value else nil
end

local choice = remembered() or guess()

function Device.IsPhone(): boolean return choice == "Phone" end
-- What the player is using right now, whatever the layout.
function Device.UsesTouch(): boolean return UserInputService.PreferredInput == Enum.PreferredInput.Touch end

-- The one switch between the old and the new match screen: the attribute NewScreens on Workspace, or ;newscreens in a
-- match. Old unless it is true.
function Device.NewScreens(): boolean return workspace:GetAttribute("NewScreens") ~= false end
-- Whether the new match screen is up right now. MatchScreen sets this, with where a panel may go: PlaceLeft, PlaceTop, PlaceRight.
function Device.New(gui: ScreenGui): boolean return gui:GetAttribute("NewPlaces") == true end

function Device.Set(wanted: string)
	if not table.find(CHOICES, wanted) then return end
	choice = wanted
	pcall(function() TeleportService:SetTeleportSetting(SETTING, wanted) end)
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		playerGui.ScreenOrientation = if wanted == "Computer" then Enum.ScreenOrientation.Sensor else Enum.ScreenOrientation.LandscapeSensor
	end
	Device.Changed:Fire()
end

-- The phone's one-line bar: beside Roblox's own buttons when there is room. `below` is where the map's buttons start.
function Device.Bar(gui: ScreenGui): (number, number, number, number, number)
	local free, size = GuiService.TopbarInset, gui.AbsoluteSize
	local inset = GuiService:GetGuiInset()
	local x = math.max(0, free.Min.X - gui.AbsolutePosition.X) + 4
	-- Staff also have the admin button up there.
	if adminButton and adminButton.Visible and adminButton.AbsolutePosition.Y < 0 then
		x = math.max(x, adminButton.AbsolutePosition.X + adminButton.AbsoluteSize.X - gui.AbsolutePosition.X + 4)
	end
	local width = math.min(size.X, free.Max.X - gui.AbsolutePosition.X) - x - 4
	if inset.Y >= 32 and width >= 380 then return x, -inset.Y + math.floor((inset.Y - 30) / 2), width, 30, 4 end
	return 4, 4, size.X - 8, 30, 40
end

-- Where a side panel goes: x, y, width and height.
function Device.Drawer(gui: ScreenGui): (number, number, number, number)
	local size, density = gui.AbsoluteSize, Theme.Presentation.UIScale
	if Device.New(gui) then
		local top, right = gui:GetAttribute("PlaceTop") :: number, gui:GetAttribute("PlaceRight") :: number
		local width = if Device.IsPhone() then math.clamp(size.X * 0.4 * density, 240, 350) else math.clamp(size.X * 0.34 * density, 260, 400)
		return right - width, top, width, math.max(60, size.Y - top - (if Device.IsPhone() then 4 else 8))
	end
	if Device.IsPhone() then
		local _, _, _, _, below = Device.Bar(gui)
		local width = math.clamp(size.X * 0.4 * density, 240, 350)
		return size.X - width - 4, below, width, math.max(120, size.Y - below - 4)
	end
	local rail = (if size.X < 760 then 80 else 100) * density
	local most = math.max(180, math.min(400, size.X - rail - 200))
	local width = math.clamp(size.X * 0.34 * density, math.min(260, most), most)
	return math.max(12, size.X - width - 12), 76, width, math.max(180, size.Y - 108)
end

-- The top of the phone's own keyboard while it covers part of the screen.
function Device.KeyboardTop(): number
	-- In Studio there is no phone keyboard: the attribute TestKeyboard on Workspace says how much of the screen one would cover.
	local pretend = if RunService:IsStudio() then workspace:GetAttribute("TestKeyboard") else nil
	local camera = workspace.CurrentCamera
	if typeof(pretend) == "number" and camera and UserInputService:GetFocusedTextBox() then return camera.ViewportSize.Y - pretend - GuiService:GetGuiInset().Y end
	if not UserInputService.OnScreenKeyboardVisible then return math.huge end
	return UserInputService.OnScreenKeyboardPosition.Y - GuiService:GetGuiInset().Y
end

-- Opened from the menu, the card also holds the sound settings.
function Device.Open()
	if not overlay then return end
	overlay:SetAttribute("FromMenu", true)
	overlay.Visible = true
end

local function buildCard(gui: ScreenGui)
	local cover = Instance.new("Frame")
	cover.Name = "DevicePicker"
	cover.Active = true
	-- Reaches past the edges, so the strip behind the Roblox buttons is covered too.
	cover.Position = UDim2.fromOffset(-100, -100)
	cover.Size = UDim2.new(1, 200, 1, 200)
	cover.BorderSizePixel = 0
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BackgroundTransparency = 0.45
	cover.ZIndex = 190
	cover:SetAttribute("SemanticColor", true)
	cover:SetAttribute("BlocksMapInput", true)
	-- It scrolls when a small screen can't show all of it.
	local card = Instance.new("ScrollingFrame")
	card.Name = "Card"
	card.AutomaticCanvasSize = Enum.AutomaticSize.Y
	card.CanvasSize = UDim2.new()
	card.ScrollBarThickness = 4
	card.ScrollingDirection = Enum.ScrollingDirection.Y
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.new(1, -240, 0, 0)
	card.ZIndex = 191
	Theme.applyPanel(card)
	local most = Instance.new("UISizeConstraint")
	most.MaxSize = Vector2.new(460, math.huge)
	most.Parent = card
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do (pad :: any)[side] = UDim.new(0, 20) end
	pad.Parent = card
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 14)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = card
	local function label(name: string, words: string, role: string, order: number)
		local item = Instance.new("TextLabel")
		item.Name = name
		item.Text = words
		item.Size = UDim2.fromScale(1, 0)
		item.AutomaticSize = Enum.AutomaticSize.Y
		item.TextWrapped = true
		item.LayoutOrder = order
		item.ZIndex = 192
		Theme.applyText(item, role)
		item.TextXAlignment = Enum.TextXAlignment.Center
		item.Parent = card
	end
	label("Title", "What are you playing on?", "Heading", 1)
	label("Note", "This fits the screen to your device. Your settings change it later.", "Caption", 3)
	local row = Instance.new("Frame")
	row.Name = "Choices"
	row.BackgroundTransparency = 1
	row.LayoutOrder = 2
	row.ZIndex = 192
	row.Parent = card
	local buttons: { [string]: TextButton } = {}
	for index, name in CHOICES do
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = name
		button.ZIndex = 193
		button.Size = UDim2.new(1 / #CHOICES, -8, 1, 0)
		button.Position = UDim2.new((index - 1) / #CHOICES, 4, 0, 0)
		button.Parent = row
		button.Activated:Connect(function()
			-- In the settings the card stays, so the other rows can be set too.
			if not cover:GetAttribute("FromMenu") then cover.Visible = false end
			Device.Set(name)
		end)
		buttons[name] = button
	end
	-- How big the words are, for this player only.
	local sizes = Instance.new("Frame")
	sizes.Name = "TextSizes"
	sizes.BackgroundTransparency = 1
	sizes.LayoutOrder = 3
	sizes.ZIndex = 192
	sizes.Visible = false
	sizes.Parent = card
	local sizeButtons: { [string]: TextButton } = {}
	local SIZES = { "Small", "Normal", "Large" }
	for index, name in SIZES do
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = name .. " text"
		button.ZIndex = 193
		button.Size = UDim2.new(1 / #SIZES, -8, 1, 0)
		button.Position = UDim2.new((index - 1) / #SIZES, 4, 0, 0)
		button.Parent = sizes
		button.Activated:Connect(function() Settings.SetTextSize(name) end)
		sizeButtons[name] = button
	end
	-- Gold marks the current layout, which starts as the best guess.
	local function paint()
		row.Size = UDim2.new(1, 0, 0, math.ceil((if cover:GetAttribute("FromMenu") then 40 else 46) * Theme.Presentation.UIScale))
		for name, button in buttons do
			if name == choice then Theme.applyPrimaryButton(button, true) else Theme.applySecondaryButton(button, true) end
		end
		sizes.Size = UDim2.new(1, 0, 0, math.ceil(40 * Theme.Presentation.UIScale))
		for name, button in sizeButtons do
			if name == Settings.TextSize() then Theme.applyPrimaryButton(button, true) else Theme.applySecondaryButton(button, true) end
		end
	end
	Device.Changed.Event:Connect(paint)
	Theme.PresentationChanged.Event:Connect(paint)
	paint()
	-- The new match screen keeps the top for what waits for an answer.
	local function place()
		local new = Device.New(gui)
		local settings = cover:GetAttribute("FromMenu") == true
		sizes.Visible = settings;
		(card:FindFirstChild("Title") :: TextLabel).Text = if settings then "Settings" else "What are you playing on?"
		-- Settings hold more, so on a small screen they stand closer together.
		local tight = settings and gui.AbsoluteSize.Y < 500
		list.Padding = UDim.new(0, if tight then 5 else 14)
		for _, side in { "PaddingTop", "PaddingBottom" } do (pad :: any)[side] = UDim.new(0, if tight then 8 else 20) end
		most.MaxSize = Vector2.new(if tight then 540 else 460, math.huge)
		local room = gui.AbsoluteSize.Y - (if new then (gui:GetAttribute("PlaceTop") :: number) else 16) - 8
		card.Size = UDim2.new(1, -240, 0, math.min(room, list.AbsoluteContentSize.Y + (if tight then 16 else 40)))
		card.AnchorPoint = Vector2.new(0.5, if new then 0 else 0.5)
		card.Position = if new then UDim2.new(0.5, 0, 0, 100 + (gui:GetAttribute("PlaceTop") :: number)) else UDim2.fromScale(0.5, 0.5)
	end
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() place() end)
	cover:GetAttributeChangedSignal("FromMenu"):Connect(function() paint(); place() end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() place() end)
	for _, attribute in { "NewPlaces", "PlaceTop" } do gui:GetAttributeChangedSignal(attribute):Connect(place) end
	card.Parent = cover
	place()
	cover.Visible = remembered() == nil
	cover.Parent = gui
	overlay = cover
end

function Device.Start()
	if started then return end
	started = true
	-- Nobody walks around yet. Visiting a province turns Roblox's walking controls back on.
	GuiService.TouchControlsEnabled = false
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	if remembered() then Device.Set(choice) end
	local function refresh() Device.Changed:Fire() end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("OnScreenKeyboardPosition"):Connect(refresh)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refresh)
	if RunService:IsStudio() then
		UserInputService.TextBoxFocused:Connect(refresh)
		UserInputService.TextBoxFocusReleased:Connect(refresh)
	end
	buildCard(gui)
	-- Kohl's Admin builds its button a while after joining, and only for staff.
	local function watch(item: Instance)
		if adminButton or item.Name ~= "KADashboardButton" or not item:IsA("GuiObject") then return end
		adminButton = item
		for _, property in { "Visible", "AbsolutePosition", "AbsoluteSize" } do item:GetPropertyChangedSignal(property):Connect(refresh) end
		refresh()
	end
	task.spawn(function()
		local bar = (gui.Parent :: Instance):WaitForChild("FluxUILayerTopbar", 60)
		if not bar then return end
		bar.DescendantAdded:Connect(watch)
		for _, item in bar:GetDescendants() do watch(item) end
	end)
end

return Device
