--!strict
-- Joining the game: our cover instead of Roblox's, until the game is ready to be seen.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Screen = require(script.Parent:WaitForChild("LoadingScreen"))

-- If something never reports ready, the cover goes anyway.
local LIMIT = 20
local started = os.clock()

Screen.Show("Raising the map\u{2026}", true)
ReplicatedFirst:RemoveDefaultLoadingScreen()

task.spawn(function()
	if not game:IsLoaded() then game.Loaded:Wait() end
	Screen.Mark("Loaded")
end)

-- Bootstrap marks "Interface" when every controller has started. Then the map must be up and its pictures in.
task.spawn(function()
	if not Screen.WaitFor({ "Interface" }, LIMIT) then return end
	local main = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui", LIMIT)
	if not main then return end
	while main:GetAttribute("LandMap") == nil and os.clock() - started < LIMIT do task.wait(0.05) end
	Screen.Mark("MapUp")
	local loaded = false
	task.spawn(function()
		pcall(function() ContentProvider:PreloadAsync({ main }) end)
		loaded = true
	end)
	while not loaded and os.clock() - started < LIMIT do task.wait(0.05) end
	Screen.Mark("Pictures")
	-- A moment for the first news from the server to be drawn.
	task.wait(0.3)
	Screen.Mark("Map")
end)

Screen.WaitFor({ "Loaded", "Interface", "Map" }, LIMIT)
Screen.Hide()
