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

- [x] 0. This file, pushed
- [x] 1a. Table: every action and fact today, and where it goes
- [x] 1b. Backup copy of everything that lives only in Studio
- [x] 1c. The look: dark wood, parchment, gold, drawn icons
- [x] 1d. Always on screen: one line, crest, People, Chat. Small map behind a switch; whole realm readable zoomed out
- [x] 2a. Land card, at most three actions, land stays visible
- [x] 2b. Build, Recruit, Hand over, Buy and Take back, details behind the name
- [x] 2c. Attack: troops, Lead or Send, sea, betrayal
- [x] 2d. Drag your ruler onto land; tap an army that is out
- [x] 3a. One alert spot with a count
- [x] 3b. Crossed swords and time on the land, arrow off screen
- [x] 3c. Choosing troops in a battle
- [x] 4a. Person card
- [x] 4b. People list
- [x] 4c. Chat
- [x] 4d. Crest page, and gold
- [x] 5a. War room without its bar; the same crest, People and Chat
- [x] 5b. One button for what you are next to; names only near you
- [x] 5c. Small chat while walking
- [x] 6a. Lobby and every pop-up in the same style
- [x] 6b. Staff tools on a phone
- [x] 7a. Keys on a computer
- [x] 7b. Old GUI taken out
- [x] T1. Smallest phone at the largest text, a normal phone, a computer (all simulated in Studio)
- [x] T2. A full match by touch only
- [x] T3. Several players: attacks, offers and votes at once
- [x] T4. Taps counted for each common action
- [x] T5. Every row of the table checked, except the few that need the published game; the last column says how
- [x] 8. Win screen in the war room, only if all of the above is done

# Where everything goes

Every action (A) and fact (F) a player could reach on 2026-12-25, and its new home. The last column says where the agent saw it work: **S** smallest phone at the largest text, by touch only; **N** normal phone; **C** computer; **M** two or three Studio players. "Stage 5 only" means it was checked when that stage was built and not again at the end. All of it is Studio; no real phone. In the runs with several players a script pressed the buttons, so those rows prove the button works, not that a thumb finds it. "Details" is what opens when you press a land's name. "Crest" is your own page.

| # | | Today | New home | Checked |
| --- | --- | --- | --- | --- |
| 1 | F | Gold, top bar | The line | S N C |
| 2 | F | Gold per minute, next payout, where it comes from, land limit | Press the gold on the line | S |
| 3 | F | Troops ready, away | The line; press troops for the rest (army size and limit, marching, in battle, castle guards, bonuses) | S N |
| 4 | F | Time left, next drop in land needed | The line; press the time | S |
| 5 | F | Land held and needed | The line; press it | S |
| 6 | F | Prestige and prestige per minute | Crest, next to what the next title needs | S N |
| 7 | F | Your name and title | Crest | S N C |
| 8 | A | Menu, and the side menu | Gone. Each entry has its own row here | Gone: S N C |
| 9 | A | Recenter, Whole map | Gone. Zoom out | Gone: S N C |
| 10 | F | Map key: your realm, unclaimed, border, your ring | Gone from the screen. Colors are named on each land's card and by the dot beside each person | Gone: S N C |
| 11 | F | Caption at the bottom: who rules, why you can't attack | The land card | S N |
| 12 | F | Controls hint | First moments of a match, as one news line | S |
| 13 | F | Small map | Off, behind one switch | N C |
| 14 | A | Find me (V) | Crest, and V | S C, with V too |
| 15 | A | Pick land, move, zoom, turn | The map, unchanged | S N C |
| 16 | A | Go here | Land card: Go there. Or drag your ruler | C, by dragging |
| 17 | A | Build, upgrade, repair, move the Capital | Land card: Build | S C: build, upgrade, repair, first Capital, moving it |
| 18 | F | What each building gives now and next, its cost, why not | Build | S |
| 19 | A | Recruit, how many | Land card: Recruit | S |
| 20 | F | Price for 10, room in the army, a cheaper town | Recruit | S |
| 21 | A | Appoint a lord, with troops | Land card: Hand over | S C |
| 22 | A | Give land to a vassal, cancel the offer | Land card: Hand over | M: offered, answered, cancelled |
| 23 | F | What a lord or a gift pays and costs you | Hand over | C |
| 24 | A | Buy a vassal's land; ask the council; call off the vote | Land card: Buy | M: page, vote, calling it off |
| 25 | A | Take back a lord's land | Land card: Take back | S |
| 26 | A | Declare war, conquer | Land card: Attack. Or drag your ruler | S N C |
| 27 | A | Sea attack | Land card: Attack | S |
| 28 | A | Betray, with its cost, and check the cost again | Land card: Attack. The button says Betray | M: page. The betrayal itself ran on the server, not by touch |
| 29 | A | Lead or Send, how many, travel time | Attack | S N |
| 30 | F | Defenders at least, who defends, ride and sail times | Attack | S N |
| 31 | F | Info: ruler, tie to you, provinces, realm, liege, what it counts as | Details, and the person's card | S N M |
| 32 | F | Info: buildings, damage, region and island, region gold | Details | N |
| 33 | F | Info: what a land pays you or your liege | Details | N |
| 34 | A | Message someone from their land | Person card: Message | M: the button is there. The chat it opens: C |
| 35 | A | Offer alliance or pact, break one | Person card | M: offered, answered, broken on the second press |
| 36 | F | When a deal ends, and the notice after breaking one | Person card | M |
| 37 | A | Offer to be someone's vassal | Person card: Serve | M |
| 38 | F | An AI lord's loyalty, reason, troops, gold, plan, share, leaving | Person card | S C |
| 39 | A | Gift to a lord; favour buildings, army or their choice | Person card | S C |
| 40 | F | Realm page: your liege, vassals, whole tree | People | S N M |
| 41 | F | Council seats, who decides, last vote | People: Council | M |
| 42 | A | Vote yes or no | Alert spot, and People: Council | M |
| 43 | F | What you may do: wars, treaties, break free and when | Crest, under your liege | M |
| 44 | A | What each vassal may do: wars, treaties | Person card of that vassal | M |
| 45 | F | Vassal combat bonuses | Press troops on the line | M |
| 46 | F | Titles: ladder, next title, provinces and prestige still needed | Crest | S N |
| 47 | A | Claim a title | Crest; it glows | S |
| 48 | F | Players: name, username, title, liege, land, tie to you | People, and the person card | S M |
| 49 | A | Sort the players | Gone. Biggest realm first | Gone |
| 50 | A | Answer an attack: choose troops, ride there | Alert spot, or the swords on the land | S M |
| 51 | A | Battle: how many, lock in | Battle page | S M |
| 52 | F | Battle: sides, allies and what they sent, castle, time, result | Battle page | S M |
| 53 | F | Last battle's losses | News line, and the land's Battle page for a while | S |
| 54 | A | Answer offers: vassal, alliance, pact, land | Alert spot | S M |
| 55 | A | Help an ally, or not now | Alert spot | M |
| 56 | F | Missed lines | News line; stays until pressed | S |
| 57 | F | Marks on land for battles, a lord leaving, a result | On the land: swords and the time, or a small mark | S |
| 58 | F | Marks on land for offers and messages | Gone from the land. Alert spot and Chat's mark | Gone: S |
| 59 | F | Sent army: size, where to, how long | Tap the army, or press troops on the line | N |
| 60 | A | Call the army back | The same two places | N |
| 61 | F | Someone else's army: whose, about how big | Tap it | M: tapping it opens its ruler's card; the badge shows how big |
| 62 | F | Rulers' badges, crowns, name on hover, ride countdown | On the map, unchanged | S N C |
| 63 | A | Chats: pick one, write, read back, /report, what a chat is for | Chat | S N C, /report too |
| 64 | A | Message a neighbor | Chat, and the person card | S |
| 65 | F | Unread mark | On Chat | M |
| 66 | A | Device | Crest: Settings | S N C |
| 67 | A | Music, effects, interface sound, mute, sound check | Crest: Settings | S: opened. Nobody has listened to it |
| 68 | A | Text size | New, only for this player. Crest: Settings | S |
| 69 | A | Leave to the lobby, press twice | Crest | The button is there. Not pressed: in Studio it opens the saved copy |
| 70 | A | Admin button | Gone. Kohl's own button | Gone |
| 71 | F | News and results | News line | S N C |
| 72 | A | Match result, inspect the map, Play again, Lobby | The war room: Look closer and Play again at the foot; Final map, Result and Lobby under the crest | Now the win screen: S N C M |
| 73 | A | War room: Start or Ready | The one main button | S N C M |
| 74 | A | War room: match settings | Crest: Match settings, or stand at its board | S |
| 75 | A | War room: Invite, Lobby | Crest | The buttons are there. Real invites need the published game |
| 76 | A | War room: the map, big | Stand at the wall map, or tap it | C again |
| 77 | F | War room: whose match, how many, what it waits for | One line above the main button; the boards | S N C M |
| 78 | F | War room: who is here, host, ready, joining | People; the board | C again |
| 79 | A | War room: host removes someone, press twice | People | Stage 5 only |
| 80 | A | War room: chat, words over heads | Chat; small lines while walking | N: words and small lines |
| 81 | A | Lobby: return, Play, Host and who may join, open matches | Lobby, same style | S, C: the page and an empty list. Going back, Play and Host: stage 6 only |
| 82 | F | Lobby: why you were sent back, no list | Lobby | C, with a made-up message |
| 83 | A | Pick a ruler to serve, waiting for land | Same card, same style | S, with a made-up list |
| 84 | F | Moving between servers, loading | Same, same style | **Not checked**: needs the published game |
| 85 | A | Staff: every Kohl window, inspect, reports | Kohl's own button, bigger on phones | Stage 6 only, nothing submitted |
| 86 | A | Hold Tab for players | Tab opens People | C |
| 87 | A | Esc closes | Esc closes | C, with X. Esc also opens Roblox's own menu |

# Taps for each common action

Counted on the smallest phone, from the bare map.

| Action | Taps |
| --- | --- |
| Attack | 1 drag and 1 tap, or 3 taps |
| Answer an offer | 1 |
| Ride to a land under attack | 1 |
| Take a title | 2 |
| Find a person | 2 |
| Settings | 2 |
| Build | 3 |
| Recruit | 3 |
| Take back a lord's land | 3 |
| Attack by sea | 3 |
| Call an army back | 2 by tapping the army, 3 from the troops number |
| Appoint a lord | 3, or up to 5 to change the troops |
| See the replay and everyone's numbers | 1 |

**Failed the question "would a new player know what to touch?", and fixed:** the land you picked hid behind its own card; a sent army could only be called back by finding it; claiming a title and handing over land sat below the facts; the result could only be opened by walking up to the wall.

# Pictures from the game

![On a phone](images/2026-12-25-touch-gui-phone.jpg)

![On a computer](images/2026-12-25-touch-gui-computer.jpg)

![The win screen on a phone](images/2026-12-25-win-screen-game-phone.jpg)

![The win screen on a computer](images/2026-12-25-win-screen-game-computer.jpg)

# Choices made for Cody

Added as they are made.

**Always on screen**
- The word under your crest is "You".
- Pressing the line opens one page with your gold, army and what it takes to win. It starts at the number you pressed.
- The small map is off. The switch is the attribute `CornerMap` on Workspace.
- Everyone gets the new screens from stage 5 on.

**Land, dragging and battles**
- Buttons are parchment on wood. Gold marks the main thing to do.
- One x, always in the same corner, closes any page.
- An attack starts with enough troops picked to beat the defenders you can see, and never under a quarter of your army.
- Breaking a deal and offering to serve someone both ask twice.
- One short hint per visit says you can drag your ruler.
- Your own badge opens the land you stand on. Another ruler's badge opens that ruler's card.
- In a battle and when recruiting, the choice and its button come first and the facts stand under them, so nothing needs scrolling.
- The crossed swords stand under the land's name, because rulers stand above it.

**People, chat and crest**
- An AI lord of another realm is not in the People list. Their land's card still names them. This keeps the list short.
- A council with nobody who could sit on it is not shown.
- What a vassal may do is on that vassal's card; what your liege lets you do is on your crest's page.
- The chat's Help is a "?". "Neighbors" stands beside it.
- Text size has three steps: small, normal and large. It is kept between the lobby and matches, but not between visits, because saving it would touch players' saved data.

**War room and walking**
- One line above Start says whose match it is, how many are here and what it waits for. It takes the old bar's place.
- You can stand next to three things: the map, the match board and the board of who is here. E presses the button on a computer.
- Match settings, Settings, Invite and Lobby are under your crest, so the host never has to walk to the board.
- On a phone an open page hides Start until you close it, so a thumb can't start the match by mistake.
- The last three things said stay small at the top left for 20 seconds. Press them to open the whole chat.
- There is no Map/Walk switch yet, because the war room is the only place to walk and you can't leave it for the map before a match.

**Lobby, pop-ups and staff tools**
- The lobby shows Play and Host side by side, and the open matches under them at once. Host asks one thing, who can join, and then opens the match.
- In the lobby your crest opens your settings directly, because nothing else belongs to you there.
- On a phone Kohl's buttons are 40 points tall instead of 28, through its own theme settings.
- While you type a report or a warning on a phone, only the reason and Submit stay, above the keyboard.
- A command run from Kohl's panel closes the panel, so its answer is not hidden behind it. (First on phones only; on every device since later on 2026-12-25.)
- Moderation permissions change on the second press.

**Computer keys, and the old GUI**
- Tab opens People, C chat, R your page. F and G give the first and second answer to an alert. X or Esc closes what is open.
- On a card, 1 to 9 press its buttons. V finds you, WASD moves the map, Q and E turn it, E presses the button in the war room.
- Keys show only on a computer without a touch screen in use.
- The old screens and the `;newscreens` command are gone, so there is one set to look after. Everything that lived only in Studio is in `ServerStorage.OldGuiBackup_20261225`; the scripts are in Git.

**After the test matches**
- The land you pick slides up so it stays visible above its card.
- Handing over land, buying it and claiming a title show their button first and the facts under it.
- "The army you sent" on Your realm's page has its own button, because an army can be hard to find on the map.
- A vassal's card shows no realm size, because the realm is yours.
- The optional corner map sits below the news line.
- On the pick-a-ruler card only the small square has the ruler's color. Colored names were hard to read.

**Win screen**
- Look closer shows from anywhere in the room, not only next to the wall.
- After a match, Lobby takes one press, because you no longer give up your place.
- The board shows the nine biggest moments. Look closer has all twelve.
- The first lead only counts once a realm holds three provinces, and a tie changes nothing.
- The battle that beats a ruler and the beating itself are one moment, not two.
- After a match everyone wears their own map color in the room.
- There is no Find button on a person's card in the room, because there is no map to move.
- Where people arrive in the room moved three steps from the door. The door posts blocked the view.
- The old result window is kept for one case: the war room switched off.
