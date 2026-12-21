# Status

Rewritten at the end of every task. Last rewritten 2026-12-20, after the documentation overhaul.

## Where the game is

A playable match from start to finish on one map (Vale, 32 provinces, 3 islands), on a 3D campaign map with a flat-map fallback. Built: a lobby with host, join, Play, invites and return; a waiting room with match settings; matches that end by land or by the clock; ranks and titles; vassals; AI lords and AI rulers; alliances; councils and votes; ruler travel; buildings; messages; reports and moderation; the admin panel; and a phone layout.

Code on GitHub is at "Let staff join any server from the admin panel" (2026-12-17) plus this docs change. No game code has changed since.

## Waiting on Cody

1. **Save and publish.** Studio has unsaved work (press Ctrl+S), and the lobby, phone layout and staff-join fix are not on the live game until he publishes.
2. **Then try on the live game:** staff Join from the admin Servers list (the fix for error 773), the lobby with a real second account and a real invite, and the phone layout on a real phone.
3. **Rulings wanted** (the game does this today, but nobody decided it):
   - May a vassal swear to a different liege while still serving one? Today: yes.
   - A vassal defending their own land fights with their top ruler's bonuses, not their own. Keep?
   - AI rulers' home defenders are 225; the approved design said 250.
   - Should "staff can join any server" include moderators, or admins only? Today: moderators too.
   - Moderation's text filter is missing (the one open check marked blocking).

What Cody has accepted, tried, or not yet seen: [log/ACCEPTED.md](log/ACCEPTED.md). Most December features are built and agent-tested but not yet accepted. Every open check: [OPEN_CHECKS.md](OPEN_CHECKS.md).

## Next planned work

Items 1 and 2 are the roadmap's "Now" and need no further approval. Item 3 waits for Cody.

1. Fix whatever the live test finds.
2. Open the game to beta testers once the phone layout holds up on a real phone.
3. After that, waiting for Cody's go-ahead: the rest of the admin server list (each match's settings on its row), more interface polish, and the next 3D map step.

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
