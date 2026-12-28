# Decision 009 • Scheduling companion work

**Accepted for Phase 13, 2026-12-28.** B01–B06, supporting I11–I12. A companion worker will need to combine events without scanning every quest or exposing a partial result. Use one cooperative job at a time. Leave the scheduler stopped until an internal consumer supplies a worker. No player tracking, plan selection or new command ships in this phase.

## Evidence and options

At [Polestar v0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab), `docs/API.md` lines 1–7 limit the supported guide interface. The helpers below are private. Paths start at `addon/Polestar/` except where specified.

| Evidence | Decision |
|---|---|
| `Quests/Tracker.lua` lines 1417–1465 and 1477–1497 collect flags behind a pending refresh. `QoL/QoL.lua` lines 309–359 coalesce updates and check a 2 ms budget. | ADAPT the single wake and dirty flags. Choose 0.75 ms within this phase's 0.5–1 ms range. |
| `Core/Init.lua` lines 474–483 wrap timers in `ns.After(seconds, fn)`. `Core/Engine.lua` lines 15471–15518 reject obsolete callbacks with `flushGen`. | ADAPT generation checks. Replace the proposed zero-delay timer in [Decision 002](002-scaffold.md) with one temporary `OnUpdate` for a direct frame boundary and immediate detachment. Keep the one-shot retry in `Spike.lua` unchanged. |
| `Core/Guides.lua` lines 1135–1163 use `Guides.Pace(budget)`. `Core/Unlocks.lua` lines 131–190 and 209–214 build privately, defer in combat and swap indexes. `addon/Polestar_Nav/Routing/PathJobs.lua` lines 441–466, 574–617, 642–664 and 992–996 handle deadlines, combat and cancellation. | IMPLEMENT a private companion job with no dependency on those queues or their internals. Retain the last complete result while replacing it. |

The [development revision](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) is a separate comparison point. The [release archive](../research/release.md) supplies the offline workload. No host code or data was copied into the addon. See [license boundaries](../LICENSING.md).

## Native inputs

REUSE declarations from [Atraeau/WoW-Addons](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655), `docs/api.json` and `types/WowForeverAPI.lua` for Forever 1.60.1 build 70790, interface 16001. [verify_client.py](../../tests/verify_client.py) checks the three function signatures and all event payloads below against pinned files independently of the original probe selection. Registration and actual delivery remain separate live checks.

- `debugprofilestop() → elapsedMilliseconds:number` (15535–15540) reads time since the last profiling reset. Subtract two readings. Never reset the shared timer. A missing, restricted, nonfinite, negative or decreasing sample pauses work. A frozen clock still permits at most 64 steps in one frame.
- `UnitAffectingCombat(unit:UnitToken) → result:bool` (31615) with `"player"` gates each slice. This checks combat only. The global `InCombatLockdown` lacks a matching declaration in the reference and the namespaced declaration lacks a matching globals entry. No protected operations are involved. Check `issecretvalue(value:LuaValueReference) → isSecret:bool` (15461) when available. Guard reads with `pcall`.
- `CreateFrame("Frame")` has a global entry and usage in `src/HelloForever/Core.lua` lines 3–21. Check `RegisterEvent(name) → bool` (26273), confirm ambiguous nil returns with `IsEventRegistered(name) → bool, units` (26209), use `SetScript(scriptTypeName, script)` (27357) and `UnregisterAllEvents()` (26444). Exercise nil script removal in mocks. Confirm behavior on the target build.

| Event signature | Dirty state or control |
|---|---|
| `QUEST_ACCEPTED(questId)`, `QUEST_REMOVED(questID, wasReplayQuest)`, `QUEST_TURNED_IN(questID, xpReward, moneyReward)`, `QUEST_WATCH_UPDATE(questID)` | Use only the first numeric quest ID. The worker must recheck the state. |
| `QUEST_LOG_UPDATE()`, `BAG_UPDATE_DELAYED()` | `log` or `bags` |
| `ZONE_CHANGED()`, `ZONE_CHANGED_INDOORS()`, `ZONE_CHANGED_NEW_AREA()` | `zone` |
| `PLAYER_STARTED_MOVING()`, `PLAYER_STOPPED_MOVING()`, `PARTY_KILL(attackerGUID, targetGUID)` | `position` or `kills` only. Ignore both GUIDs. No map, log or database enumeration. |
| `PLAYER_REGEN_DISABLED()`, `PLAYER_REGEN_ENABLED()` | Pause or request a checked wake. |

## Internal contract

[Scheduler.lua](../../addon/PolestarCompletionist/Scheduler.lua) exports `ns.Scheduler` inside the addon namespace. There is no global API or saved state.

1. `Start(step) → bool` registers a single worker. Reuse one frame. Reject a second worker or failed registration. Loading the module creates no frame. Starting alone schedules no job.
2. `Invalidate(kind[, id]) → token or nil` accepts `quest` and the five flags above. Equivalent events before a slice share one token. A new event after the draft starts invalidates that draft and merges into the pending set. The next worker sees ascending unique `changes.quests` plus flags. Keep up to 128 positive integer IDs through 2147483647. Overflow or an unreadable ID clears the individual list and sets `changes.reconcile` until acknowledged.
3. `step(changes, draft, token)` does one short unit. Treat changes as read-only. Write only to the private draft. Return `false` for more work or `true` for a finished plan. When reconciliation is required, use bounded steps to restore coverage and return `"reconciled"` only after it succeeds. A normal completion in that case yields `incomplete`. The scheduler cannot validate a worker's claim of coverage.
4. `Plan() → plan, token, current` returns `nil, nil, false` before publication. A successful last step swaps a single reference after the clock and generation checks. Ownership transfers to the scheduler. Readers must treat the borrowed table and nested values as read-only. Never retain a mutable alias in a worker. Pending changes leave the previous result visible with `current = false`.
5. `Cancel(token) → bool` cancels only the matching pending generation. Discard its draft and retain the dirty set. A fresh invalidation or `Resume()` can schedule another attempt. Recheck combat on explicit recovery from a missed combat-end event. `Stop()` drops the worker, dirty set and published result, invalidates the callback and unregisters events.
6. `Status()` returns state, generation, distinct ID count, reconciliation flag and last slice step count and elapsed milliseconds. Timing excludes dispatch and callback teardown. The [benchmark](../phases/13.md) separately measures the whole callback.

## Failure behavior and next action

No update callback is needed while idle, cancelled, in combat or waiting after a failure. Verify callback identity and generation before advancing. Recheck generation after each worker call, including the final one. A combat signal inside a step discards its draft. Combat between frames can pause it in place. Any further invalidation replaces it.

`eventsUnknown` requires a fresh start. `frameUnknown`, `combatUnknown`, `clockUnknown`, `incomplete` and `workerError` preserve pending work. An unexpected slice exception yields `unknown`. No automatic retry loop runs. A failed detach is retried once. If the client rejects both attempts the old closure is inert, but physical removal cannot be guaranteed.

The target is cooperative. A slow unit can exceed it and sustained changes can repeatedly restart a multi-frame job. Use small independent units, avoid cold reverse lookups and measure again when a real worker exists. EXTEND the [offline replay](../phases/13.md) with that workload. Live costs and client behavior remain BLOCKED pending [client checks](../integration.md). To roll back, stop the worker or restore the prior companion package with the client closed. Polestar and saved data need no migration.
