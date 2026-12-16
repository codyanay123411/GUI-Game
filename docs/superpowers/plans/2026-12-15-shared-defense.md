# Shared Defense Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** A vassal can send their own troops when their own province is attacked, beside the war's defending ruler.

**Architecture:** `MilitaryService` gives each engagement an optional third side, the province's holder. The two defenders commit separately, fight as one number, and split losses. The existing battle panel reads the new private fields; there is no new remote.

**Tech Stack:** Luau, existing services, Studio Play fixtures through the Roblox Studio tools.

**Spec:** [AI lords: first version](../specs/2026-12-15-ai-rulers-design.md), build step 1 only.

## Global Constraints

- Only the holder and the war's defending ruler can send troops. Each uses their own army only.
- Nothing is sent without a choice. The 40-second window and 55-second limit do not change.
- The battle starts early only when the attacker and both defenders are ready.
- The holder's troops man the castle first, then the defending ruler's, up to the existing limit.
- One combined force uses the defending ruler's bonuses. Losses are split in proportion and always add up.
- Defenders see each other's sent troops. The attacker sees only the combined number, at the reveal.
- Rulers defending land they hold themselves, and attacks on Unclaimed land, play exactly as before.
- Disk and Studio must match after each edit. Short player text.

## Review Focus

- The vassal never responds: the battle resolves at the hard limit with the liege's troops alone.
- The province changes holder within the realm mid-battle (admin transfer): the old holder's troops are released.
- The vassal leaves mid-battle: the war cancels as today and nobody's troops stay reserved.
- The vassal is fighting elsewhere: committed troops cannot be used twice.
- One defender sends 0: all losses go to the other.

### Task 1: Server rules

**Files:** `ReplicatedStorage/Shared/Util/MilitaryCombat.luau`, `ServerScriptService/Services/MilitaryService.luau`, `WarfareService.luau` and `AdminBridge.luau` in the same folder.

**Interfaces produced:**
- `MilitaryCombat.SplitLosses(losses: number, first: number, second: number): (number, number)`
- `Engagement.holderId: string?`, `Engagement.holder: SideState?`; nil when the holder is the defending ruler or the land is Unclaimed
- War row fields for defenders only: `ally = { name: string, sent: number?, ready: boolean }`
- `BattleResult.sideCommitted: number?`, the combined defending force, present only for shared defenses
- `GetEngagementInspect(warId).holder`, shaped like `.defender` (server/admin only)

- [ ] Write a server fixture with three mock rulers (attacker, liege, vassal) and fixed troops. Assert: the vassal can `SetCommit`; a fourth ruler cannot; the battle waits for all three locks; `defenderCommitted` equals the sum; each total falls by its own share; nothing stays reserved; plus every Review Focus line.
- [ ] Run it on current code. Expect the vassal's `SetCommit` to be refused.
- [ ] Implement, with `SplitLosses` cases in `MilitaryCombat.SelfTest`: (0,5,5), (33,100,200), (7,0,20), (7,20,0), (50,50,50).
- [ ] Run the fixture and `SelfTest`. Expect all to pass.

### Task 2: Battle panel

**Files:** `StarterPlayerScripts/Controllers/MilitaryController.luau`.

- [ ] Show the other defender on one line: `<name> sent 200`, `<name> hasn't chosen yet`, or `<name> is ready with 200`.
- [ ] Shared wording: "0 troops: you send nobody." and "Waiting for the others…". The battle summary adds "Your side sent N".
- [ ] In Play, open the panel as the vassal and as the liege. Commit and lock through the real panel. Check an ordinary attack still reads as before.

### Task 3: Records

- [ ] Update the Game Design commitment rules, Progress, Changelog and Playtest Backlog (three-account case). Compile, confirm Studio matches disk, commit and push.
