--!strict
-- A ruler on foot, in every 3D place players walk in. Made of pieces that turn around fixed joints, so a look is only a
-- set of pieces: a skin swaps some or all of them and nothing here changes.
-- A look is a folder in ReplicatedStorage.RulerLooks holding one MeshPart for each piece below, by name, each with the
-- attribute Middle: the middle of its mesh measured from its joint, in meters. A look may leave pieces out.
-- HeadCrown is worn instead of Head by Kings and Emperors.
-- Until a look is there, plain blocks stand in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Figure = {}

-- Studs in one meter: 5.6 studs to the top of the helm.
local SCALE = 2.9
Figure.Height = 1.92 * SCALE
-- Joints in meters: right, up from the ground, back.
local HIP = Vector3.new(0, 0.95, 0)
local function side(x: number, y: number, z: number, way: number): Vector3 return Vector3.new(x * way, y, z) end
local JOINTS: { [string]: Vector3 } = {
	Body = HIP, Tabard = HIP, Head = Vector3.new(0, 1.52, 0.01), Cloak = Vector3.new(0, 1.48, 0.1),
	SkirtFront = Vector3.new(0, 1.04, -0.1), SkirtBack = Vector3.new(0, 1.04, 0.1),
}
for name, way in { R = 1, L = -1 } do
	JOINTS["UpperArm" .. name] = side(0.215, 1.435, 0.01, way); JOINTS["LowerArm" .. name] = side(0.265, 1.15, 0.02, way)
	JOINTS["UpperLeg" .. name] = side(0.105, 0.93, 0, way); JOINTS["LowerLeg" .. name] = side(0.115, 0.5, -0.005, way)
end
-- These take the ruler's color.
local TINTED = { Tabard = true, SkirtFront = true, SkirtBack = true, Cloak = true }
-- Roblox's importer turns every model halfway round.
local MESH_TURN = CFrame.Angles(0, math.pi, 0)

local SKIN, MAIL, LEATHER = Color3.fromRGB(196, 152, 120), Color3.fromRGB(112, 114, 118), Color3.fromRGB(92, 62, 38)
-- Size, middle from the joint, and color.
local BLOCKS: { [string]: { any } } = {
	Head = { Vector3.new(0.21, 0.27, 0.22), Vector3.new(0, 0.17, 0), SKIN },
	Tabard = { Vector3.new(0.4, 0.68, 0.25), Vector3.new(0, 0.2, 0), MAIL },
}
for _, name in { "R", "L" } do
	local way = if name == "R" then 1 else -1
	BLOCKS["UpperArm" .. name] = { Vector3.new(0.13, 0.34, 0.14), side(0.03, -0.12, 0, way), MAIL }
	BLOCKS["LowerArm" .. name] = { Vector3.new(0.11, 0.38, 0.12), side(0, -0.17, 0, way), LEATHER }
	BLOCKS["UpperLeg" .. name] = { Vector3.new(0.165, 0.46, 0.18), side(0.005, -0.21, 0, way), MAIL }
	BLOCKS["LowerLeg" .. name] = { Vector3.new(0.13, 0.5, 0.17), side(0, -0.25, -0.02, way), LEATHER }
end

type Item = { part: BasePart, name: string, offset: CFrame }
export type Figure = { model: Model, head: BasePart, items: { Item }, phase: number, stride: number, seed: number }

local function plain(part: BasePart)
	part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CanQuery = false; part.CastShadow = false
end

function Figure.New(color: Color3, look: string?, crowned: boolean?): Figure
	local model = Instance.new("Model")
	model.Name = "Ruler"
	local items: { Item } = {}
	local looks = ReplicatedStorage:FindFirstChild("RulerLooks")
	local plainLook = looks and looks:FindFirstChild("Default")
	local pieces = looks and (looks:FindFirstChild(look or "Default") or plainLook)
	for name in JOINTS do
		local part: BasePart, offset: CFrame
		local mesh = pieces and pieces:FindFirstChild(name)
		-- Rank always shows, so a look without its own crown borrows the plain one.
		if name == "Head" and crowned and pieces then mesh = pieces:FindFirstChild("HeadCrown") or plainLook:FindFirstChild("HeadCrown") or mesh end
		if mesh and mesh:IsA("MeshPart") then
			local copy = mesh:Clone()
			copy.Size *= SCALE
			local middle = copy:GetAttribute("Middle")
			offset = CFrame.new((if typeof(middle) == "Vector3" then middle else Vector3.zero) * SCALE)
				* (if copy:GetAttribute("Straight") then CFrame.identity else MESH_TURN)
			if TINTED[name] then copy.Color = color end
			part = copy
		elseif not pieces and BLOCKS[name] then
			local block = BLOCKS[name]
			local made = Instance.new("Part")
			made.Size = block[1] * SCALE; made.Color = if TINTED[name] then color else block[3]
			made.Material = Enum.Material.SmoothPlastic
			offset = CFrame.new(block[2] * SCALE)
			part = made
		else
			continue
		end
		plain(part)
		part.Name = name; part.Parent = model
		table.insert(items, { part = part, name = name, offset = offset })
	end
	return { model = model, head = model:FindFirstChild("Head") :: BasePart, items = items, phase = 0, stride = 0, seed = math.random() * 6 }
end

local function at(point: Vector3): CFrame return CFrame.new(point * SCALE) end
-- Standing still or walking, on `ground` facing the way it looks. `speed` in studs a second. Fills `parts` and `frames`.
function Figure.Pose(figure: Figure, ground: CFrame, speed: number, step: number, now: number, parts: { BasePart }, frames: { CFrame })
	figure.stride += (math.clamp(speed / 8, 0, 1) - figure.stride) * math.min(1, step * 10)
	-- One stride covers what the legs reach, so the feet don't slide.
	figure.phase = (figure.phase + speed * step * math.pi / 2.7) % (math.pi * 2)
	local stride, swing, bend = figure.stride, math.sin(figure.phase), math.cos(figure.phase)
	local breath = math.sin(now * 1.4 + figure.seed) * (1 - stride)
	local root = ground * CFrame.new(0, -0.03 * SCALE * stride * math.abs(swing), 0)
	local body = root * at(HIP) * CFrame.Angles(-0.04 * stride + 0.008 * breath, 0.08 * swing * stride, 0) * at(-HIP)
	local placed: { [string]: CFrame } = { Body = body * at(HIP) }
	placed.Tabard = placed.Body
	placed.Head = body * at(JOINTS.Head) * CFrame.Angles(0, -0.06 * swing * stride + 0.12 * math.sin(now * 0.5 + figure.seed * 3) * (1 - stride), 0)
	placed.Cloak = body * at(JOINTS.Cloak) * CFrame.Angles(-(0.03 + 0.16 * stride + 0.03 * math.sin(2 * figure.phase) * stride + 0.01 * breath), 0, 0)
	local forward, back = 0, 0
	for name, way in { R = 1, L = -1 } do
		local hip = 0.48 * swing * way * stride
		forward = math.max(forward, hip); back = math.min(back, hip)
		local thigh, shin = JOINTS["UpperLeg" .. name], JOINTS["LowerLeg" .. name]
		placed["UpperLeg" .. name] = root * at(thigh) * CFrame.Angles(hip, 0, 0)
		placed["LowerLeg" .. name] = placed["UpperLeg" .. name] * at(shin - thigh) * CFrame.Angles(-(0.12 + 0.75 * math.max(0, bend * way)) * stride, 0, 0)
		local shoulder, elbow = JOINTS["UpperArm" .. name], JOINTS["LowerArm" .. name]
		placed["UpperArm" .. name] = body * at(shoulder) * CFrame.Angles(0, 0, 0.05 * way) * CFrame.Angles(-0.4 * swing * way * stride, 0, 0)
		placed["LowerArm" .. name] = placed["UpperArm" .. name] * at(elbow - shoulder) * CFrame.Angles(0.16 + 0.3 * stride - 0.12 * stride * swing * way, 0, 0)
	end
	placed.SkirtFront = body * at(JOINTS.SkirtFront) * CFrame.Angles(forward * 0.95, 0, 0)
	placed.SkirtBack = body * at(JOINTS.SkirtBack) * CFrame.Angles(back * 0.95, 0, 0)
	for _, item in figure.items do
		table.insert(parts, item.part)
		table.insert(frames, placed[item.name] * item.offset)
	end
end

return Figure
