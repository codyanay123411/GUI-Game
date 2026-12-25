# Status

Rewritten at the end of every task. Last rewritten 2026-12-24, after the weak-phone map, the corner map and the test room.

## Where the game is

A playable match from start to finish on one map (Vale, 32 provinces, 3 islands), on a 3D campaign map with a flat-map fallback. Built: a lobby with host, join, Play, invites and return; a waiting room with match settings; matches that end by land or by the clock; ranks and titles; vassals; AI lords and AI rulers; sending an army without your ruler; soldiers marching in columns; alliances; councils and votes; ruler travel; buildings; messages; reports and moderation; the admin panel; and a phone layout.

**Armies are accepted:** "the armies are good, yeah."

New on 2026-12-24, on GitHub and in Studio, tested by the agent alone and **not yet seen by Cody**:

- **Weak phones show all the land.** A device that can't draw the far land sees a small copy of the map when zoomed out. Others keep the map as it was. No zoom limit.
- **The corner map:** bottom right on a computer, under Menu on a phone.
- **War room step 1:** a plain test room, in Studio only, off unless switched on.

Whether any of this is saved or published is up to Cody: **he presses Ctrl+S to keep it.**

**The switch for the weak-phone map:** `;smallmap off` in a match, or the attribute `SmallMapCopy` set to false on Workspace in Studio. [How](superpowers/specs/2026-12-24-zoom-limit-and-corner-map.md#in-the-game-now).

**Cody's rule since 2026-12-24:** push finished work and proposals to GitHub before reporting them to him, so they can be reviewed.

## Waiting on Cody

0. **Press Ctrl+S, then look at three things:** the corner map (CORNER-01), the weak-phone [pictures](superpowers/specs/2026-12-24-zoom-limit-and-corner-map.md#in-the-game-now), and the [test room](superpowers/specs/2026-12-24-war-room-design.md#step-1-the-test-room) (ROOM-01). War room step 2 waits for his word.
   **Answer the [fog of war](superpowers/specs/2026-12-24-fog-of-war-design.md#questions-for-you)** questions, and say whether he likes the [one-frame GUI](superpowers/specs/2026-12-24-gui-overhaul-proposal.md). Neither is approved.
   **On a real phone, after publishing:** a cheap one, zoomed in and out (MAP-LOW-01), and many armies close together (ARMY-03).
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

11. **Uploading the war room's models**, later: that needs its own yes.
12. **Parts 2 to 4 of the [armies design](superpowers/specs/2026-12-24-armies-capture-succession-design.md)** (capture, succession, dungeon) are not approved. Before Part 3, the agent shows when a captor would choose ransom over execution.

What Cody has accepted, tried, or not yet seen: [log/ACCEPTED.md](log/ACCEPTED.md). Most December features are built and agent-tested but not yet accepted. Every open check: [OPEN_CHECKS.md](OPEN_CHECKS.md).

## Next planned work

All of it is the roadmap's "Now".

1. Cody looks at the weak-phone map, the corner map and the test room; fix anything he finds.
2. War room step 2: the waiting room moves in. Then the win screen in the same room. Cody sees each step before the next.
3. Cody names what he tested on the published game. Then beta testers.

Interface polish (army screens, center-screen pop-ups) is saved on the roadmap and waits for his "go".

**Reminder:** when marching armies, capture and succession, and the win screen are all finished, remind Cody about the [walk-around lobby idea](superpowers/specs/2026-12-24-walk-around-lobby-brief.md).

Built on 2026-12-20 and agent-tested; Cody has not said which of these he tried: the sound design (music, ambience, event sounds, each player's volume sliders); taking back a lord's province for a price; lords' reports; the lord's Build or Arm choice; AI rulers' lines; report reasons readable after the author leaves; betrayal as the only way to leave a liege; a vassal's land defending like an independent ruler's (he confirmed the rule: no 9% on defence, AI lords unchanged); joining with no free land by picking a ruler to serve (he ruled: a vassal with no land cannot betray).

New AI features are paused. Visiting provinces, hosted events, day and night, and consoles are ideas only. Full order: [ROADMAP.md](ROADMAP.md).

## Known problems

- On a phone, "+700 in battle" runs off the end of the top bar at normal text size, and "+100 away" at the largest. "+40/min" also runs into "Prestige".
- The weak-phone map has small steps along the shore, and thin dark lines between ground pieces close up. It has not been on a real phone.
- Entering the test room for the first time stutters once, for less than a fifth of a second.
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
