--!strict
-- This server's match settings. MatchSetupService decides who may change them, and when.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config.MatchSettingsConfig)
local Settings = {}
local values = Config.Defaults()
-- The limit last picked. A small map may allow less; back on a larger map it counts again.
local wished: number = values.players
local listeners: { (string) -> () } = {}

function Settings.OnChanged(callback: (string) -> ()) table.insert(listeners, callback) end

function Settings.Get(key: string): any
	return values[key]
end

function Settings.GetAll(): { [string]: any }
	return table.clone(values)
end

local function tell(key: string) for _, listener in listeners do listener(key) end end
-- `here` is how many people a new map must have room for.
function Settings.Set(key: any, value: any, here: number?): boolean
	if Config.Text(key, value, values.map) == nil then return false end
	if key == "map" and Config.MostPlayers(value) < (here or 0) then return false end
	values[key] = value
	if key == "players" then wished = value end
	if key == "map" then
		local limit = Config.FitPlayers(wished, value, here or 0)
		if limit ~= values.players then values.players = limit; tell("players") end
	end
	tell(key)
	return true
end

function Settings.Reset()
	values = Config.Defaults()
	wished = values.players
	for key in values do for _, listener in listeners do listener(key) end end
end

return Settings
