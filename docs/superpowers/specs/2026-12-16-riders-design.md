# 3D map, second step: riders

Status: **approved by the Director 2026-12-16**, with the medieval rider. **Built 2026-12-16** ([evidence](../../archive/2026-12/PROGRESS.md)); not yet accepted by the Director. One difference: in battle, riders face off at the province's standing spot instead of following the moving line. Follows the [3D map design](2026-12-16-3d-map-design.md).

## What it is and why

Every ruler becomes a rider on horseback who crosses the land, like the parties on Bannerlord's campaign map. Today a round crest slides over the ground. Look only: who may go where, how long it takes and what happens on arrival stay exactly as built.

## What you'd see

1. **Riding:** press Go here and your rider gallops along the tracks, turning at each bend. The seconds left stay beside them.
2. **Arriving:** they slow to a stop beside the province's name and the horse shifts its feet now and then. Several rulers in one place stand side by side.
3. **At sea:** at the shore the rider is swapped for a ship flying their color, and rides on from the far shore. Every sea trip shows a ship, not only attacks.
4. **In battle:** the attacker and the defender, if present, face each other across the battle line until it ends.
5. **Who is who:** cloak, horse cloth and banner are in the ruler's map color. The crest floats above the rider's head, gold-ringed for you, and hovering still shows the name.
6. **Zooming out:** riders grow a little so you can still spot them, then give way to the crest alone when the whole map is in view.

Clicking a rider does what clicking the crest does today: it selects the province under it. Nothing new is revealed. Riders show only what crests already show everyone, and no troop numbers.

## Who the rider looks like

| Choice | For | Against |
| --- | --- | --- |
| **A medieval rider in your color (recommended)** | Fits the Bannerlord look, easy to tell apart from far away, light on phones | Everyone has the same figure, apart from color |
| Your own Roblox avatar on the horse | Personal | Modern outfits clash with the map, colors no longer show who is who, and heavier with many players |

The figure is separate from the riding, so changing it later replaces one piece. Letting players dress their rider would fit there too.

AI lords use the same rider, slightly smaller and without a cloak, matching their smaller crests.

## Steps

Each leaves a working game.

1. **The look:** horse, rider and ship made in Blender, shown as a picture. Nothing is uploaded until the Director approves it, because uploads are permanent.
2. **Riding:** riders, standing groups, crests above them, zooming.
3. **Ships and battles:** the Blender ship on every sea trip, and riders facing off.

## Balance

No effect. Rulers already move at 25 map units a second; a rider covers the same ground at the same moment. The server is not changed.

## Approaches

- **Horse made of separate pieces, moved by our own code (recommended):** body, neck, legs and tail are parts of one Blender model. The gallop follows the real speed, works on any device, and needs no separate animation uploads.
- **Roblox's character and animation system:** better for close-up people, but heavier, and it adds walking and physics the map doesn't need. It suits visiting places later.
- **Flat picture of a rider:** cheapest, but looks wrong as soon as the camera turns.

## Built for later

- **Visiting and 3D battles:** those use full-size characters in their own places. The map rider only needs the same colors, so neither waits for the other.
- **AI betrayal:** a lord who breaks away changes color, as their crest does.
- **Lobby:** no effect. A rider choice could be offered there.
- **Towns and castles (step 3 of the map):** riders stand beside the spot kept free for buildings.

## Risks

- **Phones and weak PCs.** Horse and rider came out at 1,826 triangles together, a little over the 1,500 aimed for and less than one mountain. The ship has 924. Riders off screen stop moving their legs. Measure with 8 players and their lords; phones still need a real device.
- **Riders behind mountains.** The crest always draws on top, so nobody disappears.
- **Short hops.** Crossing one province takes only a few seconds, so starting and stopping must be quick.

## For the builder

- New `MapRiders`, used by `MapViewLand`. It reads `State.travel`, `State.hierarchy` and `TravelPath.At`; `points` already mark sea legs. No remote, service or map data changes.
- Positions stay exactly on the trip. Smooth only facing, stride and the few studs beside the province name, never the arrival time.
- `MapRulerCrests` keeps drawing crests and gets the rider's position to sit above. The flat map keeps today's crests.
- A war trip already draws a ship through `MapLandMarks`; move that to the shared ship so a naval attack shows one ship, not two.
- Move parts with `BulkMoveTo`. With Animations off, riders keep their position but don't gallop.
- New models join `ReplicatedStorage.MapScenery`, or a sibling folder; record them in Architecture. A missing model leaves the crest.
- Verify: turning around mid-trip, several rulers in one province, losing land while standing there, a ruler leaving, match restart, `flatmap` both ways, three clients, largest text.

## Not included

Chasing or meeting riders in the open, visible armies, choosing or buying a look, 3D buildings, and any rule change.
