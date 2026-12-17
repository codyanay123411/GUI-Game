--!strict
-- Public hierarchy geometry only, never authority or client mutation permission.
local Domain = {}
function Domain.Index(rows: { any }): { [string]: any }
	local out = {}
	for _, row in rows do out[row.rulerId] = row end
	return out
end
function Domain.Ancestors(rows: { any }, id: string): { string }
	local byId, seen, result = Domain.Index(rows), {}, {}
	while byId[id] and not seen[id] do
		seen[id] = true
		table.insert(result, id)
		id = byId[id].liegeId
	end
	return result
end
function Domain.Contains(rows: { any }, actor: string, member: string): boolean
	return table.find(Domain.Ancestors(rows, member), actor) ~= nil
end
function Domain.Members(rows: { any }, actor: string): { string }
	local ids = {}
	for _, row in rows do if Domain.Contains(rows, actor, row.rulerId) then table.insert(ids, row.rulerId) end end
	table.sort(ids)
	return ids
end
-- AI lords make no decisions for the realm, so gaining or losing one is not a political change:
-- it must not cancel other battles, fleets or treaty offers.
function Domain.Signature(rows: { any }, actor: string): string
	local byId, deciding = Domain.Index(rows), {}
	for _, id in Domain.Members(rows, actor) do if not byId[id].isAI then table.insert(deciding, id) end end
	return table.concat(Domain.Ancestors(rows, actor), "/") .. ":" .. table.concat(deciding, ",")
end
-- The deal that stops one ruler attacking another: its kind and when it ends, or 0 if it isn't ending.
-- Alliances and pacts both cover everyone below the two rulers who made them. The longest lasting one counts.
function Domain.Peace(rows: { any }, agreements: { any }, actor: string, targetOwner: string): (string?, number)
	local a, b = Domain.Ancestors(rows, actor), Domain.Ancestors(rows, targetOwner)
	local kind, endsAt = nil, 0
	local function consider(name: string, active: boolean, ends: number?)
		local at = ends or 0
		if not active or (kind and (endsAt == 0 or (at ~= 0 and at <= endsAt))) then return end
		kind, endsAt = name, at
	end
	for _, deal in agreements do
		if (table.find(a, deal.leftRulerId) and table.find(b, deal.rightRulerId))
			or (table.find(a, deal.rightRulerId) and table.find(b, deal.leftRulerId)) then
			consider("Alliance", deal.alliance, deal.allianceEndsAt)
			consider("NAP", deal.nap, deal.napEndsAt)
		end
	end
	return kind, endsAt
end
-- The rulers this one made an alliance with, including one that is ending. Help is between the two who made it.
function Domain.Allies(agreements: { any }, id: string): { string }
	local allies = {}
	for _, deal in agreements do
		if not deal.alliance then continue end
		if deal.leftRulerId == id then table.insert(allies, deal.rightRulerId)
		elseif deal.rightRulerId == id then table.insert(allies, deal.leftRulerId) end
	end
	return allies
end
-- The ally whose land this is: the owner, or someone above them.
function Domain.AllyOf(rows: { any }, agreements: { any }, id: string, owner: string): string?
	local above = Domain.Ancestors(rows, owner)
	for _, ally in Domain.Allies(agreements, id) do if table.find(above, ally) then return ally end end
	return nil
end
return Domain
