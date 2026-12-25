--!strict
-- Draws a ruler for everyone in this player's room, over the unseen body that carries them, with their name above it
-- and what they say for a few seconds. Works in any room RoomService builds.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local RealmColors = require(ReplicatedStorage.Shared.Config.RealmColors)
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Figure = require(script.Parent.RulerFigure)
local Figures = {}

local SAY_SECONDS, LONGEST = 6, 90
type Person = { figure: Figure.Figure, root: BasePart, humanoid: Humanoid, last: Vector3, speed: number, words: TextLabel, wordsUntil: number }
local people: { [Instance]: Person } = {}
local player = Players.LocalPlayer
local folder: Folder? = nil

local function tag(figure: Figure.Figure, name: string): TextLabel
	local board = Instance.new("BillboardGui")
	board.Name = "Name"; board.Adornee = figure.head; board.Size = UDim2.fromOffset(230, 90)
	board.StudsOffsetWorldSpace = Vector3.new(0, 1.1, 0); board.SizeOffset = Vector2.new(0, 0.5); board.MaxDistance = 80
	local stack = Instance.new("UIListLayout")
	stack.VerticalAlignment = Enum.VerticalAlignment.Bottom; stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.SortOrder = Enum.SortOrder.LayoutOrder; stack.Padding = UDim.new(0, 4); stack.Parent = board
	local words = Instance.new("TextLabel")
	words.Name = "Words"; words.LayoutOrder = 1; words.Visible = false; words.AutomaticSize = Enum.AutomaticSize.XY
	words.BackgroundColor3 = Color3.fromRGB(240, 236, 226); words.TextColor3 = Color3.fromRGB(34, 32, 30)
	words.TextSize = Theme.AppliedTextSize(14); words.TextWrapped = true; words.Font = Enum.Font.GothamMedium
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8); pad.PaddingTop = UDim.new(0, 4); pad.PaddingBottom = UDim.new(0, 4); pad.Parent = words
	local most = Instance.new("UISizeConstraint"); most.MaxSize = Vector2.new(220, 64); most.Parent = words
	local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0, 8); round.Parent = words
	words.Parent = board
	local label = Instance.new("TextLabel")
	label.Name = "Who"; label.LayoutOrder = 2; label.BackgroundTransparency = 1; label.Size = UDim2.new(1, 0, 0, 18)
	label.Font = Enum.Font.GothamBold; label.TextSize = Theme.AppliedTextSize(14); label.TextColor3 = Color3.new(1, 1, 1); label.TextStrokeTransparency = 0.4
	label.Text = name; label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = board
	board.Parent = figure.model
	return words
end

local function remove(body: Instance)
	local person = people[body]
	if not person then return end
	people[body] = nil
	person.figure.model:Destroy()
end
local function consider(body: Instance)
	local here = player:GetAttribute("InRoom")
	local wanted = here ~= nil and body:GetAttribute("Room") == here
	if not wanted then remove(body); return end
	if people[body] or not body:IsA("Model") then return end
	local root, humanoid = body:FindFirstChild("HumanoidRootPart"), body:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		-- Still arriving on this screen.
		task.delay(0.2, function() if body.Parent then consider(body) end end)
		return
	end
	local figure = Figure.New(RealmColors.ByIndex(tonumber(body:GetAttribute("RoomColor")) or 1), body:GetAttribute("RulerLook"), body:GetAttribute("Crowned") == true)
	people[body] = { figure = figure, root = root :: BasePart, humanoid = humanoid, last = (root :: BasePart).Position, speed = 0,
		words = tag(figure, body:GetAttribute("PersonName") or ""), wordsUntil = 0 }
	figure.model.Parent = folder
end
local function all() for _, body in CollectionService:GetTagged("RoomPerson") do consider(body) end end

-- `text` must already have gone through Roblox's filter.
function Figures.Say(userId: number, text: string)
	for body, person in people do
		if body:GetAttribute("PersonId") ~= userId then continue end
		person.words.Text = if #text > LONGEST then text:sub(1, (utf8.offset(text, 0, LONGEST) or LONGEST) - 1) .. "\u{2026}" else text
		person.words.Visible = true
		person.wordsUntil = os.clock() + SAY_SECONDS
	end
end

function Figures.Start()
	local made = Instance.new("Folder")
	made.Name = "RoomFigures"; made.Parent = workspace
	folder = made
	local function watch(body: Instance)
		body:GetAttributeChangedSignal("Room"):Connect(function() consider(body) end)
		-- Another head or another look is another figure.
		for _, name in { "Crowned", "RulerLook" } do
			body:GetAttributeChangedSignal(name):Connect(function() remove(body); consider(body) end)
		end
		consider(body)
	end
	CollectionService:GetInstanceAddedSignal("RoomPerson"):Connect(watch)
	for _, body in CollectionService:GetTagged("RoomPerson") do watch(body) end
	CollectionService:GetInstanceRemovedSignal("RoomPerson"):Connect(remove)
	player:GetAttributeChangedSignal("InRoom"):Connect(all)
	all()
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	RunService.PreRender:Connect(function(step)
		if next(people) == nil then return end
		table.clear(parts); table.clear(frames)
		local now = os.clock()
		for body, person in people do
			local root = person.root
			if not root.Parent then remove(body); continue end
			local place = root.Position
			local moved = (place - person.last) * Vector3.new(1, 0, 1)
			person.last = place
			-- Smoothed, because other people's bodies move in small jumps. A jump across the room is an arrival, not a walk.
			local speed = if moved.Magnitude > 6 or step <= 0 then 0 else moved.Magnitude / step
			person.speed += (speed - person.speed) * math.min(1, step * 12)
			local ground = place - Vector3.yAxis * (root.Size.Y / 2 + person.humanoid.HipHeight)
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			Figure.Pose(person.figure, CFrame.lookAlong(ground, if look.Magnitude > 0.01 then look else -Vector3.zAxis), if person.speed < 0.4 then 0 else person.speed, step, now, parts, frames)
			if person.words.Visible and now > person.wordsUntil then person.words.Visible = false end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return Figures
