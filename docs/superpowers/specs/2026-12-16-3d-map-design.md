# 3D map, first step

Status: **proposed 2026-12-16, waiting for the Director.** Nothing is built. A throwaway version was tried in Studio and removed.

## What it is and why

The flat map becomes real 3D land: hills, mountains, forests, coasts and sea, seen from a tilted camera. It is the ground that riders, castles and visits will later stand on. Every rule stays the same.

## How it plays

1. You look down on the islands at an angle instead of straight from above.
2. Drag to move and scroll to zoom, as today. Zooming in also tilts the view lower, so you see the landscape.
3. Click a province for the same menu. Panels, names, crests, alerts and building marks stay where players expect them.
4. Realm colors show as a colored border and a tint on the grass. The tint gets stronger as you zoom out, so the whole map still reads at a glance.

North stays up. Turning the camera is left out for now: it makes a strategy map harder to learn.

## What the try-out showed

Built from the real province shapes, on the Director's PC, in a Studio Play session.

| Question | Result |
| --- | --- |
| Does it run well? | 60 frames a second, with 947 simple trees and 881 border pieces. Phones and weak PCs are not tested. |
| How long does the land take to build? | 4.0 seconds for all 32 provinces. |
| How fast can land change color? | At once (under a thousandth of a second), because each province has its own ground color. |
| Do clicks still find the right province? | Yes, 42 of 42, zoomed out and closer in. |
| Fully colored ground? | Clearest from far away, but it hides the landscape. |
| Border and light tint? | Looks best up close, but is weak from far away. Hence the tint that grows as you zoom out. |

## Steps

Each needs its own approval and leaves a working game.

1. **The land (this design):** ground, sea, camera, realm colors, clicking, and everything the map shows today, including ships and battle fronts. The old map stays in the game behind an admin switch until the new one is accepted.
2. **Buildings:** castles, farms and the rest as small 3D models made in Blender, showing their real level and damage.
3. **Riders:** each ruler as a character on a horse, following the trips the server already tracks.
4. **Visiting places:** its own design.

## Balance

No effect. Distances, travel times, battles, income and the land limit use the same map data as now. Hills and forests are only for looks, as terrain is today.

## Approaches

- **Real 3D world with Roblox terrain (recommended):** has shadows, water and grass, and later riders and visits use the same world. The most work, because the camera, clicks and labels must be moved over.
- **Tilt the map we have:** quick, but its window can't draw shadows or Roblox terrain. The land would look like a board, and riders would mean starting over.
- **Model the whole map in Blender:** the most control over the look, but each new map would be made by hand, and changing who owns land is harder. Blender is better used for buildings and riders.

## Risks

- **Phones and weak PCs.** Trees and water cost the most, so they should shrink with the player's graphics level. Must be measured in step 1.
- **Loading.** Four seconds on a fast PC may be much longer on a phone. If so, the land is saved in the game instead of built on joining.
- **Bigger maps.** Roblox allows 41 extra ground colors, and this uses one per province. A map with more than 41 provinces would need to repaint the ground when land changes hands.
- **Your Roblox character** stands in the same world today, hidden behind the screen. The map must keep it out of sight until riders replace it.

## Built for later

- **AI betrayal:** no effect. AI rulers appear like everyone else.
- **Lobby and more maps:** the land is made from the map data, so a new map gets its own land without hand-building.
- **3D places and battles:** they sit far from the map, or in their own place, so neither slows the other.

## For the builder

- Rules services and map data are untouched. Presentation only: `TerritoryMapController`, `MapGeography`, `MapBattleEffects`, and new modules for land and camera.
- Keep `Project`, `ProjectMapPoint`, `Focus`, `Select`, `SelectionChanged` and `CameraChanged` as the only way in. Crests, alerts, building marks and menus already go through them. `layoutNames` and `screenToMap` assume a straight-down view and must use the real camera.
- Scale tried: 2 studs per map unit, with 4-stud voxels. One material slot per province (23 to 54) set with `SetMaterialSlot`; sand, rock, snow and border paths use the default slots.
- Picking: raycast to terrain, then `PointInPolygon` on the hit point.
- The default camera script overrides a camera set once; it must be turned off or the map camera must run after it.
- Streaming is on in this place. Check that land built on the player's device survives it.
- The map window is part of the screen layout, so the camera must center on the window and not the whole screen.
- Verify at largest text and density, in a busy match, with several clients, and with a device emulator. Emulation does not replace a real phone.

## Not included

3D buildings, riders, visits, battles in 3D, turning the camera, weather, seasons, and any rule change.

Game Design still calls the game GUI-first with a 2D political map. If this is approved and ships, those lines change to match.
