# Changing lieges, and joining with no free land

Status: approved by Cody on 2026-12-20. Both parts are built (2026-12-20). The current rule is in [DESIGN.md](../../DESIGN.md#joining-late-with-no-free-land). He chose option 1 for how a landless vassal gets land, and approved the 30-second auto-pick and the wait when only AI holds land.

## Why

Two things the game does today were never decided by Cody. A vassal can swear to a new liege while still serving one, which lets players slip out of a realm for free. A player who joins when every province is taken gets no land and nothing to do.

## 1. Changing lieges

**Rule (Cody):** betrayal is the only way out of serving a liege. There is no "break free" action.

- A ruler who has a liege cannot offer to serve anyone else. The offer is refused with: "You serve [liege]. Betray them first."
- An offer that was already sent is refused the same way if the sender gained a liege before it was accepted.
- A beaten ruler still waits 5 minutes before any change, as now.
- After a betrayal the ruler is independent and can offer to serve someone new.

Nothing else about vassalage changes. Balance: none on troops, gold or land; it removes a free exit.

## 2. Joining when no land is free

**Rule (Cody):** the player picks a ruler to serve from a list. The list starts on the ruler with the fewest vassals.

- **Who is on the list:** every player ruler in the match, including rulers who are vassals themselves. AI rulers and AI lords are not on it, because AI cannot have vassals.
- **Order:** fewest vassals first. Ties go to the ruler with the least land, then by name. The first row is already picked, in gold.
- **Each row shows:** the ruler's name and realm colour, their rank, their provinces, and how many vassals they have.
- **No answer needed from the liege.** The joiner becomes their vassal at once, and the liege gets a notice: "[Name] joined your realm. They have no land."
- **If the player doesn't choose** within 30 seconds, the picked row is used (agent's call).
- **If no player ruler exists** (only AI holds land), the player waits, sees "No land is free", and gets a province as soon as one is free (agent's call).
- **What they start with:** 350 troops and 100 gold, like any new ruler, and they stand in their liege's Capital, or the liege's first province if there is no Capital.

### Open point: how does a landless vassal get land?

A vassal with no land has no borders, so today they could not attack anything. Three ways:

1. **They may attack from their liege's borders until they hold one province (recommended).** No permission needed for that first attack. The land they take is theirs. Their liege can also give them a province with the existing Give land button. They are never stuck waiting on someone else.
2. **Only the liege can give them land.** Simple, but a liege who ignores them leaves them with nothing to do.
3. **They automatically get one of the liege's provinces.** Never stuck, but it takes land from a player who did not agree.

### Balance

A late joiner brings 350 troops and 100 gold into a realm, and raises their liege's vassal count by one (each vassal adds 2% to the liege's defence on their own land and counts toward realm strength). Starting the list on the ruler with the fewest vassals spreads this out. To be measured when built: how often a full map happens with 8, 12 and 16 players, and the win-rate change for a ruler who gains one landless vassal.

## Not in this version

A "break free" action, peaceful release by a liege, the liege refusing a joiner, joiners choosing an AI ruler, and getting your old land back when you rejoin.

## For the builder

`PoliticalHierarchyService.validateFealty` gets the has-a-liege check. `TerritoryMapService.assignStartingTerritory` currently only warns when `PickStart()` returns nothing; that is where the choice begins. The first-attack exception belongs beside the adjacency check in `WarfareService`. Build for later: the picker should be a general "choose a ruler" list, which the lobby and hosted events can reuse.
