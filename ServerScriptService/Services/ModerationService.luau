--!strict
-- Project moderation authority, independent of ruler identity, elimination and match reset.
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Messaging = game:GetService("MessagingService")
local Config = require(script.Parent.ModerationConfig)
local Store = require(script.Parent.ModerationStore)
local data = game:GetService("DataStoreService"):GetDataStore(Config.StoreName)
local storeConfig = table.clone(Config);storeConfig.IndexPause = function()
	local service=game:GetService("DataStoreService")
	local deadline=os.clock()+12
	while service:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardWrite)<3 do
		assert(os.clock()<deadline,"Directory indexing budget unavailable")
		task.wait(1)
	end
	task.wait(.2)
end
storeConfig.BeforeList = function()
	local service = game:GetService("DataStoreService")
	-- Worst-case directory batch reads index value + canonical profile + warning head.
	assert(service:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardList)>0 and service:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.StandardRead)>=Config.PageSize*3+2,"Moderation search busy; retry shortly.")
end
local auditQueue, loggedAudits, removalTickets = {}, {}, {}
local function queueAudit(id)
	if auditQueue[id] or loggedAudits[id] then return end
	local count=0;for _ in auditQueue do count+=1 end
	if count>=512 then warn("[Moderation] Native log retry queue full; durable moderation audit remains available.");return end
	auditQueue[id]=true
end
storeConfig.OnWarningCommitted=queueAudit
local storage = Store.Create(data, os.time, storeConfig)
local Service = {}
local kohl: any = nil
local started = false
local permissions = table.clone(Config.Permissions)
local loaded = false
local verification = false
local filterReason = function(text, userId)
	return TextService:FilterStringAsync(text,userId,Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
end
local tickets: { [Player]: any } = {}
local busy: { [Player]: boolean } = {}
local requests: { [Player]: number } = {}
local lookupRequests: { [Player]: number } = {}
local cursors: { [Player]: any } = {}
local notices: { [string]: number } = {}
local recentTargets: { [number]: any } = {}
local function identity(player: Player): any
	return { userId = player.UserId, username = player.Name, displayName = player.DisplayName }
end
local function rememberTarget(row)
	local now = os.time()
	if recentTargets[row.userId] then
		recentTargets[row.userId] = { value = { userId = row.userId, username = row.username, displayName = row.displayName }, expires = now + Config.TicketSeconds }
		return
	end
	for id, entry in recentTargets do if entry.expires < now then recentTargets[id] = nil end end
	local count, oldestId, oldest = 0, nil, math.huge
	for id, entry in recentTargets do
		count += 1
		if entry.expires < oldest then oldestId, oldest = id, entry.expires end
	end
	if count >= 512 and not recentTargets[row.userId] then recentTargets[oldestId] = nil end
	recentTargets[row.userId] = { value = { userId = row.userId, username = row.username, displayName = row.displayName }, expires = now + Config.TicketSeconds }
end
local function reportIdentity(userId)
	local player = Players:GetPlayerByUserId(userId)
	if player then local row = identity(player);rememberTarget(row);return row end
	local entry = recentTargets[userId]
	if entry and entry.expires >= os.time() then return table.clone(entry.value) end
	return storage.Identity(userId)
end
local function settingsAccess(player: Player): boolean
	local ok, allowed = pcall(function() return kohl.Auth.hasPermission(player.UserId, "settings") end)
	return player.Parent == Players and ok and allowed == true
end
function Service.Can(player: Player, permission: string): boolean
	if player.Parent ~= Players or not loaded or not kohl or not kohl.IsServer then return false end
	local role = permissions[permission]
	if role == "Everyone" then return permission == "Submit" end
	if role == "Off" then return false end
	local roles = kohl.Data and kohl.Data.roles
	local name = ({Moderator = "mod", Admin = "admin", SuperAdmin = "superadmin"})[role]
	local definition = roles and (roles[name] or (name == "mod" and roles.moderator))
	if not definition or typeof(definition._rank) ~= "number" or definition._rank <= 0 then return false end
	local ok, rank = pcall(kohl.Auth.getRank, player.UserId)
	return ok and typeof(rank) == "number" and rank == rank and rank >= definition._rank
end
function Service.Status(player: Player): any
	return { submit = Service.Can(player,"Submit"), read = Service.Can(player,"Read"), issue = Service.Can(player,"Warn"), remove = Service.Can(player,"RemoveWarn"), removeReport = Service.Can(player,"RemoveReport"),
		settings = kohl ~= nil and settingsAccess(player), permissions = if kohl and settingsAccess(player) then table.clone(permissions) else nil,
		available = loaded, verification = verification, message = if loaded then "" else "Moderation storage/settings unavailable. Retry shortly." }
end
local function push(player, action, payload)
	if kohl and player.Parent == Players then kohl.Remote.StrategyModerationPush:Fire(player,action,payload) end
end
function Service.Open(player: Player)
	-- Even storage failure gets a truthful window; this never grants dashboard access.
	push(player,"Open",Service.Status(player))
end
local function permittedSettings(permission,role)
	return (permission == "Submit" or permission == "Read" or permission == "Warn" or permission == "RemoveWarn" or permission == "RemoveReport")
		and (role == "Off" or role == "Moderator" or role == "Admin" or role == "SuperAdmin" or (permission == "Submit" and role == "Everyone"))
end
local function resolveSettings(saved)
	local resolved=table.clone(Config.Permissions)
	for permission,role in saved or {} do if permittedSettings(permission,role)then resolved[permission]=role end end
	if not saved or not permittedSettings("RemoveWarn",saved.RemoveWarn)then resolved.RemoveWarn=resolved.Warn end
	return resolved
end
local function refreshSettings()
	local ok,saved=pcall(storage.GetSettings)
	if ok then permissions=resolveSettings(saved);loaded=true end
end
local function reasonText(text): (boolean,string)
	if typeof(text) ~= "string" or #text > Config.ReasonBytes then return false,"Reason must be 10–500 characters (maximum 2,000 bytes)." end
	text = text:match("^%s*(.-)%s*$") or ""
	local length = utf8.len(text)
	if not length or length < Config.ReasonMin or length > Config.ReasonMax or text:find("[%z\1-\8\11\12\14-\31]") then return false,"Enter a valid reason of 10–500 characters." end
	return true,text
end
local function publicEvent(event): any
	-- Director ruling 2026-12-20. Author in this server: filter again as them, and withhold on failure.
	-- Author gone: Roblox can't filter as an absent sender, so show the text saved at submission,
	-- which was already filtered then (raw text is never stored). Nothing saved: withhold.
	local reason = "Reason withheld: text filtering unavailable. Retry later."
	local authorId = if typeof(event.author) == "table" then event.author.userId else nil
	if typeof(authorId) == "number" and Players:GetPlayerByUserId(authorId) then
		local ok, filtered = pcall(filterReason, event.reason, authorId)
		if ok and typeof(filtered) == "string" then reason = filtered end
	elseif typeof(event.reason) == "string" and event.reason ~= "" then
		reason = event.reason
	else
		reason = "Reason withheld: no saved text."
	end
	return { id = event.id, at = event.at, kind = event.kind, sequence = event.sequence, author = event.author, target = event.target,
		reason = reason, placeId = event.placeId, jobId = event.jobId }
end
local function announce(event)
	if notices[event.id] then return end
	notices[event.id] = os.time()
	for _, player in Players:GetPlayers() do if Service.Can(player,"Read") then
		push(player,"Notification",{ id = event.id, at = event.at, message = if verification then "Synthetic verification report · mock storage, not a persistent Roblox write." else "A player report was saved. Open Reports to review.", jobId = event.jobId })
	end end
end
local function notifySaved(event)
	if event.kind ~= "Report" then return end
	announce(event)
	if verification then return end -- Never publish synthetic allegations to another server.
	task.spawn(function()
		for attempt = 1,3 do
			local ok = pcall(function() Messaging:PublishAsync(Config.Topic,{ kind = "Report", id = event.id, at = event.at, jobId = event.jobId }) end)
			if ok then return end
			task.wait(attempt * 2)
		end
	end)
end
local function changedReports()
	for _,viewer in Players:GetPlayers()do if Service.Can(viewer,"Read")then push(viewer,"ReportsChanged",{})end end
end
local function changedWarnings(target)
	for _,viewer in Players:GetPlayers()do if Service.Can(viewer,"Read")then push(viewer,"WarningChanged",{target=target})end end
end
local auditDelivering = {}
local function publishAudit(id)
	if not kohl then return end
	if loggedAudits[id] then auditQueue[id]=nil;return end
	local audit=storage.Audit(id);if not audit then return end
	-- Helping another server finish its pending write must not publish a second global Kohl entry.
	if audit.placeId~=game.PlaceId or audit.jobId~=game.JobId then auditQueue[id]=nil;return end
	-- Native log() accepts a finished message; never execute a command or include a reason.
	-- Its inspected implementation queues delivery after returning the native row.
	local isReport = audit.kind=="ReportRemoval"
	local message = (if isReport then ";report " else ";warn ")..audit.target.username.." ["..audit.target.userId.."] "..audit.action
	if isReport then message..=" · Report ["..audit.reportId.."]" end
	local row=kohl.log(message,"COMMAND")
	if not row then return end
	row[3]=audit.at;row[4]=math.abs(audit.author.userId);row[5]=audit.author.username
	row.strategyAuditId=audit.id
	loggedAudits[id]=os.time();auditQueue[id]=nil
	if isReport then changedReports() else changedWarnings(audit.target.userId) end
	if not verification then task.spawn(function()pcall(function()Messaging:PublishAsync(Config.Topic,{kind=if isReport then "ReportsChanged" else "WarningChanged",id=id,target=audit.target.userId})end)end)end
end
local function deliverAudit(id)
	if auditDelivering[id] then return end
	auditDelivering[id]=true
	local ok=pcall(publishAudit,id)
	auditDelivering[id]=nil
	return ok
end
local function removalToken(player,event)
	local isReport=event.kind=="Report"
	if not Service.Can(player,if isReport then "RemoveReport" else "RemoveWarn")then return nil end
	local entries=removalTickets[player]or{};removalTickets[player]=entries
	local count=0;local oldestId,oldest=nil,math.huge
	for id,entry in entries do
		if entry.expires<os.time()then entries[id]=nil
		elseif (entry.event.report or entry.event.warning).id==event.id then return id
		else count+=1;if entry.expires<oldest then oldestId,oldest=id,entry.expires end end
	end
	if count>=128 then entries[oldestId]=nil end
	local id=Http:GenerateGUID(false)
	entries[id]={expires=os.time()+Config.TicketSeconds,event={kind=if isReport then "ReportRemoval" else "WarningRemoval",id=Http:GenerateGUID(false),ticket=id,at=os.time(),
		author=identity(player),target=event.target,warning=if not isReport then event else nil,report=if isReport then event else nil,placeId=game.PlaceId,jobId=game.JobId}}
	return id
end
function Service.RemoveReport(player: Player,payload: any): any
	assert(Service.Can(player,"RemoveReport"),"Moderation permission required.")
	assert(typeof(payload)=="table" and typeof(payload.ticket)=="string","Invalid removal. Refresh Reports.")
	local entry=removalTickets[player]and removalTickets[player][payload.ticket]
	assert(entry and entry.expires>=os.time() and entry.event.kind=="ReportRemoval","Removal expired. Refresh Reports.")
	assert(entry.event.report.id==payload.reportId,"Invalid removal. Refresh Reports.")
	if not entry.submitted then entry.event.at=os.time();entry.submitted=true end
	local result=storage.RemoveReport(entry.event,function()return Service.Can(player,"RemoveReport")and entry.expires>=os.time()end)
	changedReports()
	if not result.alreadyRemoved then queueAudit(result.id);pcall(deliverAudit,result.id) end
	return {accepted=not result.alreadyRemoved,alreadyRemoved=result.alreadyRemoved==true,replayed=result.replayed==true,reportId=payload.reportId,
		message=if result.alreadyRemoved then "Report already removed; no second removal recorded." elseif result.replayed then "Original removal confirmed; no new removal or audit event." else "Report removed. Original and removal preserved in staff audit."}
end
function Service.RemoveWarning(player: Player,payload: any): any
	assert(Service.Can(player,"RemoveWarn"),"Moderation permission required.")
	assert(typeof(payload)=="table" and typeof(payload.ticket)=="string","Invalid removal. Refresh history.")
	local entry=removalTickets[player]and removalTickets[player][payload.ticket]
	assert(entry and entry.expires>=os.time(),"Removal expired. Refresh history.")
	assert(entry.event.kind=="WarningRemoval" and entry.event.warning.id==payload.warningId and entry.event.target.userId==payload.target,"Invalid removal. Refresh history.")
	local result=storage.Remove(entry.event,function()return Service.Can(player,"RemoveWarn")and entry.expires>=os.time()end)
	changedWarnings(entry.event.target.userId)
	if not result.alreadyRemoved then queueAudit(result.id);pcall(deliverAudit,result.id) end
	return {accepted=not result.alreadyRemoved,alreadyRemoved=result.alreadyRemoved==true,replayed=result.replayed==true,warningId=entry.event.warning.id,
		message=if result.alreadyRemoved then "Warning was already removed; history refreshed. No second removal recorded." elseif result.replayed then "Original removal confirmed; no new removal or audit event." elseif verification then "Synthetic warning removal accepted; no Roblox persistent write." else "Warning removed. Original and removal preserved in staff audit."}
end
function Service.IssueWarning(player: Player, ticketId: any): any
	return Service.Submit(player,ticketId,"Warning")
end
function Service.Submit(player: Player, ticketId: any, expectedKind: string): any
	local ticket = tickets[player] and tickets[player][ticketId]
	assert(ticket and ticket.kind == expectedKind and ticket.expires >= os.time(),"Request expired or invalid. Review the log before making a new submission.")
	local permission = if expectedKind == "Report" then "Submit" else "Warn"
	assert(Service.Can(player,permission),"Moderation permission required.")
	local result = storage.Append(ticket.event,function()
		return Service.Can(player,permission) and os.time() <= ticket.expires
	end)
	-- Never treat a publish failure as a failed durable write.
	notifySaved(ticket.event)
	if expectedKind=="Warning"then changedWarnings(ticket.event.target.userId);queueAudit(result.id);pcall(deliverAudit,result.id)end
	return { accepted = true, id = result.id, sequence = result.sequence, message = if verification then "Synthetic verification accepted; no Roblox persistent write occurred." elseif expectedKind == "Report" then "Report saved for staff review. Reports are allegations, not automatic punishment." else "Warning saved. No automatic punishment was applied." }
end
local function page(player, kind, query, token)
	local permission = if kind == "Targets" then "Submit" else "Read"
	assert(Service.Can(player,permission),"Moderation permission required.")
	assert(typeof(query) == "string" and #query <= 80 and utf8.len(query),"Invalid search.")
	query = string.lower(query:match("^%s*(.-)%s*$") or "")
	local cursor = nil
	local continuation = nil
	if token ~= nil then
		assert(typeof(token) == "string","Invalid page token.")
		local entry = cursors[player] and cursors[player][token]
		assert(entry and entry.kind == kind and entry.query == query and entry.expires >= os.time(),"Page expired; search again.")
		-- Replay the same batch after a lost response; never advance twice on retry.
		if entry.result then return entry.result end
		continuation = entry
		cursor = entry.cursor
	end
	local ok, result = pcall(storage.List,kind,query,cursor)
	if not ok and kind ~= "Targets" then error(result) end
	local warning = if not ok then "Historical search unavailable. Current/recent server players remain selectable." else nil
	if not ok then result = { rows = {} } end
	assert(Service.Can(player,permission),"Moderation permission changed.")
	local nextToken = nil
	if result.cursor then
		nextToken = Http:GenerateGUID(false)
		local entries = cursors[player] or {};cursors[player] = entries
		for id,entry in entries do if entry.expires < os.time() then entries[id] = nil end end
		local count, oldestId, oldest = 0, nil, math.huge
		for id,entry in entries do count += 1;if entry.created < oldest then oldest=entry.created;oldestId=id end end
		if count >= 8 and oldestId then entries[oldestId] = nil end
		entries[nextToken] = { kind = kind, query = query, cursor = result.cursor, expires = os.time()+120, created = os.clock() }
	end
	local rows, seen = {}, {}
	local function add(row)
		if seen[row.userId] then return end
		seen[row.userId] = true
		table.insert(rows,{ userId = row.userId, username = row.username, displayName = row.displayName })
	end
	for _,row in result.rows do
		if kind == "Targets" then rememberTarget(row);add(row)
		elseif kind == "Players" then table.insert(rows,row)
		elseif query == "" or string.find(string.lower(row.id .. " " .. row.author.username .. " " .. row.author.userId .. " " .. row.target.username .. " " .. row.target.userId),query,1,true) then
			local visible=publicEvent(row);visible.removalToken=removalToken(player,row);table.insert(rows,visible)
		end
	end
	if kind == "Targets" then
		for _,other in Players:GetPlayers() do rememberTarget(identity(other)) end
		for _,entry in recentTargets do
			local row = entry.value
			if entry.expires >= os.time() and (query == "" and Players:GetPlayerByUserId(row.userId) ~= nil or query ~= "" and (tostring(row.userId) == query or string.find(string.lower(row.username),query,1,true) or string.find(string.lower(row.displayName),query,1,true))) then add(row) end
		end
	end
	assert(Service.Can(player,permission),"Moderation permission changed.")
	local response = { rows = rows, next = nextToken, warning = warning }
	if continuation then continuation.result = response end
	return response
end
local function handle(player, action, payload)
	payload = if typeof(payload) == "table" then payload else {}
	if action == "Status" then return Service.Status(player) end
	if action == "Open" then Service.Open(player);return Service.Status(player) end
	-- The Servers tab. StaffServerService checks staff itself and changes nothing in a match.
	if action == "Servers" then
		local ok,result = require(script.Parent.StaffServerService).List(player)
		return { ok = ok, rows = if ok then result else nil, message = if ok then nil else result }
	elseif action == "JoinServer" then
		local ok,text = require(script.Parent.StaffServerService).Join(player,payload.id)
		return { ok = ok, message = text }
	end
	if action == "Prepare" then
		local kind = payload.kind
		assert(kind == "Report" or kind == "Warning","Invalid record type.")
		assert(Service.Can(player,if kind == "Report" then "Submit" else "Warn"),"Moderation permission required.")
		assert(typeof(payload.target) == "number" and (payload.target > 0 or verification) and payload.target ~= 0 and payload.target % 1 == 0 and math.abs(payload.target) < 9007199254740991,"Select a real player account.")
		local ok,text = reasonText(payload.reason);assert(ok,text)
		local profile = if kind == "Report" then reportIdentity(payload.target) else storage.Profile(payload.target)
		assert(profile,"Player has not been recorded in the directory.")
		profile = { userId = profile.userId, username = profile.username, displayName = profile.displayName }
		local records = tickets[player] or {};tickets[player] = records
		local count = 0;for id,entry in records do if entry.expires < os.time() then records[id] = nil else count += 1 end end
		assert(count < 8,"Too many unfinished requests; retry later.")
		local filtered = filterReason(text,player.UserId)
		assert(Service.Can(player,if kind == "Report" then "Submit" else "Warn"),"Moderation permission changed.")
		local id = Http:GenerateGUID(false)
		records[id] = { kind = kind, expires = os.time()+Config.TicketSeconds,
			event = { schemaVersion = 1, id = Http:GenerateGUID(false), ticket = id, kind = kind, at = os.time(),
				author = identity(player), target = profile, reason = filtered, placeId = game.PlaceId, jobId = game.JobId } }
		return { ticket = id, kind = kind }
	elseif action == "SubmitReport" then return Service.Submit(player,payload.ticket,"Report")
	elseif action == "Warn" then return require(script.Parent.AdminBridge).ExecuteModeration(player,"Warn",payload.ticket)
	elseif action == "RemoveReport" then return require(script.Parent.AdminBridge).ExecuteModeration(player,"RemoveReport",payload)
	elseif action == "RemoveWarn" then return require(script.Parent.AdminBridge).ExecuteModeration(player,"RemoveWarn",payload)
	elseif action == "Audit" then
		assert(Service.Can(player,"Read"),"Staff permission required.")
		assert(typeof(payload.id)=="string" and #payload.id<=80,"Invalid audit ID.")
		local row=storage.Audit(payload.id);assert(row,"Audit record unavailable.")
		row=table.clone(row);row.original=publicEvent(row.original)
		assert(Service.Can(player,"Read"),"Staff permission changed.");return row
	elseif action == "Reports" or action == "Players" then return page(player,action,payload.query or "",payload.cursor)
	elseif action == "ServerWarnings" then
		-- Counts for players here now. One failed read leaves only that player's count unknown.
		assert(Service.Can(player,"Read"),"Staff permission required.")
		local rows = {}
		for _,other in Players:GetPlayers() do
			local ok,count = pcall(storage.WarningCount,other.UserId)
			if ok then table.insert(rows,{ userId = other.UserId, warningCount = count }) end
		end
		assert(Service.Can(player,"Read"),"Staff permission changed.")
		return { rows = rows }
	elseif action == "ReportTargets" then
		assert(os.clock()-(lookupRequests[player] or -math.huge)>=Config.LookupInterval,"Search is busy; wait a moment and retry.")
		lookupRequests[player] = os.clock()
		return page(player,"Targets",payload.query or "",payload.cursor)
	elseif action == "History" then
		assert(Service.Can(player,"Read"),"Staff permission required.")
		assert(typeof(payload.target) == "number" and (payload.target > 0 or verification) and payload.target ~= 0 and payload.target % 1 == 0 and payload.target < 9007199254740991,"Invalid player.")
		assert(typeof(payload.page) == "number" and payload.page >= 0 and payload.page % 1 == 0 and payload.page < 1000000,"Invalid history page.")
		local result = storage.History(payload.target,payload.page)
		assert(Service.Can(player,"Read"),"Staff permission changed.")
		local rows = {};for _,event in result.rows do
			local row=publicEvent(event);row.removalToken=removalToken(player,event);table.insert(rows,row)
		end
		assert(Service.Can(player,"Read"),"Staff permission changed.")
		result.rows = rows;return result
	elseif action == "Setting" then
		assert(settingsAccess(player) and permittedSettings(payload.permission,payload.role),"Settings permission or role invalid.")
		local saved=storage.SetSettings(payload.permission,payload.role,function() return settingsAccess(player) end)
		permissions=resolveSettings(saved);loaded=true
		for _,other in Players:GetPlayers() do push(other,"Status",Service.Status(other)) end
		task.spawn(function() pcall(function() Messaging:PublishAsync(Config.Topic,{ settings = true }) end) end)
		return { message = "Moderation permission saved.", permissions = permissions }
	end
	error("Unsupported moderation request.")
end
function Service.Attach(K)
	if not K.IsServer or K._strategyModerationServer then return end
	K._strategyModerationServer = true;kohl = K
	K.Remote.StrategyModeration:Connect(function(player, requestId, action, payload)
		if typeof(requestId) ~= "string" or #requestId > 80 or typeof(action) ~= "string" or #action > 24 then return end
		if busy[player] or os.clock()-(requests[player] or -math.huge)<.25 then push(player,"Response",{ requestId = requestId, action = action, ok = false, message = "Request busy; retry shortly." });return end
		requests[player] = os.clock();busy[player] = true
		local ok,result = pcall(handle,player,action,payload)
		busy[player] = nil
		-- Never return raw storage/filter exceptions (or player-entered text) to clients.
		local message = nil
		if not ok then
			for _,safe in {"Invalid removal. Refresh Reports.","Removal expired. Refresh Reports.","Report not found. Refresh Reports."}do
				if tostring(result):find(safe,1,true)then message=safe;break end
			end
			local reading = action == "Players" or action == "ServerWarnings" or action == "Reports" or action == "ReportTargets" or action == "History" or action == "Audit"
			message = message or (if reading then "Moderation search or text filtering unavailable. Retry shortly." else "Storage or text filtering unavailable. No save was confirmed. Retry the same submission.")
			for _,safe in {"Invalid removal. Refresh history.","Removal expired. Refresh history.","Warning not found. Refresh history.","Warning is busy; retry the same removal.","Invalid audit ID.","Audit record unavailable.","Search is busy; wait a moment and retry.","Moderation permission required.","Staff permission required.","Select another current player.","Target left; select a current player.","Enter a valid reason of 10–500 characters.","Reason must be 10–500 characters (maximum 2,000 bytes).","Report rate limit; wait before submitting again","Request expired or invalid. Review the log before making a new submission.","Page expired; search again.","Settings permission or role invalid.","Player has not been recorded in the directory.","Too many unfinished requests; retry later.","Invalid search.","Select a real player account.","Invalid player.","Invalid history page.","Moderation search busy; retry shortly.","Moderation permission changed.","Staff permission changed."} do
				if tostring(result):find(safe,1,true) then message = safe;break end
			end
		end
		push(player,"Response",{ requestId = requestId, action = action, ok = ok, result = if ok then result else nil, message = message })
	end)
	local reportDefinition = { name = "report", group = "Utility", description = "Open a player report form. No automatic punishment.", args = {}, run = function(context) Service.Open(context.fromPlayer) end }
	K.Registry.registerCommand(K,reportDefinition)
	local previousAdmission=K.Auth.hasCommand
	K.Auth.hasCommand=function(userId,command)
		local definition=if typeof(command)=="string" then K.Registry.commands[string.lower(command)] else command
		if definition==reportDefinition then
			local player=Players:GetPlayerByUserId(userId)
			return if player and Service.Can(player,"Submit") then 1 else false
		end
		return previousAdmission(userId,command)
	end
	for _,hook in {K.Hook.roleAdded,K.Hook.roleRemoved} do hook:Connect(function() for _,player in Players:GetPlayers() do push(player,"Status",Service.Status(player)) end end) end
end
function Service.Start()
	if started then return end;started = true
	local command = Instance.new("TextChatCommand");command.Name = "StrategyReport";command.PrimaryAlias = "/report";command.Parent = game:GetService("TextChatService")
	command.Triggered:Connect(function(source) local player = Players:GetPlayerByUserId(source.UserId);if player then Service.Open(player) end end)
	Players.PlayerRemoving:Connect(function(player) rememberTarget(identity(player));tickets[player] = nil;requests[player] = nil;lookupRequests[player] = nil;removalTickets[player]=nil;cursors[player] = nil;busy[player] = nil end)
	task.spawn(function()
		while started do
			task.wait(2)
			local count=0;for id in auditQueue do count+=1;pcall(deliverAudit,id);if count>=8 then break end end
		end
	end)
	local queue, queued = {}, {}
	local function observe(player)
		rememberTarget(identity(player))
		if player.UserId <= 0 or queued[player.UserId] then return end -- never persist synthetic accounts
		if #queue >= 512 then warn("[Moderation] Directory observation queue full; join could not be recorded.");return end
		queued[player.UserId] = true;table.insert(queue,{identity = identity(player),attempt = 0})
	end
	Players.PlayerAdded:Connect(observe)
	for _,player in Players:GetPlayers() do observe(player) end
	task.spawn(function()
		while started do
			local entry=table.remove(queue,1)
			if not entry then task.wait(1);continue end
			local ok=pcall(storage.Observe,entry.identity)
			if ok then queued[entry.identity.userId]=nil
			elseif entry.attempt<3 then entry.attempt+=1;table.insert(queue,entry);task.wait(5)
			else queued[entry.identity.userId]=nil;warn("[Moderation] Directory observation incomplete; storage/indexing unavailable.") end
		end
	end)
	task.spawn(function()
		refreshSettings()
		local subscription = nil
		local function subscribe()
			if subscription or verification then return end
			local ok,result = pcall(function() return Messaging:SubscribeAsync(Config.Topic,function(message)
			local row = message.Data
			if typeof(row) ~= "table" then return end
			if row.settings then refreshSettings();return end
			if row.kind=="ReportsChanged"then changedReports();return end
			if row.kind=="WarningChanged" and typeof(row.target)=="number"then changedWarnings(row.target);return end
			if row.kind == "Report" and typeof(row.id) == "string" and #row.id <= 80 and typeof(row.at) == "number" and typeof(row.jobId) == "string" and #row.jobId <= 100 then announce(row) end
			end) end)
			if ok then subscription=result end
		end
		subscribe()
		while started do
			task.wait(30);refreshSettings();subscribe()
			for id,at in notices do if os.time()-at>600 then notices[id] = nil end end
			for id,at in loggedAudits do if os.time()-at>Config.TicketSeconds+60 then loggedAudits[id]=nil end end
			for _,player in Players:GetPlayers() do push(player,"Status",Service.Status(player)) end
		end
	end)
end
-- Server-only Studio diagnostics. No remote/action exposes this; default always uses Roblox services.
-- Returning a restore closure and labeling all responses prevents synthetic persistence claims.
function Service.UseVerificationBackend(backend: any, filter: any): () -> ()
	assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer(), "Studio server only")
	assert(not verification and typeof(backend) == "table" and typeof(filter) == "function", "Invalid verification backend")
	local originalStorage, originalFilter, originalPermissions, originalLoaded = storage, filterReason, permissions, loaded
	storage=backend;filterReason=filter;verification=true;refreshSettings()
	for _,player in Players:GetPlayers() do push(player,"Status",Service.Status(player)) end
	return function()
		storage=originalStorage;filterReason=originalFilter;permissions=originalPermissions;loaded=originalLoaded;verification=false
		tickets={};cursors={};removalTickets={};auditQueue={};loggedAudits={}
		for _,player in Players:GetPlayers() do push(player,"Status",Service.Status(player)) end
	end
end
return Service
