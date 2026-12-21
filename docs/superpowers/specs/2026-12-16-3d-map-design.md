# 3D map, first step

Status: **step 1 given the go-ahead by the Director 2026-12-16**, for how the map looks and behaves only. Game rules stay as built. Revised the same day after the Director set the goal: the map should behave and look as close to Mount & Blade II: Bannerlord's as we can get. Built the same day and tested in Studio; not yet accepted by the Director. Results are in [Progress](../../archive/2026-12/PROGRESS.md).

## What it is and why

The flat map becomes real 3D land: hills, mountains, forests, coasts and sea, seen from a tilted camera. It is the ground that riders, castles and visits will later stand on. Every rule stays the same.

## How it plays

1. You look across the land at an angle, and can zoom from the whole map down to low over the hills.
2. The camera moves like Bannerlord's: drag or WASD to move, scroll to zoom, Q and E or right-drag to turn. Pressing V follows your ruler. Recenter also turns north back up.
3. Close in, the land looks natural: grass, forests, rock, snow and haze in the distance. Realm color is on the name of each province and a thin border.
4. Zoomed out, realm colors spread over the land, so you can still read the whole war at a glance.
5. Click a province for the same menu. Panels, crests, alerts and building marks still work.

## Compared with Bannerlord

| Bannerlord's map | Ours | When |
| --- | --- | --- |
| Move, zoom and turn the camera, follow your party | The same | Step 1 |
| Natural land with hills, forests, mountains and sea | The same, within what Roblox can draw | Step 1 |
| Names in the ruler's color | The same, plus borders and spread-out color, because taking provinces is our whole game | Step 1 |
| You are a rider crossing the land, and see others ride | The same | Step 2 |
| Towns, castles and villages stand on the map | The same, showing real building levels | Step 3 |
| Day, night and seasons | Looks only, never too dark to read | Step 4 |
| Click a place to enter it | Visiting | Its own design |
| Time stops when you stop | Not possible with several players | Never |
| Ride to any spot and catch others in the open | No. The Director settled this 2026-12-16: travel and battles stay as they are. | Never |

Camera controls were checked against [published control lists](https://www.gamepressure.com/mount-blade-ii-bannerlord/keybindings-controls/zdd0f3). The other Bannerlord entries are from general knowledge, so the Director should correct anything that is off.

The map takes the behavior and feel, not Bannerlord's models, names or art.

## What the try-out showed

Built from the real province shapes, on the Director's PC, in a Studio Play session.

| Question | Result |
| --- | --- |
| Does it run well? | 60 frames a second, with 947 simple trees and 881 border pieces. Phones and weak PCs are not tested. |
| How long does the land take to build? | 4.0 seconds for all 32 provinces. |
| How fast can land change color? | At once (under a thousandth of a second), because each province has its own ground color. |
| Do clicks still find the right province? | Yes, 42 of 42, zoomed out and closer in. |
| Fully colored ground? | Clearest from far away, but it hides the landscape. |
| Border and light tint? | Looks best up close, but is weak from far away. Hence natural land up close and color that grows as you zoom out. |

Not tried yet: turning the camera, haze, and natural land with color only on names and borders.

## Steps

Each needs its own approval and leaves a working game.

1. **The land (this design):** ground, sea, camera, realm colors, clicking, and everything the map shows today, including ships and battle fronts. The old map stays in the game behind an admin switch until the new one is accepted.
2. **Riders:** each ruler as a character on a horse, following the trips the server already tracks. Moved ahead of buildings because riding across the land is the heart of Bannerlord's map.
3. **Towns and castles:** 3D models made in Blender, showing their real level and damage.
4. **Day, night and seasons.** Put off by the Director, 2026-12-16.
5. **Visiting places:** its own design.

## Balance

No effect. Distances, travel times, battles, income and the land limit use the same map data as now. Hills and forests are only for looks, as terrain is today.

## Approaches

- **Real 3D world with Roblox terrain (recommended):** has shadows, water and grass, and later riders and visits use the same world. The most work, because the camera, clicks and labels must be moved over.
- **Tilt the map we have:** quick, but its window can't draw shadows or Roblox terrain. It would never look or feel like Bannerlord, and riders would mean starting over.
- **Model the whole map in Blender:** the most control over the look, but each new map would be made by hand, and changing who owns land is harder. Blender is better used for buildings and riders.

## Made to last

The Director wants a solid first version, not one that is remade again and again.

- **Blender makes the pieces:** mountains, trees and rocks in step 1, then buildings and riders in their steps. Roblox terrain makes only the ground and sea, because it recolors at once and keeps clicks exact.
- **Separate parts:** map data, land, scenery models, camera, and what is drawn on top. A better tree or a new map replaces one part and leaves the rest alone.
- **The look is agreed first**, from a Blender picture, before models are uploaded or map code is written.

The first kit has 9 models: 4 trees and 2 rocks of 80 to 152 triangles, and 3 mountains of 2,610 to 3,230. It is rebuilt by one script in `Oathbound-3D/source`, outside this repository.

## Risks

- **Phones and weak PCs.** Trees and water cost the most, so they should shrink with the player's graphics level. Must be measured in step 1.
- **Loading.** A few seconds on a fast PC may be much longer on a phone. If so, the land is saved in the game instead of built on joining.
- **Bigger maps.** Roblox allows 41 extra ground colors. This uses one per province and two for beaches and tracks. A map with more than 39 provinces would need to repaint the ground when land changes hands.
- **Your Roblox character** stands in the same world today, hidden behind the screen. The map must keep it out of sight until riders replace it.

## Built for later

- **AI betrayal:** no effect. AI rulers appear like everyone else.
- **Lobby and more maps:** the land is made from the map data, so a new map gets its own land without hand-building.
- **3D places and battles:** they sit far from the map, or in their own place, so neither slows the other.

## For the builder

- Rules services and map data are untouched. Presentation only: `TerritoryMapController`, `MapGeography`, `MapBattleEffects`, and new modules for land and camera.
- Keep `Project`, `ProjectMapPoint`, `Focus`, `Select`, `SelectionChanged` and `CameraChanged` as the only way in. Crests, alerts, building marks and menus already go through them. `layoutNames` and `screenToMap` assume a straight-down view and must use the real camera.
- Scale tried: 2 studs per map unit, with 4-stud voxels. One material slot per province (23 to 61) set with `SetMaterialSlot`, then 62 for sand and 63 for tracks.
- Picking: raycast to terrain and mountains, then the province at the hit point.
- The default camera script overrides a camera set once; it must be turned off or the map camera must run after it.
- The camera can turn, so nothing may assume north is up: names, crests, marks, alerts, dragging and the pan limits all need it. Ignore WASD, Q, E and V while typing, and stop them moving the hidden character.
- Streaming is on in this place. Check that land built on the player's device survives it.
- The map window is part of the screen layout, so the camera must center on the window and not the whole screen.
- Verify at largest text and density, in a busy match, with several clients, and with a device emulator. Emulation does not replace a real phone.

## Not included

Riders, 3D buildings, visits, battles in 3D, day and night, seasons, and any rule change.

Game Design still calls the game GUI-first with a 2D political map. If this is approved and ships, those lines change to match.
