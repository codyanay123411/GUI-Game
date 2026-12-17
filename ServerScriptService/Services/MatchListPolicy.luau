--!strict
-- Pure rules for the match list: which rows count, who may join and what a client may see.
-- The lobby asks before it moves someone, and the match asks again when they arrive.
local Policy = {}
Policy.HeartbeatSeconds = 20
Policy.ExpirySeconds = 60

local function whole(value: any): boolean
	return typeof(value) == "number" and value >= 0 and value % 1 == 0 and value < math.huge
end

function Policy.Fresh(row: any, at: number): boolean
	return typeof(row) == "table" and typeof(row.key) == "string" and row.key ~= ""
		and typeof(row.matchId) == "string" and row.matchId ~= ""
		and typeof(row.host) == "string" and typeof(row.hostId) == "number"
		and (row.phase == "waiting" or row.phase == "playing" or row.phase == "ended")
		and (row.join == "anyone" or row.join == "friends") and typeof(row.late) == "boolean"
		and whole(row.players) and whole(row.capacity) and whole(row.length) and typeof(row.startedAt) == "number"
		and typeof(row.updatedAt) == "number" and row.updatedAt <= at + 10 and at - row.updatedAt < Policy.ExpirySeconds
end

-- Why this person can't come in, or nil. Someone who already played in the match may come back while there is room.
function Policy.Refuse(row: any, who: { friend: boolean?, invited: boolean?, returning: boolean? }): string?
	if row.players >= row.capacity then return "That match is full." end
	if who.returning then return nil end
	if row.phase == "ended" then return "That match just ended." end
	if row.phase == "playing" and not row.late then return "That match has already started." end
	if row.join == "friends" and not who.friend and not who.invited then return "Only the host's friends can join that match." end
	return nil
end

-- Waiting matches first, then the fullest.
function Policy.Rank(row: any): number
	return (if row.phase == "waiting" then 1000 else 0) + row.players
end

function Policy.Public(row: any, now: number): any
	return { key = row.key, host = row.host, players = row.players, capacity = row.capacity, length = row.length,
		phase = row.phase, friends = row.join == "friends", elapsed = if row.phase == "playing" then math.max(0, math.floor(now - row.startedAt)) else 0 }
end

return Policy
