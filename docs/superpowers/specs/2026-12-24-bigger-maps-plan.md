# Maps with 100 provinces or more

Status: **steps 1 and 2 approved by Cody on 2026-12-24, to be done together with the fog edge test, after the GUI. Steps 3 to 5 wait "until I want a big map". Steps 1 and 2 were built on 2026-12-25.** "The Vale must look and play the same, just load faster."

**Cody's words:** "a map can have 39 provinces at most today. I want room for 100 or more someday. Before fog of war is built, find a way past that limit that also works with fog, the weak-phone map and the corner map." "Vale must look the same."

## Why there is a limit

The ground is Roblox terrain, and Roblox gives a game 62 kinds of ground it can colour itself. Today **each province uses one kind for itself**. After Roblox's own kinds, the sand and the roads, 39 are left. Fog needs about 3 more, so with fog it would be 36.

## The idea

Bigger maps use **one kind of ground per ruler, not per province**. Two provinces of the same ruler and the same land type already look alike, so they can share.

- A match has at most 16 rulers plus unclaimed land, however big the map is.
- There are three land types (plain, forest, mountain), so 17 colours could need 51 kinds. When there is no room, the smallest realms use one shade for all their land. Borders, names and trees still show the difference.
- A few kinds are kept free for provinces that flash during a battle.
- When a province changes hands, its ground is repainted, spread over several frames.

**The Vale stays exactly as it is.** Maps with 36 provinces or fewer keep today's way, so nothing about the Vale's ground changes.

## Does it work with the rest?

| Part | Answer |
| --- | --- |
| **Fog** | Yes, and it shares the work. The moving edge of the fog needs the same repainting, so it is built once |
| **Weak-phone map** | No limit on provinces: it is made of small plates, each with its own colour. But 96 provinces would mean about three times the parts, which needs a check and probably larger plates |
| **Corner map** | No limit. Provinces get tiny, so on a big map it may need to show only the area around you |
| **The wall map, names and borders** | No limit. The names on the wall map need a check |

## What was measured

On Cody's PC, in Studio. **Not measured on a phone**, which will be slower.

| | Vale, 32 | Made-up map, 96 |
| --- | --- | --- |
| Working out the land | 2.8 seconds | **42 seconds** |
| Repainting one province | 3 to 10 thousandths of a second | The same: it depends on the province's size, not the map's |

The 42 seconds is the real problem, because the loading screen gives up after 20. Most of it is one thing: **finding ship routes**, which tries every coast against every coast on other islands. From 32 to 64 provinces that part went from 1.1 to 9.4 seconds, and everything else from 1.6 to 4.1.

With the ship routes fixed, 96 provinces should take about 7 seconds on this PC. That is an estimate.

## What it costs

| | |
| --- | --- |
| **Money and uploads** | None |
| **What gets worse on big maps** | Small realms can lose the shade difference between plain, forest and mountain. A province changes colour over a moment, not at once |
| **What gets worse on the Vale** | Nothing |
| **Risk** | Phone speed while repainting, and loading time on phones. Both need a real phone before a big map is released |
| **Not solved by this** | Drawing a 100-province map, and its balance: match length, travel times and how much land wins |

## Build steps

Each is checked against pictures of the Vale before and after, and shown to you.

1. **Faster ship routes.** Same routes on the Vale, found faster. Helps loading today too.
2. **Repainting a province**, together with the fog's edge test, because they are the same work.
3. **Shared ground for big maps**, tried on a hidden test map of about 48 provinces first, then about 100.
4. **The weak-phone map and the corner map** at that size.
5. **A real phone**, after publishing.

Steps 1 and 2 are needed for fog anyway. Steps 3 to 5 can wait until you want a big map.

**Agent's pick:** build steps 1 and 2 with fog, and leave 3 to 5 until a big map is drawn. Fog then can't get in the way of big maps later.

Big-map tests run in a separate Studio window on a copy, in small pieces, after the work is on GitHub. [Why](../../TESTING.md#heavy-tests).
