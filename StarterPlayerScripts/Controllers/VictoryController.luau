--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local State = require(script.Parent.MapContextState)
local Domination = require(ReplicatedStorage.Shared.Util.Domination)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Catalog = require(ReplicatedStorage.Shared.Config.MapCatalog)
local Map = require(script.Parent.TerritoryMapController)
local Clock = require(ReplicatedStorage.Shared.Util.MatchClock)
local View = require(ReplicatedStorage.Shared.Util.PlayerRelevantView)
local LoadingScreen = require(game:GetService("ReplicatedFirst"):WaitForChild("LoadingScreen"))
local News = require(script.Parent.MatchNews)
local Controller = {}
local started = false

function Controller.Start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local overlay = gui:WaitForChild("VictoryOverlay") :: Frame
	local panel = overlay:WaitForChild("Panel") :: Frame
	local state: any = nil
	local shown = false
	local requestPending = false
	local voted = false
	local replayRevision = -1
	local requestFloorRevision = -1
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local intent = remotes:WaitForChild("VictoryClientEvent") :: RemoteEvent
	local inspectButton = panel.Continue :: TextButton
	inspectButton.Text = "Inspect final map"
	local replay = Instance.new("TextButton")
	replay.Name = "PlayAgainButton"
	replay.Text = "Play again"
	replay.ZIndex = inspectButton.ZIndex
	Theme.applyPrimaryButton(replay, false)
	replay.Parent = panel
	local lobby = Instance.new("TextButton")
	lobby.Name = "LobbyButton"
	lobby.Text = "Lobby"
	lobby.ZIndex = inspectButton.ZIndex
	Theme.applySecondaryButton(lobby, true)
	lobby.Parent = panel
	lobby.Activated:Connect(function() MatchIntent.Send(intent, "Leave") end)
	local content = Instance.new("ScrollingFrame")
	content.Name = "ResultContent"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.Active = true
	content.ZIndex = panel.Body.ZIndex
	content.AutomaticCanvasSize = Enum.AutomaticSize.None
	content.CanvasSize = UDim2.fromOffset(0,0)
	content:SetAttribute("BlocksMapInput", true)
	Theme.applyScroll(content)
	content.Parent = panel
	local body = panel.Body :: TextLabel
	body.Parent = content
	local feedback = Instance.new("TextLabel")
	feedback.Name = "ReplayFeedback"
	feedback.BackgroundTransparency = 1
	feedback.TextWrapped = true
	feedback.TextXAlignment = Enum.TextXAlignment.Left
	feedback.TextYAlignment = Enum.TextYAlignment.Top
	feedback.ZIndex = body.ZIndex
	feedback.Text = "When half of you want to play again, everyone goes back to the waiting room."
	Theme.applyText(feedback, "Caption")
	feedback.Parent = content
	local function replayEnabled(): boolean return state ~= nil and state.ended == true and not requestPending and not voted end
	local function styleReplay()
		replay.Active = replayEnabled()
		Theme.applyPrimaryButton(replay, replay.Active)
		replay.Text = if requestPending then "One moment…" elseif voted then "Vote recorded" else "Play again"
	end
	local function progress()
		local root = View.LocalRootRulerId(State.hierarchy.rulers, player.UserId)
		local count = nil
		if root and state then
			-- Public replicated ownership/hierarchy; same conquerable denominator as authority.
			local totals = Domination.Evaluate(Catalog.Current(), State.hierarchy.rulers, State.territory.territories)
			count = totals.counts[root] or 0
		end
		gui.StrategyTopbar:SetAttribute("DominationControlled", count)
	end
	State.Changed.Event:Connect(function(system, kind)
		if kind == "State" and (system == "hierarchy" or system == "territory") then progress() end
	end)
	-- A match with a time limit: the countdown in the top bar, and a warning before winning takes less land.
	local WARNING_SECONDS = 120
	local function baseShare(): number return Catalog.Current().victory.territoryControlPercent end
	local warnedAt: number? = nil
	local function toast(message: string) News.Show(message, 8) end
	local function minutes(seconds: number): string
		local whole = math.max(0, math.ceil(seconds))
		return string.format("%d:%02d", whole // 60, whole % 60)
	end
	local function timed(): boolean
		return state ~= nil and not state.ended and not state.waiting and (state.length or 0) > 0
	end
	-- Names the realm that already has enough, so the others know whom to stop.
	local function warn(required: number)
		local counts = Domination.Evaluate(Catalog.Current(), State.hierarchy.rulers, State.territory.territories).counts
		local leader, best, second = nil, 0, 0
		for id, held in counts do
			if held > best then leader, best, second = id, held, best else second = math.max(second, held) end
		end
		local message = string.format("In 2 minutes, winning takes only %d provinces.", required)
		if leader and best >= required and best > second then
			for _, ruler in State.hierarchy.rulers do
				if ruler.rulerId ~= leader or ruler.isAI then continue end
				message = if leader == View.LocalRootRulerId(State.hierarchy.rulers, player.UserId)
					then "Your realm wins in 2 minutes unless someone takes your land!"
					else ruler.displayName .. " wins in 2 minutes unless someone takes their land!"
			end
		end
		toast(message)
	end
	local function tick()
		local text = ""
		local drop: string? = nil
		if timed() then
			local elapsed = workspace:GetServerTimeNow() - state.startedAt
			local at, share = Clock.Next(baseShare(), state.length, elapsed)
			local left = state.length - elapsed
			if at and share then drop = string.format("%d in %s", Clock.Required(state.total, share), minutes(at - elapsed)) end
			if at and share and at - elapsed <= WARNING_SECONDS then
				local required = Clock.Required(state.total, share)
				text = string.format("  ·  %d in %s", required, minutes(at - elapsed))
				if warnedAt ~= at then
					warnedAt = at
					-- Someone who joins later sees the countdown, not an old message.
					if at - elapsed > WARNING_SECONDS - 5 then warn(required) end
				end
			else
				text = if left > 0 then "  ·  " .. minutes(left) .. " left" else "  ·  Overtime"
			end
		end
		gui.StrategyTopbar:SetAttribute("MatchClock", text)
		gui:SetAttribute("NextLandDrop", drop)
	end
	task.spawn(function()
		while true do
			tick()
			task.wait(0.5)
		end
	end)
	local function layout()
		local w, h = math.min(600, gui.AbsoluteSize.X - 32), math.min(430, gui.AbsoluteSize.Y - 32)
		panel.Size = UDim2.fromOffset(w,h)
		local padding = panel:FindFirstChildOfClass("UIPadding")
		local left = if padding then padding.PaddingLeft.Offset else 0
		local right = if padding then padding.PaddingRight.Offset else 0
		local top = if padding then padding.PaddingTop.Offset else 0
		local bottom = if padding then padding.PaddingBottom.Offset else 0
		local innerW, innerH = w-left-right, h-top-bottom
		local width = math.max(1, innerW-48)
		local function height(label: TextLabel, minimum: number, lineWidth: number): number
			-- Some weights have no legacy Font name, and measuring with Unknown throws.
			local font = if label.Font == Enum.Font.Unknown then Enum.Font.Roboto else label.Font
			return math.max(minimum, TextService:GetTextSize(label.Text,label.TextSize,font,Vector2.new(lineWidth,100000)).Y+12)
		end
		local headingH = height(panel.Heading,38,width)
		local winnerH = height(panel.Winner,40,width)
		panel.Heading.Position = UDim2.fromOffset(24,16); panel.Heading.Size = UDim2.fromOffset(width,headingH)
		panel.Winner.Position = UDim2.fromOffset(24,20+headingH); panel.Winner.Size = UDim2.fromOffset(width,winnerH)
		local y = 28+headingH+winnerH
		local buttonH = math.max(44,math.ceil(replay.TextSize*2.6))
		local buttonY = innerH-16-buttonH
		content.Position = UDim2.fromOffset(24,y); content.Size = UDim2.fromOffset(width,math.max(32,buttonY-y-12))
		local textWidth = math.max(1,width-content.ScrollBarThickness-8)
		body.Position = UDim2.fromOffset(0,0); body.Size = UDim2.fromOffset(textWidth,height(body,80,textWidth))
		feedback.Position = UDim2.fromOffset(0,body.Size.Y.Offset+12)
		feedback.Size = UDim2.fromOffset(textWidth,height(feedback,40,textWidth))
		content.CanvasSize = UDim2.fromOffset(0,feedback.Position.Y.Offset+feedback.Size.Y.Offset+8)
		local buttonW = math.max(1,(width-24)/3)
		for index, button in { inspectButton, lobby, replay } do
			button.Position = UDim2.fromOffset(24+(index-1)*(buttonW+12),buttonY); button.Size = UDim2.fromOffset(buttonW,buttonH)
		end
	end
	local function isCompetitive(button: TextButton): boolean
		if button.Name == "BackButton" then return false end
		-- What still works after the match: the people, Find me, Settings and Leave.
		if button:FindFirstAncestorWhichIsA("Frame") and (button:FindFirstAncestor("YourButtons") or button:FindFirstAncestor("PeopleRealm") or button:FindFirstAncestor("PeopleOthers")) then return false end
		if button.Name == "DeclareWar" then return true end
		for _, name in { "Main", "TitlePanel", "MilitaryWorkflowPanel", "VassalageOfferOverlay", "DiplomacyOfferOverlay" } do
			local container = gui:FindFirstChild(name)
			if container and button:IsDescendantOf(container) then return true end
		end
		return false
	end
	local function watch(item: Instance)
		if not item:IsA("TextButton") or not isCompetitive(item) then return end
		local function disable()
			if gui:GetAttribute("MatchEnded") == true and item.Active then
				item.Active = false
				Theme.applyPrimaryButton(item, false)
			end
		end
		item:GetPropertyChangedSignal("Active"):Connect(disable)
		gui:GetAttributeChangedSignal("MatchEnded"):Connect(disable)
		disable()
	end
	for _, item in gui:GetDescendants() do watch(item) end
	gui.DescendantAdded:Connect(watch)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	-- The result card and the waiting room both hold the map still behind them.
	local function cover() gui:SetAttribute("VictoryOverlayOpen", overlay.Visible or gui:GetAttribute("WaitingRoom") == true or gui:GetAttribute("MoveNotice") == true) end
	gui:GetAttributeChangedSignal("MoveNotice"):Connect(cover)
	overlay:GetPropertyChangedSignal("Visible"):Connect(cover)
	gui:GetAttributeChangedSignal("WaitingRoom"):Connect(cover)
	inspectButton.Activated:Connect(function() overlay.Visible = false end)
	replay.Activated:Connect(function()
		if not replayEnabled() then return end
		requestPending = true
		requestFloorRevision = replayRevision
		feedback.Text = "Sending your vote."
		styleReplay(); layout()
		MatchIntent.Send(intent, "PlayAgain")
		-- Resynchronize only; never unlock or start a second transfer on a guessed timeout.
		task.delay(12,function() if requestPending then MatchIntent.Send(intent, "Ready") end end)
	end)
	gui.StrategyNavigation.MatchResult.Activated:Connect(function() if state and state.ended then overlay.Visible = true end end)
	local push = remotes:WaitForChild("VictoryServerEvent") :: RemoteEvent
	-- The cover over a restart on this server: up before the map is rebuilt, down once the new one is drawn.
	local cover = { on = false, turn = 0 }
	local function uncover(after: number)
		cover.turn += 1
		local mine = cover.turn
		task.delay(after, function()
			-- A new map's land may still be going up.
			local latest = os.clock() + 12
			while cover.turn == mine and not Map.IsReady() and os.clock() < latest do task.wait(0.05) end
			if cover.turn ~= mine or not cover.on then return end
			cover.on = false
			LoadingScreen.Hide()
		end)
	end
	MatchIntent.ConnectPush(push, function(kind, payload)
		if kind == "Cover" then
			cover.on = true
			LoadingScreen.Show(if payload == "Waiting" then "Back to the waiting room\u{2026}" else "Dividing the land\u{2026}")
			-- If the server never says it is done, the cover still goes.
			uncover(8)
			return
		end
		if kind == "Uncover" then uncover(0); return end
		if kind == "ReplayStatus" then
			local ok, status = pcall(function() return HttpService:JSONDecode(payload) end)
			if not ok or typeof(status) ~= "table" or typeof(status.revision) ~= "number" or status.revision < replayRevision then return end
			if requestPending and status.pending ~= true and status.revision <= requestFloorRevision then return end
			replayRevision = status.revision
			requestPending = status.pending == true
			voted = status.voted == true
			feedback.Text = (status.description or "") .. "\n\n" .. (status.message or "")
			styleReplay(); layout()
			return
		end
		-- A moment for the new match's first news to be drawn.
		if kind == "MatchReset" then uncover(0.3); return end
		if kind ~= "State" then return end
		local ok, decoded = pcall(function() return HttpService:JSONDecode(payload) end)
		if not ok or typeof(decoded) ~= "table" then return end
		local before = if timed() then state.required else nil
		state = decoded
		if before and timed() and state.required < before then
			local elapsed = workspace:GetServerTimeNow() - state.startedAt
			local at = Clock.Next(baseShare(), state.length, elapsed)
			-- When the next drop is just as close, its warning says enough.
			if not at or at - elapsed > WARNING_SECONDS + 5 then toast(string.format("Winning now takes %d provinces.", state.required)) end
		end
		tick()
		local ended = state.ended == true
		gui:SetAttribute("MatchEnded", ended)
		gui.StrategyNavigation.MatchResult.Visible = ended
		gui.StrategyTopbar:SetAttribute("DominationRequired", state.required)
		progress()
		styleReplay()
		if not ended then shown = false; overlay.Visible = false; return end
		local member = false
		for _, ruler in state.members or {} do if ruler.userId == player.UserId then member = true end end
		panel.Heading.Text = if state.winnerUserId == player.UserId then "VICTORY" elseif member then "REALM VICTORY" else "DEFEAT"
		panel.Winner.Text = state.winnerTitle .. " " .. state.winnerName
		body.Text = state.realmName .. "\n\n" .. string.format("%s / %d territories  ·  %.1f%% controlled", RulerWeight.Text(state.controlled), state.total, state.controlPercent * 100)
			.. string.format("\n%d provinces were needed. The match lasted %d min.", state.required, math.max(1, math.round((state.durationSeconds or 0) / 60)))
			.. "\n\nThe match is over. You can still look around and chat."
		if not shown then overlay.Visible = true; shown = true end
		layout()
	end)
	Theme.PresentationChanged.Event:Connect(function() styleReplay(); layout() end)
	for _, label in { panel.Heading, panel.Winner, body, feedback } do
		for _, property in { "Text", "TextSize", "FontFace" } do label:GetPropertyChangedSignal(property):Connect(layout) end
	end
	for _, button in { inspectButton, replay } do button:GetPropertyChangedSignal("TextSize"):Connect(layout) end
	MatchIntent.OnChanged(function()
		state = nil;warnedAt = nil;shown = false;requestPending = false;voted = false
		replayRevision, requestFloorRevision = -1, -1
		overlay.Visible = false;gui:SetAttribute("MatchEnded", false)
		gui.StrategyNavigation.MatchResult.Visible = false
		feedback.Text = "New match started in this server.";styleReplay();layout()
	end)
	MatchIntent.Send(intent, "Ready")
	layout()
end

return Controller
