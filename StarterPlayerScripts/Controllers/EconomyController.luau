--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)

--[[
	Player-relevant Economy V0.1 HUD.
	Ready only. Never sends Gold mutations.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local PrototypeGuiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("PrototypeGuiTheme"))

local Widgets = require(script.Parent.PanelWidgets)

local player = Players.LocalPlayer
local EconomyController = {}

local started = false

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

function EconomyController.Start()
	if started or _G.__EconomyV01Started == true then
		return
	end
	started = true
	_G.__EconomyV01Started = true

	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui", 12)
	if not (gui and gui:IsA("ScreenGui")) then
		warn("[Economy] HierarchyPrototypeGui missing; HUD idle.")
		started = false
		_G.__EconomyV01Started = nil
		return
	end

	local panel = gui:WaitForChild("EconomyPanel") :: Frame
	for _, name in { "Body", "Context" } do (panel:WaitForChild(name) :: TextLabel).Visible = false end
	local content = Widgets.Content(panel)
	local total = Widgets.Big(content, "Gold", 1)
	total.TextColor3 = PrototypeGuiTheme.Colors.accentGold
	local payout = Widgets.Progress(content, "Payout", 2)
	local source = Widgets.Section(content, "Source", 3)
	source.Text = "Gold per minute"
	local provinceLine = Widgets.Line(content, "Provinces", 4)
	local farmLine = Widgets.Line(content, "Farms", 5)
	local titleLine = Widgets.Line(content, "Title", 6)
	local regionLine = Widgets.Line(content, "Regions", 7)
	local lordLine = Widgets.Line(content, "Lords", 8)
	local paidLine = Widgets.Line(content, "Paid", 9)
	local incomeLine = Widgets.Line(content, "Income", 10)
	incomeLine.SetEmphasis(PrototypeGuiTheme.Colors.accentGold)
	local limitTitle = Widgets.Section(content, "LandLimit", 11)
	limitTitle.Text = "Land limit"
	local limitLine = Widgets.Line(content, "LandRun", 12)
	local hint = Widgets.Note(content, "Hint", 13)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local intent = remotes:WaitForChild("EconomyClientEvent") :: RemoteEvent
	local push = remotes:WaitForChild("EconomyServerEvent") :: RemoteEvent

	local state: any = nil
	local shownSeconds = -1

	local function renderPayout()
		if not state or gui:GetAttribute("MatchEnded") == true then return end
		local interval = math.max(1, tonumber(state.payoutIntervalSeconds) or 1)
		local remaining = math.clamp((tonumber(state.nextPayoutAt) or 0) - workspace:GetServerTimeNow(), 0, interval)
		local seconds = math.ceil(remaining)
		if seconds ~= shownSeconds then
			shownSeconds = seconds
			payout.Set("Next payout", seconds .. "s", 1 - seconds / interval, false)
		end
		if PrototypeGuiTheme.Presentation.AnimationsEnabled then payout.SetFraction(1 - remaining / interval) end
	end

	local function render()
		local ended = gui:GetAttribute("MatchEnded") == true
		local income = if state then tonumber(state.incomeGoldPerMinute) or 0 else 0
		local base = if state then tonumber(state.baseIncomeGoldPerMinute) or 0 else 0
		local land = if state then tonumber(state.provinceIncomeGoldPerMinute) or base else 0
		local bonus = if state then tonumber(state.rankBonusPercent) or 0 else 0
		local titleGold = if state then tonumber(state.titleBonusGoldPerMinute) or 0 else 0
		local vassalGold = if state then tonumber(state.vassalIncomeGoldPerMinute) or 0 else 0
		local paidGold = if state then tonumber(state.paidGoldPerMinute) or 0 else 0
		local regions = if state then tonumber(state.regionCount) or 0 else 0
		local count = if state then tonumber(state.provinceCount) or 0 else 0
		local limit = if state then tonumber(state.landLimit) or 0 else 0
		local paying = if state then tonumber(state.payingCount) or 0 else 0
		-- The top bar shows these same two values.
		gui:SetAttribute("PersonalGold", if state then tonumber(state.gold) or 0 else nil)
		gui:SetAttribute("PersonalGoldIncome", if state then income else nil)
		gui:SetAttribute("GoldRankBonusPercent", if state then bonus else nil)
		local live = state ~= nil and not ended
		for _, item in { payout.Root, source, provinceLine.Root, farmLine.Root, incomeLine.Root } do item.Visible = live end
		for _, item in { limitTitle, limitLine.Root } do item.Visible = live and limit > 0 end
		lordLine.Root.Visible = live and state ~= nil and (tonumber(state.payerCount) or 0) > 0
		paidLine.Root.Visible = live and paidGold > 0
		titleLine.Root.Visible = live and bonus ~= 0
		regionLine.Root.Visible = live and regions > 0
		if not state then
			total.Text = "Loading…"
			hint.Text = ""
			return
		end
		total.Text = Widgets.Number(tonumber(state.gold) or 0) .. " gold"
		if ended then
			hint.Text = "The match is over. Income has stopped."
			return
		end
		provinceLine.Set(string.format("%d %s", paying, if paying == 1 then "province" else "provinces"), "+" .. Widgets.Number(land))
		farmLine.Set("Farms", "+" .. Widgets.Number(base - land))
		titleLine.Set(string.format("Title bonus (%g%%)", bonus), "+" .. Widgets.Number(titleGold))
		regionLine.Set(string.format("%d whole %s", regions, if regions == 1 then "region" else "regions"), "+" .. Widgets.Number(tonumber(state.regionGoldPerMinute) or 0))
		lordLine.Set("From your vassals", "+" .. Widgets.Number(vassalGold))
		paidLine.Set("Paid to your liege", "-" .. Widgets.Number(paidGold))
		limitLine.Set("Land you run", string.format("%d of %d", count, limit))
		incomeLine.Set("Total", "+" .. Widgets.Number(income))
		hint.Text = if count == 0 then "Hold a province of your own to earn gold." elseif count > limit then "Extra land earns no gold. Appoint a lord to run it." else "Build Farms to earn more."
		shownSeconds = -1
		renderPayout()
	end

	gui:GetAttributeChangedSignal("MatchEnded"):Connect(function() render() end)
	MatchIntent.ConnectPush(push, function(kind: any, payload: any)
		if kind == "State" then
			local data = decodeState(payload)
			if not data then
				return
			end
			state = data
			render()
		end
	end)

	RunService.Heartbeat:Connect(function()
		if panel.Visible then renderPayout() end
	end)

	PrototypeGuiTheme.ApplyScreen(gui)
	MatchIntent.Send(intent, "Ready")
	render()
end

return EconomyController
