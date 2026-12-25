--!strict
-- One set of buttons, panels and cards for every screen: parchment on dark wood. Gold is the main thing to do now.
-- A red edge is an attack; a gold edge is an offer. Colors come from the theme; places come from ScreenPlaces.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Icons = require(script.Parent.ScreenIcons)
local Places = require(script.Parent.ScreenPlaces)
local C = Theme.Colors
local Look = {}

export type Choice = { text: string, gold: boolean?, off: boolean?, press: (() -> ())?, key: string? }
-- Something to answer. `time` is what is left, already in words.
export type Ask = { attack: boolean?, title: string, detail: string?, time: string, choices: { Choice }, next: string?, nextTime: string?, nextPress: (() -> ())? }
export type Fact = { icon: string?, text: string, color: Color3? }

local function scaled(value: number): number return math.ceil(value * Theme.Presentation.UIScale) end

-- Fixed-size words that shrink a little before they are ever cut off.
function Look.Text(parent: Instance, role: string, bold: boolean?): TextLabel
	local label = Instance.new("TextLabel")
	Theme.applyText(label, role)
	if bold then label.Font = Enum.Font.GothamBold end
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

-- Words that must be read whole: a little smaller first, then onto more lines. Returns how tall they are.
function Look.Fit(label: TextLabel, words: string, size: number, bold: boolean?, width: number): number
	local small = size
	while small > size - 3 and Places.Measure(words, small, bold) + 2 > width do small -= 0.5 end
	local one = Places.Measure(words, small, bold) + 2 <= width
	label.Text = words; label.TextSize = small; label.TextWrapped = not one
	label.TextTruncate = if one then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None
	if one then return scaled(20) end
	return TextService:GetTextSize(words, Theme.AppliedTextSize(small), if bold then Enum.Font.GothamBold else Enum.Font.Gotham, Vector2.new(width - 2, 4000)).Y + 4
end

-- `edge`: "Attack", "Offer" or nothing.
function Look.Panel(parent: Instance, name: string, edge: string?): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	Theme.applyPanel(panel)
	panel.BackgroundTransparency = 0.04
	panel.Active = true
	panel:SetAttribute("BlocksMapInput", true)
	panel.Parent = parent
	Look.Edge(panel, edge)
	return panel
end
function Look.Edge(panel: GuiObject, edge: string?)
	local stroke = panel:FindFirstChildOfClass("UIStroke")
	if not stroke then return end
	stroke.Color = if edge == "Attack" then C.attackEdge elseif edge == "Offer" then C.accentGold else C.stroke
	stroke.Thickness = if edge then 2 else 1
end

function Look.Paint(button: TextButton, gold: boolean?, off: boolean?)
	button.Active = not off
	Theme.applyPrimaryButton(button, not off)
	if gold or off then return end
	Theme.applySecondaryButton(button, true)
end
-- `key` is shown on a computer only, small and faded after the word.
local function withKey(words: string, key: string?): string
	return if key then `{words}  <font size="{Theme.AppliedTextSize(11)}" transparency="0.35">{key}</font>` else words
end
function Look.Button(parent: Instance, words: string, gold: boolean?, press: (() -> ())?, key: string?): TextButton
	local button = Instance.new("TextButton")
	button.Name = (words:gsub("%W", ""))
	button.RichText = true
	button.Text = withKey(words, key)
	button:SetAttribute("BlocksMapInput", true)
	Look.Paint(button, gold)
	button.Parent = parent
	if press then button.Activated:Connect(press) end
	return button
end

export type Act = { icon: string, text: string, gold: boolean?, off: boolean?, danger: boolean?, key: string? }
-- A button with a drawing and a short word: side by side, or the word under the drawing when `stacked`.
-- `frame` makes it one of the screen's own three buttons: wood with a gold drawing.
function Look.Act(parent: Instance, name: string, press: () -> (), stacked: boolean?, frame: boolean?): (TextButton, (act: Act) -> ())
	local button = Instance.new("TextButton")
	button.Name = name; button.Text = ""
	button:SetAttribute("BlocksMapInput", true)
	Theme.applyPrimaryButton(button, true)
	local picture = Icons.Draw(button, "Info", C.ink)
	local label = Look.Text(button, "Body", true)
	label.Name = "Word"; label.RichText = true
	local corner = Look.Text(button, "Body")
	corner.Name = "Key"; corner.TextXAlignment = Enum.TextXAlignment.Left; corner.TextTransparency = 0.35; corner.Visible = false
	corner.Position = UDim2.fromOffset(4, 1); corner.Size = UDim2.fromOffset(0, 13); corner.AutomaticSize = Enum.AutomaticSize.X; corner.TextSize = 9
	local shown: Act = { icon = "Info", text = "" }
	local function arrange()
		local size = button.AbsoluteSize
		if size.X < 2 or size.Y < 2 then return end
		local words = shown.text
		local base = if stacked then 11 else 14
		local mark = if stacked then math.floor(size.Y * 0.5) else math.floor(math.min(size.Y * 0.55, scaled(22)))
		local room = if stacked then size.X - 2 else size.X - mark - scaled(16)
		while base > 9 and Places.Measure(words, base, true) + 1 > room do base -= 0.5 end
		local wide = math.min(room, Places.Measure(words, base, true) + 2)
		label.TextSize = base
		label.Visible = words ~= ""
		label.Text = if shown.key and not stacked and room - wide > scaled(24) then `{words}  <font size="{Theme.AppliedTextSize(10)}" transparency="0.35">{shown.key}</font>` else words
		-- A tall button has its key in the corner.
		corner.Visible = stacked == true and shown.key ~= nil; corner.Text = shown.key or ""; corner.TextColor3 = label.TextColor3
		if stacked then
			label.TextXAlignment = Enum.TextXAlignment.Center
			picture.Position = UDim2.new(0.5, -mark // 2, 0, math.floor(size.Y * 0.09)); picture.Size = UDim2.fromOffset(mark, mark)
			label.Position = UDim2.new(0, 0, 0.62, 0); label.Size = UDim2.fromScale(1, 0.36)
		else
			local extra = if label.Text ~= words then scaled(20) else 0
			local start = if words == "" then math.floor((size.X - mark) / 2) else math.max(scaled(5), math.floor((size.X - mark - scaled(5) - wide - extra) / 2))
			picture.Position = UDim2.new(0, start, 0.5, -mark // 2); picture.Size = UDim2.fromOffset(mark, mark)
			label.Position = UDim2.fromOffset(start + mark + scaled(5), 0); label.Size = UDim2.new(0, wide + extra + 2, 1, 0)
		end
	end
	local function set(act: Act)
		shown = act
		button.Active = not act.off
		if act.danger and not act.off then Theme.applyDangerButton(button) elseif act.gold or act.off then Theme.applyPrimaryButton(button, not act.off) else Theme.applySecondaryButton(button, true) end
		local color = button.TextColor3
		if frame and not act.gold then
			button:SetAttribute("ThemeRole", "Frame")
			button.BackgroundColor3 = C.panel; color = C.accentGold
		end
		if frame then
			local stroke = button:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
			stroke.Color = if act.gold then C.accentGold else C.stroke; stroke.Thickness = 1; stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = button
		end
		label.TextColor3 = if frame then C.textPrimary else color
		Icons.Set(picture, act.icon, color)
		arrange()
	end
	button:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	Theme.PresentationChanged.Event:Connect(arrange)
	button.Parent = parent
	button.Activated:Connect(function() if button.Active then press() end end)
	return button, set
end

-- Where you type.
-- Roblox slides long words over a box's own padding, up to its edge. So the look goes on a frame, with the box inside it.
-- Place the frame; the box follows.
function Look.Inset(box: TextBox): Frame
	local frame = Instance.new("Frame")
	frame.Name = box.Name .. "Frame"; frame.Position = box.Position; frame.Size = box.Size; frame.ZIndex = box.ZIndex
	frame.BackgroundColor3 = C.well; frame.BorderSizePixel = 0
	for _, class in { "UICorner", "UIStroke", "UIPadding" } do
		local item = box:FindFirstChildOfClass(class)
		if item and class ~= "UIPadding" then item:Clone().Parent = frame end
		if item then item:Destroy() end
	end
	-- The theme gives every box a border of its own again.
	box.ChildAdded:Connect(function(item) if item:IsA("UIStroke") then item.Enabled = false end end)
	frame.Parent = box.Parent
	box.BackgroundTransparency = 1; box.ClipsDescendants = true
	box.Position = UDim2.fromOffset(10, 0); box.Size = UDim2.new(1, -20, 1, 0); box.Parent = frame
	-- The margin belongs to the box too.
	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then box:CaptureFocus() end
	end)
	return frame
end
function Look.Input(parent: Instance, name: string, hint: string): TextBox
	local box = Instance.new("TextBox")
	box.Name = name; box.PlaceholderText = hint; box.Text = ""; box.ClearTextOnFocus = false
	box.TextXAlignment = Enum.TextXAlignment.Left; box.TextTruncate = Enum.TextTruncate.AtEnd
	Theme.applyInput(box)
	box.Parent = parent
	Look.Inset(box)
	return box
end

-- Buttons side by side; onto more rows when a word would not fit. Returns how tall they are together.
function Look.Row(buttons: { TextButton }, x: number, y: number, width: number, tall: number, most: number?): number
	local gap = scaled(5)
	local longest = 0
	for _, button in buttons do longest = math.max(longest, Places.Measure(button.ContentText, 14, true) + 8) end
	local across = math.min(#buttons, most or 99)
	while across > 1 and (width - gap * (across - 1)) / across < longest do across -= 1 end
	-- Four that need two rows look better as two and two.
	if across < #buttons and #buttons == 4 then across = math.min(across, 2) end
	if across == 0 then return 0 end
	local each = (width - gap * (across - 1)) / across
	for index, button in buttons do
		local column, row = (index - 1) % across, (index - 1) // across
		button.Position = UDim2.fromOffset(math.floor(x + column * (each + gap)), y + row * (tall + gap))
		button.Size = UDim2.fromOffset(math.floor(each), tall)
	end
	local rows = math.ceil(#buttons / across)
	return rows * tall + (rows - 1) * gap
end

-- A crown from plain frames, sharp at any size: a band and three points. Fills `parent`.
function Look.Crown(parent: GuiObject, color: Color3, edge: Color3?)
	for _, dark in { true, false } do
		if dark and not edge then continue end
		local grow = if dark then 2 else 0
		local function piece(turn: number, x: number, y: number, wide: number, tall: number): Frame
			local made = Instance.new("Frame")
			made.Name = if dark then "Edge" else "Gold"; made.Active = false; made.BorderSizePixel = 0
			made.BackgroundColor3 = if dark and edge then edge else color
			made:SetAttribute("SemanticColor", true)
			made.AnchorPoint = Vector2.new(0.5, 0.5); made.Position = UDim2.fromScale(x, y); made.Size = UDim2.new(wide, grow, tall, grow); made.Rotation = turn
			made.Parent = parent
			return made
		end
		piece(0, 0.5, 0.78, 0.92, 0.4)
		for index, x in { 0.13, 0.5, 0.87 } do
			local square = Instance.new("UIAspectRatioConstraint")
			square.Parent = piece(45, x, if index == 2 then 0.36 else 0.48, 0.3, 0.3)
		end
	end
end
local function icon(parent: Instance, kind: string): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Icon"; holder.BackgroundTransparency = 1; holder.Parent = parent
	if kind == "Prestige" then Look.Crown(holder, C.prestige); return holder end
	if Icons.Has(kind) then holder:Destroy(); return Icons.Draw(parent, kind, C.accentGold, 1.5) end
	local shape = Instance.new("Frame")
	shape:SetAttribute("SemanticColor", true)
	shape.BorderSizePixel = 0; shape.Size = UDim2.fromScale(1, 1); shape.BackgroundColor3 = if kind == "Gold" then C.accentGold else C.troops
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if kind == "Gold" then UDim.new(0.5, 0) else UDim.new(0.2, 0)
	corner.Parent = shape
	if kind == "Troops" then
		-- A shield: square shoulders, round foot.
		corner.BottomLeftRadius = UDim.new(0.5, 0); corner.BottomRightRadius = UDim.new(0.5, 0)
	end
	shape.Parent = holder
	return holder
end

-- The numbers along the top, only as wide as they need. Words get a little smaller when the screen is too narrow for them.
function Look.Line(parent: Instance): (Frame, (facts: { Fact }, place: Rect) -> ())
	local panel = Look.Panel(parent, "TopLine")
	local made: { { label: TextLabel, icon: Frame? } } = {}
	return panel, function(facts: { Fact }, whole: Rect)
		local place = whole
		local mark, inner = scaled(14), place.Width - scaled(16)
		local base, total = 14, 0
		local widths: { number } = {}
		while true do
			total = 0
			for index, fact in facts do
				widths[index] = Places.Measure(fact.text, base, true) + 2 + (if fact.icon then mark + 4 else 0)
				total += widths[index]
			end
			if base <= 9 or total + 8 * (#facts - 1) <= inner then break end
			base -= 0.5
		end
		-- Steps of 24, so a ticking number doesn't make the whole line breathe.
		local snug = math.min(whole.Width, math.ceil((total + scaled(16) + scaled(18) * (#facts - 1)) / 24) * 24)
		place = Rect.new(whole.Min.X, whole.Min.Y, whole.Min.X + snug, whole.Max.Y)
		inner = snug - scaled(16)
		Places.Put(panel, place)
		local between, x = math.max(2, (inner - total) / math.max(1, #facts - 1)), scaled(8)
		for index, fact in facts do
			local item = made[index]
			if not item then
				item = { label = Look.Text(panel, "Body", true), icon = if fact.icon then icon(panel, fact.icon) else nil }
				made[index] = item
			end
			item.label.Text = fact.text; item.label.TextColor3 = fact.color or C.textPrimary; item.label.TextSize = base
			local start = x
			if item.icon then
				local low = if fact.icon == "Prestige" then math.ceil(mark * 0.8) else mark
				item.icon.Position = UDim2.new(0, math.floor(start), 0.5, -low // 2); item.icon.Size = UDim2.fromOffset(mark, low)
				start += mark + 4
			end
			item.label.Position = UDim2.fromOffset(math.floor(start), 0); item.label.Size = UDim2.new(0, widths[index] - (start - x), 1, 0)
			x += widths[index] + between
		end
	end
end

-- One card for everything that waits for an answer. `flat` is the one-line form shown above an open page on a phone.
-- Returns how tall it is. Buttons are kept while the choices stay the same, so a refresh never swallows a press.
function Look.Ask(parent: Instance): (Frame, (ask: Ask, place: Rect, tall: number, flat: boolean?) -> number)
	local panel = Look.Panel(parent, "AnswerNow", "Offer")
	local title, detail, time = Look.Text(panel, "Heading", true), Look.Text(panel, "Body"), Look.Text(panel, "Heading", true)
	local nextWords, nextTime = Look.Text(panel, "Body"), Look.Text(panel, "Body", true)
	title.Name, detail.Name, time.Name, nextWords.Name, nextTime.Name = "Title", "Detail", "Time", "Next", "NextTime"
	time.TextXAlignment = Enum.TextXAlignment.Right; nextTime.TextXAlignment = Enum.TextXAlignment.Right
	nextTime.TextColor3 = C.accentGold
	local rule = Instance.new("Frame")
	rule.Name = "Rule"; rule.BorderSizePixel = 0; rule.BackgroundColor3 = C.stroke; rule.Parent = panel
	local buttons: { TextButton } = {}
	local presses: { (() -> ())? } = {}
	-- What else waits. A button when pressing it brings that one to the front.
	local turn: (() -> ())? = nil
	local more = Look.Button(panel, "More", false, function() if turn then turn() end end)
	more.Name = "More"
	return panel, function(ask: Ask, place: Rect, tall: number, flat: boolean?): number
		Look.Edge(panel, if ask.attack then "Attack" else "Offer")
		time.Text = ask.time
		turn = ask.nextPress
		more.Visible = turn ~= nil
		title.TextColor3 = if ask.attack then C.attackText else C.accentGold
		for index = #buttons, #ask.choices + 1, -1 do buttons[index]:Destroy(); buttons[index] = nil end
		for index, choice in ask.choices do
			presses[index] = choice.press
			if not buttons[index] then buttons[index] = Look.Button(panel, choice.text, choice.gold, function() local press = presses[index]; if press then press() end end) end
			buttons[index].Text = withKey(choice.text, if flat then nil else choice.key)
			Look.Paint(buttons[index], choice.gold, choice.off)
		end
		local pad, row = scaled(9), scaled(20)
		local timeWide = Places.Measure(ask.time, 16, true) + 2
		detail.Visible = not flat and ask.detail ~= nil
		local showNext = not flat and ask.next ~= nil and not turn
		nextWords.Visible, nextTime.Visible, rule.Visible = showNext, showNext, showNext
		if flat then
			-- The words, the time, then the buttons, all on one line.
			local wide = 0
			local all: { TextButton } = table.clone(buttons)
			if turn then more.Text = ask.next or ""; table.insert(all, more) end
			local high = tall + 8
			for index = #all, 1, -1 do
				local each = math.max(tall, Places.Measure(all[index].ContentText, 14, true) + scaled(18))
				wide += each + 4
				all[index].Position = UDim2.fromOffset(place.Width - wide, 4); all[index].Size = UDim2.fromOffset(each, tall)
			end
			time.Position = UDim2.fromOffset(place.Width - wide - 4 - pad - timeWide, 0); time.Size = UDim2.fromOffset(timeWide, high)
			title.Position = UDim2.fromOffset(pad, 0); title.Size = UDim2.fromOffset(place.Width - wide - 4 - pad * 3 - timeWide, high)
			Look.Fit(title, ask.title, 16, true, place.Width - wide - 4 - pad * 3 - timeWide)
			Places.Put(panel, place, high)
			return high
		end
		local y = scaled(6)
		local titleTall = Look.Fit(title, ask.title, 16, true, place.Width - pad * 3 - timeWide)
		title.Position = UDim2.fromOffset(pad, y); title.Size = UDim2.fromOffset(place.Width - pad * 3 - timeWide, titleTall)
		time.Position = UDim2.fromOffset(place.Width - pad - timeWide, y); time.Size = UDim2.fromOffset(timeWide, row)
		y += titleTall
		if ask.detail then
			local detailTall = Look.Fit(detail, ask.detail, 14, false, place.Width - pad * 2)
			detail.Position = UDim2.fromOffset(pad, y); detail.Size = UDim2.fromOffset(place.Width - pad * 2, detailTall); y += detailTall
		end
		y += scaled(5)
		y += Look.Row(buttons, pad, y, place.Width - pad * 2, tall) + scaled(7)
		if turn then
			more.Text = (ask.next or "") .. (if ask.nextTime then "  ·  " .. ask.nextTime else "")
			more.Position = UDim2.fromOffset(pad, y - 2); more.Size = UDim2.fromOffset(place.Width - pad * 2, tall)
			y += tall + scaled(5)
		end
		if showNext then
			nextWords.Text, nextTime.Text = ask.next or "", ask.nextTime or ""
			local wide = Places.Measure(nextTime.Text, 14, true) + 2
			rule.Position = UDim2.fromOffset(pad, y); rule.Size = UDim2.fromOffset(place.Width - pad * 2, 1)
			nextWords.Position = UDim2.fromOffset(pad, y + 4); nextWords.Size = UDim2.fromOffset(place.Width - pad * 3 - wide, row)
			nextTime.Position = UDim2.fromOffset(place.Width - pad - wide, y + 4); nextTime.Size = UDim2.fromOffset(wide, row)
			y += row + scaled(8)
		end
		Places.Put(panel, place, y)
		return y
	end
end

-- Two halves; the gold one is where you are. `off` darkens Walk when there is nowhere to walk.
function Look.Switch(parent: Instance, pick: (walk: boolean) -> (), key: string?): (Frame, (walk: boolean, place: Rect, off: boolean?) -> ())
	local panel = Look.Panel(parent, "Switch")
	local map = Look.Button(panel, "Map", true, function() pick(false) end)
	local walk = Look.Button(panel, "Walk", false, function() pick(true) end, key)
	return panel, function(walking: boolean, place: Rect, off: boolean?)
		Places.Put(panel, place)
		Look.Paint(map, not walking); Look.Paint(walk, walking, off)
		Look.Row({ map, walk }, 2, 2, place.Width - 4, place.Height - 4)
	end
end

return Look
