# What AI can do compared with players: review and proposals

Status: **take-back built 2026-12-20 (section 4, all three suggestions approved). D, E and C built; F skipped; A and B simulated in section 6, not approved. Rules now live in [DESIGN.md](../../DESIGN.md#ai-lords).**

## 1. Why the buy-back failed

It is a rule, not a bug and not the cost. Buying land works only on a **player** vassal's land (`LandPurchaseService`: the seller must not be AI), and [DESIGN.md](../../DESIGN.md#ai-lords) says of an appointed lord: "You cannot take the province back". Even without that rule the purchase would be refused, because a lord's province is always their last one.

What the player sees: on their lord's province the only button is "Send a gift". There is no Buy button and no explanation there. (Correction, same day: the appoint screen did say "You can't take it back." The first version of this review wrongly said it never did.)

Today the only way back is to let the lord's loyalty fall to 0 (about 9 minutes of staying away, then a 60-second warning), let them break away, and conquer them. That is slow, unclear and costs a battle.

This breaks principle 1: an AI choice trapped a player.

## 2. The table

Read from DESIGN.md and checked against the code where marked ✔. "Same" means same as players.

| Action | Players | AI lords | AI rulers | Notes |
| --- | --- | --- | --- | --- |
| **Land** | | | | |
| Take empty land | Yes | Never | Yes, up to 3 provinces, with 1.15× the defenders, and stops when 8 empty provinces are left | By land only; AI rulers never sail ✔ |
| How much land | No cap (land limit only cuts gold) | Exactly one province | Start + up to 3 | |
| Give land to a vassal | To player vassals | Cannot give or receive ✔ | No vassals | |
| Buy land from a vassal | From player vassals | Their land cannot be bought ✔ | No vassals | The playtest failure |
| Take back an appointed province | No way | n/a | n/a | No undo exists |
| Claim titles | Yes | Never | Never | |
| Land toward titles and victory | Full | One third, for the liege | Cannot win ✔ | |
| **War** | | | | |
| Attack a player | Yes | Never | Only to retake a province lost in battle: once per province, within 2.5 minutes | |
| Attack AI | Yes | Never | Never | |
| Attack by sea | Yes | Never | Never ✔ | |
| Beat a player (make them a vassal) | Yes | Never | Never; never takes a Capital or last province ✔ | |
| Be beaten | Becomes a vassal, keeps playing | Gone when the province falls ✔ | Loses land one province at a time; gone with the last | |
| Defend | Must ride there, chooses troops | Always home, sends everyone | Rides there if in time, else garrison only | |
| Garrison floor | 100 | 100 | 225 | |
| Recruit | Limit 500 + Towns | One third of that | 500, never more (no Towns) | Normal prices for all |
| Travel | Own realm and allies' land | Never leaves home | Own land | |
| Help an ally in battle | Yes | Never | Never | |
| **Diplomacy** | | | | |
| Pacts and alliances | Yes | Never | Refuses all ✔ | |
| Messages and chat | Yes | Never | Never | |
| **Economy** | | | | |
| Starting gold | 100 | 30 | 100 | |
| Income | 5 a minute per province + Farm | Same, half goes to the liege ✔ | Same | |
| Receive a gift | No such action | 20 gold from the liege, raises loyalty ✔ | No | |
| **Vassals and council** | | | | |
| Swear to a ruler | To a player of equal or higher rank | Only by being appointed | Never | |
| Have vassals / appoint lords | Yes | Never ✔ | Never ✔ | |
| Council seat and vote | Yes | Never | n/a | |
| War and treaty permissions | Needed from the liege | None; they never attack | n/a | |
| Worth to the liege (bonuses) | Full | One third | n/a | |
| **Buildings** | | | | |
| Farm, Town, Castle | All, to level 5, any order | All, in a fixed order | Farms to 5, Castle to 1, no Towns | |
| Capital | Yes | Never | Never | |
| Repair | Yes | Yes | Yes | |
| **Betrayal** | | | | |
| Leave a liege | Only by attacking them, and only when stronger | Loyalty: at 0, a 60-second warning, then they leave with the province | n/a | |
| After leaving | Independent, full player | Independent, never attacks, never rejoins; anyone may conquer them | n/a | |
| Lose 30% of troops on betraying | Yes | No | n/a | |

## 3. Recommendations

Only rows where AI differs. **Fix** = repairs a trap or an unclear rule. **New AI feature** = would need unpausing.

| # | Row | Recommendation | Kind | Why |
| --- | --- | --- | --- | --- |
| 1 | Take back an appointed province | **Allow: "Dismiss lord"** (details below) | Fix (new rule) | Principle 1. The only trap found. |
| 2 | Appoint screen and the lord's province panel | **Say it plainly**: what undoing costs, on the appoint screen and as a button on the lord's land | Fix | The cost must be clear before the choice, not after |
| 3 | Give more land to a lord | Keep | n/a | One lord, one province keeps lords small. Appointing another lord does the same job. |
| 4 | Lords attacking or joining the liege's battles | Keep | New AI feature | A liege with many lords would field free extra armies: stronger than a realm of players |
| 5 | Lords' one-third army and one-third worth | Keep | n/a | This is what makes a player vassal worth more than an AI one |
| 6 | Lord loyalty instead of betrayal by attack | Keep | n/a | A lord attacking its liege would be AI taking the lead. Leaving quietly is enough. |
| 7 | Winning back a lord who broke away | Keep (conquer them) | New AI feature | The battle is a fair, clear cost, and the warning gives a minute to prevent it |
| 8 | AI rulers attacking players first | Keep | New AI feature | The strongest case of AI outshining players: fights would be about the AI, not each other |
| 9 | AI rulers making pacts or alliances | Keep | New AI feature | Deals with AI are safer than deals with people, so they would replace player diplomacy |
| 10 | AI rulers beating players or taking vassals | Keep | New AI feature | Nobody should serve a computer |
| 11 | AI rulers sailing, Towns, more than 3 provinces | Keep | New AI feature | They are filler land for players to take; simulation showed more made matches harder to win |
| 12 | AI rulers' one retake | Keep | n/a | Already limited and announced; it never traps |
| 13 | AI rulers' 225 garrison | Keep | n/a | Makes up for no Castle growth and an owner who is rarely home |
| 14 | Titles, Capitals, council seats, chat for AI | Keep off | New AI feature | All are things players compete for or do with each other |

**Result: two fixes (1 and 2). Nothing in the review argues for unpausing a new AI feature.**

### Proposal for "Dismiss lord" (fix 1)

- On your own lord's province: **Take back: N gold**.
- **Price:** the same as buying a player vassal's land: 30% of (300 + what its buildings cost, damaged at half). A plain province is 90 gold.
- You get the land and its buildings. The lord, their troops and their gold are gone.
- From anywhere, like buying land. Not while the province is under attack, and not after the match ends.
- It shares the buying wait: one purchase or dismissal every **3 minutes**.
- No council vote: lords have no seat and no say (agent's suggestion).
- Works at any loyalty, including during the 60-second warning.

**Balance to measure before the numbers are fixed.** A dismissed lord's land jumps from one third to full toward victory, so late in a match each dismissal is worth two thirds of a province. The 3-minute wait caps that at one province's worth per 3 minutes. I would measure how many dismissals fit in the last third of a 30-minute match and what they cost, and show that before building.

**Open questions for the Director**

1. Should the lord's troops come back to you (up to your army limit) instead of vanishing?
2. Is 3 minutes between dismissals right, or should dismissing have its own, shorter wait?

## 4. Take-back: approved shape and the numbers

Approved by the Director on 2026-12-20: take back a lord's province for a price; the appoint screen and the lord's province say so and show the cost; the lord's troops come back, up to the army limit; it shares the 3-minute wait with buying land. He asked to see the balance before building.

Calculated from the game's settings with a small script that follows a lord's own buying rules. Nothing was played.

**Price over a match** (30% of 300 + buildings; the lord builds with their own gold)

| Lord appointed at the start | After 5 min | 10 min | 20 min | 25 min |
| --- | --- | --- | --- | --- |
| Away from rivals, price | 104 | 112 | 147 | 159 to 162 |
| Next to a rival, price | 90 to 98 | 90 to 104 | 90 to 112 | 90 to 112 |

The lowest is 90 and the highest possible is 194.

**Troops that come back**

| Lord | You left 0 | You left 160 (the most with no Town) |
| --- | --- | --- |
| Away from rivals, at 20 min | 0 | 160 |
| Away from rivals, at 25 min | 50 | 200 |
| Next to a rival, at 20 min | 80 | 160 |

- A lord buys few troops: at most about 90 in 25 minutes. Most of what returns is what you left.
- Recruiting 160 troops yourself costs 160 gold. So a take-back near a rival can return more troop value than it costs, but those troops were yours, or bought with the half of the income you gave up.
- Appoint and take back at once is a loss: the lord's free 30 gold buys at most 30 troops or 25 gold of Farm, and the take-back costs 90 to 98.

**Late in a 30-minute match**

- Each take-back adds two thirds of a province toward winning. With the 3-minute wait, at most 4 fit in the last 10 minutes: up to 2.67 provinces, for 360 to about 590 gold.
- A late realm earns that gold easily, so the wait is what limits it, not the price.
- In the same time the land needed drops by 3 or 4 every 2 minutes, and one won battle adds a whole province. A take-back moves the result less than either.

**Three things the numbers raise (agent's suggestions, each needs a yes)**

1. **A silent win.** A take-back is instant and from anywhere, so a realm two thirds of a province short could win with no battle to answer. Suggestion: tell every player, as a lord breaking away already does: "Vee took back Riverholt."
2. **Troops from nowhere in a fight.** Up to 160 troops could arrive during your own battle without recruiting. Suggestion: no take-back while you are in a battle.
3. **Loyalty bites less.** During a lord's 60-second warning, taking back for about 100 gold saves the land. Suggestion: allow it; that is the undo the Director asked for, and a 20 gold gift was already cheaper.

## 5. Small changes to make AI feel more alive

Proposed 2026-12-20 after the Director said AI rulers never sail, never start anything, and lords feel passive. **Every item is a new AI feature and stays unbuilt until he unpauses it.** None raises an AI's caps or lets it attack a player first.

| # | Change | Limit | Why it stays in its place |
| --- | --- | --- | --- |
| A | **AI rulers sail to empty land** | Same cap of 3 provinces, same 1.15× rule, still stops at 8 empty provinces | No more land than now; they simply reach islands |
| B | **AI rulers fight each other** | Only AI rulers and broken-away lords as targets; one attack every few minutes; never another AI's last province | The map moves, but no player is ever the target |
| C | **AI rulers speak** | One short line at moments that already happen (losing land, a retake, a neighbour close to winning); at most one per ruler every 5 minutes | Words only |
| D | **Lords report** | One short line to their liege: building finished, army full, "A rival is at our border"; at most one per lord every 2 minutes | Tells the liege what they could already see by looking |
| E | **Tell a lord what to favour** | Two buttons on the lord's province: Build or Arm | The player decides; the lord gets no stronger |
| F | **Lords ask** | "Aldren asks for 20 gold for the Castle": the existing gift, prompted | No new numbers |

Considered and not recommended: lords sending troops to their liege's battles, and AI rulers attacking whoever is about to win. Both would make AI decide fights between players.

Agent's order if several are unpaused: D and E first (they answer "lords feel passive" most cheaply), then A, then C, then B. A and B change how the map fills, so they would be simulated and shown first.

## 6. Simulation of A and B (not built)

Run 2026-12-20 with the match simulator used for the AI rulers design, 300 simulated 30-minute matches per row. It is a model, not the game: its sea rule is looser than the real one, so the real effect of A is no larger than shown.

**A: AI rulers sail to empty land** (same cap of 3, still stops at 8 empty provinces)

| Match | Land AI rulers hold at 5 min: now → with A | Empty land at 5 min: now → with A | Players' land |
| --- | --- | --- | --- |
| 2 players, 3 AI | 6.2 → 6.2 | 17.9 → 17.8 | unchanged |
| 4 players, 3 AI | 4.7 → 4.8 | 14.8 → 14.7 | unchanged |
| 2 players, 6 AI | 12.8 → 13.0 | 10.5 → 10.1 | unchanged |
| 4 players, 6 AI | 10.0 → 10.4 | 8.7 → 8.2 | unchanged |

A is safe and almost invisible. An AI ruler nearly always has empty land next door, so it sails in only a few matches.

**B: AI rulers fight each other** (one attack every 3 minutes at most, never a last province)

| Match | AI-against-AI battles per match | AI rulers' average army at 10 min: now → with B | AI land at 10 min: now → with B | Players' land at 20 min: now → with B |
| --- | --- | --- | --- | --- |
| 2 players, 3 AI | 0.2 to 0.5 | 396 → 372 | 6.3 → 6.1 | 8.7 → 8.8 |
| 4 players, 3 AI | 0.1 to 0.4 | 381 → 356 | 4.6 → 4.5 | 5.8 → 5.9 |
| 2 players, 6 AI | 1.1 to 2.8 | 392 → 328 | 13.0 → 11.7 | 7.7 → 8.3 |
| 4 players, 6 AI | 1.2 to 2.3 | 409 → 342 | 10.0 → 9.2 | 5.2 → 5.4 |

The lower number of battles is with AI rulers kept to 3 provinces; the higher lets a winner hold 4.

- With the usual 3 AI rulers they start apart, so they almost never meet: about one battle every three matches.
- With 6 AI rulers there are 1 to 3 battles a match. The AI rulers end up about 15% weaker and hold about one province less, and players gain a little.
- How often a player wins moved by a few points either way, which is inside the noise of 300 matches.

**Agent's reading.** Neither makes AI stronger than players. Neither does much at 3 AI rulers. B is the one players would notice, and only in 6-AI matches. A as proposed is not worth building; it would only be seen if AI rulers were made to prefer the sea, which is a bigger change.
