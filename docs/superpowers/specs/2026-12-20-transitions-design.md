# Transitions and the loading screen

Status: **transitions, timing and tips approved by Cody 2026-12-20 ([ruling](../../log/DECISIONS.md#2026-12-20--transitions-approved-with-the-crest-redrawn)). Crest approved the same day. Built so far: the crest and the loading screen for joining the game (transitions 1 and 6). Transitions 2 to 5 and 7 to 9 are not built.** Asked for by Cody: moving between the lobby and a match, restarting, and returning after a victory feel abrupt. They should be smooth, branded and useful while players wait. No game rule changes.

## What the player sees

One full-screen cover, the same everywhere: near-black background matching the logo, the Oathbound Realms crest in the middle, drawn from interface shapes and text (shield, crown, "OR", red "OATHBOUND" banner) so it stays sharp at any size and needs no upload; it sits directly on the background with a soft glow, a gold ring turns round it, and it swells slightly, the game's name, one short status line, and a tip at the bottom that changes every 6 seconds. It fades in over 0.4 seconds and out over 0.6. Sizes are a share of screen height, so the phone layout is the same picture, larger in proportion. Mockup: `tmp/transitions-mockup.html` on Cody's PC (not in Git).

No sounds are proposed.

## The transitions

| # | Transition | Today | Proposed |
| --- | --- | --- | --- |
| 1 | Joining the game from Roblox | Roblox's grey screen, then the interface pops in piece by piece | Our cover as soon as Roblox lets a game draw; fades out when the lobby is ready |
| 2 | Lobby to match: Play, Host, the list, Return to match | A line of text, then Roblox's teleport screen, then the map pops in | Cover fades in before the move, stays up through it, fades out when the map is ready |
| 3 | Match to lobby: the Lobby button | Same as 2 | Same as 2 |
| 4 | Victory to waiting room: Play again vote | Instant cut on the same server | Short cover: fade in, swap, fade out. About 1.5 seconds |
| 5 | Waiting room to match start (not in Cody's list) | Instant cut on the same server; land appears | Same short cover, so everyone sees their land arrive together |
| 6 | Arriving straight into a match: invite, friend join, staff Join (not in his list) | As 1 | As 1, with the match's status line |
| 7 | Sent back: full, ended, not invited, removed by the host (not in his list) | Teleport back, then a message | Cover both ways; the reason shows once the lobby is visible |
| 8 | A move that fails (not in his list) | Message, you stay | Cover fades back out where you were, then the message |
| 9 | Tester restart (`;restart`) | Instant cut | Same as 4 |

First-join cards ("What are you playing on?", "Choose a ruler to serve") appear only after the cover has gone, and their timers start then.

## When the cover goes away

Not a fixed 10 seconds. The cover stays until the game is really ready, with a short minimum so it never flashes:

- **Ready** means: Roblox reports the game loaded, our interface is built, the map has drawn once, the logo and map images are loaded, and the server's first state has arrived.
- **Minimum:** 1.5 seconds on screen.
- **Safety limit:** 20 seconds, then it fades out anyway (agent's call).
- A short load shows one tip; a long one rotates.

Load times have not been measured yet. The build measures them on a computer and a phone before the numbers are final.

## What Roblox allows

- **First join.** A script in `ReplicatedFirst` can show our cover and remove Roblox's default one. Roblox's own "joining" screen before any game code runs cannot be changed.
- **Between servers.** `TeleportService:SetTeleportGui` shows our cover during the move and `GetArrivingTeleportGui` hands it to the new server, so there is no gap. Scripts inside it do not run during the move, so for those seconds it is a still picture with one tip; it animates before and after.
- **Same server** (4, 5, 9). Fully ours.
- **Server timing.** Timers start when `Player.Presence` says the player is connected, not when they first appear.
- **Cannot be tested in Studio:** real moves between servers. They need the published game.

## Approaches

1. **One cover used everywhere (picked).** One module, one look, one ready rule.
2. Separate screens per transition. More art and more to keep in step, for no gain.
3. A fixed 10-second screen. Simple, but makes every player wait on every move.

## Needs Cody

- His look at the crest as drawn in Studio before the rest is built. No image or sound is uploaded.
