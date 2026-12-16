# Lords Leaving Implementation Plan (breaking away, step 2)

**Goal:** A lord at 0 loyalty warns for 60 seconds, then leaves with their province, troops, gold and buildings, and defends it alone.

**Spec:** [AI lords can break away](../specs/2026-12-16-lord-loyalty-design.md), Leaving and Afterward.

**Architecture:** `LordService` counts the warning down in its one-second update and asks `PoliticalHierarchyService.ReleaseLord` to detach. Land, gold, troops and share all read the hierarchy, so nothing is moved. `MilitaryService.commitLord` also covers a lord who is the defending ruler.

## Interfaces

- `LordConfig.Loyalty.WarningSeconds = 60`, `KeptAt = 30`.
- Lord record: `leavesIn: number?`, seconds left; it only runs down while the province isn't contested.
- `PoliticalHierarchyService.ReleaseLord(rulerId): boolean`.
- `LordsServerEvent "State"` rows gain `leavesIn` (whole seconds); `"Notice"` uses the shared toast.

## Review Focus

- Saved in the last second by a gift, a visit, or helping in a fight.
- The province is attacked during the warning: the count waits, then carries on.
- The liege is standing there, riding there, or leading another battle when the lord leaves.
- Several lords leave at once, and other wars, fleets and treaties survive.
- The old liege leaves the game; the match ends; a restart.
- The free lord is attacked by land and sea, by the old liege and a rival, and shows no treaty or message buttons.

## Tasks

- [x] Server: warning, leaving, lone defense. Fixture for every Review Focus line.
- [x] Screen: warning marker, toast, panel countdown, free lord wording.
- [x] Measure winning a province back in real battles.
- [x] Records, then save.
