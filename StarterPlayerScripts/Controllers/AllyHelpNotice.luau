--!strict
-- "Your ally is under attack", or attacking, with a button to ride there. The server decides who hears it and who may help.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Sounds = require(ReplicatedStorage.Shared.Util.GameSounds)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Map = require(script.Parent.TerritoryMapController)
local State = require(script.Parent.MapContextState)
local Strategy = require(script.Parent.StrategyPresentationController)
local Device = require(script.Parent.DeviceController)
local Notice = {}
local started = false

function Notice.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local toast = gui:WaitForChild("ResultToast") :: Frame
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local frame = Instance.new("Frame")
	frame.Name = "AllyHelpNotice"; frame.Visible = false; frame.Active = true; frame.ZIndex = 138
	frame.AnchorPoint = Vector2.new(0.5, 0); frame.AutomaticSize = Enum.AutomaticSize.Y
	Theme.applyPanel(frame, true)
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do (pad :: any)[side] = UDim.new(0, 10) end
	pad.Parent = frame
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder; list.Padding = UDim.new(0, 8); list.Parent = frame
	local label = Instance.new("TextLabel")
	label.Name = "Message"; label.ZIndex = 139; label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0); label.AutomaticSize = Enum.AutomaticSize.Y
	Theme.applyText(label, "Heading")
	label.TextWrapped = true; label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame
	local row = Instance.new("Frame")
	row.Name = "Buttons"; row.ZIndex = 139; row.LayoutOrder = 2; row.BackgroundTransparency = 1; row.Parent = frame
	local function button(name: string, text: string, x: number, width: number): TextButton
		local item = Instance.new("TextButton")
		item.Name = name; item.Text = text; item.ZIndex = 139
		item.Position = UDim2.new(x, if x > 0 then 4 else 0, 0, 0); item.Size = UDim2.new(width, -4, 1, 0)
		item.Parent = row
		return item
	end
	local help = button("Help", "Ride to help", 0, 0.65)
	Theme.applyPrimaryButton(help, true)
	local dismiss = button("Dismiss", "Not now", 0.65, 0.35)
	Theme.applySecondaryButton(dismiss, true)
	frame.Parent = gui
	local current: any = nil
	-- The match screen has its own card for this; only the sound comes from here then.
	local function show() frame.Visible = current ~= nil and not Device.New(gui) end
	gui:GetAttributeChangedSignal("NewPlaces"):Connect(show)

	-- Sits where notices do, and drops below one that is showing.
	local function layout()
		frame.Position = UDim2.new(0, toast.Position.X.Offset, 0, toast.Position.Y.Offset + (if toast.Visible then toast.Size.Y.Offset + 8 else 0))
		frame.Size = UDim2.fromOffset(toast.Size.X.Offset, 0)
		row.Size = UDim2.new(1, 0, 0, 36 * Theme.Presentation.UIScale)
	end
	for _, property in { "Position", "Size", "Visible" } do toast:GetPropertyChangedSignal(property):Connect(layout) end
	Theme.PresentationChanged.Event:Connect(layout)
	layout()
	local function hide()
		current = nil
		show()
	end
	dismiss.Activated:Connect(hide)
	help.Activated:Connect(function()
		local asked = current
		if not asked then return end
		hide()
		if not asked.here then MatchIntent.Send(remotes:WaitForChild("TravelClientEvent") :: RemoteEvent, "Go", asked.territoryId) end
		Map.Focus(asked.territoryId)
		Map.Select(asked.territoryId, "silent")
		gui:SetAttribute("MilitaryContextMode", "Battle")
		Strategy.OpenSystem("Military")
	end)
	MatchIntent.ConnectPush(remotes:WaitForChild("WarfareServerEvent") :: RemoteEvent, function(kind, payload)
		if kind ~= "Help" then return end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
		if not ok or typeof(data) ~= "table" or typeof(data.message) ~= "string" then return end
		current = data
		label.Text = data.message
		help.Text = if data.here then "Choose your troops" else "Ride to help"
		show()
		Sounds.Play("Offer")
		task.delay(math.max(0, data.endsAt - workspace:GetServerTimeNow()), function() if current == data then hide() end end)
	end)
	-- The battle ended, someone else is helping, or the alliance is over.
	State.Changed.Event:Connect(function(system, kind)
		if system ~= "military" or kind ~= "State" or not current then return end
		for _, war in State.military.wars or {} do if war.warId == current.warId then return end end
		hide()
	end)
	gui:GetAttributeChangedSignal("MatchEnded"):Connect(hide)
	MatchIntent.OnChanged(hide)
end

return Notice
