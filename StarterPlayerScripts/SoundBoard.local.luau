--!strict
-- Studio only: a board for the Director to hear library sounds and pick one for each event.
-- It never runs in the published game. Remove it once the sounds are chosen and built.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Options = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SoundBoardOptions"))

local BACK = Color3.fromRGB(14, 20, 32)
local ROW = Color3.fromRGB(24, 32, 48)
local BUTTON = Color3.fromRGB(44, 56, 80)
local GOLD = Color3.fromRGB(226, 184, 74)
local GREEN = Color3.fromRGB(70, 140, 90)
local TEXT = Color3.fromRGB(232, 226, 208)
local QUIET = Color3.fromRGB(154, 163, 181)
local LETTERS = { "A", "B", "C", "D" }

local gui = Instance.new("ScreenGui")
gui.Name = "SoundBoard"
gui.ResetOnSpawn = false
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

local open = button(gui, "Sound board")
open.Name = "Open"
open.AnchorPoint = Vector2.new(0, 1)
open.Position = UDim2.new(0, 12, 1, -12)
open.Size = UDim2.fromOffset(130, 36)
open.BackgroundColor3 = GOLD
open.TextColor3 = BACK

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0, 820, 0.86, 0)
panel.BackgroundColor3 = BACK
panel.Visible = false
panel.Active = true
panel.Parent = gui
corner(panel, 10)

local title = label(panel, "Sound board  ·  play each option, then press Pick on the one you want", 16, GOLD, true)
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -230, 0, 24)

local stopAll = button(panel, "Stop all")
stopAll.AnchorPoint = Vector2.new(1, 0)
stopAll.Position = UDim2.new(1, -104, 0, 8)
stopAll.Size = UDim2.fromOffset(90, 28)

local close = button(panel, "Close")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 8)
close.Size = UDim2.fromOffset(84, 28)

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.Position = UDim2.fromOffset(12, 44)
list.Size = UDim2.new(1, -24, 1, -170)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local picksTitle = label(panel, "Your picks  ·  click in the box, Ctrl+A, Ctrl+C, and paste them to the agent", 13, QUIET)
picksTitle.AnchorPoint = Vector2.new(0, 1)
picksTitle.Position = UDim2.new(0, 16, 1, -96)
picksTitle.Size = UDim2.new(1, -32, 0, 18)

local picks = Instance.new("TextBox")
picks.Name = "Picks"
picks.AnchorPoint = Vector2.new(0, 1)
picks.Position = UDim2.new(0, 12, 1, -12)
picks.Size = UDim2.new(1, -24, 0, 80)
picks.BackgroundColor3 = ROW
picks.ClearTextOnFocus = false
picks.TextEditable = false
picks.MultiLine = true
picks.Font = Enum.Font.Code
picks.TextSize = 13
picks.TextColor3 = TEXT
picks.TextXAlignment = Enum.TextXAlignment.Left
picks.TextYAlignment = Enum.TextYAlignment.Top
picks.TextWrapped = true
picks.Text = "Nothing picked yet."
picks.Parent = panel
corner(picks, 6)

type Playing = { sound: Sound, play: TextButton, music: boolean }
local all: { Playing } = {}
local chosen: { [string]: string } = {}
local order: { string } = {}

local function showPicks()
	local lines = {}
	for _, id in order do
		if chosen[id] then table.insert(lines, id .. " = " .. chosen[id]) end
	end
	picks.Text = if #lines > 0 then table.concat(lines, "; ") else "Nothing picked yet."
	gui:SetAttribute("Picks", picks.Text)
end

local function stop(item: Playing)
	item.sound:Stop()
	item.play.Text = "Play"
	item.play.BackgroundColor3 = BUTTON
end

local index = 0
for _, section in Options do
	index += 1
	local head = label(list, string.upper(section.title), 13, GOLD, true)
	head.LayoutOrder = index
	head.Size = UDim2.new(1, -12, 0, 26)
	for _, slot in section.slots do
		index += 1
		table.insert(order, slot.id)
		local box = Instance.new("Frame")
		box.Name = slot.id
		box.LayoutOrder = index
		box.BackgroundColor3 = ROW
		box.Size = UDim2.new(1, -12, 0, 30 + 32 * (#slot.options + 1))
		box.Parent = list
		corner(box, 8)
		local name = label(box, slot.label, 15, TEXT, true)
		name.Position = UDim2.fromOffset(12, 4)
		name.Size = UDim2.new(1, -24, 0, 24)
		local pickButtons: { [string]: TextButton } = {}
		local function pick(letter: string, text: string)
			chosen[slot.id] = text
			for key, b in pickButtons do
				b.BackgroundColor3 = if key == letter then GREEN else BUTTON
				b.Text = if key == letter then "Picked" else (if key == "none" then "None of these" else "Pick")
			end
			showPicks()
		end
		for i, option in slot.options do
			local letter = LETTERS[i]
			local y = 30 + 32 * (i - 1)
			local sound = Instance.new("Sound")
			sound.Name = slot.id .. "_" .. letter
			sound.SoundId = "rbxassetid://" .. option.id
			sound.Volume = if section.music then 0.5 else 0.8
			sound.Parent = holder
			local play = button(box, "Play")
			play.Name = "Play" .. letter
			play.Position = UDim2.fromOffset(12, y)
			play.Size = UDim2.fromOffset(64, 26)
			local choose = button(box, "Pick")
			choose.Name = "Pick" .. letter
			choose.Position = UDim2.fromOffset(82, y)
			choose.Size = UDim2.fromOffset(64, 26)
			pickButtons[letter] = choose
			local text = label(box, letter .. "  ·  " .. option.name .. "  ·  " .. option.by, 14, TEXT)
			text.Name = "Name" .. letter
			text.Position = UDim2.fromOffset(156, y)
			text.Size = UDim2.new(1, -168, 0, 26)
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
			choose.Activated:Connect(function() pick(letter, letter .. " " .. option.id) end)
		end
		local none = button(box, "None of these")
		none.Name = "PickNone"
		none.Position = UDim2.fromOffset(12, 30 + 32 * #slot.options)
		none.Size = UDim2.fromOffset(134, 26)
		pickButtons["none"] = none
		none.Activated:Connect(function() pick("none", "none") end)
	end
end

stopAll.Activated:Connect(function()
	for _, item in all do stop(item) end
end)
open.Activated:Connect(function() panel.Visible = not panel.Visible end)
close.Activated:Connect(function() panel.Visible = false end)
