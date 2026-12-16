--!strict
-- What a ruler is worth to the realm above them: an AI lord is one third of a player.
-- Add whole thirds and divide once at the end, so nothing is lost to rounding.
local RulerWeight = {}

local WHOLE = 3
local AI = 1

function RulerWeight.Thirds(ruler: any?): number
	return if ruler and ruler.isAI == true then AI else WHOLE
end

function RulerWeight.FromThirds(thirds: number): number
	return thirds / WHOLE
end

-- One decimal only when needed: "13" or "13.3".
function RulerWeight.Text(value: number): string
	return (string.gsub(string.format("%.1f", value), "%.0$", ""))
end

return RulerWeight
