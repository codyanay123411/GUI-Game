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
	table.freeze({ kind = "Capital", half = 21 }),
})

-- Farms and Towns only ever add to what stands there; Castles and Capitals are rebuilt.
local GROWS: { [string]: boolean } = { Farm = true, Town = true }
-- A Capital is a keep behind a gate, then gets its corner towers, walls and wings. It is drawn a little small so it fits every province.
local ROYAL = 0.95
local CORNER = 17 * ROYAL
-- A Capital's pieces also name what stands there once it is damaged: a broken piece, or nothing at all.
local function capital(level: number): { Piece }
	local keep = if level <= 2 then 1 elseif level <= 4 then 2 else 3
	local out: { Piece } = { { "RoyalKeep" .. keep, 0, 0, 0, ROYAL, "RoyalKeep" .. keep .. "Burnt" }, { "RoyalDrapes" .. keep, 0, 0, 0, ROYAL } }
	local function add(...: any) table.insert(out, { ... }) end
	local function tower(x: number, z: number, size: number, broken: boolean?)
		add("RoyalTower", x, z, 0, size, if broken then "RoyalTowerBroken" else nil)
		add("RoyalFlag", x, z, 0, size, if broken then "" else nil)
	end
	add("RoyalGate", 0, CORNER, 0, ROYAL, if level == 1 then "RoyalGateBroken" else nil)
	add("RoyalGateDrapes", 0, CORNER, 0, ROYAL, if level == 1 then "" else nil)
	if level >= 2 then
		local size = if level == 5 then ROYAL * 1.12 else ROYAL
		tower(-CORNER, CORNER, size, true); tower(CORNER, CORNER, size)
	end
	if level >= 3 then
		add("RoyalWall", -CORNER, 0, -90, ROYAL); add("RoyalWall", CORNER, 0, 90, ROYAL, "RoyalWallBroken"); add("RoyalWall", 0, -CORNER, 180, ROYAL)
		local size = if level == 5 then ROYAL * 1.22 else ROYAL
		tower(-CORNER, -CORNER, size); tower(CORNER, -CORNER, size)
	end
	if level >= 4 then
		add("RoyalWing", -12.7 * ROYAL, -1.5 * ROYAL, 0, ROYAL); add("RoyalWing", 12.7 * ROYAL, -1.5 * ROYAL, 0, ROYAL, "RoyalWingBurnt")
	end
	return out
end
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
	Capital = { capital(1), capital(2), capital(3), capital(4), capital(5) },
}
-- A lost Capital looks the same whatever level it had.
local RUIN: { Piece } = {
	{ "RoyalRuin", 0, 0, 0, ROYAL }, { "RoyalGateBroken", 0, CORNER, 0, ROYAL }, { "RoyalTowerBroken", -CORNER, CORNER, 40, ROYAL },
	{ "RoyalWallBroken", -CORNER, 0, -90, ROYAL }, { "RoyalTowerBroken", CORNER, -CORNER, 120, ROYAL },
}
-- Where the holder's banners stand, by level.
local BANNERS: { [string]: { { { number } } } } = {
	Farm = { {}, {}, {}, {}, {} },
	Town = { { { -5, 19 } }, { { -4.5, 8.5 } }, { { -4.5, 8.5 } }, { { -4.5, 8.5 } }, { { -4.5, 8.5 } } },
	Castle = { { { 7, 5 } }, { { 1.5, 12 } }, { { -8.5, 12.6 }, { 8.5, 12.6 } }, { { -5.4, 14 }, { 5.4, 14 } }, { { -5.4, 21.4 }, { 5.4, 21.4 } } },
	-- A Capital wears its own cloth.
	Capital = { {}, {}, {}, {}, {} },
}
local DAMAGED: { [string]: string } = {
	Hut = "HutBurnt", House = "HouseBurnt", TallHouse = "TallHouseBurnt", Barn = "BarnBurnt", Huts = "HutsBurnt", HouseRow = "HouseRowBurnt",
	WatchTower = "WatchTowerBurnt", Wall = "WallBroken", Tower = "TowerBroken", WallTower = "WallTowerBroken",
}
-- The middle of each model, measured from where it stands.
Looks.Middles = table.freeze({
	BannerCloth = Vector3.new(0, 9.9, 0.45), BannerPole = Vector3.new(0, 8.1, 0.06),
	Barn = Vector3.new(0, 5.025, 0), BarnBurnt = Vector3.new(-0.2, 5.025, 0.36),
	Church = Vector3.new(0, 15.5, -0.75),
	FieldGold = Vector3.new(0, 0.621, 0), FieldGreen = Vector3.new(0, 0.568, 0),
	Gate = Vector3.new(0, 6.6, 0.04), GreatKeep = Vector3.new(0, 19.5, 0),
	House = Vector3.new(0, 5.325, 0), HouseBurnt = Vector3.new(-0.2, 5.322, 0.275),
	HouseRow = Vector3.new(0, 6.877, 0.15), HouseRowBurnt = Vector3.new(-0.19, 6.877, 0.213),
	Hut = Vector3.new(0, 3.625, 0), HutBurnt = Vector3.new(-0.225, 3.489, 0.325),
	Huts = Vector3.new(0.33, 3.625, -0.442), HutsBurnt = Vector3.new(0.671, 3.625, -0.12),
	Keep = Vector3.new(0, 12.35, 0.05), Market = Vector3.new(0.028, 2.35, -0.297),
	Palisade = Vector3.new(0, 3.529, -0.175),
	RoyalDrapes1 = Vector3.new(0, 8.8, 2.614),
	RoyalDrapes2 = Vector3.new(0, 12.21, 3.589),
	RoyalDrapes3 = Vector3.new(0, 16.13, 4.489),
	RoyalFlag = Vector3.new(2.8, 21.6, 0.111),
	RoyalGate = Vector3.new(0, 7.35, 1),
	RoyalGateBroken = Vector3.new(0, 7.25, 1),
	RoyalGateDrapes = Vector3.new(0, 3.84, 4.527),
	RoyalKeep1 = Vector3.new(0, 10.28, -1.918),
	RoyalKeep1Burnt = Vector3.new(0.148, 8.603, -2.273),
	RoyalKeep2 = Vector3.new(0, 13.466, -2.159),
	RoyalKeep2Burnt = Vector3.new(0.236, 11.789, -2.159),
	RoyalKeep3 = Vector3.new(0, 17.214, -2.401),
	RoyalKeep3Burnt = Vector3.new(0.274, 15.586, -2.401),
	RoyalRuin = Vector3.new(0, 5.872, -1.149),
	RoyalTower = Vector3.new(0, 12.25, 0),
	RoyalTowerBroken = Vector3.new(-0.522, 5.363, 0.08),
	RoyalWall = Vector3.new(0, 5.075, 0.175),
	RoyalWallBroken = Vector3.new(0, 4.3, 1.559),
	RoyalWing = Vector3.new(0, 5.35, 0),
	RoyalWingBurnt = Vector3.new(0, 5.311, 0),
	TallHouse = Vector3.new(0, 7.475, 0), TallHouseBurnt = Vector3.new(-0.175, 7.382, 0.225),
	Tower = Vector3.new(0, 11.5, 0), TowerBroken = Vector3.new(-0.01, 6.15, -0.053),
	Wall = Vector3.new(0, 5.05, 0), WallBroken = Vector3.new(0, 4.1, 0.638),
	WallTower = Vector3.new(-2.237, 11.5, 0), WallTowerBroken = Vector3.new(-2.869, 6.15, -0.053),
	WatchTower = Vector3.new(0, 10.1, 0), WatchTowerBurnt = Vector3.new(0.034, 7.851, -0.164),
	Windmill = Vector3.new(0, 8.8, 0.2), WindmillSails = Vector3.zero,
}) :: { [string]: Vector3 }
-- The cloth a Capital wears, in its holder's color.
Looks.Cloth = table.freeze({ RoyalDrapes1 = true, RoyalDrapes2 = true, RoyalDrapes3 = true, RoyalGateDrapes = true, RoyalFlag = true }) :: { [string]: boolean }
-- Where a windmill's sails turn.
Looks.SailHub = Vector3.new(0, 12.6, 5.2)

-- The pieces standing at a level, and which of them are burnt or broken.
function Looks.Pieces(kind: string, level: number, damaged: boolean): ({ Piece }, { [number]: boolean })
	local out: { Piece }, wrecked: { [number]: boolean } = {}, {}
	local levels = LEVELS[kind]
	for step = (if GROWS[kind] then 1 else level), level do
		for _, piece in levels[step] do table.insert(out, piece) end
	end
	if damaged and kind == "Capital" then
		local left: { Piece } = {}
		for _, piece in out do
			local broken = piece[6]
			if broken == "" then continue end
			table.insert(left, if broken then { broken, piece[2], piece[3], piece[4], piece[5] } else piece)
			if broken then wrecked[#left] = true end
		end
		return left, wrecked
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
