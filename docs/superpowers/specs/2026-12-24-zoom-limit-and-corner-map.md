# A zoom limit and a map in the corner

Status: **answered by Cody on 2026-12-24: no zoom limit and no half-size map.** Weak devices use the small copy instead, and the corner map is built. [Ruling](../../log/DECISIONS.md#2026-12-24--armies-accepted-the-weak-phone-map-the-corner-map-and-two-proposals). Everything under "The limit" and "Ways to go" is history.

## In the game now

**A weak phone at the lowest graphics.** Real pictures from Studio, on a simulated Galaxy A06.

![Close, normal and far out](images/2026-12-24-weak-phone-map.jpg)

**The switch,** off and on, on the same phone:

![Off and on](images/2026-12-24-weak-phone-switch.jpg)

- **In a match:** type `;smallmap off`, and `;smallmap on` to bring it back. It changes everyone in that server at once.
- **For good:** in Studio select Workspace, add an attribute named `SmallMapCopy` of type boolean, leave it unticked, then save.

**The corner map:**

![Corner map in the game](images/2026-12-24-corner-map-in-game.jpg)

## Why land disappears

Roblox draws nothing farther from the camera than a limit set by the graphics level. Measured in Studio:

| Graphics level | Draws up to about |
| --- | --- |
| 1, the lowest | 480 to 560 studs |
| 3 | 1,200 to 1,600 |
| 6 to 10 | 1,600 to 2,200 |
| 17 | at least 3,000 |

Our camera is 150 studs from the land when closest and about 3,660 when the whole map shows. So at level 1 the far land is simply not drawn. Armies have nothing to do with it.

![Before: zoomed out at the lowest setting](../../evidence/2026-12-24-map-missing-lowest-graphics.jpg)

## The limit

Every corner of the screen has to stay within 480 studs. That allows the camera to go about 340 studs away, the same for everyone. Near the limit it looks almost straight down, because a slanted view reaches too far. Close up it tilts a little more than today (34 degrees instead of 27).

At level 1 on a simulated Galaxy A06 nothing was missing at any zoom, and the farthest corner was never more than 482 studs away.

![Weak phone](images/2026-12-24-zoom-limit-phone.jpg)

**It feels cramped.** You see about one province and parts of its neighbours. At the limit, borders show but the realm colours on the land do not.

## Ways to go

1. **Build the map at half size** (suggested). The same limit then shows twice as far each way, about four times the land. Land, buildings, armies and camera shrink together, so it looks the same size on screen. Roblox's ground can't get finer, so shores and mountains would be a bit rougher. How much is not known until it is tried.
2. **Keep the limit as it is** and lean on the corner map.
3. **Let players zoom out farther** and accept missing land at the lowest settings. This breaks Cody's rule that land must never disappear.

![Computer: the limit now, and with a half-size map](images/2026-12-24-zoom-limit-computer.jpg)

The second picture is today's map seen from twice as far. It shows how much would fit, not how the ground would look.

**Once the limit is chosen:** Recenter and the waiting room switch to the flat map, as Cody asked. The trial is saved as a [patch](2026-12-24-zoom-limit.patch) to `MapLandCamera`.

## The corner map, as drawn

- A flat view of the whole map, on screen during the whole match.
- Click or tap it and the camera goes there. A white outline shows what you are looking at.
- Computer: bottom right, above the province text.
- Phone: under Menu. The bottom of the screen stays free for thumbs and the province text.

![Computer](images/2026-12-24-corner-map-computer.jpg)

![Phone](images/2026-12-24-corner-map-phone.jpg)

These are drawn over real screenshots. Built with names off and no dots. On a phone it hides while Menu is open.
