--!strict
-- A board for the Director and playtesters to hear library sounds and vote for one per event.
-- The server decides who may open it; everyone else gets nothing. Sounds play only for the listener.
-- A test tool. Remove it with SoundBoardService once the sounds are chosen and built.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local request = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SoundBoardRequest") :: RemoteFunction
local function ask(action: string, payload: any?): any
	local ok, result = pcall(function() return request:InvokeServer(action, payload) end)
	return if ok and typeof(result) == "table" then result else { ok = false, message = "No answer. Try again." }
end
local access = ask("Open")
if access.ok ~= true then return end

local Options = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SoundBoardOptions"))

local BACK = Color3.fromRGB(14, 20, 32)
local ROW = Color3.fromRGB(24, 32, 48)
local BUTTON = Color3.fromRGB(44, 56, 80)
local GOLD = Color3.fromRGB(226, 184, 74)
local GREEN = Color3.fromRGB(70, 140, 90)
local TEXT = Color3.fromRGB(232, 226, 208)
local QUIET = Color3.fromRGB(154, 163, 181)
local LETTERS = { "A", "B", "C", "D", "E", "F" }

local gui = Instance.new("ScreenGui")
gui.Name = "SoundBoard"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local holder = Instance.new("Folder")
holder.Name = "SoundBoardSounds"
holder.Parent = SoundService

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function label(parent: Instance, text: string, size: number, color: Color3, bold: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.BackgroundColor3 = BUTTON
	b.Font = Enum.Font.GothamMedium
	b.Text = text
	b.TextSize = 14
	b.TextColor3 = TEXT
	b.Parent = parent
	corner(b, 6)
	return b
end

local function scroller(parent: Instance, name: string): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Name = name
	s.Position = UDim2.fromOffset(12, 44)
	s.Size = UDim2.new(1, -24, 1, -134)
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 8
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = UDim2.new()
	s.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = s
	return s
end

local open = button(gui, "Sound board")
open.Name = "Open"
open.Position = UDim2.fromOffset(170, 10)
open.Size = UDim2.fromOffset(120, 32)
open.BackgroundColor3 = GOLD
open.TextColor3 = BACK

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(1, -24, 0.92, 0)
panel.BackgroundColor3 = BACK
panel.Visible = false
panel.Active = true
panel.Parent = gui
corner(panel, 10)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(820, math.huge)
limit.Parent = panel

local title = label(panel, "Sound board", 16, GOLD, true)
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -330, 0, 24)

local close = button(panel, "Close")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 8)
close.Size = UDim2.fromOffset(70, 28)

local stopAll = button(panel, "Stop all")
stopAll.AnchorPoint = Vector2.new(1, 0)
stopAll.Position = UDim2.new(1, -88, 0, 8)
stopAll.Size = UDim2.fromOffset(80, 28)

local tallyButton = button(panel, "Tally")
tallyButton.Name = "Tally"
tallyButton.AnchorPoint = Vector2.new(1, 0)
tallyButton.Position = UDim2.new(1, -174, 0, 8)
tallyButton.Size = UDim2.fromOffset(110, 28)
tallyButton.Visible = access.tally == true

local list = scroller(panel, "List")
local tallyList = scroller(panel, "TallyList")
tallyList.Visible = false

local submit = button(panel, "Submit my picks")
submit.Name = "Submit"
submit.AnchorPoint = Vector2.new(0, 1)
submit.Position = UDim2.new(0, 12, 1, -50)
submit.Size = UDim2.fromOffset(150, 30)
submit.BackgroundColor3 = GOLD
submit.TextColor3 = BACK

local status = label(panel, "Play each option, press Pick on the one you want, then Submit.", 13, QUIET)
status.Name = "Status"
status.AnchorPoint = Vector2.new(0, 1)
status.Position = UDim2.new(0, 172, 1, -50)
status.Size = UDim2.new(1, -184, 0, 30)

-- A copy of the picks as text, in case saving fails: it can be copied and sent by hand.
local picks = Instance.new("TextBox")
picks.Name = "Picks"
picks.AnchorPoint = Vector2.new(0, 1)
picks.Position = UDim2.new(0, 12, 1, -10)
picks.Size = UDim2.new(1, -24, 0, 34)
picks.BackgroundColor3 = ROW
picks.ClearTextOnFocus = false
picks.TextEditable = false
picks.Font = Enum.Font.Code
picks.TextSize = 12
picks.TextColor3 = TEXT
picks.TextXAlignment = Enum.TextXAlignment.Left
picks.TextTruncate = Enum.TextTruncate.AtEnd
picks.Text = "Nothing picked yet."
picks.Parent = panel
corner(picks, 6)

type Playing = { sound: Sound, play: TextButton, music: boolean }
local all: { Playing } = {}
local chosen: { [string]: string } = {}
local order: { string } = {}
local letterOf: { [string]: { [string]: string } } = {}

local function showPicks()
	local lines = {}
	for _, id in order do
		local value = chosen[id]
		if value then table.insert(lines, id .. " = " .. (if value == "none" then "none" else letterOf[id][value] .. " " .. value)) end
	end
	picks.Text = if #lines > 0 then table.concat(lines, "; ") else "Nothing picked yet."
	gui:SetAttribute("Picks", picks.Text)
end

local function stop(item: Playing)
	item.sound:Stop()
	item.play.Text = "Play"
	item.play.BackgroundColor3 = BUTTON
end

local saved: { [string]: string } = if typeof(access.picks) == "table" then access.picks else {}
local index = 0
for _, section in Options do
	index += 1
	local head = label(list, string.upper(section.title), 13, GOLD, true)
	head.LayoutOrder = index
	head.Size = UDim2.new(1, -12, 0, 26)
	for _, slot in section.slots do
		index += 1
		table.insert(order, slot.id)
		letterOf[slot.id] = {}
		local box = Instance.new("Frame")
		box.Name = slot.id
		box.LayoutOrder = index
		box.BackgroundColor3 = ROW
		box.Size = UDim2.new(1, -12, 0, 30 + 34 * (#slot.options + 1))
		box.Parent = list
		corner(box, 8)
		local name = label(box, slot.label, 15, TEXT, true)
		name.Position = UDim2.fromOffset(12, 4)
		name.Size = UDim2.new(1, -24, 0, 24)
		local pickButtons: { [string]: TextButton } = {}
		local function pick(value: string)
			chosen[slot.id] = value
			for key, b in pickButtons do
				b.BackgroundColor3 = if key == value then GREEN else BUTTON
				b.Text = if key == value then "Picked" else (if key == "none" then "None of these" else "Pick")
			end
			showPicks()
		end
		for i, option in slot.options do
			local letter = LETTERS[i]
			letterOf[slot.id][option.id] = letter
			local y = 30 + 34 * (i - 1)
			local sound = Instance.new("Sound")
			sound.Name = slot.id .. "_" .. letter
			sound.SoundId = "rbxassetid://" .. option.id
			sound.Volume = if section.music then 0.5 else 0.8
			sound.Parent = holder
			local play = button(box, "Play")
			play.Name = "Play" .. letter
			play.Position = UDim2.fromOffset(12, y)
			play.Size = UDim2.fromOffset(64, 28)
			local choose = button(box, "Pick")
			choose.Name = "Pick" .. letter
			choose.Position = UDim2.fromOffset(82, y)
			choose.Size = UDim2.fromOffset(64, 28)
			pickButtons[option.id] = choose
			local text = label(box, letter .. "  ·  " .. option.name .. "  ·  " .. option.by, 14, TEXT)
			text.Name = "Name" .. letter
			text.Position = UDim2.fromOffset(156, y)
			text.Size = UDim2.new(1, -168, 0, 28)
			local item: Playing = { sound = sound, play = play, music = section.music == true }
			table.insert(all, item)
			local function length()
				if sound.TimeLength > 0 then text.Text = string.format("%s  ·  %s  ·  %s  ·  %d s", letter, option.name, option.by, math.ceil(sound.TimeLength)) end
			end
			sound.Loaded:Connect(length)
			length()
			sound.Ended:Connect(function() stop(item) end)
			play.Activated:Connect(function()
				if sound.IsPlaying then stop(item); return end
				-- One long piece at a time, so two tracks never play over each other.
				if item.music then
					for _, other in all do
						if other.music and other.sound.IsPlaying then stop(other) end
					end
				end
				sound.TimePosition = 0
				sound:Play()
				play.Text = "Stop"
				play.BackgroundColor3 = GOLD
			end)
			choose.Activated:Connect(function() pick(option.id) end)
		end
		local none = button(box, "None of these")
		none.Name = "PickNone"
		none.Position = UDim2.fromOffset(12, 30 + 34 * #slot.options)
		none.Size = UDim2.fromOffset(134, 28)
		pickButtons["none"] = none
		none.Activated:Connect(function() pick("none") end)
		-- Picks saved on an earlier visit come back marked.
		local before = saved[slot.id]
		if before and pickButtons[before] then pick(before) end
	end
end

local function say(text: string, good: boolean?)
	status.Text = text
	status.TextColor3 = if good == nil then QUIET elseif good then Color3.fromRGB(140, 210, 150) else Color3.fromRGB(230, 130, 120)
end

local sending = false
submit.Activated:Connect(function()
	if sending then return end
	sending = true
	say("Saving\u{2026}")
	local result = ask("Submit", chosen)
	say(if typeof(result.message) == "string" then result.message else (if result.ok then "Saved." else "Not saved. Try again."), result.ok == true)
	sending = false
end)

-- The tally: for each event, the votes for each option and who cast them.
local function showTally(voters: { { name: string, picks: { [string]: string } } })
	for _, child in tallyList:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	local at = 0
	local function line(text: string, size: number, color: Color3, bold: boolean?)
		at += 1
		local l = label(tallyList, text, size, color, bold)
		l.LayoutOrder = at
		l.TextWrapped = true
		l.TextTruncate = Enum.TextTruncate.None
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.Size = UDim2.new(1, -12, 0, size + 6)
	end
	local names = {}
	for _, voter in voters do table.insert(names, voter.name) end
	line(#voters .. (if #voters == 1 then " person has voted: " else " people have voted: ") .. table.concat(names, ", "), 14, TEXT, true)
	for _, section in Options do
		line(string.upper(section.title), 13, GOLD, true)
		for _, slot in section.slots do
			line(slot.label, 14, TEXT, true)
			local function who(value: string): { string }
				local list = {}
				for _, voter in voters do
					if voter.picks[slot.id] == value then table.insert(list, voter.name) end
				end
				return list
			end
			for i, option in slot.options do
				local list = who(option.id)
				line(string.format("    %d   %s · %s%s", #list, LETTERS[i], option.name, if #list > 0 then "   (" .. table.concat(list, ", ") .. ")" else ""), 13, if #list > 0 then TEXT else QUIET)
			end
			local list = who("none")
			if #list > 0 then line(string.format("    %d   None of these   (%s)", #list, table.concat(list, ", ")), 13, QUIET) end
		end
	end
end

local loading = false
tallyButton.Activated:Connect(function()
	if tallyList.Visible then
		tallyList.Visible = false
		list.Visible = true
		tallyButton.Text = "Tally"
		return
	end
	if loading then return end
	loading = true
	say("Reading the votes\u{2026}")
	local result = ask("Tally")
	loading = false
	if result.ok ~= true or typeof(result.voters) ~= "table" then
		say(if typeof(result.message) == "string" then result.message else "Couldn't read the votes. Try again.", false)
		return
	end
	say("Votes as saved right now.")
	showTally(result.voters)
	list.Visible = false
	tallyList.Visible = true
	tallyButton.Text = "Back to sounds"
end)

stopAll.Activated:Connect(function()
	for _, item in all do stop(item) end
end)
open.Activated:Connect(function() panel.Visible = not panel.Visible end)
close.Activated:Connect(function() panel.Visible = false end)
