--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local TextService = game:GetService("TextService")
local Config = require(ReplicatedStorage.Shared.Config.CommunicationsConfig)
local Identity = require(ReplicatedStorage.Shared.Util.ChatIdentity)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Look = require(script.Parent.ScreenLook)
local ObserverLog = require(script.Parent.ObserverLog)
local Controller = {}
Controller.Received = Instance.new("BindableEvent")
-- Everything said in an ordinary chat this player reads, their own words too: (userId, filtered text, kind of chat).
Controller.Said = Instance.new("BindableEvent")
Controller.Acknowledged = Instance.new("BindableEvent")
local started = false

function Controller.Start()
	if started then return end
	started = true
	-- Supported chat-only CoreGui control removes its topbar icon/unread badge too.
	-- Do not disable the entire topbar: Roblox menus and Kohl remain available.
	task.spawn(function()
		local gui = game:GetService("StarterGui")
		for _ = 1, 20 do
			local ok = pcall(function() gui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false) end)
			if ok then return end
			task.wait(.25)
		end
		warn("[Communications] Native chat UI disable unavailable; inspect CoreGui readiness.")
	end)
	local player = Players.LocalPlayer
	local panel = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui"):WaitForChild("CommunicationsPanel") :: ScrollingFrame
	local transcript = panel:WaitForChild("Transcript") :: ScrollingFrame
	local body = transcript:WaitForChild("Body") :: TextLabel
	local list = panel:WaitForChild("ConvList") :: ScrollingFrame
	local contacts = panel:WaitForChild("ContactList") :: ScrollingFrame
	local input = panel:WaitForChild("Input") :: TextBox
	local send = panel:WaitForChild("SendButton") :: TextButton
	local help = panel:WaitForChild("HelpButton") :: TextButton
	local direct = panel:WaitForChild("DirectButton") :: TextButton
	direct.Text = "Message a neighbor";
	(panel:WaitForChild("Header") :: TextLabel).Text = "Chat"
	local status = panel:WaitForChild("Status") :: TextLabel
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local intent = remotes:WaitForChild("CommunicationsClientEvent") :: RemoteEvent
	local push = remotes:WaitForChild("CommunicationsServerEvent") :: RemoteEvent
	local channels = TextChatService:WaitForChild("TextChannels")
	local rows: { [string]: any } = {}
	local logs: { [string]: { any } } = {} -- { head, plain, rich }; rich is what shows.
	local shown: { [string]: boolean } = {}
	local unread: { [string]: number } = {}
	local identity: { [string]: any } = {}
	local pending: { [string]: TextChatMessage } = {}
	local seen: { [string]: boolean } = {}
	local submitted: { [string]: string } = {}
	local selected = "diplomatic"
	local sending = false
	local testChat = false -- Server sets this only for Studio's fake accounts.
	local availableContacts = {}
	local renderList: () -> ()
	local notice = ""
	local noticeToken = 0
	local listRows: { [string]: TextButton } = {}
	local labels: { [string]: string } = {}
	local dots: { [string]: number } = {}
	local plainText = ""
	body.RichText = true
	-- The shared theme turns rich text off when it styles the panel.
	body:GetPropertyChangedSignal("RichText"):Connect(function() body.RichText = true end)

	-- Conversations sit directly on the panel; only the transcript is a filled box.
	transcript.BackgroundColor3 = Theme.Colors.well
	list.BackgroundTransparency = 1
	contacts.BackgroundTransparency = 1
	for _, box in { transcript, input } do
		if not box:FindFirstChildOfClass("UICorner") then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 6)
			corner.Parent = box
		end
	end
	for _, holder in { list, contacts } do
		local stack = Instance.new("UIListLayout")
		stack.SortOrder = Enum.SortOrder.LayoutOrder
		stack.Padding = UDim.new(0, 4)
		stack.Parent = holder
		holder.CanvasSize = UDim2.new()
		holder.AutomaticCanvasSize = Enum.AutomaticSize.Y
	end
	input.TextXAlignment = Enum.TextXAlignment.Left
	local inputFrame = Look.Inset(input)

	local function rowHeight(): number
		return math.ceil(30 * Theme.Presentation.UIScale)
	end
	local function place(item: GuiObject, x: number, y: number, w: number, h: number)
		item.AnchorPoint = Vector2.zero
		item.Position = UDim2.fromOffset(x, y)
		item.Size = UDim2.fromOffset(w, h)
	end
	-- Top down: title, notice, conversations. Bottom up: actions, input. The transcript gets the rest.
	local function arrange()
		local width = panel.AbsoluteSize.X - 24
		if width < 1 then return end
		local scale = Theme.Presentation.UIScale
		-- With a phone's keyboard up there is room for the line you type and the last messages, nothing else.
		local typing = input:IsFocused() and Device.KeyboardTop() < math.huge
		local height = if typing then panel.AbsoluteSize.Y else math.max(250, panel.AbsoluteSize.Y)
		panel.CanvasSize = UDim2.fromOffset(0, height)
		-- A phone's own keyboard leaves little room; keep the line being typed in view.
		if input:IsFocused() then panel.CanvasPosition = Vector2.new(0, height) end
		local control = math.ceil(34 * scale)
		for _, name in { "Header", "HelpButton", "ConvList" } do
			local item = panel:FindFirstChild(name)
			if item and item:IsA("GuiObject") then item.Visible = not typing end
		end
		if typing then
			local wide = math.ceil(64 * scale)
			local entry = height - 6 - control
			direct.Visible = false
			place(inputFrame, 12, entry, width - wide - 8, control)
			place(send, 12 + width - wide, entry, wide, control)
			transcript.Visible = entry > 40 and not contacts.Visible
			place(transcript, 12, 6, width, math.max(20, entry - 12))
			return
		end
		transcript.Visible = not contacts.Visible
		-- On the match screen the x takes the corner, and the neighbors stand beside it, so the talk keeps the room.
		local new = Device.New(panel.Parent :: ScreenGui)
		local small = math.ceil((if new then 34 else 60) * scale)
		help.Text = if new then "?" else "Help"
		local corner = if new then math.ceil(math.max(40, 36 * scale)) else 0
		place(panel:FindFirstChild("Header") :: GuiObject, 12, 10, width - small - 8, if new then 28 else 26)
		place(help, 12 + width - small - corner, if new then 4 else 8, small, if new then corner else math.ceil(28 * scale))
		local y = if new then corner + 10 else 8 + math.ceil(28 * scale) + 10
		status.Visible = status.Text ~= ""
		if status.Visible then
			local tall = TextService:GetTextSize(status.Text, status.TextSize, status.Font, Vector2.new(width, 100000)).Y + 4
			place(status, 12, y, width, tall)
			y += tall + 8
		end
		local count = 0
		for _ in listRows do count += 1 end
		-- Half a row peeks out when more conversations can be scrolled to.
		local listHeight = math.floor(math.min(count, if height < 420 then 2.5 else 4.5) * (rowHeight() + 4))
		place(list, 12, y, width, listHeight)
		if count > 0 then y += listHeight + 6 end
		-- Nobody has neighbors before the match starts.
		direct.Visible = not (rows.diplomatic and rows.diplomatic.kind == "waiting")
		local actions = height - 12 - control
		local entry = if direct.Visible and not new then actions - 8 - control else actions
		local wide = math.ceil(64 * scale)
		place(inputFrame, 12, entry, width - wide - 8, control)
		place(send, 12 + width - wide, entry, wide, control)
		if new then place(direct, 12 + width - small - corner - 6 - math.ceil(92 * scale), 4, math.ceil(92 * scale), corner) else place(direct, 12, actions, width, control) end
		direct.Text = if new then (if contacts.Visible then "Back" else "Neighbors") elseif contacts.Visible then "Back to chat"
			elseif width < 180 * scale then "Neighbors" else "Message a neighbor"
		place(transcript, 12, y, width, math.max(60, entry - 10 - y))
		place(contacts, 12, y, width, math.max(60, entry - 10 - y))
	end
	local standingStatus: () -> string
	-- Short-lived feedback; it clears itself instead of staying over the next chat.
	local function say(message: string)
		noticeToken += 1
		local token = noticeToken
		notice = message
		status.Text = message
		arrange()
		task.delay(6, function()
			if token ~= noticeToken then return end
			notice = ""
			status.Text = standingStatus()
			arrange()
		end)
	end
	-- A dot in the other ruler's map color, then the chat's name.
	local function dotted(color: any, text: string): string
		return "<font size=\"22\">" .. Identity.Tint("●", if typeof(color) == "number" then Identity.RulerColor(color) else Theme.Colors.textMuted)
			.. "</font>  " .. Identity.Safe(text)
	end
	local function labelFor(id: string): string
		local row = rows[id]
		if row then
			labels[id] = row.label
			dots[id] = row.color
			return dotted(row.color, row.label)
		end
		return dotted(dots[id], (labels[id] or "Old chat") .. " (ended)")
	end

	local function fitTranscript()
		local height = TextService:GetTextSize(plainText, body.TextSize, body.Font,
			Vector2.new(math.max(1, transcript.AbsoluteSize.X - 26), 100000)).Y + 8
		body.AutomaticSize = Enum.AutomaticSize.None
		body.Position = UDim2.fromOffset(10, 8)
		body.Size = UDim2.new(1, -26, 0, height)
		height += 16
		transcript.AutomaticCanvasSize = Enum.AutomaticSize.None
		transcript.CanvasSize = UDim2.fromOffset(0, height)
		transcript.CanvasPosition = Vector2.new(0, math.max(0, height - transcript.AbsoluteWindowSize.Y))
	end
	transcript:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitTranscript)
	body:GetPropertyChangedSignal("Text"):Connect(fitTranscript)
	body:GetPropertyChangedSignal("TextSize"):Connect(fitTranscript)
	body:GetPropertyChangedSignal("FontFace"):Connect(fitTranscript)
	TextChatService.ChatWindowConfiguration.Enabled = false
	TextChatService.ChatInputBarConfiguration.Enabled = false
	TextChatService.BubbleChatConfiguration.Enabled = false
	TextChatService.ChannelTabsConfiguration.Enabled = false

	-- With or without a name behind it, so it never goes out as an ordinary message.
	local function isReport(text: string): boolean return string.match(string.lower(text), "^%s*/report%f[^%w]") ~= nil end
	local function canSpeak(row: any): boolean
		return row ~= nil and row.canSend == true and not row.platformBlocked
	end
	-- What the notice line says when there is no short-lived message.
	standingStatus = function(): string
		local row = rows[selected]
		return if row and row.platformBlocked then "Roblox doesn't let you two chat." else ""
	end
	local function refresh()
		local canSend = canSpeak(rows[selected])
		-- /report is available even without an eligible speech channel (including elimination).
		-- Ordinary speech still requires the unchanged canSend guard and native delivery.
		input.TextEditable = true
		input.PlaceholderText = if canSend then (if testChat then "Test message" else "Message") else "Chat closed. /report works"
		local reportCommand = isReport(input.Text)
		send.Active = (canSend or reportCommand) and not sending
		Theme.applyPrimaryButton(send, send.Active)
		send.Text = if sending then "…" else "Send"
		-- The highlighted conversation already names the chat, and the input says when it is closed.
		status.Text = if notice ~= "" then notice else standingStatus()
		-- Lines in a row from one speaker share a single name line.
		local plain, rich = {}, {}
		local last = nil
		for _, entry in logs[selected] or {} do
			local same = entry.head ~= nil and last ~= nil and last.head == entry.head
			if last and not same then table.insert(plain, ""); table.insert(rich, "") end
			if entry.head and not same then table.insert(plain, entry.plainHead); table.insert(rich, entry.head) end
			table.insert(plain, entry.plain)
			table.insert(rich, entry.rich)
			last = entry
		end
		plainText = table.concat(plain, "\n")
		body.Text = table.concat(rich, "\n")
		fitTranscript()
		arrange()
		task.defer(function()
			transcript.CanvasPosition = Vector2.new(0, math.max(0, transcript.AbsoluteCanvasSize.Y - transcript.AbsoluteWindowSize.Y))
		end)
	end
	local function append(id: string, text: string, speaker: any?)
		local log = logs[id]
		if not log then log = {}; logs[id] = log end
		local entry: any = { plain = text, rich = Identity.Tint(text, if speaker then Theme.Colors.textPrimary else Theme.Colors.textMuted) }
		if speaker then
			local name, richName = Identity.Name(speaker)
			local badge, richBadge = Identity.Badge(speaker)
			entry.plainHead, entry.head = name .. badge, richName .. richBadge
		end
		table.insert(log, entry)
		while #log > Config.HistoryLimit do table.remove(log, 1) end
	end
	local function explain()
		local row = rows[selected]
		if row then
			append(selected, "System: " .. (Config.Help[row.kind] or "This context is unavailable."))
			shown[selected] = true
		end
		refresh()
	end
	local function selectContext(id: string)
		selected = id
		contacts.Visible = false
		transcript.Visible = true
		unread[id] = 0
		if panel.Visible then Controller.Acknowledged:Fire(id) end
		if not shown[id] then explain() else refresh() end
		renderList()
	end
	Controller.OpenContext = selectContext
	function Controller.OpenDirect(userId: number)
		MatchIntent.Send(intent, "OpenDirect", userId)
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then unread[selected] = 0; Controller.Acknowledged:Fire(selected); renderList() end
	end)
	local function button(parent: Instance, text: string, order: number, callback: () -> ()): TextButton
		local item = Instance.new("TextButton")
		item.Size = UDim2.new(1, -8, 0, rowHeight())
		item.LayoutOrder = order
		item.RichText = true
		item.Text = text
		item.ZIndex = panel.ZIndex + 1
		item.TextTruncate = Enum.TextTruncate.AtEnd
		Theme.applySecondaryButton(item, true)
		item.TextWrapped = false
		item.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = item
		item.Parent = parent
		item.TextWrapped = false
		item.Activated:Connect(callback)
		return item
	end
	local kindOrder = { diplomatic = 1, council = 2, alliance = 3, direct = 4 }
	renderList = function()
		local ids = {}
		for id in rows do table.insert(ids, id) end
		for id in logs do if not rows[id] then table.insert(ids, id) end end
		local function rank(id: string): number
			return if rows[id] then kindOrder[rows[id].kind] or 5 else 6
		end
		table.sort(ids, function(a, b)
			local left, right = rank(a), rank(b)
			return if left == right then a < b else left < right
		end)
		local present: { [string]: boolean } = {}
		-- Keep the same buttons between updates so a click is never lost mid-press.
		for index, id in ids do
			present[id] = true
			local item = listRows[id]
			if not item then
				item = button(list, "", index, function() selectContext(id) end)
				-- Selection and unread own these colors, so the shared restyle must skip them.
				item:SetAttribute("ThemeRole", nil)
				listRows[id] = item
			end
			item.LayoutOrder = index
			item.Size = UDim2.new(1, if #ids > (if panel.AbsoluteSize.Y < 420 then 2 else 4) then -8 else 0, 0, rowHeight())
			local count = unread[id] or 0
			item.Text = labelFor(id) .. (if count > 0 then "  ·  " .. count .. " new" else "")
			local current = id == selected
			item.BackgroundColor3 = if current then Theme.Colors.row else Theme.Colors.well
			item.TextColor3 = if current or count > 0 then Theme.Colors.accentGold else Theme.Colors.textSecondary
		end
		for id, item in listRows do
			if not present[id] then
				item:Destroy()
				listRows[id] = nil
			end
		end
		-- The Messages tab shows an alert while any chat has something new.
		local waiting = false
		for _, count in unread do if count > 0 then waiting = true end end
		(panel.Parent :: ScreenGui):SetAttribute("UnreadMessages", waiting)
		arrange()
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	status:GetPropertyChangedSignal("TextSize"):Connect(arrange)
	Theme.PresentationChanged.Event:Connect(function() task.defer(renderList) end)
	local function show(id: string, meta: any, text: string, userId: number?)
		if meta.ordinary then
			append(meta.contextId, Identity.Typed(text), meta.speaker)
			if userId then Controller.Said:Fire(userId, text, meta.kind) end
			if userId ~= player.UserId and (selected ~= meta.contextId or not panel.Visible) then
				unread[meta.contextId] = (unread[meta.contextId] or 0) + 1
				if userId then
					Controller.Received:Fire({ id = id, contextId = meta.contextId, userId = userId, kind = meta.kind })
				end
			end
		end
		if meta.observing and userId then ObserverLog.Add(userId, meta.observedChat, text, meta.observedSpeaker) end
		renderList()
		refresh()
	end
	local function received(id: string)
		local message, meta = pending[id], identity[id]
		if not message or not meta or seen[id] then return end
		seen[id] = true
		if message.TextSource and message.TextSource.UserId == player.UserId and submitted[id] then
			if input.Text == submitted[id] then input.Text = "" end
			submitted[id] = nil
			sending = false
		end
		pending[id], identity[id] = nil, nil
		show(id, meta, message.Text, if message.TextSource then message.TextSource.UserId else nil)
		task.delay(30, function() seen[id] = nil end)
	end
	TextChatService.MessageReceived:Connect(function(message)
		local channel = message.TextChannel
		if message.Status ~= Enum.TextChatMessageStatus.Success or not message.TextSource
			or not channel or not channel:GetAttribute("CommunicationsContextId") or channel:GetAttribute("MatchGeneration") ~= MatchIntent.GetGeneration() then return end
		local id = message.MessageId
		pending[id] = message
		received(id)
		task.delay(30, function() pending[id], identity[id] = nil, nil end)
	end)
	MatchIntent.ConnectPush(push, function(action, data)
		if action == "Identity" and typeof(data) == "table" and typeof(data.messageId) == "string" then
			identity[data.messageId] = data
			received(data.messageId)
			task.delay(30, function() identity[data.messageId] = nil end)
		elseif action == "State" and typeof(data) == "table" then
			rows = {}
			for _, row in data.contexts do rows[row.id] = row end
			availableContacts = data.contacts
			testChat = data.testChat == true
			if not shown[selected] and rows[selected] then explain() end
			renderList()
			refresh()
		elseif action == "TestMessage" and testChat and typeof(data) == "table" then
			show(data.messageId, data, data.text, data.userId)
		elseif action == "Opened" and typeof(data) == "string" then selectContext(data)
		elseif action == "Notice" and typeof(data) == "string" then say(data) end
	end)
	local function submit()
		local row = rows[selected]
		local text = string.match(input.Text, "^%s*(.-)%s*$") or ""
		if isReport(text) then
			input.Text = "";require(script.Parent.ModerationController).Open();return
		end
		if sending or not canSpeak(row) or text == "" then return end
		if string.lower(text) == "help" then input.Text = ""; explain(); return end
		if testChat then
			MatchIntent.Send(intent, "TestMessage", { contextId = selected, text = text })
			input.Text = ""
			return
		end
		local channel = channels:FindFirstChild(row.channelName)
		if not channel or not channel:IsA("TextChannel") then say("This chat isn't ready yet. Try again."); return end
		sending = true
		local generation = MatchIntent.GetGeneration()
		refresh()
		task.spawn(function()
			local ok, result = pcall(function() return channel:SendAsync(text) end)
			if generation ~= MatchIntent.GetGeneration() then return end
			sending = false
			refresh()
			if not ok or not result then
				say("Message not delivered.")
			elseif result.Status == Enum.TextChatMessageStatus.Sending or result.Status == Enum.TextChatMessageStatus.Success then
				submitted[result.MessageId] = text
				if seen[result.MessageId] then
					if input.Text == text then input.Text = "" end
					submitted[result.MessageId] = nil
				end
				task.delay(6, function()
					if submitted[result.MessageId] then
						submitted[result.MessageId] = nil
						say("Message may not have been delivered.")
					end
				end)
			else
				say("Message blocked by Roblox.")
			end
			-- Only native MessageReceived + authoritative label can append player text.
		end)
	end
	input:GetPropertyChangedSignal("Text"):Connect(function()
		local speech=canSpeak(rows[selected])
		local reportCommand = isReport(input.Text)
		send.Active=(speech or reportCommand) and not sending;Theme.applyPrimaryButton(send,send.Active)
	end)
	send.Activated:Connect(submit)
	input.FocusLost:Connect(function(enter) if enter then submit() end end)
	help.Activated:Connect(explain)
	direct.Activated:Connect(function()
		if #availableContacts == 0 and not contacts.Visible then
			say("No neighbors to message yet.")
			return
		end
		notice = ""
		contacts.Visible = not contacts.Visible
		transcript.Visible = not contacts.Visible
		for _, child in contacts:GetChildren() do if child:IsA("TextButton") then child:Destroy() end end
		for i, contact in availableContacts do button(contacts, dotted(contact.color, contact.title .. " " .. contact.name), i, function() MatchIntent.Send(intent, "OpenDirect", contact.userId) end) end
		refresh()
	end)
	MatchIntent.OnChanged(function()
		rows, logs, shown, unread, identity, pending, seen, submitted = {}, {}, {}, {}, {}, {}, {}, {}
		availableContacts = {};selected = "diplomatic";sending = false
		labels, dots = {}, {};notice = "";noticeToken += 1
		input.Text = "";renderList();refresh()
	end)
	MatchIntent.Send(intent, "Ready")
	refresh()
end
return Controller
