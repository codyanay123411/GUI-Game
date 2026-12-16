--!strict

export type TitleRank = number

export type RulerId = string

export type FealtyRequestId = string

export type RulerSnapshot = {
	rulerId: RulerId,
	userId: number?,
	displayName: string,
	isAI: boolean,
	isLord: boolean,
	titleRank: TitleRank,
	titleName: string,
	placeName: string, -- The region or island they're named after, or "".
	liegeId: RulerId?,
	independent: boolean,
	vassalIds: { RulerId },
	descendantIds: { RulerId },
	rootRulerId: RulerId,
}

export type FealtyRequestSnapshot = {
	requestId: FealtyRequestId,
	fromRulerId: RulerId,
	toRulerId: RulerId,
	expiresAt: number,
}

export type HierarchySnapshot = {
	rulers: { RulerSnapshot },
	requests: { FealtyRequestSnapshot },
}

return {}
