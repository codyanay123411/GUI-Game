--!strict
-- AI lords. Initial playtest tuning.
return table.freeze({
	-- A lord's army limit is a player's limit divided by this, rounded down to a recruit batch.
	ArmyLimitDivisor = 3,
	ThinkSeconds = 10,
	StartingGold = 30,
	Names = table.freeze({
		"Aldren", "Bryn", "Corwen", "Dacian", "Eldric", "Fenn", "Garrow", "Hale",
		"Ismere", "Jorrin", "Kestrel", "Lorne", "Maren", "Nerys", "Osric", "Perrin",
		"Quill", "Rowan", "Sorrel", "Tamsin", "Ulric", "Varren", "Wynn", "Yorath",
	}),
})
