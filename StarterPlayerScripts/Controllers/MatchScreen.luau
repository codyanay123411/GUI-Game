--!strict
-- The new match screen (GUI steps 2 and 3): the top line, Find me, Menu, the news line and "answer now", each in its own
-- place from ScreenPlaces. The small map is CornerMap, moved to its new place. Up only during a match, while the switch
-- in DeviceController says so; the old screen stays underneath and comes back when it is off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Answers = require(script.Parent.MatchAnswers)
local Check = require(script.Parent.ScreenCheck)
local CornerMap = require(script.Parent.CornerMap)
local Device = require(script.Parent.DeviceController)
local Look = require(script.Parent.ScreenLook)
local Map = require(script.Parent.TerritoryMapController)
local Moderation = require(script.Parent.ModerationController)
local News = require(script.Parent.MatchNews)
local Overview = require(script.Parent.RealmOverviewController)
local Places = require(script.Parent.ScreenPlaces)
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
local MOST_CARDS = 4
local LOOK = 6
-- Over Kohl's own windows (999999999), under the loading screen.
local OVER_ADMIN = 1000000000

function Screen.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local gui = playerGui:WaitForChild("HierarchyPrototypeGui") :: any
	local top = gui:WaitForChild("StrategyTopbar") :: Frame
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local screen = Instance.new("ScreenGui")
	screen.Name = "MatchScreen"; screen.ResetOnSpawn = false; screen.DisplayOrder = 21; screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Enabled = false
	Settings.RegisterPresentationRoot(screen)
	screen.Parent = playerGui

	local live, menuOpen = false, false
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
		for _, name in { "RealmOverviewOverlay", "DevicePicker", "AdminInspectPanel" } do
			local item = gui:FindFirstChild(name)
			if item and item.Visible then table.insert(list, item) end
		end
		return list
	end
	-- Kohl's admin windows and its command line, which lie over everything else.
	local function adminOpen(): (boolean, GuiObject?)
		local layer, strip = playerGui:FindFirstChild("FluxUILayerTop"), playerGui:FindFirstChild("FluxUILayerTopbar")
		local inset = layer and layer:FindFirstChild("TopbarInset")
		local panel = false
		for _, holder in { layer :: any, inset :: any } do
			for _, item in holder:GetChildren() do
				if (item.Name == "Window" or item.Name == "Dialog") and item:IsA("GuiObject") and item.Visible then panel = true end
			end
		end
		local command = strip and strip:FindFirstChild("CommandBar", true) :: any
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
		return (gui:GetAttribute("SelectedSystem") or "Map") ~= "Map" or gui.ContextWorkflowPanel:GetAttribute("ContextOpen") == true
	end
	local function closeWindows(): boolean
		local open = windows()
		for _, item in open do if item.Name == "RealmOverviewOverlay" then Overview.SetOpen(false) else item.Visible = false end end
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

	-- The top line and its two buttons.
	local lineFrame, line = Look.Line(screen)
	lineFrame.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		menuOpen = false
		closeWindows()
		Strategy.OpenSystem(if gui:GetAttribute("SelectedSystem") == "Economy" then "Map" else "Economy")
	end)
	local side = Look.Button(screen, "Find me", false, function() Map.FindMe() end)
	side.Name = "Side"
	local menuButton = Look.Button(screen, "Menu", false, function()
		if menuOpen then menuOpen = false
		elseif not closeWindows() and not Strategy.Back() then menuOpen = true; gui:SetAttribute("MapKey", nil) end
		refresh()
	end)
	local function mark(parent: GuiObject): Frame
		local dot = Instance.new("Frame")
		dot.Name = "Unread"; dot.AnchorPoint = Vector2.new(1, 0); dot.Position = UDim2.new(1, -4, 0, 4); dot.Size = UDim2.fromOffset(10, 10)
		dot.BorderSizePixel = 0; dot.BackgroundColor3 = C.attackEdge; dot:SetAttribute("SemanticColor", true); dot.Visible = false; dot.ZIndex = 3
		local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0.5, 0); round.Parent = dot
		dot.Parent = parent
		return dot
	end
	local menuMark = mark(menuButton)

	-- The menu.
	local menuBox = Look.Panel(screen, "MenuBox")
	local entries: { TextButton } = {}
	local byName: { [string]: TextButton } = {}
	local function entry(name: string, press: () -> (), stays: boolean?)
		local button = Look.Button(menuBox, name, false, function()
			if not stays then menuOpen = false end
			press()
			refresh()
		end)
		button.Name = name:gsub("%W", "") .. "Entry"
		byName[name] = button
		table.insert(entries, button)
	end
	for _, page in { { "Realm", "Realm" }, { "Titles", "Titles" }, { "Economy", "Economy" }, { "Messages", "Communications" } } do
		entry(page[1], function() Strategy.OpenSystem(page[2]) end)
	end
	entry("Players", function() Overview.SetOpen(true) end)
	entry("Map key", function() gui:SetAttribute("MapKey", true) end)
	entry("Whole map", function() Map.Recenter() end)
	entry("Device", Device.Open)
	entry("Admin", Moderation.OpenPanel)
	local sure = false
	-- Leaving takes two presses, because it gives up the player's place.
	entry("Lobby", function()
		if sure then MatchIntent.Send(remotes:WaitForChild("VictoryClientEvent") :: RemoteEvent, "Leave") end
		sure = not sure
		task.delay(4, function() sure = false; refresh() end)
	end, true)
	entry("Result", function() gui.VictoryOverlay.Visible = true end)
	local messageMark = mark(byName.Messages)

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
	type Card = { frame: Frame, set: (Look.Ask, Rect, number, boolean?) -> number, id: string?, since: number }
	local cards: { Card } = {}
	local function card(index: number): Card
		local made = cards[index]
		if not made then
			local frame, set = Look.Ask(screen)
			frame.Name = "AnswerNow" .. index
			made = { frame = frame, set = set, id = nil, since = 0 }
			cards[index] = made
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
		menuOpen = false
		closeWindows()
		local open = gui:GetAttribute("SelectedSystem")
		if page and open ~= "Map" and open ~= "Military" then aside = open end
	end, refresh)

	local function facts(phone: boolean): { Look.Fact }
		local over = gui:GetAttribute("MatchEnded") == true
		local held, needed = top:GetAttribute("DominationControlled"), top:GetAttribute("DominationRequired")
		local land = (if held then RulerWeight.Text(held :: number) else "—") .. (if phone then "/" else " of ") .. tostring(needed or "—") .. (if phone then "" else " provinces")
		local clock = (tostring(top:GetAttribute("MatchClock") or ""):gsub("^%s*·%s*", ""))
		if phone then clock = clock:gsub(" left$", "") end
		local list: { Look.Fact } = { { text = land, color = C.accentGold } }
		if over then table.insert(list, { text = "Ended" }) elseif clock ~= "" then table.insert(list, { text = clock }) end
		local function number(name: string, rate: string): string
			local value, more = gui:GetAttribute(name), gui:GetAttribute(rate)
			if value == nil then return "—" end
			return Widgets.Number(value) .. (if phone or over or more == nil then "" else " +" .. Widgets.Number(more))
		end
		table.insert(list, { icon = "Gold", text = number("PersonalGold", "PersonalGoldIncome") })
		table.insert(list, { icon = "Prestige", text = number("PersonalPrestige", "PrestigePerMinute") })
		local away = tonumber(gui:GetAttribute("MilitaryCommitted")) or 0
		table.insert(list, { icon = "Troops", text = tostring(gui:GetAttribute("MilitaryAvailable") or "—") .. (if away > 0 then "+" .. away else "") })
		return list
	end
	local shownFacts = 0

	render = function()
		if screen.AbsoluteSize.X < 1 then return end
		local at = Places.For(screen)
		local phone, tall, scale = at.phone, at.button, at.scale
		local function s(value: number): number return math.ceil(value * scale) end
		local open = windows()
		local paged = panelOpen() or #open > 0
		-- With a phone's keyboard up, only the attack or offer and the line being typed stay.
		local typing = phone and Device.KeyboardTop() < math.huge
		local result = gui.VictoryOverlay.Visible
		local admin, command = adminOpen()
		-- The admin panel fills a phone up to the top line, so an attack takes that line, as it does while typing.
		local small = phone and (admin or command ~= nil)
		screen.DisplayOrder = if admin or command then OVER_ADMIN else 21
		local calm = not typing and not result and not small

		-- 1. What always shows.
		lineFrame.Visible = calm; side.Visible = calm; menuButton.Visible = calm
		local list = facts(phone)
		-- The line keeps its own labels, so a different number of facts starts it afresh.
		if #list ~= shownFacts then
			shownFacts = #list
			lineFrame:Destroy()
			lineFrame, line = Look.Line(screen)
			lineFrame.Visible = calm
		end
		line(list, at.Line)
		menuButton.Text = if paged then "Close" else "Menu"
		Look.Paint(menuButton, menuOpen)
		Places.Put(side, at.Side); Places.Put(menuButton, at.Menu)
		menuMark.Visible = gui:GetAttribute("UnreadMessages") == true and not paged; messageMark.Visible = gui:GetAttribute("UnreadMessages") == true

		-- 2. Answer now. On a phone one card, folded to one line above anything open.
		local items, gone = Answers.Look()
		for _, words in gone do table.insert(missed, words) end
		while #missed > 20 do table.remove(missed, 1) end
		for _, item in items do
			if item.attack and not attacks[item.id] then attacks[item.id] = true; front = nil end
		end
		local folded = phone and (paged or menuOpen or typing or small)
		-- With something open there is one line only. Another may be looked at for a moment; then an attack has it back.
		local kept = not (folded and items[1] and items[1].attack and os.clock() - frontAt > LOOK)
		for index, item in items do if kept and item.id == front then table.remove(items, index); table.insert(items, 1, item); break end end
		local place = if typing or small then Rect.new(at.Line.Min.X, at.Line.Min.Y, at.Menu.Max.X, at.Page.Max.Y) elseif folded then at.Page else at.Answer
		local room = if phone then 1 else math.clamp(math.floor((at.Answer.Height - (if menuOpen then s(230) else 0)) / s(150)), 1, MOST_CARDS)
		local showing = if result then 0 else math.min(#items, room)
		local under = if typing or small then at.Line.Min.Y else at.Answer.Min.Y
		local taken = under
		for index = 1, showing do
			local item, slot = items[index], card(index)
			if slot.id ~= item.id then slot.id = item.id; slot.since = os.clock() end
			local choices = {}
			for _, choice in item.choices do
				table.insert(choices, { text = choice.text, gold = choice.gold, off = choice.off, press = function()
					if os.clock() - slot.since > SETTLE and choice.press then choice.press() end
				end })
			end
			local ask: Look.Ask = { attack = item.attack, title = if folded then item.brief or item.title else item.title, detail = item.detail, time = timeLeft(item), choices = choices }
			local waiting = #items - showing
			if index == showing and waiting > 0 then
				local following = items[showing + 1]
				ask.next = if folded then "+" .. waiting else (if waiting == 1 or following.attack then following.title .. (if waiting > 1 then " +" .. waiting - 1 else "") else waiting .. " more waiting")
				ask.nextTime = if folded then nil else timeLeft(following)
				ask.nextPress = function() if os.clock() - slot.since > SETTLE then front = following.id; frontAt = os.clock(); refresh() end end
			end
			slot.frame.Visible = true
			taken += slot.set(ask, Places.Under(place, taken), tall, folded) + at.gap
		end
		for index = showing + 1, #cards do cards[index].frame.Visible = false; cards[index].id = nil end
		lowerCommand(command, if small and showing > 0 then taken - under else 0)
		local origin = screen.AbsolutePosition
		CornerMap.Also = if showing > 0 then Rect.new(origin + Vector2.new(place.Min.X, under), origin + Vector2.new(place.Max.X, taken)) else nil

		-- 3. Where a panel may go: beside the cards on a computer, under the one line on a phone.
		gui:SetAttribute("PlaceLeft", at.Page.Min.X)
		gui:SetAttribute("PlaceTop", if phone then (if folded or typing then taken else at.Page.Min.Y) else at.Page.Min.Y)
		gui:SetAttribute("PlaceRight", if phone then at.Page.Max.X else at.Answer.Min.X - at.gap)

		-- 4. News, clear of the panel and the folded line. It waits while there is no room for it.
		local message = pending[1]
		local words = if message then message.text else missed[1]
		local holds = calm and #open == 0 and not (menuOpen and phone)
		news.Visible = words ~= nil and holds
		if words then
			local from = if folded and showing > 0 then taken else at.News.Min.Y
			local right = at.News.Max.X
			if panelOpen() then right = math.min(right, (Device.Drawer(gui)) - at.gap) end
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
			Places.Put(news, Rect.new(at.News.Min.X, from, at.News.Min.X + width, from + high))
		end

		-- 5. The menu, under anything that waits for an answer.
		menuBox.Visible = menuOpen and calm
		if menuBox.Visible then
			byName.Admin.Visible = Moderation.IsStaff()
			byName.Result.Visible = gui:GetAttribute("MatchEnded") == true
			byName.Lobby.Text = if sure then "Leave?" else "Lobby"
			local shown = {}
			for _, button in entries do if button.Visible then table.insert(shown, button) end end
			local box = Places.Under(at.MenuBox, taken)
			Places.Put(menuBox, box, Look.Row(shown, s(7), s(7), box.Width - s(14), tall, 3) + s(14))
		end
	end

	local function follow()
		local wanted = Device.NewScreens() and gui:GetAttribute("WaitingRoom") ~= true and gui:GetAttribute("InLobby") ~= true and ReplicatedStorage:GetAttribute("InLobby") ~= true
		if wanted == live then return end
		live = wanted
		screen.Enabled = wanted
		menuOpen = false; aside = nil
		gui:SetAttribute("MapKey", nil)
		if wanted then
			gui:SetAttribute("MenuOpen", false)
			News.Clear()
			render()
		else
			CornerMap.Also = nil
			lowerCommand(nil, 0)
			table.clear(pending); table.clear(missed)
		end
		gui:SetAttribute("NewPlaces", wanted)
		Device.Changed:Fire()
		refresh()
	end
	workspace:GetAttributeChangedSignal("NewScreens"):Connect(follow)
	for _, attribute in { "WaitingRoom", "InLobby" } do gui:GetAttributeChangedSignal(attribute):Connect(follow) end
	for _, attribute in { "PersonalGold", "PersonalGoldIncome", "PersonalPrestige", "PrestigePerMinute", "MilitaryAvailable", "MilitaryCommitted", "MatchEnded",
		"UnreadMessages", "RealmOverviewOpen", "MilitaryContextMode" } do gui:GetAttributeChangedSignal(attribute):Connect(refresh) end
	for _, attribute in { "DominationControlled", "DominationRequired", "MatchClock" } do top:GetAttributeChangedSignal(attribute):Connect(refresh) end
	gui.ContextWorkflowPanel:GetAttributeChangedSignal("ContextOpen"):Connect(refresh)
	gui.VictoryOverlay:GetPropertyChangedSignal("Visible"):Connect(refresh)
	gui.DevicePicker:GetPropertyChangedSignal("Visible"):Connect(refresh)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
	Device.Changed.Event:Connect(refresh)
	Theme.PresentationChanged.Event:Connect(refresh)
	Moderation.StaffChanged(refresh)
	Map.SelectionChanged.Event:Connect(function() menuOpen = false; gui:SetAttribute("MapKey", nil); refresh() end)
	MatchIntent.OnChanged(function()
		table.clear(pending); table.clear(missed); table.clear(attacks); table.clear(ended)
		front = nil; menuOpen = false
		refresh()
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.Escape and not processed and menuOpen then menuOpen = false; refresh() end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		if not live then return end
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
		render()
	end)
	follow()
end

-- For tests: what is wrong on the screen right now, and the share of it that is covered.
function Screen.Check(): ({ string }, number)
	return Check.Run((Players.LocalPlayer :: any).PlayerGui.MatchScreen)
end

return Screen
