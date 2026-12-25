# Roadmap

The order of work, set by Cody. Only "Now" may be built without asking. Current rules are in [DESIGN.md](DESIGN.md); what is built and waiting is in [STATUS.md](STATUS.md).

**Direction (Cody, 2026-12-16):** players are the game. New AI features are paused, and what exists is enough to fill empty seats. Polish the interface, then keep turning the map into a 3D campaign map in the manner of Mount & Blade II: Bannerlord. [Ruling](log/DECISIONS.md#2026-12-16--ai-stays-where-it-is-players-are-the-game).

**Where this is heading:** version 0.5 is the first serious playtest: a finished lobby, a full game loop, and one map with all its settings. Version 1.0 is the release. The first real playtest means a published server, real people, one whole match of about 30 minutes and a clear winner. Studio sessions do not count as that.

## Now

1. **Report reasons after the author leaves.** Built and passed in Studio on 2026-12-20. Real censoring is checked first thing after publishing.
2. **Joining with no free land.** Built and passed in Studio on 2026-12-20, with the liege rule and vassal defence. [Rule](DESIGN.md#joining-late-with-no-free-land). Waiting for Cody's test.
3. **Marching armies, Part 1.** Approved 2026-12-24. Step 1, sending an army without your ruler, is built and passed in Studio; Cody did a first playtest and has not approved it. Step 2 (soldiers marching in columns with banners) has a [look to approve](superpowers/specs/2026-12-24-army-look.md); it and step 3 (+10% for leading, vassals riding along) come after it. [Design](superpowers/specs/2026-12-24-armies-capture-succession-design.md).
4. **Live test of what is built.** Cody publishes, then tries the lobby, real invites, the phone layout and staff joins on the live game. Fix what that finds.
5. **Beta testers**, once the phone layout holds up on a real phone.

## Next

Asked for by Cody, waiting for his go-ahead or a design.

- **Admin server list, the rest.** Each match's settings (length, AI rulers, player limit, who can join, joining late) behind a button on its row, and a more polished look. Lobby and match labels and a working Join are done.
- **Captured rulers, succession and the dungeon.** Parts 2 to 4 of the [design](superpowers/specs/2026-12-24-armies-capture-succession-design.md), not approved. Before Part 3, show Cody when a captor would choose ransom over execution.
- **The win screen.** A replay, ranks and key moments. [Proposed](superpowers/specs/2026-12-24-win-screen-design.md) on 2026-12-24. Cody answered its 3 choices; not to be built until he says. Now updated for the war room.
- **The war room.** A 3D waiting room with the map on the wall, where a match also ends and replays. [Proposed](superpowers/specs/2026-12-24-war-room-design.md) on 2026-12-24 with 4 questions. Not approved.
- **More interface polish**, one screen at a time.
- **Sound: music and effects.** Built 2026-12-20 from the testers' votes; the interface sounds wait for an upload, and the mix waits for Cody's ear: [sound design](superpowers/specs/2026-12-20-sound-design.md).
- **3D map, next steps.** Each needs its own design and approval. Roads and paths must stay clear of mountains on every map, present and future.

## Later

Cody's ideas, written down so they are not lost. None is approved to build.

- **A walk-around lobby with Casual, Ranked, Tournaments and Campaign.** A medieval place players hang out in, with an Elo rating to climb and something to play alone. [Cody's full brief](superpowers/specs/2026-12-24-walk-around-lobby-brief.md). **Remind him when marching armies, capture and succession, and the win screen are finished; propose the design once he says go.**
- **Visiting a province.** A Visit button takes the ruler into the province in 3D, with more detailed buildings for each level, made for walking around in. On a phone the map shrinks to the top left and Roblox's walking controls turn on; they are off everywhere else.
- **Hosted events.** A ruler invites others to their Capital or a castle, and builds the event from multiple-choice questions, about three categories of four. A Capital costs more to host at than a castle, because of guards and the risk of assassination. A council meeting is one example.
- **Falling behind.** If the match keeps running while some players sit in a meeting or fight a battle in 3D, everyone else gets ahead. Any design for visiting, events or 3D battles must answer this first.
- **The hybrid game.** Players alternate between the map and a regular 3D Roblox world. No open world: 3D only at places and at battles in progress, with the map as the overworld. Bannerlord is the reference for battles, for meeting AI rulers in conversation and for walking into castles. People may live and work in the castles and farms.
- **Places built from kits.** Places, and later whole maps, assembled by generators from shared pieces, for variety without poor performance.
- **More maps.** Several maps, each with stable geography.
- **Rulers choosing their council**, war and treaty votes, titles, claims and laws.
- **Consoles and controllers.** Undecided. A medium-sized job: a pointer for picking land, every menu usable with a d-pad, a TV layout and button hints. Best done after the beta, once the screens settle. It would also cover handhelds.

## Put off

- **Day, night and seasons** on the 3D map. [Ruling](log/DECISIONS.md#2026-12-16--roads-first-seasons-later).
- **New AI features**, including AI betrayal beyond what is built and AI making deals.

## Future, not scheduled

The long-term systems from the original vision: dynasties, succession, religion, traits, schemes and the other ways to win. They are listed in [DESIGN.md](DESIGN.md#future-not-scheduled).

## History

The October roadmap, with its sixteen phases and dated status notes, is in the [archive](archive/2026-12/ROADMAP.md). The older political and AI expansion plan is [there too](archive/2026-12/POLITICAL_EXPANSION_PLAN.md).
