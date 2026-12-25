# Design

The rules of Oathbound Realms as they stand now. This page is the only place to look for a current rule. When a rule changes, its section is rewritten here; the old wording stays in the history.

Each section ends with a **History** line: the design that was approved, Cody's ruling, and the older text it replaced. Those are background, never the current rule. "(agent's call)" marks behaviour the developer chose where no ruling existed; Cody can change any of them. Exact numbers live in the config modules named in [ARCHITECTURE.md](ARCHITECTURE.md), and this page must match them.

## What the game is

Oathbound Realms is a multiplayer feudal strategy game on Roblox. You play one ruler for one match, through menus over a 3D campaign map. The world is fictional and starts empty of history: the realms, wars, alliances and betrayals of each match are made by its players. Players are the game. AI only fills the gaps where players aren't, and never becomes the main element or slows the game down.

Design pillars:

- Easy to understand: depth comes from the systems, not from micromanagement.
- One shared world, where what you do affects other players.
- Being beaten or serving another ruler keeps you in the match.
- A match fits in one sitting.
- Players see what concerns their realm, not every secret on the server.

The 3D map follows Mount & Blade II: Bannerlord's campaign map for look and behavior only. It never uses Bannerlord's models, names or art.

History: [Game Vision](archive/2026-12/GAME_DESIGN.md#game-vision), [Design Pillars](archive/2026-12/GAME_DESIGN.md#design-pillars), [AI stays where it is](log/DECISIONS.md#2026-12-16--ai-stays-where-it-is-players-are-the-game), [Bannerlord is the goal](log/DECISIONS.md#2026-12-16--bannerlord-is-the-goal-for-the-3d-map), [3D map design](superpowers/specs/2026-12-16-3d-map-design.md)

## Players and rulers

- Each player is one **ruler** for the match. A ruler has a name, a title, land, gold, troops, Prestige, a place on the map and a spot in the hierarchy.
- Every player starts as an independent Lord with one province. Nobody starts with a higher title or a realm.
- A ruler is never knocked out of a match. Losing makes you a vassal (see Being beaten).
- A player who leaves the match loses their ruler. Their land becomes Unclaimed, their player vassals become independent and their AI lords are removed. Coming back starts a new ruler from nothing.
- There are three kinds of ruler:

| Kind | What it is |
| --- | --- |
| Player | A person. Can do everything in this document. |
| AI lord | Appointed by a player to run one province as their vassal. Marked "(AI)". |
| AI ruler | Three independent computer rulers that start every match with their own land. |

- AI of either kind stays at Lord rank, takes no vassals, makes no treaties and never serves a player by choice. Players cannot offer vassalage to an AI.
- An AI ruler never beats a player. If it wins a battle for a player's Capital or last province, the player keeps the province.
- Not in the game: dynasties, family, traits, aging, death and succession.

History: [old design: Player Identity](archive/2026-12/GAME_DESIGN.md#player-identity), [old design: Humans and NPCs](archive/2026-12/GAME_DESIGN.md#humans-and-npcs), [AI lords spec](superpowers/specs/2026-12-15-ai-rulers-design.md), [AI rulers on the map spec](superpowers/specs/2026-12-16-ai-rulers-on-the-map-design.md), [ruling: AI rulers start on the map](log/DECISIONS.md#2026-12-16--ai-rulers-start-on-the-map)

## Ranks and titles

There are four ranks, claimed in order: **Lord → Duke → King → Emperor**. No rank can be skipped.

To claim the next rank you need enough **realm land** and enough **Prestige**, then you press Establish yourself. It is never automatic. Prestige is checked, not spent. Gold is not needed.

| Rank | Share of the map | Land on the 32-province map | Prestige |
| --- | --- | --- | --- |
| Duke | 12.5% | 4 | 200 |
| King | 31.25% | 10 | 500 |
| Emperor | 62.5% | 20 | 1,000 |

- Land needed is the share of the map's conquerable provinces, rounded up. Prestige needed is 50 for each province of that land. Both are fixed when the map loads and do not change with the number of players. A map can set its own numbers instead.
- **Realm land** is your own provinces plus those of everyone below you in the hierarchy. A province held by an AI lord counts as one third.
- **Prestige** starts at 0. You earn 20 a minute for each province you own yourself. Vassals earn their own; none of it passes up. A level 5 Capital adds 10%. Captures, gifts and vassalage give no Prestige at once. Losing land keeps what you have earned. Prestige stops at match end.
- A title is kept for the rest of the match. Losing land or being beaten never lowers it.
- Claiming a title does not change who your liege or vassals are.
- A higher title raises your land limit (see Land limit) and your gold bonus (see Economy).
- A ruler who holds a whole region is named after it, as in "Lord Akuma of Ashmark" (see Regions).

History: [old design: Landed title ranks](archive/2026-12/GAME_DESIGN.md#landed-title-ranks), [old design: Title Progression V0.1](archive/2026-12/GAME_DESIGN.md#title-progression-v01), [old design: Personal Prestige and map-scaled titles](archive/2026-12/GAME_DESIGN.md#personal-prestige-and-map-scaled-titles--approved-2026-10-13), [ruling: Personal Prestige and map-scaled titles](log/DECISIONS.md#2026-10-13--personal-prestige--default-map-scaled-titles-director-approved-design), [ruling: 32-province Vale](log/DECISIONS.md#2026-10-13--replacement-vale32navalrestartstaff-scope), [ruling: AI vassals are worth about one third](log/DECISIONS.md#2026-12-15--ai-vassals-are-worth-about-one-third)

## Vassalage and the hierarchy

**The tree**
- A ruler is either independent or has one **liege**. A ruler can have any number of **vassals**, and can be a vassal and a liege at once.
- Your **realm** is you and everyone below you. Independence and rank are separate: a King can serve another ruler.
- Loops are impossible. You cannot serve anyone below you.

**Becoming a vassal by choice**
- You offer vassalage to another player; they have 30 seconds to accept or decline.
- Their rank must be equal to or higher than yours. Equal rank is allowed, so Lords can join Lords.
- Your own vassals come with you and stay yours. They are not handed to your new liege.
- If you already have a liege, you can't offer to serve anyone else: "You serve [liege]. Betray them first." Betrayal is the only way out of serving a liege.
- When an independent ruler becomes a vassal, their treaties end.
- A liege cannot release a vassal, and a vassal cannot simply declare independence.

**What a vassal owes**
- Nothing by default. A player vassal keeps all gold from their own land and pays no tax.
- Land the liege gave them pays the liege half (see Land limit and giving land).
- A vassal's land counts in full toward the liege's titles and victory.

**Permissions**
- A vassal acts as themselves, with their own gold and troops.
- A vassal needs their direct liege's permission for two things: **War** (attacking outside the realm, including empty land) and **Diplomacy** (their own alliances and non-aggression pacts). Both start off, and reset when the vassal gets a new liege.
- The liege can switch each one on or off per vassal at any time.
- A vassal needs no permission if they are stronger than their liege, if the liege's council has a say (see Councils), or, for War only, if they were beaten into service.
- Rulers in the same realm cannot attack each other, except by betrayal.

**Strength**
- Strength = 100 for each province you own yourself + 1 for every 10 of your troops. Vassals' land and troops, title, gold and Prestige add nothing.
- Strength is never shown to players.

**Betrayal**
- A vassal can betray only while their strength is higher than their direct liege's. Equal is not enough.
- You betray by attacking a province in your liege's realm. You review the cost for up to 30 seconds, confirm, and ride there. Nothing is paid or broken until you arrive.
- On arrival you leave the realm with your own vassals, 30% of your troops (rounded down) go to your former liege, and the battle starts. Your former direct liege is the defender.
- Not allowed while you or your liege are in another battle, while any of your troops are committed elsewhere, or during the 5 minutes after you were beaten.
- Your own treaties stay. You do not inherit your liege's.

**Combat bonuses**
- A vassal attacks with **+9%, plus 1% for each vassal directly under the same liege** (counting themselves). A lone vassal gets +10%. It does not count when defending.
- A ruler defending land they own themselves gets **+2% for each of their direct vassals**.
- An AI lord counts as one third of a vassal in both (0.33% and 0.67%).
- The two bonuses multiply. There is no cap. Vassals of vassals add nothing. The bonus raises fighting strength only, not troop counts.
- You see your own bonus, never an enemy's.

History: [old design: Political Hierarchy](archive/2026-12/GAME_DESIGN.md#political-hierarchy), [old design: Voluntary vassalage](archive/2026-12/GAME_DESIGN.md#voluntary-vassalage), [old design: vassalage combat modifiers](archive/2026-12/GAME_DESIGN.md#approved-vassalage-combat-modifiers--2026-10-13), [old design: permissions, autonomy and betrayal](archive/2026-12/GAME_DESIGN.md#approved-personal-domain-permissionsautonomybetrayal--2026-10-13), [ruling: vassalage strength rules](log/DECISIONS.md#2026-10-13--approved-vassalage-strength-rules), [ruling: personal-domain permissions and betrayal](log/DECISIONS.md#2026-10-13--approved-personal-domain-permissions-and-betrayal), [ruling: authority and council foundation](log/DECISIONS.md#2026-10-13--approved-authoritycouncil-foundation-only), [ruler travel spec](superpowers/specs/2026-12-15-ruler-travel-design.md)

## Being beaten

A player is **beaten** when their Capital is captured in battle, or when they lose the battle for their last province.

- They become the direct vassal of the player who beat them, whatever either one's title. If they had a liege, they leave that liege.
- **Capital captured:** the winner takes that province. The Capital becomes a ruin.
- **Last province lost:** the loser keeps it, undamaged apart from a Capital there, which becomes a ruin. The winner gets the vassal instead of the land.
- The loser keeps their other land, buildings, gold, Prestige, title, surviving troops and AI lords.
- The loser's player vassals become independent.
- The loser's treaties end and their unfinished battles are called off, with the troops returned.
- A beaten ruler can always attack outside the realm. Their liege cannot switch this off. Treaties still need permission.
- For **5 minutes** a beaten ruler cannot betray, cannot swear to another ruler, and their liege cannot buy their land. After that the normal betrayal rule applies. Being beaten again restarts the 5 minutes.
- Not a defeat: an admin moving land, a player leaving, or losing to an AI ruler (the player keeps the province).
- If the winner is somewhere below the loser in the hierarchy, the province is simply captured and nobody is beaten.
- AI lords are not beaten. An AI lord is gone when their province falls.

History: [beaten players spec](superpowers/specs/2026-12-16-beaten-players-design.md), [ruling: Beaten players keep their land and serve the winner](log/DECISIONS.md#2026-12-16--beaten-players-keep-their-land-and-serve-the-winner), [old design: Being beaten](archive/2026-12/GAME_DESIGN.md#being-beaten--director-approved-2026-12-16), [old design: Subordination Is Gameplay, Not Elimination](archive/2026-12/GAME_DESIGN.md#subordination-is-gameplay-not-elimination), [old plan: defeat becomes forced vassalage](archive/2026-12/POLITICAL_EXPANSION_PLAN.md#1-defeat-becomes-forced-vassalage)

## AI lords

**Appointing**
- A player can hand one of their provinces to a new AI lord, who becomes their vassal. You must be standing in the province.
- Not allowed on your Capital, your last province, land under attack, or land your ships are sailing from.
- You choose how many of your troops to leave, from 0 up to the lord's army limit. The lord starts with **30 gold**. Buildings and damage stay with the land.
- Each lord holds one province. There is no limit on how many lords you appoint. You cannot give a lord more land.

**Taking the province back**
- You can take a lord's province back for a price. The appoint screen and the lord's province both show the price.
- **Price:** the same as buying a player vassal's land: 30% of (300 gold + what its buildings cost), damaged buildings at half. A plain province costs 90.
- The land and its buildings are yours at once. The lord and their gold are gone.
- The lord's troops come back to you, as far as your army limit has room once the land's Town is yours. The rest are lost.
- From anywhere. Not while the province is under attack, and not while you are in a battle yourself.
- It shares the **3-minute** wait with buying land: one purchase or take-back, then wait.
- No council vote. It works at any loyalty, including during the lord's 60-second warning.
- Every player is told: "Vee took back Riverholt from Aldren (AI)."


**What a lord is worth: one third of a player**

| | Player vassal | AI lord |
| --- | --- | --- |
| Land toward your titles and victory | Full | One third |
| Your own-land defense bonus | +2% | +0.67% |
| Army limit | Full (500 with no Town) | One third, rounded down to 10 (160 with no Town) |
| Council seat and vote | Yes | Never |

- A lord pays their direct liege **half of their gold income** and keeps half. The share gets no title bonus and is not passed further up.
- A lord's troops all defend their province automatically. The realm's defending ruler can add more.
- Only the direct liege sees a lord's loyalty, troops, gold and plans.

**What lords do with their gold**
- About every 10 seconds a lord picks the one thing they want next and buys it when they can pay. They save for it and never skip ahead. They pay normal prices.
- Next to a rival realm: repair, recruit, Castle, Town, Farm.
- Otherwise: repair, Farm, Castle, recruit, Town. A Town is built only when the army is full.
- Their liege can tell a lord what to favour: **buildings** (the first order above) or **the army** (the second). **Their choice** hands it back: the lord judges by their borders, as they do until told. Prices, limits and the lord's gold do not change.
- Lords never attack, travel, make treaties, claim titles or build a Capital.

**What lords tell you**
- One short line to their direct liege when they finish or repair a building, or their army is full: at most one every 2 minutes per lord.
- One line when a rival ruler comes to stand next to their province: "Varren (AI): Bryn (AI) is near Riverholt." At most one every 2 minutes per lord. Only when the lord's realm can see them.

**Loyalty**
- Loyalty runs 0 to 100 and starts at 70. The liege sees a word and the main reason: **Loyal** (60+), **Uneasy** (30 to 59), **Disloyal** (under 30).

| What happens | Change |
| --- | --- |
| You stood in their province or a neighbouring one in the last 5 minutes | +5 a minute |
| You did not | −8 a minute |
| Your army is smaller than all your lords' armies together | −6 a minute |
| Their province is held while you sent troops (or were there, if you could not send any) | +30 |
| They hold off an attack with no help from you and you were not there | −20, at most once every 5 minutes |
| You send a 20 gold gift (once a minute per lord) | +25 |

- Riding or sailing past does not count as being there.

**Leaving**
- At 0 loyalty the lord warns their liege and waits **60 seconds**. Standing in their province, a gift, or helping them win a fight keeps them, at 30 loyalty or more.
- The countdown pauses while their province is under attack. A lord never leaves while their liege is standing there, or after the match ends.
- A lord who leaves keeps their province, buildings, troops and gold, and becomes independent for the rest of the match. They pay nobody, keep building and recruiting, defend with everything, and never attack or rejoin. Their land counts toward nobody's titles or victory. Anyone can conquer them, and then the lord is gone.

**When the liege changes**
- If the liege leaves the match, the lord is removed and the land becomes Unclaimed.
- If the liege becomes a vassal, betrays, or is beaten, the lord stays with them.

History: [AI lords spec](superpowers/specs/2026-12-15-ai-rulers-design.md), [lord loyalty spec](superpowers/specs/2026-12-16-lord-loyalty-design.md), [be there to act spec](superpowers/specs/2026-12-16-be-there-to-act-design.md), [ruling: AI vassals are worth about one third](log/DECISIONS.md#2026-12-15--ai-vassals-are-worth-about-one-third), [ruling: AI lords can break away](log/DECISIONS.md#2026-12-16--ai-lords-can-break-away), [ruling: Be there to recruit and build](log/DECISIONS.md#2026-12-16--be-there-to-recruit-and-build), [old plan: AI rulers](archive/2026-12/POLITICAL_EXPANSION_PLAN.md#7-ai-rulers-and-quiet-server-events)

## Land limit and giving land

**Land limit**
- Each ruler can run only so many provinces themselves. The limit is a share of the map by title, rounded up, never below 2.

| Title | Share of the map | On the 32-province map |
| --- | --- | --- |
| Lord | 12.5% | 4 |
| Duke | 18.75% | 6 |
| King | 31.25% | 10 |
| Emperor | 50% | 16 |

- Land over the limit **earns no gold**. Your best-paying provinces count first, automatically.
- Land over the limit keeps everything else: Prestige, titles, victory, buildings, army limit, recruiting and defense. Nothing is taken away.
- Vassals' land does not use your limit. The limit rises as soon as you claim a higher title.

**Giving land to a player vassal**
- You can offer a province you own to a player who is your direct vassal. They have 30 seconds to accept or decline. You can cancel.
- Not allowed for your Capital, your last province, land under attack, or land your ships are sailing from. This is checked again when they accept.
- One open offer per province, and one waiting offer per vassal.
- The land, its buildings and any damage move. No troops, gold or Prestige move.
- The land then uses the vassal's land limit and earns them Prestige.
- **The vassal pays you half the gold that province earns**, for as long as they are your direct vassal and own it. If they leave, betray, lose it or pass it on, the payments stop for good. If it is over their limit it earns nothing, so you get nothing.
- You cannot take it back for free. You can buy it back (see Councils and votes).
- You cannot give land to your liege, to a vassal's vassal, to an AI lord or to anyone outside your realm.

History: [land limit spec](superpowers/specs/2026-12-15-land-limit-design.md), [give land spec](superpowers/specs/2026-12-15-give-land-design.md), [old plan: province grants](archive/2026-12/POLITICAL_EXPANSION_PLAN.md#2-province-grants), [old plan: personal domain allowance](archive/2026-12/POLITICAL_EXPANSION_PLAN.md#6-personal-domain-allowance-and-overextension), [ruling: Councils get a say, and land can be bought](log/DECISIONS.md#2026-12-16--councils-get-a-say-and-land-can-be-bought)

## Councils and votes

**The council**
- Every ruler with player vassals has a council. It is automatic; nobody picks it.
- It seats up to **five** direct player vassals who are connected and own land, strongest first. AI lords never sit.
- An empty seat is filled at once. To take a seat from a sitting member, a vassal must be at least 10% stronger than them for 30 seconds.
- The ruler and their direct vassals see who is on the council, listed by name. Strength is never shown.
- A seat gives no bonus by itself. It gives a vote.

**Who rules**
- A ruler **rules alone** while their strength is at least **1.5 times** that of their strongest connected direct player vassal with land. Exactly 1.5 still rules alone.
- Below that for 15 seconds, **the council has a say**. Back at 1.5 or more for 15 seconds, the ruler rules alone again. With no such vassal, the ruler rules alone at once.
- It works the same at every level of a realm. The ruler and their direct vassals are told which state applies.
- While the council has a say:
  - every direct player vassal can attack outside the realm and make treaties without permission. The liege's permission switches are locked and return unchanged afterwards.
  - buying a vassal's land needs a council vote.
- Nothing else is voted on. The ruler's own attacks, treaties, building and spending stay theirs.

**Buying a vassal's land**
- A ruler can buy a province from a player who is their direct vassal.
- **Price:** 30% of (300 gold + what its buildings cost), rounded to whole gold. Damaged buildings count at half. A plain province costs 90.
- The gold goes to the vassal. The land, buildings and damage go to the ruler. No troops move. If the ruler once gave that province, its payments end.
- Not allowed for the vassal's Capital, their last province, land under attack, land their ships are sailing from, or a vassal beaten in the last 5 minutes.
- After a purchase the ruler waits **3 minutes** before buying again. Taking back a lord's province uses the same wait (see AI lords).
- **Ruling alone:** it happens at once and the vassal is told.
- **Council has a say:** the council votes for **30 seconds**.
  - The ruler and each council member have one vote. Asking counts as the ruler's yes.
  - More yes than no passes. A tie fails. Not voting does not count. The owner of the land votes if they hold a seat.
  - The vote ends early once the result is certain, or if the land or the vassal bond changes. A voter who leaves the realm loses their vote. The ruler can call it off.
  - The price is fixed when the vote starts. The ruler pays only if it passes, and everything is checked again then.
  - Members see who has voted. How each voted is shown at the end.
  - One vote per council at a time. After a no, the ruler waits 1 minute before asking again (agent's call).

History: [councils and buying land spec](superpowers/specs/2026-12-16-councils-and-buying-land-design.md), [ruling: Councils get a say, and land can be bought](log/DECISIONS.md#2026-12-16--councils-get-a-say-and-land-can-be-bought), [ruling: The council stays automatic](log/DECISIONS.md#2026-12-16--the-council-stays-automatic), [ruling: authority and council foundation](log/DECISIONS.md#2026-10-13--approved-authoritycouncil-foundation-only), [old design: political authority and council foundation](archive/2026-12/GAME_DESIGN.md#approved-political-authority-and-council-foundation--2026-10-13), [old plan: compensated acquisition](archive/2026-12/POLITICAL_EXPANSION_PLAN.md#3-compensated-acquisition-by-a-liege), [old plan: authority-driven government](archive/2026-12/POLITICAL_EXPANSION_PLAN.md#4-authority-driven-government)

## The map and provinces

A match is played on one hand-made map. The map is **The Vale**: 32 provinces on three islands.

| Island | Provinces |
| --- | --- |
| Westreach | 12 |
| Sunward | 12 |
| Southcrown | 8 |

- A province is the smallest piece of land. It can't be split. Its name, shape and neighbours never change; only its owner does.
- **Neighbours** are listed by hand in the map. On Vale, two provinces on the same island are neighbours if they share a border or touch at a corner. Islands are never neighbours; they are reached by sea.
- An attack across a corner works like any other. It crosses a full border when the attacker has one, otherwise it enters at the corner.
- Maps don't change with the number of players. Other maps may have any number of provinces, so no rule assumes 32. Rules that depend on map size use a share of the map.

**Starting.** Each player starts with one random free province, 350 troops and 100 gold. The province has no other ruler next door when there is room. Otherwise it is the one with the fewest rulers next door, and beside AI rulers before players. A player who joins when no province is free picks a ruler to serve: see [Joining late](#joining-late-with-no-free-land).

**Unclaimed land.** Land nobody owns is defended by its own militia.

- Each unclaimed province starts with 300 militia.
- It can only be taken by winning a battle against the militia.
- Militia who survive a failed attack stay at that number. They don't grow back.
- It earns gold for nobody.
- When a ruler leaves the match, their land becomes unclaimed with a full 300 militia. Its buildings stay.

Approved, not built: more maps to choose from.

History: [players start apart](log/DECISIONS.md#2026-12-16--players-start-apart), [unclaimed conquest ruling](log/DECISIONS.md#2026-10-10--authorized-unclaimed-conquest-and-domination-v0x), [Vale 32 ruling](log/DECISIONS.md#2026-10-13--replacement-vale32navalrestartstaff-scope), [old design: maps](archive/2026-12/GAME_DESIGN.md#multiple-maps-and-stable-geography), [old design: map foundation and corner neighbours](archive/2026-12/GAME_DESIGN.md#territory--map-foundation-v01), [old design: unclaimed land](archive/2026-12/GAME_DESIGN.md#authorized-unclaimed-conquest-and-domination-v0x--2026-10-10), [conquest report](archive/2026-12/CONQUEST_VICTORY.md)

## Regions

Vale's 32 provinces form 8 named regions of 4.

| Island | Region | Provinces |
| --- | --- | --- |
| Westreach | Ashmark | Westmere, Northvale, Ashwood, Riverholt |
| Westreach | Greywold | Greyfen, Frostfield, Ironlea, Duskfen |
| Westreach | Mossmarch | Mossbank, Stoneford, Ravenreach, Lowmarsh |
| Sunward | Highsun | Highmarch, Sunbarrow, Dawnwatch, Amberwood |
| Sunward | Goldcoast | Goldmere, Brightfen, Sunspire, Eastcliff |
| Sunward | Cedarshore | Reedhaven, Cedarfall, Whitecape, Gullpoint |
| Southcrown | Saltcrown | Saltmere, Thornbay, Pinehaven, Mistvale |
| Southcrown | Pearlcrown | Crownridge, Seabreak, Southwatch, Pearlshore |

- You hold a region when every province in it belongs to you or to vassals below you. AI lords' land counts.
- Only one ruler holds it: the lowest one in the chain who has it all. If your vassal has all four, they hold it, not you.
- A held region pays its holder **5 gold a minute**. This is outside the land limit and the title bonus, and none of it goes to a liege. It stops the moment a province is lost.
- The holder's name gains "of" and the region, such as "of Ashmark". With several regions, the one held longest is used.
- An island works the same way over all its provinces. It pays nothing, but it comes first in the name and everyone is told.
- Battle messages and chat keep the plain name.
- The message about gaining or losing a region comes with the next gold payout (agent's call).

History: [regions design](superpowers/specs/2026-12-16-regions-design.md), [ruling](log/DECISIONS.md#2026-12-16--regions-sit-beside-the-ranks), [old design: economy](archive/2026-12/GAME_DESIGN.md#economy--resources-v01)

## Fog of war

You see what is near your own. Everything else is bare land: the hills, trees and roads, slightly greyer, with nothing on it. Nobody's device is ever sent what it can't see. On in every match since 2026-12-25; `;fog off` turns it off for the whole server without ending the match. If the fog ever fails, a player hears nothing new until it works again; they are never shown more.

**How far you see**, as shares of a province's size, so it fits any map:

| | Share of a province | On the Vale |
| --- | --- | --- |
| Your land, past its border, and out to sea | 0.58 | 60 |
| Your ruler, and any army or ship of yours | 1.16 | 120 |
| A province with a castle of level 3, 4 or 5, on top | +0.15, +0.19, +0.24 | +15, +20, +25 |

**Who shares it.** One realm sees everything the realm sees, vassals without land included. Two allied rulers, and everyone below them, also see what the other's realm sees, but not what it gets from its other allies. A pact shares nothing.

- A broken alliance keeps the shared view for its last minute. A betrayal ends it for both sides the moment the betrayer arrives. Beaten, or swearing to a ruler: you join their view at once.
- Someone waiting for land sees bare land only.
- When the winner is shown the fog lifts for everyone, and the replay shows everything.

**On the map.** The edge is soft. Buildings, rulers and armies show whole or not at all, and fade in half a second. Borders and colors stop at the edge. Names in the fog are small and grey. The camera stays over what you can see, zooms out until all of it is on screen, and glides to the nearest place in view if yours goes dark.

**What you are told**

| About | You get |
| --- | --- |
| Land in the fog | Its name, its region, "Out of sight", and Attack only if you really can (by sea). Who holds it and what defends it: Unknown |
| A player you can't see | Their name and "Unknown". You can message them and make offers |
| An AI ruler you can't see | Nothing; they are not on the list |
| Land counts of other realms | Only the land you see: "2 provinces in sight" |
| An enemy army near your land | "An army is close to Ironlea", at most every 45 seconds for one army |
| Ships coming for your land | "Ships are sailing for Ironlea." Who it is only when you see the ship |
| Somebody else's trip | Only the part in view, never where to or when |
| A battle | Its result, if you, your realm or an ally fought in it, or if you see the place |
| The next ruler to win | Their name and islands, two minutes before. The one thing the fog never hides |
| An island held | Public |

**Watch in playtests:** there is no limit on allies, so a ruler with many of them sees most of the map.

History: [fog design](superpowers/specs/2026-12-24-fog-of-war-design.md), [the edge](superpowers/specs/2026-12-25-fog-edge-test.md), [Request with every choice](superpowers/specs/2026-12-25-devices-models-and-fog.md#choices-made-for-cody), [ruling](log/DECISIONS.md#2026-12-25--one-gui-on-every-device-a-better-ship-and-capital-and-all-of-fog-of-war)

## Ruler travel and being there

Every ruler is somewhere on the map, and their troops are with them, except an army they sent out. You see the rulers and armies the [fog](#fog-of-war) lets you see. Nobody can see another ruler's troop count; an army shows only its size group (under 150, 150 to 399, 400 to 799, 800 or more), whether it was sent or its ruler is leading it. The group stays as it was when the army set out.

A ruler riding to betray their liege, or to help an ally in a battle, shows their army too, though they pick their troops only on arrival. The group is that of all the troops they have ready when they set out. [Ruling](log/DECISIONS.md#2026-12-24--army-fixes-and-a-new-plan-for-the-missing-land).

**Travel**

- You can go to any province in your realm, and to the land of an ally or the ally's vassals.
- You ride from province to province at 25 map units a second: about 3 to 8 seconds to a neighbour, and at most about 22 seconds across an island.
- An army you lead moves at the same speed. An army you send without you moves at half of it, 12.5, going out and coming home: about 5 to 16 seconds to a neighbour. Sailing is the same for everyone.
- You may cross any land on the way, but can only stop where you are allowed to stand.
- Between islands you sail (see Sea crossings). The longest trip on the map takes about 40 seconds.
- On land you can change your mind and turn toward another province. You can't turn a ship around.
- You can't set off while you are in a battle.
- If the province you stand in leaves your realm, you move at once to your nearest province.
- AI lords never leave their own province. AI rulers travel like players.

**You must be there to fight**

- A ruler must be in a province to defend it or to help an ally there. An attack can be led in person or sent without the ruler (see Sent armies).
- A ruler leads one battle at a time. An attacker stays until the battle ends. A defender stays once they have sent troops; one who is there but has sent nobody can still leave.

**You must be there to act**

- You must stand in a province to recruit, build, upgrade, repair, place or move a Capital, or appoint a lord there.
- You can't do these while riding, sailing or fighting somewhere else.
- From anywhere: messages, diplomacy, council votes, giving, buying or taking back land, and looking at anything.
- When you are elsewhere, the button offers **Go here**. Nothing is bought for you on arrival.

**Garrisons**

- Every owned province always has at least **100 defenders**. If fewer troops than that defend it, local fighters make up the difference.
- Local fighters don't add to a defence of 100 or more. They cost nothing, belong to no army, and are back to full for the next battle.
- They take their share of the defenders' losses.
- An AI ruler's provinces have at least 225 defenders instead of 100.
- If the ruler is away, the garrison and any castle hold the land alone.

History: [ruler travel design](superpowers/specs/2026-12-15-ruler-travel-design.md), [be there to act design](superpowers/specs/2026-12-16-be-there-to-act-design.md), [alliances design](superpowers/specs/2026-12-16-alliances-design.md), [AI rulers on the map design](superpowers/specs/2026-12-16-ai-rulers-on-the-map-design.md), [location ruling](log/DECISIONS.md#2026-12-15--ruler-location-matters), [travel and garrisons ruling](log/DECISIONS.md#2026-12-15--ruler-travel-and-garrisons-approved), [be there ruling](log/DECISIONS.md#2026-12-16--be-there-to-recruit-and-build), [old design: ruler travel](archive/2026-12/GAME_DESIGN.md#ruler-travel--director-approved-2026-12-15)

## Sea crossings

- A province that isn't next to your land can be attacked by sea when a straight water route reaches it from a coast you own yourself. The route may not cross any other land.
- If you can reach the target by land, you must attack by land.
- You don't pick a port. The game uses the coast with the quickest total trip, counting your ride to it.
- You choose your troops before leaving. They are locked in when the ships launch. If fewer are free by then, the ships take what is there.
- The ruler sails with the fleet, or sends it and stays behind. A fleet at sea can't turn back. A ruler on board can't defend or do anything else.
- Sailing speed is 25 map units a second. A crossing takes at least 5 and at most 35 seconds.
- The defender is told when the ships launch. Their time to respond starts when the ships land.
- The attack is called off, and every troop comes back, if before landing: the target changes hands, you lose the port, you lose the right to attack, or a peace deal now covers the target.

History: [coastal transport ruling](log/DECISIONS.md#2026-10-13--approved-coastal-transport-lifecycle), [Vale 32 and automatic naval ruling](log/DECISIONS.md#2026-10-13--replacement-vale32navalrestartstaff-scope), [ruler travel design](superpowers/specs/2026-12-15-ruler-travel-design.md), [old design: automatic naval](archive/2026-12/GAME_DESIGN.md#approved-vale32-automatic-naval-and-shared-restart--2026-10-13), [naval report](archive/2026-12/CONQUEST_VICTORY.md#vale32-automatic-naval-and-shared-restart--2026-10-13)

## War and conquest

There is no war between whole realms. Every attack is for one province and ends with one battle.

**Who can attack what**

- Independent rulers can attack. A vassal needs the right to attack; see the hierarchy rules.
- The target must be next to land owned by you or by vassals below you, or be reachable by sea.
- You can't attack your own realm, or anyone you have an alliance or a non-aggression pact with.
- A province can be under only one attack at a time. After any attack on it ends, it can't be attacked for 10 seconds.
- An AI ruler never attacks a player's Capital or last province.

**How an attack goes**

1. You choose the target and your troops, then lead them or send them. The number is locked in for the march. If you lead and turn away, they are free again at once. If you call a sent army back, they are free only when it reaches you.
2. On arrival every check is repeated. If one fails, you stop in your nearest land and are told why.
3. The battle begins at once. The defender can't refuse and is told immediately.
4. The defender chooses troops (see Battles and armies). The attacker's are already chosen.

**Sent armies**

- You can have one sent army out, plus yourself. It needs at least 50 troops.
- It starts from where your ruler is, on the road too. For a sea attack it marches to your best port first. You are free to do anything else.
- You can send one while your ruler is in a battle: leading or helping an attack, or defending. If you are leading or helping, it starts from where you set out. You still can't lead a second attack.
- You can't send one from a ship. An army already out carries on if you enter a battle or sail.
- It can only go to land you can attack, never to your own.
- **Call back** works on the road, not at sea. The army marches back to your ruler, and its troops can't be used until it arrives.
- After the battle, won or lost, the survivors march to wherever your ruler is. They can't be used until they arrive. If you win, you get the province but stay where you are.
- If the attack is no longer allowed when it arrives, it turns back.
- If a returning army has no way to reach your ruler, or your ruler has nowhere to stand, it disbands. Its troops are free at once, wherever they were.
- Others see its size group: I under 150 troops, II 150 to 399, III 400 to 799, IV 800 or more. Only you see the number.
- AI rulers still lead their own attacks, with everything they have, at the ruler's speed.

**If the attacker wins**

- The province goes to the ruler who attacked, not to their liege or vassals.
- An attacker who led is now standing in it.
- Each working building in it has a chance to be damaged (see Buildings).
- No gold is taken from the loser. The winner gets the province's income from then on.
- Taking a player's Capital, or winning the battle for their last province, beats that player. They become the winner's vassal and keep playing; see the rules for beaten players. A last province stays theirs, undamaged.

**If the defender wins**

- Nothing changes hands. An attacker who led is back where they set out from.

**Called off**

- If the province changes hands during the battle, or a ruler in it leaves the match, the attack is called off and every troop sent comes back unharmed.

History: [marching armies design](superpowers/specs/2026-12-24-armies-capture-succession-design.md), [marching armies approved](log/DECISIONS.md#2026-12-24--marching-armies-part-1-approved-win-screen-asked-for), [ruler travel design](superpowers/specs/2026-12-15-ruler-travel-design.md), [alliances design](superpowers/specs/2026-12-16-alliances-design.md), [beaten players design](superpowers/specs/2026-12-16-beaten-players-design.md), [beaten players ruling](log/DECISIONS.md#2026-12-16--beaten-players-keep-their-land-and-serve-the-winner), [alliances ruling](log/DECISIONS.md#2026-12-16--alliances-matter), [unclaimed conquest ruling](log/DECISIONS.md#2026-10-10--authorized-unclaimed-conquest-and-domination-v0x), [old design: warfare](archive/2026-12/GAME_DESIGN.md#warfare--conquest-v01), [old design: military](archive/2026-12/GAME_DESIGN.md#military--armies-v01-implemented--director-verified--director-accepted)

## Battles and armies

**Troops**

- Each ruler has one pool of troops and can send part of it out as an army. One troop is one soldier; losses are permanent.
- Players and AI rulers start with **350 troops**.
- A liege can't use a vassal's troops.

**Recruiting**

- You recruit in a province you own and are standing in. New troops join your army at once.
- Troops come in batches of 10. A batch costs 10 gold, less 1 gold for each level of the Town there (5 gold at level 5).
- The recruit slider stops at 25, 35, 50, 75 and 100% of what your gold and army room allow.

**Army limit**

- The limit is 500, plus every working Town you own yourself (see Buildings). Vassals' Towns don't count.
- You can't recruit past the limit.
- If the limit drops below your army, you keep the troops but can't recruit until there is room.

**Choosing troops**

- Each side chooses how many free troops to send. The slider stops at 10, 25, 35, 50, 75 and 100%. An attacker chooses before setting out; only a betrayal still chooses on arrival.
- Troops sent to a battle, or guarding a castle in it, can't be used anywhere else until it ends.
- An attacker who leads must bring at least 1 troop.
- When a vassal's province is attacked, the vassal and the ruler at the top of their realm can each send troops if they are there. Either one is enough. They fight as one force and share losses by troops sent.
- One ally can also join each side; see the alliance rules.
- AI lords are always home and send every troop they have.

**Hidden until decided**

- You never see the other side's numbers, or whether they are ready, before the battle is decided.
- When it is decided, each fighter sees the troops fielded on both sides and their own losses. Everyone else sees only who won.
- Rolls and the enemy's bonuses are never shown.

**Timers**

| Moment | What happens |
| --- | --- |
| Everyone is ready | The battle is decided at once. Against unclaimed land that is as soon as the attacker is ready. |
| 40 seconds | Amounts already chosen are locked in. A defender who is still away sends nobody. |
| 55 seconds | A defender who never chose sends nobody. A betrayer who never chose is cancelled. |
| Decided | The result is fixed. It is shown after 5 seconds, and the summary stays for 20 seconds. |

Owned land always gets the 40 seconds for its defenders to arrive, unless every one of them is ready sooner.

**The battle**

- Attack strength = troops × a roll of 0.90 to 1.10 × bonuses.
- Defence strength = (troops + local fighters + castle strength) × a roll of 0.90 to 1.10 × a second roll of 1.00 to 1.05 × bonuses.
- The higher strength wins. A tie goes to the defender.
- Losses depend on how one-sided it was (winner's strength ÷ loser's):

| Result | Ratio | Winner loses | Loser loses |
| --- | --- | --- | --- |
| Close | under 1.15 | 20–25% | 25–35% |
| Clear | 1.15 to under 1.50 | 15–20% | 35–40% |
| Decisive | 1.50 or more | 10–15% | 40–50% |

- Losses are a share of the troops sent, rounded down. Survivors are free when the battle ends, except a sent army's, who must march back first.
- Castle strength and castle guards take no losses.
- A defence with no troops, no local fighters and no castle loses without a fight and costs the attacker nothing. Only unclaimed land whose militia is at 0 can be like this.

**Bonuses** (they multiply; they never add soldiers)

- A vassal who attacks is 9% stronger, plus 1% for each direct vassal their liege has.
- A defence of the top ruler's own land uses the top ruler's bonuses, whoever sent the troops: 2% for each of their own direct vassals, and their Capital.
- A player vassal's own land defends like an independent ruler's with the same Capital: the vassal's Capital and 2% for each of the vassal's own vassals count, and the 9% for serving does not. This covers the whole defending force and the Castle. An AI lord's land has no bonus (agent's call).
- An AI lord counts as one third of a vassal in both.
- Capital bonuses: see Buildings.

History: [ruler travel design](superpowers/specs/2026-12-15-ruler-travel-design.md), [be there to act design](superpowers/specs/2026-12-16-be-there-to-act-design.md), [AI lords design](superpowers/specs/2026-12-15-ai-rulers-design.md), [starting troops ruling](log/DECISIONS.md#2026-12-15--balance-is-part-of-building), [vassals defend ruling](log/DECISIONS.md#2026-12-15--vassals-defend-their-own-land), [army limit ruling](log/DECISIONS.md#2026-10-14--approved-town-pricing-and-additive-personal-army-cap), [vassal strength ruling](log/DECISIONS.md#2026-10-13--approved-vassalage-strength-rules), [commitment ruling](log/DECISIONS.md#2026-10-13--approved-rank-income-and-commitment-controls), [old design: military](archive/2026-12/GAME_DESIGN.md#military--armies-v01-implemented--director-verified--director-accepted), [old design: commitment stops](archive/2026-12/GAME_DESIGN.md#approved-focused-extension--rank-income-and-commitment-input-2026-10-13), [old design: vassal bonuses](archive/2026-12/GAME_DESIGN.md#approved-vassalage-combat-modifiers--2026-10-13)

## Buildings

A province can hold one Farm, one Town and one Castle. A ruler can also have one Capital, on land they own themselves. Every building has 5 levels, bought one at a time, in the province you are standing in.

| Level | 1 | 2 | 3 | 4 | 5 | All five |
| --- | --- | --- | --- | --- | --- | --- |
| Farm, Town or Castle price | 10 | 15 | 20 | 30 | 40 | 115 |
| Capital price | 15 | 25 | 35 | 45 | 60 | 180 |
| Farm: gold a minute | 2 | 5 | 9 | 14 | 20 | |
| Town: army limit | +100 | +250 | +450 | +700 | +1000 | |
| Town: gold for 10 troops here | 9 | 8 | 7 | 6 | 5 | |
| Castle: full strength | 100 | 200 | 300 | 400 | 500 | |
| Castle: guards for full strength | 75 | 150 | 225 | 300 | 375 | |
| Capital: defence | +10% | +10% | +10% | +15% | +15% | |
| Capital: combat | 0 | +5% | +15% | +15% | +15% | |
| Capital: Prestige | 0 | 0 | 0 | 0 | +10% | |

The numbers are totals for that level, not added to the levels before.

**Castle**

- A castle adds its strength to the defence of its province.
- With no guards it gives a quarter of its full strength. Guards raise it evenly up to full.
- Guards are taken automatically from the free troops of a defender who is there when the battle starts: the land's owner first, then the realm's ruler. An army elsewhere guards nothing.
- Guards can't be sent into the battle, take no losses, and return when it ends.

**Capital**

- A ruler with no Capital defends their own land at −5%.
- The defence and combat bonuses apply when the ruler at the top of a realm defends land they own themselves. On a vassal's land, the vassal's Capital strengthens only the castle there.
- The combat bonus also applies to a ruler's attacks that start from land they own themselves.
- Moving the Capital to another of your provinces is free and keeps its level.
- You can no longer place or move a Capital for the rest of the match once another player's realm has land next to yours, or enemy ships have landed on your land. Alliances and pacts make no difference. AI rulers next door don't block it.
- Upgrading and repairing still work after that.
- A Capital in a province that changes hands becomes a ruin. A new Capital built there starts from level 1.
- AI lords and AI rulers never have a Capital.

**Damage and repair**

- When a province is captured in battle, one chance between 40% and 60% is rolled, and each working Farm, Town and Castle is damaged with that chance.
- A damaged building keeps its level but does nothing: no farm income, no army limit or cheaper troops, no castle strength.
- Repair costs half the price of the building's current level (for example 7.5 gold for a level 2 Farm). A damaged building must be repaired before it can be upgraded.
- Land that changes hands without a battle keeps its buildings as they are.

History: [be there to act design](superpowers/specs/2026-12-16-be-there-to-act-design.md), [towns and castles on the map (look only)](superpowers/specs/2026-12-16-towns-and-castles-design.md), [price ruling](log/DECISIONS.md#building-purchase-price-revision--2026-10-14), [Capital and damage ruling](log/DECISIONS.md#final-building-stage--2026-10-14), [Towns and Castles ruling](log/DECISIONS.md#towns-and-castles--2026-10-14), [be there ruling](log/DECISIONS.md#2026-12-16--be-there-to-recruit-and-build), [AI rulers ruling](log/DECISIONS.md#2026-12-16--ai-rulers-start-on-the-map), [old design: prices](archive/2026-12/GAME_DESIGN.md#building-purchase-price-revision--2026-10-14), [old design: final building stage](archive/2026-12/GAME_DESIGN.md#final-building-stage--2026-10-14), [old design: Towns and Castles](archive/2026-12/GAME_DESIGN.md#towns-and-castles--2026-10-14), [buildings report: Capital and damage](archive/2026-12/BUILDINGS_BALANCE_PROPOSAL.md#final-building-stage--capital-damagerepair-and-elimination--2026-10-14), [buildings report: Towns and Castles](archive/2026-12/BUILDINGS_BALANCE_PROPOSAL.md#stage-two--towns-and-castles-implemented--2026-10-14), [reference stats](archive/2026-12/BUILDINGS_REFERENCE_STATS.md)

## Economy

**Gold**

- Every ruler starts with **100 gold**. Gold is paid every 6 seconds. It can't go below zero; there is no debt.
- Each province you own yourself pays **5 gold a minute**, plus its Farm.
- **Land limit.** You can run only part of the map yourself. Land over the limit earns no gold, but still counts in full for victory, titles, Prestige, army limit and defence. Your best-paying provinces count first.

| Rank | Share of the map | On Vale | Title bonus on province and Farm gold |
| --- | --- | --- | --- |
| Lord | 12.5% | 4 | none |
| Duke | 18.75% | 6 | +0.5% |
| King | 31.25% | 10 | +1% |
| Emperor | 50% | 16 | +2% |

- The limit is rounded up and is never less than 2. Only your current rank's bonus applies.
- **Regions:** 5 gold a minute for each whole region you hold.
- **AI lords** pay half of their gold income to their direct liege.
- **Player vassals** pay nothing, except on land their liege gave them: half of what that province earns, for as long as they are that liege's direct vassal and still own it.
- A share goes only to the direct liege, never further up, and the liege's title bonus is not added to it.
- Unclaimed land pays nobody.
- Becoming a vassal doesn't move any gold.
- A ruler who leaves the match loses their gold; nobody receives it.

**Prestige**

- Everyone starts at 0.
- Each province you own yourself earns **20 Prestige a minute**. A level 5 Capital adds 10%.
- Vassals earn their own. Nothing passes to a liege.
- Prestige is a requirement for titles and is never spent. Losing land doesn't take away Prestige already earned.

**What resets each match**

Land, gold, troops, Prestige, titles, buildings, militia, ruler positions, vassal ties and deals all start fresh. Nothing in a match carries over to the next.

History: [land limit design](superpowers/specs/2026-12-15-land-limit-design.md), [give land design](superpowers/specs/2026-12-15-give-land-design.md), [regions design](superpowers/specs/2026-12-16-regions-design.md), [rank income ruling](log/DECISIONS.md#2026-10-13--approved-rank-income-and-commitment-controls), [Prestige ruling](log/DECISIONS.md#2026-10-13--personal-prestige--default-map-scaled-titles-director-approved-design), [regions ruling](log/DECISIONS.md#2026-12-16--regions-sit-beside-the-ranks), [old design: economy](archive/2026-12/GAME_DESIGN.md#economy--resources-v01), [old design: match resources](archive/2026-12/GAME_DESIGN.md#match-resources-reset-each-match), [old design: Prestige](archive/2026-12/GAME_DESIGN.md#personal-prestige-and-map-scaled-titles--approved-2026-10-13), [old design: rank income](archive/2026-12/GAME_DESIGN.md#approved-focused-extension--rank-income-and-commitment-input-2026-10-13)

## Lobby and matches

The game opens in the lobby, a menu over the 3D map. Public and player-bought private servers are lobbies. Every match runs on its own server, with its own waiting room.

**In the lobby**

- **Play** finds you a match.
- **Host** opens your own match. You pick who can join as you open it.
- **The list** shows open matches: name ("Vee's match" or "Open match"), players, length, and Waiting or how far along it is.
- **Return to match** shows while a match you left is still running and has room.

**Settings.** The host can change them until the start, and everyone waiting sees the change at once.

| Setting | Choices | Starts on |
| --- | --- | --- |
| Map | Vale (new maps appear here by themselves) | Vale |
| Length | 30 minutes, 1 hour, No limit | 30 minutes |
| AI rulers | None, 3, 6 | 3 |
| Player limit | 4, 8, 12, 16, up to what the map allows | 12, or the most the map allows |
| Who can join | Anyone, Friends, Invite only | Anyone |
| Join after the start | Yes, No | Yes |

A map allows 1 player for every 2 provinces, rounded down, and never more than 16. The Vale allows 16; a map with 22 provinces allows 11. The settings offer only what the map allows. The player limit can't be set below the number of people already waiting, and a map too small for them can't be picked. [Ruling](log/DECISIONS.md#2026-12-24--the-ruler-approved-the-player-limit-bigger-maps-and-one-gui-for-phones-first).

**Waiting room.** A small room you walk around in as your ruler, never as your Roblox avatar, with the match's map on the wall. Every ruler wears a helm; a King or an Emperor wears a crown. Every button is on screen. No jumping, and people walk through each other. [Design](superpowers/specs/2026-12-24-war-room-design.md). You see who is there, the settings and a shared chat; what someone says also shows above their head for a few seconds. Nobody owns land until the start, when everyone gets theirs at the same moment.

**Hosted matches**

- The match starts when the host presses Start.
- The host can remove someone while waiting. A removed player can't come back to that match.
- If the host leaves, the person who has waited longest becomes host.

**Play**

1. Play joins the fullest waiting match that is open to anyone.
2. If there is none, it joins a running match that still takes players and is less than a third of the way through. For a match with no limit, that means its first 10 minutes (agent's call).
3. Otherwise it opens a new match with the starting settings.

Matches opened by Play have no host, and their settings can't be changed. The match starts when everyone has pressed Ready, or 45 seconds after a second player arrives. Someone alone starts by pressing Ready. If the room drops to one player, the countdown stops and Ready is cleared (agent's call).

**Invites.** An Invite button in the waiting room opens Roblox's own invite window. A friend who accepts goes straight to that match. With Friends or Invite only, only the host can invite (agent's call).

**Who can join.** The match checks everyone who arrives, by any route:

- A full match takes nobody.
- A match that has ended takes nobody new.
- A match that has started takes new players only if Join after the start is Yes.
- **Friends** means friends of the host. An invitation also gets you in.
- **Invite only** needs an invitation. These matches never show in the list.
- Someone who already played in the match may come back while there is room, even if joining late is off.

Anyone refused goes back to the lobby and is told why. A failed move between servers leaves you where you were, with a message.

**Joining late.** You get one province as a new ruler, away from other rulers when there is room. Return to match also brings you back as a new ruler, without your old land.

### Joining late with no free land

- You get a card, "Choose a ruler to serve". It lists every player ruler who holds land and may take you: name in their map colour, rank, provinces, vassals. AI rulers are never listed.
- The list starts with the fewest vassals, then the least land, then by name. The first row is picked for you, in gold. Tap another row to change it, then "Serve".
- After 30 seconds the picked-for-you first row is used. The 30 seconds start when the card is on your screen with nothing over it: a new player's "What are you playing on?" card comes first and the clock waits for it to close. A player whose game never reports the card is picked for after 2 minutes (agent's call).
- You become that ruler's vassal at once; they do not have to accept. They read "[Name] joined your realm. They have no land." You start in their Capital, or their first province, with the usual 350 troops and 100 gold.
- While your own domain holds no land, you may attack any province next to the land of your liege (or the nearest liege above them who has land), with no war permission needed. This never covers betrayal or sea attacks, so a vassal with no land cannot betray (Cody, 2026-12-20). Every other rule still applies: no attacks on your own realm (your liege, their other vassals), and none on anyone your liege's side has an alliance or peace deal with, or on those rulers' vassals. Once you hold a province, the ordinary rules apply. Your liege can also give you land.
- If only AI holds land, there is no card: a note says "No land is free. You get the next free province.", and you get it when one frees up.
- If your liege leaves while you still have no land, you get a free province if there is one, or the card again.

**History:** [design](superpowers/specs/2026-12-20-lieges-and-landless-joiners-design.md), approved 2026-12-20; [rulings](log/DECISIONS.md#2026-12-20--landless-vassals-and-vassal-defence), [later rulings](log/DECISIONS.md#2026-12-20--landless-betrayal-the-timer-and-the-fill-tool).

**Leaving.** A Lobby button is in the waiting room, under your crest (two presses during a match, one after it). When everyone has left, the match is over: it leaves the list and resets to an empty waiting room with the starting settings.

**Staff** can join any server from the admin panel, whatever the match's rules: full, friends only, invite only, started, or removed by the host. They come in above the match's player limit, so nobody loses a place. Only a server at Roblox's own limit (60 players) makes room, by disconnecting the last non-staff player to arrive, with a message (agent's call).

History: [Lobby design](superpowers/specs/2026-12-16-lobby-design.md), [Lobby approved](log/DECISIONS.md#2026-12-16--lobby-approved), [Staff get into any server](log/DECISIONS.md#2026-12-17--staff-get-into-any-server), [Players start apart](log/DECISIONS.md#2026-12-16--players-start-apart), [Match Structure](archive/2026-12/GAME_DESIGN.md#match-structure), [Public product match entry](archive/2026-12/GAME_DESIGN.md#public-product-match-entry-future--not-current-work)

## Winning and how a match ends

There is one way to win: your realm holds enough of the map. On Vale that is 23 of 32 provinces (70%).

**What counts as your realm's land**

- Your own provinces and your player vassals' provinces count in full.
- A province held by an AI lord counts one third.
- Empty land counts toward the size of the map.

**Timed matches need less land late on.** For the first two thirds nothing changes. Then the number drops in steps:

| 30-minute match | 1-hour match | Provinces needed on Vale |
| --- | --- | --- |
| 0:00 | 0:00 | 23 |
| 20:00 | 40:00 | 20 |
| 22:00 | 44:00 | 16 |
| 24:00 | 48:00 | 13 |
| 26:00 | 52:00 | 10 |
| 28:00 | 56:00 | 8 |

- With **No limit**, 23 provinces wins at any time and nothing drops.
- 8 is the lowest it goes. If nobody has 8, the match goes on until someone does.
- The clock starts when the match starts.
- If two realms have enough, the bigger one wins. If they are tied, the match goes on until one pulls ahead.
- AI rulers can't win.
- Allies don't share a win. Only one realm wins.

**What players see.** The line at the top shows the time left and the land needed. Press it for the next drop. Two minutes before each drop everyone is told the new number, or, if a realm already has enough for it: "Vee wins in 2 minutes unless someone takes their land! Their land is in Westreach." (on a map with one island, the region)

**The end.** The match ends once. Attacks, building, recruiting and deals all stop. For three seconds the winner's name stands over the final map: Victory for the winning ruler, Realm Victory for their vassals and Defeat for everyone else. Then everyone is back in the war room.

- **The replay** plays on the wall for everyone at the same moment: 30 seconds for a 30-minute match, 40 for an hour, 50 for one without a limit, over and over. Boards beside it show the final ranking and the moments that mattered.
- **Look closer** opens it on your own screen: pause, 2x, a bar to drag, everyone's numbers, and key moments that jump to their place.
- **Final map**, **Result** and **Lobby** are under your crest.
- Someone who left keeps their place in the ranking, marked "left".

**Play again** is a vote. It takes effect when half of the connected players (rounded up) have voted **and** the replay has played once, at most 50 seconds after the end. If everyone has voted, it goes at once. Then everyone is in this match's waiting room, which works as before.

[Win screen design](superpowers/specs/2026-12-24-win-screen-design.md).

History: [Lobby design](superpowers/specs/2026-12-16-lobby-design.md), [Match ending design](superpowers/specs/2026-12-16-match-ending-design.md), [Lobby approved](log/DECISIONS.md#2026-12-16--lobby-approved), [No time limit until there is a lobby](log/DECISIONS.md#2026-12-16--no-time-limit-on-matches-until-there-is-a-lobby), [AI vassals are worth about one third](log/DECISIONS.md#2026-12-15--ai-vassals-are-worth-about-one-third), [Victory Conditions](archive/2026-12/GAME_DESIGN.md#victory-conditions), [Domination](archive/2026-12/GAME_DESIGN.md#authorized-unclaimed-conquest-and-domination-v0x--2026-10-10), [Conquest and victory report](archive/2026-12/CONQUEST_VICTORY.md)

## Diplomacy and alliances

There are two deals: a **Non-Aggression Pact** and an **Alliance**.

**Making a deal**

- One ruler offers, the other accepts or declines. An offer lasts 30 seconds.
- A deal covers the two rulers who made it and everyone below them.
- Independent rulers can always make deals. A vassal can only with their liege's treaty permission, or when their liege's council has a say.
- The same two rulers can hold both deals at once.
- You can have as many allies as you like.
- AI rulers refuse every deal.

**What each deal does**

| | Pact | Alliance |
| --- | --- | --- |
| Neither side can attack the other | Yes | Yes |
| A private chat between the two rulers | No | Yes |
| You may ride into their land and wait there | No | Yes |
| You may help in their battles | No | Yes |

**Breaking a deal**

- Either side can break it without the other's consent.
- It takes 1 minute. Both sides are told, and the peace holds until then.
- A ruler who loses independence or leaves the match loses their deals at once.
- There is no other penalty.

**Helping an ally defend**

- When your ally, or a vassal of theirs, is attacked, you are told and can ride there and send troops. You must be there, like any defender.
- One ally can help on each side of a battle: the first to send troops.
- Each helper loses troops in proportion to what they sent. The land stays with its owner.

**Helping an ally attack**

- When your ally attacks another ruler, you can ride there and join. You stay until the battle ends.
- The land goes to whoever started the attack, and a beaten player serves them.
- Attacks on empty land, and attacks by an ally's vassals, can't be joined.

**Limits on helping**

- Only the two rulers who made the alliance can help, not their vassals.
- A vassal who has an alliance needs their liege's war permission to join an attack.
- You can't help against your own realm, or against anyone you have a deal with.
- If the alliance ends during a battle, the helper's troops go home and the battle goes on.
- The enemy sees only the combined number of troops, when the battle is decided.

History: [Alliances design](superpowers/specs/2026-12-16-alliances-design.md), [Alliances matter](log/DECISIONS.md#2026-12-16--alliances-matter), [Councils get a say](log/DECISIONS.md#2026-12-16--councils-get-a-say-and-land-can-be-bought), [Alliances](archive/2026-12/GAME_DESIGN.md#alliances--director-approved-2026-12-16), [Diplomacy V0.1](archive/2026-12/GAME_DESIGN.md#diplomacy-v01)

## AI rulers

AI rulers are independent neighbors who fill the map when few players are in. New AI features are paused: AI rulers and AI lords stay as built, with fixes only, apart from what the Director unpaused on 2026-12-20 (lords' reports, the lord's Build or Arm choice, and AI rulers' lines).

**How many and where**

- The host picks None, 3 or 6. A match starts on 3.
- Each starts as a player does: one random province away from other rulers when there is room, 350 troops, 100 gold and an army limit of 500.
- They are marked **(AI)**.
- Players get their land first, so an AI ruler never takes a player's start.
- They do nothing while no player is in the match.

**What they do**

- They take empty land next to theirs: the first attack 1 to 3 minutes into the match, then about one every 2 minutes, up to 3 provinces.
- They stop growing when 8 empty provinces are left, so late joiners still get land.
- They attack empty land only with at least 1.15 times its defenders.
- They pay normal prices and get nothing free. They build Farms and one Castle level, recruit, and build no Towns.
- Like players, they must be in a province to recruit, build or repair there, so they ride to it first. Defending and attacking come first.

**Defending**

- Every province they hold has at least 225 defenders. (A player's has 100; empty land has 300.)
- Their army defends where the ruler is. They ride to an attacked province if they can arrive in time. If they can't, the local defenders fight at once and the attacker doesn't wait.

**Fighting back**

- They never attack a player first.
- If you take their province in battle, they try once to take it back, about a minute later, and only with a fair chance (1.15 times the expected defense). The holder is warned: "Corwen (AI) is riding to retake Riverholt!"
- They try once per province in a match, and give up 2 and a half minutes after losing it.
- They never take a Capital or a player's last province.

**Limits**

- They make no deals, serve nobody and have no vassals.
- They can't win and can't claim titles.
- Each province you take from them counts fully. When the last one falls, that ruler is gone for the match.
- An AI neighbor doesn't stop you placing a Capital.

**What they say**

Words only; nothing else about them changed.

- When you take one of their provinces in battle, you are told: "Bryn (AI) wants Northvale back."
- When they claim empty land next to yours: "Perrin (AI) claimed Ironlea, next to your land."
- Each AI ruler says at most one such line every 5 minutes.
- When an AI ruler loses their last province, everyone who can see it is told: "Kestrel (AI)'s realm has fallen to Vee."

History: [AI rulers on the map design](superpowers/specs/2026-12-16-ai-rulers-on-the-map-design.md), [AI deals design (turned down)](superpowers/specs/2026-12-16-ai-deals-design.md), [Be there to act design](superpowers/specs/2026-12-16-be-there-to-act-design.md), [Lobby design](superpowers/specs/2026-12-16-lobby-design.md), [AI rulers start on the map](log/DECISIONS.md#2026-12-16--ai-rulers-start-on-the-map), [AI stays where it is](log/DECISIONS.md#2026-12-16--ai-stays-where-it-is-players-are-the-game), [AI Simulation](archive/2026-12/GAME_DESIGN.md#ai-simulation)

## Messages

All chats are behind the Chat button. Roblox filters all text, and Roblox's own chat window is off.

| Chat | Who can read it |
| --- | --- |
| **Waiting room** | Everyone in the match, before it starts |
| **Diplomatic** | Public, fog or not; the speaker's title and color show only if you can see them. Rulers of realms up to 2 realms away from the sender |
| **Council** | A ruler and their direct vassals. You can be in your liege's council and have your own |
| **Allies** | The two rulers of one alliance. Each alliance has its own chat |
| **Direct** | Two rulers whose own provinces share a border |

- Diplomatic reach is worked out as each message is sent, so two people in one conversation may see different parts of it. That is intended.
- Distance doesn't limit Council or Allies. Vassals don't get their liege's Allies chats, and a pact gives no chat.
- Direct counts only land you hold yourself. If the border is lost, neither side can send.
- Chats last for the match only. The game never checks what players claim; you may lie about your troops.

**Names.** A speaker's title is in their realm's map color and their name in their own color. One badge follows, the highest that applies to you as the reader: Realm leader, Your liege, Council, Ally, Your vassal, or none.

**Notices.** The Chat button shows a red dot until every chat with something new has been opened. Each chat explains in one line who can read it.

History: [Chat names show territory color and highest status](log/DECISIONS.md#2026-12-16--chat-names-show-territory-color-and-highest-status), [Observer moves into the admin panel](log/DECISIONS.md#2026-12-16--observer-moves-into-the-admin-panel), [Player communications](archive/2026-12/GAME_DESIGN.md#player-communications-pre-v05-required--implemented--not-director-accepted), [Communications report](archive/2026-12/COMMUNICATIONS_IMPLEMENTATION.md), [Lobby design](superpowers/specs/2026-12-16-lobby-design.md)

## The 3D campaign map

The map is real 3D land seen from a tilted camera. It changes the look and the camera only. No rule depends on it: distances, trip times, battles and prices are the same as on the flat map.

**Land**

- Hills, mountains, forests, beaches and sea, built from the map's own data. Natural up close; zoomed out, realm colors spread over it.
- Borders are strong between realms, lighter between liege and vassal, and faint inside one ruler's land.
- No marks show which provinces you can attack. The land's card says so, and dragging your ruler lights up the land you can reach.

**Roads.** Every way a ruler can ride has a clear track that goes around mountains and buildings. This must hold on every future map.

**Riders and ships**

- Every ruler is a medieval rider in their map color, not their Roblox avatar. AI lords are slightly smaller, without a cloak.
- Riders gallop along the tracks and stand side by side in a province, with their crest and the seconds left on a trip above them. A King's or an Emperor's crest wears a small crown. [Ruling](log/DECISIONS.md#2026-12-24--the-gui-approved-with-three-fixes-bigger-maps-the-finished-room-and-the-badge-crown).
- Every sea trip shows a ship in the ruler's color.
- In battle the attacker and a present defender face each other.
- Riders can't be met or chased in the open.

**Towns and castles**

- Farms, Towns, Castles and Capitals stand on the map at their real level, 1 to 5.
- Banners show the holder's color. Damage shows as burnt roofs and smoke. A lost Capital is a ruin.
- A new level rises out of the ground in about a second. Empty land shows only its tracks.

**Camera.** Drag or WASD moves, scroll zooms, Q and E or right-drag turns, V follows your ruler, and Recenter shows everything with north up. A match opens on your ruler.

**Zoomed out.** Riders give way to crests alone, and buildings give way to icons with level numbers.

**Weak devices.** A device that can't draw the far land sees a small, plainer copy of the same map when zoomed out: small steps along the shore and no bare yards. Everyone else sees the map as it was. [Ruling](log/DECISIONS.md#2026-12-24--armies-accepted-the-weak-phone-map-the-corner-map-and-two-proposals).

**Corner map.** Off since 2026-12-25: zooming all the way out shows the whole realm. The attribute `CornerMap` on Workspace brings it back, at the top left under the news line.

**Flat map.** The old flat map shows while the land is being built, and stays if the models are missing. A tester can switch a whole server to it.

Day, night and seasons are put off.

History: [3D map design](superpowers/specs/2026-12-16-3d-map-design.md), [Riders design](superpowers/specs/2026-12-16-riders-design.md), [Towns and castles design](superpowers/specs/2026-12-16-towns-and-castles-design.md), [Bannerlord is the goal](log/DECISIONS.md#2026-12-16--bannerlord-is-the-goal-for-the-3d-map), [Riders on the map](log/DECISIONS.md#2026-12-16--riders-on-the-map), [Towns and castles on the map](log/DECISIONS.md#2026-12-16--towns-and-castles-on-the-map), [Roads first, seasons later](log/DECISIONS.md#2026-12-16--roads-first-seasons-later), [No attack marks](log/DECISIONS.md#2026-12-16--no-attack-marks-on-the-map), [GUI-First Presentation](archive/2026-12/GAME_DESIGN.md#gui-first-presentation)

## Devices

- On joining, a card asks "What are you playing on?": **Phone**, **Tablet** or **Computer**, with the game's guess in gold. Settings, under your crest, reopens it.
- The choice changes only the layout. Touch, mouse and keyboard always work, whatever you picked.
- **Phone:** the map fills the screen. Landscape only.
- **Tablet:** the computer layout, with touch tips and landscape only (agent's call).
- **Touch:** one finger selects or drags, two fingers zoom and turn, troop sliders follow a finger, and dragging your ruler onto land attacks it or rides there. Tapping the land and pressing the button does the same.
- The choice, and each player's own text size, are kept between the lobby and matches, and forgotten when you leave the game.
- Consoles are undecided and not offered. Phones come first.

History: [Phone layout and touch](archive/2026-12/PROGRESS.md#phone-layout-and-touch--2026-12-16), [Explicitly Deferred Features](archive/2026-12/GAME_DESIGN.md#explicitly-deferred-features)

## Sound

Design: [sound design](superpowers/specs/2026-12-20-sound-design.md). Sounds chosen by the testers' vote on 2026-12-20.

- **Every event in the design's list has a sound.** Music, ambience and the big moments come from Roblox's partner libraries (APM Music, Pro Sound Effects). The small interface sounds are our own, made from code.
- **Music has three states.** Calm in the lobby, the waiting room and at peace; War while you are in a battle or your land is attacked, held 20 seconds after; Final in the last 5 minutes of a timed match, or when any realm is 2 provinces or fewer from winning. Changes crossfade over 4 seconds. Calm plays its track, then 30 to 60 seconds of silence.
- **Ambience follows the screen:** wind far out; birds, a town, or the sea up close; a battle when one is near. Your own battles are heard from anywhere on a computer.
- **Each player sets Music, Effects and Interface** on the Device card, plus Mute all. Remembered between visits. Ambience follows Effects.
- **Phones:** music and ambience start at 70%, at most 4 sounds at once (8 on a computer), and battle ambience only when zoomed in.
- **Never annoying:** each sound has a least gap; when something big plays, quieter sounds with it are dropped and the music dips; you hear only your own news.

## Staff and moderation

**Reports**

- Any player can report another with `/report`. A reason of 10 to 500 characters is required.
- The player list in the report window shows this server first, or the whole player list.
- One report a minute, and at most 5 in 10 minutes.
- Roblox filters the reason before it is saved.
- When staff read a reason: if its author is in the server it is filtered again as them, and withheld if that fails. If the author has left, the saved, already-filtered text is shown. If nothing was saved, it is withheld. The same goes for warning reasons.

**Warnings.** Staff can add a warning to a player's record and remove one. Every change is kept in a staff-only record. A warning brings no automatic punishment.

**Who is staff**

| Role | Can |
| --- | --- |
| Moderator and above | Read and remove reports, add and remove warnings, see the server list and join any server |
| Tester (named accounts, and SuperAdmin and above) | Everything above, plus the tester commands and observer |

**The admin panel** is Kohl's Admin. It is only a way to type commands and read lists, never a source of game rules: commands act through the game's own rules. Commands for Roblox characters (fly, kill and the like) are off.

**Observer.** A tester turns it on with `;observer`. Every chat in the server then shows in the admin Logs, read-only, with the chat's name and the speaker's standing in neutral words ("Vassal of Vee"). It starts off, and turning it off is the mute. In Logs, staff names take their rank's color and everyone else's is white.

**Tester commands**

| Command | Does |
| --- | --- |
| `;restartmap` | Restarts the match for everyone, with no vote. Keeps the settings and skips the waiting room |
| `;matchtime <minutes>` | Jumps a timed match's clock |
| `;newserver [names]` | Opens a new match with you as host and brings the named players. Only friends can find it |
| `;flatmap on/off` | Switches everyone in the server between the flat map and the 3D map |
| `;fog on/off` | Fog of war for the whole server. On unless switched off; the match goes on |
| `;smallmap on/off` | Lets weak devices use the small copy of the map, or not. On unless switched off |

**Servers list.** Rows say Lobby or Match, and waiting, playing or ended. Join works on every row.

Asked for, not yet designed: the Servers list showing each match's settings (length, AI rulers, player limit, who can join, joining late) from a button on the row.

History: [Staff get into any server](log/DECISIONS.md#2026-12-17--staff-get-into-any-server), [Observer moves into the admin panel](log/DECISIONS.md#2026-12-16--observer-moves-into-the-admin-panel), [Tester restart without a vote](log/DECISIONS.md#2026-12-15--tester-restart-without-a-vote), [New server command](log/DECISIONS.md#new-server-command--2026-12-15), [Report player filter](log/DECISIONS.md#2026-12-15--report-player-filter), [Admin / Testing Infrastructure](archive/2026-12/GAME_DESIGN.md#admin--testing-infrastructure-v01), [Moderation plan](archive/2026-12/MODERATION_PLAN.md), [Admin permissions](archive/2026-12/ADMIN_PERMISSIONS.md)

## Future, not scheduled

Described in the old design, never built, and not on the roadmap. Each needs its own design and approval.

- [Character and dynasty simulation](archive/2026-12/GAME_DESIGN.md#character--dynasty-simulation): houses, marriage, heirs and family.
- [Traits and attributes](archive/2026-12/GAME_DESIGN.md#character-traits--attributes) for characters.
- [Succession](archive/2026-12/GAME_DESIGN.md#succession): playing on as your heir, with ageing and generations.
- [Religion](archive/2026-12/GAME_DESIGN.md#religion): following, spreading and fighting over faiths.
- [Schemes and internal politics](archive/2026-12/GAME_DESIGN.md#schemes--politics-internal-politics): factions, claimants, rebellions, assassination.
- [Relationships and opinion](archive/2026-12/GAME_DESIGN.md#relationships--diplomacy): marriage deals, guarantees, tributaries, coalitions, trust.
- [Events and emergent storytelling](archive/2026-12/GAME_DESIGN.md#events--emergent-storytelling): character events.
- Other ways to win: [Religious](archive/2026-12/GAME_DESIGN.md#religious), [Dynasty](archive/2026-12/GAME_DESIGN.md#dynasty), [Economic](archive/2026-12/GAME_DESIGN.md#economic), [Diplomatic](archive/2026-12/GAME_DESIGN.md#diplomatic).
- [Account-level persistence](archive/2026-12/GAME_DESIGN.md#account-level-persist-between-matches): Crowns, Lifetime Support, and [saving between matches](archive/2026-12/GAME_DESIGN.md#savingpersistence).
- [Influence](archive/2026-12/GAME_DESIGN.md#match-resources-reset-each-match), the third match resource.
- [Vassal obligations](archive/2026-12/GAME_DESIGN.md#realm--vassal-management): tax and troops owed to a liege.
- [Long-distance and spy messages](archive/2026-12/GAME_DESIGN.md#future-long-distance--espionage-communication-undesigned).
- [Staff announcements](archive/2026-12/GAME_DESIGN.md#player-communications-pre-v05-required--implemented--not-director-accepted) to a whole server.
- [Custom realm names](archive/2026-12/GAME_DESIGN.md#realm-naming).
- [Rebinding controls](archive/2026-12/GAME_DESIGN.md#configurable-controls-future--not-current-work) in a Settings menu.
- [Battle history](archive/2026-12/GAME_DESIGN.md#explicitly-deferred-features), a record of past battles.
- [50 players in one world](archive/2026-12/GAME_DESIGN.md#multiplayer): matches hold 16 at most today.

History: [Explicitly Deferred Features](archive/2026-12/GAME_DESIGN.md#explicitly-deferred-features), [Long-Term Vision](archive/2026-12/GAME_DESIGN.md#long-term-vision), [AI stays where it is](log/DECISIONS.md#2026-12-16--ai-stays-where-it-is-players-are-the-game)
