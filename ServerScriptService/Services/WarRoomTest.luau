--!strict
-- War room, step 1: a plain test room, to try walking in and out and to measure it. Studio only, and only while the
-- attribute WarRoomTest on Workspace is true. WarRoomTestBots (0 to 15) fills it with walking stand-ins.
-- Step 2 replaces this file; RoomService stays.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Test = {}

local WIDE, LONG, HIGH = 48, 36, 18
local STONE, WOOD, DARK = Color3.fromRGB(116, 112, 106), Color3.fromRGB(96, 66, 42), Color3.fromRGB(58, 42, 30)
-- Far from the campaign map and its small copy, so neither is ever in the other's view.
local PLACE = CFrame.new(-6000, 200, 0)

local function blocks(): { any }
	local list = {}
	local function add(name: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, light: number?)
		table.insert(list, { name = name, size = size, at = at, color = color, material = material, light = light })
	end
	add("Floor", Vector3.new(WIDE, 1, LONG), Vector3.new(0, -0.5, 0), WOOD, Enum.Material.WoodPlanks)
	add("Ceiling", Vector3.new(WIDE, 1, LONG), Vector3.new(0, HIGH + 0.5, 0), DARK, Enum.Material.WoodPlanks)
	for _, side in { -1, 1 } do
		add("Wall", Vector3.new(1, HIGH, LONG), Vector3.new(side * (WIDE + 1) / 2, HIGH / 2, 0), STONE, Enum.Material.Cobblestone)
		add("Wall", Vector3.new(WIDE, HIGH, 1), Vector3.new(0, HIGH / 2, side * (LONG + 1) / 2), STONE, Enum.Material.Cobblestone)
		add("Board", Vector3.new(9, 8, 0.4), Vector3.new(side * 17.5, 7.5, -LONG / 2 + 0.2), WOOD, Enum.Material.Wood)
		for _, along in { -1, 1 } do add("Torch", Vector3.new(0.5, 1.6, 0.5), Vector3.new(side * (WIDE / 2 - 0.6), 9, along * 9), Color3.fromRGB(255, 170, 80), Enum.Material.Neon, 34) end
	end
	for index = -2, 2 do add("Beam", Vector3.new(1.2, 1.4, LONG), Vector3.new(index * 10, HIGH - 0.7, 0), DARK, Enum.Material.Wood) end
	add("MapFrame", Vector3.new(23, 13.5, 0.4), Vector3.new(0, 8.8, -LONG / 2 + 0.2), DARK, Enum.Material.Wood)
	add("Map", Vector3.new(21.5, 12, 0.4), Vector3.new(0, 8.8, -LONG / 2 + 0.4), Color3.fromRGB(22, 61, 78))
	add("TableTop", Vector3.new(16, 0.6, 5), Vector3.new(0, 3, -LONG / 2 + 6), WOOD, Enum.Material.Wood)
	for _, x in { -7, 7 } do for _, z in { -2, 2 } do add("TableLeg", Vector3.new(0.7, 2.7, 0.7), Vector3.new(x, 1.35, -LONG / 2 + 6 + z), DARK, Enum.Material.Wood) end end
	-- Keeps people from walking through the table.
	table.insert(list, { name = "TableBlock", size = Vector3.new(16, 8, 5), at = Vector3.new(0, 4, -LONG / 2 + 6), color = WOOD, unseen = true })
	add("Door", Vector3.new(6, 10, 0.4), Vector3.new(0, 5, LONG / 2 - 0.2), DARK, Enum.Material.WoodPlanks)
	return list
end

function Test.Start()
	if not RunService:IsStudio() or workspace:GetAttribute("WarRoomTest") ~= true then return end
	local Rooms = require(script.Parent.RoomService)
	-- Facing the map, with the door behind.
	local room = Rooms.Build("WarRoom", PLACE, CFrame.new(0, 3.5, 6), blocks())
	local remote = Instance.new("RemoteEvent")
	remote.Name = "WarRoomTest"; remote.Parent = ReplicatedStorage:WaitForChild("Remotes")
	remote.OnServerEvent:Connect(function(player, action)
		if action == "Enter" then Rooms.Enter(room, player) elseif action == "Leave" then Rooms.Leave(player) end
	end)
	local bots = math.clamp(tonumber(workspace:GetAttribute("WarRoomTestBots")) or 0, 0, 15)
	if bots == 0 then return end
	task.spawn(function()
		local first = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
		if not first.Character then first.CharacterAdded:Wait() end
		local own = (first.Character :: Model):WaitForChild("Humanoid") :: Humanoid
		-- The tester's own look, with other sizes and skin, so each costs what a real player costs.
		local dice = Random.new(4)
		for index = 1, bots do
			local look = own:GetAppliedDescription()
			local skin = Color3.fromHSV(0.07, dice:NextNumber(0.25, 0.6), dice:NextNumber(0.35, 0.95))
			for _, part in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do (look :: any)[part] = skin end
			look.HeightScale = dice:NextNumber(0.92, 1.05)
			local body = Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
			body.Name = "StandIn" .. index
			local humanoid = body:FindFirstChildOfClass("Humanoid") :: Humanoid
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			body.Parent = workspace
			Rooms.Place(room, body)
			local root = body.PrimaryPart
			if root then root:SetNetworkOwner(nil) end
			-- Roblox's own standing and walking.
			local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
			animator.Parent = humanoid
			local moves = {}
			for name, id in { stand = 507766388, walk = 507777826 } do
				local move = Instance.new("Animation")
				move.AnimationId = "rbxassetid://" .. id
				moves[name] = (animator :: Animator):LoadAnimation(move)
				moves[name].Looped = true
			end
			moves.stand:Play()
			humanoid.Running:Connect(function(speed)
				local walking = speed > 1
				if walking == moves.walk.IsPlaying then return end
				if walking then moves.stand:Stop(); moves.walk:Play() else moves.walk:Stop(); moves.stand:Play() end
			end)
			task.spawn(function()
				while body.Parent do
					humanoid:MoveTo((PLACE * CFrame.new(dice:NextNumber(-WIDE / 2 + 3, WIDE / 2 - 3), 0, dice:NextNumber(-4, LONG / 2 - 3))).Position)
					task.wait(dice:NextNumber(2, 6))
				end
			end)
		end
		workspace:SetAttribute("WarRoomTestReady", true)
	end)
end

return Test
