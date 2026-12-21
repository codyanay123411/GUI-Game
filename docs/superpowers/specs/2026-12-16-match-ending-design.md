# Match ending: less land to win as time runs out

Status: **replaced by the approved [lobby design](2026-12-16-lobby-design.md).** First turned down, 2026-12-16. The Director ruled against a time limit for now: it limits players. Once there is a lobby, players choose the match length there, such as 30 minutes or an hour. Kept as a starting point for that; the times below would then follow the chosen length.

## Why

[Game Design](../../archive/2026-12/GAME_DESIGN.md#match-structure) says a match should reach a meaningful end in about 30 minutes. Nothing makes that happen: you win by holding 23 of 32 provinces, however long it takes. In simulation only 6 to 32% of matches end within 30 minutes. An ending is also needed before a lobby, because a lobby has to send players into matches that finish.

## How it plays

For 20 minutes nothing changes. Then the land you need starts to drop. The top bar shows **"14 of 20 provinces to win · 16 in 1:45"**. Everyone hears **"Vee wins in 2 minutes unless someone takes their land!"**, so the others team up, attack, or race past.

## Proposed: rules

| Match time | Provinces needed on Vale |
| --- | --- |
| 0:00 | 23, as today |
| 20:00 | 20 |
| 22:00 | 16 |
| 24:00 | 13 |
| 26:00 | 10 |
| 28:00 and later | 8 |

1. **The first realm to have enough land wins.** Land counts exactly as it does now: yours, your vassals' in full, and a third for AI lords. Vassals share the win, as now.
2. **If two realms have enough,** the bigger one wins. If they're tied, the match goes on until one pulls ahead.
3. **8 is the lowest it goes.** If nobody has 8, the match goes on until someone does.
4. **AI rulers can't win.** They stop at 3 provinces.
5. **The clock starts when the first player is in,** and starts over with each new match.

## Proposed: what players see

- **Top bar:** the land needed now. From 18:00 it adds the next number and a countdown.
- **Messages to everyone:** at 18:00, "In 2 minutes, winning takes only 20 provinces." At each drop, the new number and who is closest. If a realm already has enough for the next drop, the message names them and the time left.
- **Result card:** the same card, with the land that was needed and how long the match lasted.

Realm sizes are already public on the map and in the player list, so no secret is given away.

## Balance

Simulated, 400 matches a row with three AI rulers and regions. The share of matches finished by 30 minutes:

| Players | Today | Only 16 needed all match | **Drops from 20:00** | Typical end, today → new |
| --- | --- | --- | --- | --- |
| 1 | 6% | 56% | **93%** | 40 → 24 min |
| 2 | 16% | 62% | **96%** | 37 → 24 min |
| 3 | 23% | 68% | **96%** | 35 → 24 min |
| 5 | 32% | 76% | **97%** | 32 → 22 min |

- **It doesn't favor early leaders more than today.** The winner was already ahead at 10 minutes in 81, 76 and 68% of matches with 2, 3 and 5 players, against 83, 77 and 67% today.
- **Wins are usually visible coming.** In 53 to 61% of wins at a drop with 2 or more players, the winner already had enough a minute before.
- **Starting at 15:00 is too early:** about half of matches end by 20 minutes with 2 or more players.
- Long investments pay back less in a shorter match. AI lords cost the most to pay back, so late ones are for defense and land rather than gold.

These compare versions. They don't predict real matches. Simulated players never react to a countdown or team up, so real matches may run longer. Not simulated: two big realms joining late by fealty, which adds their land together and could win at once. That is allowed, because it already is today, and is the main thing to watch.

## Approaches

- **Needed land drops late (recommended):** one way to win for the whole match, a visible countdown, and a last scramble.
- **Stop at 30:00 and the biggest realm wins:** simplest, and also always ends. But it adds a second way to win, runaway matches still drag on to the end, and the last seconds decide everything.
- **Need less land from the start:** easy, but 24 to 44% of matches still run past 30 minutes, and a few end before 15.

## Built for later

The schedule is map data, so a bigger map or a short mode can have its own. The clock lives on the server and doesn't depend on the map screen, so it works the same in 3D, where a battle in progress simply stops when the match ends, as it does now. A lobby can use the same clock to show how far along a match is.

## For the builder

- `victory` in the map config gains a start time, a step length, a step size (a tenth of the map) and a floor (a quarter of it). Maps without them keep today's fixed number. Startup checks the values.
- `Domination.Evaluate` takes the current share, skips AI rulers, and returns no winner on a tie. It is shared, so the screens follow the server's number instead of working out their own.
- `VictoryService` owns the clock and checks at each drop, through the same single path that ends a match. A drop during a capture waits for the capture, as ownership changes do.
- An emptied server restarts with nobody in it, so `startedAt` can't start the clock there.
- Testers need a way to jump the clock: an AdminBridge command such as `matchtime 19`.
- The countdown on screen uses server time and needs no message every second.

## Build order

1. **The rule and the clock,** the top bar and the tester command.
2. **The messages** and the result card.

## Not in this version

Other ways to win, rewards, blocking late fealty, a lobby, and sounds or music for the last minutes.

## Done when

- Each drop happens on time, and the server and every screen show the same number.
- A match ends once, with the right winner, at a drop, by capture, by fealty and after a tie.
- Nobody wins from a tie, an AI ruler never wins, and nobody wins below 8 provinces.
- Restarting, an emptied server and joining late all show the right time.
- It reads well at the largest text size.
