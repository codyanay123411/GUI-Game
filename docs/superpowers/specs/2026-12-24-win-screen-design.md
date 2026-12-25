# The win screen: replay, ranks and key moments

Status: **proposed 2026-12-24, waiting for Cody. Nothing is built.** Asked for by Cody; the reference is a clip of another game's ending. We copy how it works, not its art, names or exact layout.

**Choice** needs Cody's answer; the recommended option is marked. Everything else is the agent's suggestion and easy to change.

## The idea in one minute

When a match ends, a small map replays the whole thing in about half a minute: land changes colour, rulers ride, armies march. Beside it is how everyone did, and below that the moments that mattered. You can pause, drag the bar, or press a moment to jump to it. Nobody is sent away before the replay ends.

## The picture

The names and numbers are made up. The map is the real Vale.

**Computer**

![Win screen on a computer](images/2026-12-24-win-screen-computer.png)

**Phone**

![Win screen on a phone](images/2026-12-24-win-screen-phone.png)

On a phone the ranks and the key moments share one space, with a button for each. Your own row shows all your numbers; tap any other row to open it.

## How it fits with today

| Today | With the new screen |
| --- | --- |
| Result card: Victory, Realm Victory or Defeat | The same three words, as the heading |
| Inspect final map | Stays. Hides the screen; the menu's Match result brings it back, as now |
| Play again (a vote) | Stays, with the count on the button. See choice 1 |
| Lobby | Stays. You can leave whenever you like |

There is no countdown. In the clip the replay needed about 30 seconds, but players were sent off after 10.

## Your choices

- **1. Play again can cut the replay short.** Today everyone goes back to the waiting room the moment half have voted. That clashes with "nobody is sent away before it ends".
  - **The vote counts at once, but the move waits until the replay has had time to play once. If everybody still there has voted, it goes straight away (recommended).** At most 50 seconds.
  - Keep today's rule. Faster, but half the players can end it for the rest.
- **2. Who is ranked?**
  - **Realms (recommended).** A realm's place comes from all its land, with vassals listed under their ruler. It matches how a match is won, and a vassal of the winner sees "Realm Victory" at the top.
  - Each ruler alone, by their own land. Simpler, but a loyal vassal of the winner could come 6th.
- **3. Which secrets are shown once it is over?** Troop numbers are hidden during a match.
  - **Everyone's final troops, raised, defeated and lost (recommended).** Nothing can be done with them any more.
  - Only your own numbers.
  - Either way these stay secret for good: private chats, council votes, refused offers, gold, and plans that never happened.

## The replay

- **Length:** 30 seconds for a 30-minute match, 40 for an hour, 50 for anything longer. The clip runs at about the same pace.
- **Speed:** steady, so the bar always matches the match clock. A 2x button, pause and a draggable bar.
- **It plays once**, then rests on the final map. A Replay button starts it again. Everyone controls their own.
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
| Joined after the end | Sees the same screen and the replay |

The list scrolls. Your own row is lit and always in view when the screen opens.

## Key moments

At most 12, in time order, with the most important picked first:

1. The winning capture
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
- Nothing is sent during the match. At the end it goes to each player in small pieces over 2 to 3 seconds, behind the result heading.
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

Each is shown to Cody before the next.

1. **Recorder only.** No screen. Record matches in Studio, then report the real size and cost with 22 rulers.
2. **Ranks and numbers** on the new screen, with today's buttons.
3. **The replay map**, bar, pause and 2x.
4. **Key moments**, and jumping to them.
5. **Phone layout**, largest text, and a real phone.
6. **The Play again rule**, whichever is chosen.

## Not in this design

Sharing or saving replays, watching old matches, and medals or rewards. The ranks here could later feed the Ranked mode in the [walk-around lobby idea](2026-12-24-walk-around-lobby-brief.md).
