# 3D map, third step: towns and castles

Status: **approved by the Director 2026-12-16.** The pieces are modeled; the look and the upload wait for the Director. Nothing is in the game yet. Follows the [3D map design](2026-12-16-3d-map-design.md) and [riders](2026-12-16-riders-design.md).

## What it is and why

Farms, Towns, Castles and Capitals become real places on the 3D map, like Bannerlord's settlements. Today they are flat icons floating over the land. Look only: prices, levels, effects, damage and repair stay exactly as built.

## What you'd see

Each building grows with its level, so a rich province looks rich.

| Building | Level 1 | Level 3 | Level 5 |
| --- | --- | --- | --- |
| **Farm** | One field and a barn | Several fields and a second barn | Wide golden fields, barns and a windmill |
| **Town** | A few huts | Streets of houses around a market | A crowded town with a tall church tower |
| **Castle** | A wooden watchtower | A stone keep with a wall | A large castle with a full ring of walls and towers |
| **Capital** | A royal hall | The hall with towers | A palace with gold roofs |

Levels 2 and 4 sit between these.

1. **Who owns it:** banners in the holder's map color fly over towns, castles and the Capital. They change when the land changes hands.
2. **Damage:** a damaged building has burnt, broken roofs and a thin trail of smoke until it's repaired.
3. **Ruins:** a lost Capital stays as broken walls with no banner.
4. **Building:** a new level rises out of the ground in about a second. It already works from the moment you pay, as now.
5. **Empty land stays empty.** A province with nothing built shows only its tracks, so you never mistake it for a town.
6. **Zooming out:** buildings give way to today's icons with level numbers, about where riders give way to crests.
7. **Exact level up close:** hover a building for its name, level and damage, as with the icons now.

Clicking a building selects its province, as today. Nothing new is revealed: everyone can already see every building's level and damage.

## How a province fits together

- The buildings share one clear spot around the province's tracks, with room between them.
- Riders keep their own standing spot beside it, so nobody stands inside a house.
- Small provinces use the same buildings at a slightly smaller size.

## Steps

Each leaves a working game.

1. **The look:** the pieces made in Blender and shown as a picture: all four buildings at every level, damaged, and as a ruin. Nothing is uploaded until the Director approves it, because uploads are permanent.
2. **On the map:** every building at its real level, with banners, damage, ruins, icons from far away, and hovering.

## The models

37 pieces, made by one script in `Oathbound-3D/source`, outside this repository. More than the 20 planned, because 12 are burnt or broken versions and some join several buildings into one to keep a full province cheap.

A province with all four buildings at level 5 uses 40 pieces and 5,713 triangles, inside the limits under Risks. The script stops if an arrangement doesn't fit its spot or a level can't look damaged. Not yet seen in Roblox.

## Balance

No effect. No price, income, troop or defense number changes, and buildings don't block riders or battles.

## Approaches

- **Small pieces put together by the game (recommended):** about 20 Blender pieces, such as houses, walls, towers, fields and roofs. Higher levels add pieces, and damage swaps some for burnt ones. Copies of one piece are cheap to draw, and a better house later improves every town.
- **One finished model for each building and level:** the most control over each, but over 40 models with their damaged versions. Every later change means redoing and uploading many of them.
- **Built from plain Roblox blocks:** quick, but it wouldn't match the mountains and riders and would have to be remade.

## Built for later

- **Visiting:** a place you walk into can use the same levels and damage, so the town inside matches the one on the map. Those are full-size models and belong to that design.
- **Day, night and seasons (step 4):** windows are their own piece, so they can glow at night, and roofs can take snow.
- **AI betrayal:** a lord who breaks away takes the banners with them.
- **Lobby and new maps:** buildings are placed from the map data, so a new map needs no hand-building.

## Risks

- **Phones and weak PCs.** A match where everything is maxed is the worst case: 32 provinces full of buildings on top of 7,140 trees and rocks. Aim for at most 40 pieces and 6,000 triangles in a full province, and measure with all 32 full.
- **Crowded land.** Buildings, riders, names and crests share one small area. Names and crests draw on top, and the picture in step 1 is checked at the game's real size beside a rider.
- **Telling levels apart.** If level 2 and 3 look alike on the map, the models are adjusted before the upload.

## For the builder

- New `MapSettlements`, used by `MapViewLand`. It reads only `State.buildings` (levels, `damage`, `ruin`) and the territory holder for banners. No remote, service or map data changes.
- `MapBuildingMarkers` keeps the icons for far away and for the flat map, and hands over to the models by camera level. Its hover text works for both.
- Places come from `BuildingMarkerLayout.Anchor`, whose free size is 12 to 20 map units. Trips end at the province's center and tracks cross there, so pieces must stay off the tracks. `MapLandShape` already keeps trees away; settle building spots and `camps` together there.
- The arrangement comes from the province and level alone, so every client builds the same town and a new level only adds pieces.
- Change only the provinces that changed. Hide models when the icons take over.
- Pieces go in `ReplicatedStorage.MapSettlements`, recorded in Architecture as Studio only. Missing pieces leave today's icons.
- Verify: all levels 0 to 5 of each kind, damage and repair, a Capital moved and lost, capture, purchase and gift of land, match restart, `flatmap` both ways, Animations off, largest text, three clients, and speed with all 32 provinces full.

## Not included

Walking into places, people and animals, buildings breaking during a battle, choosing a style, new buildings, and any rule change.
