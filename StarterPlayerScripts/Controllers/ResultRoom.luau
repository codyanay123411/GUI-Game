--!strict
-- After a match: who won, over the final map; then the same war room as before, with the replay on the wall for everyone at
-- the same moment, the realms on the left board and the key moments on the right one. MatchResult has what the server
-- said, ReplayPage is Look closer, WarRoomController draws the boards and the buttons.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Recording = require(ReplicatedStorage.Shared.Util.MatchRecording)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Context = require(script.Parent.MapContextController)
local Look = require(script.Parent.ScreenLook)
local MapSheet = require(script.Parent.MapSheet)
local Places = require(script.Parent.ScreenPlaces)
local ReplayMap = require(script.Parent.ReplayMap)
local ReplayPage = require(script.Parent.ReplayPage)
local Result = require(script.Parent.MatchResult)
local RoomView = require(script.Parent.RoomView)
local Settings = require(script.Parent.GameSettingsController)
local Strategy = require(script.Parent.StrategyPresentationController)
local War = require(script.Parent.WarRoomController)
local Room = {}
local started = false

-- More than this can't be read on the board from across the room.
local BOARD_MOMENTS = 9
-- The room opens before this; if it doesn't, a button does.
local BANNER_SECONDS = 6
local FRAME = 1 / 24

-- Whether matches end in the war room at all. Without one, the older result window shows instead.
function Room.Has(): boolean return workspace:FindFirstChild("WarRoom") ~= nil end
Room.FinalMap = function() end
Room.Back = function() end

function Room.Start()
	if started then return end
	started = true
	Result.Start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local gui = playerGui:WaitForChild("HierarchyPrototypeGui") :: any
	local screen = Instance.new("ScreenGui")
	screen.Name = "ResultScreen"; screen.ResetOnSpawn = false; screen.DisplayOrder = 22; screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Settings.RegisterPresentationRoot(screen)
	screen.Parent = playerGui

	local banner = Look.Panel(screen, "Winner", "Offer")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	local big, small = Look.Text(banner, "Heading", true), Look.Text(banner, "Body")
	big.Name = "Heading"; small.Name = "About"; big.TextColor3 = Theme.Colors.accentGold
	big.TextXAlignment = Enum.TextXAlignment.Center; small.TextXAlignment = Enum.TextXAlignment.Center
	local back, setBack = Look.Act(screen, "Back", function() Room.Back() end)

	local endedAt = 0
	local wasEnded = false
	local wall: Frame? = nil
	local film: Recording.Film?, draw: ((Recording.Film) -> ())? = nil, nil
	local done: Frame?, clock: TextLabel? = nil, nil
	local lit = -1

	local function inRoom(): boolean return player:GetAttribute("InRoom") ~= nil end
	local function away(): boolean return gui:GetAttribute("FinalMap") == true end
	-- How far into the match the wall is. It starts for everyone at the same moment.
	local function moment(header: Result.Header): number
		return math.clamp((workspace:GetServerTimeNow() - header.startsAt) / Recording.Length(header.seconds), 0, 1) * header.seconds
	end

	local function layout()
		local at = Places.For(screen)
		local function s(value: number): number return math.ceil(value * at.scale) end
		local shown = Result.Ended and Room.Has() and not inRoom() and os.clock() - endedAt < BANNER_SECONDS
		banner.Visible = shown
		if shown then
			big.Text = Result.Heading(); small.Text = Result.About()
			big.TextSize = if at.phone then 24 else 32; small.TextSize = 14
			local wide = math.max(Places.Measure(big.Text, big.TextSize, true), Places.Measure(small.Text, 14)) + s(48)
			banner.Position = UDim2.new(0.5, 0, 0, at.News.Max.Y + s(14)); banner.Size = UDim2.fromOffset(math.min(wide, screen.AbsoluteSize.X - 16), s(78))
			big.Position = UDim2.fromOffset(0, s(8)); big.Size = UDim2.new(1, 0, 0, s(40))
			small.Position = UDim2.fromOffset(0, s(48)); small.Size = UDim2.new(1, 0, 0, s(22))
		end
		-- On the final map, and for anyone the room did not open for.
		back.Visible = Result.Ended and Room.Has() and not shown and (away() or not inRoom()) and not ReplayPage.IsOpen() and (gui:GetAttribute("SelectedSystem") or "Map") == "Map"
		setBack({ icon = if inRoom() then "Back" else "Look", text = if inRoom() then "Back to the room" else "See the result", gold = true })
		local wide = math.max(at.Answer.Width * 0.8, Places.Measure("Back to the room", 14, true) + s(46))
		back.Position = UDim2.fromOffset(at.Answer.Max.X - wide, at.Answer.Min.Y); back.Size = UDim2.fromOffset(wide, at.button + 2)
	end

	-- The boards, and what stands at the foot of the screen.
	local function boards()
		local header = Result.Header
		if not Result.Ended or not Room.Has() then
			if War.After then War.After = nil; War.Render() end
			return
		end
		local realms: { any }, moments: { any } = {}, {}
		local now = if header then moment(header) else 0
		if header then
			local realm: Color3 = RealmColors.Unclaimed
			for _, row in header.rows do
				local person = header.people[row.who]
				if row.place then realm = RealmColors.ByIndex(person.color) end
				table.insert(realms, { left = (if row.place then row.place .. "  " elseif row.note == "left" then "" else "     ") .. person.name, right = RulerWeight.Text(row.land),
					color = if row.note == "left" then RealmColors.Unclaimed else realm, faint = row.note == "left" })
			end
			lit = 0
			for _, item in header.moments do
				if item.rank > BOARD_MOMENTS then continue end
				local reached = now >= item.at
				if reached then lit += 1 end
				table.insert(moments, { left = item.text, right = Result.Clock(item.at), faint = not reached, wrap = true })
			end
		end
		local words, active = Result.Again()
		War.After = {
			status = Result.Waits() or Result.Heading() .. " · " .. Result.About(true) .. (if header then " · " .. Result.Clock(header.seconds) else ""),
			again = words, active = active, ready = Result.Events ~= nil, realms = realms, moments = moments,
			look = function() Strategy.OpenSystem("Map"); ReplayPage.Open() end, press = Result.PressAgain,
		}
		War.Render()
	end

	local function hang()
		local header, events = Result.Header, Result.Events
		if not header or not events or not Room.Has() then
			if wall then wall:Destroy(); wall = nil; film = nil; draw = nil end
			return
		end
		if wall then return end
		local surface = playerGui:FindFirstChild("RoomWallMap")
		if not surface then return end
		local made = Instance.new("Frame")
		made.Name = "Replay"; made.Size = UDim2.fromScale(1, 1); made.BorderSizePixel = 0; made.BackgroundColor3 = MapSheet.Sea; made.ZIndex = 20
		made:SetAttribute("SemanticColor", true)
		local space = Instance.new("Frame")
		space.Name = "Space"; space.BackgroundTransparency = 1; space.Size = UDim2.new(1, 0, 1, -34); space.ZIndex = 21; space.Parent = made
		local track = Instance.new("Frame")
		track.Name = "Track"; track.BorderSizePixel = 0; track.BackgroundColor3 = Color3.fromRGB(12, 38, 50); track.ZIndex = 21
		track.Position = UDim2.new(0, 20, 1, -24); track.Size = UDim2.new(1, -130, 0, 10); track:SetAttribute("SemanticColor", true); track.Parent = made
		local fill = Instance.new("Frame")
		fill.Name = "Done"; fill.BorderSizePixel = 0; fill.BackgroundColor3 = Theme.Colors.accentGold; fill.ZIndex = 22; fill:SetAttribute("SemanticColor", true); fill.Parent = track
		for _, item in header.moments do
			local tick = Instance.new("Frame")
			tick.Name = "Moment"; tick.BorderSizePixel = 0; tick.BackgroundColor3 = Color3.new(1, 1, 1); tick.ZIndex = 23; tick:SetAttribute("SemanticColor", true)
			tick.AnchorPoint = Vector2.new(0.5, 0.5); tick.Position = UDim2.fromScale(math.clamp(item.at / math.max(1, header.seconds), 0, 1), 0.5); tick.Size = UDim2.fromOffset(3, 18)
			tick.Parent = track
		end
		local words = Instance.new("TextLabel")
		words.Name = "Time"; words.BackgroundTransparency = 1; words.Font = Enum.Font.GothamBold; words.TextSize = 24; words.TextColor3 = Color3.new(1, 1, 1); words.ZIndex = 22
		words.Position = UDim2.new(1, -102, 1, -34); words.Size = UDim2.fromOffset(92, 30); words.TextXAlignment = Enum.TextXAlignment.Right; words.Parent = made
		done, clock = fill, words
		made.Parent = surface
		film = Recording.Film(events)
		draw = ReplayMap.Hang(space, header.people, Result.Me, 22)
		wall = made
	end

	local function render() hang(); boards(); layout() end

	ReplayPage.Start(screen, function() Room.FinalMap() end, function(open)
		gui:SetAttribute("ResultOpen", if open then true else nil)
		render()
	end)
	Room.FinalMap = function() ReplayPage.Close(); Strategy.OpenSystem("Map"); RoomView.SetAway(true) end
	Room.Back = function()
		if inRoom() then RoomView.SetAway(false) else ReplayPage.Open() end
	end

	local function follow()
		if Result.Ended and not wasEnded then
			endedAt = os.clock()
			if Room.Has() then
				Strategy.OpenSystem("Map"); Context.CloseCard()
				task.delay(BANNER_SECONDS + 0.1, layout)
			end
		end
		wasEnded = Result.Ended
		render()
	end
	Result.Changed.Event:Connect(follow)
	MatchIntent.OnChanged(function() RoomView.SetAway(false) end)
	player:GetAttributeChangedSignal("InRoom"):Connect(render)
	for _, attribute in { "FinalMap", "InRoom", "SelectedSystem" } do gui:GetAttributeChangedSignal(attribute):Connect(render) end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	Theme.PresentationChanged.Event:Connect(function() task.defer(layout) end)
	-- What the server said before this screen was ready.
	follow()
	-- The wall. Once it has played it rests on the final map.
	task.spawn(function()
		local last = -1
		while true do
			task.wait(FRAME)
			local header, now, paint = Result.Header, film, draw
			if not header or not now or not paint then last = -1; continue end
			if gui:GetAttribute("InRoom") ~= true or ReplayPage.IsOpen() then continue end
			local at = moment(header)
			if at == last then continue end
			last = at
			Recording.Seek(now, at); paint(now)
			if done then done.Size = UDim2.fromScale(at / math.max(1, header.seconds), 1) end
			if clock then clock.Text = Result.Clock(at) end
			local reached = 0
			for _, item in header.moments do if item.rank <= BOARD_MOMENTS and at >= item.at then reached += 1 end end
			if reached ~= lit then boards() end
		end
	end)
	-- The words under a vote that waits change by themselves.
	task.spawn(function()
		local said: string? = nil
		while true do
			task.wait(1)
			local waits = Result.Waits()
			if waits ~= said then said = waits; if Result.Ended then render() end end
		end
	end)
end

return Room
