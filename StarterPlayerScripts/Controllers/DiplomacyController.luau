--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)

--[[
	Diplomacy notices. Offers are answered on the match screen; what you can offer is on the person's card.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local News = require(script.Parent.MatchNews)

local DiplomacyController = {}

local started = false

function DiplomacyController.Start()
	if started or _G.__DiplomacyV01Started == true then
		return
	end
	started = true
	_G.__DiplomacyV01Started = true

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local intent = remotes:WaitForChild("DiplomacyClientEvent") :: RemoteEvent
	local push = remotes:WaitForChild("DiplomacyServerEvent") :: RemoteEvent
	MatchIntent.ConnectPush(push, function(kind: any, payload: any)
		if kind == "Notice" and typeof(payload) == "string" then News.Show(payload) end
	end)
	MatchIntent.Send(intent, "Ready")
	print("[Diplomacy] controller started; Ready sent")
end

return DiplomacyController
