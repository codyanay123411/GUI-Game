--!strict
-- What servers tell each other about matches, through MemoryStore. Every call may fail; callers decide what that means.
--   matches  one row for each open match, under a public key. The row holds the server ID, so rows stay on servers.
--   tickets  what one player carries to the next server: host settings, an invitation, or why they were sent back.
--   seats    the match a player last played in, for Return to match.
--   invites  which match an invitation leads to.
--   open     the match Play opened a moment ago, so that others who press Play meet there before it's listed.
local MemoryStoreService = game:GetService("MemoryStoreService")
local Policy = require(script.Parent.MatchListPolicy)
local Directory = {}
local TICKET_SECONDS = 180
local SEAT_SECONDS = 6 * 3600
local INVITE_SECONDS = 6 * 3600
local OPEN_SECONDS = 20
local OPEN_PLACES = 8 -- Fewer than a new match holds, so nobody sent this way finds it full.
local matches = MemoryStoreService:GetSortedMap("OathboundMatches_v1")
local tickets = MemoryStoreService:GetHashMap("OathboundTickets_v1")
local seats = MemoryStoreService:GetHashMap("OathboundSeats_v1")
local invites = MemoryStoreService:GetHashMap("OathboundInvites_v1")
local open = MemoryStoreService:GetHashMap("OathboundOpen_v1")

function Directory.Publish(row: any): boolean
	return (pcall(function() matches:SetAsync(row.key, row, Policy.ExpirySeconds, Policy.Rank(row)) end))
end
function Directory.Remove(key: string)
	pcall(function() matches:RemoveAsync(key) end)
end
-- The best 100, or nil when the list can't be read.
function Directory.List(): { any }?
	local ok, entries = pcall(function() return matches:GetRangeAsync(Enum.SortDirection.Descending, 100) end)
	if not ok then return nil end
	local rows = {}
	for _, entry in entries do if Policy.Fresh(entry.value, os.time()) then table.insert(rows, entry.value) end end
	return rows
end
function Directory.Read(key: string): (boolean, any)
	local ok, row = pcall(function() return matches:GetAsync(key) end)
	return ok, if ok and Policy.Fresh(row, os.time()) then row else nil
end

function Directory.WriteTicket(userId: number, ticket: any): boolean
	return (pcall(function() tickets:SetAsync(tostring(userId), ticket, TICKET_SECONDS) end))
end
-- A ticket works once.
function Directory.TakeTicket(userId: number): (boolean, any)
	local ok, ticket = pcall(function() return tickets:GetAsync(tostring(userId)) end)
	if ok and ticket ~= nil then task.spawn(function() pcall(function() tickets:RemoveAsync(tostring(userId)) end) end) end
	return ok, if ok and typeof(ticket) == "table" then ticket else nil
end

function Directory.WriteSeat(userId: number, key: string)
	pcall(function() seats:SetAsync(tostring(userId), { key = key }, SEAT_SECONDS) end)
end
function Directory.ReadSeat(userId: number): string?
	local ok, seat = pcall(function() return seats:GetAsync(tostring(userId)) end)
	return if ok and typeof(seat) == "table" and typeof(seat.key) == "string" then seat.key else nil
end

function Directory.WriteInvite(invite: string, key: string): boolean
	return (pcall(function() invites:SetAsync(invite, { key = key }, INVITE_SECONDS) end))
end
-- The match it leads to. The first value is false when nothing could be read.
function Directory.ReadInvite(invite: string): (boolean, string?)
	local ok, found = pcall(function() return invites:GetAsync(invite) end)
	return ok, if ok and typeof(found) == "table" and typeof(found.key) == "string" then found.key else nil
end

-- The server ID for a match Play opens: the one just opened by someone else, or else `fresh`.
function Directory.ClaimOpen(fresh: string): string
	local now = os.time()
	local ok, claim = pcall(function()
		return open:UpdateAsync("next", function(old: any)
			if typeof(old) == "table" and typeof(old.id) == "string" and now - old.at < OPEN_SECONDS and old.places < OPEN_PLACES then
				old.places += 1
				return old
			end
			return { id = fresh, at = now, places = 1 }
		end, 60)
	end)
	return if ok and typeof(claim) == "table" then claim.id else fresh
end

return Directory
