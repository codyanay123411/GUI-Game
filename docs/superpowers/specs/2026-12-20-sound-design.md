# Sound design: music and effects

**Status: built on 2026-12-20 from the sound-board votes (ties settled by Cody's own vote). The small interface sounds are made from code as one file and wait for an upload. The drum-and-drone tension layer was dropped by the ruling in section 4 (code-made sounds only for clicks and chimes). Nobody has heard the mix yet.**

Cody asked for a sound overhaul so the game sounds as good as it now looks. Key moments should feel big, the interface should feel responsive, and tension should build through a match, without anything getting annoying over 30 minutes.

Feel: Bannerlord and Total War (drums, horns, war ambience). Craft: Ghost of Tsushima (nature sets the mood, sound tells you what is happening). Structure: Civilization 6 (music that builds as the game goes on) and Crusader Kings 3 (calm, clear interface and notice sounds).

## 1. What the game has today

- **Eight interface sounds**, played by `GuiSounds`: Click, Select, Open, Close, Confirm, Hover (off), Error, Notification.
- **All eight are Kohl's Admin's stock sounds**, borrowed by asset number. They work, but they are not ours: if Kohl's project removes or locks them, ours go silent. They also sound like an admin panel, not a feudal game.
- **No music, no ambience, no battle or map sound.**
- **Two events borrow the wrong sound:** an attack on you plays the *Error* sound, and every message, offer and lord event plays the same *Notification* sound.
- **Players cannot change volume.** The seven audio settings are server-wide and only the game creator can change them, in the admin Settings window.
- **No variation.** Each sound is one recording played the same way every time.

Events with no sound at all: everything under Map, Battle, Politics and Match in the next section.

## 2. Every event that should have a sound

"How often" is an estimate for one player in a 30-minute match, from the rules. It is not measured. Loudness: **quiet** (barely there), **medium**, **big** (the moment).

### Interface

| Event | How often | Loudness | Notes |
| --- | --- | --- | --- |
| Button press | 200 to 400 | quiet | 4 variants, small pitch change each time |
| Tab or panel open / close | 60 to 120 | quiet | Soft parchment or wood, not a beep |
| Confirm (spend, send, accept) | 20 to 40 | medium | Seal stamp |
| Refused action | 5 to 20 | quiet | Dull knock. Never harsh |
| Hover | hundreds | off | Stays off by default |
| Message received | 10 to 60 | quiet | One sound per 5 seconds at most |
| Offer arrives (alliance, pact, vassal) | 2 to 8 | medium | Has a 30-second clock, so it must be noticed |
| Slider, toggle, list scroll | many | silent | No sound |

### Map

| Event | How often | Loudness | Notes |
| --- | --- | --- | --- |
| Select a province | 80 to 150 | quiet | 3 variants |
| Ruler sets out (ride or sail) | 20 to 40 | quiet | Hooves or oars, short |
| Ruler arrives | 20 to 40 | silent or very quiet | Only if the screen is looking there |
| Building started | 5 to 15 | quiet | Hammer |
| Building finished | 5 to 15 | medium | Short bright cue |
| Land bought or given | 3 to 10 | medium | Coins, or seal |
| Zooming and moving the map | constant | ambience only | See ambience below |

### Battle

| Event | How often | Loudness | Notes |
| --- | --- | --- | --- |
| You declare war | 6 to 15 | medium | One drum hit and a short horn |
| War declared on you | 3 to 10 | big | The horn call. Replaces the Error sound |
| Battle joined (armies meet) | 6 to 20 | medium | Clash, only for battles you are in |
| Battle going on | minutes at a time | ambience | A distant battle bed, louder when the screen is near it |
| Ally asks for help | 1 to 5 | medium | |
| You win a battle | 5 to 12 | big | Drums and a rising horn, 2 to 3 seconds |
| You lose a battle | 3 to 8 | medium | Low, short. Not punishing |
| Province captured from you | 3 to 8 | medium | Shares the "lose" family |
| Capital taken (you are beaten) | 0 to 2 | big | |
| Other people's battles | 20 to 60 | silent | Seen on the map, not heard, unless the screen is close |

### Politics

| Event | How often | Loudness | Notes |
| --- | --- | --- | --- |
| New title or rank | 1 to 4 | big | Fanfare, 3 seconds |
| A vassal swears to you | 1 to 5 | medium | |
| You swear to a liege | 0 to 2 | medium | |
| Betrayal (yours, or against you) | 0 to 2 | big | The one dissonant sound in the game |
| Alliance or pact made | 1 to 4 | medium | |
| Alliance or pact ended | 1 to 4 | quiet | |
| Council vote called | 2 to 6 | medium | Gavel or bell |
| Council vote result | 2 to 6 | quiet | |
| AI lord joins or leaves you | 2 to 8 | quiet | |

### Match start and end

| Event | How often | Loudness | Notes |
| --- | --- | --- | --- |
| Loading screen | each join | music only | Calm theme, fades with the screen |
| Lobby and waiting room | between matches | music only | Calm theme, lower |
| Player joins the waiting room | a few | quiet | |
| Match starts | once | big | Horns over the loading screen lifting |
| Land needed to win drops | 3 to 6, late | medium | Bell toll. Also raises the music |
| Final five minutes | once | big | Single deep drum, music changes |
| Victory | once | big | The largest sound in the game |
| Defeat (someone else wins) | once | medium | |
| Play again vote | once | quiet | |

## 3. Music plan

**The idea.** Three states that follow how the match feels, with a crossfade of about 4 seconds between them.

| State | When | Sound |
| --- | --- | --- |
| **Calm** | Lobby, waiting room, and in a match while you are at peace | Sparse strings, lute, low choir. Long gaps of silence with only nature underneath |
| **War** | You are in a battle, or your land is under attack. Holds for 20 seconds after it ends so it does not flicker | Drums and low brass |
| **Final** | The last 5 minutes of a timed match, or when any realm is close to the land needed to win | Faster drums, higher tension. Stays until the match ends |

**How it builds like Civilization 6.** True stacked layers need recordings made to line up, which library music is not. So the build-up comes from two things that do not need to line up:

- **A drum and drone layer of our own**, with no fixed tempo, added on top of whatever track is playing. Its loudness follows a single "tension" number from 0 to 1: your battles, land lost recently, and the match clock. Early game it is silent; late game it never fully leaves.
- **Which tracks may play** widens as the match goes on: the first third uses only the sparsest calm tracks, the last third allows the fullest.

**Tracks end; they do not loop (measured 2026-12-20).** Every one of the 12 music options fades to silence in its last 1 to 3 seconds. So music is a playlist, not a loop: a track plays once to its own ending, then silence (calm) or the next track of that state after a 2-second overlap (war and final). A change of state crossfades over 4 seconds wherever the track is. Ambience that fades at its ends (the sea options) is looped with two players overlapping by 3 seconds; steady ambience loops as it is.

**Not getting tired of it.**

- 3 to 4 tracks per state, shuffled, never the same one twice running.
- 30 to 60 seconds of silence between calm tracks, with ambience only. Bannerlord and Crusader Kings both do this.
- Big moment sounds (victory, title, betrayal) lower the music briefly so they land.
- "No limit" matches never reach Final by the clock, only by land.

**Ambience (the Tsushima part).** A quiet bed under everything that follows the screen: wind when zoomed far out; birds and a distant village when close over peaceful land; waves over sea; a distant battle when a battle is on screen. It changes as you move the map, so sound tells you what you are looking at.

Agent's calls here: the 4-second crossfade, the 20-second hold, the 5-minute Final, the silence gaps. All are easy to change and want tuning by ear.

## 4. Sources, licences and cost

**Cody's ruling, 2026-12-20, which replaces the recommended split below:** no ElevenLabs for now (maybe later for a tutorial). The partner libraries (APM, Pro Sound Effects) supply the music, the ambience and the big moments: horns, drums, victory, title, betrayal, battle. Code-made sounds are kept only for small interface clicks and chimes. He picks from 2 or 3 library options per key event and music state on a sound board in Studio.

| Source | Use it for | Cost | Licence, as read on 2026-12-20 |
| --- | --- | --- | --- |
| **Roblox Creator Store, partner libraries only** (APM Music, Pro Sound Effects, DistroKid, Monstercat) | All music. Nature, sea, battle crowds, hooves, hammers, coins | Free. No upload needed | Roblox's page says these are "free-to-use" for creators "within their games". That covers the game. It does not clearly cover a trailer on YouTube; ask before using them outside Roblox |
| **Creator Store, uploads by ordinary users** | Nothing | Free | No way to know the uploader had the rights. A search for drum hits returned a Skyrim sound re-uploaded by a user. Avoid |
| **Made from code on Cody's PC** (the samples with this proposal) | Interface set, chimes, drum hits, the tension layer | Free. Needs upload (2,000 free audio uploads a month if ID-verified, 100 if not) | Ours outright. Roblox cannot make tones while the game runs, so these are made as files and uploaded |
| **ElevenLabs sound effects** | Signature sounds that libraries lack or that must match each other: horn calls, victory, title, betrayal, seal stamp | Starter plan, $6 a month ($1 first month, offer shown as ending 29 December). 30,000 credits. 40 credits per second of sound | Paid plans may use output commercially and you keep the rights. The free plan is non-commercial only, so samples made on it could not ship. Two people can receive similar output |
| **ElevenLabs music** | Not recommended | About 900 credits a minute; Starter is capped at 17 minutes a month | Allowed for games under $500,000 revenue. But the terms bar making output available for others to "use, license, download, or incorporate", and uploading to Roblox gives Roblox a licence. Unclear, so avoid when free licensed music exists |

**ElevenLabs credit estimate.** About 15 signature sounds, 3 seconds each, 4 tries each to pick the best: 180 seconds, about 7,200 credits. Doubling that for retries is 14,400. One month of Starter covers it with room to spare.

**Connecting ElevenLabs** (only if you approve using it):

1. Make an ElevenLabs account and choose the Starter plan. You enter your own payment details.
2. In the Claude desktop app: Customize, then Connectors, add a custom connector named ElevenLabs with the address `https://api.elevenlabs.io/v1/mcp`. ElevenLabs' page also has an "Add to Claude" button.
3. Sign in when the browser asks. It uses a sign-in page, not a key, and you can revoke it at any time.
4. Tell me it is connected. I check which tools it offers before spending anything.

One thing not settled: ElevenLabs' page says in one place that sound and music can be generated through the connection and in another that creative tools are "coming soon". If sound effects are not available through it, the fallback is that you generate them on the website from prompts I write, and drop the files in a folder.

**Recommended split.** Music and real-world sounds from the partner libraries; the interface set and drums made from code; ElevenLabs only for the fifteen or so signature sounds, if the code-made versions are not good enough.

## 5. Volume groups, settings and phones

**Groups.** Four, so each can be balanced and ducked on its own: Music, Ambience, Effects, Interface.

**Player settings (new).** Today only the creator can change volume, for the whole server. Each player should have their own: three sliders (Music, Effects, Interface) and Mute all, in the Device panel. Ambience follows the Effects slider. The existing admin settings become the defaults.

Cody's ruling, 2026-12-20: remembered between visits.

**Default levels.** Interface quietest, effects in the middle, music under both. Big moments are loud because everything else is quiet, not because they are turned up.

**Phones.**

- Music and ambience start lower. Phone speakers have no bass, so drums and horns are picked to still read on a small speaker.
- At most 4 sounds at once, against 8 on a computer.
- No hover sounds ever. No distant-battle ambience unless zoomed in.
- Roblox mutes the game when the app is in the background and follows the phone's own volume.

## The hard part: the 50th time

Rules the sound system enforces everywhere, so no single feature has to remember them:

1. **Variation.** Any sound heard more than about 20 times a match has 3 to 5 recordings, and each play shifts pitch and loudness slightly. Never the same recording twice running.
2. **Frequent means quiet.** The more often an event happens, the quieter and shorter its sound. The tables above follow this.
3. **Cooldowns.** Each sound has a minimum gap. A message chime at most every 5 seconds; a big moment at most every 20.
4. **Bundling.** Several of the same event inside 2 seconds play one sound, not several.
5. **Priority.** Big beats medium beats quiet. When something big plays, quieter sounds waiting behind it are dropped, not queued.
6. **Yours, not everyone's.** You hear your own battles and politics. Other realms' events are silent unless the screen is on them.
7. **A cap on voices.** 8 at once on a computer, 4 on a phone.

## Approaches considered

- **Library only.** Free and fast, but the signature moments would not match each other, and the interface would still sound generic.
- **Everything generated.** Consistent, but costs credits for sounds that exist free, and the music licence is unclear.
- **Mixed (recommended).** Libraries where they are strong, our own where identity matters.

## How this affects later work

- The one "tension" number and the event list are the same hooks day and night, hosted events and visiting provinces would use.
- The sound system uses Roblox's newer audio objects, so positional sound for visiting provinces needs no rework.
- AI: no change. AI events make sound only when they involve you.

## Build order, once approved

1. The sound system: groups, variation, cooldowns, priority, player sliders. Existing eight sounds moved onto it.
2. Interface and map sounds.
3. Battle and politics sounds.
4. Music states and the tension layer.
5. Ambience.

Each step is shown to Cody before the next. Every upload and any paid generation is asked for first.

## Samples with this proposal

Six sketches made from code, free, on Cody's PC in `tmp/sound-samples/` (open `listen.html`): varied interface click, notice chime, varied war drum, horn call, victory sting, and a 45-second music-layer sketch. They show direction, not final quality. The agent cannot hear them; only their loudness was checked.

Library picks to listen to, chosen by title and source, not yet heard:

- Calm: APM "Cinematic Texture Toolkit (g)" 1842083236
- War: APM "Empire At War" 1839417412, "Battleground" 9048541013, "The Machine Of War" 1840479597
- Final: APM "Cinematic Tension 10 A" 86457708563986, "Tension Repeat Drones 29" 1843867314
- Sting: APM "Immortal Conquest (sting)" 1841717931
- Nature: Pro Sound Effects "Mountain Birds 1" 9112832288
- Horn: Pro Sound Effects "Energy Blast Big Deep Horn Swell" 9125544480
