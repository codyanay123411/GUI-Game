--!strict
-- For testing only: fills the war room with walking stand-ins, each costing what a real player costs. Studio only, and
-- only while the attribute WarRoomBots on Workspace is 1 to 15.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rooms = require(script.Parent.RoomService)
local Bots = {}

function Bots.Start(room: Rooms.Room, middle: CFrame, size: Vector2)
	local wanted = math.clamp(tonumber(workspace:GetAttribute("WarRoomBots")) or 0, 0, 15)
	if not RunService:IsStudio() or wanted == 0 then return end
	task.spawn(function()
		local first = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
		if not first.Character then first.CharacterAdded:Wait() end
		local own = (first.Character :: Model):WaitForChild("Humanoid") :: Humanoid
		local dice = Random.new(4)
		for index = 1, wanted do
			local body = Players:CreateHumanoidModelFromDescriptionAsync(own:GetAppliedDescription(), Enum.HumanoidRigType.R15)
			body.Name = "Bot" .. index
			local humanoid = body:FindFirstChildOfClass("Humanoid") :: Humanoid
			humanoid.WalkSpeed = 10
			body.Parent = workspace
			Rooms.Place(room, body, "Tester " .. index, -index)
			local root = body.PrimaryPart
			if root then root:SetNetworkOwner(nil) end
			task.spawn(function()
				while body.Parent do
					humanoid:MoveTo((middle * CFrame.new(dice:NextNumber(-size.X / 2 + 3, size.X / 2 - 3), 0, dice:NextNumber(-6, size.Y / 2 - 3))).Position)
					task.wait(dice:NextNumber(2, 6))
				end
			end)
		end
		workspace:SetAttribute("WarRoomBotsReady", true)
	end)
end

return Bots
