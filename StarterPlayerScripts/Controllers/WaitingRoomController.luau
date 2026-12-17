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
	local content = Widgets.Content(panel)
	local begin = Instance.new("TextButton")
	begin.Name = "StartButton"
	begin.AnchorPoint = Vector2.new(0, 1)
	begin.Position = UDim2.fromScale(0, 1)
	begin.ZIndex = Z
	Theme.applyPrimaryButton(begin, false)
	begin.Parent = panel

	local role = Widgets.Note(content, "Role", 1)
	-- A setting is a row of buttons for the host, and one line of text for everyone else.
	local rows: { any } = {}
	for index, row in Config.Rows do
		local holder = Widgets.Stack(content, row.key, 1 + index, 6)
		local line = Widgets.Line(holder, "Line", 1)
		local buttons: { [number]: TextButton } = {}
		local strip: Frame? = nil
		if #row.choices > 1 then
			local made = Instance.new("Frame")
			made.Name = "Choices"
			made.BackgroundTransparency = 1
			made.LayoutOrder = 2
			made.ZIndex = Z
			for choiceIndex, choice in row.choices do
				local button = Instance.new("TextButton")
				button.Name = "Choice" .. choiceIndex
				button.Text = choice.text
				button.Position = UDim2.new((choiceIndex - 1) / #row.choices, if choiceIndex == 1 then 0 else 4, 0, 0)
				button.Size = UDim2.new(1 / #row.choices, if choiceIndex == 1 or choiceIndex == #row.choices then -4 else -8, 1, 0)
				button.ZIndex = Z
				Theme.applySecondaryButton(button, true)
				button.Parent = made
				button.Activated:Connect(function()
					if not starting then MatchIntent.Send(intent, "ChooseSetting", row.key, choice.value) end
				end)
				buttons[choiceIndex] = button
			end
			made.Parent = holder
			strip = made
		end
		table.insert(rows, { row = row, line = line, strip = strip, buttons = buttons })
	end
	local ending = Widgets.Note(content, "Ending", 20)
	local count = Widgets.Section(content, "Count", 21)
	local people = Widgets.Note(content, "People", 22)
	Theme.applyText(people, "Body")
	people.TextYAlignment = Enum.TextYAlignment.Top

	-- StrategyPresentationController places the panel itself, like every other panel.
	local function layout()
		local scale = Theme.Presentation.UIScale
		local control = math.ceil(38 * scale)
		for _, item in rows do if item.strip then item.strip.Size = UDim2.new(1, 0, 0, math.ceil(34 * scale)) end end
		begin.Size = UDim2.new(1, 0, 0, control)
		content.Size = UDim2.new(1, 0, 1, -30 - control - 12)
	end

	local function render()
		local waiting = setup ~= nil and setup.waiting == true
		panel.Visible = waiting
		gui:SetAttribute("WaitingRoom", waiting)
		if not waiting then return end
		local hosting = setup.hostId == player.UserId
		local host, names = "the host", {}
		for _, person in setup.people do
			local note = if person.userId == setup.hostId then "host" elseif not person.here then "joining" else nil
			if person.userId == setup.hostId then host = person.name end
			table.insert(names, person.name .. (if note then "  (" .. note .. ")" else ""))
		end
		role.Text = if hosting then "You're the host. Pick the settings, then start." else host .. " picks the settings and starts the match."
		for _, item in rows do
			local value = setup.settings[item.row.key]
			local pick = hosting and item.strip ~= nil
			item.line.Set(item.row.name, if pick then "" else Config.Text(item.row.key, value) or "")
			if item.strip then item.strip.Visible = pick end
			for index, button in item.buttons do
				if item.row.choices[index].value == value then Theme.applyPrimaryButton(button, true) else Theme.applySecondaryButton(button, true) end
			end
		end
		ending.Text = if setup.settings.length == 0 then "The match lasts until someone holds enough land."
			else "Near the end, winning takes less and less land."
		count.Text = string.format("Players (%d)", #names)
		people.Text = table.concat(names, "\n")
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
