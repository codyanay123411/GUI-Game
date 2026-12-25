--!strict
--!native
-- Fog of war: what each player can see, and the only way public news leaves the server. The services hand in the whole
-- picture with Publish; everyone gets the part of it they can see, and nothing else. Every rule about what is hidden is
-- in FILTERS below, so there is one place to check. Rules: docs/DESIGN.md, "Fog of war".
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Match = require(script.Parent.MatchState)
local Territory = require(script.Parent.TerritoryMapService)
local Config = require(ReplicatedStorage.Shared.Config.SightConfig)
local Domain = require(ReplicatedStorage.Shared.Util.PoliticalDomain)
local Path = require(ReplicatedStorage.Shared.Util.TravelPath)
local Shape = require(ReplicatedStorage.Shared.Util.MapLandShape)
local Sight = require(ReplicatedStorage.Shared.Util.Sight)
local Service = {}

local KINDS = { "Farm", "Town", "Castle", "Capital" }
-- A stranger on the road is sent with the piece of road they are on, and the next one this long before they reach it.
local AHEAD_SECONDS = 0.8
-- A stranger's ship is sent in short pieces, because the whole crossing would tell where it lands.
local SEA_STEP, SEA_AHEAD = 1.5, 3.5
-- The same army is not announced again near the same realm for this long.
local NEAR_SECONDS = 45
-- The same failure is not written to the log again for this long.
local REPORT_SECONDS = 10
-- What someone could see is remembered this long after nobody asked.
local FORGET_SECONDS = 5

type Figure = { id: string, rulerId: string, row: any, x: number, y: number }
type World = { rulers: { [string]: any }, rows: { any }, roots: { [string]: string }, agreements: { any }, owners: { [string]: string },
	castles: { [string]: number }, buildings: { any }, figures: { Figure }, contested: { string } }
-- `lands` and `figures` are what is sent; `buildings` by "province|kind"; `rulers` everyone this view knows something about.
type View = { key: string, realms: { [string]: boolean }, eyes: Sight.Eyes, lands: { [string]: boolean }, buildings: { [string]: boolean },
	figures: { [string]: boolean }, rulers: { [string]: boolean }, facts: string, known: string, at: number }
type Source = { push: RemoteEvent, build: () -> any, personal: ((Player, any) -> ())? }

-- `;fog off` turns it off for the whole server without ending the match.
local on = true
local started = false
local ground: Sight.Ground
local spots: { [string]: { [string]: Shape.Spot } }? = nil
local sources: { [string]: Source } = {}
local order: { string } = {}
local cached: { [string]: any } = {}
local world: World? = nil
local views: { [string]: View } = {}
local memory: { [string]: View } = {}
local lastFacts: { [Player]: string } = {}
local lastKnown: { [Player]: string } = {}
local watchers: { (Player) -> () } = {}
local sent: { [Player]: { [string]: string } } = {}
local dirty: { [Player]: { [string]: boolean } } = {}
local sentIn = 0
local queued = false
local wasFogged = false
-- When each army was last announced near each realm.
local announced: { [string]: number } = {}
local reported: { [string]: number } = {}
local cost = { looks = 0, seconds = 0, worst = 0, messages = 0, bytes = 0 }

function Service.IsOn(): boolean return on and not Match.IsEnded() end

-- The safety net. Whatever fails is written to the log and tried again on the next update; until then nobody is sent
-- anything new, so a failure never shows more. It never stops the other players, the loop, or whoever asked.
local function try(what: string, job: (...any) -> any, ...: any): (boolean, any)
	local ok, result = xpcall(job, function(problem) return tostring(problem) .. "\n" .. debug.traceback(nil, 2) end, ...)
	if ok then return true, result end
	if os.clock() - (reported[what] or -math.huge) >= REPORT_SECONDS then
		reported[what] = os.clock()
		-- As a real error, so it also shows in the game's error report.
		task.spawn(error, "[Fog] " .. what .. " failed, trying again. " .. result, 0)
	end
	return false, nil
end

local function snapshotOf(key: string): any
	local found = cached[key]
	if found == nil then
		found = sources[key].build()
		cached[key] = found
	end
	return found
end

-- Where everyone is this moment.
local function move(w: World)
	local now = workspace:GetServerTimeNow()
	for _, figure in w.figures do
		local trip = figure.row.trip
		if trip then
			figure.x, figure.y = Path.At(trip.points, now - trip.startedAt)
		else
			local shape = ground.byId[figure.row.provinceId]
			if shape then figure.x, figure.y = shape.cx, shape.cy end
		end
	end
end

local function worldNow(): World
	if world then return world end
	local rows = snapshotOf("hierarchy").rulers
	local made: World = { rulers = {}, rows = rows, roots = {}, agreements = if sources.diplomacy then snapshotOf("diplomacy").agreements else {}, owners = {}, castles = {},
		buildings = if sources.buildings then snapshotOf("buildings").provinces else {}, figures = {}, contested = {} }
	for _, row in rows do made.rulers[row.rulerId] = row; made.roots[row.rulerId] = row.rootRulerId end
	for _, province in Territory.GetMapDefinition().territories do
		local owner = Territory.GetOwnerRulerId(province.id)
		if owner and made.rulers[owner] then made.owners[province.id] = owner end
	end
	for _, row in made.buildings do
		if row.castleLevel > 0 and not row.damage.Castle then made.castles[row.territoryId] = row.castleLevel end
	end
	local travel = if sources.travel then snapshotOf("travel") else { rulers = {}, armies = {} }
	for _, row in travel.rulers do table.insert(made.figures, { id = row.rulerId, rulerId = row.rulerId, row = row, x = 0, y = 0 }) end
	for _, row in travel.armies do table.insert(made.figures, { id = "army:" .. row.rulerId, rulerId = row.rulerId, row = row, x = 0, y = 0 }) end
	if sources.warfare then
		for _, war in snapshotOf("warfare").wars do table.insert(made.contested, war.targetTerritoryId) end
	end
	if ground then move(made) end
	world = made
	return made
end

-- The part of a stranger's trip that is sent: which piece it is, and the trip itself.
local function glimpse(trip: any): (string, any)
	local elapsed = workspace:GetServerTimeNow() - trip.startedAt
	local points = trip.points
	local _, _, index = Path.At(points, elapsed)
	index = math.max(2, index)
	local first = points[index - 1]
	if points[index].sea then
		local from = math.clamp(math.floor((elapsed - first.seconds) / SEA_STEP) * SEA_STEP, 0, math.max(0, points[index].seconds - first.seconds)) + first.seconds
		local till = math.min(from + SEA_AHEAD, points[index].seconds)
		local ax, ay = Path.At(points, from)
		local bx, by = Path.At(points, till)
		return index .. "~" .. math.round(from * 10), { startedAt = trip.startedAt + from, points = {
			{ x = ax, y = ay, seconds = 0, sea = false },
			{ x = bx, y = by, seconds = math.max(0.05, till - from), sea = true, open = true },
		} }
	end
	local last = index
	-- Never into a crossing: its first point is a shore, and its end would be the landing.
	if points[index + 1] and not points[index + 1].sea and points[index].seconds - elapsed < AHEAD_SECONDS then last = index + 1 end
	local piece = {}
	for place = index - 1, last do
		table.insert(piece, { x = points[place].x, y = points[place].y, seconds = points[place].seconds - first.seconds, sea = false })
	end
	return index .. "-" .. last, { startedAt = trip.startedAt + first.seconds, points = piece }
end

local function look(realms: { [string]: boolean }, key: string): View
	local w = worldNow()
	local before = memory[key]
	local unit = ground.unit
	local lands, points = {}, {}
	for id, owner in w.owners do if realms[w.roots[owner]] then table.insert(lands, id) end end
	for _, figure in w.figures do if realms[w.roots[figure.rulerId] or ""] then table.insert(points, { x = figure.x, y = figure.y }) end end
	local eyes = Sight.Eyes(ground, lands, w.castles, points)
	local view: View = { key = key, realms = realms, eyes = eyes, lands = {}, buildings = {}, figures = {}, rulers = {}, facts = "", known = "", at = os.clock() }
	-- Sent from inside the soft edge outward, and taken back a little farther out.
	local near, far = -Config.Send * unit, -(Config.Send + Config.Hold) * unit
	local facts = {}
	local function know(rulerId: string)
		local current, steps = rulerId, 0
		while w.rulers[current] and not view.rulers[current] and steps < 64 do
			view.rulers[current] = true
			-- Whoever holds land in view is known, and so is everyone they serve.
			current = w.rulers[current].liegeId
			steps += 1
		end
	end
	for _, shape in ground.list do
		local id = shape.id
		local edge = if before and before.lands[id] then far else near
		if Sight.Province(eyes, id, edge + 0.01) <= edge then continue end
		view.lands[id] = true
		table.insert(facts, id)
		local owner = w.owners[id]
		if owner then know(owner) end
	end
	if spots then
		for _, row in w.buildings do
			local id = row.territoryId
			if not view.lands[id] then continue end
			for _, kind in KINDS do
				if (row[string.lower(kind) .. "Level"] or 0) == 0 and not (kind == "Capital" and row.ruin) then continue end
				local place = id .. "|" .. kind
				local edge = if before and before.buildings[place] then far else near
				if Sight.At(eyes, spots[id][kind].x, spots[id][kind].y, edge + 0.01) <= edge then continue end
				view.buildings[place] = true
				table.insert(facts, place)
			end
		end
	end
	for _, figure in w.figures do
		local own = realms[w.roots[figure.rulerId] or ""] == true
		local edge = if before and before.figures[figure.id] then far else near
		if not own and Sight.At(eyes, figure.x, figure.y, edge + 0.01) <= edge then continue end
		view.figures[figure.id] = true
		know(figure.rulerId)
		table.insert(facts, figure.id .. (if not own and figure.row.trip then (glimpse(figure.row.trip)) else ""))
	end
	-- A battle is news to anyone who sees the middle of the place.
	for _, id in w.contested do
		local shape = ground.byId[id]
		if shape and Sight.At(eyes, shape.cx, shape.cy, 0.01) > 0 then table.insert(facts, "!" .. id) end
	end
	for id, root in w.roots do if realms[root] then view.rulers[id] = true end end
	view.facts = table.concat(facts, ",")
	local known = {}
	for id in view.rulers do table.insert(known, id) end
	for id in view.lands do table.insert(known, id) end
	table.sort(known)
	view.known = table.concat(known, ",")
	memory[key] = view
	return view
end

local function viewFor(rulerId: string?): View?
	if not Service.IsOn() or not ground then return nil end
	local id = rulerId or ""
	local w = worldNow()
	local realms = Sight.Realms(w.rulers, w.agreements, id)
	local names = {}
	for root in realms do table.insert(names, root) end
	table.sort(names)
	local key = table.concat(names, "+")
	local found = views[key]
	if not found then
		found = look(realms, key)
		views[key] = found
	end
	return found
end

-- Everything that changed since the last look.
local function forget()
	world = nil
	table.clear(views)
end

-- Questions other services ask before they tell someone something. Everything is known with the fog off.
-- If one can't be answered the answer is no: too little is told, never too much, and the service that asked goes on.
local function knows(rulerId: string?, otherId: string?): boolean
	local view = viewFor(rulerId)
	return view == nil or (otherId ~= nil and view.rulers[otherId] == true)
end
local function knowsLand(rulerId: string?, territoryId: string): boolean
	local view = viewFor(rulerId)
	return view == nil or view.lands[territoryId] == true
end
local function sees(rulerId: string?, territoryId: string): boolean
	local view = viewFor(rulerId)
	if view == nil then return true end
	local shape = ground.byId[territoryId]
	return shape ~= nil and Sight.At(view.eyes, shape.cx, shape.cy, 0.01) > 0
end
local function seesFigure(rulerId: string?, figureId: string): boolean
	local view = viewFor(rulerId)
	if view == nil then return true end
	if not view.figures[figureId] then return false end
	for _, figure in worldNow().figures do
		if figure.id == figureId then return Sight.At(view.eyes, figure.x, figure.y, 0.01) > 0 end
	end
	return false
end
local function follows(rulerId: string?, territoryId: string?, involved: { string }): boolean
	local view = viewFor(rulerId)
	if view == nil then return true end
	for _, id in involved do if view.realms[worldNow().roots[id] or ""] then return true end end
	return territoryId ~= nil and sees(rulerId, territoryId)
end
local function onShip(figureId: string): boolean
	for _, figure in worldNow().figures do
		if figure.id ~= figureId then continue end
		local trip = figure.row.trip
		return trip ~= nil and Path.IsSailing(trip.points, workspace:GetServerTimeNow() - trip.startedAt)
	end
	return false
end
local function seesShip(rulerId: string?, attackerId: string): boolean
	for _, id in { attackerId, "army:" .. attackerId } do
		if seesFigure(rulerId, id) and onShip(id) then return true end
	end
	return false
end
local function answer(question: string, job: (...any) -> boolean, rulerId: string?, ...: any): boolean
	if not Service.IsOn() then return true end
	local ok, yes = try(question .. " for " .. (rulerId or "someone without a ruler"), job, rulerId, ...)
	return ok and yes
end

function Service.Knows(rulerId: string?, otherId: string?): boolean
	return (rulerId ~= nil and rulerId == otherId) or answer("Knows", knows, rulerId, otherId)
end
function Service.KnowsLand(rulerId: string?, territoryId: string): boolean return answer("KnowsLand", knowsLand, rulerId, territoryId) end
-- Whether the middle of a province is really in view, for news about what happens there.
function Service.Sees(rulerId: string?, territoryId: string): boolean return answer("Sees", sees, rulerId, territoryId) end
function Service.SeesFigure(rulerId: string?, figureId: string): boolean return answer("SeesFigure", seesFigure, rulerId, figureId) end
-- Whether news about a province and these rulers is for this ruler: one of them is in a realm they see with, or they see the place.
function Service.Follows(rulerId: string?, territoryId: string?, involved: { string }): boolean
	return (rulerId ~= nil and table.find(involved, rulerId) ~= nil) or answer("Follows", follows, rulerId, territoryId, involved)
end
-- An attack still at sea, for someone it concerns: whether they see the ship, and so who it is.
function Service.SeesShip(rulerId: string?, attackerId: string): boolean return answer("SeesShip", seesShip, rulerId, attackerId) end
-- Runs when what a player knows changed, for news that is made for one player at a time.
function Service.OnView(callback: (Player) -> ()) table.insert(watchers, callback) end

-- What is left of each kind of news for one viewer. `id` is their ruler, or "" for someone without one.
type Filter = (data: any, view: View, id: string, w: World) -> any
local FILTERS: { [string]: Filter } = {}

function FILTERS.territory(data, view)
	local rows, colors = {}, {}
	for _, row in data.territories do
		table.insert(rows, if view.lands[row.territoryId] then row else { territoryId = row.territoryId, ownerRulerId = "", hasOwner = false, hidden = true })
	end
	for _, row in data.rulerColors do if view.rulers[row.rulerId] then table.insert(colors, row) end end
	-- The realms this player sees with, so their own device draws the same edge.
	local realms = {}
	for root in view.realms do if root ~= "" then table.insert(realms, root) end end
	table.sort(realms)
	return { mapId = data.mapId, territories = rows, rulerColors = colors, fog = true, realms = realms }
end

-- Every player is listed by name. AI rulers only while something of theirs is in view.
function FILTERS.hierarchy(data, view, id)
	local rows, requests = {}, {}
	local function known(ids: { string }): { string }
		local list = {}
		for _, other in ids do if view.rulers[other] then table.insert(list, other) end end
		return list
	end
	for _, row in data.rulers do
		if view.rulers[row.rulerId] or row.rulerId == id then
			local copy = table.clone(row)
			copy.vassalIds, copy.descendantIds = known(row.vassalIds), known(row.descendantIds)
			table.insert(rows, copy)
		elseif not row.isAI then
			table.insert(rows, { rulerId = row.rulerId, userId = row.userId, hasUser = row.hasUser, isAI = false, isLord = false, displayName = row.displayName,
				titleRank = 1, titleName = "", placeName = "", liegeId = "", independent = true, vassalIds = {}, descendantIds = {}, rootRulerId = row.rulerId, unknown = true })
		end
	end
	for _, request in data.requests do if request.fromRulerId == id or request.toRulerId == id then table.insert(requests, request) end end
	return { rulers = rows, requests = requests }
end

-- Only deals of the viewer's own realm.
function FILTERS.diplomacy(data, _, id, w)
	local agreements, requests = {}, {}
	local mine = w.roots[id]
	for _, deal in data.agreements do
		if mine and (w.roots[deal.leftRulerId] == mine or w.roots[deal.rightRulerId] == mine) then table.insert(agreements, deal) end
	end
	for _, request in data.requests do if request.fromRulerId == id or request.toRulerId == id then table.insert(requests, request) end end
	return { agreements = agreements, requests = requests }
end

function FILTERS.titles(data, view, id, w)
	local rows = {}
	for _, row in data.rows do
		if row.rulerId == id then table.insert(rows, row)
		elseif view.rulers[row.rulerId] then
			-- Another ruler's title is known; how much land and Prestige they have is not.
			local own = w.roots[row.rulerId] == w.roots[id]
			table.insert(rows, if own then row else { rulerId = row.rulerId, userId = row.userId, currentRank = row.currentRank, currentTitleName = row.currentTitleName,
				hasNext = false, nextRank = 0, nextTitleName = "", establishLabel = "", realmControl = 0, realmRequired = 0, prestige = 0, prestigePerMinute = 0,
				personalHoldings = 0, matchEnded = row.matchEnded, prestigeRequired = 0, eligible = false, statusText = "" })
		end
	end
	return { mapId = data.mapId, rows = rows }
end

-- A battle is known to the realms fighting, their allies, and whoever sees the place. Ships only to those they concern.
function FILTERS.warfare(data, view, id, w)
	local wars, cooldowns = {}, {}
	for _, war in data.wars do
		local attacking = view.realms[w.roots[war.attackerRootId] or ""] == true
		local owner = w.owners[war.targetTerritoryId]
		local defending = view.realms[w.roots[war.defenderRootId] or ""] == true or (owner ~= nil and view.realms[w.roots[owner]] == true)
		local shape = ground.byId[war.targetTerritoryId]
		if not attacking and not defending and (war.travel or Sight.At(view.eyes, shape.cx, shape.cy, 0.01) <= 0) then continue end
		if attacking and view.lands[war.targetTerritoryId] or not war.travel then table.insert(wars, war); continue end
		local copy = table.clone(war)
		if attacking then
			-- Their own ships, bound for land nobody has seen: whose it is stays unknown.
			copy.defenderRootId, copy.defenderDomainId, copy.neutralDefenders, copy.targetKind, copy.hiddenDefender = "", "", nil, "Unknown", true
			table.insert(wars, copy); continue
		end
		copy.travel = { arrivesAt = war.travel.arrivesAt }
		if not seesShip(id, war.attackerRootId) then
			copy.attackerRootId, copy.attackerDomainId, copy.hiddenAttacker = "", "", true
		end
		table.insert(wars, copy)
	end
	for _, row in data.cooldowns do if view.lands[row.territoryId] then table.insert(cooldowns, row) end end
	return { wars = wars, cooldowns = cooldowns }
end

function FILTERS.travel(data, view, _, w)
	local function part(row: any, id: string): any?
		if not view.figures[id] then return nil end
		if view.realms[w.roots[row.rulerId] or ""] then return row end
		if not row.trip then return { rulerId = row.rulerId, provinceId = row.provinceId, fighting = row.fighting, leads = row.leads, size = row.size } end
		-- No province: that is where they came from, or where they are going.
		local _, trip = glimpse(row.trip)
		return { rulerId = row.rulerId, provinceId = "", fighting = false, leads = row.leads, size = row.size, trip = trip }
	end
	local rulers, armies = {}, {}
	for _, row in data.rulers do table.insert(rulers, part(row, row.rulerId)) end
	for _, row in data.armies do table.insert(armies, part(row, "army:" .. row.rulerId)) end
	return { rulers = rulers, armies = armies }
end

-- A half-seen province has only the buildings that are in view.
function FILTERS.buildings(data, view)
	local rows = {}
	for _, row in data.provinces do
		local id = row.territoryId
		if not view.lands[id] then continue end
		local function seen(kind: string): boolean return view.buildings[id .. "|" .. kind] == true end
		local damage = {}
		for kind, broken in row.damage do if seen(kind) then damage[kind] = broken end end
		table.insert(rows, { territoryId = id, ownershipRevision = row.ownershipRevision, damage = damage, ruin = row.ruin and seen("Capital"),
			farmLevel = if seen("Farm") then row.farmLevel else 0, townLevel = if seen("Town") then row.townLevel else 0,
			castleLevel = if seen("Castle") then row.castleLevel else 0, capitalLevel = if seen("Capital") then row.capitalLevel else 0 })
	end
	return { provinces = rows }
end

function FILTERS.victory(data, view, id, w)
	local copy = table.clone(data)
	local root = w.roots[id]
	copy.counts = if root then { [root] = data.counts[root] } else {}
	if data.leader then
		copy.leader = table.clone(data.leader)
		-- Everyone hears who is about to win and where; the rest stays hidden.
		copy.leader.rootId = if view.rulers[data.leader.rootId] then data.leader.rootId else ""
	end
	return copy
end

local flush: () -> ()
local function queue()
	if queued then return end
	queued = true
	task.defer(function()
		queued = false
		flush()
	end)
end

-- What one player knows changed: the news that is made for one player at a time is made again.
local function watch(player: Player)
	for _, callback in watchers do
		task.defer(function()
			if player.Parent and not try("Private news for " .. player.UserId, callback, player) then lastFacts[player], lastKnown[player] = nil, nil end
		end)
	end
end

local function sendOne(player: Player, key: string, forced: boolean, view: View?, id: string, whole: { [string]: string })
	local source = sources[key]
	local payload: string
	if view then
		local part = FILTERS[key](snapshotOf(key), view, id, worldNow())
		if source.personal then source.personal(player, part) end
		payload = HttpService:JSONEncode(part)
	elseif source.personal then
		local part = table.clone(snapshotOf(key))
		source.personal(player, part)
		payload = HttpService:JSONEncode(part)
	else
		payload = whole[key] or HttpService:JSONEncode(snapshotOf(key))
		whole[key] = payload
	end
	-- News that says the same as before is not sent again, unless the player asked.
	local had = sent[player]
	if not forced and had[key] == payload then return end
	Match.Send(source.push, player, "State", payload)
	had[key] = payload
	cost.messages += 1; cost.bytes += #payload
end

-- Everything one player still has to hear. What was sent is unmarked; what failed stays marked for the next update.
local function sendAll(player: Player, marks: { [string]: boolean }, whole: { [string]: string })
	local id = Hierarchy.GetRulerIdForUserId(player.UserId)
	local view = viewFor(id)
	sent[player] = sent[player] or {}
	-- Who they can see changed with this news, so everything else is checked again too.
	local facts = if view then view.key .. "|" .. view.facts else "everything"
	if lastFacts[player] ~= facts then
		lastFacts[player] = facts
		for key in sources do marks[key] = marks[key] or false end
		local known = if view then view.known else "everything"
		if lastKnown[player] ~= known then
			lastKnown[player] = known
			watch(player)
		end
	end
	for _, key in order do
		local forced = marks[key]
		if forced == nil then continue end
		if try("News about " .. key .. " for " .. player.UserId, sendOne, player, key, forced, view, id or "", whole) then marks[key] = nil end
	end
end

function flush()
	if Match.IsResetting() then table.clear(dirty); return end
	-- A new match starts every screen from nothing.
	if sentIn ~= Match.GetGeneration() then
		sentIn = Match.GetGeneration()
		table.clear(sent); table.clear(lastFacts); table.clear(lastKnown); table.clear(reported)
	end
	local whole: { [string]: string } = {}
	for player, marks in dirty do
		if not player.Parent then dirty[player] = nil; continue end
		if try("The view of " .. player.UserId, sendAll, player, marks, whole) and next(marks) == nil then dirty[player] = nil end
	end
end

-- `build` gives the whole picture. `only` is a player who asked for it again. `personal` adds what is theirs alone.
function Service.Publish(key: string, push: RemoteEvent, build: () -> any, only: Player?, personal: ((Player, any) -> ())?)
	assert(FILTERS[key], "Sight has no rule for " .. key)
	if not sources[key] then table.insert(order, key) end
	sources[key] = { push = push, build = build, personal = personal }
	cached[key] = nil
	forget()
	if only then
		dirty[only] = dirty[only] or {}
		dirty[only][key] = true
	else
		for _, player in Players:GetPlayers() do
			local marks = dirty[player] or {}
			dirty[player] = marks
			marks[key] = marks[key] or false
		end
	end
	queue()
end

-- Everyone's whole picture again: the fog was switched, or it lifts because the match is over.
function Service.Refresh()
	table.clear(cached)
	forget()
	for _, player in Players:GetPlayers() do
		local marks = dirty[player] or {}
		dirty[player] = marks
		for key in sources do marks[key] = marks[key] or false end
	end
	queue()
end

-- Tester only, through AdminBridge.
function Service.SetOn(wanted: boolean?): (boolean, string)
	on = if wanted == nil then not on else wanted
	Service.Refresh()
	return true, if on then "Fog of war is on. Everyone sees only what they can see." else "Fog of war is off. Everyone sees the whole map."
end

-- Tells whose land it is, and everyone they serve, the first time an enemy army comes into view near it.
local function announce(view: View, w: World)
	local now = os.clock()
	local reach = Config.Land * ground.unit
	for _, figure in w.figures do
		local row = figure.row
		if not view.figures[figure.id] or not row.trip or not (row.size or row.leads) or view.realms[w.roots[figure.rulerId] or ""] then continue end
		if Path.IsSailing(row.trip.points, workspace:GetServerTimeNow() - row.trip.startedAt) then continue end
		local nearest, best = nil, -math.huge
		for _, land in view.eyes.lands do
			local alone = Sight.At({ ground = ground, lands = { land }, points = {}, reach = 0 }, figure.x, figure.y) - land.range + reach
			if alone > best then nearest, best = land.shape.id, alone end
		end
		if not nearest or best <= 0 then continue end
		local owner = w.owners[nearest]
		local mark = figure.id .. "|" .. w.roots[owner]
		if now - (announced[mark] or -math.huge) < NEAR_SECONDS then continue end
		if Domain.Peace(w.rows, w.agreements, owner, figure.rulerId) then continue end
		announced[mark] = now
		local name = nearest
		for _, province in Territory.GetMapDefinition().territories do if province.id == nearest then name = province.displayName end end
		for _, id in Domain.Ancestors(w.rows, owner) do
			require(script.Parent.WarfareService).NotifyRuler(id, "An army is close to " .. name .. ".")
		end
	end
end

local function lookFor(player: Player, w: World, alerted: { [string]: boolean })
	local view = viewFor(Hierarchy.GetRulerIdForUserId(player.UserId))
	if not view then return end
	if lastFacts[player] ~= view.key .. "|" .. view.facts then
		dirty[player] = dirty[player] or {}
		queue()
	end
	if not alerted[view.key] then alerted[view.key] = true; announce(view, w) end
end

local function step()
	-- News that failed last time.
	if next(dirty) ~= nil then queue() end
	local fogged = Service.IsOn()
	if fogged ~= wasFogged then
		wasFogged = fogged
		table.clear(memory); table.clear(announced); table.clear(lastFacts); table.clear(lastKnown)
		Service.Refresh()
	end
	if not fogged or not sources.hierarchy or not ground then return end
	local began = os.clock()
	table.clear(views)
	local w = worldNow()
	move(w)
	local alerted: { [string]: boolean } = {}
	for _, player in Players:GetPlayers() do try("Looking around for " .. player.UserId, lookFor, player, w, alerted) end
	for key, view in memory do if os.clock() - view.at > FORGET_SECONDS then memory[key] = nil end end
	local took = os.clock() - began
	cost.looks += 1; cost.seconds += took; cost.worst = math.max(cost.worst, took)
end

-- Tests only: what looking around has cost since the last time this was asked.
function Service.DebugCost(): any
	local result = table.clone(cost)
	cost = { looks = 0, seconds = 0, worst = 0, messages = 0, bytes = 0 }
	return result
end

function Service.Start()
	if started then return end
	started = true
	Territory.OnMapChosen(function(map)
		ground = Sight.Ground(map)
		spots = nil
		table.clear(memory); table.clear(announced)
		forget()
		-- Until this is ready no building of a stranger is shown, which takes about a second in the waiting room.
		task.spawn(function()
			local last = os.clock()
			local made = Shape.Spots(map, function()
				if os.clock() - last > 0.004 then task.wait(); last = os.clock() end
			end)
			if Territory.GetMapDefinition() == map then spots = made; Service.Refresh() end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player) lastFacts[player], lastKnown[player], sent[player], dirty[player] = nil, nil, nil, nil end)
	-- Every beat is a thread of its own, so nothing that goes wrong in one can stop the next.
	local waited = 0
	RunService.Heartbeat:Connect(function(seconds)
		waited += seconds
		if waited < Config.Seconds then return end
		waited = 0
		try("Looking around", step)
	end)
	_G.__SightV01 = Service
end

return Service
