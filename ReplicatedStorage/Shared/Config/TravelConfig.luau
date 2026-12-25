--!strict
-- Riding speed. Sailing uses the sea attack's own speed and limits in MilitaryConfig.
return {
	LandMapUnitsPerSecond = 25,
	-- Any army on the march, led or sent. Slow enough for everyone to see it coming.
	ArmyMapUnitsPerSecond = 15,
	-- Fewer than this can't be sent without their ruler.
	SmallestSentArmy = 50,
	-- What other players may know of a sent army: which of these sizes it has reached, never the number.
	ArmySizes = { 150, 400, 800 },
}
