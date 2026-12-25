--!strict
-- What the host can choose before a match. The server accepts only the choices listed here.
-- A new map appears by itself once MapCatalog lists it.
local MapCatalog = require(script.Parent.MapCatalog)
local AIRulerConfig = require(script.Parent.AIRulerConfig)
local Config = {}

export type Choice = { value: any, text: string }
export type Row = { key: string, name: string, choices: { Choice }, default: any }

local maps: { Choice } = {}
for _, map in MapCatalog.List() do table.insert(maps, { value = map.mapId, text = map.displayName:split(" · ")[1] }) end

Config.Rows = {
	{ key = "map", name = "Map", choices = maps, default = MapCatalog.GetDefault().mapId },
	-- Seconds. Zero has no limit.
	{ key = "length", name = "Length", default = 1800, choices = {
		{ value = 1800, text = "30 minutes" }, { value = 3600, text = "1 hour" }, { value = 0, text = "No limit" },
	} },
	{ key = "aiRulers", name = "AI rulers", default = AIRulerConfig.Count, choices = {
		{ value = 0, text = "None" }, { value = 3, text = "3" }, { value = 6, text = "6" },
	} },
	-- What each map really offers comes from Config.Choices.
	{ key = "players", name = "Player limit", default = 12, choices = {
		{ value = 4, text = "4" }, { value = 8, text = "8" }, { value = 12, text = "12" }, { value = 16, text = "16" },
	} },
	{ key = "join", name = "Who can join", default = "anyone", choices = {
		{ value = "anyone", text = "Anyone" }, { value = "friends", text = "Friends" }, { value = "invite", text = "Invite only" },
	} },
	{ key = "late", name = "Join after the start", default = true, choices = {
		{ value = true, text = "Yes" }, { value = false, text = "No" },
	} },
} :: { Row }

-- In a match with a limit, winning takes less land late on.
-- `after` is the part of the match played, `share` the part of the map then needed.
Config.Ending = {
	{ after = 20 / 30, share = 0.625 },
	{ after = 22 / 30, share = 0.5 },
	{ after = 24 / 30, share = 0.4 },
	{ after = 26 / 30, share = 0.3 },
	{ after = 28 / 30, share = 0.25 },
}

function Config.Find(key: any): Row?
	for _, row in Config.Rows do if row.key == key then return row end end
	return nil
end

-- One player for every two provinces, and never more than 16 for now.
local MOST_PLAYERS, PROVINCES_EACH = 16, 2
function Config.MostPlayers(mapId: any): number
	local map = MapCatalog.Get(mapId) or MapCatalog.GetDefault()
	return math.clamp(#map.territories // PROVINCES_EACH, 1, MOST_PLAYERS)
end

-- What can be picked on this map: only the player limits it has room for, its own highest one included.
function Config.Choices(key: any, mapId: any): { Choice }
	local row = Config.Find(key)
	if not row then return {} end
	if key ~= "players" then return row.choices end
	local most, choices = Config.MostPlayers(mapId), {}
	for _, choice in row.choices do if choice.value < most then table.insert(choices, choice) end end
	table.insert(choices, { value = most, text = tostring(most) })
	return choices
end

-- The highest player limit on this map that isn't above `wished` and still holds everyone already here.
function Config.FitPlayers(wished: number, mapId: any, here: number): number
	local choices = Config.Choices("players", mapId)
	local best = choices[1].value
	for _, choice in choices do if choice.value <= wished or best < here then best = choice.value end end
	return best
end

-- What this value is called, or nil when it isn't one of the choices on this map.
function Config.Text(key: any, value: any, mapId: any): string?
	for _, choice in Config.Choices(key, mapId) do if choice.value == value then return choice.text end end
	return nil
end

function Config.Defaults(): { [string]: any }
	local values = {}
	for _, row in Config.Rows do values[row.key] = row.default end
	values.players = Config.FitPlayers(values.players, values.map, 0)
	return values
end

return Config
