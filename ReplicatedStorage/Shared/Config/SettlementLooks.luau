--!strict
-- What a farm, town, castle and Capital look like at each level. Looks only; prices and effects are in BuildingConfig.
-- A piece is { model, x, z, turn in degrees, size }, in studs from the middle of the building, with its front toward +z.
local Looks = {}

export type Piece = { any }

-- One size everywhere. The land looks for room in this order, and shrinks a province's buildings only if they can't fit.
Looks.Scale = 0.8
Looks.Kinds = table.freeze({
	table.freeze({ kind = "Town", half = 25.5 }),
	table.freeze({ kind = "Castle", half = 24 }),
	table.freeze({ kind = "Farm", half = 23.4 }),
	table.freeze({ kind = "Capital", half = 18.8 }),
})

-- Farms and Towns only ever add to what stands there; Castles and Capitals are rebuilt.
local GROWS: { [string]: boolean } = { Farm = true, Town = true }
local LEVELS: { [string]: { { Piece } } } = {
	Farm = {
		{ { "Barn", -14, -9, 0, 1 }, { "FieldGold", 2, -15, 0, 1 } },
		{ { "FieldGreen", 2, -4, 0, 1 } },
		{ { "FieldGold", 17, -14, 0, 1 }, { "Barn", -13, 11, 82, 0.85 } },
		{ { "Windmill", 16, 13, 0, 1 } },
		{ { "FieldGold", 17, -3, 0, 1 }, { "Hut", 1, 14, -8, 1 } },
	},
	Town = {
		{ { "Huts", -16, 15, 0, 1 } },
		{ { "HouseRow", 7, 17, 3, 1 } },
		{ { "Market", 0, 0, 0, 1 }, { "HouseRow", 3, -17, 176, 1 } },
		{ { "TallHouse", 18, -5, -88, 1 }, { "TallHouse", 18, 6, -94, 1 } },
		{ { "Church", -16, -11, 0, 1 }, { "House", 21, -16.5, -60, 0.9 } },
	},
	Castle = {
		{ { "WatchTower", 0, -2, 0, 1 }, { "Palisade", 0, 8.5, 0, 0.55 }, { "Palisade", -8.5, 0, 90, 0.55 } },
		{
			{ "WatchTower", -4, -4, 0, 1 }, { "Hut", 5, -3, -30, 1 }, { "WatchTower", 9.8, 9.8, 0, 0.75 },
			{ "Palisade", 0, -9.8, 180, 0.95 }, { "Palisade", -9.8, 0, 270, 0.95 }, { "Palisade", 9.8, -1.4, 90, 0.8 }, { "Palisade", -5.6, 9.8, 0, 0.4 },
		},
		{ { "Wall", 10, 0, 90, 1 }, { "Wall", 0, -10, 180, 1 }, { "Wall", -10, 0, 270, 1 }, { "Gate", 0, 10, 0, 1 }, { "Keep", 0, 0, 0, 1 } },
		{
			{ "WallTower", 10, 0, 90, 1 }, { "WallTower", 0, -10, 180, 1 }, { "WallTower", -10, 0, 270, 1 },
			{ "Gate", 0, 10, 0, 1 }, { "Tower", -10, 10, 0, 1 }, { "Keep", 0, 0, 0, 1 },
		},
		{
			{ "WallTower", 15, 8.66, 60, 1 }, { "WallTower", 15, -8.66, 120, 1 }, { "WallTower", 0, -17.32, 180, 1 },
			{ "WallTower", -15, -8.66, 240, 1 }, { "WallTower", -15, 8.66, 300, 1 },
			{ "Gate", 0, 17.32, 0, 1 }, { "Tower", -10, 17.32, 0, 1 }, { "GreatKeep", 0, -1, 0, 1 },
		},
	},
	Capital = {
		{ { "RoyalHall", 0, 0, 0, 1 } },
		{ { "RoyalHall", 0, 0, 0, 1 }, { "Tower", -11, -7, 0, 1 } },
		{
			{ "RoyalHall", 0, 0, 0, 1 }, { "Tower", -11.5, 7, 0, 1 }, { "Tower", 11.5, 7, 0, 1 },
			{ "Tower", -11.5, -9, 0, 1 }, { "Tower", 11.5, -9, 0, 1 },
		},
		{ { "Palace", 0, 0, 0, 1 }, { "GoldTower", -15.5, 5, 0, 1 }, { "GoldTower", 15.5, 5, 0, 1 } },
		{
			{ "Palace", 0, 0, 0, 1 }, { "GoldTower", -15.5, 6, 0, 1 }, { "GoldTower", 15.5, 6, 0, 1 },
			{ "GoldTower", -14, -11, 0, 1.2 }, { "GoldTower", 14, -11, 0, 1.2 },
		},
	},
}
-- A lost Capital looks the same whatever level it had.
local RUIN: { Piece } = {
	{ "TowerBroken", -9, -7, 0, 1 }, { "WallBroken", 0, -10, 180, 0.9 }, { "WallBroken", -10, 4, 90, 0.7 },
	{ "TowerBroken", 10, 7, 120, 0.8 }, { "WallBroken", 8, 13, 10, 0.5 },
}
-- Where the holder's banners stand, by level.
local BANNERS: { [string]: { { { number } } } } = {
	Farm = { {}, {}, {}, {}, {} },
	Town = { { { -5, 19 } }, { { -4.5, 8.5 } }, { { -4.5, 8.5 } }, { { -4.5, 8.5 } }, { { -4.5, 8.5 } } },
	Castle = { { { 7, 5 } }, { { 1.5, 12 } }, { { -8.5, 12.6 }, { 8.5, 12.6 } }, { { -5.4, 14 }, { 5.4, 14 } }, { { -5.4, 21.4 }, { 5.4, 21.4 } } },
	Capital = { { { -8, 12 }, { 8, 12 } }, { { -8, 12 }, { 8, 12 } }, { { -8, 12 }, { 8, 12 } }, { { -8.5, 12 }, { 8.5, 12 } }, { { -8.5, 12 }, { 8.5, 12 } } },
}
local DAMAGED: { [string]: string } = {
	Hut = "HutBurnt", House = "HouseBurnt", TallHouse = "TallHouseBurnt", Barn = "BarnBurnt", Huts = "HutsBurnt", HouseRow = "HouseRowBurnt",
	WatchTower = "WatchTowerBurnt", Wall = "WallBroken", Tower = "TowerBroken", WallTower = "WallTowerBroken", RoyalHall = "RoyalHallBurnt", Palace = "PalaceBurnt",
}
-- The middle of each model, measured from where it stands.
Looks.Middles = table.freeze({
	BannerCloth = Vector3.new(0, 9.9, 0.45), BannerPole = Vector3.new(0, 8.1, 0.06),
	Barn = Vector3.new(0, 5.025, 0), BarnBurnt = Vector3.new(-0.2, 5.025, 0.36),
	Church = Vector3.new(0, 15.5, -0.75),
	FieldGold = Vector3.new(0, 0.621, 0), FieldGreen = Vector3.new(0, 0.568, 0),
	Gate = Vector3.new(0, 6.6, 0.04), GoldTower = Vector3.new(0, 18.2, 0), GreatKeep = Vector3.new(0, 19.5, 0),
	House = Vector3.new(0, 5.325, 0), HouseBurnt = Vector3.new(-0.2, 5.322, 0.275),
	HouseRow = Vector3.new(0, 6.877, 0.15), HouseRowBurnt = Vector3.new(-0.19, 6.877, 0.213),
	Hut = Vector3.new(0, 3.625, 0), HutBurnt = Vector3.new(-0.225, 3.489, 0.325),
	Huts = Vector3.new(0.33, 3.625, -0.442), HutsBurnt = Vector3.new(0.671, 3.625, -0.12),
	Keep = Vector3.new(0, 12.35, 0.05), Market = Vector3.new(0.028, 2.35, -0.297),
	Palace = Vector3.new(0, 16.4, 1.062), PalaceBurnt = Vector3.new(0, 15.088, 1.35),
	Palisade = Vector3.new(0, 3.529, -0.175),
	RoyalHall = Vector3.new(0, 9, 0.862), RoyalHallBurnt = Vector3.new(0, 7.55, 1.1),
	TallHouse = Vector3.new(0, 7.475, 0), TallHouseBurnt = Vector3.new(-0.175, 7.382, 0.225),
	Tower = Vector3.new(0, 11.5, 0), TowerBroken = Vector3.new(-0.01, 6.15, -0.053),
	Wall = Vector3.new(0, 5.05, 0), WallBroken = Vector3.new(0, 4.1, 0.638),
	WallTower = Vector3.new(-2.237, 11.5, 0), WallTowerBroken = Vector3.new(-2.869, 6.15, -0.053),
	WatchTower = Vector3.new(0, 10.1, 0), WatchTowerBurnt = Vector3.new(0.034, 7.851, -0.164),
	Windmill = Vector3.new(0, 8.8, 0.2), WindmillSails = Vector3.zero,
}) :: { [string]: Vector3 }
-- Where a windmill's sails turn.
Looks.SailHub = Vector3.new(0, 12.6, 5.2)

-- The pieces standing at a level, and which of them are burnt or broken.
function Looks.Pieces(kind: string, level: number, damaged: boolean): ({ Piece }, { [number]: boolean })
	local out: { Piece }, wrecked: { [number]: boolean } = {}, {}
	local levels = LEVELS[kind]
	for step = (if GROWS[kind] then 1 else level), level do
		for _, piece in levels[step] do table.insert(out, piece) end
	end
	if damaged then
		-- Every other piece, so it still reads as the same place.
		local hit = true
		for index, piece in out do
			local broken = DAMAGED[piece[1]]
			if not broken then continue end
			if hit then
				out[index] = { broken, piece[2], piece[3], piece[4], piece[5] }
				wrecked[index] = true
			end
			hit = not hit
		end
	end
	return out, wrecked
end

function Looks.Ruin(): { Piece }
	return RUIN
end

function Looks.Banners(kind: string, level: number): { { number } }
	return BANNERS[kind][level]
end

return table.freeze(Looks)
