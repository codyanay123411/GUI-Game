--!strict
-- The Oathbound Realms crest, drawn from interface shapes and text: no image, so it is sharp at any size.
-- Lives in ReplicatedFirst because the loading screen needs it before anything else has arrived.
local RunService = game:GetService("RunService")
local Crest = {}

local GOLD = Color3.fromRGB(232, 186, 72)
local GOLD_LIGHT = Color3.fromRGB(246, 220, 142)
local GOLD_DEEP = Color3.fromRGB(201, 152, 47)
local CROWN = Color3.fromRGB(238, 197, 92)
local NAVY_EDGE = Color3.fromRGB(23, 35, 56)
local NAVY = Color3.fromRGB(27, 42, 68)
local RED = Color3.fromRGB(165, 42, 56)
local RED_DEEP = Color3.fromRGB(126, 29, 42)
local RED_FOLD = Color3.fromRGB(92, 22, 32)
local CREAM = Color3.fromRGB(244, 230, 194)
local SERIF = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)

local order = 0
-- Positions and sizes are shares of the parent, measured from the middle of the shape.
local function shape(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3): Frame
	order += 1
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(w, h)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.ZIndex = order
	frame.Parent = parent
	return frame
end

local function round(frame: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
end

local function fade(item: Instance, top: Color3, bottom: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Rotation = 90
	gradient.Parent = item
end

local function group(parent: Instance, name: string, x: number, y: number, w: number, h: number): Frame
	local frame = shape(parent, name, x, y, w, h, GOLD)
	frame.BackgroundTransparency = 1
	return frame
end

-- A flat-topped shield: a block with a square turned on its point below it.
local function shield(parent: Instance, name: string, scale: number, color: Color3)
	local box = group(parent, name, 0.5, 0.47, scale, scale)
	box.AnchorPoint = Vector2.new(0.5, 0.47)
	local top = shape(box, "Top", 0.5, 0.1, 1, 0.2, color)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = top
	shape(box, "Block", 0.5, 0.305, 1, 0.41, color)
	shape(box, "Point", 0.5, 0.51, 0.707, 0.707, color).Rotation = 45
end

local function ring(parent: Instance, name: string, size: number, faint: number): UIStroke
	local frame = group(parent, name, 0.5, 0.5, size, size)
	round(frame)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(GOLD_LIGHT, GOLD)
	gradient.Transparency = NumberSequence.new(faint, 0.92)
	gradient.Rotation = 90
	gradient.Parent = stroke
	return stroke
end

-- Fills `parent` with the crest, kept square and centred. Size the parent to size the crest.
function Crest.Build(parent: Instance): Frame
	local root = group(parent, "Crest", 0.5, 0.5, 1, 1)
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = root
	local body = group(root, "Body", 0.5, 0.5, 1, 1)
	local breathe = Instance.new("UIScale")
	breathe.Name = "Breathe"
	breathe.Parent = body

	-- A soft glow: faint discs stacked so the middle is brightest.
	for step = 0, 29 do
		local size = 1.75 - step * 0.04
		local disc = shape(body, "Glow", 0.5, 0.5, size, size, GOLD)
		disc.BackgroundTransparency = 0.993
		round(disc)
	end
	local outer = ring(body, "Ring", 1.2, 0)
	local inner = ring(body, "RingInner", 1.11, 0.55)

	local shieldBox = group(body, "Shield", 0.5, 0.55, 0.68, 0.68)
	shield(shieldBox, "Edge", 1, GOLD)
	shield(shieldBox, "Rim", 0.93, NAVY_EDGE)
	shield(shieldBox, "Line", 0.85, GOLD_DEEP)
	shield(shieldBox, "Field", 0.825, NAVY)

	for _, x in { 0.324, 0.412, 0.5, 0.588, 0.676 } do
		shape(body, "CrownPoint", x, 0.08, 0.0622, 0.0622, CROWN).Rotation = 45
		round(shape(body, "CrownPearl", x, 0.028, 0.028, 0.028, GOLD_LIGHT))
	end
	fade(shape(body, "CrownBody", 0.5, 0.12, 0.44, 0.08, Color3.new(1, 1, 1)), CROWN, GOLD_DEEP)
	shape(body, "CrownBand", 0.5, 0.173, 0.48, 0.026, GOLD_LIGHT)
	round(shape(body, "CrownJewel", 0.5, 0.12, 0.036, 0.036, RED))

	order += 1
	local letters = Instance.new("TextLabel")
	letters.Name = "Letters"
	letters.AnchorPoint = Vector2.new(0.5, 0.5)
	letters.Position = UDim2.fromScale(0.5, 0.44)
	letters.Size = UDim2.fromScale(0.6, 0.27)
	letters.BackgroundTransparency = 1
	letters.FontFace = SERIF
	letters.Text = "OR"
	letters.TextColor3 = Color3.new(1, 1, 1)
	letters.TextScaled = true
	letters.ZIndex = order
	letters.Parent = body
	fade(letters, GOLD_LIGHT, GOLD)

	shape(body, "FoldLeft", 0.02, 0.755, 0.08, 0.14, RED_FOLD)
	shape(body, "FoldRight", 0.98, 0.755, 0.08, 0.14, RED_FOLD)
	local banner = shape(body, "Banner", 0.5, 0.72, 0.96, 0.16, Color3.new(1, 1, 1))
	fade(banner, RED, RED_DEEP)
	for _, y in { 0.02, 0.98 } do
		local line = shape(banner, "Trim", 0.5, y, 1, 0.04, GOLD)
		local atLeast = Instance.new("UISizeConstraint")
		atLeast.MinSize = Vector2.new(0, 1)
		atLeast.Parent = line
	end
	local word = letters:Clone()
	word.Name = "Word"
	word.Text = "OATHBOUND"
	word.TextColor3 = CREAM
	word.Position = UDim2.fromScale(0.5, 0.5)
	word.Size = UDim2.fromScale(0.86, 0.62)
	order += 1
	word.ZIndex = order
	local old = word:FindFirstChildOfClass("UIGradient")
	if old then old:Destroy() end
	word.Parent = banner

	-- Line widths are in pixels, so they follow the crest's size.
	local function resize()
		local width = root.AbsoluteSize.X
		outer.Thickness = math.max(2, width * 0.014)
		inner.Thickness = math.max(1, width * 0.005)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	return root
end

-- Turns the rings and lets the crest swell slightly. Returns a function that stops it.
function Crest.Animate(crest: Frame): () -> ()
	local body = crest:FindFirstChild("Body") :: Frame
	local breathe = body:FindFirstChild("Breathe") :: UIScale
	local outer = (body:FindFirstChild("Ring") :: Frame):FindFirstChildOfClass("UIStroke") :: UIStroke
	local inner = (body:FindFirstChild("RingInner") :: Frame):FindFirstChildOfClass("UIStroke") :: UIStroke
	local outerSweep = outer:FindFirstChildOfClass("UIGradient") :: UIGradient
	local innerSweep = inner:FindFirstChildOfClass("UIGradient") :: UIGradient
	local elapsed = 0
	local connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		outerSweep.Rotation = (90 + elapsed * 138) % 360
		innerSweep.Rotation = (90 - elapsed * 60) % 360
		breathe.Scale = 1 + 0.015 * (1 - math.cos(elapsed * math.pi * 2 / 3.6))
	end)
	return function()
		connection:Disconnect()
	end
end

return Crest
