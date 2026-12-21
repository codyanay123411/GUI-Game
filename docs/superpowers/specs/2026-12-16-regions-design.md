# Regions: land worth holding together

Status: **approved by the Director, 2026-12-16.** Both steps are built. Names also show in the top bar, and Info has a line for the island.

## Why

This is the "territorial titles" part of stage F in the [plan](../../archive/2026-12/POLITICAL_EXPANSION_PLAN.md), inspired by Crusader Kings 3. Today every province is worth the same wherever it is, so players take whatever is weakest. Regions give you a place to want, a reason to trade or buy one exact province, and a name that says what you rule.

## How it plays

You hold three of the four provinces in Ashmark. Selecting any of them shows **"Ashmark: you hold 3 of 4"** and outlines all four. The last one belongs to your vassal, an AI ruler or a rival, so you deal, buy or fight for it. When you get it: **"You hold all of Ashmark: +5 gold per minute"**, and you become Lord Akuma **of Ashmark**.

## Proposed: the map

The 32 provinces form 8 regions of 4. The three islands keep the names they already have in the map data.

| Island | Region | Provinces |
| --- | --- | --- |
| Westreach | Ashmark | Westmere, Northvale, Ashwood, Riverholt |
| Westreach | Greywold | Greyfen, Frostfield, Ironlea, Duskfen |
| Westreach | Mossmarch | Mossbank, Stoneford, Ravenreach, Lowmarsh |
| Sunward | Highsun | Highmarch, Sunbarrow, Dawnwatch, Amberwood |
| Sunward | Goldcoast | Goldmere, Brightfen, Sunspire, Eastcliff |
| Sunward | Cedarshore | Reedhaven, Cedarfall, Whitecape, Gullpoint |
| Southcrown | Saltcrown | Saltmere, Thornbay, Pinehaven, Mistvale |
| Southcrown | Pearlcrown | Crownridge, Seabreak, Southwatch, Pearlshore |

A Lord's land limit is 4, so one whole region is a natural first goal.

## Proposed: rules

1. **You hold a region** when all its provinces belong to you and the vassals below you.
2. **Only one ruler holds it:** the lowest one in the chain who has it all. If your vassal has all four, they hold it, not you. Giving a vassal the missing province is how you hand them a region.
3. **AI lords' land counts** toward having the whole region.
4. **It pays 5 gold a minute** to whoever holds it. It's on top of the land limit and title bonus, isn't shared with a liege, and stops the moment a province is lost.
5. **Islands pay nothing extra.** Holding one changes your name and everyone is told.
6. **Your name** gains "of" and the place: an island first, otherwise the region you've held longest. It shows on the province panel, Realm page and player list.

Duke, King and Emperor stay exactly as they are. Victory, strength, council rule and land prices don't change.

AI rulers stop at 3 provinces, so they never hold a region, but they can be in your way.

## Balance

Simulated, 400 matches a row with three AI rulers. "Aiming" means players prefer provinces that complete a region. The share of matches won by conquest within 30 minutes:

| Players | Today | Aiming, no gold | Aiming, +5 | Aiming, +10 | Aiming, +20 |
| --- | --- | --- | --- | --- | --- |
| 1 | 6% | 2% | **4%** | 25% | 57% |
| 2 | 18% | 8% | **17%** | 37% | 54% |
| 3 | 21% | 9% | **20%** | 30% | 47% |
| 5 | 32% | 18% | **26%** | 41% | 52% |

- **+5 keeps matches close to today.** Aiming for a region slows your growth a little, and the gold makes up for it.
- **+10 is too much:** conquest wins become far more common at every player count.
- If players ignore regions and get the 5 gold by luck, wins rise to 7, 26, 33 and 45%. That is the risk to watch.
- The first region is completed after about 3 to 4 minutes when players aim for it.
- At 10 minutes the gap between the biggest and smallest player barely changes: 4.5 to 4.6 provinces with 3 players.

These compare versions. They don't predict real matches, and they leave out deals, buying land and AI lords.

## Approaches

- **Regions beside the current ranks (recommended):** adds a goal without touching how ranks work.
- **Regions replace ranks:** you'd need a whole region to become Duke. Closer to Crusader Kings 3, but one stubborn AI province could block your rank, and land limits would need new numbers.
- **Names only, no gold:** safest for balance, but the simulation shows chasing a region would cost you, so few would bother.

## Built for later

Regions are map data, so other maps can have their own or none. In 3D they can become border signs, banners and a seat to visit. Handing out titles as their own thing, claims and laws can build on who holds what.

## For the builder

- The map config lists each region and its provinces. Startup checks that every region exists and has at least 2 provinces.
- One pure shared rule works out holders from land and the hierarchy, for both the server and the screens. Only "held longest" is stored, and it clears on restart.
- `EconomyService` adds the 5 gold as its own line through the same exact payout, so the preview and the payout agree.
- Names use one shared function. Keep the plain name in battle messages and chat.
- No new client requests are needed.

## Build order

1. **Regions and gold:** the map data, the rule, the payout, the outline and the "3 of 4" line.
2. **Names and islands.**

## Not in this version

Titles you give away separately from land, claims, laws, custom names, bonuses other than gold, and AI rulers chasing regions.

## Done when

- Exactly one ruler holds a complete region at any depth of vassals, and nobody holds an incomplete one.
- Gold starts and stops with the land through battle, gifts, buying, breaking free and leaving.
- The gold shown matches the gold paid.
- It reads well at the largest text size, and the map isn't more crowded when nothing is selected.
