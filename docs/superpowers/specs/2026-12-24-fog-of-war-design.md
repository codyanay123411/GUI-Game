# Fog of war

Status: **approved by Cody on 2026-12-24, with the agent's pick for all 8 questions and the [additions](#added-by-cody) below. Built on 2026-12-25**, on in every match, waiting for Cody's test. [What the agent chose while building](2026-12-25-devices-models-and-fog.md#choices-made-for-cody), [real pictures](2026-12-25-fog-edge-test.md#in-the-finished-game). It comes after the war room, and starts with the edge test. Cody asked for a design that works the exact way he described. His words are in [the ruling](../../log/DECISIONS.md#2026-12-24--armies-accepted-the-weak-phone-map-the-corner-map-and-two-proposals).

The pictures are drawings made from real pictures of the game: the real map with everything, blended into the same view of the bare land. Distances are true to scale. Rulers and buildings were placed for the pictures. **My pick** marks what the agent suggests; you can change any of it.

## Added by Cody

[His words](../../log/DECISIONS.md#2026-12-24--any-map-the-ruler-character-war-room-step-2-and-fog-approved).

**The camera follows your view.**

- It only goes where you can see. Its limit grows with your view and eases back when the view shrinks. It never snaps.
- You can zoom out until everything you can see is on screen, with a little fog around it.
- Several separate places in view, such as an ally's land overseas, are each open to the camera. You jump between them with the corner map, Locate and Recenter; dragging stops at the edge of the one you are in.
- Pressing fog on the corner map goes to the nearest place you can see.
- If the place you are looking at goes dark (an army is beaten, an alliance ends), the camera glides to the nearest place still in view over about a second (agent's call).

**Every distance scales with the map.** The numbers below fit the Vale. They are kept as shares of a province, using the size the game works out for each map (`provinceSize`; the Vale's is 103 map units):

| | On the Vale | Share of a province |
| --- | --- | --- |
| Your land, past its border | 60 | 0.58 |
| Your ruler, and any army or ship of yours | 120 | 1.16 |
| A castle's province, level 3, 4 and 5 | +15, +20, +25 | +0.15, +0.19, +0.24 |

**The win warning says where.** The leader's name, and the islands their land is on. On a map with one island it names the region instead. A map with several islands needs a name for each: today only regions have names, so this is worked out in build step 4.

**Allies stay unlimited.** Watch in playtests whether they show too much.

## The pictures

**The edge of your land.** You are red.

![Today and with fog, on a computer](images/2026-12-24-fog-edge-computer.jpg)
![With fog, on a weak phone](images/2026-12-24-fog-edge-phone.jpg)

**A ruler riding out.** Look at the left side: a town, the borders and the fields come into view.

![Riding out, on a computer](images/2026-12-24-fog-ruler-computer.jpg)
![Riding out, on a phone](images/2026-12-24-fog-ruler-phone.jpg)

**A province half in view.** Riverholt has a castle, a town and a farm on its far side. You don't see them.

![Half in view, on a computer](images/2026-12-24-fog-half-computer.jpg)
![Half in view, on a phone](images/2026-12-24-fog-half-phone.jpg)

**A level 3 castle.** In Duskfen. It adds a little: Ravenreach's middle, and the ruler standing there, come into view.

![Without and with, on a computer](images/2026-12-24-fog-castle-computer.jpg)
![Without and with, on a phone](images/2026-12-24-fog-castle-phone.jpg)

**The corner map.**

![Corner map on a computer](images/2026-12-24-fog-corner-computer.jpg)
![Corner map on a phone](images/2026-12-24-fog-corner-phone.jpg)
![Corner map: today, at home, riding out](images/2026-12-24-fog-corner-three.jpg)

## What can't work exactly as you described

Read these first. Each says why, and the closest thing that works.

| # | You asked for | The problem | Closest that works (my pick) |
| --- | --- | --- | --- |
| 1 | The server never sends what the fog hides, **and** nothing pops in | A thing must reach your device before it can fade in | It is sent when it enters the soft strip at the edge. A cheater could see that strip a moment early, and nothing past it |
| 2 | A soft blend on the ground | On a strong device each province's ground has one colour, and Roblox has 7 colours left for us. Bare land needs 3, so a half-coloured province works, but its colour can only change in small squares, not fade smoothly | Break up the squares along the edge and lay a thin haze on them. **This is the biggest risk, so it is tested before anything else.** The weak-phone map can fade square by square |
| 3 | Your ruler rides out to look | Rulers may only ride inside their realm, to an ally, or to attack. Nobody can just go and look | Leave it. An attack can still turn back on the road, so a sent army can scout and be called back |
| 4 | Your ruler sees the farthest, at home too | In the middle of a province they see only a little past what your land already sees | It matters once they move, as in the picture |
| 5 | A castle sees "around" itself | A circle around a castle in the middle of your land would show nothing new | The castle's whole province sees a little farther |
| 6 | You see everything your allies see | If allies pass on what *their* allies show them, a chain of alliances shows the whole map | You see what your ally's realm sees, never what they get from others |

## How far each thing sees

A province is about 90 map units across. A ruler rides 25 a second.

| | Short | **My pick** | Long |
| --- | --- | --- | --- |
| Your land, past its border | 45: a third of the next province | **60: about half (47%)** | 75 |
| Your ruler, and any army or ship of yours | 90 | **120: a third more than a province** | 150 |
| A castle's province, on top of its land | +10 | **+15 at level 3, +20 at 4, +25 at 5** | +30 |

![Land sight: 45, 60 and 75](images/2026-12-24-fog-options.jpg)

**What that shows of the map's land** (worked out from the real map, not played):

| Situation, with my picks | Share of the land in view |
| --- | --- |
| One province, ruler at home | about 10% |
| Four provinces | 18% |
| The same, ruler standing in Stoneford | 24% |
| The same, and a sent army on the next island | 37% |
| The same four and an ally's four beside them | 33% |
| One level 3 castle | adds half a percent |

- Too short a view hides neighbours you need to know about. At 45 you would see a ruler standing in the next province 16% of the time; at 60, 45%.
- At 150, one army abroad shows almost half the map.
- **Allies are strong here.** There is no limit on allies, so a player with five sees most of the map. That is your point, but watch it in the first playtest.

## What happens at the edge

- **A building, ruler or army** shows whole or not at all. **My pick:** it fades in over half a second when its middle comes into view, and must be a little farther out before it fades away again, so nothing flickers. Other choices: cut in half by the edge (looks broken), or the whole province at once (a hard line).
- **Borders and colour** stop at the edge, piece by piece.
- **Bare land is slightly dimmer and greyer** in the pictures, so you can tell "nobody there" from "can't see". **My pick:** keep that. The other choice is identical colours.
- **Bare earth where a building stands** grows over in the fog, or it would give the building away.
- **Trees and mountains** never change.

## Province names in the fog

- **My pick: show them, small and grey.** Names never change, so they give nothing away, and players can say "meet me at Ashwood". Today they are in the owner's colour; in the fog they can't be.
- Other choices: none in the fog, or only the one you select.

Selecting land in the fog shows its name, region and "Out of sight". Nothing else.

## Who shares what

| Who | Sees |
| --- | --- |
| Everyone in one realm | Everything the realm's rulers, land, armies and AI lords see |
| Two allied rulers, and everyone below them | Also what the other's realm sees |
| A non-aggression pact | Nothing extra |

You said a liege sees what vassals see. The other way round is question 1.

- **Broken alliance.** Breaking takes 1 minute today and the peace holds until then. The shared view lasts exactly as long, and both sides are told. Then it fades in a second.
- **Betrayal.** The liege sees the betrayer riding, as now. On arrival the realm splits and both lose the other's view at once.
- **Beaten, or swearing to a ruler.** Your view joins your new liege's realm at once and leaves the old one.
- **A vassal with no land** sees through the realm, so they can still find something to attack.
- **A province taken from you** goes dark behind the new border straight away, except what is left in range.

## A fair warning when attacked

What you see of an army coming to your land by road, in a straight line from the next province:

| | Shortest | Usual |
| --- | --- | --- |
| Led by its ruler | 2 seconds | 5 seconds |
| Sent | 5 seconds | 10 seconds |

Then the battle starts and the defender still has **the same 40 seconds**. Nobody is ever attacked without being told.

- **New alert, my pick:** "An army is close to Ironlea", when an enemy army first comes into view near your land. It never says where it is going.
- **By sea:** today you are told when ships set out. That stays, but without saying who, until you see the ship: "Ships are sailing for Ironlea."
- Sound and the red ! work as now, only for what you may know.

## Finding people to deal with

The Players tab still lists **every player by name**, with Message and Offer buttons. Their rank, realm, colour and land say "Unknown" until something of theirs is in view. You can offer an alliance to someone you have never seen.

- AI rulers make no deals, so they are listed only while in view.
- **Diplomatic chat** reaches rulers up to 2 realms away, so hearing someone says they are near. My pick: keep it. It is how strangers meet. The speaker's title and colour show only if you can see them, and so does the dot on the map.

## Every rule and screen this changes

| Today | With fog |
| --- | --- |
| Everyone sees every ruler, army, trip, owner, building and battle | Only what is in view |
| A ride shows its road and seconds left to everyone | Others get only the part in view, and no arrival time. Your realm and allies see all of it |
| **Attack choices** | Land beside yours is always at least half in view, so you always know who holds it. **By sea you can sail at land you can't see.** The panel says "Unknown land"; you learn more as the ship gets close |
| You can't attack someone you have a deal with | The same. In the fog the game just says "You can't attack here." That hints at a pact partner |
| Defence and buildings in the province panel | Shown only for what is in view. A half-seen province lists only the buildings you see |
| **Players tab** | Names always; the rest when seen |
| **Realm tab** | Your own realm and allies. Others leave it |
| **Titles** | Your own progress, as now. Other rulers' titles only when seen |
| **Top bar** | Your own land and the number needed, as now |
| **Win countdown**: "Vee wins in 2 minutes unless someone takes their land!" | Keeps the name and says where: "Their land is in Westreach." |
| Everyone is told: a lord's land taken back, an AI realm fallen, an island held | Only those who can see it. An island being held stays public (my pick), because it matters to everyone |
| Battle results | Fighters and their realms and allies, and anyone who sees the place |
| Region names after a ruler ("of Ashmark") | Only with a ruler you can see |
| AI warnings: "Corwen (AI) is riding to retake Riverholt!", "Bryn (AI) wants Northvale back" | Stay. You have met them |
| "Perrin (AI) claimed Ironlea, next to your land" | Only if you see it |
| **An AI lord's warning**: "Bryn (AI) is near Riverholt" | Stays, when the lord can see them. At 60 that is about half of the neighbouring standing places. Otherwise the lord is silent |
| Pick a ruler to serve: name, rank, provinces, vassals | Stays as it is. You have nothing else to choose by |
| Map key and zoomed-out icons | Only rulers and buildings in view |
| Corner map | The same fog, with your own ruler and armies as dots |
| Flat map | The same, but a half-seen province is cut straight along the edge |
| Win replay's rule "only things everyone could already see" | After the match everything is shown, except gold, chats, votes and refused offers |

**AI rulers** are not changed: new AI work is paused. They only take land beside their own and land just taken from them, so they never act on something a player in their place could not see.

**Sea.** Ships see like armies, 120. Your coast sees 60 out to sea, so a ship is in view for at least 2 seconds.

**Spectators.** A player waiting for free land sees bare land only. Staff who watch or moderate see chats and reports as now. Seeing the whole map would be a separate tester switch, only for someone who is not playing in that match.

**The end.** The fog lifts for everyone when the winner is shown. Inspect final map shows everything.

## Keeping cheaters out

The server works out what each player can see, four times a second, and sends each player only that. When something leaves your view the server says "gone", and your device deletes it. Owners, trips, wars, buildings, titles and deals all go to everyone in one message today, so **each of those must become one message per player**. That is most of the work. The recording for the win replay stays on the server until the end.

## Phones and speed

- The fog should be **lighter** than today: fewer buildings, riders and names on screen.
- Loading things back in is spread over several frames, so a fast ride does not stutter.
- Working out the view for 16 players took half a thousandth of a second on this PC, outside Roblox. At four times a second that is almost nothing.
- **Not measured:** changing the ground colour along a moving edge, on either version of the map. Build step 1 measures it.

## Questions, all answered

Cody chose the first answer to every one on 2026-12-24. Kept as the record of what was asked.

1. **Do vassals also see what their liege and fellow vassals see?** Yes, one realm, one view. *Or* only the liege gets the view, and a vassal sees only their own.
2. **The win warning.** Your rule tells everyone who is about to win. The fog hides them, and nobody can stop a winner they can't find. My pick: keep the name and number, and add the islands: "Vee wins in 2 minutes! Their land is in Westreach." *Or* clear the fog over the leader's land for those 2 minutes. *Or* no name at all.
3. **The replay.** Your approved win screen uses only what everyone could already see. With fog that is almost nothing. My pick: after the match everything is shown, except what you already keep private: gold, chats, votes and refused offers.
4. **Taking back a lord's land.** You ruled that every player is told. My pick: only those who can see it. *Or* keep telling everyone.
5. **Seeing every ruler and army** is one of today's rules, and you said this replaces it. A betrayer or an ally riding to help is then seen only by those in view of them. Is that right?
6. **The three distances:** 60, 120 and +15/20/25?
7. **Names in the fog:** small and grey?
8. **The edge:** things fade in whole, with bare land a little dimmer?

## Build steps

Each is shown to you before the next.

1. **Test the edge** on a copy of the map: how it looks and what it costs, on both versions.
2. **The server's view** for each player, and one message per player, checked with several clients for leaks. Nothing looks different yet.
3. **The map:** ground, borders, buildings, rulers, armies, corner map, and the camera's limits. Checked on the Vale and on the [test map](../../TESTING.md#the-test-map).
4. **Screens and messages:** the table above.
5. **Allies, vassals, betrayal, sea**, then a playtest with real players and a real phone.

It should come after the war room and before capture, because capture adds more things to hide.
