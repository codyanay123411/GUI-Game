--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
-- Receives server-filtered council membership. The Realm panel displays it; no strength calculation here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Controller = { Councils = {} :: { any }, SeatLimit = 0, Changed = Instance.new("BindableEvent") }
local started = false
function Controller.Start()
	if started then return end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local push = remotes:WaitForChild("CouncilServerEvent") :: RemoteEvent
	MatchIntent.ConnectPush(push, function(kind: any, payload: any)
		if kind ~= "State" or typeof(payload) ~= "string" then return end
		local ok, state = pcall(function() return HttpService:JSONDecode(payload) end)
		if not ok or typeof(state) ~= "table" or typeof(state.councils) ~= "table" then return end
		Controller.Councils = state.councils
		Controller.SeatLimit = tonumber(state.seatLimit) or 0
		Controller.Changed:Fire()
	end)
	local intent = remotes:WaitForChild("CouncilClientEvent") :: RemoteEvent
	MatchIntent.Send(intent, "Ready")
end
return Controller
