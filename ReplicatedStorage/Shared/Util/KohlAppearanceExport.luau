--!strict
-- Read-only snapshot of installed Kohl appearance. No preference/remotes/save calls.
local Http = game:GetService("HttpService")
local Export = {}
local excluded = { Sound = true, SoundEnabled = true, TypingSounds = true,
	TypingSoundsOnEveryTextBox = true, Volume = true, Themes = true }

local function enum(value: any): any
	return { type = "EnumItem", enumType = tostring(value.EnumType), name = value.Name }
end

function Export.Snapshot(K: any): any
	assert(K.IsClient and K.UI and K.UI.Theme, "Client appearance is unavailable")
	local UI = K.UI
	local issues, seen = {}, {}
	local function unavailable(path: string, reason: string): any
		table.insert(issues, { path = path, reason = reason })
		return { type = "Unavailable", reason = reason }
	end
	local encode: any
	encode = function(original: any, path: string, depth: number): any
		if depth > 12 then return unavailable(path, "Nested value exceeds supported depth") end
		local ok, value = pcall(UI.raw, original)
		if not ok then return unavailable(path, "Effective theme getter failed") end
		local kind = typeof(value)
		if kind == "nil" then return unavailable(path, "No effective value") end
		if kind == "boolean" then return value end
		if kind == "number" then
			if value ~= value or math.abs(value) == math.huge then return unavailable(path, "Non-finite number") end
			return value
		end
		if kind == "string" then
			if path:find("Image", 1, true) then
				local id = value:match("^rbxassetid://(%d+)$") or value:match("^(%d+)$") or value:match("[?&]id=(%d+)")
				return { type = "Content", uri = value, assetId = id or false,
					assetIdStatus = if id then "numeric ID stored as string" else "URI/path has no numeric asset ID" }
			end
			return value
		end
		if kind == "Color3" then
			return { type = kind, red = value.R, green = value.G, blue = value.B, hex = "#" .. value:ToHex() }
		end
		if kind == "EnumItem" then return enum(value) end
		if kind == "Font" then
			return { type = kind, family = value.Family, weight = enum(value.Weight), style = enum(value.Style) }
		end
		if kind == "UDim" then return { type = kind, scale = value.Scale, offset = value.Offset } end
		if kind == "UDim2" then
			return { type = kind, x = encode(value.X, path .. ".x", depth + 1), y = encode(value.Y, path .. ".y", depth + 1) }
		end
		if kind == "Vector2" then return { type = kind, x = value.X, y = value.Y } end
		if kind == "TweenInfo" then
			return { type = kind, timeSeconds = value.Time, delaySeconds = value.DelayTime,
				repeatCount = value.RepeatCount, reverses = value.Reverses,
				easingStyle = enum(value.EasingStyle), easingDirection = enum(value.EasingDirection) }
		end
		if kind == "table" then
			if seen[value] then return unavailable(path, "Cyclic theme value") end
			seen[value] = true
			local result = {}
			for key, child in value do
				if typeof(key) ~= "string" then
					unavailable(path, "Non-string nested key cannot be mapped faithfully")
				else result[key] = encode(child, path .. "." .. key, depth + 1) end
			end
			seen[value] = nil
			return result
		end
		return unavailable(path, "Unsupported Roblox value type: " .. kind)
	end
	local keys = {}
	for key in UI.Theme do if type(key) == "string" and not excluded[key] then keys[key] = true end end
	-- Future installed theme controls missing from UI.Theme must be reported, not omitted.
	for key in K.Data.defaultSettings do
		if type(key) == "string" and key:sub(1, 5) == "theme" and #key > 5 then
			local field = key:sub(6);if not excluded[field] then keys[field] = true end
		end
	end
	local defaults = require(script.Parent.KohlPrototypeTheme)
	for key in defaults do if not excluded[key] then keys[key] = true end end
	local fields, baseFields, derivedFields = {}, {}, {}
	for key in keys do
		fields[key] = encode(UI.Theme[key], "effectiveTheme." .. key, 0)
		table.insert(if defaults[key] ~= nil then baseFields else derivedFields, key)
	end
	table.sort(baseFields);table.sort(derivedFields)
	local preset = UI.raw(K.client.settings.theme)
	return {
		schema = "GUI-Game.KohlAppearance", schemaVersion = 1,
		capturedAtUtc = DateTime.now():ToIsoDate(),
		capture = "Effective client UI.Theme at export click, including unsaved preview; not saved preferences or a delta",
		presetLabel = if type(preset) == "string" then preset else "Unavailable (not required to reconstruct values)",
		effectiveTheme = fields, fieldMapping = {
			sourcePattern = "Each effectiveTheme.<field> is the resolved _K.UI.Theme[<field>] value.",
			kohlSettingKeyPattern = "theme" .. "<field>",
			projectBaseFields = baseFields, resolvedVendorFields = derivedFields,
			projectBaseMapping = "Project base fields map to the identical key in KohlPrototypeTheme.luau.",
			vendorMapping = "Other fields are resolved vendor values; inspect their derivation before setting defaults.",
		},
		reconstruction = { projectDefaults = "ReplicatedStorage/Shared/Util/KohlPrototypeTheme.luau",
			integration = "ServerScriptService/Services/AdminKohlThemeClient.luau and AdminService.luau",
			colorChannels = "Native Color3 RGB components, 0..1. Use full-precision channels; hex is a rounded aid.",
			assetIds = "Decimal strings; preserve content URI/path and Font.family exactly.",
			derivedFields = "Effective derived fonts/sizes/spacing/transparencies included; mapping marks existing project base fields. No apply/import is implemented.",
			persistence = "This export does not save preferences, change defaults, or write DataStore." },
		exclusions = { "Audio theme values and assets", "Themes preset catalogue (not current appearance)",
			"Permissions, records, credentials, saved settings and unrelated preferences" },
		limitations = issues, limitationCount = #issues,
		faithfulness = "Captures resolved theme values, not pixels; installed vendor component code, viewport, platform font rendering and external asset availability remain dependencies.",
	}
end

-- Format JSON without changing strings/escapes or relying on a vendor pretty-printer.
function Export.Json(snapshot: any): string
	local compact = Http:JSONEncode(snapshot)
	local result, indent, quoted, escaped = {}, 0, false, false
	local function line() table.insert(result, "\n" .. string.rep("\t", indent)) end
	for index = 1, #compact do
		local c = compact:sub(index, index)
		if quoted then
			table.insert(result, c)
			if escaped then escaped = false elseif c == "\\" then escaped = true elseif c == '"' then quoted = false end
		elseif c == '"' then quoted = true;table.insert(result, c)
		elseif c == "{" or c == "[" then
			table.insert(result, c);indent += 1
			local following = compact:sub(index + 1, index + 1)
			if following ~= "}" and following ~= "]" then line() end
		elseif c == "}" or c == "]" then
			indent -= 1
			local previous = compact:sub(index - 1, index - 1)
			if previous ~= "{" and previous ~= "[" then line() end
			table.insert(result, c)
		elseif c == "," then table.insert(result, c);line()
		elseif c == ":" then table.insert(result, ": ")
		else table.insert(result, c) end
	end
	local pretty = table.concat(result)
	-- Keep large snapshots below the native TextBox's observed long-text display limit
	-- where possible, preserving line breaks and every value (never truncate JSON).
	if #pretty > 15000 then pretty = pretty:gsub("\n\t+", "\n") end
	return pretty
end

function Export.Mount(K: any, settings: any?)
	if not K.IsClient then return end
	task.spawn(function()
		local deadline = os.clock() + 30
		while not settings and os.clock() < deadline do
			settings = K.client and K.client.dashboard and K.client.dashboard.Settings
			if not settings then task.wait(.1) end
		end
		local parent = settings and settings._scroller
		if not parent or parent:GetAttribute("StrategyAppearanceExport") then return end
		parent:SetAttribute("StrategyAppearanceExport", true)
		local UI = K.UI
		local opened: any
		local function height() return UI.Theme.FontSize() + UI.Theme.PaddingDouble().Offset end
		local function show()
			local ok, json = pcall(function() return Export.Json(Export.Snapshot(K)) end)
			if not ok then json = "Appearance export unavailable. No changes were saved. Reopen Settings and retry." end
			if opened then opened._instance:Destroy() end
			local viewport = workspace.CurrentCamera.ViewportSize
			local width, sizeY = math.min(720, math.max(280, viewport.X - 32)), math.min(500, math.max(230, viewport.Y - 48))
			opened = UI.new "Window" {Parent = UI.LayerTopInset, Title = "Export Appearance", Visible = true,
				Size = UDim2.fromOffset(width, sizeY), Position = UDim2.new(.5, -width / 2, .5, -sizeY / 2)}
			opened._instance.Name = "KohlAppearanceExportWindow";opened._instance:SetAttribute("BlocksMapInput", true)
			local root = UI.new "Frame" {Parent = opened._content, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}
			UI.new "UIListLayout" {Parent = root, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UI.Theme.Padding}
			UI.new "TextLabel" {Parent = root, LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y, FontFace = UI.Theme.Font, TextSize = UI.Theme.FontSizeSmall,
				TextColor3 = UI.Theme.PrimaryText, TextWrapped = true, RichText = false,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = "Select all JSON, then Ctrl+C (Mac: Cmd+C). Manual copy only; the game does not write the clipboard. Exporting saves or changes nothing."}
			local scroll = UI.new "Scroller" {Parent = root, LayoutOrder = 2}
			scroll._instance.Name = "AppearanceExportScroll";scroll._instance:SetAttribute("BlocksMapInput", true)
			UI.new "UIFlexItem" {Parent = scroll._instance, FlexMode = Enum.UIFlexMode.Fill}
			local field = UI.new "TextBox" {Parent = scroll._instance, Name = "AppearanceExportJson", BackgroundTransparency = 1,
				Size = UDim2.new(1, -UI.Theme.Padding().Offset, 0, 1), AutomaticSize = Enum.AutomaticSize.None,
				FontFace = UI.Theme.FontMono, TextSize = UI.Theme.FontSizeSmall, TextColor3 = UI.Theme.PrimaryText,
				TextStrokeTransparency = UI.Theme.TextStrokeTransparency, TextStrokeColor3 = UI.Theme.Primary,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
				TextWrapped = true, RichText = false, ClearTextOnFocus = false, MultiLine = true, Text = json}
			field:SetAttribute("BlocksMapInput", true)
			field:GetPropertyChangedSignal("Text"):Connect(function() if field.Text ~= json then field.Text = json end end)
			-- TextBox AutomaticSize can cap long multiline content at its viewport.
			-- Measure the complete JSON explicitly so every line remains scrollable.
			local measuring, dirty = false, false
			local function measure()
				dirty = true
				if measuring then return end
				measuring = true
				task.spawn(function()
					repeat
						dirty = false
						local params = Instance.new("GetTextBoundsParams")
						params.Text = json;params.Font = field.FontFace;params.Size = field.TextSize
						params.Width = math.max(1, field.AbsoluteSize.X - 4)
						local measured, bounds = pcall(function() return game:GetService("TextService"):GetTextBoundsAsync(params) end)
						params:Destroy()
						if not field.Parent then break end
						local rows = select(2, json:gsub("\n", "")) + 1
						local heightY = if measured then bounds.Y + field.TextSize * 2 else rows * field.TextSize * 3
						field.Size = UDim2.new(1, -UI.Theme.Padding().Offset, 0, math.ceil(heightY))
					until not dirty
					measuring = false
				end)
			end
			local lastWidth = -1
			field:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				if field.AbsoluteSize.X ~= lastWidth then lastWidth = field.AbsoluteSize.X;measure() end
			end)
			field:GetPropertyChangedSignal("TextSize"):Connect(measure)
			field:GetPropertyChangedSignal("FontFace"):Connect(measure)
			measure()
			local actions = UI.new "Frame" {Parent = root, LayoutOrder = 3, BackgroundTransparency = 1,
				Size = function() return UDim2.new(1, 0, 0, height()) end}
			local selectAll = UI.new "Button" {Parent = actions, Label = "Select all JSON", Size = UDim2.new(.66, -4, 1, 0),
				Activated = function() field:CaptureFocus();field.CursorPosition = #json + 1;field.SelectionStart = 1 end}
			local close = UI.new "Button" {Parent = actions, Label = "Close", Position = UDim2.fromScale(.66, 0), Size = UDim2.fromScale(.34, 1),
				Activated = function() opened._instance.Visible = false end}
			selectAll._instance:SetAttribute("BlocksMapInput", true);close._instance:SetAttribute("BlocksMapInput", true)
		end
		local button = UI.new "Button" {Parent = parent, Name = "ExportAppearance", Label = "Export Appearance",
			LayoutOrder = -2, Size = function() return UDim2.new(1, 0, 0, height()) end, Activated = show}
		button._instance:SetAttribute("BlocksMapInput", true)
		parent.Destroying:Once(function() if opened then opened._instance:Destroy();opened = nil end end)
	end)
end
return Export
