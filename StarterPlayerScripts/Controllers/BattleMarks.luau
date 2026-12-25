--!strict
-- Crossed swords and the time left on every land in your realm that is under attack, or that you are attacking.
-- Off the screen they wait at its edge with an arrow. Pressing them goes to the battle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local View = require(ReplicatedStorage.Shared.Util.PlayerRelevantView)
local Answers = require(script.Parent.MatchAnswers)
local CornerMap = require(script.Parent.CornerMap)
local Device = require(script.Parent.DeviceController)
local Icons = require(script.Parent.ScreenIcons)
local Look = require(script.Parent.ScreenLook)
local Map = require(script.Parent.TerritoryMapController)
local Places = require(script.Parent.ScreenPlaces)
local State = require(script.Parent.MapContextState)
local C = Theme.Colors
local Marks = {}
local started = false
-- From straight right, clockwise.
local ARROWS = { "→", "↘", "↓", "↙", "←", "↖", "↑", "↗" }

function Marks.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: any
	local stage = gui:WaitForChild("MapStage") :: Frame
	local layer = Instance.new("Frame")
	layer.Name = "BattleMarks"; layer.BackgroundTransparency = 1; layer.Active = false; layer.Size = UDim2.fromScale(1, 1); layer.ZIndex = 15
	layer.Parent = gui
	type Mark = { button: TextButton, words: TextLabel, icon: Frame, time: string }
	local marks: { [string]: Mark } = {}

	local function make(id: string): Mark
		local button = Instance.new("TextButton")
		button.Name = "Battle_" .. id; button.Text = ""; button.AutoButtonColor = false; button.BorderSizePixel = 0
		button.BackgroundColor3 = C.danger; button:SetAttribute("BlocksMapInput", true); button:SetAttribute("SemanticColor", true)
		local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 8); corner.Parent = button
		local edge = Instance.new("UIStroke"); edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; edge.Color = C.accentGold; edge.Thickness = 1.5; edge.Parent = button
		local icon = Icons.Draw(button, "Attack", C.dangerText, 2)
		local words = Look.Text(button, "Body", true)
		words.TextColor3 = C.dangerText; words.TextTruncate = Enum.TextTruncate.None
		button.Parent = layer
		button.Activated:Connect(function() Answers.Battle(id) end)
		return { button = button, words = words, icon = icon, time = "" }
	end
	local function reposition()
		local scale = Theme.Presentation.UIScale
		local at = Places.For(gui)
		local tall = math.ceil(math.max(30, 28 * scale))
		local low = stage.AbsolutePosition
		local top, bottom = gui.AbsolutePosition.Y + at.News.Max.Y + 4 + tall / 2, gui.AbsolutePosition.Y + gui.AbsoluteSize.Y - tall / 2 - 6
		for _, name in { "LandCard", "PersonCard", "ArmyCard" } do
			local open = gui:FindFirstChild(name)
			if open and open.Visible then bottom = math.min(bottom, open.AbsolutePosition.Y - tall / 2 - 6) end
		end
		for id, mark in marks do
			local point = Map.Project(id)
			mark.button.Visible = point ~= nil
			if not point then continue end
			-- Below the land's name; rulers stand above it.
			point += Vector2.new(0, Theme.AppliedTextSize(12) / 2 + tall / 2 + 5)
			local wide = 30
			local held = Vector2.new(math.clamp(point.X, low.X + 44, math.max(low.X + 44, low.X + stage.AbsoluteSize.X - 44)), math.clamp(point.Y, top, math.max(top, bottom)))
			local off = point - held
			local arrow = ""
			if off.Magnitude > 20 then arrow = ARROWS[math.floor(math.atan2(off.Y, off.X) / (math.pi / 4) + 0.5) % 8 + 1] end
			local words = mark.time .. (if arrow ~= "" then (if mark.time ~= "" then " " else "") .. arrow else "")
			local mine = math.floor(tall * 0.62)
			local text = if words == "" then 0 else Places.Measure(words, 14, true) + 6
			wide = mine + 12 + text
			local size = Vector2.new(math.max(wide, 40), tall)
			local corner = CornerMap.Avoid(held - size / 2, size) - layer.AbsolutePosition
			mark.button.Position = UDim2.fromOffset(corner.X, corner.Y); mark.button.Size = UDim2.fromOffset(size.X, size.Y)
			mark.icon.Position = UDim2.fromOffset(if text == 0 then (size.X - mine) // 2 else 6, (tall - mine) // 2); mark.icon.Size = UDim2.fromOffset(mine, mine)
			mark.words.Text = words; mark.words.TextSize = 14
			mark.words.Position = UDim2.fromOffset(mine + 9, 0); mark.words.Size = UDim2.new(0, text, 1, 0)
		end
	end
	local function refresh()
		local shown: { [string]: boolean } = {}
		local on = Device.New(gui) and gui:GetAttribute("MatchEnded") ~= true and gui:GetAttribute("VictoryOverlayOpen") ~= true and gui:GetAttribute("WaitingRoom") ~= true
		layer.Visible = on
		local me: any = nil
		for _, ruler in State.hierarchy.rulers or {} do if tonumber(ruler.userId) == player.UserId then me = ruler end end
		if on and me then
			local own: { [string]: any } = {}
			for _, war in State.military.wars or {} do own[war.warId] = war end
			for _, war in View.FilterWarsForLocalRoot(State.warfare.wars, me.rootRulerId or me.rulerId, me.rulerId) do
				local id = war.targetTerritoryId
				shown[id] = true
				local mark = marks[id]
				if not mark then mark = make(id); marks[id] = mark end
				local mine = own[war.warId]
				local ends = if war.travel and war.travel.arrivesAt > workspace:GetServerTimeNow() then war.travel.arrivesAt
					elseif mine and mine.phase == "commit" then mine.windowEndsAt else nil
				local left = if ends then math.ceil(ends - workspace:GetServerTimeNow()) else 0
				mark.time = if left > 0 then left .. "s" else ""
			end
		end
		for id, mark in marks do if not shown[id] then mark.button:Destroy(); marks[id] = nil end end
		reposition()
	end
	Map.Follow(reposition)
	State.Changed.Event:Connect(function(system, kind) if kind == "State" and (system == "warfare" or system == "military") or system == "match" then refresh() end end)
	task.spawn(function() while true do task.wait(0.25); refresh() end end)
end

return Marks
