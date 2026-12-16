--!strict
-- Initial Director-approved values; council membership conveys no capabilities.
return table.freeze({
	LandWeight = 100,
	TroopWeight = 1,
	TroopUnit = 10,
	SeatLimit = 5,
	ReplacementMarginPercent = 10,
	ReplacementDurationSeconds = 30,
	EvaluationIntervalSeconds = 1,
	-- A ruler rules alone with this many times their strongest vassal's strength; otherwise their council has a say.
	RuleAloneRatio = 1.5,
	RuleChangeSeconds = 15,
	VoteSeconds = 30,
	BetrayalTransferFraction = 0.30,
	BetrayalReviewSeconds = 30,
	-- A beaten ruler can't betray or change lieges for this long.
	BeatenWaitSeconds = 300,
})
