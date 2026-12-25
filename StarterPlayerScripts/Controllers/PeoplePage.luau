--!strict
-- Everyone, in one list: your liege, your vassals and your council on top, then the rest, biggest realm first.
-- Pressing a name opens that ruler's card. It lives in the page "Main", under the council votes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Theme = require(ReplicatedStorage.Shared.Util.PrototypeGuiTheme)
local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Look = require(script.Parent.ScreenLook)
local Map = require(script.Parent.TerritoryMapController)
local Person = require(script.Parent.PersonCard)
local State = require(script.Parent.MapContextState)
local Strategy = require(script.Parent.StrategyPresentationController)
local Widgets = require(script.Parent.PanelWidgets)
local C = Theme.Colors
local People = {}
local started = false

export type Row = { id: string, name: string, sub: string, color: Color3, mine: boolean?, alert: boolean?, press: () -> () }

-- A list of people that keeps its rows between updates, so a press is never lost.
function People.List(parent: Instance, name: string, order: number, heading: string): (rows: { Row }) -> ()
	local stack = Widgets.Stack(parent, name, order, 5)
	local title = Widgets.Section(stack, "Title", 0)
	title.Text = heading
	local made: { [string]: any } = {}
	return function(rows: { Row })
		stack.Visible = #rows > 0
		local keep: { [string]: boolean } = {}
		local tall = math.ceil(42 * math.max(1, Theme.Presentation.UIScale))
		for index, row in rows do
			keep[row.id] = true
			local item = made[row.id]
			if not item then
				local button = Instance.new("TextButton")
				button.Name = "Person_" .. row.id; button.Text = ""; button.AutoButtonColor = true; button.BorderSizePixel = 0; button.ZIndex = 21
				button:SetAttribute("SemanticColor", true); button:SetAttribute("BlocksMapInput", true)
				local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 6); corner.Parent = button
				local dot = Instance.new("Frame"); dot.Name = "Dot"; dot.BorderSizePixel = 0; dot.AnchorPoint = Vector2.new(0, 0.5); dot.Position = UDim2.new(0, 9, 0.5, 0); dot.Size = UDim2.fromOffset(14, 14); dot.ZIndex = 22
				dot:SetAttribute("SemanticColor", true)
				local round = Instance.new("UICorner"); round.CornerRadius = UDim.new(0.5, 0); round.Parent = dot
				local edge = Instance.new("UIStroke"); edge.Color = C.textPrimary; edge.Thickness = 1; edge.Parent = dot
				dot.Parent = button
				local label, sub = Look.Text(button, "Body", true), Look.Text(button, "Caption")
				label.Name, sub.Name = "Name", "Sub"; label.ZIndex = 22; sub.ZIndex = 22; label.TextSize = 14; sub.TextSize = 12
				label.Position = UDim2.fromOffset(32, 3); label.Size = UDim2.new(1, -38, 0.5, -2)
				sub.Position = UDim2.new(0, 32, 0.5, 0); sub.Size = UDim2.new(1, -38, 0.5, -3)
				item = { button = button, dot = dot, name = label, sub = sub, press = row.press }
				button.Activated:Connect(function() item.press() end)
				button.Parent = stack
				made[row.id] = item
			end
			item.press = row.press
			item.button.LayoutOrder = index
			item.button.Size = UDim2.new(1, 0, 0, tall)
			item.button.BackgroundColor3 = if row.mine then C.row else C.well
			item.dot.BackgroundColor3 = row.color
			item.name.Text = row.name; item.name.TextColor3 = if row.mine then C.accentGold else C.textPrimary
			item.sub.Text = row.sub; item.sub.TextColor3 = if row.alert then C.attackText else C.textSecondary
		end
		for id, item in made do if not keep[id] then item.button:Destroy(); made[id] = nil end end
	end
end

-- Roblox's own list of players would say it twice.
local function hideRobloxList()
	for _ = 1, 20 do
		if pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end) then return end
		task.wait(0.5)
	end
end

function People.Start()
	if started then return end
	started = true
	task.spawn(hideRobloxList)
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(function() task.spawn(hideRobloxList) end)
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui") :: any
	local main = gui:WaitForChild("Main") :: GuiObject
	local content = main:WaitForChild("Content") :: ScrollingFrame
	local realm = People.List(content, "PeopleRealm", 1, "Your realm")
	local others = People.List(content, "PeopleOthers", 20, "Everyone else")

	local function render()
		local rulers: { [string]: any } = {}
		local me: any = nil
		for _, ruler in State.hierarchy.rulers or {} do
			rulers[ruler.rulerId] = ruler
			if tonumber(ruler.userId) == player.UserId then me = ruler end
		end
		local own: { [string]: number }, whole: { [string]: number }, thirds: { [string]: number } = {}, {}, {}
		for _, t in State.territory.territories or {} do
			local owner = rulers[t.ownerRulerId]
			if not owner then continue end
			local root = owner.rootRulerId or owner.rulerId
			own[owner.rulerId] = (own[owner.rulerId] or 0) + 1
			whole[root] = (whole[root] or 0) + 1
			thirds[root] = (thirds[root] or 0) + RulerWeight.Thirds(owner)
		end
		local myRoot = if me then me.rootRulerId or me.rulerId else nil
		local function tie(root: string): (string?, boolean)
			for _, war in State.warfare.wars or {} do
				if (war.attackerRootId == myRoot and war.defenderRootId == root) or (war.defenderRootId == myRoot and war.attackerRootId == root) then return "At war", true end
			end
			for _, deal in State.diplomacy.agreements or {} do
				if (deal.leftRulerId == myRoot and deal.rightRulerId == root) or (deal.rightRulerId == myRoot and deal.leftRulerId == root) then
					if deal.alliance then return "Ally", false elseif deal.nap then return "Peace", false end
				end
			end
			return nil, false
		end
		local top: { any }, rest: { any } = {}, {}
		for id, ruler in rulers do
			local root = ruler.rootRulerId or id
			local mine = me ~= nil and id == me.rulerId
			local near = mine or (myRoot ~= nil and root == myRoot)
			-- Another realm's AI lords are its business; their land's card still names them.
			if ruler.isLord and not near then continue end
			local parts = {}
			local rank = 5
			local alert = false
			if mine then rank = 1; table.insert(parts, "You")
			elseif near and me.liegeId == id then rank = 0; table.insert(parts, "Your liege")
			elseif near and ruler.liegeId == me.rulerId then rank = if ruler.isLord then 3 else 2; table.insert(parts, if ruler.isLord then "Your lord" else "Your vassal")
			elseif near then rank = 4; table.insert(parts, "Same realm")
			else
				local word, war = tie(root)
				if word then table.insert(parts, word) end
				alert = war
				local liege = rulers[ruler.liegeId]
				if liege and liege.rulerId ~= id then table.insert(parts, "serves " .. liege.displayName) end
			end
			local lands = own[id] or 0
			local text = lands .. (if lands == 1 then " province" else " provinces")
			if root == id and (whole[id] or 0) > lands then
				text ..= " · realm " .. whole[id]
				if thirds[id] < whole[id] * 3 then text ..= " (counts " .. RulerWeight.Text(RulerWeight.FromThirds(thirds[id])) .. ")" end
			end
			local stranger = State.territory.fog == true and not table.find(State.territory.realms or {}, root)
			if stranger then text = if ruler.unknown then "Unknown" else lands .. (if lands == 1 then " province in sight" else " provinces in sight") end
			table.insert(parts, text)
			local account = if ruler.userId then Players:GetPlayerByUserId(tonumber(ruler.userId) or 0) else nil
			if account and account.Name ~= ruler.displayName then table.insert(parts, "@" .. account.Name) end
			table.insert(if near then top else rest, { id = id, name = RankRules.FullName(ruler), sub = table.concat(parts, " · "), color = Map.ColorOf(id), mine = mine, alert = alert,
				rank = rank, size = if ruler.unknown then -1 else whole[root] or 0, root = root, lands = lands,
				press = function() if mine then Strategy.OpenSystem("Titles") else Person.Show(id) end end })
		end
		table.sort(top, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end; return if a.lands == b.lands then a.name < b.name else a.lands > b.lands end)
		table.sort(rest, function(a, b)
			if a.size ~= b.size then return a.size > b.size end
			if a.root ~= b.root then return a.root < b.root end
			if (a.id == a.root) ~= (b.id == b.root) then return a.id == a.root end
			return if a.lands == b.lands then a.name < b.name else a.lands > b.lands
		end)
		realm(top); others(rest)
	end
	State.Changed.Event:Connect(function(_, kind) if main.Visible and (kind == "State" or kind == "Reset") then render() end end)
	main:GetPropertyChangedSignal("Visible"):Connect(function() if main.Visible then render() end end)
	Theme.PresentationChanged.Event:Connect(render)
	render()
end

return People
