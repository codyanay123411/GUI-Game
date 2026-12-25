--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
-- Public political overview only. Existing services remain authoritative.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local View = require(ReplicatedStorage.Shared.Util.RealmOverviewView)
local RulerWeight = require(game:GetService("ReplicatedStorage").Shared.Util.RulerWeight)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Controller = {}
local started = false
local overlay: Frame? = nil

function Controller.SetOpen(open: boolean)
	if overlay then
		overlay.Visible = open
		overlay.Parent:SetAttribute("RealmOverviewOpen", open)
	end
end

function Controller.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	overlay = gui:WaitForChild("RealmOverviewOverlay") :: Frame
	local root = overlay :: Frame
	local panel = root:WaitForChild("Panel") :: Frame
	local list = panel:WaitForChild("List") :: ScrollingFrame
	-- Every fact the old footer repeated now sits in the row itself.
	local detail = panel:WaitForChild("Detail") :: TextLabel
	detail.Visible = false
	local header = panel:WaitForChild("Header") :: TextLabel
	header.Text = "Players"
	header.TextColor3 = Theme.Colors.textPrimary
	local sorts = panel:WaitForChild("Sorts")
	local sortLabel = Instance.new("TextLabel")
	sortLabel.Name = "SortLabel"
	sortLabel.Text = "Sort by"
	sortLabel.BackgroundTransparency = 1
	sortLabel.AutomaticSize = Enum.AutomaticSize.X
	sortLabel.Size = UDim2.new(0, 0, 1, 0)
	sortLabel.LayoutOrder = 0
	Theme.applyText(sortLabel, "Caption")
	sortLabel.Parent = sorts;
	(sorts:WaitForChild("Territory") :: TextButton).Text = "Provinces"
	for name, text in { RULER = "Ruler", ["TITLE / STATUS"] = "Title", ["REALM / LIEGE"] = "Allegiance", LAND = "Provinces", ["TO YOU"] = "To you" } do
		local column = panel.Columns:WaitForChild(name) :: TextLabel
		column.Text = text
		Theme.applyText(column, "Caption")
		column.TextXAlignment = Enum.TextXAlignment.Left
	end
	local template = gui.Templates:WaitForChild("RealmOverviewRow") :: TextButton
	local C = Theme.Colors
	local states: any = {}
	local rows: { [number]: TextButton } = {}
	local excluded: { [number]: boolean } = {}
	local sortMode = "Realm"
	local pending = false
	local compact = false
	local refresh: () -> ()
	local function disableDefault()
		local ok = pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
		if not ok then
			-- CoreGui may not have initialized yet; bounded startup retry.
			task.spawn(function()
				for _ = 1, 5 do
					task.wait(0.5)
					if pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end) then return end
				end
				warn("[RealmOverview] Could not disable default PlayerList")
			end)
		end
	end
	local function schedule()
		if pending then return end
		pending = true
		task.defer(function() pending = false; refresh() end)
	end
	-- Left edge and width of each column, shared by the headings and every row.
	local columns = {
		{ "Identity", "RULER", 0, 0.27 }, { "Politics", "TITLE / STATUS", 0.27, 0.13 }, { "Realm", "REALM / LIEGE", 0.40, 0.27 },
		{ "Holdings", "LAND", 0.67, 0.15 }, { "Relation", "TO YOU", 0.82, 0.18 },
	}
	local function cell(item: any, x: number, width: number, y: number, height: number, middle: boolean)
		item.Position = UDim2.new(x, 14, 0, y)
		item.Size = UDim2.new(width, -20, 0, height)
		item.TextYAlignment = if middle then Enum.TextYAlignment.Center else Enum.TextYAlignment.Top
		item.TextTruncate = Enum.TextTruncate.AtEnd
	end
	local function wide(): number
		if Device.New(gui) then return math.min(1120, (gui:GetAttribute("PlaceRight") :: number) - (gui:GetAttribute("PlaceLeft") :: number)) end
		return math.min(1120, gui.AbsoluteSize.X - 32)
	end
	local function layout()
		local size = gui.AbsoluteSize
		local scale = Theme.Presentation.UIScale
		local new = Device.New(gui)
		-- On the new match screen it is a page, clear of what waits for an answer.
		local from: number = if new then gui:GetAttribute("PlaceTop") :: number else 16
		local w = wide()
		compact = w < 720
		local control = math.ceil(30 * scale)
		local sortY = 42 + math.ceil(22 * scale)
		local top = sortY + control + 12 + (if compact then 0 else math.ceil(22 * scale))
		local rowHeight = math.ceil((if compact then 84 else 52) * scale)
		local count = 0
		for _ in rows do count += 1 end
		-- The window is only as tall as its players need.
		local h = math.clamp(top + count * (rowHeight + 8) + 16, math.min(260, size.Y - from - 16), math.max(120, size.Y - from - 16))
		panel.AnchorPoint = if new then Vector2.zero else Vector2.new(0.5, 0.5)
		panel.Position = if new then UDim2.fromOffset(gui:GetAttribute("PlaceLeft") :: number, from) else UDim2.fromScale(0.5, 0.5)
		panel.Size = UDim2.fromOffset(w, h)
		panel.Subtitle.Position = UDim2.fromOffset(16, 42)
		sorts.Position = UDim2.fromOffset(16, sortY)
		sorts.Size = UDim2.new(1, -32, 0, control)
		for _, button in sorts:GetChildren() do
			if button:IsA("TextButton") then button.Size = UDim2.fromOffset(math.ceil(80 * scale), control) end
		end
		panel.Columns.Visible = not compact
		panel.Columns.Position = UDim2.fromOffset(16, sortY + control + 12)
		panel.Columns.Size = UDim2.new(1, -40, 0, math.ceil(18 * scale))
		for _, column in columns do
			local heading = panel.Columns[column[2]] :: TextLabel
			heading.Position = UDim2.new(column[3], 14, 0, 0)
			heading.Size = UDim2.new(column[4], -20, 1, 0)
		end
		list.Position = UDim2.fromOffset(16, top)
		list.Size = UDim2.new(1, -32, 1, -top - 16)
		for _, row in rows do
			row.Size = UDim2.new(1, -8, 0, rowHeight)
			row.Username.Visible = not compact and row.Username.Text ~= ""
			if compact then
				local line = math.ceil(22 * scale)
				local first = math.ceil(8 * scale)
				cell(row.Identity, 0, 0.6, first, line, true)
				cell(row.Politics, 0.6, 0.4, first, line, true)
				cell(row.Realm, 0, 0.6, first + line, line * 2, false)
				cell(row.Holdings, 0.6, 0.4, first + line, line, false)
				cell(row.Relation, 0.6, 0.4, first + line * 2, line, false)
			else
				for _, column in columns do cell(row[column[1]], column[3], column[4], 0, rowHeight, true) end
				if row.Username.Visible then
					cell(row.Identity, 0, 0.27, math.floor(rowHeight * 0.12), math.floor(rowHeight * 0.42), true)
					cell(row.Username, 0, 0.27, math.floor(rowHeight * 0.52), math.floor(rowHeight * 0.34), true)
				end
			end
		end
	end
	-- Plain words for the projected relationship; a pact and an alliance can both apply.
	local function relationText(data: any): string
		if data.localPlayer then return "You" end
		if data.relation == "Your subject" then return "Your vassal" end
		if data.relation == "Your realm" then return "Same realm" end
		if data.relation == "Your liege" then return data.relation end
		local ties = {}
		if data.war then table.insert(ties, "At war") end
		if data.allied then table.insert(ties, "Ally") end
		if data.nap then table.insert(ties, if compact then "Pact" else "Non-aggression pact") end
		return if #ties > 0 then table.concat(ties, if compact then ", " else "\n") else "—"
	end
	local function allegianceText(data: any): string
		if data.status == "Awaiting ruler" then return "—" end
		local vassals = if data.subjectCount == 1 then "1 vassal" else data.subjectCount .. " vassals"
		if data.independent then return if data.subjectCount > 0 then "Independent, " .. vassals else "Independent" end
		local text = "Vassal of " .. data.liege
		if data.root ~= data.liege then text ..= "\n" .. data.root .. "'s realm" end
		return if data.subjectCount > 0 then text .. "\nHas " .. vassals else text
	end
	refresh = function()
		local connected = {}
		for _, current in Players:GetPlayers() do if not excluded[current.UserId] then table.insert(connected, current) end end
		local projected = View.Build(connected, player.UserId, states, sortMode)
		local alive = {}
		compact = wide() < 720
		for order, data in projected do
			local id = data.userId
			alive[id] = true
			local row = rows[id]
			if not row then
				row = template:Clone()
				row.Name = "Player_" .. id
				row.Visible = true
				row.Parent = list
				rows[id] = row
				row.Active = false
				row.AutoButtonColor = false
			end
			row.LayoutOrder = order
			row:SetAttribute("UserId", id)
			row:SetAttribute("PersonalHoldings", data.personal)
			row:SetAttribute("RealmHoldings", data.realm)
			row:SetAttribute("Relationship", data.relation)
			row.BackgroundColor3 = if data.localPlayer then C.row else C.well
			row.Accent.BackgroundColor3 = if data.localPlayer then C.accentGold elseif data.war then C.danger elseif data.allied then C.section else C.stroke
			local alias = if data.username ~= data.displayName then "@" .. data.username else ""
			row.Identity.Text = data.displayName .. (if compact and alias ~= "" then "  " .. alias else "")
			row.Identity.TextColor3 = if data.localPlayer then C.accentGold else C.textPrimary
			row.Username.Text = alias
			row.Politics.Text = if data.title == "Pending" then "—" else data.title .. (if data.place ~= "" then (if compact then " of " else "\nof ") .. data.place else "")
			row.Realm.Text = allegianceText(data)
			local personal, realm = tostring(data.personal or "—"), data.realm
			row.Holdings.Text = if compact then personal .. (if personal == "1" then " province" else " provinces") else personal
			if realm and data.personal and realm > data.personal then row.Holdings.Text ..= (if compact then ", " else "\n") .. realm .. " in realm" end
			if realm and data.realmCounts < realm then row.Holdings.Text ..= " (counts as " .. RulerWeight.Text(data.realmCounts) .. ")" end
			local relation = relationText(data)
			row.Relation.Text = relation
			row.Relation.TextColor3 = if data.war then Color3.fromRGB(238, 135, 128) elseif relation == "—" then C.textMuted else C.section
		end
		for id, row in rows do if not alive[id] then row:Destroy(); rows[id] = nil end end
		panel.Subtitle.Text = (if #projected == 1 then "1 player" else #projected .. " players") .. (if Device.UsesTouch() then "" else "  ·  Hold Tab to view")
		layout()
	end
	for _, button in panel.Sorts:GetChildren() do
		if button:IsA("TextButton") then
			button.Activated:Connect(function()
				sortMode = button.Name
				for _, other in panel.Sorts:GetChildren() do if other:IsA("TextButton") then other.BackgroundColor3 = if other == button then C.action else C.well end end
				schedule()
			end)
		end
	end
	panel.Close.Activated:Connect(function() Controller.SetOpen(false) end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(schedule)
	for _, attribute in { "NewPlaces", "PlaceTop", "PlaceRight" } do gui:GetAttributeChangedSignal(attribute):Connect(schedule) end
	Theme.PresentationChanged.Event:Connect(layout)
	Players.PlayerAdded:Connect(function(current) excluded[current.UserId] = nil; schedule() end)
	Players.PlayerRemoving:Connect(function(current) excluded[current.UserId] = true; schedule() end)
	player.CharacterAdded:Connect(function() disableDefault(); Controller.SetOpen(false) end)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	for _, system in { "Hierarchy", "Territory", "Diplomacy", "Warfare", "Communications" } do
		local push = remotes:WaitForChild(system .. "ServerEvent") :: RemoteEvent
		MatchIntent.ConnectPush(push, function(kind: any, payload: any)
			if kind ~= "State" then return end
			local ok, decoded = pcall(function() return if typeof(payload) == "string" then HttpService:JSONDecode(payload) else payload end)
			if ok and typeof(decoded) == "table" then states[system] = decoded; schedule() end
		end)
		local intent = remotes:WaitForChild(system .. "ClientEvent") :: RemoteEvent
		MatchIntent.Send(intent, "Ready")
	end
	disableDefault()
	Controller.SetOpen(false)
	schedule()
end

return Controller
