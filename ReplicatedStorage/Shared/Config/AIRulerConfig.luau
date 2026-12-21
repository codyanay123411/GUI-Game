--!strict
-- Independent AI rulers who start the match with their own land. Simulated before building; initial playtest tuning.
return table.freeze({
	-- Until the host picks another number; see MatchSettingsConfig.
	Count = 3,
	MaxProvinces = 3,
	-- They leave about this many empty provinces for people who join late.
	KeepUnclaimed = 8,
	FirstMoveSeconds = 60,
	AttackEverySeconds = 120,
	-- They attack empty land only with this many times its defenders.
	AttackMargin = 1.15,
	-- Local fighters fill their provinces' defense up to this. Other rulers' land uses MilitaryConfig.
	MinimumDefenders = 225,
	-- They try once to take back a province lost in battle, this long afterward, and give up when the window closes.
	RetakeAfterSeconds = 60,
	RetakeWindowSeconds = 150,
	RetakeMargin = 1.15,
	-- They say one short line at most this often. Their fall is always told.
	SpeakSeconds = 300,
})
