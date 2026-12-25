--!strict
-- How far from the camera this device really draws. Roblox gives games no way to read the graphics level, so this
-- shows a few plain balls and sees whether the count of drawn triangles goes up.
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Distance = {}

local STEPS = { 600, 1100, 1700, 2300, 3000, 4000 }
-- What Roblox promises at the lowest level.
Distance.Shortest = 500
-- An empty place in the sky to measure in while the loading screen is up.
local SKY = Vector3.new(6000, 30000, 0)
local FRAMES = 8

local function ball(at: Vector3, size: number, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = "DrawTest"; part.Shape = Enum.PartType.Ball; part.Anchored = true
	part.CanCollide = false; part.CanTouch = false; part.CanQuery = false; part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Size = Vector3.one * size; part.Position = at; part.Parent = parent
	return part
end
-- The middle of a few readings, so one odd frame doesn't matter.
local function count(): number
	for _ = 1, FRAMES do RunService.RenderStepped:Wait() end
	local seen = {}
	for _ = 1, 5 do table.insert(seen, Stats.SceneTriangleCount); RunService.RenderStepped:Wait() end
	table.sort(seen)
	return seen[3]
end

-- The farthest distance that is drawn, or nothing when it can't be told, such as in a minimized window.
-- Takes the camera for about a second, so only while the loading screen covers it.
function Distance.Measure(): number?
	local camera = workspace.CurrentCamera
	if not camera then return nil end
	local before = camera.CFrame
	RunService:BindToRenderStep("MapDrawDistance", Enum.RenderPriority.Last.Value + 5, function()
		camera.CFrame = CFrame.new(SKY); camera.Focus = CFrame.new(SKY - Vector3.zAxis * 10)
	end)
	local folder = Instance.new("Folder")
	folder.Name = "DrawTest"; folder.Parent = workspace
	local empty = count()
	ball(SKY - Vector3.zAxis * 100, 1, folder)
	local one = count() - empty
	local reach: number? = nil
	if one > 0 then
		for index, away in STEPS do
			-- Beside each other, so none hides another.
			ball(SKY + Vector3.new((index - 3.5) * away * 0.03, away * 0.05, -away), away * 0.01, folder)
		end
		local drawn = math.round((count() - empty - one) / one)
		reach = if drawn <= 0 then Distance.Shortest elseif drawn >= #STEPS then math.huge else STEPS[drawn]
	end
	folder:Destroy()
	RunService:UnbindFromRenderStep("MapDrawDistance")
	camera.CFrame = before
	return reach
end

-- Roblox may lower the level during play. Whether something `away` ahead of the camera is still drawn, or nothing if
-- it can't be told. The balls are almost clear and shown for a moment.
function Distance.StillDraws(away: number): boolean?
	local camera = workspace.CurrentCamera
	if not camera then return nil end
	local place, answers = camera.CFrame, {}
	for _, far in { away * 0.2, away } do
		local gained = 0
		for _ = 1, 3 do
			local without = count()
			local folder = Instance.new("Folder")
			folder.Name = "DrawTest"; folder.Parent = workspace
			for side = -1, 1, 2 do ball(place * Vector3.new(side * far * 0.03, 0, -far), far * 0.004, folder).Transparency = 0.985 end
			gained += count() - without
			folder:Destroy()
		end
		table.insert(answers, gained)
	end
	if answers[1] <= 0 then return nil end
	return answers[2] > answers[1] * 0.4
end

return Distance
