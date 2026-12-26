# Every Quest • what transfers to a completion planner

[9ced8e590eca24b54bc8b4a5c19095811a4d7410](https://github.com/bmagic/every-quest/tree/9ced8e590eca24b54bc8b4a5c19095811a4d7410) is a useful model for testing route computation in isolation. Its scope and integration choices prevent direct adoption.

## Target and rights

`pack.json:1–8` identifies 0.1.0 and GPL-3.0-only. `README.md:6–20,79–91` targets level 60 on both factions and reports Classic Era and simulated testing with Polestar 0.2.6 and 0.3.0. That provides no live Forever or 0.5.1 guarantee. `NOTICE.md:6–30` separates code, generated pack notices, contributed facts and Questie inputs. The generated catalogs are absent from this checkout. No third-party code or data was copied into the companion.

## Runtime trace

1. **Load.** `planner/Addon.lua:453–467` registers a placeholder guide. The addon's ADDON_LOADED callback restores a route before login. At lines 182–211, publication checks RegisterGuide and saves group references with a catalog build and faction. Restoration drops references to a different build. Adapt this invalidation rule. Avoid its direct tab manipulation and writes to Polestar.CharState at lines 147–180.
2. **Observe.** `planner/Data.lua:34–61` uses PlayerFaction() and UseFaction(faction, keepBoth). The fallback contains eight race tokens. `planner/Addon.lua:37–96` exposes PolestarEveryQuest.Environment() with done, inLog, applies, reputationOk and travel inputs. It uses private Guides.Matches and can substitute level 60 or the first network node. Preserve missing facts instead.
3. **Filter.** `planner/Plan.lua:83–176,476–516` implements BuildInstance(env) → inst, places, info. It checks events, group, raid, PvP, level and reputation, removes exclusive and breadcrumb conflicts and cascades unmet prerequisite groups. For example, an unselected raid can disappear even when in the log. Preserve the reason, identity and lifetime potential outside the route. An omitted prerequisite does not prove a permanent loss.
4. **Solve.** `planner/Plan.lua:628–645,708–725` implements Solve(inst, places, info, makeTick) → result, WriteRoute(result) → steps, groups and StepsFromGroups(groups) → steps. The solver constructs and improves an order and can defer reputation work. `planner/Core.lua:35,133,144,223` provides its own travel model. Prefer Polestar's public estimates where available.
5. **Schedule.** `planner/Addon.lua:11–17,290–370` starts Plan(opts) on demand, rejects concurrent work and missing faction, then yields via a coroutine at tick checkpoints with a 6 ms target. Instance assembly precedes coroutine creation. Cancellation detaches OnUpdate. The sync and ticks options illustrate a reproducible work limit. Budget input preparation too. Do not adopt its log cap or timing without client measurements.

## Why this catalog cannot be the baseline

At this revision `tools/generate.js:202–237,402–410` filters profession quests, most repeatables, unknown sources and more, reintroducing some required repeatables. The [source check](../phases/01.md) recounts the exclusions in `scope/excluded-*.json`. Included counts come from `scope/summary-*.md:1–12`.

| Side | Included by upstream | Excluded rows | Of which repeatable | Of which profession |
|---|---:|---:|---:|---:|
| Alliance | 2,499 | 1,295 | 453 | 318 |
| Horde | 2,283 | 1,254 | 446 | 311 |

These are separate faction reports with overlapping content. Summing them or subtracting them from a different Polestar build would give misleading coverage. Retain the idea of explicit exclusions and data gaps. Use them as audit categories, never as a deletion list.
