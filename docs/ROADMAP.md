# Roadmap

The order of work, set by Cody. Only "Now" may be built without asking. Current rules are in [DESIGN.md](DESIGN.md); what is built and waiting is in [STATUS.md](STATUS.md).

**Direction (Cody, 2026-12-16):** players are the game. New AI features are paused, and what exists is enough to fill empty seats. Polish the interface, then keep turning the map into a 3D campaign map in the manner of Mount & Blade II: Bannerlord. [Ruling](log/DECISIONS.md#2026-12-16--ai-stays-where-it-is-players-are-the-game).

**Any map (Cody, 2026-12-24):** "everything you build or design must work on any map." [What a new map needs](ARCHITECTURE.md#a-new-map).

**Where this is heading:** version 0.5 is the first serious playtest: a finished lobby, a full game loop, and one map with all its settings. Version 1.0 is the release. The first real playtest means a published server, real people, one whole match of about 30 minutes and a clear winner. Studio sessions do not count as that.

## Now

1. **Report reasons after the author leaves.** Built and passed in Studio on 2026-12-20. Real censoring is checked first thing after publishing.
2. **Joining with no free land.** Built and passed in Studio on 2026-12-20, with the liege rule and vassal defence. [Rule](DESIGN.md#joining-late-with-no-free-land). Waiting for Cody's test.
3. **Marching armies, Part 1.** Steps 1 and 2 (sent armies, speeds, soldiers in columns) are accepted; a real phone is still to be tried. Step 3 (+10% for leading, vassals riding along) comes after. [Design](superpowers/specs/2026-12-24-armies-capture-succession-design.md), [look](superpowers/specs/2026-12-24-army-look.md).
4. **The map on weak phones, and the corner map.** Both built on 2026-12-24; Cody tests them in bulk with friends, then a real cheap phone. [What was built, and the switch](superpowers/specs/2026-12-24-zoom-limit-and-corner-map.md).
5. **The war room, then the win screen in the same room.** Step 2, the waiting room, is built with plain blocks and plain figures and waits for Cody to look. Then the finished room, the result and the replay. Each step is shown to him before the next; uploads need their own yes. [Room](superpowers/specs/2026-12-24-war-room-design.md), [win screen](superpowers/specs/2026-12-24-win-screen-design.md).
   - **The ruler character** for every 3D place: made in Blender, waits for his look and then for a yes to upload. [Pictures](superpowers/specs/2026-12-24-ruler-character.md).
   - **Fog of war**, after the war room. Approved. It starts with the edge test, shown to Cody before anything else. [Design](superpowers/specs/2026-12-24-fog-of-war-design.md).
6. **Live test of what is built.** Cody publishes, then tries the lobby, real invites, the phone layout and staff joins on the live game. Fix what that finds.
7. **Beta testers**, once the phone layout holds up on a real phone.

## Next

Asked for by Cody, waiting for his go-ahead or a design.

- **Admin server list, the rest.** Each match's settings (length, AI rulers, player limit, who can join, joining late) behind a button on its row, and a more polished look. Lobby and match labels and a working Join are done.
- **Captured rulers, succession and the dungeon.** Parts 2 to 4 of the [design](superpowers/specs/2026-12-24-armies-capture-succession-design.md), not approved. Before Part 3, show Cody when a captor would choose ransom over execution.
- **Interface polish, from Cody's playtests.** Saved for later on 2026-12-24; not to be started until he says go. Other screens follow, one at a time.
  - "The army screens and buttons should feel more in line with the rest of the GUI."
  - "The pop-up notifications in the center of the screen aren't consistent. Some have different styles and different colors. I want them to feel like one set."
  - Added 2026-12-24: pop-ups and alerts must never cover each other or other parts of the GUI. "In your own test screenshot, 'The battle for Stoneford has begun!' sits on another box and covers the map key, and the red ! covers the start of 'Your army: 900 fighting at Stoneford'." Check it on computer, phone and the largest text size.
  - Added 2026-12-24: the news line and the "answer now" spot from the [GUI proposal](superpowers/specs/2026-12-24-gui-overhaul-proposal.md), "not the full frame". They come after the pop-up list below.
  - His order: "When I say go, start by finding every center-screen pop-up in the game and showing me them side by side with what's different. Then propose one style. Don't change any until I approve it."
- **Sound: music and effects.** Built 2026-12-20 from the testers' votes; the interface sounds wait for an upload, and the mix waits for Cody's ear: [sound design](superpowers/specs/2026-12-20-sound-design.md).
- **3D map, next steps.** Each needs its own design and approval. Roads and paths must stay clear of mountains on every map, present and future.

## Later

Cody's ideas, written down so they are not lost. None is approved to build.

- **A walk-around lobby with Casual, Ranked, Tournaments and Campaign.** A medieval place players hang out in, with an Elo rating to climb and something to play alone. [Cody's full brief](superpowers/specs/2026-12-24-walk-around-lobby-brief.md). **Remind him when marching armies, capture and succession, and the win screen are finished; propose the design once he says go.**
- **Visiting a province.** A Visit button takes the ruler into the province in 3D, with more detailed buildings for each level, made for walking around in. On a phone the map shrinks to the top left and Roblox's walking controls turn on; they are off everywhere else.
  - Added 2026-12-24: wherever a ruler visits, a castle or their Capital, their army is there, standing in formation at rest. The ruler can walk around and salute them. Show a limited number of soldiers, since some players could reach 10,000 troops. If the ruler attacks while visiting, the troops break formation and march out, and he gets to watch.
- **Hosted events.** A ruler invites others to their Capital or a castle, and builds the event from multiple-choice questions, about three categories of four. A Capital costs more to host at than a castle, because of guards and the risk of assassination. A council meeting is one example.
- **Falling behind.** If the match keeps running while some players sit in a meeting or fight a battle in 3D, everyone else gets ahead. Any design for visiting, events or 3D battles must answer this first.
- **The hybrid game.** Players alternate between the map and a regular 3D Roblox world. No open world: 3D only at places and at battles in progress, with the map as the overworld. Bannerlord is the reference for battles, for meeting AI rulers in conversation and for walking into castles. People may live and work in the castles and farms.
- **Places built from kits.** Places, and later whole maps, assembled by generators from shared pieces, for variety without poor performance.
- **More maps.** Several maps, each with stable geography. The game is ready for them: [what a new map needs](ARCHITECTURE.md#a-new-map).
- **Skins and a currency (2026-12-24).** Players earn an in-game currency by playing, from tournaments and from the leaderboard, or buy it with Robux, and spend it on skins for their ruler. Skins might give a small bonus; that is not decided, and it has to stay balanced. The ruler character is built so its look can be swapped.
- **Rulers choosing their council**, war and treaty votes, titles, claims and laws.
- **Consoles and controllers.** Undecided. A medium-sized job: a pointer for picking land, every menu usable with a d-pad, a TV layout and button hints. Best done after the beta, once the screens settle. It would also cover handhelds.

## Put off

- **Day, night and seasons** on the 3D map. [Ruling](log/DECISIONS.md#2026-12-16--roads-first-seasons-later).
- **New AI features**, including AI betrayal beyond what is built and AI making deals.

## Future, not scheduled

The long-term systems from the original vision: dynasties, succession, religion, traits, schemes and the other ways to win. They are listed in [DESIGN.md](DESIGN.md#future-not-scheduled).

## History

The October roadmap, with its sixteen phases and dated status notes, is in the [archive](archive/2026-12/ROADMAP.md). The older political and AI expansion plan is [there too](archive/2026-12/POLITICAL_EXPANSION_PLAN.md).
