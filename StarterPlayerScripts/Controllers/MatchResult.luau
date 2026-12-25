--!strict
-- What this screen knows once a match is over: who won, the recording, everyone's numbers and the votes for another match.
-- The server decides all of it. The room (ResultRoom) and Look closer (ReplayPage) only show it.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Recording = require(ReplicatedStorage.Shared.Util.MatchRecording)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Result = {}

export type Row = { who: number, userId: number, place: number?, title: string, note: string, noteName: string?, noteAt: number?,
	land: number, troops: number, defeated: number, raised: number, lost: number }
export type Moment = { at: number, text: string, rank: number }
export type Header = { seconds: number, startsAt: number, people: { { name: string, color: number } }, rows: { Row }, moments: { Moment },
	parts: number, winner: number, winnerName: string, controlled: number, total: number, required: number }

Result.Changed = Instance.new("BindableEvent")
Result.Ended = false
Result.Header = nil :: Header?
-- Nil until the last piece has arrived.
Result.Events = nil :: { Recording.Event }?
Result.Me = nil :: number?

local player = Players.LocalPlayer
local intent: RemoteEvent
local state: any, votes: any = nil, nil
local parts: { [number]: string } = {}
local asked = false
local started = false

local function changed() Result.Changed:Fire() end
local function clear()
	state = nil; votes = nil; asked = false
	Result.Ended = false; Result.Header = nil; Result.Events = nil; Result.Me = nil
	table.clear(parts)
end
local function join()
	local header = Result.Header
	if not header or Result.Events then return end
	local all = {}
	for index = 1, header.parts do
		if not parts[index] then return end
		all[index] = parts[index]
	end
	Result.Events = Recording.Read(table.concat(all))
end

function Result.Clock(seconds: number): string
	local whole = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end
function Result.Heading(): string
	if not state or not Result.Ended then return "" end
	if state.winnerUserId == player.UserId then return "Victory" end
	for _, ruler in state.members or {} do if ruler.userId == player.UserId then return "Realm Victory" end end
	return "Defeat"
end
function Result.About(short: boolean?): string
	if not state or not Result.Ended then return "" end
	local held = string.format("%s of %d", RulerWeight.Text(state.controlled), state.total)
	return state.realmName .. " · " .. held .. (if short then "" else " provinces")
end
-- What a line of the ranking says under the name.
function Result.Note(row: Row): string
	local words = row.title
	if row.note == "winner" then words ..= " · Winner" elseif row.note == "serves" and row.noteName then words ..= " · serves " .. row.noteName
	elseif row.note == "left" and row.noteAt then return words .. " · left at " .. Result.Clock(row.noteAt) end
	if row.noteAt and row.note ~= "left" then words ..= " · joined at " .. Result.Clock(row.noteAt) end
	return words
end

-- The button's words, and whether it can still be pressed.
function Result.Again(short: boolean?): (string, boolean)
	if not votes then return "Play again", false end
	local count = if short then string.format("%d/%d", votes.votes, votes.required) else string.format("· %d of %d", votes.votes, votes.required)
	if votes.pending then return "One moment…", false end
	return (if votes.voted then "Voted " else "Play again ") .. count, not votes.voted and not asked and Result.Ended
end
-- Why a vote that is already enough still waits.
function Result.Waits(): string?
	if not votes then return nil end
	if votes.failure then return votes.failure end
	if votes.votes >= votes.required and typeof(votes.opensAt) == "number" and workspace:GetServerTimeNow() < votes.opensAt then return "Again after the replay" end
	return nil
end
function Result.PressAgain()
	local _, active = Result.Again()
	if not active then return end
	asked = true
	MatchIntent.Send(intent, "PlayAgain")
	-- An answer that got lost must not leave the button dead.
	task.delay(5, function() if asked then asked = false; MatchIntent.Send(intent, "Ready"); changed() end end)
	changed()
end
function Result.Leave() MatchIntent.Send(intent, "Leave") end

function Result.Start()
	if started then return end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	intent = remotes:WaitForChild("VictoryClientEvent") :: RemoteEvent
	MatchIntent.OnChanged(function() clear(); changed() end)
	MatchIntent.ConnectPush(remotes:WaitForChild("VictoryServerEvent") :: RemoteEvent, function(kind, payload)
		if kind == "RecordingPart" then
			if typeof(payload) ~= "table" or typeof(payload.data) ~= "buffer" or Result.Events then return end
			parts[payload.index] = buffer.tostring(payload.data)
			join()
			if Result.Events then changed() end
			return
		end
		if kind ~= "State" and kind ~= "ReplayStatus" and kind ~= "Recording" then return end
		local ok, data = pcall(function() return HttpService:JSONDecode(payload) end)
		if not ok or typeof(data) ~= "table" then return end
		if kind == "ReplayStatus" then
			votes = data; asked = false
		elseif kind == "Recording" then
			Result.Header = data
			for index, person in data.rows do if person.userId == player.UserId then Result.Me = data.rows[index].who end end
			join()
		else
			state = data
			Result.Ended = data.ended == true
		end
		changed()
	end)
end

return Result
