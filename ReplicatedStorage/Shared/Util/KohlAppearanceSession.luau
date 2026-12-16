--!strict
-- Kohl client presentation only. Never saves or removes persisted preferences.
local Session = {}
local audio = { Sound = true, SoundEnabled = true, TypingSounds = true,
	TypingSoundsOnEveryTextBox = true, Volume = true }

local function visualKey(key: any): boolean
	return type(key) == "string" and #key > 5 and key:sub(1, 5) == "theme"
		and not audio[key:sub(6)]
end

-- Native Network requires the Custom marker to accept audio updates. Preserve that
-- transport marker only for audio; it has no corresponding visual preset to apply.
function Session.FilterSettings(settings: any): any
	if type(settings) ~= "table" then return settings end
	local clean, hasAudio = {}, false
	for key, value in settings do
		if key ~= "theme" and not visualKey(key) then
			clean[key] = value
			if type(key) == "string" and audio[key:sub(6)] then hasAudio = true end
		end
	end
	if hasAudio and settings.theme == "Custom (DataStore)" then clean.theme = settings.theme end
	return clean
end

function Session.Start(K: any, theme: any): boolean
	if not K.IsClient then return false end
	if K._strategyAppearanceDefaultV1 then return true end
	local UI = K.UI
	local signal = K.Remote.Settings._signal
	if not UI or not UI.Theme or not UI.isState or not K.client.settings.theme
		or not K.Data.savedSettings or not K.Data.defaultSettings
		or type(signal) ~= "table" or type(signal.Fire) ~= "function" then
		warn("[Admin appearance] Unsupported Kohl initialization/settings handles; recheck integration.")
		return false
	end
	local switch = K.client.settings.useSavedSettings
	local nativeCallbacks = {}
	if not switch or type(switch._connections) ~= "table" then
		warn("[Admin appearance] Unsupported native profile switch; recheck integration.")
		return false
	end
	if not switch._strategyVisualProfileSwitch then
		for callback in switch._connections do
			if debug.info(callback, "s") == K.script.Client:GetFullName() then table.insert(nativeCallbacks, callback) end
		end
		if #nativeCallbacks ~= 1 then
			warn("[Admin appearance] Expected one native Client profile-reload callback; recheck integration.")
			return false
		end
		-- Native Client's inspected callback reloads ALL profile fields. Keep its
		-- nonvisual behavior, but let current session appearance remain authoritative.
		-- Other callbacks (including Settings authorization/visibility) stay connected.
		switch._connections[nativeCallbacks[1]] = nil
		switch:Connect(function(useSaved: boolean)
			local settings = if useSaved then K.Data.savedSettings else K.Data.defaultSettings
			K.Data.settings = settings
			for key, value in settings do
				if key ~= "useSavedSettings" and key ~= "theme" and not visualKey(key) and K.client.settings[key] then
					K.client.settings[key](value, true)
				end
			end
		end)
		switch._strategyVisualProfileSwitch = true
	end
	K._strategyAppearanceDefaultV1 = true
	local function apply(value: any, target: any, image: boolean?)
		if UI.isState(target) then
			if image and type(value) == "string" and value:match("^%d+$") then value = "rbxassetid://" .. value end
			target(value)
		elseif type(value) == "table" and type(target) == "table" then
			for key, child in value do apply(child, target[key], image) end
		else
			warn("[Admin appearance] Unsupported theme field; compare Export Appearance with the preset.")
		end
	end
	local nativeDefault = {}
	local function content(value: any): any
		if type(value) == "string" and value:match("^%d+$") then return "rbxassetid://" .. value end
		if type(value) ~= "table" then return value end
		local copy = {}
		for key, child in value do copy[key] = content(child) end
		return copy
	end
	for key, value in theme do
		if not audio[key] then
			apply(value, UI.Theme[key], key == "Image")
			nativeDefault[key] = if key == "Image" then content(value) else value
		end
	end
	-- Native preset selection calls UI.changeTheme with the whole catalogue entry.
	-- Our Default is visual-only: selecting it must not reset a user's audio.
	-- Derived UI.Theme states are still the original vendor computations.
	UI.Themes.Default = nativeDefault

	local function resolved(value: any): any
		value = UI.raw(value)
		if type(value) ~= "table" then return value end
		local copy = {}
		for key, child in value do copy[key] = resolved(child) end
		return copy
	end
	-- Client.Init consumes profiles BEFORE addons. Filter subsequent Settings
	-- deliveries before native listeners; outbound requests remain untouched.
	-- The adapted profile switch above also excludes visual reloads, without
	-- relying on restoration races against deferred Flux bindings.
	local fire = signal.Fire
	signal.Fire = function(self: any, settings: any, ...: any)
		return fire(self, Session.FilterSettings(settings), ...)
	end
	-- In-memory baselines support native Cancel/Reset/Use Saved Settings controls.
	-- No store/remote write: durable personal records and unrelated preferences survive.
	for key, value in UI.Theme do
		-- Native Settings expects theme<field> entries to have callable state handles.
		-- Image is a nested dictionary, not a control/state; adding themeImage would
		-- make native preset selection try to call that dictionary as a function.
		if key ~= "Themes" and not audio[key] and UI.isState(value) then
			K.Data.defaultSettings["theme" .. key] = resolved(value)
			K.Data.savedSettings["theme" .. key] = resolved(value)
		end
	end
	K.Data.defaultSettings.theme = "Default"
	K.Data.savedSettings.theme = "Default"
	K.client.settings.theme("Default")
	return true
end

return Session
