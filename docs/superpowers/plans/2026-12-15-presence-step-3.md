# Presence Implementation Plan (ruler travel, step 3)

**Goal:** Attacks begin when the ruler arrives, and only a ruler who is there can send troops.

**Spec:** [Ruler travel and garrisons](../specs/2026-12-15-ruler-travel-design.md), Fighting rules and build step 3.

**Architecture:** `RulerTravelService` owns where a ruler is, including at a battle or on a warship. A trip can carry an action that runs on arrival; `WarfareService` and `BetrayalService` supply it, and it repeats every declaration check. `MilitaryService` asks the travel service who is present. No second sea or war path.

## Settled while planning

- Nothing is declared, paid or reserved until arrival. Turning away calls the attack off for free.
- A failed arrival check stops the ruler in the nearest realm province, with a short reason.
- Losing or cancelling puts the attacker back where they set out from at once. Winning puts them in the new province.
- A sea attack rides to the port with the quickest total trip, then launches through the existing transport. Its troops lock at launch, as before.
- Betrayal happens on arrival. If the cost rose on the way, it is called off and can be reviewed again on the spot.
- Joining a defense means sending troops. A defender who is there but sent nobody can still leave.
- Absent defenders count as sending nobody at 40 seconds. One who arrives in time and hasn't chosen keeps the existing 55-second limit.
- Castle guards come from armies that are present. AI lords are always present in their own land.
- The target sees the rider's crest coming; the alert comes when the battle begins, or when ships launch.

## Review Focus

- A ruler never leads two battles or leaves one after sending troops.
- The target changes hands, is contested, or gains a treaty during the ride.
- Attacker ready at once: an absent defender still has 40 seconds.
- Home, port or all land lost while away; a restart or the match ending mid-ride, mid-voyage and mid-battle.
- Switching targets quickly, or repeating a click, never starts two attacks.

## Tasks

- [x] Server: travel, warfare, betrayal, military.
- [x] Screens: ride times, the absent defender's panel, opening the battle on arrival.
- [x] Play fixtures for every fighting rule and Review Focus line; real mouse flow.
- [x] Measure the opening and how often defenders can arrive in time.
- [x] Records, then save.
