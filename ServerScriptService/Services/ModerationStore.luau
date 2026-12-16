--!strict
-- Durable bounded records; injectable datastore adapter permits isolated policy fixtures.
-- A head's pending event is a recoverable write-ahead record, not an acknowledged success.
local Store = {}
function Store.Create(data: any, clock: () -> number, config: any): any
	local api = {}
	local function update(key, callback) return data:UpdateAsync(key, callback) end
	local function headKey(kind, id) return (if kind == "Report" then "rh/" else "wh/") .. tostring(id) end
	local function reportKey(event) return string.format("r/%010d/%s", 9999999999 - event.at, event.id) end
	local function revision(head) return head.revision or head.count end
	local function removalKey(id, page) return "wr/" .. id .. "/" .. page end
	local function auditKey(id) return "wa/" .. id end
	local function queuedAudit(id)
		if config.OnWarningCommitted then pcall(config.OnWarningCommitted,id) end
	end
	local function complete(key, event)
		if event.kind=="Warning" and not event.revision then
			-- Finish an in-flight warning written by the pre-audit schema without rewriting its identity.
			local head=update(key,function(value)return value end)
			event=table.clone(event);event.revision=revision(head)+1
		end
		if event.kind == "Report" then
			update(reportKey(event), function(old) return old or event end)
		elseif event.kind == "Warning" then
			local page = math.floor((event.sequence - 1) / config.HistoryPageSize)
			update("w/" .. event.target.userId .. "/" .. page, function(old)
				old = old or {};local slot = tostring(event.sequence)
				assert(not old[slot] or old[slot].id == event.id, "Warning sequence conflict")
				old[slot] = event;return old
			end)
		else
			local page = math.floor((event.warning.sequence - 1) / config.HistoryPageSize)
			update(removalKey(event.target.userId,page),function(old)
				old = old or {};local previous = old[event.warning.id]
				assert(not previous or previous.id == event.id,"Warning already removed.")
				old[event.warning.id] = { id=event.id, revision=event.revision };return old
			end)
		end
		if event.kind ~= "Report" then
			-- Immutable evidence is durable BEFORE the active-state commit. Audit() hides pending intents.
			local original = if event.kind == "Warning" then event else event.warning
			update(auditKey(event.id),function(old)
				return old or { id=event.id, action=if event.kind=="Warning" then "added" else "removed",
					warningId=original.id, target=event.target, author=event.author, at=event.at,
					placeId=event.placeId, jobId=event.jobId, revision=event.revision, original=original }
			end)
		end
		local result = update(key, function(head)
			if head.pending and head.pending.id == event.id then
				if event.kind == "Report" then
					head.count=event.sequence;table.insert(head.times,event.at)
				else
					head.activeCount=(head.activeCount or head.count)+(if event.kind=="Warning" then 1 else -1)
					assert(head.activeCount>=0,"Warning count conflict")
					if event.kind=="Warning" then head.count=event.sequence end
					head.revision=event.revision
				end
				head.receipts[event.ticket]={id=event.id,sequence=event.sequence,at=event.at,warningId=if event.warning then event.warning.id else event.id}
				head.pending=nil
			end
			return head
		end)
		if event.kind~="Report" and revision(result)>=event.revision then queuedAudit(event.id) end
		return result
	end
	function api.Append(event: any, guard: () -> boolean, acceptGuard: (() -> boolean)?): any
		local key = headKey(event.kind, if event.kind == "Report" then event.author.userId else event.target.userId)
		for _ = 1, 4 do
			local result = update(key, function(head)
				assert(guard(), "Authorization or request expired")
				head = head or { count = 0, receipts = {}, times = {} }
				local now = clock()
				for id, receipt in head.receipts do if now - receipt.at > config.TicketSeconds + 60 then head.receipts[id] = nil end end
				if head.receipts[event.ticket] or head.pending then return head end
				-- A departed report target blocks new acceptance, not confirmation of a saved receipt.
				assert(not acceptGuard or acceptGuard(), "Target left; select a current player.")
				local receiptCount = 0;for _ in head.receipts do receiptCount += 1 end
				assert(receiptCount < 2048, "Moderation queue busy; retry later")
				if event.kind == "Report" then
					local times = {};for _, at in head.times do if now - at < config.ReportWindow then table.insert(times, at) end end
					head.times = times
					assert(#times < config.ReportWindowLimit and (#times == 0 or now - times[#times] >= config.ReportInterval), "Report rate limit; wait before submitting again")
				end
				local pending = table.clone(event);pending.at = now;pending.sequence = head.count + 1;if event.kind=="Warning" then pending.revision=revision(head)+1 end;head.pending = pending
				return head
			end)
			local receipt = result.receipts[event.ticket]
			if receipt then if event.kind=="Warning" then queuedAudit(receipt.id) end;return receipt end
			if result.pending then
				result = complete(key, result.pending)
				if result.receipts[event.ticket] then return result.receipts[event.ticket] end
			end
		end
		error("Moderation record busy; retry the same request")
	end
	function api.Remove(event: any, guard: () -> boolean): any
		local key="wh/"..event.target.userId
		for _=1,6 do
			local snapshot=update(key,function(head)
				assert(guard(),"Moderation permission changed.")
				return head or {count=0,receipts={},times={}}
			end)
			if snapshot.receipts[event.ticket] then
				queuedAudit(event.id);local receipt=table.clone(snapshot.receipts[event.ticket]);receipt.replayed=true;return receipt
			end
			if snapshot.pending then complete(key,snapshot.pending);continue end
			local page=math.floor((event.warning.sequence-1)/config.HistoryPageSize)
			local originals=data:GetAsync("w/"..event.target.userId.."/"..page) or {}
			local original=originals[tostring(event.warning.sequence)]
			assert(original and original.id==event.warning.id and original.target.userId==event.target.userId and original.sequence<=snapshot.count,"Warning not found. Refresh history.")
			-- Fresh atomic read, then CAS against the target head: cached/stale reads cannot double-remove.
			local removed=update(removalKey(event.target.userId,page),function(old)return old or {}end)
			local basis=revision(snapshot)
			local result=update(key,function(head)
				assert(guard(),"Moderation permission changed.")
				if head.pending or revision(head)~=basis then return head end
				if removed[original.id] and removed[original.id].revision<=basis then return head end
				local pending=table.clone(event);pending.warning=original;pending.at=clock();pending.revision=basis+1
				head.pending=pending;return head
			end)
			if result.pending then
				result=complete(key,result.pending)
				if result.receipts[event.ticket] then return result.receipts[event.ticket] end
			elseif revision(result)==basis and removed[original.id] and removed[original.id].revision<=basis then
				return { alreadyRemoved=true, warningId=original.id }
			end
		end
		error("Warning is busy; retry the same removal.")
	end
	function api.RemoveReport(event: any, guard: () -> boolean): any
		local key = reportKey(event.report)
		assert(guard(), "Moderation permission changed.")
		-- The index is an intent only. Audit() exposes it only after the atomic report commit.
		update("ra/"..event.id, function(old) return old or {key=key} end)
		local replayed=false
		local result = update(key, function(original)
			assert(guard(), "Moderation permission changed.")
			assert(original and original.id==event.report.id and original.target.userId==event.target.userId, "Report not found. Refresh Reports.")
			replayed=original.removal~=nil
			if original.removal then return original end
			local saved = table.clone(original)
			local evidence = table.clone(original)
			saved.removal = {id=event.id, action="removed", kind="ReportRemoval", reportId=original.id,
				target=original.target, author=event.author, at=event.at, placeId=event.placeId, jobId=event.jobId, original=evidence}
			return saved
		end)
		local same = result.removal.id==event.id
		if same then queuedAudit(event.id) end
		return {id=if same then event.id else nil, alreadyRemoved=not same, replayed=same and replayed, reportId=result.id}
	end
	function api.Audit(id: string): any
		local index=data:GetAsync("ra/"..id)
		if index then
			local report=data:GetAsync(index.key)
			return if report and report.removal and report.removal.id==id then report.removal else nil
		end
		local row=data:GetAsync(auditKey(id));if not row then return nil end
		local head=data:GetAsync("wh/"..row.target.userId)
		return if head and revision(head)>=row.revision then row else nil
	end
	function api.WarningCount(userId: number): number
		local head = data:GetAsync("wh/" .. userId)
		return if head then head.activeCount or head.count else 0
	end
	function api.Profile(userId: number): any
		local row = data:GetAsync("u/" .. userId)
		if not row then return nil end
		row.warningCount = api.WarningCount(userId)
		return row
	end
	function api.Identity(userId: number): any
		local row = data:GetAsync("u/" .. userId)
		return if row then { userId = row.userId, username = row.username, displayName = row.displayName } else nil
	end
	function api.Observe(identity: any)
		update("u/" .. identity.userId, function(old)
			return { userId = identity.userId, username = identity.username, displayName = identity.displayName,
				firstSeen = if old then old.firstSeen else clock(), lastSeen = clock() }
		end)
		-- Suffix keys make Members-style literal substring search a bounded prefix listing.
		-- Index writes are eventual; canonical profile revalidation removes stale renamed matches.
		local seen = {}
		for _, name in { identity.username, identity.displayName } do
			local lower = string.lower(name)
			for pos in utf8.codes(lower) do
				local suffix = string.sub(lower, pos)
				-- Hex avoids delimiters/control bytes and keeps keys within Roblox's 50-character limit.
				local hex = suffix:gsub(".", function(c) return string.format("%02x", string.byte(c)) end)
				if #hex > 28 then hex = string.sub(hex, 1, 28) end
				local key = "s/" .. hex .. "/" .. identity.userId
				if not seen[key] then seen[key] = true;if config.IndexPause then config.IndexPause() end;update(key, function() return identity.userId end) end
			end
		end
	end
	function api.List(kind: string, query: string, cursor: string?): any
		local people = kind == "Players" or kind == "Targets"
		local profile = if kind == "Targets" then api.Identity else api.Profile
		if people and query:match("^%d+$") then
			local row = profile(tonumber(query));return { rows = if row then { row } else {} }
		end
		local prefix = if kind == "Reports" then "r/" else "u/"
		if people and query ~= "" then
			local hex = string.lower(query):gsub(".", function(c) return string.format("%02x", string.byte(c)) end)
			prefix = "s/" .. string.sub(hex, 1, 28)
		end
		if config.BeforeList then config.BeforeList() end
		local pages = data:ListKeysAsync(prefix, config.PageSize, cursor or "", true)
		local rows, seen = {}, {}
		for _, entry in pages:GetCurrentPage() do
			local value = data:GetAsync(entry.KeyName)
			if kind == "Reports" then if value and not value.removal then table.insert(rows, value) end
			else
				local id = if typeof(value) == "table" then value.userId else value
				if id and not seen[id] then
					seen[id] = true;local row = profile(id)
					if row and (query == "" or string.find(string.lower(row.username), query, 1, true) or string.find(string.lower(row.displayName), query, 1, true)) then table.insert(rows, row) end
				end
			end
		end
		-- ListKeys' reverse-time key order is the continuation order. Do not re-sort
		-- individual batches (especially equal timestamps) into a different order.
		return { rows = rows, cursor = if pages.IsFinished then nil else pages.Cursor }
	end
	function api.History(userId: number, page: number): any
		local head = data:GetAsync("wh/" .. userId)
		local count = if head then head.count else 0
		local rows = {};local values = data:GetAsync("w/" .. userId .. "/" .. page) or {}
		local removed=data:GetAsync(removalKey(userId,page)) or {}
		for _, event in values do
			local marker=removed[event.id]
			if event.sequence<=count and not(marker and head and marker.revision<=revision(head))then table.insert(rows,event)end
		end
		table.sort(rows, function(a,b) return a.sequence < b.sequence end)
		local active=if head then head.activeCount or count else 0
		return { rows = rows, total = active, nextPage = if active>0 and (page + 1) * config.HistoryPageSize < count then page + 1 else nil }
	end
	function api.GetSettings() return data:GetAsync("settings") end
	function api.SetSettings(permission: string, role: string, guard)
		return update("settings", function(old) assert(guard(), "Settings permission changed");old = old or table.clone(config.Permissions);old[permission] = role;return old end)
	end
	return api
end
return Store
