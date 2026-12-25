--!strict
-- What your liege lets you do, on your crest's page. What you let a vassal do is on that vassal's card.
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Widgets = require(script.Parent.PanelWidgets)
local Controller = {}
local started = false
function Controller.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui")
	local content = gui:WaitForChild("TitlePanel"):WaitForChild("Content")
	local ownTitle = Widgets.Section(content, "OwnTitle", 20)
	ownTitle.Text = "Under your liege"
	local own = Widgets.Stack(content, "OwnPermissions", 21, 6)
	local warLine = Widgets.Line(own, "War", 1)
	local treatyLine = Widgets.Line(own, "Treaties", 2)
	local freeLine = Widgets.Line(own, "BreakFree", 3)
	local ownNote = Widgets.Note(own, "Note", 4)
	local state: any = { self = {}, subjects = {} }
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	-- "4:12" until a beaten ruler may break free, or nil once they may.
	local function waitLeft(boundUntil: any): string?
		local left = math.ceil((tonumber(boundUntil) or 0) - workspace:GetServerTimeNow())
		return if left > 0 then string.format("%d:%02d", left // 60, left % 60) else nil
	end
	local function countdown()
		local effective = state.self
		local left = waitLeft(effective.boundUntil)
		freeLine.Set("Break free", if left then "In " .. left elseif effective.betrayal then "Ready" else "Not yet")
		ownNote.Text = if effective.betrayal then "You're stronger than your liege. Attack their land to break free."
			elseif effective.autonomy then "You're stronger than your liege, so you decide."
			elseif effective.shared then "Your liege's council has a say, so you decide."
			elseif left then "You can always attack outside the realm. Your liege decides on treaties."
			elseif effective.conquered then "You can always attack outside the realm. Get stronger than your liege to break free."
			else "Your liege decides this. Get stronger than them to break free."
	end
	local function render()
		local effective = state.self
		-- An independent ruler decides everything, so there is nothing to explain.
		local limited = effective.warReason ~= nil and not state.frozen and not effective.independent
		ownTitle.Visible = limited
		own.Visible = limited
		warLine.Set("Start wars", if effective.war then "Allowed" else "Not allowed")
		treatyLine.Set("Make treaties", if effective.diplomacy then "Allowed" else "Not allowed")
		countdown()
	end
	(remotes:WaitForChild("PermissionsServerEvent") :: RemoteEvent).OnClientEvent:Connect(function(kind, payload)
		if kind ~= "State" then return end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
		if ok and typeof(data) == "table" then state = data; render() end
	end)
	Theme.PresentationChanged.Event:Connect(render)
	MatchIntent.OnChanged(function() state = { self = {}, subjects = {} }; render() end)
	MatchIntent.Send(remotes:WaitForChild("PermissionsClientEvent") :: RemoteEvent, "Ready")
	render()
	task.spawn(function()
		while true do
			task.wait(1)
			if own.Visible then countdown() end
		end
	end)
end
return Controller
