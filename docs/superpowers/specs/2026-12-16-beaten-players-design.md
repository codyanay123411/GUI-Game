# Beaten players serve the winner

Status: **approved by the Director, 2026-12-16.** Both steps are built and accepted by the Director after a quick test with debug commands. The full real-player scenario (BEATEN-MP-01) is still open. The Director ruled that a beaten player becomes the winner's subject and keeps playing (2026-10-15), and chose that they keep their land (2026-12-16).

## What it is and why

Today, losing your Capital hands every province you own to the attacker and makes you a spectator. Losing your last province without a Capital leaves you in the match with no income, nowhere to recruit and no way to travel or attack. Matches with friends shouldn't have someone sitting out.

## How it plays

> **You were beaten.** You now serve Aldric. You keep 4 provinces.

> **Robert was beaten.** They now serve you.

A beaten player's realm page shows who they serve and how to get free:

> Your liege: Aldric · Break free: In 4:12

The winner's realm page shows the same wait:

> Lord Robert · Yours for 4:12

## Rules

**When you're beaten**
- Your Capital is captured in battle, or you lose a battle for your last province.
- This covers players. AI lords have one province and are still gone when it falls.
- Admin changes and leaving the match don't count.

**What you keep**
- All your other provinces and their buildings, your gold, Prestige, title and surviving troops.
- The winner takes the Capital's province. The Capital there becomes a ruin, as today.
- If it was your last province, you keep it and its ordinary buildings, undamaged. A Capital there becomes a ruin. The winner gets you instead of the province.
- So no battle leaves a player without land.

**Who you serve**
- You become the direct vassal of whoever beat you, whatever your titles. If they serve someone, you join that realm below them.
- If you already had a liege, you leave them.
- Your treaties end, and fights in progress that involve you are called off with the troops returned, as when joining a realm today.
- Your AI lords stay with you. **Your player vassals become independent**, as they do today.

**What you can do**
- Everything a vassal can: build, recruit, give land and defend.
- **You can attack outside the realm, and your liege can't forbid it.** A normal vassal needs permission even for empty land, so an unfriendly winner could leave you with nothing to do. Your conquests count for your liege's realm. Your liege's non-aggression pacts still bind you. Treaties still need permission.
- Your liege can't attack you, because you're in their realm.

**Breaking free**
- The betrayal that exists today: you must be stronger than your liege, and you pay them 30% of your troops.
- **Not in the first 5 minutes after being beaten.** Being beaten again starts the 5 minutes again. During that time you also can't swear to another ruler. (Found while building: a friend could have accepted you at once.)
- Strength is unchanged: 100 for each province you own, plus 1 for every 10 troops.

## Balance, worked out before building

One Capital capture between equal realms, using the current farm, town and land limit numbers:

| | Winner's land | Winner's gold a minute | Winner's troop limit | Beaten player's gold |
| --- | ---: | ---: | ---: | ---: |
| 3 provinces each, today | 6 | 28 | 500 | out |
| 3 provinces each, new | 4 | 28 | 500 | 14 |
| 6 provinces each, today | 12 | 60 | 1,500 | out |
| 6 provinces each, new | 7 | 60 | 1,250 | 50 |
| 8 provinces each, today | 16 | 84 | 2,300 | out |
| 8 provinces each, new | 9 | 84 | 1,850 | 84 |

- **Gold hardly changes for the winner.** The land limit already stops them earning from most captured land. What slows the snowball is a lower troop limit and a beaten player who still exists.
- **Winning the match is unchanged.** The winner's realm gains the same land either way, except that the beaten player's AI lords now come along, each counting as a third.
- **Player vassals must not come along.** If a realm of 8 provinces and a beaten realm of 8 with another 8 under player vassals merged, one battle would reach 24 of the 23 needed and end the match. Released, it reaches 16.
- **Without the 5 minutes, upsets mean nothing.** A player with 8 provinces beaten by one with 5 would still be stronger and could betray at once.
- **Equal players can come back.** After an 8 against 8 loss it is 7 against 9, so the beaten player needs 3 more provinces than the winner gains, with equal troops.

These are sums, not simulated matches. How often beaten players break free needs real play.

**Watch in playtests:** whether serving feels worth playing, whether 5 minutes is right, and whether one-province players are too safe.

## Approaches

- **Keep their land (chosen):** a real game after losing. The winner has a strong vassal to watch.
- **Keep one province:** winning feels bigger, but few would recover.
- **Choose to serve or watch:** nobody is forced, but people may quit in anger.

For what a beaten player can do:
- **Attack outside the realm without permission (proposed).**
- **Ask the liege, like other vassals:** simpler, but an unfriendly winner could freeze them out.

For their player vassals:
- **Become independent (proposed):** matches today and keeps one battle from ending the match.
- **Stay attached:** matches the general rule in Game Design for rulers who join a realm by choice. That rule stays for voluntary vassals; this would be an exception for defeat.

## Built for later

Being beaten is one server decision with one result, so a lobby mode, AI realms or other peace terms can change the result without changing battles. The beaten ruler stays on the map as a character, which a 3D world can show.

## For the builder

- `BuildingService.AcceptBattleCapture` holds today's Capital rule and `WarfareService.ApplyMilitaryOutcome` moves the land. The last-province case must be decided before the land moves.
- Hierarchy needs one server-only change that leaves the old liege, frees player vassals and joins the winner without showing a half-finished state. It skips the title check that voluntary vassals have. `RemoveRuler` cleanup must not run, or gold, troops and Prestige are lost.
- If the winner is somewhere under the beaten ruler when the battle ends, joining them would make a loop. Betrayal detaches first, so this shouldn't happen; if it does, capture the land normally and log it.
- Victory already waits for a batch of captures. Two results in the same moment must not count a half-moved realm.
- The right to attack belongs to the link with that liege, and ends when the link does. The check is in `PoliticalPermissionPolicy`.
- `RetireEliminated`, the eliminated list and the spectator text stop being used by battles. Match end still shows spectators.
- A ruler standing in the lost Capital moves to their nearest land, as today.
- Anyone can already leave the match and rejoin fresh, losing everything. This doesn't change that.

## Build order

1. **Serving the winner:** both ways of being beaten, what is kept, the right to attack and the 5 minutes, with the messages.
2. **Screens:** who you serve, the countdown, and the winner's view.

## Not in this version

Tribute from beaten players, peace terms, ransoms, being set free by your liege, and AI lords who beat players.

## Done when

- A player beaten either way keeps playing with exactly what the rules say.
- They can attack free and enemy land without permission, and can't betray before the 5 minutes.
- Tested: a beaten vassal, a winner who serves someone, a lower-titled winner, player vassals and AI lords under the beaten player, fights and fleets in progress, betrayal that beats the old liege, two captures at once, a capture that wins the match, sea attacks, leaving and a restart.
- Troops and gold add up before and after.
- Nobody sees another ruler's private numbers.
