--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
-- Retained warfare notice adapter. Context state owns snapshots and target workflows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local News = require(script.Parent.MatchNews)
local WarfareController = {}
local started = false
function WarfareController.Start()
	if started then return end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local function onNotice(kind: any, payload: any)
		-- "Waiting" is about an attack the match screen is already showing.
		if kind == "Notice" and typeof(payload) == "string" then News.Show(payload) end
	end
	for _, name in { "WarfareServerEvent", "TravelServerEvent", "LordsServerEvent", "CouncilServerEvent", "EconomyServerEvent" } do
		MatchIntent.ConnectPush(remotes:WaitForChild(name) :: RemoteEvent, onNotice)
	end
end
return WarfareController
