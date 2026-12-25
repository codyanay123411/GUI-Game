# The small map copy (first version)

**Back in the game since later on 2026-12-24**, finished and changed: use the scripts in `StarterPlayerScripts/Controllers`, not these. This is the first version of a fix for land that disappears on weak phones, in case it is needed again.

**What it did.** On a device that can't draw far, the camera looked at a copy of the whole map, one ninth the size and close by. At the lowest graphics setting the whole map showed at every zoom. The copy's land was made of flat plates, so shores had small steps and buildings had no bare yards.

**Why it was set aside.** The Director chose a zoom limit instead: [ruling](../../log/DECISIONS.md#2026-12-24--army-fixes-and-a-new-plan-for-the-missing-land).

**Files.** `MapStage`, `MapDrawDistance` and `MapSmallLand` were new. The other six are the game's own scripts from `StarterPlayerScripts/Controllers`, changed to use them; compare them with that day's versions to see how. They compile, and passed on simulated phones in Studio, alone. Taps on land, and switching between the two maps on a middling phone, were not finished.
