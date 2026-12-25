--!strict
-- Speeds on land. Sailing uses the sea attack's own speed and limits in MilitaryConfig.
return {
	-- A ruler, alone or leading an army.
	LandMapUnitsPerSecond = 25,
	-- An army without its ruler, going out and coming home.
	SentArmyMapUnitsPerSecond = 12.5,
	-- Fewer than this can't be sent without their ruler.
	SmallestSentArmy = 50,
	-- What other players may know of a sent army: which of these sizes it has reached, never the number.
	ArmySizes = { 150, 400, 800 },
}
