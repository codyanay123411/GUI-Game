--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
-- Retained warfare notice adapter. Context state owns snapshots and target workflows.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local News = require(script.Parent.MatchNews)
local Device = require(script.Parent.DeviceController)
local WarfareController = {}
local started = false
function WarfareController.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local function onNotice(kind: any, payload: any)
		-- "Waiting" is about an attack the match screen is already showing.
		if kind == "Waiting" and Device.New(gui) then return end
		if (kind == "Notice" or kind == "Waiting") and typeof(payload) == "string" then News.Show(payload) end
	end
	for _, name in { "WarfareServerEvent", "TravelServerEvent", "LordsServerEvent", "CouncilServerEvent", "EconomyServerEvent" } do
		MatchIntent.ConnectPush(remotes:WaitForChild(name) :: RemoteEvent, onNotice)
	end
end
return WarfareController
