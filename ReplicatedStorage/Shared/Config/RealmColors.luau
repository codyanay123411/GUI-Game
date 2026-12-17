--!strict

--[[
	Curated distinguishable prototype palette. Not player-chosen.
]]

local RealmColors = {}

RealmColors.Unclaimed = Color3.fromRGB(118, 120, 124)

-- Kept apart from each other, unclaimed gray, the sea and the gold selection outline.
RealmColors.Palette = {
	Color3.fromRGB(200, 58, 58),
	Color3.fromRGB(58, 118, 210),
	Color3.fromRGB(56, 156, 84),
	Color3.fromRGB(196, 148, 48),
	Color3.fromRGB(150, 68, 178),
	Color3.fromRGB(42, 172, 166),
	Color3.fromRGB(220, 112, 44),
	Color3.fromRGB(86, 78, 184),
	Color3.fromRGB(140, 180, 50),
	Color3.fromRGB(212, 78, 132),
	Color3.fromRGB(116, 188, 228),
	Color3.fromRGB(142, 96, 50),
	Color3.fromRGB(224, 206, 160),
	Color3.fromRGB(232, 152, 136),
	Color3.fromRGB(34, 96, 60),
	Color3.fromRGB(196, 148, 216),
}

function RealmColors.ByIndex(index: number): Color3
	local n = #RealmColors.Palette
	if n == 0 then
		return RealmColors.Unclaimed
	end
	local i = ((index - 1) % n) + 1
	return RealmColors.Palette[i]
end

local function light(color: Color3): number
	local function channel(value: number): number
		return if value <= 0.04045 then value / 12.92 else ((value + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
end

-- The same color as text: brightened only as far as dark panels need.
function RealmColors.Readable(index: number): Color3
	local color = RealmColors.ByIndex(index)
	local shown = color
	for step = 1, 10 do
		if light(shown) >= 0.24 then break end
		shown = color:Lerp(Color3.new(1, 1, 1), step / 12)
	end
	return shown
end

return RealmColors
