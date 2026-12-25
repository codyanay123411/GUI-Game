--!strict
-- A board on a room's wall: a heading and lines of two words each. However many lines there are, they fit inside the
-- frame: a few are large, more go in two columns, and past that the last place says how many are left out.
local TextService = game:GetService("TextService")
local Board = {}

export type Line = { left: string, right: string?, color: Color3?, faint: boolean?, wrap: boolean? }

local INK, FAINT = Color3.fromRGB(58, 40, 26), Color3.fromRGB(110, 84, 56)
local PIXELS = 40 -- For each stud.
-- The frame stands out from the board, so from the side it hides the edge.
local EDGE, TOP = 24, 74
-- A line's height with few lines, and the smallest one still read across the room.
local TALLEST, SHORTEST = 42, 30

-- A flat picture on the side of a block that faces the room.
function Board.Face(part: BasePart, name: string): SurfaceGui
	local surface = Instance.new("SurfaceGui")
	surface.Name = name; surface.Face = Enum.NormalId.Back; surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = PIXELS; surface.LightInfluence = 0; surface.Active = false; surface.ResetOnSpawn = false
	surface.Adornee = part
	return surface
end

local function text(parent: Instance, name: string): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name; label.BackgroundTransparency = 1; label.TextColor3 = INK; label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Font = Enum.Font.GothamBold; label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

-- How `count` lines fit in `room` pixels: columns, lines in each, and a line's height.
function Board.Fit(count: number, room: number): (number, number, number)
	local most = math.floor(room / SHORTEST)
	if count <= most then return 1, most, math.min(TALLEST, room / math.max(1, count)) end
	local each = math.min(most, math.ceil(count / 2))
	return 2, each, math.min(TALLEST * 0.85, room / each)
end

-- Returns what shows a heading, a small word beside it, and the lines.
function Board.Hang(part: BasePart, name: string): (SurfaceGui, (heading: string, beside: string, lines: { Line }) -> ())
	local surface = Board.Face(part, name)
	local wide, high = part.Size.X * PIXELS, part.Size.Y * PIXELS
	local title = text(surface, "Heading")
	title.Position = UDim2.fromOffset(EDGE, 14); title.Size = UDim2.fromOffset(wide - EDGE * 2, 46); title.TextSize = 36
	local small = text(surface, "Beside")
	small.Position = title.Position; small.Size = title.Size; small.TextSize = 22; small.TextColor3 = FAINT
	small.TextXAlignment = Enum.TextXAlignment.Right
	local rule = Instance.new("Frame")
	rule.Name = "Rule"; rule.BorderSizePixel = 0; rule.BackgroundColor3 = FAINT; rule.Position = UDim2.fromOffset(EDGE, 64)
	rule.Size = UDim2.fromOffset(wide - EDGE * 2, 2); rule.Parent = surface
	local rows: { any } = {}
	return surface, function(heading, beside, lines)
		title.Text = heading; small.Text = beside
		local columns, each, tall = Board.Fit(#lines, high - TOP - EDGE)
		local places = columns * each
		local left = #lines - places
		local across = (wide - EDGE * 2 - (columns - 1) * 18) / columns
		local size = math.floor(tall * 0.62)
		-- With two columns the names need the room more than the word beside them.
		local rightSize = if columns == 2 then math.floor(size * 0.8) else size
		for index = 1, math.min(#lines, places) do
			local line = lines[index]
			local row = rows[index]
			if not row then
				local dot = Instance.new("Frame")
				dot.Name = "Color"; dot.BorderSizePixel = 0; dot.Parent = surface
				row = { dot = dot, left = text(surface, "Left"), right = text(surface, "Right") }
				row.right.TextXAlignment = Enum.TextXAlignment.Right
				rows[index] = row
			end
			-- The last place counts everyone who didn't fit, itself included.
			if left > 0 and index == places then line = { left = "+" .. left + 1 .. " more", faint = true } end
			local x = EDGE + (index - 1) // each * (across + 18)
			local y = TOP + (index - 1) % each * tall
			local start = if line.color then size + 4 else 0
			local words = line.right or ""
			local needs = if words == "" then 0
				else math.min(across * 0.6, TextService:GetTextSize(words, rightSize, Enum.Font.GothamBold, Vector2.new(wide, tall)).X + 8)
			row.left.Text = line.left; row.right.Text = words; row.right.TextSize = rightSize
			row.left.TextColor3 = if line.faint then FAINT else INK
			if line.color then row.dot.BackgroundColor3 = line.color end
			row.dot.Position = UDim2.fromOffset(x, y + (tall - size * 0.8) / 2); row.dot.Size = UDim2.fromOffset(size * 0.8, size * 0.8)
			-- A long name is written smaller before it is cut short.
			local space = across - start - needs
			local long = TextService:GetTextSize(line.left, size, Enum.Font.GothamBold, Vector2.new(10000, tall)).X + 4
			-- Whole sentences take two lines instead.
			local two = line.wrap == true and long > space * 1.15
			row.left.TextWrapped = two
			row.left.TextSize = if two then math.floor(math.min(size, tall * 0.44)) else math.floor(size * math.clamp(space / long, 0.65, 1))
			row.left.Position = UDim2.fromOffset(x + start, y); row.left.Size = UDim2.fromOffset(space, tall)
			row.right.Position = UDim2.fromOffset(x + across - needs, y); row.right.Size = UDim2.fromOffset(needs, tall)
			row.dot.Visible = line.color ~= nil; row.left.Visible = true; row.right.Visible = true
		end
		for index = math.min(#lines, places) + 1, #rows do
			for _, item in rows[index] do item.Visible = false end
		end
	end
end

return Board
