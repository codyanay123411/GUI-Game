# Status

Rewritten at the end of every task. Last rewritten 2026-12-25, after the fog's safety net.

## Where the game is

A playable match from start to finish on one map (Vale, 32 provinces, 3 islands), on a 3D campaign map with a flat-map fallback. Built: a lobby with host, join, Play, invites and return; a 3D war room where people wait and where the match's replay plays afterwards; matches that end by land or by the clock; ranks and titles; vassals; AI lords and AI rulers; sending an army without your ruler; soldiers marching in columns; alliances; councils and votes; ruler travel; buildings; chat; reports and moderation; the admin panel; and a phone layout.

**Cody has tried it once:** on 2026-12-25 he played a whole match alone against AI on his iPhone 14 Pro Max in the published game. He gave himself gold, captured every territory and won: "everything worked great." He has not tested thoroughly or with friends, so every check stays open and none of the new work is accepted.

**Newest, all from 2026-12-25, in Studio and on GitHub, not published:**

- **Fog of war, on in every match.** You see your land, a bit past its border, and around your ruler, armies and ships. Your realm and allies share what they see. The rest is bare land. Devices are never sent what they can't see. `;fog off` turns it off for the whole server. [The rule](DESIGN.md#fog-of-war), [pictures and speed](superpowers/specs/2026-12-25-fog-edge-test.md#in-the-finished-game).
- **A safety net for the fog.** An error for one player or everyone never stops the updates and never shows more, and `;fog off` still works. [What was done](superpowers/specs/2026-12-25-models-fog-safety-chat.md).
- **One GUI on every device.** It follows what you are really using. Tablets have the phone's staff tools, and typing and attacks stay above any on-screen keyboard.
- **The ship floats**, on both maps.
- **A new Capital and ship, as pictures only.** You said yes to the upload; Studio needs the two files shared first. [Pictures](superpowers/specs/2026-12-25-new-capital-and-ship.md).
- **The command bar on a computer** hides our line, buttons and news while it is open. **A safe recorder:** if it fails, only the replay is lost.
- **The touch-the-thing GUI**, no menu. [Pictures and choices](superpowers/specs/2026-12-25-touch-the-thing-gui.md). **The win screen in the war room.** [Design](superpowers/specs/2026-12-24-win-screen-design.md). **Staff tools on a phone**; type `;unrole` to take a rank away there.

**Rule since 2026-12-25:** the computer works like the phone, just with more room and keys. If something is only done for the phone, it needs a real reason ([GUI.md](GUI.md#one-game-on-every-device)).

**Accepted before this:** the armies, the ruler character, the crown on the badge.

**The game in Studio is not saved to Roblox until Cody presses Ctrl+S.**

**Switches:** `;fog off` turns off the fog. `;smallmap off` turns off the weak-phone map. On Workspace, the attribute `CornerMap` set to true brings back the small map, and `WarRoom` set to false brings back the old waiting screen and result window. A backup of the old GUI parts that lived only in Studio is in `ServerStorage.OldGuiBackup_20261225`.

**Cody's rule since 2026-12-24:** push finished work and proposals to GitHub before reporting them to him, so they can be reviewed.

## Waiting on Cody

1. **Press Ctrl+S** in Studio. Publishing is his to do. Then try the fog (FOG-01), and the command bar on a computer (CMD-01).
   - **Share two files with Studio** (MCP, MCP Permissions, Local file access): `MapCapitalKit.glb` and `MapShipKit.glb`. Then the agent uploads each once and puts them in the game.
   - **Private chat with three real accounts** (CHAT-PRIV-01), before playing with strangers.
2. **Try the new GUI and the win screen** with friends: TOUCH-01, TOUCH-02 and WIN-01 in [OPEN_CHECKS](OPEN_CHECKS.md). In the same test: the ruler and the waiting room (RULER-01, ROOM-01), the weak-phone map (MAP-LOW-01) and many armies close together (ARMY-03), the last two on a real phone.
3. **The live checks**, any not done yet: real censoring first (MOD-FILTER-LIVE), then staff Join, the lobby with a second account, and a real phone. On 2026-12-24 Cody said he had "tested lots of things" on the published game, without naming them, so these stay open until he says which passed.
4. **Drag the map** on the published game, on a computer and a phone: names should stay steady, and badges and alerts should keep up (MAP-NAMES-01).
5. **Try joining with no free land** (LANDLESS-01): run `;fillmap`, then have a second account join. `;fillmap off` undoes it.
6. **Loading screen, after publishing:** how long it stays on a computer and a real phone (LOAD-01), and moving between the lobby and a match (LOAD-02). Then the agent finds what takes the 13 seconds.
7. **After publishing, join with a second account that has no rank** and confirm no Kohl's VIP notice appears (KOHL-VIP-01).
8. **Sounds.** A yes or no to uploading the one file of small interface sounds; until then those stay silent. After publishing: You, Settings, Sound check, all 38 steps (SOUND-01); a slider that stays after leaving (SOUND-02). [Sound design](superpowers/specs/2026-12-20-sound-design.md).
9. **Take back a lord's province** (TAKEBACK-01), and whether the lords' reports and the AI rulers' lines read well and are rare enough (AI-ALIVE-01), in the same playtest.
10. **A 6-AI match** with D, E and C in it; then we revisit AI rulers fighting each other (B). A and B are left out for now.
11. **Parts 2 to 4 of the [armies design](superpowers/specs/2026-12-24-armies-capture-succession-design.md)** (capture, succession, dungeon) are not approved. Before Part 3, the agent shows when a captor would choose ransom over execution.

What Cody has accepted, tried, or not yet seen: [log/ACCEPTED.md](log/ACCEPTED.md). Every open check: [OPEN_CHECKS.md](OPEN_CHECKS.md).

## Next planned work

1. Fix what Cody's test finds.
2. The new Capital and ship in the game, once the two files are shared.
3. Capture, ransom, the dungeon and succession: next after that, and they still need his yes.
4. Beta testers.

**Reminder:** when marching armies, capture and succession, and the win screen are all finished, remind Cody about the [walk-around lobby idea](superpowers/specs/2026-12-24-walk-around-lobby-brief.md). The win screen is built.

New AI features are paused. Visiting provinces, hosted events, skins and a currency, day and night, and consoles are ideas only. Full order: [ROADMAP.md](ROADMAP.md).

## Known problems

- **One real phone so far:** Cody's iPhone 14 Pro Max, one match alone. A weak phone, many armies close together, and sixteen finished rulers in the room have only been simulated, at this PC's speed.
- When a match has no recording, the two boards in the war room stay empty.
- **Fog:** beaches and roads are not greyer in the fog. A stranger's ship may cut across a cape. The speed is only measured on this PC. With many allies a ruler sees most of the map.
- This ground holds at most 36 provinces; the Vale has 32.
- The win screen has only recorded matches of 1 to 2 minutes and a made-up long one.
- Someone who joins or comes back after the match ended should get the replay; not tested.
- Dragging near the edge of the screen should slide the map; not tested.
- On the smallest phone at the largest text, the Build page needs scrolling to reach Capital.
- The weak-phone map has small steps along the shore, and thin dark lines between ground pieces close up.
- Close up at high graphics, the grass hides the soldiers' legs.
- Big maps loaded too slowly: about 42 seconds for 96 provinces, mostly ship routes. Those are now found 4 to 6 times faster on the two small maps; 96 provinces was not measured again.
- The admin panel lists `;fog` but can't run it by clicking; type it in the command bar. The weak-phone map's loading time was not measured again.
- In Studio the game needs about 13 seconds to be ready, close to the loading screen's 20-second limit. Real load times are not measured.
- The take-back notice to other players has only been seen by one Studio player.
- The small interface sounds are silent until their file is uploaded. Nobody has heard the mix.
- Each music state has one track, so a long war or final stretch repeats it.
- Three server-wide admin sound settings now do nothing: Interaction, Notification and Warning volume.
- Neither sound library has a real horse. A CC0 one to upload is Cody's call, later.
- Between two servers the loading screen is a still picture, and that part has only been read about, not seen.
- Kohl's VIP offer is off, but not yet seen by a player with no rank.
- Rejoining a match gives a fresh ruler; the old land is not returned.
- A staff join ticket lasts 3 minutes and is not tied to one match.
- The compile tool lives only on Cody's PC (`tmp/` is not in Git).

## Where things are

Interface rules: [GUI.md](GUI.md). Rules, such as alliances: [DESIGN.md](DESIGN.md#diplomacy-and-alliances). Testing the lobby: [TESTING.md](TESTING.md#lobby-and-match-servers). Latest work log: [log/2026-12.md](log/2026-12.md).
