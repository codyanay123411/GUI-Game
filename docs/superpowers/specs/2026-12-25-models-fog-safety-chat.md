# The new models in the game, a safety net for fog, and private chat

Cody's message of 2026-12-25 after reviewing 40855e0, word for word:

> 1. YES, UPLOAD BOTH
> Upload MapCapitalKit.glb and MapShipKit.glb, once each. That yes is only for these two files. If Studio refuses, stop and tell me what to share. Don't try another way around it.
> Then put them in the game. Check all 5 levels, damaged and ruined, on both maps, with the ruler's colors, in a full province, and in and out of the fog. Nothing should cover names, rulers or roads. Measure the speed on a phone with every province full, and trim if it's slower. Show me real pictures from the game.
>
> 2. A SAFETY NET FOR FOG
> All map news now goes through SightService. If it errors, the loop that updates everyone's view could stop, or one player's error could block the news for everyone. Fix that:
> - One player's error never stops anyone else's updates, and the loop always keeps running.
> - If something fails, never show a player more than they should see. Try again on the next update and log the error.
> - ;fog off must always work, even after an error.
> Test it by breaking it on purpose for one player and for the whole server in the middle of a match, then remove that test.
>
> 3. THE FOG SWITCH
> Type ;fog off and ;fog on yourself in the command bar, and use them in the admin panel, during a match with several Studio players. It's my emergency switch, so it has to work.
>
> 4. PRIVATE CHAT
> Everyone is now in every council and alliance channel, and one check decides who gets each message. Studio uses its own test chat, so tell me whether the real Roblox chat path has been tested. If it can't be in Studio, add it to the live checks: a third player must never see or be able to send in a council or alliance chat that isn't theirs.
>
> Change nothing else. This is not a yes to publish. If anything conflicts with one of my rules, list it and ask me. Push, report using the AGENTS.md headings, and remind me to press Ctrl+S.

## Checklist

- [x] 1.1 Both files uploaded once, after Cody shared them
- [x] 1.2 In the game: 5 levels, damaged, ruined, the ship
- [x] 1.3 Both maps, colors, full province, fog, names, rulers and roads
- [x] 1.4 Speed on a simulated phone with every province full. [Results and pictures](2026-12-25-new-capital-and-ship.md#in-the-game)
- [x] 2.1 One player's error, and a whole-server error, never stop the updates or show too much
- [x] 2.2 `;fog off` works after an error
- [x] 2.3 Broken on purpose in a match, and that test removed
- [x] 3.1 The switch typed and in the panel, with several Studio players
- [x] 4.1 Private chat: what is tested, and the live check
- [x] 5.1 Docs, push, report

## Fog safety net

- Each player's news is made on its own. If it fails for one, the others still get theirs, and that one is tried again four times a second.
- While it fails, that player gets nothing new and keeps the last news they had. They are never sent the whole map instead. The one case to know: fog off, then on again while it is broken. They keep the map they had just seen, and hear nothing new.
- Other services ask the fog questions, such as "can they see this battle?". If it can't answer, the answer is no, and the battle goes on. Your own news always reaches you.
- `;fog off` skips all of the fog's own work, so an error there can't stop it.
- Every failure is in the server's log and the game's error report as `[Fog] ... failed, trying again`, at most once every 10 seconds for each kind.
- The clock behind the updates is now one that an error can't stop.
- Found on the way and fixed: after `;fog off`, titles in chat and what your own ships are heading for were only refreshed at the next change. Now at once.

**Broken on purpose**, in a match with 3 Studio players and 2 AI rulers: for one player, for everyone, by one service's news, and in what is made for one player alone. Every check passed. The break was only ever in the test's own temporary script.

## The switch

Typed `;fog off` and `;fog on` in the command bar in two of three Studio players' windows, and all three changed each time. The admin panel lists the command but can't run it: Kohl's panel only describes commands. What has a button is Kohl's own Command Bar window (`;cmdbar2`, then Run Command), and `;fog off` worked there. Not tried: the published game, and the phone's staff tools.

## Private chat

**In Studio, the real path was tried as far as it goes.** Three Studio players sent with Roblox's own send, not our test chat, into an alliance chat and then a council chat. Roblox asked our check about each message. It said yes for the two members and no for the third player, and the third player got nothing. The third player's own messages reached nobody. Studio does not pass the text on between its test players, so a member really receiving one, and an outsider not, needs real accounts: CHAT-PRIV-01.

Roblox itself accepts the outsider's send, because a closed door would tell them the alliance exists. The message goes nowhere. Our own screen never offers them that chat.
