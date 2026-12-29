# Decision 014 • Review one dungeon visit

**Accepted for Phase 18, X01–X07.** Keep eligible work visible even when the leveling guide omits it. Check access independently of preparation. A group can make a partial visit worthwhile. It cannot settle missing keys, an unsafe choice or incompatible lockouts.

## Evidence and reuse

Paths below refer to [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) under `addon/Polestar/Dungeons/`. These are internal references. [Decision 007](007-instances.md) pins the ZIP, authoring files, builds, actor lookups and alternative rules. [Licensing](../LICENSING.md) keeps the detailed data and code out of the companion.

| Evidence | Decision |
|---|---|
| `Pickup.lua` lines 1036–1095, 1819–1849 and 2021–2078 | ADAPT `Dungeons.PickupPlan(key, offer)`, `WorkLeft(r, here)` and `RunPlan(key, plan)`. Preserve carried, missing and later work. No implicit pack loading, assumed hand-ins or XP filter. |
| `Dungeons.lua` lines 464–491 and 560–598, `Handin.lua` lines 571–617 | ADAPT `Bosses(key)`, `QuestWings(key, q)`, `HandinPlan(key)` and `HandinFollowUps(plan)`. Keep actor, encounter, selected wing order and necessary dependencies separate. |
| `Attune.lua` lines 128–169 and `Pickup.lua` lines 3158–3238 | REUSE the [offline normalization](../../tools/instances.py) of personal, party, alternative and optional rules. Compare `AttunementState(a)` and `KeySteps(key, includeClosed)`. A quest goal and possession of its reward answer different questions. |
| `Run.lua` lines 115–155 and 367–401 | ADAPT the item-start exception and `Run.BackIn(k)` distinction between resuming an existing run and starting another. Use the [visit proof](../../tools/visits.py) for a required exit. Never infer a reset from leaving. |

REUSE [character reads](010-character-state.md), [eligibility](011-ledger.md) and [area classification](013-readiness.md). The [Atraeau API reference](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) identifies 1.60.1.70790, interface 16001. See `types/WowForeverAPI.lua` lines 31934 and 31947 for `UnitInParty(unit)` and `UnitInRaid(unit)`, lines 17963 and 17986 for `GetInstanceInfo()` and `IsInInstance()`, and line 23787 for `C_RaidLocks.IsEncounterComplete(mapID, encounterID, difficultyID?)`. Membership cannot prove willingness or availability. Saved-instance tuples and group counts still need live confirmation. No new native or private host calls.

## Input and ownership

[ns.Dungeons.Plan(scope, run, inspect)](../../addon/PolestarCompletionist/Dungeons.lua) is private and synchronous. Supply immutable plain data for one selected map, catalog revision, character, route and difficulty. Keep source locators with the scope. Treat results as read-only, including borrowed work and goal records. Invalidate them on any change. An invalid shape, old stamp or changed observation batch returns nil with `scope`, `stale` or `changed` respectively.

- `scope.map` is the instance map ID. Supply dense arrays of up to 64 distinct `work` rows, 16 applicable `gates` and 16 `wings` in the player's preferred order. Mark `covered` true only for a complete declared scope. Smaller reviews of a larger dungeon must retain a coverage warning. Reject oversized lists without truncation. No global optimum or exhaustive game coverage follows.
- Each task has a positive `quest`, one-based `slot` and `kind`. Use the real objective slot for progress. Use slot 1 as a task key for a standalone delivery or starter. Include verified `pickupNPC`, `pickupMap`, `actor`, `item`, `wing`, `order`, `encounter` and `optional` where applicable. Sort unwinged work first, then wing preference, local order and numeric quest and slot. Paired `finishMap` and `finishNPC` fields schedule one exterior hand-in check per quest. Recheck readiness after the run. The result lists only wings with work proposed inside. A door selection and the order of visiting wings are independent.
- `outside` means an external pickup with interior work. `exterior` keeps work such as 167 and 168 outside the portal. `inside` has an internal pickup. `turnin` delivers inside, `delivery` covers an exterior prerequisite, and `followup` records an external check after the run. `starter` looks for an item inside and expects an exterior hand-in. Use `unknown` when the placement or method remains unresolved.
- `inspect(quest, slot)` returns [Readiness.Observe](../../addon/PolestarCompletionist/Readiness.lua) facts for the exact task. Its trusted site reviewer must check target, access, independent loss safety, conflicts and path feasibility. It may attach a numeric `risk` to an unsafe choice. Errors leave the row uncertain. Confirm current nonfailed log state and an unfinished objective before planning credit-bearing work. For a delivery require ready and complete flags plus a readable objective list, which can be empty.
- `run` contains the same map, numeric difficulty, mode and the `serial, at` from `Character.Stamp()`. Rebuild all observations after a change. Never refresh a timestamp on old evidence. Require affirmative `group` for availability and agreement, `access` for verified entry and `safe` for the whole visit, including the impact of skipping work. The provider owns roster size, current open status, character restrictions and loss checks. Unverified access blocks entry even if historical rules appear satisfied.
- A gate uses the [Phase 11 fields](007-instances.md) for a selected character and faction. Check each goal or any alternative, allowing active status only for `onAccept`. An item rule requires a carried count, or independent `partyKeys[item]` for a shared key. An optional door key becomes personal and mandatory at the matching `run.door`. Preserve the historical opening flag separately. Item checks never use the bank.
- `run.save` requires the same observation serial, independently matched map and difficulty, boolean `locked`, explicit `compatible`, observation time `observed` and exclusive `expires` in server seconds. Discard future samples, ages over 30 seconds, expired data and samples at or beyond `resetAt`. The provider must account for extensions and session identity. A fresh saved run can be compatible. Use `encounters[id] == false` for a confirmed outstanding encounter. True or absent withholds that target. Completed encounters confer no drop or quest credit.

## Decisions and limits

Preserve every task in `rows`. Separate `before`, distinct immediate `pickups`, `inside`, conditional `followups`, `after`, `returns`, `review`, `gates`, `blockers` and `warnings`. For a known chain, recheck its one necessary predecessor. Withhold work behind a deferred or unsafe parent. For verified interior links use `after` with that parent ID and require the parent in this visit. A verified `exitNPC` witness from the same proof changes a direct handoff into a required return. Preserve the completion trigger. Conditional steps cannot establish further handoffs. Recompute after observed progress.

Reserve one log slot per distinct proposed quest, including internal pickups and direct handoffs. Require confirmed `freeLogSlots` and `joint` feasibility covering peak demand, intermediate prerequisites, inventory and compatible choices. Never spend a projected free slot. Keep available work visible for review when capacity is unresolved.

| Decision | Meaning |
|---|---|
| `blocked` | Required access, safety, group or save evidence failed or is missing. Candidate lists remain diagnostic. |
| `review` | Check joint feasibility and capacity first. |
| `prepare` | Complete the listed outside checks and refresh. |
| `partial` | Some work fits, but skipped, uncertain or later work needs attention. |
| `ready` | The declared visit has work and passed the supplied checks. No loot, credit or actual admission is promised. |
| `defer` | The player chose to defer or there is no immediate visit. Blockers remain visible. |
| `opportunity` | Explicit group opportunity with usable inside work. Warn about each omitted preparation and retain its trigger. With insufficient capacity keep only active work. |

The default caller mode is `plan`. Use `defer` or `opportunity` explicitly. `deferred[quest]` and `skipOptional` preserve per-task choices. No invitations, quest actions, movement, timers, persistence or background worker start. A future immediate suggestion still requires [action checks](012-actions.md). See the [phase report](../phases/18.md) for the actual traces. Reassess after source or client changes. To roll back, restore the previous package with the client closed. No saved state migration is required.
