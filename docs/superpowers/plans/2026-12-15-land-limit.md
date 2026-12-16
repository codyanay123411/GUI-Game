# Land Limit and Lords' Share Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Land over a ruler's limit earns no gold, and AI lords pay their liege half of their gold.

**Architecture:** `LandLimit` is a pure shared module that decides the limit and which provinces pay. `EconomyService` builds one earnings table per ruler from it and uses that same table for payouts and every number shown.

**Tech Stack:** Luau, existing services, Studio Play fixtures through the Roblox Studio tools.

**Spec:** [Land limit and lords' share](../specs/2026-12-15-land-limit-design.md)

## Global Constraints

- Limit: `ceil(map provinces × ratio)` by rank, at least 2. Ratios 0.125, 0.1875, 0.3125, 0.5. Vale32: 4, 6, 10, 16.
- A new lord starts with 30 gold.
- Best-paying provinces (land plus working farm) count first. Ties go by province id.
- An AI lord pays exactly half to their direct liege and keeps half, with exact carry between payouts. The liege's title bonus doesn't apply to it.
- Nothing else reads the limit: victory, titles, Prestige, army limit, recruiting and defense stay as they are.
- A ruler's own economy state goes only to that player. A lord's share goes only to their direct liege.

## Review Focus

- The last province over the limit is captured: the next payout uses the next best one.
- A farm upgrade or damage changes which provinces pay.
- A lord's liege leaves between payouts: nobody is credited twice.
- A remainder carried from before a title change never becomes invalid.
- Appointing a lord from paying land: the panel shows the real loss after the next best province steps in.

### Task 1: Earnings

**Create:** `ReplicatedStorage/Shared/Util/LandLimit.luau`. **Modify:** `EconomyConfig`, `EconomyPayout`, `EconomyService`, `LordService`.

**Interfaces produced:**
- `LandLimit.Limit(rank: number, mapProvinces: number): number`
- `LandLimit.Split(rows: { { id: string, gold: number } }, limit: number): ({ [string]: boolean }, number)` returns the paying set and its total
- `EconomyPayout.Units(goldPerMinute, rank): number` and `EconomyPayout.Credit(units, remainder): (number, number)`
- `EconomyService.GetShare(rulerId): number`, gold per minute paid upward
- Economy state adds `landLimit`, `payingCount`, `unpaid`, `titleBonusGoldPerMinute`, `lordCount`, `lordIncomeGoldPerMinute`

### Task 2: Screens

**Modify:** `EconomyController` (land you run, from your lords), `MapContextController` (over-limit line in Info and Build, share in the lord's Info, real gain and loss in Appoint).

### Task 3: Records

Update Progress, Changelog, Playtest Backlog, Architecture, Game Design, presentation notes and the design's status, then commit.
