--!strict
-- What servers tell each other about matches, through MemoryStore. Every call may fail; callers decide what that means.
--   matches  one row for each open match, under a public key. The row holds the server ID, so rows stay on servers.
--   tickets  what one player carries to the next server: host settings, an invitation, or why they were sent back.
--   seats    the match a player last played in, for Return to match.
local MemoryStoreService = game:GetService("MemoryStoreService")
local Policy = require(script.Parent.MatchListPolicy)
local Directory = {}
local TICKET_SECONDS = 180
local SEAT_SECONDS = 6 * 3600
local matches = MemoryStoreService:GetSortedMap("OathboundMatches_v1")
local tickets = MemoryStoreService:GetHashMap("OathboundTickets_v1")
local seats = MemoryStoreService:GetHashMap("OathboundSeats_v1")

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

return Directory
