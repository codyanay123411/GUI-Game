--!strict

--[[
	Server entry point.

	This script is the thin bootstrap for authoritative server startup.
	When services exist under ServerScriptService.Services, require and
	start them from here in a defined order.

	Order: Hierarchy → Territory → Title → Diplomacy → Warfare → Economy → Military → Council → Communications → Victory → Admin.
	Economy starts after Territory (ownership/config) and Hierarchy (ruler lifecycle).
	Military starts after Warfare (war lifecycle) and Economy (Gold spend).

	A server is either the lobby or one match (ServerRole). The lobby starts the same services, which then
	stay in MatchState's waiting phase for good: nobody has a place in a match there, so nothing can change.

	Do not put gameplay, GUI, or client-trusted logic in this file.
	Keep it an orchestrator so systems stay in their own modules.
]]

local inputDefaults = require(game:GetService("ReplicatedStorage").Shared.Config.PresentationBindings)
game:GetService("StarterPlayer").EnableMouseLockOption = inputDefaults.EnableMouseLockOption

require(script.Parent.Services.TestMapOffer).Start()
local ServerRole = require(script.Parent.Services.ServerRole)
ServerRole.Resolve()
if ServerRole.IsLobby() then require(script.Parent.Services.MatchState).SetLobby() end
require(script.Parent.Services.ServerMoves).Start()

local PoliticalHierarchyService = require(script.Parent.Services.PoliticalHierarchyService)
local TerritoryMapService = require(script.Parent.Services.TerritoryMapService)
local TitleProgressionService = require(script.Parent.Services.TitleProgressionService)
local DiplomacyService = require(script.Parent.Services.DiplomacyService)
local WarfareService = require(script.Parent.Services.WarfareService)
local EconomyService = require(script.Parent.Services.EconomyService)
local MilitaryService = require(script.Parent.Services.MilitaryService)
local AdminService = require(script.Parent.Services.AdminService)
local CommunicationsService = require(script.Parent.Services.CommunicationsService)
PoliticalHierarchyService.Start()
TerritoryMapService.Start()
require(script.Parent.Services.SightService).Start()
TitleProgressionService.Start()
DiplomacyService.Start()
WarfareService.Start()
require(script.Parent.Services.RegionService).Start()
EconomyService.Start()
require(script.Parent.Services.BuildingService).Start()
MilitaryService.Start()
require(script.Parent.Services.LordService).Start()
require(script.Parent.Services.LandGrantService).Start()
require(script.Parent.Services.RulerTravelService).Start()
require(script.Parent.Services.ArmyService).Start()
require(script.Parent.Services.LandlessJoinService).Start()
require(script.Parent.Services.PoliticalCouncilService).Start()
require(script.Parent.Services.PoliticalPermissionsService).Start()
require(script.Parent.Services.CouncilVoteService).Start()
require(script.Parent.Services.LandPurchaseService).Start()
CommunicationsService.Start()
require(script.Parent.Services.VictoryService).Start()
require(script.Parent.Services.AIRulerService).Start()
require(script.Parent.Services.ModerationService).Start()
AdminService.Start()
require(script.Parent.Services.StaffServerService).Start()
require(script.Parent.Services.GameSettingsService).Start()
require(script.Parent.Services.SoundSettingsService).Start()
require(script.Parent.Services.WarRoomService).Start()
if ServerRole.IsLobby() then require(script.Parent.Services.LobbyService).Start() else require(script.Parent.Services.MatchDoorService).Start() end
