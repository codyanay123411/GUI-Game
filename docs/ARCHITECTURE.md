# Architecture

How the code is built today. Rules of the game are in [DESIGN.md](DESIGN.md), how to test in [TESTING.md](TESTING.md), GUI style in [GUI.md](GUI.md). The October version of this file, with its dated acceptance notes, is in [archive/2026-12/ARCHITECTURE.md](archive/2026-12/ARCHITECTURE.md).

## Shape of the project

| Disk path | Studio location | Role |
| --- | --- | --- |
| `ServerScriptService/Bootstrap.server.luau` | same | Thin server entry: resolves the server's role, then starts services in order |
| `ServerScriptService/Services/` | same | Server services: own all game state and validate every client request |
| `ServerScriptService/Kohl's Admin/` | same | Vendor loader and READ_ME only; the vendor MainModule is ignored by Git |
| `StarterPlayerScripts/Bootstrap.local.luau` | `StarterPlayer.StarterPlayerScripts` | Thin client entry: starts controllers in order |
| `StarterPlayerScripts/Controllers/` | `StarterPlayer.StarterPlayerScripts.Controllers` | Client controllers: presentation and input only |
| `ReplicatedStorage/Shared/{Config,Types,Util}` | same | Config, types and pure helpers safe for both sides. Sharing a rule never gives the client authority |
| `ReplicatedStorage/Remotes/` | same | RemoteEvents (instances, not files) |

- The server decides; the client shows the result and sends untrusted requests. A service owns its own data; other services call its functions and never write its tables.
- Bootstraps only `require` and `Start`. No gameplay, GUI or framework code goes in them. No external dependencies.
- Server start order matters: `ServerRole.Resolve` → `ServerMoves` → Hierarchy → Territory → Title → Diplomacy → Warfare → Region → Economy → Building → Military → Lord → LandGrant → Travel → Army → Council → Permissions → CouncilVote → LandPurchase → Communications → Victory → AIRuler → Moderation → Admin → StaffServer → GameSettings → `LobbyService` (lobby) or `MatchDoorService` (match). `VictoryService.Start` starts `MatchSetupService` and `MatchReplayService`.
- `Start` runs once per server. A new match never reruns it; each service clears its own state in `ResetMatch` and resends in `PublishMatch`.
- Style: `--!strict`, tabs, double quotes, early validation returns, PascalCase modules, camelCase locals.

**Script Sync quirks**

- Disk `StarterPlayerScripts/` is a root folder that maps to `StarterPlayer.StarterPlayerScripts`.
- Keep the name `Bootstrap.local.luau` (a LocalScript). `Bootstrap.client.luau` becomes a Script with RunContext=Client, which runs twice there and duplicates the GUI.
- An empty synced folder keeps a `_Placeholder.luau` so Studio creates it; delete it once real modules exist. `ReplicatedStorage/Remotes/_Placeholder.luau` stays, because remotes are not files.
- Script Sync does not push disk edits into Studio. Apply an edit in Studio, mirror it to disk, then compare the two sources before saying they match.
- Script Sync carries Luau only, not properties. `StarterPlayer.EnableMouseLockOption` is set by the server bootstrap from `PresentationBindings`; the voice settings named there can only be set in Studio Edit.

## What lives only in Studio

Git holds the Luau sources and the docs. The place file holds the rest:

| In Studio only | Notes |
| --- | --- |
| GUI instances | `StarterGui.HierarchyPrototypeGui` (the one game ScreenGui: `MapStage`, panels, `ResultToast`, offer overlays, `VictoryOverlay`, `PresentationState`) and `StrategyBackground`. Controllers also create content at runtime |
| `ReplicatedStorage.MapScenery` | 9 MeshParts, asset 128974190890850 ("Map Scenery Kit") |
| `ReplicatedStorage.MapRiders` | 15 MeshParts: 12 from asset 114157989438918 ("Map Rider Kit"), the ship's 3 from 90287858312097 ("Map Ship Kit") |
| `ReplicatedStorage.MapArmies` | 17 MeshParts, asset 99005386191024 ("Map Army Kit") |
| `ReplicatedStorage.MapSettlements` | 52 MeshParts: 32 from asset 122233322223169 ("Map Settlement Kit"), and the Capital's 20 from 89969965603778 ("Map Capital Kit") |
| `ReplicatedStorage.RulerLooks` | The ruler on foot, asset 73840965942744 |
| `ReplicatedStorage.RoomKit` | The war room's 17 pieces, asset 115732033929672 ("War Room Kit"). Each has an attribute `Middle`, where its center is from its foot |
| The nine original remote pairs | See [Remotes](#remotes-and-message-flow) |
| Place settings | TextChatService setup (default channels off), voice, `Config.AutoUpdate=false` on Kohl's Admin, the test attribute `StudioLobby` |
| Installed Kohl's Admin | Vendor MainModule (0.17.0) and its `Config` |
| `ServerStorage` recovery folders | Old GUI and source archives. Keep them; they are not active |

So "not in Git" never means "not built". GUI bindings, Explorer objects and place settings need a look at the live place. Nothing in Studio is safe until the Director saves the place (Ctrl+S), and nothing reaches players until the Director publishes.

## Servers

One place. A public server (or a player-bought private server) is the **lobby**. Each **match** is a reserved server of the same place.

| Module | Owns |
| --- | --- |
| `ServerRole` | Decided once, before any service starts: reserved server with no owner = match, anything else = lobby. `MatchId()` is the reserved server's private ID and never goes to a client. Sets `ReplicatedStorage` attribute `InLobby` |
| `MatchState` | The gate every service asks. Phase, generation, who is admitted, `ConnectIntent` and `Send` |
| `MatchDoorService` | Match servers only. Takes each arrival's ticket, asks `MatchListPolicy.Refuse`, then `MatchState.SetAdmitted` or sends them back. Publishes this match's row. `Remove`, `Leave`, `Invite`, `Reset` |
| `MatchDirectory` | The only code that touches the match MemoryStore maps. Every call may fail and says so |
| `MatchListPolicy` | Pure rules shared by lobby and door: `Fresh`, `Refuse`, `Rank`, `Pick`, `Title`, `Public` (what a client may see of a row) |
| `ServerMoves` | The only code that teleports (`Send`, `ToMatch`, `ToLobby`, `IsMoving`). Creates `LobbyServerEvent` and tells players `Move` states. Gives up after 60 s |
| `LobbyService` | Lobby servers only. `Play`, `Host`, `Join` on `LobbyClientEvent`; sends the filtered list; `FollowInvite` for launch data |
| `MatchSetupService` | The waiting room: join order, host, hostless ready/countdown, `Setup` message. `Handle` takes `ChooseSetting`, `StartMatch`, `RemovePlayer`, `SetReady`, `Invite`, `Leave` |
| `MatchSettings` | This server's chosen settings; refuses any value `MatchSettingsConfig` does not list |
| `MatchReplayService` | Same-server restarts (old name; no teleport). `Begin` starts a match, the Play-again vote returns to the waiting room, `ForceRestart` goes straight into a new match, an emptied server resets itself |
| `WarRoomService` | Who stands in the war room, and when. `Refresh` puts everyone where they belong now. `RoomService` does the moving; `WarRoomBots` is for tests |
| `MatchRecorder` | Listens to land, realms, trips, armies and battles during a match and keeps a small recording, the ranking and the key moments. It changes nothing. Everything the game calls in it goes through `safely`: an error stops the recording for that match and is written to the server log, and never reaches the battle, the trip or the win. `MatchRecording` (shared) is its format and the film that plays it |
| `TestMapOffer` | Offers the maps in `ServerScriptService/TestMaps` in the settings, in Studio only while the attribute `TestMaps` is true |
| `RestartVotes` | Pure vote ledger for Play again |
| `StaffServerService` / `StaffServerPolicy` | Staff server list and join, `;newserver`. Separate from match rules |

**Phases (`MatchState`)**

| Phase | Test | Meaning |
| --- | --- | --- |
| waiting | `IsWaiting()` | Waiting room. No rulers, no land. `IsEnded()` is also true, so every mutation gate stays shut. `GetFinal()` is nil |
| playing | `not IsEnded()` | Match is live |
| ended | `GetFinal() ~= nil` | `VictoryService` called `End`. Military and Warfare are frozen; final state stays readable |
| resetting | `IsResetting()` | Inside `MatchReplayService`'s reset. `Send` drops everything but `ReplayStatus` |

- The lobby is the waiting phase forever (`IsLobby()`); `BeginReset` refuses to start a match there.
- `BeginReset` raises the **generation** (also the `ReplicatedStorage` attribute `MatchGeneration`). The reset itself must not yield.
- **Admission:** `SetAdmitted` is the only way into a match and only `MatchDoorService` calls it. `GetConnectedPlayers()` returns admitted players who are not leaving; match code uses it instead of `Players:GetPlayers()`. `OnAdmission` tells services when someone gets or loses a place. Rulers are created only outside the waiting phase and only for admitted players whose `Player.Presence` is Connected.

**MemoryStore maps (`MatchDirectory`)**

| Map | Key → value | Lifetime |
| --- | --- | --- |
| `matches` (sorted) | public key → row (includes the server ID, so rows stay on servers) | 60 s, republished on change or every 20 s |
| `tickets` | UserId → what one player carries to the next server: `host`+`settings`, `play`, `invited`, `staff`, `private`, or `note`/`avoid` on the way back | 180 s, one use |
| `seats` | UserId → key of the match last played, for Return to match | 6 h |
| `invites` | random invite key → match key | 6 h |
| `open` | `next` → the match Play just opened, so people who press Play together share it | 20 s, 8 places |

Clients only ever see the random public key and `MatchListPolicy.Public` fields.

**Staff joins.** `StaffServerService` keeps its own registry, the sorted map `StrategyActiveServers_v1_<GameId>` (one row per server, 30 s heartbeat, 100 s expiry; `StaffServerPolicy.Public` strips private IDs). `Join` routes by kind: a lobby by instance ID, a match by its private ID with a `staff` ticket that passes every door rule, a private server by its private ID. A nearly full server is asked over the `MessagingService` topic `StrategyMakeRoom_v1`; it kicks the last non-staff arrival only at Roblox's own `MaxPlayers`, then answers through its registry row. Requests arrive through `ModerationService` actions `Servers` and `JoinServer`; Kohl's own join is unused because an instance ID cannot open a reserved server.

**What Studio cannot exercise**

- A real move. A teleport from Studio opens the copy last saved to Roblox, not unsaved edits. Studio passes `studio = { matchId | lobby }` in teleport data so the next server knows its role.
- Play opens a match; set the `ServerScriptService` attribute `StudioLobby` to true to open the lobby. The server bootstrap waits for the first player before deciding.
- `StaffServerService.List` and `Join` refuse in Studio; the registry heartbeat and the make-room listener do not run (no JobId).
- Roblox's invite window and launch data, real friend checks, player-bought private servers, a server at `MaxPlayers`, a move that times out.
- Local Server accounts have negative UserIds: they pass `AdminConfig.IsGameTester` in Studio only and cannot use Roblox chat (hence the Studio-only `TestMessage`).

## Server services

Every module in `ServerScriptService/Services`. The match and lobby modules are in the table above.

**Hierarchy and politics**

| Module | Owns | Others may call |
| --- | --- | --- |
| `PoliticalHierarchyService` | Rulers (players, AI rulers, AI lords), liege links, rank, fealty offers, who was beaten by whom | `GetSnapshot`, `GetRulerIdForUserId`, `IsAI`, `IsLord`, `Subjugate`, `GetBeaten`, `CreateAIRuler`, `StageLord`/`PublishLord`/`ReleaseLord`/`RemoveLord`, `SetTitleRank`, `SetPlaceNames`; signals `RulerCreated`, `RulerRemoving`, `StateChanged` |
| `TitleProgressionService` | Prestige ledger (`PrestigeAccrual`), title establishment | `GetSnapshot`, `EstablishForPlayer`, `SettleCapital`, `RefreshCapital` |
| `DiplomacyService` | Alliances and pacts between rulers, offers, the minute a broken deal still holds | `AreAllied`, `AtPeace`, `GetSnapshot`; signal `StateChanged` |
| `BetrayalService` | The betrayal transaction: quote, revalidate, then detach, move troops and declare without yielding | `Prepare`, `Commit`, `Remove` |
| `PoliticalAuthorityConfig` | Server-only council and authority tuning | — |
| `PoliticalCouncilPolicy` | Pure council membership and rule-alone policy. Scores never replicate | `Evaluate`, `EvaluateRule` |
| `PoliticalCouncilService` | Council seats; whether a ruler rules alone or shares rule | `HasSay`, `GetAuthority`, `GetCouncilMembers`; signal `AuthorityChanged` |
| `CouncilVotePolicy` | Pure count of one vote (tie fails) | `New`, `Count`, `Outcome` |
| `CouncilVoteService` | One open vote per council. Callers supply topic, `stale` check and `finish` action | `Open`, `Cast`, `CallOff`, `IsOpen` |
| `PoliticalPermissionPolicy` | Pure effective-permission rule | `Effective` |
| `PoliticalPermissionsService` | Direct-liege grants and each ruler's private effective permissions | `Can`, `GetEffective`, `Refresh` |

**Land**

| Module | Owns | Others may call |
| --- | --- | --- |
| `TerritoryMapService` | Province ownership and its revision, the chosen map, frozen title requirements, starting provinces | `GetOwnerRulerId`, `GetOwnedTerritoryIds`, `AreAdjacent`, `GetMapDefinition`, `PickStart`, `SetOwner` (server only), `GetOwnershipRevision`; signal `OwnershipChanged` |
| `RegionService` | How long each region and island has been held; rulers' place names; payout wording | `GetHolders`, `Announce` |
| `NeutralDefenseService` | Militia of unclaimed provinces. Never a ruler or a troop pool | `Get`, `ApplySurvivors` |
| `BuildingService` | Building levels, damage, Capitals, placement blockers, purchase receipts | `Purchase`, `PurchaseForRuler`, `GetLevel`, `GetArmyCap`, `GetRecruitPriceTenths`, `GetProvinceIncome`, `AcceptBattleCapture`; signal `Changed` |
| `LandGrantService` | Land offers to player vassals and who gave each province | `Offer`, `Accept`, `Decline`, `Cancel`, `GetGiver` |
| `LandlessJoinService` | The choice a player makes when they join with no free land: the list, the 30-second pick, waiting for land. Remotes `JoinServerEvent`, `JoinClientEvent` | `Choose`, `Shown`, `GetForPlayer`, `DebugFill` (tester, via `AdminBridge`) |
| `LandPurchaseService` | A ruler buying a vassal's province, by council vote when rule is shared; and taking back an AI lord's province for the same price | `Buy`, `TakeBack`, `GetPrice` |
| `SightService` | Fog of war. Every state message about others passes through it: it works out what each player sees and sends only that. `FILTERS` has one function for each kind of state. A new message about another ruler or their land must go through here | `Publish`, `Knows`, `KnowsLand`, `Sees`, `SeesFigure`, `SeesShip`, `Follows`, `SetOn`, `IsOn` |
| `RulerTravelService` | Every ruler's position and trip. Sent only through `SightService`; no troop numbers | `MustGo`, `Go`, `March`, `IsPresent`, `GetPosition`, `EnterBattle`, `Sail`, `EndBattle`, `LeaveBattle` |

**War**

| Module | Owns | Others may call |
| --- | --- | --- |
| `WarfareService` | War lifecycle: declaration checks, one war per province, cooldowns, naval launch, applying the outcome (land transfer, `Subjugate`) | `CheckDeclaration`, `Attack`, `LaunchNaval`, `ApplyMilitaryOutcome`, `IsContested`, `FreezeMatch`; signal `Captured` |
| `ArmyService` | Each ruler's one sent army: marching out, at sea, fighting, coming home. Rows for everyone hold a size group; only the owner is sent the number | `Send`, `Recall`, `GetRows`, `GetOwn`, `EnterBattle`, `Sail`, `Returned`, `FreezeMatch` |
| `MilitaryService` | Troop pools, commitments, engagements, battle resolution, casualties, helpers. Never sets an owner or declares a war | `Recruit`, `SetCommit`, `LockCommit`, `GetTotalTroops`, `ExpectedDefense` (hidden numbers; server only), `AdmitLord`, `FreezeMatch` |

**Economy**

| Module | Owns | Others may call |
| --- | --- | --- |
| `EconomyService` | Gold, the 6-second payout, land-limit earnings, shares paid to lieges, region bonus | `GetBalance`, `TrySpend`, `AddGold`, `WouldPay`, `GetIncomeGoldPerMinute`, `GetShare` |

**AI**

| Module | Owns | Others may call |
| --- | --- | --- |
| `AIRulerPolicy` | Pure: what an AI ruler buys next | `Goal` |
| `AIRulerService` | When independent AI rulers appear and what they decide, once a second, only through the calls players use | `IsAIRuler` |
| `LordService` | AI lords: appointment, loyalty (number stays on the server), gifts, their spending | `Appoint`, `Gift`, `Get`, `Think` |

**Communications**

| Module | Owns | Others may call |
| --- | --- | --- |
| `CommunicationsPolicy` | Pure eligibility and identity views: `World`, `Direct`, `Member`, `Deliver`, `Badge` | — |
| `CommunicationsService` | Native `TextChannel`s, membership, delivery checks, observer state. Player text never passes through its remotes | `OpenDirect`, `SetObserver`, `DebugInspect` |

**Victory and settings**

| Module | Owns | Others may call |
| --- | --- | --- |
| `VictoryService` | Domination check, the timed ending, the only call to `MatchState.End` | `Evaluate`, `BeginCaptureBatch`/`EndCaptureBatch`, `GetSnapshot`, `SetElapsed` |
| `GameSettingsService` | Server-wide presentation settings (fonts, density, sounds). Owner only; no gameplay; resets with the server | `GetSnapshot`, `Apply` |

**Admin and moderation**

| Module | Owns | Others may call |
| --- | --- | --- |
| `AdminConfig` | Who is a GameTester, staff, or may configure the game. Server only | `IsGameTester`, `IsStaff`, `CanConfigureGame` |
| `AdminBridge` | The only route for admin changes to game state | `Execute`, `ExecuteModeration`, `ResolveRulerId`, `HelpText` |
| `AdminService` | Starts admin: `AdminDebug`, `AdminFeedbackEvent`, copies project addons into Kohl's `Addons`, sets `_GameTesterAuthorized` for UI admission | `Start` |
| `AdminKohlAddon` | Kohl command definitions; each `run` only calls `AdminBridge.Execute` | — |
| `AdminKohlThemeClient` | Client addon: applies `KohlPrototypeTheme` once | — |
| `GamePresentationKohlClient` | Client addon: game settings controls inside Kohl's Settings | — |
| `CurrentServerKohlClient` | Client addon: Servers tab rows, labels and Join through the staff request | — |
| `ModerationKohlAddon` | Client addon: mounts `ModerationController` and `ObserverLog` | — |
| `ModerationConfig` | Server-only moderation policy | — |
| `ModerationService` | Reports, warnings, staff directory and logs, staff server requests. Independent of rulers and match resets | `Can`, `Submit`, `IssueWarning`, `RemoveWarning`, `RemoveReport` |
| `ModerationStore` | Durable DataStore records with write-ahead events; adapter can be swapped for fixtures | `Create` |

Cross-service hooks that must stay single and synchronous: `SetOwnershipAccounting`, `SetPrestigeLifecycleAccounting`, `SetCouncilRefresh`, `SetDiplomacyRefresh`, `SetWarfareRefresh`, `SetPermissionsRefresh`, `SetCouncilTotalChanged`, `SetHeldObserver`, `SetBuildingIncomeProvider`, `SetLandGiver`, `MatchState.SetCouncilFreeze`/`SetPrestigeFreeze`. They exist because deferred BindableEvents arrive too late and to avoid require cycles. The public signals are for presentation refresh.

## Client controllers

Every module in `StarterPlayerScripts/Controllers`. All display server state and send requests; none decides anything.

| Module | Shows / handles |
| --- | --- |
| `DeviceController` | What the player is really using: `UsesTouch`, `IsSmall`, `KeyboardTop`, `Bar`, `Drawer`; and the card (Phone, Tablet, Computer), a hint. `IsPhone` is for sound only |
| `StrategyPresentationController` | Which page is open (`OpenSystem`) and its place |
| `GameSettingsController` | Applies font, density, opacity and sound settings to all game GUI |
| `ScreenPlaces` | The fixed place of everything on screen, from its size |
| `ScreenLook` | The one set of buttons, panels, cards and the line |
| `ScreenIcons` | Every icon, drawn with lines |
| `ScreenCard` | The small card at the bottom of the map, used by land, people and your army |
| `PersonCard` | One ruler: who they are to you and what you can do with them |
| `PeoplePage` | The People list |
| `CrestPage` | Your own page: Find me, Settings, Leave, and the title ladder |
| `ArmyDrag` | Dragging your ruler onto land, and what pressing a badge opens |
| `BattleMarks` | Crossed swords and the time on a land, and the arrow when it is off screen |
| `ScreenCheck` | Finds anything covered, cut off, off the screen or too small to press |
| `MatchScreen` | Everything always on screen: the line, People, Chat, crest, news line and alerts, on the map and in rooms |
| `MatchAnswers` | Everything waiting for this player's answer, and what ran out unanswered. Reads what the server sent; the server owns each one |
| `MatchNews` | The one way to show a short message, on the news line |
| `PanelWidgets` | Shared rows for panels: sections, lines, progress bars, choices |
| `TerritoryMapController` | The map window, names, map input and input blocking. The one way in to the map: `Select`, `Focus`, `Project`, `ProjectMapPoint`, `SelectionChanged`, `Follow` |
| `MapViewLand` | The 3D view: builds land and wires camera, marks, riders, settlements, sky |
| `MapViewFlat` | The old flat ViewportFrame view, same functions |
| `MapLand` | Writes terrain, sea and scenery; province color slots; `SetYard`, `Paint` |
| `MapStage` | Which map is drawn: the real land or the small copy. Turns places on one into places on the other |
| `MapDrawDistance` | Tests how far this device really draws, with small balls inside `CampaignMap` |
| `MapSmallLand` | Builds the small copy's ground from flat plates |
| `CornerMap` | The small map, off unless Workspace has the attribute `CornerMap` |
| `MapFog` | Where this player can see, from what the server sent: `At`, `Share`, `FigureShare`, `Nearest`, `Box`. Everything that draws over the map asks this. It hides nothing by itself |
| `MapFogGround` | Repaints only the ground that changed, a few squares a frame (2 ms at most) |
| `MapScope` | Everything drawn or listening for one map, so a new map can clear it all away |
| `MapSheet` | A whole map drawn flat in one picture, any shape: the corner map, the war room's wall, and that map filling the screen |
| `RoomView` | The inside of any room: fade, camera, light, thumbstick |
| `RoomFigures` | A ruler for everyone in your room, with name and spoken words; places them over the unseen avatars |
| `RoomBoard` | A board on a wall with a heading and lines, fitted to however many there are |
| `RulerFigure` | One ruler on foot: joints, pieces, standing and walking. A look (skin) is a folder of pieces |
| `WarRoomController` | The war room's boards, wall and the buttons at the foot, before and after a match. Its data and requests go through `WaitingRoomController` and `MatchResult` |
| `MatchResult` | After a match, what the server said: winner, recording, numbers, votes |
| `ResultRoom` | The winner over the final map, then the replay on the wall and the two boards |
| `ReplayPage` | Look closer: your own replay, everyone's numbers, key moments |
| `ReplayMap` | Draws one moment of the replay |
| `MapLandCamera` | Move, turn, zoom, follow and pinch over the land |
| `MapLandMarks` | Borders, selection, region outline, battle lines on the land |
| `MapRiders` | Each ruler as a rider or ship on the land |
| `MapArmies` | The soldiers of sent and led armies; `MapRiders` tells it where the front is |
| `MapSettlements` | Farms, towns, castles and Capitals on the land |
| `MapSky` | Light, haze and sea look |
| `MapGeography` | Flat map only: decorative coast and water art |
| `MapBattleEffects` | Flat map only: ships and battle fronts |
| `MapBuildingMarkers` | Building icons when zoomed out or on the flat map. `TerritoryMapController` calls its redraw directly whenever the view moves, so names over icons are placed in the same frame |
| `MapRulerCrests` | Every ruler's crest and trip time, the size of an army they lead, a crown for Kings and Emperors, and each sent army's square badge; clicks pass through |
| `ArmyStatus` | The card of the army you sent, with Call back |
| `MapContextState` | Read-only mirrors of server snapshots for the map screens |
| `MapContextController` | Province selection and its workflows: attack review, build, recruit, appoint, give or buy land |
| `CommitmentBar` | The fixed-stop slider for troops and recruiting |
| `RideHere` | Words "you must be there" and offers the ride |
| `AllyHelpNotice` | "Your ally is under attack" with a ride button |
| `LandlessJoinController` | The "Choose a ruler to serve" card and the waiting-for-land note |
| `MilitaryController` | Own troops, recruit, commit and lock, battle results |
| `WarfareController` | War notices only |
| `DiplomacyController` | Incoming diplomacy offers and notices |
| `EconomyController` | Own gold and income. Sends `Ready` only |
| `TitleProgressionController` | The title ladder on your own page, and the Establish request |
| `PoliticalHierarchyController` | The liege, vassals and council part of the People page |
| `PoliticalCouncilController` | Receives the filtered council list for the People page |
| `PoliticalPermissionsController` | Own permissions and grants to direct vassals, on your own page and on a vassal's card |
| `CommunicationsController` | Chat: channels, contacts, history; joins native chat receipts to identity |
| `VictoryController` | Match clock and covers. Its old result window shows only when the war room is switched off |
| `WaitingRoomController` | Waiting room: settings, people, ready, start, invite |
| `LobbyController` | Lobby screen and, on every server, the cover shown while moving |
| `AdminFeedbackController` | Admin command results and the inspect panel. Display only |
| `ModerationController` | Report and warning screens inside Kohl's panel; staff server requests |
| `ObserverLog` | Observed chat in the admin Logs tab |

## Shared

**Config** (`ReplicatedStorage/Shared/Config`)

| Module | Holds |
| --- | --- |
| `MapCatalog` | Available maps, the default, and `Current()`: the map of this match. `OnChanged` fires when it changes |
| `ValePrototypeMap` | The Vale: 32 provinces, three islands, regions |
| `MatchSettingsConfig` | Host settings, their allowed values and the timed-ending steps |
| `PoliticalHierarchyConfig` | Fealty tuning |
| `TitleProgressionConfig` | Prestige rate and title tuning |
| `DiplomacyConfig` | Offer timeout, broken-deal hold |
| `WarfareConfig` | War tuning |
| `MilitaryConfig` | Troops, timers, combat and sea-attack tuning |
| `NeutralDefenseConfig` | Militia sizes |
| `EconomyConfig` | Gold rules, land limit by rank, region bonus |
| `BuildingConfig` | Building prices and effects by level |
| `LandPurchaseConfig` | Province price and wait |
| `LordConfig` | AI lord army limit and loyalty tuning |
| `AIRulerConfig` | Independent AI ruler tuning |
| `TravelConfig` | Riding speed |
| `CommunicationsConfig` | Speaker badge kinds |
| `GameSettingsConfig` | Presentation settings, defaults and safe ranges |
| `PresentationBindings` | Input and place defaults (hold-Tab key, mouse lock off) |
| `RealmColors` | Realm color palette |
| `SettlementLooks` | Which model pieces make each building at each level |
| `AdminCommandPolicy` | Which vendor commands are denied in this game |

**Types** (`ReplicatedStorage/Shared/Types`): `PoliticalTypes`, `TerritoryTypes` (the map definition), `TitleTypes`, `DiplomacyTypes`, `WarfareTypes`, `EconomyTypes`.

**Util** (`ReplicatedStorage/Shared/Util`). Pure unless noted.

| Module | Does |
| --- | --- |
| `MapSetup` | Finishes a drawn map: coasts, neighbors, water, province size; refuses a broken one |
| `MatchIntent` | Client side of the generation envelope |
| `MatchClock` | Land share needed to win at a given moment |
| `Domination` | Victory count from public ownership |
| `PoliticalRankRules` | Rank names, `FullName`, who may become whose vassal |
| `PoliticalDomain` | Realm membership, `Signature`, `Peace`, `AllyOf` |
| `RulerWeight` | An AI lord counts one third of a player |
| `VassalCombat` | Combat bonuses from vassals |
| `TitleRequirements` | Title thresholds from the map |
| `PrestigeAccrual` | Interval ledger for Prestige |
| `RealmGraph` | Realm adjacency and distance |
| `MapAdjacency` | Validates a map's adjacency |
| `WarfareAdjacency` | Is a target next to the attacker's land |
| `LandlessBorders` | Whose land a landless player vassal attacks from; shared by `WarfareService` and `ContextActionResolver` |
| `MapRegions` | Who holds a region or island |
| `MapGeometry` | 2D polygon geometry |
| `MapTriangles` | Draws triangles for the flat map |
| `NavalRoutes` | Sea routes and sailing time; used by the server |
| `TravelPath` | Trips by land and sea, and where one is at a moment |
| `MapLandShape` | The 3D land's shape from map data |
| `MapTracks` | Bent tracks for the eye |
| `BuildingMarkerLayout` | Icon positions inside a province |
| `MilitaryCombat` | Battle math, `MinimumDefenders`, `Garrison` |
| `CommitmentPolicy` | Slider stops and pending-edit state |
| `RecruitmentPolicy` | Recruit preview |
| `BuildingPolicy` | Building capacity, prices, repair, capture damage chance |
| `FarmPolicy` | Farm income and checks |
| `LandLimit` | How many provinces a ruler runs and which pay |
| `EconomyPayout` | Gold per tick with fixed-point carry |
| `LandPurchasePolicy` | Province price and why a purchase is refused |
| `LordPolicy` | Appointment rules, loyalty words, a lord's goal |
| `ContextActionResolver` | Predicts which province actions are available and why not |
| `MapAttentionPolicy` | Picks and merges map alerts |
| `PlayerRelevantView` | Filters wars to the local realm for ordinary UI |
| `RealmOverviewView` | Allowlisted projection for the Players overview |
| `ChatIdentity` | How a speaker's name and badge look |
| `ModerationPagination` | Client batching of moderation lists |
| `ContextTransitions` | Panel show/hide fades; sets `BlocksMapInput` |
| `PrototypeGuiTheme` | GUI tokens and apply helpers |
| `GameSounds` | Plays every sound: variation, least gaps, big sounds first, voice cap, music states with crossfades, ambience beds, the player's levels. Built on AudioPlayer, Wire and AudioFader |
| `SoundCatalog` (`Shared/Config`) | Which recording each event plays, its loudness, gap and rank; the music tracks and ambience beds |
| `LoadingCrest` (in `ReplicatedFirst`, not Shared) | The crest drawn from interface shapes, for the loading screen; `Build(parent)`, `Animate(crest)` |
| `LoadingScreen` (`ReplicatedFirst`) | The cover shown while the game gets ready; `Show`, `Hide`, `IsShown`, `Mark(name)`, `WaitFor(names, seconds)`, `TeleportCopy`. `VictoryController` raises it for restarts on the server's "Cover" push, `LobbyController` for moves between servers. Writes how long each part took as attributes on its ScreenGui |
| `LoadingTips` (`ReplicatedFirst`) | The tips; each states a rule from DESIGN.md |
| `SoundController` and `SoundSettingsPanel` (Controllers) | Hear the game's state and play the matching sound, music and ambience; the sound rows on the Device card and the testers' sound check. `SoundSettingsService` (server) saves each player's levels in `PlayerSoundLevels_v1` |
| `LoadingBoot` (`ReplicatedFirst`, LocalScript) | Joining: replaces Roblox's loading screen with the cover until the game is ready |
| `KohlPrototypeTheme` | The admin panel's look |
| `KohlAppearanceSession` | Applies that look for the session without saving |
| `KohlAppearanceExport` | Read-only export of Kohl's current look |

## Remotes and message flow

All in `ReplicatedStorage.Remotes`. A pair is `<Name>ClientEvent` (client requests) and `<Name>ServerEvent` (server pushes).

| Pairs | Created by |
| --- | --- |
| `Hierarchy`, `Territory`, `Title`, `Diplomacy`, `Warfare`, `Economy`, `Military`, `Communications`, `Victory` | Studio instances; services wait for them |
| `Buildings`, `Lords`, `Grants`, `Purchases`, `Travel`, `Council`, `Permissions`, `Votes` | Their service, at `Start` |
| `LobbyServerEvent` (`ServerMoves`), `LobbyClientEvent` (`LobbyService`, lobby only) | Code |
| `GameSettingsRequestEvent` / `GameSettingsStateEvent` | `GameSettingsService` |
| `AdminFeedbackEvent` | `AdminService`; server to client display only |

**Client to server.** The client calls `MatchIntent.Send(remote, action, ...)`, which appends `{ matchGeneration }`. The server connects with `MatchState.ConnectIntent`, which drops any request other than `Ready` whose generation is stale or that arrives mid-reset. The generation tag only guards against stale requests; it is never authorization. Each handler then derives the actor from the `Player` and revalidates everything. `Ready` is read-only and asks for a resend. `VictoryClientEvent` also carries the waiting-room and `PlayAgain` requests. `LobbyClientEvent`, `GameSettingsRequestEvent` and `CouncilClientEvent` (Ready only) are not match-scoped and connect directly.

**Server to client.** `MatchState.Send(remote, player?, kind, payload)` adds the generation. The client uses `MatchIntent.ConnectPush`, which ignores older generations and, on a new one, runs `OnChanged` listeners synchronously so old presentation is cleared before the first new snapshot. Kinds are `State` (JSON), `Notice`, and actor-only results such as `BattleResult`, `CommitResult`, `RecruitResult`, `PermissionResult`, `Setup`, `ReplayStatus`, `MatchReset`, `Move`, `Lobby`, `Invite`.

**Who receives what.** Public state (territory, hierarchy, travel, buildings, victory) goes to everyone. Private state (own gold, own troops, own permissions, a lord's detail for its direct liege, an offer for its two players, a voter's own vote) uses `FireClient` to that player only. Player chat goes only through `TextChatService` channels that `CommunicationsService` manages.

## The 3D campaign map

Presentation only, built on each client from map data. Where the player can see comes from `MapFog`; what is out of view was never sent.

| Step | Module | Notes |
| --- | --- | --- |
| Shape | `MapLandShape` | Heights, coast, province cells, scenery and building spots, ship lanes. Deterministic, so every client agrees. 2 studs per map unit, far from the world origin. `ToWorld`/`ToMap`, `ProvinceAt`, `ModelTurn` |
| Tracks | `MapTracks` | A bent track for every leg `TravelPath` allows. The server times trips on straight lines; a rider is the same share of the way along the track |
| Ground | `MapLand` | Terrain, sea, scenery from `MapScenery`. Terrain material slots 23–58 are province colors (so at most 36 provinces), 59–61 bare land in the fog, 62 sand, 63 tracks |
| View | `MapViewLand` / `MapViewFlat` | Same functions, so nothing else asks which is showing |
| Camera | `MapLandCamera` | Aims at the middle of the map window even when a panel covers part of the screen |
| Marks | `MapLandMarks` | Borders, selection, battles (from actor-scoped Military results only) |
| Riders | `MapRiders` | From public travel state and `TravelPath.At`; holds each piece's joint. Updates just before the camera |
| Armies | `MapArmies` | Companies follow the trail their front has walked. A full version close up (on a phone, the 4 nearest armies at most) and a simple one farther out. Far armies move every 2nd or 3rd frame, in turns; your own never waits |
| Buildings | `MapSettlements` + `SettlementLooks` | From public building state. Hidden when `MapBuildingMarkers` shows icons |
| Crests | `MapRulerCrests` | Updates just after the camera; asks the view's `RiderHead` where to float |
| Sky | `MapSky` | Light, haze, water; future weather and time of day belong here |

- **Kits** are made in Blender by script (source outside this repository), uploaded as assets owned by the group, and inserted into `ReplicatedStorage` by hand. IDs are in [What lives only in Studio](#what-lives-only-in-studio); the code finds the folders by name.
- Roblox's importer turns models half a circle. Place any model that has a front with `MapLandShape.ModelTurn`.
- **Fallback:** a match opens on the flat map while the land is built (work is spread over frames). If `MapScenery` is missing or the build fails, the flat map stays. Without `MapRiders` rulers show as crests only; without `MapArmies` a sent army shows as one rider and a led army as its ruler alone; without `MapSettlements` buildings show as icons only. The workspace attribute `FlatMap` (admin command `flatmap`) switches every client.
- **Weak devices:** Roblox draws only about 500 studs at graphics level 1. When far land would be missing, `MapViewLand` points the camera at a copy a ninth of the size, close by. The workspace attribute `SmallMapCopy` set to false (admin command `smallmap off`) turns it off; without the attribute it is on. New things drawn on the map must go through `MapStage`, or they won't show on the copy.
- **Rooms:** `RoomService` (server) builds a room far from the map, puts players in and out and hides their Roblox avatars; it knows nothing about waiting or winning. `WarRoomService` uses it for the waiting room: people with a place in the match are inside while the match is waiting, and again from 3 seconds after it ends. The workspace attribute `WarRoom` set to false brings the old waiting screen back; `WarRoomBots` (Studio only) adds up to 15 walking stand-ins.
- The camera turns, so nothing may assume north is up. A new map gets land, tracks and lanes from its own data; nothing names a province.

## A new map

Cody's rule (2026-12-24): everything must work on any map. Code asks `MapCatalog.Current()`, never a map by name, and measures in shares of `provinceSize`, never in the Vale's units.

**How a map is chosen.** The host picks it in the waiting room. `TerritoryMapService.ChooseMap` checks it and writes its ID to `ReplicatedStorage.MapId`; that happens only while the match is waiting or resetting. The server's services listen to `TerritoryMapService.OnMapChosen`. Screens listen to `MapCatalog.OnChanged`: `TerritoryMapController` clears the old map (`MapScope`) and builds the new one behind the cover.

**What a new map needs.** One module in `ReplicatedStorage/Shared/Config`, shaped like `ValePrototypeMap` and wrapped in `MapSetup.Finish`, and one line in `MapCatalog`'s list. It then shows up in the settings by itself.

| Give | Rules |
| --- | --- |
| `mapId`, `displayName` | The ID never changes once published |
| `territories` | At most 39 today ([plan for more](superpowers/specs/2026-12-24-bigger-maps-plan.md)). The number also sets the player limit: 1 for every 2 provinces, at most 16. Each has `id`, `displayName`, `island`, `terrain` (Plain, Forest or Mountain), `baseGoldIncome` and `polygon` |
| Shapes | Neighbors use **exactly the same points** along their shared edge. An edge nobody shares becomes a coast |
| Size | Provinces about as large as the Vale's (100 map units across), so rides take about as long |
| Islands | Any number, any distance. An island is reached only if one of its coasts has a straight line over open water to another |
| `regions` | Two provinces or more each |
| `victory` | `territoryControlPercent`, the share of land that wins |
| `titleRequirements` | Only if the normal land needed for each title doesn't fit. Each title needs more than the one before |
| `unclaimedDefenders` | Militia, as in `ValePrototypeMap`; one province can have its own |

**Worked out for you:** neighbors, coasts, sea, sea routes, province size, land, mountains, trees, roads, building places, corner map, wall map, weak-phone copy, camera and draw distances.

**Check on a new map:** starting land for a full match, one attack by land and one by sea, a building on the smallest province, every region, the corner map, the weak-phone copy, winning, and changing from and to it. The steps are in [TESTING.md](TESTING.md#the-test-map).

## Input and devices

- Map camera keys use the Input Action System: `MapLandCamera` creates an `InputContext` with `InputAction`s `Move`, `Turn` and `FollowRuler`, and disables the context while a screen covers the map or a text box has focus.
- Pointer and touch on the map belong to `TerritoryMapController`: one finger selects or drags, two fingers go to the view's `Pinch`, wheel zooms, right-drag turns.
- `PresentationBindings` holds the project's other keys (People, Chat, You, answers). New keys go there, not into a controller. Player remapping is not built.
- `DeviceController.IsSmall()` is about room, `UsesTouch()` (Roblox `PreferredInput`) about button size, keys and tips. Never limit input by either: fingers, mouse and keyboard work on every layout.
- Roblox's touch walking controls are off (`GuiService.TouchControlsEnabled = false`). The device choice travels with teleport settings and is forgotten on leaving the game. Consoles are not offered.

## GUI rules

Details and tokens are in [GUI.md](GUI.md). The architectural rules:

1. **Server authority.** A controller never treats a click or its own state as truth. It asks; the server answers.
2. **Ordinary UI shows only public or player-relevant information.** For each new piece of state decide: public by design, relevant to the local player or realm, or admin/debug only. Do not render a full server snapshot. Other rulers' gold, troops, loyalty numbers, council scores and battle rolls never reach ordinary UI or remotes. Admin inspection is exempt.
3. **One interface.** Extend `HierarchyPrototypeGui`; the map is the main workspace and systems open as drawers over it. `StrategyPresentationController` owns layout and navigation; feature controllers own their content.
4. **Theme.** Use `PrototypeGuiTheme` tokens and helpers and `PanelWidgets` rows. `GameSettingsController` reapplies them when settings change; register new roots with it.
5. **Click-through.** The map is the lowest input layer. Any visible interactive surface above it must stop the map reacting. `TerritoryMapController` checks the GUI under the pointer on pointer events: set the attribute `BlocksMapInput = true` on anything interactive (or use `ContextTransitions`, which sets it; `MapInputThroughBackground = true` opts a panel's empty space out). Do not rely on ZIndex. Do not block the whole screen when only part is covered. Result toasts, crests and building markers pass input through.
6. Priority overlays (fealty and diplomacy offers) stay actionable over any drawer.

## Admin and moderation

- **Kohl's Admin** is the command UI and rank system only. Its source is never edited; auto-update is off and project addons are checked only against 0.17.0. Gameplay services never `require` Kohl.
- **`AdminBridge`** is the only route for admin changes: Kohl command → `AdminKohlAddon` → `AdminBridge.Execute(userId, op, ...)` → the owning service's normal API. It rechecks `AdminConfig.IsGameTester` every time. Client attributes such as `_GameTesterAuthorized` only admit UI.
- **No client remote invokes an admin mutation.** `AdminFeedbackEvent` is display only.
- **`AdminDebug`**: `ServerScriptService.AdminDebug.Invoke(op, ...)` runs bridge operations from Studio without a UserId. Several services keep a `*Debug` folder (`MilitaryDebug`, `WarfareDebug`, `EconomyDebug`, `DiplomacyDebug`, `CommunicationsDebug`, `TitleProgressionDebug`, `TerritoryMapDebug`, `PoliticalHierarchyDebug`) with `Invoke` and `LastSnapshot`. Hidden state is tested through these, never by exposing it to ordinary UI.
- **Three levels:** GameTester (listed UserIds or Kohl superadmin rank; game-state commands), staff (Kohl mod rank and up; moderation and the Servers tab), and `CanConfigureGame` (owner only; presentation settings).
- **`ModerationService`** owns reports and warnings in `ModerationStore`, through Kohl's existing transport and `AdminBridge.ExecuteModeration`. It is independent of rulers, elimination and match resets.
- **Project addons** live in `Services` and are copied into Kohl's `Addons` by `AdminService`: `AdminKohlAddon`, `AdminKohlThemeClient`, `GamePresentationKohlClient`, `CurrentServerKohlClient`, `ModerationKohlAddon`. `AdminCommandPolicy` denies vendor character and world commands by explicit name; re-audit it after any vendor update. The client addons must also be copied into Kohl's client folder, which `AdminService` does itself: before 2026-12-24 some were skipped, so the game settings pages, our look and the VIP guard could be missing.
- **Staff screens** ask `ModerationController.IsStaff()`. That only decides what shows; the server checks every request. Kohl's own button is the way in.

## Checks and commands

There is no build, lint or test runner in the repository.

| Check | Command or method |
| --- | --- |
| Compile one file | `tmp/admin-audit/luau/luau-compile.exe --null <file>`. Syntax only; not type analysis. `tmp/` is ignored by Git, so the binary exists only on the Director's PC |
| Working tree | `git status --short`, `git diff`, `git diff --check` |
| Studio and disk match | Compare each changed source in Studio with its disk file after stopping Play |
| Behavior | Studio Play (Solo); Local Server with several clients for multiplayer; read server and client Output |
| Hidden state | `AdminDebug.Invoke` and the `*Debug` folders |
| Fixtures | Files under `docs/verification` are not a suite. Read each one's environment and side effects; never wire one into a bootstrap |

Compiling proves nothing about behavior, Solo proves nothing about multiplayer, and Studio proves nothing about the published game. [TESTING.md](TESTING.md) says how to report each.

## Contracts not to break

1. Only the server changes game state, and only the owning service changes its own data. Land moves only through `TerritoryMapService.SetOwner`; gold only through `EconomyService`; troops only through `MilitaryService`; the match ends only in `VictoryService`.
2. Every match mutation remote connects through `MatchState.ConnectIntent`, and every push goes through `MatchState.Send`. Clients use `MatchIntent`.
3. A service that holds match state has `ResetMatch` and is listed in `MatchReplayService`'s reset (and publish) order. The reset must not yield. `Start` never reruns.
4. `IsEnded()` is true in the waiting room and `GetFinal()` is nil there. Check both where a result is read.
5. Match code counts `MatchState.GetConnectedPlayers()`, not `Players:GetPlayers()`. Only `MatchDoorService` admits.
6. Server IDs (`ServerRole.MatchId`, private IDs, whole directory rows) never reach a client or a log. Only `ServerMoves` teleports; only `MatchDirectory` touches the match maps.
7. Private numbers stay private: troops, gold, loyalty, council scores, `ExpectedDefense`, battle rolls. Use `FireClient` for actor state.
8. Player-typed text travels only through `TextChatService`. Never put it in a project remote.
9. Admin changes go through `AdminBridge`. No client admin-mutation remote. Never edit Kohl's source.
10. Shared rules have one home (`PoliticalDomain.Peace`/`AllyOf`, `LandLimit`, `MapRegions`, `MilitaryCombat.MinimumDefenders`, `RulerTravelService.MustGo`, `MatchClock`, `MatchListPolicy`). Call it from server and client; do not copy it.
11. AI rulers and lords act only through the calls players use. `PoliticalDomain.Signature` leaves lords out so appointing one never voids wars or offers.
12. Arrival repeats every check: `RulerTravelService.March` actions revalidate when the ruler gets there.
13. Keep `Bootstrap.local.luau` named as it is, and keep both bootstraps thin.
14. Anything interactive over the map sets `BlocksMapInput`.
15. The 3D map is presentation. No rule, price or trip time may depend on it, and it must fall back to the flat map when a kit is missing.
