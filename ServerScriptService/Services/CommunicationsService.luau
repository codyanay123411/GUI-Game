--!strict

-- Player text never passes through these remotes. TextChannel owns delivery.
-- Sole exception: sendTest, between Studio's fake accounts, which Roblox never lets chat.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local HttpService = game:GetService("HttpService")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Diplomacy = require(script.Parent.DiplomacyService)
local Council = require(script.Parent.PoliticalCouncilService)
local AdminConfig = require(script.Parent.AdminConfig)
local Policy = require(script.Parent.CommunicationsPolicy)
local MatchState = require(script.Parent.MatchState)
local Sight = require(script.Parent.SightService)
local Service = {}

type Context = {
	id: string, kind: string, label: string, owner: string?, instanceId: string?,
	left: number?, right: number?, channel: TextChannel?, adding: { [number]: boolean },
	platformBlocked: boolean?,
}
local contexts: { [string]: Context } = {}
local started = false
local push: RemoteEvent
local intent: RemoteEvent
local channels: Instance
local queued = false
local excluded: { [number]: boolean } = {}
local lastIntent: { [number]: number } = {}
local observers: { [number]: boolean } = {} -- Admins who turned observer on; lasts until they leave.
local snapshotValue: StringValue

local function world(): any
	if MatchState.IsWaiting() then
		-- Nobody rules anything yet, so everyone is simply a guest with a name.
		local guests = {}
		for _, player in MatchState.GetConnectedPlayers() do
			table.insert(guests, { rulerId = "Guest_" .. player.UserId, rootRulerId = "Guest_" .. player.UserId, liegeId = "", vassalIds = {},
				userId = player.UserId, hasUser = true, independent = true, displayName = player.DisplayName, titleName = "" })
		end
		return Policy.World(guests, {}, function() return {} end, Territory.AreAdjacent)
	end
	return Policy.World(Hierarchy.GetSnapshot().rulers, Diplomacy.GetSnapshot().agreements,
		Territory.GetOwnedTerritoryIds, Territory.AreAdjacent)
end

local function observer(player: Player): boolean
	return observers[player.UserId] == true and not excluded[player.UserId] and AdminConfig.IsGameTester(player.UserId)
end

local function eligible(w: any, context: Context, player: Player): boolean
	return not excluded[player.UserId] and Policy.Member(w, context, w.users[player.UserId])
end

-- Who is speaking, in the map's own colors. The badge depends on who reads it. Someone the reader has never seen is only a name.
local function speaker(w: any, sender: any, badgeFor: (onCouncil: boolean) -> (string?, string?), reader: any?): any
	if reader and not Sight.Knows(reader.rulerId, sender.rulerId) then return { title = "", name = sender.displayName } end
	local seats = if sender.liegeId ~= "" then Council.GetCouncilMembers(sender.liegeId) else {}
	local badge, badgeText = badgeFor(table.find(seats, sender.rulerId) ~= nil)
	return {
		title = sender.titleName, name = sender.displayName, badge = badge, badgeText = badgeText,
		color = Territory.GetColorIndex(sender.rulerId), realmColor = Territory.GetColorIndex(sender.rootRulerId),
	}
end

-- For admin logs: which chat it was, and the sender without any "you" or "yours".
local function observed(w: any, context: Context, from: Player): (string, any)
	local sender = w.users[from.UserId]
	local other = if context.kind == "direct"
		then w.users[if sender.userId == context.left then context.right else context.left] else nil
	local who = speaker(w, sender, function(onCouncil) return Policy.Standing(w, context, sender, onCouncil) end)
	-- Moderators need the account, which can differ from the name players see.
	if who.name ~= from.Name then who.account = from.Name end
	return "[" .. (if other then "Direct: " .. other.displayName else (string.gsub(context.label, " — ", ": ", 1))) .. "]", who
end

-- Nil when this recipient may not see the message. Never yields or uses cached membership.
local function identityFor(context: Context, from: Player, to: Player, messageId: string): any
	local w = world()
	local ordinary = Policy.Deliver(w, context, from.UserId, to.UserId, false)
	local observing = observer(to) and Policy.Deliver(w, context, from.UserId, to.UserId, true)
	if not ordinary and not observing then return nil end
	local sender, reader = w.users[from.UserId], w.users[to.UserId]
	local chat, observedSpeaker
	if observing then chat, observedSpeaker = observed(w, context, from) end
	return {
		messageId = messageId, contextId = context.id, kind = context.kind,
		label = context.label, ordinary = ordinary, observing = observing,
		speaker = if ordinary then speaker(w, sender, function(onCouncil) return Policy.Badge(w, sender, reader, onCouncil), nil end, reader) else nil,
		observedChat = chat, observedSpeaker = observedSpeaker,
	}
end

-- Studio gives Local Server clients negative UserIds; real accounts never have them.
local function testAccount(player: Player): boolean
	return RunService:IsStudio() and player.UserId < 0
end

local function sendTest(player: Player, data: any): (boolean, string)
	if not testAccount(player) or typeof(data) ~= "table" or typeof(data.text) ~= "string"
		or typeof(data.contextId) ~= "string" then
		return false, "Unsupported Communications intent."
	end
	local length = utf8.len(data.text)
	if not length or length < 1 or length > 200 then return false, "Keep messages under 200 characters." end
	local context = contexts[data.contextId]
	if not context or not eligible(world(), context, player) then return false, "This chat is closed." end
	local messageId = "test:" .. HttpService:GenerateGUID(false)
	for _, target in Players:GetPlayers() do
		if not testAccount(target) or excluded[target.UserId] then continue end
		local meta = identityFor(context, player, target, messageId)
		if meta then
			meta.text, meta.userId = data.text, player.UserId
			MatchState.Send(push, target, "TestMessage", meta)
		end
	end
	return true, messageId
end

local function canDeliver(context: Context, message: TextChatMessage, target: TextSource): boolean
	if contexts[context.id] ~= context then return false end
	local source = message.TextSource
	if not source or not source.CanSend or not context.channel or source.Parent ~= context.channel then
		return false
	end
	local from, to = Players:GetPlayerByUserId(source.UserId), Players:GetPlayerByUserId(target.UserId)
	if not from or not to or excluded[from.UserId] or excluded[to.UserId] then
		return false
	end
	-- No yielding permission calls or cached membership in this callback.
	local meta = identityFor(context, from, to, message.MessageId)
	if not meta then return false end
	-- Labels alone cannot display text: client joins this envelope to native Success receipt.
	MatchState.Send(push, to, "Identity", meta)
	return true
end

local function create(id: string, kind: string, label: string, fields: any?): Context
	local existing = contexts[id]
	if existing then
		return existing
	end
	local context: Context = {
		id = id, kind = kind, label = label, adding = {},
		owner = fields and fields.owner, instanceId = fields and fields.instanceId,
		left = fields and fields.left, right = fields and fields.right,
	}
	local channel = Instance.new("TextChannel")
	-- Everyone can see that this exists, so its name says nothing about who is in it.
	channel.Name = "Chat_" .. HttpService:GenerateGUID(false)
	channel:SetAttribute("GameChat", true)
	channel:SetAttribute("MatchGeneration", MatchState.GetGeneration())
	channel.Parent = channels
	context.channel = channel
	contexts[id] = context
	channel.ShouldDeliverCallback = function(message, target)
		return canDeliver(context, message, target)
	end
	return context
end

local function stateFor(player: Player, w: any): any
	local rows, contacts = {}, {}
	local me = w.users[player.UserId]
	for _, context in contexts do
		if eligible(w, context, player) then
			local label, whose = Policy.Label(w, context, me)
			table.insert(rows, { id = context.id, kind = context.kind, label = label,
				color = if whose then Territory.GetColorIndex(whose) else nil,
				channelName = context.channel and context.channel.Name or "", canSend = true,
				platformBlocked = context.platformBlocked == true })
		end
	end
	for _, other in Players:GetPlayers() do
		local ruler = w.users[other.UserId]
		if other ~= player and not excluded[other.UserId] and Policy.Direct(w, me, ruler) then
			local known = Sight.Knows(me.rulerId, ruler.rulerId)
			table.insert(contacts, { userId = other.UserId, name = ruler.displayName, title = if known then ruler.titleName else "",
				color = if known then Territory.GetColorIndex(ruler.rulerId) else nil })
		end
	end
	table.sort(rows, function(a, b) return a.id < b.id end)
	table.sort(contacts, function(a, b) return a.name < b.name end)
	return { contexts = rows, contacts = contacts, testChat = testAccount(player) }
end

local function sync()
	local w = world()
	if MatchState.IsWaiting() then create("diplomatic", "waiting", "Waiting room")
	else create("diplomatic", "diplomatic", "Diplomatic") end
	for _, ruler in w.rulers do
		local hasPlayerVassal = false
		for _, id in ruler.vassalIds do if w.rulers[id] and not w.rulers[id].isAI then hasPlayerVassal = true end end
		if hasPlayerVassal then
			create("council:" .. ruler.rulerId, "council", "Council — " .. ruler.displayName, { owner = ruler.rulerId })
		end
	end
	for _, agreement in w.agreements do
		if agreement.alliance and agreement.allianceInstanceId ~= "" then
			local a, b = w.rulers[agreement.leftRulerId], w.rulers[agreement.rightRulerId]
			if a and b then
				create("alliance:" .. agreement.allianceInstanceId, "alliance", "Allies — " .. a.displayName .. " ↔ " .. b.displayName,
					{ instanceId = agreement.allianceInstanceId })
			end
		end
	end
	for _, context in contexts do
		local channel = context.channel
		if not channel then continue end
		-- Roblox shows every device who is in a channel, which would tell who is allied. So everyone is in every council and
		-- alliance channel, and canDeliver alone decides who gets a message. Only a Direct chat can't be hidden like that.
		local open = context.kind ~= "direct"
		local wanted: { [number]: boolean } = {}
		for _, player in Players:GetPlayers() do
			if not excluded[player.UserId] and (open or eligible(w, context, player) or observer(player)) then wanted[player.UserId] = true end
		end
		local present: { [number]: boolean } = {}
		for _, source in channel:GetChildren() do
			if source:IsA("TextSource") then
				local player = Players:GetPlayerByUserId(source.UserId)
				if not wanted[source.UserId] or not player then
					source.CanSend = false
					source:Destroy() -- History is local; retained recipients are not history.
				else
					source.CanSend = open or eligible(w, context, player)
					present[source.UserId] = true
				end
			end
		end
		for userId in wanted do
			if present[userId] or context.adding[userId] then continue end
			context.adding[userId] = true
			task.spawn(function()
				local ok, source = pcall(function() return channel:AddUserAsync(userId) end)
				context.adding[userId] = nil
				if ok and source and source:IsA("TextSource") then
					local player = Players:GetPlayerByUserId(userId)
					local fresh = world()
					if contexts[context.id] ~= context or not player or not (open or eligible(fresh, context, player) or observer(player)) then
						source:Destroy()
					else
						source.CanSend = open or eligible(fresh, context, player)
					end
				elseif not ok then
					warn("[Communications] native membership denied:", userId, tostring(source))
				end
			end)
		end
	end
	for _, player in Players:GetPlayers() do
		if not excluded[player.UserId] then MatchState.Send(push, player, "State", stateFor(player, w)) end
	end
	if snapshotValue then snapshotValue.Value = HttpService:JSONEncode(Service.DebugInspect()) end
end

local function queueSync()
	if queued then return end
	queued = true
	local generation = MatchState.GetGeneration()
	task.defer(function() if generation ~= MatchState.GetGeneration() then return end; queued = false; sync() end)
end

-- Roblox silently drops Direct messages between accounts it does not let chat.
-- This only explains that outcome to the pair; the native channel still decides delivery.
local function checkPlatform(context: Context, player: Player, targetId: number)
	if testAccount(player) then return end -- Test chat replaces native delivery here.
	task.spawn(function()
		local ok, allowed = pcall(function()
			return TextChatService:CanUsersDirectChatAsync(player.UserId, { targetId })
		end)
		if not ok or contexts[context.id] ~= context then return end
		local blocked = table.find(allowed, targetId) == nil
		if (context.platformBlocked == true) == blocked then return end
		context.platformBlocked = blocked
		queueSync()
	end)
end

function Service.OpenDirect(player: Player, targetId: any): (boolean, string)
	if typeof(targetId) ~= "number" or targetId % 1 ~= 0 or targetId == player.UserId then
		return false, "Invalid contact."
	end
	local target = Players:GetPlayerByUserId(targetId)
	local w = world()
	if not target or excluded[player.UserId] or excluded[targetId] or not Policy.Direct(w, w.users[player.UserId], w.users[targetId]) then
		return false, "Direct requires a current border."
	end
	local left, right = math.min(player.UserId, targetId), math.max(player.UserId, targetId)
	local id = "direct:" .. left .. ":" .. right
	local context = contexts[id]
	if not context then
		context = create(id, "direct", "Direct — " .. player.Name .. " ↔ " .. target.Name, { left = left, right = right })
		local ok, err = pcall(function() (context.channel :: TextChannel):SetDirectChatRequester(player) end)
		if not ok then
			(context.channel :: TextChannel):Destroy()
			contexts[id] = nil
			return false, "Native Direct unavailable: " .. tostring(err)
		end
	end
	sync()
	MatchState.Send(push, player, "Opened", id)
	checkPlatform(context, player, targetId)
	return true, id
end

-- Admin command only, through AdminBridge. Nil switches to the other state.
function Service.SetObserver(player: Player, on: boolean?): (boolean, string)
	if not AdminConfig.IsGameTester(player.UserId) then return false, "Not a GameTester." end
	local wanted = if on == nil then not observers[player.UserId] else on
	observers[player.UserId] = if wanted then true else nil
	queueSync()
	return true, if wanted then "Observer on. Logs now names the chat for every message." else "Observer off."
end

function Service.DebugInspect(): any
	local w = world()
	local result: any = { implementation = "NativeDeliveryV01", contexts = {} }
	for _, context in contexts do
		local members, sources = {}, {}
		for _, player in Players:GetPlayers() do
			if eligible(w, context, player) then table.insert(members, player.UserId) end
		end
		if context.channel then
			for _, source in context.channel:GetChildren() do
				if source:IsA("TextSource") then table.insert(sources, { userId = source.UserId, canSend = source.CanSend }) end
			end
		end
		table.insert(result.contexts, { id = context.id, kind = context.kind, members = members, sources = sources })
	end
	return result
end

function Service.DebugCanDeliver(id: string, from: number, to: number, asObserver: boolean?): boolean
	local context = contexts[id]
	if not context or excluded[from] or excluded[to] then return false end
	return Policy.Deliver(world(), context, from, to, asObserver == true)
end

function Service.Start()
	if started then return end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	intent = remotes:WaitForChild("CommunicationsClientEvent") :: RemoteEvent
	push = remotes:WaitForChild("CommunicationsServerEvent") :: RemoteEvent
	channels = TextChatService:FindFirstChild("TextChannels") :: Instance
	if not channels then
		channels = Instance.new("Folder")
		channels.Name = "TextChannels"
		channels.Parent = TextChatService
	end
	-- No unrestricted parallel default room, team room, or whisper path.
	for _, child in channels:GetChildren() do
		if child:IsA("TextChannel") then child.ShouldDeliverCallback = function() return false end end
	end
	channels.ChildAdded:Connect(function(child)
		if child:IsA("TextChannel") and not child:GetAttribute("GameChat") then
			child.ShouldDeliverCallback = function() return false end
		end
	end)
	Hierarchy.StateChanged:Connect(queueSync)
	Territory.OwnershipChanged:Connect(queueSync)
	Diplomacy.StateChanged:Connect(queueSync)
	Sight.OnView(function() queueSync() end)
	Players.PlayerAdded:Connect(function(player) excluded[player.UserId] = nil; queueSync() end)
	MatchState.OnAdmission(queueSync)
	Players.PlayerRemoving:Connect(function(player) excluded[player.UserId] = true; lastIntent[player.UserId] = nil; observers[player.UserId] = nil; queueSync() end)
	MatchState.ConnectIntent(intent, function(player, action, arg)
		local now = os.clock()
		if now - (lastIntent[player.UserId] or -math.huge) < 0.15 then return end
		lastIntent[player.UserId] = now
		if action == "Ready" then
			MatchState.Send(push, player, "State", stateFor(player, world()))
		elseif action == "OpenDirect" then
			local ok, message = Service.OpenDirect(player, arg)
			if not ok then MatchState.Send(push, player, "Notice", message) end
		elseif action == "TestMessage" then
			local ok, message = sendTest(player, arg)
			if not ok then MatchState.Send(push, player, "Notice", message) end
		else
			MatchState.Send(push, player, "Notice", "Unsupported Communications intent.")
		end
	end)
	local debugFolder = Instance.new("Folder")
	debugFolder.Name = "CommunicationsDebug"
	debugFolder.Parent = script.Parent.Parent
	snapshotValue = Instance.new("StringValue")
	snapshotValue.Name = "LastSnapshot"
	snapshotValue.Parent = debugFolder
	local invoke = Instance.new("BindableFunction")
	invoke.Name = "Invoke"
	invoke.Parent = debugFolder
	invoke.OnInvoke = function(action, a, b, c)
		if action == "Inspect" then return Service.DebugInspect() end
		if action == "Sync" then sync(); return true end
		if action == "CanDeliver" then return Service.DebugCanDeliver(a, b, c) end
		if action == "OpenDirect" then
			local player = Players:GetPlayerByUserId(a)
			if player then return Service.OpenDirect(player, b) end
		end
		return false, "Unknown debug operation."
	end
	sync()
	print("[Communications] NativeDeliveryV01 started.")
end

function Service.PublishMatch() sync() end

function Service.ResetMatch()
	assert(require(script.Parent.MatchState).IsResetting())
	for _, context in contexts do if context.channel then context.channel:Destroy() end end
	contexts, excluded, lastIntent = {}, {}, {}
	queued = false
end

return Service
