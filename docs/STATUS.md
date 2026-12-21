# Status

Rewritten at the end of every task. Last rewritten 2026-12-20, after Cody's five rulings.

## Where the game is

A playable match from start to finish on one map (Vale, 32 provinces, 3 islands), on a 3D campaign map with a flat-map fallback. Built: a lobby with host, join, Play, invites and return; a waiting room with match settings; matches that end by land or by the clock; ranks and titles; vassals; AI lords and AI rulers; alliances; councils and votes; ruler travel; buildings; messages; reports and moderation; the admin panel; and a phone layout.

Code on GitHub is at "Let staff join any server from the admin panel" (2026-12-17) plus this docs change. No game code has changed since.

## Waiting on Cody

1. **Pick how the report-reason fix should work.** A proposal with three options was given on 2026-12-20. Nothing is published until that fix passes.
2. **Whose vassal** does a player become when they join and no land is free?
3. **Save.** Studio has unsaved work (press Ctrl+S). Publishing waits for the fix above.

What Cody has accepted, tried, or not yet seen: [log/ACCEPTED.md](log/ACCEPTED.md). Most December features are built and agent-tested but not yet accepted. Every open check: [OPEN_CHECKS.md](OPEN_CHECKS.md).

## Next planned work

In this order; all of it is the roadmap's "Now".

1. Report reasons readable after the author leaves: design, build, test.
2. The three rule changes Cody ruled on 2026-12-20 (changing lieges, a vassal's own bonuses when defending, joining with no free land). Each is a game-rule change, so each gets a short design and a balance check.
3. Re-test the ten stale-looking open checks and close the ones that pass.
4. Cody publishes and tries the lobby, real invites, staff joins and the phone layout on the live game.
5. Beta testers.

Decided on 2026-12-20: AI rulers keep 225 home defenders (it was on purpose), and staff joins include moderators.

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
