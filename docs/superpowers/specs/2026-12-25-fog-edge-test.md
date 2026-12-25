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

## In the finished game

Real pictures from a match in Studio, with fog on.

![Close and zoomed out, computer and phone](images/2026-12-25-fog-game.jpg)
![A ruler sailing out](images/2026-12-25-fog-ship.jpg)
![Cards, dragging and the flat map](images/2026-12-25-fog-screens.jpg)

**Speed, before and after.** The Vale in Studio on Cody's PC with four AI rulers. Thousandths of a second for each frame, less is better.

| | Before | With fog |
| --- | --- | --- |
| The match is ready after pressing Play | 5.49 s | 5.50 s |
| Our map work, zoomed out | 0.20 | 0.27 |
| Our map work, close | 0.34 | 0.30 |
| Our map work, close, map moving | 9.12 | 9.21 |
| Drawing (processor), close | 5.37 | 5.95 |
| Drawing (graphics card), close | 1.23 | 2.48 |
| Weak-phone map, zoomed out: our work and drawing | 0.20 and 5.76 | 0.17 and 5.33 |
| Weak-phone map, close: our work and drawing | 0.30 and 5.27 | 0.24 and 4.91 |

The two close pictures were not in the same window size or over the same buildings, so the drawing numbers can only be compared roughly. While a ruler sailed and the camera followed, our work was 6.6 on average. The server needs about a quarter of a thousandth of a second to work out who sees what, 3.2 at worst, four times a second.

**Fog on and off in the same match**, minutes apart, so everything else is equal: close, our work 0.35 with and 0.52 without, drawing 5.56 and 5.83. Zoomed out, the whole map without fog is 1,274 pieces to draw and 7.4; with fog the view stops at what you see, 509 pieces and 5.5. The graphics card reads anything from 1.2 to 3.9 for the same picture on this PC, so its numbers say little.
