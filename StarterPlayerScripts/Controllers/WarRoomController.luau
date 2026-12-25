--!strict
-- This player's side of the war room before a match: the map on the wall, the two boards beside it, and the bar on top.
-- What it shows and sends all goes through WaitingRoomController; RoomView does the walking in and out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapCatalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local Config = require(ReplicatedStorage.Shared.Config.MatchSettingsConfig)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Figures = require(script.Parent.RoomFigures)
local MapSheet = require(script.Parent.MapSheet)
local Waiting = require(script.Parent.WaitingRoomController)
local Controller = {}

-- How much of a board's line the left word gets.
local LEFT = 0.62
local INK, FAINT = Color3.fromRGB(58, 40, 26), Color3.fromRGB(110, 84, 56)
local PIXELS = 40 -- On the walls, for each stud.
local LINES = 9

-- A flat picture on the side of a block that faces the room.
local function face(part: BasePart, name: string): SurfaceGui
	local surface = Instance.new("SurfaceGui")
	surface.Name = name; surface.Face = Enum.NormalId.Back; surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = PIXELS; surface.LightInfluence = 0; surface.Active = false; surface.ResetOnSpawn = false
	surface.Adornee = part
	return surface
end
local function text(parent: Instance, size: number, bold: boolean): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1; label.TextColor3 = INK; label.TextSize = size; label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	label.Parent = parent
	return label
end
-- A heading and rows of two words each.
local function board(part: BasePart, name: string, heading: string): (SurfaceGui, ({ { string } }) -> ())
	local surface = face(part, name)
	local wide = part.Size.X * PIXELS
	local top = text(surface, 40, true)
	top.Text = heading; top.Position = UDim2.fromOffset(0, 14); top.Size = UDim2.new(1, 0, 0, 48)
	local rows: { { TextLabel } } = {}
	return surface, function(lines)
		-- Many rows get smaller, so sixteen names fit too.
		local tall = math.min(40, (part.Size.Y * PIXELS - 84) / math.max(LINES, #lines))
		for index, line in lines do
			local row = rows[index]
			if not row then
				row = { text(surface, 24, true), text(surface, 24, true) }
				row[1].TextXAlignment = Enum.TextXAlignment.Left; row[2].TextXAlignment = Enum.TextXAlignment.Right
				row[1].TextColor3 = if heading == "Here now" then INK else FAINT
				rows[index] = row
			end
			for column, label in row do
				label.Text = line[column] or ""; label.Visible = true; label.TextSize = math.floor(tall * 0.64)
				label.Position = UDim2.fromOffset(if column == 1 then 20 else wide * LEFT, 76 + (index - 1) * tall)
				label.Size = UDim2.fromOffset(if column == 1 then (if line[2] == "" then wide - 40 else wide * LEFT - 24) else wide * (1 - LEFT) - 20, tall)
			end
		end
		for index = #lines + 1, #rows do for _, label in rows[index] do label.Visible = false end end
	end
end

function Controller.Start()
	require(script.Parent.RoomView).Start()
	Figures.Start()
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	require(script.Parent.CommunicationsController).Said.Event:Connect(function(userId, words, kind)
		if kind == "waiting" then Figures.Say(userId, words) end
	end)

	-- The bar.
	local bar = Instance.new("Frame")
	bar.Name = "RoomBar"; bar.Active = true; bar.Visible = false; bar.ZIndex = 24
	Theme.applyPanel(bar)
	local title = Instance.new("TextLabel")
	title.Name = "Title"; title.BackgroundTransparency = 1; title.ZIndex = 25; title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	Theme.applyText(title, "Heading"); title.Parent = bar
	local line = Instance.new("TextLabel")
	line.Name = "Line"; line.BackgroundTransparency = 1; line.ZIndex = 25; line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextTruncate = Enum.TextTruncate.AtEnd
	Theme.applyText(line, "Caption"); line.Parent = bar
	local buttons: { [string]: TextButton } = {}
	local function button(name: string, press: () -> ())
		local made = Instance.new("TextButton")
		made.Name = name; made.Text = name; made.ZIndex = 25
		if name == "Start" then Theme.applyPrimaryButton(made, true) else Theme.applySecondaryButton(made, true) end
		made.Activated:Connect(press)
		made.Parent = bar
		buttons[name] = made
	end
	-- The map filling the screen.
	local big = Instance.new("Frame")
	big.Name = "RoomMap"; big.Active = true; big.Visible = false; big.ZIndex = 26; big.BorderSizePixel = 0
	big.BackgroundColor3 = Color3.fromRGB(66, 104, 116); big:SetAttribute("SemanticColor", true)
	big.Parent = gui
	local close = Instance.new("TextButton")
	close.Name = "Close"; close.Text = "Close"; close.ZIndex = 40; close.AnchorPoint = Vector2.new(1, 0); close.Position = UDim2.new(1, -10, 0, 10)
	Theme.applySecondaryButton(close, true); close.Parent = big

	local bigSheet: ScrollingFrame? = nil
	-- As large as the screen, or larger with scrolling where the names would be too small to read.
	local function fitMap()
		local holder = bigSheet
		if not holder then return end
		local map = MapCatalog.Current()
		local shape = MapSheet.Shape(map)
		local room = big.AbsoluteSize - Vector2.new(24, 24)
		local wide = math.max(math.min(room.X, room.Y * shape.wide / shape.tall), shape.wide / map.provinceSize * 72)
		local tall = wide * shape.tall / shape.wide
		local page = holder:FindFirstChild("Page") :: Frame
		page.Size = UDim2.fromOffset(math.max(room.X, wide), math.max(room.Y, tall))
		holder.CanvasSize = UDim2.fromOffset(if wide > room.X then wide else 0, if tall > room.Y then tall else 0)
		holder.CanvasPosition = Vector2.new(math.max(0, wide - room.X) / 2, 0)
	end
	local function showMap(on: boolean)
		if on and not bigSheet then
			local holder = Instance.new("ScrollingFrame")
			holder.Name = "Holder"; holder.BackgroundTransparency = 1; holder.BorderSizePixel = 0; holder.ZIndex = 27
			holder.Position = UDim2.fromOffset(12, 12); holder.Size = UDim2.new(1, -24, 1, -24)
			holder.ScrollBarThickness = 5; holder.Parent = big
			local page = Instance.new("Frame")
			page.Name = "Page"; page.BackgroundTransparency = 1; page.ZIndex = 27; page.Parent = holder
			MapSheet.Hang(page, MapCatalog.Current(), 28)
			bigSheet = holder
		end
		big.Visible = on
		if on then fitMap() end
	end
	local function panel(name: string?)
		showMap(false)
		gui:SetAttribute("RoomPanel", if gui:GetAttribute("RoomPanel") == name then nil else name)
	end
	button("Map", function() panel(nil); showMap(true) end)
	button("Settings", function() panel("Settings") end)
	button("Chat", function() panel("Chat") end)
	button("Invite", function() Waiting.Invite() end)
	button("Lobby", function() Waiting.Leave() end)
	button("Start", function() Waiting.Press() end)
	close.Activated:Connect(function() showMap(false) end)
	bar.Parent = gui

	local function layout()
		local scale, phone = Theme.Presentation.UIScale, Device.IsPhone()
		local wide = gui.AbsoluteSize.X
		local tall = if phone then 44 else 64
		bar.Position = UDim2.fromOffset(if phone then 4 else 8, 4); bar.Size = UDim2.fromOffset(wide - (if phone then 8 else 16), tall)
		local x = bar.Size.X.Offset - 8
		local each, gap = math.ceil((if phone then 70 else 92) * scale), if phone then 5 else 8
		-- The match's name keeps some room, whatever the text size.
		each = math.min(each, (x - 130) / 6 - gap)
		for _, name in { "Start", "Lobby", "Invite", "Chat", "Settings", "Map" } do
			local item = buttons[name]
			if not item.Visible then continue end
			x -= each
			item.Position = UDim2.fromOffset(x, 6); item.Size = UDim2.fromOffset(each, tall - 12)
			x -= gap
		end
		title.Position = UDim2.fromOffset(12, if phone then 4 else 10); title.Size = UDim2.fromOffset(math.max(20, x - 14), if phone then 18 else 24)
		line.Position = UDim2.fromOffset(12, if phone then 22 else 34); line.Size = UDim2.fromOffset(math.max(20, x - 14), 18)
		close.Size = UDim2.fromOffset(math.ceil(84 * scale), math.ceil(40 * scale))
		gui:SetAttribute("RoomBar", 4 + tall)
		big.Position = UDim2.fromOffset(8, 12 + tall); big.Size = UDim2.new(1, -16, 1, -(20 + tall))
		if big.Visible then fitMap() end
	end

	local settings: (({ { string } }) -> ())?, here: (({ { string } }) -> ())? = nil, nil
	local function render()
		local setup = Waiting.Setup
		bar.Visible = setup ~= nil and gui:GetAttribute("InRoom") == true
		if not setup then showMap(false); return end
		local host: string? = nil
		local names: { { string } } = {}
		for _, guest in setup.people do
			if guest.userId == setup.hostId then host = guest.name end
			table.insert(names, { guest.name, if guest.userId == setup.hostId then "Host" elseif not guest.here then "Joining" elseif guest.ready then "Ready" else "" })
		end
		title.Text = if host then host .. "'s match" else "Open match"
		local count = string.format("%d of %d here", #setup.people, setup.settings.players)
		local wait = if host then (if setup.hostId == player.UserId then "you start it" else "waiting for the host")
			elseif #setup.people < 2 then "waiting for others"
			elseif setup.startsAt then string.format("starts in %d", math.max(0, math.ceil(setup.startsAt - workspace:GetServerTimeNow()))) else ""
		line.Text = count .. (if wait ~= "" then " · " .. wait else "")
		local label, active = Waiting.StartButton()
		local start = buttons.Start
		-- Only who can start or be ready sees the button.
		start.Visible = active or Waiting.Starting
		start.Text = if label == "Start match" then "Start" else label
		if label == "Not ready" then Theme.applySecondaryButton(start, active) else Theme.applyPrimaryButton(start, active) end
		start.Active = active
		buttons.Invite.Text, buttons.Invite.Visible = Waiting.InviteButton()
		layout()
		if settings then
			local lines = {}
			for _, row in Config.Rows do table.insert(lines, { row.name, Config.Text(row.key, setup.settings[row.key], setup.settings.map) or "" }) end
			settings(lines)
		end
		if here then table.insert(names, { count, "" }); here(names) end
	end

	-- The walls. The room is on every screen before anyone walks in.
	task.spawn(function()
		local room = workspace:WaitForChild("WarRoom", 60)
		if not room then return end
		local wall = room:WaitForChild("Map") :: BasePart
		local surface = face(wall, "RoomWallMap")
		local hung: Frame? = nil
		local function hang()
			if hung then hung:Destroy() end
			if bigSheet then bigSheet:Destroy(); bigSheet = nil; if big.Visible then showMap(true) end end
			local holder = Instance.new("Frame")
			holder.Name = "Holder"; holder.Size = UDim2.fromScale(1, 1); holder.BorderSizePixel = 0; holder.BackgroundColor3 = Color3.fromRGB(66, 104, 116)
			holder.Parent = surface
			MapSheet.Hang(holder, MapCatalog.Current(), 1)
			hung = holder
		end
		hang()
		MapCatalog.OnChanged(hang)
		surface.Parent = player.PlayerGui
		local left, show = board(room:WaitForChild("BoardLeft") :: BasePart, "RoomSettings", "This match")
		left.Parent = player.PlayerGui; settings = show
		local right, list = board(room:WaitForChild("BoardRight") :: BasePart, "RoomPeople", "Here now")
		right.Parent = player.PlayerGui; here = list
		-- Tapping the map on the wall is the same as the Map button.
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 100; click.Parent = wall
		click.MouseClick:Connect(function() if bar.Visible then gui:SetAttribute("RoomPanel", nil); showMap(true) end end)
		render()
	end)
	gui:GetAttributeChangedSignal("InRoom"):Connect(function()
		gui:SetAttribute("RoomPanel", nil)
		showMap(false)
		render()
	end)
	Waiting.Changed.Event:Connect(render)
	Device.Changed.Event:Connect(render)
	Theme.PresentationChanged.Event:Connect(function() task.defer(render) end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
	render()
	-- The countdown of a match without a host.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if bar.Visible and Waiting.Setup and Waiting.Setup.startsAt then render() end
		end
	end)
end

return Controller
