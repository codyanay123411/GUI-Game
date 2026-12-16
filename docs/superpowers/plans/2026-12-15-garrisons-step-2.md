# Garrisons Implementation Plan (ruler travel, step 2)

**Goal:** Every owned province always fights with at least 100 defenders.

**Spec:** [Ruler travel and garrisons](../specs/2026-12-15-ruler-travel-design.md), Garrison rules and build step 2 only. Positions still don't affect battles.

**Architecture:** `MilitaryCombat.Garrison` says how many local fighters join. `MilitaryService` adds them when a battle resolves and takes their share of the losses out before any ruler's army pays. No new remote and no stored garrison.

## Rules

- Local fighters = 100 minus the troops both defenders sent, never below 0. Unclaimed land keeps its militia and gets none.
- Castle guards and strength are separate and still add on top.
- They share losses in proportion, are never in any army total, and are whole again next battle.
- The attacker sees one combined defender number. Only defenders see how many were local.

## Review Focus

- Nobody responds: 100 fight and no ruler loses troops.
- A defender sends a few troops: losses split, totals exact, nothing left reserved.
- A shared defense with one or both sending little.
- 100 or more sent: same seed gives the same battle as before.
- Unclaimed land, including militia worn down to 0, is unchanged.

## Tasks

- [x] Measure `MilitaryCombat.Resolve` against absent defenders before the change.
- [x] Server: `MilitaryConfig.MinimumDefenders`, `MilitaryCombat.Garrison` with self-tests, `MilitaryService` resolve, losses, results and admin inspect.
- [x] Screens: attack, battle, result and Info text.
- [x] Play fixture for every Review Focus line; measure real battles after.
- [x] Records, then save.
