--!strict
-- The sound rows on the Device card: three sliders and Mute all, remembered between visits.
-- Testers also get the sound check, which plays every event in turn over the music it belongs with.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")
local Sounds = require(ReplicatedStorage.Shared.Util.GameSounds)
local Catalog = require(ReplicatedStorage.Shared.Config.SoundCatalog)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)

local Panel = {}
local SETTING = "OathboundSound"
local SAVE_AFTER = 1
local started = false
local player = Players.LocalPlayer
local remote: RemoteEvent
local saveToken = 0
local repaint: { () -> () } = {}

local function valid(value: any): boolean
	if typeof(value) ~= "table" then return false end
	for _, key in { "music", "effects", "interface" } do
		local n = value[key]
		if typeof(n) ~= "number" or n ~= n or n < 0 or n > 1 then return false end
	end
	return typeof(value.muted) == "boolean"
end

-- Roblox keeps this between the lobby and matches; the server keeps it between visits.
local function travelling(): any
	local ok, text = pcall(function() return TeleportService:GetTeleportSetting(SETTING) end)
	if not ok or typeof(text) ~= "string" then return nil end
	local decoded, value = pcall(HttpService.JSONDecode, HttpService, text)
	return if decoded and valid(value) then value else nil
end

local function change(levels: any)
	Sounds.SetLevels(levels)
	for _, paint in repaint do paint() end
	pcall(function() TeleportService:SetTeleportSetting(SETTING, HttpService:JSONEncode(Sounds.Levels())) end)
	saveToken += 1
	local token = saveToken
	task.delay(SAVE_AFTER, function()
		if token == saveToken then remote:FireServer("Save", Sounds.Levels()) end
	end)
end

local function text(parent: Instance, name: string, words: string, role: string): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Text = words
	label.BackgroundTransparency = 1
	label.ZIndex = 193
	Theme.applyText(label, role)
	label.Parent = parent
	return label
end

local function slider(card: Instance, key: string, words: string, order: number, preview: string?)
	local row = Instance.new("Frame")
	row.Name = "Sound" .. words
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.ZIndex = 192
	row.Parent = card
	local name = text(row, "Label", words, "Body")
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Size = UDim2.fromScale(0.26, 1)
	local value = text(row, "Value", "", "Caption")
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.fromScale(1, 0)
	value.Size = UDim2.fromScale(0.14, 1)
	-- The whole strip takes the press, not just the thin bar, so a finger can find it.
	local hit = Instance.new("TextButton")
	hit.Name = "Track"
	hit.Text = ""
	hit.AutoButtonColor = false
	hit.BackgroundTransparency = 1
	hit.Position = UDim2.fromScale(0.28, 0)
	hit.Size = UDim2.fromScale(0.56, 1)
	hit.ZIndex = 193
	hit:SetAttribute("SemanticColor", true)
	hit:SetAttribute("BlocksMapInput", true)
	hit.Parent = row
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.fromScale(0, 0.5)
	bar.Size = UDim2.new(1, 0, 0, 6)
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = Theme.Colors.row
	bar.ZIndex = 194
	bar:SetAttribute("SemanticColor", true)
	bar.Parent = hit
	local fill = bar:Clone()
	fill.Name = "Fill"
	fill.Position = UDim2.fromScale(0, 0)
	fill.AnchorPoint = Vector2.zero
	fill.BackgroundColor3 = Theme.Colors.accentGold
	fill.ZIndex = 195
	fill.Parent = bar
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.BorderSizePixel = 0
	knob.BackgroundColor3 = Theme.Colors.textPrimary
	knob.ZIndex = 196
	knob:SetAttribute("SemanticColor", true)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = knob
	knob.Parent = bar
	for _, item in { bar, fill } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = item
	end
	local function paint()
		local level = (Sounds.Levels() :: any)[key]
		fill.Size = UDim2.fromScale(level, 1)
		knob.Position = UDim2.fromScale(level, 0.5)
		value.Text = string.format("%d%%", math.round(level * 100))
		row.Size = UDim2.new(1, 0, 0, math.ceil((if (card.Parent :: any).Parent.AbsoluteSize.Y < 500 then 27 else 32) * Theme.Presentation.UIScale))
	end
	table.insert(repaint, paint)
	local dragging = false
	local function setFrom(x: number)
		local width = math.max(1, bar.AbsoluteSize.X)
		local levels = Sounds.Levels() :: any
		levels[key] = math.round(math.clamp((x - bar.AbsolutePosition.X) / width, 0, 1) * 20) / 20
		change(levels)
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		dragging = true
		setFrom(input.Position.X)
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then setFrom(input.Position.X) end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		dragging = false
		-- A sample at the new level, so the player hears what they chose.
		if preview then Sounds.Play(preview, true) end
	end)
	paint()
end

-- The sound check: every event in turn, over the music and ambience it is heard with.
type Step = { key: string?, music: string, ambience: { [string]: number }, label: string }
local function steps(): { Step }
	local list: { Step } = {}
	local calm = { Birds = 0.8, Wind = 0.3 }
	local function add(key: string?, music: string, ambience: { [string]: number }, label: string?)
		table.insert(list, { key = key, music = music, ambience = ambience, label = label or (key and Catalog.Events[key].label) or "" })
	end
	add(nil, "Calm", calm, "Music: calm, over birds")
	for _, key in { "Click", "Select", "Open", "Close", "Confirm", "Refuse", "Message", "Offer", "Notice", "RideOut", "SailOut", "BuildStart", "BuildDone", "Land" } do add(key, "Calm", calm) end
	add(nil, "Calm", { Wind = 1 }, "Ambience: zoomed far out (wind)")
	add(nil, "Calm", { Sea = 1, Wind = 0.25 }, "Ambience: over the sea")
	add(nil, "Calm", { Birds = 0.8, Village = 0.8, Wind = 0.25 }, "Ambience: over a town")
	add(nil, "War", { Battle = 0.8, Wind = 0.25 }, "Music: war, over a battle nearby")
	for _, key in { "WarDeclare", "WarOnYou", "Clash", "BattleWon", "BattleLost", "Beaten" } do add(key, "War", { Battle = 0.8, Wind = 0.25 }) end
	for _, key in { "Title", "Cheer", "Oath", "Betrayal", "PactEnded", "VoteCalled", "VoteResult" } do add(key, "Calm", calm) end
	add("MatchStart", "Calm", calm)
	add("Bell", "Calm", calm)
	add("FinalFive", "Final", { Wind = 0.4 })
	add(nil, "Final", { Wind = 0.4 }, "Music: final minutes")
	add("Victory", "Final", { Wind = 0.4 })
	add("Defeat", "Final", { Wind = 0.4 })
	return list
end

local function buildCheck(gui: ScreenGui, setOverride: (boolean) -> ()): () -> ()
	local frame = Instance.new("Frame")
	frame.Name = "SoundCheck"
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.new(0.5, 0, 1, -12)
	frame.Size = UDim2.fromOffset(420, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.Visible = false
	frame.ZIndex = 180
	frame:SetAttribute("BlocksMapInput", true)
	Theme.applyPanel(frame)
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do (pad :: any)[side] = UDim.new(0, 12) end
	pad.Parent = frame
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = frame
	local title = text(frame, "Title", "", "Heading")
	title.Size = UDim2.new(1, 0, 0, 20)
	title.LayoutOrder = 1
	title.ZIndex = 181
	local detail = text(frame, "Detail", "", "Caption")
	detail.Size = UDim2.new(1, 0, 0, 16)
	detail.LayoutOrder = 2
	detail.ZIndex = 181
	local row = Instance.new("Frame")
	row.Name = "Buttons"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 36)
	row.LayoutOrder = 3
	row.ZIndex = 181
	row.Parent = frame
	local all = steps()
	local index = 1
	local function show()
		local step = all[index]
		title.Text = string.format("%d / %d  %s", index, #all, step.label)
		local beds = {}
		for name in step.ambience do table.insert(beds, name) end
		table.sort(beds)
		detail.Text = "Music: " .. step.music .. "  ·  Ambience: " .. table.concat(beds, ", ")
			.. (if step.key and #(Catalog.Events[step.key].ids) == 0 then "  ·  Not uploaded yet" else "")
	end
	local function play()
		local step = all[index]
		Sounds.SetMusic(step.music, 1)
		Sounds.SetAmbience(step.ambience)
		if step.key then Sounds.Play(step.key, true) end
		show()
	end
	local names = { "Back", "Again", "Next", "Close" }
	for position, name in names do
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = name
		button.ZIndex = 182
		button.Size = UDim2.new(1 / #names, -6, 1, 0)
		button.Position = UDim2.new((position - 1) / #names, 3, 0, 0)
		if name == "Next" then Theme.applyPrimaryButton(button, true) else Theme.applySecondaryButton(button, true) end
		button.Parent = row
		button.Activated:Connect(function()
			if name == "Close" then
				frame.Visible = false
				setOverride(false)
				return
			end
			if name == "Back" then index = math.max(1, index - 1) elseif name == "Next" then index = math.min(#all, index + 1) end
			play()
		end)
	end
	frame.Parent = gui
	return function()
		index = 1
		setOverride(true)
		frame.Visible = true
		play()
	end
end

function Panel.Start(setOverride: (boolean) -> ())
	if started then return end
	started = true
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local cover = gui:WaitForChild("DevicePicker") :: Frame
	local card = cover:WaitForChild("Card") :: ScrollingFrame
	local note = card:FindFirstChild("Note") :: GuiObject?
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SoundLevelsEvent") :: RemoteEvent
	local early = travelling()
	if early then Sounds.SetLevels(early) end
	slider(card, "music", "Music", 4, nil)
	slider(card, "effects", "Effects", 5, "Land")
	slider(card, "interface", "Interface", 6, "Click")
	local buttons = Instance.new("Frame")
	buttons.Name = "SoundButtons"
	buttons.BackgroundTransparency = 1
	buttons.LayoutOrder = 7
	buttons.ZIndex = 192
	buttons.Parent = card
	local made: { [string]: TextButton } = {}
	for _, name in { "Mute", "Check", "Done" } do
		local button = Instance.new("TextButton")
		button.Name = name
		button.ZIndex = 193
		button.Parent = buttons
		made[name] = button
	end
	made.Done.Text = "Done"
	made.Check.Text = "Sound check"
	local tester = false
	local openCheck = buildCheck(gui, setOverride)
	local function paint()
		local levels = Sounds.Levels()
		made.Mute.Text = if levels.muted then "Sound off" else "Mute all"
		if levels.muted then Theme.applyPrimaryButton(made.Mute, true) else Theme.applySecondaryButton(made.Mute, true) end
		Theme.applySecondaryButton(made.Check, true)
		Theme.applyPrimaryButton(made.Done, true)
		made.Check.Visible = tester
		local shown = { made.Mute }
		if tester then table.insert(shown, made.Check) end
		table.insert(shown, made.Done)
		for position, button in shown do
			button.Size = UDim2.new(1 / #shown, -6, 1, 0)
			button.Position = UDim2.new((position - 1) / #shown, 3, 0, 0)
		end
		buttons.Size = UDim2.new(1, 0, 0, math.ceil((if gui.AbsoluteSize.Y < 500 then 36 else 40) * Theme.Presentation.UIScale))
	end
	table.insert(repaint, paint)
	made.Mute.Activated:Connect(function()
		local levels = Sounds.Levels()
		levels.muted = not levels.muted
		change(levels)
	end)
	made.Done.Activated:Connect(function() cover.Visible = false end)
	made.Check.Activated:Connect(function()
		cover.Visible = false
		openCheck()
	end)
	-- The sound rows show when the card is opened from the menu, not on the first "What are you playing on?".
	local function placement()
		local fromMenu = cover:GetAttribute("FromMenu") == true
		for _, child in card:GetChildren() do
			if child:IsA("GuiObject") and (child.Name:sub(1, 5) == "Sound") then child.Visible = fromMenu end
		end
		if note then note.Visible = not fromMenu end
	end
	cover:GetAttributeChangedSignal("FromMenu"):Connect(placement)
	cover:GetPropertyChangedSignal("Visible"):Connect(function()
		if not cover.Visible then cover:SetAttribute("FromMenu", false) end
	end)
	Theme.PresentationChanged.Event:Connect(function() for _, item in repaint do item() end end)
	remote.OnClientEvent:Connect(function(kind, saved, isTester)
		if kind ~= "State" then return end
		tester = isTester == true
		-- Within one visit the copy Roblox carried along is newer than the saved one.
		if not travelling() and valid(saved) then Sounds.SetLevels(saved) end
		for _, item in repaint do item() end
	end)
	paint()
	placement()
	remote:FireServer("Ready")
end

return Panel
