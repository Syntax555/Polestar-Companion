# Decision 013 • Area readiness

**Accepted for Phase 17, 2026-12-28.** U01–U07 cover a bounded visit review and two simulated mine visits. Given a set of objectives, identify what the character could work on during this visit, which pickups might avoid one return and what should prompt another check. Preserve unverified work. The model issues no quest actions or travel requests.

## Existing evidence

Polestar paths refer to [0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) under `addon/Polestar/`. The [development revision](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) supplies a second integration comparison. Repository `docs/API.md` lines 1–12 describe the public boundary. The following engine functions are private references. No new reader or copied implementation is needed. Retain the [code and data exclusions](../LICENSING.md) for GPL-3.0-only host code, scoped exceptions and distinct pack data notices.

| Evidence | Decision |
|---|---|
| `Core/Engine.lua` lines 19156–19174, 19249–19318 and 19458–19524 | ADAPT `Own.aheadOk(i, j, a, ready, near)` and `Own.hereVisit(s, goal, live)`. Check candidate compatibility and count the avoided detour once for a visit. Require actual capacity. Leave hypothetical hand-ins out of the free slot count. |
| `Core/Engine.lua` lines 963–1008, 14409–14436 and 19376–19395 | `Own.noteWait(goal, level)`, `Engine.WaitingQuests(id, toId)` and `Own.laterGuides()` preserve later opportunities and bound lookahead. Use explicit triggers and a fixed time budget. A future level gate cannot delay active work. |
| `Core/Engine.lua` lines 4753–4765, 6549–6570 and 10152–10181 | `Own.areaTick(goal, pc, px, py)`, `Own.goalDoneLive(s, g, goal)` and `Own.routedField(s, list, c, px, py, top, cur, low, curD)` distinguish entry, progress and departure. Keep commitment explicit. Nearness to the mouth cannot prove entry or floor. |
| `Nav/Journey.lua` lines 394–412 | Public `Polestar.Nav.API.Estimate(fromMap, fromX, fromY, toMap, toX, toY)` uses UI map IDs and fractions. A future provider can use estimated seconds for shortlisted legs. Preserve `busy`, `invalid` and `unknown`. An estimate cannot prove access or price an entire pickup sequence. |

REUSE [geographic work](005-geography.md), [character observations](010-character-state.md), [eligibility](011-ledger.md) and [action boundaries](012-actions.md). The [Atraeau reference](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) identifies 1.60.1 build 70790, interface 16001. See `types/WowForeverAPI.lua` lines 23537, 23520, 23512, 23633 and 23437 for `C_QuestLog.IsOnQuest(id)`, `IsFailed(id)`, `IsComplete(id)`, nullable `ReadyForTurnIn(id)` and `GetQuestObjectives(id)`. The [signature matrix](../research/forever-api.md) and `docs/api.json` describe `QUEST_ACCEPTED(questId)`, `QUEST_TURNED_IN(questID, xpReward, moneyReward)`, `QUEST_LOG_UPDATE()` and `PLAYER_LEVEL_UP(level, …)`. The character adapter already handles their invalidations. Additional client permissions and API calls are unnecessary.

## One objective at a time

[Readiness.lua](../../addon/PolestarCompletionist/Readiness.lua) is private to the companion. A caller groups work by area, quest ID and one-based objective slot. Preserve differing readings with `conflict = true`. Endpoints, alternate spawns and possible drops do not create extra assigned objectives. Keep the original area index for provenance.

- `ns.Readiness.Observe(quest, site)` samples the ledger and active quest progress. The trusted caller supplies site evidence for this exact quest, area, slot, character and observation. Require `current`, `matches` for positive target and location evidence, `access` for applicable floor, group and other restrictions, and `lossClear` for safety. Never infer these facts from a shared zone.
- `ns.Readiness.Classify(work, facts)` accepts `{quest, slot, conflict?}` and the observation or nil. Invalid IDs and slots outside 1–64 return `nil, "invalid"`. Each valid row has a state and reason. Triggers identify evidence to check again. A trigger grants no credit.
- `ns.Character.Stamp()` pairs the existing event serial with the server second after confirming the logged-in owner. Any event, owner reset or second change invalidates a prior batch. The active quest also needs `Character.Current`. This conservative lifetime applies only to the assembled review. No GUID enters the report.

| State | Required evidence or next check |
|---|---|
| `prepared` | Active, nonfailed, unfinished objective with coherent counts, confirmed location, access and safety. |
| `nearby` | The verified preparation path fits the local approach. Require `canPrepare = true` and `nearby = true`. |
| `external` | A verified feasible preparation path requires leaving the approach. Require `canPrepare = true` and `nearby = false`. |
| `later` | An unmet condition such as level, quest, access, session or pickup availability. Recheck the indicated gate. |
| `uncertain` | Missing, conflicting or stale evidence, unresolved choice or absent safety review. Resolve before using. |
| `resolved` or `excluded` | Keep finished, completed, ineligible, missed or server-disabled rows visible and outside the outstanding work lists. |

A pickup needs positive ledger acceptance or a single confirmed blocking predecessor on a feasible path. The ledger exposes `prerequisite` only for one unmet ALL term or a singleton ANY under complete, undisputed rules with no other reason. The location provider cannot choose an arbitrary member of an OR group. A chain first asks for completion of its prerequisite. A fresh review then checks acceptance of the target. Nothing enters prepared work until the client observes the active quest.

## One visit at a time

`ns.Readiness.New(area, start, budget)` returns a caller-owned visit for one character, catalog revision and area key. Supply finite nonnegative seconds on one monotonic timeline. Keep the same object and original `start + budget` through all updates. Replace it on owner or catalog change. A new visit starts with an explicit new decision.

1. `visit:Review(now, work, inspect, price)` takes up to 64 distinct slots as a dense list. It orders by numeric quest then slot and calls `inspect(area, quest, slot)` for observations. Invalid, sparse, duplicate or oversized scopes fail with `scope`. Process broader areas with the point classifier in bounded units. A shortlist cannot establish full area coverage.
2. Before entry, ask `price(area, sortedQuestIDs)` about the combined pickups and, for mixed sets, the nearby and external alternatives separately. Multiple slots on one quest take one pickup. Compare at most three sets. Require a fresh `current` quote, `feasible` for the full path and resource checks, and compatible `freeLogSlots` for the distinct pickups. The provider must also cover intermediate prerequisites and any peak demands. No search of arbitrary subsets or claim of global optimality.
3. `preparationSeconds` is the incremental joint detour. `returnSeconds` is the marginal trip time avoided by that exact set, accounting for any other visits. Count each shared journey once. Budget, price and timing are in seconds. Missing or invalid prices never become zero. An option must fit the remaining time and save at least zero seconds. Prefer the largest saving, then the combined, nearby and external sets in order. Preserve the quotes and the selected comparison.
4. `visit:Commit(now)` marks entry or an explicit player commitment. No more outside preparation is considered for that visit. `visit:Leave(now)` closes it and marks unfinished prepared rows for a revisit. Both transitions are one-way. The deadline also closes planning for detours. Time reversal fails with `clock`. A changed stamp or boundary during review fails with `changed`.
5. The result retains all `rows`, current `visit`, proposed `prepare`, conditional `returns`, uncertain `review`, `comparisons` and boundary times. `decision` explains why a candidate was held. `trigger` describes the needed observation. `recheck` can ask for fresh capacity or pricing first. A cheaper return or exhausted budget is a scheduling choice. An external prerequisite after commitment can force a return under that commitment.

No timers wait for future levels. No planner, persistence or action publisher starts. Any future immediate suggestion must still pass Phase 16. The mine scenarios and [scope limits](../phases/17.md) use simulated evidence. Revisit the contract when client area membership, live estimates or a provider become available. To roll back, restore the previous package with the client closed. No saved data migration is needed.
