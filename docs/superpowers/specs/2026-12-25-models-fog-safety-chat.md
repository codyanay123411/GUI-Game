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

- [ ] 1.1 Both files uploaded once
- [ ] 1.2 In the game: 5 levels, damaged, ruined, the ship
- [ ] 1.3 Both maps, colors, full province, fog, names, rulers and roads
- [ ] 1.4 Speed on a phone with every province full
- [ ] 2.1 One player's error, and a whole-server error, never stop the updates or show too much
- [ ] 2.2 `;fog off` works after an error
- [ ] 2.3 Broken on purpose in a match, and that test removed
- [ ] 3.1 The switch typed and in the panel, with several Studio players
- [ ] 4.1 Private chat: what is tested, and the live check
- [ ] 5.1 Docs, push, report
