# Decision 029 • Measure work and bound retained state

**Accepted for Phase 33, 2026-12-31, AL01–AL07.** Measure the packaged companion against the same finite inputs in both manifests. Preserve stalled or slow observations. Keep recording, forced collection and threshold policy outside the shipped addon.

## Evidence and options

Paths refer to [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab). The [release ZIP](../research/release.md) has SHA-256 `b0e25a8f6e8e354f6c16d5fda062148c34aa00df2f7819ff516dd3918150762b`. Preserve the existing reader guards, GPL-3.0-only code terms and [pack restrictions](../LICENSING.md). QuestDB is unstamped. Codex reports build 70888 and Polestar's Forge export reports 71346.

| Source | Decision |
|---|---|
| `tests/perf.test.js` lines 2–45, 156–175 and 210–227, `tests/lua/profile.lua` lines 61–88 and 202–232 | ADAPT the idle, burst and deferred-work measurements. The companion listens to delayed bag events, so each stressed pair fires that signal directly. Retain every trial because an intermittent stall matters. |
| `addon/Polestar/Core/Perf.lua` lines 1–27, 156–179 and 265–294 | The optional host probe wraps Polestar's handlers. REUSE our own [scheduler status](009-scheduler.md) and [diagnostics](024-diagnostics.md). Measure the complete callback externally so dispatch, staged setup and publication remain visible. |
| `addon/Polestar/QoL/QoL.lua` lines 309–359 and `Core/Engine.lua` lines 15471–15518 | ADAPT the single wake and generation check. Keep the companion's normal 0.75 ms and 64-step budget and the low preset of 0.35 ms and 16 steps. A step already executing cannot be preempted. |
| `addon/Polestar_Diagnostics/Diagnostics.lua` lines 157–173, `addon/Polestar/Core/LuaChunks.lua` and [runtime checks](008-runtime-access.md) | Heap walks have a cost. Collect twice at planner checkpoints, outside timed work. Verify weak quest records can be reclaimed. Keep host loading and any on-demand caches distinct from companion startup. |
| [Planner](017-planner.md), [objectives](018-objectives.md), [dashboard](021-dashboard.md), [materials](023-future-materials.md) | EXTEND the existing fixtures, with the original quest IDs and scopes. IMPLEMENT whole-callback and retained-memory comparisons, separate frame estimates and per-manifest regression checks. |

The [Atraeau development reference](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) describes Forever 1.60.1.70790, interface 16001. In `types/WowForeverAPI.lua`, lines 8095–8123 declare `C_AddOnProfiler.GetAddOnMetric(name, metric) → number` and `IsEnabled() → bool`. Lines 15535–15540 declare `debugprofilestop() → number` in milliseconds since a shared reset. Subtract readings without resetting the clock. Lines 21418–21447 declare `GetAddOnCPUUsage(name)`, `GetAddOnMemoryUsage(name)`, `UpdateAddOnCPUUsage()` and `UpdateAddOnMemoryUsage()`. Confirm availability, attribution and units in the target client. The replay uses Linux Lua 5.1 process CPU time. Actual client CPU, frame scheduling and rendering remain BLOCKED. No OPTIONAL SUPPLEMENT or runtime profiling dependency.

## Contract and failure behavior

- `Scheduler.Start(step, inspectAction)` returns false during session isolation. `Stop()` invalidates a live draft. Earlier update closures cannot advance the next job. Native observations remain available. No worker starts when private readers are re-enabled.
- `Future.Stop()` clears the current continuation, last result and tip registration. `C_Timer.After(0, fn)` has no cancellation handle here. A single queued closure checks its identity and generation without capturing the draft. After replacement an old wake can arrange one new wake but cannot run the replacement's step. A refused timer clears the current continuation and reports failure. Recheck the generation after provider calls. No queue of abandoned queries.
- Inside `Planner.New(expected, rules, observe)`, the location and fairness heaps share one private row per eligible quest. A numeric unlock count, including zero, marks membership. Remove both references on relocation, rerank affected parents after a changed edge and preserve waiting age. Copy prices and public report fields before returning. Do not retain a second candidate object, truncate the scope or change the 16 plus one shortlist.
- `tests/verify_performance.py` validates the pinned inventory and extracts a reproducible package. Use three rounds, fresh Lua processes per workload family and manifest, and normal collection during work. The runner requires complete metric groups, finite nonnegative samples, frame and slice reconciliation and hard bounds. The [summary](../performance.tsv) separates targets from regression limits. Hard breaches exit nonzero after recording the summary. An interrupted or invalid run can leave partial files and never constitutes a pass.
- The [packaged tests](../../tools/addon.py) exercise correctness and structural bounds without external inputs. Pinned measurements are a separate local check because CI runners vary and the upstream inputs stay local. Keep in-game checks in the [live checklist](../integration.md).

## Verification and rollback

[Phase 33](../phases/33.md) records the costs, comparison and open overruns. Revisit after reader, timer, workload, planner or client changes. If a regression requires rollback, reinstall the previous development ZIP with the client closed. The character schema is unchanged. Earlier builds lack the bounded material queue and scheduler isolation fix.
