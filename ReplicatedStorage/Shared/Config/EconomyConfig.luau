--!strict

--[[
	Economy / Resources V0.1 tuning.

	Territory Gold/minute lives on MapConfiguration.baseGoldIncome.
	This module holds match-wide Gold rules only.
]]

local EconomyConfig = {
	StartingGold = 100,
	PayoutIntervalSeconds = 6,
	-- Provinces a ruler can run themselves, as a part of the whole map by rank. 32 provinces: 4, 6, 10, 16.
	LandLimitRatios = table.freeze({ [1] = 0.125, [2] = 0.1875, [3] = 0.3125, [4] = 0.5 }),
	LandLimitMinimum = 2,
	-- For holding a whole region. Not part of the land limit, title bonus or a liege's share.
	RegionGoldPerMinute = 5,
	-- An AI lord pays one part in this many to their liege, and so does a player for land their liege gave them.
	-- Whole numbers keep the split exact.
	LordShareDivisor = 2,
	-- Current rank only; basis points keep whole-Gold remainder accounting exact.
	RankBonusBasisPoints = table.freeze({ [1] = 0, [2] = 50, [3] = 100, [4] = 200 }),
}

return EconomyConfig
