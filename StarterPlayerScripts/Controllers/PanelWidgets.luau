--!strict
-- Shared rows for information panels: section names, label/value lines and progress bars.
-- Presentation only. Callers pass values they already received from the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)

local Widgets = {}
local Z = 21

local function text(parent: Instance, name: string, role: string): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Text = ""
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextWrapped = true
	label.ZIndex = Z
	Theme.applyText(label, role)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Parent = parent
	return label
end

local function stack(parent: Instance, name: string, gap: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.ZIndex = Z
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap)
	list.Parent = frame
	frame.Parent = parent
	return frame
end

-- Group of rows that shares one place in the panel's order.
function Widgets.Stack(parent: Instance, name: string, order: number, gap: number): Frame
	local frame = stack(parent, name, gap)
	frame.LayoutOrder = order
	return frame
end

-- Thousands separators and at most two decimals, so long fractions never reach the screen.
function Widgets.Number(value: number): string
	local rounded = math.round(value * 100) / 100
	local whole, fraction = string.match(string.format("%.2f", math.abs(rounded)), "^(%d+)%.(%d+)$")
	local grouped = string.reverse((string.gsub(string.reverse(whole or "0"), "(%d%d%d)", "%1,")))
	grouped = string.gsub(grouped, "^,", "")
	local tail = string.gsub(fraction or "", "0+$", "")
	return (if rounded < 0 then "-" else "") .. grouped .. (if tail ~= "" then "." .. tail else "")
end

-- Scrolling body under a panel's 20-pixel header. The panel's own padding supplies the inset.
function Widgets.Content(panel: GuiObject): ScrollingFrame
	local content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Position = UDim2.fromOffset(0, 30)
	content.Size = UDim2.new(1, 0, 1, -30)
	content.CanvasSize = UDim2.new()
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.ScrollingDirection = Enum.ScrollingDirection.Y
	content.ZIndex = Z
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = content
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = content
	content.Parent = panel
	return content
end

function Widgets.Big(parent: Instance, name: string, order: number): TextLabel
	local label = text(parent, name, "Heading")
	label.TextSize = 22
	label.LayoutOrder = order
	return label
end

function Widgets.Note(parent: Instance, name: string, order: number): TextLabel
	local label = text(parent, name, "Caption")
	label.LayoutOrder = order
	return label
end

function Widgets.Section(parent: Instance, name: string, order: number): TextLabel
	local label = text(parent, name, "Caption")
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Theme.Colors.section
	label.LayoutOrder = order
	-- Extra space above separates one group from the next.
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.Parent = label
	return label
end

-- Label on the left, number on the right.
function Widgets.Line(parent: Instance, name: string, order: number)
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 0)
	root.AutomaticSize = Enum.AutomaticSize.Y
	root.LayoutOrder = order
	root.ZIndex = Z
	root.Parent = parent
	local label = text(root, "Label", "Body")
	label.Size = UDim2.fromScale(0.64, 0)
	local value = text(root, "Value", "Body")
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.fromScale(1, 0)
	value.Size = UDim2.fromScale(0.36, 0)
	value.Font = Enum.Font.GothamBold
	value.TextColor3 = Theme.Colors.textPrimary
	value.TextXAlignment = Enum.TextXAlignment.Right
	local api = { Root = root }
	local indent = 0
	-- A row with no value gives its whole width to the label.
	local function arrange()
		label.Position = UDim2.fromOffset(indent, 0)
		label.Size = UDim2.new(if value.Text == "" then 1 else 0.64, -indent, 0, 0)
	end
	function api.Set(labelText: string, valueText: string)
		if label.Text ~= labelText then label.Text = labelText end
		if value.Text ~= valueText then value.Text = valueText end
		arrange()
	end
	function api.SetEmphasis(color: Color3)
		value.TextColor3 = color
	end
	function api.SetIndent(pixels: number)
		indent = pixels
		arrange()
	end
	return api
end

-- A line, its bar, and an optional short note below. A finished bar turns bright gold.
function Widgets.Progress(parent: Instance, name: string, order: number)
	local root = stack(parent, name, 5)
	root.LayoutOrder = order
	local line = Widgets.Line(root, "Line", 1)
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = Theme.Colors.row
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.LayoutOrder = 2
	track.Size = UDim2.new(1, 0, 0, 8)
	track.ZIndex = Z
	-- Progress must stay readable at every panel opacity.
	track:SetAttribute("SemanticColor", true)
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0, 4)
	trackCorner.Parent = track
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = Z
	fill:SetAttribute("SemanticColor", true)
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = fill
	fill.Parent = track
	track.Parent = root
	local note = text(root, "Note", "Caption")
	note.LayoutOrder = 3
	note.Visible = false
	local api = { Root = root }
	function api.SetFraction(fraction: number)
		local shown = if fraction == fraction then math.clamp(fraction, 0, 1) else 0
		fill.Size = UDim2.fromScale(shown, 1)
		fill.Visible = shown > 0
	end
	function api.Set(labelText: string, valueText: string, fraction: number, done: boolean, noteText: string?)
		line.Set(labelText, valueText)
		line.SetEmphasis(if done then Theme.Colors.accentGold else Theme.Colors.textPrimary)
		fill.BackgroundColor3 = if done then Theme.Colors.accentGold else Theme.Colors.action
		api.SetFraction(fraction)
		note.Text = noteText or ""
		note.Visible = noteText ~= nil
	end
	return api
end

-- One choice out of a few, side by side. Gold is the pick; a dark one can't be picked.
function Widgets.Choices(parent: Instance, name: string, order: number, texts: { string }, onPick: (number) -> ())
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.LayoutOrder = order
	root.ZIndex = Z
	local buttons: { TextButton } = {}
	for index, choice in texts do
		local button = Instance.new("TextButton")
		button.Name = "Choice" .. index
		button.Text = choice
		button.Position = UDim2.new((index - 1) / #texts, if index == 1 then 0 else 4, 0, 0)
		button.Size = UDim2.new(1 / #texts, if index == 1 or index == #texts then -4 else -8, 1, 0)
		button.ZIndex = Z
		Theme.applySecondaryButton(button, true)
		button.Parent = root
		button.Activated:Connect(function() if button.Active then onPick(index) end end)
		table.insert(buttons, button)
	end
	local function resize() root.Size = UDim2.new(1, 0, 0, math.ceil(34 * Theme.Presentation.UIScale)) end
	Theme.PresentationChanged.Event:Connect(resize)
	resize()
	root.Parent = parent
	local api = { Root = root }
	function api.Set(current: number, blocked: ((number) -> boolean)?)
		for index, button in buttons do
			button.Active = index == current or not (blocked and blocked(index))
			if index == current then Theme.applyPrimaryButton(button, true) else Theme.applySecondaryButton(button, button.Active) end
		end
	end
	return api
end

-- A name, an optional line under it, and an optional button on the right. `card` gives it its own surface.
function Widgets.ActionRow(parent: Instance, name: string, order: number, card: boolean, onPress: () -> ())
	local root = stack(parent, name, 2)
	root.LayoutOrder = order
	local pad = Instance.new("UIPadding")
	if card then
		root.BackgroundTransparency = 0
		root.BackgroundColor3 = Theme.Colors.well
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = root
		for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do (pad :: any)[side] = UDim.new(0, 8) end
	end
	pad.Parent = root
	local line = Instance.new("Frame")
	line.Name = "Row"
	line.BackgroundTransparency = 1
	line.Size = UDim2.fromScale(1, 0)
	line.AutomaticSize = Enum.AutomaticSize.Y
	line.ZIndex = Z
	line.Parent = root
	local words = stack(line, "Words", 2)
	local title, detail = text(words, "Title", "Body"), text(words, "Detail", "Caption")
	title.LayoutOrder, detail.LayoutOrder = 1, 2
	title.TextColor3 = Theme.Colors.textPrimary
	local button = Instance.new("TextButton")
	button.Name = "Action"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.fromScale(1, 0)
	button.ZIndex = Z
	Theme.applyPrimaryButton(button, true)
	button.Parent = line
	button.Activated:Connect(function() if button.Active then onPress() end end)
	local function resize()
		local scale = Theme.Presentation.UIScale
		local width = math.ceil(96 * scale)
		button.Size = UDim2.fromOffset(width, math.ceil((if card then 34 else 24) * scale))
		words.Size = UDim2.new(1, if button.Visible then -width - 10 else 0, 0, 0)
	end
	Theme.PresentationChanged.Event:Connect(resize)
	local api = { Root = root, Button = button }
	function api.Set(titleText: string, detailText: string, buttonText: string?)
		title.Text = titleText
		detail.Text = detailText
		detail.Visible = detailText ~= ""
		button.Visible = buttonText ~= nil
		button.Text = buttonText or ""
		resize()
	end
	return api
end

-- Equal steps in a row, with the current one highlighted.
function Widgets.Ladder(parent: Instance, name: string, order: number, names: { string })
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.new(1, 0, 0, 28)
	root.LayoutOrder = order
	root.ZIndex = Z
	root.Parent = parent
	local steps: { TextLabel } = {}
	for index, stepName in names do
		local step = text(root, "Step" .. index, "Caption")
		step.AutomaticSize = Enum.AutomaticSize.None
		step.Position = UDim2.new((index - 1) / #names, 2, 0, 0)
		step.Size = UDim2.new(1 / #names, -4, 1, 0)
		step.TextWrapped = false
		step.TextXAlignment = Enum.TextXAlignment.Center
		step.TextYAlignment = Enum.TextYAlignment.Center
		step.Text = stepName
		step.BackgroundTransparency = 0
		step.BackgroundColor3 = Theme.Colors.well
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = step
		table.insert(steps, step)
	end
	local api = { Root = root }
	function api.Set(current: number)
		for index, step in steps do
			step.BackgroundColor3 = if index == current then Theme.Colors.action else Theme.Colors.well
			step.TextColor3 = if index == current then Theme.Colors.actionText
				elseif index < current then Theme.Colors.textPrimary else Theme.Colors.textMuted
		end
	end
	return api
end

return Widgets
