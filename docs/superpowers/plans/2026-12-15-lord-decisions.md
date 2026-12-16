# AI Lord Decisions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** An AI lord spends their own gold on repairs, buildings and troops.

**Architecture:** `LordPolicy.Goal` is a pure function that picks the one thing a lord wants next. `LordService` checks it about every 10 seconds and, when the lord can pay, calls the same building and recruiting code players use. Choosing and acting stay separate so other actions can be added later.

**Tech Stack:** Luau, existing services, Studio Play fixtures through the Roblox Studio tools.

**Spec:** [AI lords: first version](../specs/2026-12-15-ai-rulers-design.md), build step 3, second half.

## Global Constraints

- Each lord thinks about every 10 seconds, starting at a random moment.
- A bordering realm is any province next to theirs held by a ruler with a different top ruler.
- Order with a bordering realm: repair, recruit, castle, town, farm. Otherwise: repair, farm, castle, recruit, town. A town is only wanted when the army is full.
- **Settled while planning:** a lord saves for the first thing they want and never skips ahead. Repairs follow the same building order. Farm comes last for a threatened lord because the design names nothing after the castle.
- Normal prices, levels and army limit. Never a Capital. No spending after the match ends.
- Player purchases and receipts behave exactly as before.
- Only the direct liege sees the plan, beside the troops and gold they already see.

## Review Focus

- A lord whose land is captured or whose liege leaves between thoughts spends nothing.
- A rival arrives while the lord is saving for a farm: the next thought recruits instead.
- Everything is built and the army is full: gold is kept and nothing errors.
- Recruiting during a battle: new troops stay out of that battle.
- A player repeats or reorders building requests: same answers as today.

### Task 1: Decisions

**Modify:** `LordConfig` (`ThinkSeconds = 10`), `LordPolicy`, `BuildingService`, `LordService`, `MapContextController`.

**Interfaces produced:**
- `LordPolicy.Goal(facts: GoalFacts): Goal?` where `Goal = { action: "Repair" | "Build" | "Recruit", building: string?, price: number }`
- `LordPolicy.GoalText(goal: Goal?): string`
- `BuildingService.PurchaseForRuler(rulerId, kind, territoryId, operation): (boolean, string)`
- `LordService.Think(rulerId)`

Steps: failing pure test for `Goal`, implement, server fixture for every constraint and Review Focus line, check the lord's Info panel.

### Task 2: Records

Update Progress, Changelog, Playtest Backlog, Architecture, Game Design and the design's status, then commit.
