# Status

Rewritten at the end of every task. Last rewritten 2026-12-20, after the liege rule and vassal defence.

## Where the game is

A playable match from start to finish on one map (Vale, 32 provinces, 3 islands), on a 3D campaign map with a flat-map fallback. Built: a lobby with host, join, Play, invites and return; a waiting room with match settings; matches that end by land or by the clock; ranks and titles; vassals; AI lords and AI rulers; alliances; councils and votes; ruler travel; buildings; messages; reports and moderation; the admin panel; and a phone layout.

The newest game code on GitHub is "Make betrayal the only way to leave a liege" (2026-12-20).

## Waiting on Cody

1. **Save again.** Studio has two new changes since his last Ctrl+S: the liege rule and vassal defence.
2. **Confirm the 9% reading.** His message was cut off; built as "a vassal's 9% does not count on defence". A vassal with no Capital now defends 5% weaker than before.
3. **Publish**, then run the live checks: real censoring first (MOD-FILTER-LIVE), then staff Join, the lobby with a second account, and a real phone.

What Cody has accepted, tried, or not yet seen: [log/ACCEPTED.md](log/ACCEPTED.md). Most December features are built and agent-tested but not yet accepted. Every open check: [OPEN_CHECKS.md](OPEN_CHECKS.md).

## Next planned work

All of it is the roadmap's "Now".

1. Build joining with no free land: the pick-a-ruler list, and a landless vassal attacking from their liege's borders. [Design](superpowers/specs/2026-12-20-lieges-and-landless-joiners-design.md), approved.
2. Cody publishes and runs the live checks.
3. Beta testers.

Built on 2026-12-20, agent-tested, not yet tried by Cody: report reasons readable after the author leaves; betrayal as the only way to leave a liege; a vassal's land defending like an independent ruler's.

New AI features are paused. Visiting provinces, hosted events, day and night, and consoles are ideas only. Full order: [ROADMAP.md](ROADMAP.md).

## Known problems

- Rejoining a match gives a fresh ruler; the old land is not returned.
- A player who joins when no land is free gets none.
- Notices cover part of the map key on a computer screen.
- The moderation and admin windows have not been checked on a phone.
- A staff join ticket lasts 3 minutes and is not tied to one match.
- The compile tool lives only on Cody's PC (`tmp/` is not in Git).

## Where things are

Rules, such as alliances: [DESIGN.md](DESIGN.md#diplomacy-and-alliances). Testing the lobby: [TESTING.md](TESTING.md#lobby-and-match-servers). Latest work log: [log/2026-12.md](log/2026-12.md).
