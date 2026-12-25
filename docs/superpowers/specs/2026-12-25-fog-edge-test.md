# Fog of war: the edge test

Step 1 of [fog of war](2026-12-24-fog-of-war-design.md). Real pictures from the game's own map, in Studio on Cody's PC.

## The strong map

![Close and at normal zoom](images/2026-12-25-fog-edge-normal.jpg)
![Zoomed out](images/2026-12-25-fog-edge-far.jpg)

| Way | How it looks | Cost of one step |
| --- | --- | --- |
| A hard line | A saw-toothed line you can see at every distance | Lowest |
| Patches | Blotches, like a rash | Same as below |
| **Scattered squares (picked)** | The colour thins out over about a third of a province. No line at any distance, so no haze is needed | 0.3 thousandths of a second for each changed 128-stud square |

A whole map takes 50 to 80 thousandths of a second to repaint, so it is spread over several frames. Drawing a see-through picture over the ground was not tried: it needs a Roblox setting that is Cody's to change.

## The weak-phone map

![Close and at normal zoom](images/2026-12-25-fog-edge-weak.jpg)
![Zoomed out](images/2026-12-25-fog-edge-weak-far.jpg)

| Way | How it looks | Cost |
| --- | --- | --- |
| Scattered plates | Speckled, because the plates are larger | Same |
| **Each plate fades by itself (picked)** | A smooth blend | 48 thousandths of a second for all 8,071 plates; a moving edge changes a small part of them |

## Bigger maps, step 1: ship routes

Every coast against every coast, old way and new way compared. Not one route changed.

| | Before | After |
| --- | --- | --- |
| Vale (992 pairs, 162 routes) | 4.28 seconds | 1.02 |
| Test map (462 pairs, 172 routes) | 6.85 seconds | 1.14 |

Not measured: a phone, and a map of 96 provinces.
