--!strict
-- One open vote per council. Other systems decide what is voted on and what happens after.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hierarchy = require(script.Parent.PoliticalHierarchyService)
local Territory = require(script.Parent.TerritoryMapService)
local Council = require(script.Parent.PoliticalCouncilService)
local Match = require(script.Parent.MatchState)
local Policy = require(script.Parent.CouncilVotePolicy)
local Config = require(script.Parent.PoliticalAuthorityConfig)
local Service = {}

export type Topic = { [string]: any }
export type Motion = {
	-- Public to everyone on the council: what is being decided.
	topic: Topic,
	-- Why the vote no longer makes sense, or nil. Checked whenever land or bonds change.
	stale: () -> string?,
	-- Acts on the result, then says what it meant to each ruler told about it.
	finish: (passed: boolean) -> (string) -> string,
	-- Told the result besides the voters.
	alsoTell: { string },
}
type Vote = { id: string, rulerId: string, motion: Motion, ballots: Policy.Ballots, endsAt: number }

local started = false
local open: { [string]: Vote } = {}
-- How each council's latest vote went.
local last: { [string]: any } = {}
local push: RemoteEvent

local function rulersById(): { [string]: any }
	local rows = {}
	for _, ruler in Hierarchy.GetSnapshot().rulers do rows[ruler.rulerId] = ruler end
	return rows
end

function Service.Notice(rulerId: string, message: string)
	local userId = Hierarchy.GetUserId(rulerId)
	local player = if userId then Players:GetPlayerByUserId(userId) else nil
	if player then Match.Send(push, player, "Notice", message) end
end

-- Everyone on the council sees who has voted. What they voted stays hidden until it's over.
function Service.GetForPlayer(player: Player): any
	local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
	local votes, results = {}, {}
	local rulers = rulersById()
	local ruler = if rulerId then rulers[rulerId] else nil
	if ruler and not Match.IsEnded() then
		for _, councilId in { rulerId :: string, ruler.liegeId } do
			local vote = open[councilId]
			local choice = if vote then vote.ballots[rulerId] else nil
			if vote and choice then
				local voters = {}
				for id, ballot in vote.ballots do
					if rulers[id] then table.insert(voters, { rulerId = id, displayName = rulers[id].displayName, voted = ballot ~= "Open" }) end
				end
				table.sort(voters, function(a, b) return if a.displayName == b.displayName then a.rulerId < b.rulerId else a.displayName < b.displayName end)
				table.insert(votes, { voteId = vote.id, rulerId = councilId, topic = vote.motion.topic, endsAt = vote.endsAt, choice = choice, voters = voters })
			end
			if last[councilId] then table.insert(results, last[councilId]) end
		end
	end
	return { votes = votes, results = results }
end

function Service.PublishMatch()
	if not started then return end
	for _, player in Players:GetPlayers() do
		Match.Send(push, player, "State", HttpService:JSONEncode(Service.GetForPlayer(player)))
	end
end

function Service.IsOpen(rulerId: string): boolean
	return open[rulerId] ~= nil
end

local function close(vote: Vote, message: string)
	open[vote.rulerId] = nil
	for id in vote.ballots do Service.Notice(id, message) end
	Service.PublishMatch()
end

local function settle(vote: Vote, closed: boolean)
	if open[vote.rulerId] ~= vote then return end
	if Match.IsEnded() then
		open[vote.rulerId] = nil
		return
	end
	local passed = Policy.Outcome(vote.ballots, closed)
	if passed == nil then return end
	open[vote.rulerId] = nil
	local yes, no = Policy.Count(vote.ballots)
	local rulers = rulersById()
	local names: { [string]: { string } } = { Yes = {}, No = {}, Open = {} }
	for id, choice in vote.ballots do
		if rulers[id] then table.insert(names[choice], rulers[id].displayName) end
	end
	for _, list in names do table.sort(list) end
	last[vote.rulerId] = { rulerId = vote.rulerId, topic = vote.motion.topic, passed = passed, yes = names.Yes, no = names.No }
	local meaning = vote.motion.finish(passed)
	local tally = string.format("The council said %s, %d to %d. ", if passed then "yes" else "no", if passed then yes else no, if passed then no else yes)
	local told = {}
	for id in vote.ballots do told[id] = true end
	for _, id in vote.motion.alsoTell do told[id] = true end
	for id in told do Service.Notice(id, tally .. meaning(id)) end
	Service.PublishMatch()
end

function Service.Open(rulerId: string, motion: Motion): (boolean, string)
	if Match.IsEnded() then return false, "The match is over." end
	if open[rulerId] then return false, "Your council is already voting." end
	local vote: Vote = { id = HttpService:GenerateGUID(false), rulerId = rulerId, motion = motion,
		ballots = Policy.New(rulerId, Council.GetCouncilMembers(rulerId)), endsAt = workspace:GetServerTimeNow() + Config.VoteSeconds }
	open[rulerId] = vote
	task.delay(Config.VoteSeconds, settle, vote, true)
	Service.PublishMatch()
	settle(vote, false)
	return true, vote.id
end

function Service.Cast(actorId: string, voteId: any, choice: any): (boolean, string)
	if choice ~= "Yes" and choice ~= "No" then return false, "Choose yes or no." end
	for _, vote in open do
		if vote.id ~= voteId or not vote.ballots[actorId] then continue end
		if vote.ballots[actorId] ~= "Open" then return false, "You already voted." end
		vote.ballots[actorId] = choice
		Service.PublishMatch()
		settle(vote, false)
		return true, "Vote counted."
	end
	return false, "That vote is over."
end

function Service.CallOff(rulerId: string): (boolean, string)
	local vote = open[rulerId]
	if not vote then return false, "That vote is over." end
	close(vote, "The vote was called off.")
	return true, "The vote was called off."
end

-- Voters who leave the realm lose their vote; a vote about something gone ends.
local function review()
	if Match.IsEnded() or Match.IsResetting() or next(open) == nil then return end
	local rulers = rulersById()
	for rulerId, vote in table.clone(open) do
		local reason = if rulers[rulerId] then vote.motion.stale() else "Their ruler is gone."
		if reason then
			close(vote, "The vote ended. " .. reason)
			continue
		end
		local changed = false
		for id in table.clone(vote.ballots) do
			if id ~= rulerId and (not rulers[id] or rulers[id].liegeId ~= rulerId) then
				vote.ballots[id] = nil
				changed = true
			end
		end
		if changed then
			Service.PublishMatch()
			settle(vote, false)
		end
	end
end

function Service.ResetMatch()
	assert(Match.IsResetting())
	open, last = {}, {}
end

function Service.Start()
	if started then return end
	started = true
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local function remote(name: string): RemoteEvent
		local item = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
		assert(item:IsA("RemoteEvent"))
		item.Name = name
		item.Parent = remotes
		return item
	end
	push = remote("VotesServerEvent")
	Match.ConnectIntent(remote("VotesClientEvent"), function(player: Player, action: any, voteId: any)
		if action == "Ready" then
			Match.Send(push, player, "State", HttpService:JSONEncode(Service.GetForPlayer(player)))
			return
		end
		local rulerId = Hierarchy.GetRulerIdForUserId(player.UserId)
		if not rulerId then return end
		local ok, message = Service.Cast(rulerId, voteId, action)
		if not ok then Match.Send(push, player, "Notice", message) end
	end)
	Hierarchy.StateChanged:Connect(review)
	Territory.OwnershipChanged:Connect(review)
end

return Service
