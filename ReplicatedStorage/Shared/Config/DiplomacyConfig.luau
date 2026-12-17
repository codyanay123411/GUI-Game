--!strict

-- V0.1 tuning. Matches the Vassalage pending-request convention.

local DiplomacyConfig = {
	RequestLifetimeSeconds = 30,
	-- A broken deal still holds this long, so nobody is attacked the moment it ends.
	BreakNoticeSeconds = 60,
}

return DiplomacyConfig
