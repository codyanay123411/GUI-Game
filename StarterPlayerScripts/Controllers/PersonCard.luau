--!strict
-- Everything about one ruler: who they are to you, and only what you can do with them now. Opens from their land, their
-- badge on the map, the People list and a chat. The server checks every request; this only asks.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local Catalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local DiplomacyConfig = require(ReplicatedStorage.Shared.Config.DiplomacyConfig)
local LordConfig = require(ReplicatedStorage.Shared.Config.LordConfig)
local LandPurchasePolicy = require(ReplicatedStorage.Shared.Util.LandPurchasePolicy)
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local Resolver = require(ReplicatedStorage.Shared.Util.ContextActionResolver)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Communications = require(script.Parent.CommunicationsController)
local ArmyStatus = require(script.Parent.ArmyStatus)
local Card = require(script.Parent.ScreenCard)
local Map = require(script.Parent.TerritoryMapController)
local State = require(script.Parent.MapContextState)
local Strategy = require(script.Parent.StrategyPresentationController)
local Person = {}
local started = false
-- A second press this soon after the first means yes.
local SURE = 4
-- An answer that never came is asked for again after this long.
local GIVE_UP = 8

local player = Players.LocalPlayer
local card: any
local shown: string? = nil
-- What was pressed once and waits for the second press.
local sure: string?, sureToken = nil, 0
local busy: { kind: string, id: any, token: number }? = nil
local message = ""
local sequence = 0
-- What sits beside the main buttons: what a lord spends on.
local orders = false

local function gui(): any return (player :: any).PlayerGui.HierarchyPrototypeGui end
local function send(remote: string, ...: any) MatchIntent.Send(ReplicatedStorage.Remotes[remote], ...) end
local render: () -> ()

local function resolve(): any
	if not shown then return nil end
	local map = Catalog.Current()
	return Resolver.Person(State, map.territories, shown, player.UserId, gui():GetAttribute("MatchEnded") == true, workspace:GetServerTimeNow(), map)
end
local function landOf(rulerId: string): string?
	for _, row in State.travel.rulers or {} do if row.rulerId == rulerId and (row.provinceId or "") ~= "" then return row.provinceId end end
	for _, t in State.territory.territories or {} do if t.ownerRulerId == rulerId then return t.territoryId end end
	return nil
end
-- One chat with them: their own first, then the ones you share.
local ORDER = { "alliance:", "council:" }
local function channel(context: any): any
	local best, rank = nil, math.huge
	for _, item in context.communication do
		local place = if item.userId then 0 else 3
		for index, prefix in ORDER do if item.contextId and item.contextId:sub(1, #prefix) == prefix then place = index end end
		if place < rank then best, rank = item, place end
	end
	return best
end
local function begin(kind: string, id: any)
	sequence += 1
	local token = sequence
	busy = { kind = kind, id = id, token = token }
	message = ""
	task.delay(GIVE_UP, function()
		if busy and busy.token == token then busy = nil; message = "That took too long. Try again."; render() end
	end)
	return token
end

-- With fog, whether we know all the land of this ruler's realm: ours, and our allies'.
local function knowsAll(context: any): boolean
	if State.territory.fog ~= true then return true end
	return table.find(State.territory.realms or {}, context.holder.rootRulerId or context.holder.rulerId) ~= nil
end

local function facts(context: any): ({ string }, any, any)
	local holder, notes = context.holder, {}
	local lord, subject = nil, nil
	for _, row in State.lords.lords or {} do if row.rulerId == holder.rulerId then lord = row end end
	for _, row in State.permissions.subjects or {} do if row.rulerId == holder.rulerId then subject = row end end
	if message ~= "" then table.insert(notes, message) end
	if lord then
		table.insert(notes, if lord.leavesIn then string.format("Leaving your realm in %ds! Visit or send gold to keep them.", lord.leavesIn) else lord.loyalty .. ". " .. lord.reason)
		table.insert(notes, string.format("%d of %d troops · %g gold · pays you %s a minute", lord.troops, lord.limit, lord.gold, RulerWeight.Text(lord.share)))
		table.insert(notes, lord.plan)
	else
		local own, realm, thirds = 0, 0, 0
		for _, t in State.territory.territories or {} do
			if t.ownerRulerId == holder.rulerId then own += 1 end
			local r = context.rulers[t.ownerRulerId]
			if r and (r.rootRulerId or r.rulerId) == (holder.rootRulerId or holder.rulerId) then realm += 1; thirds += RulerWeight.Thirds(r) end
		end
		local whole = knowsAll(context)
		local line = own .. (if own == 1 then " province" else " provinces") .. (if whole then "" else " in sight")
		if not whole then realm = own; thirds = own * 3 end
		if holder.unknown then line = "Out of sight. Land and rank unknown." end
		-- A vassal's land counts for the ruler at the top, so only that ruler has a realm.
		if realm ~= own and holder.liegeId == nil then line ..= " · realm " .. realm end
		if thirds < realm * 3 and holder.liegeId == nil then line ..= " (counts as " .. RulerWeight.Text(RulerWeight.FromThirds(thirds)) .. ")" end
		local liege = context.rulers[holder.liegeId]
		if liege and not holder.unknown then line ..= " · serves " .. liege.displayName end
		table.insert(notes, line)
	end
	if subject then
		local left = (tonumber(subject.boundUntil) or 0) - workspace:GetServerTimeNow()
		if left > 0 then table.insert(notes, "Yours for " .. LandPurchasePolicy.Clock(left) .. ". Then they may break free.") elseif subject.conquered then table.insert(notes, "Beaten by you, so they can always go to war.") end
	end
	for _, item in context.diplomacy do if item.note then table.insert(notes, item.note) end end
	if context.me and not context.diplomacyAllowed and not holder.isLord and context.warReason ~= "Match ended" then table.insert(notes, "Your liege hasn't allowed you to make treaties.") end
	return notes, lord, subject
end

local LOOKS = { OfferAlliance = { "Alliance", "Alliance" }, OfferNAP = { "Scroll", "Peace" }, BreakAlliance = { "Betray", "Break alliance" }, BreakNAP = { "Betray", "Break peace" }, Offer = { "Kneel", "Serve" } }

render = function()
	local context = resolve()
	if not context then Person.Hide(); return end
	local holder = context.holder
	local notes, lord, subject = facts(context)
	local ended = context.warReason == "Match ended"
	local actions: { Card.Action } = {}
	local presses: { [string]: () -> () } = {}
	local function add(id: string, icon: string, text: string, press: () -> (), more: any?)
		local action: any = { id = id, icon = icon, text = text }
		for key, value in more or {} do action[key] = value end
		table.insert(actions, action)
		presses[id] = press
	end
	-- What can't be taken back is asked twice.
	local function twice(id: string, icon: string, text: string, warning: string, press: () -> (), danger: boolean?)
		if sure == id then table.insert(notes, warning) end
		add(id, icon, if sure == id then "Sure?" else text, function()
			if sure == id then sure = nil; press(); render(); return end
			sure = id; sureToken += 1
			local token = sureToken
			render()
			task.delay(SURE, function() if token == sureToken and sure then sure = nil; if shown then render() end end end)
		end, { danger = danger and sure == id, gold = not danger and sure == id })
	end
	if orders and lord and not ended then
		local focus = lord.focus or "Own"
		notes = { "What should they spend on first?" }
		for _, choice in { { "Build", "Build", "Buildings" }, { "Arm", "Shield", "Army" }, { "Own", "Crown", "Their choice" } } do
			add(choice[1], choice[2], choice[3], function() orders = false; send("LordsClientEvent", "Focus", holder.rulerId, choice[1]); render() end, { gold = focus == choice[1] })
		end
	else
		orders = false
		local chat = channel(context)
		if chat then add("Message", "Chat", "Message", function()
			Person.Hide()
			Strategy.OpenSystem("Communications")
			if chat.userId then Communications.OpenDirect(chat.userId) else Communications.OpenContext(chat.contextId) end
		end) end
		if lord and not ended then
			local price, gold = LordConfig.Loyalty.GiftGold, tonumber(State.economy.gold) or 0
			local ready = lord.giftReady and gold >= price and busy == nil
			if not lord.giftReady then table.insert(notes, "Gift sent. Wait a minute before the next.") elseif gold < price then table.insert(notes, string.format("A gift costs %d gold.", price)) end
			add("Gift", "Gift", "Gift " .. price, function()
				if busy then return end
				send("LordsClientEvent", "Gift", holder.rulerId, begin("Gift", nil)); render()
			end, { off = not ready, gold = ready and lord.leavesIn ~= nil })
			add("Orders", "Scroll", "Orders", function() orders = true; render() end)
		end
		for _, item in context.diplomacy do
			if not item.action then continue end
			local look = LOOKS[item.action]
			local function ask()
				local latest = resolve()
				for _, valid in if latest then latest.diplomacy else {} do
					if valid.action == item.action and valid.target == item.target and valid.system == item.system then send(valid.system .. "ClientEvent", valid.action, valid.target); return end
				end
			end
			if item.action:sub(1, 5) == "Break" then
				twice(item.action, look[1], look[2], "It holds for " .. LandPurchasePolicy.Clock(DiplomacyConfig.BreakNoticeSeconds) .. " more, then ends.", ask, true)
			elseif item.action == "Offer" then
				twice(item.action, look[1], look[2], "You offer to become their vassal.", ask)
			else add(item.action, look[1], look[2], ask) end
		end
		if subject and not holder.isLord and not ended and not State.permissions.frozen then
			for _, kind in { "War", "Diplomacy" } do
				local always = (kind == "War" and subject.conquered == true) or State.permissions.shared == true
				local granted = if kind == "War" then subject.warGranted else subject.diplomacyGranted
				local word = if kind == "War" then "Wars" else "Treaties"
				if always then table.insert(notes, word .. ": they decide."); continue end
				add(kind, if kind == "War" then "Attack" else "Scroll", word .. (if granted then ": yes" else ": no"), function()
					if busy then return end
					begin("Permission", holder.rulerId)
					send("PermissionsClientEvent", "Set", holder.rulerId, kind, not granted, subject.revision)
				end, { gold = granted })
			end
		end
		local place = landOf(holder.rulerId)
		-- From the war room there is no map to move.
		if place and gui():GetAttribute("InRoom") ~= true then add("Find", "Find", "Find", function() Map.Focus(place) end) end
	end
	card.Show({
		title = RankRules.FullName(holder), sub = if context.relation == "Unrelated ruler" or context.relation == "AI ruler" then "" else Resolver.ShortRelation(context.relation),
		color = Map.ColorOf(holder.rulerId), notes = notes, actions = actions, close = Person.Hide,
		press = function(id) local press = presses[id]; if press then press() end end,
	})
end

function Person.Show(rulerId: string)
	if shown ~= rulerId then sure = nil; orders = false; message = "" end
	shown = rulerId
	ArmyStatus.Hide()
	Strategy.OpenSystem("Map")
	render()
end
function Person.Hide() shown = nil; sure = nil; orders = false; card.Hide() end
function Person.IsOpen(): boolean return shown ~= nil end

function Person.Start(screen: ScreenGui)
	if started then return end
	started = true
	card = Card.New(screen, "PersonCard")
	State.Changed.Event:Connect(function(_, kind) if shown and kind == "State" then render() end end)
	task.spawn(function() while task.wait(1) do if shown then render() end end end)
	MatchIntent.OnChanged(function() busy = nil; if shown then Person.Hide() end end)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local function result(remote: string, kind: string, mine: (any) -> boolean)
		MatchIntent.ConnectPush(remotes:WaitForChild(remote) :: RemoteEvent, function(got, payload)
			if got ~= kind or not busy then return end
			local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
			if not ok or typeof(data) ~= "table" or not mine(data) then return end
			busy = nil
			message = if data.accepted then "" else tostring(data.message or "")
			if shown then render() end
		end)
	end
	result("LordsServerEvent", "GiftResult", function(data) return busy ~= nil and busy.kind == "Gift" and data.requestId == busy.token end)
	result("PermissionsServerEvent", "PermissionResult", function(data) return busy ~= nil and busy.kind == "Permission" and data.subject == busy.id end)
end

return Person
