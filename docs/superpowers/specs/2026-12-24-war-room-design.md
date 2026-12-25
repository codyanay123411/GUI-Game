# The war room: a 3D waiting room

Status: **approved by Cody on 2026-12-24 with the answers [below](#codys-answers). Steps 1 to 3 are built: the waiting room is the [finished room](#step-3-the-finished-room), with the finished rulers in it.** Cody has not tried it yet. Step 4 comes in step 6 of the [GUI design](2026-12-24-phone-first-gui-design.md). It changes the [win screen design](2026-12-24-win-screen-design.md), which is updated to match.

**Cody's words:** a small medieval 3D room as my Roblox character, with the other players. (Changed the same day: everyone is their [ruler](2026-12-24-ruler-character.md), never a Roblox avatar.) A big war table map on the wall shows the game's map and all its territories. When the match ends, everyone goes back to that room, and the whole match replays on the war table.

Everything else here is the agent's suggestion. The names are made up, the map is the real Vale, and the figures are stand-ins for the ruler character. The wall shows whichever map was picked.

## Before the match

![The war room before a match](images/2026-12-24-war-room-before.jpg)

You arrive standing in front of the map. The boards on each side show the settings and who is here. Walking around is only for fun: **every button is on screen, so nobody has to walk anywhere to play.** (Changed on 2026-12-24 by the [GUI design](2026-12-24-phone-first-gui-design.md): Settings, Invite and Lobby move into the Menu, once that step is built.)

## After the match

![The war room after a match](images/2026-12-24-war-room-after.jpg)

The final map says who won for 3 seconds. The screen fades, and everyone is standing in the room. The replay plays on the wall for the whole room at the same moment, so you can talk about it.

## What happens in the room

| Today | In the room |
| --- | --- |
| Settings (host) | **Settings** opens today's panel. The left board shows the result to everyone |
| Start (host) | A gold **Start** button for the host, always on screen |
| Ready and the 45-second countdown | The same place, for matches opened by Play. The countdown shows beside the match name |
| Who is here, and removing someone | The right board, and the same list in Settings. The host removes people from the list |
| Invite | The same button. A friend who accepts appears in the room |
| Chat | Same chat, same filter, same button. What you write also shows above your head for a few seconds |
| Lobby | Same button |

**Good manners.** Players walk through each other, so nobody can block the map or trap anyone. No jumping on the table, no tools, no voice. Admin commands for characters stay off.

**If the host presses Start** while you are walking or reading, the screen fades to the 3D campaign map, as now.

## On a phone

![Before the match on a phone](images/2026-12-24-war-room-before-phone.jpg)

![After the match on a phone](images/2026-12-24-war-room-after-phone.jpg)

The wall is for the mood. The names on it are too small to read on a phone, so **Map** (or tapping the wall) fills the screen:

![The map opened on a phone](images/2026-12-24-war-room-map-phone.jpg)

After a match the same tap is **Look closer**, which opens the win screen Cody already saw. Roblox's thumbstick shows only in this room.

## People who come and go

| Who | What happens |
| --- | --- |
| Arrives before the start | Appears in the room |
| Joins after the start | Goes straight to the map, as now. No room |
| Comes back after the end | Appears in the room. The replay is wherever the others are, and they can start their own from the beginning |
| New player, after the end | Still not let in, as now |
| Leaves during the replay | Nothing changes for the others |
| Is on another screen when the match ends | It closes. They are moved with everyone else |

## How long it takes

- **Before the match: about the same as now, or sooner.** The room is small: about 5,000 triangles in this drawing, less than one full province. It can open while the big map is still being prepared behind it.
- **After the match: no loading.** The room is on the same server and is already there. It is a half-second fade.
- **Players' rulers** are drawn by each screen from the same few pieces. Nobody's avatar has to load.
- **Not measured:** all of this is from reading the code and the drawing. Studio needs about 13 seconds to be ready today; the published game has not been measured. Build step 1 measures it before anything else is made.

## Used again later

The room is a kit: wall, floor, beam, window, torch, banner, table, framed map, board, door.

| Place | Same pieces | New pieces |
| --- | --- | --- |
| War room | All of them | |
| Walk-around lobby | Several rooms joined by doors; boards become leaderboards and live games | Signs, a tournament board |
| Dungeon | Walls, floor, torches, door, darker light | Bars, straw, chains |
| Visiting a castle | All of them | Furniture for each level |

The code is shared too. "Put these players in this room, let them walk, show their words above their heads, take them out again" is written once, with no rule about waiting or winning inside it.

## Cody's answers

2026-12-24. All four suggestions below were chosen.

1. Replay: "both. One on the wall for everyone, plus Look closer for your own with pause and 2x."
2. Play again: "count the 50 seconds from when the replay starts."
3. "It's one room for the whole match. It's the waiting room before the match, and the same room everyone comes back to at the end. Build it as the waiting room first, then add the rankings, key moments and replay to that same room."
4. "The map hangs on the wall with a real table under it."

"Begin with the plain test room and measure loading and phone speed. Show me each step before the next. Uploading the room's models still needs its own yes."

## Where this clashes with your rules

Answered above. Kept as the record of what was asked.

| # | The clash | Suggested | Other choice |
| --- | --- | --- | --- |
| 1 | **Your own replay, or one together?** The win screen says everyone controls their own replay. A wall everyone watches can only show one. | **Both.** The wall plays once for everyone. Look closer gives you your own, with pause, 2x and jumping | Only your own: each player's wall differs, so "look at that!" makes no sense |
| 2 | **The 50-second limit on Play again.** The longest replay is 50 seconds, but it now starts about 8 seconds after the match ends (3 for the winner, a fade, and time to arrive). | **Count from the start of the replay.** At most about 58 seconds after the match ends | Keep 50 from the end, and shorten the longest replay to 42 seconds |
| 3 | **The order of work.** You said the walk-around lobby waits until armies, capture and the win screen are done. This room is its first piece. | **Build the room with the win screen**, after marching armies. The rest of the lobby still waits for your reminder | Win screen first as a flat screen, room later. Some work is done twice |
| 4 | **"War table on the wall."** A table lies flat, but a flat map can't be read from standing height. | **The map hangs on the wall**, with a real table under it, as drawn | A flat table you look down on |

Play again used to mean "back to the waiting room". Now you are already in it, so the boards simply change and nobody moves.

## Build steps

Each is shown to you before the next. Each works on its own.

1. **An empty test room** made of plain blocks, in Studio only: stand in it, walk, leave for the match, come back. Measure loading and phone speed with 16 characters.
2. **The waiting room moves in:** buttons, settings, chat above heads, Ready, the map on the wall. Today's waiting screen stays as a fallback.
3. **The real room**, made in Blender. You see it before the upload, which **needs its own yes**.
4. **After the match:** the winner, the fade and the boards with ranks, on top of win screen steps 1 and 2.
5. **The replay on the wall**, with Look closer. This is win screen steps 3 and 4.
6. **Phone, largest text and a real phone.**

## Step 1: the test room

Replaced by step 2 the same day; `WarRoomTest` no longer does anything. The measurements still count.

Built on 2026-12-24 from plain blocks, in Studio only. 48 studs wide, 36 deep, with a table and a blank board on the wall.

**To see it:** in Studio select Workspace and add two attributes: `WarRoomTest`, a boolean, ticked; and `WarRoomTestBots`, a number, 15 (stand-ins that walk about). Press Play, then **To the war room**. Remove both afterwards. The published game never shows it.

| Measured in Studio | Result |
| --- | --- |
| Room and your character ready after the game starts | 0.45 seconds. The map needs 5.7 to 6.1 |
| Entering or leaving, with the fade | 0.43 seconds, the first time 0.47 |
| 16 characters on a simulated Galaxy A06 | 17 ms a frame, about the same as the map |
| The first time you enter | One stutter of 0.14 to 0.19 seconds |

So the waiting room could open about 5 seconds sooner than today's.

**What this doesn't prove.** A simulated phone runs at this PC's speed. The 15 stand-ins wore one outfit; 16 different ones cost more. The thumbstick shows, but was not dragged. No second player has been in the room.

**Learned:** at the lowest graphics torches give no light, so the room needs a brighter base light of its own.

## Step 2: the waiting room

Built on 2026-12-24. Today's waiting screen is now this room, for hosted matches and for Play.

![Sixteen in the room, on the Vale](images/2026-12-24-war-room-built.jpg)
![Chat, and the words above the head, on the test map](images/2026-12-24-war-room-built-chat.jpg)
![The Map button](images/2026-12-24-war-room-built-map.jpg)

The names on these pictures are blurred on purpose.

- **The bar:** the match, who is here, and Map, Settings, Chat, Invite, Lobby and Start (or Ready). Settings and Chat open today's panels.
- **The wall** draws the picked map from its own data, and changes the moment the host picks another. Tapping it is the same as Map. On a small screen the full-screen map scrolls, so names stay readable.
- **The boards** show the settings and who is here.
- **Figures:** plain blocks with a colour each, a name, and what they said for 6 seconds. The colour is only for the room; your realm's colour comes at the start, as before.
- **Off switch:** set the attribute `WarRoom` to false on Workspace before a server starts, and the old waiting screen is back.
- **Joining after the start** goes straight to the map. After Play again everyone is back in the room.

**Agent's calls:** walking at 10 studs a second instead of Roblox's 16, because the room is small; words above heads for 6 seconds, at most 90 letters; Invite, Lobby and Start only on the bar, not again in Settings.

**To fill the room with 15 walking figures,** in Studio only: add the attribute `WarRoomBots`, a number, 15, to Workspace, and remove it afterwards.

What was tested is in [the log](../../log/2026-12.md).

## Step 3: the finished room

![The finished room, in Blender](images/2026-12-24-war-room-finished.jpg)

That is the Blender picture. **In the game,** with 15 stand-ins and made-up names:

![In the game, on a computer](images/2026-12-24-war-room-in-game.jpg)
![In the game, on the smallest phone at the largest text](images/2026-12-24-war-room-in-game-phone.jpg)

- Stone walls, a beamed ceiling, a wall map with a gold edge, two boards, a table with maps and pieces, banners, torches, windows, benches, barrels and a carpet.
- **The wall map and boards are drawn by the game**, so they work for any map. The banners can take a colour.
- 75 pieces made from 17 shapes, about 10,000 triangles, one painted picture. That is about the same as three rulers.
- The kit is built so other rooms, such as the dungeon, can use the same pieces.

**Cody, 2026-12-24:** "It looks great." Two things to fix, then "yes to uploading WarRoomKit.glb, once."

- **The boards: fixed.** The words now shrink to fit, then go into two columns. A full room of 16 and 16 realms fit. Past 20 lines the last one says how many more. Tried up to 60 lines.
- **The spot near the ceiling: fixed.** The slanted brace on each post was inside out, so you could see through it from one side.
- **Uploaded once,** asset 115732033929672, approved by Roblox. That yes is now used; a new version needs a new one.
- **In the game.** If the pieces are ever missing, the room falls back to plain blocks.
- The bar across the top hides the top of the boards until GUI step 6 takes it away. Walking up to a board shows all of it.

## Not in this design

Emotes, sitting, seeing your own realm's banner in the room, voice chat, watching other matches, and anything you can win or lose in the room.
