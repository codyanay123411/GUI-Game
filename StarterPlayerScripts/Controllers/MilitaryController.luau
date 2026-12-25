--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)

--[[
	Player-relevant Military / Armies V0.1 HUD.
	Recruit / SetCommit / LockCommit intents only.
	Five-stop local commitment preview; integer intents and acknowledged edits only.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local PrototypeGuiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("PrototypeGuiTheme"))
local MilitaryConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("MilitaryConfig"))

local player = Players.LocalPlayer
local CommitmentPolicy = require(ReplicatedStorage.Shared.Util.CommitmentPolicy)
local CommitmentBar = require(script.Parent.CommitmentBar)
local RecruitmentPolicy = require(ReplicatedStorage.Shared.Util.RecruitmentPolicy)
local State = require(script.Parent.MapContextState)
local Ride = require(script.Parent.RideHere)
local Map = require(script.Parent.TerritoryMapController)
local MilitaryController = {}

local started = false
local COMMIT_DEBOUNCE_SEC = 0.08

local function decodeState(payload: any): any?
	if typeof(payload) == "string" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(payload)
		end)
		if ok and typeof(decoded) == "table" then
			return decoded
		end
		return nil
	elseif typeof(payload) == "table" then
		return payload
	end
	return nil
end

local function formatCountdown(endsAt: number): string
	local remaining = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
	return string.format("%ds", remaining)
end

function MilitaryController.Start()
	if started or _G.__MilitaryV01Started == true then
		return
	end
	started = true
	_G.__MilitaryV01Started = true

	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui", 12)
	if not (gui and gui:IsA("ScreenGui")) then
		warn("[Military] HierarchyPrototypeGui missing; HUD idle.")
		started = false
		_G.__MilitaryV01Started = nil
		return
	end

	local selectedValue = gui:WaitForChild("PresentationState"):WaitForChild("SelectedTerritoryId") :: StringValue
	local shell = gui:WaitForChild("MilitaryWorkflowPanel") :: CanvasGroup
	local panel = shell:WaitForChild("Content") :: ScrollingFrame
	local territoryNames = {}
	for _, definition in require(ReplicatedStorage.Shared.Config.MapCatalog).GetDefault().territories do territoryNames[definition.id] = definition.displayName end
	local stats = panel:WaitForChild("Stats") :: TextLabel
	PrototypeGuiTheme.applyPrimaryButton(panel:WaitForChild("BackButton") :: TextButton, true)
	local recruitBox = panel:WaitForChild("RecruitBox") :: TextBox
	local costLabel = panel:WaitForChild("CostLabel") :: TextLabel
	local recruitButton = panel:WaitForChild("RecruitButton") :: TextButton
	local maxRecruitButton = panel:WaitForChild("MaxRecruitButton") :: TextButton
	-- Points to your cheapest town when it isn't the province on screen.
	local cheaperButton = recruitButton:Clone()
	cheaperButton.Name = "CheaperButton"
	cheaperButton.Visible = false
	cheaperButton.Parent = panel
	recruitBox.Visible = false; recruitBox.Active = false; recruitBox.TextEditable = false
	maxRecruitButton.Visible = false; maxRecruitButton.Active = false
	local recruitBar: any
	local recruitPercent = 25
	local spendableGold: number? = nil
	local recruitSequence = 0
	local recruitFlight: any = nil
	local recruitStatus = ""
	local commitBody = panel:WaitForChild("CommitBody") :: TextLabel
	local retiredCommitBox = panel:WaitForChild("CommitBox") :: TextBox
	retiredCommitBox.Visible = false; retiredCommitBox.Active = false; retiredCommitBox.TextEditable = false
	local bar: any
	local lockButton = panel:WaitForChild("LockButton") :: TextButton
	local mapStage = gui:WaitForChild("MapStage") :: Frame
	local battleBanner = mapStage:WaitForChild("BattleBanner") :: TextLabel
	local resultToast = gui:WaitForChild("ResultToast") :: Frame
	local resultToastLabel = resultToast:WaitForChild("Label") :: TextLabel

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local intent = remotes:WaitForChild("MilitaryClientEvent") :: RemoteEvent
	local push = remotes:WaitForChild("MilitaryServerEvent") :: RemoteEvent

	local combatBonuses: any = nil
	local VassalCombat = require(ReplicatedStorage.Shared.Util.VassalCombat)
	local cap = 500
	local castleSupport = 0
	local recruitmentProvinces = {}
	local function recruitmentProvince(): any
		for _, row in recruitmentProvinces do if row.territoryId == selectedValue.Value then return row end end
		return nil
	end
	local function cheaperProvince(): any
		local shown = recruitmentProvince()
		local best = shown
		for _, row in recruitmentProvinces do if not best or row.priceTenths < best.priceTenths then best = row end end
		return if best ~= shown then best else nil
	end
	-- Nil unless this screen is open on one of your provinces.
	local function recruitRide(): Ride.Status?
		local province = recruitmentProvince()
		if not province or not shell.Visible or gui:GetAttribute("MilitaryContextMode") ~= "Recruit" or gui:GetAttribute("MatchEnded") == true then return nil end
		return Ride.Status(province.territoryId)
	end
	local total = 0
	local available = 0
	local committed = 0
	local marching = 0
	local wars = {}
	local hasState = false
	local noticeToken = 0
	local edits: { [string]: any } = {}
	local render: () -> ()
	local fieldStatus = ""
	local boundSessionWarId: string? = nil
	local lastBattleByTerritory: { [string]: any } = {}
	local lastBattleTokenByTerritory: { [string]: number } = {}

	lockButton.Text = "Lock in";
	(panel:WaitForChild("BackButton") :: TextButton).Text = "Back"

	local function showNotice(message: string)
		noticeToken += 1
		local token = noticeToken
		resultToastLabel.Text = message
		resultToast.Visible = true
		task.delay(6, function()
			if token == noticeToken then
				resultToast.Visible = false
			end
		end)
	end

	local function updateCost()
		local province = recruitmentProvince()
		local cost, amount = RecruitmentPolicy.Preview(spendableGold or 0, recruitPercent, total, cap, if province then province.townLevel else 0)
		local ended = gui:GetAttribute("MatchEnded") == true
		local canEdit = hasState and spendableGold ~= nil and not ended and recruitFlight == nil and province ~= nil
		local ride = recruitRide()
		local away = ride ~= nil and not ride.here and recruitFlight == nil
		recruitBar.Set(recruitPercent, string.format("%d troops for %g gold", amount, cost), canEdit)
		local lines = {}
		if ended then table.insert(lines, "The match is over.")
		elseif recruitFlight then table.insert(lines, "Recruiting…")
		elseif not hasState or spendableGold == nil then table.insert(lines, "Loading…")
		elseif not province then table.insert(lines, "Pick one of your own provinces to recruit.")
		elseif ride and away then
			table.insert(lines, "You have to be here to recruit.")
			if ride.note then table.insert(lines, ride.note) end
		elseif total >= cap then table.insert(lines, "Army full. Build a Town to raise your limit.")
		elseif cost == 0 then table.insert(lines, "Not enough gold or army room for 10 troops.")
		end
		if province then table.insert(lines, string.format("%g gold per 10 troops · Room for %d", province.priceTenths / 10, math.max(0, cap - total))) end
		if recruitStatus ~= "" then table.insert(lines, recruitStatus) end
		costLabel.Text = table.concat(lines, "\n")
		recruitButton.Text = if recruitFlight then "Recruiting…" elseif amount > 0 then string.format("Recruit %d troops", amount) else "Recruit"
		recruitButton.Active = canEdit and cost >= 1
		if ride and away then
			recruitButton.Active = ride.label ~= nil
			if ride.label then recruitButton.Text = ride.label end
		end
		PrototypeGuiTheme.applyPrimaryButton(recruitButton, recruitButton.Active)
		local cheaper = cheaperProvince()
		cheaperButton.Visible = cheaper ~= nil and not ended and gui:GetAttribute("MilitaryContextMode") == "Recruit"
		if cheaper then cheaperButton.Text = string.format("Cheaper in %s: %g gold per 10", territoryNames[cheaper.territoryId] or cheaper.territoryId, cheaper.priceTenths / 10) end
		PrototypeGuiTheme.applyPrimaryButton(cheaperButton, true)
	end
	recruitBar = CommitmentBar.Create(panel, "RecruitmentBar", recruitButton.ZIndex, function(percent: number, _final: boolean)
		recruitPercent = percent
		recruitStatus = ""
		updateCost()
	end, RecruitmentPolicy.Stops)

	local function isLiveWar(war: any): boolean
		return war ~= nil and (war.phase == "travel" or war.phase == "commit" or war.phase == "present")
	end

	local function liveWars(): { any }
		local live = {}
		for _, war in wars do
			-- An ally's battle isn't yours until you're there.
			if isLiveWar(war) and not (war.helping and not war.present) then
				table.insert(live, war)
			end
		end
		return live
	end

	local function warForTarget(territoryId: string): any?
		if territoryId == "" then
			return nil
		end
		for _, war in wars do
			if isLiveWar(war) and war.targetTerritoryId == territoryId then
				return war
			end
		end
		return nil
	end

	-- Display/input context only. Selection never mutates server Military state.
	local function displayedWar(): any?
		local selected = selectedValue.Value
		local matched = warForTarget(selected)
		if matched then
			return matched
		end
		-- Empty selection + exactly one war: keep single-war HUD without a map click.
		if selected == "" then
			local live = liveWars()
			if #live == 1 then
				return live[1]
			end
		end
		return nil
	end

	local function activeCommitWar(): any?
		return displayedWar()
	end

	local function resetCommitInput()
		fieldStatus = ""
		boundSessionWarId = nil
	end

	-- A defender who hasn't reached the land, and can still try to.
	local function isAway(war: any): boolean
		return war.present == false and war.locked ~= true and (war.phase == "commit" or war.phase == "travel")
	end
	local function ownTrip(): any?
		for _, ruler in State.hierarchy.rulers or {} do
			if tonumber(ruler.userId) ~= player.UserId then continue end
			for _, row in State.travel.rulers or {} do if row.rulerId == ruler.rulerId then return row.trip end end
		end
		return nil
	end

	local function lastBattleDuration(): number
		local override = panel:GetAttribute("DebugLastBattleSeconds")
		if typeof(override) == "number" and override == override and override > 0 then
			return override
		end
		local configured = tonumber(MilitaryConfig.LastBattleSummarySeconds)
		if configured and configured > 0 then
			return configured
		end
		return 20
	end

	local function lastBattleTerritoryId(result: any): string?
		if typeof(result.targetTerritoryId) == "string" and result.targetTerritoryId ~= "" then
			return result.targetTerritoryId
		end
		return nil
	end

	local function lastBattleForTerritory(territoryId: string): any?
		if territoryId == "" then
			return nil
		end
		return lastBattleByTerritory[territoryId]
	end

	local function soleCachedLastBattle(): any?
		local found: any? = nil
		local n = 0
		for _, result in lastBattleByTerritory do
			n += 1
			found = result
		end
		if n == 1 then
			return found
		end
		return nil
	end

	local function discardTerritoryLastBattle(territoryId: string)
		lastBattleTokenByTerritory[territoryId] = (lastBattleTokenByTerritory[territoryId] or 0) + 1
		lastBattleByTerritory[territoryId] = nil
	end

	local function formatLastBattle(result: any): string
		local place = result.targetDisplayName
		if typeof(place) ~= "string" or place == "" then
			place = result.targetTerritoryId
		end
		if typeof(place) ~= "string" or place == "" then
			place = "contested territory"
		end
		local parts = {
			(if result.won == true then "You won at " else "You lost at ") .. place,
			string.format("You sent %d, lost %d", tonumber(result.committed) or 0, tonumber(result.casualties) or 0)
				.. (if result.sideCommitted then string.format("\nYour side sent %d", result.sideCommitted) else ""),
			if (tonumber(result.garrison) or 0) > 0 then string.format("Local fighters: %d", result.garrison) else "",
			string.format("They had %d", tonumber(result.enemyCommitted) or 0),
			if (tonumber(result.committed) or 0) > 0 then string.format("Survivors: %d", tonumber(result.survivors) or 0) else "",
			if (tonumber(result.ownCastleStrength) or 0) > 0 then string.format("Your Castle added %g defense. Its %d guards are safe.", result.ownCastleStrength, result.ownCastleSupport or 0) else "",
		}
		for i = #parts, 1, -1 do if parts[i] == "" then table.remove(parts, i) end end
		return table.concat(parts, "\n")
	end

	local function beginLastBattle(result: any)
		local territoryId = lastBattleTerritoryId(result)
		if territoryId == nil then
			return
		end
		lastBattleTokenByTerritory[territoryId] = (lastBattleTokenByTerritory[territoryId] or 0) + 1
		local token = lastBattleTokenByTerritory[territoryId]
		local generation = MatchIntent.GetGeneration()
		lastBattleByTerritory[territoryId] = result
		local displayed = displayedWar()
		if displayed == nil or displayed.targetTerritoryId == territoryId then
			resetCommitInput()
		end
		task.delay(lastBattleDuration(), function()
			if generation == MatchIntent.GetGeneration() and lastBattleTokenByTerritory[territoryId] == token then
				lastBattleByTerritory[territoryId] = nil
			end
		end)
	end

	local function editFor(warId: string): any
		if not edits[warId] then edits[warId] = CommitmentPolicy.New() end
		return edits[warId]
	end
	local function syncCommitInputToSession()
		local session = displayedWar()
		local id = if session then session.warId else nil
		if boundSessionWarId ~= id then fieldStatus = ""; boundSessionWarId = id end
	end
	local function maxCommitFor(war: any): number
		return CommitmentPolicy.Pool(available, tonumber(war.intended))
	end
	local function byWarId(id: string): any?
		for _, war in wars do if war.warId == id then return war end end
		return nil
	end
	local function trySendCommit(warId: string): boolean
		local war = byWarId(warId)
		if not war or war.phase ~= "commit" or war.locked or gui:GetAttribute("MatchEnded") then return false end
		local edit = editFor(warId)
		local flight = CommitmentPolicy.Begin(edit)
		if not flight then return false end
		MatchIntent.Send(intent, "SetCommit", warId, flight.amount)
		task.delay(8, function()
			if edit.flight == flight then
				edit.flight = nil; edit.rejected = true
				if boundSessionWarId == warId then fieldStatus = "That took too long. Pick an amount again." end
				render()
			end
		end)
		return true
	end
	local function scheduleCommitSend(warId: string, final: boolean)
		local edit = editFor(warId)
		edit.token = (edit.token or 0) + 1
		local token = edit.token
		if final then trySendCommit(warId); return end
		task.delay(COMMIT_DEBOUNCE_SEC, function()
			if token == edit.token then trySendCommit(warId) end
		end)
	end
	bar = CommitmentBar.Create(panel, "CommitmentBar", 87, function(percent, final)
		local war = activeCommitWar()
		if not war or war.phase ~= "commit" or war.locked or gui:GetAttribute("MatchEnded") then return end
		local edit = editFor(war.warId)
		local amount = CommitmentPolicy.Amount(maxCommitFor(war), percent)
		if edit.percent ~= percent or edit.amount ~= amount or edit.rejected then
			CommitmentPolicy.Choose(edit, percent, amount)
			fieldStatus = ""
		end
		scheduleCommitSend(war.warId, final)
		render()
	end)
	-- Confirm's deliberately chosen integer amount uses the same submission/receipt path.
	function MilitaryController.PrepareCommit(warId: string, amount: number, percent: number): boolean
		local war = byWarId(warId)
		if not war or war.phase ~= "commit" or war.locked then return false end
		if not CommitmentPolicy.IsStop(percent) or amount ~= amount or amount < 0 or amount % 1 ~= 0 then return false end
		CommitmentPolicy.Choose(editFor(warId), percent, amount)
		return trySendCommit(warId)
	end

	render = function()
		gui:SetAttribute("MilitaryAvailable", if hasState then available else nil)
		gui:SetAttribute("MilitaryCommitted", if hasState then committed else nil)
		gui:SetAttribute("MilitaryMarching", if hasState then marching else nil)
		local recruiting = gui:GetAttribute("MilitaryContextMode") == "Recruit"
		(panel.Header :: TextLabel).Text = (if recruiting then "Recruit" else "Battle") .. (if selectedValue.Value == "" then "" else " · " .. (territoryNames[selectedValue.Value] or selectedValue.Value))
		for _, item in { recruitBar.Root, recruitButton, costLabel } do item.Visible = recruiting end
		updateCost()
		gui:SetAttribute("MilitaryPresenting", false)
		if not hasState then
			stats.Text = "Loading…"
			commitBody.Text = ""
			bar.Root.Visible = false
			lockButton.Visible = false
			battleBanner.Visible = false
			PrototypeGuiTheme.applyPrimaryButton(lockButton, false)
			lockButton.Active = false
			return
		end
		local presenting = false
		for _, active in wars do if active.phase == "present" then presenting = true end end
		gui:SetAttribute("MilitaryPresenting", presenting)
		local summary = { string.format("Army: %d of %d", total, cap),
			"Ready: " .. available .. (if marching > 0 then " · On the march: " .. marching else "")
				.. (if committed > marching then (if presenting then " · Finishing battle: " else " · In battle: ") .. committed - marching else "") }
		if castleSupport > 0 then table.insert(summary, "Guarding a Castle: " .. castleSupport) end
		if total > cap then table.insert(summary, "Over your limit, so you can't recruit.") end
		-- A shared battle uses the bonuses of the ruler leading that side, so personal ones would mislead here.
		local shown = displayedWar()
		local leading = shown ~= nil and shown.role == "Attacker" and not shown.helping
		local bonusText = if combatBonuses and not (shown and shown.allies and not leading) then VassalCombat.Describe(combatBonuses) else ""
		if bonusText ~= "" then table.insert(summary, bonusText) end
		for _, active in wars do
			if active.phase == "present" and active.ownResolvedStrengthMultiplier and active.ownResolvedStrengthMultiplier ~= 1 then
				table.insert(summary, string.format("Your strength at %s: x%g", active.targetDisplayName, active.ownResolvedStrengthMultiplier))
			end
		end
		stats.Text = table.concat(summary, "\n")
		updateCost()

		local function showLastBattleUi(result: any)
			syncCommitInputToSession()
			bar.Root.Visible = false
			lockButton.Visible = false
			lockButton.Active = false
			PrototypeGuiTheme.applyPrimaryButton(lockButton, false)
			battleBanner.Visible = false
			commitBody.Text = formatLastBattle(result)
		end

		local function showIdleCommitment(message: string)
			syncCommitInputToSession()
			bar.Root.Visible = false
			lockButton.Visible = false
			lockButton.Active = false
			PrototypeGuiTheme.applyPrimaryButton(lockButton, false)
			battleBanner.Visible = false
			commitBody.Text = message
		end

		local war = displayedWar()
		if war then
			local targetId = war.targetTerritoryId
			if typeof(targetId) == "string" then
				local cached = lastBattleForTerritory(targetId)
				if cached ~= nil and typeof(cached.warId) == "string" and cached.warId ~= war.warId then
					discardTerritoryLastBattle(targetId)
				end
			end
			bar.Root.Visible = true
			lockButton.Visible = true
		else
			local selected = selectedValue.Value
			local selectedSummary = lastBattleForTerritory(selected)
			if selected ~= "" and selectedSummary ~= nil then
				showLastBattleUi(selectedSummary)
				return
			end
			if #liveWars() > 0 then
				showIdleCommitment(if recruiting then "" else "No battle here. Select the province you're fighting over.")
				return
			end
			if selected == "" then
				local only = soleCachedLastBattle()
				if only ~= nil then
					showLastBattleUi(only)
					return
				end
			end
			showIdleCommitment(if recruiting then "" else "No battle right now.")
			return
		end

		local lines: { string } = {}
		local away = isAway(war)
		local trip = if away then ownTrip() else nil
		local coming = trip ~= nil and trip.destinationId == war.targetTerritoryId
		local canRide = away and not coming and war.rideSeconds ~= nil and gui:GetAttribute("MatchEnded") ~= true
		local function rideText()
			if coming then table.insert(lines, "You arrive in " .. formatCountdown(trip.arrivesAt))
			elseif not canRide then table.insert(lines, "You can't leave right now.")
			elseif not trip and war.phase == "commit" and workspace:GetServerTimeNow() + war.rideSeconds > war.windowEndsAt then table.insert(lines, "Too far to make it in time.")
			else table.insert(lines, if war.helping then "Ride there to send troops." else "Ride there to lead the defense.") end
			if war.helping then return end
			table.insert(lines, string.format("Without you, at least %d defend.", MilitaryConfig.MinimumDefenders))
		end
		lines = {
			(if war.helping then "Helping " .. war.helping .. (if war.role == "Attacker" then " attack " else " defend ") elseif war.role == "Defender" then "Defending " else "Attacking ") .. (war.targetDisplayName or war.targetTerritoryId),
		}
		if war.targetKind == "Unclaimed" then table.insert(lines, "Defenders: " .. tostring(war.neutralDefenders) .. " militia")
		elseif war.role == "Attacker" and war.phase ~= "present" then table.insert(lines, string.format("Defenders: at least %d", war.minimumDefenders or MilitaryConfig.MinimumDefenders)) end
		if war.role == "Defender" and war.ownCastleSupport and (war.ownCastleSupport > 0 or (war.ownCastleStrength or 0) > 0) then
			table.insert(lines, if war.ownCastleStrength
				then string.format("Castle: +%g defense. Its %d guards are safe.", war.ownCastleStrength, war.ownCastleSupport)
				else string.format("Castle: %d guards helping. They're safe.", war.ownCastleSupport))
		end
		if war.phase == "travel" then
			table.insert(lines, "Ships land in " .. formatCountdown(war.travel.arrivesAt))
			if away then rideText()
			else table.insert(lines, if war.helping then (if war.role == "Attacker" then "Choose your troops when they land." else "Stay here to send troops.") elseif war.role == "Attacker" then "On board: " .. tostring(war.intended or 0) .. " troops" else "Stay here to lead the defense.") end
		end
		if war.phase == "commit" and away then
			table.insert(lines, "Time left: " .. formatCountdown(war.windowEndsAt))
			rideText()
		elseif war.phase == "commit" then
			local verb = if war.locked then "Locked in: " elseif war.role == "Defender" then "Defending with: " else "Sending: "
			table.insert(lines, if war.intended then verb .. tostring(war.intended) .. " troops" else "Choose how many troops to send.")
			local waiting, alliesSent = false, 0
			for _, ally in war.allies or {} do
				table.insert(lines, if ally.ready then string.format("%s is ready with %d", ally.name, ally.sent or 0)
					elseif ally.sent then string.format("%s sent %d", ally.name, ally.sent)
					elseif ally.optional then ally.name .. (if ally.present then " is here and can help" else " is on the way to help")
					elseif ally.present == false then ally.name .. " isn't here yet"
					else ally.name .. " hasn't chosen yet")
				alliesSent += ally.sent or 0
				if not ally.ready and not ally.optional then waiting = true end
			end
			local ends = if (tonumber(war.windowEndsAt) or 0) > workspace:GetServerTimeNow() then war.windowEndsAt else war.hardEndsAt
			table.insert(lines, "Time left: " .. formatCountdown(ends))
			if war.locked then
				table.insert(lines, if waiting then "Waiting for the others…" else "Waiting for the enemy…")
			else
				local edit = editFor(war.warId)
				local hint = "Locking in is final."
				local defenders = (war.intended or 0) + alliesSent
				-- A small force replaces local fighters instead of adding to them.
				if war.role == "Defender" and defenders <= MilitaryConfig.MinimumDefenders then
					hint = string.format("%d locals defend for free. Send over %d to help.", MilitaryConfig.MinimumDefenders, MilitaryConfig.MinimumDefenders)
				end
				if edit.percent then
					local preview = CommitmentPolicy.Amount(maxCommitFor(war), edit.percent)
					if edit.flight or edit.revision ~= edit.settledRevision then hint = "Updating…"
					elseif edit.rejected then hint = if fieldStatus ~= "" then fieldStatus else "That didn't go through. Pick an amount again."
					elseif preview == 0 and war.helping then hint = "0 troops: you send nobody."
					elseif preview ~= war.intended then hint = "Your army changed. Pick again to update."
					elseif preview == 0 then hint = if war.role == "Attacker" then "0 troops cancels the attack." elseif war.allies then "0 troops: you send nobody." else string.format("0 troops: %d locals defend alone.", MilitaryConfig.MinimumDefenders) end
				end
				table.insert(lines, hint)
			end
		elseif war.phase == "present" then
			if war.visualResult and war.visualResult.winner then
				table.insert(lines, if war.visualResult.winner == war.role then "You won!" else "You lost.")
			end
			if typeof(war.attackerCommitted) == "number" and typeof(war.defenderCommitted) == "number" then
				table.insert(lines, string.format("Attackers %d · Defenders %d", war.attackerCommitted, war.defenderCommitted)
					.. (if (tonumber(war.ownGarrison) or 0) > 0 then string.format(" (%d local)", war.ownGarrison) else ""))
			end
			if typeof(war.presentationEndsAt) == "number" then
				table.insert(lines, (if war.sent then "Survivors march home in " else "Survivors are free in ") .. formatCountdown(war.presentationEndsAt))
			end
		end
		if war.result then
			table.insert(lines, war.result.title or "")
			table.insert(
				lines,
				string.format(
					"Sent %d · Lost %d · Survived %d",
					war.result.committed,
					war.result.casualties,
					war.result.survivors
				)
			)
		end
		commitBody.Text = table.concat(lines, "\n")

		local canEdit = war.phase == "commit" and not away and war.locked ~= true and gui:GetAttribute("MatchEnded") ~= true
		local edit = editFor(war.warId)
		local canLock = canEdit and CommitmentPolicy.CanReady(edit, war.intended)
		bar.Root.Visible = war.phase == "commit" and not away
		bar.Set(if canEdit then edit.percent else nil, if war.locked then "Locked in" elseif not canEdit then "" elseif edit.percent then string.format("%d troops (%d%%)", CommitmentPolicy.Amount(maxCommitFor(war), edit.percent), edit.percent) else "Choose how many to send", canEdit)
		lockButton.Text = if away then (if trip or not canRide then "Ride there" else string.format("Ride there (%ds)", math.ceil(war.rideSeconds)))
			elseif war.intended then string.format("Lock in %d troops", war.intended) else "Lock in"
		lockButton.Visible = if away then not coming else war.phase == "commit"
		lockButton.Active = canLock or canRide
		PrototypeGuiTheme.applyPrimaryButton(lockButton, lockButton.Active)

		local showBattle = war.phase == "present"
		battleBanner.Visible = showBattle and not shell.Visible
		if showBattle then
			battleBanner.Text = (war.targetDisplayName or "Battle") .. ": " .. (if war.visualResult and war.visualResult.winner == "Defender" then "attack beaten back" else "attackers won")
		end
	end

	gui:GetAttributeChangedSignal("MatchEnded"):Connect(render)
	local function recruitmentOpened()
		if shell.Visible and gui:GetAttribute("MilitaryContextMode") == "Recruit" and not recruitFlight then
			recruitPercent = 25
			recruitStatus = ""
		end
		render()
	end
	gui:GetAttributeChangedSignal("MilitaryContextMode"):Connect(recruitmentOpened)
	shell:GetPropertyChangedSignal("Visible"):Connect(recruitmentOpened)

	recruitButton.MouseButton1Click:Connect(function()
		if recruitFlight or not recruitButton.Active or gui:GetAttribute("MatchEnded") or spendableGold == nil then return end
		local province = recruitmentProvince(); if not province then return end
		local ride = recruitRide()
		if ride and not ride.here then Ride.Go(province.territoryId); return end
		local cost, amount = RecruitmentPolicy.Preview(spendableGold, recruitPercent, total, cap, province.townLevel)
		if cost < 1 then return end
		recruitSequence += 1
		recruitFlight = { id = recruitSequence, amount = amount, cost = cost }
		recruitStatus = ""
		updateCost()
		MatchIntent.Send(intent, "Recruit", amount, recruitSequence, selectedValue.Value, province.ownershipRevision, province.townLevel)
	end)
	cheaperButton.MouseButton1Click:Connect(function()
		local cheaper = cheaperProvince()
		if cheaper then Map.Select(cheaper.territoryId, "silent") end
	end)
	local economyIntent = remotes:WaitForChild("EconomyClientEvent") :: RemoteEvent
	local economyPush = remotes:WaitForChild("EconomyServerEvent") :: RemoteEvent
	MatchIntent.ConnectPush(economyPush, function(kind: any, payload: any)
		if kind ~= "State" then return end
		local state = decodeState(payload)
		if not state or typeof(state.gold) ~= "number" then return end
		spendableGold = state.gold
		updateCost()
	end)
	MatchIntent.Send(economyIntent, "Ready")

	lockButton.MouseButton1Click:Connect(function()
		local war = activeCommitWar()
		if war and isAway(war) and not gui:GetAttribute("MatchEnded") then
			MatchIntent.Send(remotes:WaitForChild("TravelClientEvent") :: RemoteEvent, "Go", war.targetTerritoryId)
			return
		end
		if not war or war.phase ~= "commit" or war.locked or gui:GetAttribute("MatchEnded") then return end
		if not CommitmentPolicy.CanReady(editFor(war.warId), war.intended) then return end
		MatchIntent.Send(intent, "LockCommit", war.warId)
	end)

	selectedValue:GetPropertyChangedSignal("Value"):Connect(function()
		recruitStatus = ""
		syncCommitInputToSession()
		render()
	end)

	MatchIntent.ConnectPush(push, function(kind: any, payload: any)
		if kind == "RecruitResult" then
			local receipt = decodeState(payload)
			if not receipt or not recruitFlight or receipt.requestId ~= recruitFlight.id then return end
			recruitFlight = nil
			recruitStatus = receipt.message or "Recruitment response received."
			if receipt.accepted ~= true then MatchIntent.Send(economyIntent, "Ready") end
			updateCost()
			return
		end
		if kind == "BattleResult" then
			local result = decodeState(payload)
			if result and typeof(result.title) == "string" then
				showNotice(string.format(
					"%s\nSent %d · Lost %d · Survived %d",
					result.title,
					tonumber(result.committed) or 0,
					tonumber(result.casualties) or 0,
					tonumber(result.survivors) or 0
				))
				beginLastBattle(result)
			end
			return
		end
		if kind == "CommitResult" then
			local receipt = decodeState(payload)
			if receipt and typeof(receipt.warId) == "string" and typeof(receipt.amount) == "number" then
				local edit = edits[receipt.warId]
				if edit and CommitmentPolicy.Acknowledge(edit, receipt.amount, receipt.accepted == true) then
					if boundSessionWarId == receipt.warId and edit.revision == edit.settledRevision then
						fieldStatus = if receipt.accepted == true then "" else receipt.message or "Edit rejected."
					end
					trySendCommit(receipt.warId)
					render()
				end
			end
			return
		end
		if kind == "Notice" and typeof(payload) == "string" then
			showNotice(payload)
			local current = activeCommitWar()
			if current and editFor(current.warId).rejected and (string.find(payload, "Not enough", 1, true) or string.find(payload, "Commitment", 1, true)) then
				if string.find(payload, "Not enough", 1, true) then
					fieldStatus = "You don't have that many troops ready."
				elseif string.find(payload, "whole number", 1, true) or string.find(payload, "negative", 1, true) then
					fieldStatus = "Invalid amount"
				end
			end
			return
		end
		if kind ~= "State" then
			return
		end
		local state = decodeState(payload)
		if not state then
			return
		end
		cap = tonumber(state.cap) or 500; castleSupport = tonumber(state.castleSupport) or 0; recruitmentProvinces = state.recruitmentProvinces or {}
		combatBonuses = state.combatBonuses
		total = tonumber(state.total) or 0
		available = tonumber(state.available) or 0
		committed = tonumber(state.committed) or 0
		marching = tonumber(state.marching) or 0
		wars = state.wars or {}
		hasState = true
		syncCommitInputToSession()

		render()
	end)

	RunService.Heartbeat:Connect(function()
		if hasState then
			render()
		end
	end)

	MatchIntent.OnChanged(function()
		noticeToken += 1;resultToast.Visible = false;battleBanner.Visible = false
		for _, edit in edits do edit.token = (edit.token or 0)+1;edit.flight = nil end
		edits, lastBattleByTerritory, lastBattleTokenByTerritory, wars = {}, {}, {}, {}
		recruitFlight = nil;recruitStatus = "";recruitSequence = 0;recruitPercent = 25
		spendableGold = nil;hasState = false;boundSessionWarId = nil;fieldStatus = ""
		cap = 500;castleSupport = 0;recruitmentProvinces = {}
		total, available, committed, marching = 0, 0, 0, 0;render()
	end)
	PrototypeGuiTheme.ApplyScreen(gui)
	MatchIntent.Send(intent, "Ready")
	render()
end

return MilitaryController
