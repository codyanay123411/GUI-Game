--!strict
-- This player's side of a room: walking, the camera, warm light, and the campaign map put away. Follows the attribute
-- InRoom that RoomService sets, so the server alone decides who is in a room.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Map = require(script.Parent.TerritoryMapController)
local View = {}
View.Changed = Instance.new("BindableEvent")
-- After a match you may look at the final map while your ruler waits in the room.
View.SetAway = function(_: boolean) end

local player = Players.LocalPlayer
local FADE = 0.25
local undo: { () -> () } = {}
local function set(item: any, key: string, value: any)
	local before = item[key]
	item[key] = value
	table.insert(undo, function() item[key] = before end)
end

local function show(gui: ScreenGui)
	Map.SetPaused(true)
	gui:SetAttribute("InRoom", true)
	table.insert(undo, function() gui:SetAttribute("InRoom", nil) end)
	set(GuiService, "TouchControlsEnabled", true)
	-- Weak phones draw no torchlight, so the room must be bright enough without it.
	set(Lighting, "Ambient", Color3.fromRGB(164, 142, 120))
	set(Lighting, "OutdoorAmbient", Color3.fromRGB(164, 142, 120))
	set(Lighting, "EnvironmentDiffuseScale", 0.2)
	-- The sky outside must not shine on the floor.
	set(Lighting, "EnvironmentSpecularScale", 0)
	set(Lighting, "Brightness", 0)
	set(player, "CameraMaxZoomDistance", 14)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local humanoid, root = character and character:FindFirstChildOfClass("Humanoid"), character and character.PrimaryPart
	if camera and humanoid and root then
		camera.CameraType = Enum.CameraType.Custom; camera.CameraSubject = humanoid
		-- Behind them, looking the way they face.
		camera.CFrame = CFrame.lookAt(root.Position - root.CFrame.LookVector * 12 + Vector3.yAxis * 3, root.Position + Vector3.yAxis * 7.5)
	end
end
local function hide()
	for index = #undo, 1, -1 do undo[index]() end
	table.clear(undo)
	Map.SetPaused(false)
end

function View.Start()
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local cover = Instance.new("ScreenGui")
	cover.Name = "RoomFade"; cover.IgnoreGuiInset = true; cover.DisplayOrder = 900; cover.ResetOnSpawn = false; cover.Enabled = false
	local black = Instance.new("Frame")
	black.Size = UDim2.fromScale(1, 1); black.BackgroundColor3 = Color3.new(0, 0, 0); black.Parent = cover
	cover.Parent = player.PlayerGui
	local inside, turn, away = false, 0, false
	local function follow()
		local wanted = player:GetAttribute("InRoom") ~= nil and not away
		if wanted == inside then return end
		inside = wanted
		turn += 1
		local mine = turn
		black.BackgroundTransparency = 0; cover.Enabled = true
		if wanted then
			-- The server has moved the body; wait until this screen has it there too.
			local room = workspace:WaitForChild(player:GetAttribute("InRoom") :: string, 10)
			local until_ = os.clock() + 3
			while room and mine == turn and os.clock() < until_ do
				local character = player.Character
				if character and (character:GetPivot().Position - (room :: Model):GetPivot().Position).Magnitude < 80 then break end
				task.wait()
			end
			if mine ~= turn then return end
			show(gui)
		else
			hide()
		end
		View.Changed:Fire(wanted)
		local from = os.clock()
		while mine == turn and os.clock() - from < FADE do black.BackgroundTransparency = (os.clock() - from) / FADE; task.wait() end
		if mine == turn then cover.Enabled = false end
	end
	player:GetAttributeChangedSignal("InRoom"):Connect(function()
		if player:GetAttribute("InRoom") == nil then away = false; gui:SetAttribute("FinalMap", nil) end
		follow()
	end)
	View.SetAway = function(on: boolean)
		away = on and player:GetAttribute("InRoom") ~= nil
		gui:SetAttribute("FinalMap", if away then true else nil)
		follow()
	end
	follow()
end

return View
