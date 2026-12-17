--!strict
-- What this server is for: the lobby, or one match. Every match is a reserved server of this same place.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Role = {}
local lobby = false
local matchId = ""

-- Call once, before any service starts.
function Role.Resolve()
	if RunService:IsStudio() then
		-- Studio leaves server IDs empty, so a move inside a test says what it leads to. It opens the copy last saved
		-- to Roblox, not unsaved edits. Play itself opens a match, or the lobby when ServerScriptService has the
		-- attribute StudioLobby set to true.
		local player = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
		local data = player:GetJoinData().TeleportData
		local studio: any = if typeof(data) == "table" then data.studio else nil
		if typeof(studio) == "table" then lobby = studio.lobby == true
		else lobby = game:GetService("ServerScriptService"):GetAttribute("StudioLobby") == true end
		matchId = if typeof(studio) == "table" and typeof(studio.matchId) == "string" then studio.matchId else HttpService:GenerateGUID(false)
	else
		-- A private server that a player bought has an owner, and opens on the lobby like a public one.
		lobby = game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0
		matchId = game.PrivateServerId
	end
	if lobby then matchId = "" end
	game:GetService("ReplicatedStorage"):SetAttribute("InLobby", lobby)
end

function Role.IsLobby(): boolean return lobby end
-- Server only. Whoever has this ID could be sent to the match, so it never goes to a client.
function Role.MatchId(): string return matchId end

return Role
