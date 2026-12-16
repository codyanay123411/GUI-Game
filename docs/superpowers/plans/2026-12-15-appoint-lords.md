# Appointing AI Lords Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** A ruler hands one of their provinces to an AI lord, who becomes their vassal and defends it with the troops left there.

**Architecture:** A new `LordService` validates one request, then changes hierarchy, troops and land in one step with no yields. Each existing service keeps owning its data. `MilitaryService` commits an AI holder's troops through the shared defense already built.

**Tech Stack:** Luau, existing services, Studio Play fixtures through the Roblox Studio tools.

**Spec:** [AI lords: first version](../specs/2026-12-15-ai-rulers-design.md), build step 3, first half. Lords spending their own gold (repair, build, recruit) is the second half and has its own plan.

## Global Constraints

- Nothing is created for free: a lord starts with 0 gold and only the troops left by their liege.
- Army limit is one third of a player's, rounded down to 10: 160 with no Town.
- Refused on the ruler's last province, their Capital, land under attack or with ships on the way to it, someone else's land, too many troops, outdated or repeated requests, and after the match ends.
- **Added while planning:** also refused while the ruler's own ships are still sailing from that province. Departure land must stay theirs, so appointing would otherwise recall the fleet.
- Appointing or losing a lord never cancels another battle, fleet or treaty request.
- Only the direct liege sees a lord's troops and gold. The defending ruler sees the troops in that battle.
- Display names end in "(AI)", so every screen marks them. Rules use the public `isAI` value.

## Review Focus

- The liege leaves or loses their Capital: the lord goes too and the land becomes Unclaimed.
- The lord's province falls: the attacker owns it, and the lord and survivors are gone.
- The same request arrives twice: one lord, one transfer.
- The liege becomes a vassal or betrays: the lord stays with them.
- An AI lord is offered fealty, a treaty, a message or permissions: none of these appear or succeed.

### Task 1: Server rules

**Create:** `ReplicatedStorage/Shared/Config/LordConfig.luau`, `ReplicatedStorage/Shared/Util/LordPolicy.luau`, `ServerScriptService/Services/LordService.luau`.
**Modify:** `PoliticalDomain`, and the Hierarchy, Economy, Military, Warfare, Building, Diplomacy, Permissions, Communications and MatchReplay services, plus the server bootstrap.

**Interfaces produced:**
- `LordPolicy.Reason(facts): string?`, `LordPolicy.ArmyLimit(townLevels): number`, `LordPolicy.MaxTroops(available, townLevel): number`, `LordPolicy.TroopStops`
- `LordService.Appoint(rulerId, territoryId, troops, revision): (boolean, string)`
- `Hierarchy.IsAI`, `StageLord`, `PublishLord`, `RemoveLord`; `Economy.AdmitLord`, `Military.AdmitLord`; `Warfare.IsContested`, `Warfare.HasFleetFrom`
- Remotes `LordsClientEvent` (`Ready`, `Appoint`) and `LordsServerEvent` (`State`, `AppointResult`)

Steps: failing fixture, implement, rerun with every Global Constraint and Review Focus line.

### Task 2: Screen

**Modify:** `ContextActionResolver`, `RealmOverviewView`, `MapContextState`, `MapContextController`, `RealmOverviewController`.

- **Appoint lord** on your own provinces opens a review: what you give up, a five-stop troop choice (0 to 100% of the limit), one confirm button, and the reason when it is refused.
- Info on your own lord shows their troops and gold. Realm size also shows what it counts as when that differs.

### Task 3: Records

Update Progress, Changelog, Playtest Backlog, Architecture, Game Design and the design's status, then commit.
