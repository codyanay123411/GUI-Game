--!strict
-- What belongs to you and to no land: Find me, Settings and Leave, on top of your title and what the next one needs.
-- It lives in the page "TitlePanel".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Look = require(script.Parent.ScreenLook)
local Map = require(script.Parent.TerritoryMapController)
local Places = require(script.Parent.ScreenPlaces)
local State = require(script.Parent.MapContextState)
local Strategy = require(script.Parent.StrategyPresentationController)
local Page = {}
local started = false
-- A second press this soon after the first means yes.
local SURE = 4

function Page.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: any
	local panel = gui:WaitForChild("TitlePanel") :: any
	local content = panel:WaitForChild("Content") :: ScrollingFrame
	local row = Instance.new("Frame")
	row.Name = "YourButtons"; row.BackgroundTransparency = 1; row.LayoutOrder = 0; row.ZIndex = 21
	-- They keep working after the match, when the rest of the page stops.
	row:SetAttribute("AlwaysWorks", true)
	row.Parent = content
	local sure, token = false, 0
	local buttons: { any } = {}
	local render: () -> ()
	local function add(name: string, press: () -> ())
		local button, set = Look.Act(row, name, press, true)
		button.ZIndex = 21
		for _, item in button:GetDescendants() do if item:IsA("GuiObject") then item.ZIndex = 22 end end
		buttons[name] = { button = button, set = set }
	end
	add("FindMe", function() Strategy.OpenSystem("Map"); Map.FindMe() end)
	add("Settings", function() Device.Open() end)
	add("Result", function() Strategy.OpenSystem("Map"); gui.VictoryOverlay.Visible = true end)
	-- Leaving takes two presses, because it gives up your place.
	add("Leave", function()
		if sure then MatchIntent.Send(ReplicatedStorage.Remotes.VictoryClientEvent, "Leave"); return end
		sure = true; token += 1
		local mine = token
		render()
		task.delay(SURE, function() if mine == token then sure = false; render() end end)
	end)
	render = function()
		local mine: any = nil
		for _, ruler in State.hierarchy.rulers or {} do if tonumber(ruler.userId) == player.UserId then mine = ruler end end
		panel.Header.Text = if mine then RankRules.FullName(mine) else "You"
		local ended = gui:GetAttribute("MatchEnded") == true
		buttons.FindMe.set({ icon = "Find", text = "Find me", off = mine == nil })
		buttons.Settings.set({ icon = "Settings", text = "Settings" })
		buttons.Result.set({ icon = "Crown", text = "Result" })
		buttons.Leave.set({ icon = "Leave", text = if sure then "Leave?" else "Leave", danger = sure })
		buttons.Result.button.Visible = ended
		local shown = if ended then { "FindMe", "Settings", "Result", "Leave" } else { "FindMe", "Settings", "Leave" }
		local tall = Places.For(gui).Crest.Height
		row.Size = UDim2.new(1, 0, 0, tall)
		for index, name in shown do
			buttons[name].button.Position = UDim2.new((index - 1) / #shown, if index == 1 then 0 else 3, 0, 0)
			buttons[name].button.Size = UDim2.new(1 / #shown, if index == 1 then -3 else -6, 1, 0)
		end
	end
	State.Changed.Event:Connect(function(system) if system == "hierarchy" or system == "match" then render() end end)
	gui:GetAttributeChangedSignal("MatchEnded"):Connect(render)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
	Theme.PresentationChanged.Event:Connect(render)
	Device.Changed.Event:Connect(render)
	render()
end

return Page
