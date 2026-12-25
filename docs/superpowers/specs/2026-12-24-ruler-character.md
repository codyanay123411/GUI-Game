# The ruler character

Status: **made in Blender on 2026-12-24, waiting for Cody to look. Not uploaded, not in the game.** Plain block figures stand in for it.

**Cody's words:** "Players never use their own Roblox avatar in our 3D places. They walk around as their ruler, everywhere: the war room, the lobby, the dungeon and visiting provinces." "Same art style and shapes as the ruler on the horse on the map, but full size." [Ruling](../../log/DECISIONS.md#2026-12-24--any-map-the-ruler-character-war-room-step-2-and-fog-approved).

## How it looks

![Front, side, back, and with another head](images/2026-12-24-ruler-sides.jpg)
![Close up](images/2026-12-24-ruler-close.jpg)
![Walking, five moments of one step](images/2026-12-24-ruler-walk.jpg)
![Several together](images/2026-12-24-ruler-room.jpg)

These are Blender pictures. In the game light and shadows will be plainer.

It is the rider from the map: the helm with the nose guard, mail, a tunic and cloak in the player's colour, belt, sword, gloves and boots. New: a gold band on the helm and a gold clasp, a face with a beard, and hands. About as tall as a Roblox character.

## Your choice

**The head:** the helm with a gold band (agent's pick, because it matches the rider), or the crown in the last figure. Both are made. The other one could become the first skin.

## Swapping looks

The body is 14 pieces hung on fixed joints, and the walk belongs to the joints, not to the pieces. **A skin is a new set of pieces**: all 14, or only a head or a cloak. The code and the walk don't change.

| Piece | Rules for a skin |
| --- | --- |
| Head, body, tunic, front and back of the skirt, cloak, and left and right upper arm, lower arm, upper leg, lower leg | Same names, and each turns around the same joint |
| Tunic, skirt and cloak | Take the player's colour, so people can still be told apart |
| Everything else | Painted on one small picture |

How a look is stored in the game is written at the top of `RulerFigure`.

## Weak phones

| | |
| --- | --- |
| One ruler | 3,616 triangles, 14 pieces |
| Sixteen | About 58,000 triangles, 224 pieces. The same pieces are shared, which Roblox draws together |
| Movement | Worked out on each phone. The server sends only where people stand, as now |
| Shadows | Off, like the riders and soldiers |

**Measured in Studio:** sixteen walking stand-ins ran at a steady 60 frames a second at this PC's speed. **Not measured:** sixteen of the finished rulers. That needs the model in the game, and so the upload. If it is too heavy, a simpler version for figures farther away is the next step.

## Next

1. Cody looks, and picks the head.
2. The upload, one file, which **needs its own yes**.
3. It replaces the stand-ins, is checked up close in the game, and is measured with 16.
