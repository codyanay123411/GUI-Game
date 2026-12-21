# Council rule and buying a vassal's land

Status: **approved by the Director, 2026-12-16.** Both steps are built.

## Why

This is stage E of the [plan](../../archive/2026-12/POLITICAL_EXPANSION_PLAN.md), which says to design these two together. If a ruler could simply buy land from vassals, they could strip a rival vassal before that vassal got strong. A council with a real vote stops that.

## How it plays

You have two player vassals. One grows until you're no longer far stronger than them, and the Realm page changes from "You rule alone" to **"Your council has a say"**. Now both can attack and make treaties without asking you. You try to buy a province from the strong one, so the council votes. The other vassal decides it.

## Already decided by the Director

- You rule alone while your strength is at least **1.5 times** your strongest vassal's. Below that the council has a say. It switches by itself, both ways.
- Strength is the existing score: 100 for each province you own yourself, plus 1 for every 10 troops.
- A ruler can take a vassal's province by paying them **30%** of its value, including its buildings.

## Proposed: who rules

- Only connected player vassals directly under you who own land count. AI lords never do. With no player vassals, you rule alone.
- It works the same at every level, so a vassal with vassals of their own has their own council.
- The council is the one in the game today: up to your five strongest player vassals.
- A change must hold for 15 seconds before it counts, so one battle doesn't flip it back and forth.
- You and your direct vassals see which one applies, never the scores. Seeing it does tell them roughly how close the strongest vassal is.

## Proposed: what changes when the council has a say

1. **Your vassals can attack and make treaties freely.** Your permission switches stop mattering. When you rule alone again, your old settings return.
2. **Buying a vassal's land needs a vote.**

Nothing else needs a vote. Your own attacks, treaties, building and spending stay yours, so nobody waits on a vote in a fight.

## Proposed: buying land

- You can buy a province owned by a player who is your direct vassal.
- **Price:** 30% of 300 gold plus what its buildings cost. A plain province is 90 gold. One with a level 5 farm and a level 2 town is 132. Damaged buildings count at half.
- Your gold goes to the vassal. The land, buildings and damage move to you. No troops move.
- You can't buy their Capital, their last province, land under attack or with ships on the way, or land their ships are still sailing from.
- You can't buy from a player you beat during the 5 minutes they can't break free.
- You can buy one province every 3 minutes.
- This replaces "it can't be taken back" for land you gave away.

**When you rule alone,** it happens at once and the vassal is told.

**When the council has a say,** everyone on it and you get one vote each, for 30 seconds.
- More yes than no wins. A tie fails. Not voting doesn't count.
- The owner of the land votes too, if they're on the council. With one vassal, they can always say no.
- You pay only if it passes, and everything is checked again then.
- Votes are shown when it ends. One vote can run at a time.

## Balance

| | Cost | Earned back in |
| --- | --- | --- |
| Conquer an empty province | about 70 troops, or 70 gold | 14 min |
| Buy a plain province | 90 gold | 18 min |
| Buy one with a level 3 farm | 104 gold | 7 min |
| Buy one with a level 5 farm and level 2 town | 132 gold | 5 min |

Losses are the average of 4,000 simulated battles, 500 troops against 300. Land over your limit earns nothing, so it never pays back.

- Winning doesn't change. A player vassal's land already counts fully for you.
- Built-up land is the best deal, so a vassal who builds well has a reason to want council votes.
- The 100 strength you gain and they lose is worth 1,000 troops. Three minutes between purchases keeps a ruler from using it to end council rule at once.

When the council would have a say:

| You | Strongest vassal | Result |
| --- | --- | --- |
| 6 provinces, 800 troops | 1 province, 400 troops | You rule alone |
| 6 provinces, 800 troops | 3 provinces, 500 troops | You rule alone |
| 6 provinces, 800 troops | 4 provinces, 600 troops | Council has a say |
| 10 provinces, 1,200 troops | 6 provinces, 900 troops | You rule alone |
| 4 provinces, 500 troops | 3 provinces, 500 troops | Council has a say |

A player beaten down to one province won't cause it. Vassals who joined by choice, or who you gave land, will.

**Not measured:** how often this happens in real matches.

## Approaches

- **Council decides a few big things (chosen):** matters, but never stops a fight.
- **Council votes on wars and treaties too:** more political, but every attack would wait for a vote. Can be added later.
- **Buying land with no council:** simplest, but a ruler could strip any vassal.

## Built for later

A "thing to vote on" is one shared piece, so war votes, titles and laws can use it later. AI vassals could vote once they have opinions. None of it needs a screen, so it works in a 3D council room.

## For the builder

- The government state belongs beside `PoliticalCouncilService`, which already has the scores, the eligible vassals and the seats. Scores stay on the server.
- `PoliticalPermissionPolicy.Effective` gets one more reason to allow War and Diplomacy. Grants are kept, not changed.
- Reuse `LandGrantService`'s rules and revision checks. Payment and transfer must succeed or fail together.
- Buying back a gifted province must end its payments.
- A vote ends early if the land, the bond or the match changes, or the result is already certain. If the government changes during a vote, the vote still finishes.
- Stronger-vassal betrayal works as today, whoever rules. Pending fights and reserved troops must be untouched.

## Build order

1. **Who rules:** the state, freer vassals and the Realm page.
2. **Buying land,** with the vote.

## Not in this version

War and treaty votes, taking land for free, buying from AI lords, buying from a vassal's vassals, and voting a ruler out.

## Done when

- The state switches at exactly 1.5, at every level, and never because of an AI lord or someone who left.
- Gold and troops add up after every purchase, and no purchase happens twice.
- A failed or stale vote costs nothing.
- Nobody sees strength scores or troops.
- Permissions, betrayal, beaten players, gifts and AI lords otherwise behave as today.
