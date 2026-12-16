--!strict
-- Counting one council vote. Anything put to a council uses this: more yes than no wins, a tie fails.
local Policy = {}

-- rulerId -> "Yes", "No" or "Open".
export type Ballots = { [string]: string }

-- Whoever asks has already said yes.
function Policy.New(proposerId: string, voterIds: { string }): Ballots
	local ballots: Ballots = {}
	for _, id in voterIds do ballots[id] = "Open" end
	ballots[proposerId] = "Yes"
	return ballots
end

function Policy.Count(ballots: Ballots): (number, number, number)
	local yes, no, open = 0, 0, 0
	for _, choice in ballots do
		if choice == "Yes" then yes += 1 elseif choice == "No" then no += 1 else open += 1 end
	end
	return yes, no, open
end

-- true or false once decided, nil while a missing vote could still change it.
function Policy.Outcome(ballots: Ballots, closed: boolean): boolean?
	local yes, no, open = Policy.Count(ballots)
	if closed then return yes > no end
	if yes > no + open then return true end
	if yes + open <= no then return false end
	return nil
end

return Policy
