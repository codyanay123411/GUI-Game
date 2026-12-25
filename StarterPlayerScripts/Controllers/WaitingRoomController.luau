--!strict
-- The waiting room before a match: the settings, who is here and the start.
-- The server decides everything; this shows it, and asks on the host's behalf. Chat is the Messages panel beside it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local SocialService = game:GetService("SocialService")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Config = require(ReplicatedStorage.Shared.Config.MatchSettingsConfig)
local Widgets = require(script.Parent.PanelWidgets)
local Controller = {}
-- For the war room, which shows the same things on its walls and bar: what the server last said, and each change.
Controller.Changed = Instance.new("BindableEvent")
Controller.Setup = nil :: any
Controller.Starting = false
local started = false
local Z = 21

function Controller.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local intent = remotes:WaitForChild("VictoryClientEvent") :: RemoteEvent
	local setup: any = nil
	local starting = false

	local panel = Instance.new("Frame")
	panel.Name = "WaitingRoom"
	panel.Active = true
	panel.Visible = false
	panel.ZIndex = Z - 1
	Theme.applyPanel(panel)
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do (pad :: any)[side] = UDim.new(0, 16) end
	pad.Parent = panel
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Text = "Waiting room"
	title.Size = UDim2.new(1, 0, 0, 24)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = Z
	Theme.applyText(title, "Heading")
	title.Parent = panel
	local leave = Instance.new("TextButton")
	leave.Name = "LobbyButton"
	leave.Text = "Lobby"
	leave.AnchorPoint = Vector2.new(1, 0)
	leave.Position = UDim2.new(1, 0, 0, -4)
	leave.ZIndex = Z + 1
	Theme.applySecondaryButton(leave, true)
	leave.Parent = panel
	function Controller.Leave() MatchIntent.Send(intent, "Leave") end
	leave.Activated:Connect(Controller.Leave)
	local invite = Instance.new("TextButton")
	invite.Name = "InviteButton"
	invite.Text = "Invite"
	invite.AnchorPoint = Vector2.new(1, 0)
	invite.ZIndex = Z + 1
	Theme.applySecondaryButton(invite, true)
	invite.Parent = panel
	function Controller.Invite() MatchIntent.Send(intent, "Invite") end
	invite.Activated:Connect(Controller.Invite)
	local content = Widgets.Content(panel)
	local begin = Instance.new("TextButton")
	begin.Name = "StartButton"
	begin.AnchorPoint = Vector2.new(0, 1)
	begin.Position = UDim2.fromScale(0, 1)
	begin.ZIndex = Z
	Theme.applyPrimaryButton(begin, false)
	begin.Parent = panel

	local role = Widgets.Note(content, "Role", 1)
	local notice = Widgets.Note(content, "Notice", 2)
	notice.TextColor3 = Theme.Colors.accentGold
	-- A setting is a row of buttons for the host, and one line of text for everyone else.
	local rows: { any } = {}
	for index, row in Config.Rows do
		local holder = Widgets.Stack(content, row.key, 2 + index, 6)
		local line = Widgets.Line(holder, "Line", 1)
		table.insert(rows, { row = row, line = line, holder = holder, choices = nil, offered = {}, made = "" })
	end
	-- The buttons follow what the picked map allows.
	local function offer(item: any, mapId: any)
		local offered = Config.Choices(item.row.key, mapId)
		local texts = {}
		for _, choice in offered do table.insert(texts, choice.text) end
		local made = table.concat(texts, "|")
		if made == item.made then return end
		if item.choices then item.choices.Root:Destroy(); item.choices = nil end
		item.made, item.offered = made, offered
		if #offered < 2 then return end
		item.choices = Widgets.Choices(item.holder, "Choices", 2, texts, function(picked)
			if not starting then MatchIntent.Send(intent, "ChooseSetting", item.row.key, offered[picked].value) end
		end)
	end
	local ending = Widgets.Note(content, "Ending", 30)
	local count = Widgets.Section(content, "Count", 31)
	local list = Widgets.Stack(content, "People", 32, 6)
	local people: { any } = {}
	local ids: { number } = {}
	local removing: number? = nil -- Pressed once; a second press removes them.

	-- StrategyPresentationController places the panel itself, like every other panel.
	local canInvite = false
	local function layout()
		local scale = Theme.Presentation.UIScale
		local control = math.ceil(38 * scale)
		begin.Size = UDim2.new(1, 0, 0, control)
		leave.Size = UDim2.fromOffset(math.ceil(76 * scale), math.ceil(28 * scale))
		invite.Position = UDim2.new(1, -leave.Size.X.Offset - 8, 0, -4)
		invite.Size = leave.Size
		-- In the war room these three are at the foot of the screen and under your crest.
		local room = gui:GetAttribute("InRoom") == true
		begin.Visible = not room; leave.Visible = not room; invite.Visible = canInvite and not room
		content.Size = UDim2.new(1, 0, 1, if room then -34 else -30 - control - 12)
	end

	-- Roblox's own window, where the player picks friends. The server sends what it needs.
	local function showInvite(data: any)
		local opened = typeof(data.invite) == "string" and pcall(function()
			assert(SocialService:CanSendGameInviteAsync(player))
			local options = Instance.new("ExperienceInviteOptions")
			options.PromptMessage = "Invite friends to this match"
			options.LaunchData = data.invite
			SocialService:PromptGameInvite(player, options)
		end)
		if opened then return end
		invite.Text = "Can't now"
		Controller.Changed:Fire()
		task.delay(3, function() invite.Text = "Invite"; Controller.Changed:Fire() end)
	end
	local moves = remotes:WaitForChild("LobbyServerEvent") :: RemoteEvent
	moves.OnClientEvent:Connect(function(kind, data) if kind == "Invite" and typeof(data) == "table" then showInvite(data) end end)

	-- How a match without a host starts.
	local function countdown(): string
		if #setup.people < 2 then return "Start now, or wait for others to join." end
		local left = if setup.startsAt then math.max(0, math.ceil(setup.startsAt - workspace:GetServerTimeNow())) else 0
		return string.format("Starts in %d seconds, or when everyone is ready.", left)
	end

	local render: () -> ()
	local function person(index: number): any
		if people[index] then return people[index] end
		local row = Widgets.ActionRow(list, "Person" .. index, index, false, function()
			local id = ids[index]
			if removing == id then
				removing = nil
				MatchIntent.Send(intent, "RemovePlayer", id)
			else
				removing = id
				task.delay(4, function() if removing == id then removing = nil;render() end end)
			end
			render()
		end)
		people[index] = row
		return row
	end

	render = function()
		local waiting = setup ~= nil and setup.waiting == true
		local open = waiting and ReplicatedStorage:GetAttribute("InLobby") ~= true
		-- In the war room the panel opens from a board, the crest or People.
		panel.Visible = open and (gui:GetAttribute("InRoom") ~= true or gui:GetAttribute("RoomPanel") ~= nil)
		-- In the war room the settings and the people are two pages.
		local page = if gui:GetAttribute("InRoom") then gui:GetAttribute("RoomPanel") else nil
		title.Text = if page == "Settings" then "Match settings" elseif page == "People" then "People" else "Waiting room"
		gui:SetAttribute("WaitingRoom", waiting)
		Controller.Setup = if open then setup else nil
		Controller.Starting = starting
		if not open then Controller.Changed:Fire(); return end
		local hosting = setup.hostId == player.UserId
		local host = "the host"
		local ready = false
		for index, guest in setup.people do
			local isHost = guest.userId == setup.hostId
			if isHost then host = guest.name end
			if guest.userId == player.UserId then ready = guest.ready end
			ids[index] = guest.userId
			local row = person(index)
			row.Root.Visible = true
			local sure = removing == guest.userId
			row.Set(guest.name .. (if isHost then "  (host)" elseif not guest.here then "  (joining)" elseif guest.ready then "  (ready)" else ""), "",
				if not hosting or isHost then nil elseif sure then "Sure?" else "Remove")
			if sure then Theme.applyDangerButton(row.Button) else Theme.applySecondaryButton(row.Button, true) end
		end
		for index = #setup.people + 1, #people do people[index].Root.Visible = false end
		canInvite = hosting or setup.settings.join == "anyone"
		role.Text = if setup.hostless then countdown() elseif hosting then "You're the host. Pick the settings, then start." else host .. " picks the settings and starts the match."
		notice.Text = setup.notice or ""
		role.Visible = page ~= "People"
		notice.Visible = setup.notice ~= nil and hosting and page ~= "People"
		ending.Visible = page ~= "People"
		count.Visible = page ~= "Settings"; list.Visible = page ~= "Settings"
		for _, item in rows do
			item.holder.Visible = page ~= "People"
			local value = setup.settings[item.row.key]
			offer(item, setup.settings.map)
			local pick = hosting and item.choices ~= nil
			item.line.Set(item.row.name, if pick then "" else Config.Text(item.row.key, value, setup.settings.map) or "")
			if not item.choices then continue end
			item.choices.Root.Visible = pick
			local current = 0
			for index, choice in item.offered do if choice.value == value then current = index end end
			-- Everyone already here must fit.
			local key, offered = item.row.key, item.offered
			item.choices.Set(current, function(index)
				local here = #setup.people
				return (key == "players" and offered[index].value < here) or (key == "map" and Config.MostPlayers(offered[index].value) < here)
			end)
		end
		ending.Text = if setup.settings.length == 0 then "The match lasts until someone holds enough land."
			else "Near the end, winning takes less and less land."
		count.Text = string.format("Players (%d of %d)", #setup.people, setup.settings.players)
		begin.Active = (hosting or setup.hostless) and not starting
		if setup.hostless and ready then Theme.applySecondaryButton(begin, begin.Active) else Theme.applyPrimaryButton(begin, begin.Active) end
		begin.Text = if starting then "Starting…"
			elseif setup.hostless and #setup.people > 1 then (if ready then "Not ready" else "Ready")
			elseif hosting or setup.hostless then "Start match" else "Waiting for " .. host
		layout()
		Controller.Changed:Fire()
	end
	for _, attribute in { "InRoom", "RoomPanel" } do gui:GetAttributeChangedSignal(attribute):Connect(function() render() end) end

	-- What the start button says and whether it can be pressed.
	function Controller.StartButton(): (string, boolean) return begin.Text, begin.Active end
	function Controller.InviteButton(): (string, boolean) return invite.Text, canInvite end
	function Controller.Press()
		if not begin.Active then return end
		if setup.hostless then
			local ready = false
			for _, guest in setup.people do if guest.userId == player.UserId then ready = guest.ready end end
			MatchIntent.Send(intent, "SetReady", #setup.people < 2 or not ready)
			return
		end
		starting = true
		render()
		MatchIntent.Send(intent, "StartMatch")
		-- The room closes when the match begins. If it doesn't, the host can try again.
		task.delay(5, function()
			starting = false
			render()
		end)
	end
	begin.Activated:Connect(Controller.Press)
	MatchIntent.ConnectPush(remotes:WaitForChild("VictoryServerEvent") :: RemoteEvent, function(kind, payload)
		if kind ~= "Setup" then return end
		local ok, decoded = pcall(function() return HttpService:JSONDecode(payload) end)
		if not ok or typeof(decoded) ~= "table" then return end
		setup = decoded
		render()
	end)
	MatchIntent.OnChanged(function()
		setup, starting = nil, false
		render()
	end)
	Theme.PresentationChanged.Event:Connect(function() task.defer(render) end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if panel.Visible and setup and setup.hostless then role.Text = countdown() end
		end
	end)
	panel.Parent = gui
	layout()
	MatchIntent.Send(intent, "Ready")
end

return Controller
