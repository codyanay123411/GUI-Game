# Deals with AI rulers

Status: **not approved, 2026-12-16.** The Director ruled that AI stays where it is: it fills gaps where players aren't, and isn't the main part of the game. Nothing was built. Kept only for its measurements.

## Why

The three AI rulers are only ever targets. They refuse every treaty, because until alliances meant something, a deal with someone who never attacks first was worth nothing. Now allies fight beside each other, so an AI ally has something to offer. It also gives a solo player, or the one left out of everyone else's alliance, somebody to turn to.

## How it plays

Corwen (AI) holds three provinces next to yours. You offer an alliance for 50 gold and Corwen accepts. A rival attacks you, and Corwen rides over with 150 troops. Later you reach 10 provinces, and you see:

> Corwen thinks you've grown too strong. Your alliance ends in 1 minute.

## Proposed: rules

**Making a deal**
1. Offer an AI ruler an alliance from the province menu. It costs **50 gold**, about the price of 50 troops, and the gold goes to them.
2. They answer within a few seconds. You pay only if they accept.
3. They say no if:
   - they already have an ally
   - you have taken land from them this match
   - your own land is 10 provinces or more
4. One ally at a time for each AI ruler, and one AI ally at a time for each player.

**What they do for you**
5. They ride to help when another ruler attacks you, if they can arrive in time and aren't under attack themselves.
6. They join your attacks on other rulers on the same terms.
7. They bring **a third of their army**, at most about 165 troops, and lose their share of them. The rest stays home.
8. A player always comes first: an AI ally takes the helper place only if none of your player allies is there or on the way.
9. They won't fight anyone they have a deal with, the same as you.

**Ending it**
10. When your own land reaches 10 provinces, they give the usual 1 minute notice and leave. Dropping below 10 lets you ask again.
11. You can end it too, with the same minute. No gold comes back either way.
12. They still never attack first, and can't win.

## Proposed: what players see

- **Province menu on AI land:** "Offer alliance: 50 gold", or one short reason why not, such as "They already have an ally."
- **Help:** "Corwen is riding to help you at Mistvale!" In battle they have the same line a player ally has.
- **Everyone** can see who an AI ruler is allied with, as with any alliance today. Nobody sees their troops or gold.

## Balance

Simulated, 400 matches a row, with three AI rulers and regions. Everyone who can afford a deal takes one.

| Players | Won within 30 min | Won within 45 min | Land each at 20 min |
| --- | --- | --- | --- |
| 1 | 12% → 10% | 89% → 91% | 13.1 → 13.2 |
| 2 | 29% → 26% | 76% → 75% | 9.4 → 9.4 |
| 3 | 36% → 31% | 67% → 63% | 7.5 → 7.3 |
| 5 | 46% → 35% | 77% → 72% | 5.0 → 5.0 |

Each pair is today → with AI deals.

- **Mostly a small change.** The exception is 5 players, where fewer matches end in the first 30 minutes.
- **The 10 province rule matters.** Without it, solo wins within 30 minutes jump from 12% to 40%, because an ally for life leaves you less to fight.
- **It's not a must-buy.** If only one player in a group makes AI deals, that player's wins go from 26% to 29% with 2 players, 18% to 19% with 3, and 6% to 8% with 5. Differences this small may be chance.
- **It barely rescues someone left out.** With 3 players and two of them allied, the third is beaten by 45 minutes in 67% of matches, and 64% if only they make an AI deal. It gives them company, not a comeback.
- **The price hardly matters** between 25 and 100 gold, so it can be tuned by feel.
- **Not simulated:** helping your AI ally in return, betraying them, vassals making deals, or asking again after they leave.

These compare versions and don't predict real matches. Today's numbers are higher than in earlier designs, because simulated players now pick fights they can win instead of waiting on one they can't.

## Approaches

- **Pay for an ally who leaves when you get too strong (recommended):** useful early, and it can't carry a winner to the end.
- **Peace only:** simple, but AI rulers never attack first, so you'd pay for nothing.
- **Free alliances:** whoever asks first gets them all, with no choice to make.
- **AI rulers who pick their own friends and attack others:** the most alive, but earlier tests showed AI rulers attacking first is harsh on small groups.

## Built for later

- **AI betrayal:** this adds the piece that weighs whether a deal is still worth keeping. "You're too strong" is the first reason to leave; a better offer from a rival or an old grudge can be added beside it, and so can leaving without notice.
- **Lobby:** price, size of the help and the 10 province rule are settings a host could change later, like the number of AI rulers.
- **3D:** they ride, arrive and fight as a ruler with their own troops, by the same rules. Nothing depends on the map screen.

## For the builder

- `DiplomacyService.Offer` refuses anyone `isAI`. Open it for independent AI rulers only. Appointed lords and lords who broke away still refuse; they are `isAI` too.
- Keep the decision in `AIRulerPolicy` as a pure function: the facts go in, yes or a reason comes out. `AIRulerService` gathers the facts and answers through `DiplomacyService.Accept`.
- Recheck the price when they accept, then take the gold and make the alliance together, so neither can happen without the other. The client never sends the price.
- `MilitaryService.findFriends` already finds an AI ally. They need a way to send part of their army; `CommitAll` sends everyone.
- Joining an attack needs the "War" permission; check that an AI ruler passes `PoliticalPermissionsService.Can`.
- Defending their own land always comes before helping, in `act`. A ruler away helping can't defend, spend or retake, and rides home afterward.
- "Land taken from them" must remember the taker for the whole match. Today's `lost` list forgets after the retake window.
- `ContextActionResolver` hides diplomacy for every AI. Show it for AI rulers, not lords.
- AI rulers have no user, so they must stay out of the shared alliance chat.

## Build order

1. **Deals and defense:** offer, pay, refuse, leave at 10 provinces, and ride to defend you.
2. **Joining your attacks.**

## Not in this version

AI rulers making the first offer, asking you for help, dealing with each other, betraying you, attacking first, becoming your vassal, or talking in chat. Non-Aggression Pacts with them also stay out.

## Done when

- An accepted deal moves exactly 50 gold once, and a refused, expired or interrupted one moves none.
- Every refusal shows its reason, and two players asking at the same moment can't both get the same ally.
- They help by land in time or not at all, with a third of their army, and every troop is accounted for.
- A player ally always gets the helper place ahead of them.
- The deal ends properly at 10 provinces, when you break it, when either side falls, when you leave and on restart, including in the middle of a battle.
- AI lords behave as they do today.
- A three-player test checks that rivals can't see an AI ruler's troops or gold.
- Match length is checked again against the table above with the rules as built.
