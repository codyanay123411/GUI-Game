# Ruler travel and garrisons

Status: **approved by the Director 2026-12-15.** All three steps are built. "Ruled" marks rules the Director set before this design.

## What it is and why

You are somewhere on the map, and your army is with you. To fight, you have to be there. Land you leave behind is held by a garrison. This makes where you stand a real choice, gives castles and AI lords a clear job, and prepares for the 3D map where a rider shows each ruler.

## How it plays

1. Your crest sits on the province you are in. Everyone can see every ruler's crest, but never their troop count.
2. Select any province in your realm and choose **Go here**. The crest rides across the map.
3. Choose **Conquer** on a province next to your realm. You ride there first, then the battle begins.
4. If you win, you are in the new province. If you lose, you return to where you set out from.
5. If your land is attacked, you are told at once. Ride there in time and you lead the defense. Otherwise the garrison holds it alone.

## Rules

**Ruled**
- Where a ruler is affects the rules.
- A ruler must be present to fight. No remote command.
- If land is attacked while its ruler is away, its garrison defends.

**Travel**
- Speed is 25 map units a second, the same as ships: about 5 seconds to a neighbor, and at most 22 across an island.
- You can cross any land, but only stop in your own realm. Nobody can get stuck behind a border.
- Between islands you sail along the sea routes that exist today, with the same travel times.
- You can change your mind on land and turn toward another province. You can't turn a ship around.
- If the province you are in is captured, you move to your nearest province at once.

**Fighting**
- You lead one battle at a time. Today one ruler can fight several at once.
- Once you join a battle you stay until it ends, at most 55 seconds.
- The defender always gets the full 40 seconds to arrive, even if the attacker is ready. Battles against unclaimed land still start as soon as you are ready.
- For a vassal's land, the vassal and the defending ruler can each lead if they get there. Either one is enough.
- Sea attacks carry the ruler on the ship. While sailing, you can't defend anything.
- Betrayal attacks follow the same rule as any attack.

**Garrison**
- Every owned province always has **at least 100 defenders**. If fewer troops than that are defending, local fighters make up the difference.
- They don't add to an army of 100 or more, cost nothing, don't count as your troops, and are back to full for the next battle.
- Castles still add their strength. With no army behind it, a castle gives a quarter of its strength, as today.
- AI lords are always home. Their own troops defend, with the same minimum of 100.

*(Changed 2026-12-16: see [be there to act](2026-12-16-be-there-to-act-design.md).)* **What you can do from anywhere:** build, recruit, use diplomacy and messages, give land, and appoint lords. New troops join your army directly.

## Balance, measured before building

| Question | Result |
| --- | --- |
| Does riding slow the opening? | No. Adding 4 to 10 seconds per attack left the simulated opening at 3.1 provinces after a minute and 5.7 after ten. Troops are the limit. |
| Can a defender arrive in time? | On the same island, yes: 22 seconds at most against 40. Across the sea, only by leaving quickly: the longest trip on the map is 40 seconds. (Corrected from 17 when step 1 was built: rides go from province to province, not in a straight line.) |
| What does taking an ungarrisoned province cost? | Nothing today, if nobody responds. |
| What does a garrison of 100 cost the attacker? | About 130 troops sent and 23 lost. At 200 it is about 47 lost, close to the 70 for unclaimed land. |
| Why a minimum instead of extra troops? | Equal armies of 350 give the attacker a 38% chance today. Adding 50 fighters drops it to 2%, and 100 to 0%, so wars would stall. A minimum leaves fights between armies unchanged. |

Not measured: several rival players, sea raids, and late matches with many castles. Those need a playtest.

**What gets stronger:** castles, AI lords and allies close to home. **What gets weaker:** holding land on two islands, and attacking in several places at once.

## Approaches

- **Your whole army travels with you (chosen):** nothing new to manage, and no change to how troops are counted.
- **Station troops in each province:** deeper, but a lot of clicking for a 30-minute match. Castles and AI lords already cover this choice.
- **Fight from anywhere, stronger if present:** already turned down by the Director.

## Built for later

- **3D map and horse:** the server owns each ruler's position as a place, or as a route with start and arrival times. The crest is only a picture of that, so a rider can replace it.
- **3D battles and visits:** the server will already know who is present at each battle and province.
- **AI betrayal and AI wars:** AI lords already have a home province. Letting one travel uses the same movement.
- **Lobby:** no effect. Positions reset with the match.

## For the builder

- A new server service owns positions and travel. Clients send only a destination; the server works out the route and time and rechecks on arrival.
- Arrival must recheck what an attack checks today: adjacency, treaties, cooldown, ownership and whether someone else attacked first. If it fails, the ruler stops in the nearest realm province with a short reason.
- Sea attacks already have timed travel and rules for a departure province that is lost. Extend that path; don't build a second one.
- `HasPersonalAttackOrigin`, shared defense, betrayal, restart, elimination, leaving players and an emptied server all need to agree with positions.
- Garrison fighters are not troops. Keep them out of army totals, limits, betrayal power, Capital surrender and the battle's casualty accounting.
- Admin commands need a way to see and set a ruler's position.

## Build order

1. **Travel (built 2026-12-15):** crests, Go here, riding and sailing. No battle rules change, so it can be tried safely.
2. **Garrisons (built 2026-12-15):** the minimum of 100 defenders.
3. **Presence (built 2026-12-16):** attacks begin on arrival, and only rulers who are there can send troops.

Garrisons come before presence so that no version leaves absent rulers defenseless.

## Not in this version

Vassals or generals leading for you, stationed troops, blocking or catching travelers, horses, roads or terrain speeds, and 3D.

## Done when

- Two players see the same crest positions and arrival times.
- Every attack, defense, sea attack and betrayal needs a ruler who is there, or uses the garrison.
- A ruler can never lead two battles, lose troops in transit or get stuck.
- Fights between two armies of 100 or more give the same odds as before.
- Restart, leaving, elimination and captured land never leave a crest behind.
- The opening is measured again and stays close to 3 provinces after a minute.
