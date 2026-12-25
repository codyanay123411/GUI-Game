--!strict
-- A match written down instead of filmed: which land changed hands, who served whom, and who set off where. The server
-- packs it (MatchRecorder), screens read it and work out everything in between. Only what everyone could see is in it.
local Recording = {}

export type Stop = { x: number, y: number, seconds: number }
export type Event = { kind: number, at: number, who: number, land: number, to: number, size: number, stops: { Stop }? }
-- Where a ruler or an army is: on a trip since `at`, or standing in a province.
export type Token = { at: number, stops: { Stop }?, land: number, size: number }
export type Film = { events: { Event }, index: number, now: number, owner: { [number]: number }, root: { [number]: number },
	rulers: { [number]: Token }, armies: { [number]: Token }, lands: number }

-- Kinds. The first four stay whatever happens; trips may be dropped from a very long match.
local LAND, REALM, STAND, CAMP, RIDE, MARCH = 1, 2, 3, 4, 5, 6
-- When the winner has been shown and everyone stands in the room, the replay starts.
Recording.WinnerSeconds = 3
Recording.StartSeconds = 8
-- Play again never waits longer than this from the start of the replay.
Recording.LongestWait = 50

local function tenths(seconds: number): number return math.clamp(math.round(seconds * 10), 0, 4294967295) end
function Recording.Land(at: number, land: number, who: number): string return string.pack("<BI4BI2", LAND, tenths(at), land, who) end
function Recording.Realm(at: number, who: number, root: number): string return string.pack("<BI4I2I2", REALM, tenths(at), who, root) end
-- `land` 0 takes them off the map.
function Recording.Stand(at: number, who: number, land: number): string return string.pack("<BI4I2B", STAND, tenths(at), who, land) end
function Recording.Camp(at: number, who: number, land: number, size: number): string return string.pack("<BI4I2BB", CAMP, tenths(at), who, land, size) end
local function pack(stops: { any }): string
	local parts = { string.pack("<B", math.min(255, #stops)) }
	for index = 1, math.min(255, #stops) do
		local stop = stops[index]
		table.insert(parts, string.pack("<i2i2I2", math.round(stop.x), math.round(stop.y), math.min(65535, tenths(stop.seconds))))
	end
	return table.concat(parts)
end
function Recording.Ride(at: number, who: number, stops: { any }): string return string.pack("<BI4I2", RIDE, tenths(at), who) .. pack(stops) end
function Recording.March(at: number, who: number, size: number, stops: { any }): string return string.pack("<BI4I2B", MARCH, tenths(at), who, size) .. pack(stops) end

function Recording.Read(text: string): { Event }
	local events: { Event } = {}
	local from = 1
	while from <= #text do
		local kind, at
		kind, at, from = string.unpack("<BI4", text, from)
		local event: Event = { kind = kind, at = at / 10, who = 0, land = 0, to = 0, size = 0 }
		if kind == LAND then event.land, event.who, from = string.unpack("<BI2", text, from)
		elseif kind == REALM then event.who, event.to, from = string.unpack("<I2I2", text, from)
		elseif kind == STAND then event.who, event.land, from = string.unpack("<I2B", text, from)
		elseif kind == CAMP then event.who, event.land, event.size, from = string.unpack("<I2BB", text, from)
		else
			assert(kind == RIDE or kind == MARCH, "Unknown event")
			event.who, from = string.unpack("<I2", text, from)
			if kind == MARCH then event.size, from = string.unpack("<B", text, from) end
			local count
			count, from = string.unpack("<B", text, from)
			local stops: { Stop } = {}
			for _ = 1, count do
				local x, y, seconds
				x, y, seconds, from = string.unpack("<i2i2I2", text, from)
				table.insert(stops, { x = x, y = y, seconds = seconds / 10 })
			end
			event.stops = stops
		end
		table.insert(events, event)
	end
	return events
end

-- How long a whole match takes to play back.
function Recording.Length(seconds: number): number return if seconds <= 1830 then 30 elseif seconds <= 3630 then 40 else 50 end

function Recording.Film(events: { Event }): Film
	return { events = events, index = 0, now = 0, owner = {}, root = {}, rulers = {}, armies = {}, lands = 0 }
end
local function apply(film: Film, event: Event)
	if event.kind == LAND then film.owner[event.land] = event.who; film.lands += 1
	elseif event.kind == REALM then film.root[event.who] = event.to; film.lands += 1
	else
		local list = if event.kind == STAND or event.kind == RIDE then film.rulers else film.armies
		if event.stops or event.land > 0 then list[event.who] = { at = event.at, stops = event.stops, land = event.land, size = event.size } else (list :: any)[event.who] = nil end
	end
end
-- Moves the film to this moment of the match, forwards or back. `film.lands` changes when the map needs new colors.
function Recording.Seek(film: Film, seconds: number)
	if seconds < film.now then
		film.index = 0; film.lands += 1
		for _, list in { film.owner, film.root, film.rulers, film.armies } :: { any } do table.clear(list) end
	end
	film.now = seconds
	while film.events[film.index + 1] and film.events[film.index + 1].at <= seconds do
		film.index += 1
		apply(film, film.events[film.index])
	end
end
-- Whose color a ruler's land has.
function Recording.Root(film: Film, who: number): number return film.root[who] or who end
-- On a trip: where they are at this moment. Afterwards, where it ended.
function Recording.At(stops: { Stop }, seconds: number): (number, number)
	local last = stops[1]
	for _, stop in stops do
		if seconds < stop.seconds then
			local share = math.clamp((seconds - last.seconds) / math.max(0.01, stop.seconds - last.seconds), 0, 1)
			return last.x + (stop.x - last.x) * share, last.y + (stop.y - last.y) * share
		end
		last = stop
	end
	return last.x, last.y
end

return Recording
