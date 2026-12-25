--!strict
-- Look closer: the win screen on your own screen. Your own replay with pause, 2x and a bar you can drag; everyone's
-- numbers; and the key moments, each of which jumps to its place. On a phone the last two share one space.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Recording = require(ReplicatedStorage.Shared.Util.MatchRecording)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Look = require(script.Parent.ScreenLook)
local MapSheet = require(script.Parent.MapSheet)
local Places = require(script.Parent.ScreenPlaces)
local ReplayMap = require(script.Parent.ReplayMap)
local Result = require(script.Parent.MatchResult)
local Widgets = require(script.Parent.PanelWidgets)
local C = Theme.Colors
local Page = {}
Page.IsOpen = function(): boolean return false end
Page.Open = function() end
Page.Close = function() end

local COLUMNS = { { "Land", "land" }, { "Troops", "troops" }, { "Defeated", "defeated" }, { "Raised", "raised" }, { "Lost", "lost" } }

local function plain(parent: Instance, name: string, color: Color3?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name; frame.BorderSizePixel = 0; frame.BackgroundTransparency = if color then 0 else 1
	if color then frame.BackgroundColor3 = color; frame:SetAttribute("SemanticColor", true) end
	frame.Parent = parent
	return frame
end
local function round(item: GuiObject, radius: UDim)
	local corner = Instance.new("UICorner"); corner.CornerRadius = radius; corner.Parent = item
end
local function number(row: Result.Row, key: string): string
	return if key == "land" then RulerWeight.Text(row.land) else Widgets.Number((row :: any)[key])
end

-- `finalMap` shows the real map; `changed` is told when the page opens or closes.
function Page.Start(screen: ScreenGui, finalMap: () -> (), changed: (open: boolean) -> ())
	local page = plain(screen, "ReplayPage", Color3.fromRGB(27, 21, 16))
	page.Active = true; page.Visible = false; page:SetAttribute("BlocksMapInput", true)
	local title, about = Look.Text(page, "Heading", true), Look.Text(page, "Body")
	title.Name = "Title"; about.Name = "About"; title.TextColor3 = C.accentGold
	local final, setFinal = Look.Act(page, "FinalMap", function() Page.Close(); finalMap() end, true, true)
	local again, setAgain = Look.Act(page, "PlayAgain", Result.PressAgain, true, true)
	local lobby, setLobby = Look.Act(page, "Lobby", Result.Leave, true, true)
	local close, setClose = Look.Act(page, "Close", function() Page.Close() end)

	-- The map with its bar.
	local left = Look.Panel(page, "Replay")
	local sea = plain(left, "Sea", MapSheet.Sea)
	sea.ClipsDescendants = true; round(sea, UDim.new(0, 6))
	local pause, fast = Look.Button(left, "Pause", false, nil), Look.Button(left, "2x", false, nil)
	local bar = Instance.new("TextButton")
	bar.Name = "Bar"; bar.Text = ""; bar.AutoButtonColor = false; bar.BackgroundTransparency = 1; bar.Parent = left
	local groove = plain(bar, "Groove", C.row)
	groove.AnchorPoint = Vector2.new(0, 0.5); round(groove, UDim.new(0.5, 0))
	local done = plain(groove, "Done", C.accentGold)
	round(done, UDim.new(0.5, 0))
	local knob = plain(groove, "Knob", C.accentGold)
	knob.AnchorPoint = Vector2.new(0.5, 0.5); knob.ZIndex = 4; round(knob, UDim.new(0.5, 0))
	local time = Look.Text(left, "Body", true)
	time.Name = "Time"; time.TextXAlignment = Enum.TextXAlignment.Right
	local ticks: { Frame } = {}

	-- Everyone's numbers, and the moments.
	local ranks, moments = Look.Panel(page, "Realms"), Look.Panel(page, "Moments")
	local tabRanks, tabMoments = Look.Button(page, "Realms", true, nil), Look.Button(page, "Key moments", false, nil)
	local momentsHead = Look.Text(moments, "Body", true)
	momentsHead.Text = "Key moments"; momentsHead.TextColor3 = C.section
	local heads: { TextLabel } = {}
	for index, column in COLUMNS do
		local head = Look.Text(ranks, "Body")
		head.Name = column[1]; head.Text = column[1]; head.TextXAlignment = Enum.TextXAlignment.Right; head.TextColor3 = C.textMuted; head.TextSize = 11
		heads[index] = head
	end
	local function scroller(parent: Instance): ScrollingFrame
		local list = Instance.new("ScrollingFrame")
		list.Name = "List"; list.BackgroundTransparency = 1; list.BorderSizePixel = 0; list.CanvasSize = UDim2.new(); list.ScrollingDirection = Enum.ScrollingDirection.Y
		Theme.applyScroll(list)
		list.Parent = parent
		return list
	end
	local rankList, momentList = scroller(ranks), scroller(moments)

	local film: Recording.Film?, draw: ((Recording.Film) -> ())? = nil, nil
	local at, playing, speed, tab = 0, true, 1, "Ranks"
	local opened: { [number]: boolean } = {}
	local layout: () -> ()

	local function show()
		local header, now = Result.Header, film
		if not header or not now or not draw then return end
		Recording.Seek(now, at); draw(now)
		local share = math.clamp(at / math.max(1, header.seconds), 0, 1)
		done.Size = UDim2.fromScale(share, 1); knob.Position = UDim2.fromScale(share, 0.5)
		time.Text = Result.Clock(at) .. " / " .. Result.Clock(header.seconds)
	end
	local function buttons()
		local over = Result.Header ~= nil and at >= Result.Header.seconds
		pause.Text = if over then "Replay" elseif playing then "Pause" else "Play"
		fast.Text = if speed == 1 then "2x" else "1x"
		setFinal({ icon = "Map", text = "Final map" })
		local words, active = Result.Again(true)
		setAgain({ icon = "Flag", text = words, gold = true, off = not active })
		setLobby({ icon = "Leave", text = "Lobby" })
		setClose({ icon = "Close", text = "" })
	end
	local function jump(seconds: number, keep: boolean?)
		local header = Result.Header
		if not header then return end
		at = math.clamp(seconds, 0, header.seconds)
		if not keep then playing = at < header.seconds end
		show(); buttons()
	end
	pause.Activated:Connect(function()
		local header = Result.Header
		if not header then return end
		if at >= header.seconds then jump(0); return end
		playing = not playing; buttons()
	end)
	fast.Activated:Connect(function() speed = if speed == 1 then 2 else 1; buttons() end)
	-- Dragging the bar.
	local held: InputObject? = nil
	local function drag(x: number)
		local header = Result.Header
		if header then jump((x - groove.AbsolutePosition.X) / math.max(1, groove.AbsoluteSize.X) * header.seconds, true) end
	end
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then held = input; drag(input.Position.X) end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if held and (input == held or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then drag(input.Position.X) end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if held and (input == held or input.UserInputType == held.UserInputType) then held = nil end
	end)
	tabRanks.Activated:Connect(function() tab = "Ranks"; layout() end)
	tabMoments.Activated:Connect(function() tab = "Moments"; layout() end)

	-- A line for each ruler. Where not every number fits, pressing the line shows the rest.
	local function fillRanks(wide: number, s: (number) -> number)
		for _, item in rankList:GetChildren() do if item:IsA("TextButton") then item:Destroy() end end
		local header = Result.Header
		if not header then return end
		local each = s(62)
		local shown = if wide >= s(170) + each * #COLUMNS then #COLUMNS else 2
		for index, head in heads do
			head.Visible = index <= shown
			head.Position = UDim2.fromOffset(s(6) + wide - (shown - index + 1) * each - s(12), s(4)); head.Size = UDim2.fromOffset(each - 4, s(16))
		end
		local y, mine = 0, nil
		for index, row in header.rows do
			local own = row.who == Result.Me
			local full = shown < #COLUMNS and (own or opened[index])
			local tall = s(if full then 58 else 40)
			local line = Instance.new("TextButton")
			line.Name = "Row" .. index; line.Text = ""; line.AutoButtonColor = false; line.BorderSizePixel = 0
			line:SetAttribute("SemanticColor", true)
			line.BackgroundColor3 = if own then C.row else C.well; line.BackgroundTransparency = if own then 0 else 0.55
			line.Position = UDim2.fromOffset(0, y); line.Size = UDim2.new(1, -s(8), 0, tall - 2)
			round(line, UDim.new(0, 5))
			local dim = if row.note == "left" then 0.45 else 0
			local function word(text: string, size: number, bold: boolean, color: Color3, x: number, top: number, width: number, high: number): TextLabel
				local label = Look.Text(line, "Body", bold)
				label.Text = text; label.TextSize = size; label.TextColor3 = color; label.TextTransparency = dim
				label.Position = UDim2.fromOffset(x, top); label.Size = UDim2.fromOffset(width, high)
				return label
			end
			if row.place then word(tostring(row.place), 16, true, C.accentGold, s(5), 0, s(20), s(38)) end
			local person = header.people[row.who]
			local top = header.people[row.who]
			-- A vassal has the color of the realm.
			if row.note == "serves" then for back = index, 1, -1 do if header.rows[back].place then top = header.people[header.rows[back].who]; break end end end
			local mark = plain(line, "Color", if top.color > 0 and row.note ~= "left" then RealmColors.ByIndex(top.color) else RealmColors.Unclaimed)
			mark.Position = UDim2.fromOffset(s(26), s(6)); mark.Size = UDim2.fromOffset(s(7), s(26)); round(mark, UDim.new(0, 3))
			local space = wide - s(8) - s(40) - shown * each - s(6)
			word(person.name .. (if own then " (you)" else ""), 14, true, C.textPrimary, s(40), s(3), space, s(18))
			word(Result.Note(row), 11, false, C.textMuted, s(40), s(20), space, s(15))
			for column = 1, shown do
				local value = word(number(row, COLUMNS[column][2]), 14, column == 1, C.textPrimary, wide - (shown - column + 1) * each - s(12), 0, each - 4, s(38))
				value.TextXAlignment = Enum.TextXAlignment.Right
			end
			if full then
				word(string.format("Defeated %s · Raised %s · Lost %s", number(row, "defeated"), number(row, "raised"), number(row, "lost")), 11, false, C.textSecondary, s(40), s(37), wide - s(56), s(16))
			end
			line.Activated:Connect(function()
				if shown == #COLUMNS or own then return end
				opened[index] = not opened[index]
				layout()
			end)
			line.Parent = rankList
			if own then mine = y end
			y += tall
		end
		rankList.CanvasSize = UDim2.fromOffset(0, y)
		-- Your own line is in view when the page opens.
		if mine and rankList:GetAttribute("Seen") ~= true then
			rankList:SetAttribute("Seen", true)
			rankList.CanvasPosition = Vector2.new(0, math.max(0, mine - rankList.AbsoluteSize.Y / 2))
		end
	end
	local function fillMoments(wide: number, tall: number, s: (number) -> number)
		for _, item in momentList:GetChildren() do if item:IsA("TextButton") then item:Destroy() end end
		local header = Result.Header
		if not header then return end
		for index, item in header.moments do
			local line = Instance.new("TextButton")
			line.Name = "Moment" .. index; line.Text = ""; line.AutoButtonColor = false; line.BorderSizePixel = 0
			line:SetAttribute("SemanticColor", true)
			line.BackgroundColor3 = C.well; line.BackgroundTransparency = 0.4
			line.Position = UDim2.fromOffset(0, (index - 1) * tall); line.Size = UDim2.new(1, -s(8), 0, tall - 2); round(line, UDim.new(0, 5))
			local when, words = Look.Text(line, "Body", true), Look.Text(line, "Body")
			when.Text = Result.Clock(item.at); when.TextColor3 = C.accentGold; when.TextSize = 13
			when.Position = UDim2.fromOffset(s(6), 0); when.Size = UDim2.new(0, s(44), 1, 0)
			words.TextColor3 = C.textPrimary
			local room = wide - s(68)
			Look.Fit(words, item.text, 13, false, room)
			words.Position = UDim2.fromOffset(s(50), 0); words.Size = UDim2.new(0, room, 1, 0)
			-- A little earlier, so you see it happen.
			line.Activated:Connect(function() jump(item.at - header.seconds * 0.03) end)
			line.Parent = momentList
		end
		momentList.CanvasSize = UDim2.fromOffset(0, #header.moments * tall)
	end

	layout = function()
		if not page.Visible then return end
		local place = Places.For(screen)
		local scale, gap, phone = place.scale, place.gap, place.phone
		local function s(value: number): number return math.ceil(value * scale) end
		local size = screen.AbsoluteSize
		-- Up to the very top, behind Roblox's own buttons.
		page.Position = UDim2.fromOffset(-200, -200); page.Size = UDim2.fromOffset(size.X + 400, size.Y + 400)
		local function put(item: GuiObject, x: number, y: number, wide: number, tall: number)
			item.Position = UDim2.fromOffset(x + (if item.Parent == page then 200 else 0), y + (if item.Parent == page then 200 else 0)); item.Size = UDim2.fromOffset(wide, tall)
		end
		local tile, top = place.Crest.Height, place.Crest.Min.Y
		local x = place.Crest.Max.X
		put(close, x - tile, top, tile, tile); x -= tile + gap
		for _, item in { { lobby, "Lobby" }, { again, (Result.Again(true)) }, { final, "Final map" } } :: { any } do
			local wide = math.max(tile, Places.Measure(item[2], 11, true) + 12)
			put(item[1], x - wide, top, wide, tile); x -= wide + gap
		end
		put(title, place.Line.Min.X, top, x - place.Line.Min.X, math.floor(tile * 0.55)); title.TextSize = if phone then 17 else 20
		put(about, place.Line.Min.X, top + math.floor(tile * 0.55), x - place.Line.Min.X, math.floor(tile * 0.42)); about.TextSize = if phone then 11 else 13
		title.Text = Result.Heading()
		local waits = Result.Waits()
		about.Text = waits or Result.About(phone) .. (if Result.Header then " · " .. Result.Clock(Result.Header.seconds) else "")
		about.TextColor3 = if waits then C.accentGold else C.textMuted
		-- Under the top row: the map, then the lists.
		local y, tall = place.Page.Min.Y, size.Y - place.Page.Min.Y - gap
		local half = math.floor((size.X - gap * 3) * (if phone then 0.5 else 0.47))
		put(left, gap, y, half, tall)
		local pad, control = s(6), place.button
		put(sea, pad, pad, half - pad * 2, tall - control - pad * 3)
		local wideTime = Places.Measure("00:00 / 00:00", 12, true) + 4
		local wideButton = Places.Measure("Replay", 14, true) + s(18)
		local under = tall - control - pad
		put(pause, pad, under, wideButton, control)
		local wideFast = Places.Measure("2x", 14, true) + s(18)
		put(fast, half - pad - wideFast, under, wideFast, control)
		put(time, half - pad - wideFast - wideTime - s(5), under, wideTime, control); time.TextSize = 12
		local from = pad + wideButton + s(12)
		put(bar, from, under, half - pad - wideFast - wideTime - s(16) - from, control)
		groove.Position = UDim2.fromScale(0, 0.5); groove.Size = UDim2.new(1, 0, 0, s(6)); knob.Size = UDim2.fromOffset(s(16), s(16))
		for _, tick in ticks do tick:Destroy() end
		table.clear(ticks)
		for _, item in if Result.Header then Result.Header.moments else {} do
			local tick = plain(groove, "Moment", C.textPrimary)
			tick.AnchorPoint = Vector2.new(0.5, 0.5); tick.ZIndex = 3; tick.Position = UDim2.fromScale(math.clamp(item.at / math.max(1, (Result.Header :: any).seconds), 0, 1), 0.5)
			tick.Size = UDim2.fromOffset(2, s(14))
			table.insert(ticks, tick)
		end
		local rightX, rightWide = gap * 2 + half, size.X - gap * 3 - half
		tabRanks.Visible = phone; tabMoments.Visible = phone
		ranks.Visible = not phone or tab == "Ranks"; moments.Visible = not phone or tab == "Moments"
		momentsHead.Visible = not phone
		local headTall = s(22)
		if phone then
			local each = math.floor((rightWide - gap) / 2)
			put(tabRanks, rightX, y, each, control); put(tabMoments, rightX + each + gap, y, each, control)
			Look.Paint(tabRanks, tab == "Ranks"); Look.Paint(tabMoments, tab == "Moments")
			local below = control + gap
			for _, item in { ranks, moments } do put(item, rightX, y + below, rightWide, tall - below) end
			put(rankList, pad, headTall, rightWide - pad * 2, tall - below - headTall - pad)
			put(momentList, pad, pad, rightWide - pad * 2, tall - below - pad * 2)
		else
			local first = math.floor((tall - gap) * 0.6)
			put(ranks, rightX, y, rightWide, first); put(moments, rightX, y + first + gap, rightWide, tall - first - gap)
			put(rankList, pad, headTall, rightWide - pad * 2, first - headTall - pad)
			put(momentsHead, pad + 2, s(3), rightWide - pad * 2, s(20)); momentsHead.TextSize = 13
			put(momentList, pad, s(24), rightWide - pad * 2, tall - first - gap - s(24) - pad)
		end
		fillRanks(rightWide - pad * 2, s); fillMoments(rightWide - pad * 2, s(if phone then 40 else 28), s)
		buttons(); show()
	end

	Page.IsOpen = function(): boolean return page.Visible end
	Page.Open = function()
		if page.Visible or not Result.Events or not Result.Header then return end
		if not film then
			film = Recording.Film(Result.Events)
			draw = ReplayMap.Hang(sea, Result.Header.people, Result.Me, 2)
		end
		at, playing, speed, tab = 0, true, 1, "Ranks"
		rankList:SetAttribute("Seen", nil)
		page.Visible = true
		layout()
		changed(true)
	end
	Page.Close = function()
		if not page.Visible then return end
		page.Visible = false; held = nil
		changed(false)
	end

	Result.Changed.Event:Connect(function()
		if not Result.Events then
			Page.Close()
			film, draw = nil, nil
			for _, item in sea:GetChildren() do if item:IsA("Frame") then item:Destroy() end end
			table.clear(opened)
		elseif page.Visible then layout() end
	end)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() layout() end)
	Theme.PresentationChanged.Event:Connect(function() task.defer(layout) end)
	RunService.Heartbeat:Connect(function(step)
		local header = Result.Header
		if not page.Visible or not header or not playing or held then return end
		at = math.min(header.seconds, at + step * speed * header.seconds / Recording.Length(header.seconds))
		if at >= header.seconds then playing = false; buttons() end
		show()
	end)
end

return Page
