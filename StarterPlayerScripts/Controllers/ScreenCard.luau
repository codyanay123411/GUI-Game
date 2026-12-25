--!strict
-- The one small card at the bottom of the map: what you touched, and at most a few things to do about it.
-- The land card and the person card are both this, so they look and behave the same.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Look = require(script.Parent.ScreenLook)
local UserInputService = game:GetService("UserInputService")
local NUMBERS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local Places = require(script.Parent.ScreenPlaces)
local C = Theme.Colors
local Card = {}

export type Action = { id: string, icon: string, text: string, gold: boolean?, off: boolean?, danger: boolean? }
-- `more` opens the details; the name shows a small "i" when it can.
export type Spec = { title: string, sub: string?, color: Color3?, notes: { string }, actions: { Action }, press: (string) -> (), more: (() -> ())?, close: () -> () }

local function scaled(value: number): number return math.ceil(value * Theme.Presentation.UIScale) end

function Card.New(gui: ScreenGui, name: string)
	local frame = Look.Panel(gui, name)
	frame.Visible = false; frame.ZIndex = 80
	local dot = Instance.new("Frame")
	dot.Name = "Dot"; dot.BorderSizePixel = 0; dot:SetAttribute("SemanticColor", true); dot.Parent = frame
	local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0.5, 0); round.Parent = dot
	local edge = Instance.new("UIStroke"); edge.Color = C.textPrimary; edge.Thickness = 1; edge.Parent = dot
	local title, sub = Look.Text(frame, "Heading", true), Look.Text(frame, "Body")
	title.Name, sub.Name = "Title", "Sub"
	sub.TextColor3 = C.textPrimary
	local spec: Spec? = nil
	local info, setInfo = Look.Act(frame, "Details", function() if spec and spec.more then spec.more() end end)
	info.BackgroundTransparency = 1; info.ZIndex = 2
	setInfo({ icon = "None", text = "" })
	local close, setClose = Look.Act(frame, "Close", function() if spec then spec.close() end end)
	close.ZIndex = 3
	local notes: { TextLabel } = {}
	local buttons: { [string]: { button: TextButton, set: (Look.Act) -> () } } = {}
	local api = { Frame = frame, Height = 0 }

	local function layout()
		if not spec or gui.AbsoluteSize.X < 1 then return end
		local at = Places.For(gui)
		local width, pad, gap = at.Here.Width, scaled(8), scaled(6)
		local row = scaled(34)
		local mark = if spec.color then scaled(14) else 0
		dot.Visible = mark > 0
		if spec.color then dot.BackgroundColor3 = spec.color end
		dot.Size = UDim2.fromOffset(mark, mark); dot.Position = UDim2.fromOffset(pad + 2, (row - mark) // 2 + 2)
		local x = pad + (if mark > 0 then mark + scaled(9) else 2)
		local room = width - x - scaled(44)
		local titleWide = math.min(room, Places.Measure(spec.title, 17, true) + 4)
		title.Text = spec.title; title.TextSize = 17
		title.Position = UDim2.fromOffset(x, 2); title.Size = UDim2.fromOffset(titleWide, row)
		local y = row + 2
		local words = spec.sub or ""
		if spec.more then words = (if words == "" then "" else words .. "  ") .. "ⓘ" end
		sub.Visible = words ~= ""
		local left = room - titleWide - scaled(10)
		if Places.Measure(words, 12) + 2 <= left then
			Look.Fit(sub, words, 14, false, left)
			sub.Position = UDim2.fromOffset(x + titleWide + scaled(10), 2); sub.Size = UDim2.fromOffset(left, row)
		else
			local tall = Look.Fit(sub, words, 14, false, width - x - pad)
			sub.Position = UDim2.fromOffset(x, y - scaled(5)); sub.Size = UDim2.fromOffset(width - x - pad, tall)
			y += tall - scaled(3)
		end
		info.Visible = spec.more ~= nil
		info.Position = UDim2.fromOffset(0, 0); info.Size = UDim2.fromOffset(width - scaled(44), math.max(y, 40))
		close.Position = UDim2.fromOffset(width - scaled(40) - 3, 3); close.Size = UDim2.fromOffset(scaled(40), math.max(row, 34))
		for index, text in spec.notes do
			local label = notes[index]
			if not label then label = Look.Text(frame, "Body"); label.Name = "Note" .. index; notes[index] = label end
			label.Visible = true
			local tall = Look.Fit(label, text, 13, false, width - pad * 2 - 4)
			label.Position = UDim2.fromOffset(pad + 2, y); label.Size = UDim2.fromOffset(width - pad * 2 - 4, tall)
			y += tall + 1
		end
		for index = #spec.notes + 1, #notes do notes[index].Visible = false end
		y += scaled(3)
		local count = #spec.actions
		local across = math.min(3, count)
		if count == 4 then across = 2 end
		for index, action in spec.actions do
			local each = (width - pad * 2 - gap * (across - 1)) / across
			local column, line = (index - 1) % across, (index - 1) // across
			local button = buttons[action.id].button
			button.Position = UDim2.fromOffset(math.floor(pad + column * (each + gap)), y + line * (at.button + gap))
			button.Size = UDim2.fromOffset(math.floor(each), at.button)
		end
		if count > 0 then y += math.ceil(count / across) * (at.button + gap) end
		y += pad - gap + 2
		api.Height = y
		Places.Put(frame, at.Here, y, true)
	end

	-- Buttons stay in place while the same card refreshes, so an update never swallows a press.
	function api.Show(wanted: Spec)
		spec = wanted
		local keep: { [string]: boolean } = {}
		local keys = not Device.IsPhone() and not Device.UsesTouch()
		for index, action in wanted.actions do
			keep[action.id] = true
			local made = buttons[action.id]
			if not made then
				local button, set = Look.Act(frame, action.id, function() if spec then spec.press(action.id) end end)
				button.ZIndex = 2
				made = { button = button, set = set }
				buttons[action.id] = made
			end
			made.set({ icon = action.icon, text = action.text, gold = action.gold, off = action.off, danger = action.danger, key = if keys and not action.off then tostring(index) else nil })
		end
		for id, made in buttons do if not keep[id] then made.button:Destroy(); buttons[id] = nil end end
		setClose({ icon = "Close", text = "" })
		layout()
		frame.Visible = true
	end
	function api.Hide() frame.Visible = false; spec = nil end
	function api.IsOpen(): boolean return frame.Visible end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not spec or not frame.Visible or UserInputService:GetFocusedTextBox() then return end
		local action = spec.actions[table.find(NUMBERS, input.KeyCode.Name) or 0]
		if action and not action.off then spec.press(action.id) end
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	Device.Changed.Event:Connect(layout)
	Theme.PresentationChanged.Event:Connect(layout)
	return api
end

return Card
