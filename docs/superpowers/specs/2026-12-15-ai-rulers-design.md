# AI lords: first version

Status: **approved by the Director, 2026-12-15.** All three build steps are built; tests with real players and Director acceptance are pending. "Ruled" marks a Director decision; "proposed" marks a call the Director approved with the design.

## What it is and why

You hand one of your provinces to an AI lord, who becomes your vassal, runs that land and defends it with their own troops. This gives a ruler someone to rely on when no player is available, and prepares for rulers who must travel to fight.

AI lords must stay clearly worse than real players, so players still court each other.

## How it plays

1. Select a province you own and choose **Appoint lord**.
2. Choose how many of your troops stay there. The panel shows what you give up: the province, its gold and Prestige income, two thirds of its land value, and some of your power, which can let a strong vassal break free.
3. Confirm. A named lord marked **AI** now holds the province as your vassal.
4. They spend their own income on buildings and troops.
5. If someone attacks, their troops defend automatically. The realm's defending ruler, usually you, can still send more.

## Rules

**Ruled**
- An AI vassal is worth about one third of a player vassal to its liege.
- Its land counts one third toward victory and toward land totals for titles.
- Player vassals can send their own troops when their own land is attacked.
- Future rule: a ruler must be present to fight, and a garrison defends while they are away.

**Proposed: appointing**
- You must own the province directly and keep at least one other.
- Not allowed on your Capital, on a province under attack (including ships on the way), or after the match ends.
- Buildings and damage stay with the land.
- The lord starts with **30 gold** (raised from 0 on 2026-12-15, see the [land limit design](2026-12-15-land-limit-design.md)) and only the troops you leave: whole troops, at least 0, at most your available troops or the lord's army limit, whichever is lower. The troops leave your army. Nothing is created for free.
- An AI lord's army limit is **one third of a player's**, rounded down to a batch of 10: 160 troops with no Town. This stops players parking full armies with lords.
- Each appointment creates a new lord with one province. There is no separate limit on lords, because each can only defend its own province.
- Appointing or removing an AI lord never cancels, voids or recalls any other battle, fleet or treaty request.
- It is permanent. Otherwise a player could hold land through AI lords and take it all back at once to win.

**Proposed: one third, exactly**
- Land: work in thirds so nothing is lost to rounding. A player's province is 3 thirds, an AI lord's is 1. Vale32 needs 23 provinces, or 69 thirds. Eight of your own plus 15 under AI lords is 13 of 23.
- This applies to every liege above the AI lord, for both victory and title land.
- Your own-land defense bonus is +2% per player vassal and +0.67% per AI vassal.
- A player vassal's combat bonus is 9% plus 1% per vassal under the same liege, counting themselves. Each AI vassal adds 0.33% instead of 1%.
- Screens show one decimal only when needed, such as "13.3 of 23".
- Personal authority, council seats and Prestige formulas do not change. AI lords cannot hold council seats.

**Proposed: defending**
- When an AI lord's province is attacked, all their available troops join the defense automatically. They cannot be withdrawn during the battle.
- The war's defending ruler still chooses how many of their own troops to add, as today. That is the realm's top ruler, or the betrayed liege in a betrayal war. Doing nothing still leaves the lord's troops fighting.
- The lord's troops man the castle first, then the defending ruler's, up to the existing limit. Troops manning the castle are not also counted as fighting troops.
- Both groups fight as one force using the defending ruler's bonuses, exactly as vassal land is defended today. The lord adds no bonuses of their own. Losses are split in proportion to troops sent, and the total always matches.
- The lord's direct liege can always see their troops and gold. The defending ruler sees the troops in that battle. Nobody else sees either until the battle is revealed, when the attacker sees one combined number.
- If the province falls, the attacker owns it as today. The lord is removed, along with any surviving troops.

**Proposed: player vassals defending**
- When a player vassal's own province is attacked, they get the same battle panel as the defending ruler and choose how many troops to send. Their normal full army limit applies.
- Only the province's holder and the war's defending ruler can send troops, not other rulers in the realm.
- Nothing is sent without a choice, as for rulers today. Automatic defense stays AI-only until garrisons arrive with travel.
- The battle starts early only when the attacker and both defenders are ready. Otherwise today's time limits apply, so a slow vassal cannot stall it.
- The two defenders can see what each other has sent. The attacker sees one combined number at the reveal.
- The castle, shared bonuses and split losses work as they do for AI lords. The holder's troops man the castle first.
- Rulers defending land they hold themselves see no change.

**Proposed: behavior**
- Simple rules, no outside AI service. Each lord thinks about every 10 seconds, spread out so they do not all act at once.
- Order: repair damage; if a rival realm borders them, recruit, then improve the castle; otherwise improve the farm, then the castle, then recruit. A town is only built when the army is full.
- They pay normal prices and follow normal limits.
- They never attack, betray, make treaties, claim titles, build a Capital, chat, or accept vassals. They stay at Lord rank.

**Proposed: leaving and ending**
- If their direct liege leaves or is eliminated, the lord is removed and the land becomes Unclaimed with its normal militia, as a departing player's land does today.
- If their liege becomes someone's vassal, or betrays a liege, the lord stays with them.
- Lords stop at match end, stay visible in the final results, and are cleared on restart.

## Approaches

**Where lords come from**
- **Appointed by a player (chosen):** works in any match, including solo, and gives the player a decision.
- **Already on the map at the start:** livelier, but needs independent AI, wars and balance first.
- **Replacing players who leave:** changes the current rule that their land becomes Unclaimed.

**How lords fight**
- **Their troops join the existing defense (chosen):** small change, and the same garrison idea can later cover every ruler who is away.
- **The AI commands the whole defense:** takes a choice away from the player before travel exists.

**Starting troops**
- **Left by you (chosen):** fair, and a real choice.
- **None:** a province earns 5 gold a minute and 10 troops cost 10 gold, so the lord would be nearly defenseless all match.
- **A free army:** lets a player create troops by appointing lords.

## Built for later

- **Betrayal:** each lord has a loyalty setting, fixed at "loyal". The decision step is separate from the actions it can take, so betrayal becomes one more action.
- **Travel and 3D:** the server stores each lord's current province, starting at home. Nothing uses it yet. Lords need no body, animation or map screen.
- **Garrisons:** the automatic defense is written for "the province's holder", with AI lords as the only users for now.

## For the builder

- Realm membership is part of each war's validity check (`PoliticalDomain.Signature`, used by Warfare, Diplomacy and Betrayal), and any change cancels that realm's unresolved wars. Leave AI lords out of that signature and check the target's holder and ownership revision separately. Test appointing and losing a lord during attacks, defenses, naval travel and the result display.
- Known small gap: betrayal takes 30% of the betrayer's own troops, so troops left with a lord avoid it. The army limit keeps this small, and those troops can only defend.
- A new server service owns appointment, AI state and decisions. Existing services keep owning their data; it adds no client mutation path beyond one validated appoint request.
- Appointment changes hierarchy, land and troops together. Validate everything first, then apply without yielding, with no half-finished state visible to victory, titles or clients. Guard against repeated and outdated requests as other actions do.
- `createRuler` currently leads to 500 starting troops and 100 starting gold. AI lords must not receive either, including on later refreshes.
- `BuildingService.PurchaseBuilding` needs a shared entry that takes a ruler ID. Player requests and receipts must behave exactly as before.
- Removing a liege currently frees its vassals; AI lords need the removal rule above before victory is evaluated.
- Rulers without a player are sent to clients with `userId` 0. Add an explicit public AI marker and audit screens and messages that use `userId`, so "Offer to be their vassal" and Direct never appear for AI lords.
- The GUI follows `AI/GAME_PRESENTATION_SETTINGS.md`.
- Exact timing, names and priorities are tuning values in config.

## Build order

1. **Shared defense:** player vassals can help defend their own land. Useful and testable alone.
2. **One-third counting:** victory, title land and bonuses. Nothing changes until an AI lord exists.
3. **AI lords:** appointing, automatic defense and their decisions.

When a step ships, update the matching Game Design rules, including "Subjects do not auto-contribute" and "Only the two war root rulers commit".

## Not in this version

Giving provinces to existing rulers, independent AI lords, AI attacks and diplomacy, betrayal, ruler travel, the presence rule, garrisons for player land, and 3D.

Suggested order afterwards: giving provinces to existing rulers; ruler travel on the map with the presence rule and garrisons; then independent AI lords, AI wars and betrayal.

## Done when

- A solo player can appoint a lord, watch them build, and see them defend without help.
- Troops and gold are conserved through appointment, battle, capture, liege departure and restart.
- Victory and title land count exact thirds, on both the server and the screens.
- Rejected cases are tested: last province, Capital, province under attack, someone else's land, too many troops, repeated request, ended match.
- Two players see the same result, and an AI lord's troop count and gold stay hidden from rivals.
- Appointing or losing a lord leaves every other battle and fleet untouched.
- Matches with no AI lords play as they do today, except that player vassals can defend their own land.
- With three players, a vassal and their liege defend together, losses match what each sent, and neither can stall the battle or use the same troops twice.
