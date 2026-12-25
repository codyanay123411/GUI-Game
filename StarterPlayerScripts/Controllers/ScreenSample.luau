--!strict
-- GUI step 1 only: the new look and places, filled with made-up examples over the real map. Nothing here does anything
-- in the match. Studio only, and off unless the attribute `ScreenSample` on Workspace names one of the cases below.
-- Goes away once the real screens use these places.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Maps = require(ReplicatedStorage.Shared.Config.ValePrototypeMap)
local Places = require(script.Parent.ScreenPlaces)
local Look = require(script.Parent.ScreenLook)
local Check = require(script.Parent.ScreenCheck)
local MapSheet = require(script.Parent.MapSheet)
local Device = require(script.Parent.DeviceController)
local Settings = require(script.Parent.GameSettingsController)
local C = Theme.Colors
local Sample = {}

type State = { walk: boolean?, menu: boolean?, page: boolean?, chat: boolean?, attack: boolean?, offer: boolean?, province: boolean?, troops: boolean?, news: string? }
local CASES: { [string]: State } = {
	Quiet = {},
	News = { news = "Oren took Thornbay." },
	Province = { province = true },
	Attack = { attack = true, offer = true, province = true, news = "Oren took Thornbay." },
	Offer = { offer = true },
	Troops = { attack = true, troops = true },
	Menu = { menu = true },
	MenuAttack = { menu = true, attack = true, offer = true },
	Page = { page = true },
	PageAttack = { page = true, attack = true, offer = true },
	Walk = { walk = true },
	WalkAttack = { walk = true, attack = true },
	WalkChat = { walk = true, chat = true },
	WalkChatAttack = { walk = true, chat = true, attack = true },
	WalkMenu = { walk = true, menu = true },
	WalkMenuAttack = { walk = true, menu = true, attack = true },
}
-- Parts of today's screen that stay while the sample shows: the land and what is drawn on it.
local KEEP = { MapView = true, RulerCrests = true, ProvinceLabels = true }

local function build(playerGui: PlayerGui, old: ScreenGui): () -> ()
	local screen = Instance.new("ScreenGui")
	screen.Name = "ScreenSample"; screen.ResetOnSpawn = false; screen.DisplayOrder = 20; screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Settings.RegisterPresentationRoot(screen)
	screen.Parent = playerGui
	local state: State = {}
	local render: () -> ()
	local key = function(name: string): string? return if Device.IsPhone() or Device.UsesTouch() then nil else name end
	local ends = os.clock() + 34
	local function left(extra: number): string return math.max(0, math.ceil(ends + extra - os.clock())) .. "s" end

	local _, line = Look.Line(screen)
	local lineFrame = screen:FindFirstChild("TopLine") :: Frame
	local side = Look.Button(screen, "Find me", false, function() if state.walk then state.chat = not state.chat; state.menu = false; render() end end)
	side.Name = "Side"
	local menuButton = Look.Button(screen, "Menu", false, function() state.menu = not state.menu; state.page = false; state.chat = false; render() end, key("G"))
	local switchFrame, switch = Look.Switch(screen, function(walk) state = { walk = walk, attack = state.attack, offer = state.offer }; render() end, key("M"))
	local small = Look.Panel(screen, "SmallMap", "Offer")
	small.BackgroundColor3 = MapSheet.Sea
	local paint = MapSheet.Draw(small, Maps, 2)
	local looks = {}
	for index, province in Maps.territories do
		local color = if index <= 5 then Color3.fromRGB(196, 58, 58) elseif index <= 9 then Color3.fromRGB(72, 116, 206) elseif index > 13 and index <= 17 then Color3.fromRGB(212, 158, 62) else RealmColors.Unclaimed
		looks[province.id] = { fill = color, rim = Color3.fromRGB(60, 62, 66) }
	end
	paint(looks)

	local news = Look.Panel(screen, "News")
	local newsWords = Look.Text(news, "Body", true)
	newsWords.TextColor3 = C.textPrimary

	-- Chat while walking: one typing line in the news place, with the last lines under it. The room stays in view.
	local chat = Look.Panel(screen, "WalkChat")
	local typing = Look.Input(chat, "Typing", "Message")
	local send = Look.Button(chat, "Send", true)
	local lines = { Look.Text(chat, "Body"), Look.Text(chat, "Body") }
	local said = { { "Mira", "Everyone ready?", "7AA7F2" }, { "Oren", "One minute.", "6FCF7F" } }
	for index, label in lines do
		label.Name = "Said" .. index; label.RichText = true
		label.Text = `<font color="#{said[index][3]}"><b>{said[index][1]}</b></font> {said[index][2]}`
	end

	local answer, ask = Look.Ask(screen)
	local second, askSecond = Look.Ask(screen)
	second.Name = "AnswerNext"

	local here = Look.Panel(screen, "Here")
	local hereTitle, hereNote = Look.Text(here, "Heading"), Look.Text(here, "Body")
	hereTitle.Name, hereNote.Name = "Title", "Note"
	hereNote.TextXAlignment = Enum.TextXAlignment.Right
	local function row(names: { string }, gold: (string) -> boolean, press: ((string) -> ())?): { TextButton }
		local made = {}
		for index, name in names do
			table.insert(made, Look.Button(here, name, gold(name), if press then function() press(name) end else nil, if #names == 4 then key(tostring(index)) else nil))
		end
		return made
	end
	local actions = row({ "Attack", "Diplomacy", "Message", "Info" }, function(name) return name ~= "Info" end)
	local shares = row({ "10%", "25%", "35%", "50%", "75%", "100%" }, function(name) return name == "75%" end)
	for _, button in shares do button.Name = "Share" .. button.Name end
	local defend = row({ "Defend with 750", "Back" }, function(name) return name ~= "Back" end, function(name)
		state.troops = false
		if name ~= "Back" then state.attack = false end
		render()
	end)
	local start = Look.Button(screen, "Start match", true, nil, key("F"))
	start.Name = "Start"

	local menuBox = Look.Panel(screen, "MenuBox")
	local function open(name: string) if name == "Messages" or name == "Chat" or name == "Settings" then state.page = true; state.menu = false; render() end end
	local function menuRow(names: { string }): { TextButton }
		local made = {}
		for _, name in names do table.insert(made, Look.Button(menuBox, name, false, function() open(name) end)) end
		return made
	end
	local mapMenu = menuRow({ "Realm", "Titles", "Economy", "Messages", "Players", "Map key", "Report", "Device", "Lobby" })
	local walkMenu = menuRow({ "Invite", "Settings", "Lobby", "Players", "Report", "Device" })

	local page = Look.Panel(screen, "Page")
	local pageTitle = Look.Text(page, "Heading"); pageTitle.Text = "Messages"; pageTitle.Name = "Title"
	local close = Look.Button(page, "Close", false, function() state.page = false; render() end)
	-- The theme repaints anything called just "Close".
	close.Name = "ClosePage"
	local tabs = { Look.Button(page, "Diplomatic", true), Look.Button(page, "Allies"), Look.Button(page, "Realm") }
	local pageLines = { Look.Text(page, "Body"), Look.Text(page, "Body") }
	pageLines[1].Text = '<font color="#7AA7F2"><b>Mira</b></font> Leave Ironlea and we have peace.'
	pageLines[2].Text = '<font color="#6FCF7F"><b>Oren</b></font> I can ride in a minute.'
	for index, label in pageLines do label.RichText = true; label.Name = "Line" .. index end
	local draft = Look.Input(page, "Draft", "Message")
	local pageSend = Look.Button(page, "Send", true)

	local function attackAsk(): Look.Ask
		return { attack = true, title = "Ironlea attacked", detail = "by Mira", time = left(0),
			-- A page is only put aside; it comes back as it was, typed words and all.
			choices = { { text = "Choose troops", gold = true, press = function() state.troops = true; state.menu = false; state.chat = false; render() end } } }
	end
	local function offerAsk(): Look.Ask
		local function done() state.offer = false; render() end
		return { title = "Oren: alliance?", time = left(21), choices = { { text = "Accept", gold = true, press = done }, { text = "Decline", press = done } } }
	end

	render = function()
		if screen.AbsoluteSize.X < 1 then return end
		local at = Places.For(screen)
		local phone, tall = at.phone, at.button
		local function s(value: number): number return math.ceil(value * at.scale) end
		local paged = state.page == true and not state.troops
		-- 1. What always shows.
		lineFrame.Visible = not state.walk
		line({
			{ text = if phone then "4/23" else "4 of 23 provinces", color = C.accentGold }, { text = "29:26" },
			{ icon = "Gold", text = if phone then "1,240" else "1,240 +40" }, { icon = "Prestige", text = if phone then "5,045" else "5,045 +88" }, { icon = "Troops", text = "100+800" },
		}, at.Line)
		side.Text = if state.walk then "Chat" else (if key("V") then `Find me  <font size="{Theme.AppliedTextSize(11)}" transparency="0.35">V</font>` else "Find me")
		Look.Paint(side, state.walk and state.chat); Look.Paint(menuButton, state.menu)
		Places.Put(side, at.Side); Places.Put(menuButton, at.Menu)
		switch(state.walk == true, at.Switch)
		-- In the war room the big map is on the wall, so the small one hides.
		small.Visible = not state.walk
		Places.Put(small, at.SmallMap)

		-- 2. Answer now. It shows whatever else is open; on a phone it folds to one line above a page or the menu.
		local waiting: { Look.Ask } = {}
		if state.attack and not state.troops then table.insert(waiting, attackAsk()) end
		if state.offer then table.insert(waiting, offerAsk()) end
		local folded = phone and (paged or state.menu == true)
		local taken = at.Answer.Min.Y
		answer.Visible, second.Visible = #waiting > 0, false
		if #waiting > 0 then
			if phone and waiting[2] then waiting[1].next = "Next: Oren's offer"; waiting[1].nextTime = waiting[2].time end
			local place = if folded then Rect.new(at.Page.Min.X, at.Page.Min.Y, at.Page.Max.X, at.Page.Max.Y) else at.Answer
			taken += ask(waiting[1], place, tall, folded) + at.gap
			if not phone and waiting[2] then
				second.Visible = true
				taken += askSecond(waiting[2], Places.Under(at.Answer, taken), tall) + at.gap
			end
		end

		-- 3. News. An attack that waits for an answer is not news as well.
		chat.Visible = state.walk == true and state.chat == true and not state.menu and not paged
		news.Visible = state.news ~= nil and not chat.Visible and not paged and not (state.menu and phone)
		newsWords.Text = state.news or ""
		newsWords.Position = UDim2.fromOffset(s(9), 0); newsWords.Size = UDim2.new(1, -s(18), 1, 0)
		Places.Put(news, at.News)
		local sendWide = Places.Measure("Send", 14, true) + s(20)
		local chatPlace = Rect.new(at.News.Min.X, at.News.Min.Y, at.News.Max.X, at.Page.Max.Y)
		Places.Put(chat, chatPlace, tall + 8 + s(20) * 2 + 4)
		local typed = typing.Parent :: Frame
		typed.Position = UDim2.fromOffset(4, 4); typed.Size = UDim2.new(1, -sendWide - 12, 0, tall)
		send.Position = UDim2.new(1, -sendWide - 4, 0, 4); send.Size = UDim2.fromOffset(sendWide, tall)
		for index, label in lines do label.Position = UDim2.fromOffset(s(9), tall + 8 + (index - 1) * s(20)); label.Size = UDim2.new(1, -s(18), 0, s(20)) end

		-- 4. Here.
		local covered = paged or state.menu == true and phone
		here.Visible = (state.province or state.troops) == true and not covered
		for _, button in actions do button.Visible = not state.troops end
		for _, group in { shares, defend } do for _, button in group do button.Visible = state.troops == true end end
		hereTitle.Text = if state.troops then "Defend Ironlea" else "Greyfen"
		hereNote.Text = if state.troops then `750 of 1,000 · {left(0)}` else "Mira · Rival"
		local pad, wide = s(7), at.Here.Width - s(14)
		local noteWide = Places.Measure(hereNote.Text, 14) + 4
		hereTitle.Position = UDim2.fromOffset(pad + 3, s(5)); hereTitle.Size = UDim2.fromOffset(wide - noteWide - 12, s(20))
		hereNote.Position = UDim2.new(1, -noteWide - pad - 3, 0, s(5)); hereNote.Size = UDim2.fromOffset(noteWide, s(20))
		local y = s(29)
		if state.troops then
			y += Look.Row(shares, pad, y, wide, tall) + s(5)
			y += Look.Row(defend, pad, y, wide, tall)
		else y += Look.Row(actions, pad, y, wide, tall) end
		Places.Put(here, at.Here, y + pad, true)
		start.Visible = state.walk == true and not covered and not state.troops
		local startWide = Places.Measure("Start match", 14, true) + s(70)
		start.Size = UDim2.fromOffset(startWide, tall); start.Position = UDim2.fromOffset(math.floor((screen.AbsoluteSize.X - startWide) / 2), at.Here.Max.Y - tall)

		-- 5. The menu and pages start under anything that waits for an answer.
		menuBox.Visible = state.menu == true
		for _, button in mapMenu do button.Visible = not state.walk end
		for _, button in walkMenu do button.Visible = state.walk == true end
		local place = Places.Under(at.MenuBox, taken)
		Places.Put(menuBox, place, Look.Row(if state.walk then walkMenu else mapMenu, pad, pad, place.Width - pad * 2, tall, 3) + pad * 2)
		page.Visible = paged
		local body = if phone then Places.Under(at.Page, taken) else at.Page
		Places.Put(page, body)
		local closeWide = Places.Measure("Close", 14, true) + s(22)
		pageTitle.Position = UDim2.fromOffset(pad + 3, pad); pageTitle.Size = UDim2.fromOffset(body.Width - closeWide - pad * 3, tall)
		close.Position = UDim2.new(1, -closeWide - pad, 0, pad); close.Size = UDim2.fromOffset(closeWide, tall)
		local down = pad + tall + s(5)
		down += Look.Row(tabs, pad, down, body.Width - pad * 2, tall) + s(5)
		for index, label in pageLines do label.Position = UDim2.fromOffset(pad + 3, down + (index - 1) * s(22)); label.Size = UDim2.new(1, -pad * 2 - 6, 0, s(22)) end
		local drafted = draft.Parent :: Frame
		drafted.Position = UDim2.new(0, pad, 1, -tall - pad); drafted.Size = UDim2.new(1, -sendWide - pad * 2 - 5, 0, tall)
		pageSend.Position = UDim2.new(1, -sendWide - pad, 1, -tall - pad); pageSend.Size = UDim2.fromOffset(sendWide, tall)
	end

	local function pick()
		state = table.clone(CASES[tostring(workspace:GetAttribute("ScreenSample"))] or CASES.Quiet)
		ends = os.clock() + 34
		render()
	end
	-- Today's screen stays running underneath; only its boxes are out of the way.
	local hidden: { [GuiObject]: boolean } = {}
	local function clear()
		local stage = old:FindFirstChild("MapStage")
		for _, group in { old :: Instance, stage :: Instance } do
			for _, item in if group then group:GetChildren() else {} do
				if item:IsA("GuiObject") and item ~= stage and not KEEP[item.Name] and item.Visible then hidden[item] = true; item.Visible = false end
			end
		end
	end
	local links = {
		RunService.PreRender:Connect(clear),
		screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(render),
		Device.Changed.Event:Connect(render), Theme.PresentationChanged.Event:Connect(render),
		workspace:GetAttributeChangedSignal("ScreenSample"):Connect(pick),
	}
	local ticking = task.spawn(function() while true do task.wait(1); if state.attack or state.offer then render() end end end)
	pick()
	return function()
		task.cancel(ticking)
		for _, link in links do link:Disconnect() end
		for item in hidden do if item.Parent then item.Visible = true end end
		screen:Destroy()
		Device.Changed:Fire()
	end
end

-- For tests: what is wrong on the sample right now, and the share of the screen it covers.
function Sample.Check(): ({ string }, number)
	local screen = (Players.LocalPlayer :: any).PlayerGui:FindFirstChild("ScreenSample")
	if not screen then return { "The sample is off" }, 0 end
	return Check.Run(screen)
end
Sample.Cases = CASES

function Sample.Start()
	if not RunService:IsStudio() then return end
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local old = playerGui:WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local stop: (() -> ())? = nil
	local function refresh()
		local wanted = CASES[tostring(workspace:GetAttribute("ScreenSample"))] ~= nil
		if wanted and not stop then stop = build(playerGui, old) elseif not wanted and stop then stop(); stop = nil end
	end
	workspace:GetAttributeChangedSignal("ScreenSample"):Connect(refresh)
	refresh()
end

return Sample
