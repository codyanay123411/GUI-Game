--!strict
-- Lets a tester pick the maps in ServerScriptService.TestMaps: only in Studio, and only while the attribute TestMaps
-- on ServerScriptService is true. Runs before anything reads the list of maps. Players' devices never get these files.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Offer = {}

function Offer.Start()
	if not RunService:IsStudio() or ServerScriptService:GetAttribute("TestMaps") ~= true then return end
	local folder = ServerScriptService:FindFirstChild("TestMaps")
	if folder then folder:Clone().Parent = ReplicatedStorage end
end

return Offer
