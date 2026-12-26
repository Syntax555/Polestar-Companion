# Quest coverage and data rights

**P04–P14, I01–I06, I08, S01.** The pinned Polestar source shows how two separate catalogs are built and read. Neither gives a verified count of every Forever quest. Keep each known ID visible with its source and uncertainty, even when it never appears in a recommended route.

Polestar paths below refer to [9f56f01aac0498f838c356a80ffac883a151de69](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69). Its `docs/API.md:3–7` limits supported calls. The Free, Codex and QuestDB functions below are **internal**. The signatures document this revision only. Do not rely on the public API version to guarantee these functions.

## Free Mode • ADAPT

- `addon/Polestar/Lookup/Free.lua:1–21,50–64,86–96,179–188` and `addon/Polestar_FreeMode/Polestar_FreeMode.toc` identify a load-on-demand extension for interface 16001. The core registers planner kind `free`. Opening or restoring its tab calls `Free.Load()` through the registered builder. `Free.Build()` requires Codex and returns a reordering guide definition or `nil, "missing"` if Codex cannot load. Preserve the existing tab and its per-character pins, exclusions and skips. The Free Mode engine can inherit automatic acceptance and hand-in behavior (`addon/Polestar_FreeMode/Free.lua:1–7`). Keep companion output informational until its interactions with those settings are verified.
- Within `addon/Polestar_FreeMode/`, `Free.lua:976–1010,1136–1150` derives `Free.Steps(from)` from the log and optional wish-list pickups. `Order.lua:283–316` implements `Order.Sort(rows, rule, pin, last, dist)` using balanced, reward-rate or proximity criteria. `Free.lua:64–65,676–704` enumerates Codex IDs for hints, then assesses 300 at a time and excludes grey and unseen quests. The hint scan would lose completion opportunities if used as the catalog.
- `Free.lua:1312–1322,1344–1353,1393–1419` coalesces events for 0.3 seconds. `Free.Plan(force)` checks the open tab, loaded data, flight and input changes. Adapt the idea of grouping events. Use a separate planner kind and put irreversible choices ahead of route cost.

## Catalogs • BLOCKED for direct integration

| Reader and path | Behavior at this revision | Consequence |
|---|---|---|
| `addon/Polestar/Quests/QuestDB.lua:102–140,960–981` | `Q` is Polestar.QuestDB. `Q.Load()` returns true for loaded data or attempts a wanted pack and fires `QUESTDB_LOADED` on success. Off, combat or missing data can prevent loading. `Q.IsLoaded()` checks metadata. `Q.QuestIds()` returns a shared sorted list invalidated by new quest chunks. | Leave settings alone. Metadata alone cannot prove full data. An empty list before load gives no coverage evidence. |
| Same file, lines 350–380,552–647 | `Q.GetQuest(id)` returns a record or nil. `Q.CheckAvailable(id, ctx, isDone, isOn, opts)` returns true or false and a reason. Missing records yield false, "unknown". Holiday entries fail eligibility. Grey entries require `opts.lowLevel`. An unknown skill rank can pass. | Preserve explicit unknowns. A passed filter cannot establish that the giver offers the quest. Do not infer permanent loss from filtering. |
| Same file, lines 695–753 | `Q.ClosedBy(id)` reverses exclusion lists, including one-way links. `Q.FollowUps(id)` reverses prerequisites. Both can index the entire catalog on first access. `Q.FollowUpsReady()` checks the latter index. | Account for directional risks and first-call costs. Do not trigger full indexing on a UI refresh or before data is complete. |
| `addon/Polestar/Lookup/Codex.lua:12–42,434–460,727–755,816–820,1125–1137` | `Codex.Load()` announces `CODEX_LOADED` once. `Codex.Each("quest", fn)` visits names until false, returning without callbacks if unavailable. `Codex.Quest(id)` can load the pack and return nil on failure or a missing ID. Records can add repeatability, an active parent, item needs and acceptance reputation. | Check readiness and pack provenance before interpreting nil. Older packs can lack a field. Do not treat default solo or missing repeatability as verified. |

**Prerequisite regression case.** QuestDB uses `preAll` for all required completions and `pre` for any alternative. Codex uses `pre` for all and `preAny` for alternatives (`Free.lua:640–652` in Free Mode). Given two alternatives and one completed, only the alternative group passes. Normalize by source before combining. Retain the active-parent condition separately.

A future internal adapter would need an exact tested revision and pack identification, load and shape checks, a bounded cost measurement and a disable path. Until then, prefer a supported upstream export. Compare catalog ID sets and observed native IDs individually before certifying coverage.

## Forge • ADAPT offline validation only

Paths here are under `rust/crates/`. These are **inspected command definitions**. No upstream build or source fetch through Forge ran.

1. `forge data build [--offline] [--no-questie]` stages JSON and checks field statistics against the last good output. First builds lack a comparison baseline. The default may fetch inputs. `forge/src/cli/data.rs:11–38`, `forge-data/src/build.rs:1–2` and `forge-data/src/questie.rs:1–19` identify recordings, the installed baked QuestieDB Forever store and pfQuest in descending priority, plus client and other facts. The QuestieDB source checkout alone lacks the installed baked TOC.
2. `forge data questdb [--data DIR] [--out DIR] [--json]` builds schema 2 chunks. `--json` prints statistics. A missing required JSON input propagates an error. The builder skips records without a string title, filters missing prerequisite and exclusion targets, and caps item sources. Breadcrumb targets can close optional quests. See `forge/src/cli/data.rs:828–883`, `forge-data/src/questdb.rs:14–54,64–95,337–376,440–445` and `forge-guide/src/prereqs.rs:30–58,156–170`. Neither source counts nor connected edges can be assumed intact after compilation.
3. `forge data codex` also uses cached client and web facts, guides and recordings. Its `--local-extras` output is machine-local (`forge-data/src/codex/mod.rs:1–12`). The upstream package checks QuestDB data notices separately and excludes Codex from that check (`forge-release/src/addons.rs:123–142`).
4. `forge guide lint [<dir>]` checks without writing. `forge guide compile [<dir>]` generates a pack addon from guide files and a manifest. Missing reference data normally stops compilation (`forge/src/cli/mod.rs:142–172`). Dynamic companion guidance requires no choice of compiler in this phase.

## QuestieDB • OPTIONAL SUPPLEMENT, redistribution BLOCKED

[QuestieDB f310acfb7b5ab4b07231596264d84e75794ecbc8](https://github.com/Questie/QuestieDB/tree/f310acfb7b5ab4b07231596264d84e75794ecbc8) declares version 1.1.17, interface 16001 among others and contract 7 (`QuestieDB.toc:1,16,29–30,94,277`). `docs/forever.md:3–20,49–78,166–172` records incomplete coverage and pending native Forever source-mode validation. Static and dynamic corrections differ. See `src/corrections/Forever/foreverQuestFixes.lua:27,10311`.

- `src/api.lua:135–162,209–250` exposes `GetLibQuestieDB(contract, addonName, onWarning)` after applying corrections. Example for a separately approved integration loaded after QuestieDB — `GetLibQuestieDB(7, addonName)`. Missing getter or refusal (nil plus message) disables only the supplement. Its documented hard-dependency example in `docs/api.md:7–26` would be inappropriate for the main companion.
- On a returned library, `Quest.GetAllIds()` gives a shared ascending composed list, including dynamic additions. `Quest.GetAll(id, keys)` returns a packed result with `n` or nil for an unknown entity. Missing numeric values on known entities normalize to zero. See `docs/api.md:160–185,255–287`. Candidate fields include skill thresholds, min/max reputation, special flags and breadcrumb links (`src/meta/questMeta.lua:42–75`). Validate each gap first and record `GetProvenance(datatype, id, key)` where available. Overlap with Forge inputs means agreement may come from the same original source.
- `LICENSE.md:11–39` prioritizes file and subdirectory terms and refers imported work to [Questie licensing](https://github.com/Questie/Questie/blob/10b77ba62ff42e5ab5c24d442652efefdf1d44bc/LICENSE.md#L15-L36). Both warn of incomplete historic GPLv3 consent. Treat uncertain material as all rights reserved. `PROVENANCE.md:3–28` identifies historical migration reference 454b9d072965ee8f1a881429260fcf1fac8d60f7.
- Polestar's `THIRD_PARTY.md:38,65–85` records its own agreement. This supplies no approval for this project. Polestar's GPLv3 `LICENSE-EXCEPTION.md:6–14` covers compiler-produced packs and import strings under stated conditions, excluding copied code and guide text. No database or upstream implementation is included here.

## Static reproduction

From the pinned Polestar checkout, with QuestieDB at the indicated revision in a sibling folder named `questie`, these checks found nine function declarations, zero tracked generated data files in the three paths, and two Forever correction entry points respectively.

```sh
git grep -nE '^function (Q\.(QuestIds|CheckAvailable|ClosedBy)|Free\.(Build|Steps|Plan)|Codex\.(Load|Quest|Each))\(' -- addon/Polestar/Quests/QuestDB.lua addon/Polestar/Lookup/Codex.lua addon/Polestar_FreeMode/Free.lua
git ls-files -- addon/Polestar_QuestDB addon/Polestar_Codex data/forever | wc -l
git -C ../questie grep -n '^function ForeverQuestFixes:' HEAD -- src/corrections/Forever/foreverQuestFixes.lua
```
