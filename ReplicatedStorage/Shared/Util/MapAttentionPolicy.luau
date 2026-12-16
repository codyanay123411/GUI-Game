--!strict
local Geometry = require(script.Parent.MapGeometry)
local Policy = {}
-- The sender's province nearest you: authored border adjacency, then geometric proximity, then stable ID.
-- Someone in your own realm is measured from your own provinces; their land can't count as yours.
function Policy.NearestTerritory(definitions: { any }, ownership: { any }, rulers: { any }, senderId: string, localRoot: string, localId: string?): string?
	local byId, owned, realmLands, personalLands = {}, {}, {}, {}
	for _, r in rulers do byId[r.rulerId] = r end
	local function inRealm(id: string): boolean
		local r = byId[id]
		return r ~= nil and (r.rootRulerId or r.rulerId) == localRoot
	end
	for _, t in ownership do
		owned[t.territoryId] = t.ownerRulerId
		if t.ownerRulerId == senderId then continue end
		if inRealm(t.ownerRulerId) then realmLands[t.territoryId] = true end
		if t.ownerRulerId == localId then personalLands[t.territoryId] = true end
	end
	local localLands = if inRealm(senderId) and next(personalLands) ~= nil then personalLands else realmLands
	local targets = {}
	for _, t in definitions do if localLands[t.id] then table.insert(targets, t) end end
	local bestId, bestBorder, bestDistance = nil, false, math.huge
	for _, t in definitions do
		if owned[t.id] ~= senderId then continue end
		local border = false
		for _, id in t.adjacentIds or {} do if localLands[id] then border = true end end
		local x, y = Geometry.Centroid(t.polygon)
		local distance = math.huge
		for _, target in targets do
			local tx, ty = Geometry.Centroid(target.polygon)
			distance = math.min(distance, (x - tx)^2 + (y - ty)^2)
		end
		if not bestId or (border and not bestBorder) or (border == bestBorder and
			(distance < bestDistance or (distance == bestDistance and t.id < bestId))) then
			bestId, bestBorder, bestDistance = t.id, border, distance
		end
	end
	return bestId
end

function Policy.Aggregate(events: { [string]: any }): { [string]: any }
	local groups = {}
	for id, event in events do
		local territoryId = event.territoryId
		if not territoryId then continue end
		local group = groups[territoryId]
		if not group then group = { count = 0, event = event }; groups[territoryId] = group end
		group.count += event.count or 1
		local best = group.event
		if event.priority > best.priority or (event.priority == best.priority and id < best.id) then group.event = event end
	end
	return groups
end
return Policy
