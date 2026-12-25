--!strict
-- The card of the army you sent: how many, where to, how long, and Call back. It opens when you press the army.
-- The server owns the army and decides whether it may turn around.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Catalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local Card = require(script.Parent.ScreenCard)
local Map = require(script.Parent.TerritoryMapController)
local State = require(script.Parent.MapContextState)
local Strategy = require(script.Parent.StrategyPresentationController)
local Status = {}
function Status.Show() end
function Status.Hide() end
function Status.Recall() end
function Status.IsOpen(): boolean return false end
local started = false

function Status.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local intent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TravelClientEvent") :: RemoteEvent
	local names = Catalog.Names

	local card = Card.New(gui, "ArmyCard")
	local open = false
	local asked = false
	local function render()
		local army = State.military.army
		local out = army ~= nil and gui:GetAttribute("MatchEnded") ~= true and gui:GetAttribute("WaitingRoom") ~= true
		if not out or not army then asked = false; open = false; card.Hide(); return end
		local left = if army.arrivesAt then string.format(" · %ds", math.max(0, math.ceil(army.arrivesAt - workspace:GetServerTimeNow()))) else ""
		local placeId, doing = army.provinceId, "marching to %s"
		if army.phase == "Sea" then placeId, doing = army.targetId, "sailing to %s"
		elseif army.phase == "Battle" then doing = "fighting at %s"
		elseif army.phase == "Home" then
			placeId = army.homeId or army.provinceId
			doing = if army.homeId then "coming back to %s" else "waiting for you in %s"
		end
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
	end
	function Status.Show() Strategy.OpenSystem("Map"); open = true; render() end
	function Status.Hide() open = false; card.Hide() end
	function Status.IsOpen(): boolean return open end
	Map.SelectionChanged.Event:Connect(function(id) if id then Status.Hide() end end)
	gui:GetAttributeChangedSignal("SelectedSystem"):Connect(function() if gui:GetAttribute("SelectedSystem") ~= "Map" then Status.Hide() end end)
	function Status.Recall()
		if asked then return end
		asked = true
		MatchIntent.Send(intent, "Recall")
		render()
		task.delay(2, function() asked = false; render() end)
	end
	State.Changed.Event:Connect(function(system, kind)
		if system == "match" or (system == "military" and kind == "State") then render() end
	end)
	for _, attribute in { "MatchEnded", "WaitingRoom" } do gui:GetAttributeChangedSignal(attribute):Connect(render) end
	task.spawn(function()
		while true do
			task.wait(0.5)
			if open then render() end
		end
	end)
	render()
end
return Status
