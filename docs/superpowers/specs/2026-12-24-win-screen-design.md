# The win screen: replay, ranks and key moments

Status: **updated 2026-12-24 for the [war room](2026-12-24-war-room-design.md), and approved by Cody the same day.** **Built on 2026-12-25 and tested by the agent in Studio; not yet seen by Cody.** [What it looks like in the game](2026-12-25-touch-the-thing-gui.md#pictures-from-the-game). It follows the [touch-the-thing GUI](2026-12-25-touch-the-thing-gui.md): no bar at the bottom, and Final map, Result and Lobby are under your crest. His three earlier answers are kept, and the 50 seconds in the first one count from when the replay starts.
The reference is a clip of another game's ending. It only shows which systems he wants and how they work; the look is our own game's.

Anything not in Cody's answers below is the agent's suggestion and easy to change.

## The idea in one minute

When a match ends, everyone goes back to the war room, and the whole match replays on the map on the wall in about half a minute: land changes colour, rulers ride, armies march. Boards beside it show how everyone did and the moments that mattered. **Look closer** opens it all on your own screen, where you can pause, drag the bar, or press a moment to jump to it. Nobody is sent away before the replay ends.

## The pictures

**In the room**

![The war room after a match](images/2026-12-24-war-room-after.jpg)

**Look closer.** This is the screen Cody saw before, unchanged except that a **Back to the room** button joins the others. The names and numbers are made up. The map is the real Vale, and the ending follows the real rules of a 30-minute match: Vee's realm holds 18 provinces, and wins at 22:00 when the land needed drops from 20 to 16.

**Computer**

![Win screen on a computer](images/2026-12-24-win-screen-computer.png)

**Phone**

![Win screen on a phone](images/2026-12-24-win-screen-phone.png)

On a phone the ranks and the key moments share one space, with a button for each. Your own row shows all your numbers; tap any other row to open it.

## How it fits with today

| Part | In the room | In Look closer |
| --- | --- | --- |
| Victory, Realm Victory or Defeat | Over the final map for 3 seconds, then at the top of the screen | Heading |
| Ranking | Left board: place, name, land | Full list |
| Stats (troops, defeated, raised, lost) | Not on the board; too small to read | Full list. On a phone, tap a row |
| Key moments | Right board. Each lights up as the replay reaches it | List. Press one to jump to it |
| Replay | On the wall, once, the same for everyone | Your own: pause, 2x, drag, Replay |
| Play again (a vote) | Button with the count | Same button |
| Lobby | Button, at any time | Same button |
| Inspect final map | Button. Shows the real 3D map; **Back to the room** returns | Same button |

**When enough people vote Play again** nobody moves. The boards go back to the settings and who is here, and the wall shows the plain map.

There is no countdown. In the clip the replay needed about 30 seconds, but players were sent off after 10.

## Cody's answers, 2026-12-24

1. **Play again** waits until the replay has had time to play once, 50 seconds at most, unless everyone still there has voted. **Lobby** works at any time.
2. **Ranking is by realm**, with vassals listed right under their ruler.
3. **Everyone's numbers are shown:** troops, raised, defeated and lost. Gold, private chats, council votes and refused offers stay private, and so do plans that never happened.

## What no longer fits

Three things changed because of the room. Cody has answered the clashes [in the room design](2026-12-24-war-room-design.md#where-this-clashes-with-your-rules).

- **"Everyone controls their own replay"** is now true only in Look closer. The wall is shared.
- **"50 seconds at most"** (answer 1) needs a starting point, because the replay now begins about 8 seconds after the match ends.
- **"Inspect final map hides the screen; the menu's Match result brings it back"** becomes a button to and from the room.

Answers 2 and 3 fit as they are.

## The replay

- **Length:** 30 seconds for a 30-minute match, 40 for an hour, 50 for anything longer. The clip runs at about the same pace.
- **Speed:** steady, so the bar always matches the match clock. A 2x button, pause and a draggable bar.
- **It plays once on the wall**, for everyone at the same moment, then rests on the final map. In Look closer everyone controls their own, with a Replay button.
- **What moves:** land in its realm's colour, each ruler's round badge, and each sent army's square badge with its size mark (I to IV).
- **What doesn't:** buildings, troop numbers and chat.
- **The map** is the flat one the game already has, so it costs a phone little.

## The numbers

| Column | Meaning |
| --- | --- |
| Land | Provinces held at the end |
| Troops | Army size at the end |
| Defeated | Enemy soldiers and militia lost to you in battle |
| Raised | Troops recruited. The starting 350 is not counted |
| Lost | Your own soldiers lost in battle |

When several rulers fight on one side, each gets a share of Defeated by the troops they sent.

**Order.** The winner first, then realms by land, counted the way winning counts it (an AI lord's province is worth a third). Ties go to the realm with more troops. Realms with no land come last, the longest-lasting first.

**Special cases**

| Who | What the list shows |
| --- | --- |
| Vassal | Under their ruler at the end, "serves Vee". No place number of their own |
| AI ruler | Ranked like anyone, marked (AI) |
| AI lord | Not listed. Their land and troops count for their liege |
| Joined late | Ranked like anyone, "joined at 12:30" |
| Left | Listed last, dimmed, "left at 18:20", with the numbers they had then |
| Left and came back | One row. Troops and land are the new ruler's; the other three add up |
| Came back after the end | Appears in the room, with the same boards and replay. New players are still not let in |

The list scrolls. Your own row is lit and always in view when the screen opens.

## Key moments

At most 12, in time order, with the most important picked first:

1. The winning capture, or the drop in land needed that decided it
2. A Capital taken, or a ruler beaten
3. A betrayal
4. A player swearing to another, or an alliance broken by an attack
5. The lead changing hands
6. The biggest battle
7. A first King or higher title
8. A player leaving while holding land

Only things everyone could already see during the match are used. A private deal never appears.

**Later, when captures exist:** "Vee captured Rook", "Rook was ransomed for 2 provinces", "Rook was executed. Their heir rules on." A prisoner's badge shows chains on the map. An heir stays on the same row as the ruler before them. The recording has room for new kinds of event, so nothing is rebuilt.

## The hard part: recording without lag

**Don't film it; write down what happened.** Only two kinds of thing are recorded: "this province changed hands" and "this ruler or army set off from here to there". The replay works out everything in between, using the same roads.

- A ride or march is 9 bytes. A province changing hands is 8.
- Nothing runs every frame. The server only writes when something happens, a few times a second at the very busiest.
- Nothing is sent during the match. At the end it goes to each player in small pieces over 2 to 3 seconds, while the winner is shown and everyone arrives in the room.
- It lives in the server's memory and goes when the next match starts. Nothing is saved to Roblox.

**Estimated size, 16 players and 6 AI rulers**

| Match | Busy (each ruler sets off every 20 seconds and sends an army every 45) | Worst case (nobody ever stands still) |
| --- | --- | --- |
| 30 minutes | about 40 KB | about 105 KB |
| 1 hour | about 80 KB | about 210 KB |
| No limit, 4 hours | about 310 KB | stops growing at 600 KB |

For scale, 40 KB is less than half of one of the pictures above.

**No time limit.** The recording stops growing at 600 KB, which a busy match reaches after about 7 hours. Then the oldest peaceful rides are dropped. Every capture and key moment is kept, so the land always replays correctly.

**How sure is this?** The sizes are worked out, not recorded from a real match. Measured in Studio: writing 20,000 events took 1.3 thousandths of a second. Build step 1 replaces the table with real numbers before any screen is made.

## Build steps

Each is shown to Cody before the next. The [war room's steps](2026-12-24-war-room-design.md#build-steps) say how the two fit together.

1. **Recorder only.** No screen. Record matches in Studio, then report the real size and cost with 22 rulers.
2. **Ranks and numbers** in Look closer and on the left board, with today's buttons.
3. **The replay map** on the wall and in Look closer, with the bar, pause and 2x.
4. **Key moments**, and jumping to them.
5. **Phone layout**, largest text, and a real phone.
6. **The Play again rule** in answer 1.

## Not in this design

Sharing or saving replays, watching old matches, and medals or rewards. The ranks here could later feed the Ranked mode in the [walk-around lobby idea](2026-12-24-walk-around-lobby-brief.md).

## Measured on 2026-12-25

- **A made-up heavy match** (22 rulers, 60 minutes, a trip every 20 seconds each): 221 KB, against the limit of 600 KB. Reading it takes about 9 ms on Cody's PC; jumping to any moment about 1 ms.
- **Real test matches** were only 1 to 2 minutes long and under 1 KB. A real 30-minute match has not been measured.
- **On the server**, following everyone's trips costs less than 0.01 ms each time they change.
- **Play again:** with 2 of 3 votes in, the room opened 39 seconds after the end, when the replay had played once. When everyone had voted it opened at once.
