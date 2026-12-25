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

local PrototypeGuiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("PrototypeGuiTheme"))

local Councils = require(script.Parent.PoliticalCouncilController)
local Widgets = require(script.Parent.PanelWidgets)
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
	title.Text = "People"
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
	-- Open council votes sit above everything else.
	local voteStack = Widgets.Stack(content, "Votes", -1, 8)
	voteStack.Visible = false
	local voteBlocks: { [string]: any } = {}
	-- Who sits on one council, whether it has a vote right now, and what would change that.
	local function councilBlock(name: string): any
		local root = Widgets.Stack(content, name, 4, 6)
		local heading = Widgets.Section(root, "Title", 1)
		local seats: { any } = {}
		local rule = Widgets.Line(root, "Rule", 50)
		local note = Widgets.Note(root, "Note", 51)
		local block = { Root = root }
		function block.Set(title: string, members: { any }, meId: string, decides: string?, noteText: string)
			heading.Text = title
			for index, member in members do
				local row = seats[index]
				if not row then
					row = Widgets.Line(root, "Seat" .. index, 1 + index)
					seats[index] = row
				end
				row.Root.Visible = true
				row.Set(member.displayName, if member.rulerId == meId then "You" else "")
				row.SetEmphasis(PrototypeGuiTheme.Colors.accentGold)
			end
			for index = #members + 1, #seats do seats[index].Root.Visible = false end
			rule.Root.Visible = decides ~= nil
			if decides then rule.Set("Buying a vassal's land", decides) end
			note.Text = noteText
		end
		return block
	end
	local ownCouncil = councilBlock("OwnCouncil")
	local liegeCouncil = councilBlock("LiegeCouncil")
	local lastVote = Widgets.Note(content, "LastVote", 4)
	lastVote.Visible = false
	-- PeoplePage adds the rulers, above and below the council.
	local News = require(script.Parent.MatchNews)
	local grantIntent = remotes:WaitForChild("GrantsClientEvent") :: RemoteEvent
	local grantPush = remotes:WaitForChild("GrantsServerEvent") :: RemoteEvent
	local voteIntent = remotes:WaitForChild("VotesClientEvent") :: RemoteEvent
	local votePush = remotes:WaitForChild("VotesServerEvent") :: RemoteEvent
	local votes: { any } = {}
	local voteResults: { any } = {}
	local placeNames = Catalog.Names

	local myRulerId: string? = nil
	local receivedState = false
	local snapshot: any = { rulers = {}, requests = {} }
	local function showNotice(message: string) News.Show(message) end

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

	local function renderRealm()
		local me = myRuler()
		-- The top bar shows these.
		gui:SetAttribute("RulerName", if me then me.displayName else nil)
		gui:SetAttribute("RulerTitle", if me then me.titleName .. (if (me.placeName or "") ~= "" then " of " .. me.placeName else "") else nil)
		ownCouncil.Root.Visible, liegeCouncil.Root.Visible = false, false
		if me then
			for _, council in Councils.Councils do
				local members = council.members
				if council.rulerId == me.rulerId then
					ownCouncil.Root.Visible = #me.vassalIds > 0
					ownCouncil.Set(string.format("Your council · %d of %d seats", #members, Councils.SeatLimit), members, me.rulerId,
						if #members == 0 then nil elseif council.shared then "Council votes" else "You decide",
						if #members == 0 then "Your strongest player vassals join automatically. If one gets close to you in strength, they vote when you buy a vassal's land."
							elseif council.shared then "You and each member get one vote. Most votes wins, a tie fails. Be 1.5 times as strong as your strongest player vassal to decide alone."
							else "They get a vote once one of them is more than two thirds as strong as you. Land and troops make you strong.")
				elseif council.rulerId == me.liegeId then
					local seated = false
					for _, member in members do if member.rulerId == me.rulerId then seated = true end end
					liegeCouncil.Root.Visible = true
					liegeCouncil.Set(council.displayName .. "'s council", members, me.rulerId, if council.shared then "Council votes" else "They decide",
						if not seated then "The strongest player vassals with land sit here."
							elseif council.shared then "You get a vote. It shows up here."
							else "You get a vote once one of you is more than two thirds as strong as them.")
				end
			end
		end
		local results = {}
		for _, result in if me then voteResults else {} do
			local function names(list: { string }): string return if #list > 0 then table.concat(list, ", ") else "nobody" end
			local proposer = rulerById(result.rulerId)
			table.insert(results, string.format("%s last vote: buying %s %s\nYes: %s · No: %s", if result.rulerId == me.rulerId then "Your" elseif proposer then proposer.displayName .. "'s" else "Their",
				placeNames[result.topic.territoryId] or "land", if result.passed then "passed" else "failed", names(result.yes), names(result.no)))
		end
		lastVote.Text = table.concat(results, "\n")
		lastVote.Visible = #results > 0
		status.Visible = me == nil
		status.Text = if receivedState then "You don't rule any land yet." else "Loading…"
	end
	Councils.Changed.Event:Connect(renderRealm)

	local function voteTopic(topic: any, proposerId: string, proposerName: string): string
		local me = myRuler()
		local meId = if me then me.rulerId else nil
		local seller = rulerById(topic.sellerId)
		local whose = if topic.sellerId == meId then "your " elseif seller then seller.displayName .. "'s " else ""
		return string.format("%s to buy %s%s for %d gold.", if proposerId == meId then "You want" else proposerName .. " wants", whose, placeNames[topic.territoryId] or "land", topic.price)
	end
	local function createVote(voteId: string): any
		local root = Widgets.Stack(voteStack, "Vote", 1, 6)
		local bar = Instance.new("Frame")
		bar.Name = "Choices"
		bar.BackgroundTransparency = 1
		bar.BorderSizePixel = 0
		bar.LayoutOrder = 50
		bar.ZIndex = 21
		local block = { root = root, title = Widgets.Section(root, "Title", 1), topic = Widgets.Line(root, "Topic", 2), voters = {} :: { any },
			bar = bar, note = Widgets.Note(root, "Note", 51), endsAt = 0 }
		for index, choice in { "Yes", "No" } do
			local button = Instance.new("TextButton")
			button.Name = choice
			button.Text = choice
			button.ZIndex = 21
			button.Position = if index == 1 then UDim2.new() else UDim2.new(0.5, 3, 0, 0)
			button.Size = UDim2.new(0.5, -3, 1, 0)
			button:SetAttribute("BlocksMapInput", true)
			if choice == "Yes" then PrototypeGuiTheme.applyPrimaryButton(button, true) else PrototypeGuiTheme.applyDangerButton(button) end
			button.Parent = bar
			button.Activated:Connect(function() MatchIntent.Send(voteIntent, choice, voteId) end)
		end
		bar.Parent = root
		return block
	end
	-- Votes you can take part in, with who has answered. What they answered comes out when it ends.
	local function renderVotes()
		local me = myRuler()
		local present: { [string]: boolean } = {}
		for _, vote in if me and gui:GetAttribute("MatchEnded") ~= true then votes else {} do
			present[vote.voteId] = true
			local block = voteBlocks[vote.voteId]
			if not block then
				block = createVote(vote.voteId)
				voteBlocks[vote.voteId] = block
			end
			local proposer = rulerById(vote.rulerId)
			block.endsAt = vote.endsAt
			block.topic.Set(voteTopic(vote.topic, vote.rulerId, if proposer then proposer.displayName else "Your liege"), "")
			for index, voter in vote.voters or {} do
				local row = block.voters[index]
				if not row then
					row = Widgets.Line(block.root, "Voter" .. index, 2 + index)
					block.voters[index] = row
				end
				local mine = voter.rulerId == me.rulerId
				row.Root.Visible = true
				-- Whoever asks has already said yes.
				row.Set(if mine then "You" else voter.displayName, if not voter.voted then (if mine then "Your turn" else "Not yet")
					elseif voter.rulerId == vote.rulerId then "Yes" elseif mine then vote.choice else "Voted")
				row.SetEmphasis(if voter.voted then PrototypeGuiTheme.Colors.textPrimary elseif mine then PrototypeGuiTheme.Colors.accentGold else PrototypeGuiTheme.Colors.textMuted)
			end
			for index = #(vote.voters or {}) + 1, #block.voters do block.voters[index].Root.Visible = false end
			block.bar.Visible = vote.choice == "Open"
			block.bar.Size = UDim2.new(1, 0, 0, 36 * PrototypeGuiTheme.Presentation.UIScale)
			block.note.Text = "Most votes wins. A tie fails."
		end
		for id, block in voteBlocks do
			if not present[id] then
				block.root:Destroy()
				voteBlocks[id] = nil
			end
		end
		voteStack.Visible = next(voteBlocks) ~= nil
	end
	local function showVoteTime()
		for _, block in voteBlocks do
			block.title.Text = string.format("Council vote · %ds left", math.max(0, math.ceil(block.endsAt - workspace:GetServerTimeNow())))
		end
	end
	local function refresh()
		renderRealm()
		renderVotes()
		showVoteTime()
		print(
			"[Hierarchy] render",
			player.Name,
			"rulers=",
			#(snapshot.rulers or {})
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
		if kind == "Notice" and typeof(payload) == "string" then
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
	MatchIntent.OnChanged(function() votes, voteResults = {}, {} end)
	gui:GetAttributeChangedSignal("MatchEnded"):Connect(refresh)

	refresh()
	MatchIntent.Send(grantIntent, "Ready")
	MatchIntent.Send(voteIntent, "Ready")
	MatchIntent.Send(clientIntent, "Ready")
	print("[Hierarchy] remote Ready sent", player.Name)
end

return PoliticalHierarchyController
