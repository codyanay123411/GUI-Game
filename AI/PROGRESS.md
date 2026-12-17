# Progress

## Staff can join any server — 2026-12-17

The Director hit "Attempted to teleport to a place that is restricted (773)" from the admin panel's Servers tab, and asked that staff always get in, even into a full server. Changed: `StaffServerService`, `StaffServerPolicy`, `MatchDoorService`, `ModerationService`, `ModerationController`, `CurrentServerKohlClient`, `AdminKohlAddon` (command descriptions).

- **Cause:** the installed Kohl's Admin lists matches beside lobbies, all named "Oathbound Realms", and joins every one by instance ID. Roblox refuses that for a match, which is a reserved server. Read from the installed source; the failure itself was not reproduced, because Studio can't make that move.
- **Fix:** the Join button now asks `StaffServerService`, which opens a match by its private ID. Kohl's own join no longer fires from the list. Rows say Lobby or Match, and waiting, playing or ended.
- **Match rules don't stop staff:** full, friends only, invite only, already started and removed by the host. A staff member comes in above the match's player limit, so nobody loses a place.
- **A server at Roblox's own limit (60):** it disconnects the last player to arrive who isn't staff, with a message, then lets the staff member in. A match never reaches 60, so in practice this is a full lobby.
- **Agent's calls:** "staff" is everyone who can already use the Servers tab, moderators included. Staff joining a running match get land like any late joiner. Player-bought private servers are tried by their private ID.
- **Automatically tested:** sources compile; Studio and disk match; in Studio, pure checks of the route for each kind of server and of who gives up a place.
- **Studio tested (Solo):** the real service with Studio's block lifted and the move recorded instead of made: a match by private ID with a staff ticket, a lobby by instance ID, a private server, a closed server, a non-staff request, requests too close together, no private IDs in the list, a full server that never answers, and one that frees a place. In the panel: the row labels, and a press on Join reaching the service and not Kohl's remote.
- **Multiplayer tested (three Studio clients):** in an invite-only match, the host and the staff member were let in and a stranger was not; with room left nobody was disconnected; at the limit the last non-staff player was, and the staff member stayed.
- **Not tested:** any real move between servers, the message between two real servers, Roblox's answer for a private server, the published game.
- **Director acceptance:** not yet.
- **Next:** the Director saves, publishes when ready, and joins a match from the Servers tab.

## Phone layout and touch — 2026-12-16

Asked for by the Director after seeing a friend's phone: the interface covered most of the map. Presentation and input only; no balance effect. New: `DeviceController`. Changed: `StrategyPresentationController`, `TerritoryMapController`, `MapLandCamera`, `MapViewLand`, `MapViewFlat`, `MapContextController`, `ContextRadialController`, `CommitmentBar`, `CommunicationsController`, `RealmOverviewController`, `MapAttentionController`, `Bootstrap`.

- **Device card:** asks "What are you playing on?" on joining: Phone, Tablet or Computer, with a guess in gold. The choice is stored with Roblox's teleport settings, which are meant to carry it between the lobby and matches, and is forgotten on leaving the game. The Device tab reopens the card during a match.
- **Phone layout:** the map fills the screen. The numbers are one line beside Roblox's buttons, one Menu button holds the tabs and the map key, and it turns into Close while a panel is open. Landscape only.
- **Touch, on every layout:** one finger selects or drags, two fingers zoom and turn, troop sliders follow a finger, and a Find me button does what V does. Before this, the map and the sliders answered only to a mouse.
- **Phone with mouse and keyboard (Director's question):** needs no setting. The choice changes only the layout; every kind of input always works, and the tips follow what the player is using.
- **Roblox's walking controls are off.** Visiting a province should turn them back on.
- **Agent's calls:** Tablet keeps the computer layout with touch tips; consoles are not offered.
- **Automatically tested:** sources compile; Studio and disk match; two-finger zoom and turn keeps the land within about 3 pixels of each finger, inside the zoom limits.
- **Studio tested (Solo), simulated iPhone 17 Pro and iPhone 7:** the card and its guess; waiting room, start, map tap and drag, menu, Realm, Messages, Players, Build, Recruit and its slider by touch; a notice, two offers at once and the match result; largest text and scale with 0.8 opacity; lobby. The message box stays above a pretend on-screen keyboard. At 1280x720: the computer layout as before, and the phone layout with mouse, wheel and WASD. No errors of ours.
- **Not tested:** real phones and tablets, real two-finger touches, a phone's real keyboard, the choice surviving a real move between servers. Studio's window was hidden, so the 3D land was not seen behind the new layout.
- **Director acceptance:** not yet.
- **Next:** try it on a real phone, which needs the Director to save or publish.

## Lobby, third step: Play and invites — 2026-12-16

[Design](../docs/superpowers/specs/2026-12-16-lobby-design.md). Everything in step 3 is built except the check on the published game. Changed: `LobbyService`, `MatchDirectory`, `MatchListPolicy`, `MatchDoorService`, `MatchSetupService`, `MatchSettingsConfig`, `LobbyController`, `WaitingRoomController`, `StrategyPresentationController`.

- **Play** joins the fullest waiting match open to anyone, or else one still in its first third, or else opens a new one. Two people pressing it at the same moment end up in the same new match.
- **Matches without a host** start when everyone is ready, or 45 seconds after a second player arrives. Alone, you start when you like. Play again works the same way. The list calls them "Open match".
- **Invites:** a button in the waiting room opens Roblox's own invite window. A friend who accepts goes straight to that match. "Invite only" matches never show in the list.
- **Agent's calls:** with "Friends" or "Invite only", only the host can invite. For a match with no time limit, Play counts the first 10 minutes as early. Someone removed from a match isn't shown it again on that visit to the lobby. If one of two players leaves, the other's Ready is cleared.
- **Automatically tested:** sources compile; Studio and disk match; in Studio, pure checks of which match Play picks and who is refused.
- **Studio tested (Solo):** Play opening a match and arriving in it; starting alone with 3 AI rulers; Play joining a listed match; following a good, an ended and an oversized invitation; two claims on a new match leading to the same one; largest text and scale with 0.8 opacity; phone-sized screen. No errors of ours.
- **Multiplayer tested (four Studio clients):** countdown, ready and not ready; nobody having host powers; a player leaving and returning; both ready; Play again, then the full countdown starting a match; invite only, with a guest's invite refused, an uninvited player turned away and an invited one let in. Arrivals were held, leaving was simulated, and the trips back were recorded rather than made.
- **Not tested:** a whole round trip between servers (the copy saved on Roblox doesn't have the lobby yet), Roblox's invite window itself and a real invitation, the published game, real phones, 16 players.
- **Director acceptance:** not yet.
- **Next:** the Director saves with Ctrl+S for a round trip in Studio; the published check needs the Director's request to publish.

## Lobby, second step: the lobby itself — 2026-12-16

[Design](../docs/superpowers/specs/2026-12-16-lobby-design.md). A public server is now the lobby: host a match, join one from the list, or return to the one you left. Each match is its own reserved server of the same place. New: `ServerRole`, `ServerMoves`, `MatchDirectory`, `MatchListPolicy`, `MatchDoorService`, `LobbyService`, `LobbyController`. Changed: `MatchState` (who has a place in the match), `MatchSetupService`, `MatchReplayService`, hierarchy, communications, staff servers, `PanelWidgets`, `WaitingRoomController`, `VictoryController`, `StrategyPresentationController`.

- **New settings:** player limit (4, 8, 12, 16), who can join (anyone, friends), join after the start. The host can also remove someone while waiting.
- **Ways back:** a Lobby button in the waiting room, on the result card and in the side menu (two presses during a match).
- **The match decides who comes in,** whatever the lobby said: full, friends only, already started or removed. Anyone refused goes back to the lobby with the reason.
- **Different from the design:** a lobby server starts every service but never leaves the waiting phase, instead of starting a chosen few. Nobody there has a place in a match, so there are no rulers, chat or votes.
- **Agent's calls:** matches made with `;newserver` are open to friends only, plus the people named in the command. Staff joining a match follow the same door rules as everyone.
- **Automatically tested:** sources compile; Studio and disk match.
- **Studio tested (Solo), real MemoryStore:** the list with waiting and running matches; full, ended, closed and friends-only ones hidden, and refused when asked for directly; a missing match, a broken row and junk requests; Return to match; hosting with "Friends", and the choice arriving in the match; the match listing itself and changing to running; match requests and `;restartmap` doing nothing in the lobby; largest text; phone-sized lobby, waiting room and result card. No errors of ours.
- **Multiplayer tested (six Studio clients):** one host; a guest's requests refused; a full match, friends only, an invited guest, removal, and arriving after the start; turned-away people have no ruler and can't chat; the host leaving; a move that fails, with its message. Arrivals were held and the trips back recorded rather than made, so each case could be set up.
- **Moves between servers:** both directions were made for real in Studio, but Studio opens the copy last saved to Roblox, which didn't have the lobby yet. Arriving was tested separately. A whole round trip on this code has not been seen.
- **Not tested:** the published game, real friends, Roblox private servers, real phones, 16 players, a move that times out, and unreadable storage.
- **Director acceptance:** not yet.
- **Next:** the Director saves with Ctrl+S, then a full round trip in Studio. Step 3 (Play, matches without a host, invites, published check) on the Director's go.

## Lobby, first step: waiting room, settings and the timed ending — 2026-12-16

[Design](../docs/superpowers/specs/2026-12-16-lobby-design.md), approved by the Director. A server now opens in a waiting room. The host picks the settings and starts the match. After a match, Play again leads back there. New: `MatchSettingsConfig`, `MatchClock`, `MatchSettings`, `MatchSetupService`, `WaitingRoomController`. Changed: `MatchState`, `MatchReplayService`, `VictoryService`, `Domination`, hierarchy, council, AI rulers, communications, admin, and the map, victory and top bar screens.

- **Settings now:** length (30 minutes, 1 hour, no limit) and AI rulers (none, 3, 6). The map shows as one choice until there are more.
- **Waits for the lobby (steps 2 and 3):** number of players, who can join, joining after the start, removing someone, and starting without a host. Until then the first person in is the host, and the one who waited longest takes over.
- **Timed ending:** winning takes 23, then 20, 16, 13, 10 and 8 of 32 provinces at 20, 22, 24, 26 and 28 minutes of 30, and at the same fractions of an hour. The top bar counts down, and everyone is warned two minutes before each drop. A tie plays on. An AI ruler can't win. No limit stays at 23.
- **Others:** `;restartmap` skips the waiting room and keeps the settings. An emptied server returns to the waiting room with the normal settings. `;matchtime <minutes>` (GameTesters) jumps the match clock.
- **Also changed:** every match, not only the first, opens the camera on your ruler; the sea reaches further, because the waiting room views the map from further back.
- **Balance, simulated (200 matches per row, 2 to 16 players, 0/3/6 AI rulers):** 30-minute matches end in time 91 to 100% of the time, usually at 21 to 26 minutes; 1-hour matches 97 to 100%; with no limit 13 to 67% are over by 30 minutes.
- **Automatically tested:** sources compile; Studio and disk match; in Studio, pure checks of every drop for both timed lengths, no limit, a tie, the bigger realm, and an AI realm with all the land.
- **Studio tested (Solo):** waiting room with no rulers; choosing and starting; 0, 3 and 6 AI rulers; warning, drop and win at a drop; result card; Play again; a second match; `;restartmap` through the admin bridge; `;matchtime` typed in the admin bar; emptied server; messages from an old match ignored; largest text and scale with 0.8 opacity; phone-sized screen. No errors of ours.
- **Multiplayer tested (three Studio clients):** host and guest screens; a guest's and any invalid settings refused; shared chat; one start from a double press; a tie running into overtime and won by one more province; one vote not enough, two enough; the host leaving, and the new host starting; two players joining after the start.
- **Not tested:** real accounts, pre-roll ads, real phones, 16 players, a full match at normal speed. The 3D view at the largest text was not seen, because Studio was minimized.
- **Director acceptance:** not yet.
- **Next:** step 2, the lobby itself, on the Director's go.

## Horses, ship lanes and log search — 2026-12-16

The Director's screenshots showed horses put together wrong, and asked for log search to follow the normal log colors. Changed: `MapLandShape` (`ModelTurn`, `Lane`), `MapTracks` (`Trim`), `MapRiders`, `MapSettlements`, `ObserverLog`. Look only; no rule, price or trip time changed.

- **Horses, cause:** Roblox's importer turned every Blender model half a circle around its own middle. Each horse piece was in the right place facing backward, so nothing met. The earlier riders and buildings checks missed this. Every piece with a front is now turned back. All 60 models in the three kits were measured against their Blender files; every one lopsided enough to tell shows the same turn.
- **Buildings:** they had the same fault. Gates, doors, the church and the windmill's sails now face front. Mountains and trees stand at random turns, so they needed nothing.
- **Ships, found while checking:** a straight crossing scraped coasts, 393 mid-sea spots on this map. Ships now follow lanes clear of land, worked out while the ruler rides to the shore, and set out a little off the beach. Any map gets this from its own data.
- **Log search:** results look like ordinary rows, with the same colors, and the searched words underlined. This uses the existing hook around Kohl's `RenderItem`; no vendor file changed. Words found only in the hidden date or chat tag are matched but not underlined.
- **Automatically tested:** sources compile; Studio and disk match.
- **Studio tested (Solo):** a rider standing and galloping, seen close from both sides; farm, town, castle and Capital at level 5; all 60 lanes on this map, with nothing touched mid-crossing and only the beach at each landing (lanes average the same length as before, 12% longer at most); one crossing followed for 790 frames, never over land; log search with five searches, including `<`, `&`, a staff name, an ordinary name and observed chat. No errors of ours.
- **Not tested:** lanes with several clients or on other maps, AI lords' figures up close, damaged buildings up close, phones, real accounts.
- **Director acceptance:** not yet.

## Clear roads on every map — 2026-12-16

The Director reported mountains and trees in the way of riders, and asked for a fix that holds for future maps. Every way a ruler can ride now has a real track that goes around mountains and buildings, and riders follow it. Look only: the server still times each trip along a straight line, and a rider is the same share of the way along the track, so no trip, price or rule changed. New: `MapTracks`. Changed: `MapLandShape`, `MapRiders`, `MapViewLand`, `MapLand` (lighter tracks).

- **Before, measured on this map:** 36 of 74 tracks between provinces ran through a mountain, as did 14 of 62 rides to the shore, and 287 trees and rocks stood on the shore rides.
- **How:** tracks bend around a mountain when the way around is short; otherwise the mountain shrinks or goes, and smaller ones fill the range in beside the track. Trees and rocks keep clear. Buildings leave room for the ways to neighbors and the shore. Nothing names a province, so a new map gets this from its own data.
- **Cost:** tracks average 13% longer than straight, so riders look slightly faster. One short ride to the shore in Lowmarsh is 2.8 times longer and looks fast.
- **Automatically tested:** sources compile; Studio and disk match; no track touches a mountain, tree or rock on seven maps: this one, all mountains, 30% smaller, turned and 40% larger, and three invented ones. On the smaller map a few tracks graze a building's edge. Land takes about 2.7 s of work to build, up from 0.8 s, spread over frames.
- **Studio tested (Solo):** 7,921 spots along the tracks checked against the real models with every building standing: nothing in the way. Rides, turning around mid-trip, a charge into battle, the ride home and a sea trip stayed clear. No errors of ours.
- **Multiplayer tested (three Studio clients):** identical land and tracks on every screen; three riders within half a map unit of each other mid-ride.
- **Not tested:** phones, weak PCs, real accounts.
- **Director acceptance:** not yet. Day, night and seasons wait, by the Director's choice.

## Players start apart — 2026-12-16

The Director chose "Start them apart". A new ruler gets a random free province with nobody next door. When none is left, they get the one with the fewest neighbors, and beside AI rulers before players, because a player's realm next door blocks a Capital for the whole match. Players and AI rulers now share one rule, `TerritoryMapService.PickStart`; `AIRulerService` uses it.

- **Measured on the real map (4,000 simulated matches each, three AI rulers):**

| Players | Matches where someone started unable to build a Capital, before | After | Free provinces next to each player, before | After |
| --- | --- | --- | --- | --- |
| 2 | 14% | 0% | 4.49 | 4.58 |
| 3 | 41% | 0% | 4.31 | 4.52 |
| 6 | 95% | 0% | 3.86 | 4.29 |
| 8 | 100% | 10% | 3.50 | 3.91 |
| 12 | 100% | 100% | 2.71 | 3.20 |

- **Balance:** early growth barely changes in small matches. From about 10 players this map has no room to keep everyone apart.
- **Automatically tested:** both sources compile; Studio and disk match.
- **Studio tested (Solo):** player and three AI rulers start apart; no errors.
- **Multiplayer tested (three Studio clients):** joining and 25 match restarts, nobody touching and every player allowed a Capital each time, over 31 different starting provinces. Crowded map: the spot beside an AI ruler was chosen over the one beside a player 50 of 50 times. Full map: no start, as before.
- **Not tested:** real accounts, joining late into a busy match.
- **Director acceptance:** not yet.

## 3D map, third step: towns and castles built — 2026-12-16

[Design](../docs/superpowers/specs/2026-12-16-towns-and-castles-design.md). Farms, Towns, Castles and Capitals stand on the 3D map at their real level. Look only, apart from one fix below; no balance effect. New: `MapSettlements`, `SettlementLooks`. Changed: `MapLandShape` (clear building spots, so some trees and mountains moved again), `MapLand` (bare earth around buildings), `MapViewLand`, `MapBuildingMarkers`, `TerritoryMapController`, `BuildingService` (the fix).

- **Models:** 37 Blender pieces, uploaded with the Director's approval as "Map Settlement Kit" (122233322223169), owned by the group.
- **Shown:** levels 1 to 5, banners in the holder's color, burnt roofs and smoke when damaged, broken walls for a ruin, a windmill that turns. A new level rises out of the ground in about a second.
- **Far out and on the flat map:** the icons, as before. Provinces now switch between dots and level numbers together.
- **Fixed, older than this step:** a Capital that was captured and damaged at once left hidden damage in its ruin, so no one could build a Capital there again. The damage now goes with the Capital.
- **Automatically tested:** all eight sources compile; Studio and disk match; all four buildings fit at full size in all 32 provinces, with none in the sea.
- **Studio tested (Solo):** every kind bought from level 1 to 5 through the real purchase path; damage, smoke, repair, a ruin, land losing its owner, hovering and clicking a building, zooming out to icons, `flatmap` both ways, match restart, smoke off with Animations off, 1.1 text and UI scale with 0.8 opacity. All 32 provinces full (1,280 pieces): 60 frames a second on the Director's PC, worst frame 29 ms, with one 117 ms hitch when all 128 buildings appeared at once. No errors of ours.
- **Multiplayer tested (three Studio clients):** same buildings, places, banner colors, damage and ruin on every screen while buildings were bought, a Capital moved, a province was captured, and a Capital was rebuilt on the ruin.
- **Not tested:** phones, weak PCs, real accounts, a battle beside buildings, land bought or given through its own menu (the change of owner was tested directly).
- **Found while testing:** players could start side by side and lose the right to a Capital. Changed the same day, above.
- **Director acceptance:** not yet.
- **Next:** the Director plays with it. Steps 4 (day, night, seasons) and 5 (visiting) need their own designs and approval.

## 3D map, second step: riders and ships built — 2026-12-16

[Design](../docs/superpowers/specs/2026-12-16-riders-design.md). Every ruler is now a rider on the 3D map, and a ship at sea. Look only: the server, trips, times and rules are unchanged, so there is no balance effect. New: `MapRiders`. Changed: `MapViewLand`, `MapRulerCrests`, `TerritoryMapController`, `MapLandMarks` (its simple ship is gone), `MapLandShape` (a clear standing spot in each province, so some trees and mountains moved).

- **Models:** 14 Blender pieces, uploaded with the Director's approval as "Map Rider Kit" (114157989438918), owned by the group.
- **Riding:** gallops along the trip at the real speed and leans with the hills. Only the few steps beside the province's name are added.
- **Standing:** rulers in one province stand side by side. AI lords are slightly smaller and have no cloak.
- **Sea:** every sea trip shows the ship in the ruler's color; an attack by sea shows one ship.
- **Battles:** the attacker stands on the side they rode in from and faces whoever is there defending. They face off at the province's standing spot; they do not follow the moving battle line.
- **Crests:** float above the rider with the seconds left beside them, and line up above the province's name if they would cover it. From far out, and on the flat map, only crests show, as before.
- **Automatically tested:** all six sources compile; Studio and disk match.
- **Studio tested (Solo, made-up rulers):** riding, turning around mid-trip, standing pairs, a battle with its defender present, an attack by sea from launch to landing, zooming to the whole map, a ruler removed, a province lost, match restart, `flatmap` both ways, Animations off, 1.1 text and UI scale with 0.8 opacity, clicking a crest. Speed stays near 50 studs a second, with a brief 65 when setting out. 19 riders moving at once: 60 frames a second on the Director's PC, worst frame 37 ms. No errors of ours.
- **Multiplayer tested (three Studio clients):** riders stood, rode and faced off within one stud of each other on every screen; one left and their rider went.
- **Not tested:** phones, weak PCs, real accounts, a peaceful sea trip, a lost attack's ride home, several allies in one battle.
- **Director acceptance:** not yet.
- **Next:** the Director plays with it. Step 3, towns and castles, is above.

## 3D map, first step: built — 2026-12-16

[Design](../docs/superpowers/specs/2026-12-16-3d-map-design.md). The map is now 3D land modeled on Bannerlord's campaign map. Look and behavior only; no rule, price, distance or balance changed. New: `MapLandShape`, `MapLand`, `MapLandCamera`, `MapLandMarks`, `MapSky`, `MapViewLand`, `MapViewFlat`. Changed: `TerritoryMapController`, `StrategyPresentationController` (key text), and the three admin files for `flatmap`.

- **Land:** hills, beaches, sea, tracks and 7,140 trees, rocks and mountains, made on each player's device from the map data. Nine Blender models, uploaded with the Director's approval as "Map Scenery Kit" (128974190890850), owned by the group.
- **Camera:** drag or WASD moves, scroll zooms, Q/E or right-drag turns, V follows your ruler, Recenter shows everything north up. A match opens on your ruler.
- **Color:** natural land up close, realm colors from high up. Borders are strong between realms, lighter between liege and vassal, faint inside one ruler's land. Names sit on a dark plate.
- **Old map:** the admin command `flatmap [on|off]` switches everyone in the server. A match also starts on the flat map while the land is built, and stays there if the models are missing.
- **Fixed while testing:** black blocks from mountain shadows at full zoom-out (mountains no longer cast any), square patches on the sea (sky light only reached part of it), names unreadable on their own color, border lines half buried.
- **Automatically tested:** all 12 sources compile; Studio and disk match; 160 of 160 spots across the 32 provinces pick the right one with the whole map in view.
- **Studio tested (Solo, made-up rulers):** move, drag, zoom, turn, follow and Recenter; province menu, also while turned; riding; a won and a failed attack; a ship crossing; alerts, crests and building marks; a panel beside the map; match restart; `flatmap` both ways; 1.1 text and UI scale with 0.8 opacity; typing in a text box doesn't move the map. 60 frames a second on the Director's PC. No errors of ours.
- **Multiplayer tested (three Studio clients):** each built the same land in about 11 seconds with all three building at once, and switched to the flat map and back.
- **Not tested:** phones, touch and gamepad controls, weak PCs, real accounts. Ships are simple shapes until their own model is made.
- **Director acceptance:** not yet. Game Design still describes a 2D map; its lines change when this is accepted.
- **Next:** step 2, riders, is built; see above.

## Second GUI polish, step 4: map marks — 2026-12-16

The Director had the green "+" attack marks removed as redundant: players learn what they can attack by clicking around. Presentation only; what can be attacked hasn't changed. Changed: `TerritoryMapController`, `MapRulerCrests`.

- **Map:** the "+" marks and "Can attack" in the map key are gone, and so is the check of all 32 provinces every second that drew them. Crests stay centered over the name, or go below it when an alert is there.
- **Recenter** sizes itself to its text, and the map key stops short of it.
- **Studio tested (Solo, made-up rulers):** map and key at normal size and at 1.1 text and UI scale with 0.8 opacity; two crests in one province; a crest beside an offer alert; unclaimed neighboring land still offered Conquer; Recenter clicked after zooming. No errors of ours.
- **Automatically tested:** both sources compile; Studio and disk match.
- **Not tested:** real accounts, phone.
- **Director acceptance:** not yet.
- **Noticed, not changed:** a notice briefly covers part of the map key.
- **Next:** this was the last step of the second GUI polish. Then a small design for the first step of the 3D map, for the Director to approve.

## Second GUI polish, step 3: who's who in Messages and Logs — 2026-12-16

The Director asked for names to carry their territory color and their highest status, like Discord roles, for observed chat in the admin Logs to look the same, and for staff to stand out there by name color alone. Delivery, membership and privacy rules are unchanged. New: `Shared/Util/ChatIdentity` (one formatter for both places). Changed: `CommunicationsPolicy`, `CommunicationsService`, `TerritoryMapService` (`GetColorIndex`), `CommunicationsController`, `ObserverLog`, `CommunicationsConfig`, `RealmColors`.

- **Messages:** the title is in the realm's map color and the name in the ruler's own, so a vassal shows both. One badge follows, the highest of Realm leader, Your liege, Council, Ally, Your vassal. Lines in a row from one person share a name line.
- **Chat names:** "Your council", "Vee's council", "Ally: Vee", "Direct: Bram", each with a dot in that ruler's color. Neighbors to message get the dot and title too.
- **Logs, observed chat:** same colors, with a neutral badge ("Vassal of Vee", never "Your vassal"). The message comes before the badge and account name; hovering a row shows all of it. The green chat name replaces the CHAT tag.
- **Logs, every line:** staff names (Moderator and up) are bold in their Kohl rank's color, everyone else's white. `ObserverLog` wraps Kohl's `RenderItem` while running; no vendor file changed, and if that hook goes missing the lines stay readable, uncolored. While searching, Kohl's own highlight replaces the name color on ordinary lines.
- **Player text** is made safe before it is shown in color: a real native message with `<b>` and `&` appeared as typed. Roblox delivers that text already escaped.
- **Automatically tested:** 22 badge cases; all sources compile; Studio and disk match.
- **Studio tested (Solo):** Messages, neighbor list and Logs viewed with made-up rulers and staff; Messages also at 1.1 text and UI scale with 0.8 opacity; one real message sent and listed once in Logs; hover and search. No errors of ours.
- **Multiplayer tested (three Studio clients, test chat):** each saw the right names, colors and badges in public chat, and council members in the council's. An observer's Logs got the public, council and direct messages with neutral badges; nobody else's did, and nothing from before it was turned on.
- **Not tested:** real accounts, real staff below Game Creator, phone.
- **Director acceptance:** not yet.
- **Next:** (4) map marks: the attack "+" is small and can sit under a crest, and Recenter is tight at the largest text.

## Second GUI polish, step 2: button colors, province panels, council votes — 2026-12-16

The Director asked for gold to mean "you can do this from where you are" and dark to mean you can't, for the province panels to be tidied, and for the council and its votes to be clear in the Realm tab. The council itself stays automatic, the Director's choice. No rules, prices or balance changed. Changed: `ContextActionResolver` (`ready` on each action), `ContextRadialController`, `MapContextController`, `PoliticalHierarchyController`, `PoliticalPermissionsController`, `CouncilVoteService`.

- **Province menu:** every action that works now is gold; Build, Recruit and Appoint lord go dark when you're elsewhere, and Buy land or Give land when something blocks them. A dark one still opens its panel, which says why. Betray stays red.
- **Panels:** label and value rows like the tabs, left-aligned headings, shorter Build cards, red Break buttons, and a province's buildings listed in Info.
- **Realm tab:** who is on your council and your liege's, whether it votes or the ruler decides, and what would change that. An open vote sits at the top with its countdown, who has answered, and Yes and No. The pop-up card stays away while the Realm tab is open.
- **New in what players receive:** council members now see *that* another member voted. What they voted still comes out only at the end.
- **Studio tested (Solo, made-up rulers):** menu on own land here and away; Info, Build, Recruit, Lord, Grant, Buy, War and Diplomacy panels; two real builds by click; Build, Info, Give land and the Realm tab at 1.1 text and UI scale with 0.8 opacity. The vote screens were viewed with made-up vote data, and Yes and No were clicked. No errors of ours.
- **Multiplayer tested (three Studio clients, real vote):** ruling alone, then council rule; a purchase went to a vote, one no and one yes; all three Realm tabs showed the right state at each point, choices stayed hidden until the end, and the land moved. The card showed on the map and not with the Realm tab open.
- **Automatically tested:** all six sources compile; Studio and disk match.
- **Not tested:** real accounts, phone. The sea attack, betrayal and message panels weren't viewed again.
- **Director acceptance:** not yet.
- **Next, one at a time:** (3) Messages: "Allies: Vee ↔ you" and "Council: your own name" read oddly; (4) map marks: the attack "+" is small and can sit under a crest, and Recenter is tight at the largest text.

## Second GUI polish, step 1: province menu — 2026-12-16

The Director asked for one last GUI polish before the 3D map. All main screens were looked over together in one busy match; the province menu goes first because it is opened most. Presentation only. Changed: `ContextRadialController`, `ContextActionResolver` (wording and button order; what is offered didn't change).

- **Menu:** one gold button for the main action, first; Betray is red; the rest are plain and Info is last. The heading names who holds the land.
- **Caption under the map:** no longer repeats what the menu shows. On your liege's land it no longer says you may not start wars.
- **Studio tested (Solo, made-up rulers):** own land here, away and on the way; ally, rival, another ruler's vassal, liege, betrayal and out-of-reach land were viewed, "Go here" clicked, and a 20-letter name and a trip viewed at 1.1 text and UI scale. No errors of ours.
- **Automatically tested:** both sources compile; Studio and disk match.
- **Not tested:** real accounts, phone. The battle button and a vassal's land weren't viewed in the new menu.
- **Director acceptance:** not yet.
- **Next, one at a time:** (2) the panels behind the menu: Info, Build, Diplomacy and the rest, where every button is gold, including Break Alliance, and headings are centered unlike the tabs; (3) Messages: "Allies: Vee ↔ you" and "Council: your own name" read oddly; (4) map marks: the attack "+" is small and can sit under a crest, and Recenter is tight at the largest text.

## New direction: AI paused, GUI then the 3D map — 2026-12-16

No game code changed. The Director turned down deals with AI rulers and paused new AI features; see [Decisions](DECISIONS.md). AI lords and AI rulers stay as built, fixes only.

- **Where the GUI stands:** all seven polish steps were done on 2026-12-15. About a dozen features since then added to those screens, each checked on its own, but the screens haven't been looked over together since.
- **Next:** one more polish pass over the screens those features changed, then a small design for the first step of the 3D map.
- **Still waiting on the Director's test:** councils and buying land, regions, admin Logs, being there to recruit and build, and alliances.

## Alliances, step 3: helping an ally attack — 2026-12-16

When an ally attacks another ruler, you can ride there and fight beside them. The land goes to whoever started the attack. This finishes the approved [design](../docs/superpowers/specs/2026-12-16-alliances-design.md). Changed: `MilitaryService`, `RulerTravelService`, `WarfareService`, `ContextActionResolver`, `MapContextController`, `MilitaryController`, `AllyHelpNotice`.

- **Filled in while building:** only attacks on another ruler can be joined, not on militia; a vassal needs their liege's war permission to join, as for their own attacks; only the ally's own attacks count, not their vassals'. Once you arrive on enemy land you stay until the battle ends.
- **Fixed on the way:** riding to attack a province your ally reached first would have sent your chosen troops into their battle.
- **Balance:** no prices or army sizes changed. The design's 400-match simulations put full help within 5 points of peace alone in matches won within 45 minutes. One battle, 20,000 rolls each without bonuses: 350 against 350 wins 39%, 600 (350 and an ally's 250) wins practically always, and an ally on each side (600 against 600) is back to 39%.
- **Studio tested (Solo, made-up rulers):** refused for strangers, when away, over your troops, second, at peace with the target, against militia, or without a liege's permission; losses add up, also with an ally on each side (551 against 410); the clock locks a helper in, and an undecided ally delays nothing; the starter sending nobody calls it off. A pact with the target, the alliance running out, the helper, the attacker or the target leaving, anyone being beaten, the land changing hands, a cancelled attack and a restart leave nobody stuck. Sea attacks joined before and after landing. Helping defend was rechecked on the shared code. The notice, ride, battle panel and result were viewed at the largest text and spacing, as helper and as attacker. A few checks failed on test setup and passed or were explained after correction. No errors of ours.
- **Multiplayer tested (three Studio clients, real requests):** attack, notice, ride, 120 and 175 troops against 130, every loss accounted for. The defender's data showed nothing about a helper before the result.
- **Not tested:** real accounts, phone, published server (HELP-MP-01).
- **Director acceptance:** not yet, for all three alliance steps.
- **Next:** the Director's test of alliances, then choosing the next feature.

## Alliances, step 2: helping an ally defend — 2026-12-16

When an ally, or a vassal of theirs, is attacked, you can ride there and fight beside them. The first ally to send troops takes the one helper place. From the approved [design](../docs/superpowers/specs/2026-12-16-alliances-design.md). New: `AllyHelpNotice`. Changed: `PoliticalDomain`, `RulerTravelService`, `WarfareService`, `MilitaryService`, `ContextActionResolver`, `MapContextController`, `MilitaryController`, `Bootstrap`.

- **Balance:** no prices or army sizes changed. The design's 400-match simulations put helping at 2 points or less from peace alone in matches won within 45 minutes. In a single battle it is big: 350 against 350 wins 39% for the attacker, and almost never once an ally adds 250.
- **Studio tested (Solo, made-up rulers):** refused when away, unallied, second, too late, over your troops, or at peace with the attacker; three defenders share losses exactly; the clock locks a helper in, and an ally who never chooses delays nothing; land and sea attacks. A new deal with the attacker, the alliance running out, anyone being beaten, the helper leaving, a cancelled attack and a restart all free the helper's troops. A vassal can't betray mid-battle, and a liege's ally can help when the betrayal is the attack. A helper still riding when the alliance ends is brought home. The notice, ride, battle panel, result and "Go here" were viewed in runtime, mostly at the largest text and spacing.
- **Multiplayer tested (three Studio clients, real requests):** alliance, notice, ride, 175 and 120 troops held against 250 with every loss accounted for. The attacker's data showed nothing about a helper before the result. Two checks of the "Go here" menu failed there because the test loaded a wrong module name; that menu was then clicked through in Solo.
- **Not tested:** real accounts, phone, published server (HELP-MP-01).
- **Known limit:** AI rulers don't count on an ally arriving when they choose a target. In simulation, counting it changed little.
- **Director acceptance:** not yet.
- **Next:** alliances step 3, helping an ally attack.

## Be there to recruit and build, step 2: AI rulers — 2026-12-16

AI rulers now ride to a province before they recruit, build or repair there, which finishes the approved [design](../docs/superpowers/specs/2026-12-16-be-there-to-act-design.md). They buy what is useful where they stand, then ride to the next place they can afford something. Defending and attacking still come first. Changed: `RulerTravelService.MustGo`, `AIRulerPolicy`, `AIRulerService`.

- **Balance (400 simulated matches each with 1, 2, 3 and 5 players):** almost nothing changes. Won within 45 minutes goes from 77, 64, 56 and 56% to 76, 64, 54 and 55%, and their land stays the same. Each makes about 4 or 5 such rides in a 45-minute match.
- **Studio tested (Solo, made-up rival):** refused from afar, stays put without gold, builds up three provinces in 4 rides, drops an errand to lead a defense, attacks with gold still to spend, and returns after a restart. In one setup check the test itself counted captured land as a purchase; a corrected four-minute run with three AI rulers saw 33 purchases, none from afar. No errors of ours.
- **Not tested:** real players, published server (HERE-MP-01).
- **Director acceptance:** not yet.
- **Next:** alliances step 2, helping an ally defend.

## Be there to recruit and build, step 1 — 2026-12-16

You have to be in a province to recruit, build, upgrade, repair, place or move a Capital, or appoint a lord there. Anywhere else, the screens offer **Go here** with the ride time. Each Town level now takes 1 gold off 10 troops: 9, 8, 7, 6, 5 instead of 9.8 to 9. From the approved [design](../docs/superpowers/specs/2026-12-16-be-there-to-act-design.md). New: `RideHere`. Changed: `RulerTravelService.MustGo`, `BuildingService`, `MilitaryService`, `LordService`, `BuildingConfig`, `ContextActionResolver`, `MapContextController`, `MilitaryController`, `StrategyPresentationController`.

- **Settled while building:** the recruit screen's cheapest-town button shows that town, with its own ride time, rather than setting off at once. A battle you lead elsewhere also stops you recruiting at home.
- **Balance (300 simulated matches a row, in the design):** won within 45 minutes goes from 71, 67, 63 and 67% to 77, 63, 55 and 54% with 1, 2, 3 and 5 players. The opening is unchanged. AI lords also pay the new prices, which is not measured; they only build a Town once their army is full. AI rulers never build Towns.
- **Also fixed:** recruiting the most you can used a damaged Town's cheaper price to work out the amount, then charged the full price.
- **Studio tested (Solo, made-up rulers):** 29 of 29: every action refused away at no cost and accepted in place, riding, fighting elsewhere, lost land, AI lords, an AI ruler and a restart.
- **Screens (text and density 1.1):** build, recruit and appoint panels away, riding and arrived, clicked through for real. No errors of ours.
- **Not tested:** real players, phone, published server, how players use the chance to strike (HERE-MP-01).
- **Director acceptance:** not yet.
- **Next:** step 2, AI rulers riding to spend. Until then they act from anywhere.

## Capital wrongly blocked after rejoining — 2026-12-16

Reported by the Director: after rejoining and taking land back with the admin command, a Capital was refused because "a rival realm has reached your land", with no rival near. The game keeps that mark for the whole match, and a player who rejoins gets the same ruler ID, so the old mark was waiting for them. It is now cleared when a ruler leaves. Moving land with the admin command also makes the game look at the map again, for everyone. Changed: `BuildingService`, `AdminBridge`.

- **Unchanged:** in ordinary play the mark still lasts the whole match once a rival has been next to you, as approved.
- **Studio tested (Solo, made-up rivals):** reproduced before the fix; 8 of 8 after it, including really placing a Capital. A real leave and rejoin wasn't tested; removing the ruler goes through the same code.

## Alliances, step 1: peace — 2026-12-16

Allies can't attack each other by land or sea, and neither can their vassals, the same as with a Non-Aggression Pact. Breaking either deal now takes a minute; both sides are told and the peace holds until then. From the approved [design](../docs/superpowers/specs/2026-12-16-alliances-design.md). Changed: `PoliticalDomain.Peace`, `DiplomacyService`, `DiplomacyConfig`, `DiplomacyTypes`, `WarfareService`, `ContextActionResolver`, `RealmOverviewView`, `MapContextController`.

- **Settled while building:** the alliance chat also stays until the minute is up. Breaking a deal can't be undone; a new one can be offered once the old one is over. A deal between two rulers never touches a battle already being fought on land, but it calls off ships still at sea, as pacts did.
- **Balance:** no number changes. An alliance now does what a pact already did, so the design's "peace only" figures apply.
- **Studio tested (Solo, made-up rulers):** 25 of 25: both directions, vassals, an outsider, refused repeats, alliance and pact together, a new deal after an old one, serving someone, leaving, ships at sea with troops returned, and a restart. The wait was shortened for these; one full minute was checked on the screen.
- **Screens (1111 wide, text and density 1.1):** the Diplomacy panel, map text and messages. No errors of ours.
- **Not tested:** two real players, an accepted offer through the card, phone, published server (DIP-MP-01).
- **Director acceptance:** not yet.
- **Next:** step 2, helping an ally defend.

## Regions, step 2: names and islands — 2026-12-16

A ruler who holds a whole region is named after it, "Lord Vee of Ashmark". Holding a whole island names them after that instead, and everyone is told. With several, the one held longest counts. This finishes the approved [design](../docs/superpowers/specs/2026-12-16-regions-design.md). New: `RegionService`. Changed: `MapRegions`, `PoliticalRankRules` (`FullName`), `PoliticalTypes`, `PoliticalHierarchyService`, `EconomyService`, `PoliticalPermissionsService`, `MatchReplayService`, `ContextActionResolver`, `MapContextController`, `PoliticalHierarchyController`, `PoliticalPermissionsController`, `RealmOverviewView`, `RealmOverviewController` and the server bootstrap.

- **Settled while building (agent additions):** your name also shows in the top bar, because a ruler without vassals would otherwise see it only in the player list. Info has one more line, "Westreach: you hold 4 of 12", because island names appeared nowhere. Losing a region and taking it back starts its time again. The old holder of an island is told they lost it; everyone else hears only who holds it now.
- **Balance:** no gold, troop, land or speed number changes. The region payout moved files and still paid exactly 25 in a minute over ten payouts.
- **Studio tested (Solo, made-up rulers):** 21 of 21: 3 of 4 gives no name; longest held; falling back when one is lost; a vassal holding it instead of their liege; split land; island before region; two islands; a rival's island; a title change; rulers leaving; a restart. The messages for gaining, losing and a rival's island were read as received.
- **Screens (1111 and 937 wide, text and density 1.1):** top bar, message, Realm, player list, Info, with the longest title. No errors of ours.
- **Not tested:** the Attack and Buy panels with a place name, windows under 720 wide, where long titles may be cut off in the player list, phone, real players, published server (REGION-MP-01).
- **Director acceptance:** not yet.

## Observer moved into the admin Logs — 2026-12-16

The observer screen is gone from Messages, which now shows only a player's own chats. An admin types `;observer on` or `;observer off` (or just `;observer` to switch), and every message in the server shows in the admin panel's Logs, such as `Player3: [Direct: Player2] hi (Lord, vassal of Player2)`. Asked for by the Director. New: `ObserverLog`. Changed: `CommunicationsService`, `CommunicationsPolicy`, `CommunicationsController`, `AdminBridge`, `AdminKohlAddon`, `ModerationKohlAddon`, `ContextActionResolver`, `PrototypeGuiTheme`. Studio only: `ObserverButton` and `MuteObserver` deleted from `CommunicationsPanel`.

- **Found while building:** Kohl already logged every chat line, without its chat, for anyone with its `serverlogs` permission, and saves them across servers. That is unchanged and happens whether observer is on or off. Observer replaces that line on the admin's own screen, so a message appears once.
- **Kept from the old screen:** every chat type, the sender's title, the political relationship, read-only access. Turning observer off replaces Mute. Same people as before: the named testers and SuperAdmin or higher. It starts off and lasts until they leave, through map restarts.
- **Balance:** no effect.
- **Studio tested (Solo):** 13 of 13: who may use it, on, off, switching, junk words, read-only access added and removed. The merge on the admin's screen: either copy arriving first, hidden words, repeated messages, two senders with the same words.
- **Multiplayer tested (3 fake Local Server accounts):** 11 of 11: an admin reading a council and a private chat between two others, each message once, nothing for a player not observing, no speaking there, off again.
- **Screens (937 wide, text and density 1.1):** Logs and Messages. Rows are one line and long ones are cut off, so the message comes before the sender's details. No errors of ours.
- **Not tested:** real accounts, where Roblox may refuse to let an admin into a private chat; Kohl's plain line should still be there (COM-MP-02). Phone. A few test lines were saved to Kohl's chat log by its own saving.
- **Director acceptance:** not yet.

## Regions, step 1: land and gold — 2026-12-16

The map is split into 8 named regions of 4 provinces. Holding all of one pays 5 gold a minute. Selecting a province outlines its region and says "Ashmark: you hold 3 of 4" or who holds it, Economy has a "1 whole region" row, and a message says when you gain or lose one. Director-approved [design](../docs/superpowers/specs/2026-12-16-regions-design.md). New: `MapRegions`. Changed: `ValePrototypeMap`, `EconomyConfig`, `EconomyService`, `TerritoryMapService`, `ContextActionResolver`, `MapContextController`, `TerritoryMapController`, `EconomyController`, `WarfareController`.

- **Settled while building:** the message comes with the next payout, up to 6 seconds later, so it doesn't cover the battle result. The give and buy panels count region gold, and giving warns when the vassal would take the region over. Also fixed: the Capital card said losing it puts you out of the match; you serve the winner now.
- **Balance:** 5 gold, as approved. Simulated conquest wins within 30 minutes for 1/2/3/5 players: 6/18/21/32% before, 4/17/20/26% when players go after regions, 7/26/33/45% when they ignore them. Not measured in real matches.
- **Studio tested (Solo, made-up rulers):** 38 of 38, then 9 of 9: bad map data refused; 3 of 4 and 4 of 4; ten real payouts paying exactly 25; title bonus and land limit leaving it alone; vassals one and two levels down; a vassal holding it instead of their liege; a liege above getting nothing; breaking free, leaving, unclaimed land, and land split between two vassals; giving, buying back, an AI lord's land, a restart.
- **Screens (937 wide, then 1111 at text and density 1.1):** caption, Info, Give, Buy, Economy, the outline and the "no longer hold" message, by real clicks. The outline first looked broken up inland and was raised. No script errors of ours.
- **Not tested:** the "You hold all of" message on screen (same path as the other), a region changing hands in a real battle, real players, phone, published server (REGION-MP-01).
- **Director acceptance:** not yet.
- **Next:** step 2, names and islands (built the same day).

## Council rule, step 2: buying land with a vote — 2026-12-16

Select a player vassal's province and choose "Buy land". The price is 30% of 300 gold plus its buildings (damaged ones at half), rounded to whole gold, and goes to the vassal. A ruler who rules alone gets it at once. Otherwise the council votes for 30 seconds on a card with "Yes" and "No", and the Realm page shows how the last vote went. This finishes the approved [design](../docs/superpowers/specs/2026-12-16-councils-and-buying-land-design.md). New: `LandPurchaseService`, `CouncilVoteService`, `CouncilVotePolicy`, `LandPurchasePolicy`, `LandPurchaseConfig`. Changed: `ContextActionResolver`, `MapContextController`, `MapContextState`, `PoliticalHierarchyController`, `PoliticalAuthorityConfig`, `MatchReplayService` and the server bootstrap.

- **Settled while building:** asking counts as the ruler's own yes vote, so a lone vassal who doesn't answer lets it pass 1 to 0. After a no, the ruler waits 1 minute before asking again (agent addition, so nobody is asked over and over); a vote that fell through or was called off has no wait. The price is fixed when the vote starts. The ruler can call a vote off. A voter who leaves the realm loses their vote. Other voters aren't told why a passed sale fell through, because it could reveal the ruler's gold.
- **Balance:** costs match the design: 90 gold plain, 104 with a level 3 farm, 132 with a level 5 farm and level 2 town. An ordinary player vassal pays their liege nothing, so the design's payback times hold (18, 7 and 5 minutes before title bonuses). Land the ruler gave away already pays them half, so buying it back takes about twice as long. Not simulated: how purchases shift real matches.
- **Studio tested (Solo, made-up rulers):** 45 of 45 checks: prices, counting, a purchase at once, gold and troops adding up, buildings kept, changed price, stale or junk requests, too little gold, someone else's vassal, a vassal's vassal, last province, AI lord land, the 5-minute protection, land under attack, buying back given land and ending its payments, one vote at a time, a tie, 2 to 1, no changing a vote. Then 18 of 18: no answers for 30 seconds, land changing hands, calling off, gold gone at the end, a voter leaving, the seller leaving, the ruler ruling alone again mid-vote, a restart. A purchase after the match ended was refused. Also a vassal's Capital, land their ships just left, and five seats with a sixth vassal who can't vote. Made-up rulers were counted as connected.
- **Screens (937 to 1111 wide captures, text and density 1.1):** the menu, both purchase panels, the vote card, results and the Realm page, using real clicks to ask and to vote. The time left was cut off on the card and moved to its title. No script errors of ours.
- **Not tested:** real players, phone, published server (COUNCIL-MP-02).
- **Director acceptance:** not yet.

## Council rule, step 1: who rules — 2026-12-16

A ruler rules alone while they are at least 1.5 times as strong as their strongest connected player vassal with land. Below that for 15 seconds, their council has a say: every player vassal directly under them can attack and make treaties without permission. It switches back the same way, and the old permission settings return. Both sides get a message, and the Realm page shows "How you rule" and "How they rule". Director-approved [design](../docs/superpowers/specs/2026-12-16-councils-and-buying-land-design.md). Changed: `PoliticalAuthorityConfig`, `PoliticalCouncilPolicy`, `PoliticalCouncilService`, `PoliticalPermissionPolicy`, `PoliticalPermissionsService`, `PoliticalHierarchyService` (`GetUserId`), `PoliticalHierarchyController`, `PoliticalPermissionsController`, `WarfareController`.

- **Settled while building:** losing the last player vassal returns a ruler to ruling alone at once, with no message. Permission buttons read "free" and can't be pressed while the council has a say; the server refuses changes too.
- **Balance:** no gold, troop, land or speed number changes. Vassals of a ruler who isn't far stronger can now attack whenever they like. How often that happens in real matches is not measured.
- **Studio tested (Solo, made-up rulers):** exactly 1.5 and just below; 15 seconds both ways and a reset in between; old settings returning; a three-level realm; AI lords never counting; a vassal attacking, and the battle finishing after the ruler ruled alone again; the last vassal leaving; a beaten player free to attack but still unable to break free; the end of a match; a restart; no scores in what players receive. Made-up rulers were counted as connected for the multi-level cases. Final checks passed. Five failures in one run came from a test king who was too strong, and passed when rerun. One check looked for the message in the log, where it is never written; the message was then seen on screen.
- **Screens (937 wide, text and density 1.1):** vassal view, ruler view, and both messages fit. No errors seen in the console.
- **Not tested:** real players, phone, wide window, published server (COUNCIL-MP-01).
- **Director acceptance:** not yet.
- **Next:** step 2, buying a vassal's land (built the same day).

## AI rulers fight back, step 2 — 2026-12-16

Take a province from an AI ruler in battle and, about a minute later, they ride to take it back with everyone they have. Whoever holds it, and the ruler of their realm, is told "Corwen (AI) is riding to retake Riverholt!". They try once for each province in a match, only with a fair chance, and never take a Capital or a player's last province. This finishes the approved [design](../docs/superpowers/specs/2026-12-16-ai-rulers-on-the-map-design.md). Changed: `AIRulerService`, `AIRulerConfig`, `WarfareService`, `MilitaryService`, `MilitaryCombat`.

- **Settled while building:** they judge a fair chance from the troops that could really get there in time, the Castle and the bonuses. Nothing about that is sent to players. Giving the province to a lord or vassal doesn't stop them. If it becomes the player's last province or Capital during the battle and the AI wins, the player keeps it. While waiting to fight back they don't take empty land. They give up 2 and a half minutes after losing it.
- **Balance, simulated (500 matches a row), 1/2/3/5 players:** their local defenders went from 250 to **225**, an agent choice, because fighting back made winning too rare. Own land at 5 minutes: 3.8/3.3/2.9/2.3 without AI rulers, 4.4/3.9/3.5/2.7 now, 4.3/3.8/3.4/2.7 in the design. Won by conquest within 30 minutes: 5/23/23/38% without, 5/17/20/32% now, 4/13/23/42% in the design. A comparison, not a prediction; see the note in step 1 about sea attacks.
- **Studio tested (Solo, made-up rulers):** the real wait, 59.5 seconds; a strong defender left alone, then attacked once weak; everyone sent; about 40 seconds to respond; retaken, then no second try; a last province and a Capital refused; spared when it became the last province mid-battle; taken back from an AI lord; left alone when another realm took it; defending first when attacked; giving up when the window closes; a restart. All passed. One check failed until the test waited the full 55 seconds an unanswered battle takes.
- **Screens (1459 wide, text 1.1):** both messages fit, and the crest rides over. No new errors.
- **Not tested:** 963 wide and phone, real players, a full-length match, published server (AIRULER-MP-01).
- **Director acceptance:** accepted 2026-12-16 ("I ran test's looks good"). The Director did not list what was covered, so AIRULER-MP-01 stays open.

## AI rulers on the map, step 1 — 2026-12-16

Every match now has three independent AI rulers. Each starts like a player, with one random province away from others when there is room, 350 troops and 100 gold. They build, recruit, take empty land up to 3 provinces, and ride to defend what they hold. Their provinces have at least 250 defenders. Director-approved [design](../docs/superpowers/specs/2026-12-16-ai-rulers-on-the-map-design.md), [plan](../docs/superpowers/plans/2026-12-16-ai-rulers-step-1.md). New: `AIRulerService`, `AIRulerPolicy`, `AIRulerConfig`. Changed: `PoliticalHierarchyService` (`isLord`, `CreateAIRuler`), `MilitaryService`, `MilitaryCombat`, `BuildingService`, `RulerTravelService`, `LordService`, `DiplomacyService`, `MatchReplayService`, `ContextActionResolver`, `MapContextController`, `MapRulerCrests`, `MilitaryController` and the server bootstrap.

- **Settled while building:** if an AI ruler can't reach an attacked province in time, they say so at once and the locals fight, so the attacker doesn't wait. They build one Castle level and no Towns. More Castles made matches much harder to win in simulation, and Towns would lift their army past 500.
- **Balance, simulated, 1/2/3/5 players, today → step 1:** own land at 5 minutes 3.8/3.3/2.9/2.3 → 4.3/3.8/3.3/2.6. Won by conquest within 30 minutes 5/23/23/38% → 9/18/20/38%. With step 2's single counterattack the same model now gives 4/9/16/23%, lower than the design's 4/13/23/42%, so step 2 must be retuned before it ships. The win rates depend heavily on one guess, whether a defender gets home before a sea attack lands; treat them as a comparison only.
- **Studio tested (Solo, made-up rulers):** starting and restarting; none created or attacking with nobody connected (simulated by replacing the player list); no attacks in the first 45 seconds; growth to 3 provinces and no further; 8 empty provinces left; a nearly full map; defending at home, after a ride, in two places, by sea, from too far away, and when attacked while riding out; Castle manned first; local fighters filling to 250; losing land and the last province; a Capital beside an AI ruler, and still blocked beside a player; AI lords and lords who broke away unchanged; the match ending. All final checks passed. Failures in earlier runs were mistakes in the test setup, and those cases passed when rerun.
- **Screens (1459 wide, text 1.1):** province menu, details, attack panel with "Defenders: at least 250", the battle panel, and the AI's crest riding in to defend. No errors.
- **Not tested:** 963 wide and phone, a real server emptying, real players, a full-length match, published server (AIRULER-MP-01).
- **Director acceptance:** accepted with step 2, see above.
- **Next:** step 2, fighting back (built the same day). It also lowered 250 defenders to 225.

## Beaten players, step 2: the screens — 2026-12-16

The Realm page now shows every vassal a "Break free" line: "In 4:12" while a beaten ruler must wait, then "Not yet" or "Ready", with one sentence on what to do. The winner sees "Yours for 4:12" beside the player they beat, then "Beaten by you", and a "Wars: always" button that can't be pressed. Both get a message when the wait ends. This finishes the approved [design](../docs/superpowers/specs/2026-12-16-beaten-players-design.md). Changed: `PoliticalPermissionsController`, `PoliticalPermissionsService`, `PoliticalHierarchyService`.

- **Balance:** nothing changes; these are screens only.
- **Privacy:** the winner sees only the wait, never whether the beaten player is strong enough to leave.
- **Studio tested (Solo, made-up rulers):** at 1.1 text and UI scale, 963 and 1459 wide: the live countdown, the switch at zero and the loser's message then, "Ready", the winner's view with a long name, and the winner's message when they beat someone. By mouse at 963 wide: opening Betray on the liege after the wait, up to the cost screen. No new errors.
- **Not tested:** the "Not yet" wording and the winner's message at the end of the wait on screen, pressing the final Betray button in this run (the same betrayal passed on the server in step 1), two real players, phone, published server (BEATEN-MP-01).
- **Director acceptance:** accepted 2026-12-16 after a quick test with debug commands that covered the major parts ("looks good… I like it"). The Director called the test rushed and did not list what was covered, so BEATEN-MP-01 stays open.

## Beaten players serve the winner, step 1 — 2026-12-16

A player whose Capital is captured, or who loses the battle for their last province, now becomes the winner's vassal and keeps playing. They keep their other land, gold, Prestige, title, troops and AI lords; a last province stays theirs, undamaged. Their player vassals become independent. They can always attack outside the realm, and can't betray or change lieges for 5 minutes. Director-approved [design](../docs/superpowers/specs/2026-12-16-beaten-players-design.md), [plan](../docs/superpowers/plans/2026-12-16-beaten-players-step-1.md). Changed: `WarfareService`, `PoliticalHierarchyService`, `BuildingService`, `MilitaryService`, `PoliticalPermissionPolicy`, `PoliticalPermissionsService`, `BetrayalService`, `PoliticalAuthorityConfig`, `ContextActionResolver`, and three controllers. The eliminated state, its spectator text and the retired-troop ledger are gone.

- **Settled while building:** vassals can already swear to another ruler who accepts, which would have dodged the 5 minutes, so that is blocked too.
- **Balance:** worked out on paper in the design, not measured in matches. The winner's gold and realm size barely differ from before; their troop limit grows less. A direct vassal also gets the existing combat bonus, 10% or more, so a beaten player fights slightly better than alone.
- **Studio tested (Solo, made-up rulers):** beaten by Capital and by last province; a lower-titled winner; a winner who serves someone; a loser who served someone; beaten twice; the winner beaten in turn or leaving; a betrayal that beats the old liege; a battle and a fleet called off with every troop back; beaten by sea; two captures in one moment; a defeat that wins the match at exactly 23; refusals after the end; a restart. 74 of 78 checks passed in the two main runs. The other four were wrong expectations in the test: the timer read 5:00, not 4:59; one battle and one fleet had already fought before the defeat. The fleet case was rerun alone: at sea all 300 troops came back; already landed, the survivors came back within 5 seconds. On screen at 963 wide: the loser's message, map, Realm page and the Conquer button. No new errors.
- **Not tested:** the winner's and onlookers' messages on screen, betraying after the wait by mouse, largest text, two real players, phone, published server (BEATEN-MP-01).
- **Director acceptance:** accepted with step 2, see above.
- **Next:** step 2, the screens (built the same day).

## Lords break away, step 2 — 2026-12-16

An AI lord at 0 loyalty warns their liege for 60 seconds, then leaves with their province, buildings, gold and troops. A visit, a gift or help in a fight keeps them. A free lord stays home, builds and defends with everyone they have, and anyone can conquer them. This finishes the approved [design](../docs/superpowers/specs/2026-12-16-lord-loyalty-design.md) ([plan](../docs/superpowers/plans/2026-12-16-lord-loyalty-step-2.md)). Changed: `LordConfig`, `LordService`, `PoliticalHierarchyService`, `MilitaryService`, `DiplomacyService`, `ContextActionResolver`, `MapAttentionController`, `MapContextController`, `WarfareController`, and the tester command `;setloyalty <territoryId> <0..100>` in `AdminBridge` and `AdminKohlAddon`.

- **Settled while building:** the count waits while the province is under attack. Nobody leaves while their liege is standing there. Being next door keeps loyalty up but doesn't end a warning.
- **Balance, real battles in Studio, two each:** 150 troops took back a lord with no troops and lost about 26; 250 beat 160 troops and lost about 37; 350 beat 160 troops with a level 2 castle and lost about 78. These match the design's simulation. A free lord hardens: simulated, one who left with 80 troops and a level 2 castle has 160 troops after 5 minutes and a level 5 castle after 10, when it takes about 500 troops. How often lords leave is still the design's simulation, not measured play.
- **Studio tested (Solo, made-up rulers):** saved in the last seconds by a gift, by a visit and by riding in mid-battle; attacked during the warning; two leaving at once; troops, gold, castle and land kept; another battle and a treaty offer unaffected; retaken by land, held against a sea attack; the old liege leaving; the match ending; a restart. 66 of 75 checks passed in the two complete runs. The other nine were mistakes in the test: eight followed from attacking during the 10-second wait after a battle, and one from a lord recruiting while the test waited. The affected cases passed when run again; bad values typed into `;setloyalty` were not checked. One real bug was found and fixed: a lord set to 0 could tick back up before the warning began. By mouse at 963 wide and 1.1 text and UI scale: warning, marker and panel. Free lord panel at 963 and 1459. No new errors.
- **Not tested:** two real players, phone, published server, `;setloyalty` typed in Kohl (LOYALTY-MP-01).
- **Director playtest, 2026-12-16:** "I tested stuff. works good." No scenario, player count or device was named, so the backlog scenarios stay open.
- **Next:** what happens to a beaten player. Today, losing a Capital makes a player a spectator, and an independent player who loses their last province has no way back: no income, nowhere to recruit and nowhere to travel from (read from the code, not run). Options are with the Director; nothing is designed or built.

## Lord loyalty, step 1 of breaking away — 2026-12-16

Each AI lord now has loyalty. Their direct liege sees one word (Loyal, Uneasy or Disloyal) and the main reason in the province panel, and can send a 20 gold gift. Nobody leaves yet. [Design](../docs/superpowers/specs/2026-12-16-lord-loyalty-design.md), [plan](../docs/superpowers/plans/2026-12-16-lord-loyalty-step-1.md). Changed: `LordConfig`, `LordPolicy`, `LordService`, `MilitaryService`, `MapContextController`.

- **Settled while building:** losing loyalty for fighting alone is limited to once every 5 minutes, or a rival could ruin a lord in about 4 minutes with tiny attacks. Being there without sending troops changes nothing. A liege below the realm's top ruler can't send troops, so being there counts as helping. The panel for your own lord is shorter than before: loyalty first, then troops and gold.
- **Balance:** loyalty has no effect on play yet. Gifts are close to neutral: a simulated safe lord returns 254 gold in 25 minutes with no gifts, 260 after one early gift and 221 after four, counting the gifts' cost.
- **Studio tested (Solo, made-up rulers):** 75 server checks, 0 bad: being next door, the 5-minute grace, being away, a smaller army, riding past, fights alone, beside you and with nobody sent, a liege in the middle of a realm, gifts refused and gold adding up, a lost lord, and a restart. Gifts are also refused and loyalty stops after the match ends. Through the real remote: repeated, old and broken requests. By mouse: sending a gift, and a double click paying once. Viewed at 963 wide; an earlier, longer version at 1459 wide and 1.1 text and UI scale. No new errors.
- **Not tested:** two real players, phone, published server (LOYALTY-MP-01).
- **Director acceptance:** pending.
- **Next:** step 2 (built the same day).

## Presence, step 3 of ruler travel — 2026-12-16

A ruler must now be there to fight. Choosing Conquer, Declare war, Betray or Sea attack sends your ruler first, and the battle begins when they arrive. Away defenders get a **Ride there** button; until they arrive, the province's own defenders hold it. This finishes the approved [design](../docs/superpowers/specs/2026-12-15-ruler-travel-design.md) ([plan](../docs/superpowers/plans/2026-12-15-presence-step-3.md)). Changed: `RulerTravelService`, `WarfareService`, `BetrayalService`, `MilitaryService`, `MapContextController`, `MilitaryController`, `ContextActionResolver`.

- **Rules settled while building:** nothing is declared, paid or reserved until arrival, so turning away is free. A failed check on arrival stops you in your nearest land with a reason. Win and you are in the new province; lose and you are back where you set out from at once. Sea attacks use the port with the quickest total trip. A defender who is there but sent nobody can still leave. Castle guards only come from an army that is there.
- **Balance:** the simulated opening hardly moves: 3.1 provinces after 1 minute and 5.7 after 10 (5.8 before). On one island every province is at most 21.7 seconds away, so a defender who reacts within 18 seconds always arrives. From anywhere on the map, 91% of trips still make it after a 10-second pause. Attacking land whose owner stays away now takes about 55 seconds a province (ride, 40-second wait, result), so sweeping a silent realm is much slower. Fights between armies are unchanged.
- **Studio tested (Solo, made-up rulers):** 123 server checks in four runs, 0 bad: arriving, refusing absent troops, the full 40 seconds, riding in to defend, one battle at a time, changing targets quickly, a target that is taken or contested on the way, home or port lost, rulers removed, castles, AI lords, a vassal defending alone, betrayal, sea attacks on empty and owned land, and a restart during a ride, a voyage and a battle. By mouse at 1459 wide: a land attack, riding in to defend, a sea attack and a betrayal, the last three at 1.1 text and UI scale. No new errors. Two wording changes made after those runs were compiled but not viewed.
- **Not tested:** two real players, phone, a 963-wide window with the new lines, published server (PRESENCE-MP-01).
- **Director acceptance:** pending.
- **Next:** the Director chose AI lords breaking away as the next feature. The [design](../docs/superpowers/specs/2026-12-16-lord-loyalty-design.md) was approved the same day.

## Garrisons, step 2 of ruler travel — 2026-12-15

Every owned province now fights with at least 100 defenders. Local fighters fill the gap when fewer troops are sent; they cost nothing, belong to no army and are whole again next battle. [Design](../docs/superpowers/specs/2026-12-15-ruler-travel-design.md), [plan](../docs/superpowers/plans/2026-12-15-garrisons-step-2.md). Changed: `MilitaryConfig`, `MilitaryCombat`, `MilitaryService`, `MilitaryController`, `MapContextController`.

- **Screens:** attacks and Info say "Defenders: at least 100", and sending 100 or fewer warns "Probably too few to win." Defenders see that locals fight for free, and how many fought. The result no longer lists an empty castle or zero survivors.
- **Balance, 10,000 simulated battles per case, defender without a Capital:** taking undefended land cost nothing before, even with 50 troops. Now 50 always lose, 100 win 63% of the time, and 130 always win and lose about 22. A level 1 Capital makes 130 win 95%. A level 5 castle with no army behind it beats 200 attackers 85% of the time, and 350 still win. Armies over 100 fight exactly as before. Unclaimed land is unchanged, so the opening is too.
- **Still possible:** against a realm where nobody responds and there are no buildings, 350 troops can take about 9 to 12 provinces in a row (simulated). Castles, AI lords and recruiting are the counters.
- **Studio tested (Solo, made-up rulers):** absent defenders, weak attacks, small and zero commitments, shared defense, silent allies, armies of 100 to 380, militia worn to 0, castles with and without guards, and AI lords with 40 and 130 troops. Totals always matched and nothing stayed reserved. 144 of 145 checks in the main run passed; the other was a test mistake (clearing a province refills its militia). By mouse: attack, lock in, win, and lose while not responding; largest text and a 963-wide window. No new errors.
- **Not tested:** the sea attack and betrayal screens with the new line, sea landings against a garrison (same battle code), two real players, phone, published server (GARRISON-MP-01).
- **Director acceptance:** pending.
- **Next:** step 3, presence (built 2026-12-16).

## Ruler travel, step 1 — 2026-12-15

Every ruler now has a place on the map, shown as a crest, and players can send themselves to any province in their realm with **Go here**. The Director approved the [design](../docs/superpowers/specs/2026-12-15-ruler-travel-design.md); this is step 1 of 3 ([plan](../docs/superpowers/plans/2026-12-15-ruler-travel-step-1.md)). New: `TravelPath`, `TravelConfig`, `RulerTravelService`, `MapRulerCrests`. Also changed: the map, province menu, notices, restart, and admin commands (`;setposition`, and a position in `;inspectruler`).

- **Balance:** no battle, troop, gold or land rule reads a position yet, so nothing about pace changes in this step. Trips take 2.7 to 6.1 seconds to a neighbor (4.5 typical), at most 21.7 across an island and 40.2 for the longest trip on the map.
- **Automatically tested:** 5,329 route checks: every province reaches every other, both directions take the same time, sea legs match the sea attack's time, and turning around costs only the distance ridden.
- **Studio tested (Solo, made-up rivals):** 40 server checks, including refused destinations, double clicks, turning around, no turning at sea, a destination lost on the way, capture while standing there, vassals in their liege's land, AI lords staying home, losing all land, and a restart during a trip. By mouse: Go here. On screen: countdown, capture notice, several crests in one province, crests beside alerts and attack signs, names on hover, 1.1 text and UI scale, and windows 1459 and 963 wide. No new errors.
- **Not tested:** two real players seeing the same trip, leaving a realm by betrayal while in the liege's land, phone, published server (TRAVEL-MP-01).
- **Director acceptance:** pending.
- **Next:** step 2, garrisons (built the same day).

## Screen fixes and the ruler travel design — 2026-12-15

Four known screen problems are fixed. Changed: `StrategyPresentationController`, `MapContextController`, `AdminFeedbackController`, `PrototypeGuiTheme`.

- Notices sit over the map's key, left of Recenter, so they no longer cover a side panel's title. Long ones wrap and grow down.
- The Map tab closes an open province panel such as Build.
- The battle panel uses the same background as the other panels.
- The admin inspection window closes when the match restarts.
- **Studio tested (Solo):** each fix in play; the notice at 1459 and 963 wide, at 1.1 text and UI scale, with the battle panel open and with three lines of made-up text. No new errors.
- **Not tested:** phone, published server.
- **Director acceptance:** pending.

The [ruler travel and garrisons](../docs/superpowers/specs/2026-12-15-ruler-travel-design.md) design was proposed here and approved the same day.

## Empty servers start a new match — 2026-12-15

When the last player leaves, the server resets to a fresh match, so whoever joins next starts new. The Director chose this over shutting the server down, to keep joining fast. Only `MatchReplayService` changed; it uses the same reset as a vote or the tester restart.

- **Rules:** immediate, with no waiting period, from a match in progress or the victory screen. Someone joining in the same moment is included in the new match. A player who drops while alone does not get their old match back.
- **Studio tested (Solo, the only player removed by script):** a match with a rival, an AI lord, five owned provinces, a farm, weakened militia and a battle in progress was fully cleared. It also resets from the victory screen, and a made-up newcomer then started with 350 troops and 100 gold. No errors.
- **Not tested:** a real player joining the emptied server, one of several players leaving, published server.
- **Director acceptance:** pending.

## Admin Players tabs — 2026-12-15

The admin menu's Players page now has **This server** (shown first) and **All players**, using the same buttons as the report form. Changed: `ModerationController`, `ModerationService`, `ModerationStore`.

- **This server** uses the live player list and filters as you type. Only warning counts come from the server, behind the existing staff Read permission. A count that fails to load shows "–" instead of 0.
- **All players** is the earlier recorded list, unchanged.
- **Studio tested (Solo, temporary in-memory records):** both tabs, search by part of a name and by UserId, no match, failed and recovered warning reads, the report form's tabs, and the Reports page.
- **Not tested:** real players joining or leaving while the page is open, live saved records, phone.
- **Director acceptance:** pending.

## Slower opening — 2026-12-15

The Director reported that players start with too many troops and capture too much of the map at the start. Starting troops are now 350 instead of 500 (`MilitaryConfig`). The army limit stays 500, unclaimed provinces keep 300 militia, and starting gold stays 100.

- **Cause:** 500 troops could chain attacks. Raising the most you can send from 75% to 100% the same day took the simulated first minute from 3.9 provinces to 5.5.
- **Simulated (1,500 openings per option, the game's combat formulas, one attack at a time):** average provinces held, including the first.

| Starting troops | 1 min | 5 min | 10 min | Wins a first attack made before recruiting |
| --- | --- | --- | --- | --- |
| 500 | 5.5 | 6.1 | 9.1 | about 100% |
| 400 | 4.0 | 4.8 | 6.5 | about 100% |
| **350** | **3.1** | **3.9** | **5.3** | **94%** |
| 300 | 2.2 | 2.9 | 4.4 | 39% |

- **Studio tested (Solo):** a scripted 60-second rush through the real services held 3 provinces with 321 troops left; a restarted match starts at 350.
- **Not covered:** rival players, AI lords, sea attacks, several attacks at once. Later-match figures are rough.
- **Director acceptance:** pending.

## Attack diagonally — 2026-12-15

The Director asked to capture provinces that touch yours at a corner, such as Crownridge from Mistvale. Corners counted on the original 16-province Vale; the 32-province map was drawn without them. All 30 missing corner pairs are now listed as neighbors. Changed: `ValePrototypeMap`, `MapGeometry`, `WarfareService`.

- **Also follows from being neighbors:** neighbor messages and nearby-realm chat reach corner neighbors, a rival at your corner blocks placing a Capital, AI lords treat one as a threat, and sea attacks give way to land attacks there.
- **Attack path:** an attack crosses a full border when there is one, otherwise it enters at the corner.
- **Automatically tested (Studio Solo):** 216 checks. Every neighbor pair has an entry point, the corner capture animation covers the whole province, all five neighbors of Mistvale can be attacked, and land two steps away is refused. Border-over-corner checked separately.
- **Studio tested:** captured Crownridge from Mistvale by mouse, 500 against 300 militia, 435 left; green "+" marks and capture animation correct.
- **Not tested:** two real players, AI lords and Capital placement beside a corner rival, full-match balance.
- **Director acceptance:** pending.

## Clearer message alerts — 2026-12-15

The Director asked for clearer message sources on the map and an alert on the Messages tab. The tab now shows a red "!" until every chat with something new has been opened. Map markers sit above the province name instead of covering it. Changed: `MapAttentionPolicy`, `MapAttentionController`, `CommunicationsController`, `StrategyPresentationController`.

- **Fixed:** when someone in your own realm wrote, the dots could land on the wrong one of their provinces. On the Director's map, Blue writing to Stoneford showed on Ashwood; it now shows on Mossbank. Senders outside your realm were already right.
- **Automatically tested:** eight sender and reader pairs on the Director's map, before and after.
- **Studio tested (Solo, made-up senders through the real message screen):** alert appears, stays until the last unread chat is opened, ignores your own messages, clears on restart; clicking the dots opens the right chat; largest font and UI scale.
- **Not tested:** messages between real players, phone size, published server.
- **Director acceptance:** pending.

## Give land to player vassals — 2026-12-15

A ruler can offer a province to a player who is their direct vassal. The vassal has 30 seconds to accept, then owns it and pays half its gold back while they stay that ruler's vassal. New: `LandGrantService`. Changed: `EconomyService`, `PoliticalHierarchyConfig`, `MatchReplayService`, both map menu modules, `PoliticalHierarchyController`, `MapAttentionController`, `EconomyController`. [Design](../docs/superpowers/specs/2026-12-15-give-land-design.md), [plan](../docs/superpowers/plans/2026-12-15-give-land.md).

- **Settled while planning:** a player can have one land offer waiting at a time, so pop-ups don't stack.
- **Automatically tested (Studio Solo, made-up rulers and the real player):** offer, accept, decline, cancel, expiry and repeated requests; wrong people refused; Capital, last province, attacked land and sailing ships refused, with the Capital, attack and ships also checked at accept; farm kept, no gold moved; half share, title bonus, real payouts, over-limit land, no pass up to a higher liege; payments stop on capture and betrayal and stay stopped after retaking the land or rejoining; a vassal's battle, the giver's nearby battle and a fleet carried on; restart clears everything. Several checks first failed because of test setup (wrong neighbors, rejected Capital); each was rerun correctly and passed.
- **Studio tested:** Give land panel, waiting state, double-clicked Offer and Accept, Decline, map marker, Info and Economy rows. Pop-up and Economy also at the largest font and UI scale.
- **Not tested:** two real players, treaties during a transfer, phone size, published server. See [LAND-MP-01](PLAYTEST_BACKLOG.md).
- **Director acceptance:** pending.

Next: the Director tries it with a friend.

## Director playtest of AI lords, land limit and 100% troops — 2026-12-15

The Director is testing with a friend and reports that "it all looks pretty solid", then asked for the next work to start. No problems were reported. They didn't say which cases they tried, so the specific scenarios in [AI-MP-01](PLAYTEST_BACKLOG.md) stay open.

Next: giving provinces to player vassals. The design comes first.

## Send 100% of your troops — 2026-12-15

The Director asked for a 100% option to speed up the early game. Every battle slider (attack, sea attack, betrayal, defense) now stops at 10, 25, 35, 50, 75 and 100%. Changed: `CommitmentPolicy`, `CommitmentBar`, which now takes any number of stops. The server already accepted a full army.

- **Automatically tested:** slider positions and amounts; recruit and lord sliders keep their five stops.
- **Studio tested (Solo):** dragged to 100%, attacked Greyfen's 300 militia with all 500 troops, locked in, won with 448 left and correct troop totals.
- **Not tested:** 100% by sea, in a betrayal or on defense; two real players.
- **Director acceptance:** pending.

## Land limit and lords' share — 2026-12-15

A ruler can run 4, 6, 10 or 16 provinces themselves on Vale, by title. Extra land earns no gold. AI lords pay their liege half their gold and start with 30. The Director changed the numbers after playtesting: handing over a 14-gold province cost a player 14 of their 39 gold a minute with nothing back. New: `LandLimit`. Changed: `EconomyConfig`, `LordConfig`, `EconomyPayout`, `EconomyService`, `LordService`, `EconomyController`, `MapContextController`. [Design](../docs/superpowers/specs/2026-12-15-land-limit-design.md), [plan](../docs/superpowers/plans/2026-12-15-land-limit.md).

- **Automatically tested (Studio Solo, made-up rulers and the real player):** 42 checks, all passed. Limits on maps of 1 to 50 provinces; best land pays first; no gold lost over 1,000 payouts; the Director's example goes 39, 32, 34.5, 37.5; real payouts match the screen; capture, damaged farm, lost liege, title change, match end and restart; victory, title land, Prestige and army limit ignore the limit. Checked separately: a lord's share doesn't reach their liege's own liege.
- **Studio tested:** Economy, Appoint, Build and lord Info panels at the largest font and UI scale.
- **Not tested:** two real players, phone size, published server, balance over a full match. See [AI-MP-01](PLAYTEST_BACKLOG.md).
- **Director acceptance:** pending.

## AI lords spend their own gold — 2026-12-15

The last part of the [AI lord design](../docs/superpowers/specs/2026-12-15-ai-rulers-design.md). About every 10 seconds each lord looks at the one thing they want next and buys it if they can pay. With another realm next door: repair, recruit, castle, town, farm. Otherwise: repair, farm, castle, recruit, town. They use the same prices, limits and code paths as players. Their liege sees what they are saving for in the province's Info panel. Changed: `LordConfig`, `LordPolicy`, `LordService`, `BuildingService`, `MapContextController`. [Plan](../docs/superpowers/plans/2026-12-15-lord-decisions.md).

- **Settled while planning:** a lord saves for the first thing on the list and never skips ahead.
- **Automatically tested (Studio Solo, made-up rulers and the real player):** the full order, exact prices, saving, the army limit, repairs after a capture, recruits staying out of a battle already under way, no Capital or other people's land, nothing after match end, clean restart, and unchanged answers to a player's repeated, outdated and refused building requests. One check failed: a lord could still spend in the instant after their liege left. Fixed and rechecked.
- **Studio tested:** three lords left alone on normal income for 150 seconds; each made their first purchase after about two minutes, farms on safe land and troops beside a rival. Info panel checked.
- **Not tested:** two real players, phone size, published server, balance over a full match. See [AI-MP-01](PLAYTEST_BACKLOG.md).
- **Director acceptance:** pending.

Next: the Director tries AI lords. The design's suggested next feature is giving provinces to existing rulers; it needs its own design.

## Appoint AI lords — 2026-12-15

Step 3 of the [AI lord design](../docs/superpowers/specs/2026-12-15-ai-rulers-design.md), first part. On your own province, **Appoint lord** hands it to a new AI vassal with the troops you choose to leave. The lord earns that province's gold and sends all their troops when it is attacked. They don't spend gold yet. New: `LordConfig`, `LordPolicy`, `LordService`, remotes `LordsClientEvent` / `LordsServerEvent`. [Plan](../docs/superpowers/plans/2026-12-15-appoint-lords.md).

- **Added while planning:** appointing is also refused while your own ships are still sailing from that province, because giving it away would recall them.
- **Automatically tested (Studio Solo, made-up rulers and the real player):** every refusal; 0 gold and only the troops left; army limit 160, or 200 with a level 1 Town; other battles, fleets and treaty offers survive an appointment; the lord mans the Castle first, then fights beside their liege or alone; losses add up; ships landing; the lord goes when the province falls, the liege leaves or the liege loses their Capital; the lord stays when the liege joins a ruler or betrays one; match end and restart. Three ship checks first failed because the fixture used provinces with no sea route; they passed on the right coast.
- **Studio tested:** map button to finished appointment with a double click making one lord, the lord's info panel, Realm and Players lists, the refusal under attack, and the largest text and scale settings. The map buttons were widened slightly to fit the new label.
- **Not tested:** two real players, phone size, published server. See [AI-MP-01](PLAYTEST_BACKLOG.md).
- **Director acceptance:** pending.

Next: lords spend their own gold, above.

## AI land counts one third — 2026-12-15

Step 2 of the [AI lord design](../docs/superpowers/specs/2026-12-15-ai-rulers-design.md) is built. One new module, `RulerWeight`, makes an AI lord worth one third of a player for victory land, title land and both vassal combat bonuses, at every level of the realm. Sums use whole thirds. Public ruler data gains `isAI`, false for every current ruler, so today's matches count as before. Only server test hooks can create an AI ruler.

- **Automatically tested (Studio Solo, made-up rulers):** every split of land on the 32-province map wins at 69 thirds and not below; 8 own plus 15 AI counts as 13; an AI lord under a vassal counts for the top ruler; 3.7 of 4 provinces is refused for Duke and exactly 4 passes the land check; bonuses with players only are unchanged; a resolved battle used the one-third bonus; `;inspectrealm`'s server operation shows 22.7 / 23; restart clears AI rulers.
- **Studio tested:** top bar, title panel and victory card with fractions ("2.3 of 4", "23.3 / 32").
- **Not tested:** two real players, phone size, published server.
- **Players list:** shows both numbers since step 3, as "4 in realm (counts as 3.3)".
- **Director acceptance:** pending.

Next: step 3, above.

## Vassals defend their own land — 2026-12-15

Step 1 of the approved [AI lord design](../docs/superpowers/specs/2026-12-15-ai-rulers-design.md) is built. When a vassal's own province is attacked, the vassal and the war's defending ruler each choose and lock in troops, fight as one force and split the losses. Changed: `MilitaryCombat`, `MilitaryService`, `WarfareService`, `MilitaryController`. [Plan](../docs/superpowers/plans/2026-12-15-shared-defense.md).

- **Automatically tested (Studio Solo, made-up rulers):** 34 server checks, covering combined strength, exact loss split, silent defenders at the 40/55-second limits, overcommitting across two battles, Castle guards, land changing holder mid-battle, a vassal leaving, cancelling and ships landing. The combat self-test passes. An early ship check failed because the fixture asked for more troops than it had; it passed once corrected.
- **Studio tested:** the real battle panel as the vassal, from map alert to result. As the top ruler and as an attacker, panel text and received data were checked; the attacker receives nothing about either defender before the reveal.
- **Not tested:** real accounts, phone size, published server. See [MIL-MP-12](PLAYTEST_BACKLOG.md).
- **Director acceptance:** pending.

Next: step 2, above.

## Save point — 2026-12-15

GUI polish steps 1–7, tester commands, Studio test chat, the report filter and the AI vassal direction are saved to `main`. "Not committed" in the entries below describes when each was written. All 36 changed sources compile and match open Studio. Not published to Roblox by the agent. [What is included](FINALIZATION.md#2026-12-15--gui-polish-and-tester-tools).

## Real playtests and next feature — 2026-12-15

The Director reports four or five full published matches with friends, played to a winner, and says chat works between real accounts. This is the Director's report, not an agent check; blocked-account, privacy and observer cases were not mentioned and stay in the backlog.

Next: settle the AI ruler decisions with the Director, then write the design for approval. No AI ruler code is authorized. [Plan](POLITICAL_EXPANSION_PLAN.md#7-ai-rulers-and-quiet-server-events).

## Report player filter — 2026-12-15

The report form can list players in **This server** (shown first) or **All players**. Only `ModerationController` changed. Agent Solo Studio checks passed with made-up players; multiplayer untested; not committed or published. [Scope, checks and limits](GAME_PRESENTATION_SETTINGS.md#report-player-filter--2026-12-15).

Next: the Director tries it in Studio; then check a player leaving while the form is open.

## New server command — 2026-12-15

`;newserver` makes a new private server of this place and takes the GameTester who typed it, plus any players they name (`;newserver Name1,Name2`). Agent Solo Studio test teleported for real; bringing others needs the live game, because Studio refuses multi-client teleports. The destination runs the version saved on Roblox, not unsaved Studio edits. Not committed or published. [Scope, checks and limits](ADMIN_PERMISSIONS.md#new-server-command--2026-12-15).

Next: the Director saves and, when ready, publishes; then live `;newserver` checks alone and with a second account.

## Tester restart command — 2026-12-15

`;restartmap` restarts the match for everyone in the server at any time, using the existing same-server reset. Agent 3-client test passed mid-war and after a win. A lobby is still future work. [Scope, checks and limits](CONQUEST_VICTORY.md#tester-restart-command--2026-12-15).

Next: the Director tries `;restartmap` in Studio.

## Studio test chat — 2026-12-15

Studio's fake players can now message each other through a Studio-only test chat the Director asked for. Agent 3-client test passed both ways. Real accounts still use Roblox chat only. [Scope, checks and limits](COMMUNICATIONS_IMPLEMENTATION.md#studio-test-chat--2026-12-15).

Next: the Director restarts their 3-client test and tries it; real delivery still needs two real accounts.

## Private chat silently dropped — 2026-12-15

The Director reported messages not arriving in a 3-client Studio test. Cause: Roblox does not let its fake Studio players chat with each other, and the game showed nothing. Opening a private chat now says so at once. Public chat and the Enter key work. [Evidence and limits](COMMUNICATIONS_IMPLEMENTATION.md#private-chat-silently-dropped--2026-12-15).

Next: restart the 3-client test to see the new notice from a real server check; peer delivery still needs two real accounts.

## GUI polish step 7: admin and report windows — 2026-12-15

Admin and report windows are now nearly solid (Kohl `Transparency` 0.2 to 0.04, approved by the Director), and the report form's wording is shorter. Disk and Studio sources match for the affected files. Agent Solo Studio checks only; Director review pending; not committed or published. [Scope, checks and limits](GAME_PRESENTATION_SETTINGS.md#admin-and-report-windows--2026-12-15).

This was the last planned polish step. Next: the Director saves the place and looks over all seven steps; then the items still listed for a second player.

## GUI polish step 6: Messages and Players — 2026-12-15

Messages has left-aligned conversation rows, a larger chat box and tidier controls. Players has aligned columns, shorter rows and no repeated footer. Disk and Studio sources match for the affected files. Agent Solo Studio checks only, with made-up players and conversations; multiplayer untested; Director review pending; not committed or published. [Scope, checks and limits](GAME_PRESENTATION_SETTINGS.md#messages-and-players--2026-12-15).

The Director approved step 7.

## GUI polish step 5: Realm menu — 2026-12-15

The Realm menu is now one list: liege, vassals and council seats, then the realm tree, then permissions. Disk and Studio sources match for the affected files. Agent Solo Studio checks only, with made-up vassals and liege; multiplayer untested; Director review pending; not committed or published. [Scope, checks and limits](GAME_PRESENTATION_SETTINGS.md#realm-menu--2026-12-15).

The Director approved moving on to step 6.

## GUI polish step 4: Titles and Economy — 2026-12-15

Titles shows the title ladder and a progress bar for each requirement; Economy shows gold, the payout timer and where income comes from. Disk and Studio sources match for the affected files. Agent Solo Studio checks only, including a real Lord to Duke run; multiplayer untested; Director review pending; not committed or published. [Scope, checks and limits](GAME_PRESENTATION_SETTINGS.md#titles-and-economy--2026-12-15).

The Director approved moving on to step 5.

## GUI polish step 3: province menu and short text — 2026-12-15

The province radial is now a small card beside the province, and wording is shortened across the game menus and the war, building and army notices. Disk and Studio sources match for the affected files. Agent Solo Studio checks only; multiplayer untested; Director review pending; not committed or published. [Scope, checks and limits](GAME_PRESENTATION_SETTINGS.md#province-menu-and-short-text--2026-12-15).

The Director approved moving on to step 4.

## GUI polish step 2: map look — 2026-12-15

Map lighting, sea, realm palette, holder borders and province names improved (TerritoryMap and MapBuildingMarkers controllers, RealmColors, PrototypeGuiTheme). Disk and Studio sources match for the affected files. Agent Studio checks only; Director review pending; not committed or published. [Scope, checks and limits](GAME_PRESENTATION_SETTINGS.md#map-look--2026-12-15).

The Director approved moving on to step 3.

## GUI polish step 1: main map text — 2026-12-15

Top bar, map key and province caption reworded and laid out again (StrategyPresentation, TerritoryMap, GameSettings controllers; ContextActionResolver text). Disk and Studio sources match for the affected files. Agent Studio checks only; Director review pending; not committed or published. [Scope, checks and limits](GAME_PRESENTATION_SETTINGS.md#main-map-text-pass--2026-12-15).

The Director approved moving on to step 2.

## Kohl pinned to local 0.17.0; moderation retested — 2026-12-15

Kohl auto-update had delivered 0.21.0, which breaks the project addons (moderation staff pages, saved appearance, presentation settings, current-server row). Director approved turning it off: live Studio attribute `ServerScriptService.Kohl's Admin.Config.AutoUpdate` changed true → false; the bundled MainModule is 0.17.0. The setting is Studio-only, not in Git, and needs a place save. No source change or publication. [Evidence, defects and limits](MODERATION_PLAN.md#kohl-version-regression-and-moderation-retest--2026-12-15).

Next: decide how staff should see reasons whose author has left, then fix it; the Kohl advert follows. The lingering-tooltip and dead-hover defects are fixed in ModerationController and Studio tested; Director retest pending. All main screens were reviewed for GUI polish; the proposed first step is the main map screen.

## Project default Kohl appearance — 2026-10-21

Applied the Director's exported preset through KohlPrototypeTheme/AdminKohlThemeClient/AdminService plus a bounded, once-per-session appearance helper. All 60 exported fields matched in fresh Solo sessions with float tolerance; native derivations retained, audio excluded from the new visual Default, and old profile/delayed Settings precedence tested. Manual edits survive reopening/generated windows; fresh sessions restore the preset. Native normal/compact menus, unsubmitted Warning form and Export inspected. [Preset, implementation and actual evidence/limits](GAME_PRESENTATION_SETTINGS.md#project-default-kohl-appearance--2026-10-21). Asset URI/preload failures remain recorded; no substitutions, cloud record erasure, gameplay recoloring or Director UX acceptance. Prior local work/recovery preserved; no commit/push/publication. Next: Director checks the appearance in the intended published environment and resolves any asset-access discrepancy.

## Kohl Export Appearance — 2026-10-21

Implemented export-only Settings action using the existing native theme/components and effective unsaved preview state. Version 1 JSON includes resolved visual values, typed Roblox representations, project/vendor mapping and explicit limitations; permissions/records/audio/unrelated preferences excluded. No defaults, import, preferences or persistence changed. [Schema/usage and actual evidence](GAME_PRESENTATION_SETTINGS.md#export-appearance--2026-10-21). Agent Solo checks covered 60 fields, JSON/types, temporary 14→16 preview/restoration, full selection/scrolling and normal/compact windows; fixed discovered text-sizing/display truncation. Three affected sources compile/match stopped Studio, diff check passes; temporary test instances discarded, inactive source backups preserved locally. Published/Mac clipboard and Director acceptance remain unverified. Prior work preserved; no commit/push/publication. Next: Director can copy an export for a separately authorized default-appearance change.

## Actual cloud persistence and cleanup passed — 2026-10-16

Fresh player-free Studio Run sessions, normal server DataStoreService: universe10756019040/place77421850892463 identity matched; isolated key read nil; real ModerationStore.GetSettings read succeeded (nil/defaults, contents withheld); diagnostic UpdateAsync and uncached read matched; Stop/new Run preserved the exact marker and different runtime session; approved exact-key RemoveAsync succeeded and uncached read returned nil. Final Run stopped, command bar cleared; no mock backend, permanent fixture, security/config/source change or real moderation write. Native command-bar Run button worked after the keyboard shortcut's foreground-control failure. [Actual CLOUD Output](../docs/verification/cloud-persistence-output-2026-10-16.txt), [scope/evidence](../docs/verification/moderation-cloud-access-2026-10-16.json). Basic cloud access blocker resolved; full moderation mutation/rejoin/concurrency, filtering, notifications and published joins remain unverified. No Director acceptance, commit/push/publication.

## Cloud-access recheck blocked by Studio control — 2026-10-16

Fresh player-free Run started to avoid real directory writes. Normal server DataStore configuration and opt-in mock hook inspected; no mock installed. Read-only probe prepared, but computer control failed twice with `foreground window did not report a process id` after one window-binding recovery. No captured DataStore result or diagnostic write; cloud/cross-session persistence remains UNVERIFIED, not another cloud-denial result. Run may remain active; Stop discards any temporary read-only instance. [Exact evidence/next action](../docs/verification/moderation-cloud-access-2026-10-16.json). No security setting, source, real moderation record, commit/push/publication change.

## Political/AI expansion plan — 2026-10-15

Documentation only: [single expansion specification](POLITICAL_EXPANSION_PLAN.md) records Director requirements, unapproved recommendations, worked current-config examples and blocking decisions; Design/Decisions/Roadmap link to it. Forced-vassalage defeat supersedes elimination in future intent, not live code. Relevant disk contracts/configuration, arithmetic, links and whitespace checked; no Studio/runtime/gameplay or acceptance claim. Recommended first implementation milestone after decisions: non-player ruler identity plus functioning province delegation/AI appointment. Commit scope excludes accumulated moderation/source/evidence work and recovery assets.

## Players/Reports 100-match pagination — 2026-10-15

Replaced one-storage-batch pages with bounded, deduplicated 100-match UI pages and matching lookahead; native bottom Next, vertical/compact lists, retained retry/Continue, replayable server cursors and stale-search protection. Report removal restarts pagination without skipping; Servers unchanged. [Actual evidence/limits](MODERATION_PLAN.md#players-and-reports-pagination--2026-10-15): policy51, earlier two-record4/100-row13, final Solo client57 plus one server audit, five compiled/matching Studio sources. All persistence/filter/rank fixtures synthetic and Stop-discarded. Real cloud/multi-staff checks unavailable; Director acceptance pending. Prior work/recovery preserved; no commit/push/publication.

## Hide Kohl About and Market — 2026-10-15

Existing AdminKohlThemeClient now hides/disables both pages for every rank, guards remembered/shortcut reopening, selects an available authorized fallback and remounts reconstructed native Tabs. Fixed an observed native PageEnter/highlight race. About/donate UI callbacks cannot reopen pop-outs; other command/permission logic and vendor credits/license source stay intact. AdminService refreshes legacy client-addon copies. [Scoped evidence/screenshots](../docs/verification/kohl-hidden-tabs-2026-10-15.json).

Actual Solo creator47 checks and client-only synthetic native Moderator6 passed; remaining available native tabs/highlighting, reopening and actual typed About shortcut checked. Native-component reconstruction fixture passed. Both sources compile, stopped Studio fingerprints match and git diff --check passes. Not a second real staff account/published or full vendor hot-reload pass; no Director acceptance. Players/Reports availability, filtering and retries were not investigated/changed. Prior work/recovery preserved; no commit/push/publication.

## Chat UI, audited report removal and Servers search — 2026-10-15

Implemented chat-only CoreGui suppression with preserved custom /report; exact-ID report removal/confirmation, independent RemoveReport permission, durable original/removal audit and native COMMAND delivery; full native inventory JobId search with exact/partial/clear, current-server and honest unavailable states. [Actual evidence and limitations](MODERATION_PLAN.md#native-chat-report-removal-and-server-search--2026-10-15). Report-store20/settings7; retained warning30/log-policy8; actual Solo UI/failure/retry/log recovery, transport6/ordinary denial4 and synthetic search; eight source fingerprints/compile. No cloud/multiplayer/Director acceptance claim.

**Voice remains enabled and microphone visible.** Intended per-place values/setup reference are tracked, but auto-review rejected applying privacy settings. Director manual setting action and published verification remain required; see report. Prior work/recovery preserved; no commit, push or publication.

## Individual warning removal and audit — 2026-10-15

Implemented exact-event removal in native Warning history, separate RemoveWarn Settings/authority, active counts with intact originals, durable audited additions/removals and native COMMAND log delivery/deduplication. [Evidence, actual checks and limitations](MODERATION_PLAN.md#warning-removal-and-audit--2026-10-15). Store30, log-policy8 and permission-policy4 synthetic checks; actual Solo UI/failure/retry/No warnings/color/Logs, client5 + ordinary5, final-source8 and permission3 checks. Published cloud concurrency/filtering/delivery and Director acceptance remain unverified. Prior UI repairs/gameplay/recovery preserved; no commit/push/publication.

## Native moderation repair — 2026-10-15

Repaired actual Kohl navigation, Members-style Players/Reports, full-width inputs and self/current/departed/recorded reporting. Identity-only public lookup preserves staff/AdminBridge/filtering/durable-write boundaries. [Implementation, screenshots and actual checks/limits](MODERATION_PLAN.md#moderation-repair--2026-10-15). Store101/read-filter5 synthetic assertions; local multiplayer report-after-departure/private denials; final Solo lookup10 checks; native normal/compact/settings/error/retry inspection. MOD-CLOUD/MOD-UX remain outstanding; no Director acceptance, commit, push or publication. Prior work/recovery preserved.

## Moderation implementation — 2026-10-14

Implemented literal /report, independent report window, moderation storage/authority, staff Players/Reports/history/warnings, separate Kohl permissions and selectable IDs. [Implementation, checks and limitations](MODERATION_PLAN.md#implemented-moderation--2026-10-14). Two actual local clients used synthetic storage/filter/ranks; real cloud persistence/filtering/cross-server delivery remain NOT TESTABLE IN CURRENT ENVIRONMENT (Studio API access disabled). Agent checks are not Director acceptance. Gameplay/recovery preserved; no commit/push/publication. The earlier finalization's “moderation planned” statement is historical.

## Completed implementation finalization — 2026-10-14

Director-authorized main commit/push includes completed Vale32/naval/shared restart, all four buildings/Build drawer, Capital/damage/Repair/elimination/reset, passive markers, current prices, staff/current-server browser and Shift Lock configuration. [Finalization scope, checks, local exclusions and Studio limits](FINALIZATION.md#2026-10-14--completed-local-implementation-finalization); [source/evidence manifest](../docs/verification/completed-implementation-finalization-2026-10-14.json).61 changed/new sources syntax-compile and match live normalized source fingerprints; no new match/runtime acceptance. Old Capital scaffold/stage-price/replay reports are historical and superseded by their implementation reports. Moderation /report/Players/warnings remain planned. Published/multiplayer/human limitations are retained; no Director acceptance or Roblox publication. Disposable fixtures/adapters/recovery and ignored snapshots/tooling remain local by request.

## Building prices, native current server and Shift Lock — 2026-10-14

Implemented approved individual purchase/half-price Repair revision through existing shared config, current-session row within native Kohl Servers (Already here; Studio/non-routable fallback), and StarterPlayer.EnableMouseLockOption=false. Tracked PresentationBindings/early bootstrap enforce the property; Studio edit property is also false. Native Shift key left MouseBehavior Default in fresh Play with player.DevEnableMouseLock=false. No other shortcut changed. [Price evidence](BUILDINGS_BALANCE_PROPOSAL.md#purchase-price-revision--2026-10-14); [server-browser boundaries/limits](ADMIN_PERMISSIONS.md#native-kohl-current-server-row--2026-10-14); [manifest](../docs/verification/prices-servers-input-runtime-2026-10-14.json). Initial guard/fixture/adapter problems were corrected before passes; no Director acceptance or published routing claim. Prior local work/recovery preserved; no commit/push/publication.

## Province building markers — 2026-10-14

Implemented read-only Farm/Town/Castle/Capital province symbols, fixed geometry-contained slots, levels/Max, damage/Repair, inert ruins, hover and zoom simplification with existing camera/theme. Three affected sources match Studio; passive input, native select/pan, synthetic building/Repair/reset and front/transport coexistence evidence are recorded in [the building report](BUILDINGS_BALANCE_PROPOSAL.md#province-building-markers--2026-10-14). Human recognition/readability and real-client concurrent delivery remain unaccepted/unverified. Prior gameplay/recovery preserved; no commit/push/publication.

## Final building stage — 2026-10-14

Implemented Capital/relocation/live effects, independent capture damage/paid Repair, exactly-once elimination/personal surrender, retired troops, reconnect tombstones, spectator restart and reset through existing services/Build drawer. Earlier partial checkpoint is historical. [Rules, actual verification, fixes and remaining limitations](BUILDINGS_BALANCE_PROPOSAL.md#final-building-stage--capital-damagerepair-and-elimination--2026-10-14). Native UI and focused Solo/synthetic checks are not Director acceptance or real-account multiplayer passes. No commit/push/publication.


## Historical superseded final-building checkpoint — 2026-10-14

**PARTIAL — NOT PLAYABLE/COMPLETE.** Approved final-stage request is in the Director's attachment. Clarification: either foreign-realm land adjacency or an attacking naval landing on personal land permanently blocks that ruler's Capital placement/relocation for the remainder of the match; clearing the condition does not restore eligibility. Same-server restart clears blockers. This supersedes the agent's suggested active-war-only duration.

Disk BuildingConfig/BuildingPolicy now contain approved Capital costs/effect tables, exact half-price Repair quotes and40–60% capture-probability calculation. These helpers are not wired into live gameplay.20 pure policy checks and57 existing Town/Castle policy checks passed; both affected modules compiled; whitespace passed. Studio is open, but no current Capital source parity or runtime pass is established. No commit/push/publication.

Remaining: BuildingService Capital/damage/repair/relocation ledger and receipt validation; match-long event-driven blockers; battle-only capture transaction, deterministic finalization and coherent victory evaluation; elimination UserId tombstones/reconnect spectating and troop retirement; income/Prestige/combat effects; existing Build UI; targeted runtime/multiplayer verification. Preserve prior stage-two sources and all recovery assets. Next: inspect affected Studio sources against disk before wiring the authoritative transaction; do not interpret helper tests as lifecycle verification.

## Towns and Castles — 2026-10-14

Director-approved stage two:500 starting troops/base personal cap; additive personal Town capacity and selected-province exact10-troop prices; retained over-cap troops; Castle exclusive available-reserve backing, linear partial strength and no backing casualties. Implemented through existing Building/Economy/Military authority and contextual Build drawer; Farms retained. Shared restart clears buildings; transfer/disconnect retains levels. Capital/damage/Repair/elimination remain later work. [Rules, changed files, actual checks and limitations](BUILDINGS_BALANCE_PROPOSAL.md#stage-two--towns-and-castles-implemented--2026-10-14). Agent verification is not Director acceptance; synthetic actors are not real multiplayer. No commit, push or publication.


## 2026-10-14 — Farms and contextual Build stage

Implemented Farm total2/5/9/14/20 and approved20/35/60/100/160 purchases through BuildingService/Economy;100 starting Gold/base5, fractional six-second carry, existing themed Build drawer and restart clearing.49 pure checks,70 corrected synthetic Solo integration checks,12 final malformed-request checks and native normal/compact Build/Upgrade/Max evidence; twelve-source correspondence. [Evidence/limits](BUILDINGS_BALANCE_PROPOSAL.md#farm-stage-one--2026-10-14-implementation). Transfers intact; Repair deferred. Town/Castle next, Capital only after lifecycle approval. Recruitment/troops/capacity and other approved work preserved. Not Director-accepted; no commit/push/publication.

## 2026-10-14 — Town army-capacity plan revision

Documentation only: [plan](BUILDINGS_BALANCE_PROPOSAL.md)/[stats](BUILDINGS_REFERENCE_STATS.md) record approved500 start, additive personal Town capacity and exact10-Troop recruitment prices; revised previews/early-conquest risks and20500-cap/18000-Gold/4050-actual-authority examples. Configuration, arithmetic/link/whitespace/diff checks only; no Studio or runtime/gameplay changes. Next: decide capacity loss, betrayal overflow and damaged-Town effects alongside existing Castle/repair/elimination questions. Only task documentation committed; unrelated source/evidence/recovery remains local.

## 2026-10-14 — Building reference stats and latest plan revision

Documentation only: revised [plan](BUILDINGS_BALANCE_PROPOSAL.md), added [stat sheet](BUILDINGS_REFERENCE_STATS.md), linked latest future authority. Fixed Farms, local Town batch recommendation, fixed Castle support and conditional modifiers replace conflicting plans. Focused config/decimal arithmetic/link/diff checks; no Studio/runtime/gameplay/UI changes. Next: approve numeric/support/capacity/repair/elimination policies before implementation. Only this task documentation is committed; unrelated Vale/naval implementation/recovery remains local.

## 2026-10-14 — Buildings plan revised to Director direction

Documentation only: [proposal](BUILDINGS_BALANCE_PROPOSAL.md) records approved100-start/5-base economy, additive Capital progression and captured-building Repair; revised increasing prices/Farm values, low-income pacing and explicitly unapproved lifecycle/theme decisions. Relevant configuration/arithmetic/link/whitespace checks; no Studio/runtime session or gameplay/UI changes. Next: Director repair/strength/lifecycle decisions before implementation. This task authorizes a documentation-only main commit/push; accumulated Vale/naval source/evidence changes remain local.

## 2026-10-13 — Vale32, automatic naval, shared restart and staff routing

Implemented the approved replacement: three islands/32 provinces, land-priority automatic coastal departure, existing authoritative naval lifecycle and cosmetic fronts, connected-player same-server restart votes, generation-isolated resets and trusted Kohl staff discovery/routing. Current evidence: 101 sources compile, 364 pure assertions, Solo 77, corrected three-client server 60/client 16/16/17, native desktop flows and disconnect-triggered restart. Final scoped Studio equality: 47 sources; ignored current snapshot saved. [Report and limitations](CONQUEST_VICTORY.md#vale32-automatic-naval-and-shared-restart--2026-10-13). Actual late join and published staff routing remain unverified; not Director-accepted. Prior work/recovery preserved. No commit, push or publication. Next: targeted late spectator check, published routing and Director visual/pacing review.

## 2026-10-13 — Vale coastlands and naval conquest

Implemented explicit coastal/water geography (same16 IDs), validated straight transports with locked launch/arrival-only defense, and concave-clipped cosmetic fronts in existing map/UI.67 policy checks, three-client lifecycle/privacy and focused native normal/compact checks; timing-fixture corrections and remaining human/published limits preserved. [Report](CONQUEST_VICTORY.md#vale-coastlands-naval-transport-and-conquest-fronts--2026-10-13). Agent verification is not Director acceptance. Prior work/recovery preserved; no commit, push or publication.


## 2026-10-13 — Accumulated work finalization

Director authorized normal main commit/push. All95 production Luau sources compile; diff/credential/fixture/artifact checks passed, prior system evidence reused. Source/config/docs/screenshots/fixtures included; Studio assets and ignored snapshots/recovery remain local. Published replay, human acceptance and other backlog limits preserved. [Coverage/checks](FINALIZATION.md#2026-10-13--accumulated-implementation-finalization). No Roblox publication.


## 2026-10-13 — Vassalage combat bonuses

Implemented configurable immediate-liege subject and personal-land defense modifiers at mechanical resolution; own themed Military/Realm presentation.15 policy checks, focused Solo synthetic offense/defense/nested betrayal/boundary and compact/normal layout evidence: [report](OPENFRONT_PLAYABILITY_REVIEW.md#vassalage-combat-bonuses--2026-10-13). Troop ledgers/casualty counts/authority and prior work preserved. Not Director-accepted; human balance/readability and focused real-player delivery remain. No commit, push or publication.


## 2026-10-13 — Liege permissions, autonomy and betrayal

Implemented direct-subject grants, private strict-greater autonomy and quoted conserved betrayal; nested defender is former direct liege, not ancestor. Focused pure, three-client, native normal/compact, casualty/result/freeze and final same-turn regression evidence in [report](OPENFRONT_PLAYABILITY_REVIEW.md#liege-permissions-autonomy-and-betrayal--2026-10-13). Fixture setup corrections recorded; prior admin/GUI/recovery preserved. Implemented/agent-tested, not Director-accepted; POLITICS-UX/NET remain. No commit, push or publication.


## 2026-10-13 — Fixed-stop recruitment

Replaced numeric/Max recruitment UI with shared themed25/35/50/75/100 bar, whole affordable Gold preview and explicit correlated Recruit; server cost/funds/freeze validation retained.66 pure checks, compilation, native click/drag/recruit, duplicate-ID suppression, synthetic stale-funds rejection/retry, zero rounding, compact theme/layout and targeted freeze evidence: [report](GUI_UX_SPRINT.md#fixed-stop-affordable-recruitment--2026-10-13). Fixture timing/capability corrections and affected feedback repair recorded. Not Director-accepted; real network/touch checks remain unverified. Prior work/recovery preserved; no commit, push or publication.

## 2026-10-13 — Requester-only Play Again

Implemented Director-selected fresh reserved server route and compact themed result actions; requester-only server authority, duplicate protection, correlated failure/retry and final-map inspection preserved.39 pure assertions, four-source compilation, seeded Solo freeze/lifecycle and normal/compact themed UI checks passed. Synthetic transport states are not published teleport verification; **REPLAY-PROD NOT TESTABLE IN CURRENT ENVIRONMENT**, **REPLAY-UX DIRECTOR VERIFICATION REQUIRED**. [Evidence and next step](CONQUEST_VICTORY.md#requester-only-play-again--2026-10-13). Prior work/recovery and a new ignored local snapshot preserved. Not Director-accepted; no commit, push or publication.

## 2026-10-13 — Political authority and council membership foundation

Implemented approved personal-land/Total authority and up to five eligible direct-subject seats, immediate vacancies/invalidation, continuous10%/30s replacement and match-end membership preservation. Server-only scores/timers; player-scoped alphabetical membership; compact themed Realm section. No permissions, voting or communication changes. Focused policy, three-client synthetic setup, privacy, theme/layout, native scroll, disconnect and cutoff evidence: [report](OPENFRONT_PLAYABILITY_REVIEW.md#political-authority-and-council-foundation--2026-10-13-implementation). Agent verification is not Director acceptance. Next: human UI review and six-plus connected-ruler service scheduling scenario. Prior work/recovery preserved; no commit, push or publication.

## 2026-10-13 — Rank Gold and fixed-stop commitments

Implemented personal current-rank Gold bonuses with fractional carry and existing payout/freeze rules; replaced review/active numeric commitment with five-stop themed bars and acknowledged-edit Ready gating. Focused pure/Studio checks, synthetic scope and remaining UI/network limitations: [report](GUI_UX_SPRINT.md#rank-gold-bonuses-and-fixed-stop-commitments--2026-10-13). Not Director-accepted. Prior local work preserved; no commit, push or publication. Next: human readability/interaction review.

## 2026-10-13 — Personal Prestige and map-scaled titles

**IMPLEMENTED — AUTOMATICALLY CHECKED — STUDIO SOLO/LAYOUT AND THREE-CLIENT TESTED — NOT DIRECTOR-ACCEPTED.** Approved20/min personal conquerable earning with fractional transfer/lifecycle/cutoff accounting; once-resolved map defaults (.125/.3125/.625, ×50), validated explicit overrides, unchanged sequential cumulative subtree eligibility. Existing Titles/resource theme shows actual income/requirements/freeze. 217 pure assertions, eleven-source/six-fixture compilation,96 server and94 cumulative client assertions,140 layout checks and ordinary Duke/King/Emperor without grants passed. Prior admin/GUI/planning/recovery preserved. Final current saved-place decode confirms eleven-source correspondence and disabled archived fixtures; post-stop command output itself was unavailable. Next: Director human pacing/readability review. Evidence/pacing/limitations: [report](OPENFRONT_PLAYABILITY_REVIEW.md#prestige-earning-and-map-scaled-titles--2026-10-13). Human pacing, touch and published-account reconnect not accepted/tested. No commit, push or publication.

## 2026-10-13 — Playable match and GUI consistency

**IMPLEMENTED — AUTOMATICALLY COMPILED — STUDIO SOLO/LAYOUT AND THREE-CLIENT REGRESSION TESTED — NOT DIRECTOR-ACCEPTED.** Native ordinary Solo conquest/income/recruitment reached natural 12/16 Domination, with no admin/seed/forced outcome/timer override; final freeze/inspection worked. Shared component admission, real GothamSSm family, Messages roles, scrollable/measured Titles and captions unified active presentation; fixed compact caption/title clipping and stale frozen Economy countdown. Prestige earning remains absent/unresolved; no requirements bypassed. AGENTS links mandatory GUI rules to the concise existing settings/theme reference. Current evidence, surface coverage, local ignored snapshot, limitations and Director walkthrough: [GUI_UX_SPRINT.md](GUI_UX_SPRINT.md#playable-match--gui-consistency-milestone--2026-10-13). Prior admin/province/planning/recovery work preserved. Next: Director human multiplayer/visual/audio review; separately specify Prestige earning. Uncommitted/unpushed; no publication.

## 2026-10-11 — Province decision clarity milestone

**IMPLEMENTED — AUTOMATICALLY CHECKED — STUDIO SOLO/LAYOUT AND THREE-CLIENT TESTED — NOT DIRECTOR-ACCEPTED.** Added existing-rule legal target/blocked-selection cues, direct-owner/realm legend and root warfare labels, authoritative-snapshot realm Domination progress, honest reservation/lock/calculated-result wording, off-screen event locate and on-screen Recenter. Existing drawers reserve map space; radial pass-through remains intact. Gameplay authority, calculations/timers/freeze and hidden-state contracts unchanged. Evidence, source/Studio coverage, fixture corrections and remaining checks: [CONTEXTUAL_MAP_INTERACTION.md](CONTEXTUAL_MAP_INTERACTION.md#province-decision-clarity-milestone--2026-10-11). Prior admin/planning/recovery work preserved. Next step: Director desktop walkthrough/readability assessment; touch and real-account transport remain unverified. Uncommitted/unpushed; no publication.

## 2026-10-11 — Strategy admin command audit

**IMPLEMENTED — AUTOMATICALLY CHECKED — STUDIO SOLO TESTED — NOT DIRECTOR-ACCEPTED.** Audited 302 effective Kohl definitions; disabled 155 explicit character/world commands recoverably, retained moderation/settings/mixed-use tools, and added inspectrealm/checkledgers/seedbattle through AdminBridge. Permissions and match freeze unchanged. Final matrix: 1,080 server assertions, 155 client denials, four real unauthorized remote requests with zero Bridge calls; source parity and six-file compilation passed. Original sources/config and disabled fixtures preserved in ServerStorage recovery. Existing mute/unmute client RBXSystem notice error remains a documented vendor limitation; published accounts, persistence and multiple simultaneous clients were not verified. Details, inventory, replay and next steps: [ADMIN_PERMISSIONS.md](ADMIN_PERMISSIONS.md). Uncommitted/unpushed; no Roblox publication.

## 2026-10-11 — Workflow and coverage audit

Documentation-only: consolidated operating rules/context routing in AGENTS.md, reduced Cursor rules to that entry point, recorded Git/Studio/snapshot/external coverage in Architecture and updated active policy links. Historical decisions/acceptance remain intact; older layout/tool claims are explicitly historical.

Checks: clean starting main matched GitHub advertised main; read-only Studio Explorer/properties inspected; latest saved-place hash rechecked; Git/search commands and documentation diff/link checks run. No gameplay source changes, sync/export, runtime suite or new Director acceptance. External Luau compiler unavailable; live source/property parity and published/cloud freshness remain unconfirmed. Coverage/evidence: [Architecture](../docs/ARCHITECTURE.md#repository--studio-coverage). No remaining workflow blocker; next development task starts with AGENTS task routing and establishes coverage for its affected system. The audit initially left changes uncommitted/unpushed; the subsequent finalization request authorizes committing and pushing this documentation cleanup.

## 2026-10-11 — Final preservation on main

Finalization only: current implementation was already committed and main matched origin/main. All 77 production sources compile and exactly match the final saved Studio place; retired GUI/test assets are inactive or absent from active roots, and recovered bootstraps remain disabled. Documentation/evidence records the final state; no new gameplay, UI development or Director acceptance. Studio is closed; prior native radial input verification remains the runtime evidence. See FINALIZATION.md for intentionally local-only snapshots and existing limitations.

## 2026-10-11 — Radial input layering

**IMPLEMENTED — AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Decorative radial background/heading passes map input; only action buttons block it. Native empty-area selection, center drag/zoom and Info/Conquer/Military/Realm hover/click passed in Studio. Existing appearance, animation and gameplay remain unchanged. See GUI_REDUNDANCY_CLEANUP.md for evidence; commit/normal push to main authorized.

## 2026-10-10 — GUI redundancy migration

**IMPLEMENTED — AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Primary navigation is Map, Realm, Titles, Economy, Messages and Players. Territory, Diplomacy and Military are contextual; twenty obsolete Studio objects are archived outside active GUI. Existing controller/service flows are preserved. CanvasGroup transitions respect existing animation/opacity settings and dismiss input immediately. Final source parity: 77/77; three actual clients: 65 cumulative assertions plus both remaining clients' Victory checks; VGA/HD720/wide at 0.9/1/1.1 passed. Native Back, click-through prevention, pan/zoom, conquest, offers and post-match inspection checked. See [GUI_REDUNDANCY_CLEANUP.md](GUI_REDUNDANCY_CLEANUP.md). Director feel/readability and existing real-account chat checks remain pending. Commit/normal push to main authorized; no Roblox publication.

## 2026-10-10 — Contextual map interaction and attention markers

**IMPLEMENTED — AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Province selection now opens semantic map actions and one focused review drawer; full navigation remains available. Initial War/Conquer commitment uses the existing Military path. Map attention aggregates unread communications, incoming offers, local wars and battle results with deterministic province anchors. No authoritative gameplay or rule changes. Verification includes 31 pure policy assertions, three actual Local Server clients, mouse routing/cleanup/pan/zoom, Solo conquest and VGA/HD720/wide scale checks. Native real-account chat filtering/privacy and Director usability acceptance remain outstanding. See [CONTEXTUAL_MAP_INTERACTION.md](CONTEXTUAL_MAP_INTERACTION.md). Commit and normal push to main authorized; no Roblox publication.

## 2026-10-10 — Creator game presentation settings and GUI audio

**IMPLEMENTED — AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Native GAME UI/GAME AUDIO categories extend installed Kohl v0.17.0 through an isolated project addon; vendor source and personal saved appearance remain unchanged. Owner/creator edits server-wide validated runtime settings; GameTesters/SuperAdmins view only; real spoofed requests are rejected. GothamSSm default matches the inspected active FontFace. Dynamic theme application, semantic audio, safe density and text reflow are integrated without gameplay changes. Verification: 161 server assertions, 99 final owner-client assertions, three-client replication/remote denial and 252 min/default/max layout assertions across VGA/HD720/wide profiles. Persistence remains future work because no game persistence infrastructure exists. See [GAME_PRESENTATION_SETTINGS.md](GAME_PRESENTATION_SETTINGS.md). Commit/push to main authorized; no Roblox publication.

## 2026-10-10 — GameTester SuperAdmin permission update

Implemented the explicitly requested allowlist additions and trusted server Kohl SuperAdmin+ alternative in the central admin gate. All 21 existing GameTester commands share that gate; unrelated Kohl permissions remain unchanged. Targeted Studio verification covers effective rank, allowlist, revocation, malformed requests, real remote denial despite spoofed client attributes/arguments, and authorized command/help execution. See [ADMIN_PERMISSIONS.md](ADMIN_PERMISSIONS.md) for evidence and limitations. No gameplay mechanics or permanent ranks changed; no additional Director acceptance or Roblox publication.

## 2026-10-10 — Repository baseline finalization

Director approved preserving the current implementation and explicitly authorized one commit and a normal push to the existing branch. This does not promote agent-only checks to Director acceptance. All 65 disk sources matched Studio; all compiled; targeted running-client smoke verified map/navigation, Unclaimed militia UI, Tab transitions and Domination initialization. Archived recovered executables are disabled; one active Communications service/controller remains. Final offline snapshot: `docs/verification/finalized-baseline-2026-10-10.rbxl`. Reports retain real-account Communications and human balance/acceptance limitations. No new feature, redesign, gameplay change or Roblox publication. See [FINALIZATION.md](FINALIZATION.md).

## 2026-10-10 — Unclaimed conquest and Domination V0.x

**IMPLEMENTED — AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Explicit Director authorization supersedes the earlier Unclaimed/design-only restriction for this scope. Territory-owned configurable persistent militia, normal military conquest, event-driven 70% realm Domination, exactly-once result, competitive freeze and inspectable final state are complete on disk and Studio. Solo mouse flow, three-client Local Server outcomes, stale targets, disconnects, fealty/independence recount, no-loot and HD720/VGA checks passed. 65 sources compile; 24 pure checks and 32 first-stage multiplayer assertions passed. Final 25 changed sources match Studio; recovery assets preserved; local place saved. See [CONQUEST_VICTORY.md](CONQUEST_VICTORY.md) for evidence and limits. Human balance/playtest and Director acceptance remain pending. No commit, push or publication.

## How to use this tracker

### 2026-10-09 takeover investigation

Communications recovery audit completed: see [COMMUNICATIONS_RECOVERY_AUDIT.md](COMMUNICATIONS_RECOVERY_AUDIT.md). Reviewed complete candidate and supporting changes against the frozen design; exercised three-client Local Server scenarios and preserved supplemental evidence. Recommendation **B: salvage selected parts and rebuild the rest**, based on native transport/moderation divergence, reproduced Alliance revocation and Council cleanup defects, and clipped GUI. Original five-script sources verified unchanged after tests. No gameplay integration, implementation acceptance, or design change; production account/filtering behavior remains unverified and provenance unresolved.

Agent ran Studio Play Solo and a two-client Local Server; observed map navigation, Gold/recruitment, Alliance accept/break, NAP decline, vassalage acceptance, title establishment, and combat arithmetic self-test. **Live Studio materially differs from this checkout:** existing Communications service/controller/config, dependencies, GUI, and admin commands are present despite disk design-only status. Provenance is unresolved. A partial five-script preservation snapshot and detailed evidence/limitations are linked in `AI/TAKEOVER_REPORT.md`. No gameplay source edits or new Director acceptance; deferred MIL-MP statuses unchanged. Reconcile versions before synchronizing or implementing.

Use [AGENTS.md](../AGENTS.md) for task-dependent reading, development loop, concise work records and verification policy. This tracker owns state and dated evidence; linked reports hold details. Historical/deferred checks are not new passes.

## Environment setup

Historical foundation evidence does not guarantee current connectivity. See the [coverage audit](../docs/ARCHITECTURE.md#repository--studio-coverage).

- [x] Cursor local agent configured
- [x] Roblox Studio MCP connected and tested
- [x] Script Sync configured and tested
- [x] Git repository initialized
- [x] `.gitignore` added
- [x] Temporary Script Sync test removed (`ServerScriptService/VibeCodingSyncTest.luau`)
- [x] Private GitHub repository published

## Game architecture

- [x] Define GUI-first game architecture (`docs/ARCHITECTURE.md`)
- [x] Source-controlled folder layout created and verified on disk
- [x] Client disk path corrected to root `StarterPlayerScripts/` (duplicate `StarterPlayer/` removed; verified on disk)
- [x] Verify Script Sync folders appear in Studio (placeholder modules materialize reserved folders; bootstraps still match disk)
- [ ] Plan core screens, flows, and data ownership
- [x] Implement initial architecture in synced Luau source (Phase 1 bootstrap: thin bootstraps, reserved folders, `_Placeholder.luau` only; verified on disk and in Studio). This is **not** gameplay implementation.

## Phase 1 status

- [x] **Phase 1 — Foundation & Architecture: COMPLETE** (audit: PASS WITH MINOR CLEANUP; documentation cleanup verified). Ready for the first gameplay prototype **when directors authorize it**.
- [x] Political Hierarchy V0.1 **accepted / complete** (directors confirmed Local Server + 2 Players). Human Independent Lords, voluntary vassalage, rank/cycle validation, tree preservation, 30s request TTL, prototype GUI, temporary disconnect cleanup, dual accept/decline notices. Player-facing term is **Vassalage**.
- [x] Territory / Map Foundation V0.1 **accepted / complete** (directors confirmed two real Studio clients: unique starts, Unclaimed remainder, select/info, pan/zoom, vassalage map recolor with holder vs realm distinction, gold selection ring, disconnect Unclaimed and hierarchy cleanup). Political Hierarchy V0.1 remains accepted. Warfare, claims, economy, AI, and other deferred systems **not** included.
- [x] Title Progression V0.1 **accepted / complete** (directors confirmed Local Server + 2 Players: both Lords; vassalage; greater-realm count 2/2; server-side 100 test Prestige; on-screen Establish Duchy; Player1 became Duke; prestige not spent; Player2 saw the rank; liege/vassals/land intact; territory info and map visualization correct; pan/zoom/select regression pass). Vale test thresholds remain Duke 2/100, King 5/250, Emperor 10/500. Incoming vassalage uses `VassalageOfferOverlay`. Political Hierarchy V0.1 and Territory / Map Foundation V0.1 remain accepted. Real Prestige economy, title-loss, warfare, claims, AI, and other deferred systems **not** included.
- [x] Prototype GUI layout stability (maintenance): right-side Hierarchy + Title use assigned regions; title rank/content updates do not reflow primary panel geometry; hierarchy fills down to a fixed-height title footer. Map click-through layering preserved. Not a new gameplay system.
- [x] Prototype GUI theme consistency (maintenance): Hierarchy, Title, TerritoryInfo, Vassalage overlay, and ResultToast share `PrototypeGuiTheme`. Layout stability and input layering preserved. Not a new gameplay system.
- [x] Prototype GUI maintenance batch **director-verified / complete** (input layering, layout stability, unified theme, pan/zoom `gameProcessed` correction). Future prototype GUI must respect those rules. Not a new gameplay system.
- [x] Diplomacy V0.1 **accepted / complete** (directors confirmed Local Server multiplayer: independent human rulers and subject behavior). Human GUI offer → real second-client overlay; Alliance Accept; NAP Accept; Alliance/NAP Decline; Alliance + NAP coexistence; independent Break; both clients updated after agreement changes; 30s pending expire; subject read-only diplomacy; loss of independence dissolves external diplomacy with no transfer to the new liege; disconnect of an independent ruler with active diplomacy removes that ruler and dissolves the survivor’s agreements; diplomacy remains rooted at the independent greater-realm ruler. No observed regression to hierarchy, territory/map, title progression, GUI layering, pan/zoom/select, or prototype theme/layout. Political Hierarchy V0.1, Territory / Map Foundation V0.1, and Title Progression V0.1 remain accepted. Warfare, opinion, vassal diplomatic autonomy, and other deferred systems **not** included.
- [x] Warfare / Conquest V0.1 **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (V0.1 only; not a complete military game). Director-verified PASS: valid adjacent declaration; non-adjacent rejection; duplicate/matching active-war rejection; attacker victory and target-territory transfer; defender victory with ownership unchanged; simultaneous competing wars against the same target; stale-war cleanup after another attacker captures the target; loss of independence during an active war terminates the war; the new liege does not inherit that war; defender-root disconnect terminates the war without conquest; attacker-root disconnect terminates the war without conquest (most recent: Player1 attacker vs Player3 defender, target frostfield; remaining client “War cancelled (left the match).”; ordinary Territory UI no active wars; no transfer); disconnect cleanup leaves no active stale war; ordinary Warfare GUI player/realm-relevant; admin InspectWars remains global; AdminBridge ResolveWar uses `WarfareService.DebugResolveWar`. Hierarchy, Territory / Map, Title Progression, Diplomacy V0.1, and prototype GUI maintenance remain accepted / director-verified.
- [x] Economy / Resources V0.1 **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (V0.1 Gold foundation only; not a complete economy). `EconomyService`; start 150; Vale 10 Gold/min `baseGoldIncome`; global 6s tick; direct-owner income; Unclaimed pays nobody; conquest future-income only; subject Gold preserved; no liege tax; spend/overspend; disconnect Gold wipe. Ordinary HUD is player-relevant. Kohl inspectgold/setgold/addgold/spendgold via AdminBridge. Prestige remains Title test Prestige. Influence deferred. Tall-vs-wide and delegated greater-realm authority remain **future**. Landless-liege political consequences remain unresolved and are **not** part of this acceptance.
- [x] Military / Armies V0.1 **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1 scope only; not a complete military game; not V0.2). Eighteen ordinary Director PASSes recorded below (2026-08-24). Eight MIL-MP overlay/race cases remain **DEFERRED** in `AI/PLAYTEST_BACKLOG.md` (deferred ≠ PASS; not a V0.x progress blocker). Privileged `resolvewar` unwind/reject is Agent-verified. Hidden rolls/commits are admin/debug only.
- [x] Player communications / chat **PRE-V0.5 REQUIRED — IMPLEMENTED — PARTIALLY AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Recommendation B replacement and personal-territory Direct are implemented. Real-account peer filtering/privacy and observer delivery remain outstanding. See `AI/COMMUNICATIONS_IMPLEMENTATION.md` and `AI/PLAYTEST_BACKLOG.md`.
- [x] Admin / Testing Infrastructure V0.1 **Kohl live for current AdminBridge ops — not a complete admin product.** Official @Scripth Kohl's Admin is in the place. GameTester chat/command-bar commands: adminhelp, inspectwars, inspectterritory, inspectruler, setowner, setprestige, inspectgold, setgold, addgold, spendgold, inspecttroops, settroops, addtroops, inspectmilitary, inspectcontest, resolvewar. Kohl owner/ruler tokens use `adminOwnerToken` / `adminRulerToken` (raw parse + player suggestions; SetOwner also suggests `unclaimed`) so `;setowner <id> unclaimed` reaches AdminBridge. **Director-verified PASS (2026-08-24 Local Server):** autocomplete showed Player1, Player2, Player3, and `unclaimed`; `setowner` and `setgold` worked. Not a new unclaim gameplay system. **Studio-only:** Local Server synthetic UserIds `< 0` pass `AdminConfig.IsGameTester`; published servers now require the allowlist OR trusted Kohl SuperAdmin+. Project-owned themed feedback (ResultToast + AdminInspectPanel). Kohl addon `run` returns nothing (no gsub boolean error); prototype theme Fonts are `Font` datatypes (no FontFace EnumItem spam). `AdminDebug.Invoke` and `*Debug` folders remain. Kohl SuperAdmin+ qualifies under the 2026-10-10 Director ruling; lower ranks require the allowlist. Warfare V0.1 is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED**. Economy V0.1 is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (Gold foundation only). Military / Armies V0.1 is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1 scope).

## Project knowledge

Document-creation checkpoints below are historical; dated implementation entries and linked reports govern current state.

- [x] `AI/GAME_DESIGN.md` created (structured placeholders; verified on disk)
- [x] `AI/ROADMAP.md` created (16 phases; Phase 1 complete; current authorized design milestone: Communications V0.x freeze)
- [x] `AI/PLAYTEST_BACKLOG.md` — canonical **V0.5 Playtest Verification Backlog** (deferred ≠ PASS)
- [x] Initial multiplayer game vision / design bible v0.1 written into `AI/GAME_DESIGN.md` (verified on disk; no gameplay implemented)
- [x] Political Hierarchy Design V0.1 specified/documented (`AI/GAME_DESIGN.md`, `AI/DECISIONS.md`) — **V0.1 prototype accepted** after two-client accept and decline verification
- [x] Design checkpoint (maps, title progression, naming, economy, monetization, performance) specified/documented — map and title V0.1 implemented separately; naming/monetization still not implemented; **Economy / Resources V0.1** is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (Gold foundation)
- [x] Territory / Map Foundation V0.1 specified, implemented, and **accepted / complete** (`AI/GAME_DESIGN.md`, `AI/DECISIONS.md`) after two-client director testing
- [x] Title Progression V0.1 specified, implemented, and **accepted / complete** (`AI/GAME_DESIGN.md`, `AI/DECISIONS.md`) after two-client director testing
- [x] Diplomacy V0.1 specified, implemented, and **accepted / complete** (`AI/GAME_DESIGN.md`, `AI/DECISIONS.md`) after director Local Server multiplayer verification
- [x] Warfare / Conquest V0.1 **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (`AI/GAME_DESIGN.md`, `AI/DECISIONS.md`). V0.1 only; future military systems must build on this authority.
- [x] Economy / Resources V0.1 **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (`AI/GAME_DESIGN.md`, `AI/DECISIONS.md`). Gold foundation only; tall-vs-wide and delegated greater-realm authority remain future architecture.
- [x] Military / Armies V0.1 **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (`AI/GAME_DESIGN.md`). Ordinary V0.1 war resolution through Military battle feeding Warfare. Deferred MIL-MP overlay cases remain in `AI/PLAYTEST_BACKLOG.md` (deferred ≠ PASS).
- [x] Player communications / chat **PRE-V0.5 REQUIRED — IMPLEMENTED — PARTIALLY AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Recommendation B replacement and personal-territory Direct are implemented. Real-account peer filtering/privacy and observer delivery remain outstanding. See `AI/COMMUNICATIONS_IMPLEMENTATION.md` and `AI/PLAYTEST_BACKLOG.md`.
- [x] Admin / Testing Infrastructure V0.1: official Kohl loader installed; listed AdminBridge commands live for GameTester UserIds; Studio debug fallback preserved.
- [ ] Confirm a full 0.1 feature freeze beyond the political-hierarchy prototype priority

## Economy / Resources V0.1 — director-accepted (2026-08-24)

**Status:** **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED.** This accepts **Economy / Resources V0.1 only** (Gold foundation). It is not a complete economy.

**Director-verified PASS (Local Server):**

- Multiplayer start **150 Gold**; both clients shared the same global 6-second payout countdown; one-territory income as specified
- Direct-owner **10 Gold/min**; **+1** per tick per owned land; two lands **+20 / +2**; three lands **+30 / +3**
- Warfare conquest transferred the target; **treasury not stolen**; future income followed new direct owner; landless defeated ruler **+0 Gold/min** and treasury stopped increasing
- Direct ownership transfer redirected future income; old owner’s Gold stayed intact
- Player3 vassal of Player1: **kept personal Gold**; still **+10 / +1** from their own land; Player1 got **no** liege share; no reset/merge/tax
- Unclaimed land pays **nobody** (income +0 after last holding removed; Gold stopped increasing; ownership restorable via existing `SetOwner` / `;setowner … unclaimed`)
- **Spend / overspend:** Player2 at 209 Gold, 0 income; `;spendgold Player2 500` → `Insufficient Gold.`, balance **209**; `;spendgold Player2 100` → `Spent 100 Gold.`, balance **109**; no partial spend; no negative
- **Disconnect Gold wipe:** Player2 disconnected with 109 Gold; Player1/Player3 did **not** receive it; they continued only territorial income; Player2’s war cancelled by Warfare disconnect cleanup; no inheritance

**Kohl raw-target autocomplete / admin UX:** **DIRECTOR-VERIFIED PASS** (Local Server). `adminOwnerToken` / `adminRulerToken`; suggestions listed Player1, Player2, Player3, and `unclaimed` on `setowner`; `setowner` and `setgold` worked. Suggestions are not authority. Not a new unclaim gameplay system.

Landless liege with surviving subjects is a **separate unresolved hierarchy/title case**, not an Economy bug.

Studio / Local Server / MCP sessions remain **development verification**, not the first real playtest.

**Git:** Director will commit/push in GitHub Desktop. Agents must not commit or push unless asked.

## Warfare / Conquest V0.1 — director-accepted (2026-08-24)

**Status:** **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED.** This accepts **Warfare V0.1** war-lifecycle authority. It is not a complete military game. **Military / Armies V0.1** **supersedes** same-target multiplicity and is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1 scope; deferred MIL-MP rows remain).

**Director-verified PASS:**

- valid adjacent war declaration
- non-adjacent declaration rejection
- duplicate/matching active-war rejection
- attacker victory and target-territory transfer
- defender victory with ownership unchanged
- simultaneous competing wars against the same target territory (**historical Warfare V0.1 PASS**; same-target multiplicity **superseded** by Military / Armies V0.1)
- stale-war cleanup after another attacker captures the target
- loss of independence during an active war terminates the war
- the new liege does not inherit the former independent ruler's war
- defender/root disconnect terminates the active war without conquest
- attacker/root disconnect terminates the active war without conquest
- disconnect cleanup leaves no active stale war
- ordinary Warfare GUI uses player/realm-relevant war information
- admin InspectWars remains intentionally global
- AdminBridge ResolveWar continues to use WarfareService's authoritative debug resolution path

**Most recent disconnect mirror test:** Player1 attacker vs Player3 defender, target frostfield; active war confirmed before disconnect; Player1 disconnected while the war was active; remaining client received “War cancelled (left the match).”; ordinary Territory UI reported no active wars afterward; no conquest/ownership transfer.

**Previous disconnect test:** defender disconnected during an active war; war terminated; no conquest; no stale active war remained.

**Previous political-state test:** Player2 was an independent defender in an active war; Player2 became a vassal of Player3; the active war terminated; Player3 did not inherit Player2's war.

Studio / Local Server / MCP sessions remain **development verification**, not the first real playtest.

**Git:** do not commit or push unless directors authorize.

## Military / Armies V0.1 — director-accepted (2026-08-24)

**Status:** **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED.** This accepts **Military / Armies V0.1 ordinary scope only**. It is not a complete military game and is not V0.2. Agent verification is not Director verification. Do not ask the Director to repeat these PASSes unless a concrete contradiction appears.

**Director-verified PASS (18):**

1. Last Battle summary readability (~20s; territory; VICTORY/DEFEAT; own/enemy committed; own casualties/survivors; ResultToast vs panel roles; new war overrides)
2. Attacker explicit commitment 0 + Ready → cancel; notice `Attack cancelled: you committed 0 Troops.`; no battle; no Last Battle; Troops unchanged; cooldown
3. Defender 0 / unopposed attacker victory (nonzero attacker); transfer; Last Battle enemy 0; 0 casualties; survivors = attacking force
4. Commitment editing while unlocked (global Total / Available / Committed)
5. Over-Available input: reject illegal amount; last valid intermediate auto-submit **accepted as-is for V0.1** (not a remaining UX fix; ugly OK, confusing is not)
6. Recruit after lock: Total/Available rise; locked commitment unchanged
7. Timeout / AFK: accepted commitment preserved; AFK opponent 0; battle proceeds; Last Battle/ownership coherent
8. 10s post-war cooldown (server: no immediate redeclare)
9. Post-war cooldown live UI refresh (selected territory flips back to Declare War without reselect)
10. Casualty / ledger after battle (example: 760 − 187 = 573; 187 + 313 = 500)
11. Multiple simultaneous wars / global overextension (no dual-use of the same Troops)
12. Selected-territory active-war Military context (independent wars, timers, presentation)
13. Territory-contextual Last Battle (example Brightfen/Duskfen; no cross-contamination)
14. Duplicate war on same territory rejected (`Already contested.`)
15. Defender victory / ownership unchanged; attacker Last Battle DEFEAT
16. Attacker victory / ownership transfer (example Duskfen; toast + Last Battle VICTORY; 92 + 708 = 800)
17. Pre-battle enemy commitment secrecy (locked 237 not shown to opponent; “Opponent preparing forces”)
18. Never-interacted attacker 55s cancel (Brightfen; toast `War cancelled (attacker did not commit).`; no battle; no Last Battle; ownership unchanged; Troops 862/862/0; idle Military; target post-war cooldown / disabled Declare)

**Ordinary Director checks remaining:** none.

**Deferred (not PASS, not V0.x progress blockers):** `AI/PLAYTEST_BACKLOG.md` **MIL-MP-01, MIL-MP-02, MIL-MP-03, MIL-MP-04, MIL-MP-05, MIL-MP-07, MIL-MP-10, remaining MIL-MP-11 races** (eight overlay/race cases). MIL-MP-06/08/09 ordinary observations **VALIDATED**. If later deferred testing shows Troop duplication, dropped outcomes, double resolution, stuck CONTESTED, or equivalent authoritative corruption, that is a real defect (no longer deferred).

Studio / Local Server / MCP sessions remain **development verification**, not the first real playtest.

**Git:** do not commit or push unless directors authorize.

## Communications V0.x — replacement implemented, partial agent verification (2026-10-09)

**Status:** **IMPLEMENTED — PARTIALLY AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Director explicitly authorized recommendation B on 2026-10-09, superseding the earlier implementation prohibition. Frozen product rules remain canonical. Military / Armies V0.1 remains **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1). Eight MIL-MP rows remain deferred in `AI/PLAYTEST_BACKLOG.md`.

**Frozen (see `AI/GAME_DESIGN.md`):** Diplomatic (replaces General); Council = ruler + direct subjects; Allies = per Alliance (no NAP, no subject inherit); Direct = 1:1 + current border, send cut immediately if adjacency lost; Admin/Observer metadata + mute; live Title identity; TextChatService direction; no voluntary-speech censorship.

**Verification:** three Local Server clients exercised current political authority, Alliance break/reaccept IDs, border loss, Council creation/cleanup, identity and accepted-service smoke checks. Native sender receipts, blocked stale Council send (no false render), final wrapped/scrolling GUI and source integrity verified. Synthetic peer chat permissions denied native peer delivery; real-account filtering/privacy/observer and network lifecycle remain unverified. Director clarified Direct as personal-territory adjacency, relationship-independent; implemented and 26/26 targeted checks passed with three Studio clients, including same-root adjacent/non-adjacent, inherited-holding exclusion and immediate border loss/restoration. See `AI/COMMUNICATIONS_IMPLEMENTATION.md` for full matrix/evidence and file list; `AI/PLAYTEST_BACKLOG.md` COM rows for remaining tests. Recovered sources preserved inactive; one active replacement; ignored local .rbxl copy saved. No commit/push/publish. Deferred announcements omitted.

**Git:** do not commit or push unless directors authorize.

## 2026-10-09 — Authorized GUI / UX sprint

Map-first centralized navigation and responsive system drawers implemented; unified slate/gold styling, full-screen background, province labels, priority requests, Military decision presentation and readable admin inspect output. Agent exercised Solo, three-client political/war flows, native Solo messaging, small/common/wide layouts and targeted input probes. See [GUI_UX_SPRINT.md](GUI_UX_SPRINT.md) for evidence and limits. Director visual approval required; no new gameplay acceptance, commit, push or publication.

## 2026-10-10 — Custom Realm Overview

Director-authorized hold-Tab political player list implemented and agent-verified in Solo and three-client Local Server. Players navigation supplies nonkeyboard access. PlayerList-only CoreGui disable survives respawn; private resources excluded. Live hierarchy, holdings, Alliance/NAP/war, disconnect/root cleanup and same-root Direct revocation verified. Small/common/wide layouts, 50 diagnostic rows, typing focus and map input isolation exercised. See [REALM_OVERVIEW.md](REALM_OVERVIEW.md) for source/assets, fields, matrix and limits. NOT Director-accepted; no gameplay advancement, commit, push or publication.

## Moderation plan — 2026-10-14

Documentation-only: [Moderation plan](MODERATION_PLAN.md) defines three stages: report window/server persistence/staff log; cross-server staff notices and honest ID-copy interaction; persistent Players/search/warnings. Focused local adapter/permission inspection and official Roblox API references support the plan; no Studio, cloud persistence, UI or multiplayer checks were run. Limits/ranks/retention/note semantics/search details remain proposed; no implementation or Director acceptance claimed. Only this plan and its decision/progress references are authorized for this commit; accumulated source/assets and prior evidence remain local. Next: resolve listed policies and separately authorize stage 1 implementation.
