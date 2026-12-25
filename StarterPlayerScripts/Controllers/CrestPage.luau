--!strict
-- What belongs to you and to no land: Find me, Settings and Leave, on top of your title and what the next one needs.
-- Before a match it holds the match settings, Invite and the way back to the lobby.
-- After a match: the final map, the result, and the way back to the lobby.
-- It lives in the page "TitlePanel".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Device = require(script.Parent.DeviceController)
local Look = require(script.Parent.ScreenLook)
local Map = require(script.Parent.TerritoryMapController)
local Places = require(script.Parent.ScreenPlaces)
local ReplayPage = require(script.Parent.ReplayPage)
local ResultRoom = require(script.Parent.ResultRoom)
local State = require(script.Parent.MapContextState)
local Strategy = require(script.Parent.StrategyPresentationController)
local Waiting = require(script.Parent.WaitingRoomController)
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
	local buttons: { [string]: any } = {}
	local render: () -> ()
	local function add(name: string, press: () -> ())
		local button, set = Look.Act(row, name, press, true)
		button.ZIndex = 21
		for _, item in button:GetDescendants() do if item:IsA("GuiObject") then item.ZIndex = 22 end end
		buttons[name] = { button = button, set = set }
	end
	add("FindMe", function() Strategy.OpenSystem("Map"); Map.FindMe() end)
	add("Settings", function() Device.Open() end)
	-- Before a match.
	add("Match", function() Strategy.OpenSystem("Map"); gui:SetAttribute("RoomPanel", "Settings") end)
	add("Invite", function() Waiting.Invite() end)
	add("Result", function() 
		Strategy.OpenSystem("Map")
		if ResultRoom.Has() then ReplayPage.Open() else gui.VictoryOverlay.Visible = true end
	end)
	add("FinalMap", function() ResultRoom.FinalMap() end)
	-- Leaving takes two presses, because it gives up your place.
	add("Leave", function()
		if sure or gui:GetAttribute("WaitingRoom") or gui:GetAttribute("MatchEnded") then Waiting.Leave(); return end
		sure = true; token += 1
		local mine = token
		render()
		task.delay(SURE, function() if mine == token then sure = false; render() end end)
	end)
	render = function()
		local mine: any = nil
		for _, ruler in State.hierarchy.rulers or {} do if tonumber(ruler.userId) == player.UserId then mine = ruler end end
		local before = gui:GetAttribute("WaitingRoom") == true
		panel.Header.Text = if mine and not before then RankRules.FullName(mine) else player.DisplayName
		-- Titles start with the match.
		row.Parent = if before then panel else content
		content.Visible = not before
		row.Position = UDim2.fromOffset(0, math.max(40, 36 * Theme.Presentation.UIScale) - 2)
		local ended = gui:GetAttribute("MatchEnded") == true
		buttons.FindMe.set({ icon = "Find", text = "Find me", off = mine == nil, key = if Device.IsPhone() or Device.UsesTouch() then nil else "V" })
		buttons.Settings.set({ icon = "Settings", text = "Settings" })
		buttons.FinalMap.set({ icon = "Map", text = "Final map" })
		buttons.Result.set({ icon = "Crown", text = "Result" })
		buttons.Leave.set({ icon = "Leave", text = if before or ended then "Lobby" elseif sure then "Leave?" else "Leave", danger = sure })
		local inviteWords, canInvite = "Invite", false
		if before then inviteWords, canInvite = Waiting.InviteButton() end
		buttons.Invite.set({ icon = "Recruit", text = inviteWords })
		buttons.Match.set({ icon = "Scroll", text = "Match" })
		local shown = if before then (if canInvite then { "Match", "Settings", "Invite", "Leave" } else { "Match", "Settings", "Leave" })
			elseif ended then { if gui:GetAttribute("InRoom") then "FinalMap" else "FindMe", "Settings", "Result", "Leave" } else { "FindMe", "Settings", "Leave" }
		for name, item in buttons do item.button.Visible = table.find(shown, name) ~= nil end
		local tall = Places.For(gui).Crest.Height
		row.Size = UDim2.new(1, 0, 0, tall)
		for index, name in shown do
			buttons[name].button.Position = UDim2.new((index - 1) / #shown, if index == 1 then 0 else 3, 0, 0)
			buttons[name].button.Size = UDim2.new(1 / #shown, if index == 1 then -3 else -6, 1, 0)
		end
	end
	State.Changed.Event:Connect(function(system) if system == "hierarchy" or system == "match" then render() end end)
	for _, attribute in { "MatchEnded", "WaitingRoom", "InRoom" } do gui:GetAttributeChangedSignal(attribute):Connect(render) end
	Waiting.Changed.Event:Connect(render)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(render)
	Theme.PresentationChanged.Event:Connect(render)
	Device.Changed.Event:Connect(render)
	render()
end

return Page
