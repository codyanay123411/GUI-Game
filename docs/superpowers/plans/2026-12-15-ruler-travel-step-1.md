# Ruler Travel, Step 1 (Travel) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Every ruler has a place on the map, and a player can send their own ruler to any province in their realm.

**Architecture:** `TravelPath` is a pure shared module that finds the fastest trip and says where a trip is at a given moment. `RulerTravelService` owns positions and trips. Clients receive timed points and draw them with the synchronized server clock, so every player sees the same trip.

**Tech Stack:** Luau, existing services, Studio Play fixtures through the Roblox Studio tools.

**Spec:** [Ruler travel and garrisons](../specs/2026-12-15-ruler-travel-design.md), build step 1 only.

## Global Constraints

- No battle rule, troop count or existing sea attack changes in this step.
- 25 map units a second on land. Sea legs take `NavalRoutes.TravelSeconds`, and only join different islands.
- Cross any land, stop only in your own realm. Turn around on land, never on a ship.
- Captured or lost province: move at once to the nearest own province, or the nearest in the realm if you hold none.
- Positions and trips are public. Troop counts never appear with them.
- AI lords stay home.
- **Settled while planning:** a trip to a province that leaves the realm is checked on arrival. A ruler with no land anywhere in their realm has no crest. The match ending doesn't stop a trip already under way, but no new one can start.

## Review Focus

- Two quick clicks, or a click on the place you're already going, never restart the trip.
- Turning around halfway to a neighbor costs only the distance already ridden.
- The destination, or all of your land, is lost during a trip.
- Leaving a realm while standing in your liege's land.
- A restart or an emptied server during a trip: the old arrival never touches the new match.

### Task 1: Routes

**Create:** `ReplicatedStorage/Shared/Util/TravelPath.luau`, `ReplicatedStorage/Shared/Config/TravelConfig.luau` (`LandMapUnitsPerSecond = 25`).

**Interfaces produced:**
- `TravelPath.Build(map, landSpeed): Graph`, `TravelPath.AddNextSea(graph, map, navalConfig): boolean` (false when none are left)
- `TravelPath.Find(graph, origin: Point, starts, targetId): { Stop }?`, `TravelPath.Standing(graph, id)`, `TravelPath.Turning(graph, stops, elapsed)`, the last two returning `(origin, starts)`
- `TravelPath.At(stops, elapsed): (x, y, legIndex)`, `TravelPath.IsSailing(stops, elapsed): boolean`

Checks: every pair of provinces has a route; neighbors take distance / 25; sea legs match the sea attack's time; turning back costs the distance ridden.

### Task 2: Server

**Create:** `ServerScriptService/Services/RulerTravelService.luau`. **Modify:** `Bootstrap.server`, `MatchReplayService`, `AdminBridge`, `AdminKohlAddon`.

**Interfaces produced:**
- `RulerTravelService.Go(rulerId, territoryId): (boolean, string)`, `.GetPosition(rulerId)`, `.DebugPlace(rulerId, territoryId): (boolean, string)`
- Remotes `TravelClientEvent` (Ready, Go) and `TravelServerEvent` (State, Notice)
- Admin: `;inspectruler` includes the position; `;setposition <player|rulerId> <territoryId>`

### Task 3: Screens

**Create:** `StarterPlayerScripts/Controllers/MapRulerCrests.luau`. **Modify:** `MapContextState`, `ContextActionResolver` (Go here, "You are here", "Arriving in 8s"), `MapContextController`, `TerritoryMapController`, `WarfareController` (notices).

### Task 4: Records

Update Progress, Changelog, Playtest Backlog, Architecture, Game Design, presentation notes and the design's status, then commit.
