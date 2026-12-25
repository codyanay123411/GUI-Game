# Testing

How to check work on this game, what each kind of test can and cannot show, and the checks that are still open. The reporting rules are in [AGENTS.md](../AGENTS.md#testing-and-honest-reporting).

## The tools

| Tool | Use it for | Limits |
| --- | --- | --- |
| Compile: `tmp/admin-audit/luau/luau-compile.exe --null <file>` | Every changed `.luau` file | Syntax only. `luau.exe` itself is blocked by Windows on this PC; run pure logic checks inside Studio instead. Do not weaken that protection. |
| Studio and disk comparison | Every edit | Normalise line endings, trim, and compare a hash of each changed source in Studio with the file on disk. They must match before a commit. |
| Studio Play, alone | Normal play, menus, one ruler against AI | One player. |
| Studio multi-client test (`StudioTestService:ExecuteMultiplayerTestAsync`) | Several players in one server: battles, votes, chat, the waiting room | Studio accounts, not real ones. No friends lists. |
| Server-side helpers (`ServerScriptService.AdminDebug.Invoke`) | Jumping the clock, setting an owner, restarting the map, reading hidden state | Server only. Never expose private state to ordinary screens for a test. |
| Device simulator | Phone and tablet layouts, touch taps and drags | No real two-finger touch, no phone keyboard. Put it back to what Cody had. |
| The published game with real accounts | Everything below marked "published game" | Only Cody can publish. |

Temporary test scripts get a `TEMP_` name and are removed before the task ends. Check that none is left, and that `StudioLobby` is unset.

## Changing code

1. Compare Studio with disk for the files you will touch. If they differ, find out why before editing.
2. Apply the edit in Studio (`ScriptEditorService:UpdateSourceAsync`) and the same edit on disk.
3. Compare again, then compile.

## The interface

Look at the live screen before changing it. Afterwards check it in Play beside the screens around it, at the largest text and interface size, at 0.8 panel opacity, and on a simulated phone with Phone picked. Reopen anything that is built on demand. Rules: [GUI.md](GUI.md).

## Balance

Anything that touches troops, gold, land or speed is measured before Cody sees it: simulate or play it, and report the numbers.

## Lobby and match servers

One Roblox place holds everything. A public server is the lobby; each match is its own reserved server.

| What | Where it can be tested |
| --- | --- |
| A match: waiting room, settings, ready, countdown, the timed ending | Studio, alone and multi-client |
| The lobby screen, the match list, Play picking a match | Studio with the `StudioLobby` attribute set on `ServerScriptService`. The match list uses Roblox's real MemoryStore, so rows from earlier tests can linger for a minute. |
| A match with no host, alone | A temporary server script that makes the door hand out a Play ticket |
| Who is let in at a match's door | Studio multi-client, with temporary tickets |
| A move from lobby to match or back | Studio makes the move for real, but it opens the copy last saved to Roblox. Cody must press Ctrl+S first, or the other side is old code. Each side can be tested separately without that. |
| The admin Servers list and staff joins | Published game only: Studio servers have no address. The service can be tested in Studio with its Studio block lifted and the move recorded instead of made. |
| Real invitations, friends-only matches, private servers | Published game, two real accounts |
| Full servers, 16 players, slow loading and ads | Published game |

## The test map

`ServerScriptService/TestMaps/FourIsles`: 22 provinces on 4 islands, wide and low, one island of a single province. Plain and only for tests. Players can't see or pick it: its files stay on the server, and it is offered only in Studio while the attribute `TestMaps` on `ServerScriptService` is true. Remove the attribute afterwards.

Anything that touches the map is tried on the Vale **and** here: press Play, open Settings, pick Test map, start. After Play again, change the map and start once more.

## Who is sent what

After any change to what players are told, run the fog check: 2 or 3 Studio players, record every message each device gets, and compare it with a second calculation of what that player may know, written apart from `SightService`. Cases: the start, an army on the road, joining late, leaving and coming back, a new liege, an alliance starting and ending, betrayal, being beaten, no land, and the end of the match.

Also break it on purpose from the test's own script, for one player and for everyone: the others go on, nobody is told more, and `;fog off` still works.

## Heavy tests

On 2026-12-24 Studio closed by itself while the agent was testing. Since then:

- **Push to GitHub first.** Then test.
- **Never in Cody's Studio window.** Open a second window on a copy of the place, and close it afterwards.
- **Start small** (about 48 provinces, not 96), one short test at a time, and restart that window between big ones.

**After a crash:** Studio offers a recovered copy. Compare every script with disk, and the models, interface and place settings with the copy on Roblox, before anyone saves. The recovered copy is a file on the PC, so Ctrl+S saves only that file. It has to go back to Roblox with File, Save to Roblox As, choosing the existing game.

## Phones

Simulated iPhones show layout and single touches. Pinch and twist, the phone's own keyboard, notches and the device choice carrying between servers need a real phone.

## Evidence

Write what was checked, how, and the result, in the month's log. For a feature Cody accepts, commit at most a few compressed screenshots to `docs/evidence/`. Raw output, test scripts and other screenshots stay on Cody's PC. The older evidence in `docs/verification/` is frozen: nothing is added and nothing is removed.

## Open checks

Every check still waiting, with who has to do it, is in [OPEN_CHECKS.md](OPEN_CHECKS.md).
