--!strict
-- Server-only moderation policy. Independent of GameTester and match generations.
return table.freeze({
	Permissions = table.freeze({ Submit = "Everyone", Read = "Moderator", Warn = "Moderator", RemoveWarn = "Moderator", RemoveReport = "Moderator" }),
	ReasonMin = 10, ReasonMax = 500, ReasonBytes = 2000,
	ReportInterval = 60, ReportWindow = 600, ReportWindowLimit = 5,
	-- Storage batch size, not the 100-match Players/Reports presentation page.
	TicketSeconds = 600, PageSize = 20, HistoryPageSize = 40,
	LookupInterval = 1,
	StoreName = "StrategyModeration_v1", Topic = "StrategyModeration_v1",
})
