--!strict
-- A whole map drawn flat in one picture, whatever its shape: the corner map, the map on the war room's wall, and that
-- same map filling the screen. The frame it goes in should have the shape Sheet.Shape gives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapGeometry = require(ReplicatedStorage.Shared.Util.MapGeometry)
local MapTriangles = require(ReplicatedStorage.Shared.Util.MapTriangles)
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Sheet = {}

-- Sea around the land, in map units.
local EDGE = 20
local VIEW_ANGLE, THICK = 5, 6
Sheet.Sea = Color3.fromRGB(22, 61, 78)
-- For a map nobody holds land on yet: ink on parchment.
local PAPER = { Color3.fromRGB(202, 174, 118), Color3.fromRGB(190, 160, 104), Color3.fromRGB(212, 186, 132) }
local INK = Color3.fromRGB(74, 54, 34)

export type Shape = { left: number, top: number, wide: number, tall: number }
export type Look = { fill: Color3, rim: Color3 }

function Sheet.Shape(map: any): Shape
	local polygons = {}
	for _, province in map.territories do table.insert(polygons, province.polygon) end
	local x1, y1, x2, y2 = MapGeometry.MapBounds(polygons)
	return { left = x1 - EDGE, top = y1 - EDGE, wide = x2 - x1 + EDGE * 2, tall = y2 - y1 + EDGE * 2 }
end

-- Fills `frame`. Returns what paints provinces by their ID.
function Sheet.Draw(frame: GuiObject, map: any, level: number): ({ [string]: Look }) -> ()
	local shape = Sheet.Shape(map)
	local picture = Instance.new("ViewportFrame")
	picture.Name = "Land"; picture.Active = false; picture.ZIndex = level; picture.Size = UDim2.fromScale(1, 1)
	picture.BackgroundTransparency = 1; picture:SetAttribute("SemanticColor", true)
	picture.Ambient = Color3.new(1, 1, 1); picture.LightColor = Color3.new(0, 0, 0)
	picture.Parent = frame
	local fills: { [string]: { WedgePart } } = {}
	local rims: { [string]: { WedgePart } } = {}
	local painted: { [string]: Look } = {}
	for _, province in map.territories do
		local x, y = MapGeometry.Centroid(province.polygon)
		local inner = {}
		for _, point in province.polygon do table.insert(inner, { x = point.x + (x - point.x) * 0.07, y = point.y + (y - point.y) * 0.07 }) end
		rims[province.id] = MapTriangles.DrawQuad(picture, province.polygon, RealmColors.Unclaimed, "Rim", THICK, 0)
		fills[province.id] = MapTriangles.DrawQuad(picture, inner, RealmColors.Unclaimed, "Fill", THICK, THICK)
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = VIEW_ANGLE
	local middle = Vector3.new(shape.left + shape.wide / 2, 0, shape.top + shape.tall / 2)
	camera.CFrame = CFrame.lookAt(middle + Vector3.yAxis * (shape.tall / 2 / math.tan(math.rad(VIEW_ANGLE / 2)) + THICK), middle, -Vector3.zAxis)
	camera.Parent = picture; picture.CurrentCamera = camera
	return function(looks)
		for id, look in looks do
			local last = painted[id]
			if last and last.fill == look.fill and last.rim == look.rim then continue end
			painted[id] = { fill = look.fill, rim = look.rim }
			for _, part in fills[id] do part.Color = look.fill end
			for _, part in rims[id] do part.Color = look.rim end
		end
	end
end

-- The map before a match, with every name, as large as it fits in the middle of `holder`.
function Sheet.Hang(holder: GuiObject, map: any, level: number): Frame
	local shape = Sheet.Shape(map)
	local frame = Instance.new("Frame")
	frame.Name = "Sheet"; frame.BackgroundTransparency = 1; frame.ZIndex = level
	frame.AnchorPoint = Vector2.new(0.5, 0.5); frame.Position = UDim2.fromScale(0.5, 0.5); frame.Size = UDim2.fromScale(1, 1)
	local fit = Instance.new("UIAspectRatioConstraint")
	fit.AspectRatio = shape.wide / shape.tall; fit.Parent = frame
	local paint = Sheet.Draw(frame, map, level)
	local looks = {}
	local labels: { TextLabel } = {}
	for index, province in map.territories do
		looks[province.id] = { fill = PAPER[index % #PAPER + 1], rim = INK }
		local x, y = MapGeometry.Centroid(province.polygon)
		local label = Instance.new("TextLabel")
		label.Name = "PlaceName"; label.BackgroundTransparency = 1; label.ZIndex = level + 1
		label:SetAttribute("SemanticColor", true)
		label.AnchorPoint = Vector2.new(0.5, 0.5); label.Position = UDim2.fromScale((x - shape.left) / shape.wide, (y - shape.top) / shape.tall)
		label.Font = Enum.Font.GothamBold; label.TextColor3 = INK; label.Text = province.displayName
		label.Parent = frame
		table.insert(labels, label)
	end
	paint(looks)
	local function size()
		-- A province's name is about as wide as the province.
		local text = math.clamp(math.floor(map.provinceSize / shape.wide * frame.AbsoluteSize.X * 0.17), 6, 22)
		for _, label in labels do label.TextSize = text; label.Size = UDim2.fromOffset(text * 9, text + 4) end
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
	frame.Parent = holder
	size()
	return frame
end

return Sheet
