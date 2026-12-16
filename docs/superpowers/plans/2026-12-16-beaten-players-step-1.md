# Serving the Winner Implementation Plan (beaten players, step 1)

**Goal:** A player who loses their Capital or the battle for their last province becomes the winner's vassal, keeps their other land and keeps playing.

**Spec:** [Beaten players serve the winner](../specs/2026-12-16-beaten-players-design.md), approved by the Director on 2026-12-16.

**Architecture:** `WarfareService.ApplyMilitaryOutcome` decides who was beaten before any land moves, then captures (or spares) the province and calls `PoliticalHierarchyService.Subjugate` inside one victory batch. Gold, troops, Prestige and AI lords are keyed to the ruler, who is never removed, so nothing is copied. The right to attack and the 5 minutes belong to the link with that liege.

## Interfaces

- `PoliticalAuthorityConfig.BeatenWaitSeconds = 300`.
- `PoliticalHierarchyService.Subjugate(rulerId, winnerId, waitSeconds): (boolean, { string })`: the freed player vassals.
- `PoliticalHierarchyService.GetBeaten(rulerId): number?`: when their wait ends (may be past), or nil if they weren't beaten by their current liege.
- `BuildingService.AcceptBattleCapture(receipt, id, previous, spared)`: `spared` skips damage.
- `PermissionsServerEvent "State"`: `self` gains `conquered` and `boundUntil`.

## Review Focus

- A beaten player dodges the wait by swearing to a friend, who accepts.
- Two captures in the same moment, or a capture that wins the match, counting a half-moved realm.
- A beaten player's other battles, fleets and rides: troops come back, nobody is stuck.
- The winner leaves, is beaten in turn, or serves someone; the loser already served someone.
- A betrayal that takes the old liege's Capital or last province.

## Tasks

- [x] Defeat: both triggers, what is kept, freed vassals, messages. Remove the eliminated state.
- [x] Right to attack and the 5 minutes, on server and in the province menu.
- [x] Fixture for the spec's rules and every Review Focus line; troops and gold add up.
- [x] Records, then save. Step 2 covers the screens.
