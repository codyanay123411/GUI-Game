--!strict
-- Writes a match down for the win screen: the replay, everyone's numbers and the moments that mattered.
-- It only listens. It changes nothing, saves nothing, and sends nothing until the match is over.
-- A mistake in here must never reach the game: battles, travel and the win call it, so everything they call goes through `safely`.
-- Gold, chats, votes, offers and deals never get in here.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Match = require(script.Parent.MatchState)
local Territory = require(script.Parent.TerritoryMapService)
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local Recording = require(ReplicatedStorage.Shared.Util.MatchRecording)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Recorder = {}

-- One for each person, also when they leave and come back.
type Person = { index: number, rulerId: string, userId: number, name: string, title: string, color: number, ai: boolean, lord: boolean,
	liegeId: string, rank: number, land: number, troops: number, joined: number, left: number?, raised: number, defeated: number, lost: number }
type Entry = { at: number, order: number, data: string }
type Moment = { at: number, text: string, order: number, weight: number }
type Match = { startedAt: number, people: { Person }, byKey: { [string]: Person }, byRuler: { [string]: Person }, lands: { [string]: number },
	owner: { [string]: string }, root: { [string]: string }, seen: { [string]: string }, kept: { Entry }, trips: { Entry }, bytes: number, count: number,
	moments: { Moment }, battle: Moment?, leader: string?, firsts: { [number]: boolean }, take: { at: number, rulerId: string, text: string }?,
	changedAt: number, header: any?, parts: { string }? }

-- A recording this big stops growing: the oldest trips go, every capture stays.
local MOST_BYTES = 600 * 1024
local PART_BYTES, PART_SECONDS = 16 * 1024, 0.08
local MOST_MOMENTS = 12
-- Which moments are kept when there are too many. A lower number matters more.
local WIN, TAKEN, BETRAYED, SWORE, LEAD, BATTLE, TITLE, LEFT = 1, 2, 3, 4, 5, 6, 7, 8
local match: Match? = nil
local push: RemoteEvent
local started = false

-- If anything goes wrong this match has no replay, the server log says why, and the match plays on. The next match records again.
local function safely<A...>(name: string, run: (A...) -> ()): (A...) -> ()
	return function(...: A...)
		local ok, why = xpcall(run, debug.traceback, ...)
		if ok then return end
		match = nil
		warn("[Recorder] stopped for this match, in " .. name .. ": " .. tostring(why))
	end
end
local function live(): Match?
	return if match and not match.header then match else nil
end
local function clock(now: Match): number return workspace:GetServerTimeNow() - now.startedAt end
local function military(): any return require(script.Parent.MilitaryService) end
local function placeName(id: string): string
	for _, province in Territory.GetMapDefinition().territories do if province.id == id then return province.displayName end end
	return id
end

local function write(now: Match, at: number, data: string, trip: boolean)
	now.count += 1
	table.insert(if trip then now.trips else now.kept, { at = at, order = now.count, data = data })
	now.bytes += #data
	if now.bytes <= MOST_BYTES then return end
	local gone = math.ceil(#now.trips / 4)
	for index = 1, gone do now.bytes -= #now.trips[index].data end
	now.trips = table.move(now.trips, gone + 1, #now.trips, 1, {})
end
local function moment(now: Match, order: number, weight: number, text: string)
	table.insert(now.moments, { at = clock(now), text = text, order = order, weight = weight })
end

local function heldBy(now: Match, rulerId: string): number
	local count = 0
	for _, owner in now.owner do if owner == rulerId then count += 1 end end
	return count
end

local function person(now: Match, ruler: any): Person
	local found = now.byRuler[ruler.rulerId]
	if found then return found end
	local key = if ruler.hasUser then "User" .. ruler.userId else ruler.rulerId
	local back = now.byKey[key]
	if not back then
		back = { index = #now.people + 1, rulerId = ruler.rulerId, userId = ruler.userId, name = ruler.displayName, title = ruler.titleName, color = 0,
			ai = ruler.isAI, lord = ruler.isLord, liegeId = "", rank = 0, land = 0, troops = 0, joined = clock(now), left = nil, raised = 0, defeated = 0, lost = 0 }
		table.insert(now.people, back :: Person)
		now.byKey[key] = back :: Person
	end
	local who = back :: Person
	who.rulerId = ruler.rulerId; who.left = nil; who.liegeId = ""
	now.byRuler[ruler.rulerId] = who
	return who
end

-- The realm that leads, when one does.
local function lead(now: Match)
	local thirds: { [string]: number } = {}
	for _, owner in now.owner do
		local who = now.byRuler[owner]
		local root = now.root[owner] or owner
		thirds[root] = (thirds[root] or 0) + RulerWeight.Thirds(if who then { isAI = who.ai } else nil)
	end
	local first: string?, best, second = nil, 0, 0
	for root, sum in thirds do
		if sum > best then first, best, second = root, sum, best else second = math.max(second, sum) end
	end
	-- A tie leaves the lead where it was; the opening scramble has no leader yet.
	if not first or best == second or best < 9 or first == now.leader then return end
	local who = now.byRuler[first]
	if now.leader and who then moment(now, LEAD, best, who.name .. " took the lead") end
	now.leader = first
end

local function watchPeople(now: Match)
	local here: { [string]: boolean } = {}
	local at = clock(now)
	local rulers = Hierarchy.GetSnapshot().rulers
	for _, ruler in rulers do
		here[ruler.rulerId] = true
		local fresh = now.byRuler[ruler.rulerId] == nil
		local who = person(now, ruler)
		who.name, who.title, who.lord = ruler.displayName, ruler.titleName, ruler.isLord
		who.color = Territory.GetColorIndex(ruler.rulerId) or who.color
		if ruler.rootRulerId ~= (now.root[ruler.rulerId] or ruler.rulerId) then now.changedAt = at end
		if ruler.rootRulerId ~= now.root[ruler.rulerId] then
			local root: any = nil
			for _, other in rulers do if other.rulerId == ruler.rootRulerId then root = other end end
			if root then write(now, at, Recording.Realm(at, who.index, person(now, root).index), false) end
			now.root[ruler.rulerId] = ruler.rootRulerId
		end
		if ruler.liegeId ~= who.liegeId then
			who.liegeId = ruler.liegeId
			local liege = now.byRuler[ruler.liegeId]
			-- Being beaten is told by the battle that did it.
			if liege and not who.lord and Hierarchy.GetBeaten(ruler.rulerId) == nil then moment(now, SWORE, 0, who.name .. " swore to " .. liege.name) end
		end
		if ruler.titleRank > who.rank and not fresh and ruler.titleRank >= RankRules.King and not now.firsts[ruler.titleRank] then
			now.firsts[ruler.titleRank] = true
			moment(now, TITLE, ruler.titleRank, who.name .. " became " .. ruler.titleName)
		end
		who.rank = ruler.titleRank
	end
	for rulerId, who in now.byRuler do
		if here[rulerId] or who.left then continue end
		who.left = at
		write(now, at, Recording.Stand(at, who.index, 0), false)
		write(now, at, Recording.Camp(at, who.index, 0, 0), false)
		now.seen[rulerId] = nil; now.seen["Army" .. rulerId] = nil; now.root[rulerId] = nil; now.byRuler[rulerId] = nil
		if not who.ai and who.land > 0 then moment(now, LEFT, who.land, who.name .. " left the match") end
	end
end

local function watchLand(now: Match)
	local at, changed = clock(now), false
	for _, row in Territory.GetSnapshot().territories do
		local before = now.owner[row.territoryId] or ""
		if before == row.ownerRulerId then continue end
		now.owner[row.territoryId] = if row.ownerRulerId == "" then nil :: any else row.ownerRulerId
		local who = now.byRuler[row.ownerRulerId]
		write(now, at, Recording.Land(at, now.lands[row.territoryId], if who then who.index else 0), false)
		changed = true
	end
	if changed then now.changedAt = at; lead(now) end
end

local look = safely("look", function()
	local now = live()
	if not now or Match.IsEnded() then return end
	-- Whoever takes land must be known before the land is written down.
	watchPeople(now)
	watchLand(now)
end)

-- RulerTravelService: everyone's places and trips, each time they change.
Recorder.Travel = safely("Travel", function(snapshot: any)
	local now = live()
	if not now or Match.IsEnded() then return end
	local function track(row: any, key: string, army: boolean)
		local who = now.byRuler[row.rulerId]
		if not who or who.lord then return end
		local trip = row.trip
		local sign = if trip then "Trip" .. trip.startedAt .. trip.destinationId else row.provinceId .. (if army then row.size else "")
		if now.seen[key] == sign then return end
		now.seen[key] = sign
		if trip then
			local at = math.max(0, trip.startedAt - now.startedAt)
			write(now, at, if army then Recording.March(at, who.index, row.size, trip.points) else Recording.Ride(at, who.index, trip.points), true)
		else
			local at, land = clock(now), now.lands[row.provinceId] or 0
			write(now, at, if army then Recording.Camp(at, who.index, land, row.size) else Recording.Stand(at, who.index, land), false)
		end
	end
	local marching: { [string]: boolean } = {}
	for _, row in snapshot.rulers do track(row, row.rulerId, false) end
	for _, row in snapshot.armies do marching[row.rulerId] = true; track(row, "Army" .. row.rulerId, true) end
	for rulerId, who in now.byRuler do
		if now.seen["Army" .. rulerId] and not marching[rulerId] then
			now.seen["Army" .. rulerId] = nil
			local at = clock(now)
			write(now, at, Recording.Camp(at, who.index, 0, 0), false)
		end
	end
end)

-- An AI lord's numbers are their liege's.
local function account(now: Match, rulerId: string): Person?
	local who = now.byRuler[rulerId]
	return if who and who.lord then now.byRuler[who.liegeId] else who
end
Recorder.Raised = safely("Raised", function(rulerId: string, amount: number)
	local now = live()
	local who = if now then account(now, rulerId) else nil
	if who then who.raised += amount end
end)
type Share = { rulerId: string, sent: number, lost: number }
-- MilitaryService: a battle was decided. `held` is whose land it was, or nothing for unclaimed land.
Recorder.Battle = safely("Battle", function(territoryId: string, attackers: { Share }, defenders: { Share }, attackersLost: number, defendersLost: number, held: string?, attackersWon: boolean, unopposed: boolean)
	local now = live()
	if not now then return end
	local function count(shares: { Share }, beaten: number): number
		local sent, given = 0, 0
		for _, share in shares do sent += share.sent end
		local passed = 0
		for _, share in shares do
			local who = account(now, share.rulerId)
			passed += share.sent
			-- By the troops each sent; the parts always add up.
			local upTo = if sent > 0 then math.round(beaten * passed / sent) else 0
			if who then who.lost += share.lost; who.defeated += upTo - given end
			given = upTo
		end
		return sent
	end
	local size = count(attackers, defendersLost) + count(defenders, attackersLost)
	local attacker, defender = attackers[#attackers], held and now.byRuler[held]
	local by = attacker and now.byRuler[attacker.rulerId]
	if not by or not defender or unopposed or (now.battle and now.battle.weight >= size) then return end
	now.battle = { at = clock(now), order = BATTLE, weight = size,
		text = if attackersWon then string.format("%s beat %s at %s", by.name, defender.name, placeName(territoryId)) else string.format("%s held %s against %s", defender.name, placeName(territoryId), by.name) }
end)

-- WarfareService: an attack won. `beatenId` is the ruler who now serves the winner.
Recorder.Taken = safely("Taken", function(territoryId: string, winnerId: string, loserId: string?, wasCapital: boolean, beatenId: string?)
	local now = live()
	if not now then return end
	watchPeople(now)
	local winner, loser = now.byRuler[winnerId], now.byRuler[beatenId or loserId or ""]
	if not winner then return end
	local text = winner.name .. " took " .. placeName(territoryId)
	now.take = { at = clock(now), rulerId = winnerId, text = text }
	if not loser then return end
	if beatenId then moment(now, TAKEN, 1, winner.name .. " beat " .. loser.name)
	elseif wasCapital then moment(now, TAKEN, 0, string.format("%s took %s's Capital", winner.name, loser.name)) end
end)
-- BetrayalService: a vassal broke free by attacking.
Recorder.Betrayed = safely("Betrayed", function(rulerId: string, liegeId: string)
	local now = live()
	local who, liege = now and now.byRuler[rulerId], now and now.byRuler[liegeId]
	if now and who and liege then moment(now, BETRAYED, 0, who.name .. " betrayed " .. liege.name) end
end)

-- Realms in order, each ruler's vassals right under them.
local function ranking(now: Match, winnerId: string): { any }
	local lordLand: { [string]: number }, lordTroops: { [string]: number } = {}, {}
	for rulerId, who in now.byRuler do
		who.land = heldBy(now, rulerId); who.troops = military().GetTotalTroops(rulerId)
		if who.lord then
			lordLand[who.liegeId] = (lordLand[who.liegeId] or 0) + who.land
			lordTroops[who.liegeId] = (lordTroops[who.liegeId] or 0) + who.troops
		end
	end
	type Row = { who: Person, land: number, troops: number }
	local realms: { [string]: { root: Person, rows: { Row }, land: number, troops: number } } = {}
	local gone: { Row } = {}
	for _, who in now.people do
		if who.lord then continue end
		if who.left then table.insert(gone, { who = who, land = who.land, troops = who.troops }); continue end
		local rootId = now.root[who.rulerId] or who.rulerId
		local realm = realms[rootId] or { root = now.byRuler[rootId] or who, rows = {}, land = 0, troops = 0 }
		realms[rootId] = realm
		local row = { who = who, land = who.land + (lordLand[who.rulerId] or 0) / 3, troops = who.troops + (lordTroops[who.rulerId] or 0) }
		realm.land += row.land; realm.troops += row.troops
		table.insert(realm.rows, row)
	end
	local order = {}
	for _, realm in realms do table.insert(order, realm) end
	table.sort(order, function(a, b)
		local first, second = a.root.rulerId == winnerId, b.root.rulerId == winnerId
		if first ~= second then return first end
		if math.abs(a.land - b.land) > 0.01 then return a.land > b.land end
		if a.troops ~= b.troops then return a.troops > b.troops end
		return a.root.index < b.root.index
	end)
	local rows: { any } = {}
	local function add(row: Row, place: number?, liege: Person?)
		local who = row.who
		local note = if who.left then "left" elseif place == 1 then "winner" elseif liege then "serves" elseif who.joined > 60 then "joined" else ""
		table.insert(rows, { who = who.index, userId = who.userId, place = place, title = who.title, note = note, noteName = if liege then liege.name else nil,
			noteAt = if who.left then who.left elseif who.joined > 60 then who.joined else nil,
			land = math.round(row.land * 10) / 10, troops = row.troops, defeated = who.defeated, raised = who.raised, lost = who.lost })
	end
	for place, realm in order do
		table.sort(realm.rows, function(a, b)
			if (a.who == realm.root) ~= (b.who == realm.root) then return a.who == realm.root end
			return if a.land ~= b.land then a.land > b.land else a.who.index < b.who.index
		end)
		for _, row in realm.rows do add(row, if row.who == realm.root then place else nil, if row.who ~= realm.root then now.byRuler[row.who.liegeId] else nil) end
	end
	-- The longest-lasting first.
	table.sort(gone, function(a, b) return (a.who.left :: number) > (b.who.left :: number) end)
	for _, row in gone do add(row) end
	return rows
end

local function keyMoments(now: Match, final: any, startRequired: number): { any }
	local finish = clock(now)
	local take, text = now.take, ""
	local winner = now.byRuler[final.winnerRootId]
	local name = if winner then winner.name else final.winnerName
	if finish - now.changedAt > 1.5 and final.required < startRequired then text = string.format("The goal fell to %d. %s won", final.required, name)
	elseif take and finish - take.at < 1.5 and (now.root[take.rulerId] or take.rulerId) == final.winnerRootId then text = take.text .. " and won"
	else text = string.format("%s's realm held %s. They won", name, RulerWeight.Text(final.controlled)) end
	moment(now, WIN, 0, text)
	-- The battle that beat someone is told once.
	local battle = now.battle
	for _, item in now.moments do if battle and item.order == TAKEN and math.abs(item.at - battle.at) < 10 then battle = nil end end
	if battle then table.insert(now.moments, battle) end
	local list = now.moments
	table.sort(list, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return if a.weight ~= b.weight then a.weight > b.weight else a.at < b.at
	end)
	local kept = {}
	for index = 1, math.min(#list, MOST_MOMENTS) do table.insert(kept, { at = math.floor(list[index].at * 10) / 10, text = list[index].text, rank = index }) end
	table.sort(kept, function(a, b) return if a.at ~= b.at then a.at < b.at else a.rank > b.rank end)
	return kept
end

-- To one player who came back, or to everyone, in small pieces.
Recorder.Send = safely("Send", function(player: Player?)
	local now = match
	if not now or not now.header then return end
	local header, parts = now.header, now.parts :: { string }
	Match.Send(push, player, "Recording", HttpService:JSONEncode(header))
	task.spawn(function()
		for index, part in parts do
			if match ~= now or (player and not player.Parent) then return end
			Match.Send(push, player, "RecordingPart", { index = index, data = buffer.fromstring(part) })
			task.wait(PART_SECONDS)
		end
	end)
end)

-- VictoryService: the match is over. `startRequired` is the land that would have won at the start.
Recorder.Finish = safely("Finish", function(final: any, startRequired: number)
	local now = live()
	if not now then return end
	watchPeople(now); watchLand(now)
	local seconds = clock(now)
	local moments, rows = keyMoments(now, final, startRequired), ranking(now, final.winnerRootId)
	local all: { Entry } = table.move(now.trips, 1, #now.trips, #now.kept + 1, table.clone(now.kept))
	table.sort(all, function(a, b) return if a.at ~= b.at then a.at < b.at else a.order < b.order end)
	local data = {}
	for _, entry in all do table.insert(data, entry.data) end
	local whole = table.concat(data)
	local parts = {}
	for from = 1, #whole, PART_BYTES do table.insert(parts, whole:sub(from, from + PART_BYTES - 1)) end
	local people = {}
	for _, who in now.people do table.insert(people, { name = who.name, color = who.color }) end
	now.parts = parts
	now.header = { mapId = Territory.GetMapId(), seconds = seconds, startsAt = workspace:GetServerTimeNow() + Recording.StartSeconds,
		people = people, rows = rows, moments = moments, parts = #parts, bytes = #whole, winnerName = final.winnerName,
		winner = (function() local who = now.byRuler[final.winnerRootId]; return if who then who.index else 0 end)(),
		controlled = final.controlled, total = final.total, required = final.required }
	-- Only the finished pieces are needed from here on.
	table.clear(now.kept); table.clear(now.trips)
	print(string.format("[Recorder] %d events, %.1f KB, %d min, %d rulers", #all, #whole / 1024, math.round(seconds / 60), #people))
	Recorder.Send(nil)
end)

-- When the replay on the wall has had time to play once, 50 seconds at most. Nothing after a match without a recording.
function Recorder.PlayedAt(): number?
	local header = if match then match.header else nil
	return if header then header.startsAt + math.min(Recording.LongestWait, Recording.Length(header.seconds)) else nil
end

-- VictoryService: a new match or a new waiting room. The old recording goes.
Recorder.Restarted = safely("Restarted", function()
	match = nil
	if Match.IsWaiting() then return end
	local lands = {}
	for index, province in Territory.GetMapDefinition().territories do lands[province.id] = index end
	match = { startedAt = workspace:GetServerTimeNow(), people = {}, byKey = {}, byRuler = {}, lands = lands, owner = {}, root = {}, seen = {}, kept = {}, trips = {},
		bytes = 0, count = 0, moments = {}, battle = nil, leader = nil, firsts = {}, take = nil, changedAt = 0, header = nil, parts = nil }
	look()
	Recorder.Travel(require(script.Parent.RulerTravelService).GetSnapshot())
end)

function Recorder.Start(serverPush: RemoteEvent)
	if started then return end
	started = true
	push = serverPush
	Hierarchy.StateChanged:Connect(look)
	Territory.OwnershipChanged:Connect(look)
	-- What someone had when they left is gone the moment they do, so it is noted as the match goes.
	local count = safely("count", function()
		local now = live()
		if not now or Match.IsEnded() then return end
		local held: { [string]: number } = {}
		for _, owner in now.owner do held[owner] = (held[owner] or 0) + 1 end
		for rulerId, who in now.byRuler do who.land = held[rulerId] or 0; who.troops = military().GetTotalTroops(rulerId) end
	end)
	task.spawn(function()
		while true do task.wait(2); count() end
	end)
end

return Recorder
