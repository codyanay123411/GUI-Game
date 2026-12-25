# Touch the thing: the GUI

Cody's message of 2026-12-25, word for word. It replaces the [phone-first GUI design](2026-12-24-phone-first-gui-design.md) wherever they disagree.

---

I played the new GUI and it isn't intuitive. It feels clunky, on a phone too. We're replacing how it works. The battles, offers, votes, armies and server code stay. Only how the player sees and touches them changes.

FIRST: save this whole message word for word as docs/superpowers/specs/2026-12-25-touch-the-thing-gui.md, add your build checklist under it, then commit and push. Build after that. It replaces the phone-first GUI design wherever they disagree, and any GUI message I sent before this one. If you already did something listed here, skip it. If your usage runs out, continue from the checklist.

I'm away and I'm not testing between steps. This one time, do every stage without stopping. Commit and push after each stage. If something is unclear, pick the safest option, write it down and keep going. Only skip a part if it needs a yes I haven't given.

THE IDEA
Every action is about a piece of land, a person, or you. So there is no main menu. You touch the thing you want to do something with, and only what works right now shows up. As little on screen as possible.

ALWAYS ON SCREEN IN A MATCH
- One small line: gold, troops, time left, and land held out of land needed.
- Your crest, a People button and a Chat button. Nothing else.
- Remove the Menu button, the old side menu, the top bar, the map key, the caption at the bottom, Recenter, and our Admin button in the war room and Menu. Kohl's own button is enough, and it must stay visible and easy to press for staff.
- Remove the small map from the screen. Zooming all the way out shows the whole realm: colors, names, battles and armies. Keep the small map's code behind one simple switch in case I want it back.

TOUCH LAND
A small card opens with the land's name, whose it is, and at most three actions. The land must stay visible while the card is open.
- Your land, you're there: Build, Recruit, Hand over.
- Your land, you're away: Go there, Hand over.
- Your vassal's or lord's land: Go there, Buy or Take back, and the ruler.
- Anyone else's land: Attack, and the ruler. Attack covers conquer, declare war, sea attack and betrayal, because the game knows which it is. Betrayal still shows its cost and asks first.
- Ally's land: Go there, and the ruler.
- A battle you're in or can help: the battle comes first.
- Hand over covers appointing a lord and giving land.
- Build covers farm, town, castle, Capital, upgrade and repair.
- Tapping the name shows the details that Info shows today.
- If the main action isn't possible, say why in a few words.

TOUCH A PERSON
You reach them from their land, their badge on the map, the People list or chat. One card has everything about them: message, alliance, peace, break a deal, serve them. If they're your vassal or lord, it also has their war and treaty permissions, gifts, and their orders. Only show what's possible.

PEOPLE
One list replaces Realm and Players. Your liege, vassals and council are at the top, then everyone else.

YOUR ARMY
- Drag from your ruler onto land. Land you can reach lights up. The map slides when your finger is near the edge. Dropping it anywhere else does nothing.
- On land you can attack: pick how many troops, then Lead or Send, with the travel time on each.
- On your own or an ally's land: ride there.
- A finger anywhere else on the map still moves the map. Make the area you grab on your ruler big enough for a thumb.
- Tapping land and pressing Attack must do the same thing, so nobody has to drag.
- Tap an army that's out to see it or call it back.

YOUR CREST
Your title, what you need for the next one, Find me, settings (sound, device, text) and Leave. It glows when you can claim a title. Tapping gold shows where your gold comes from and your land limit.

ANSWER NOW
- Attacks, offers, land offers, votes and calls for help use one alert spot, most urgent first, with a count when there are more.
- An attack also shows crossed swords and the time on the land itself, with an arrow when it's off screen. Tapping either one jumps to the battle and opens the troop choice.
- Keep what already works: nothing runs out without leaving a Missed line, an attack shows over anything that's open, and I can always see what I'm typing.

WALKING AND THE WAR ROOM
- Same crest, People and Chat, in the same places as on the map. Put them where they work for both and never sit under the joystick or a thumb.
- One button for the thing you're next to. The switch between Map and Walk only shows when there's somewhere to walk.
- Remove the war room's top bar. Start match or Play again is the one main button. Settings, Invite and Lobby are under the crest.
- Chat while walking is small, with a way to open it bigger and scroll back.
- Only show names of people near you, so they don't overlap.

EVERYTHING ELSE
- Chat: one place for all chats, with a mark for unread messages. /report works everywhere you can chat. No Report button.
- The lobby, player settings, device picker, pick a ruler to serve, results and every other pop-up use the same style and rules.
- Staff tools on a phone: do the fixes you listed for step 7. Hide the small x that removes a rank on phones, and staff type ;unrole instead. Check that our add-ons don't send server-only code to players who aren't staff.
- Computer: same layout with more room. Click and drag work the same, and the main actions get keys shown small on the button.
- A future feature must fit land, people, you, or an alert. Otherwise it doesn't get a button. Put that in docs/GUI.md.

THE LOOK
It should feel like a medieval war table, not a website: dark wood, parchment and gold, with clear icons and a short word. Draw it without uploads. Keep text easy to read and keep the realm colors.

DON'T LOSE ANYTHING
Before building, list every action and every fact a player can reach today, and where each one goes now. Put that table in the design. At the end, check every row in a real match. You decide the exact sizes and spots.

REMOVING THE OLD GUI
Yes, remove the old GUI parts you replace, so everyone gets the new one with no command. Save a backup copy of anything that lives only in Studio first. Don't remove something until its replacement works.

BUILD ORDER
1. The table above, the look, and the always-on-screen parts
2. Land cards and dragging your army
3. Alerts and battles
4. People, chat and crest
5. War room and walking
6. Lobby, pop-ups and staff tools
7. Computer keys, then take out what's left of the old GUI
8. Only if all of that is finished and checked: the approved win screen in the war room. Then stop. Don't start fog.

TESTING
- Smallest phone at the largest text first, then a normal phone, then a computer.
- Play a full match yourself from the war room to the end using only touch.
- Test with several Studio players: attacks, offers and votes all at once.
- Don't judge it by how much of the screen is covered. For each common action, count the taps, and ask if a new player would know what to touch. Fix what fails.

LIMITS
This is not a yes to publish, upload anything, change game rules or balance numbers, change AGENTS.md, touch saved data, or edit Kohl's own code. If anything conflicts with one of my rules, don't drop it. List it and ask me at the end, and keep going with the rest.

WHEN YOU'RE DONE
Push, then report using the AGENTS.md headings. Include real pictures from the game, the table of where everything went, every choice you made for me, what isn't finished, and a short list of what I should try first. Remind me to press Ctrl+S.

---

# Build checklist

Everything below this line is the agent's. A ticked box is built and pushed; "checked" says how. If work stops, continue from the first empty box.

- [ ] 0. This file, pushed
- [ ] 1a. Table: every action and fact today, and where it goes
- [ ] 1b. Backup copy of everything that lives only in Studio
- [ ] 1c. The look: dark wood, parchment, gold, drawn icons
- [ ] 1d. Always on screen: one line, crest, People, Chat. Small map behind a switch; whole realm readable zoomed out
- [ ] 2a. Land card, at most three actions, land stays visible
- [ ] 2b. Build, Recruit, Hand over, Buy and Take back, details behind the name
- [ ] 2c. Attack: troops, Lead or Send, sea, betrayal
- [ ] 2d. Drag your ruler onto land; tap an army that is out
- [ ] 3a. One alert spot with a count
- [ ] 3b. Crossed swords and time on the land, arrow off screen
- [ ] 3c. Choosing troops in a battle
- [ ] 4a. Person card
- [ ] 4b. People list
- [ ] 4c. Chat
- [ ] 4d. Crest page, and gold
- [ ] 5a. War room without its bar; the same crest, People and Chat
- [ ] 5b. One button for what you are next to; names only near you
- [ ] 5c. Small chat while walking
- [ ] 6a. Lobby and every pop-up in the same style
- [ ] 6b. Staff tools on a phone
- [ ] 7a. Keys on a computer
- [ ] 7b. Old GUI taken out
- [ ] T1. Smallest phone at the largest text, a normal phone, a computer
- [ ] T2. A full match by touch only
- [ ] T3. Several players: attacks, offers and votes at once
- [ ] T4. Taps counted for each common action
- [ ] T5. Every row of the table checked in a real match
- [ ] 8. Win screen in the war room, only if all of the above is done

# Choices made for Cody

Added as they are made.
