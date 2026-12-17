--!strict
local Policy = {}
Policy.HeartbeatSeconds = 30
Policy.ExpirySeconds = 100
function Policy.Kind(privateId: string, ownerId: number): string
	return if privateId == "" then "Public" elseif ownerId > 0 then "Private" else "Reserved"
end
function Policy.Fresh(row: any, at: number): boolean
	return typeof(row) == "table" and typeof(row.id) == "string" and row.id ~= ""
		and (row.kind == "Public" or row.kind == "Private" or row.kind == "Reserved")
		and typeof(row.players) == "number" and row.players >= 0 and row.players % 1 == 0 and row.players < math.huge
		and typeof(row.capacity) == "number" and row.capacity > 0 and row.capacity % 1 == 0 and row.capacity < math.huge
		and typeof(row.updatedAt) == "number" and row.updatedAt <= at+5 and at-row.updatedAt < Policy.ExpirySeconds
end
function Policy.Public(row: any): any
	return { id = row.id, placeId = row.placeId, kind = row.kind, players = row.players, capacity = row.capacity,
		ended = row.ended, joinable = row.joinable, note = row.note }
end
function Policy.Route(row: any): (string?, string)
	if row.kind == "Public" then return "Instance", "" end
	-- Roblox refuses these by instance ID ("restricted", 773). They open only by their private ID.
	if typeof(row.privateId) == "string" and row.privateId ~= "" then return row.kind, "" end
	return nil, "That server has no usable address."
end
-- Counts are up to a heartbeat old, so this asks a little early. The other server checks for itself.
function Policy.NearlyFull(row: any): boolean
	return row.players >= row.capacity - 3
end
-- Who gives up a place: the last to arrive who isn't staff.
function Policy.GivesWay(arrivals: { any }, isStaff: (any) -> boolean): any?
	for index = #arrivals, 1, -1 do if not isStaff(arrivals[index]) then return arrivals[index] end end
	return nil
end
return Policy
