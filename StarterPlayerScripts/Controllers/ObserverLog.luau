--!strict

-- Shows observed chat in the admin panel's Logs tab, on this admin's screen only.
-- Kohl already logs every chat line without saying which chat it was in, so each
-- observed message takes that line's place instead of appearing twice.
local ObserverLog = {}

local MATCH_SECONDS = 15
local K: any = nil
local waiting: { any } = {} -- Our lines whose plain copy has not arrived yet.

-- Roblox can hide words for one reader and not another, with one # per letter.
local function sameText(a: string, b: string): boolean
	if a == b then return true end
	return utf8.len(a) == utf8.len(b) and (string.find(a, "##", 1, true) or string.find(b, "##", 1, true)) ~= nil
end

local function isPlainChat(line: any): boolean
	return not line.observed and line[6] == nil and line[4] ~= nil and K.Logger:decode(line[2]) == "CHAT"
end

local function refresh()
	local dashboard = K.client and K.client.dashboard
	if dashboard and dashboard.Logs then dashboard.Logs:updateList() end
end

-- Rows are one line, so the message comes before the details about its sender.
function ObserverLog.Add(userId: number, name: string, chat: string, text: string, note: string)
	if not K then return end
	text = K.Util.String.unescapeRichText(text)
	local now, logs = workspace:GetServerTimeNow(), K.Data.logs
	local line: any = { chat .. text .. note, K.Logger:encode("CHAT"), now, math.abs(userId), name }
	line.observed = true
	for index = #logs, 1, -1 do
		local other = logs[index]
		if now - other[3] > MATCH_SECONDS then break end
		if isPlainChat(other) and other[4] == line[4] and sameText(other[1], text) then
			line[3] = other[3]
			logs[index] = line
			refresh()
			return
		end
	end
	table.insert(logs, line)
	table.insert(waiting, { userId = line[4], text = text, at = now })
	K.removeExcessLogs()
	refresh()
end

-- A plain line that arrives after ours is the same message, so it is dropped.
local function plainArrived(line: any)
	if typeof(line) ~= "table" or not isPlainChat(line) then return end
	local now = workspace:GetServerTimeNow()
	for index = #waiting, 1, -1 do
		if now - waiting[index].at > MATCH_SECONDS then table.remove(waiting, index) end
	end
	for index, item in waiting do
		if item.userId == line[4] and sameText(item.text, line[1]) then
			local at = table.find(K.Data.logs, line)
			if not at then return end
			table.remove(waiting, index)
			table.remove(K.Data.logs, at)
			refresh()
			return
		end
	end
end

function ObserverLog.Attach(interface: any)
	if K then return end
	K = interface
	K.Remote.Log:Connect(function(line) task.defer(plainArrived, line) end)
end

return ObserverLog
