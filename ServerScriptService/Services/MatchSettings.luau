--!strict
-- This server's match settings. MatchSetupService decides who may change them, and when.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config.MatchSettingsConfig)
local Settings = {}
local values = Config.Defaults()
local listeners: { (string) -> () } = {}

function Settings.OnChanged(callback: (string) -> ()) table.insert(listeners, callback) end

function Settings.Get(key: string): any
	return values[key]
end

function Settings.GetAll(): { [string]: any }
	return table.clone(values)
end

function Settings.Set(key: any, value: any): boolean
	if Config.Text(key, value) == nil then return false end
	values[key] = value
	for _, listener in listeners do listener(key) end
	return true
end

function Settings.Reset()
	values = Config.Defaults()
	for key in values do for _, listener in listeners do listener(key) end end
end

return Settings
