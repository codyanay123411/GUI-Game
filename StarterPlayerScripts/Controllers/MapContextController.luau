--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local Transitions = require(ReplicatedStorage.Shared.Util.ContextTransitions)
local Resolver = require(ReplicatedStorage.Shared.Util.ContextActionResolver)
local Catalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local State = require(script.Parent.MapContextState)
local Map = require(script.Parent.TerritoryMapController)
local Radial = require(script.Parent.ContextRadialController)
local Strategy = require(script.Parent.StrategyPresentationController)
local Communications = require(script.Parent.CommunicationsController)
local Military = require(script.Parent.MilitaryController)
local Ride = require(script.Parent.RideHere)
local Widgets = require(script.Parent.PanelWidgets)
local MilitaryCombat = require(ReplicatedStorage.Shared.Util.MilitaryCombat)
local CommitmentPolicy = require(ReplicatedStorage.Shared.Util.CommitmentPolicy)
local CommitmentBar = require(script.Parent.CommitmentBar)
local FarmPolicy = require(ReplicatedStorage.Shared.Util.FarmPolicy)
local BuildingConfig = require(ReplicatedStorage.Shared.Config.BuildingConfig)
local TravelConfig = require(ReplicatedStorage.Shared.Config.TravelConfig)
local BuildingPolicy = require(ReplicatedStorage.Shared.Util.BuildingPolicy)
local LordPolicy = require(ReplicatedStorage.Shared.Util.LordPolicy)
local LandPurchasePolicy = require(ReplicatedStorage.Shared.Util.LandPurchasePolicy)
local LordConfig = require(ReplicatedStorage.Shared.Config.LordConfig)
local LandLimit = require(ReplicatedStorage.Shared.Util.LandLimit)
local MapRegions = require(ReplicatedStorage.Shared.Util.MapRegions)
local EconomyConfig = require(ReplicatedStorage.Shared.Config.EconomyConfig)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local DiplomacyConfig = require(ReplicatedStorage.Shared.Config.DiplomacyConfig)
local TitleConfig = require(ReplicatedStorage.Shared.Config.TitleProgressionConfig)
local Device = require(script.Parent.DeviceController)
local Controller = {}
local started = false

function Controller.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local gui = player.PlayerGui:WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local shell = gui:WaitForChild("ContextWorkflowPanel") :: CanvasGroup
	local panel = shell:WaitForChild("Content") :: ScrollingFrame
	local header = panel:WaitForChild("Heading") :: TextLabel
	header.TextXAlignment = Enum.TextXAlignment.Left;
	(panel:WaitForChild("Body") :: TextLabel).Visible = false
	local facts = Widgets.Stack(panel, "Facts", 0, 5)
	facts.Position = UDim2.fromOffset(12, 56)
	facts.Size = UDim2.new(1, -24, 0, 0)
	facts.ZIndex = 86
	local factRows: { any } = {}
	-- Each line is a sentence, a { label, value } pair, or "" for a gap.
	local function showFacts(lines: { any })
		for index, line in lines do
			local row = factRows[index]
			if not row then
				row = Widgets.Line(facts, "Fact" .. index, index)
				factRows[index] = row
			end
			local gap = line == ""
			row.Root.Visible = true
			row.Root.Size = UDim2.new(1, 0, 0, if gap then 4 else 0)
			for _, label in row.Root:GetChildren() do if label:IsA("TextLabel") then label.Visible = not gap end end
			if typeof(line) == "table" then row.Set(line[1], line[2]) else row.Set(line, "") end
		end
		for index = #lines + 1, #factRows do factRows[index].Root.Visible = false end
	end
	-- Ignores the panel's opening animation, which scales everything briefly.
	local function factsHeight(): number
		local scale = shell:FindFirstChild("ContextTransitionScale") :: UIScale?
		return math.ceil(facts.AbsoluteSize.Y / (if scale then scale.Scale else 1) - 0.5)
	end
	local retiredAmount = panel:WaitForChild("CommitAmount") :: TextBox
	retiredAmount.Visible = false; retiredAmount.Active = false; retiredAmount.TextEditable = false
	local redraw: () -> ()
	local betrayalQuote: any = nil
	local betrayalFeedback = ""
	local reviewPending = false
	local navalFeedback = ""
	local farmPending: any = nil
	local farmSequence = 0
	local farmFeedback = ""
	local selectedPercent = 10
	local bar: any
	bar = CommitmentBar.Create(panel, "CommitmentBar", 87, function(percent)
		selectedPercent = percent
		redraw()
	end)
	local lordPercent = 50
	local lordPending: number? = nil
	local lordSequence = 0
	local lordFeedback = ""
	local lordBar = CommitmentBar.Create(panel, "LordTroopBar", 87, function(percent)
		lordPercent = percent
		redraw()
	end, LordPolicy.TroopStops)
	lordBar.Root.Visible = false
	local close = panel:WaitForChild("CancelButton") :: TextButton
	local list = panel:WaitForChild("Actions") :: Frame
	local mapDef = Catalog.Current()
	Catalog.OnChanged(function() mapDef = Catalog.Current() end)
	local remotes = ReplicatedStorage.Remotes
	local selected: string? = nil
	local point = Vector2.zero
	local mode: string? = nil
	-- An attack you confirmed. It stays here while you ride, so your troops go in when you arrive.
	local pending: any = nil
	local function busy(): boolean return pending ~= nil and not pending.riding end
	-- The server's travel times for the attack on screen.
	local plan: any = nil
	local pendingToken = 0
	local context: any = nil
	local function priority(): boolean
		return gui.VassalageOfferOverlay.Visible or gui.DiplomacyOfferOverlay.Visible
			or gui:GetAttribute("RealmOverviewOpen") == true or gui:GetAttribute("VictoryOverlayOpen") == true
	end
	local function resolve(): any
		return if selected then Resolver.Resolve(State, mapDef.territories, selected, player.UserId,
			gui:GetAttribute("MatchEnded") == true, workspace:GetServerTimeNow(), mapDef) else nil
	end
	local function hide()
		Radial.Hide(); Transitions.Hide(shell); mode = nil
	end
	local function attacking(): boolean return mode == "War" or mode == "Naval" or mode == "Betrayal" end
	local function askPlan()
		if plan and plan.targetId ~= selected then plan = nil end
		if selected then MatchIntent.Send(remotes.TravelClientEvent :: RemoteEvent, "Plan", selected) end
	end
	-- Follows your own ruler, so a confirmed attack lasts exactly as long as the ride to it.
	local function trackRide()
		if not pending or pending.naval or pending.sent then return end
		local trip = nil
		for _, ruler in State.hierarchy.rulers or {} do
			if tonumber(ruler.userId) ~= player.UserId then continue end
			for _, row in State.travel.rulers or {} do if row.rulerId == ruler.rulerId then trip = row.trip end end
		end
		if trip and trip.destinationId == pending.territoryId then
			if pending.riding then return end
			pending.riding = true
			if attacking() and selected == pending.territoryId then hide() end
		elseif pending.riding and not pending.ending then
			-- Arrived or turned away. The battle's own update may still be on its way.
			pending.ending = true
			local ride = pending
			task.delay(2, function() if pending == ride then pending = nil end end)
		end
	end
	local function layout()
		local left, top, width, tall = Device.Drawer(gui)
		shell.Position = UDim2.fromOffset(left, top)
		shell.Size = UDim2.fromOffset(width, tall)
		local y = 56 + factsHeight() + 14
		bar.Root.Position = UDim2.fromOffset(12, y)
		bar.Root.Size = UDim2.new(1, -24, 0, 96)
		lordBar.Root.Position, lordBar.Root.Size = bar.Root.Position, bar.Root.Size
		list.Position = UDim2.fromOffset(12, y + (if bar.Root.Visible or lordBar.Root.Visible then 106 else 0))
		local height = 0
		-- On a phone, leading and sending sit side by side so both are on screen without scrolling.
		local paired = Device.IsPhone() and (mode == "War" or mode == "Naval")
		local half = math.floor((width - 24 - 6) / 2)
		local rowTop, rowTall, second = 0, 0, false
		for _, child in list:GetChildren() do
			if child:IsA("TextButton") then
				local beside = paired and child.RichText
				local room = if beside then half - 20 else width - 56
				local rowHeight = if child.RichText or mode == "Build" or mode == "Grant" or mode == "Buy" then math.max(38, TextService:GetTextSize(child.ContentText, Theme.AppliedTextSize(14), child.Font, Vector2.new(math.max(1, room), 100000)).Y + (if beside then 14 else 18)) else 38
				if beside and second then
					rowTall = math.max(rowTall, rowHeight)
					child.Position = UDim2.fromOffset(half + 6, rowTop)
					for _, card in list:GetChildren() do
						if card:IsA("TextButton") and card.RichText then card.Size = UDim2.fromOffset(half, rowTall) end
					end
					height = rowTop + rowTall + 6
					continue
				end
				rowTop, rowTall, second = height, rowHeight, beside
				child.Position = UDim2.fromOffset(0, height)
				child.Size = if beside then UDim2.fromOffset(half, rowHeight) else UDim2.new(1, 0, 0, rowHeight)
				height += rowHeight + 6
			end
		end
		list.Size = UDim2.new(1, -24, 0, height)
		close.Position = UDim2.fromOffset(12, list.Position.Y.Offset + height + 8)
		close.Size = UDim2.new(1, -24, 0, 36)
		panel.CanvasSize = UDim2.fromOffset(0, close.Position.Y.Offset + 52)
	end
	-- Buttons are reused while the same panel refreshes, so a state update can't swallow a click.
	local usedActions = 0
	local actionsFor = ""
	local callbacks: { [string]: () -> () } = {}
	local function beginActions()
		local key = tostring(mode) .. ":" .. tostring(selected)
		usedActions = 0
		if key ~= actionsFor then
			actionsFor = key
			for _, child in list:GetChildren() do if child:IsA("TextButton") then child:Destroy() end end
		end
		callbacks = {}
	end
	local function endActions()
		for _, child in list:GetChildren() do
			if child:IsA("TextButton") and not callbacks[child.Name] then child:Destroy() end
		end
	end
	local function plain(text: string): string
		return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
	end
	-- `detail` turns the button into a card: the label in bold, then what it does.
	local function action(title: string, callback: () -> (), enabled: boolean?, dangerous: boolean?, detail: string?)
		local label = if detail then "<b>" .. plain(title) .. "</b>\n<font weight=\"400\">" .. plain(detail) .. "</font>" else title
		local name = "Action" .. tostring(usedActions)
		usedActions += 1
		callbacks[name] = callback
		local button = list:FindFirstChild(name) :: TextButton?
		if not button then
			local created = Instance.new("TextButton")
			created.Name = name
			created.Font = Enum.Font.Gotham; created.TextSize = 14
			created.TextWrapped = true; created.BorderSizePixel = 0; created.ZIndex = 87
			created.RichText = detail ~= nil
			created.TextXAlignment = if detail then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
			created.Text = label
			local inset = Instance.new("UIPadding")
			inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
			inset.Parent = created
			created.Parent = list
			created.Activated:Connect(function()
				local current = callbacks[name]
				if created.Active and current then current() end
			end)
			button = created
		end
		local shown = button :: TextButton
		if shown.Text ~= label then shown.Text = label end
		shown.Active = enabled ~= false
		if dangerous and shown.Active then Theme.applyDangerButton(shown) else Theme.applyPrimaryButton(shown, shown.Active) end
	end
	local function fullSystem(name: string)
		hide(); Strategy.OpenSystem(name)
	end
	local function showRadial()
		mode = nil; Transitions.Hide(shell)
		context = resolve()
		if not priority() and (context or gui:GetAttribute("SelectedSystem") == "Military") then Strategy.OpenSystem("Map") end
		if context and not priority() then
			Radial.Show(context, point)
		else Radial.Hide() end
	end
	function Controller.OpenWorkflow(kind: string)
		context = resolve()
		if not context or priority() then return end
		if kind == "Go" then
			MatchIntent.Send(remotes.TravelClientEvent :: RemoteEvent, "Go", selected)
			hide(); return
		end
		if kind == "Battle" then
			local canCommit = false
			for _, war in State.military.wars or {} do if war.targetTerritoryId == selected then canCommit = true end end
			if canCommit then
				gui:SetAttribute("MilitaryContextMode", "Battle")
				fullSystem("Military"); return
			end
			kind = "Info"
		end
		if kind == "Military" then
			gui:SetAttribute("MilitaryContextMode", if context.holder and tonumber(context.holder.userId) == player.UserId then "Recruit" else "Battle")
			fullSystem("Military"); return
		end
		Strategy.OpenSystem("Map")
		mode = kind
		if kind == "War" or kind == "Betrayal" or kind == "Naval" then selectedPercent = 10 end
		if attacking() then askPlan() end
		if kind == "Naval" then navalFeedback = "" end
		if kind == "Lord" then lordPercent = 50 end
		lordFeedback = ""
		if kind == "Betrayal" then
			betrayalQuote = nil; betrayalFeedback = "Checking the cost…"; reviewPending = true
			MatchIntent.Send((remotes.WarfareClientEvent :: RemoteEvent), "PrepareBetrayal", selected)
		end
		redraw()
	end
	-- Gold a minute each province earns before any title bonus, farm included.
	local function provinceGold(): { [string]: number }
		local earns: { [string]: number } = {}
		for _, t in mapDef.territories do earns[t.id] = t.baseGoldIncome end
		for _, entry in State.buildings.provinces or {} do
			if earns[entry.territoryId] and not (entry.damage and entry.damage.Farm) then earns[entry.territoryId] += FarmPolicy.Income(entry.farmLevel or 0) end
		end
		return earns
	end
	local function landOf(rulerId: string, earns: { [string]: number }): { LandLimit.Row }
		local rows: { LandLimit.Row } = {}
		for _, t in State.territory.territories do
			if t.ownerRulerId == rulerId and earns[t.territoryId] then table.insert(rows, { id = t.territoryId, gold = earns[t.territoryId] }) end
		end
		return rows
	end
	-- What these provinces would leave you each minute, title bonus included.
	local function kept(rows: { LandLimit.Row }): number
		local shared: { [string]: boolean } = {}
		for _, payment in State.economy.landPayments or {} do if payment.paid then shared[payment.id] = true end end
		local paying = LandLimit.Split(rows, tonumber(State.economy.landLimit) or #rows)
		local total = 0
		for _, row in rows do
			if paying[row.id] then total += row.gold * (if shared[row.id] then 1 - 1 / EconomyConfig.LordShareDivisor else 1) end
		end
		return total * (1 + (tonumber(State.economy.rankBonusPercent) or 0) / 100)
	end
	-- Your next best province starts paying, so the real loss can be less than this one earns.
	local function goldLost(earns: { [string]: number }): number
		local now, after = landOf(context.me.rulerId, earns), {}
		for _, row in now do if row.id ~= selected then table.insert(after, row) end end
		return kept(now) - kept(after)
	end
	-- What your region gold would change by if this ruler owned the selected province.
	local function regionChange(newOwnerId: string): number
		local region = context.region
		if not region then return 0 end
		local myId = context.me.rulerId
		local function ownerAfter(id: string): string? return if id == selected then newOwnerId else region.ownerOf(id) end
		local now = region.holder ~= nil and region.holder.rulerId == myId
		local after = MapRegions.Holder(region.definition, ownerAfter, region.liegeOf) == myId
		return if now == after then 0 elseif after then EconomyConfig.RegionGoldPerMinute else -EconomyConfig.RegionGoldPerMinute
	end
	-- Land you gave away already pays you a share, which ends when you buy it back.
	local function goldGained(earns: { [string]: number }): number
		local now = landOf(context.me.rulerId, earns)
		local after = table.clone(now)
		table.insert(after, { id = selected :: string, gold = earns[selected] })
		local paidNow = 0
		for _, payment in State.economy.landPayments or {} do if payment.id == selected and not payment.paid then paidNow = payment.gold end end
		return kept(after) - kept(now) - paidNow + regionChange(context.me.rulerId)
	end
	local function prestigeLost(): number
		local capitalLevel = State.buildings.capitalLevel or 0
		for _, entry in State.buildings.provinces or {} do
			if entry.territoryId == State.buildings.capitalProvince and entry.damage and entry.damage.Capital then capitalLevel = 0 end
		end
		local _, _, capitalPrestige = BuildingPolicy.Capital(capitalLevel)
		return TitleConfig.PrestigePerPersonalProvincePerMinute * (1 + capitalPrestige)
	end
	redraw = function()
		context = resolve()
		if not context or priority() then hide(); return end
		-- Once they accept, this is their land.
		if mode == "Grant" and not (context.me and context.holder and context.holder.rulerId == context.me.rulerId) then mode = "Info" end
		if mode == "Buy" and not (context.purchase and context.purchase.possible) then mode = "Info" end
		if not mode then showRadial(); return end
		Radial.Hide()
		beginActions()
		retiredAmount.Visible = false
		bar.Root.Visible = mode == "War" or mode == "Betrayal" or mode == "Naval"
		-- Building and appointing happen in person, so from elsewhere these panels offer the ride instead.
		local ride = if mode == "Build" or mode == "Lord" then Ride.Status(selected :: string) else nil
		local away = ride ~= nil and not ride.here
		lordBar.Root.Visible = mode == "Lord" and context.lordReason == nil and not away
		local pool = if mode == "Betrayal" and betrayalQuote then betrayalQuote.availableAfter else context.available
		local preview = CommitmentPolicy.Amount(pool, selectedPercent)
		bar.Set(selectedPercent, string.format("%d troops (%d%%)", preview, selectedPercent), (context.canDeclare or (mode == "Naval" and context.canNaval) or (mode == "Betrayal" and context.canBetray and betrayalQuote ~= nil)) and not busy())
		local holder = context.holder
		local root = context.root
		local place = context.definition.displayName
		header.Text = if mode == "Build" then "Build in " .. place
			elseif mode == "Lord" then "Appoint a lord in " .. place
			elseif mode == "Grant" then "Give " .. place
			elseif mode == "Buy" then (if context.purchase and context.purchase.takeBack then "Take back " else "Buy ") .. place
			elseif mode == "War" then (if holder then "Attack " else "Conquer ") .. place
			elseif mode == "Naval" then "Attack " .. place .. " by sea"
			elseif mode == "Betrayal" then "Betray your liege"
			elseif mode == "Diplomacy" or mode == "Message" then mode .. " · " .. (if holder then holder.displayName else place)
			else place
		close.Text = if mode == "War" or mode == "Naval" or mode == "Betrayal" or mode == "Lord" then "Cancel" else "Back"
		local militia = context.province and context.province.neutralDefense
		local militiaText = if typeof(militia) == "table" then tostring(militia.current) else "…"
		local lines: { any } = {}
		local overLimit = table.find(State.economy.unpaid or {}, selected) ~= nil
		local tooFew = string.format("Too few troops for %d%%. Pick more.", selectedPercent)
		local minimum = MilitaryCombat.MinimumDefenders(holder)
		local defenders = { "Defenders", "At least " .. minimum }
		local likelyLoss = if holder and preview <= minimum then "Probably too few to win." else nil
		-- The same three facts open every attack: who, what defends it, what you have.
		local function attackFacts()
			if holder then
				table.insert(lines, { "Ruled by", RankRules.FullName(holder) })
				if root and root.rulerId ~= holder.rulerId then table.insert(lines, { "Defended by", root.displayName }) end
				table.insert(lines, defenders)
			else table.insert(lines, { "Defenders", militiaText .. " militia" }) end
			table.insert(lines, { "Your army", context.available .. " ready" })
		end
		local trip = if plan and plan.targetId == selected then plan else nil
		local blocked = trip and trip.blocked
		local function rideTime()
			if trip and (tonumber(trip.seconds) or 0) > 0 then table.insert(lines, { "Ride there", math.ceil(trip.seconds) .. "s" }) end
		end
		-- Leading and sending, side by side: how many, whether you go too, and how long it takes.
		local sendable = CommitmentPolicy.Amount(context.available, selectedPercent)
		local sendBlocked = trip and trip.sendBlocked
		local sendReason = if State.military.army then "You already have an army out" elseif sendBlocked then sendBlocked elseif sendable < TravelConfig.SmallestSentArmy then string.format("Send at least %d", TravelConfig.SmallestSentArmy) else nil
		local unit = if Device.IsPhone() then "" else " troops"
		local function takes(seconds: any): string return if (tonumber(seconds) or 0) > 0 then " · " .. math.ceil(seconds) .. "s" else "" end
		local function note(text: string)
			table.insert(lines, ""); table.insert(lines, text)
		end
		local function offerRide(purpose: string)
			if not ride then return end
			note("You have to be here to " .. purpose .. ".")
			if ride.note then table.insert(lines, ride.note) end
			if ride.label then action(ride.label, function() Ride.Go(selected :: string) end) end
		end
		if mode == "Build" then
			lines = { { "Your gold", tostring(State.economy.gold or "—") } }
			if overLimit then table.insert(lines, "Over your limit: earns no gold") end
			if farmFeedback ~= "" then table.insert(lines, farmFeedback) end
			local row = nil
			for _, entry in State.buildings.provinces or {} do if entry.territoryId == selected then row = entry end end
			local gold = tonumber(State.economy.gold) or 0
			local own = context.me and holder and context.me.rulerId == holder.rulerId
			local ended = gui:GetAttribute("MatchEnded") == true
			local mustGo = away and own == true and not ended
			if mustGo then offerRide("build") end
			for _, kind in { "Farm", "Town", "Castle", "Capital" } do
				local level = if row then row[string.lower(kind) .. "Level"] or 0 else 0
				local costs = BuildingConfig[kind .. "Costs"]
				local enabled, reason = FarmPolicy.Check(level, level, if row then row.ownershipRevision else 0, if row then row.ownershipRevision else 0, own == true, ended, gold, costs)
				if not row then enabled = false; reason = "Loading…" end
				local damaged = row and row.damage and row.damage[kind] == true
				local relocate = kind == "Capital" and State.buildings.capitalProvince and State.buildings.capitalProvince ~= selected
				local operation = if damaged then "RepairBuilding" elseif relocate then "RelocateCapital" else "PurchaseBuilding"
				local price = if damaged then costs[level] * .5 elseif relocate then 0 else costs[level + 1] or 0
				if damaged or relocate then
					enabled = own == true and not ended and gold >= price
					reason = if ended then "Match ended" elseif own ~= true then "You don't own this province" else string.format("Need %g more gold", price - gold)
				end
				if mustGo then enabled = false; reason = "" end
				local placing = kind == "Capital" and (level == 0 or relocate) and not damaged
				if placing and State.buildings.placementReason ~= "" then enabled = false; reason = State.buildings.placementReason or "Loading…" end
				if farmPending then enabled = false; reason = "Working…" end
				local function benefit(at: number): string
					if kind == "Farm" then return string.format("+%d gold per minute", FarmPolicy.Income(at)) end
					if kind == "Town" then return string.format("+%d army limit · 10 troops for %g gold", BuildingConfig.TownCapacity[at] or 0, BuildingPolicy.PriceTenths(at) / 10) end
					if kind == "Castle" then
						local strength = BuildingConfig.CastleStrength[at] or 0
						return string.format("%g defense · %g with %g spare troops", strength * .25, strength, strength * .75)
					end
					local parts = { string.format("%+g%% defense", (BuildingConfig.CapitalDefense[at] or BuildingConfig.NoCapitalDefense) * 100) }
					local combat, prestige = BuildingConfig.CapitalCombat[at] or 0, BuildingConfig.CapitalPrestige[at] or 0
					if combat ~= 0 then table.insert(parts, string.format("%+g%% combat", combat * 100)) end
					if prestige ~= 0 then table.insert(parts, string.format("%+g%% prestige", prestige * 100)) end
					return table.concat(parts, " · ")
				end
				-- What pressing it does and costs, then what you get.
				local title, detail
				if damaged then
					title, detail = string.format("Repair %s · %g gold", kind, price), { string.format("Level %d. No bonus until repaired", level) }
				elseif relocate then
					title, detail = "Move Capital here · free", { string.format("Keeps its level (%d)", State.buildings.capitalLevel or 0) }
				elseif level == 0 then
					title, detail = string.format("Build %s · %d gold", kind, costs[1]), { benefit(1) }
					if placing then detail[1] ..= string.format(" (%g%% without one)", BuildingConfig.NoCapitalDefense * 100) end
				elseif level < 5 then
					title, detail = string.format("Upgrade %s to level %d · %d gold", kind, level + 1, costs[level + 1]), { "Now: " .. benefit(level), "Next: " .. benefit(level + 1) }
				else title, detail = kind .. " · Level 5 (max)", { benefit(5) } end
				if kind == "Capital" then table.insert(detail, "Lose it and you serve whoever takes it") end
				if placing and enabled then table.insert(detail, "Place it before a rival reaches you") end
				if not enabled and reason ~= "" and (level < 5 or damaged or relocate or farmPending) then table.insert(detail, reason) end
				action(title, function()
					if farmPending or not row or not enabled then return end
					farmSequence += 1
					local token = farmSequence
					farmPending = token; farmFeedback = ""
					MatchIntent.Send(remotes.BuildingsClientEvent :: RemoteEvent, operation, selected, level, row.ownershipRevision, token, kind, State.buildings.capitalRevision)
					redraw()
					task.delay(8, function()
						if farmPending == token then farmPending = nil; farmFeedback = "That took too long. Try again."; MatchIntent.Send(remotes.BuildingsClientEvent :: RemoteEvent, "Ready"); if mode == "Build" then redraw() end end
					end)
				end, enabled, false, table.concat(detail, "\n"))
			end
		elseif mode == "Lord" then
			local row = nil
			for _, entry in State.buildings.provinces or {} do if entry.territoryId == selected then row = entry end end
			local function working(kind: string): number
				if not row or (row.damage and row.damage[kind]) then return 0 end
				return row[string.lower(kind) .. "Level"] or 0
			end
			local most = LordPolicy.MaxTroops(context.available, working("Town"))
			local amount = math.floor(most * lordPercent / 100)
			local reason = context.lordReason or (if not row then "Loading…" else nil)
			lordBar.Set(lordPercent, string.format("Leave %d troops (most: %d)", amount, most), reason == nil and lordPending == nil)
			if reason then
				table.insert(lines, reason)
			else
				local earns = provinceGold()
				local loss = goldLost(earns)
				table.insert(lines, "An AI vassal will rule and defend it.")
				table.insert(lines, { "Pays you each minute", RulerWeight.Text(earns[selected] / EconomyConfig.LordShareDivisor) .. " gold" })
				note("You give up the troops you leave and:")
				if loss > 0 then table.insert(lines, { "Gold each minute", RulerWeight.Text(loss) }) end
				table.insert(lines, { "Prestige each minute", RulerWeight.Text(prestigeLost()) })
				table.insert(lines, { "Land toward winning", "Two thirds" })
				for _, id in context.me.vassalIds do
					if context.rulers[id] and not context.rulers[id].isAI then
						note("This makes you weaker. A strong vassal could break away.")
						break
					end
				end
				if away then offerRide("appoint a lord")
				else note(if lordFeedback ~= "" then lordFeedback elseif lordPending then "Appointing…"
					else string.format("You can take it back later for a price: %d gold as it stands.", LandPurchasePolicy.Price({ Farm = row.farmLevel, Town = row.townLevel, Castle = row.castleLevel }, row.damage or {}))) end
			end
			if reason or not away then action(if amount > 0 then string.format("Appoint with %d troops", amount) else "Appoint with no troops", function()
				local latest = resolve()
				if lordPending or not latest or latest.lordReason or not row then redraw(); return end
				lordSequence += 1
				local token = lordSequence
				lordPending = token; lordFeedback = ""
				MatchIntent.Send(remotes.LordsClientEvent :: RemoteEvent, "Appoint", selected, amount, row.ownershipRevision, token)
				redraw()
				task.delay(8, function()
					if lordPending == token then lordPending = nil; lordFeedback = "That took too long. Try again."; if mode == "Lord" then redraw() end end
				end)
			end, reason == nil and lordPending == nil) end
		elseif mode == "Grant" then
			local open = nil
			for _, offer in State.grants.requests or {} do
				if offer.territoryId == selected and offer.fromRulerId == context.me.rulerId then open = offer end
			end
			if open then
				local to = context.rulers[open.toRulerId]
				table.insert(lines, string.format("Waiting for %s to answer…", if to then to.displayName else "them"))
				action("Cancel offer", function() MatchIntent.Send(remotes.GrantsClientEvent :: RemoteEvent, "Cancel", open.requestId) end)
			elseif context.lordReason then
				table.insert(lines, context.lordReason)
			else
				local earns = provinceGold()
				local loss = goldLost(earns)
				table.insert(lines, "Your vassal will own and defend it.")
				table.insert(lines, "While they serve you, it counts fully toward winning.")
				table.insert(lines, { "Pays you each minute", RulerWeight.Text(earns[selected] / EconomyConfig.LordShareDivisor) .. " gold" })
				note("You give up:")
				if loss > 0 then table.insert(lines, { "Gold each minute", RulerWeight.Text(loss) }) end
				table.insert(lines, { "Prestige each minute", RulerWeight.Text(prestigeLost()) })
				note(if #context.playerVassals == 0 then "You have no player vassals." else "To get it back, you'd have to buy or conquer it.")
				local revision = nil
				for _, entry in State.buildings.provinces or {} do if entry.territoryId == selected then revision = entry.ownershipRevision end end
				for _, vassal in context.playerVassals do
					local rows = landOf(vassal.rulerId, earns)
					table.insert(rows, { id = selected :: string, gold = earns[selected] })
					local paying = LandLimit.Split(rows, LandLimit.Limit(vassal.titleRank, #mapDef.territories))
					local label = "Offer to " .. vassal.displayName
					if not paying[selected] then label ..= "\nOver their limit: pays you nothing" end
					local change = regionChange(vassal.rulerId)
					if change < 0 then label ..= string.format("\nThey'd hold all of %s: you lose %d gold per minute", context.region.definition.displayName, -change) end
					action(label, function()
						if revision then MatchIntent.Send(remotes.GrantsClientEvent :: RemoteEvent, "Offer", selected, vassal.rulerId, revision) end
					end, revision ~= nil)
				end
			end
		elseif mode == "Buy" then
			local purchase = context.purchase
			local shared = State.permissions.shared == true
			local vote = nil
			for _, entry in State.votes.votes or {} do if entry.rulerId == context.me.rulerId then vote = entry end end
			table.insert(lines, { "Ruled by", RankRules.FullName(holder) })
			if purchase.takeBack then
				local gain = goldGained(provinceGold())
				table.insert(lines, { "Price", purchase.price .. " gold" })
				table.insert(lines, { "Your gold", string.format("%g", tonumber(State.economy.gold) or 0) })
				table.insert(lines, { "Troops that come back", if purchase.returning < purchase.troops then string.format("%d of %d (army full)", purchase.returning, purchase.troops) else tostring(purchase.returning) })
				table.insert(lines, if gain > 0.005 then { "Extra gold each minute", RulerWeight.Text(gain) } else "Over your limit: earns you no more gold")
				table.insert(lines, { "Land toward winning", "One third, then full" })
				note(purchase.reason or "The lord is dismissed. The land and its buildings are yours at once. Everyone is told.")
				action(string.format("Take back for %d gold", purchase.price), function()
					MatchIntent.Send(remotes.PurchasesClientEvent :: RemoteEvent, "TakeBack", selected, purchase.revision, purchase.price)
				end, purchase.reason == nil)
			elseif vote and vote.topic.territoryId == selected then
				table.insert(lines, { "Price", vote.topic.price .. " gold" })
				note("Your council is voting. " .. LandPurchasePolicy.Clock(vote.endsAt - workspace:GetServerTimeNow()) .. " left.")
				action("See the vote", function() fullSystem("Realm") end)
				action("Call off the vote", function() MatchIntent.Send(remotes.PurchasesClientEvent :: RemoteEvent, "CallOff") end)
			else
				local gain = goldGained(provinceGold())
				table.insert(lines, { "Price", purchase.price .. " gold" })
				table.insert(lines, { "Your gold", string.format("%g", tonumber(State.economy.gold) or 0) })
				table.insert(lines, if gain > 0.005 then { "Extra gold each minute", RulerWeight.Text(gain) } else "Over your limit: earns you no more gold")
				table.insert(lines, "Already counts toward winning")
				local reason = if vote then "Your council is already voting on other land." else purchase.reason
				note(reason or (if shared then "Your council votes on this. You pay only if they agree." else "They get the gold, and the land is yours at once."))
				action(string.format(if shared then "Ask the council: %d gold" else "Buy for %d gold", purchase.price), function()
					MatchIntent.Send(remotes.PurchasesClientEvent :: RemoteEvent, "Buy", selected, purchase.revision, purchase.price)
				end, reason == nil)
			end
		elseif mode == "War" then
			attackFacts()
			local leading = CommitmentPolicy.Amount(context.available + (tonumber(State.military.leading) or 0), selectedPercent)
			note(if context.warReason then Resolver.PlainReason(context.warReason)
				elseif blocked and sendBlocked then blocked
				elseif busy() then "Starting…"
				elseif leading == 0 then tooFew
				elseif likelyLoss then likelyLoss
				elseif pending and pending.territoryId == selected then "You're on your way. Confirm again to change troops."
				else "The battle starts when they arrive.")
			action(string.format("Lead %d%s", leading, unit), function()
				local latest = resolve()
				local n = if latest then CommitmentPolicy.Amount(latest.available + (tonumber(State.military.leading) or 0), selectedPercent) else 0
				if not latest or not latest.canDeclare or busy() or n <= 0 then redraw(); return end
				pendingToken += 1
				local token = pendingToken
				pending = { territoryId = selected, amount = n, percent = selectedPercent }
				MatchIntent.Send((remotes.WarfareClientEvent :: RemoteEvent), "DeclareWar", selected, n)
				trackRide()
				if attacking() then redraw() end
				task.delay(8, function()
					if busy() and token == pendingToken then pending = nil; if mode then redraw() end end
				end)
			end, context.canDeclare and leading > 0 and not blocked and not busy(), false, blocked or "You ride with them" .. takes(trip and trip.seconds))
			action(string.format("Send %d%s", sendable, unit), function()
				local latest = resolve()
				local n = if latest then CommitmentPolicy.Amount(latest.available, selectedPercent) else 0
				if not latest or not latest.canDeclare or busy() or State.military.army or n < TravelConfig.SmallestSentArmy then redraw(); return end
				pendingToken += 1
				local token = pendingToken
				pending = { territoryId = selected, sent = true }
				MatchIntent.Send((remotes.WarfareClientEvent :: RemoteEvent), "DeclareWar", selected, n, true)
				redraw()
				task.delay(8, function()
					if busy() and token == pendingToken then pending = nil; if mode then redraw() end end
				end)
			end, context.canDeclare and sendReason == nil and not busy(), false, sendReason or "You stay here" .. takes(trip and trip.sendSeconds))
		elseif mode == "Naval" then
			local choice = context.navalDepartures[1]
			attackFacts()
			if trip and trip.portId then
				local name = trip.portId
				for _, t in mapDef.territories do if t.id == trip.portId then name = t.displayName end end
				table.insert(lines, if trip.portSeconds > 0 then { "Ride to " .. name, math.ceil(trip.portSeconds) .. "s" } else { "Sails from", name })
				table.insert(lines, { "Sail", math.ceil(trip.sailSeconds) .. "s" })
			end
			note(if context.navalReason then Resolver.PlainReason(context.navalReason)
				elseif blocked and sendBlocked then blocked
				elseif busy() then "Launching…"
				elseif navalFeedback ~= "" then navalFeedback
				elseif preview == 0 then tooFew
				elseif likelyLoss then likelyLoss
				else "Troops are locked in once they sail." .. (if holder then " The enemy can respond when they land." else ""))
			-- Both send the same request; only `sent` differs.
			local function sail(sent: boolean)
				local latest = resolve();if busy() or not latest or not latest.canNaval then redraw();return end
				local amount = CommitmentPolicy.Amount(latest.available,selectedPercent)
				if amount <= 0 then navalFeedback = tooFew;redraw();return end
				local token = HttpService:GenerateGUID(false)
				pending = { naval = true, requestId = token, territoryId = selected, amount = amount }
				MatchIntent.Send((remotes.WarfareClientEvent :: RemoteEvent), "LaunchNaval",selected,amount,token,sent);redraw()
			end
			local ready = context.canNaval and choice ~= nil and not busy()
			action(string.format("Sail with %d%s", preview, unit), function() sail(false) end, ready and not blocked and preview > 0, false, blocked or "You go with them" .. takes(trip and trip.portId and trip.portSeconds + trip.sailSeconds))
			action(string.format("Send %d%s", preview, unit), function() sail(true) end, ready and sendReason == nil, false, sendReason or "You stay here" .. takes(trip and trip.armySeconds))
		elseif mode == "Betrayal" then
			local liege = context.me and context.rulers[context.me.liegeId]
			local liegeName = if liege then liege.displayName else "your liege"
			table.insert(lines, "You leave " .. liegeName .. " and attack " .. place .. ".")
			table.insert(lines, "You keep your own vassals.")
			table.insert(lines, liegeName .. " can ride there to defend it.")
			table.insert(lines, defenders)
			rideTime()
			if betrayalQuote then
				note(string.format("Cost: %d troops go to %s (30%% of your army)", betrayalQuote.penalty, liegeName))
				table.insert(lines, { "Your army after", betrayalQuote.availableAfter .. " ready" })
				if blocked then note(blocked) else table.insert(lines, "You pay when you arrive.") end
			end
			if betrayalFeedback ~= "" then note(betrayalFeedback) end
			local currentReview = betrayalQuote ~= nil and workspace:GetServerTimeNow() < betrayalQuote.expiresAt
			action("Check the cost again", function()
				if busy() or reviewPending then return end
				reviewPending = true; betrayalQuote = nil; betrayalFeedback = "Checking the cost…"
				MatchIntent.Send((remotes.WarfareClientEvent :: RemoteEvent), "PrepareBetrayal", selected); redraw()
			end, not busy() and not reviewPending)
			action(if betrayalQuote then string.format("Betray: pay %d, attack with %d", betrayalQuote.penalty, preview) else "Betray", function()
				if busy() or not betrayalQuote or workspace:GetServerTimeNow() >= betrayalQuote.expiresAt then betrayalFeedback = "That offer timed out. Check the cost again."; redraw(); return end
				local latest = resolve()
				if not latest or not latest.canBetray then betrayalFeedback = "You can't betray them right now."; redraw(); return end
				pending = { territoryId = selected, amount = CommitmentPolicy.Amount(betrayalQuote.availableAfter, selectedPercent), percent = selectedPercent, betrayal = true }
				MatchIntent.Send((remotes.WarfareClientEvent :: RemoteEvent), "Betray", selected, betrayalQuote.token); redraw()
			end, currentReview and context.canBetray and not blocked and not busy(), true)
		elseif mode == "Diplomacy" then
			table.insert(lines, { "Right now", Resolver.ShortRelation(context.relation) })
			local warned = false
			for _, item in context.diplomacy do
				if item.note then
					table.insert(lines, item.note)
					continue
				end
				if not warned and string.sub(item.action, 1, 5) == "Break" then
					warned = true
					table.insert(lines, "A broken deal holds for " .. LandPurchasePolicy.Clock(DiplomacyConfig.BreakNoticeSeconds) .. " more.")
				end
				action(item.label, function()
					local latest = resolve()
					if not latest then return end
					for _, valid in latest.diplomacy do
						if valid.action == item.action and valid.target == item.target and valid.system == item.system then
							MatchIntent.Send((remotes[valid.system .. "ClientEvent"] :: RemoteEvent), valid.action, valid.target)
							return
						end
					end
					redraw()
				end, true, string.sub(item.action, 1, 5) == "Break")
			end
		elseif mode == "Message" then
			table.insert(lines, "Pick a chat.")
			for _, channel in context.communication do
				action(channel.label, function()
					fullSystem("Communications")
					if channel.userId then Communications.OpenDirect(channel.userId)
					else Communications.OpenContext(channel.contextId) end
				end)
			end
		else
			if holder then
				if lordFeedback ~= "" then table.insert(lines, lordFeedback); table.insert(lines, "") end
				local personal, realm, thirds = 0, 0, 0
				for _, t in State.territory.territories do
					if t.ownerRulerId == holder.rulerId then personal += 1 end
					local r = context.rulers[t.ownerRulerId]
					if r and (r.rootRulerId or r.rulerId) == (holder.rootRulerId or holder.rulerId) then realm += 1; thirds += RulerWeight.Thirds(r) end
				end
				local liege = context.rulers[holder.liegeId]
				local mine = context.me and holder.rulerId == context.me.rulerId
				table.insert(lines, { "Ruled by", if mine then "You" else RankRules.FullName(holder) })
				if mine and overLimit then table.insert(lines, "Over your limit: earns no gold") end
				-- Your own lord gets a shorter panel: how they feel first, then what they have.
				local lord = nil
				for _, entry in State.lords.lords or {} do if entry.rulerId == holder.rulerId then lord = entry end end
				if lord then
					table.insert(lines, if lord.leavesIn then string.format("Leaving your realm in %ds", lord.leavesIn) else "Your vassal · " .. lord.loyalty)
					table.insert(lines, if lord.leavesIn then "Visit or send gold to keep them" else lord.reason)
					table.insert(lines, "")
				else
					if not mine then table.insert(lines, { "To you", Resolver.ShortRelation(context.relation) }) end
					table.insert(lines, defenders)
				end
				if liege and not (context.me and liege.rulerId == context.me.rulerId) then table.insert(lines, { if mine then "Your liege" else "Their liege", liege.displayName }) end
				for _, payment in State.economy.landPayments or {} do
					if payment.id == selected and (payment.gold > 0 or not payment.paid) then
						table.insert(lines, if payment.paid then { "Pays your liege each minute", RulerWeight.Text(payment.gold) .. " gold" }
							elseif payment.gold > 0 then { "Pays you each minute", RulerWeight.Text(payment.gold) .. " gold" }
							else "Over their limit: pays you nothing")
					end
				end
				if lord then
					table.insert(lines, { "Troops", string.format("%d / %d", lord.troops, lord.limit) })
					table.insert(lines, { "Gold", string.format("%g", lord.gold) })
					table.insert(lines, lord.plan)
					table.insert(lines, { "Pays you each minute", RulerWeight.Text(lord.share) .. " gold" })
					if context.purchase and context.purchase.takeBack then table.insert(lines, { "Take back", context.purchase.price .. " gold" }) end
				elseif not (holder.isLord and holder.independent) then
					table.insert(lines, { if mine then "Your provinces" else "Their provinces", tostring(personal) })
					if realm ~= personal then table.insert(lines, { "Whole realm", tostring(realm) }) end
				end
				if not lord and not (holder.isAI and holder.independent) and thirds < realm * 3 then table.insert(lines, { "Counts toward winning as", RulerWeight.Text(RulerWeight.FromThirds(thirds)) }) end
			else
				table.insert(lines, { "Ruled by", "Nobody" })
				table.insert(lines, { "Defenders", militiaText .. " militia" })
			end
			-- Buildings are public, and shown here because Build is dark when you're away.
			local built, broken = {}, {}
			for _, entry in State.buildings.provinces or {} do
				if entry.territoryId ~= selected then continue end
				for _, kind in { "Farm", "Town", "Castle", "Capital" } do
					local level = entry[string.lower(kind) .. "Level"] or 0
					if level > 0 then table.insert(built, kind .. " " .. level) end
					if level > 0 and entry.damage and entry.damage[kind] then table.insert(broken, kind) end
				end
			end
			if #built > 0 then table.insert(lines, { "Buildings", table.concat(built, ", ") }) end
			if #broken > 0 then table.insert(lines, { "Damaged", table.concat(broken, ", ") }) end
			local regionText = Resolver.PlaceText(context, context.region)
			if regionText then
				note(regionText)
				if not context.region.holder then table.insert(lines, string.format("Hold all %d: +%d gold per minute", #context.region.definition.provinces, EconomyConfig.RegionGoldPerMinute)) end
			end
			local islandText = Resolver.PlaceText(context, context.island)
			if islandText then table.insert(lines, islandText) end
			if context.helping then note(context.helping)
			elseif context.war then note("There's a battle here.") end
			for _, lord in State.lords.lords or {} do
				if not holder or lord.rulerId ~= holder.rulerId then continue end
				local price = LordConfig.Loyalty.GiftGold
				local reason = if gui:GetAttribute("MatchEnded") == true then "Match ended"
					elseif lordPending then "Sending…"
					elseif not lord.giftReady then "Gift sent. Wait a minute"
					elseif (tonumber(State.economy.gold) or 0) < price then string.format("Gift: need %g more gold", price - (tonumber(State.economy.gold) or 0))
					else nil
				action(reason or string.format("Send a gift: %d gold", price), function()
					if lordPending or reason then return end
					lordSequence += 1
					local token = lordSequence
					lordPending = token; lordFeedback = ""
					MatchIntent.Send(remotes.LordsClientEvent :: RemoteEvent, "Gift", lord.rulerId, token)
					redraw()
					task.delay(8, function()
						if lordPending == token then lordPending = nil; lordFeedback = "That took too long. Try again."; if mode == "Info" then redraw() end end
					end)
				end, reason == nil)
				-- What the lord spends on first. The liege decides; the lord gets no stronger.
				local over = gui:GetAttribute("MatchEnded") == true
				local focus = lord.focus or "Own"
				for _, choice in { { "Build", "Favour buildings", "Favouring buildings" }, { "Arm", "Favour the army", "Favouring the army" }, { "Own", "Their choice", "Deciding for themselves" } } do
					action(if focus == choice[1] then choice[3] else choice[2], function()
						MatchIntent.Send(remotes.LordsClientEvent :: RemoteEvent, "Focus", lord.rulerId, choice[1])
					end, focus ~= choice[1] and not over)
				end
				if not lord.leavesIn then continue end
				for _, item in context.actions do
					if item.id == "Go" then action("Go there now", function() Controller.OpenWorkflow("Go") end) end
				end
			end
			if holder and context.me and (holder.rootRulerId or holder.rulerId) == (context.me.rootRulerId or context.me.rulerId) then
				action("Open my realm", function() fullSystem("Realm") end)
			end
		end
		endActions()
		showFacts(lines)
		layout()
		Transitions.Show(shell, true)
	end
	MatchIntent.ConnectPush((remotes.WarfareServerEvent :: RemoteEvent), function(kind,payload)
		if kind ~= "NavalResult" then return end
		local ok,data = pcall(HttpService.JSONDecode,HttpService,payload)
		if not ok or typeof(data) ~= "table" or not pending or not pending.naval or data.requestId ~= pending.requestId then return end
		local targetId = pending.territoryId
		pending = nil;navalFeedback = data.message
		if data.accepted and data.active then Map.Select(targetId,"silent"); gui:SetAttribute("MilitaryContextMode","Battle");fullSystem("Military")
		elseif data.accepted then hide()
		else redraw() end
	end)
	MatchIntent.ConnectPush(remotes:WaitForChild("TravelServerEvent") :: RemoteEvent, function(kind, payload)
		if kind ~= "Plan" then return end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
		if not ok or typeof(data) ~= "table" or data.targetId ~= selected then return end
		plan = data
		if attacking() then redraw() end
	end)
	local function dealEnding(): boolean
		local context = if mode == "Diplomacy" then resolve() else nil
		if context then for _, item in context.diplomacy do if item.note then return true end end end
		return false
	end
	local function inPerson(): boolean return mode == "Build" or mode == "Lord" end
	Ride.Changed.Event:Connect(function() if inPerson() then redraw() end end)
	-- Ride times change as you move and as land changes hands.
	task.spawn(function()
		while task.wait(1) do if attacking() then askPlan() elseif mode == "Buy" or inPerson() or dealEnding() then redraw() end end
	end)
	MatchIntent.ConnectPush(remotes:WaitForChild("BuildingsServerEvent") :: RemoteEvent, function(kind, payload)
		if kind ~= "FarmResult" and kind ~= "BuildingResult" then return end
		local ok, result = pcall(HttpService.JSONDecode, HttpService, payload)
		if ok and typeof(result) == "table" and farmPending == result.requestId then
			farmPending = nil; farmFeedback = if result.territoryId == selected then result.message else ""; if mode == "Build" then redraw() end
		end
	end)
	MatchIntent.ConnectPush(remotes:WaitForChild("LordsServerEvent") :: RemoteEvent, function(kind, payload)
		if kind ~= "AppointResult" and kind ~= "GiftResult" then return end
		local ok, result = pcall(HttpService.JSONDecode, HttpService, payload)
		if not ok or typeof(result) ~= "table" or lordPending ~= result.requestId then return end
		lordPending = nil
		if kind == "GiftResult" then
			-- The panel already shows a gift that went through.
			lordFeedback = if result.accepted then "" else result.message
			if mode == "Info" then redraw() end
			return
		end
		if mode ~= "Lord" or result.territoryId ~= selected then return end
		lordFeedback = result.message
		if result.accepted then mode = "Info" end
		redraw()
	end)
	Radial.Start(gui, Controller.OpenWorkflow)
	Map.SelectionChanged.Event:Connect(function(id, position, workflow)
		if selected ~= id then farmFeedback = ""; lordFeedback = "" end
		selected = id; point = position or point
		selectedPercent = 10
		if workflow == "silent" then hide()
		elseif workflow then Controller.OpenWorkflow(workflow)
		else showRadial() end
	end)
	close.Activated:Connect(showRadial)
	gui:GetAttributeChangedSignal("SelectedSystem"):Connect(function()
		if gui:GetAttribute("SelectedSystem") ~= "Map" then hide() end
	end)
	for _, name in { "VassalageOfferOverlay", "DiplomacyOfferOverlay" } do
		gui[name]:GetPropertyChangedSignal("Visible"):Connect(function()
			if priority() then
				hide()
				if gui:GetAttribute("SelectedSystem") == "Military" then Strategy.OpenSystem("Map") end
			end
		end)
	end
	for _, name in { "RealmOverviewOpen", "VictoryOverlayOpen", "MatchEnded" } do
		gui:GetAttributeChangedSignal(name):Connect(function()
			if priority() then
				hide()
				if gui:GetAttribute("SelectedSystem") == "Military" then Strategy.OpenSystem("Map") end
			elseif Transitions.IsOpen(shell) or Transitions.IsOpen(gui.ContextRadialPanel) then redraw() end
		end)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.Escape and not processed then hide() end
	end)
	-- The Map tab always returns to the plain map.
	gui.StrategyNavigation.Map.Activated:Connect(hide)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	Device.Changed.Event:Connect(layout)
	for _, attribute in { "NewPlaces", "PlaceTop", "PlaceRight" } do gui:GetAttributeChangedSignal(attribute):Connect(layout) end
	local laidOut = -1
	facts:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local height = factsHeight()
		if height ~= laidOut then laidOut = height; layout() end
	end)
	Theme.PresentationChanged.Event:Connect(layout)
	State.Changed.Event:Connect(function(system, kind, data)
		if system == "travel" and kind == "State" then trackRide() end
		if pending and pending.sent and system == "military" and kind == "State" then
			if data.army and data.army.targetId == pending.territoryId then pending = nil; if mode == "War" then hide() end end
		elseif pending and not pending.naval and system == "military" and kind == "State" then
			for _, war in data.wars or {} do
				-- Your own attack only: an ally may have reached the same province first.
				-- A betrayal picks its troops now; any other attack locked them in before setting out.
				if war.targetTerritoryId == pending.territoryId and war.role == "Attacker" and not war.helping and not war.sent
					and (if pending.betrayal then war.phase == "commit" and not war.locked else war.phase == "commit" or war.phase == "present") then
					-- Your army can shrink during the ride; never ask for more than you have.
					local initial = math.min(pending.amount, tonumber(data.available) or 0)
					local percent = pending.percent
					local targetId = pending.territoryId
					local rode, chooses = pending.riding, pending.betrayal
					pending = nil
					if chooses then Military.PrepareCommit(war.warId, initial, percent) end
					-- Open the battle, unless you started doing something else on the way.
					if not rode or (gui:GetAttribute("SelectedSystem") == "Map" and not mode and not Transitions.IsOpen(gui.ContextRadialPanel)) then
						Map.Select(targetId, "silent")
						gui:SetAttribute("MilitaryContextMode", "Battle")
						fullSystem("Military")
					end
					break
				end
			end
		elseif busy() and not pending.betrayal and not pending.naval and system == "warfare" and kind == "Notice" then pending = nil end
		if Transitions.IsOpen(shell) or Transitions.IsOpen(gui.ContextRadialPanel) then redraw() end
	end)
	local warfarePush = remotes.WarfareServerEvent :: RemoteEvent
	MatchIntent.ConnectPush(warfarePush, function(kind, payload)
		if kind ~= "BetrayalReview" and kind ~= "BetrayalResult" then return end
		local ok, receipt = pcall(HttpService.JSONDecode, HttpService, payload)
		if not ok or typeof(receipt) ~= "table" then return end
		if kind == "BetrayalResult" and pending and pending.betrayal and receipt.target == pending.territoryId and not receipt.accepted then
			pending = nil
		end
		if receipt.target ~= selected then return end
		if kind == "BetrayalReview" then
			reviewPending = false
			betrayalQuote = if receipt.accepted then receipt.review else nil
			betrayalFeedback = if receipt.accepted then "" else receipt.message
			if betrayalQuote then
				local quoteToken = betrayalQuote.token
				task.delay(math.max(0, betrayalQuote.expiresAt - workspace:GetServerTimeNow()), function()
					if betrayalQuote and betrayalQuote.token == quoteToken then
						betrayalQuote = nil; betrayalFeedback = "That offer timed out. Check the cost again."
						if mode == "Betrayal" then redraw() end
					end
				end)
			end
		elseif not receipt.accepted then pending = nil; betrayalQuote = nil; betrayalFeedback = receipt.message end
		if mode == "Betrayal" then redraw() end
	end)
	MatchIntent.OnChanged(function()
		farmPending = nil; farmFeedback = ""
		lordPending = nil; lordFeedback = ""
		pendingToken += 1;pending = nil;plan = nil;reviewPending = false;betrayalQuote = nil
		selectedPercent = 10;selected = nil;mode = nil;navalFeedback = "";betrayalFeedback = ""
		hide()
	end)
	gui:SetAttribute("MapContextEnabled", true)
	State.Start()
end
return Controller
