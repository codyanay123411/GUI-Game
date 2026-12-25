--!strict
-- War room, step 1: one test button that goes into the plain room and back to the match. Studio only (WarRoomTest).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Test = {}

function Test.Start()
	if not RunService:IsStudio() or workspace:GetAttribute("WarRoomTest") ~= true then return end
	local player = Players.LocalPlayer
	require(script.Parent.RoomView).Start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("WarRoomTest", 20) :: RemoteEvent?
	if not remote then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "WarRoomTest"; gui.ResetOnSpawn = false; gui.DisplayOrder = 950
	local button = Instance.new("TextButton")
	button.Name = "Go"; button.AnchorPoint = Vector2.new(0.5, 0); button.Position = UDim2.new(0.5, 0, 0, 8); button.Size = UDim2.fromOffset(170, 44)
	Theme.applyPrimaryButton(button, true)
	button.Parent = gui
	local function say() button.Text = if player:GetAttribute("InRoom") then "To the match" else "To the war room" end
	player:GetAttributeChangedSignal("InRoom"):Connect(say); say()
	button.Activated:Connect(function() remote:FireServer(if player:GetAttribute("InRoom") then "Leave" else "Enter") end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

return Test
