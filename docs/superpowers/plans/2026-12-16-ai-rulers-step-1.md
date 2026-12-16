# AI Rulers on the Map Implementation Plan (step 1)

**Goal:** Three AI rulers appear in every match, build, take up to 3 provinces and defend them.

**Spec:** [AI rulers on the map](../specs/2026-12-16-ai-rulers-on-the-map-design.md), approved by the Director on 2026-12-16.

**Architecture:** A ruler gets a second public flag, `isLord`, for appointed AI lords. `isAI` keeps meaning "no player". `AIRulerService` decides once a second and acts only through the calls players use: `WarfareService.Attack`, `RulerTravelService.Go`, `MilitaryService` commitments, `BuildingService.PurchaseForRuler`. They are created after a match is live and a player is connected, so restarts need no special order.

## Interfaces

- `PoliticalHierarchyService.CreateAIRuler(displayName): string`, `IsLord(rulerId): boolean`; snapshot field `isLord`.
- `AIRulerConfig`: `Count 3` (a map may set `aiRulers`), `MaxProvinces 3`, `KeepUnclaimed 8`, `FirstMoveSeconds 60`, `AttackEverySeconds 120`, `AttackMargin 1.15`, `MinimumDefenders 250`.
- `AIRulerPolicy.Goal(facts): Goal?`: the one thing to buy next.
- `MilitaryCombat.MinimumDefenders(owner): number`; `Garrison(sent, minimum)`.
- `MilitaryService.CommitAll(rulerId, warId): boolean`: everyone ready if they are there, otherwise nobody.
- `LordService.PickName()`.

## What each "AI" check becomes

| Check | Applies to |
| --- | --- |
| Army limit of one third, staying home, present on all own land, sending everyone at once | Lords only |
| No vassals, treaties, beaten state, one third for a liege, gone with their last province | Both |
| Neighbor that blocks a Capital | Not AI rulers or broken-away lords; a player's lord still blocks |

## Review Focus

- Attacked while riding, while fighting elsewhere, or in two places at once; by sea.
- The last player leaves, the match restarts, or the match ends while they ride or fight.
- A full map at the start, and the 8 provinces kept for late players.
- Broken-away lords, appointed lords and beaten players unchanged.
- Gold and troops add up; nothing hidden is sent to players.

## Tasks

- [x] Identity, starting and buying.
- [x] Travel, attacking and defending.
- [x] Screens: defenders, label, crest, Capital rule.
- [x] Fixture for every Review Focus line; opening speed against the spec's table.
- [x] Records, then save. Step 2 covers fighting back.
