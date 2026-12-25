--!strict
-- What a player sees when they join with no free land: a card to pick a ruler to serve,
-- or a small note while they wait for land. LandlessJoinService decides everything.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local MatchIntent = require(ReplicatedStorage.Shared.Util.MatchIntent)
local ChatIdentity = require(ReplicatedStorage.Shared.Util.ChatIdentity)
local LoadingScreen = require(game:GetService("ReplicatedFirst"):WaitForChild("LoadingScreen"))

local Controller = {}
local started = false

function Controller.Start()
	if started then return end
	started = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: ScreenGui
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local push = remotes:WaitForChild("JoinServerEvent") :: RemoteEvent
	local intent = remotes:WaitForChild("JoinClientEvent") :: RemoteEvent

	local cover = Instance.new("Frame")
	cover.Name = "RulerPicker"
	cover.Active = true
	cover.Visible = false
	cover.Position = UDim2.fromOffset(-100, -100)
	cover.Size = UDim2.new(1, 200, 1, 200)
	cover.BorderSizePixel = 0
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BackgroundTransparency = 0.45
	cover.ZIndex = 180
	cover:SetAttribute("SemanticColor", true)
	cover:SetAttribute("BlocksMapInput", true)
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.new(1, -240, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.ZIndex = 181
	Theme.applyPanel(card)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(460, math.huge)
	limit.Parent = card
	local padding = Instance.new("UIPadding")
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 16), UDim.new(0, 16)
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
	padding.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = card

	local function label(parent: Instance, name: string, words: string, role: string, order: number): TextLabel
		local item = Instance.new("TextLabel")
		item.Name = name
		item.Text = words
		item.Size = UDim2.fromScale(1, 0)
		item.AutomaticSize = Enum.AutomaticSize.Y
		item.TextWrapped = true
		item.LayoutOrder = order
		item.ZIndex = 182
		Theme.applyText(item, role)
		item.TextXAlignment = Enum.TextXAlignment.Center
		item.Parent = parent
		return item
	end
	label(card, "Title", "Choose a ruler to serve", "Heading", 1)
	local note = label(card, "Note", "", "Caption", 2)

	local list = Instance.new("ScrollingFrame")
	list.Name = "Rulers"
	list.LayoutOrder = 3
	list.ZIndex = 182
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	Theme.applyScroll(list)
	list.Parent = card
	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 6)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list

	local serve = Instance.new("TextButton")
	serve.Name = "Serve"
	serve.LayoutOrder = 4
	serve.ZIndex = 183
	serve.Parent = card
	card.Parent = cover
	cover.Parent = gui

	-- Does not block the map: there is nothing to pick while only AI holds land.
	local waiting = Instance.new("Frame")
	waiting.Name = "LandWait"
	waiting.Visible = false
	waiting.AnchorPoint = Vector2.new(0.5, 0)
	waiting.Position = UDim2.new(0.5, 0, 0, 64)
	waiting.Size = UDim2.new(1, -240, 0, 0)
	waiting.AutomaticSize = Enum.AutomaticSize.Y
	waiting.ZIndex = 138
	Theme.applyPanel(waiting)
	local waitLimit = Instance.new("UISizeConstraint")
	waitLimit.MaxSize = Vector2.new(360, math.huge)
	waitLimit.Parent = waiting
	local waitPadding = Instance.new("UIPadding")
	waitPadding.PaddingTop, waitPadding.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	waitPadding.PaddingLeft, waitPadding.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	waitPadding.Parent = waiting
	label(waiting, "Words", "No land is free. You get the next free province.", "Body", 1).ZIndex = 139
	waiting.Parent = gui

	local state: any = {}
	local selected: string? = nil
	local problem: string? = nil
	local buttons: { [string]: TextButton } = {}

	local function chosen(): any?
		for _, row in state.rulers or {} do if row.rulerId == selected then return row end end
		return nil
	end
	local function paint()
		local scale = Theme.Presentation.UIScale
		local rowHeight = math.ceil(44 * scale)
		local count = 0
		for id, button in buttons do
			count += 1
			button.Size = UDim2.new(1, 0, 0, rowHeight)
			if id == selected then Theme.applyPrimaryButton(button, true) else Theme.applySecondaryButton(button, true) end
			button.TextWrapped = false
			button.TextTruncate = Enum.TextTruncate.AtEnd
		end
		-- The card must fit a phone held sideways, so the list scrolls past what the screen can take.
		local room = math.max(rowHeight * 2, gui.AbsoluteSize.Y - math.ceil(210 * scale))
		list.Size = UDim2.new(1, 0, 0, math.min(count * (rowHeight + 6) - 6, room))
		serve.Size = UDim2.new(1, 0, 0, math.ceil(46 * scale))
		local row = chosen()
		Theme.applyPrimaryButton(serve, row ~= nil)
		-- No number until the server starts the clock.
		local ends = tonumber(state.endsAt) or 0
		serve.Text = if not row then "Pick a ruler" elseif ends <= 0 then "Serve " .. row.name
			else string.format("Serve %s (%d)", row.name, math.max(0, math.ceil(ends - workspace:GetServerTimeNow())))
		note.Text = problem or "No land is free. You'll attack from their borders."
	end
	local function render()
		local choosing = state.choosing == true and gui:GetAttribute("MatchEnded") ~= true
		cover.Visible = choosing
		waiting.Visible = state.waiting == true and gui:GetAttribute("MatchEnded") ~= true
		for _, button in buttons do button:Destroy() end
		buttons = {}
		if not choosing then selected, problem = nil, nil; return end
		-- The first row is the ruler with the fewest vassals; it stays picked until the player picks another.
		if not chosen() then selected = if state.rulers[1] then state.rulers[1].rulerId else nil end
		for index, row in state.rulers do
			local button = Instance.new("TextButton")
			button.Name = "Ruler" .. index
			button.LayoutOrder = index
			button.ZIndex = 183
			button.RichText = true
			button.Text = string.format("%s  %s · %d %s · %d %s", ChatIdentity.Tint("■", ChatIdentity.RulerColor(row.color)) .. " " .. ChatIdentity.Safe(row.name), row.rank,
				row.provinces, if row.provinces == 1 then "province" else "provinces", row.vassals, if row.vassals == 1 then "vassal" else "vassals")
			button.Parent = list
			button.Activated:Connect(function()
				selected, problem = row.rulerId, nil
				paint()
			end)
			buttons[row.rulerId] = button
		end
		paint()
	end

	serve.Activated:Connect(function()
		if selected and cover.Visible then MatchIntent.Send(intent, "Choose", selected) end
	end)
	MatchIntent.ConnectPush(push, function(kind: any, payload: any)
		if typeof(payload) ~= "string" then return end
		if kind == "Notice" then problem = payload; paint(); return end
		local ok, data = pcall(function() return HttpService:JSONDecode(payload) end)
		if kind == "State" and ok and typeof(data) == "table" then state = data; render() end
	end)
	MatchIntent.OnChanged(function() state = {}; render() end)
	gui:GetAttributeChangedSignal("MatchEnded"):Connect(render)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if cover.Visible then paint() end end)
	Theme.PresentationChanged.Event:Connect(function() if cover.Visible then paint() end end)
	local askedAt = 0
	task.spawn(function()
		while true do
			task.wait(0.25)
			if not cover.Visible then continue end
			paint()
			-- The 30 seconds start once the loading screen and the "What are you playing on?" card are out of the way (Director, 2026-12-20).
			local device = gui:FindFirstChild("DevicePicker")
			local hidden = (device ~= nil and device:IsA("GuiObject") and device.Visible) or LoadingScreen.IsShown()
			if (tonumber(state.endsAt) or 0) <= 0 and not hidden and os.clock() - askedAt > 2 then
				askedAt = os.clock()
				MatchIntent.Send(intent, "Shown")
			end
		end
	end)
	MatchIntent.Send(intent, "Ready")
end

return Controller
