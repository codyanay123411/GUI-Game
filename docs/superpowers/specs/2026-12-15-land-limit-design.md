# Land limit and lords' share

Status: approved by the Director on 2026-12-15 and built. The numbers were softened the same day after a playtest; Director acceptance is pending.

**Changed after the playtest (Director, 2026-12-15):** limits went from 2/3/7/15 to 4/6/10/16, the lord's share from a third to half, and the lord's starting gold from 0 to 30. Giving up a 14-gold province took a player from 39 gold a minute to 25 with nothing back, and the first limits would have made gold tighter still.

## Why

Handing land to an AI lord is usually worse than keeping it. The Director wants a reason to delegate, as in Crusader Kings 3: you can only run so much land yourself, so you hand the rest to AI lords now and to players later.

## Rules

**Ruled**
- Every ruler has a limit on the provinces they run themselves: a fixed part of the map by title: 12.5% for a Lord, 18.75% for a Duke, 31.25% for a King and 50% for an Emperor. Land held by vassals doesn't use it. The same rule covers players and AI. (The idea was approved earlier in the [expansion plan](../../archive/2026-12/POLITICAL_EXPANSION_PLAN.md#6-personal-domain-allowance-and-overextension).)
- Land over the limit earns no gold. (Director, 2026-12-15.)

**Proposed: the limit**
- Round up, and never below 2. 32-province Vale gives 4, 6, 10 and 16. The limit rises as soon as you claim a higher title.
- Your best-paying provinces count first, farm included. This is automatic. If you lose one, the next best starts paying at the next payout.
- Land over the limit keeps everything else: full value toward victory and titles, Prestige, buildings, army limit from Towns, recruiting and defense.
- Nothing is taken away, and there are no other penalties. You can conquer and hold as much as you like.
- Title gold bonuses apply to the land that pays.

**Proposed: the lords' share**
- An AI lord pays half of their gold income, farm included, to their direct liege at every payout. They keep the other half.
- A new lord starts with 30 gold of their own. This is the only new gold.
- Exact fractions carry over between payouts, so nothing is lost to rounding.
- The share gets no title bonus and doesn't pass further up if the liege has a liege of their own.
- It stops when the lord is gone or the match ends.
- Player vassals pay nothing for now. That is decided with giving provinces to players.

## What it does

A Lord earning 39 gold a minute from 4 provinces hands over the one earning 14, on safe land:

| | Gold a minute |
| --- | ---: |
| Before | 39 |
| Right after | 32 |
| The lord buys Farm 4 with their starting gold | 34.5 |
| The lord buys Farm 5, about 4 minutes later | 37.5 |

A plain province handed over soon pays 5 a minute, as much as it earned before. If it was over the limit, that is 5 you weren't getting.

Keeping extra land still gives more Prestige and counts in full toward titles and victory. Handing it over gives gold, defenders and upkeep.

**Watch in playtests:** whether gold is still tight, whether lords beside a rival (who recruit first) pay off, and whether 30 starting gold is too generous. All three numbers are config values.

## What players see

- **Economy:** "Land you run: 5 of 4", and "From your lords: +2.5".
- **Province info, over the limit:** "Over your limit: earns no gold".
- **Appoint lord:** "Pays you 7 gold per minute", and the gold you really lose once your next best province starts paying.
- **Lord's info:** the share they pay. Only their liege sees it.
- The top bar's gold per minute shows the real total.

## Approaches

- **Extra land earns nothing (chosen):** easy to read, and handing land over never costs gold.
- **All income drops 10% per extra province:** by the numbers, a Lord still gains from each extra province up to 6, so it doesn't push anyone to delegate.
- **Can't hold more than the limit:** forces a choice in the middle of a war and makes winning nearly impossible. An Emperor with 16 provinces and AI lords on the other 16 reaches 21.3 of the 23 needed.

## Built for later

- **Giving provinces to players:** uses the same limit, for giver and receiver. Their share can use the same payout step.
- **Betrayal:** a disloyal lord can hold back their share.
- **Travel and 3D:** the limit depends only on title and map, so nothing changes.

## For the builder

- One pure shared function decides the limit and which provinces pay. The payout, the income shown and every screen use it, so they can't disagree.
- `EconomyService` stays the owner of gold. The lord's payment and the liege's credit happen in the same payout step.
- The limit comes from the map's province count. Don't hardcode Vale.
- When this ships, update the Game Design rules that say a vassal's gold never reaches their liege and that all directly owned land pays.

## Not in this version

Giving provinces to players, player vassals paying a share, choosing which provinces pay, changing the share, and taking land back from a lord.

## Done when

- Payouts match the screen at, under and over the limit, for every title.
- Losing land, gaining a title, a damaged farm, a lost lord and a restart all correct the next payout.
- A lord's payment plus what they keep always equals what they earned.
- Victory, titles, Prestige and army limits are unchanged by the limit.
- Other players can't see a lord's share.
