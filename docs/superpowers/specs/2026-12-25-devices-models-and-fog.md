# Every device, the ship and Capital, and fog of war

Cody's message of 2026-12-25, word for word. The [build checklist](#build-checklist) is under it.

---

Three jobs, in this order: finish the GUI on every device, fix the ship and make new Capital and ship models, then build ALL of fog of war in one go. Review is done on 4048793.

FIRST: save this whole message word for word in docs/superpowers/specs/2026-12-25-devices-models-and-fog.md with your build checklist under it, then commit and push. If your usage runs out, continue from the checklist.

This one time, do every stage without stopping, including the fog edge test. Commit and push after each stage. If something is unclear, pick the safest option, write it down and keep going. Only skip a part if it needs a yes I haven't given.

PART 1: ONE GUI ON EVERY DEVICE
The phone is the baseline. My last message said "on a phone" in places where I meant more than that.
- Every device has the same design: same screens, same places, working the same way. Phones and tablets are both touch devices, so a tablet gets what the phone gets, with more room. The computer starts from the same design and keeps what makes sense for a mouse, keyboard and big screen. Put this in docs/GUI.md in place of the current device rule.
- The computer keeps its keys, the keys shown on buttons, the small x in Members, smaller buttons where a mouse is fine, and showing more at once. Don't remove something good just to match the phone.
- Tablets get the phone's staff tools: big buttons, forms above the keyboard, small x hidden, and ;unrole.
- What I'm typing and any attack stay above the on-screen keyboard on every device that has one.
- Go through every place the code checks for a phone, tablet or touch. If the computer is different by accident, fix it. If it's for a good reason, keep it and list it in one short table.
- Go by what the player is really using, not only by the device card. Sound stays as it is.

PART 2: THE SHIP AND THE CAPITAL

Fix the ship in the game now. It still sinks into the water too much and looks buggy. The code seems to hold it at one fixed height and bob it on its own, without following the waves. Find the real cause and fix it with the current model.

Remake the Capital in Blender. Right now it looks like a church, because it's one hall with towers beside it. Use the same art style as the towns and castles, but make it clearly the seat of a ruler.
- It should be the most important building on the map. Anyone should spot it when zoomed out and never mix it up with a church, a town or a castle.
- Give it walls, a big gate, a strong main keep or palace, and the ruler's banners. No single steep roof with a tower or spire that looks like a church.
- Today it's built on a smaller space than a farm. Make it bigger than a castle, as long as it still fits in the smallest province without covering roads, names, rulers or other buildings.
- All 5 levels should look like the same place growing. Level 1 is already clearly a Capital, and level 5 is impressive. Also make the damaged and ruined versions.
- It has to work on any map, look good up close, and run well on phones.
- Looks only. No prices, bonuses or rules change.

Make a better ship model in the same style. It should sit right on the water, look good up close, and show the ruler's color.

Show me pictures of both. The Capital at all 5 levels, damaged and ruined, next to the current one, a town and a castle. The new ship next to the old one. Up close and at normal zoom, on a phone and a computer. This is not a yes to upload them. Don't wait for my answer. Keep the current models in the game and go straight on to fog.

PART 3: FOG OF WAR, ALL OF IT
Build the whole approved design, docs/superpowers/specs/2026-12-24-fog-of-war-design.md: my additions, your pick on all 8 questions, the distances, who shares what, the warnings, the table of every rule and screen, the sea, and the end of the match. Include steps 1 and 2 of the bigger maps plan. Leave its steps 3 to 5.

How it should feel: fog hides what's on the land, never the land itself. You see bare land with no borders, colors, buildings, rulers or armies. The edge is a soft blend, never a hard line. You see about halfway into your neighbors. Things fade in and out and never pop.

The edge is the biggest risk, so do it first. Try more than one way, compare pictures and speed on the normal map and the weak-phone map, and use the best looking one that runs well. Show me the ones you didn't pick too. If none looks good, build the rest with the best one and tell me plainly.

The GUI changed after that design. Where they disagree, use this:
- The small map stays off. You jump between places you can see with alerts, Find me, your army, or Find on a person's card.
- Zooming out stops when everything you can see is on screen, with a little fog around it. The camera never goes where you can't see, and never snaps.
- Land in the fog: the card shows its name, region and "Out of sight". Only show Attack if you can really attack it, like by sea. Then it says "Unknown land".
- People lists every player by name. Land, rank, realm and color say "Unknown" until you see something of theirs. You can still message or make an offer. No Find, and nothing else that gives away where they are. AI rulers are only listed while you can see them.
- Dragging your ruler only lights up land you can really reach, and never gives away who holds land in the fog.
- The troops picked for you use only defenders you can see. Otherwise say it's unknown.
- Alerts, news, chat, badges, battle marks, results and titles follow the same rule: nothing on any screen tells you more than you could see.
- When the winner is shown, the fog lifts for everyone. The final map and the replay show everything. Nothing from the recording is sent before that.

NO CHEATING
- The server decides what each player sees and only sends them that. Hiding something on screen is not enough.
- Check everything that reaches a player's device: messages, attributes, models, names, sounds and error text.
- Test with several Studio players. List what each device really received, and prove that nothing hidden was in it.
- Cover joining late, coming back, changing lieges, alliances starting and ending, betrayal, being beaten, losing land, and having no land.

A SWITCH
Add a tester command, ;fog on and ;fog off, for the whole server. Fog is on by default. If fog breaks while I'm playing with friends, I need to turn it off without ending the match.

It must work on any map, and be lighter on phones than today, not heavier.

ROADMAP ONLY, DON'T BUILD
After fog and the new models: capture, ransom, the dungeon and succession, which still need my yes.

TESTING
- Part 1: show the same screens side by side on the smallest phone, a normal phone, a tablet and a computer: the map, a land card, an attack with a page open, chat while typing, the battle page, the war room and the staff panel. They should look like the same game.
- Ship: show it sailing on moving water, up close and from the side, near the shore and out at sea.
- Fog: play a full match yourself from start to finish at normal speed with AI rulers. Then test with several Studio players: alliances, vassals, betrayal, ships and attacks out of the fog.
- Measure speed and loading before and after, on the normal map and the weak-phone map.
- Check that everything from before still works: battles, offers, votes, the war room, the replay and staff tools.
- Follow the heavy-test rules so Studio doesn't crash.

LIMITS
This is not a yes to publish, upload, change balance numbers beyond the approved fog design, change AGENTS.md, touch saved data, or edit Kohl's own code. If anything conflicts with one of my rules, don't drop it. List it and ask me at the end, and keep going with the rest.

WHEN YOU'RE DONE
Push, then report using the AGENTS.md headings. Include:
- Real pictures of the fog edge up close and zoomed out, on a phone and a computer, a ruler riding out, and a half-seen province.
- The Capital and ship pictures.
- What each device received in the cheating test, and the speed numbers.
- Every choice you made for me, what isn't finished, and what I should try first.
Remind me to press Ctrl+S.

---

## Build checklist

Ticked when done, checked and pushed.

**Part 1: one GUI on every device**
- [x] 1.1 Device rule in GUI.md replaced
- [x] 1.2 The device follows what the player really uses
- [x] 1.3 Tablets get the phone's staff tools
- [x] 1.4 Typing and attacks stay above any on-screen keyboard
- [x] 1.5 Every device check in the code reviewed; the differences that stay are in one table
- [x] 1.6 Side-by-side pictures: smallest phone, normal phone, tablet, computer

**Part 2: ship and Capital**
- [x] 2.1 The real cause of the sinking ship found and fixed with the current model
- [x] 2.2 New Capital: 5 levels, damaged, ruined
- [x] 2.3 New ship
- [x] 2.4 Pictures of both next to the current ones, phone and computer (no upload)

**Part 3: fog**
- [x] 3.1 Speed and loading measured before
- [x] 3.2 Edge test: more than one way, both maps, pictures and speed
- [x] 3.3 Bigger maps plan, steps 1 and 2
- [x] 3.4 The server's view for each player, and only that is sent
- [x] 3.5 `;fog on` and `;fog off`
- [x] 3.6 The map: ground, borders, buildings, rulers, armies, names, fading
- [x] 3.7 The camera's limits
- [x] 3.8 Screens and messages: the design's table, with the changes above
- [x] 3.9 Allies, vassals, betrayal, sea, warnings, the end of the match
- [x] 3.10 Cheating test with several players, every case in the message
- [x] 3.11 A full match at normal speed with AI rulers
- [x] 3.12 Speed and loading measured after (not measured with fog: the weak-phone map's loading time, and its speed while the map moves)
- [x] 3.13 Everything from before still works: battles, an alliance offer, a council vote, buying land, the war room, the replay and Play again. Staff: fog off and on and four admin checks, called directly, not by clicking the panel or typing

**Then**
- [x] 4.1 Roadmap, rules, architecture, status, log, open checks
- [x] 4.2 Report

## Choices made for Cody

Filled in as they come up.

**Part 1**

- "Small screen" means under 520 points high, or Phone picked. A touch computer or a small window counts too.
- A tablet keeps its attack card beside an open page, like the computer. It only folds to one line when an on-screen keyboard leaves little room.
- Sound is the one thing that still asks for the device card, because it stays as it is.

**Part 2**

- The new models are described, with pictures, in [the new Capital and ship](2026-12-25-new-capital-and-ship.md). Not uploaded and not in the game.
- The Capital has flat tops with battlements and one gold crown-shaped ring, never a steep roof or a spire.
- It is much taller and heavier than a castle, but its ground plan is a little narrower (44 against 48), because a wider one does not fit the small provinces.
- Capital levels change by adding towers, walls and wings around the same keep. The keep itself grows at levels 3 and 5.

**Part 3**

- The fog's edge: scattered squares on the strong map, a smooth fade on the weak-phone map. [The test, with pictures](2026-12-25-fog-edge-test.md).
- Beaches and roads keep their colour in the fog. Only grass, forest and rock ground turn greyer, because Roblox has no colours left for more.
- Things are sent a little before they show: a strip of 20 map units at the edge, so they can fade in. A cheater could see that strip and nothing past it.
- Of a stranger's trip you get the piece of road they are on and a moment ahead, or about 3.5 seconds of sea. A stranger's ship is drawn on a straight line for that piece, so it can cut a cape a little.
- "An army is close" comes at most every 45 seconds for one army and one realm.
- Land in the fog shows an Attack button only when the server says yes. While you drag your ruler, land you could reach by sea lights up from the map alone, and the attack page says "You can't attack here." if a deal forbids it. It never says who.
- Attacking land in the fog starts the slider at half your army, because nobody can say what is needed.
- A stranger you can see shows "2 provinces in sight", never their real count, and never who they rule over elsewhere.
- Your own ships don't know who defends land in the fog until they see it.
- Which people belong to a group chat was readable on every device before. Now everyone is a member of every group chat and the server decides who hears each message. Direct chats still show who shares a border with whom; Roblox needs those members to be right.
- Testers with the observer window still see everything in its logs. There is no separate "staff see all"; that is `;fog off`.
- Zooming keeps its feel but stops when all you can see is on screen. Only then may the middle of the screen be between two places.
- A map can have at most 36 provinces with this ground, 3 fewer than before. The Vale has 32. A bigger map needs steps 3 to 5 of the bigger maps plan anyway.
- The flat map cuts a half-seen province straight, and its colour stops there. Its zoom is as before.
