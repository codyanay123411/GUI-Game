# Lord Loyalty Implementation Plan (breaking away, step 1)

**Goal:** A liege sees how loyal each AI lord is and why, and can send gifts. Nobody leaves yet.

**Spec:** [AI lords can break away](../specs/2026-12-16-lord-loyalty-design.md), the Loyalty rules and build step 1 only.

**Architecture:** `LordPolicy` holds the pure rules (word, change per minute, reason). `LordService` keeps each lord's number, asks `RulerTravelService` where the liege is, and hears from `MilitaryService` when a province is held. The number never leaves the server; the direct liege gets the word and one reason.

## Interfaces

- `LordConfig.Loyalty`: every number in the spec's table.
- `LordPolicy.LoyaltyWord(value): string`, `LoyaltyDrift(near, outnumbered): number` (per minute), `LoyaltyReason(near, outnumbered): string`.
- `MilitaryService.SetHeldObserver((territoryId, sent: { [rulerId]: number }) -> ())`, called once when owned land is held.
- `LordService.Gift(liegeId, lordId): (boolean, string)`; `LordsClientEvent "Gift", lordId, requestId`; reply `GiftResult`.
- `LordService.DebugPassTime(seconds)`: server tests only, no remote.

## Review Focus

- Standing next door counts; riding or sailing past doesn't.
- A liege between the lord and the top ruler can't send troops, so being there counts as helping and being away costs nothing.
- A cheap attack repeated to ruin a rival's lord: the −20 is limited per lord.
- Gift: someone else's lord, too little gold, too soon, repeated or old request, ended match. Gold always adds up.
- Restart, a lost lord, and a liege who leaves clean up; no rival receives the word, troops or gold.

## Tasks

- [x] Server: config, policy, observer, loyalty, gifts. Fixture for every Review Focus line.
- [x] Screen: word, reason and gift button in the province panel; largest text and narrow window.
- [x] Records, then save.
