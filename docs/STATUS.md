# Status

Rewritten at the end of every task. Last rewritten 2026-12-20, after the report-reason fix.

## Where the game is

A playable match from start to finish on one map (Vale, 32 provinces, 3 islands), on a 3D campaign map with a flat-map fallback. Built: a lobby with host, join, Play, invites and return; a waiting room with match settings; matches that end by land or by the clock; ranks and titles; vassals; AI lords and AI rulers; alliances; councils and votes; ruler travel; buildings; messages; reports and moderation; the admin panel; and a phone layout.

The newest game code on GitHub is "Show saved report reasons after their author leaves" (2026-12-20).

## Waiting on Cody

1. **A yes on the [lieges and no-free-land design](superpowers/specs/2026-12-20-lieges-and-landless-joiners-design.md)**, and his pick for how a landless vassal gets land (recommended: they may attack from their liege's borders until they hold one province).
2. **A yes on the vassal-defence numbers.** A vassal's own land would go from x1.00 to between x1.04 and x1.45, stronger than an independent ruler's (x1.10 to x1.32). Figures are in the [log](log/2026-12.md).
3. **Save, then publish.** Studio has unsaved work, now including the report-reason fix (press Ctrl+S). That fix passed in Studio, so publishing is no longer held back. Right after publishing: check real censoring (MOD-FILTER-LIVE), then staff Join, the lobby with a second account, and a real phone.

What Cody has accepted, tried, or not yet seen: [log/ACCEPTED.md](log/ACCEPTED.md). Most December features are built and agent-tested but not yet accepted. Every open check: [OPEN_CHECKS.md](OPEN_CHECKS.md).

## Next planned work

All of it is the roadmap's "Now".

1. Find out why simulated taps did not open the phone Menu on 2026-12-20 (test tool or a real problem).
2. Build the two rule changes and the vassal-defence change once Cody says yes.
3. Cody publishes and runs the live checks.
4. Beta testers.

Done on 2026-12-20: report and warning reasons stay readable after their author leaves (18 of 18 checks in Studio with 2 players). AI rulers keep 225 defenders. Staff joins include moderators.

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
