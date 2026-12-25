--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
-- Read-only presentation mirrors. Services remain the owners of every rule/state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local State = { votes = { votes = {} }, purchases = {}, travel = { rulers = {} }, figures = {}, lords = { lords = {} }, grants = { requests = {} }, buildings = { provinces = {} }, economy = {}, hierarchy = { rulers = {}, requests = {} }, territory = { territories = {} },
	diplomacy = { agreements = {}, requests = {} }, warfare = { wars = {}, cooldowns = {} },
	permissions = { self = {}, subjects = {} }, military = { wars = {} }, communications = { contexts = {}, contacts = {} } } :: any
State.Changed = Instance.new("BindableEvent")
local started = false
-- Everything that moves on the map: rulers, and the armies they sent. `id` tells the two apart; `rulerId` is whose it is.
local function figuresOf(travel: any): { any }
	local list = {}
	for _, row in travel.rulers or {} do
		row.id = row.rulerId
		table.insert(list, row)
	end
	for _, row in travel.armies or {} do
		row.id = "army:" .. row.rulerId
		row.army = true
		table.insert(list, row)
	end
	return list
end
function State.Start()
	if started then return end
	started = true
	MatchIntent.OnChanged(function()
		State.buildings = { provinces = {} };State.economy = {}
		State.hierarchy = { rulers = {}, requests = {} };State.territory = { territories = {} }
		State.diplomacy = { agreements = {}, requests = {} };State.warfare = { wars = {}, cooldowns = {} }
		State.military = { wars = {} };State.permissions = { self = {}, subjects = {} }
		State.communications = { contexts = {}, contacts = {} };State.lords = { lords = {} };State.grants = { requests = {} }
		State.travel = { rulers = {} };State.figures = {};State.votes = { votes = {} };State.purchases = {}
		-- What the server last said about attacking the land that is picked.
		State.probe = nil
		State.Changed:Fire("match", "Reset")
	end)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	for key, prefix in { buildings = "Buildings", economy = "Economy", hierarchy = "Hierarchy", territory = "Territory", diplomacy = "Diplomacy",
		warfare = "Warfare", military = "Military", communications = "Communications", permissions = "Permissions", lords = "Lords", grants = "Grants", travel = "Travel",
		votes = "Votes", purchases = "Purchases" } do
		local push = remotes:WaitForChild(prefix .. "ServerEvent") :: RemoteEvent
		MatchIntent.ConnectPush(push, function(kind, payload)
			local data = payload
			if typeof(payload) == "string" and (kind == "State" or kind == "BattleResult") then
				local ok, decoded = pcall(HttpService.JSONDecode, HttpService, payload)
				data = if ok then decoded else nil
			end
			if kind == "State" and typeof(data) == "table" then
				State[key] = data
				if key == "travel" then State.figures = figuresOf(data) end
			end
			State.Changed:Fire(key, kind, data)
		end)
		local intent = remotes:WaitForChild(prefix .. "ClientEvent") :: RemoteEvent
		MatchIntent.Send(intent, "Ready")
	end
end
return State
