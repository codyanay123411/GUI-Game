# Walk-around lobby: Cody's brief

Status: **an idea, saved 2026-12-24. Not designed, not approved, nothing built.**

**When to come back to it:** once marching armies, capture and succession, and the win screen are finished, remind Cody. Propose the design only when he says go.

The reference is the Roblox game Territories: its systems, never its art, names or exact layout. Cody's screenshots stay out of this public repo because they show other players' names; the descriptions below stand in for them.

## The idea

A 3D walk-around lobby with Casual, Ranked, Tournaments and Campaign.

**Why:** the lobby is a menu today. Cody wants a place players hang out in, with a rating to climb and something to play alone.

**Reference:** Territories' systems, inside a walk-around lobby like Flood Escape's, where you walk up to things to choose what to play.

## What Cody should see

1. **Lobby.** I spawn as my ruler (Cody, 2026-12-24: never a Roblox avatar; [the character](2026-12-24-ruler-character.md)) in a medieval lobby with other players, and clear places to walk to for Multiplayer and Campaign. Multiplayer leads to Casual or Ranked.
2. **Casual.** A few match sizes that suit our game, plus Custom. Picking a size shows "Searching" with a timer and Cancel. Custom lets me pick the map, invite friends or people in the server, add AI rulers, and set teams (allies chosen before the match). Casual never changes Elo.
3. **Ranked.** Free-for-all only. My card shows my Elo, wins, losses, rank and a rating graph, with a Find match button. Beside it are three tabs:
   - **Leaderboard:** top players in order with their Elo, and trophies for the top 3.
   - **Live games:** each match shows every active player with their Elo, the map, time played and a Spectate button. The guide is the reference's two-against-two list (each match is a small block: portraits and names with ratings on stacked lines, map and time under them, one Spectate button at the right), made to work for a full free-for-all.
   - **Tournaments:** events I release, each with its name, live or start time, and player count.
4. **A tournament's page.** Time left, my rank and points, Join Tournament, and two tabs. **Standings** lists each player's result per match and total points. **Games** works like Live games, and also shows each player's place in the tournament.
5. **Campaign.** A map I travel across, with chapters, numbered levels, a boss at the end of each chapter, and my ruler standing at my current level.

## The Elo rule Cody wants

The winner gains the most, and the top 5 council members of the winning realm get a portion because they helped.

## The hard part

- Elo for a free-for-all with vassals, alliances and betrayal. Work out what everyone else gains or loses, including the winner's vassals who aren't on the council. Swearing to the leader near the end must not be a free win, so consider how long someone served. Cover betrayal, being beaten, captured or executed, quitting, joining late, AI rulers, and friends trading wins.
- Live games must stay readable with up to 16 players in one match, on a phone too.
- Spectators could pass secrets to players in the match.
- Enough players per queue while the game is small.
- Tournament scoring for free-for-alls that last 30 minutes or more.
- The lobby must be quick to use and run well on phones. Someone who just wants to play must not have to walk far.
- Campaign needs AI that can challenge a player, and new AI features are paused. Give an outline and what it would need, not a full design.

**Leave room for later:** Cody posts a vote in the Tournaments tab for which event players want next, and maybe in Discord too.

**Must keep:** today's Play, Host, invites, waiting room, match settings and Return to match. Reuse them instead of building a second system.

**Also cover:**

- what gets saved for each player, and what happens if saving fails
- how Cody creates and releases a tournament
- what spectators can see, since troop numbers are hidden
- map choice when there is only one map
- how this fits the ideas for visiting provinces and the dungeon

**Freedom:** suggest numbers, sizes and the lobby layout, and list them. Give 2 or 3 options with a recommendation for anything that changes rules or saves player data.

**Done when (at that step):**

- a plain-language design
- simple pictures of the lobby, the Ranked tabs and a tournament page
- Elo rules with worked examples: the winner, a council member, a vassal not on the council, a last-minute joiner, a betrayer, a loser and a quitter
- a test showing the usual ways to cheat don't pay off
- the campaign outline
- a build order where each step works on its own

If one of these rules seems to conflict with something else, don't drop anything. List it and ask.
