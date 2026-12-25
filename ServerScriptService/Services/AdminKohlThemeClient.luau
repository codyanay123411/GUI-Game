--!strict

--[[
	Client-only Kohl addon (name contains "Client").
	Applies the project Kohl appearance once after profile loading.
	Does not touch AdminBridge or permissions.
]]

return function(_K)
	if not _K.IsClient then
		return
	end
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local theme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("KohlPrototypeTheme"))
	if type(_K.Data) == "table" then
		if type(_K.Data.settings) == "table" then
			_K.Data.settings.getKohlsAdminPopup = false
		end
	end
	require(ReplicatedStorage.Shared.Util.KohlAppearanceSession).Start(_K, theme)
	local appearanceExport = require(ReplicatedStorage.Shared.Util.KohlAppearanceExport)
	appearanceExport.Mount(_K)

	-- Kohl's buttons are 28 points tall. For fingers, on a phone or a tablet, they become 40, the smallest a finger hits well.
	local controllers = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Controllers")
	local Device = require(controllers:WaitForChild("DeviceController")) :: any
	local function fingers()
		local phone = Device.UsesTouch()
		_K.UI.Theme.FontSize(if phone then 18 else theme.FontSize)
		_K.UI.Theme.Padding(if phone then UDim.new(0, 11) else theme.Padding)
	end
	fingers()
	Device.Changed.Event:Connect(fingers)

	-- For fingers the small x that takes a rank away is easy to hit by accident and asks nothing, so it is hidden there.
	-- Staff type ;unrole instead. Only the button is hidden: who may remove ranks is still Kohl's own check.
	local function hideRankRemoval(page: Instance)
		if page:GetAttribute("StrategyHiddenRankRemoval") then return end
		page:SetAttribute("StrategyHiddenRankRemoval", true)
		local allowed: { [GuiObject]: boolean } = {}
		local function show(button: GuiObject)
			local visible = allowed[button] and not Device.UsesTouch()
			if button.Visible ~= visible then button.Visible = visible end
		end
		local function watch(item: Instance)
			-- The x sits in a rank's own chip; the + beside a member does not.
			local chip = item.Parent
			local strip = chip and chip.Parent
			if not item:IsA("GuiButton") or not strip or not strip:IsA("ScrollingFrame") or (chip :: Instance):FindFirstChildOfClass("ScrollingFrame") then return end
			allowed[item] = item.Visible
			show(item)
			item:GetPropertyChangedSignal("Visible"):Connect(function()
				-- Kohl turned it on or off. Turned off by us, it stays allowed.
				if item.Visible then allowed[item] = true elseif not Device.UsesTouch() then allowed[item] = false end
				show(item)
			end)
			item.Destroying:Connect(function() allowed[item] = nil end)
		end
		page.DescendantAdded:Connect(function(item) task.defer(watch, item) end)
		for _, item in page:GetDescendants() do watch(item) end
		local link = Device.Changed.Event:Connect(function() for button in allowed do show(button) end end)
		page.Destroying:Connect(function() link:Disconnect() end)
	end

	-- Rank-independent presentation policy; vendor pages/credits remain intact.
	if _K._strategyHiddenDashboardTabs then return end
	_K._strategyHiddenDashboardTabs = true
	local pending = {}
	local function mount(dashboard)
		appearanceExport.Mount(_K, dashboard.Settings)
		local members = dashboard.Members
		local memberPage = if type(members) == "table" then members._instance else members
		if typeof(memberPage) == "Instance" then hideRankRemoval(memberPage) end
		local tabs = dashboard.Tabs
		local root = tabs and tabs._instance
		if not root or root:GetAttribute("StrategyHiddenTabs") then return end
		if not tabs._pageCache or not tabs._containerCache or not tabs._pages then
			warn("[Admin UI] Unsupported Kohl Tabs handles; recheck hidden-tab addon.")
			return
		end
		root:SetAttribute("StrategyHiddenTabs", true)
		local connections, hidden = {}, {}
		local bar = root.Bar.Tabs
		local function connect(signal, callback)
			table.insert(connections, signal:Connect(callback))
		end
		local function hideButton(button)
			if button.Name ~= "About" and button.Name ~= "Market" then return end
			if not button:IsA("GuiObject") then return end
			local function hide() if button.Visible then button.Visible = false end end
			hide()
			if button:IsA("GuiButton") then button.Active = false;button.Interactable = false end
			connect(button:GetPropertyChangedSignal("Visible"), hide)
		end
		for _, name in { "About", "Market" } do
			local value = dashboard[name]
			local page = if type(value) == "table" then value._instance else value
			if not page then continue end
			hidden[page] = true
			local function disable()
				if page:GetAttribute("Enabled") ~= false then page:SetAttribute("Enabled", false) end
				if page.Visible then page.Visible = false end
				local container = tabs._containerCache[page]
				if container then container.Visible = false end
			end
			connect(page:GetAttributeChangedSignal("Enabled"), disable)
			connect(page:GetPropertyChangedSignal("Visible"), disable)
			disable()
		end
		for _, button in bar:GetChildren() do hideButton(button) end
		connect(bar.ChildAdded, hideButton)
		local alive, scheduled = true, false
		local function enforce()
			if not alive then return end
			local current = tabs._pageCache[tabs._pages.CurrentPage]
			if not hidden[current] and not hidden[tabs.CurrentPage()] then
				-- Hiding the initial About container can queue an obsolete native PageEnter.
				-- Keep native highlighting tied to the page layout's settled selection.
				if current and tabs.CurrentPage() ~= current then tabs.CurrentPage(current) end
				return
			end
			local choice, container
			-- Native Enabled/visible navigation already incorporates each tab's admission.
			local candidates = {}
			for candidate, page in tabs._pageCache do
				local button = bar:FindFirstChild(page.Name)
				if not hidden[page] and page:GetAttribute("Enabled") ~= false and button and button.Visible then
					table.insert(candidates, { page = page, container = candidate, order = candidate.LayoutOrder })
				end
			end
			table.sort(candidates, function(a,b) return a.order < b.order end)
			for _, candidate in candidates do
				if not choice or candidate.page == current then choice, container = candidate.page, candidate.container end
				if candidate.page == current then break end
			end
			if not choice then return end -- No authorization is invented when no tab is available.
			tabs.CurrentPage(choice)
			if tabs._pages.CurrentPage ~= container then tabs._pages:JumpTo(container) end
		end
		local function schedule()
			if scheduled then return end
			scheduled = true
			task.defer(function() scheduled = false;enforce() end)
		end
		connect(tabs.CurrentPage, schedule)
		connect(tabs._pages:GetPropertyChangedSignal("CurrentPage"), schedule)
		connect(dashboard.Window._instance:GetPropertyChangedSignal("Visible"), schedule)
		-- These existing UI-only commands otherwise move the same pages into pop-out windows.
		-- Keep definitions/aliases/admission and vendor credit content; suppress only their UI.
		for _, name in { "about", "donate" } do
			local definition = _K.Registry.commands[name]
			if definition and not definition._strategyHiddenPage then
				definition._strategyHiddenPage = true
				definition.runClient = function(context)
					if context.env and context.env.window then context.env.window._instance.Visible = false end
					schedule()
				end
			end
		end
		connect(root.Destroying, function()
			alive = false
			for _, connection in connections do
				if typeof(connection) == "function" then connection()
				elseif connection and typeof(connection.Disconnect) == "function" then connection:Disconnect() end
			end
		end)
		enforce()
	end
	local function awaitDashboard(candidate)
		if candidate and pending[candidate] then return end
		if candidate then pending[candidate] = true end
		task.spawn(function()
			local deadline = os.clock() + 30
			repeat
				local dashboard = _K.client and _K.client.dashboard
				if dashboard and dashboard.Tabs and dashboard.Window
					and (not candidate or dashboard.Tabs._instance == candidate) then
					mount(dashboard);break
				end
				task.wait(.1)
			until os.clock() > deadline
			if candidate then pending[candidate] = nil end
		end)
	end
	-- Reconstruction triggers bounded mount waits, not a permanent scan or duplicate listeners.
	game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui").DescendantAdded:Connect(function(child)
		if child.Name == "TabController" then awaitDashboard(child) end
	end)
	awaitDashboard(nil)
end
