# The ruler character

Status: **approved by Cody on 2026-12-24, uploaded once with both heads, and in the waiting room.** It replaced the plain figures there.

**Cody's words:** "Players never use their own Roblox avatar in our 3D places. They walk around as their ruler, everywhere: the war room, the lobby, the dungeon and visiting provinces." "Same art style and shapes as the ruler on the horse on the map, but full size." [Ruling](../../log/DECISIONS.md#2026-12-24--any-map-the-ruler-character-war-room-step-2-and-fog-approved).

## How it looks

![Front, side, back, and with another head](images/2026-12-24-ruler-sides.jpg)
![Close up](images/2026-12-24-ruler-close.jpg)
![Walking, five moments of one step](images/2026-12-24-ruler-walk.jpg)
![Several together](images/2026-12-24-ruler-room.jpg)

These are Blender pictures.

It is the rider from the map: the helm with the nose guard, mail, a tunic and cloak in the player's colour, belt, sword, gloves and boots. New: a gold band on the helm and a gold clasp, a face with a beard, and hands. About as tall as a Roblox character.

## In the game

![In the game, up close, walking, and sixteen together](images/2026-12-24-ruler-in-game.jpg)

**The head:** everyone wears the helm. A King or an Emperor wears the crown. In normal play nobody has that rank before a match starts, so the crown will first show when everyone comes back to the room after a match (war room step 4).

## The crown on the map's rider

**Cody, 2026-12-24:** "Only on the round badge above the rider, for Kings and Emperors. Not on the rider himself, it's too tiny to notice. No new model and no upload." Built the same day, drawn from plain shapes:

![The crown on the badge](images/2026-12-24-crown-badge.jpg)

What the rider itself would have taken, kept as the record:

- The rider on the map is one piece, helm included. A crowned one needs a second rider piece, made in Blender from the same rider, and **one more upload with its own yes**.
- A small change in the code: swap the piece when a ruler becomes, or stops being, King or Emperor. Speed stays about the same.
- **The catch:** from normal zoom a rider's crown is a few dots. To see rank from far away, the round crest above the rider would need a small crown as well. That needs no upload.
- **With fog**, a rival's crown shows only while you can see them.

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

**Measured in Studio:** sixteen finished rulers on a simulated Galaxy A06 at the lowest graphics ran at 59 to 60 frames a second, the same as without them. A simulated phone still uses this PC's speed, so a **real weak phone is not measured** (ROOM-02). If it is too heavy there, a simpler version for figures farther away is the next step.

## Next

Cody looks at it in the game (RULER-01), then a real phone after publishing (ROOM-02).
