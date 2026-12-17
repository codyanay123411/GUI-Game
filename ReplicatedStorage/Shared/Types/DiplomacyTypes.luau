--!strict

export type AgreementType = "Alliance" | "NAP"

export type DiplomacyRequestId = string

export type DiplomacyAgreementSnapshot = {
	leftRulerId: string,
	rightRulerId: string,
	alliance: boolean,
	nap: boolean,
	allianceEndsAt: number, -- Server time, or 0 while it isn't ending.
	napEndsAt: number,
}

export type DiplomacyRequestSnapshot = {
	requestId: DiplomacyRequestId,
	agreementType: string,
	fromRulerId: string,
	toRulerId: string,
	expiresAt: number,
}

export type DiplomacySnapshot = {
	agreements: { DiplomacyAgreementSnapshot },
	requests: { DiplomacyRequestSnapshot },
}

return {}
