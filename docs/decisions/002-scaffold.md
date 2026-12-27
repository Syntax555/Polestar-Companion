# Decision 002 • Standalone scaffold and data boundaries

**Accepted for Phase 03, 2026-12-27.** A01–A08, I01–I12, P03–P15, S01–S05. [Decision 001](001-integration.md) separates quest coverage from playback. This decision specifies how the components exchange evidence. Only the status command, read-only adapters and development tools exist in this phase.

## Tool selection

| Capability | Decision and evidence |
|---|---|
| Runtime | REUSE the WoW addon namespace and Lua 5.1-compatible syntax. ADAPT the [Atraeau](../research/forever-tooling.md) HelloForever manifest and slash command pattern. Identical base and Camelot TOCs use interface 16001 from 1.60.1 build 70790. OptionalDeps orders Polestar first when enabled. No SavedVariables yet. |
| Polestar | REUSE the two public v1 surfaces independently. Both [release and development](../research/release.md) define guide v1 in Core/API.lua and navigation v1 in Nav/Journey.lua. Check exact members, since even v1 snapshot support varies. EXTEND via a new Lookup planner only once guidance is in scope. |
| Offline data | ADAPT [Forge validation and provenance](../research/quest-data.md). Forge builds full packs, can fetch data and can discard missing targets. The scaffold needs neither compiled guides nor a catalog. Reconsider Forge for an approved compiled pack. No Rust, TypeScript, SQLite, server or external service. |
| Build and deploy | IMPLEMENT one Python standard library workflow in `tools/addon.py`, reusing the existing test language. ADAPT TOC checks from Atraeau `scripts/build-addons.lua:162–209,309–331`. Its configuration executes Lua, and build and deploy can remove previous output. Avoid that behavior. |
| Alternative considered | [BigWigs e45e037](https://github.com/BigWigsMods/packager/blob/e45e037683fa92761a836be9f35833248e813c16/release.sh) recognizes Forever 16xxx, Camelot and `-d` for no upload (80, 212, 257–259, 1424, 2014). Its recursive ZIP at 2850 retains input times. We need fixed bytes, four reviewed paths and no release step. There is no second packaging route. |

Review [rights and exclusions](../LICENSING.md) whenever the input or output inventory changes.

## Implemented boundary

`Adapters.lua` exposes only `ns.Inspect()` to the addon's private namespace. `Status.lua` handles `/pcstatus`. Each call returns a fresh table. Reads fail independently under protected calls. No event loop, quest scan, saved state, navigation change or guide registration runs.

| Field | Contract |
|---|---|
| `locale` | `GetLocale()` selects deDE, otherwise enUS. |
| `client` | `GetBuildInfo()` returns version, build, date and interface first. Compare results 1, 2 and 4 to the reference. Return `match`, `different` or `unknown` if unavailable, malformed or restricted. See the [API matrix](../research/forever-api.md). |
| `guides` | Require `Polestar.API.version == 1` and callable `Lookup.RegisterPlanner`, `Lookup.BuildGuide`, `RegisterGuide`, `Engine.SetGuide` and `API.ReplaceSteps` under Polestar. |
| `estimates` | Independently require `Polestar.Nav.API.version == 1` and its `Estimate` function. This only tests the estimate interface. |

Both host fields use `present` for the checked surface, `missing` for an absent API, `unsupported` for a different numeric version, `incomplete` for missing functions on v1, and `unknown` for unreadable or malformed versions. These checks do not prove that a call succeeds, data is ready or a quest is accessible. Quest coverage stays unknown on every build.

## Logical model for subsequent work

The following are contracts for future modules. They do not add runtime files. Positive integral game IDs are scoped by entity kind. Display strings never identify a record.

| Record | Key and minimum fields |
|---|---|
| Source | `sourceID` resolves to provider, revision or digest, build, schema, file or API signature, transformation and rights decision. |
| Fact | `(kind, id, field, sourceID, scope, revision)` carries a value or a reason, confidence and observation time where applicable. Keep absent, restricted, stale and conflicting values distinct from measured false or zero. |
| Quest | `questID` joins level, faction, race, class, skills, reputation, season, instance, repeat rules and objective requirements via facts. Edges retain direction, predicate, group and source. Separate all-of, any-of, active parent, exclusion and breadcrumb risk. |
| Supply and position | `(itemID, source, scope)` carries count, availability, cost, units and freshness. Separate bag, bank, vendor, auction, trade, gathering and crafting. Positions use `uiMapID` and fractional x/y. Unknown cost stays unpriced. |
| Ledger | `(characterKey, questID)` retains completion evidence, active state, objective progress, choices and repeat window. Account facts have their own scope. Eligibility now, lifetime potential, exclusivity, missed, unavailable and unknown each carry independent reasons. |

### Adapters and supplemental indexes

- `Client.read(field, id, context)` returns a scoped observation or an explicit reason. Current readable native state outranks cached state in the same scope. A missing character key prevents persistence. A removed quest alone cannot establish completion.
- `Catalog.lookup(kind, id, field)` returns all attributed candidate facts and a completeness flag. Prefer approved Polestar data. A private adapter requires an exact tested revision, schema, cost bound and disable path. A failure disables that source only. Keep unresolved referenced and native IDs in the union. An unknown denominator rules out a completion percentage.
- `Index.generate(approvedFacts, manifest)` is an offline contract. Require a demonstrated gap, reviewed rights, build, source digests, schema and generator version. Derive only missing reverse lookups such as prerequisite to dependents, choice to affected quests, item to objectives and area to quests. Retain the predicate, group and fact reference on each edge. Deduplicate identical edges, sort numerically by key then quest ID and stably by predicate, group and source. Emit bounded Lua shards and a manifest of counts, digests and unresolved references. Reject invalid IDs, count loss or unreviewed sources. Ignore incompatible shards, flag incomplete coverage and rebuild from approved inputs. No supplemental index is justified or bundled today.
- In the [verified fixture](../research/release.md), Codex adds 86746 as a prerequisite of 86752. Preserve that assertion alongside the missing QuestDB field. Reverse lookup for 86746 can invalidate 86752 without treating eligibility as settled. The dangling 2955 reference for 4604 stays visible. See `tests/test_research.py` and `tests/verify_upstreams.py`.

### Runtime flow and failure behavior

1. `Ledger.apply(observation)` updates only its scope, preserves conflicting evidence and returns changed IDs and a monotonic revision. Ignore stale generations. Persist only versioned durable player facts and choices in a future private store. Rebuild derived plans and indexes. An unreadable newer schema stays untouched.
2. `Scheduler.invalidate(ids, revision)` coalesces bursts. Queue one `C_Timer.After(0, callback)` outside dispatch and yield at a work or time cap. Limit pending IDs and cached estimates. Overflow marks the view incomplete and schedules staged reconciliation. A missing timer leaves work pending for an explicit refresh. Measure and test limits before enabling this loop. No idle polling.
3. `Planner.plan(snapshot, changedIDs)` returns the revision, warnings, deferred IDs with reasons and ordered advisory stops. Protect irreversible choices and player restrictions first, then feasible coverage, shared objectives, preparation and future returns, then travel cost. Break equal ranks by ascending numeric ID. Never prescribe abandoning a profession. Split uncertain candidates out for review.
4. `UI.render(plan)` keeps the independent ledger and warnings available in either locale. Drop stale results. On explicit selection only, the [guide adapter](../research/polestar-api.md) builds a fresh informational chapter, registers it and asks to open it. Preserve the accepted revision on refusal. Retry only the latest busy update outside callbacks. Missing navigation leaves costs unknown. Respect existing target ownership. No automated protected actions.

## Verification and rollback

Run the [scaffold checks](../../README.md) on any TOC, dependency, packaging or public API change. Disable or remove only the companion directory with the client closed to roll back. The next implementation must verify any new observation against its build and add regression fixtures before relying on it. Revisit this decision when an approved catalog, live capture or measured scheduling cost becomes available.
