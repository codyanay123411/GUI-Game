--!strict
-- What a ruler pays a vassal for a province, and how often.
return table.freeze({
	-- Gold a plain province is worth; about what conquering one costs in troops once the share is taken.
	BaseValue = 300,
	PricePercent = 30,
	-- A damaged building counts for this much of what it cost.
	DamagedPercent = 50,
	WaitSeconds = 180,
	-- After the council says no, so nobody is asked again and again.
	RefusedWaitSeconds = 60,
})
