--!strict

-- Shows observed chat in the admin panel's Logs tab, on this admin's screen only.
-- Kohl already logs every chat line without saying which chat it was in, so each
-- observed message takes that line's place instead of appearing twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Identity = require(ReplicatedStorage.Shared.Util.ChatIdentity)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local ObserverLog = {}

local MATCH_SECONDS = 15
local ENTITIES: { [string]: string } = { ["&lt;"] = "<", ["&gt;"] = ">", ["&amp;"] = "&", ["&quot;"] = "\"", ["&apos;"] = "'" }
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

-- Staff names are bold in their Kohl rank's color; everyone else is white.
local function logName(userId: number?, name: string): string
	local ok, rank, role = pcall(K.Auth.getRank, userId or 0)
	local mod = K.Data.roles and K.Data.roles.mod
	if ok and userId and mod and role and role.color and rank >= mod._rank then
		return "<b><font color=\"" .. role.color .. "\">" .. Identity.Safe(name) .. "</font></b>"
	end
	return Identity.Tint(name, Color3.new(1, 1, 1))
end

local function faded(text: string): string
	return "<font transparency=\"0.5\">" .. text .. "</font>"
end

-- Underlines the first place the searched words show, leaving every color as it was.
local function underlined(rich: string, wanted: string): string
	local pieces: { string }, visible: { number }, plain: { string } = {}, {}, {}
	local at = 1
	while at <= #rich do
		local tag = string.match(rich, "^<[^>]*>", at)
		local entity = if tag then nil else string.match(rich, "^&%a+;", at)
		local piece = tag or entity or string.sub(rich, at, at)
		table.insert(pieces, piece)
		if not tag then
			table.insert(visible, #pieces)
			table.insert(plain, if entity then ENTITIES[entity] or "?" else string.lower(piece))
		end
		at += #piece
	end
	local from, to = string.find(table.concat(plain), wanted, 1, true)
	if not from or not to then return rich end
	for index = from, to do
		local here, before, after = visible[index], visible[index - 1], visible[index + 1]
		-- A tag in between ends the underline, so tags never cross.
		if index == from or before ~= here - 1 then pieces[here] = "<u>" .. pieces[here] end
		if index == to or after ~= here + 1 then pieces[here] ..= "</u>" end
	end
	return table.concat(pieces)
end

-- Kohl draws each line first, then this colors it. If the hook ever goes missing,
-- lines still read the same, just uncolored.
local painted = false
local function paint(): boolean
	local logs = K.client and K.client.dashboard and K.client.dashboard.Logs
	local hook = logs and logs.RenderItem
	if painted then return true end
	if typeof(hook) ~= "table" or typeof(hook._value) ~= "function" then return false end
	painted = true
	local base = hook._value
	local function color(item: any, label: any, line: any)
		if not line[5] then return end
		if line.observed then
			local _, name = Identity.Name(line.speaker, logName(line[4], line.speaker.name))
			local _, badge = Identity.Badge(line.speaker)
			-- The green chat name stands in for Kohl's CHAT tag, leaving more room for the message.
			local text = faded(os.date("%X", line[3]) :: string) .. " <font color=\"#0f8\">" .. Identity.Safe(line.chat) .. "</font> " .. name .. ": " .. Identity.Tint(line.said, Theme.Colors.textPrimary)
				.. badge .. Identity.Tint(line.account, Theme.Colors.textMuted)
			label.Text = text
			item._instance.Text = os.date("%X", line[3]) .. " " .. line[5] .. ": " .. line[1] -- What copying a row gives.
			item.tipText = faded(os.date("%y-%m-%d", line[3]) :: string) .. " " .. text
			return
		end
		-- Every other line keeps Kohl's layout; only the name changes.
		local old = "<font transparency='0.5'>" .. line[5] .. ":</font>"
		local from, to = string.find(label.Text, old, 1, true)
		if from and to then
			label.Text = string.sub(label.Text, 1, from - 1) .. logName(line[4], line[5]) .. ":" .. string.sub(label.Text, to + 1)
		end
	end
	hook._value = function(self: any, item: any, line: any)
		-- Kohl draws search results in gray with no names colored, so they are drawn as ordinary lines instead.
		local searching = self._noFilter == nil or self._noFilter == false
		if searching then self._noFilter = true end
		local ok, problem = pcall(base, self, item, line)
		if searching then self._noFilter = false end
		if not ok then error(problem, 0) end
		local label = item._instance:FindFirstChild("TextLabel")
		if not label then return end
		color(item, label, line)
		if searching and self._filter and self._filter ~= "" then label.Text = underlined(label.Text, self._filter) end
	end
	return true
end

local function refresh()
	local dashboard = K.client and K.client.dashboard
	if dashboard and dashboard.Logs then dashboard.Logs:updateList() end
end

-- Same colors as the Messages tab. Rows are one line, so the message comes before
-- the sender's badge and account; hovering a row shows all of it.
function ObserverLog.Add(userId: number, chat: string, text: string, speaker: any)
	if not K then return end
	text = Identity.Typed(text)
	local now, logs = workspace:GetServerTimeNow(), K.Data.logs
	local account = if speaker.account then "  @" .. speaker.account else ""
	local line: any = { text .. (Identity.Badge(speaker)) .. account, K.Logger:encode("CHAT"), now, math.abs(userId),
		chat .. " " .. (Identity.Name(speaker)) }
	line.observed, line.chat, line.speaker, line.said, line.account = true, chat, speaker, text, account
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
	-- Kohl builds its Logs tab a little after this runs.
	task.spawn(function()
		for _ = 1, 60 do
			if paint() then refresh(); return end
			task.wait(1)
		end
	end)
end

return ObserverLog
