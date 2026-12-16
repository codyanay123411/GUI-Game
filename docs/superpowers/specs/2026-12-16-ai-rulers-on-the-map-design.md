# AI rulers on the map

Status: **approved by the Director, 2026-12-16.** Both steps are built.

## What it is and why

Three AI rulers start every match with their own land, grow a little, defend themselves and fight back. With two or three players, most of the map is empty today. This gives everyone neighbors from the first minute, including in solo matches.

## How it plays

You join and see three rulers marked **(AI)** on the map. They take a couple of provinces each, then settle. Take one of theirs and you get a warning a minute later:

> Corwen (AI) is riding to retake Riverholt!

## Rules

**Starting**
- 3 AI rulers, whatever the number of players. The number is set per map.
- Each starts as a player does: one random province, 350 troops, 100 gold, and an army limit of 500. They start away from other rulers when there is room.
- They wait until a player is in the match, then one more minute.
- They use the name list AI lords use.

**Growing**
- They take empty land next to theirs, at most one attack about every 2 minutes, up to 3 provinces.
- They stop when 8 empty provinces are left, so people who join late still get land.
- They earn, build and recruit at normal prices. No free gold or troops after the start.

**Defending**
- Every province they hold has at least 225 defenders (approved at 250; see the recheck below). Players' land has 100, and empty land has 300.
- Their army defends where the ruler is. They ride to a province under attack if they can get there in time.

**Fighting back**
- They never attack a player first.
- If you take their land, they try once to take that province back, about a minute later and only if they have a fair chance. You get the normal 40 seconds to respond.
- They never attack your Capital or your last province, so an AI ruler can't beat you.

**Losing**
- You take their provinces one at a time, and each counts fully for you. When the last one falls, that ruler is gone for the match.
- They can't win the match or claim titles.

**Your Capital**
- Today you can't place a Capital once a rival's land touches yours. AI rulers won't count as rivals for this, so a nearby one can't lock you out.

## Balance, simulated before building

Simulated players take the easiest province they can reach, and don't use vassals, AI lords or Capitals. 400 matches for each row. Treat these as a comparison, not a prediction.

| Players | Your land at 5 min | Empty land at 10 min | Won by conquest within 30 min |
| --- | --- | --- | --- |
| 1 | 3.8 → 4.3 | 26 → 18 | 5% → 4% |
| 2 | 3.3 → 3.8 | 22 → 15 | 23% → 13% |
| 3 | 2.9 → 3.4 | 19 → 12 | 23% → 23% |
| 5 | 2.3 → 2.7 | 16 → 9 | 38% → 42% |

Each pair is today → with AI rulers.

- **They don't slow the early land grab.** Players end up about half a province ahead at 5 minutes, because AI land is slightly easier to take than empty land.
- **Why 250 defenders:** with 100, AI rulers were free land, and players held about one more province each by 10 minutes. With 300 and repeated counterattacks, almost no match ended in 30 minutes.
- **Why they don't attack first:** in a tougher test with four of them, each attacking about every 4 minutes from minute 8, two players held 4.5 provinces each at 20 minutes instead of 8.5.
- **Checked again with the built rules (2026-12-16):** step 1 gives 9/18/20/38% wins for 1/2/3/5 players. Adding one counterattack gives 4/9/16/23%, below this table, so step 2 lowered their defenders from 250 to 225: 5/17/20/32%, with 4.4/3.9/3.5/2.7 provinces at 5 minutes.
- **Not measured:** real players, treaties, vassals, or AI rulers together with AI lords.

## Approaches

- **Rulers who grow and fight back (chosen):** feels alive, and can't ruin someone's match.
- **Rulers who never move:** much simpler, but they are just tougher empty land.
- **Rulers who play like people, attacking anyone:** the most alive, but too harsh on small groups for now, as the numbers show.
- **AI lords arriving in the middle of a quiet match (the earlier plan):** fits later, as an event on top of this.

## Built for later

What a ruler wants is decided separately from how they do it, as with AI lords. Attacking first, deals, serving you and personalities become new choices in the same place. They use the same travel, battle and land rules as players and need no screen, so a 3D world can show them riding around.

## For the builder

- Reuse `LordService`'s thinking loop and buying rules, but keep AI rulers separate from lords: a lord is tied to one province, has loyalty and a one-third army limit. Both use `isAI` today, so every `isAI` check needs a decision: lord, ruler or both.
- `RulerTravelService` refuses trips for anyone `isAI` and counts them as present everywhere they own land. AI rulers must really travel and be in one place.
- `MilitaryService.commitLord` sends an independent AI's whole army at once. For AI rulers, wait for the ride before sending it.
- The 250 defenders are local fighters, like today's 100: they fill a gap and never add to a bigger army.
- `TerritoryMapService` gives starting land only to rulers with a user, both at join and on restart. The restart order must create AI rulers before land, gold and troops are handed out.
- `BuildingService.RefreshBlockers` and `NavalLanded` need the Capital exception. Broken-away lords count as AI here too.
- Attacks go through the same server checks as players, with no shortcuts.
- A server with nobody in it must not let them act. An emptied server already starts a new match.

## Build order

1. **On the map:** they start, build, grow and defend.
2. **Fighting back:** retaking land, with the warning.

## Not in this version

Attacking first, treaties, AI rulers serving you or taking vassals, sea attacks, personalities, chat, and replacing players who leave.

Treaties wait because a ruler who never attacks first gives you no reason to want one. Serving you waits because an AI vassal holds exactly one province today.

## Done when

- Three AI rulers appear in every match and after every restart, and none act in an empty server.
- They grow to 3 provinces at most, leave room for late players, and defend by land and sea.
- They retake land once, never touch a Capital or last province, and never strike first.
- Their gold and troops follow the same rules as a player's, with nothing created.
- Their troops and gold stay hidden from players, as a rival's are.
- AI lords, broken-away lords and beaten players behave as they do today.
- Opening speed and match length are checked against the table above.
