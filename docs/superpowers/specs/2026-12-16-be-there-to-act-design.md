# Be there to recruit and build

Status: **approved by the Director, 2026-12-16.** Step 1 is built; step 2 is next. "Ruled" marks what the Director asked for.

## What it is and why

Today you can recruit and build in any of your provinces from anywhere on the map. The Director wants you to have to go there, as in Bannerlord: it gives you a reason to leave the front, and leaving the front is a risk.

## How it plays

1. Your army is low and your best town is three provinces back. You choose **Go here** and ride there.
2. You hire troops at that town's price, upgrade its buildings, and ride back.
3. While you are away, the front is held by its garrison of at least 100 and any castle. A rival can see your crest leave.

## Rules

**You have to be there for (ruled for recruiting; the rest follows "the actions for a specific territory"):**
- Recruiting. New troops still join your army at once.
- Building, upgrading and repairing.
- Placing, moving and repairing a Capital.
- Appointing a lord, since you leave them some of your troops.

**From anywhere, as today:** messages, diplomacy, council votes, giving or buying land, and looking at anything.

- You can't recruit or build while riding or sailing, or while fighting somewhere else.
- AI lords are always home, so nothing changes for them.
- AI rulers follow the same rule as players. They ride to a province before they spend there.

**Towns get cheaper troops.** A level 5 town saves only 10% today, which is not worth a ride.

| Town level | None | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- | --- |
| 10 troops today | 10 gold | 9.8 | 9.6 | 9.4 | 9.2 | 9 |
| 10 troops proposed | 10 gold | 9 | 8 | 7 | 6 | 5 |

## On screen

- Standing there: the buttons work as they do now.
- Somewhere else: the button says **Go here**, with the ride time. Nothing is bought for you on arrival.
- The recruit screen shows the price where you are and your cheapest town, with **Go here** beside it.

## Balance, measured before building

300 simulated matches for each row, with three AI rulers. "Won" means someone reached half the map.

| Players | Version | Land after 10 min | Won in 30 min | Won in 45 min |
| --- | --- | --- | --- | --- |
| 1 | Today | 6.0 | 5% | 71% |
| 1 | Be there, today's prices | 6.0 | 5% | 69% |
| 1 | Be there, new prices | 6.0 | 6% | 77% |
| 2 | Today | 5.2 | 16% | 67% |
| 2 | Be there, today's prices | 5.3 | 8% | 50% |
| 2 | Be there, new prices | 5.3 | 9% | 63% |
| 3 | Today | 4.4 | 21% | 63% |
| 3 | Be there, today's prices | 4.5 | 6% | 40% |
| 3 | Be there, new prices | 4.5 | 11% | 55% |
| 5 | Today | 3.4 | 23% | 67% |
| 5 | Be there, today's prices | 3.4 | 7% | 42% |
| 5 | Be there, new prices | 3.4 | 12% | 54% |

- **The opening doesn't change.** You start where you recruit.
- **Matches with several players run longer**, because leaving the front costs land. The new prices win back part of that.
- **Towns matter more.** These figures assume players build up one main town after five minutes. With today's prices and no main town, far fewer matches finish: 24% instead of 71% alone.
- **Riding takes little of a match:** about 11% of the time with three players, 7% with five.

Not measured: real players choosing their moment to strike, AI rulers under the new rule (they kept today's rules and prices here), and what cheaper troops do for AI lords, who also recruit at their town's price.

**What gets stronger:** towns, castles, AI lords and allies near the front. **What gets weaker:** land spread over two islands.

## Approaches

- **Everything that happens in a province (recommended):** one rule, easy to remember.
- **Recruiting only:** a smaller change, but players would have to learn which buttons need them there.
- **From anywhere at a higher price:** softer, but you could always pay instead of leaving the front.

## Built for later

- **3D places:** hiring at a town and building on the spot become things you walk up to. The rule is already right for that.
- **Lobby:** this could become a match option. Nothing needs to change for it now.
- **Helping allies (approved, next steps):** fits. An ally can hold your front while you are away.

## For the builder

- The server checks `RulerTravelService.IsPresent` in the one purchase path and in `MilitaryService.Recruit` and `LordService.Appoint`. A button is only a hint.
- `Recruit` falls back to the first province when none is given; that must become the province you are in.
- Admin commands and tests keep working from anywhere.
- This replaces "What you can do from anywhere: build, recruit... appoint lords" in the ruler travel design.

## Build order

1. The rule for players, the screens and the new prices.
2. AI rulers riding to spend. Until then they keep spending from anywhere.

## Done when

- A request for a province you aren't in is refused and costs nothing.
- Every refused action offers a way to go there.
- Recruiting, building, the Capital and appointing work in place, for players, AI lords and AI rulers.
- Beaten rulers, a lost province, an ended match and a restart still behave.
