--!strict
-- The lobby: going back to a match, hosting one and the list of open ones. Also the notice, in any server,
-- that covers the screen while a player is moved to another. The server decides; this shows and asks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local LoadingScreen = require(game:GetService("ReplicatedFirst"):WaitForChild("LoadingScreen"))
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Config = require(ReplicatedStorage.Shared.Config.MatchSettingsConfig)
local Look = require(script.Parent.ScreenLook)
local Widgets = require(script.Parent.PanelWidgets)
local Controller = {}
local started = false
local Z = 21

local function moveNotice(gui: ScreenGui): (string, string) -> ()
	local overlay = Instance.new("Frame")
	overlay.Name = "MoveNotice"
	overlay.Active = true
	overlay.Visible = false
	-- Reaches past the edges, so the strip behind the Roblox buttons is covered too.
	overlay.Position = UDim2.fromOffset(0, -100)
	overlay.Size = UDim2.new(1, 0, 1, 200)
	overlay.BorderSizePixel = 0
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.45
	overlay.ZIndex = 200
	overlay:SetAttribute("SemanticColor", true)
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.new(1, -48, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.ZIndex = 201
	card.Parent = overlay
	Theme.applyPanel(card)
	local most = Instance.new("UISizeConstraint")
	most.MaxSize = Vector2.new(440, math.huge)
	most.Parent = card
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do (pad :: any)[side] = UDim.new(0, 20) end
	pad.Parent = card
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 16)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = card
	local label = Instance.new("TextLabel")
	label.Name = "Message"
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextWrapped = true
	label.ZIndex = 202
	Theme.applyText(label, "Heading")
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Parent = card
	local close = Instance.new("TextButton")
	close.Name = "Continue"
	close.Text = "OK"
	close.Size = UDim2.fromOffset(140, 38)
	close.LayoutOrder = 2
	close.ZIndex = 202
	Theme.applyPrimaryButton(close, true)
	close.Parent = card
	overlay.Parent = gui
	local function show(on: boolean)
		overlay.Visible = on
		gui:SetAttribute("MoveNotice", on)
	end
	close.Activated:Connect(function() show(false) end)
	return function(state: string, message: string)
		label.Text = message
		close.Visible = state == "failed"
		show(true)
	end
end

function Controller.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local notice = moveNotice(gui)
	local push = remotes:WaitForChild("LobbyServerEvent") :: RemoteEvent
	local showLobby: ((any) -> ())? = nil
	push.OnClientEvent:Connect(function(kind, data)
		if typeof(data) ~= "table" then return end
		if kind == "Move" then
			local state, text = tostring(data.state), tostring(data.text)
			-- The notice still runs underneath: it holds the map still, and shows a failure once the cover has gone.
			notice(state, text)
			if state == "moving" then
				LoadingScreen.Show(text)
				-- Between the two servers no script runs, so Roblox shows a still copy of the cover.
				pcall(function() TeleportService:SetTeleportGui(LoadingScreen.TeleportCopy()) end)
			else
				LoadingScreen.Hide()
			end
		elseif kind == "Lobby" and showLobby then showLobby(data) end
	end)
	if ReplicatedStorage:GetAttribute("InLobby") ~= true then return end

	local panel = Instance.new("Frame")
	panel.Name = "LobbyPanel"
	panel.Active = true
	panel.ZIndex = Z - 1
	Theme.applyPanel(panel)
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do (pad :: any)[side] = UDim.new(0, 16) end
	pad.Parent = panel
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Text = "Lobby"
	title.Size = UDim2.new(1, 0, 0, 24)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = Z
	Theme.applyText(title, "Heading")
	title.Parent = panel
	local content = Widgets.Content(panel)
	local intent: RemoteEvent? = nil
	local function ask(action: string, value: any?) if intent then intent:FireServer(action, value) end end

	-- Why the last match sent them back.
	local reason = Widgets.Note(content, "Reason", 1)
	reason.TextColor3 = Theme.Colors.accentGold
	reason.Visible = false

	local backKey = ""
	local backTitle = Widgets.Section(content, "BackTitle", 2)
	backTitle.Text = "Your match"
	local back = Widgets.ActionRow(content, "Back", 3, true, function() ask("Join", backKey) end)

	-- Play and Host. Host asks one thing, who can join, and then opens the match.
	local main = Instance.new("Frame") :: any
	main.Name = "Main"; main.BackgroundTransparency = 1; main.LayoutOrder = 4; main.ZIndex = Z; main.Parent = content
	local hosting = false
	local showHosting: () -> ()
	local _, setPlay = Look.Act(main, "PlayButton", function() ask("Play") end)
	local _, setHost = Look.Act(main, "HostButton", function() hosting = not hosting; showHosting() end)
	for _, item in main:GetDescendants() do if item:IsA("GuiObject") then item.ZIndex = Z + (if item:IsA("TextButton") then 0 else 1) end end
	local join = Config.Find("join") :: any
	local texts = {}
	for _, choice in join.choices do table.insert(texts, choice.text) end
	local question = Widgets.Note(content, "WhoNote", 6)
	question.Text = join.name .. "?"
	local who = Widgets.Choices(content, "Who", 7, texts, function(index)
		hosting = false
		showHosting()
		ask("Host", join.choices[index].value)
	end)
	who.Set(0)
	local function resize()
		local scale = Theme.Presentation.UIScale
		main.Size = UDim2.new(1, 0, 0, math.max(44, math.ceil(46 * scale)))
		main.PlayButton.Size = UDim2.new(0.6, -4, 1, 0)
		main.HostButton.Position = UDim2.new(0.6, 4, 0, 0); main.HostButton.Size = UDim2.new(0.4, -4, 1, 0)
	end
	showHosting = function()
		setPlay({ icon = "Attack", text = "Play", gold = true })
		setHost({ icon = "Crown", text = if hosting then "Cancel" else "Host" })
		question.Visible = hosting; who.Root.Visible = hosting
	end
	showHosting()
	Theme.PresentationChanged.Event:Connect(resize)
	resize()

	local count = Widgets.Section(content, "Count", 9)
	local empty = Widgets.Note(content, "Empty", 10)
	local rows: { any } = {}
	local keys: { string } = {}

	local function describe(match: any): string
		local parts = { string.format("%d of %d players", match.players, match.capacity), Config.Text("length", match.length) or "",
			if match.phase == "waiting" then "Waiting" else string.format("%d min in", match.elapsed // 60) }
		if match.join == "friends" then table.insert(parts, "Friends only")
		elseif match.join == "invite" then table.insert(parts, "Invite only") end
		return table.concat(parts, "  ·  ")
	end

	showLobby = function(data: any)
		reason.Text = data.note or ""
		reason.Visible = data.note ~= nil
		local returning = data.back
		backTitle.Visible = returning ~= nil
		back.Root.Visible = returning ~= nil
		if returning then
			backKey = returning.key
			back.Set(returning.title, describe(returning) .. (if returning.full then "  ·  Full" else ""), "Return")
			back.Button.Active = not returning.full
			Theme.applyPrimaryButton(back.Button, back.Button.Active)
		end
		count.Text = if #data.matches > 0 then string.format("Open matches (%d)", #data.matches) else "Open matches"
		empty.Visible = #data.matches == 0
		empty.Text = if data.reachable then "None right now. Press Play to open one." else "Can't load the list. Trying again…"
		for index, match in data.matches do
			keys[index] = match.key
			local row = rows[index]
			if not row then
				row = Widgets.ActionRow(content, "Match" .. index, 10 + index, true, function() ask("Join", keys[index]) end)
				rows[index] = row
			end
			row.Root.Visible = true
			row.Set(match.title, describe(match), "Join")
		end
		for index = #data.matches + 1, #rows do rows[index].Root.Visible = false end
	end
	showLobby({ matches = {}, reachable = true })
	empty.Text = "Looking for matches…"
	gui:SetAttribute("InLobby", true)
	panel.Parent = gui
	intent = remotes:WaitForChild("LobbyClientEvent") :: RemoteEvent
end

return Controller
