--!strict
-- The replay's picture: the flat map in the colors of the moment, a round badge for each ruler and a square one for each
-- army that marches without one. On the war room's wall and in Look closer. It draws whatever moment the film is at.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapCatalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local MapGeometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Recording = require(ReplicatedStorage.Shared.Util.MatchRecording)
local MapSheet = require(script.Parent.MapSheet)
local ReplayMap = {}

type Badge = { frame: TextLabel, line: Frame? }
local SIZES = { "I", "II", "III", "IV" }
local GOLD, WHITE, BLACK = Color3.fromRGB(240, 194, 80), Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local function badge(parent: Instance, level: number, square: boolean, mine: boolean): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = if square then "Army" else "Ruler"; label.AnchorPoint = Vector2.new(0.5, 0.5); label.ZIndex = level
	label:SetAttribute("SemanticColor", true)
	label.Font = Enum.Font.GothamBold; label.TextScaled = true; label.TextColor3 = WHITE; label.TextStrokeTransparency = 0.4; label.BorderSizePixel = 0
	local corner = Instance.new("UICorner"); corner.CornerRadius = if square then UDim.new(0.2, 0) else UDim.new(0.5, 0); corner.Parent = label
	local ring = Instance.new("UIStroke"); ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; ring.Color = if mine then GOLD else WHITE
	ring.Thickness = if mine then 2.5 else 1.5; ring.Parent = label
	label.Parent = parent
	return label
end

-- Fills the middle of `holder`. `me` is the badge with a gold ring. Returns what draws a film where it is now.
function ReplayMap.Hang(holder: GuiObject, people: { { name: string, color: number } }, me: number?, level: number): (film: Recording.Film) -> ()
	local map = MapCatalog.Current()
	local shape = MapSheet.Shape(map)
	local frame = Instance.new("Frame")
	frame.Name = "ReplayMap"; frame.BackgroundTransparency = 1; frame.ZIndex = level
	frame.AnchorPoint = Vector2.new(0.5, 0.5); frame.Position = UDim2.fromScale(0.5, 0.5); frame.Size = UDim2.fromScale(1, 1)
	local fit = Instance.new("UIAspectRatioConstraint")
	fit.AspectRatio = shape.wide / shape.tall; fit.Parent = frame
	frame.Parent = holder
	local paint = MapSheet.Draw(frame, map, level)
	local centers: { Vector2 } = {}
	for index, province in map.territories do
		local x, y = MapGeometry.Centroid(province.polygon)
		centers[index] = Vector2.new(x, y)
	end
	local rulers: { [number]: Badge }, armies: { [number]: Badge } = {}, {}
	local painted = -1
	local function color(film: Recording.Film, who: number): Color3
		local person = people[Recording.Root(film, who)]
		return if person and person.color > 0 then RealmColors.ByIndex(person.color) else RealmColors.Unclaimed
	end
	local function spot(at: Vector2): UDim2 return UDim2.fromScale((at.X - shape.left) / shape.wide, (at.Y - shape.top) / shape.tall) end
	local function colors(film: Recording.Film)
		local looks = {}
		for index, province in map.territories do
			local owner = film.owner[index] or 0
			local fill = if owner > 0 then color(film, owner) else RealmColors.Unclaimed
			looks[province.id] = { fill = fill, rim = fill:Lerp(BLACK, 0.45) }
		end
		paint(looks)
	end

	return function(film)
		if film.lands ~= painted then painted = film.lands; colors(film) end
		local size = math.clamp(math.floor(frame.AbsoluteSize.X * 0.042), 12, 44)
		-- Badges that would cover each other stand side by side.
		local taken: { Vector2 } = {}
		local function free(pixel: Vector2): boolean
			for _, other in taken do if math.abs(other.X - pixel.X) < size * 0.95 and math.abs(other.Y - pixel.Y) < size * 0.95 then return false end end
			return true
		end
		local function show(list: { [number]: Recording.Token }, made: { [number]: Badge }, square: boolean)
			for who, item in made do
				if not list[who] then item.frame.Visible = false; if item.line then item.line.Visible = false end end
			end
			for who, token in list do
				local person = people[who]
				if not person then continue end
				local item = made[who]
				if not item then
					item = { frame = badge(frame, level + (if who == me then 5 else 4), square, who == me), line = nil }
					if not square then item.frame.Text = person.name:sub(1, (utf8.offset(person.name, 2) or 2) - 1):upper() end
					made[who] = item
				end
				local at, goal
				if token.stops then
					local x, y = Recording.At(token.stops, film.now - token.at)
					at = Vector2.new(x, y)
					local last = token.stops[#token.stops]
					goal = Vector2.new(last.x, last.y)
				else
					at = centers[token.land]
				end
				if not at then item.frame.Visible = false; continue end
				local pixel = Vector2.new((at.X - shape.left) / shape.wide * frame.AbsoluteSize.X, (at.Y - shape.top) / shape.tall * frame.AbsoluteSize.Y)
				local across = 0
				for step = 1, 8 do
					if free(pixel + Vector2.new(across, 0)) then break end
					across = (if step % 2 == 1 then 1 else -1) * math.ceil(step / 2) * size
				end
				table.insert(taken, pixel + Vector2.new(across, 0))
				local where = spot(at)
				item.frame.Position = where + UDim2.fromOffset(across, 0); item.frame.Size = UDim2.fromOffset(size, size)
				item.frame.BackgroundColor3 = color(film, who); item.frame.Visible = true
				if not square then continue end
				item.frame.Text = SIZES[math.clamp(token.size, 1, #SIZES)]
				local line = item.line
				if not line then
					line = Instance.new("Frame")
					line.Name = "Way"; line.AnchorPoint = Vector2.new(0.5, 0.5); line.BorderSizePixel = 0; line.BackgroundColor3 = Color3.fromRGB(246, 236, 212)
					line.BackgroundTransparency = 0.25; line:SetAttribute("SemanticColor", true); line.ZIndex = level + 3; line.Parent = frame
					item.line = line
				end
				local way = if goal then (goal - at) / shape.wide * frame.AbsoluteSize.X else Vector2.zero
				line.Visible = way.Magnitude > size
				line.Size = UDim2.fromOffset(way.Magnitude, 2); line.Rotation = math.deg(math.atan2(way.Y, way.X))
				line.Position = where + UDim2.fromOffset(way.X / 2, way.Y / 2)
			end
		end
		show(film.rulers, rulers, false)
		show(film.armies, armies, true)
	end
end

return ReplayMap
