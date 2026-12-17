--!strict
-- Light, haze and sea for the campaign map, on this player's screen only.
-- One place for the map's weather and time of day, so they can change later without touching the land.
local Lighting = game:GetService("Lighting")
local Sky = {}

local undo: { () -> () } = {}
local atmosphere: Atmosphere? = nil

local function set(item: any, key: string, value: any)
	local before = item[key]
	item[key] = value
	table.insert(undo, function() item[key] = before end)
end

function Sky.Show(map: Instance)
	if #undo > 0 then return end
	set(Lighting, "ClockTime", 15.4)
	set(Lighting, "Brightness", 3)
	-- Roblox only adds sky light near the camera, which leaves square patches on the sea from high up.
	set(Lighting, "EnvironmentDiffuseScale", 0)
	set(Lighting, "OutdoorAmbient", Color3.fromRGB(122, 130, 146))
	local air = Lighting:FindFirstChildWhichIsA("Atmosphere")
	if air then
		atmosphere = air
		set(air, "Density", 0.25)
		set(air, "Offset", 0.2)
		set(air, "Haze", 1.2)
		set(air, "Color", Color3.fromRGB(206, 206, 200))
		set(air, "Decay", Color3.fromRGB(112, 124, 136))
	end
	local warmth = Instance.new("ColorCorrectionEffect")
	warmth.Name = "CampaignMapWarmth"; warmth.TintColor = Color3.fromRGB(255, 246, 230)
	warmth.Contrast = 0.06; warmth.Saturation = 0.04; warmth.Parent = Lighting
	table.insert(undo, function() warmth:Destroy() end)
	local sea = workspace.Terrain
	set(sea, "WaterColor", Color3.fromRGB(22, 68, 88))
	set(sea, "WaterTransparency", 0.05)
	set(sea, "WaterReflectance", 0.05)
	set(sea, "WaterWaveSize", 0.12)
	set(sea, "WaterWaveSpeed", 6)
	-- The empty starting floor would otherwise show on the horizon.
	local function hide(item: Instance)
		if item ~= map and item:IsA("BasePart") and not item:IsA("Terrain") then set(item, "LocalTransparencyModifier", 1) end
	end
	for _, item in workspace:GetChildren() do hide(item) end
	local added = workspace.ChildAdded:Connect(hide)
	table.insert(undo, function() added:Disconnect() end)
end

-- 0 is close to the ground, where distance fades into haze; 1 is the whole map, which stays clear.
function Sky.SetHeight(level: number)
	if atmosphere and #undo > 0 then atmosphere.Density = 0.3 - 0.22 * math.clamp(level * 1.2, 0, 1) end
end

function Sky.Hide()
	for index = #undo, 1, -1 do undo[index]() end
	table.clear(undo)
	atmosphere = nil
end

return Sky
