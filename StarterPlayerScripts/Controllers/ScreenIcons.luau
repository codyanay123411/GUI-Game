--!strict
-- Every picture on a button, drawn with lines, so nothing is uploaded and all are sharp at any size.
-- Shapes are on a 24 by 24 sheet. "o" is a circle: middle and radius. A line ending in "z" closes.
local Icons = {}

local SHAPES: { [string]: { string } } = {
	None = {},
	Crown = { "3 7 7.5 12.5 12 4 16.5 12.5 21 7 19 19 5 19 z" },
	People = { "o 9 7.5 3.6", "2.5 20 4 15.5 9 13.5 14 15.5 15.5 20", "o 17 9 2.7", "18 14 20.5 15.5 21.5 19" },
	Chat = { "3 4 21 4 21 16 12 16 7 21 7 16 3 16 z" },
	Attack = { "4 3 17 16", "20 3 7 16", "13.5 19.5 20.5 12.5", "10.5 19.5 3.5 12.5", "17 16 20.5 20.5", "7 16 3.5 20.5" },
	Sail = { "2.5 15 21.5 15 17.5 20.5 6.5 20.5 z", "12 2.5 12 15", "12 3.5 19 11.5 12 11.5" },
	Betray = { "4 3.5 20 3.5 20 12 12 21 4 12 z", "13 3.5 9.5 9 14 12 11 20" },
	Build = { "4 21 13 11", "8.5 8.5 13.5 3.5 21 10.5 17 14.5 z" },
	Recruit = { "o 9.5 7.5 4", "2.5 20.5 4 15 9.5 13.5 13 14.5", "18 13 18 21", "14 17 22 17" },
	Flag = { "5 2.5 5 21.5", "5 4 20 4 16 8.5 20 13 5 13" },
	Go = { "3 12 20.5 12", "13.5 5 20.5 12 13.5 19" },
	Back = { "20.5 20 20.5 9.5 4 9.5", "9.5 4 4 9.5 9.5 15" },
	Coin = { "o 12 12 9", "12 7 12 17", "15 9 10.5 8.5 10 11 14 13 13.5 15.5 9 15" },
	Alliance = { "o 8.5 12 5.7", "o 15.5 12 5.7" },
	Scroll = { "6 3 19 3 19 21 6 21 z", "9.5 8.5 15.5 8.5", "9.5 12.5 15.5 12.5", "9.5 16.5 13 16.5" },
	Shield = { "4 3.5 20 3.5 20 12 12 21 4 12 z" },
	Gift = { "4 10.5 20 10.5 20 21 4 21 z", "12 10.5 12 21", "2.5 6.5 21.5 6.5 21.5 10.5 2.5 10.5 z", "12 6.5 7 2.5", "12 6.5 17 2.5" },
	Castle = { "3.5 20.5 3.5 4.5 7.5 4.5 7.5 8 10 8 10 4.5 14 4.5 14 8 16.5 8 16.5 4.5 20.5 4.5 20.5 20.5 z", "9.5 20.5 9.5 14.5 14.5 14.5 14.5 20.5" },
	Settings = { "o 12 12 3", "o 12 12 6.8", "12 2 12 5.2", "12 18.8 12 22", "2 12 5.2 12", "18.8 12 22 12", "5 5 7.2 7.2", "16.8 16.8 19 19", "19 5 16.8 7.2", "7.2 16.8 5 19" },
	Leave = { "14 7 14 3 4 3 4 21 14 21 14 17", "9 12 21 12", "17 8 21 12 17 16" },
	Find = { "o 12 12 6.5", "12 2 12 8", "12 16 12 22", "2 12 8 12", "16 12 22 12" },
	Look = { "2 12 7 6.5 12 5 17 6.5 22 12 17 17.5 12 19 7 17.5 z", "o 12 12 3" },
	Map = { "3 6 9 3.5 15 6 21 3.5 21 18 15 20.5 9 18 3 20.5 z", "9 3.5 9 18", "15 6 15 20.5" },
	Clock = { "o 12 12 9", "12 6.5 12 12 16 14.5" },
	Close = { "5 5 19 19", "19 5 5 19" },
	Yes = { "4 12.5 9.5 18.5 20.5 5.5" },
	Vote = { "4 4 20 4 20 20 4 20 z", "8 12 11 15.5 16.5 8.5" },
	Walk = { "o 13 4.5 2.3", "12.5 8.5 11 14 15 17 15.5 22", "11 14 8.5 18 5 20.5", "7.5 12.5 12.5 8.5 16 12 19 12.5" },
	Info = { "o 12 12 9", "12 11 12 17", "12 6.8 12 7.6" },
	Repair = { "12 2.5 12 21.5", "2.5 12 21.5 12" },
	Farm = { "12 21 12 5", "12 9 7.5 4.5", "12 9 16.5 4.5", "12 14 6.5 9.5", "12 14 17.5 9.5", "12 19 6.5 14.5", "12 19 17.5 14.5" },
	Town = { "2.5 20.5 2.5 12 7.5 7 12.5 12 12.5 20.5 z", "12.5 11 12.5 8 17 3.5 21.5 8 21.5 20.5 12.5 20.5" },
	Kneel = { "12 3 12 15", "6.5 9.5 12 15 17.5 9.5", "4 20.5 20 20.5" },
}

local ROUND = 0.5523
local function at(x: number, y: number): UDim2 return UDim2.fromScale(x / 24, y / 24) end
local function points(shape: string): ({ Path2DControlPoint }, boolean)
	local list = {}
	local numbers = {}
	for word in shape:gmatch("[%d%.]+") do table.insert(numbers, tonumber(word) :: number) end
	if shape:sub(1, 1) == "o" then
		local x, y, r = numbers[1], numbers[2], numbers[3]
		local k = r * ROUND
		table.insert(list, Path2DControlPoint.new(at(x, y - r), at(-k, 0), at(k, 0)))
		table.insert(list, Path2DControlPoint.new(at(x + r, y), at(0, -k), at(0, k)))
		table.insert(list, Path2DControlPoint.new(at(x, y + r), at(k, 0), at(-k, 0)))
		table.insert(list, Path2DControlPoint.new(at(x - r, y), at(0, k), at(0, -k)))
		return list, true
	end
	for index = 1, #numbers - 1, 2 do table.insert(list, Path2DControlPoint.new(at(numbers[index], numbers[index + 1]))) end
	return list, shape:sub(-1) == "z"
end

-- A square frame holding the drawing. Place and size it like any frame.
function Icons.Draw(parent: Instance, name: string, color: Color3, thickness: number?): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Icon"; holder.BackgroundTransparency = 1; holder.BorderSizePixel = 0; holder.Active = false
	holder:SetAttribute("SemanticColor", true)
	holder.Parent = parent
	Icons.Set(holder, name, color, thickness)
	return holder
end
-- Another drawing, or another color, in the same frame.
function Icons.Set(holder: Frame, name: string, color: Color3, thickness: number?)
	if holder:GetAttribute("Icon") ~= name then
		holder:SetAttribute("Icon", name)
		holder:ClearAllChildren()
		for _, shape in SHAPES[name] or SHAPES.Info do
			local path = Instance.new("Path2D")
			local list, closed = points(shape)
			path.Closed = closed
			path.Parent = holder
			path:SetControlPoints(list)
		end
	end
	for _, path in holder:GetChildren() do
		if path:IsA("Path2D") then path.Color3 = color; path.Thickness = thickness or 2 end
	end
end
function Icons.Has(name: string): boolean return SHAPES[name] ~= nil end

return Icons
