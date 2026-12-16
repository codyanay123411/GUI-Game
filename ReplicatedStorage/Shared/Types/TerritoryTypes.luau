--!strict

export type TerritoryId = string

export type MapId = string

export type Point = { x: number, y: number }

export type TerritoryDefinition = {
	id: TerritoryId,
	displayName: string,
	island: string?,
	terrain: string?,
	polygon: { Point },
	coastEdges: { { a: Point, b: Point } }?,
	adjacentIds: { TerritoryId },
	-- Gold per minute for the direct owner. EconomyService converts this to the payout tick.
	baseGoldIncome: number,
	unclaimedDefenders: number?,
	conquerable: boolean?,
}

export type TitleRequirement = {
	rank: number,
	titleName: string,
	establishLabel: string,
	establishedNotice: string,
	territoryCount: number,
	prestige: number,
}

export type TitleRequirementOverride = { rank: number, territoryCount: number, prestige: number }

export type MapDefinition = {
	mapId: MapId,
	displayName: string,
	territories: { TerritoryDefinition },
	waterRegions: { { Point } }?,
	-- Optional named groups of provinces; each province is in at most one.
	regions: { { id: string, displayName: string, provinces: { TerritoryId } } }?,
	-- Optional explicit per-rank balance overrides; absent ranks use derived defaults.
	titleRequirements: { TitleRequirementOverride }?,
	unclaimedDefenders: number?,
	victory: { type: string, territoryControlPercent: number },
}

export type TerritoryOwnershipSnapshot = {
	territoryId: TerritoryId,
	ownerRulerId: string,
	hasOwner: boolean,
	neutralDefense: { current: number, maximum: number, revision: number }?,
}

export type RulerColorSnapshot = {
	rulerId: string,
	colorIndex: number,
}

export type TerritoryMapSnapshot = {
	mapId: MapId,
	territories: { TerritoryOwnershipSnapshot },
	rulerColors: { RulerColorSnapshot },
}

return {}
