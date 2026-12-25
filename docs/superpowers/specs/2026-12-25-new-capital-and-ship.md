# The new Capital and ship

Made in Blender on 2026-12-25 from [Cody's request](2026-12-25-devices-models-and-fog.md). **Status: in the game in Studio since 2026-12-25, not published, not yet seen by Cody.** Looks only: no cost, defense or rule changes.

## In the game

Put in on 2026-12-25, after Cody shared the files. Each was uploaded once and approved by Roblox: the Capital is asset 89969965603778, the ship 90287858312097. These pictures are from the game in Studio.

![Levels 1, 2 and 3; 4 and 5; damaged and ruined](images/2026-12-25-capital-in-game.jpg)

![A full province, the closest road, the fog, and the test map](images/2026-12-25-capital-full-province.jpg)

![The weak-phone map at a phone's shape](images/2026-12-25-capital-weak-phone.jpg)

![The ship from behind, the side and the front, and at the normal view](images/2026-12-25-ship-in-game.jpg)

**Choices made for Cody (agent's call).**

- The plot is 21 and the Capital is 5% smaller, so every building keeps its full size everywhere. To make room, 23 Capitals stand in a new place, and the other buildings moved in four provinces of the Vale: Thornbay, Brightfen, Ravenreach and Riverholt.
- The cloth and flags show the holder's color, and are gone on land nobody holds, like other banners.
- The white water sits just above the waves, or it would blink in and out.
- Flags, drapes and wings cast no shadow, to save work on a phone.

**Speed.** Old and new Capital swapped back and forth in one match, with every one of the 32 provinces full. That is far more than a real match, where each player has at most one Capital. Weak-phone map, simulated iPhone 14, zoomed out, middle of 8 rounds:

| | Processor | Graphics |
| --- | --- | --- |
| Old Capital | 6.75 ms | 1.78 ms |
| New | 6.83 ms | 1.85 ms |
| New, fewer shadows (in the game now) | 6.76 ms | 1.77 ms |

The differences are smaller than the wobble between rounds. This is this PC's speed, not a real phone's. A full province is now 48 pieces and about 6,900 triangles, over the 40 and 6,000 aimed for in the [first design](2026-12-16-towns-and-castles-design.md); nothing more was cut, because it measured the same.

**Checked in Studio, alone.** All 5 levels bought one by one the way a player does; damaged at levels 1 and 5, ruined; every level, damaged and ruined on the weak-phone map; four rulers' colors; roads and standing places measured against every Capital on the Vale and the test map (none covered; Ironlea's road comes closest); names, rulers and roads seen clear in a full province. In the fog, Capitals out of sight are not drawn and one fades when sight is lost; a rival's ship fades out as it sails away. No errors.

**Not checked.** A real phone. A rival player's real Capital seen by another player: AI rulers never build one, so the fog test drew Capitals on one screen. Damage at levels 2 to 4 was not looked at up close.

**The old models** are in `ServerStorage.OldCapitalShipBackup_20261225`.

## The Capital

A walled royal seat with a big gate between two round towers, a strong keep with a gold crown ring on top, and the ruler's color on long banners and tower flags.

| Level | What stands there |
| --- | --- |
| 1 | The keep, and a front wall with the big gate |
| 2 | Two front towers with flags |
| 3 | A taller keep, walls all the way round, four towers |
| 4 | Two palace wings with gold roofs inside the walls |
| 5 | The largest keep |
| Damaged | The keep's top is broken and burnt; from level 2 a corner tower too, from 3 a wall, from 4 a wing. Level 1 breaks a gate tower instead |
| Ruined | Broken walls and gate, an empty keep, the crown in the rubble |

![Five levels, then damaged, ruined, today's Capital, a castle and a town](images/2026-12-25-new-capital.jpg)

![Close up: level 1, level 5, and level 5 from behind](images/2026-12-25-new-capital-close.jpg)

![Normal zoom on a computer, then the same view in a phone's shape: Capital 1 and 5, castle 5, town 5](images/2026-12-25-new-capital-zoom.jpg)

**Weight.** Level 5 is 17 pieces and about 4,100 triangles. A province's limit is 40 pieces and 6,000 triangles for all four buildings, so when it goes in, the full province has to be measured again and may need trimming.

**Fit.** Its plot would grow from 18.8 to 22. Every province of the Vale and of the test map has room at full size except Frostfield, where all four buildings would be drawn 10% smaller. A plot of 21 fits everywhere at full size, with the Capital 5% smaller. Tested with the game's own placing code, which keeps buildings off roads and shores and away from each other. Names and rulers standing there are still to be looked at in the game.

## The ship

A larger royal ship: planked hull, gold bow and stern, a striped sail, a covered deck for the ruler, and shields along the side. The sail, roof, shields and pennant take the ruler's color. Its zero is the waterline, so it floats where the current ship does now. White water around the hull is a separate flat piece.

![Today's ship on the left, the new one on the right; close, normal zoom on a computer, and a phone's shape](images/2026-12-25-new-ship.jpg)

**Weight.** 1,008 triangles for the ship, 198 for the colored cloth, 40 for the white water.

## About these pictures

The pictures in the two sections above are from Blender. The triangle counts are Blender's faces; Roblox may count a few more.

Scripts: `capital_kit.py`, `capital_preview.py` and `ship_kit.py` in `Oathbound-3D/source`.
