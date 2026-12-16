--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)

--[[
	Prototype GUI driver for Political Hierarchy V0.1.
	Displays replicated server state and sends untrusted intents only.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")

local Transitions = require(ReplicatedStorage.Shared.Util.ContextTransitions)
local PrototypeGuiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("PrototypeGuiTheme"))

local Councils = require(script.Parent.PoliticalCouncilController)
local Widgets = require(script.Parent.PanelWidgets)
local RankRules = require(game:GetService("ReplicatedStorage").Shared.Util.PoliticalRankRules)
local Catalog = require(ReplicatedStorage.Shared.Config.MapCatalog)

local player = Players.LocalPlayer
local PoliticalHierarchyController = {}

local function bindGui(): ScreenGui?
	local playerGui = player:WaitForChild("PlayerGui")
	local chosen = playerGui:FindFirstChild("HierarchyPrototypeGui")
	if not (chosen and chosen:IsA("ScreenGui")) then
		local waited = playerGui:WaitForChild("HierarchyPrototypeGui", 8)
		if waited and waited:IsA("ScreenGui") then
			chosen = waited
		end
	end
	if not (chosen and chosen:IsA("ScreenGui")) then
		local template = StarterGui:FindFirstChild("HierarchyPrototypeGui")
		if template and template:IsA("ScreenGui") then
			chosen = template:Clone()
			chosen.Parent = playerGui
		end
	end
	if not (chosen and chosen:IsA("ScreenGui")) then
		return nil
	end
	for _, child in playerGui:GetChildren() do
		if child:IsA("ScreenGui") and child.Name == "HierarchyPrototypeGui" and child ~= chosen then
			child:Destroy()
		end
	end
	return chosen
end

local started = false

function PoliticalHierarchyController.Start()
	if started or _G.__PoliticalHierarchyV01Started == true then
		return
	end
	started = true
	_G.__PoliticalHierarchyV01Started = true

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local clientIntent = remotes:WaitForChild("HierarchyClientEvent") :: RemoteEvent
	local serverPush = remotes:WaitForChild("HierarchyServerEvent") :: RemoteEvent

	local gui = bindGui()
	if not gui then
		warn("[Hierarchy] HierarchyPrototypeGui missing; controller idle.")
		started = false
		_G.__PoliticalHierarchyV01Started = nil
		return
	end
	gui.Enabled = true
	PrototypeGuiTheme.ApplyScreen(gui)
	print("[Hierarchy] controller started listening", player.Name)

	local playerGui = player:WaitForChild("PlayerGui")
	playerGui.ChildAdded:Connect(function(child)
		if child:IsA("ScreenGui") and child.Name == "HierarchyPrototypeGui" and child ~= gui then
			task.defer(function()
				if child.Parent then
					child:Destroy()
				end
			end)
		end
	end)

	local main = gui:WaitForChild("Main")
	local title = main:WaitForChild("Title") :: TextLabel
	title.Text = "Realm"
	-- One shared list replaces the old separate boxes, which repeated the same names.
	for _, name in { "SelfHeader", "SelfInfo", "TreeHeader", "TreeScroll" } do
		local old = main:WaitForChild(name) :: GuiObject
		old.Visible = false
	end
	local oldLayout = main:FindFirstChildOfClass("UIListLayout")
	if oldLayout then oldLayout:Destroy() end
	if main:IsA("ScrollingFrame") then
		main.AutomaticCanvasSize = Enum.AutomaticSize.None
		main.CanvasSize = UDim2.new()
	end
	local content = Widgets.Content(main :: any)
	local status = Widgets.Note(content, "Status", 1)
	local liegeLine = Widgets.Line(content, "Liege", 0)
	local liegeRuleLine = Widgets.Line(content, "LiegeRule", 1)
	local vassalLine = Widgets.Line(content, "Vassals", 2)
	local councilLine = Widgets.Line(content, "Council", 3)
	local ruleLine = Widgets.Line(content, "Rule", 4)
	local lastVote = Widgets.Note(content, "LastVote", 4)
	lastVote.Visible = false
	-- PoliticalPermissionsController fills order 5 and everything after the tree.
	local treeTitle = Widgets.Section(content, "TreeTitle", 6)
	local tree = Widgets.Stack(content, "Tree", 7, 6)
	local treeRows: { any } = {}
	local resultToast = gui:WaitForChild("ResultToast") :: Frame
	local resultToastLabel = resultToast:WaitForChild("Label") :: TextLabel
	local offerCardTemplate = gui:WaitForChild("Templates"):WaitForChild("OfferCard")
	local offerOverlay = gui:WaitForChild("VassalageOfferOverlay") :: Frame
	offerOverlay.Visible = false
	local overlayExtra = offerOverlay:WaitForChild("ExtraList") :: Frame
	local offerHeader = offerOverlay:WaitForChild("Header") :: TextLabel
	local grantIntent = remotes:WaitForChild("GrantsClientEvent") :: RemoteEvent
	local grantPush = remotes:WaitForChild("GrantsServerEvent") :: RemoteEvent
	local voteIntent = remotes:WaitForChild("VotesClientEvent") :: RemoteEvent
	local votePush = remotes:WaitForChild("VotesServerEvent") :: RemoteEvent
	local landOffers: { any } = {}
	local votes: { any } = {}
	local voteResults: { any } = {}
	-- When the vote on screen ends, if one is.
	local voteEndsAt: number? = nil
	local placeNames: { [string]: string } = {}
	for _, province in Catalog.GetDefault().territories do placeNames[province.id] = province.displayName end

	local myRulerId: string? = nil
	local receivedState = false
	local snapshot: any = { rulers = {}, requests = {} }
	local noticeToken = 0

	local function showNotice(message: string)
		noticeToken += 1
		local token = noticeToken
		resultToastLabel.Text = message
		resultToast.Visible = true
		local generation = MatchIntent.GetGeneration()
		task.delay(6, function()
			if generation ~= MatchIntent.GetGeneration() then return end
			if token == noticeToken then
				resultToast.Visible = false
			end
		end)
	end

	local function rulerById(id: string): any?
		for _, ruler in snapshot.rulers do
			if ruler.rulerId == id then
				return ruler
			end
		end
		return nil
	end

	local function myRuler(): any?
		if myRulerId then
			local found = rulerById(myRulerId)
			if found then
				return found
			end
		end
		for _, ruler in snapshot.rulers do
			if tonumber(ruler.userId) == player.UserId then
				myRulerId = ruler.rulerId
				return ruler
			end
		end
		return nil
	end

	local function clearFrameChildren(container: Instance)
		for _, child in container:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
	end

	local function renderRealm()
		local me = myRuler()
		-- The top bar shows these.
		gui:SetAttribute("RulerName", if me then me.displayName else nil)
		gui:SetAttribute("RulerTitle", if me then me.titleName .. (if (me.placeName or "") ~= "" then " of " .. me.placeName else "") else nil)
		for _, item in { liegeLine.Root, vassalLine.Root } do item.Visible = me ~= nil end
		local vassalCount = if me then #me.vassalIds else 0
		councilLine.Root.Visible = vassalCount > 0
		ruleLine.Root.Visible, liegeRuleLine.Root.Visible = false, false
		local list: { { text: string, tag: string, depth: number, mine: boolean } } = {}
		if me then
			local liege = if me.liegeId and me.liegeId ~= "" then rulerById(me.liegeId) else nil
			liegeLine.Set("Your liege", if me.independent then "None" elseif liege then liege.displayName else "—")
			vassalLine.Set("Your vassals", tostring(vassalCount))
			local seated: { [string]: boolean } = {}
			local filled = 0
			for _, council in Councils.Councils do
				local mine = council.rulerId == me.rulerId
				if mine then filled = #council.members end
				if mine and filled > 0 then
					ruleLine.Root.Visible = true
					ruleLine.Set("How you rule", if council.shared then "Council has a say" else "Alone")
				elseif not mine and council.rulerId == me.liegeId then
					liegeRuleLine.Root.Visible = true
					liegeRuleLine.Set("How they rule", if council.shared then "Council has a say" else "Alone")
				end
				for _, member in council.members do seated[member.rulerId] = true end
			end
			councilLine.Set("Your council", string.format("%d of %d seats", filled, Councils.SeatLimit))
			local visited: { [string]: boolean } = {}
			local function walk(id: string, depth: number)
				local ruler = rulerById(id)
				if not ruler or visited[id] then return end
				visited[id] = true
				local mine = id == me.rulerId
				local tags = {}
				if mine then table.insert(tags, "You") end
				if seated[id] then table.insert(tags, "Council") end
				table.insert(list, { text = (if depth > 0 then "└ " else "") .. RankRules.FullName(ruler),
					tag = table.concat(tags, " · "), depth = depth, mine = mine })
				for _, vassalId in ruler.vassalIds do walk(vassalId, depth + 1) end
			end
			walk(me.rootRulerId or me.rulerId, 0)
			local root = rulerById(me.rootRulerId or me.rulerId)
			treeTitle.Text = if me.independent or not root then "Your realm" else root.displayName .. "'s realm"
		end
		local results = {}
		for _, result in if me then voteResults else {} do
			local function names(list: { string }): string return if #list > 0 then table.concat(list, ", ") else "nobody" end
			table.insert(results, string.format("%s vote: buying %s %s\nYes: %s · No: %s", if result.rulerId == me.rulerId then "Your last" else "Their last",
				placeNames[result.topic.territoryId] or "land", if result.passed then "passed" else "failed", names(result.yes), names(result.no)))
		end
		lastVote.Text = table.concat(results, "\n")
		lastVote.Visible = #results > 0
		-- A realm of one has nothing to show beyond the lines above.
		local alone = #list <= 1
		treeTitle.Visible = not alone
		tree.Visible = not alone
		status.Visible = alone
		status.LayoutOrder = if me then 4 else 1
		status.Text = if me then "Other rulers can offer to become your vassal."
			elseif receivedState then "You don't rule any land yet." else "Loading…"
		for index, item in list do
			local row = treeRows[index]
			if not row then
				row = Widgets.Line(tree, "Ruler" .. index, index)
				treeRows[index] = row
			end
			row.Root.Visible = true
			row.Set(item.text, item.tag)
			row.SetIndent(14 * math.clamp(item.depth - 1, 0, 5))
			row.SetEmphasis(if item.mine then PrototypeGuiTheme.Colors.accentGold else PrototypeGuiTheme.Colors.textMuted)
		end
		for index = #list + 1, #treeRows do treeRows[index].Root.Visible = false end
	end
	Councils.Changed.Event:Connect(renderRealm)

	local function showVoteTime()
		if voteEndsAt then offerHeader.Text = string.format("Council vote · %ds left", math.max(0, math.ceil(voteEndsAt - workspace:GetServerTimeNow()))) end
	end
	local function refresh()
		renderRealm()
		local me = myRuler()

		local layoutOrder = 0
		clearFrameChildren(overlayExtra)
		local incomingCount = 0
		local meId = if me then me.rulerId else nil
		local function addCard(request: any, remote: RemoteEvent, header: string, describe: (string, string) -> string, choices: { string }?)
			if meId and request.toRulerId == meId then
				layoutOrder += 1
				incomingCount += 1
				if incomingCount == 1 then offerHeader.Text = header end
				local from = rulerById(request.fromRulerId)
				local fromName = if from then (from.titleName .. " " .. from.displayName) else "Your liege"
				local card = offerCardTemplate:Clone()
				card.Name = "OfferCard_" .. tostring(layoutOrder)
				card:SetAttribute("RequestId", request.requestId)
				-- The overlay has room for one card; the next appears once this is answered.
				card.Visible = incomingCount == 1
				card.LayoutOrder = layoutOrder
				card.Parent = overlayExtra
				local label = card:WaitForChild("Label") :: TextLabel
				label.Text = describe(fromName, if from then from.displayName else fromName)
				local accept = card:FindFirstChild("AcceptButton", true) :: TextButton
				local decline = card:FindFirstChild("DeclineButton", true) :: TextButton
				if choices then accept.Text, decline.Text = choices[1], choices[2] end
				accept.Visible = true
				accept.Active = true
				decline.Visible = true
				decline.Active = true
				PrototypeGuiTheme.applyPrimaryButton(accept, true)
				accept.TextSize = 14
				PrototypeGuiTheme.applyDangerButton(decline)
				decline.TextSize = 14
				accept.MouseButton1Click:Connect(function()
					MatchIntent.Send(remote, if choices then choices[1] else "Accept", request.requestId)
				end)
				decline.MouseButton1Click:Connect(function()
					MatchIntent.Send(remote, if choices then choices[2] else "Decline", request.requestId)
				end)
				if card.Visible then voteEndsAt = request.endsAt end
			end
		end
		voteEndsAt = nil
		for _, vote in if gui:GetAttribute("MatchEnded") == true then {} else votes do
			if vote.choice ~= "Open" then continue end
			local topic = vote.topic
			addCard({ requestId = vote.voteId, fromRulerId = vote.rulerId, toRulerId = meId, endsAt = vote.endsAt }, voteIntent, "Council vote", function(_, name)
				local seller = rulerById(topic.sellerId)
				local whose = if topic.sellerId == meId then "your " elseif seller then seller.displayName .. "'s " else ""
				return string.format("%s wants to buy %s%s for %d gold.", name, whose, placeNames[topic.territoryId] or "land", topic.price)
			end, { "Yes", "No" })
		end
		for _, request in snapshot.requests do
			addCard(request, clientIntent, "Vassalage offer", function(name) return name .. " wants to be your vassal." end)
		end
		for _, offer in if gui:GetAttribute("MatchEnded") == true then {} else landOffers do
			addCard(offer, grantIntent, "Land offer", function(_, name)
				return string.format("%s offers you %s.\n%s", name, placeNames[offer.territoryId] or "a province",
					if offer.overLimit then "Over your limit: earns no gold."
					else string.format("It earns %g gold per minute. You pay them half.", tonumber(offer.gold) or 0))
			end)
		end
		showVoteTime()
		if incomingCount > 0 then Transitions.Show(offerOverlay :: any) else Transitions.Hide(offerOverlay :: any, true) end
		print(
			"[Hierarchy] render",
			player.Name,
			"rulers=",
			#(snapshot.rulers or {}),
			"incoming=",
			incomingCount
		)
	end

	MatchIntent.ConnectPush(serverPush, function(kind: any, payload: any)
		if kind == "State" then
			local data = payload
			if typeof(payload) == "string" then
				local ok, decoded = pcall(function()
					return HttpService:JSONDecode(payload)
				end)
				if not ok or typeof(decoded) ~= "table" then
					warn("[Hierarchy] State JSON decode failed")
					return
				end
				data = decoded
			elseif typeof(payload) ~= "table" then
				warn("[Hierarchy] State payload not table/string", typeof(payload))
				return
			end
			receivedState = true
			snapshot = data
			if snapshot.rulers == nil then
				snapshot.rulers = {}
			end
			if snapshot.requests == nil then
				snapshot.requests = {}
			end
			print("[Hierarchy] State received", player.Name, "rulers=", #snapshot.rulers, "requests=", #snapshot.requests)
			refresh()
		elseif kind == "Notice" and typeof(payload) == "string" then
			showNotice(payload)
		end
	end)

	MatchIntent.ConnectPush(grantPush, function(kind: any, payload: any)
		if kind == "State" then
			local ok, decoded = pcall(HttpService.JSONDecode, HttpService, payload)
			if not ok or typeof(decoded) ~= "table" then return end
			landOffers = decoded.requests or {}
			refresh()
		elseif kind == "Notice" and typeof(payload) == "string" then
			showNotice(payload)
		end
	end)
	MatchIntent.ConnectPush(votePush, function(kind: any, payload: any)
		if kind == "State" then
			local ok, decoded = pcall(HttpService.JSONDecode, HttpService, payload)
			if not ok or typeof(decoded) ~= "table" then return end
			votes, voteResults = decoded.votes or {}, decoded.results or {}
			refresh()
		elseif kind == "Notice" and typeof(payload) == "string" then
			showNotice(payload)
		end
	end)
	MatchIntent.ConnectPush(remotes:WaitForChild("PurchasesServerEvent") :: RemoteEvent, function(kind: any, payload: any)
		if kind == "Notice" and typeof(payload) == "string" then showNotice(payload) end
	end)
	task.spawn(function()
		while task.wait(1) do showVoteTime() end
	end)
	MatchIntent.OnChanged(function() landOffers, votes, voteResults = {}, {}, {} end)
	gui:GetAttributeChangedSignal("MatchEnded"):Connect(refresh)

	refresh()
	MatchIntent.Send(grantIntent, "Ready")
	MatchIntent.Send(voteIntent, "Ready")
	MatchIntent.Send(clientIntent, "Ready")
	print("[Hierarchy] remote Ready sent", player.Name)
end

return PoliticalHierarchyController
