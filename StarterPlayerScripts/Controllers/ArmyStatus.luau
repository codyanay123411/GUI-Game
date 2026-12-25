--!strict
-- The army you sent, in one line at the bottom of the map: how many, where to, how long, and Call back.
-- The server owns the army and decides whether it may turn around.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Catalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local Card = require(script.Parent.ScreenCard)
local Device = require(script.Parent.DeviceController)
local Map = require(script.Parent.TerritoryMapController)
local State = require(script.Parent.MapContextState)
local Status = {}
function Status.Show() end
function Status.Hide() end
function Status.Recall() end
local started = false

function Status.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local stage = gui:WaitForChild("MapStage") :: Frame
	local intent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TravelClientEvent") :: RemoteEvent
	local names = Catalog.Names

	local frame = Instance.new("Frame")
	frame.Name = "ArmyStatus"; frame.Visible = false; frame.Active = true; frame.ZIndex = 5
	frame:SetAttribute("BlocksMapInput", true)
	frame.AnchorPoint = Vector2.new(0, 1); frame.AutomaticSize = Enum.AutomaticSize.X
	Theme.applyPanel(frame)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal; list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder; list.Padding = UDim.new(0, 8); list.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 4); pad.Parent = frame
	local function button(name: string, order: number): TextButton
		local item = Instance.new("TextButton")
		item.Name = name; item.LayoutOrder = order; item.ZIndex = 6; item.TextSize = 14
		item.AutomaticSize = Enum.AutomaticSize.X
		item.Parent = frame
		return item
	end
	-- Pressing the words shows the place on the map.
	local words = button("Words", 1)
	words.BackgroundTransparency = 1
	Theme.applyText(words, "Body")
	words.TextColor3 = Theme.Colors.textPrimary
	local recall = button("Recall", 2)
	recall.Text = "Call back"
	local inset = Instance.new("UIPadding")
	inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 10), UDim.new(0, 10); inset.Parent = recall
	Theme.applyPrimaryButton(recall, true)
	frame.Parent = stage

	local shownId: string? = nil
	-- On the new screens it is the card of the army you pressed.
	local card = Card.New(gui, "ArmyCard")
	local open = false
	local asked = false
	local caption = stage:WaitForChild("TextBacking") :: Frame
	local function layout()
		local scale = Theme.Presentation.UIScale
		frame.Size = UDim2.fromOffset(0, 48 * scale)
		words.Size, recall.Size = UDim2.fromOffset(0, 40 * scale), UDim2.fromOffset(0, 40 * scale)
		local bottom = if caption.Visible then caption.AbsolutePosition.Y - stage.AbsolutePosition.Y else stage.AbsoluteSize.Y
		frame.Position = UDim2.fromOffset(8, bottom - 8)
	end
	local function render()
		local army = State.military.army
		local out = army ~= nil and gui:GetAttribute("MatchEnded") ~= true and gui:GetAttribute("WaitingRoom") ~= true
		frame.Visible = out and not Device.New(gui)
		if not out or not army then asked = false; open = false; card.Hide(); return end
		local left = if army.arrivesAt then string.format(" · %ds", math.max(0, math.ceil(army.arrivesAt - workspace:GetServerTimeNow()))) else ""
		local placeId, doing = army.provinceId, "marching to %s"
		if army.phase == "Sea" then placeId, doing = army.targetId, "sailing to %s"
		elseif army.phase == "Battle" then doing = "fighting at %s"
		elseif army.phase == "Home" then
			placeId = army.homeId or army.provinceId
			doing = if army.homeId then "coming back to %s" else "waiting for you in %s"
		end
		shownId = placeId
		words.Text = string.format("Your army: %d ", army.amount) .. string.format(doing, names[placeId] or placeId) .. left
		if army.phase ~= "Out" then asked = false end
		if open then
			card.Show({
				title = "Your army", sub = army.amount .. " troops", color = nil,
				notes = { string.format(doing, names[placeId] or placeId):gsub("^%l", string.upper) .. left },
				actions = if army.phase == "Out" then { { id = "Recall", icon = "Back", text = if asked then "Calling…" else "Call back", gold = true, off = asked } } else {},
				press = function() Status.Recall() end,
				more = nil,
				close = function() open = false; card.Hide() end,
			})
		end
		recall.Visible = army.phase == "Out"
		pad.PaddingRight = UDim.new(0, if recall.Visible then 4 else 10)
		recall.Active = not asked
		Theme.applyPrimaryButton(recall, recall.Active)
	end
	words.Activated:Connect(function() if shownId then Map.Focus(shownId) end end)
	function Status.Show() open = true; render() end
	function Status.Hide() open = false; card.Hide() end
	Map.SelectionChanged.Event:Connect(function(id) if id then Status.Hide() end end)
	function Status.Recall()
		if asked then return end
		asked = true
		MatchIntent.Send(intent, "Recall")
		render()
		task.delay(2, function() asked = false; render() end)
	end
	recall.Activated:Connect(function() Status.Recall() end)
	State.Changed.Event:Connect(function(system, kind)
		if system == "match" or (system == "military" and kind == "State") then render() end
	end)
	for _, attribute in { "MatchEnded", "WaitingRoom" } do gui:GetAttributeChangedSignal(attribute):Connect(render) end
	for _, item in { caption, stage } :: { GuiObject } do
		for _, property in { "AbsolutePosition", "AbsoluteSize", "Visible" } do item:GetPropertyChangedSignal(property):Connect(layout) end
	end
	Theme.PresentationChanged.Event:Connect(layout)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if frame.Visible or open then render() end
		end
	end)
	layout()
	render()
end
return Status
