# Alliances that matter

Status: **approved by the Director, 2026-12-16.** All three steps are built. Settled in step 3: only attacks on another ruler can be joined, not on militia, and a vassal needs their liege's war permission.

## Why

[Game Design](../../archive/2026-12/GAME_DESIGN.md#relationships--diplomacy) wants diplomacy to be a real path to power. Today an alliance gives you a shared chat and nothing else: you can attack your ally, and they can't help you. A Non-Aggression Pact does stop attacks, but you can break it and attack in the same second. War help was left out of the first diplomacy version on purpose, until battles existed. They do now.

## How it plays

You're allied with Vee. A rival attacks Vee's Mistvale and you see **"Vee is under attack at Mistvale!"** with a **Ride to help** button. You get there in time, choose 200 troops, and the two of you hold it together. Your own land has only its garrison while you're gone, so helping is a real choice.

## Proposed: rules

**Peace**
1. Allies can't attack each other. It works exactly like a Non-Aggression Pact, which stays as the lighter deal: peace without help.
2. Breaking either one takes **1 minute**. Both sides are told, and the peace holds until then.

**Helping defend**
3. When your ally, or a vassal of theirs, is attacked, you can ride there and send troops. You have to be there, like any other battle.
4. You can also wait in your ally's land beforehand.
5. **One ally can help on each side of a battle:** the first to send troops.
6. Each helper loses troops in proportion to what they sent. The land stays with its owner.

**Helping attack**
7. When your ally attacks someone, you can ride there and join. The land goes to whoever started the attack, and a beaten player serves them.

**Limits**
8. You can't help against your own realm, or against anyone you have a deal with.
9. Only the two rulers who made the alliance can help, not their vassals.
10. Allies don't share a win. Only one realm can win, so an alliance has to end or become fealty some day.
11. You can have as many allies as you like. AI rulers still make no deals.

## Proposed: what players see

- **Under attack or attacking:** a message to the ally with a button to ride there, and only if they can arrive in time.
- **Battle panel:** your ally's line, as a liege and vassal see each other today: "Vee sent 200". The enemy sees only the combined number when the battle is decided.
- **Province menu:** "Go here" also works on your ally's land.
- **Breaking:** "Your alliance with Vee ends in 1 minute."

## Balance

Simulated, 400 matches a row with three AI rulers and regions. Players are paired up as allies and never break it; an odd player is left alone.

| Players | Won within 45 min: no deals | Peace only, as a pact does today | Peace and help defending | Help both ways |
| --- | --- | --- | --- | --- |
| 2 | 65% | 14% | 16% | 13% |
| 3 | 59% | 41% | 41% | 42% |
| 4 | 66% | 33% | 31% | 31% |
| 5 | 62% | 45% | 47% | 41% |

- **Peace is what changes a match, not the help.** Help moves these numbers by 4 points or less compared with a pact, which players already have.
- **Being left out hurts:** with 3 players the one alone is beaten by 45 minutes in 55% of matches with a pact between the others, and 58% with full help. Without deals it's 37%.
- **Two allies who never break up rarely finish a match.** That is already true of pacts, and is why rule 10 matters.
- **In a single battle help is big.** 350 attacking 350 wins 39% of the time; with 250 more from an ally it wins almost every time. Riding there, leaving your land open and sharing the losses are the price.

These compare versions. They don't predict real matches. Simulated allies always want to help and never betray. Not simulated: someone with many allies.

## Approaches

- **Ride there and fight beside them (recommended):** uses the travel and battle rules players know, and works in 3D later.
- **Send troops without going:** easier to use, but breaks the rule that a ruler must be there to fight.
- **Automatic help:** the strongest alliance, but it spends your troops without asking.

## Built for later

A battle gets one helper place on each side, whoever fills it. AI rulers who make deals, and generals leading for you, can use the same place. In 3D the helper simply appears on the field with their own troops. Nothing depends on the map screen.

## For the builder

- `MilitaryService` already gives a battle an optional third side, the province's holder. The helper is another optional side on each team; losses split across everyone and must add up exactly.
- `PoliticalDomain.TreatyApplies` decides who a pact covers. An alliance uses the same rule, so there is still one check in `WarfareService`.
- A deal being broken keeps counting until its end time. Offers for the same deal wait until then. Losing independence still ends deals at once.
- `RulerTravelService.Go` refuses land outside your realm. Allow the ally's land, and bring a ruler home when the alliance ends while they are there or on the way.
- A helper is in that battle and no other. If they leave the match, or the alliance ends early, their troops come back and the battle goes on.
- The battle starts early only when everyone taking part is ready. A helper who never chooses sends nobody and never delays it past the usual limit.
- `DiplomacyService.AreAllied` exists and nothing uses it.

## Build order

1. **Peace:** allies can't attack each other, and breaking a deal takes a minute.
2. **Helping defend.**
3. **Helping attack.**

## Not in this version

Shared wins, more than one helper on a side, AI deals, calling on an ally's vassals, rewards for helping, and penalties for breaking a deal.

## Done when

- Allies can't attack each other by land, sea or through a vassal, until a minute after it is broken.
- Two real players can defend together, and attack together, with every troop accounted for.
- Refused cases are tested: too late, not there, already in a battle, a deal with the other side, a second helper.
- Leaving, restarting, betrayal and breaking the alliance mid-battle leave nobody stuck and no troops lost.
- The enemy never sees a helper's own numbers early.
