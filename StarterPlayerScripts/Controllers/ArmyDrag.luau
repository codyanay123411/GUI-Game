--!strict
-- Dragging your ruler onto land: the lands you can reach light up, and letting go does what pressing Attack or Go there
-- on that land's card does. Letting go anywhere else does nothing. Also what pressing a badge on the map opens.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Catalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local Resolver = require(ReplicatedStorage.Shared.Util.ContextActionResolver)
local ArmyStatus = require(script.Parent.ArmyStatus)
local Device = require(script.Parent.DeviceController)
local Look = require(script.Parent.ScreenLook)
local Map = require(script.Parent.TerritoryMapController)
local News = require(script.Parent.MatchNews)
local Person = require(script.Parent.PersonCard)
local Places = require(script.Parent.ScreenPlaces)
local State = require(script.Parent.MapContextState)
local Drag = {}
local started = false

-- How near a press must be to a ruler to pick them up, and to a badge to open it. Thumbs are wide.
local GRAB, TOUCH_BADGE, MOUSE_BADGE = 30, 20, 13
-- The figure stands under its badge.
local FIGURE = 26
-- Near the screen's edge the map slides this many points a second.
local EDGE, SLIDE = 44, 420
local GOLD, GREY = Theme.Colors.accentGold, Theme.Colors.textSecondary
-- What letting go does, the first that fits.
local DROPS = { "Go", "Battle", "Naval", "War", "Betrayal" }

function Drag.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local stage = gui:WaitForChild("MapStage") :: Frame

	local layer = Instance.new("Frame")
	layer.Name = "ArmyDrag"; layer.Active = false; layer.BackgroundTransparency = 1; layer.Visible = false
	layer.Size = UDim2.fromScale(1, 1); layer.ZIndex = 60; layer.Parent = gui
	local line = Instance.new("Frame")
	line.Name = "Line"; line.BorderSizePixel = 0; line.AnchorPoint = Vector2.new(0.5, 0.5); line.Active = false
	line:SetAttribute("SemanticColor", true); line.Parent = layer
	local ring = Instance.new("Frame")
	ring.Name = "Ring"; ring.BackgroundTransparency = 1; ring.AnchorPoint = Vector2.new(0.5, 0.5); ring.Active = false
	ring.Size = UDim2.fromOffset(46, 46); ring:SetAttribute("SemanticColor", true); ring.Parent = layer
	local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0.5, 0); round.Parent = ring
	local edge = Instance.new("UIStroke"); edge.Thickness = 3; edge.Parent = ring
	local plate = Look.Panel(layer, "Plate")
	plate.Active = false; plate:SetAttribute("BlocksMapInput", nil); plate.AnchorPoint = Vector2.new(0.5, 1); plate.ZIndex = 2
	local words = Look.Text(plate, "Body", true)
	words.Size = UDim2.fromScale(1, 1); words.TextXAlignment = Enum.TextXAlignment.Center

	local function me(): string?
		for _, ruler in State.hierarchy.rulers or {} do if tonumber(ruler.userId) == player.UserId then return ruler.rulerId end end
		return nil
	end
	local function badge(id: string): GuiObject?
		local crests = stage:FindFirstChild("RulerCrests")
		local found = if crests then crests:FindFirstChild("Crest_" .. id) else nil
		return if found and found:IsA("GuiObject") and found.Visible then found else nil
	end
	local function middle(item: GuiObject): Vector2 return item.AbsolutePosition + item.AbsoluteSize / 2 end
	local function able(): boolean
		return Device.New(gui) and gui:GetAttribute("MatchEnded") ~= true and gui:GetAttribute("WaitingRoom") ~= true
	end

	-- Every land letting go on would do something, and what.
	local function reachable(): { [string]: string }
		local out: { [string]: string } = {}
		local map = Catalog.Current()
		for _, t in map.territories do
			local context = Resolver.Resolve(State, map.territories, t.id, player.UserId, false, workspace:GetServerTimeNow(), map)
			if not context then continue end
			for _, wanted in DROPS do
				for _, action in context.actions do if action.id == wanted and action.ready ~= false and not out[t.id] then out[t.id] = wanted end end
			end
		end
		return out
	end

	local lands: { [string]: string } = {}
	local finger = Vector2.zero
	local over: string? = nil
	local sliding: RBXScriptConnection? = nil

	local function draw()
		local id = me()
		local from = if id then badge(id) else nil
		local origin = layer.AbsolutePosition
		over = Map.PickAt(finger)
		local doing = if over then lands[over] else nil
		local color = if doing then GOLD else GREY
		local to = finger - origin
		ring.Position = UDim2.fromOffset(to.X, to.Y); edge.Color = color
		line.Visible = from ~= nil
		if from then
			local start = middle(from) - origin
			local along = to - start
			line.Position = UDim2.fromOffset((start.X + to.X) / 2, (start.Y + to.Y) / 2)
			line.Size = UDim2.fromOffset(math.max(0, along.Magnitude - 23), 4)
			line.Rotation = math.deg(math.atan2(along.Y, along.X)); line.BackgroundColor3 = color
		end
		local name = if over then Catalog.Names[over] or over else nil
		plate.Visible = name ~= nil
		if name then
			words.Text = if doing == "Go" then "Go to " .. name elseif doing == "Battle" then "Battle at " .. name elseif doing then "Attack " .. name else name
			words.TextSize = 14; words.TextColor3 = if doing then Theme.Colors.textPrimary else GREY
			local width = Places.Measure(words.Text, 14, true) + 24
			local tall = math.ceil(28 * Theme.Presentation.UIScale)
			plate.Size = UDim2.fromOffset(width, tall)
			-- Above the finger, so the hand never hides it; below it at the very top.
			local x = math.clamp(to.X, width / 2 + 4, math.max(width / 2 + 4, layer.AbsoluteSize.X - width / 2 - 4))
			plate.Position = UDim2.fromOffset(x, if to.Y - 34 - tall < 0 then to.Y + 34 + tall else to.Y - 34)
		end
	end
	local function stop()
		if sliding then sliding:Disconnect(); sliding = nil end
		layer.Visible = false
		lands = {}; over = nil
		Map.Light(nil)
	end

	Map.Grab = {
		-- Whether this press is on your ruler, and there is anywhere to go.
		Press = function(at: Vector2): boolean
			if not able() then return false end
			local id = me()
			local mine = if id then badge(id) else nil
			if not mine then return false end
			local center = middle(mine)
			local reach = if Device.UsesTouch() or Device.IsPhone() then GRAB else GRAB - 8
			local below = at.Y - center.Y
			if math.abs(at.X - center.X) > reach or below < -reach or below > reach + FIGURE then return false end
			lands = reachable()
			return next(lands) ~= nil
		end,
		Begin = function(at: Vector2)
			finger = at
			Map.Select(nil)
			local lit: { [string]: boolean } = {}
			for id in lands do lit[id] = true end
			Map.Light(lit)
			layer.Visible = true
			sliding = RunService.RenderStepped:Connect(function(dt)
				if not able() then stop(); return end
				local low, size = stage.AbsolutePosition, stage.AbsoluteSize
				local x = if finger.X < low.X + EDGE then 1 elseif finger.X > low.X + size.X - EDGE then -1 else 0
				local y = if finger.Y < low.Y + EDGE then 1 elseif finger.Y > low.Y + size.Y - EDGE then -1 else 0
				if x ~= 0 or y ~= 0 then Map.Slide(Vector2.new(x, y) * SLIDE * dt) end
				draw()
			end)
			draw()
		end,
		Move = function(at: Vector2) finger = at end,
		Drop = function(at: Vector2)
			if not sliding then return end
			finger = at
			draw()
			local id = over
			local doing = if id then lands[id] else nil
			stop()
			if id and doing then Map.Select(id, doing) end
		end,
		Cancel = stop,
	}
	-- A badge under the finger: a ruler's card, or your own army. Your own badge is your land.
	Map.PressBadge = function(at: Vector2): boolean
		if not able() then return false end
		local mine = me()
		local best: any, nearest = nil, math.huge
		for _, row in State.figures do
			if row.rulerId == mine and not row.army then continue end
			local item = badge(row.id)
			if not item then continue end
			local away = (middle(item) - at).Magnitude
			if away < nearest then best, nearest = row, away end
		end
		if not best or nearest > (if Device.UsesTouch() or Device.IsPhone() then TOUCH_BADGE else MOUSE_BADGE) then return false end
		Map.Select(nil)
		-- After the map has heard that no land is picked, which closes every card.
		task.defer(function() if best.rulerId == mine then ArmyStatus.Show() else Person.Show(best.rulerId) end end)
		return true
	end

	-- Said once, in the first match.
	task.spawn(function()
		while not able() or #State.figures == 0 or not me() do task.wait(1) end
		task.wait(3)
		if able() then News.Show("Drag your ruler onto land to attack it or ride there.", 9) end
	end)
end

return Drag
