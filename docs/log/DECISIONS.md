# Decisions

## 2026-12-25 — Upload the new Capital and ship; a safety net for fog; private chat

The Director, after reviewing commit 40855e0. [The whole message and what was done](../superpowers/specs/2026-12-25-models-fog-safety-chat.md).

- "Upload MapCapitalKit.glb and MapShipKit.glb, once each. That yes is only for these two files. If Studio refuses, stop and tell me what to share. Don't try another way around it." Studio refused at first. He then shared the files ("I've added them"), and each was uploaded once.
- **Fog:** one player's error never stops the others, a failure never shows more, `;fog off` always works.
- **Private chat:** "a third player must never see or be able to send in a council or alliance chat that isn't theirs."
- "Change nothing else. This is not a yes to publish."

## 2026-12-25 — One GUI on every device, a better ship and Capital, and all of fog of war

The Director, after reviewing commit 4048793. [The whole message, a checklist, and every choice made for him](../superpowers/specs/2026-12-25-devices-models-and-fog.md).

- **Devices:** the phone is the baseline, a tablet gets what the phone gets with more room, and the computer starts from the same design and keeps what makes sense for a mouse, keyboard and big screen. This replaces the rule below it from the same day. Tablets get the phone's staff tools. Battle sounds stay as they are.
- **Ship and Capital:** fix the ship now with the current model; make new models of both and show pictures. "This is not a yes to upload them."
- **Fog of war:** all of it, from the approved design, with steps 1 and 2 of the bigger maps plan. "This one time, do every stage without stopping, including the fog edge test."
- **After fog and the new models:** capture, ransom, the dungeon and succession, "which still need my yes."
- "This is not a yes to publish, upload, change balance numbers beyond the approved fog design, change AGENTS.md, touch saved data, or edit Kohl's own code."

## 2026-12-25 — The computer works like the phone, and a first win on a real phone

The Director, after playing the published game.

- "When I open the command bar as an admin, our top line sits on top of it and I can't see what I'm typing. On a phone our GUI hides itself when the command bar opens, and that works great. Make the computer do the same thing."
- "An attack must still show, without covering the command bar or its suggestions."
- "Make this a rule in docs/GUI.md: the computer works like the phone, just with more room and keys. If something is only done for the phone, it needs a real reason."
- Other differences: "Fix it if it's a plain mistake like this one. If it might be on purpose, list it and ask me."
- "Don't edit Kohl's own code." "This is not a yes to publish or upload."
- What he tried is in [ACCEPTED](ACCEPTED.md#tried-by-the-director-not-formally-accepted). The open checks stay open.

## 2026-12-25 — The GUI is replaced: touch the thing

The Director, after playing GUI steps 2 and 3.

- "I played the new GUI and it isn't intuitive. It feels clunky, on a phone too. We're replacing how it works. The battles, offers, votes, armies and server code stay. Only how the player sees and touches them changes."
- "Every action is about a piece of land, a person, or you. So there is no main menu."
- "A future feature must fit land, people, you, or an alert. Otherwise it doesn't get a button."
- "Yes, remove the old GUI parts you replace, so everyone gets the new one with no command."
- "I'm away and I'm not testing between steps. This one time, do every stage without stopping."
- Then the approved win screen, "Then stop. Don't start fog."
- "This is not a yes to publish, upload anything, change game rules or balance numbers, change AGENTS.md, touch saved data, or edit Kohl's own code."

[The whole message](../superpowers/specs/2026-12-25-touch-the-thing-gui.md). It replaces the phone-first GUI design and any GUI message before it.

## 2026-12-25 — The small x, minimal GUI, and testing in bulk

The Director, after reviewing commit 3bfbea8.

- **The small x in Members:** "Hide it on phones, and staff type ;unrole instead."
- **Minimal GUI:** "as little on the screen as possible [...] Before adding any button, check if it's really needed." No Report button; "Typing /report in chat is enough for now."
- **Testing:** "I'll test everything in bulk when my friends come on, in the real published game, not in Studio. Don't wait for my test before moving on."
- **Names in the war room:** "Only show names for people near you, so they don't overlap."
- "I'm publishing the current version myself. That is not a yes for you to publish or upload anything."

## 2026-12-24 — GUI step 1 accepted, steps 2 and 3 together, typing on a phone, and staff tools

The Director, after reviewing commit eee0bb1.

- **War room:** he shared the one file: "go ahead and upload it once, like I already approved." Done once.
- **Crown:** "The crown on the badge looks good."
- **GUI step 1:** "YES. I accept the look and the places from your pictures. I haven't tried the sample myself." One fix: space around typed words in Messages.
- **Chat while walking:** "Add a way to open it bigger and scroll back. Keep the small version as the normal one. An attack must still show while the big one is open." Build it "in the step where walking chat becomes real."
- **Typing on a phone:** "Make sure I can always see what I'm typing and still see an attack, everywhere you can type."
- **Steps 2 and 3:** "Do both, then stop and show me once [...] This is only for these two steps. After that, go back to showing me each one." Real screens in a real match. "Keep the old screens until I accept the new ones, and give me one simple way to switch between them." "Nothing waiting for an answer can get lost or run out without me being able to see it was there."
- **Staff tools on a phone:** "Everything I or my staff can do on a computer must also work on a phone." Designed now, built in step 7; an Admin button in step 2, staff only. "Nobody's rank or permissions change." "Don't edit Kohl's Admin's own code." "For anything Kohl's won't let us fix, tell me my choices and wait for my answer."
- "Nothing here is a yes to publish, or to upload anything except that one file."

## 2026-12-24 — The GUI approved with three fixes, bigger maps, the finished room and the badge crown

The Director, after reviewing commits b2bb04b and a8410c0.

- **GUI: "approved, with three fixes."** [Design](../superpowers/specs/2026-12-24-phone-first-gui-design.md#the-three-fixes).
  - "A Menu button and a Chat button should always be there" while walking. "Invite, Settings and Lobby must be reachable from that Menu without switching to Map."
  - "If I'm attacked with a menu or page open, I must still see it and be able to answer it."
  - "If it's in 'answer now', don't repeat it in the news line."
  - Yes to: the small map top left everywhere, the war room's six-button bar going away (with the first fix), the province menu at the bottom middle, the menu behind a button on computers too.
  - "This is not a yes to visiting provinces, the dungeon or capture."
  - "Build it in your steps and show me each one, on the smallest phone at the largest text first, then on a computer. Keep the old screens until I accept each step."
- **Bigger maps:** "Yes to steps 1 and 2 of your plan [...] done together with the fog edge test. Leave steps 3 to 5 until I want a big map. The Vale must look and play the same, just load faster."
- **Finished war room:** "It looks great." Fix the cut-off line on the boards and the spot near the ceiling; the boards must fit a full room and many realms. "Once both are fixed, yes to uploading WarRoomKit.glb, once. That yes is for this one file only." **Not used yet.**
- **Crown on the map:** "Only on the round badge above the rider, for Kings and Emperors. [...] No new model and no upload."
- **Order:** "Finished war room (and the crown on the badge), then the GUI, then the win screen, then fog." The win screen goes in GUI step 6.
- "Nothing here is a yes to publish, or to upload anything except that one file."

## 2026-12-24 — The ruler approved, the player limit, bigger maps, and one GUI for phones first

The Director, after reviewing commit 7265c9f: "it's good."

- **The ruler:** "approved." "Everyone wears the helm. You get the crown when you become King or Emperor, so everyone can see your rank." The crown on the map's rider: "Tell me what it would take [...] but don't do that yet." The upload: "one file, once, with both heads. This yes covers only that file." Done the same day; that yes is used up.
- **Bigger maps:** "I want room for 100 or more someday. Before fog of war is built, find a way past that limit that also works with fog, the weak-phone map and the corner map. Show me your plan and what it costs before you build it. Vale must look the same."
- **Player limit:** "every map allows 1 player for every 2 provinces, rounded down, and never more than 16 for now." "The settings should only offer what the map allows."
- **War room:** "build step 3, the finished room, in Blender and show me pictures. Uploading it needs its own yes. Don't start step 4 or the win screen until I approve the GUI design below."
- **One GUI for the whole game, designed for phones first:** propose only. "This replaces my earlier answer about only wanting the news line and the 'answer now' spot. Keep those two ideas in it." "I don't want to overhaul the GUI twice."
  - "Start with a small, cheap phone at the largest text size." "PC is the same layout with more room and keybinds."
  - "One system for the map, the war room, visiting provinces, the dungeon and the lobby."
  - "Walking and the map are two modes. Switching takes one tap each way, and you always know which one you're in."
  - "While walking, only the essentials are on screen: the small map, anything you need to answer now, one button for whatever you're next to, and a way back to the map. Tapping the small map makes it full screen with all the normal map buttons."
  - "Nothing covers anything else, and nothing sits where your thumbs go." "Keep as much of the map visible as you can."
  - "Every button, pop-up and color looks like one set." "Every button can be reached in order without a mouse or a tap, so controllers work later."
- **Fog of war** "stays approved, and starts after the war room and the bigger maps plan."
- **After Studio crashed:** find out if the last command caused it. "If it was the big map test, run it smaller from now on. Save your work to GitHub before any heavy test." "Don't upload the ruler again, use the one that's already on Roblox."
- "Nothing else here is a yes to upload or publish."

## 2026-12-24 — Any map, the ruler character, war room step 2, and fog approved

The Director, after reviewing commit 6d86082: "it's good."

- **Any map:** "More maps are coming." "Use the map picked for that match everywhere." "Prove it with a small test map that has a different shape, size and number of islands." "It's for testing only: players must never see it or be able to pick it." "From now on, everything you build or design must work on any map. Write down what a new map needs, so adding one later is mostly drawing it."
- **The ruler character:** "Players never use their own Roblox avatar in our 3D places. They walk around as their ruler, everywhere: the war room, the lobby, the dungeon and visiting provinces. This replaces 'my Roblox character' in the earlier designs." "Same art style and shapes as the ruler on the horse on the map, but full size." "It needs to stand and walk, run well with 16 on a weak phone, and show names above heads." "Build it so its look can be swapped later for skins, without rebuilding it." "Don't upload it yet."
- "Anything else in our 3D places that needs detail is made in Blender too."
- **War room:** "build step 2, the waiting room. Use a plain stand-in figure until I approve the character, not Roblox avatars. The map on the wall must work for any map."
- **Fog of war:** "the design is approved with your picks for all 8 questions." To be built after the war room. "Start with your edge test and show me before going on."
  - "Vassals see what their liege sees. One realm, one view."
  - "The win warning keeps the name and says where their land is." "If a map has only one island, the win warning names the region instead."
  - "After the match, the replay shows everything except gold, chats, votes and refused offers."
  - "News like a lord's land being taken back goes only to players who can see it."
  - "Betrayers, and allies riding to help, are seen only by players who have them in view."
  - "Your distances, small grey names, and things fading in at the edge over slightly dimmer land."
  - "The camera can only go where I can see. It goes farther as my view grows and eases back when it shrinks, never snapping. I can zoom out far enough to see everything I can see, plus a little fog around it. Clicking fog on the corner map takes me to the nearest place I can see. I can still jump to separate places I can see, like an ally's land."
  - "Your distances fit Vale. Make them scale with the size of each map's provinces."
  - "Allies stay unlimited. Watch in playtests whether they show too much."
- **GUI, saved for later:** "I only want the news line and the 'answer now' spot, not the full frame. It waits with the GUI polish until I say go, and the pop-up list still comes first."
- **Skins and currency, saved for later:** "players earn an in-game currency by playing, from tournaments and from the leaderboard, or buy it with Robux. They spend it on skins for their ruler. Skins might give a small bonus, but that's not decided, and it has to stay balanced."
- "I haven't tested the corner map, the weak-phone map or the test room yet, so don't mark them as accepted. I'll test in bulk with my friends."
- "Nothing here is a yes to upload or publish."

## 2026-12-24 — Armies accepted, the weak-phone map, the corner map, and two proposals

The Director, after reviewing the commit: "it's good."

- Armies: approved. "the armies are good, yeah."
- Missing land: "finish your first fix, the saved small copy for weak devices. No half-size map and no zoom limit." This replaces his zoom limit ruling, "so Recenter and the waiting room stay as they are." "Devices that can draw the whole map keep today's map and full zoom, unchanged." "Put it behind one simple switch, so I can go back to today's map without undoing other work."
- Corner map: "build it as drawn, bottom right on a computer and under Menu on a phone. Turn the tiny province names off. Clicking or tapping moves the camera there, and the outline shows what I'm looking at. Make it easy to move later."
- War room: "build step 1 only, the plain test room, and measure it. Then stop and show me."
- "PROPOSE ONLY, don't build": a GUI overhaul where "nothing should cover anything else" ("I may not use it"), and fog of war.
- Fog of war, "I want it to work this exact way":
  - "In the fog, all you see is the bare land: ground, mountains, trees, roads and sea." "No borders, no realm colors, no buildings, no rulers, no armies, no badges." "Those things are really unloaded, not just covered up." "Nothing is remembered." "The corner map works the same way."
  - "You always see your own land, plus about halfway into each province next to your border." "The edge blends softly." "Your ruler and your troops push the view out into the fog as they move, and it closes again behind them. They see the farthest. That includes a sent army, so it can scout." "Castles at level 3 and up let you see a little farther around them." "You also see everything your allies and vassals see."
  - "This changes today's rule that everyone can see every ruler, army and owner." "Players still need a fair warning when they're attacked, and a way to find people to make deals with." "The server must never send a player what the fog hides." "It must look good and run well on phones, on both versions of the map."
- "Nothing here is a yes to upload or publish."

## 2026-12-24 — Army fixes, and a new plan for the missing land

The Director, after checking the commit and its pictures: "The armies work, but they need these fixes before the war room starts."

- Size: "Scale soldiers, banners and rulers down together to about a fourth of their size now, or a little smaller." "A huge army should be about the size of the castle, and look like it could really march through it." "An army must never look bigger than the castle at any zoom." "Keep the soldier counts, banners and speeds the same."
- Betrayals and helping allies: "no, don't hide them. A ruler riding to betray their liege, or to help an ally, shows their army behind them like any other led army. They still pick their troops on arrival, so show the size group of all the troops they have ready when they set out. Never the exact number. I know this can give a betrayal away, and that's fine."
- Missing land, first "fix it now, before the war room". Then a change of plan: "Stop trying to make the whole 3D map show at once on weak phones." The old land and roads come back, and the new version is kept outside the game.
- A limit on zooming out: "It's the same for everyone." "Land must never disappear, even at the lowest graphics setting on a weak phone." "Let players zoom out as far as that allows. If the limit feels cramped, stop and show me before you go on." Recenter and the waiting room use the flat map.
- "SHOW ME FIRST, don't build yet: a small map in the corner." A flat view of the whole map, always on screen in a match; clicking moves the camera there; an outline shows the part in view.
- "Don't start the war room until I've seen these fixes. Nothing here is a yes to upload or publish."
- Two ideas saved on the roadmap: a ruler's army at rest where they visit, and alerts that never cover each other.

## 2026-12-24 — Armies approved; the war room and win screen approved

The Director:

- Sent armies: "The features are fine", and "as an overall approval, yes, they're fine. It's approved." The only thing to improve later is how the GUI looks.
- "The new speeds feel right: 25 led, 12.5 sent."
- The army look is "approved as it is: 5, 14, 21 and 36 soldiers, one banner per regiment. Don't change it."
- "Yes, everyone can see a led army behind its ruler, with its rough size. Never the exact number."
- "Yes, upload the army kit to Roblox: the 17 models in one file, once. This yes covers only that file."
- "Build the armies into the game now. Then measure 38 armies on the simulated phone and show me how it runs."
- War room and win screen: "Both designs are approved with these answers":
  - "Replay: both. One on the wall for everyone, plus Look closer for your own with pause and 2x."
  - "Play again: count the 50 seconds from when the replay starts."
  - "The map hangs on the wall with a real table under it."
  - "It's one room for the whole match. It's the waiting room before the match, and the same room everyone comes back to at the end. Build it as the waiting room first, then add the rankings, key moments and replay to that same room."
- "Start the room after the armies are in the game and I've seen them. Begin with the plain test room and measure loading and phone speed. Show me each step before the next. Uploading the room's models still needs its own yes."
- Interface polish goes on the roadmap for later, "Don't start it now."
- "The rest of the walk-around lobby still waits. Nothing here is a yes to publish."

## 2026-12-24 — Army speeds, the soldier models and the war room

The Director, after "a first playtest":

- "Change army speeds. This replaces choice 1C. If the ruler leads the army, it moves at the normal ruler speed (25). If the army is sent without its ruler, it moves at half that speed (12.5), going out and coming home. Sailing speed stays the same."
- Army models: start now in Blender, one group per size, "in columns along the road with banners, in the ruler's color. If the ruler leads, he rides at the front." "Upload nothing and put nothing in the game until I approve the look."
- A 3D waiting room with a war table on the wall, where the match also ends and replays: "PROPOSE, don't build." It changes the win screen design; "Keep my earlier answers, and list anything that no longer fits."
- "Sent armies are still not approved."

## 2026-12-24 — Sending during a battle, AGENTS.md and the win screen

The Director:

- AGENTS.md: "yes to both changes, with your exact wording": push checked work before reporting it, and any change to AGENTS.md needs his yes after he has seen the old and new text.
- "Sending an army while my ruler is in a battle: allow it, but still not from a ship. If I'm leading an attack, the army starts from where I set out."
- "The 50-troop minimum stays."
- Play again: "wait until the replay has had time to play once, 50 seconds at most, unless everyone still there has voted. Lobby works at any time."
- Ranking: "by realm, with vassals listed right under their ruler."
- End stats: "show everyone's troops, raised, defeated and lost. Gold, chats, votes and refused offers stay private."
- "My first name in the public docs is fine."
- "The Territories clip and screenshots only show which systems I want and how they work. The look should be our own game's."
- "Sent armies are still not approved." The win screen answers "settle the design choices, but don't start building it yet."

## 2026-12-24 — After the review: docs fixes only

The Director:

- AGENTS.md: "don't change it yet." He sees the old and new wording first.
- "The win screen picture says "Earl". Use only our real ranks."
- "Don't build or change any game code. I'm not approving sent armies or the win screen yet."

## 2026-12-24 — Push to GitHub before reporting

The Director, after sent armies and the win screen proposal were reported to him but not pushed:

- "From now on, push finished work and proposals to GitHub before you report them to me, so they can be reviewed." This replaces waiting for him to discuss it, report good results or move on.
- "I'm not approving or answering anything until it is" on GitHub.
- "This is not a yes to publish to Roblox."
- "Don't commit the Territories clip or screenshots, or anything with other players' names."

## 2026-12-24 — Marching armies Part 1 approved; win screen asked for

The Director:

- "Yes to all recommended for Part 1: 1A, 1B, 1C and 1D." The bonus counts only where capture is possible; one sent army plus yourself; armies march at 15 map units a second; riding vassals bring no troops.
- "Yes to your answers for clashes 3, 4 and 5. For 5, armies can attack without their ruler. Defending still needs the ruler there." This replaces the "be there to fight" ruling of 2026-12-15 for attacks only.
- "For step 2 later: armies should march in columns along the road with banners [...] not in a clump. Show me the soldier model before uploading anything."
- "Parts 2, 3 and 4 are not approved yet. Before Part 3, look at execution again: it costs a captor with no AI lords almost nothing, and with no council they get all the land. Show me when a captor would choose ransom instead."
- Build step 1 only.
- A new win screen with a replay, ranks and key moments: propose, don't build. "The whole replay can be watched, and nobody is sent away before it ends."
- The walk-around lobby idea goes on the roadmap under Later. Remind him when marching armies, capture and succession, and the win screen are finished.

## 2026-12-24 — Marching armies, capture and succession: the Director's rules for the design

Design only: "Design only, don't build yet." He approves and builds the parts one at a time. The full rules and the open choices are in the [design](../superpowers/specs/2026-12-24-armies-capture-succession-design.md). His rules:

- **Armies** march visibly along the roads, with bigger models for bigger armies, and can attack without their ruler. A ruler who fights in an attack gives +10%, each vassal ruler who joins about +1%. Everything else that needs the ruler there still does.
- **Capture:** rulers on the losing side can be captured, more likely the worse they were outnumbered. When a player's Capital is taken the winner picks Vassalize (the default, today's rule) or Capture. Ransom is any mix of provinces, gold and troops. At most 5 minutes. The captor earns a little extra gold.
- **Execution:** with a Capital the player carries on as their heir under a succession law. Without one, all land goes to the strongest council member, or to the victor if there is no council, and the player restarts as a landless Lord serving the captor with about 300 troops.
- **Dungeon** last. "Nobody is ever out of the match."

## 2026-12-20 — Sound votes: the winners, ties settled by the Director's own vote

Three voters: the Director and two testers. Seventeen rows had a winner, ten were tied one vote each, none was won by "None of these", every row had votes. Hooves won outright (Hooves Tapping 5), so riding out has a sound. On the ties the Director said: "Use my votes". Tied rows and his picks: war music Empire At War; war horn Big Deep Horn Swell; war drum Bass Drum Various Hits 1; battle lost Showdown At The Docks 18; betrayal Brooding Skies; ship Wood Strain Creaking; coins Coin Throws 3; seal Stamp Big Impact 2; wind Desert Wind Light Gusts 1; birds Rural Daytime Birds 1.

## 2026-12-20 — A and B left out; a third focus option

The Director:

- "Leave A and B out for now. We'll revisit B after playtesting D, E and C in a 6-AI match."
- "Small add: a third focus option on the lord's land, 'Their choice', to return them to their own judgement."

## 2026-12-20 — Take-back: build it; three small AI changes unpaused

The Director:

- "Build the take-back with all three: announce it to everyone, no take-backs during your own battle, allowed during the lord's warning."
- "Unpause D, E and C. F: skip". D: lords report to their liege. E: tell a lord what to favour (Build or Arm). C: AI rulers speak. F (lords ask for gold) is not built.
- "For A and B, run the simulation and show me the effect before building either." A: AI rulers sail to empty land. B: AI rulers fight each other. Neither is approved.
- "After it's built, add the take-back to my next playtest checklist."

## 2026-12-20 — A lord's province can be taken back for a price

The Director, after the [AI review](../superpowers/specs/2026-12-20-ai-parity-review.md):

- Approved: "Take back a lord's province for a price, with the appoint screen and the lord's province clearly showing that it's possible and what it costs."
- "The lord's troops come back to me, up to my army limit."
- "It shares the 3-minute wait with buying land."
- "Measure the balance (including the returning troops) and show me before building."
- Asked for small, limited proposals where AI felt lacking (AI rulers never sail, never start anything, lords feel passive), each marked as a new AI feature "so I can choose what to unpause". None is approved yet.

## 2026-12-20 — Tally stays private; hooves go to the vote

The Director:

- "Keep the tally private to me."
- "Hooves: leave the foley taps on the board and let the testers vote. If 'None of these' wins, the ruler riding out stays silent for now. Later we may look for a CC0 horse sound to upload; I'll decide then."

## 2026-12-20 — Sound board goes into the published game for testers

The Director:

- "Move the sound board into the published game so my playtesters and I can vote on sounds faster."
- "only me and my playtesters, through the same tester gate as ;fillmap ... never ordinary players. Sounds from the board play only for the person using it."
- "add a Submit button that saves each tester's picks (I approve writing this to saved data). Keep the picks box too, as a backup."
- The tally shows, for each row, the votes per option and who voted. Skipped rows and "None of these" are not errors.
- "remove the board once the sounds are built."

## 2026-12-20 — Sound design: events, music and groups approved; sources changed

The Director:

- "Approved: the event list, the music plan, the volume groups and the phone rules. Great audit."
- "No ElevenLabs for now (maybe later for a tutorial)."
- "Use the licensed Creator Store libraries (APM, Pro Sound Effects) for the big moments too: horns, drums, victory, title, betrayal, battle and ambience. Keep code-made sounds only for small interface clicks and chimes."
- "build me a sound board in Studio: 2 or 3 library options for each key event and each music state, labeled, that I can play and pick from. I'll choose, then you build."
- "Volume settings: yes, remember them between visits."

## 2026-12-20 — Kohl's Admin's VIP offer is off

The Director: "Turn it off fully: set vip and addToCharts off in Kohl's settings file (chatCommandsNotification too, so nothing about VIP shows on join). I'm OK giving up the purchase share."

## 2026-12-20 — Loading screen approved; build the rest

The Director:

- "The loading screen looks great, approved. Build the rest (server moves, Play again, match start, failure cases)."
- Kohl's Admin's pop-ups: say who sees them; if players do, propose a fix and ask before touching Kohl's settings.
- "Later, after publishing: when you have the real load numbers, investigate what takes the 13 seconds."

## 2026-12-20 — Build the loading screen

The Director:

- "Crest approved, build the loading screen."
- The glow's stepped rings should become a smoother fade, "if it's easy".
- He wants "a short recording of the animation running, on computer and phone sizes, including several tip changes."

## 2026-12-20 — Crest approved; build the crest first

The Director:

- "The crest looks right, approved."
- A stray copy of the tip text in the mockup must go, and must not be possible in the real build.
- "Then start building with the crest in Studio first, and show me it on computer and phone sizes before the rest."

## 2026-12-20 — Transitions: approved, with the crest redrawn

The Director:

- "Approved: the nine transitions, the timing (1.5 s minimum, 20 s safety limit, measured on real loads before you fix the numbers) and all 22 tips."
- The logo must not sit on its own square tile: "the crest sitting directly on the background, the ring fitted around the shield, and a soft glow so it blends into the scene."
- "Rebuild the crest from UI shapes so it stays sharp and needs no upload."
- "Update the mockup and show me before building."

## 2026-12-20 — Landless betrayal, the timer, and the fill tool

The Director:

- "Landless vassals: no betrayal, keep it as you built it."
- The first attack must respect alliances and peace deals and never hit the liege's own vassals or allies. (It already did; tested.)
- "Pause the 30-second timer while the 'What are you playing on?' card is open, and start it when that closes."
- "Yes, build the tester tool that fills the map, admin-only."

## 2026-12-20 — The 9% reading confirmed; build the landless join

The Director: "Yes: no 9% on defense, and AI lords unchanged is fine." He then asked for joining with no free land to be built, with a test of betraying and then swearing to a new liege.

## 2026-12-20 — Landless vassals and vassal defence

The Director:

- **A vassal with no land** attacks from their liege's borders until they own one province. The liege can also give them land. The 30-second auto-pick and waiting when only AI holds land are approved.
- **A vassal defends their own land like an independent ruler with the same Capital level.** Their Capital counts. His sentence about the extra 9% was cut off; the agent read it as "does not count", which is what "like an independent ruler" means, and built that. This replaces his earlier wording the same day ("their 9% and their Capital").

## 2026-12-20 — Report reasons, lieges, and joining with no land

The Director:

- **Report and warning reasons.** If the author is in the server, filter again as them, as before. If they have left, show the text that was filtered when it was submitted. If none was saved, withhold it. Never filter with the reader standing in as the author. He accepts that real censoring can only be checked on the published game, first thing after publishing.
- **AI rulers' home defenders stay at 225.**
- **Changing lieges.** Betrayal stays the only way out of serving a liege. There is no "break free" action. A vassal can't swear to someone else while still serving.
- **Joining when no land is free.** The player picks a ruler to serve from a list. The list starts on the ruler with the fewest vassals.
- **Order of work:** the reason fix, then these two rule changes, then the vassal-defence change (measured first), then the stale open checks.

## 2026-12-20 — Five rulings after the docs overhaul

The Director ruled on the five open points:

1. **Changing lieges.** A vassal must break free of, or betray, their current liege before serving another. Swearing to a new liege while still serving one is no longer allowed. Not built yet.
2. **A vassal defending their own land** fights with their own bonuses (their 9% and their own Capital), not the top ruler's. Not built yet.
3. **AI rulers' home defenders.** He asked whether 225 was on purpose; if not, use the approved 250. It was on purpose: with counterattacks added, 250 pushed wins below the approved table, and 225 restored it ([recheck](../superpowers/specs/2026-12-16-ai-rulers-on-the-map-design.md)). 225 stays unless he says otherwise.
4. **Staff joins** include moderators.
5. **The report-reason filter defect** (staff can't read a reason after its author leaves) is built next, before anything else. Nothing is published until it passes. He wants a proposal first.

Also: **a player who joins when no land is free becomes a vassal**, instead of getting nothing. Whose vassal is not yet decided. Not built yet. The stale-looking open checks are to be re-tested and closed where they pass.

## 2026-12-20 — Documentation overhaul

The Director approved a rebuild of the docs: one page of current rules ([DESIGN.md](../DESIGN.md)), a status page rewritten after every task, and everything older archived word for word. His rulings: long-term systems that were never built (dynasties, succession, religion, traits, schemes, other ways to win) are "future, not scheduled", not dropped. A few compressed screenshots are committed for features he accepts; all other evidence stays on his PC. Cursor is no longer used. The agent's rules name exactly what needs his approval, with publishing to Roblox and uploading assets first among them.

## 2026-12-17 — Staff get into any server

The Director: staff must reach any server whatever the other players, and a full server may remove someone to make room. This replaces the 2026-12-16 call that staff follow a match's door rules. The agent removes someone only at Roblox's own limit; a match above its own player limit just takes the staff member as one more.

## 2026-12-16 — Lobby approved

The Director approved the [lobby design](../superpowers/specs/2026-12-16-lobby-design.md), including how timed matches end. One Roblox place holds the lobby and the matches, the host picks the settings, and timed matches take less land to win near the end. "No limit" stays a choice, so nobody is forced into a timer. This settles the match length question below. AI rulers can't win a match.

## 2026-12-16 — Roads first, seasons later

The Director put off day, night and seasons: nice to have, but too much for the map to account for now. The roads come first and must stay clear on every future map. The GUI's look can stay as it is beside the 3D map.

## 2026-12-16 — Players start apart

The Director chose to start players away from each other when there is room, as AI rulers already did. Side by side, neither could build a Capital all match. Starts stay random otherwise.

## 2026-12-16 — Towns and castles on the map

The Director approved the [towns and castles design](../superpowers/specs/2026-12-16-towns-and-castles-design.md): Farms, Towns, Castles and Capitals stand on the 3D map as Blender models that show their real level, holder, damage and ruins. Look only; no rule changes. The Director approved the models and their upload the same day.

## 2026-12-16 — Riders on the map

The Director approved the [riders design](../superpowers/specs/2026-12-16-riders-design.md): every ruler is a medieval rider in their map color, not their Roblox avatar, and sails in a ship on every sea trip. Look only; no rule changes.

## 2026-12-16 — Bannerlord is the goal for the 3D map

The Director wants the 3D map to behave and look as close to Mount & Blade II: Bannerlord's campaign map as possible, and liked the first preview. This covers the map's look and behavior only; travel, battles and every other rule stay as built, so riders can't be chased in the open. Step 1 of the [design](../superpowers/specs/2026-12-16-3d-map-design.md) has the go-ahead.

The Director also approved the Blender scenery models and their upload to the group, and wants everything built with the finished game in mind, so nothing is reworked at release.

## 2026-12-16 — No attack marks on the map

The Director removed the green "+" on provinces you can attack: players work that out by clicking around, and the province menu already shows it.

## 2026-12-16 — Chat names show territory color and highest status

Director direction: a speaker's title takes their territory's color and the highest status wins, like Discord roles. This replaces the earlier tag rule (Liege/Subject, then Ally, and title only in Council and Allies chats). In the admin Logs a staff member's name takes their staff rank's color and everyone else's is white.

## 2026-12-16 — The council stays automatic

Offered the choice of rulers picking their council, the Director kept it automatic, the strongest connected player vassals with land, and asked for it to be explained better in the Realm tab. Button color now means what you can do from where you are: gold works, dark doesn't.

## 2026-12-16 — AI stays where it is; players are the game

The Director turned down [deals with AI rulers](../superpowers/specs/2026-12-16-ai-deals-design.md) and paused new AI features. The game is about players dealing with players; AI only fills gaps where players aren't present, and must never become the main element or slow the game down. Today's AI lords and AI rulers stay as built, with fixes only. This also pauses lords switching sides, AI attacking first and random AI events. The order now is: finish polishing the GUI, then move the map toward a 3D one in the style of Bannerlord. People in castles and farms are a later idea for that 3D world. Each 3D step still needs its own approval.

## 2026-12-16 — Be there to recruit and build

The Director asked for, then approved, the [design](../superpowers/specs/2026-12-16-be-there-to-act-design.md): what happens in a province needs its ruler there, so leaving the front is a choice with a risk. It supersedes "build, recruit and appoint lords from anywhere" in the ruler travel design, and the Town recruit prices 9.8 to 9 become 9 to 5.

## 2026-12-16 — Alliances matter

The Director approved the [design](../superpowers/specs/2026-12-16-alliances-design.md): allies are at peace, breaking a deal takes a minute, and one ally on each side can ride to a battle and fight in it. Built in three steps: peace, helping defend, helping attack. This supersedes "breaking has no delay" and "no military help" in Diplomacy V0.1.

## 2026-12-16 — No time limit on matches until there is a lobby

The Director turned down a [match ending design](../superpowers/specs/2026-12-16-match-ending-design.md) built around 30 minutes, because it limits players. Once the lobby exists, players choose the length there, such as 30 minutes or an hour. This supersedes the fixed 30-minute maximum in Game Design.

## 2026-12-16 — Observer moves into the admin panel

The Director removed the observer screen and moved all it did into the admin Logs, turned on with a command. Messages shows ordinary chats only. Turning observer off replaces the mute button. This supersedes the separate observer transcript (2026-10-09).

## 2026-12-16 — Regions sit beside the ranks

The Director approved the [design](../superpowers/specs/2026-12-16-regions-design.md). Named groups of land pay 5 gold a minute when held whole and later give names; Duke, King and Emperor don't change. This settles whether territorial titles replace the ranks. Bigger islands pay nothing extra.

## 2026-12-16 — Councils get a say, and land can be bought

The Director approved the [design](../superpowers/specs/2026-12-16-councils-and-buying-land-design.md). A ruler with less than 1.5 times their strongest player vassal's strength shares power: vassals attack and make treaties freely, and buying a vassal's land needs a council vote. Wars and the ruler's own treaties are not voted on. Vassals may see which state applies, never the scores. Land given to a vassal can be bought back, which supersedes "can't be taken back" (2026-12-15).

## 2026-12-16 — AI rulers start on the map

The Director approved the [design](../superpowers/specs/2026-12-16-ai-rulers-on-the-map-design.md): three AI rulers in every match who never attack first, make no deals and serve nobody for now, and don't stop a player from placing a Capital. They are built in two steps: on the map, then fighting back.

## 2026-12-16 — Beaten players keep their land and serve the winner

The Director chose that a beaten player keeps their land, and approved the [design](../superpowers/specs/2026-12-16-beaten-players-design.md): player vassals of a beaten ruler go free, beaten rulers can always attack outside the realm, and they can't break free for 5 minutes. This supersedes Capital elimination, personal surrender and spectating (2026-10-14). "Subordinate trees stay attached" still holds for rulers who join a realm by choice.

## 2026-12-16 — AI lords can break away

The Director chose that a disloyal AI lord breaks away and keeps their land, rather than switching sides or attacking, and approved the [design](../superpowers/specs/2026-12-16-lord-loyalty-design.md). Loyalty is built first, then leaving. This supersedes "always loyal" in the first AI lord version.

## 2026-12-15 — Ruler travel and garrisons approved

The Director approved the [design](../superpowers/specs/2026-12-15-ruler-travel-design.md): the whole army travels with its ruler, a ruler leads one battle at a time, and every owned province has at least 100 defenders. It is built in three steps: travel, garrisons, then presence. This settles the garrison size and authorization left open below.

## 2026-12-15 — Balance is part of building

The Director ruled that balance must be considered whenever something is implemented, because features have repeatedly needed rebalancing afterward. Changes that affect troops, gold, land or speed are measured against the current game before they are called finished. First use: starting troops went from 500 to 350, which supersedes the earlier approved 500. [Evidence](../archive/2026-12/PROGRESS.md).

## 2026-12-15 — Vassals defend their own land

The Director ruled that player vassals can send their own troops when their own land is attacked, so AI lords are not better defenders than real players. This will replace the rule that only the two war rulers commit troops. Built the same day. [Design](../superpowers/specs/2026-12-15-ai-rulers-design.md).

## 2026-12-15 — Ruler location matters

The Director ruled that where a ruler is on the future campaign map affects the game, rather than being only visual. The Director then ruled that a ruler must be present to fight a battle, because a medieval ruler could not command remotely. This replaced a same-day answer allowing remote command without a bonus. If land is attacked while its ruler is away, its garrison defends. Garrison size and strength are undecided, and implementation is not authorized. [Roadmap](../archive/2026-12/ROADMAP.md).

## 2026-12-15 — Build for what comes later

The Director wants features built so later ones (AI betrayal, lobby, 3D world) fit without reworking earlier systems. Design proposals must say how they affect those plans. This does not authorize building the later features early.

## 2026-12-15 — Agent chooses save points

The Director does not want to manage commits. The agent may commit and push to `main` at sensible points, under the conditions in [Repository Guidelines](../archive/2026-12/AGENTS.md#permission-and-handoff). Roblox publication, force-push and history rewrites are not included.

## 2026-12-15 — AI vassals are worth about one third

The Director named AI rulers as the next major feature and wants an AI vassal to benefit its liege about one third as much as a player vassal, to keep players courting real players. The Director then ruled that land held by AI vassals counts one third toward victory and land totals. Design only. [Plan](../archive/2026-12/POLITICAL_EXPANSION_PLAN.md#7-ai-rulers-and-quiet-server-events).

## 2026-12-15 — Report player filter

The Director asked for a report filter between players in this server and the whole player list. Agent default, told to the Director: This server shows first.

## New server command — 2026-12-15

The Director asked for an admin command that makes a new server and teleports the admin to it, then approved bringing named players along. Named players are moved without being asked; one bad name moves nobody. Agent defaults: the same GameTester gate as the other debug commands, the person who typed it moves, and the server is a Roblox reserved server, since Roblox cannot create an empty public server on request. [Scope](../archive/2026-12/ADMIN_PERMISSIONS.md#new-server-command--2026-12-15).

## 2026-12-15 — Tester restart without a vote

The Director asked for a debug restart because there is no lobby yet. GameTesters can restart the match at any time with `;restartmap`. Ordinary players still use the approved half-of-players vote after a match ends.

## 2026-12-15 — Studio-only test chat

The Director approved a test chat between Studio's fake players, because Roblox does not let them chat. It is the one exception to "no player text in Communications remotes". The server requires Studio and negative UserIds for the sender and every recipient; real accounts always use TextChatService.

## 2026-12-15 — More solid admin windows

The Director approved changing the saved admin look so admin and report windows are less see-through. The default Kohl `Transparency` is now 0.04. This supersedes only that field of the 2026-10-21 preset; all other preset values and the original preset file are kept.

## Political/AI expansion direction — 2026-10-15

Record Director directions and approval boundaries in the [single political expansion plan](../archive/2026-12/POLITICAL_EXPANSION_PLAN.md). Forced-vassalage defeat replaces elimination in future intent; grants, compensated acquisition, automatic 1.5× government transitions and personal allowances need the plan's unresolved lifecycle/approval rules before implementation. AI delegation must precede domain penalties. Existing authority, council seat powers (none), title progression and current gameplay remain unchanged. Proposed valuation, rounding, penalties, direct-subject government comparison and AI appointment/events are not blanket-approved. Documentation only; no new implementation acceptance.

## Building purchase-price revision — 2026-10-14

Director-approved: Farm/Town/Castle individual transitions10/15/20/30/40 Gold (115 total each); Capital15/25/35/45/60 (180 total). Repair remains exact half-current-level price, including fractional Gold. Earlier dated purchase-price approvals/recommendations and their verification amounts are superseded; preserve historical evidence. Effects, income, recruitment prices/capacity, support, placement/relocation, damage and elimination rules stay intact. This approves new initial pricing, not tested balance or Director acceptance of implementation. [Current tables/evidence](../archive/2026-12/BUILDINGS_BALANCE_PROPOSAL.md#purchase-price-revision--2026-10-14).

## Final building stage — 2026-10-14

Director-approved Capital effects/prices, match-long foreign-border/naval-landing placement restriction, independent40–60% capture damage, exact half-price Repair, Capital elimination/personal surrender and restart clearing are implemented. Server Building/Economy/Military/Title/Territory/Hierarchy retain ownership; existing Build drawer owns presentation. Existing chat eligibility refresh is reused; no communications code change. Domination waits for ordered due captures; defeated troops have an explicit retired ledger. [Authoritative current rules/evidence and limitations](../archive/2026-12/BUILDINGS_BALANCE_PROPOSAL.md#final-building-stage--capital-damagerepair-and-elimination--2026-10-14). Agent checks do not imply Director acceptance. Prior speculative relocation/damage-count/whole-Gold-repair/elimination suggestions are superseded.


## Towns and Castles — 2026-10-14

Director-approved stage two:500 starting troops/base personal cap; additive personal Town capacity and selected-province exact10-troop prices; retained over-cap troops; Castle exclusive available-reserve backing, linear partial strength and no backing casualties. Implemented through existing Building/Economy/Military authority and contextual Build drawer; Farms retained. Shared restart clears buildings; transfer/disconnect retains levels. Capital/damage/Repair/elimination remain later work. [Rules, changed files, actual checks and limitations](../archive/2026-12/BUILDINGS_BALANCE_PROPOSAL.md#stage-two--towns-and-castles-implemented--2026-10-14). Agent verification is not Director acceptance; synthetic actors are not real multiplayer. No commit, push or publication.


## 2026-10-14 — Approved Town pricing and additive personal army cap

Director approved500 starting/base-cap Troops, each functioning personal Town contributing100/250/450/700/1000,10-Troop batches at10 or local9.8/9.6/9.4/9.2/9 Gold and exact fractional prices. All living troops count once, including reservations/support; capacity grants no troops or authority. Supersede100-Troop batches,1000 start and local recruitment-rate windows; prior dated proposals are historical. Retaining over-cap troops and accepting conserved betrayal transfer overflow are recommendations, not approved lifecycle rules; damaged-Town behavior remains open. [Current plan](../archive/2026-12/BUILDINGS_BALANCE_PROPOSAL.md); [stats](../archive/2026-12/BUILDINGS_REFERENCE_STATS.md). No gameplay/UI implementation.

## 2026-10-14 — Latest building/stat-sheet ruling supersedes earlier tuning

Director approved Farm totals2/5/9/14/20 and rank bonuses on base+Farm, retained100-start/5-base and personal Capital progression. Castle25% unsupported baseline/3×unmodified support requirement is approved; fixed point table and local whole-batch Town prices remain recommended. Supersede earlier percentage Castle, global strongest-Town and Farm tables (including prior25 maximum); no price approval implied. Capital defense/garrison combat applicability, standing support, local capacity, repair and elimination/reconnect remain unresolved. [Plan](../archive/2026-12/BUILDINGS_BALANCE_PROPOSAL.md); [reference assumptions](../archive/2026-12/BUILDINGS_REFERENCE_STATS.md). Prior dated rulings retain provenance; this is future design, not implementation/balance acceptance.

## 2026-10-14 — Buildings future direction, not implementation

Director approved future starting Gold100/base personal income5, four five-level buildings, personal-only Capital totals (defense15%, combat15%, Prestige10%), Capital-capture personal surrender and 40–60% captured-building Repair with preserved levels/50% cost. This supersedes the prior proposed200/15 economy, replacement Capital3 bonus and Capital4 construction discount. Prices, strength applicability, repair count/basis/effect suspension, slots/Town and elimination lifecycle remain unresolved recommendations. [Approved versus proposed rules](../archive/2026-12/BUILDINGS_BALANCE_PROPOSAL.md). No gameplay/UI implementation or balance acceptance.

## 2026-10-13 — Approved coastal transport lifecycle

Director authorized the16-ID coastal reshape, personally owned coastal departures, straight geometry-validated travel, locked launch and arrival-only defender window, and cosmetic conquest fronts. Director explicitly approved cancellation/refund during travel after departure ownership, stale target/domain or loss of both permission/autonomy. Accepted battles keep existing lifecycle. [Rules/evidence](../archive/2026-12/CONQUEST_VICTORY.md#vale-coastlands-naval-transport-and-conquest-fronts--2026-10-13); not Director implementation acceptance.


## 2026-10-13 — Approved vassalage strength rules

Director approved immediate-parent9% +1%/direct subject and own-personal-defense2%/direct subject, multiplicative, uncapped, measured at mechanical resolution. Actual combat actors matter, including nested betrayal defender; no inherited root army bonus, troop scaling or political authority change. [Authoritative rule](../archive/2026-12/GAME_DESIGN.md#approved-vassalage-combat-modifiers--2026-10-13); [verification](../archive/2026-12/OPENFRONT_PLAYABILITY_REVIEW.md#vassalage-combat-bonuses--2026-10-13).


## 2026-10-11 — Recoverable strategy command policy

The scoped admin audit authorizes disabling irrelevant commands and adding debug tools for implemented systems, without gameplay redesign or expanded access. Use explicit audited names in AdminCommandPolicy and project Registry overrides; retain initialized dependencies, vendor source, original definitions and pre-edit Studio Config. Kohl creator/admin fast paths require a scoped Auth admission denial as well as harmless replacement handlers. Retain mixed-use tools pending evidence; new/renamed auto-update commands require re-audit rather than blanket disabling.

InspectRealm and CheckLedgers are read-only AdminBridge observability; SeedBattle uses existing Military debug RNG and respects match-end freeze. No arbitrary new mutation API, client authority, force-winner or restart override. Existing AdminConfig and creator presentation permissions remain authoritative. Coverage, classifications and limitations: [ADMIN_PERMISSIONS.md](../archive/2026-12/ADMIN_PERMISSIONS.md). This records implementation decisions, not Director acceptance.

## 2026-10-10 — Director-authorized retirement of redundant primary GUI

The explicit GUI redundancy request supersedes the previous milestone's temporary retention of full Territory/Diplomacy/Military navigation. Map is primary; Realm, Titles, Economy, Messages and Players remain global destinations. Recruitment, commitment and battle reuse MilitaryController inside a contextual shell. Incoming cards and notices remain available; duplicate ruler/outbound-action lists and templates leave active GUI. Twenty retired assets are retained under ServerStorage recovery. This changes presentation only.

Selection lives in PresentationState.SelectedTerritoryId independently of any panel. ContextTransitions uses CanvasGroup and a dedicated UIScale; logical dismissal clears interaction/map blocking immediately while cosmetic close finishes. Generation tokens prevent stale tween completion. Empty selection dismisses territory context without closing intentionally opened global views. Existing GAME UI PanelOpacity, AnimationsEnabled and AnimationSpeed apply; no redundant settings or authoritative delay. Verification and Studio asset contract: [GUI_REDUNDANCY_CLEANUP.md](../archive/2026-12/GUI_REDUNDANCY_CLEANUP.md). Agent verification remains separate from Director acceptance.

## 2026-10-10 — Director-authorized contextual map interaction and attention markers

The explicit request authorizes map selection → a centralized client resolver → a radial first layer → existing workflows. Full navigation and existing incoming-offer/toast notifications remain available. Buildings, additional maps, battle fronts and gameplay redesign are excluded. A small viewport uses a compact action list. Context and attention queues are presentation mirrors, never political or military authority.

War review must precede the existing DeclareWar intent. Initial troop entry then goes through MilitaryController's existing SetCommit path; Ready/Lock and the accepted commitment clocks remain intact. Cancel before declaration returns to map actions. There is no new player cancellation API for an already declared war. Alliance alone still permits war; NAP blocks it. Direct still uses authoritative personal-border contacts; Council/Allies use their separate existing contexts, and targeted Diplomatic routing respects sender reach.

Ruler attention anchors use personal holdings: authored adjacency to the local greater realm first, then centroid distance and stable territory ID. War/results use the actual target. Native successful ordinary Communications receipts trigger message attention; observer receipts do not. Acknowledgement, request/war snapshots, expiry and ruler removal drive cleanup. This authorization does not imply Director acceptance or Roblox publication. Verification is recorded in `AI/CONTEXTUAL_MAP_INTERACTION.md`.

Substantial architectural decisions belong in this file. Do not silently reverse them later. If a decision changes, record the new decision and why the previous one was replaced.

## Development workflow

- **Cursor Local Agent on This PC.** Local agent work runs on this machine, not a remote cloud agent, unless a later decision says otherwise.
- **Studio tooling.** MCP was historically used; establish availability each session. See [Architecture coverage](../archive/2026-12/ARCHITECTURE.md#repository--studio-coverage).
- **Script Sync.** Version-controlled Luau lives on disk and stays in sync with Studio through Script Sync. `.luau` files are the source of truth for scripts.
- **Empty sync folders.** Placeholder policy and mapping are in [AGENTS.md](../archive/2026-12/AGENTS.md#architecture-and-boundaries); do not put gameplay in placeholders.
- **Git / GitHub.** Use Git for history and rollback. The project’s **private GitHub** repository (`origin`) is an active part of the development workflow.
- **Working and verification policy.** Canonical rules and context routing: [AGENTS.md](../archive/2026-12/AGENTS.md#verification-and-acceptance). Scenario status/evidence lives in AI/PLAYTEST_BACKLOG.md; dated acceptance stays in Progress.
- **Product-development milestones (direction, not a feature-count claim).** V0.1–V0.4: build and integrate core systems; prototype may be visually rough. **Ugly is acceptable. Confusing is not.** Around **V0.5:** first serious playtesting (real players; multiplayer/emergent bugs, pacing, balance, UX friction); compare reports to `AI/PLAYTEST_BACKLOG.md`. V0.5–V0.9: iterate from playtest feedback. **V1.0:** release target with substantially stronger onboarding/polish/tutorial. Distinct from the **first real published playtest** definition below (published server, one map, ~30-minute coherent match). V0.5 is the intended serious-playtest **stage**, not a claim that half of all features exist. Pacing: **the timer should pressure indecision, not punish normal thinking.**
- **Player communications / chat (PRE-V0.5 REQUIRED — IMPLEMENTED — PARTIALLY AGENT-VERIFIED — NOT DIRECTOR-ACCEPTED).** Recommendation B implementation was authorized 2026-10-09. Diplomatic uses sender-relative root graph distance ≤ 2; Council includes ruler/direct subjects; Allies is per Alliance; Direct uses current personal-territory borders, relationship-independent. Native delivery/privacy remains authoritative. See `AI/COMMUNICATIONS_IMPLEMENTATION.md`; production peer filtering/privacy verification remains outstanding.

## Product direction

- This project is a **GUI-first multiplayer feudal grand-strategy and political RPG** for Roblox. Play is interface-driven (2D political map), not a traditional explorable 3D world, unless directors later change that.
- **Match:** approximately **30 minutes**, approximately **50 players**, one shared political world. History is **fictional and player-created** each match. Not a historical timeline and not a clone of another game’s exact mechanics.
- **Subordination is gameplay, not elimination.** Being conquered or becoming a subject does not automatically remove a player from the match. Powerful subordinate play must remain viable.
- Previous **single-player-oriented** development assumptions are **superseded**. **Political Hierarchy V0.1 is accepted / complete** (human Lords, voluntary vassalage). **Territory / Map Foundation V0.1 is accepted / complete.** **Title Progression V0.1 is accepted / complete.** **Diplomacy V0.1 is accepted / complete.** **Warfare / Conquest V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (V0.1 only; not a complete military simulation). **Economy / Resources V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (V0.1 Gold foundation only; not a complete economy). **Military / Armies V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1 scope; deferred MIL-MP overlay cases remain). Currently approved core play treats the human as their match ruler; do not implement aging, family simulation, generational succession, or natural character death. Further hierarchy features still require director authorization.
- Victory conditions remain **conceptual** (final victory math is deferred). The **first real published playtest** still requires a coherent match that can reach a conclusion with a determinable winner; how that winner is decided for that playtest is **not yet specified** (do not invent a victory formula here).
- **First real playtest (Director definition).** Studio Play Solo, Local Server synthetic clients, MCP sessions, isolated regressions, and Director acceptance checks are **development verification**, not the first real playtest. The first real playtest is a **published Roblox server**, Director + friends / actual human players joining normally, **one completed map**, GUI sufficiently polished and intentionally laid out, core backend systems implemented and integrated, a coherent playable match loop of about **30 minutes** from beginning through conclusion, with a winner that can actually be determined. Multiple maps are **not** required for that playtest. A simple single published map/server is allowed. The build should feel like a playable game, not a stack of debug prototypes.
- **Public product match entry (future — not current work).** Before a normal public product: lobby/hub or menu, world/map selection as appropriate, join/queue, matchmaking/queue population, enter the selected match, start when conditions are met. Not required for Military / Armies V0.1. Do not implement lobby, queue, matchmaking, world selector, or multi-map server browser unless later authorized.
- **Terminology:** **territory** = land / province / map holding. **Title** = political rank/progression (Lord, Duke, King, Emperor). Do not interchange these terms.
- **Pre-playtest usability (locked, not current implementation).** Required before the first published playtest; do not implement unless the Director authorizes: (1) **player/map orientation** — a player must never have to guess where they are on the political map (restrained own-land identification, clear ruler↔realm-color relationship, TerritoryInfo holder/owner, convenient center-on / show-my-realm or equivalent, likely temporary own-realm emphasis; greater-realm viz should eventually distinguish personally held vs subject-held land while keeping the whole realm readable; **no keybind assigned yet**); (2) **admin copy/reuse UX** — when admin/debug UI shows identifiers an administrator may reuse (war IDs, request IDs, ruler IDs, territory IDs, etc.), provide convenient in-game copy/reuse when practical; command bar remains; do not build a polished admin dashboard now; (3) **player-relevant information** (implemented for Warfare GUI; standing for future systems); (4) coherent GUI layout and major-interaction clarity. Treat these as **required usability**, not optional decoration. Do not implement them while baseline systems are still being completed unless authorized.

## Political hierarchy (V0.1 — specified and implemented as a limited prototype)

- Foundational system. Nested ruler-to-ruler trees. Server-authoritative. Clients may request and display; the server validates.
- **V0.1 implementation:** `PoliticalHierarchyService` owns truth. Two Studio remotes: `HierarchyClientEvent` (intents) and `HierarchyServerEvent` (state/notices). Shared rank rule lives in `PoliticalRankRules` for display and server validation; the server always revalidates.
- **Normal play:** joining humans are Independent Lords. Higher landed ranks (Duke / King / Emperor) are established through Title Progression V0.1 when qualified; server debug/test fixtures remain available.
- **Voluntary vassalage (player-facing term: Vassalage, not Fealty):** offer → accept/decline; both must agree; requests expire after **30 seconds** (V0.1 tuning). Expired/stale/superseded requests cannot mutate hierarchy. After accept or decline, the server notifies **both** the initiator and the receiver.
- **Disconnect (temporary prototype):** leaving players have their runtime ruler removed; direct vassals become independent; descendant trees of remaining rulers stay intact. No AI replacement, reconnection, succession, or persistence. Territory / Map Foundation V0.1 listens to hierarchy `RulerRemoving` and sets that leaver’s **directly owned territory to Unclaimed**.
- **Ranks:** Lord → Duke → King → Emperor (four primary landed levels). This supersedes earlier Count-tier wording.
- **Normal start:** every participating player is an **Independent Lord** with **one** starting territory. No player Dukes/Kings/Emperors at match start.
- **Independence** is a status, not a rank. Rank and independence are separate.
- Distinguish **direct liege**, **direct vassals**, **indirect subjects**, independent rulers, top ruler, and greater-realm membership.
- **Voluntary vassalage** (both agree): allowed to equal or higher rank; **never** to lower rank. Equal-rank vassalage is allowed so blocs can form at Lord before higher titles exist.
- When a ruler’s liege changes (join or leave a greater realm), **existing subordinate trees stay attached**. Do not flatten internal hierarchy.
- Humans and NPCs may eventually share the same conceptual rules; detailed NPC political AI is unspecified.
- **No cycles.** Reject becoming subordinate to someone already in your subordinate tree.
- Title **establishment:** see **Title Progression V0.1** (accepted / complete). Sequential next-rank only. Vale test numbers are map-specific. Prestige is a threshold, **not spent**. Gold/Influence are not requirements. No auto-promotion. No auto-demotion. Title-loss remains unresolved.
- **Unresolved (do not invent):** title-loss; vassal obligations (Economy V0.1 has no automatic tax; tax formulas remain unspecified); independence methods; disconnect/reconnect; join-in-progress; title-scaling for maps other than Vale V0.1 test thresholds. Hierarchy-changing war outcomes (forced vassalage, independence) remain unspecified. **Warfare / Conquest V0.1** transfers territory on valid attacker victory only; it does not change liege/vassal links. Economy V0.1 does not steal Gold on conquest.

## Maps, title scaling, economy, monetization (checkpoint — Gold V0.1 now specified separately)

- Primary board: large interactive GUI political map. Multiple fictional maps; territory counts may differ; geography is stable per map and separate from political realm names. Map size and title scaling do **not** depend on human player count.
- `TitleRequirements = f(MapConfiguration)` — deterministic, configuration-driven. Greater-realm control counts. Do not hardcode universal X/Y/Z territory counts. **Vale Title Progression V0.1 test numbers** (Duke 2/100, King 5/250, Emperor 10/500) are locked for that prototype map only.
- Match resources reset each match: **Gold** (economic), **Prestige** (legitimacy), **Influence** (political leverage) — conceptually distinct. Do **not** introduce Credits as a Gold replacement.
- **Economy / Resources V0.1** is the **Gold foundation** (**IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED**). Prestige remains Title V0.1 test Prestige. Influence remains deferred. See **Economy / Resources (V0.1)** below.
- Account-level persist: **Crowns** (premium/cosmetic working name; not competitive match power) and **Lifetime Support** (non-spendable statistic; spending Crowns does not reduce it).
- Prefer procedural/curated naming, not external generative AI. Default realm names on title establishment; custom names optional and must be filterable. Never block establishment for lack of a custom name.
- Simulation performance: store state; calculate on meaningful change; do not poll/recalculate unchanged political info every frame.

## Territory / Map Foundation (V0.1 — accepted / complete)

- Reusable interactive political world map. GUI-first. Renderer is **map-agnostic**: current `MapConfiguration`, not a hardcoded 16-province system. V0.1 happens to use one **16-territory** test map; 16 is not a universal future count.
- Maps are **hand-authored presets**, not per-match procedural worlds. Multiple future maps may differ in count, shape, names, adjacency, and layout. No required recommended-player-count metadata. AI filling gaps is future; **no AI in V0.1**.
- **Territory** = smallest ownable unit; not subdivided. Static map definition: ID, display name, polygon geometry, adjacent IDs. Match state: owner and political/realm relationship. Do not bake ownership into geometry.
- Visuals: stylized **irregular polygons** (not hexes); fictional geographic names belong to the land, not the ruler (examples only: Westmere, Northvale, Greyfen, Highmarch).
- Humans start with **one unique random** available territory assigned on join after the ruler exists. No fixed Player1/Player2 slots. Unused territories are **Unclaimed** (neutral gray, still selectable). No NPC rulers to occupy leftovers. Practical V0.1 capacity = 16 starting humans. **17th human / no free territory is unresolved — do not invent.**
- Disconnect (with existing hierarchy cleanup): leaver’s directly owned territory → Unclaimed. No AI, reconnect, or succession.
- Realm colors: automatic curated palette; players do not choose in V0.1. Greater-realm fill vs direct-owner secondary indicator. Ownership ≠ hierarchy membership. Do not change Political Hierarchy V0.1 to achieve this.
- Every territory selectable. Info panel: name, ID, owner, rank, independent/subject, greater realm/root. Unclaimed labeled Unclaimed. Territory / Map V0.1 itself has no economy/religion/buildings. No claim/conquer/trade/gift/purchase **as Territory / Map gameplay**. Economy V0.1 is a **separate** Gold system that **reads** ownership. Server-only debug ownership changes allowed for tests, not as gameplay. Player conquest of enemy-held **territory** is **Warfare / Conquest V0.1** (**IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED**).
- Desktop: pan, wheel zoom, click select; bounded camera; initial view frames the test map. Touch/controller not required. **“Focus my realm” / player orientation is not Territory / Map V0.1** (accepted without it). It is **required before the first published playtest** (see Product direction); do not assign a key or implement it unless the Director authorizes it. Adjacency stored from day one. **Vale prototype (director-corrected):** immediate 4×4 neighbors include **edge or corner** (8-neighbor); two cells away is not adjacent. Other maps author their own lists. Territory / Map V0.1 does not declare wars; **Warfare / Conquest V0.1** queries adjacency and ownership.
- Server authoritative over ownership, assignment, and match map state. Client renders and displays. Calculate-on-change.
- **Implementation (2026-08-23):** `MapCatalog` / `ValePrototypeMap` (`vale_prototype_16`, 16 jittered quads, authored 8-neighbor adjacency). `TerritoryMapService` owns match ownership; clients request a snapshot via `TerritoryClientEvent` Ready / `TerritoryServerEvent` State (JSON). Renderer is ViewportFrame + WedgePart triangles (EditableImage blocked by Studio security). Fill = greater-realm color; inset rim = direct holder; selection is a separate inward gold ring (does not replace fill or holder color). `DebugSetOwner` is server-only. Client remotes do not mutate ownership. **Accepted / complete** after director two-client runtime testing (unique starts, Unclaimed remainder, pan/zoom, vassalage visualization, disconnect Unclaimed). Vale adjacency was later director-corrected from 4-connected to edge-or-corner immediate neighbors and that 8-neighbor graph is **director-verified**. Map V0.1 acceptance does **not** authorize warfare, claims, economy, AI, persistence, extra maps, or other deferred systems.

## Title Progression (V0.1 — accepted / complete)

- Sequential landed ranks only: Lord → Duke → King → Emperor. No skipping.
- Qualification uses **greater-realm** territory control (direct holdings of the ruler plus subordinate tree), derived from existing hierarchy + territory ownership. Do not duplicate hierarchy authority. Establishment does not consume land.
- Eligibility and establishment are separate. Manual player action. Server revalidates. Client display is informational. No auto-promotion.
- Vale prototype **test** thresholds (not universal): Duke 2 territories / 100 Prestige; King 5 / 250; Emperor 10 / 500. Lord has no establishment. `TitleRequirements = f(MapConfiguration)`.
- Prestige in V0.1 is **temporary server-side test Prestige**. Checked, **not spent**. No Prestige economy. No client Prestige mutation.
- Established titles are **not** auto-demoted if control later falls below the creation threshold. Title-loss systems remain unresolved — do not invent them.
- Rank is not the political realm’s custom name. V0.1 naming may use a simple default for UI; full naming/custom UI is deferred; lack of a custom name must never block establishment.
- Rank change does not automatically rewrite liege/vassal links or flatten trees. Do not invent hierarchy restructuring.
- Title system must not own or mutate map geometry/ownership. Hierarchy and map V0.1 stay accepted.
- **Implementation (2026-08-23):** `TitleRequirements` reads `MapConfiguration.titleRequirements` (Vale rows only). `TitleProgressionService` reads hierarchy + ownership, holds per-ruler test Prestige (default 0, not spent), recalculates eligibility on change, and grants the next rank via `PoliticalHierarchyService.SetTitleRank` after revalidation. Client `TitleProgressionController` shows current/next/control/Prestige/eligibility and fires `Establish` intent only. Remotes: `TitleClientEvent` (Ready / Establish) and `TitleServerEvent` (State / Notice). Server-only debug: `DebugSetPrestige` and `ServerScriptService.TitleProgressionDebug` attributes (Play Server `_G.__TitleProgressionV01` may be nil in the Command Bar VM; the attribute bridge is the supported live setter). Rank change does not alter liege/vassals/land. Incoming vassalage uses `VassalageOfferOverlay`. **Accepted / complete** after director Local Server + 2 Players testing (vassalage, 2-realm Duchy eligibility, server-side 100 test Prestige, on-screen Establish Duchy, both clients saw Duke, prestige not spent, map/hierarchy/territory regression pass). Acceptance does **not** authorize a real Prestige economy, title-loss, warfare, claims, AI, extra maps, or other deferred systems.

## Diplomacy (V0.1 — accepted / complete)

- External formal agreements **between independent greater realms**, conducted only by **root rulers**. Subjects cannot independently offer, accept, decline, or break those agreements. Vassal diplomatic autonomy is **not** V0.1.
- Exactly two types: **Alliance** and **Non-Aggression Pact**. They may coexist; neither auto-creates or auto-removes the other.
- V0.1 meaning is declarative Alliance/NAP state in Diplomacy. Diplomacy does not auto-join wars, auto-break NAP, or apply war penalties. **Warfare / Conquest V0.1** (implemented) **queries** that state: NAP **blocks** war declaration; Alliance does **not** auto-join.
- Server-authoritative. Clients send intents only. Server revalidates independence/root using **Political Hierarchy** truth; do not duplicate the hierarchy tree.
- Offer → pending (30s) → Accept / Decline / Expire. Only server Accept creates the agreement. Unordered duplicate pending/active of the **same** type is rejected; Alliance pending does not block NAP pending. No self-diplomacy. No rate limits.
- Either root may unilaterally break one agreement type without affecting the other. Both sides get feedback. No V0.1 penalty.
- **Locked:** losing independence **dissolves** that ruler’s external agreements and invalidates their pending external requests. Agreements do **not** transfer to the new liege.
- Disconnect: remove that ruler’s agreements and pending requests. No persistence, reconnect, AI, succession, or inheritance.
- No effect on map ownership/colors/geometry or on titles/Prestige/eligibility.
- **Implementation (2026-08-23):** `DiplomacyService` stores unordered-pair Alliance/NAP flags and 30s pending requests; remotes `DiplomacyClientEvent` / `DiplomacyServerEvent`; query `AreAllied` / `HasNonAggressionPact` via root ids. Client `DiplomacyController` + `DiplomacyPanel` (right column above Title) and `DiplomacyOfferOverlay` (priority Accept/Decline). Map input layering includes those surfaces. Prototype debug: `ServerScriptService.DiplomacyDebug.Invoke` (Play Command Bar `_G.__DiplomacyV01` may be nil). **Accepted / complete** after director Local Server multiplayer verification: human GUI offer → second-client overlay; Alliance Accept; NAP Accept; Alliance/NAP Decline; Alliance + NAP coexistence; independent Break; both clients updated after agreement changes; 30s pending expire; subject read-only diplomacy; loss of independence dissolves external diplomacy with no transfer to the new liege; disconnect of an independent ruler with active diplomacy removes that ruler and dissolves the survivor’s agreements; diplomacy remains rooted at the independent greater-realm ruler; no observed regression to hierarchy, territory/map, title progression, GUI layering, pan/zoom/select, or prototype theme/layout. Acceptance does **not** authorize deferred military systems, opinion, vassal diplomatic autonomy, or other deferred diplomacy.
- **Do not implement** opinion, vassal diplomatic autonomy, or other deferred diplomacy from this Diplomacy section.

## Warfare / Conquest (V0.1 — IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED)

- Infrastructure testing only. Independent **root rulers** declare external wars. Subjects do not independently declare. Do not duplicate the hierarchy tree.
- Each war targets **one** enemy-controlled (not Unclaimed, not own-realm) territory that is MapConfiguration-adjacent to **any** holding in the attacking **greater realm** (Vale: immediate edge or corner neighbor; **8-neighbor lattice director-verified**).
- Declaration is immediate if the server validates. No Accept/Decline. Defender does not consent. Client intent `DeclareWar(territoryId)` only.
- **NAP** (Diplomacy truth) **blocks** declaration. Warfare does not auto-break NAP or apply penalties. **Alliance** does not auto-join.
- Multiple simultaneous wars allowed, including multiple wars on the **same** target. Duplicate **same attacker + same target** is rejected. Opposite-direction wars are ordinary separate objects.
- Resolution is **server-only debug** Attacker Victory / Defender Victory. Not player authority. Revalidate before transfer. Attacker victory: target → **direct ownership of the attacking root**. Defender victory: war ends, ownership unchanged.
- If the target has already left the **original defending greater realm**, competing wars are **stale**: terminate without transfer; do not retarget the new owner.
- Disconnect of a participating root, or that root’s loss of independence, **terminates** affected wars. No automatic victory, no liege inheritance of the war, no disconnect transfer.
- Consume Hierarchy, Territory ownership/adjacency, and Diplomacy queries. Title Progression may observe new control counts; warfare does not grant rank/Prestige.
- **Implementation (2026-08-23):** `WarfareService`; remotes `WarfareClientEvent` / `WarfareServerEvent`; shared `WarfareAdjacency`; Vale 8-neighbor `ValePrototypeMap`; `TerritoryInfo` Declare War + war status (territory-named / additional-war copy). Player GUI filters via `PlayerRelevantView` (local `rootRulerId`); that helper is **not** war authority. Debug: `ServerScriptService.WarfareDebug.Invoke` (`Declare` / `Resolve`) and `LastSnapshot`. Play Command Bar `_G.__WarfareV01` may be nil.
- **Director verification (accepted 2026-08-24):** pan/zoom/select; greater-realm and vassal-border declaration; non-adjacent and true non-neighbor rejection; subject cannot declare; NAP block + break restores eligibility; immediate declaration (no diplomacy prompt); multiple territorial wars between same roots; duplicate attacker+target rejection; additional-war presentation; diagonal/corner adjacency; **Attacker Victory PASS** (Greyfen `warId` `d34b9750-29ff-4c8a-bb22-f066c334f04b`); **Defender Victory PASS**; **competing same-target wars PASS** and **stale-war cleanup after first attacker capture PASS** (**historical** Warfare V0.1 verification; same-target multiplicity is **superseded** by Military / Armies V0.1); **loss of independence during an active war PASS** (war terminates; new liege does not inherit); **defender-root disconnect PASS**; **attacker-root disconnect PASS** (most recent: Player1 attacker vs Player3 defender, target frostfield; remaining client “War cancelled (left the match).”; ordinary Territory UI no active wars; no transfer); **no stale active war after disconnect PASS**; ordinary Warfare GUI player/realm-relevant **PASS**; admin InspectWars global **PASS**; AdminBridge ResolveWar uses `WarfareService.DebugResolveWar` **PASS**. Vale 8-neighbor correction is **director-verified**.
- **Accepted / complete for V0.1.** Not a complete military game. **Military / Armies V0.1** **supersedes** same-target multiplicity (at most one active war per territory). That is an intentional supersession, not a bugfix and not a general Warfare redesign. **Military / Armies V0.1** is **IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1 scope). Conquest does not steal Gold (Economy V0.1).

## Military / Armies (V0.1 — IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED)

- **Implementation (2026-08-24):** `MilitaryService` after Warfare + Economy. Remotes `MilitaryClientEvent` (Ready / Recruit / RecruitMax / SetCommit / LockCommit) / `MilitaryServerEvent` (per-player State, Notice, participant BattleResult). Shared `MilitaryConfig`, `MilitaryCombat`. HUD `MilitaryPanel` + compact **M** max-recruit + `MapStage.BattleBanner` (primary 5s presentation; no dual-lock “Battle in progress” ResultToast). Commitment field auto-submits SetCommit (no Set Forces button). Warfare contest + 10s cooldown; `ApplyMilitaryOutcome` / `CancelWar`. AdminBridge `;inspecttroops` `;settroops` `;addtroops` `;inspectmilitary` `;inspectcontest`. `MilitaryDebug.Invoke`. Bootstrap: Hierarchy → Territory → Title → Diplomacy → Warfare → Economy → **Military** → Admin.
- **Troops:** 1 Troop = 1 soldier; personal pool; start 1,000 prototype; Total = Available + committed; no territory/realm pool.
- **Recruit:** 1 Gold = 3 Troops via `EconomyService.TrySpend`; multiples of 3; instant; Available; cannot change locked commitments. Compact **M** button sends `RecruitMax` (no client Gold/amount). Server spends current Gold × 3 at processing time.
- **Same-target supersession:** at most one active war per territory; CONTESTED; later declarations rejected; 10s territory cooldown after resolve/cancel; simultaneous wars OK on different territories.
- **Selected-territory Military context:** map selection of a local war’s target switches Military panel display/Ready/commit field to that `warId`. Does not mutate other wars. Unrelated land does not impersonate another war. Last Battle is per-territory (~20s each). **MULTI-WAR AUTHORITATIVE MECHANICS: DIRECTOR PASS. SELECTED-TERRITORY MILITARY CONTEXT: DIRECTOR PASS. TERRITORY-CONTEXTUAL LAST BATTLE: DIRECTOR PASS.** Over-Available TextBox auto-submit of last valid intermediate amount is **Director-accepted as-is** for V0.1 (not a remaining UX fix). Canonical Director PASS list (18): `AI/PROGRESS.md`. Ordinary V0.1 scope is **DIRECTOR-ACCEPTED**. Eight MIL-MP overlay/race cases remain deferred (deferred ≠ PASS).
- **Commitment actors:** two war **roots** only, personal pools.
- **Interacted:** server accepted a valid commitment intent (including accepted 0). The commitment TextBox auto-submits parsed integers (no “Set Forces” button). UI-open/type-local/rejected amounts are not interaction and do not replace last accepted intent. **40s** auto-lock latest accepted if interacted; else **55s** hard timeout (nonresponsive attacker cancel / defender 0). Ready/Lock uses only the latest server-accepted value. Dual Ready still proceeds immediately. Pacing: pressure indecision, not normal thinking.
- **Historical Director multiplayer (2026-08-24):** after Set Forces removal the 15s window felt appropriate in that session. **Superseded** by the Director-authorized V0.1 timing revision (2026-08-24): **0–40s** decision window, **40–55s** nonresponsive grace, **55s** hard timeout.
- **Battle:** one battle per war; 0.90–1.10 effectiveness; defender 1.00–1.05; higher Effective wins; ties → defender; CLOSE/CLEAR/DECISIVE floor casualties; unopposed 0/0 casualties. Mechanical result at dual-lock; **5s presentation only**. Participant Military panel then shows a ~**20s Last Battle** summary **per territory** (active war on that land overrides). ResultToast still carries the brief BattleResult notice.
- **Cancel before mechanical resolution:** unwind commitments, zero casualties, no troop duplication/destruction from cancel. Attacker lock of **0** cancels with notice `Attack cancelled: you committed 0 Troops.` (not only `Forces locked.`). **Admin resolvewar** before mechanical resolution: unwind then forced Warfare outcome. After mechanical resolution (including presentation): **reject** resolvewar.
- Hidden math: server/admin/debug only (`InspectWar` / `;inspectmilitary`). Seeded RNG via `MilitaryDebug.Invoke('SetSeed')`. Ordinary remotes do not send rolls or enemy pools.
- Canonical full contract: `AI/GAME_DESIGN.md` Military / Armies V0.1. Ordinary Director checks remaining: none.
- Remaining two-human Military overlay cases (disconnect, independence mid-war, simultaneous reveal, subject-as-commitment-actor, last-millisecond races): **DEFERRED — NON-BLOCKING — V0.5 PLAYTEST VERIFICATION BACKLOG** (`AI/PLAYTEST_BACKLOG.md` MIL-MP-01–05, 07, 10, remaining 11). **Not PASS.** MIL-MP-06/08/09 ordinary observations are VALIDATED. If later testing shows Troop duplication, dropped outcomes, double resolution, stuck CONTESTED, or equivalent authoritative corruption, that is a real defect.

## Communications (V0.x — IMPLEMENTED — PARTIAL AGENT VERIFICATION — NOT DIRECTOR-ACCEPTED)

- **2026-10-09 implementation authorization:** Director explicitly authorized recommendation B, superseding the earlier implementation prohibition. Frozen product rules remain authoritative; no Director acceptance. See `AI/COMMUNICATIONS_IMPLEMENTATION.md`.
- **Native delivery architecture:** player text uses only TextChannel SendAsync / native Success receipts. Server metadata labels keyed by MessageId cannot display without a matching native receipt. Non-yielding delivery callbacks derive political eligibility from current Hierarchy, Territory and Diplomacy snapshots; event-driven sync maintains native sources and removes stale ordinary sources. Direct native privacy is not overridden.
- **Presentation:** bounded custom panel is justified for separate neutral observer transcript/local mute and contextual history/labels, backed exclusively by native receipts. Default unrestricted native rooms/commands disabled in Studio configuration; deferred project announcements omitted. Local contextual Help button/input is player-level.
- **Director clarification (2026-10-09):** Direct uses adjacency between the two different rulers’ directly/personally owned territories, never greater-realm/root graph distance. Identical rule for every relationship, including same-root liege/subject and fellow subjects. Shared root alone grants nothing; Council and Direct may coexist when personal holdings touch. Clarification of existing intent, not scope expansion.
- **Supersession:** player-facing channel name **General** / General/Public is **retired** in favor of **Diplomatic**.
- **Ordinary paths:** Diplomatic (realm-graph distance ≤ 2 from sender; not a global room; asymmetric delivery is desired; eligibility at send time; delivered messages not retroactively pulled); Council (that ruler + **direct** subjects only; upward and downward Councils are separate; no geographic restriction); Allies (each distinct **Alliance** only; no NAP; no subject inheritance; no mega-room; no geographic restriction); Direct (exactly two players; any political relationship; **current** personal-territory adjacency; loss of border **immediately** cuts send access; no grandfathering; match-scoped history only; obey Roblox Direct eligibility).
- **Admin/Observer:** separate from ordinary play. Context-aware observation of Diplomatic/Council/Allies/Direct (and future types); explicit metadata instead of ambiguous viewer-relative tags; mute/silence of the observer view must not stop player chat. Direct is not private from authorized moderation. Admin announcements: unmistakably `[ADMIN]`/system; no masquerading in private contexts; command/UX **not** frozen.
- **Identity:** live Title on every ordinary player message; one optional viewer-relative tag on Diplomatic/Direct (Liege/Subject, then Ally, then none); Council/Allies Title only; no territory-count tags; no “Council Member” / redundant “Ally” tags.
- **Help:** per-channel SYSTEM intro + harmless player-level re-display (conceptual `help`); not one giant all-channel Help; no admin privilege from that command. Exact Kohl wiring **not** frozen.
- **Architecture:** TextChatService native path preferred; Roblox filtering; game layers political rules. API audit before implementation.
- **Espionage boundary:** system disclosure vs voluntary speech. No keyword/number censorship. Military hidden commitments stay system-protected.
- **Future undesigned:** long-distance/paid/espionage communication beyond normal geography.
- Unresolved UX/API/acceptance items: `AI/GAME_DESIGN.md` Player communications. Full freeze text lives there.

## Economy / Resources (V0.1 — IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED)

- Gold foundation only. Not the finished economy. **Director-accepted for V0.1 Gold only.** Do not invent shops/buildings/armies as Gold sinks. Do not collapse Gold/Prestige/Influence. No Credits.
- **Start:** 150 Gold per ruler (prototype; not permanent finished balance).
- **Config:** per-territory `baseGoldIncome` (Gold/min) on `MapConfiguration`. Vale = 10. Economy translates to ticks via `EconomyPayout` (`goldPerMinute * 6 / 60` must be a whole number or Start errors).
- **Income:** global 6-second server tick; Vale +1 Gold/tick per directly owned baseline territory. **Recipient:** **direct owner**. Unclaimed pays **nobody**.
- **Conquest:** future income stream only; no treasury loot. **Subjecthood:** personal Gold unchanged; subject still receives their direct-owner income; liege gets no automatic share.
- **Disconnect/removal:** Gold state destroyed with the ruler; no redistribution. **Director-verified PASS** (Player2 left with 109 Gold; survivors did not receive it). Polished wealth succession is **unresolved**.
- **Spend:** `TrySpend` / `AddGold` / `DebugSetGold`. No player-facing sink. Never negative; no debt; no partial spend. **Director-verified PASS:** overspend 500 at 209 rejected (balance unchanged); spend 100 → 109.
- **Implementation (2026-08-24):** `EconomyService` after Hierarchy + Territory. Remotes `EconomyClientEvent` (Ready only) / `EconomyServerEvent` (per-player State). HUD `EconomyPanel`. AdminBridge `;inspectgold` `;setgold` `;addgold` `;spendgold`. `EconomyDebug.Invoke`. Bootstrap order: Hierarchy → Territory → Title → Diplomacy → Warfare → Economy → Military → Admin.
- **Director-verified / accepted (2026-08-24 Local Server):** multiplayer start 150 + shared global 6s clock; 1/2/3-territory income; conquest and admin ownership transfer redirect future income without treasury steal; subject keeps Gold/land income, liege gets no share; unclaimed pays nobody; spend/overspend; disconnect Gold wipe; Kohl raw-target autocomplete. Landless-liege hierarchy remains a **separate unresolved design case**; do not reopen accepted Hierarchy/Territory/Title/Diplomacy/Warfare to invent collapse/succession.
- **Tall vs wide:** **future direction**, not V0.1.
- **Must not:** Civ strategic resources, food/wood/stone/iron, trade goods, population/manpower, tax-law, markets, debt, buildings, development, realm treasury, inheritance, military upkeep.

## Delegated greater-realm authority (future architecture — not implemented)

- **Effective authority** = rank defaults + individual overrides. Realm-specific policy. Root remains ultimate authority. Subject status alone grants nothing.
- Rank defaults (example: Emperor configures Kings/Dukes/Lords) are **not** universal hardcoded “all Dukes can X.” Individual overrides can grant or restrict a particular subject.
- Delegation = act **on behalf of** the greater realm. Does not create independence, another root, hierarchy changes, automatic territory transfer, or automatic personal-Gold transfer.
- Permissions = gameplay capabilities, not GUI buttons. Catalog **unresolved**. Do not retrofit into accepted V0.1 systems. Future systems add hooks after their own APIs exist.
- Economy V0.1 Gold is personal. Cross-ruler economic powers (realm treasury, tax, spending authority) require explicit future design.

## Admin / Testing Infrastructure (V0.1 — Kohl live for current bridge ops; not a complete admin product)

- **Kohl's Admin is not gameplay authority.** Official @Scripth loader (Creator Store asset `172732271`) is installed at `ServerScriptService.Kohl's Admin`. It parses commands and its own roles only.
- Flow: authorized user Kohl command → `Config.Addons.AdminKohlAddon` → `AdminBridge.Execute(userId, …)` → existing service API → normal events/replication. Studio: `ServerScriptService.AdminDebug.Invoke` (no UserId; server Bindable only).
- **GameTester** authorization (updated by Director ruling, 2026-10-10): `AdminConfig.IsGameTester` accepts explicitly authorized UserIds OR trusted server Kohl effective rank >= the configured `superadmin._rank`. Creator qualifies; lower ranks remain denied unless allowlisted. Existing owner `106676397` is retained; additions: `2646795710`, `701857`, `470733`, `555636491`. No project Admin RemoteEvents. No arbitrary Lua / generic set-anything.
- **Studio Local Server exception (testing convenience, not production auth):** while `RunService:IsStudio()` is true, synthetic player UserIds `< 0` (`-1`, `-2`, `-3`, …) pass `AdminConfig.IsGameTester`. Published/public servers require the allowlist OR trusted Kohl SuperAdmin+; synthetic negative ids are not a production convenience. Do not add those synthetic ids to the allowlist. Positive unauthorized UserIds stay denied even in Studio.
- Gameplay services must not `require` Kohl. Do not tag the Script Sync `Services.AdminKohlAddon` as a Kohl addon (Kohl reparents tagged modules).
- **Live Kohl commands (GameTester):** `;adminhelp` `;inspectwars` `;inspectterritory` `;inspectruler` `;setowner` `;setprestige` `;inspectgold` `;setgold` `;addgold` `;spendgold` `;inspecttroops` `;settroops` `;addtroops` `;inspectmilitary` `;inspectcontest` `;resolvewar`. Owner/ruler tokens use addon types `adminOwnerToken` / `adminRulerToken`: parse as raw strings (suggestions are not validation). Autocomplete lists current player names; SetOwner also suggests `unclaimed`. AdminBridge still resolves player names, rulerIds, and `unclaimed`. Do not use Kohl `player` or `player # rawString` for those tokens. **Director-verified PASS (2026-08-24 Local Server):** `setowner` suggestions showed Player1, Player2, Player3, and `unclaimed`; `setowner` and `setgold` worked with that UX. Not a new unclaim gameplay system.
- **Presentation:** project-owned `AdminFeedbackEvent` (server → client only) drives `ResultToast` for mutations/errors and a compact `AdminInspectPanel` overlay for inspect/help. `AdminKohlThemeClient` applies `KohlPrototypeTheme` (PrototypeGuiTheme tokens) to Kohl chrome after load. Kohl MainModule is not forked. `getKohlsAdminPopup` is disabled in Config Settings when possible. Convenient in-game copy/reuse of war IDs and similar identifiers is a **pre-playtest admin UX requirement**, not implemented now.
- **Still AdminDebug / system-debug only:** mock rulers (`PoliticalHierarchyDebug` CreateMock), fealty force, diplomacy force. `EconomyDebug.Invoke` exists for Gold. Army/religion/AI systems do not exist. Hierarchy/Territory/Title/Diplomacy/Warfare/Economy `*Debug` folders remain.
- Warfare V0.1 is **director-accepted**. `resolvewar` calls `WarfareService.DebugResolveWar` (not player authority). **Military V0.1:** that call **unwinds** unresolved Military commitments if used **before** mechanical battle resolution, and **rejects** if used **after** (including during the 5s presentation).

## Source layout

- **Server** lives under `ServerScriptService`. `Services/` is reserved for authoritative server-side systems. `Bootstrap.server.luau` is a thin orchestrator only.
- **Client** lives under root-level `StarterPlayerScripts/` on disk, which Script Sync maps to `StarterPlayer.StarterPlayerScripts` in Studio. Do not use a nested `StarterPlayer/StarterPlayerScripts/` disk path. `Controllers/` is reserved for client behavior and GUI control. `Bootstrap.local.luau` is a thin LocalScript orchestrator only. Do not use `Bootstrap.client.luau` in this folder (Client RunContext Scripts run twice under `StarterPlayerScripts`).
- **Shared** lives under `ReplicatedStorage/Shared` (`Config/`, `Types/`, `Util/`). Shared modules must be safe for both sides and must not grant the client authority.
- **Remotes** live under `ReplicatedStorage/Remotes`. That folder is reserved for RemoteEvents and RemoteFunctions. Remote instances are created in Studio, not as Luau files.
- **GUI instances are not source-controlled as files.** They are created and edited through Roblox Studio MCP / Studio. Controllers drive GUI behavior; Services own authoritative state and validation. New GUI must integrate into one coherent prototype interface (central map when present; supporting panels/overlays; Play-mode verification). Not a license for an unsolicited full UI redesign. **Critical temporary actions** (incoming Vassalage Accept/Decline) must not depend on leftover space inside a permanently visible info panel; they use a map-centered overlay. Result toasts remain non-interactive outcome notices. **Historical V0.1 geometry (superseded by dated GUI sprint/cleanup decisions):** primary panels (`Main`, `TitlePanel`, `MapStage`, `TerritoryInfo`) keep stable assigned regions; rank/eligibility/tree updates change content inside those regions, not panel Size/Position. Lists scroll in place. Future player-driven open/collapse is separate. **Prototype theme:** `ReplicatedStorage.Shared.Util.PrototypeGuiTheme` is the shared visual language for current panels/overlay/toast/buttons. Overlay stays more prominent; toast stays transient. Not final art.
- **Historical UI shell direction (subsequently authorized and implemented by the GUI sprint and Realm Overview decisions below).** The map should eventually fill the usable main canvas. Hierarchy, titles, diplomacy, economy, religion, and similar systems should open as contextual panels/overlays, not as permanently stacked chrome. Activation will use on-screen navigation and/or keybinds; **keys are not assigned**; navigation/bindings must be centralized. Major-panel open state should replace or coexist deliberately. Priority action overlays stay above whatever panel is open. Toasts stay separate. Functional clarity first. Do not implement this shell or add keybinds from this checkpoint. **Additional future idea (not Communications V0.x):** Tab could eventually toggle Hierarchy in place of the normal leaderboard/player-list role; Diplomacy could eventually move into/over the map-side interface similarly to Military to free map space. Do not implement from this note.
- **Historical configurable-controls checkpoint (remapping remains future; presentation settings separately authorized below).** Long-term public product: Settings / Controls to view and rebind supported gameplay and GUI actions. Physical Input → configurable logical action → controller/UI. Example action names (`OpenMilitary`, `OpenDiplomacy`, `OpenRealm`, `OpenEconomy`, `OpenSettings`) are **not locked**. First published playtest may use temporary/default binds; remapping/persistence is **not** a first-playtest requirement unless later authorized. Do not implement Settings GUI, remapping, or DataStore preferences now. Future systems should not hardcode physical keys as the permanent GUI contract where a logical action would do.
- **Input layering.** Current policy: [Architecture](../archive/2026-12/ARCHITECTURE.md#input-layering--click-through-standing), including decorative radial pass-through. Earlier named panel blockers are historical after contextual cleanup.
- **The client is never trusted** for authoritative game decisions.
- **Player-relevant information (standing).** Player-facing UI must use player/realm-relevant views of authoritative server state. Global server state is not automatically player-visible. Admin/debug inspection is exempt. Systems that intentionally expose global/public information must explicitly define that visibility. Default new-system question: public / local-realm / admin-only. Warfare ordinary GUI: local greater-realm wars only (`PlayerRelevantView`). `;inspectwars` stays global. Economy V0.1 ordinary UI: the local ruler’s Gold / income / payout countdown only.
- Avoid monolithic scripts. Do not introduce frameworks or external dependencies unless a later decision records that change. **Kohl's Admin** (when installed) is an exception as the chosen command UI; it must not own game state.

## Project knowledge

- **`AI/GAME_DESIGN.md` is the authoritative product/game vision (design bible v0.1).** Agents must not materially change it unless the user explicitly requests a design change. Unspecified mechanics are not a license to invent systems.
- **`AI/ROADMAP.md` is dependency order.** Do not implement major later-phase gameplay early. **Phase 1 is complete.** Political Hierarchy V0.1 is **accepted / complete**. Territory / Map Foundation V0.1 is **accepted / complete**. Title Progression V0.1 is **accepted / complete**. **Diplomacy V0.1 is accepted / complete.** **Warfare / Conquest V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (same-target multiplicity later **superseded** by Military / Armies V0.1). **Economy / Resources V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED.** **Military / Armies V0.1 is IMPLEMENTED — DIRECTOR-VERIFIED — DIRECTOR-ACCEPTED** (ordinary V0.1 scope). **Communications V0.x is implemented with partial agent verification, NOT Director-accepted** (2026-10-09 recommendation B authorization; Direct personal-territory adjacency clarified by Director). Do not start Phase 2 character simulation, Military V0.2, buildings/development, or delegated permissions unless directors authorize them.
- **Operating rule:** [AGENTS.md](../archive/2026-12/AGENTS.md) owns workflow and task-dependent reading; the always-applied Cursor rule points to it.
- Continue using `AI/PROGRESS.md`, `AI/DECISIONS.md`, and `AI/CHANGELOG.md` for state, decisions, and history.

## 2026-10-09 — Director-authorized presentation/navigation sprint

The explicit broad GUI/UX authorization supersedes the earlier stable-region/no-shell restriction for this sprint. `StrategyPresentationController` centrally owns major-panel visibility, geometry and priority layering, starting with Map and one contextual drawer. Existing controllers retain content, remotes and authoritative contracts. Navigation uses on-screen buttons only; no keys assigned and no Settings/remapping added. Native player list is hidden in favor of Realm; native topbar/chat transport remain. GUI assets stay in Studio, with an exact recovery clone and local place snapshots. See `AI/GUI_UX_SPRINT.md`; visual implementation is agent-verified, not Director-accepted.

## 2026-10-10 — Director-authorized player list and Tab

The explicit leaderboard request authorizes HoldRealmOverview = Tab, superseding the no-assigned-keys note for this one logical action. PresentationBindings centralizes this temporary default; Settings/remapping remain future work. RealmOverviewController owns supported PlayerList-only disable and event-driven public rows. Connected players receive deterministic flat Realm/Title/Territory/Name sorts and informational details. Gold/Troops, admin and request state remain excluded; no new remotes or authority. Direct comes from existing server contacts, preserving personal-territory adjacency. Studio-only GUI and explicit map/nav guards isolate inputs. See AI/REALM_OVERVIEW.md; agent verification is not Director acceptance.

## 2026-10-10 — Authorized Unclaimed conquest and Domination V0.x

The Director explicitly authorized both systems. Unclaimed defense is territory-owned state in NeutralDefenseService, with province > map > NeutralDefenseConfig precedence (Vale: 300), ownership revision validation and persistent survivors for this match. Regeneration is deferred. No NPC ruler, treasury, loot or peaceful integration. Warfare/Military retain independent-root authority, greater-realm adjacency, target contest, commitment ledger and cooldown; the root may use a subject's border, but subjects do not gain independent external-war permission.

VictoryService evaluates map-configured Domination after authoritative territory/hierarchy mutations. Domination counts all conquerable land in the denominator, and root plus descendants in the numerator; Vale uses ceil(16 × 0.70) = 12. MatchState is the server-only, exactly-once end gate. Synchronous evaluation at mutation boundaries prevents another ready battle from transferring territory after the threshold is crossed. Freeze releases reservations, cancels outstanding wars and blocks competitive service/admin mutations and Gold payouts; prior casualties remain. Final political/ownership state survives subsequent disconnects. Late joins inspect the finished result without receiving a ruler or starting land. Titles remain distinct from victory. Studio-only VictoryOverlay uses the existing theme, allows final-map inspection and can be reopened from Match result. No rematch, rewards, persistence or other victory types.

Agent verification and Director acceptance remain distinct; see CONQUEST_VICTORY.md. Commit and push were subsequently authorized by the Director on 2026-10-10; Roblox publication remains unauthorized.

## 2026-10-10 — Creator-controlled game presentation through Kohl

The explicit presentation/audio request authorizes two categories inside existing Kohl Settings and a presentation-only owner request remote. This is separate from AdminBridge gameplay testing and does not authorize gameplay/balance controls. GameSettingsService owns global runtime values and validates actual Player.UserId against CanConfigureGame. Project owner/actual creator edits; trusted GameTesters/SuperAdmins view only; client claims and Studio synthetic tester IDs do not grant editing.

Installed Kohl v0.17.0 supports addon delivery but no category registration API. Only GamePresentationKohlClient knows the guarded Settings scroller/search handles and native reactive controls; no vendor fork. Game controllers consume PrototypeGuiTheme/GameSettingsController/GuiSounds. Active Kohl GothamSSm establishes source defaults, while personal Kohl APPEARANCE and savedSettings remain isolated. No suitable game persistence exists; source defaults plus runtime replication are implemented and global persistence is future work. This is agent-verified, not Director acceptance.


## 2026-10-13 — Personal Prestige / default map-scaled titles (Director-approved design)

Supersedes test-only/no-income and unresolved map-scaling restrictions for this scope, preserving historical checkpoint acceptance. Start 0; earn **20/min/directly owned conquerable province**, personal for subjects/lieges alike. Fractions and exact ownership intervals; cumulative eligibility not spent; retain sequential manual establishment, ranks after land loss, zero-land zero-income, disconnect wipe/rejoin reset, exact match-end cutoff. No instant capture/admin/fealty reward; **admin-assigned holdings earn normally**, with **no provenance exclusions** (this explicitly replaces the earlier unaccepted strict-exclusion proposal).

Resolve requirements once at server map initialization from conquerable definitions N: Duke ceil(0.125N), King ceil(0.3125N), Emperor ceil(0.625N), Prestige = each derived count ×50. Vale unchanged 2/100, 5/250, 10/500. Existing subtree land eligibility remains; income is personal only. Optional explicit map balance overrides; strict finite/positive/increasing/sufficient-land validation; tiny-map collapse is a clear configuration error, not silent rank policy. These are initial playtest values, not proven balance. Ownership/population changes do not re-resolve requirements.

Authorization is design approval, not Director acceptance of implementation. Agent evidence/limitations: [current report](../archive/2026-12/OPENFRONT_PLAYABILITY_REVIEW.md#prestige-earning-and-map-scaled-titles--2026-10-13). No rank Gold bonuses, political mechanics, persistence, victory-rule changes or publication authorized by this milestone.

## 2026-10-13 — Approved rank income and commitment controls

Director authorized current-rank personal Gold bonuses (0/.5/1/2%) and five commitment stops (10/25/35/50/75). Basis-point fractional carry preserves whole-Gold spending. Percentages remain local; server receipts acknowledge existing integer SetCommit validation and gate Ready. Arbitrary existing reservations are retained; passive preview refresh is not an edit. No Prestige, threshold, combat or authorization expansion. [Implementation evidence](../archive/2026-12/GUI_UX_SPRINT.md#rank-gold-bonuses-and-fixed-stop-commitments--2026-10-13); agent checks do not imply Director acceptance.

## 2026-10-13 — Approved authority/council foundation only

Director approved100 per personal conquerable province plus personal Total/10; direct connected active landholding subjects; up to five seats; immediate vacancies/removal; strict greater and >=10% continuously30 seconds per challenger/incumbent; frozen final membership. Configurable server-only policy and per-player membership projection. This supersedes the unaccepted proposal's delayed vacancy rule and approves only unavoidable seat inference, not numeric strength disclosure. No stronger-subject bypass, delegation, voting or chat audience change. [Evidence](../archive/2026-12/OPENFRONT_PLAYABILITY_REVIEW.md#political-authority-and-council-foundation--2026-10-13-implementation); agent checks are not acceptance.

## 2026-10-13 — Approved requester-only fresh reserved replay

Director selected “Fresh reserved server for the requester.” After match end, Play Again deliberately requests a new reserved server of the current place, starting alone; other players retain their ended match. No public/same-JobId fallback, shared reset, matchmaking/lobby, cohort transfer, rewards or persistence. This narrowly supersedes earlier no-rematch wording, preserving ordinary new-server/disconnect resource lifecycle and final inspection until departure. Approved design is distinct from platform verification and Director acceptance. [Implementation and limits](../archive/2026-12/CONQUEST_VICTORY.md#requester-only-play-again--2026-10-13).


## 2026-10-13 — Approved personal-domain permissions and betrayal

Director authorized denied-by-default direct-liege War/Diplomacy grants, immediate strict-greater autonomy and conserved confirmed betrayal. Approved all four lifecycle policies: block participant/subtree engagement/result; retain own treaties/no inheritance and check NAPs; invalidate hierarchy/domain-changed offers/revalidate permissions; preserve accepted actors/resources/calculated results and clean stale unresolved wars. Nested ruling: **use the former direct liege as defender**, with their own army/subtree, not ancestor forces. This narrowly supersedes root-only restrictions/older proposed root delegation; no rank defaults, seat powers or chat/admin changes. [Implementation/evidence](../archive/2026-12/OPENFRONT_PLAYABILITY_REVIEW.md#liege-permissions-autonomy-and-betrayal--2026-10-13); agent verification is not Director acceptance.


## 2026-10-13 — Replacement Vale32/naval/restart/staff scope

Director replaced the earlier combined task:32 conquerable provinces on exactly three islands; land-priority automatic shortest personal coastal departure; retain approved naval guards/combat/front timing; same-server half-connected-player restart vote replaces requester-only reserved replay. New generations must isolate callbacks/requests and reset all match state without changing staff/settings/chat audience rules. Staff server discovery/join includes configured moderator, separately from GameTester, subject to actual Roblox routing credentials/capabilities. No publication or Git mutation authorized. Earlier dated16-province/manual-departure and requester-only replay evidence remains historical. [Implementation and limitations](../archive/2026-12/CONQUEST_VICTORY.md#vale32-automatic-naval-and-shared-restart--2026-10-13).

## Moderation planning direction — 2026-10-14

Director authorizes planning for ordinary-player /report, staff-only durable reports/notifications, JobId/UserId copy interaction, and a persistent Players directory with warning history alongside Members. Reports/warning counts never automatically punish. [Moderation plan](../archive/2026-12/MODERATION_PLAN.md) records the approved direction separately from proposed limits, rank defaults, storage/search and retention decisions. No implementation, acceptance or expanded permission is established by this planning entry.

## 2026-12-15 — Pin Kohl's Admin version

The Director approved turning Kohl auto-update off. Project addons depend on undocumented 0.17.0 UI handles, and 0.21.0 removed or changed them. Trade-off: no automatic vendor fixes; take a newer version only with an addon compatibility pass. Supersedes the earlier auto-update configuration.
