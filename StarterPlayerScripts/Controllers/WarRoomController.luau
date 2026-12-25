--!strict
-- This player's side of the war room, before a match and after one (ResultRoom fills in After). Before: the map on the wall and the two boards beside it. At the bottom of the
-- screen: one line about the match, the thing you stand next to, and Start. Your crest, People and Chat are MatchScreen's.
-- What it shows and sends all goes through WaitingRoomController; RoomView does the walking in and out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local MapCatalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local Config = require(ReplicatedStorage.Shared.Config.MatchSettingsConfig)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Identity = require(ReplicatedStorage.Shared.Util.ChatIdentity)
local Device = require(script.Parent.DeviceController)
local Figures = require(script.Parent.RoomFigures)
local Board = require(script.Parent.RoomBoard)
local MapSheet = require(script.Parent.MapSheet)
local Look = require(script.Parent.ScreenLook)
local Places = require(script.Parent.ScreenPlaces)
local Strategy = require(script.Parent.StrategyPresentationController)
local Waiting = require(script.Parent.WaitingRoomController)
local Controller = {}
-- How near you stand to something before its button shows, in studs.
local NEXT_TO = 13
-- The last things said, small, while you walk.
local TALK_LINES, TALK_SECONDS = 3, 20
function Controller.CloseMap(): boolean return false end
export type After = { status: string, again: string, active: boolean, ready: boolean, realms: { Board.Line }, moments: { Board.Line }, look: () -> (), press: () -> () }
Controller.After = nil :: After?
Controller.Render = function() end

function Controller.Start()
	require(script.Parent.RoomView).Start()
	Figures.Start()
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local talk: { { who: string, words: string, at: number } } = {}
	local renderTalk: () -> ()
	require(script.Parent.CommunicationsController).Said.Event:Connect(function(userId, words, kind)
		if kind ~= "waiting" and not (kind == "diplomatic" and Controller.After) then return end
		Figures.Say(userId, words)
		local setup = Waiting.Setup
		local speaker = Players:GetPlayerByUserId(userId)
		local who = if speaker then speaker.DisplayName else "Someone"
		for _, guest in if setup then setup.people else {} do if guest.userId == userId then who = guest.name end end
		table.insert(talk, { who = who, words = words, at = os.clock() })
		while #talk > TALK_LINES do table.remove(talk, 1) end
		renderTalk()
	end)

	-- The foot of the screen, clear of the joystick and the jump button.
	local foot = Instance.new("Frame")
	foot.Name = "RoomFoot"; foot.BackgroundTransparency = 1; foot.Active = false; foot.Visible = false; foot.ZIndex = 24
	foot.Parent = gui
	local status = Look.Panel(foot, "RoomStatus")
	local statusWords = Look.Text(status, "Body", true)
	statusWords.Name = "Words"; statusWords.TextXAlignment = Enum.TextXAlignment.Center; statusWords.Size = UDim2.fromScale(1, 1)
	local nextTo: string? = nil
	local useNext: () -> ()
	local near, setNear = Look.Act(foot, "NextTo", function() useNext() end)
	local start, setStart = Look.Act(foot, "Start", function()
		if Controller.After then Controller.After.press() else Waiting.Press() end
	end)
	-- What was just said. Pressing it opens the whole chat.
	local small = Look.Panel(gui, "RoomTalk")
	small.Visible = false; small.ZIndex = 24
	local smallWords = Look.Text(small, "Body")
	smallWords.Name = "Words"; smallWords.RichText = true; smallWords.TextWrapped = true; smallWords.TextTruncate = Enum.TextTruncate.AtEnd
	smallWords.TextColor3 = Theme.Colors.textPrimary; smallWords.TextYAlignment = Enum.TextYAlignment.Top
	smallWords.Position = UDim2.fromOffset(8, 4); smallWords.Size = UDim2.new(1, -16, 1, -8)
	small.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			gui:SetAttribute("RoomPanel", nil)
			Strategy.OpenSystem("Communications")
		end
	end)
	local big = Instance.new("Frame")
	big.Name = "RoomMap"; big.Active = true; big.Visible = false; big.ZIndex = 26; big.BorderSizePixel = 0
	big.BackgroundColor3 = Color3.fromRGB(66, 104, 116); big:SetAttribute("SemanticColor", true)
	big.Parent = gui
	local closeMap: () -> ()
	local close, setClose = Look.Act(big, "Close", function() closeMap() end)
	setClose({ icon = "Close", text = "" })
	close.ZIndex = 40
	for _, item in close:GetDescendants() do if item:IsA("GuiObject") then item.ZIndex = 41 end end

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
		gui:SetAttribute("RoomMapOpen", on)
		if on then fitMap() end
	end
	closeMap = function() showMap(false) end
	function Controller.CloseMap(): boolean
		local was = big.Visible
		showMap(false)
		return was
	end
	local function panel(name: string?)
		showMap(false)
		Strategy.OpenSystem("Map")
		gui:SetAttribute("RoomPanel", name)
	end
	useNext = function()
		if Controller.After then
			if Controller.After.ready then panel(nil); Controller.After.look() end
			return
		end
		if nextTo == "Map" then panel(nil); showMap(true)
		elseif nextTo == "BoardLeft" then panel("Settings")
		elseif nextTo == "BoardRight" then panel("People") end
	end
	renderTalk = function()
		local now = os.clock()
		while talk[1] and now - talk[1].at > TALK_SECONDS do table.remove(talk, 1) end
		local open = gui:GetAttribute("RoomPanel") ~= nil or (gui:GetAttribute("SelectedSystem") or "Map") ~= "Map" or big.Visible
		small.Visible = foot.Visible and #talk > 0 and not open
		if not small.Visible then return end
		local lines = {}
		for _, item in talk do
			table.insert(lines, string.format('<font color="#%s"><b>%s</b></font> %s', Theme.Colors.accentGold:ToHex(), Identity.Safe(item.who), Identity.Safe(item.words)))
		end
		smallWords.Text = table.concat(lines, "\n")
		local at = Places.For(gui)
		local wide = math.floor(math.min(270 * at.scale, gui.AbsoluteSize.X * 0.4))
		smallWords.TextSize = 13
		local plain = {}
		for _, item in talk do table.insert(plain, item.who .. " " .. item.words) end
		local tall = game:GetService("TextService"):GetTextSize(table.concat(plain, "\n"), Theme.AppliedTextSize(13), Enum.Font.GothamMedium, Vector2.new(wide - 18, 1000)).Y
		Places.Put(small, Rect.new(at.News.Min.X, at.News.Max.Y + at.gap, at.News.Min.X + wide, at.News.Max.Y + at.gap + math.min(tall + 10, gui.AbsoluteSize.Y * 0.3)))
	end

	local hasStart = false
	local function layout()
		local at = Places.For(gui)
		local place, tall, gap = at.Here, at.button + 2, at.gap
		local words = math.ceil(24 * at.scale)
		-- An open page takes the foot's place where both don't fit.
		local paged = gui:GetAttribute("RoomPanel") ~= nil or (gui:GetAttribute("SelectedSystem") or "Map") ~= "Map"
		foot.Visible = (Waiting.Setup ~= nil or Controller.After ~= nil) and gui:GetAttribute("ResultOpen") ~= true and gui:GetAttribute("InRoom") == true and not big.Visible and not (paged and (at.phone or place.Max.X > (Device.Drawer(gui))))
		foot.Position = UDim2.fromOffset(place.Min.X, place.Max.Y - tall - words - gap - 2)
		foot.Size = UDim2.fromOffset(place.Width, tall + words + gap)
		local wide = math.min(place.Width, Places.Measure(statusWords.Text, 14, true) + math.ceil(24 * at.scale))
		statusWords.TextSize = 14
		status.Position = UDim2.fromOffset((place.Width - wide) // 2, 0); status.Size = UDim2.fromOffset(wide, words)
		local list: { TextButton } = {}
		if nextTo then table.insert(list, near) end
		if hasStart then table.insert(list, start) end
		near.Visible, start.Visible = nextTo ~= nil, hasStart
		local each = math.min((place.Width - gap * math.max(0, #list - 1)) / math.max(1, #list), 210 * at.scale)
		local from = (place.Width - each * #list - gap * math.max(0, #list - 1)) / 2
		for index, item in list do item.Position = UDim2.fromOffset(from + (index - 1) * (each + gap), words + gap); item.Size = UDim2.fromOffset(each, tall) end
		local side = math.max(40, math.ceil(36 * at.scale))
		close.Position = UDim2.new(1, -side - 4, 0, 4); close.Size = UDim2.fromOffset(side, side)
		big.Position = UDim2.fromOffset(at.Page.Min.X, at.Page.Min.Y); big.Size = UDim2.fromOffset(at.Page.Width, at.Page.Height)
		if big.Visible then fitMap() end
		renderTalk()
	end

	type Show = (string, string, { Board.Line }) -> ()
	local settings: Show?, here: Show? = nil, nil
	local function render()
		local after, setup = Controller.After, Waiting.Setup
		if after then
			statusWords.Text = after.status
			hasStart = true
			setStart({ icon = "Flag", text = after.again, gold = true, off = not after.active })
			layout()
			if settings then settings("Final ranking", "Land", after.realms) end
			if here then here("Key moments", "", after.moments) end
			return
		end
		if not setup then showMap(false); foot.Visible = false; renderTalk(); return end
		local host: string? = nil
		local names: { Board.Line } = {}
		for _, guest in setup.people do
			if guest.userId == setup.hostId then host = guest.name end
			table.insert(names, { left = guest.name, right = if guest.userId == setup.hostId then "Host" elseif not guest.here then "Joining" elseif guest.ready then "Ready" else "" })
		end
		local wait = if host then (if setup.hostId == player.UserId then "You start it" else "Waiting for the host")
			elseif #setup.people < 2 then "Waiting for others"
			elseif setup.startsAt then string.format("Starts in %d", math.max(0, math.ceil(setup.startsAt - workspace:GetServerTimeNow()))) else ""
		statusWords.Text = (if host then host .. "'s match" else "Open match") .. string.format(" · %d of %d", #setup.people, setup.settings.players) .. (if wait ~= "" then " · " .. wait else "")
		local label, active = Waiting.StartButton()
		-- Only who can start or be ready sees the button.
		hasStart = active or Waiting.Starting
		setStart({ icon = if label == "Not ready" then "Close" else "Yes", text = label, gold = label ~= "Not ready", off = not active })
		layout()
		if settings then
			local lines = {}
			for _, row in Config.Rows do table.insert(lines, { left = row.name, right = Config.Text(row.key, setup.settings[row.key], setup.settings.map) or "", faint = true }) end
			settings("This match", "", lines)
		end
		if here then here("Here now", string.format("%d of %d", #setup.people, setup.settings.players), names) end
	end

	Controller.Render = render

	local AFTER = { "Look", "Look closer" }
	local NAMES = { Map = { "Map", "See the map" }, BoardLeft = { "Settings", "Match settings" }, BoardRight = { "People", "Who is here" } }
	-- The one thing you stand next to. E presses it on a computer.
	task.spawn(function()
		local wasAfter = false
		while true do
			task.wait(0.2)
			local found: string?, best = nil, NEXT_TO
			local room, character = workspace:FindFirstChild("WarRoom"), player.Character
			local root = character and character.PrimaryPart
			if foot.Visible and room and root then
				for name in NAMES do
					local part = room:FindFirstChild(name)
					if not part or not part:IsA("BasePart") then continue end
					local here = part.CFrame:PointToObjectSpace(root.Position)
					local half = part.Size / 2
					local away = (here - Vector3.new(math.clamp(here.X, -half.X, half.X), here.Y, math.clamp(here.Z, -half.Z, half.Z))).Magnitude
					if away < best then best = away; found = name end
				end
			end
			local after = Controller.After
			-- After a match the result can be opened from anywhere in the room.
			if after then found = if after.ready and foot.Visible then "Map" else nil end
			if found ~= nextTo or wasAfter ~= (after ~= nil) then
				nextTo = found; wasAfter = after ~= nil
				local words = if after then AFTER else NAMES[found or "Map"]
				if found then setNear({ icon = words[1], text = words[2], key = if Device.UsesTouch() then nil else "E" }) end
				layout()
			end
			if talk[1] then renderTalk() end
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not foot.Visible then return end
		if input.KeyCode == Enum.KeyCode.E and nextTo then useNext() end
	end)
	-- The walls. The room is on every screen before anyone walks in.
	task.spawn(function()
		local room = workspace:WaitForChild("WarRoom", 60)
		if not room then return end
		local wall = room:WaitForChild("Map") :: BasePart
		local surface = Board.Face(wall, "RoomWallMap")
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
		local left, show = Board.Hang(room:WaitForChild("BoardLeft") :: BasePart, "RoomSettings")
		left.Parent = player.PlayerGui; settings = show
		local right, list = Board.Hang(room:WaitForChild("BoardRight") :: BasePart, "RoomPeople")
		right.Parent = player.PlayerGui; here = list
		-- Tapping the map on the wall is the same as the Map button.
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 100; click.Parent = wall
		click.MouseClick:Connect(function() if not foot.Visible then return end
			if Controller.After then useNext() else panel(nil); showMap(true) end
		end)
		render()
	end)
	gui:GetAttributeChangedSignal("InRoom"):Connect(function()
		gui:SetAttribute("RoomPanel", nil)
		showMap(false)
		render()
	end)
	Waiting.Changed.Event:Connect(render)
	for _, attribute in { "RoomPanel", "SelectedSystem", "RoomMapOpen", "ResultOpen" } do gui:GetAttributeChangedSignal(attribute):Connect(function() layout() end) end
	Device.Changed.Event:Connect(render)
	Theme.PresentationChanged.Event:Connect(function() task.defer(render) end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
	render()
	-- The countdown of a match without a host.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if foot.Visible and Waiting.Setup and Waiting.Setup.startsAt then render() end
		end
	end)
end

return Controller
