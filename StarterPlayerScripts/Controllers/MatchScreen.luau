--!strict
-- What is always on the screen: one line of numbers, and People, Chat and your crest. Under them the news line and the one
-- thing that waits for an answer. Everything else opens from the land or the person you touch. Places: ScreenPlaces.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Answers = require(script.Parent.MatchAnswers)
local Check = require(script.Parent.ScreenCheck)
local CornerMap = require(script.Parent.CornerMap)
local Device = require(script.Parent.DeviceController)
local Look = require(script.Parent.ScreenLook)
local Map = require(script.Parent.TerritoryMapController)
local News = require(script.Parent.MatchNews)
local Bindings = require(ReplicatedStorage.Shared.Config.PresentationBindings)
local Context = require(script.Parent.MapContextController)
local Places = require(script.Parent.ScreenPlaces)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local ReplayPage = require(script.Parent.ReplayPage)
local Room = require(script.Parent.WarRoomController)
local Settings = require(script.Parent.GameSettingsController)
local State = require(script.Parent.MapContextState)
local Strategy = require(script.Parent.StrategyPresentationController)
local Widgets = require(script.Parent.PanelWidgets)
local C = Theme.Colors
local Screen = {}
local started = false

-- How long one message stays while others wait behind it.
local BRISK = 3
-- A press this soon after a card changed was meant for the card before it.
local SETTLE = 0.4
local LOOK = 6
-- A bigger screen keeps everything while this much is left above the on-screen keyboard.
local ROOM_ABOVE_KEYS = 330
-- Over Kohl's own windows (999999999), under the loading screen.
local OVER_ADMIN = 1000000000

function Screen.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local gui = playerGui:WaitForChild("HierarchyPrototypeGui") :: any

	local screen = Instance.new("ScreenGui")
	screen.Name = "MatchScreen"; screen.ResetOnSpawn = false; screen.DisplayOrder = 21; screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Enabled = false
	Settings.RegisterPresentationRoot(screen)
	screen.Parent = playerGui

	local live = false
	local render: () -> ()
	local queued = false
	local function refresh()
		if queued or not live then return end
		queued = true
		task.defer(function() queued = false; if live then render() end end)
	end

	-- What covers the map and closes with one press.
	local function windows(): { GuiObject }
		local list = {}
		for _, name in { "DevicePicker", "AdminInspectPanel" } do
			local item = gui:FindFirstChild(name)
			if item and item.Visible then table.insert(list, item) end
		end
		return list
	end
	-- Kohl's admin windows and its command line, which lie over everything else.
	local watched: GuiObject? = nil
	local function adminOpen(): (GuiObject?, GuiObject?)
		local layer, strip = playerGui:FindFirstChild("FluxUILayerTop"), playerGui:FindFirstChild("FluxUILayerTopbar")
		local inset = layer and layer:FindFirstChild("TopbarInset")
		local panel: GuiObject? = nil
		for _, holder in { layer :: any, inset :: any } do
			for _, item in holder:GetChildren() do
				if (item.Name == "Window" or item.Name == "Dialog") and item:IsA("GuiObject") and item.Visible
					-- Kohl's small notices cover nothing of ours.
					and item.AbsoluteSize.X * item.AbsoluteSize.Y > screen.AbsoluteSize.X * screen.AbsoluteSize.Y * 0.3 then panel = item end
			end
		end
		local command = strip and strip:FindFirstChild("CommandBar", true) :: any
		-- Everything makes way the moment the line opens, and is back the moment it closes.
		if command and command ~= watched then
			watched = command
			command:GetPropertyChangedSignal("Visible"):Connect(function() if live then render() end end)
		end
		return panel, if command and command.Visible then command else nil
	end
	-- A command being typed moves down a row, with its suggestions, while something waits in the top line.
	local movedRow: GuiObject?, home = nil, UDim2.new()
	local function lowerCommand(command: GuiObject?, down: number)
		local row = if command and down > 0 then command.Parent :: GuiObject else nil
		if movedRow and movedRow ~= row then movedRow.Position = home; movedRow = nil end
		if row then
			if not movedRow then movedRow = row; home = row.Position end
			row.Position = home + UDim2.fromOffset(0, down)
		end
	end
	local function panelOpen(): boolean
		return (gui:GetAttribute("SelectedSystem") or "Map") ~= "Map" or gui.ContextWorkflowPanel:GetAttribute("ContextOpen") == true or gui:GetAttribute("RoomPanel") ~= nil
	end
	local function closeWindows(): boolean
		local open = windows()
		for _, item in open do item.Visible = false end
		return #open > 0
	end
	-- What was open when "Choose troops" took its place. It comes back afterwards, typed words and all.
	local aside: string? = nil
	gui:GetAttributeChangedSignal("SelectedSystem"):Connect(function()
		local now = gui:GetAttribute("SelectedSystem")
		if now ~= "Military" and aside then
			local back = aside
			aside = nil
			if now == "Map" and live then task.defer(function() Strategy.OpenSystem(back) end) end
		end
		refresh()
	end)

	-- The line, and the three buttons beside it. Pressing one again closes what it opened.
	local lineFrame, line = Look.Line(screen)
	-- Before a match the same three buttons stand in the war room; in the lobby only your crest.
	local function before(): boolean return gui:GetAttribute("WaitingRoom") == true end
	local function lobby(): boolean return gui:GetAttribute("InLobby") == true or ReplicatedStorage:GetAttribute("InLobby") == true end
	local function open(system: string)
		closeWindows()
		Room.CloseMap()
		if system == "Realm" and before() then
			local shown = gui:GetAttribute("RoomPanel") == "People"
			Strategy.OpenSystem("Map")
			gui:SetAttribute("RoomPanel", if shown then nil else "People")
			refresh()
			return
		end
		Strategy.OpenSystem(if gui:GetAttribute("SelectedSystem") == system then "Map" else system)
		refresh()
	end
	local factIcons: { string } = {}
	local function lineButton()
		lineFrame.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			-- The part of the page that belongs to the number under the finger.
			local pressed, best = "Gold", -math.huge
			local labels = {}
			for _, item in lineFrame:GetChildren() do if item:IsA("TextLabel") then table.insert(labels, item) end end
			table.sort(labels, function(a, b) return a.AbsolutePosition.X < b.AbsolutePosition.X end)
			for index, item in labels do
				local from = item.AbsolutePosition.X - 26
				if from <= input.Position.X and from > best and factIcons[index] then best = from; pressed = factIcons[index] end
			end
			gui:SetAttribute("LinePressed", nil)
			open("Economy")
			if gui:GetAttribute("SelectedSystem") == "Economy" then gui:SetAttribute("LinePressed", pressed) end
		end)
	end
	lineButton()
	local people, setPeople = Look.Act(screen, "People", function() open("Realm") end, true, true)
	local chat, setChat = Look.Act(screen, "Chat", function() open("Communications") end, true, true)
	local function pressCrest()
		-- The lobby has nothing under your crest but your settings.
		if lobby() then
			if not closeWindows() then Device.Open() end
			refresh()
			return
		end
		open("Titles")
	end
	local crest, setCrest = Look.Act(screen, "Crest", pressCrest, true, true)
	-- Your own badge, as it is on the map.
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"; badge.AnchorPoint = Vector2.new(0.5, 0); badge.Position = UDim2.fromScale(0.5, 0.14); badge.Size = UDim2.fromScale(0.46, 0.46)
	badge.SizeConstraint = Enum.SizeConstraint.RelativeYY; badge.BorderSizePixel = 0; badge.ZIndex = 3
	badge:SetAttribute("SemanticColor", true)
	badge.Font = Enum.Font.GothamBold; badge.TextColor3 = Color3.new(1, 1, 1); badge.TextStrokeTransparency = 0.35; badge.TextScaled = true
	local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0.5, 0); round.Parent = badge
	local ring = Instance.new("UIStroke"); ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; ring.Thickness = 2; ring.Color = C.accentGold; ring.Parent = badge
	badge.Parent = crest
	local worn = Instance.new("Frame")
	worn.Name = "Crown"; worn.BackgroundTransparency = 1; worn.AnchorPoint = Vector2.new(0.5, 1); worn.Position = UDim2.fromScale(0.5, 0.12); worn.Size = UDim2.fromScale(0.8, 0.5)
	Look.Crown(worn, C.accentGold, C.panel)
	worn.Parent = badge
	-- A title can be claimed: the crest glows until it is.
	local glow = Instance.new("UIStroke")
	glow.Name = "Glow"; glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; glow.Color = C.accentGold; glow.Thickness = 4; glow.Enabled = false
	local halo = Instance.new("Frame")
	halo.Name = "Halo"; halo.Size = UDim2.fromScale(1, 1); halo.BackgroundTransparency = 1; halo.Active = false
	local haloRound = Instance.new("UICorner"); haloRound.CornerRadius = UDim.new(0, 8); haloRound.Parent = halo
	glow.Parent = halo; halo.Parent = crest
	local unread = Instance.new("Frame")
	unread.Name = "Unread"; unread.AnchorPoint = Vector2.new(1, 0); unread.Position = UDim2.new(1, -3, 0, 3); unread.Size = UDim2.fromOffset(12, 12)
	unread.BorderSizePixel = 0; unread.BackgroundColor3 = C.attackEdge; unread:SetAttribute("SemanticColor", true); unread.Visible = false; unread.ZIndex = 4
	local dot = Instance.new("UICorner"); dot.CornerRadius = UDim.new(0.5, 0); dot.Parent = unread
	unread.Parent = chat
	local function me(): any
		for _, row in State.hierarchy.rulers or {} do if tonumber(row.userId) == player.UserId then return row end end
		return nil
	end


	-- News: one message at a time. What ran out unanswered stays until it is pressed away.
	type Message = { text: string, seconds: number }
	local news = Look.Panel(screen, "News")
	local newsWords = Look.Text(news, "Body", true)
	newsWords.Name = "Words"; newsWords.TextColor3 = C.textPrimary
	news.Visible = false; newsWords.Text = ""
	local pending: { Message } = {}
	local missed: { string } = {}
	local spent = 0
	local seen = Look.Button(news, "OK", false, function() table.remove(missed, 1); refresh() end)
	News.Take = function(message, seconds)
		if not live then return false end
		local text = message:gsub("%s*\n%s*", ". ")
		if pending[#pending] and pending[#pending].text == text then return true end
		table.insert(pending, { text = text, seconds = seconds })
		if #pending == 1 then spent = 0; News.Shown:Fire() end
		-- Very old news is not worth waiting for.
		while #pending > 6 do table.remove(pending, 2) end
		refresh()
		return true
	end
	-- The end of a battle was a banner across the map.
	local ended: { [string]: boolean } = {}
	State.Changed.Event:Connect(function(system, kind)
		if system ~= "military" or kind ~= "State" or not live then return end
		for _, war in State.military.wars or {} do
			if war.phase ~= "present" or not war.visualResult or ended[war.warId] then continue end
			ended[war.warId] = true
			News.Show((war.targetDisplayName or "Battle") .. ": " .. (if war.visualResult.winner == "Defender" then "attack beaten back." else "attackers won."))
		end
	end)

	-- Answer now.
	type Card = { frame: Frame, set: (Look.Ask, Rect, number, boolean?) -> number, id: string?, since: number, first: (() -> ())?, presses: { () -> () }? }
	local cards: { Card } = {}
	local function card(index: number): Card
		local made = cards[index]
		if not made then
			local frame, set = Look.Ask(screen)
			frame.Name = "AnswerNow" .. index
			made = { frame = frame, set = set, id = nil, since = 0 }
			cards[index] = made
			-- An attack is answered by pressing anywhere on it.
			local slot = made
			frame.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				if slot.first and os.clock() - slot.since > SETTLE then slot.first() end
			end)
		end
		return made
	end
	-- What the player brought to the front. A new attack takes the front back.
	local front: string?, frontAt = nil, 0
	local attacks: { [string]: boolean } = {}
	gui:GetAttributeChangedSignal("AnswerFront"):Connect(function()
		local wanted = gui:GetAttribute("AnswerFront")
		if wanted then front = wanted; frontAt = os.clock(); gui:SetAttribute("AnswerFront", nil); refresh() end
	end)
	local function timeLeft(item: Answers.Item): string
		return math.max(0, math.ceil((item.shown or item.endsAt) - workspace:GetServerTimeNow())) .. "s"
	end

	Answers.Start(function(page: boolean?)
		closeWindows()
		local open = gui:GetAttribute("SelectedSystem")
		if page and open ~= "Map" and open ~= "Military" then aside = open end
	end, refresh)

	local function facts(phone: boolean): { Look.Fact }
		local over = gui:GetAttribute("MatchEnded") == true
		local function number(name: string, rate: string): string
			local value, more = gui:GetAttribute(name), gui:GetAttribute(rate)
			if value == nil then return "—" end
			return Widgets.Number(math.floor(value)) .. (if phone or over or more == nil then "" else " +" .. Widgets.Number(more))
		end
		local away = tonumber(gui:GetAttribute("MilitaryCommitted")) or 0
		local list: { Look.Fact } = { { icon = "Gold", text = number("PersonalGold", "PersonalGoldIncome") },
			{ icon = "Troops", text = tostring(gui:GetAttribute("MilitaryAvailable") or "—") .. (if away > 0 then " +" .. away else "") } }
		local clock = (tostring(gui:GetAttribute("MatchClock") or ""):gsub("^%s*·%s*", ""):gsub(" left$", ""))
		if over then clock = "Ended" end
		if clock ~= "" then table.insert(list, { icon = "Clock", text = clock }) end
		local held, needed = gui:GetAttribute("DominationControlled"), gui:GetAttribute("DominationRequired")
		table.insert(list, { icon = "Flag", color = C.accentGold, text = (if held then RulerWeight.Text(held :: number) else "—") .. (if phone then "/" else " of ") .. tostring(needed or "—") .. (if phone then "" else " land") })
		return list
	end
	local shownFacts = 0

	render = function()
		if screen.AbsoluteSize.X < 1 then return end
		local at = Places.For(screen)
		local phone, tall, scale = at.phone, at.button, at.scale
		local function s(value: number): number return math.ceil(value * scale) end
		local covers = windows()
		local paged = panelOpen() or #covers > 0
		-- With an on-screen keyboard up and little room left above it, only the attack or offer and the line being typed stay.
		local keyboard = Device.KeyboardTop()
		local typing = keyboard < (if phone then math.huge else math.ceil(ROOM_ABOVE_KEYS * scale))
		-- The match's result, picking a ruler to serve and moving between servers take the whole screen.
		local picker, moving = gui:FindFirstChild("RulerPicker"), gui:FindFirstChild("MoveNotice")
		local result = gui.VictoryOverlay.Visible or gui:GetAttribute("ResultOpen") == true or (picker ~= nil and picker.Visible) or (moving ~= nil and moving.Visible)
		local admin, command = adminOpen()
		local waiting, inLobby = before(), lobby()
		local items, gone = {} :: { Answers.Item }, {} :: { string }
		if not waiting and not inLobby then items, gone = Answers.Look() end
		-- Kohl's command line takes the whole top row, so ours makes way for it on every device. Its panel fills a phone, but on a
		-- computer it is a window with room around it: ours stays, under it, until something waits for an answer.
		-- An answer then takes the top row in one line, over Kohl's.
		local small = command ~= nil or (admin ~= nil and (phone or (#items > 0 and not result)))
		screen.DisplayOrder = if small then OVER_ADMIN else 21
		local calm = not typing and not result and not small

		-- 1. What always shows.
		lineFrame.Visible = calm and not waiting and not inLobby and gui:GetAttribute("InRoom") ~= true
		people.Visible = calm and not inLobby; chat.Visible = calm and not inLobby; crest.Visible = calm
		local list = facts(phone)
		for index, fact in list do factIcons[index] = fact.icon or "" end
		-- The line keeps its own labels, so a different number of facts starts it afresh.
		if #list ~= shownFacts then
			shownFacts = #list
			lineFrame:Destroy()
			lineFrame, line = Look.Line(screen)
			lineButton()
			lineFrame.Visible = calm and not waiting and not inLobby and gui:GetAttribute("InRoom") ~= true
		end
		line(list, at.Line)
		local page, mine = gui:GetAttribute("SelectedSystem"), me()
		-- Keys are shown to whoever has a keyboard.
		local computer = not Device.UsesTouch()
		setPeople({ icon = "People", text = "People", gold = page == "Realm" or gui:GetAttribute("RoomPanel") == "People", key = if computer then "Tab" else nil })
		setChat({ icon = "Chat", text = "Chat", gold = page == "Communications", key = if computer then Bindings.Chat.Name else nil })
		setCrest({ icon = "None", text = "You", gold = page == "Titles", key = if computer then Bindings.You.Name else nil })
		Places.Put(people, at.People); Places.Put(chat, at.Chat); Places.Put(crest, at.Crest)
		unread.Visible = gui:GetAttribute("UnreadMessages") == true and page ~= "Communications"
		-- Before a match it has the color your ruler wears in the war room.
		local dressed = if player.Character then tonumber(player.Character:GetAttribute("RoomColor")) else nil
		if waiting or inLobby then mine = nil end
		badge.BackgroundColor3 = if mine then Map.ColorOf(mine.rulerId) elseif waiting and dressed then RealmColors.ByIndex(dressed) else C.slate
		local called = if mine then mine.displayName else player.DisplayName
		badge.Text = called:sub(1, (utf8.offset(called, 2) or 2) - 1):upper()
		worn.Visible = mine ~= nil and (tonumber(mine.titleRank) or 0) >= RankRules.King
		glow.Enabled = gui:GetAttribute("TitleReady") == true and not paged

		-- 2. Answer now. On a phone one card, folded to one line above anything open.
		for _, words in gone do table.insert(missed, words) end
		while #missed > 20 do table.remove(missed, 1) end
		for _, item in items do
			if item.attack and not attacks[item.id] then attacks[item.id] = true; front = nil end
		end
		local folded = small or typing or (phone and paged)
		-- With something open there is one line only. Another may be looked at for a moment; then an attack has it back.
		local kept = not (folded and items[1] and items[1].attack and os.clock() - frontAt > LOOK)
		for index, item in items do if kept and item.id == front then table.remove(items, index); table.insert(items, 1, item); break end end
		-- One spot. On a computer it stands to the left of an open page.
		local shift = if paged and not phone then at.Answer.Max.X - (Device.Drawer(gui)) + at.gap else 0
		local beside = Rect.new(at.Answer.Min.X - shift, at.Answer.Min.Y, at.Answer.Max.X - shift, at.Answer.Max.Y)
		local place = if typing or small then Rect.new(at.Line.Min.X, at.Line.Min.Y, at.Crest.Max.X, at.Page.Max.Y) elseif folded then at.Page else beside
		local showing = if result then 0 else math.min(#items, 1)
		local under = if typing or small then at.Line.Min.Y else at.Answer.Min.Y
		local taken = under
		for index = 1, showing do
			local item, slot = items[index], card(index)
			if slot.id ~= item.id then slot.id = item.id; slot.since = os.clock() end
			local choices, presses = {}, {}
			for order, choice in item.choices do
				local function press()
					if os.clock() - slot.since > SETTLE and choice.press and not choice.off then choice.press() end
				end
				presses[order] = press
				table.insert(choices, { text = choice.text, gold = choice.gold, off = choice.off, press = press,
					key = if not computer then nil elseif order == 1 then Bindings.Answer.Name elseif order == 2 then Bindings.Refuse.Name else nil })
			end
			slot.presses = presses
			local ask: Look.Ask = { attack = item.attack, title = if folded then item.brief or item.title else item.title, detail = item.detail, time = timeLeft(item), choices = choices }
			local behind = #items - showing
			if index == showing and behind > 0 then
				local following = items[showing + 1]
				ask.next = if folded then "+" .. behind else "+" .. behind .. ": " .. following.title
				ask.nextTime = if folded then nil else timeLeft(following)
				ask.nextPress = function() if os.clock() - slot.since > SETTLE then front = following.id; frontAt = os.clock(); refresh() end end
			end
			slot.frame.Visible = true
			slot.first = if item.attack and item.choices[1] then item.choices[1].press else nil
			taken += slot.set(ask, Places.Under(place, taken), tall, folded) + at.gap
		end
		for index = showing + 1, #cards do cards[index].frame.Visible = false; cards[index].id = nil end
		lowerCommand(command, if small and showing > 0 then taken - under else 0)
		local origin = screen.AbsolutePosition
		CornerMap.Also = if showing > 0 then Rect.new(origin + Vector2.new(place.Min.X, under), origin + Vector2.new(place.Max.X, taken)) else nil

		-- 3. Where a panel may go: beside the cards on a computer, under the one line on a phone.
		gui:SetAttribute("PlaceLeft", at.Page.Min.X)
		gui:SetAttribute("PlaceTop", if typing or (phone and folded) then taken else at.Page.Min.Y)
		gui:SetAttribute("PlaceRight", at.Page.Max.X)

		-- 4. News, clear of the panel and the folded line. It waits while there is no room for it.
		local message = pending[1]
		local words = if message then message.text else missed[1]
		local holds = calm and #covers == 0
		news.Visible = words ~= nil and holds
		if words then
			local from = if folded and showing > 0 then taken else at.News.Min.Y
			local right = at.News.Max.X
			if panelOpen() then right = math.min(right, (Device.Drawer(gui)) - at.gap, if showing > 0 and not folded then beside.Min.X - at.gap else math.huge) end
			local old = message == nil
			if old and #missed > 1 then words ..= string.format("  (+%d)", #missed - 1) end
			local width = right - at.News.Min.X
			local button = if old then math.max(tall, Places.Measure("OK", 14, true) + s(18)) else 0
			local high = Look.Fit(newsWords, words, 14, true, width - s(18) - button)
			high = math.max(at.News.Height, high + s(8), if old then tall + 6 else 0)
			-- Only as wide as its words, so a short line covers little of the map.
			if not newsWords.TextWrapped then width = math.min(width, Places.Measure(words, 14, true) + s(20) + button) end
			newsWords.Position = UDim2.fromOffset(s(9), 0); newsWords.Size = UDim2.new(1, -s(16) - button, 1, 0)
			seen.Visible = old
			seen.Position = UDim2.new(1, -button - 3, 0, 3); seen.Size = UDim2.fromOffset(button, tall)
			Look.Edge(news, if old then "Offer" else nil)
			local spot = Rect.new(at.News.Min.X, from, at.News.Min.X + width, from + high)
			Places.Put(news, spot)
			-- Under the admin panel nobody could read it, so it waits there too.
			if admin then
				local corner = admin.AbsolutePosition - screen.AbsolutePosition
				if corner.X < spot.Max.X and corner.X + admin.AbsoluteSize.X > spot.Min.X and corner.Y < spot.Max.Y and corner.Y + admin.AbsoluteSize.Y > spot.Min.Y then news.Visible = false end
			end
		end
	end

	for _, attribute in { "WaitingRoom", "InLobby", "RoomPanel", "InRoom", "ResultOpen" } do gui:GetAttributeChangedSignal(attribute):Connect(refresh) end
	-- Nothing said in one place is news in the next.
	gui:GetAttributeChangedSignal("InRoom"):Connect(function() table.clear(pending); table.clear(missed); aside = nil; refresh() end)
	gui:GetAttributeChangedSignal("WaitingRoom"):Connect(function() table.clear(pending); table.clear(missed); aside = nil end)
	for _, attribute in { "PersonalGold", "PersonalGoldIncome", "PersonalPrestige", "PrestigePerMinute", "MilitaryAvailable", "MilitaryCommitted", "MatchEnded",
		"UnreadMessages", "MilitaryContextMode", "TitleReady", "DominationControlled", "DominationRequired", "MatchClock" } do gui:GetAttributeChangedSignal(attribute):Connect(refresh) end
	gui.ContextWorkflowPanel:GetAttributeChangedSignal("ContextOpen"):Connect(refresh)
	gui.VictoryOverlay:GetPropertyChangedSignal("Visible"):Connect(refresh)
	gui.DevicePicker:GetPropertyChangedSignal("Visible"):Connect(refresh)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	Device.Changed.Event:Connect(refresh)
	Theme.PresentationChanged.Event:Connect(refresh)
	Map.SelectionChanged.Event:Connect(refresh)
	MatchIntent.OnChanged(function()
		table.clear(pending); table.clear(missed); table.clear(attacks); table.clear(ended)
		front = nil
		refresh()
	end)
	-- One step back: a window, the big map, a page, then a card.
	local function closeOne()
		if ReplayPage.IsOpen() then ReplayPage.Close(); return end
		if gui.VictoryOverlay.Visible then gui.VictoryOverlay.Visible = false; return end
		if not closeWindows() and not Room.CloseMap() and not Strategy.Back() then Context.CloseCard() end
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() then return end
		local key = input.KeyCode
		if key == Bindings.Close or key == Enum.KeyCode.Escape then closeOne()
		elseif key == Bindings.People and people.Visible then open("Realm")
		elseif key == Bindings.Chat and chat.Visible then open("Communications")
		elseif key == Bindings.You and crest.Visible then pressCrest()
		elseif (key == Bindings.Answer or key == Bindings.Refuse) and cards[1] and cards[1].frame.Visible then
			local press = (cards[1].presses or {})[if key == Bindings.Answer then 1 else 2]
			if press then press() end
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.25 then return end
		-- A message's time runs only while it can be read.
		if pending[1] and news.Visible then
			spent += elapsed
			if spent >= (if pending[2] then math.min(BRISK, pending[1].seconds) else pending[1].seconds) then
				table.remove(pending, 1)
				spent = 0
			end
		end
		elapsed = 0
		glow.Transparency = if Theme.Presentation.AnimationsEnabled then 0.35 + 0.35 * math.sin(os.clock() * 4) else 0.2
		render()
	end)
	live = true
	screen.Enabled = true
	News.Clear()
	render()
end

-- For tests: what is wrong on the screen right now, and the share of it that is covered.
function Screen.Check(): ({ string }, number)
	return Check.Run((Players.LocalPlayer :: any).PlayerGui.MatchScreen)
end

return Screen
