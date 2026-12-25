--!strict
local MatchIntent = require(game:GetService("ReplicatedStorage").Shared.Util.MatchIntent)

--[[
	Prototype title-progression panel. Sends Establish intent only.
	Never sends territory counts or Prestige as authority.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local PrototypeGuiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Util"):WaitForChild("PrototypeGuiTheme"))

local RankRules = require(ReplicatedStorage.Shared.Util.PoliticalRankRules)
local RulerWeight = require(ReplicatedStorage.Shared.Util.RulerWeight)
local Widgets = require(script.Parent.PanelWidgets)

local player = Players.LocalPlayer
local TitleProgressionController = {}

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

function TitleProgressionController.Start()
	if started or _G.__TitleProgressionV01Started == true then
		return
	end
	started = true
	_G.__TitleProgressionV01Started = true

	local gui = player:WaitForChild("PlayerGui"):WaitForChild("HierarchyPrototypeGui", 12)
	if not (gui and gui:IsA("ScreenGui")) then
		warn("[Title] HierarchyPrototypeGui missing; title panel idle.")
		started = false
		_G.__TitleProgressionV01Started = nil
		return
	end

	local panel = gui:WaitForChild("TitlePanel") :: ScrollingFrame
	panel.Header.Text = "Titles"
	local oldBody = panel:WaitForChild("Body") :: TextLabel
	oldBody.Visible = false
	local establish = panel:WaitForChild("EstablishButton") :: TextButton
	local content = Widgets.Content(panel)
	local ladder = Widgets.Ladder(content, "Ladder", 1, { RankRules.Name(1), RankRules.Name(2), RankRules.Name(3), RankRules.Name(4) })
	local nextTitle = Widgets.Section(content, "NextTitle", 3)
	local provinces = Widgets.Progress(content, "Provinces", 4)
	local prestige = Widgets.Progress(content, "Prestige", 5)
	establish.AnchorPoint = Vector2.zero
	establish.Size = UDim2.new(1, 0, 0, 44)
	establish.LayoutOrder = 6
	establish.Parent = content
	local hint = Widgets.Note(content, "Hint", 7)
	local News = require(script.Parent.MatchNews)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local titleIntent = remotes:WaitForChild("TitleClientEvent") :: RemoteEvent
	local titlePush = remotes:WaitForChild("TitleServerEvent") :: RemoteEvent

	local myRow: any? = nil
	local function showNotice(message: string) News.Show(message) end

	local function applyRow(row: any?)
		myRow = row
		gui:SetAttribute("PersonalPrestige", if row then math.floor(row.prestige) else nil)
		gui:SetAttribute("PrestigePerMinute", if row then row.prestigePerMinute else nil)
		local hasNext = row ~= nil and row.hasNext == true
		for _, item in { provinces.Root, establish } do item.Visible = hasNext end
		prestige.Root.Visible = row ~= nil
		ladder.Root.Visible = row ~= nil
		if not row then
			gui:SetAttribute("TitleReady", false)
			nextTitle.Text = "Loading…"
			hint.Text = ""
			establish.Active = false
			return
		end
		ladder.Set(row.currentRank)
		gui:SetAttribute("TitleReady", hasNext and row.eligible == true and row.matchEnded ~= true)
		if not hasNext then
			nextTitle.Text = "That's the highest title."
			prestige.Set("Prestige", Widgets.Number(math.floor(row.prestige)), 1, true, string.format("+%s per minute", Widgets.Number(row.prestigePerMinute or 0)))
			hint.Text = ""
			establish.Active = false
			return
		end
		local ended = row.matchEnded == true
		local rate = row.prestigePerMinute or 0
		local landDone = row.realmControl >= row.realmRequired
		local prestigeDone = row.prestige >= row.prestigeRequired
		nextTitle.Text = "Next title: " .. row.nextTitleName
		provinces.Set("Realm provinces", string.format("%s of %d", RulerWeight.Text(row.realmControl), row.realmRequired),
			row.realmControl / math.max(1, row.realmRequired), landDone,
			if landDone or ended then nil else string.format("%s more to go · vassals' land counts", RulerWeight.Text(row.realmRequired - row.realmControl)))
		local wait: string? = if prestigeDone and not ended then string.format("+%s per minute", Widgets.Number(rate)) else nil
		if not prestigeDone and not ended then
			-- An estimate at today's rate; the server still decides when the title is ready.
			local minutes = if rate > 0 then math.ceil((row.prestigeRequired - row.prestige) / rate) else nil
			wait = if not minutes then "Hold a province of your own to earn prestige."
				else string.format("+%s per minute · about %d min left", Widgets.Number(rate), minutes)
		end
		-- Round down so the count never claims a goal before the server does.
		prestige.Set("Prestige", Widgets.Number(math.floor(row.prestige)) .. " of " .. Widgets.Number(row.prestigeRequired),
			row.prestige / math.max(1, row.prestigeRequired), prestigeDone, wait)
		local can = row.eligible == true and not ended
		establish.Text = row.establishLabel
		establish.Active = can
		establish.Visible = not ended
		-- When it can be claimed, it is the first thing on the page: the glowing crest leads here.
		establish.LayoutOrder = if can then -1 else 6
		PrototypeGuiTheme.applyPrimaryButton(establish, can)
		hint.Text = if ended then "The match is over." elseif can then "You're ready! This doesn't use up prestige." else "Titles don't use up prestige."
	end

	MatchIntent.ConnectPush(titlePush, function(kind: any, payload: any)
		if kind == "Notice" and typeof(payload) == "string" then
			showNotice(payload)
			return
		end
		if kind ~= "State" then
			return
		end
		local data = decodeState(payload)
		if not data or typeof(data.rows) ~= "table" then
			warn("[Title] State decode failed")
			return
		end
		local mine = nil
		for _, row in data.rows do
			if tonumber(row.userId) == player.UserId then
				mine = row
				break
			end
		end
		applyRow(mine)
	end)

	establish.MouseButton1Click:Connect(function()
		if not myRow or myRow.eligible ~= true then
			return
		end
		MatchIntent.Send(titleIntent, "Establish")
	end)

	applyRow(nil)
	MatchIntent.Send(titleIntent, "Ready")
	print("[Title] controller started; Ready sent")
end

return TitleProgressionController
