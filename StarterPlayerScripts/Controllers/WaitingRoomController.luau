--!strict
-- The waiting room before a match: the settings, who is here and the start.
-- The server decides everything; this shows it, and asks on the host's behalf. Chat is the Messages panel beside it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Config = require(ReplicatedStorage.Shared.Config.MatchSettingsConfig)
local Widgets = require(script.Parent.PanelWidgets)
local Controller = {}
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
	leave.Activated:Connect(function() MatchIntent.Send(intent, "Leave") end)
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
		local choices: any = nil
		if #row.choices > 1 then
			local texts = {}
			for _, choice in row.choices do table.insert(texts, choice.text) end
			choices = Widgets.Choices(holder, "Choices", 2, texts, function(picked)
				if not starting then MatchIntent.Send(intent, "ChooseSetting", row.key, row.choices[picked].value) end
			end)
		end
		table.insert(rows, { row = row, line = line, choices = choices })
	end
	local ending = Widgets.Note(content, "Ending", 30)
	local count = Widgets.Section(content, "Count", 31)
	local list = Widgets.Stack(content, "People", 32, 6)
	local people: { any } = {}
	local ids: { number } = {}
	local removing: number? = nil -- Pressed once; a second press removes them.

	-- StrategyPresentationController places the panel itself, like every other panel.
	local function layout()
		local scale = Theme.Presentation.UIScale
		local control = math.ceil(38 * scale)
		begin.Size = UDim2.new(1, 0, 0, control)
		leave.Size = UDim2.fromOffset(math.ceil(76 * scale), math.ceil(28 * scale))
		content.Size = UDim2.new(1, 0, 1, -30 - control - 12)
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
		panel.Visible = waiting and ReplicatedStorage:GetAttribute("InLobby") ~= true
		gui:SetAttribute("WaitingRoom", waiting)
		if not panel.Visible then return end
		local hosting = setup.hostId == player.UserId
		local host = "the host"
		for index, guest in setup.people do
			local isHost = guest.userId == setup.hostId
			if isHost then host = guest.name end
			ids[index] = guest.userId
			local row = person(index)
			row.Root.Visible = true
			local sure = removing == guest.userId
			row.Set(guest.name .. (if isHost then "  (host)" elseif not guest.here then "  (joining)" else ""), "",
				if not hosting or isHost then nil elseif sure then "Sure?" else "Remove")
			if sure then Theme.applyDangerButton(row.Button) else Theme.applySecondaryButton(row.Button, true) end
		end
		for index = #setup.people + 1, #people do people[index].Root.Visible = false end
		role.Text = if hosting then "You're the host. Pick the settings, then start." else host .. " picks the settings and starts the match."
		notice.Text = setup.notice or ""
		notice.Visible = setup.notice ~= nil and hosting
		for _, item in rows do
			local value = setup.settings[item.row.key]
			local pick = hosting and item.choices ~= nil
			item.line.Set(item.row.name, if pick then "" else Config.Text(item.row.key, value) or "")
			if not item.choices then continue end
			item.choices.Root.Visible = pick
			local current = 0
			for index, choice in item.row.choices do if choice.value == value then current = index end end
			-- The limit can't go below the people already here.
			item.choices.Set(current, if item.row.key == "players" then function(index) return item.row.choices[index].value < #setup.people end else nil)
		end
		ending.Text = if setup.settings.length == 0 then "The match lasts until someone holds enough land."
			else "Near the end, winning takes less and less land."
		count.Text = string.format("Players (%d of %d)", #setup.people, setup.settings.players)
		begin.Active = hosting and not starting
		Theme.applyPrimaryButton(begin, begin.Active)
		begin.Text = if starting then "Starting…" elseif hosting then "Start match" else "Waiting for " .. host
		layout()
	end

	begin.Activated:Connect(function()
		if not begin.Active then return end
		starting = true
		render()
		MatchIntent.Send(intent, "StartMatch")
		-- The room closes when the match begins. If it doesn't, the host can try again.
		task.delay(5, function()
			starting = false
			render()
		end)
	end)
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
	panel.Parent = gui
	layout()
	MatchIntent.Send(intent, "Ready")
end

return Controller
