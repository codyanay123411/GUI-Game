# Status

Rewritten at the end of every task. Last rewritten 2026-12-25, after the finished war room, GUI steps 2 and 3, and the staff windows on a phone.

## Where the game is

A playable match from start to finish on one map (Vale, 32 provinces, 3 islands), on a 3D campaign map with a flat-map fallback. Built: a lobby with host, join, Play, invites and return; a waiting room with match settings; matches that end by land or by the clock; ranks and titles; vassals; AI lords and AI rulers; sending an army without your ruler; soldiers marching in columns; alliances; councils and votes; ruler travel; buildings; messages; reports and moderation; the admin panel; and a phone layout.

**Armies are accepted:** "the armies are good, yeah."

New on 2026-12-24, on GitHub and in Studio, tested by the agent and **not yet tested by Cody** (he will test in bulk with friends):

- **The waiting room is a 3D room** with the finished stone room and the finished rulers. Your Roblox avatar never shows. Kings and Emperors wear a crown.
- **The player limit follows the map:** 1 for every 2 provinces, at most 16.
- **The map picked in the settings is the one played.** Only the Vale can be picked until a second map is drawn. [What a new map needs](ARCHITECTURE.md#a-new-map).
- **Weak phones show all the land,** through a small copy of the map when zoomed out.
- **The corner map:** bottom right on a computer, under Menu on a phone.

**The ruler character** is approved, uploaded once, and in the game: [pictures](superpowers/specs/2026-12-24-ruler-character.md).

**The crown:** Kings and Emperors wear one on their round badge on the map. "Looks good."

**GUI steps 2 and 3** are [real screens in a real match](superpowers/specs/2026-12-24-phone-first-gui-design.md#steps-2-and-3-the-real-screens): top line, Find me, Menu, small map, news line and answer now. **Everyone still gets the old screens.** Switch with `;newscreens` in a match. Step 1 is accepted from pictures.

**Staff** have an Admin button in the Menu and the waiting room. The rest of the staff tools on a phone is [designed](superpowers/specs/2026-12-24-phone-first-gui-design.md#staff-tools-on-a-phone) and built in step 7.

**Studio:** the open window is the real game again, not the recovered copy. The work above is not saved to Roblox until Cody presses Ctrl+S. [Heavy-test rules since the crash](TESTING.md#heavy-tests).

**To get the old waiting screen back:** set the attribute `WarRoom` to false on Workspace.

**The switch for the weak-phone map:** `;smallmap off` in a match, or the attribute `SmallMapCopy` set to false on Workspace in Studio. [How](superpowers/specs/2026-12-24-zoom-limit-and-corner-map.md#in-the-game-now).

**Cody's rule since 2026-12-24:** push finished work and proposals to GitHub before reporting them to him, so they can be reviewed.

## Waiting on Cody

0. **Three things now:**
   - **Press Ctrl+S** in Studio. The finished room and the new screens are not saved to Roblox until then.
   - **Look at [GUI steps 2 and 3](superpowers/specs/2026-12-24-phone-first-gui-design.md#steps-2-and-3-the-real-screens)** and say yes or what to change. Step 4 waits for it.
   - **Choose what to do about the small x** that takes a staff rank away on one tap: [three choices](superpowers/specs/2026-12-24-phone-first-gui-design.md#staff-tools-on-a-phone).
   **To look at in Studio:** the ruler and the waiting room (RULER-01, ROOM-01): press Play.
   **In his bulk test:** the corner map (CORNER-01), the weak-phone map (MAP-LOW-01) and many armies close together (ARMY-03), the last two on a real phone after publishing.
1. **What you tested.** On 2026-12-24 Cody said he has saved, published and "tested lots of things, so it's all good to go". He did not name the tests, so the checks below stay open until he says which ones passed.
2. **The live checks**, any not done yet: real censoring first (MOD-FILTER-LIVE), then staff Join, the lobby with a second account, and a real phone.
3. **Drag the map** on the published game, zoomed out and at medium zoom, on a computer and a phone: names should stay steady, and badges, alerts and the action ring should keep up (MAP-NAMES-01).
4. **Try joining with no free land** (LANDLESS-01): run `;fillmap`, then have a second account join, or leave and come back yourself. `;fillmap off` undoes it.
5. **Loading screen, after publishing:** join on a computer and a real phone and say how long it stays (LOAD-01); move between the lobby and a match, press Play again and start a match with a second account (LOAD-02). Then the agent finds what takes the 13 seconds.
6. **After publishing, join with a second account that has no rank** and confirm no Kohl's VIP notice or panel appears (KOHL-VIP-01).
7. **Sounds.** First a yes or no to uploading the one file of small interface sounds (clicks, the message chime, the offer chime, the refusal knock, building finished); until then those stay silent. Then, after publishing: open Device from the menu, press Sound check and click Next through all 38 steps to judge the mix (SOUND-01); move a slider, leave, come back and check it stayed (SOUND-02); try the sliders on a real phone. Design: [sound design](superpowers/specs/2026-12-20-sound-design.md).
8. **Take back a lord's province** (TAKEBACK-01), in your next playtest: appoint a lord and check the appoint screen shows the price; select the lord's land and press Take back; check the troops that return, that the other players see "… took back …", that a second take-back or a land purchase waits 3 minutes, and that it is refused while you are in a battle.
9. **AI that feels more alive** (AI-ALIVE-01), same playtest: do the lords' reports, the Favour buildings / Favour the army / Their choice buttons and the AI rulers' lines read well, and are they rare enough?
10. **A 6-AI match.** Play one with D, E and C in it; then we revisit AI rulers fighting each other (B). A and B are left out for now.

11. **Parts 2 to 4 of the [armies design](superpowers/specs/2026-12-24-armies-capture-succession-design.md)** (capture, succession, dungeon) are not approved. Before Part 3, the agent shows when a captor would choose ransom over execution.

What Cody has accepted, tried, or not yet seen: [log/ACCEPTED.md](log/ACCEPTED.md). Most December features are built and agent-tested but not yet accepted. Every open check: [OPEN_CHECKS.md](OPEN_CHECKS.md).

## Next planned work

All of it is the roadmap's "Now".

1. The GUI, step by step, each shown to Cody. Next, once he accepts steps 2 and 3, is step 4: the province menu, sending an army, marching armies.
2. The win screen and the replay, in GUI step 6.
3. Fog of war: the edge test, together with faster ship routes and repainting a province.
4. Cody names what he tested on the published game. Then beta testers.

**Reminder:** when marching armies, capture and succession, and the win screen are all finished, remind Cody about the [walk-around lobby idea](superpowers/specs/2026-12-24-walk-around-lobby-brief.md).

Built on 2026-12-20 and agent-tested; Cody has not said which of these he tried: the sound design (music, ambience, event sounds, each player's volume sliders); taking back a lord's province for a price; lords' reports; the lord's Build or Arm choice; AI rulers' lines; report reasons readable after the author leaves; betrayal as the only way to leave a liege; a vassal's land defending like an independent ruler's (he confirmed the rule: no 9% on defence, AI lords unchanged); joining with no free land by picking a ruler to serve (he ruled: a vassal with no land cannot betray).

New AI features are paused. Visiting provinces, hosted events, day and night, and consoles are ideas only. Full order: [ROADMAP.md](ROADMAP.md).

## Known problems

- On a phone, "+700 in battle" runs off the end of the top bar at normal text size, and "+100 away" at the largest. "+40/min" also runs into "Prestige".
- The weak-phone map has small steps along the shore, and thin dark lines between ground pieces close up. It has not been on a real phone.
- **On a phone, the reason box of Report a player sits under the keyboard,** and staff buttons are small. Fixed in GUI step 7.
- New screens: on the smallest phone at the largest text the battle window's troop choices need scrolling (same on the old screens). Fixed in GUI step 4.
- In the war room the bar hides the top of the boards from afar. A name can cover part of the wall map when someone stands in front of it.
- Sixteen finished rulers have not been measured on a real phone.
- Big maps load too slowly today: about 42 seconds for 96 provinces, mostly ship routes.
- Close up at high graphics, the grass hides the soldiers' legs.
- How the soldiers run on a real phone is not measured; a simulated phone uses the PC's speed.
- The take-back notice to other players has only been seen by one Studio player.
- The small interface sounds are silent until their file is uploaded.
- Nobody has heard the mix. Volumes were set from each recording's measured peak, not by ear.
- Each music state has one track (the vote picked one), so a long war or final stretch repeats it.
- Three server-wide admin sound settings now do nothing: Interaction, Notification and Warning volume. Hover sounds are gone.
- Not seen in a scripted Studio match: setting sail, a council vote, defeat, a message from another player.
- Neither sound library has a real horse. A CC0 one to upload is Cody's call, later.
- Between two servers the loading screen is a still picture, and that part has only been read about, not seen.
- Kohl's VIP offer is off, but not yet seen by a player with no rank.
- In Studio the game needs about 13 seconds to be ready, close to the loading screen's 20-second limit. Real load times are not measured.
- Rejoining a match gives a fresh ruler; the old land is not returned.
- The pick-a-ruler card has not been seen with the largest text size.
- Notices cover part of the map key on a computer screen.
- The moderation and admin windows have not been checked on a phone.
- A staff join ticket lasts 3 minutes and is not tied to one match.
- The compile tool lives only on Cody's PC (`tmp/` is not in Git).

## Where things are

Rules, such as alliances: [DESIGN.md](DESIGN.md#diplomacy-and-alliances). Testing the lobby: [TESTING.md](TESTING.md#lobby-and-match-servers). Latest work log: [log/2026-12.md](log/2026-12.md).
