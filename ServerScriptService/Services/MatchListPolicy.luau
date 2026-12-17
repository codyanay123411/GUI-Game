--!strict
-- Pure rules for the match list: which rows count, who may join and what a client may see.
-- The lobby asks before it moves someone, and the match asks again when they arrive.
local Policy = {}
Policy.HeartbeatSeconds = 20
Policy.ExpirySeconds = 60
-- Play still joins a running match this far in, when that match has no time limit to take a third of.
local EARLY_SECONDS = 600

local function whole(value: any): boolean
	return typeof(value) == "number" and value >= 0 and value % 1 == 0 and value < math.huge
end

function Policy.Fresh(row: any, at: number): boolean
	return typeof(row) == "table" and typeof(row.key) == "string" and row.key ~= ""
		and typeof(row.matchId) == "string" and row.matchId ~= ""
		and typeof(row.host) == "string" and typeof(row.hostId) == "number"
		and (row.phase == "waiting" or row.phase == "playing" or row.phase == "ended")
		and (row.join == "anyone" or row.join == "friends" or row.join == "invite") and typeof(row.late) == "boolean" and typeof(row.hostless) == "boolean"
		and whole(row.players) and whole(row.capacity) and whole(row.length) and typeof(row.startedAt) == "number"
		and typeof(row.updatedAt) == "number" and row.updatedAt <= at + 10 and at - row.updatedAt < Policy.ExpirySeconds
end

-- Why this person can't come in, or nil. Someone who already played in the match may come back while there is room.
function Policy.Refuse(row: any, who: { friend: boolean?, invited: boolean?, returning: boolean? }): string?
	if row.players >= row.capacity then return "That match is full." end
	if who.returning then return nil end
	if row.phase == "ended" then return "That match just ended." end
	if row.phase == "playing" and not row.late then return "That match has already started." end
	if row.join == "invite" and not who.invited then return "That match is invite only." end
	if row.join == "friends" and not who.friend and not who.invited then return "Only the host's friends can join that match." end
	return nil
end

-- Waiting matches first, then the fullest. Invite-only ones last, because nobody finds them here.
function Policy.Rank(row: any): number
	if row.join == "invite" then return 0 end
	return (if row.phase == "waiting" then 1000 else 0) + row.players
end

-- The match Play leads to: the fullest waiting one open to anyone, or else the fullest that began a short while ago.
function Policy.Pick(rows: { any }, now: number, skip: { [string]: boolean }): any?
	local best: any, bestScore = nil, -1
	for _, row in rows do
		if skip[row.key] or row.join ~= "anyone" or Policy.Refuse(row, {}) then continue end
		if row.phase == "playing" and now - row.startedAt >= (if row.length > 0 then row.length / 3 else EARLY_SECONDS) then continue end
		local score = Policy.Rank(row)
		if score > bestScore then best, bestScore = row, score end
	end
	return best
end

function Policy.Title(row: any): string
	return if row.hostless then "Open match" else row.host .. "'s match"
end

function Policy.Public(row: any, now: number): any
	return { key = row.key, title = Policy.Title(row), players = row.players, capacity = row.capacity, length = row.length,
		phase = row.phase, join = row.join, elapsed = if row.phase == "playing" then math.max(0, math.floor(now - row.startedAt)) else 0 }
end

return Policy
