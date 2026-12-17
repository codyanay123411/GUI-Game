--!strict
-- Recruiting, building and appointing need you in the province. This words where you are and offers the ride.
-- The server decides; nothing here is trusted.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local State = require(script.Parent.MapContextState)
local Ride = {}
-- `note` says why you can't act yet; `label` is the button that takes you there.
export type Status = { here: boolean, note: string?, label: string? }
Ride.Changed = Instance.new("BindableEvent")
local ASK_SECONDS = 1
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local intent = remotes:WaitForChild("TravelClientEvent") :: RemoteEvent
local plan: any = nil
local askedId: string? = nil
local askedAt = 0

local function mine(): any?
	for _, ruler in State.hierarchy.rulers or {} do
		if tonumber(ruler.userId) ~= Players.LocalPlayer.UserId then continue end
		for _, row in State.travel.rulers or {} do if row.rulerId == ruler.rulerId then return row end end
	end
	return nil
end

-- Call this while a screen shows the province: it also keeps the ride time fresh.
function Ride.Status(territoryId: string): Status
	local me = mine()
	if not me then return { here = false, note = "Loading…" } end
	local trip = me.trip
	if trip and trip.destinationId == territoryId then
		return { here = false, note = string.format("Arriving in %ds", math.max(0, math.ceil(trip.arrivesAt - workspace:GetServerTimeNow()))) }
	end
	if not trip and me.provinceId == territoryId then return { here = true } end
	if askedId ~= territoryId or os.clock() - askedAt >= ASK_SECONDS then
		askedId, askedAt = territoryId, os.clock()
		MatchIntent.Send(intent, "Plan", territoryId)
	end
	local current = if plan and plan.targetId == territoryId then plan else nil
	if current and current.blocked then return { here = false, note = current.blocked } end
	return { here = false, label = if current and current.seconds then string.format("Go here (%ds)", math.ceil(current.seconds)) else "Go here" }
end

function Ride.Go(territoryId: string)
	MatchIntent.Send(intent, "Go", territoryId)
end

MatchIntent.ConnectPush(remotes:WaitForChild("TravelServerEvent") :: RemoteEvent, function(kind, payload)
	if kind ~= "Plan" then return end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
	if not ok or typeof(data) ~= "table" or data.targetId ~= askedId then return end
	plan = data
	Ride.Changed:Fire()
end)
MatchIntent.OnChanged(function() plan, askedId, askedAt = nil, nil, 0 end)
return Ride
