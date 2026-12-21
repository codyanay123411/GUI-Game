# Status

Rewritten at the end of every task. Last rewritten 2026-12-20, after the loading screen for joining the game was built.

## Where the game is

A playable match from start to finish on one map (Vale, 32 provinces, 3 islands), on a 3D campaign map with a flat-map fallback. Built: a lobby with host, join, Play, invites and return; a waiting room with match settings; matches that end by land or by the clock; ranks and titles; vassals; AI lords and AI rulers; alliances; councils and votes; ruler travel; buildings; messages; reports and moderation; the admin panel; and a phone layout.

The newest game code on GitHub is "Add the loading screen for joining the game" (2026-12-20).

## Waiting on Cody

1. **Save again.** Studio has changes since his last Ctrl+S: the join timer now waits for the device card, the `;fillmap` tester command, and the two map fixes (names jumping while dragging; badges, alerts and the action ring trailing), and the loading screen (four new scripts in ReplicatedFirst).
2. **Publish**, then run the live checks: real censoring first (MOD-FILTER-LIVE), then staff Join, the lobby with a second account, and a real phone.
3. **Drag the map** on the published game, zoomed out and at medium zoom, on a computer and a phone: names should stay steady, and badges, alerts and the action ring should keep up (MAP-NAMES-01).
4. **Try joining with no free land** (LANDLESS-01): run `;fillmap`, then have a second account join, or leave and come back yourself. `;fillmap off` undoes it.
5. **Watch the two loading screen recordings** (computer and phone size). After publishing, join on a computer and a real phone and say how long the screen stays (LOAD-01). The moves between servers and the restarts ([design](superpowers/specs/2026-12-20-transitions-design.md), approved) are built next.

What Cody has accepted, tried, or not yet seen: [log/ACCEPTED.md](log/ACCEPTED.md). Most December features are built and agent-tested but not yet accepted. Every open check: [OPEN_CHECKS.md](OPEN_CHECKS.md).

## Next planned work

All of it is the roadmap's "Now".

1. Cody publishes and runs the live checks.
2. Beta testers.

Built on 2026-12-20, agent-tested, not yet tried by Cody: report reasons readable after the author leaves; betrayal as the only way to leave a liege; a vassal's land defending like an independent ruler's (he confirmed the rule: no 9% on defence, AI lords unchanged); joining with no free land by picking a ruler to serve (he ruled: a vassal with no land cannot betray).

New AI features are paused. Visiting provinces, hosted events, day and night, and consoles are ideas only. Full order: [ROADMAP.md](ROADMAP.md).

## Known problems

- The loading screen covers joining the game only. Moves between servers and restarts still cut.
- In Studio the game needs about 13 seconds to be ready, close to the loading screen's 20-second limit. Real load times are not measured.
- Rejoining a match gives a fresh ruler; the old land is not returned.
- The pick-a-ruler card has not been seen with the largest text size.
- Notices cover part of the map key on a computer screen.
- The moderation and admin windows have not been checked on a phone.
- A staff join ticket lasts 3 minutes and is not tied to one match.
- The compile tool lives only on Cody's PC (`tmp/` is not in Git).

## Where things are

Rules, such as alliances: [DESIGN.md](DESIGN.md#diplomacy-and-alliances). Testing the lobby: [TESTING.md](TESTING.md#lobby-and-match-servers). Latest work log: [log/2026-12.md](log/2026-12.md).
