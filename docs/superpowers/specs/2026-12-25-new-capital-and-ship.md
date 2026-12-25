# The new Capital and ship

Made in Blender on 2026-12-25 from [Cody's request](2026-12-25-devices-models-and-fog.md). **Status: waiting for Cody's yes to upload.** The game still uses the first Capital and ship. Looks only: no cost, defense or rule changes.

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

## Not checked

The pictures are from Blender, not from the game. Models can only be seen in the game after an upload. The triangle counts are Blender's faces; Roblox may count a few more.

## To put them in, after a yes

Upload `MapCapitalKit.glb` and `MapShipKit.glb` once each (in `Oathbound-3D/exports` on Cody's PC). Then: change the Capital's plan in `SettlementLooks`, color its drapes and flags like the other banners, swap the ship's parts in the rider code, measure a full province, and look at both up close on both maps.

Scripts: `capital_kit.py`, `capital_preview.py` and `ship_kit.py` in `Oathbound-3D/source`.
