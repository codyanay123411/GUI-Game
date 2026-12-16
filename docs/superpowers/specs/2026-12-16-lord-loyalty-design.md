# AI lords can break away

Status: **approved by the Director, 2026-12-16.** Both steps are built; tests with real players and Director acceptance are pending. The Director chose "break away" over switching sides or attacking.

## What it is and why

A neglected AI lord leaves your realm and keeps their province. Until now lords had no risk, so handing out land was free of worry. An attentive ruler should almost never lose one, and should always see it coming.

## How it plays

A lord's panel shows one word and the main reason, only to their liege:

> **Corwen (AI)** · Uneasy
> You haven't been near in a while

At the end they warn you:

> Corwen will leave in 60s. Visit or send gold.

## Rules

**Loyalty** runs from 0 to 100 and starts at 70. Players see only the word: **Loyal** (60 or more), **Uneasy** (30 to 59), **Disloyal** (under 30).

| What happens | Change |
| --- | --- |
| You were in their province, or one next to it, in the last 5 minutes | +5 a minute |
| You weren't | −8 a minute |
| Your army is smaller than all your AI lords' armies together | −6 a minute |
| You're there with troops when their province is successfully defended | +30 |
| They hold off an attack without you | −20, at most once every 5 minutes |
| You send a gift of 20 gold, at most once a minute per lord | +25 |

- Standing there or fighting there counts. Riding past doesn't.
- The 5-minute limit was added while building: without it, a rival could ruin a lord in about 4 minutes with tiny attacks.
- Being there but sending nobody changes nothing. A liege who isn't the defending ruler can't send troops, so for them being there counts as helping and being away costs nothing.
- The gift goes to the lord, who spends it like their own gold.
- Only the direct liege matters, so a player vassal looks after their own lords.

**Leaving**
- At 0 the lord warns you, with an alert on the map, and waits 60 seconds. Arriving in their province or sending a gift keeps them, at 30 loyalty.
- They never leave while their province is under attack or after the match ends. The warning waits until the fight is over.
- They keep the province, buildings, damage, troops and gold. Your other battles, ships and treaties are untouched.
- Nobody leaves while you are standing there; they stay at 30 loyalty instead. If you are still riding there when they leave, you stop in your nearest land.

**Afterward**
- They are an independent AI lord. They stay home, defend with everything they have, and keep building and recruiting. They never attack, make treaties, take vassals or rejoin.
- They keep all their income, and their army limit stays one third of a player's.
- Anyone who can reach them can conquer them, including you, at once. The usual defender's 40 seconds doesn't apply, because they are always ready. If the province falls, the lord is gone.
- Their land counts for nobody's victory or titles.

## Balance, simulated before building

**How often you lose a lord** (average lost in 25 minutes, one lord appointed a minute, looking only at whether you are near):

| Lords | You never leave home | You fight along your border | You also visit |
| --- | --- | --- | --- |
| 3 | 1.8 | 0.2 | 0 |
| 8 | 4.8 | 0.2 | 0 |
| 14 | 4.8 | 0.2 | 0 |

A lord you ignore completely leaves after about 18 minutes, or 11 if your army is also too small. Counting the provinces next door keeps visits from becoming a chore.

**Winning one back** (chance to win, without a Capital on either side):

| The lord has | Send 150 | Send 250 | Send 350 |
| --- | --- | --- | --- |
| No troops, no castle | 100% | 100% | 100% |
| 160 troops, no castle | 33% | 100% | 100% |
| 160 troops, castle level 2 | 0% | 3% | 99% |
| 160 troops, castle level 5 | 0% | 0% | 22% (500 wins every time) |

**Gifts are a rescue, not a plan.** Keeping a lord you never go near costs about 6 gold a minute, and a lord with no farm pays you 2.5.

**What gets weaker:** owning many lords and staying in one place, and parking troops with lords. **What gets stronger:** travel. Not measured: real players, or the army and battle changes together with being near.

## Approaches

- **Break away (chosen):** a loss you can win back, and it works in solo matches.
- **Switch sides:** more political, but does nothing without a rival nearby.
- **Attack you:** more dramatic, but needs AI travel and AI wars first, and could feel unfair.

For the cause of disloyalty:
- **What you do, shown as one word and a reason (chosen).**
- **Random chance:** no warning you could act on.
- **The player betrayal rule, being stronger than your liege:** a lord's power is 150 at most, and any liege with two provinces has at least 200, so it would almost never happen.

## Built for later

Deciding to leave is separate from what the lord does next. Switching sides and attacking become other answers to the same decision. Independent AI lords on the map at the start could reuse the independent lord. Loyalty is kept on the server with no tie to screens, so a 3D visit can count like a map visit.

## For the builder

- `LordService` owns loyalty, the warning and the decision. Replace its fixed `loyalty = "Loyal"` value. It asks `RulerTravelService` where the liege is and `MilitaryService` how a battle ended.
- Detach without yielding: hierarchy, then economy share, then victory and titles, with no half-finished state shown. Reuse `StageBetrayalDetach` only if its side effects fit; do not run player betrayal's troop payment.
- `MilitaryService.commitLord` sends troops only for a lord who holds land under another defender. An independent lord is the defending ruler, so they need the same automatic defense.
- `PoliticalDomain` leaves AI lords out of a realm's signature. Check that an independent lord's own wars still notice when their land or realm changes.
- A lord is removed when their liege leaves. One who already broke away stays until conquered or the match resets.
- Gifts need a validated request with a receipt, like appointing. Gold is moved, never created.
- Loyalty goes only to the direct liege. Others learn of a break when it happens.

## Build order

1. **Loyalty:** the word, the reasons and gifts. Nobody leaves yet.
2. **Breaking away:** the warning, leaving, and independent lords.

## Not in this version

Switching sides, attacking, lords plotting together, personalities, winning a lord back by talking, and loyalty for player vassals.

## Done when

- A liege can see why a lord is unhappy and fix it by visiting, defending or paying.
- An ignored lord warns and leaves on time, keeping exactly what they had.
- The independent lord defends alone and can be conquered by their old liege and by a rival, by land and by sea.
- Tested: a save in the last second, a warning during a battle, the liege standing there, leaving the game, several lords leaving at once, an ended match and a restart.
- No screen shows a rival another ruler's loyalty, troops or gold.
- Solo matches and matches without lords play as they do today.
