--!strict
-- A player vassal whose own domain holds no land attacks from the land of the nearest liege above them who has some
-- (Director ruling 2026-12-20). WarfareService decides; ContextActionResolver predicts with the same rule.
local Borders = {}

function Borders.From(rulersById: { [string]: any }, rulerId: string, landsOf: (string) -> { string }): { string }
	local ruler = rulersById[rulerId]
	if not ruler or ruler.isAI then return {} end
	local seen: { [string]: boolean } = {}
	local liegeId = ruler.liegeId
	while typeof(liegeId) == "string" and liegeId ~= "" and not seen[liegeId] do
		seen[liegeId] = true
		local lands = landsOf(liegeId)
		if #lands > 0 then return lands end
		local liege = rulersById[liegeId]
		liegeId = if liege then liege.liegeId else nil
	end
	return {}
end

return Borders
