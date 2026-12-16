--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
-- Private effective capabilities and direct-subject grants in the existing Realm drawer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local VassalCombat = require(ReplicatedStorage.Shared.Util.VassalCombat)
local Widgets = require(script.Parent.PanelWidgets)
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local Controller = {}
local started = false
function Controller.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui")
	local main = gui.Main
	local content = main:WaitForChild("Content")
	local bonus = Widgets.Note(content, "CombatBonuses", 5)
	local ownTitle = Widgets.Section(content, "OwnTitle", 8)
	ownTitle.Text = "What you may do"
	local own = Widgets.Stack(content, "OwnPermissions", 9, 6)
	local warLine = Widgets.Line(own, "War", 1)
	local treatyLine = Widgets.Line(own, "Treaties", 2)
	local freeLine = Widgets.Line(own, "BreakFree", 3)
	local ownNote = Widgets.Note(own, "Note", 4)
	local vassalTitle = Widgets.Section(content, "VassalTitle", 10)
	vassalTitle.Text = "What your vassals may do"
	local vassals = Widgets.Stack(content, "VassalPermissions", 11, 8)
	local feedback = Widgets.Note(vassals, "Feedback", 10000)
	local subjectRows: { [string]: any } = {}
	local state: any = { self = {}, subjects = {} }
	local combatBonuses: any = nil
	local pending: any = nil
	local message = ""
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local intent = remotes:WaitForChild("PermissionsClientEvent") :: RemoteEvent
	local render: () -> ()
	-- "4:12" until a beaten ruler may break free, or nil once they may.
	local function waitLeft(boundUntil: any): string?
		local left = math.ceil((tonumber(boundUntil) or 0) - workspace:GetServerTimeNow())
		return if left > 0 then string.format("%d:%02d", left // 60, left % 60) else nil
	end
	local function countdowns()
		local left = waitLeft(state.self.boundUntil)
		freeLine.Set("Break free", if left then "In " .. left elseif state.self.betrayal then "Ready" else "Not yet")
		local effective = state.self
		ownNote.Text = if effective.betrayal then "You're stronger than your liege. Attack their land to break free."
			elseif effective.autonomy then "You're stronger than your liege, so you decide."
			elseif effective.shared then "Your liege's council has a say, so you decide."
			elseif left then "You can always attack outside the realm. Your liege decides on treaties."
			elseif effective.conquered then "You can always attack outside the realm. Get stronger than your liege to break free."
			else "Your liege decides this. Get stronger than them to break free."
		for _, row in subjectRows do
			local subject = row.subject
			local theirs = waitLeft(subject.boundUntil)
			row.line.Set(RankRules.FullName(subject),
				if theirs and not state.frozen then "Yours for " .. theirs elseif subject.conquered then "Beaten by you" else "")
		end
	end
	-- Rows stay in place between updates so a click is never lost mid-press.
	local function createRow(subjectId: string): any
		local root = Widgets.Stack(vassals, "Subject_" .. subjectId, 1, 4)
		local line = Widgets.Line(root, "Name", 1)
		local bar = Instance.new("Frame")
		bar.Name = "Choices"
		bar.BackgroundTransparency = 1
		bar.BorderSizePixel = 0
		bar.LayoutOrder = 2
		bar.ZIndex = 21
		bar.Parent = root
		local row: any = { root = root, line = line, bar = bar, buttons = {}, shown = {}, subject = nil }
		for index, permission in { "War", "Diplomacy" } do
			local button = Instance.new("TextButton")
			button.Name = permission
			button.Text = ""
			button.ZIndex = 21
			button.Position = if index == 1 then UDim2.new() else UDim2.new(0.5, 3, 0, 0)
			button.Size = UDim2.new(0.5, -3, 1, 0)
			button:SetAttribute("BlocksMapInput", true)
			Theme.applySecondaryButton(button, true)
			button.Parent = bar
			button.Activated:Connect(function()
				local subject = row.subject
				if not subject or pending or state.frozen or state.shared or (permission == "War" and subject.conquered) then return end
				local granted = if permission == "War" then subject.warGranted else subject.diplomacyGranted
				pending = { subject = subject.rulerId, permission = permission, revision = subject.revision }
				message = "Saving…"; render()
				MatchIntent.Send(intent, "Set", subject.rulerId, permission, not granted, subject.revision)
			end)
			row.buttons[permission] = button
		end
		return row
	end
	render = function()
		local effective = state.self
		local ready = effective.warReason ~= nil
		-- An independent ruler decides everything, so there is nothing to explain.
		local limited = ready and not state.frozen and not effective.independent
		local bonusText = if combatBonuses then VassalCombat.Describe(combatBonuses) else ""
		bonus.Text = bonusText
		bonus.Visible = bonusText ~= ""
		ownTitle.Visible = limited
		own.Visible = limited
		warLine.Set("Start wars", if effective.war then "Allowed" else "Not allowed")
		treatyLine.Set("Make treaties", if effective.diplomacy then "Allowed" else "Not allowed")

		local present: { [string]: boolean } = {}
		local enabled = not state.frozen and pending == nil
		for index, subject in state.subjects do
			local id = subject.rulerId
			present[id] = true
			local row = subjectRows[id]
			if not row then
				row = createRow(id)
				subjectRows[id] = row
			end
			row.subject = subject
			row.root.LayoutOrder = index
			row.bar.Size = UDim2.new(1, 0, 0, 36 * Theme.Presentation.UIScale)
			for permission, button in row.buttons do
				local granted = if permission == "War" then subject.warGranted else subject.diplomacyGranted
				-- A ruler you beat can always attack, and with a council every vassal decides, so there is nothing to press.
				local always = permission == "War" and subject.conquered == true
				local fixed = always or state.shared == true
				local usable = enabled and not fixed
				local text = (if permission == "War" then "Wars" else "Treaties") .. (if always then ": always" elseif fixed then ": free" elseif granted then ": allowed" else ": blocked")
				local key = text .. tostring(usable)
				if row.shown[permission] ~= key then
					row.shown[permission] = key
					button.Text = text
					button.Active = usable
					if granted and not fixed then Theme.applyPrimaryButton(button, usable) else Theme.applySecondaryButton(button, usable) end
				end
			end
		end
		for id, row in subjectRows do
			if not present[id] then
				row.root:Destroy()
				subjectRows[id] = nil
			end
		end
		countdowns()
		local any = #state.subjects > 0
		vassalTitle.Visible = any
		vassals.Visible = any
		feedback.Text = if state.frozen then "The match is over." elseif message ~= "" then message
			elseif state.shared then "Your council has a say, so your vassals decide. Get 1.5 times as strong as your strongest vassal to rule alone."
			else "Press to change. A vassal stronger than you can ignore these."
	end
	(remotes:WaitForChild("PermissionsServerEvent") :: RemoteEvent).OnClientEvent:Connect(function(kind, payload)
		local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
		if not ok or typeof(data) ~= "table" then return end
		if kind == "State" then state = data; render()
		elseif kind == "PermissionResult" and pending and data.subject == pending.subject and data.permission == pending.permission and data.revision == pending.revision then
			pending = nil
			-- The button already shows an accepted change; only a refusal needs words.
			local shown = if data.accepted then "" else data.message
			message = shown; render()
			if shown ~= "" then
				task.delay(6, function()
					if message == shown then message = ""; render() end
				end)
			end
		end
	end)
	local militaryPush = remotes:WaitForChild("MilitaryServerEvent") :: RemoteEvent
	MatchIntent.ConnectPush(militaryPush, function(kind, payload)
		if kind ~= "State" then return end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, payload)
		if ok and typeof(data) == "table" then combatBonuses = data.combatBonuses; render() end
	end)
	Theme.PresentationChanged.Event:Connect(render)
	MatchIntent.OnChanged(function() pending = nil;message = "";state = { self = {}, subjects = {} };combatBonuses = nil;render() end)
	MatchIntent.Send(intent, "Ready"); render()
	task.spawn(function()
		while true do
			task.wait(1)
			if not state.frozen then countdowns() end
		end
	end)
end
return Controller
