--!strict
-- The sound for "your ally is under attack", or attacking. The match screen shows it, with the button to ride there.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Sounds = require(ReplicatedStorage.Shared.Util.GameSounds)
local Notice = {}
local started = false

function Notice.Start()
	if started then return end
	started = true
	MatchIntent.ConnectPush(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("WarfareServerEvent") :: RemoteEvent, function(kind, payload)
		if kind ~= "Help" then return end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
		if ok and typeof(data) == "table" and typeof(data.message) == "string" then Sounds.Play("Offer") end
	end)
end

return Notice
