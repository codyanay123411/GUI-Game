--!strict
-- AI lords. Initial playtest tuning.
return table.freeze({
	-- A lord's army limit is a player's limit divided by this, rounded down to a recruit batch.
	ArmyLimitDivisor = 3,
	ThinkSeconds = 10,
	-- A lord tells their liege one thing at most this often. A rival at the border keeps its own timer.
	ReportSeconds = 120,
	StartingGold = 30,
	-- Loyalty runs from 0 to 100. Players only ever see the word.
	Loyalty = table.freeze({
		Start = 70,
		LoyalFrom = 60,
		UneasyFrom = 30,
		-- How long after you were in or next to their province they still feel looked after.
		NearSeconds = 300,
		NearPerMinute = 5,
		AwayPerMinute = -8,
		OutnumberedPerMinute = -6,
		Helped = 30,
		Abandoned = -20,
		-- A rival can't ruin a lord with a string of tiny attacks.
		AbandonedSeconds = 300,
		GiftGold = 20,
		Gift = 25,
		GiftSeconds = 60,
		-- At 0 they warn their liege, then leave. Winning them back in time puts them here.
		WarningSeconds = 60,
		KeptAt = 30,
		-- How long a battle or gift stays the reason shown.
		EventSeconds = 60,
	}),
	Names = table.freeze({
		"Aldren", "Bryn", "Corwen", "Dacian", "Eldric", "Fenn", "Garrow", "Hale",
		"Ismere", "Jorrin", "Kestrel", "Lorne", "Maren", "Nerys", "Osric", "Perrin",
		"Quill", "Rowan", "Sorrel", "Tamsin", "Ulric", "Varren", "Wynn", "Yorath",
	}),
})
