# Lobby: pick a match, gather, start together

Status: **approved, 2026-12-16.** All three steps are built ([evidence](../../archive/2026-12/PROGRESS.md)), except the check on the published game.

## Why

Version 0.5 needs a full loop: open the game, choose or host a match, play it to a winner, and go again. Today everyone lands in the same running match, with no say in its length or settings.

## How it plays

1. **Lobby.** The game opens on a menu over the 3D map. **Play** finds you a match. **Host** opens your own. Below them is a list of open matches.
2. **Waiting room.** Joining puts you in that match's own server, before it begins. You see who is there, the settings and the chat. The map loads while you wait. Nobody owns land yet.
3. **Start.** Everyone gets their land at the same moment, apart from each other.
4. **The end.** The result card offers **Play again** (the same vote as today, then back to this match's waiting room) and **Lobby**.

## Settings the host picks

| Setting | Choices | Starts on |
| --- | --- | --- |
| Map | Vale. Later maps appear here by themselves | Vale |
| Length | 30 minutes, 1 hour, no limit | 30 minutes |
| AI rulers | None, 3, 6 | 3 |
| Players | Up to 4, 8, 12 or 16 | 12 |
| Who can join | Anyone, friends, invite only | Anyone |
| Join after the start | Yes, no | Yes |

The host can change them until the start. Everyone in the waiting room sees the change at once. 16 is the most because Vale has 32 provinces, so each ruler has room to grow.

## Rules

1. **Hosted matches start when the host says so.** The host can also remove someone while waiting. If the host leaves, the person who has waited longest takes over.
2. **Play** joins the fullest waiting match open to anyone. If there is none, it joins a running one that still takes players and is less than a third of the way through. Otherwise it opens a new match with the settings above.
3. **Matches opened by Play have no host.** They start when everyone is ready, or 45 seconds after a second player arrives. Someone alone can start whenever they like.
4. **Friends** means friends of the host. **Invite only** matches never show in the list.
5. **Invites** use Roblox's own invite window and lead to the same waiting room.
6. **Dropped out?** The lobby shows **Return to match** while it is still running. Today's rule stays: you come back as a new ruler.
7. **A match with a time limit always heads for a winner.** See below.

## Proposed: how a timed match ends

The earlier [match ending design](2026-12-16-match-ending-design.md), now following the length the host picked. For the first two thirds nothing changes. Then winning takes less land, in steps everyone sees coming:

| 30 minutes | 1 hour | Provinces needed on Vale |
| --- | --- | --- |
| 0:00 | 0:00 | 23, as today |
| 20:00 | 40:00 | 20 |
| 22:00 | 44:00 | 16 |
| 24:00 | 48:00 | 13 |
| 26:00 | 52:00 | 10 |
| 28:00 | 56:00 | 8 |

A tie goes on until one realm pulls ahead. AI rulers can't win. With **no limit**, 23 provinces wins at any time, as today.

## Balance

Simulated, 200 matches for each group size with 3 AI rulers:

| Players | No limit: over in 30 min | 30-minute match: over in time | 30-minute match: usual end | 1-hour match: usual end |
| --- | --- | --- | --- | --- |
| 2 | 36% | 100% | 24 min | 32 min |
| 4 | 44% | 98% | 22 min | 31 min |
| 8 | 67% | 100% | 21 min | 26 min |
| 12 | 51% | 98% | 22 min | 30 min |
| 16 | 13% | 93% | 24 min | 39 min |

- With none or 6 AI rulers, 91 to 100% of 30-minute matches still end in time.
- **An hour is a limit, not a promise.** Many 1-hour matches are won by land at about the half-hour.
- These compare versions. Simulated players never team up or react to a countdown, so real matches may run longer.

## What it looks like

The same dark panels, gold buttons and text as the rest of the game. Gold means it works now, dark means it doesn't. Match names come from the host, such as "Vee's match", so nobody types a name that needs filtering. A row in the list shows the host, players, length, and Waiting or how far along it is.

## Approaches

- **Each match has its own waiting room (recommended).** You move servers once. The map loads while you wait, settings never have to be passed between servers, and Play again is the same room.
- **Wait in the lobby, then move everyone together.** The usual Roblox way. Everyone stares at a loading screen at the start, anyone whose move fails misses it, and players in different lobby servers have to be brought together first.
- **A 3D hall you walk around in.** Nice later, and it could replace the menu's background without changing anything under it. It adds a lot of work and slows down getting into a match.

**One Roblox place for both,** rather than a separate lobby place: one thing to publish, and the lobby and matches can never be on different versions.

## Built for later

- **New maps** appear in the map setting once added to the map list.
- **AI betrayal, seasons and other rules** can become settings in the same table.
- **Visiting in 3D** happens inside a match, so it isn't affected.
- **Coming back to your own land after dropping out** needs its own design. It matters more once matches are longer, and is the follow-up I'd pick first.

## For the builder

- Server kind: `PrivateServerId ~= "" and PrivateServerOwnerId == 0` is a match; anything else is a lobby. Player-bought private servers are lobbies and need `VipServerId` on the way back. Studio leaves both empty, so Play in Studio stays a match, with a Studio-only switch to open the lobby (the attribute `StudioLobby` on ServerScriptService).
- A lobby server starts only the lobby, moderation, admin and settings services. Match services need a match. *Built differently:* every service starts, and the lobby stays in the waiting phase for good.
- Move players with `TeleportOptions.ReservedServerId`, a new ID for each match made on the server. Retry failures and say so on screen. Kohl's `SafeTeleport` also retries, as `StaffServerService` already handles.
- The waiting room is a new `MatchState` phase. Nothing may change the match in it. Starting goes through the same reset as Play again, which already gives out land to everyone at once. It reads the settings first.
- Wait for `Player.Presence` to be `Connected` before counting someone as ready or giving them land.
- Each match publishes a row to a MemoryStore sorted map with an expiry, like `StaffServerService`'s list. Clients get a short public key, never the server ID. Invite-only rows are never sent to clients.
- The host's first settings wait in a MemoryStore hash map under the match ID (built: under the player's ID). Nothing from teleport data or a client is trusted beyond looking that up. If they can't be read, the match opens with the normal settings and says so.
- The match checks for itself who may join: full, friends, invited, removed, or started without late joining. Anyone refused goes back to the lobby with the reason.
- An invite carries a key made by the server, good for that match only.
- Everyone in the waiting room needs a chat. Public chat today assumes every sender is a ruler.
- `;newserver` keeps working and opens a match with the normal settings. Restarting an emptied match is only needed outside match servers.
- `AIRulerConfig.Count` and the map's `victory` become the defaults that settings replace. Server code checks every value against the allowed choices.

## Build order

1. **Waiting room, settings and the ending,** in one server. Useful at once, even before the lobby exists.
2. **The lobby:** list, Host, joining, moving between servers, Return to match and going back.
3. **Play, invites and polish,** then a check on the published game.

Studio can now test moves between servers. Invites, friends and player-bought private servers need the published game, which needs the Director's request.

## Not in this version

Ranked play, skill matching, parties kept together across matches, starting gold or speed settings, passwords, spectators, rewards, and a walkable lobby.

## Done when

- Two people who never met can open the game, end up in one match, and play to a winner without an admin.
- Each setting does what it says, and the server refuses any other value.
- A full, private or closed match can't be entered by any route, and its ID never reaches a player who isn't in it.
- A failed move leaves the player where they were, with a message and a way to try again.
- The host leaving, everyone leaving, and joining at the moment of the start all end well.
- Lobby and waiting room read well at the largest text size.
