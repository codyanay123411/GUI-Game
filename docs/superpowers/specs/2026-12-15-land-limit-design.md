# Land limit and lords' share

Status: approved by the Director on 2026-12-15. Nothing here is built yet.

## Why

Handing land to an AI lord is usually worse than keeping it. The Director wants a reason to delegate, as in Crusader Kings 3: you can only run so much land yourself, so you hand the rest to AI lords now and to players later.

## Rules

**Ruled**
- Every ruler has a limit on the provinces they run themselves: 2 for a Lord, then 75% of the land their own title needs on that map. Land held by vassals doesn't use it. The same rule covers players and AI. (Approved earlier in the [expansion plan](../../../AI/POLITICAL_EXPANSION_PLAN.md#6-personal-domain-allowance-and-overextension).)
- Land over the limit earns no gold. (Director, 2026-12-15.)

**Proposed: the limit**
- Round down, so 32-province Vale gives Duke 3, King 7 and Emperor 15. The limit follows the title you hold and rises as soon as you claim a higher one. On small maps, a higher title never has a lower limit than the one before it.
- Your best-paying provinces count first, farm included. This is automatic. If you lose one, the next best starts paying at the next payout.
- Land over the limit keeps everything else: full value toward victory and titles, Prestige, buildings, army limit from Towns, recruiting and defense.
- Nothing is taken away, and there are no other penalties. You can conquer and hold as much as you like.
- Title gold bonuses apply to the land that pays.

**Proposed: the lords' share**
- An AI lord pays one third of their gold income, farm included, to their direct liege at every payout. They keep two thirds. No gold is created.
- Exact thirds carry over between payouts, so nothing is lost to rounding.
- The share gets no title bonus and doesn't pass further up if the liege has a liege of their own.
- It stops when the lord is gone or the match ends.
- Player vassals pay nothing for now. That is decided with giving provinces to players.

## What it does

Plain provinces at 5 gold a minute, for a Lord holding 4:

| Choice | Gold a minute |
| --- | ---: |
| Today, keep all 4 | 20 |
| New, keep all 4 | 10 |
| New, hand 2 to AI lords | 13.3 |

A lord with a full farm earns 25 and pays you 8.3.

Keeping extra land still gives more Prestige and counts in full toward titles and victory. Handing it over gives gold, defenders and upkeep. That is the choice.

**Watch in playtests**
- Early gold is tighter: a Lord stops at 2 paying provinces until Duke, which needs 4. Farms matter more.
- A lord's first purchase takes about 3 minutes instead of 2, because they keep 3.3 gold a minute.
- The limit, the share and the lord's starting gold are config values.

## What players see

- **Economy:** "Land you run: 4 of 2", and "From your lords: +3.3 per minute".
- **Province info, over the limit:** "Over your limit: earns no gold".
- **Appoint lord:** "Pays you 1.7 gold a minute".
- **Lord's info:** the share they pay. Only their liege sees it.
- The top bar's gold per minute shows the real total.

## Approaches

- **Extra land earns nothing (chosen):** easy to read, and handing land over never costs gold.
- **All income drops 10% per extra province:** by the numbers, a Lord still gains from each extra province up to 6, so it doesn't push anyone to delegate.
- **Can't hold more than the limit:** forces a choice in the middle of a war and makes winning nearly impossible. An Emperor with 15 provinces and AI lords on the other 17 reaches 20.7 of the 23 needed.

## Built for later

- **Giving provinces to players:** uses the same limit, for giver and receiver. Their share can use the same payout step.
- **Betrayal:** a disloyal lord can hold back their share.
- **Travel and 3D:** the limit depends only on title and map, so nothing changes.

## For the builder

- One pure shared function decides the limit and which provinces pay. The payout, the income shown and every screen use it, so they can't disagree.
- `EconomyService` stays the owner of gold. The lord's payment and the liege's credit happen in the same payout step.
- Title land requirements come from the map's resolved values. Don't hardcode Vale.
- When this ships, update the Game Design rules that say a vassal's gold never reaches their liege and that all directly owned land pays.

## Not in this version

Giving provinces to players, player vassals paying a share, choosing which provinces pay, changing the share, and taking land back from a lord.

## Done when

- Payouts match the screen at, under and over the limit, for every title.
- Losing land, gaining a title, a damaged farm, a lost lord and a restart all correct the next payout.
- A lord's payment plus what they keep always equals what they earned.
- Victory, titles, Prestige and army limits are unchanged by the limit.
- Other players can't see a lord's share.
