# Roadmap

**Current order (Director, 2026-12-16):** finish polishing the GUI, then start turning the map into a 3D one. No new AI features: AI fills gaps where players aren't, and what exists is enough. This outranks the political and AI expansion order below. Later, the 3D places may have people in their castles and farms (Director idea, not authorized).

**Put off (Director, 2026-12-16):** day, night and seasons on the 3D map.

**Consoles (Director, 2026-12-16):** undecided. Phones come first.

**Visiting on a phone (Director idea, 2026-12-16, for later, not authorized):** visiting a province moves the map to the top left and turns Roblox's touch walking controls on. They are off everywhere else (`DeviceController`).

**Visiting in detail (Director idea, 2026-12-16, for later, not authorized):** when a province gets its Visit button, its buildings need new, more detailed models for each level, made for walking around in. The map's models are only for the map.

**Hosted events (Director idea, 2026-12-16, for later, not authorized):** a ruler makes up an event and invites other rulers to their Capital or a castle they choose. They build it from multiple-choice questions, about three categories with four questions each, and the answers combine into the event; a council meeting at the Capital is one example. A Capital costs more to host in, because of the extra guards against assassination; another castle costs less. Open: what events do for the host and guests, whether assassination is a real rule, what happens when guests can't come, and whether events need Visiting first.

**Done 2026-12-17, ahead of the rest below:** rows say Lobby or Match and its phase, and Join works for matches. The settings of each match and the nicer look are still to do.

**Admin server list (Director request, 2026-12-16, for after the lobby is done):** the Servers list in the admin panel should show which servers are the lobby and which are matches, and what each match is: length, AI rulers, player limit, who can join, joining late, and whether it's waiting or running. Details open from a button on the row, or on hover, beside the job ID and Join. It should also look more polished. The agent suggests a button, since phones can't hover. The staff registry (`StaffServerService`) can carry a match's settings; the Servers list is Kohl's, so this goes through the project's own addon and not vendor code.

**Falling behind during meetings and battles (Director concern, 2026-12-16, for later, not authorized):** if the match keeps running while some players sit in a council meeting or fight a battle in 3D, everyone else gets far ahead. Any design for visiting, events or 3D battles has to answer this first. Options to weigh then: short, fixed lengths; the realm keeps earning and can't be attacked meanwhile; or the whole match pauses. The match timer counts too.

**Future direction, not authorized for implementation (Director, 2026-12-15):** polish the existing GUI first, in small steps. Later, explore a hybrid where players alternate between the GUI map and a regular 3D Roblox world, with Blender-made assets. Game Design remains GUI-first until the Director changes it.

**3D vision notes (Director ideas, 2026-12-15, not authorized):** Mount & Blade: Bannerlord is the main reference, for battles, AI rulers met mostly through conversation, and walking into castles. The map stays as a small view in the top-left corner and opens fully for realm control. A ruler can visit land in person and see its real buildings at their real levels, with farmers working, guards posted and troops present. Open questions: match length versus travel and battle time, what happens to the realm while its ruler fights, and how each province is loaded. Agent recommendation: finish AI rulers first; the first 3D step is one walkable province that shows its current building levels, with no battles or animated workers. Visit flow idea: select a province, press a button to go there in person, and the full map shrinks into the corner; clicking the corner map opens it again. **Approved by the Director (2026-12-15) as the direction, from a clickable sketch:** the ruler's character appears in that place. Building it is not authorized yet. Open: whether Visit works only where the ruler already is, or sends them travelling there first; the agent recommends both, so Visit never skips travel. Checked 2026-12-15: the place holds only a baseplate, spawn and empty terrain in 3D; streaming is on; province shapes, islands, coasts and terrain types in the map config can guide 3D layouts.

**3D scope and generation (Director ideas, 2026-12-15, not authorized):** no open world. Players enter 3D only at locations and at battles in progress; the map is the overworld and need not match 3D scale. The map should show more detail as it zooms in. Places and later whole maps should be assembled by generators from shared reusable pieces, for variety without poor performance.

Agent findings from Roblox docs, checked 2026-12-15: `ProceduralModel` rebuilds a model from a script and settings, in Studio and in live games; scripts can write terrain. SLIM distant detail skips models generated while the game runs, and needs streaming, a published place and Team Create. The current map is a `ViewportFrame`, which draws no shadows or post-processing, so a Bannerlord-quality zoom may need the map drawn in the real 3D world instead; undecided. Recommendation: keep province layout (borders, adjacency, starts) separate from scenery, vary scenery by seed first, and generate layouts only with fairness checks.

**Living campaign map (Director ideas, 2026-12-15, not authorized):** turn the map into a Bannerlord-inspired 3D map, and show each ruler as a character who visibly travels across it, on foot or horseback, instead of a travel-time message. Inspiration, not a copy.

Code check 2026-12-15: the map is already built from 3D parts in a `ViewportFrame`, seen by a camera pointing straight down. Moving it into Workspace needs camera tilt, new click and label positioning (both assume a straight-down view), real terrain, and a way to keep the map apart from visited places. Rules services have no map-rendering dependency. Naval crossings already take 5–35 seconds, so timed travel has a precedent.

**Ruling (Director, 2026-12-15):** a ruler's position affects the rules. **Ruling (Director, 2026-12-15):** a ruler must be physically present to fight a battle; no remote command. This replaced a same-day choice of remote command without a bonus. **Ruling (Director, 2026-12-15):** if a ruler's land is attacked while they are away, its garrison defends without them. Agent recommendation: a vassal who is present can lead, and an unled garrison fights weaker. Attacks should start on arrival, so travel gives the defender warning instead of using up the 40-second commitment window. **Approved 2026-12-15:** the [travel and garrison design](../docs/superpowers/specs/2026-12-15-ruler-travel-design.md) settles these; all three steps are built (presence 2026-12-16). The server owns every ruler's position, players and AI alike.

## Political/AI expansion dependencies — 2026-10-15 (planning only)

[Authoritative expansion plan](POLITICAL_EXPANSION_PLAN.md#dependencies-and-recommended-delivery): resolve defeat/grants/identity → AI foundation and usable province delegation → forced-vassalage lifecycle → domain penalties only after Solo delegation works → compensated acquisition and actual democracy rules → territorial titles/random AI events. Recommended sequencing, not frozen delivery or implementation approval. Existing gameplay stays active; unresolved voting/lifecycle/balance decisions are listed once in the plan.

**GUI redundancy migration (2026-10-10): IMPLEMENTED — AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Context is now the primary territory interface; old Territory/Diplomacy/Military destinations and duplicate assets are retired. Source parity, responsive/input, three-client and Victory checks passed. Next: Director usability/readability acceptance and the previously outstanding actual-account Communications verification. See AI/GUI_REDUNDANCY_CLEANUP.md. No new gameplay phase started.

**Contextual map UX and attention milestone (2026-10-10): IMPLEMENTED — AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Explicitly authorized presentation milestone; existing gameplay remains authoritative. Targeted evidence and remaining human/real-account checks: `AI/CONTEXTUAL_MAP_INTERACTION.md`. Next: Director usability playtesting and actual-account Communications checks before serious multiplayer playtesting.

Phases describe **dependency and preferred order**, not a hard ban on touching another area when it is technically necessary (for example a small shared type or UI hook required by the current phase).

AI agents must **not** prematurely implement major later-phase gameplay systems merely because they appear on this list. If work would skip ahead, stop and ask, or stay within the current phase.

Gameplay implementation: **Political Hierarchy V0.1 is accepted / complete** (see `AI/PROGRESS.md`). **Territory / Map Foundation V0.1 is accepted / complete.** **Title Progression V0.1 is accepted / complete.** **Diplomacy V0.1 is accepted / complete.** **Warfare / Conquest V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED.** **Economy / Resources V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED.** **Military / Armies V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1 scope; eight MIL-MP overlay cases remain deferred). **Communications V0.x is IMPLEMENTED — PARTIALLY AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED** (recommendation B authorized 2026-10-09; personal-territory Direct clarified; real-account native verification outstanding). Later phases are not started. Completing Military V0.1 does **not** start Phase 2 Character Simulation.

Studio Play / Local Server / MCP / Director acceptance sessions are **development verification**, not the **first real playtest** (published Roblox server, one complete map, friends/humans, ~30-minute coherent match, determinable winner). See `AI/GAME_DESIGN.md`. Cumbersome remaining multiplayer tests may be **DEFERRED — NON-BLOCKING — V0.5 PLAYTEST VERIFICATION BACKLOG** (`AI/PLAYTEST_BACKLOG.md`); deferred is not PASS.

**Product-development stages (direction):** V0.1–V0.4 core build/integration (ugly OK, confusing is not); around **V0.5** first serious playtesting; V0.5–V0.9 iterate from feedback; **V1.0** release target. Not a claim that V0.5 equals 50% of all features.

**PRE-V0.5 REQUIRED — Player communications / chat:** **IMPLEMENTED — PARTIALLY AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** Replacement authorized 2026-10-09; Direct personal-territory rule clarified. Usable Diplomatic, Council, Allies, and Direct paths (plus Admin/Observer) must exist **before entering serious V0.5 multiplayer playtesting**. **General** is retired as the player-facing name (replaced by **Diplomatic**). Implementation authorization supersedes the earlier design-only restriction. Not a Military / Armies V0.1 blocker; remaining actual verification limits are in `AI/PLAYTEST_BACKLOG.md`. Full freeze: `AI/GAME_DESIGN.md` Player communications.

Do not implement aging, family simulation, or succession as currently approved core design. Do not implement a real Prestige economy, title-loss, Military / Armies V0.2, opinion, vassal diplomatic autonomy, buildings/development, or delegated greater-realm permissions unless directors authorize that work. Do not implement pre-playtest polish (map orientation, admin copy/reuse dashboard) unless the Director authorizes it. Do not implement public-product lobby / matchmaking unless the Director authorizes it. Communications replacement implementation was authorized on 2026-10-09; retain frozen scope and the Director-clarified personal-territory Direct rule.

Current authorized extension (2026-10-13): personal Prestige earning and default map-scaled title requirements, with validated map overrides. See [Game Design](GAME_DESIGN.md#personal-prestige-and-map-scaled-titles--approved-2026-10-13). This supersedes older test-only/income/map-scaling deferrals only for that scope; rank Gold bonuses, title-loss, other Prestige economics and political mechanics remain separate. Initial tuning is not accepted balance.

## 1. Foundation & Architecture — COMPLETE

Source layout, Script Sync, Studio MCP workflow, shared types/config/util conventions, remotes reservation, thin bootstraps, GUI-first client/server split. Performance philosophy: store authoritative state and recalculate on meaningful change (do not prematurely optimize nonexistent systems). No major gameplay systems. Closed after audit result PASS WITH MINOR CLEANUP.

**Admin / Testing Infrastructure V0.1** (tooling, not a gameplay phase): official Kohl's Admin (@Scripth) installed; AdminBridge GameTester commands live; Studio `*Debug` fallback preserved.

## 2. Character Simulation

Authoritative character model as needed for later systems. **Not** the first gameplay prototype; political hierarchy comes first when implementation is authorized.

## 3. Family & Dynasty

Kinship, houses/dynasties, and family structure built on characters.

## 4. Time, Aging & Death

Game clock, aging, and death, so later succession and events have a time base.

## 5. Succession

Inheritance of status and titles when characters die or are displaced.

## 6. Titles & Territory

GUI political map as the primary board; multiple selectable fictional maps with stable geography distinct from political realm names; holdings and title establishment (dynamic map-configured greater-realm control + Prestige threshold; manual establish; server revalidation).

**Territory / Map Foundation V0.1** (data-driven `MapConfiguration`, 16-territory irregular-polygon test map, random unique human starts, Unclaimed remainder, pan/zoom/select, adjacency, greater-realm vs owner visualization) is **accepted / complete**. **Title Progression V0.1** (sequential ranks, Vale test thresholds, greater-realm control, manual establish, server revalidation, test Prestige not spent) is **accepted / complete**. Do not mark this phase complete. Additional maps, lobby voting, real Prestige economy, and title-loss remain unresolved / deferred. Player/map orientation (center-on / show-my-realm) is **required before the first published playtest**, not part of Territory V0.1. **Warfare / Conquest V0.1** is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (V0.1 only; not a complete military game).

## 7. Relationships

Opinion, bonds, rivalries, and other character-to-character relations.

## 8. Vassals & Realm Management

Liege/vassal structure and realm administration.

**Delegated greater-realm authority** (rank defaults + individual overrides = effective permissions) is **future architecture**, specified in `AI/GAME_DESIGN.md` / `AI/DECISIONS.md`. **Not implemented.** Do not retrofit into accepted V0.1 systems. Permission catalog unresolved.

## 9. Diplomacy

Negotiated relations between independent greater realms.

**Diplomacy V0.1** (Alliance + Non-Aggression Pact between root rulers; pending requests; consume hierarchy; dissolve on loss of independence) is **accepted / complete**. Do not implement deferred military systems, opinion, or vassal diplomatic autonomy from this Diplomacy checkpoint. Political Hierarchy, Territory / Map, and Title Progression V0.1 remain **accepted / complete**.

## 10. Politics, Factions & Schemes

Internal politics, factions, and covert schemes.

## 11. Warfare

Conflict resolution once realm and diplomatic context exist.

**Warfare / Conquest V0.1** (independent-root external wars for one enemy-controlled bordering **territory**; NAP blocks declaration; Alliance does not auto-join; multiple simultaneous wars on **different** territories; server-only debug resolution; attacker victory grants the target to the attacking root after revalidation; stale wars do not transfer) is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED**. This accepts **V0.1** war-lifecycle authority. **Military / Armies V0.1** **supersedes** same-target multiplicity (at most one active war per territory; 10s post-war territory cooldown) and is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1 scope; 18 Director PASSes in `AI/PROGRESS.md`; eight MIL-MP overlay/race cases remain **DEFERRED ≠ PASS** in `AI/PLAYTEST_BACKLOG.md`). Full Director-locked Military contract is in `AI/GAME_DESIGN.md`.

## 12. Dynamic Events

Event content and emergent storytelling on top of simulation state.

## 13. Economy & Development

Match resources Gold / Prestige / Influence (reset per match, distinct roles). Account-level Crowns and Lifetime Support are not match-power currencies.

**Economy / Resources V0.1** (Gold foundation: start 150; Vale `baseGoldIncome` 10 Gold/min; global +1 Gold / 6 sec per owned baseline territory; direct-owner income; Unclaimed pays nobody; no automatic tax; conquest does not steal treasury; no required player Gold sink) is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED**. This accepts **V0.1 Gold only**. Director Local Server **PASS** items (including spend/overspend and disconnect Gold wipe) are recorded in `AI/PROGRESS.md`. Buildings, development, taxation, trade, and **tall-vs-wide** quality investment remain later. Prestige remains Title V0.1 test Prestige. Influence remains deferred. Landless-liege political consequences remain unresolved and are not part of this acceptance.

## 14. Persistence

Account-level Crowns and Lifetime Support persist across matches. Match save/load of political state remains later unless directors specify it.

## 15. UI/UX Refinement

Presentation pass on existing systems; not a license to add skipped gameplay.

**Required usability before the first published playtest** (schedule here or immediately before that playtest; do not treat as optional decoration): player/map orientation; useful ownership identification; player-relevant information visibility; coherent GUI layout; admin copy/reuse UX for Director testing; major interaction clarity. Exact keybinds/art are not locked. The first playtest may use temporary/default binds if any keys are later authorized. **Player-configurable** Settings / Controls remapping is a **long-term public-product** requirement, **not** automatically part of that first-playtest list. Do not implement these unless the Director authorizes it.

## 16. Expansion & Advanced Systems

Post-core expansions. Do not start these while earlier phases are undefined or unimplemented.

**Public product match entry (authorized 2026-12-16 as the [lobby design](../docs/superpowers/specs/2026-12-16-lobby-design.md); all three steps are built; the check on the published game waits for the Director's request to publish):** players choose the match length in the lobby, such as 30 minutes or an hour (Director, 2026-12-16; [earlier sketch](../docs/superpowers/specs/2026-12-16-match-ending-design.md)); lobby / hub or menu; select available world/map as appropriate; join/queue; matchmaking / queue population; enter the selected match/server; start when required conditions are met. **Not** required for the first published playtest (a simple single published map/server remains allowed). Skill matching, queues and a world selector beyond that design still need the Director.

**Public product Settings / Controls (future):** view and rebind supported gameplay and GUI logical actions. Extends the existing centralized (currently unassigned) keybind architecture. **Not** current work. **Not** Military / Armies V0.1. **Not** automatically required for the first published playtest.

**Player communications / chat (PRE-V0.5 REQUIRED — IMPLEMENTED — PARTIAL AGENT VERIFICATION):** recommendation B replacement authorized 2026-10-09; gate **before** serious V0.5 playtesting; not a numbered gameplay-system phase; **not** Phase 2. Full freeze in `AI/GAME_DESIGN.md`; replacement matrix/remaining decisions in `AI/COMMUNICATIONS_IMPLEMENTATION.md`. NOT Director-accepted. Do not start Character Simulation or Military V0.2 from this line.

**Battle History / War Chronicle (future optional):** scrollable prior battles / statistics. **Not** Military V0.1. Do not implement unless the Director authorizes it.

### 2026-10-09 presentation checkpoint

Director-authorized map-first navigation/presentation sprint implemented and targeted agent-verified; see `AI/GUI_UX_SPRINT.md`. Visual approval remains pending. Does not advance gameplay phase, accept Communications, implement remapping or satisfy the separately tracked admin ID copy/reuse requirement.

### 2026-10-10 Realm Overview checkpoint

Explicitly authorized custom political player list implemented and agent-verified. Hold Tab and Players navigation open the same read-only overview; temporary centralized Tab binding assigned solely for this action. See AI/REALM_OVERVIEW.md. Director visual approval remains pending; gameplay dependencies, Communications acceptance and future Settings/remapping remain unchanged.

## Authorized 2026-10-10 — Unclaimed conquest and Domination V0.x

**IMPLEMENTED — AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED.** This explicit request permits military-only conquest of territory-owned Unclaimed militia and a configurable 70% root-plus-descendants Domination victory. It supersedes older future/design-only wording only for this scope. Competitive end-state freeze and final inspection are implemented; balance and Director acceptance remain pending. See [CONQUEST_VICTORY.md](CONQUEST_VICTORY.md). No character simulation, regeneration, rewards, rematch or lobby work is implied.

### 2026-10-13 focused extension status

Approved personal rank Gold bonuses and five-stop commitment controls are implemented and agent-checked; [evidence/limits](GUI_UX_SPRINT.md#rank-gold-bonuses-and-fixed-stop-commitments--2026-10-13). Historical deferred Gold-bonus statements are superseded for this scoped extension. Politics remains separate; no new scope or acceptance inferred.

### 2026-10-13 political foundation status

Approved authority/council membership foundation implemented with focused agent checks; [evidence](OPENFRONT_PLAYABILITY_REVIEW.md#political-authority-and-council-foundation--2026-10-13-implementation). The later personal-domain permissions/autonomy/betrayal milestone is recorded below; broader delegation, governance/voting and overthrow remain unimplemented. Membership confers no capabilities and does not narrow Council chat. Human acceptance and six-plus-client scheduling remain outstanding.

## Requester-only repeat play — 2026-10-13

Director explicitly authorized fresh reserved-server Play Again for one requester. Implemented with targeted agent checks; actual published routing remains unverified. This narrowly supersedes the earlier rematch exclusion; public-product lobby/queue/matchmaking and rewards remain future work. [Evidence/next step](CONQUEST_VICTORY.md#requester-only-play-again--2026-10-13).


## Authorized 2026-10-13 — Personal-domain permissions/autonomy/betrayal

Implemented the two direct-subject grants, strict-greater autonomy and confirmed conserved betrayal with four approved lifecycle policies/nested direct-liege defender. Supersedes earlier root-only restrictions within this scope; broader delegation/rank defaults, seat powers, voting and chat expansion remain future. [Evidence](OPENFRONT_PLAYABILITY_REVIEW.md#liege-permissions-autonomy-and-betrayal--2026-10-13). Human/published verification remains separate.


### Vale coastal/naval first pass — 2026-10-13

Director-authorized geography, simple locked-force transports and cosmetic fronts are implemented with focused evidence in [Conquest/Victory](CONQUEST_VICTORY.md#vale-coastlands-naval-transport-and-conquest-fronts--2026-10-13); human/published verification remains as recorded, not Director acceptance. Ports/fleets/interception/naval economy and new politics remain outside this milestone. Historical Vale corner-grid assumptions are superseded only by the new authored map definition.


## 2026-10-13 — Authorized Vale32/shared repeat-play update

Current scope replaces the16-province/manual departure and requester-only replay milestone with32 provinces/three islands, automatic naval source and same-server restart voting. Staff discovery/routing is a separate moderation capability; reserved credentials and private invitations impose platform limits. Current evidence and remaining verification belong in CONQUEST_VICTORY/ADMIN_PERMISSIONS; political voting/terrain bonuses remain outside scope.
