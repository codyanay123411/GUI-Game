--!strict
-- The cover shown while the game gets ready: crest, name, one status line and a changing tip.
-- Lives in ReplicatedFirst so it can be on screen before anything else has arrived.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Crest = require(script.Parent:WaitForChild("LoadingCrest"))
local Tips = require(script.Parent:WaitForChild("LoadingTips"))
local Screen = {}

local FADE_IN, FADE_OUT = 0.4, 0.6
-- Never on screen for less than this, so it cannot flash.
local MINIMUM = 1.5
local TIP_SECONDS, TIP_FADE = 6, 0.45
local BACKGROUND = Color3.fromRGB(16, 20, 28)
local SHADE = Color3.fromRGB(6, 8, 12)
local GOLD = Color3.fromRGB(232, 186, 72)
local QUIET = Color3.fromRGB(174, 182, 194)
local BRIGHT = Color3.fromRGB(238, 240, 243)

local gui: ScreenGui? = nil
local group: CanvasGroup
local crest: Frame
local statusLabel: TextLabel
local tipLabel: TextLabel
local shown = false
local shownAt = 0
-- Each Show and Hide gets a number, so an older one that is still fading gives way.
local turn = 0
local tipRun = 0
local stopCrest: (() -> ())? = nil
local tipOrder: { number } = {}
local marks: { [string]: boolean } = {}
local changed = Instance.new("BindableEvent")
local random = Random.new()

local function label(name: string, parent: Instance, color: Color3, bold: boolean): TextLabel
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	item.TextColor3 = color
	item.Parent = parent
	return item
end

local function shade(parent: Instance, top: boolean)
	local frame = Instance.new("Frame")
	frame.Name = if top then "ShadeTop" else "ShadeBottom"
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = SHADE
	frame.AnchorPoint = Vector2.new(0, if top then 0 else 1)
	frame.Position = UDim2.fromScale(0, if top then 0 else 1)
	frame.Size = UDim2.fromScale(1, 0.3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = if top then NumberSequence.new(0, 1) else NumberSequence.new(1, 0)
	gradient.Parent = frame
	frame.Parent = parent
end

local function build(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "LoadingScreen"
	screen.IgnoreGuiInset = true
	screen.ScreenInsets = Enum.ScreenInsets.None
	-- Above everything, Kohl's Admin's top layers included.
	screen.DisplayOrder = 2000000000
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Enabled = false

	-- One group, so everything fades as a single picture.
	group = Instance.new("CanvasGroup")
	group.Name = "Cover"
	group.Size = UDim2.fromScale(1, 1)
	group.BorderSizePixel = 0
	group.BackgroundColor3 = BACKGROUND
	group.GroupTransparency = 1
	group.Active = true
	group.Parent = screen
	shade(group, true)
	shade(group, false)

	local holder = Instance.new("Frame")
	holder.Name = "CrestHolder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	holder.Parent = group
	crest = Crest.Build(holder)

	local name = label("Name", group, GOLD, true)
	name.Text = "O A T H B O U N D   R E A L M S"
	statusLabel = label("Status", group, QUIET, false)
	statusLabel.TextWrapped = true

	local tips = Instance.new("Frame")
	tips.Name = "Tip"
	tips.BackgroundTransparency = 1
	tips.AnchorPoint = Vector2.new(0.5, 1)
	tips.Size = UDim2.fromScale(0.84, 0)
	tips.AutomaticSize = Enum.AutomaticSize.Y
	tips.Parent = group
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = tips
	local rule = Instance.new("Frame")
	rule.Name = "Rule"
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = GOLD
	rule.LayoutOrder = 1
	local ends = Instance.new("UIGradient")
	ends.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	ends.Parent = rule
	rule.Parent = tips
	local heading = label("Heading", tips, GOLD, true)
	heading.Text = "T I P"
	heading.LayoutOrder = 2
	heading.AutomaticSize = Enum.AutomaticSize.XY
	tipLabel = label("Text", tips, BRIGHT, false)
	tipLabel.LayoutOrder = 3
	tipLabel.Size = UDim2.fromScale(1, 0)
	tipLabel.AutomaticSize = Enum.AutomaticSize.Y
	tipLabel.TextWrapped = true

	-- Everything is a share of the screen's height, so a phone on its side shows the same picture, larger in proportion.
	local function layout()
		local height = screen.AbsoluteSize.Y
		if height <= 0 then return end
		local small = height < 500
		local size = if small then 0.38 else 0.3
		local middle = if small then 0.33 else 0.36
		holder.Size = UDim2.fromScale(size, size)
		holder.Position = UDim2.fromScale(0.5, middle)
		local nameAt = middle + size * 0.6 + (if small then 0.065 else 0.055)
		name.Position = UDim2.fromScale(0.5, nameAt)
		name.Size = UDim2.fromScale(1, 0.08)
		name.TextSize = math.max(14, math.round(height * (if small then 0.052 else 0.04)))
		statusLabel.Position = UDim2.fromScale(0.5, nameAt + (if small then 0.07 else 0.05))
		statusLabel.Size = UDim2.fromScale(0.84, if small then 0.09 else 0.06)
		statusLabel.TextSize = math.max(12, math.round(height * (if small then 0.04 else 0.026)))
		tips.Position = UDim2.fromScale(0.5, if small then 0.955 else 0.94)
		list.Padding = UDim.new(0, math.round(height * 0.012))
		rule.Size = UDim2.fromOffset(math.round(height * 0.22), 1)
		heading.TextSize = math.max(11, math.round(height * (if small then 0.033 else 0.021)))
		tipLabel.TextSize = math.max(14, math.round(height * (if small then 0.046 else 0.031)))
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	layout()
	return screen
end

-- Every tip is shown once, in a new order, before any comes round again.
local function nextTip(): string
	if #tipOrder == 0 then
		for index = 1, #Tips do tipOrder[index] = index end
		for index = #tipOrder, 2, -1 do
			local other = random:NextInteger(1, index)
			tipOrder[index], tipOrder[other] = tipOrder[other], tipOrder[index]
		end
	end
	return Tips[table.remove(tipOrder) :: number]
end

local function fadeTo(item: Instance, property: string, value: number, seconds: number): Tween
	local tween = TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { [property] = value })
	tween:Play()
	return tween
end

function Screen.IsShown(): boolean return shown end

function Screen.SetStatus(text: string)
	if gui then statusLabel.Text = text end
end

-- Puts the cover up. `instant` skips the fade in, for when there is nothing behind it yet.
function Screen.Show(status: string, instant: boolean?)
	local screen = gui or build()
	gui = screen
	turn += 1
	statusLabel.Text = status
	if shown then
		fadeTo(group, "GroupTransparency", 0, FADE_IN)
		return
	end
	shown = true
	shownAt = os.clock()
	tipRun += 1
	local run = tipRun
	tipLabel.Text = nextTip()
	tipLabel.TextTransparency = 0
	screen.Enabled = true
	if not stopCrest then stopCrest = Crest.Animate(crest) end
	if instant then group.GroupTransparency = 0 else fadeTo(group, "GroupTransparency", 0, FADE_IN) end
	task.spawn(function()
		while true do
			task.wait(TIP_SECONDS)
			if tipRun ~= run or not shown then return end
			fadeTo(tipLabel, "TextTransparency", 1, TIP_FADE)
			task.wait(TIP_FADE)
			if tipRun ~= run or not shown then return end
			tipLabel.Text = nextTip()
			fadeTo(tipLabel, "TextTransparency", 0, TIP_FADE)
		end
	end)
	changed:Fire()
end

-- Takes the cover away, after the minimum time. Returns at once; the fade runs by itself.
function Screen.Hide()
	local screen = gui
	if not shown or not screen then return end
	turn += 1
	local mine = turn
	task.spawn(function()
		local left = MINIMUM - (os.clock() - shownAt)
		if left > 0 then task.wait(left) end
		if turn ~= mine then return end
		fadeTo(group, "GroupTransparency", 1, FADE_OUT)
		task.wait(FADE_OUT)
		if turn ~= mine then return end
		screen.Enabled = false
		screen:SetAttribute("ShownSeconds", os.clock() - shownAt)
		if stopCrest then stopCrest(); stopCrest = nil end
		shown = false
		changed:Fire()
	end)
end

-- A still copy for Roblox to show between two servers, as the cover looks now.
function Screen.TeleportCopy(): ScreenGui
	local screen = gui or build()
	gui = screen
	local copy = screen:Clone()
	local group = copy:FindFirstChild("Cover") :: CanvasGroup
	group.GroupTransparency = 0
	copy.Enabled = true
	return copy
end

-- Parts of the game say when they are ready, by name.
function Screen.Mark(name: string)
	marks[name] = true
	-- Kept on the screen itself, so load times can be read off any device.
	if gui and shown then gui:SetAttribute(name .. "Seconds", os.clock() - shownAt) end
	changed:Fire()
end

-- Waits for every named part, or for `seconds`. True when all were ready.
function Screen.WaitFor(names: { string }, seconds: number): boolean
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		local all = true
		for _, name in names do
			if not marks[name] then all = false; break end
		end
		if all then return true end
		task.wait(0.05)
	end
	return false
end

-- Fires when the cover goes up or has fully gone.
Screen.Changed = changed.Event

return Screen
