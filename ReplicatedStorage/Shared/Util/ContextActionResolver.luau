--!strict
-- Client UX prediction only. Every consequential intent is revalidated by its service.
local Adjacency = require(script.Parent.WarfareAdjacency)
local Rank = require(script.Parent.PoliticalRankRules)
local View = require(script.Parent.PlayerRelevantView)
local Graph = require(script.Parent.RealmGraph)
local CommsConfig = require(script.Parent.Parent.Config.CommunicationsConfig)
local Domain = require(script.Parent.PoliticalDomain)
local Routes = require(script.Parent.NavalRoutes)
local LordPolicy = require(script.Parent.LordPolicy)
local LandPurchasePolicy = require(script.Parent.LandPurchasePolicy)
local TravelPath = require(script.Parent.TravelPath)
local MapRegions = require(script.Parent.MapRegions)
local Borders = require(script.Parent.LandlessBorders)
local Resolver = {}

function Resolver.Resolve(state: any, definitions: { any }, territoryId: string, userId: number, ended: boolean, now: number, mapDef: any?, personId: string?): any
	local rulers, ownership = {}, {}
	local me, province, holder, target = nil, nil, nil, nil
	for _, r in state.hierarchy.rulers or {} do
		rulers[r.rulerId] = r
		if tonumber(r.userId) == userId then me = r end
	end
	for _, t in state.territory.territories or {} do
		ownership[t.territoryId] = t.ownerRulerId
		if t.territoryId == territoryId then province = t end
	end
	for _, t in definitions do if t.id == territoryId then target = t end end
	if not target then return nil end
	-- For a person's card: the same questions about one ruler, wherever they are.
	holder = if personId then rulers[personId] else province and rulers[province.ownerRulerId]
	local root = holder and rulers[holder.rootRulerId or holder.rulerId]
	-- Land in the fog: nobody told us who holds it. The server says only whether an attack is possible (`probe`).
	local hidden = not personId and province ~= nil and province.hidden == true
	local probe = if hidden and state.probe and state.probe.targetId == territoryId then state.probe else nil
	local localRoot = me and (me.rootRulerId or me.rulerId)
	local targetRoot = holder and (holder.rootRulerId or holder.rulerId)
	local relation = if hidden then "Out of sight" elseif not holder then "Unclaimed" elseif not me then "Public realm"
		elseif holder.rulerId == me.rulerId then "Your personal holding"
		elseif holder.liegeId == me.rulerId then "Your direct subject"
		elseif me.liegeId == holder.rulerId then "Your liege"
		elseif targetRoot == localRoot then "Your greater realm"
		elseif holder.isAI and holder.independent then (if holder.isLord then "Independent lord" else "AI ruler") else "Unrelated ruler"
	local capabilities = (state.permissions and state.permissions.self) or {}
	local ownAgreement = nil
	local agreement = nil
	for _, a in state.diplomacy.agreements or {} do
		if me and holder and ((a.leftRulerId == me.rulerId and a.rightRulerId == holder.rulerId) or (a.rightRulerId == me.rulerId and a.leftRulerId == holder.rulerId)) then ownAgreement = a end
		if (a.leftRulerId == localRoot and a.rightRulerId == targetRoot)
			or (a.rightRulerId == localRoot and a.leftRulerId == targetRoot) then agreement = a end
	end
	if agreement then relation = if agreement.alliance then "Ally" elseif agreement.nap then "Non-Aggression Pact" else relation end
	local war, contested = nil, false
	for _, w in state.warfare.wars or {} do
		if w.targetTerritoryId == territoryId then contested = true end
		if w.targetTerritoryId == territoryId and localRoot and (View.WarInvolvesRoot(w, localRoot) or (me and View.WarInvolvesRoot(w, me.rulerId))) then
			contested = true
			war = w
		end
	end
	if personId and holder and localRoot and targetRoot ~= localRoot then
		for _, w in state.warfare.wars or {} do if View.WarInvolvesRoot(w, localRoot) and View.WarInvolvesRoot(w, targetRoot) then war = w end end
	end
	if war and holder and targetRoot ~= localRoot then relation = "Current enemy" end
	local lands, personal = {}, {}
	for id, ownerId in ownership do
		local owner = rulers[ownerId]
		if owner and me and Domain.Contains(state.hierarchy.rulers, me.rulerId, owner.rulerId) then table.insert(lands, id) end
		if me and ownerId == me.rulerId then table.insert(personal, id) end
	end
	local betrayal = capabilities.betrayal == true and me and holder and me.liegeId ~= ""
		and Domain.Contains(state.hierarchy.rulers, me.liegeId, holder.rulerId)
		and not Domain.Contains(state.hierarchy.rulers, me.rulerId, holder.rulerId)
	-- A landless player vassal fights from their liege's borders, and needs no permission for it (WarfareService rule).
	local borrowing = false
	if me and #lands == 0 and not betrayal then
		local byOwner: { [string]: { string } } = {}
		for id, ownerId in ownership do
			byOwner[ownerId] = byOwner[ownerId] or {}
			table.insert(byOwner[ownerId], id)
		end
		lands = Borders.From(rulers, me.rulerId, function(id: string) return byOwner[id] or {} end)
		borrowing = #lands > 0
	end
	local landAdjacent = Adjacency.IsTargetAdjacentToOwned(definitions, territoryId, lands)
	local navalRoute = if mapDef and me and not landAdjacent then Routes.Closest(mapDef, personal, territoryId) else nil
	local navalDepartures = if navalRoute then { { id = navalRoute.departureId, route = navalRoute } } else {}
	local peace, peaceEndsAt = nil, 0
	if holder and me then peace, peaceEndsAt = Domain.Peace(state.hierarchy.rulers, state.diplomacy.agreements or {}, me.rulerId, holder.rulerId) end
	local reason = nil
	if ended then reason = "Match ended"
	elseif not me or not province then reason = "Waiting for authoritative state"
	elseif not me.independent and not capabilities.war and not borrowing then reason = capabilities.warReason or "Waiting for your liege permissions"
	elseif holder and targetRoot == localRoot and not betrayal then reason = "Target belongs to your realm"
	elseif peace then
		reason = if peaceEndsAt > 0 then string.format("Peace here ends in %s.", LandPurchasePolicy.Clock(peaceEndsAt - now))
			elseif peace == "Alliance" then "Alliance blocks war" else "Non-Aggression Pact blocks war"
	elseif contested then reason = "Province is already contested"
	elseif probe and not probe.canAttack and not probe.bySea then reason = "You can't attack here."
	elseif not hidden and not holder and (typeof(province.neutralDefense) ~= "table" or typeof(province.neutralDefense.current) ~= "number") then reason = "Waiting for militia state" end
	if not reason then
		for _, c in state.warfare.cooldowns or {} do
			if c.territoryId == territoryId and (tonumber(c.endsAt) or 0) > now then reason = "Post-war cooldown" end
		end
	end
	local navalReason = reason or (if landAdjacent then "Land access takes priority" elseif #navalDepartures == 0 then "No personally owned coast with a clear water route" elseif betrayal then "Use the existing land betrayal review" else nil)
	if not reason and not landAdjacent then reason = "No border with your own territorial domain" end
	local communication = {}
	if holder and me and holder.rulerId ~= me.rulerId then
		local realmLands = Graph.LandsByRoot(state.hierarchy.rulers, function(rulerId)
			local ids = {}
			for id, ownerId in ownership do if ownerId == rulerId then table.insert(ids, id) end end
			return ids
		end)
		local definitionsById = {}
		for _, definition in definitions do definitionsById[definition.id] = definition end
		local graph = Graph.BuildNeighborSet(realmLands, function(left, right)
			for _, id in definitionsById[left].adjacentIds do if id == right then return true end end
			return false
		end)
		local distance = Graph.Distance(localRoot, targetRoot, graph)
		for _, contact in state.communications.contacts or {} do
			if holder.hasUser and tonumber(contact.userId) == tonumber(holder.userId) then
				table.insert(communication, { label = "Direct", userId = tonumber(holder.userId) })
			end
		end
		for _, c in state.communications.contexts or {} do
			if not c.canSend then continue end
			-- Nobody can talk to an AI lord; their liege's realm is still reachable.
			if holder.isAI and (holder.independent or targetRoot == localRoot or c.kind ~= "diplomatic") then continue end
			local relevant = (c.kind == "council" and ((holder.liegeId == me.rulerId and c.id == "council:" .. me.rulerId)
				or (me.liegeId == holder.rulerId and c.id == "council:" .. holder.rulerId)
				or (me.liegeId and me.liegeId == holder.liegeId and c.id == "council:" .. me.liegeId)))
				or (c.kind == "alliance" and holder.independent and agreement and agreement.alliance and c.id == "alliance:" .. tostring(agreement.allianceInstanceId))
				or (c.kind == "diplomatic" and distance ~= nil and distance <= CommsConfig.DiplomaticMaxDistance)
			if relevant then table.insert(communication, { label = c.label, contextId = c.id }) end
		end
	end
	-- Preserve ordinary root offers; a subject acts as itself. Existing subject-domain
	-- agreements remain directly addressable even by an independent counterpart.
	-- An AI lord makes no treaties, so offers about their land go to their realm's ruler.
	local diplomacyTarget = if ownAgreement or (me and not me.independent and not (holder and holder.isAI)) then (holder and holder.rulerId) else targetRoot
	local actionableAgreement = if diplomacyTarget == (holder and holder.rulerId) then ownAgreement else agreement
	local diplomacy = {}
	if not ended and me and holder and holder.rulerId ~= me.rulerId then
		if (me.independent or capabilities.diplomacy) and root and not root.isAI and (targetRoot ~= localRoot or ownAgreement ~= nil) then
			for _, kind in { "Alliance", "NAP" } do
				local exists = actionableAgreement and (if kind == "Alliance" then actionableAgreement.alliance else actionableAgreement.nap)
				local endsAt = if not exists then 0 else tonumber(if kind == "Alliance" then actionableAgreement.allianceEndsAt else actionableAgreement.napEndsAt) or 0
				if endsAt > 0 then
					table.insert(diplomacy, { note = (if kind == "Alliance" then "Your alliance" else "Your pact") .. " ends in " .. LandPurchasePolicy.Clock(endsAt - now) .. "." })
					continue
				end
				local pending = false
				local function sent(r: any)
					if r.fromRulerId == me.rulerId then table.insert(diplomacy, { note = (if kind == "Alliance" then "Alliance" else "Peace") .. " offered. Waiting for their answer." }) end
				end
				for _, r in state.diplomacy.requests or {} do
					if r.agreementType == kind and ((r.fromRulerId == me.rulerId and r.toRulerId == diplomacyTarget)
						or (r.toRulerId == me.rulerId and r.fromRulerId == diplomacyTarget)) then pending = true; sent(r) end
				end
				if exists or (targetRoot ~= localRoot and not pending) then table.insert(diplomacy, { label = (if exists then "Break " else "Offer ") .. (if kind == "NAP" then "Non-Aggression Pact" else kind),
					action = (if exists then "Break" else "Offer") .. kind, target = diplomacyTarget, system = "Diplomacy" }) end
			end
		end
		local cursor, cycle = holder, false
		local seen = {}
		while cursor and not seen[cursor.rulerId] do
			seen[cursor.rulerId] = true
			if cursor.rulerId == me.rulerId then cycle = true; break end
			cursor = rulers[cursor.liegeId]
		end
		-- A ruler who was just beaten can't change lieges yet.
		if me.liegeId ~= holder.rulerId and not cycle and holder.hasUser and (tonumber(capabilities.boundUntil) or 0) <= now
			and Rank.CanBecomeVassalOf(me.titleRank, holder.titleRank) then
			table.insert(diplomacy, { label = "Offer to be their vassal", action = "Offer", target = tonumber(holder.userId), system = "Hierarchy" })
		end
	end
	local sailing = false
	for _, w in state.warfare.wars or {} do if w.travel and w.travel.departureId == territoryId then sailing = true end end
	local mine = me ~= nil and holder ~= nil and holder.rulerId == me.rulerId
	local capital = state.buildings.capitalProvince == territoryId
	local playerVassals = {}
	if me then
		for _, id in me.vassalIds do
			if rulers[id] and not rulers[id].isAI then table.insert(playerVassals, rulers[id]) end
		end
	end
	local lordReason = LordPolicy.Reason({ ended = ended, owned = mine, holdings = #personal, capital = capital, contested = contested, sailing = sailing })
	-- What buying this province from a player vassal would take.
	local purchase: any = nil
	if me and holder and holder.liegeId == me.rulerId and not holder.isAI then
		local row, holdings, boundUntil = nil, 0, 0
		for _, entry in state.buildings.provinces or {} do if entry.territoryId == territoryId then row = entry end end
		for _, ownerId in ownership do if ownerId == holder.rulerId then holdings += 1 end end
		for _, subject in state.permissions.subjects or {} do if subject.rulerId == holder.rulerId then boundUntil = tonumber(subject.boundUntil) or 0 end end
		if row then
			local price = LandPurchasePolicy.Price({ Farm = row.farmLevel, Town = row.townLevel, Castle = row.castleLevel }, row.damage or {})
			local theirCapital = (row.capitalLevel or 0) > 0
			purchase = { price = price, revision = row.ownershipRevision, possible = not ended and not theirCapital and holdings > 1,
				reason = LandPurchasePolicy.Reason({ ended = ended, vassals = true, capital = theirCapital, holdings = holdings,
					contested = contested, sailing = sailing, protectedFor = boundUntil - now,
					waitFor = (tonumber(state.purchases and state.purchases.nextAt) or 0) - now,
					gold = tonumber(state.economy.gold) or 0, price = price }) }
		end
	end
	local position = nil
	for _, row in if state.travel then state.travel.rulers or {} else {} do
		if me and row.rulerId == me.rulerId then position = row end
	end
	local trip = position and position.trip
	-- What taking this province back from your own AI lord would take. Shown in the same place as buying land.
	if me and holder and holder.liegeId == me.rulerId and holder.isAI and holder.isLord then
		local row, lordTroops = nil, 0
		for _, entry in state.buildings.provinces or {} do if entry.territoryId == territoryId then row = entry end end
		for _, lord in if state.lords then state.lords.lords or {} else {} do if lord.rulerId == holder.rulerId then lordTroops = tonumber(lord.troops) or 0 end end
		if row then
			local price = LandPurchasePolicy.Price({ Farm = row.farmLevel, Town = row.townLevel, Castle = row.castleLevel }, row.damage or {})
			local town = if row.damage and row.damage.Town then 0 else row.townLevel or 0
			purchase = { takeBack = true, price = price, revision = row.ownershipRevision, possible = not ended, troops = lordTroops,
				returning = LandPurchasePolicy.Returning(lordTroops, tonumber(state.military.total) or 0, town, tonumber(state.military.cap) or 0),
				reason = LandPurchasePolicy.TakeBackReason({ ended = ended, lord = true, contested = contested,
					fighting = position ~= nil and position.fighting == true,
					waitFor = (tonumber(state.purchases and state.purchases.nextAt) or 0) - now,
					gold = tonumber(state.economy.gold) or 0, price = price }) }
		end
	end
	local presence = nil
	if trip and trip.destinationId == territoryId then presence = string.format("Arriving in %ds", math.max(0, math.ceil(trip.arrivesAt - now)))
	elseif position and not trip and position.provinceId == territoryId then presence = "You are here" end
	local allyLand = me ~= nil and holder ~= nil and Domain.AllyOf(state.hierarchy.rulers, state.diplomacy.agreements or {}, me.rulerId, holder.rulerId) ~= nil
	-- The server lists an ally's battle only while you could help in it, or already are.
	local helping = nil
	for _, w in if state.military then state.military.wars or {} else {} do
		if w.targetTerritoryId == territoryId and w.helping and (w.phase == "commit" or w.phase == "travel" or w.phase == "present") then
			helping = string.format(if w.role == "Attacker" then "You can help %s attack here." else "You can help %s defend here.", w.helping)
		end
	end
	local canGo = position ~= nil and holder ~= nil and (targetRoot == localRoot or allyLand) and not ended and presence == nil and not position.fighting
		and not (trip and TravelPath.IsSailing(trip.points, now - trip.startedAt))
	local function heldBy(place: MapRegions.Region?): any
		if not place then return nil end
		local function ownerOf(id: string): string? return ownership[id] end
		local function liegeOf(id: string): string? return if rulers[id] then rulers[id].liegeId else nil end
		return { definition = place, ownerOf = ownerOf, liegeOf = liegeOf,
			holder = rulers[MapRegions.Holder(place, ownerOf, liegeOf) or ""],
			count = if me then MapRegions.Count(place, me.rulerId, ownerOf, liegeOf) else 0 }
	end
	local region, island = nil, nil
	if mapDef and province then
		region = heldBy(MapRegions.ForProvince(mapDef, territoryId))
		for _, place in MapRegions.Islands(mapDef) do if table.find(place.provinces, territoryId) then island = heldBy(place) end end
	end
	-- `ready` says whether it works right now, from where you are. The button color follows it.
	local here = presence == "You are here"
	local canDeal = false
	for _, item in diplomacy do if item.action then canDeal = true end end
	local actions: { any } = { { id = "Info", label = "Info", ready = true } }
	if canGo then table.insert(actions, { id = "Go", label = "Go here", ready = true }) end
	if holder and me and holder.rulerId == me.rulerId then table.insert(actions, { id = "Build", label = "Build", ready = here and not ended }) end
	if (war or helping) and not ended then table.insert(actions, { id = "Battle", label = "Battle", ready = true })
	elseif not reason then table.insert(actions, { id = if betrayal then "Betrayal" else "War", label = if betrayal then "Betray" elseif holder then "Declare war" else "Conquer", ready = true }) end
	if not navalReason then table.insert(actions, { id = "Naval", label = "Sea attack", ready = true }) end
	if #diplomacy > 0 then table.insert(actions, { id = "Diplomacy", label = "Diplomacy", ready = canDeal }) end
	if #communication > 0 then table.insert(actions, { id = "Message", label = "Message", ready = true }) end
	if me and holder and holder.rulerId == me.rulerId and not ended then table.insert(actions, { id = "Military", label = "Recruit", ready = here }) end
	if purchase and purchase.possible then table.insert(actions, { id = "Buy", label = if purchase.takeBack then "Take back" else "Buy land", ready = purchase.reason == nil }) end
	-- Offered only where it could ever work; a battle or fleet is explained in the panel.
	if mine and not ended and not capital and #personal > 1 then
		table.insert(actions, { id = "Lord", label = "Appoint lord", ready = here and lordReason == nil })
		if #playerVassals > 0 then table.insert(actions, { id = "Grant", label = "Give land", ready = lordReason == nil }) end
	end
	return { territoryId = territoryId, definition = target, province = province, hidden = hidden, probed = probe ~= nil, holder = holder, root = root,
		me = me, relation = relation, actions = actions, communication = communication, diplomacy = diplomacy,
		war = war, helping = helping, warReason = reason, canDeclare = reason == nil and not betrayal, canBetray = reason == nil and betrayal == true, personalLands = personal, rulers = rulers,
		diplomacyAllowed = me ~= nil and (me.independent or capabilities.diplomacy) and not ended,
		diplomacyReason = if ended then "Match ended" elseif me and (me.independent or capabilities.diplomacy) then "Own domain diplomacy allowed" else capabilities.diplomacyReason or "Waiting for permissions",
		presence = presence, lordReason = lordReason, purchase = purchase, region = region, island = island, playerVassals = playerVassals, navalDepartures = navalDepartures, navalReason = navalReason, canNaval = navalReason == nil,
		available = tonumber(state.military.available) or 0 }
end

-- One ruler, for the person card. The same shape as Resolve, about no land in particular.
function Resolver.Person(state: any, definitions: { any }, rulerId: string, userId: number, ended: boolean, now: number, mapDef: any?): any
	local context = Resolver.Resolve(state, definitions, definitions[1].id, userId, ended, now, mapDef, rulerId)
	return if context and context.holder then context else nil
end

-- The land card: at most three buttons, the main one first. `note` says why the main thing can't be done.
export type CardAction = { id: string, icon: string, text: string, gold: boolean?, off: boolean? }
function Resolver.CardActions(context: any): ({ CardAction }, string?)
	local list: { CardAction } = {}
	local note: string? = nil
	local has: { [string]: any } = {}
	for _, action in context.actions do has[action.id] = action end
	local function add(id: string, icon: string, text: string, gold: boolean?, off: boolean?)
		if #list < 3 then table.insert(list, { id = id, icon = icon, text = text, gold = gold, off = off }) end
	end
	local me, holder = context.me, context.holder
	local ended = context.warReason == "Match ended"
	local mine = me ~= nil and holder ~= nil and holder.rulerId == me.rulerId
	local sameRealm = me ~= nil and holder ~= nil and (holder.rootRulerId or holder.rulerId) == (me.rootRulerId or me.rulerId)
	if has.Battle then add("Battle", "Attack", "Battle", true) end
	if mine and not ended then
		if context.presence == "You are here" then
			add("Build", "Build", "Build", not has.Battle)
			add("Military", "Recruit", "Recruit", not has.Battle)
		elseif has.Go then add("Go", "Go", "Go there", not has.Battle) end
		if has.Lord and context.lordReason == nil then add("HandOver", "Flag", "Hand over") end
		return list, nil
	end
	local attack = if has.Naval and not has.War then "Naval" elseif has.Betrayal then "Betrayal" elseif has.War then "War" else nil
	if context.hidden then
		if has.Battle then return list, nil end
		if context.probed and (has.War or has.Naval) then add(if has.War then "War" else "Naval", if has.War then "Attack" else "Sail", "Attack", true) end
		return list, nil
	end
	if has.Go then add("Go", "Go", "Go there", not has.Battle) end
	if has.Buy then add("Buy", if context.purchase.takeBack then "Back" else "Coin", has.Buy.label:gsub(" land$", ""), false, not has.Buy.ready) end
	if has.Buy and not has.Buy.ready then note = context.purchase.reason end
	if attack and not has.Battle then add(attack, if attack == "Naval" then "Sail" elseif attack == "Betrayal" then "Betray" else "Attack", "Attack", #list == 0)
	elseif not has.Battle and not sameRealm and not ended and me and not has.Go then
		add("None", "Attack", "Attack", false, true)
		note = Resolver.PlainReason(if context.warReason == "No border with your own territorial domain" then context.navalReason or context.warReason else context.warReason or "Loading…")
	end
	if holder then add("Ruler", "People", "Ruler") end
	return list, note
end

-- Plain wording for the map caption; unlisted reasons already read naturally.
local SELECTION_REASONS = {
	["Post-war cooldown"] = "A battle just ended here. Wait a moment before attacking again.",
	["No border with your own territorial domain"] = "Out of reach. Attack land next to yours or across open water.",
	["Target belongs to your realm"] = "You can't attack your own realm.",
	["Province is already contested"] = "Another battle is already happening here.",
	["Non-Aggression Pact blocks war"] = "A Non-Aggression Pact blocks attacks here.",
	["Alliance blocks war"] = "You're allied, so you can't attack here.",
	["Waiting for authoritative state"] = "Loading…",
	["Waiting for militia state"] = "Loading…",
	["Waiting for your liege permissions"] = "Loading…",
	["Land access takes priority"] = "You share a border. Attack by land instead.",
	["No personally owned coast with a clear water route"] = "Out of reach. Attack land next to yours, or across open water.",
	["Denied by your direct liege; stronger-subject autonomy unavailable"] = "Your liege hasn't allowed you to start wars.",
}

function Resolver.PlainReason(reason: string): string
	return SELECTION_REASONS[reason] or reason
end

-- Player-facing wording for a relation; `context.relation` itself stays the stable rule label.
local SHORT_RELATIONS: { [string]: string } = {
	["Your personal holding"] = "Yours",
	["Your direct subject"] = "Your vassal",
	["Your greater realm"] = "Your realm",
	["Unrelated ruler"] = "No ties",
	["Current enemy"] = "Enemy",
}
function Resolver.ShortRelation(relation: string): string
	return SHORT_RELATIONS[relation] or relation
end

-- Who holds it and what they are to you, on one line. Ties are named only when there are any.
function Resolver.HolderText(context: any): string
	local holder, relation = context.holder, context.relation
	if context.hidden then return "Out of sight" .. (if context.region then " · " .. context.region.definition.displayName else "") end
	local text = if not holder or (context.me and holder.rulerId == context.me.rulerId) then Resolver.ShortRelation(relation)
		elseif relation == "Unrelated ruler" or relation == "AI ruler" or relation == "Public realm" then holder.displayName
		else holder.displayName .. " · " .. Resolver.ShortRelation(relation)
	return if context.presence then text .. " · " .. context.presence else text
end

-- The one action most players open this province for, if there is one.
local MAIN_ACTIONS = { "Battle", "War", "Naval", "Go", "Build" }
function Resolver.MainAction(actions: { any }): string?
	for _, id in MAIN_ACTIONS do
		for _, action in actions do if action.id == id then return id end end
	end
	return nil
end

-- For `context.region` or `context.island`.
function Resolver.PlaceText(context: any, place: any): string?
	if not place then return nil end
	local name, holder = place.definition.displayName, place.holder
	if holder and context.me and holder.rulerId == context.me.rulerId then return "You hold all of " .. name end
	if holder then return name .. ": held by " .. holder.displayName end
	return string.format("%s: you hold %d of %d", name, place.count, #place.definition.provinces)
end

-- Public identity and a predicted action reason, never additional war intelligence.
function Resolver.SelectionText(context: any): string
	local holder, root = context.holder, context.root
	local mine = holder and context.me and holder.rulerId == context.me.rulerId
	local subject = holder and root and holder.rulerId ~= root.rulerId
	local region = Resolver.PlaceText(context, context.region)
	local lines = { context.definition.displayName .. " · " .. (if holder and not mine then "Ruled by " else "") .. Resolver.HolderText(context) .. (if region then " · " .. region else "") }
	local ownRealm = context.me and root and root.rulerId == (context.me.rootRulerId or context.me.rulerId)
	if subject and not mine and not ownRealm then
		table.insert(lines, "Part of " .. root.displayName .. "'s realm, which helps defend it.")
	end
	-- Say nothing when the province menu already shows it.
	local note = if context.warReason == "Match ended" then "The match is over. You can still look around."
		elseif context.helping then context.helping
		elseif context.war then "Your realm is fighting here. The province only changes hands when the battle ends."
		elseif context.canBetray then "You can betray your liege here. You'll see the cost first."
		elseif context.canNaval and not context.canDeclare then "You can attack by sea."
		elseif context.canDeclare then nil
		elseif mine then (if context.presence then nil else "Go here to build or recruit.")
		elseif ownRealm then nil
		else SELECTION_REASONS[context.warReason] or context.warReason or "Loading…"
	if note then table.insert(lines, note) end
	if holder and context.me and not mine and not ownRealm and not context.diplomacyAllowed and context.warReason ~= "Match ended" then
		table.insert(lines, if string.find(context.diplomacyReason, "Denied by your direct liege", 1, true)
			then "Your liege hasn't allowed you to make treaties." else "Diplomacy: " .. context.diplomacyReason)
	end
	return table.concat(lines, "\n")
end
return Resolver
