# Decision 004 • Dependency checks and quest choices

**Accepted for Phase 08, 2026-12-27.** H01–H07. Use the [attributed field model](003-logical-model.md) for offline analysis. Give players one explicit, bounded choice lookup. Keep [guide playback](001-integration.md), character history and source coverage independent.

## Evidence and reuse

Paths below refer to [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab). The [inventory](../research/inventory.md) records the release ZIP, Forge build 71346, Codex build 70888 and unstamped QuestDB. The [development pin](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) has the same Codex reader. Neither pin proves the installed server rules. See [license limits](../LICENSING.md) and [native observation requirements](../research/forever-behavior.md).

| Source | What we can use |
|---|---|
| `addon/Polestar/Quests/QuestDB.lua:150–152,344–360,584–660` | `GetQuest(id)`, `IsEligible(r, ctx)` and `CheckAvailable(id, ctx, isDone, isOn, opts)` separate ALL, ANY, in-log and completed blockers. `EachAvailabilityRef(id, fn)` identifies a subset of affected quests. Keep grey quests, missing skill readings and completion proxies explicit. |
| `Quests/QuestDB.lua:695–748` and `Core/Unlocks.lua:1–39` under the same addon | `ClosedBy(id)` and `FollowUps(id)` build reverse indexes on demand. A first lookup can scan the catalog. Use the pattern offline and avoid this cost in chat. |
| `Core/Closes.lua:1–35,206–292,312–319` | `Closes.For(q, title)` and `Closes.Missed(q, title, npc)` apply guide-specific filters. Zero XP, shared NPCs or names must never suppress coverage in the graph. |
| `Lookup/Codex.lua:433–485` and `Core/Engine.lua:292–315,1175–1186` | `Quest(id)` exposes blockers of the queried quest in `closedBy`. `parent` and `activePre` require a held quest. `G` encodes the minimum standing and optional points into it. Reward conditions and reputation gains have separate meanings. |
| `rust/crates/forge-guide/src/prereqs.rs:38–77,118–121,155–169` | `prereqs`, `crumbs_of` and `closed_by_of` distinguish optional breadcrumbs, their temporary effect while held and the risk of taking their destination first. |

## Offline contract

[Schema v2](../model-v2.json) adds explicit negative predicates, UI map references on quests, maximum level, points within standing and world flags. The [original manifest](../model-v1.json) remains available. Reputation thresholds must be standing indices 1–8. Tests exercise world flags and maximum levels as synthetic inputs. We have no general source of either rule on this server.

`Graph(catalog, facts, corrections=(), complete=())` accepts catalog quest fields, requirement groups, gates and server-disabled assertions. It skips observed order, rejects unsupported subjects or player-scoped inputs and retains reviewed findings. `complete` is an explicit caller assertion of full rule and loss coverage for the listed IDs. Only controlled fixtures declare it. `tools.graph_audit` checks the private master digest, compares each predicate across readers that encode it, preserves omissions and counts source references independently of deduplication. No player or server facts are assumed.

`Snapshot` holds immutable copies of one character's observations. A missing key means unknown. Require explicit false to establish a negative observation. `evaluate(id, snapshot)` returns the state, repeat flag and sorted reasons for blocking and uncertainty.

- Every required group must pass. `all` requires each completion. `any` requires at least one, separately for each numbered group. A known false settles AND. A known true settles OR. Negating an unknown preserves uncertainty. Competing groups and corrections never become a stronger combined requirement.
- A parent or active prerequisite must be in the log. `notActive` and `notCompleted` test separate facts. `closedBy` bars either state. A breadcrumb may be skipped, but holding it blocks its destination. `doneBy` is a one-hop completion witness from an active or completed quest. A conflicting direct negative leaves history unknown.
- Evaluate inclusive level limits, individual class and race bits including high bits, faction, profession rank, reputation, required and excluded spells, world flags and holidays separately. A zero mask is unrestricted. Nominal level has no veto. A previously completed repeatable needs a known open reset window to be available again.
- An active character quest takes precedence. A completed one-time quest remains completed. A temporary blocker cannot prove loss. `missed` requires complete coverage, an explicitly unheld and unfinished victim, a confirmed blocking relation or required active window, and a confirmed nonrepeatable blocker observed completed and no longer active. Reported catalog facts alone cannot meet this standard. A known blocker can coexist with unknowns. Successful eligibility requires complete coverage.

`reverse` includes disputed and unresolved targets for invalidation. `followups` contains potential positive dependents. `changes(before, after)` compares observations, follows the reverse closure across maps and returns only changed statuses. Re-evaluation never completes quests. `invalid_cycles` exhausts satisfiable alternatives before identifying strongly connected components among remaining mandatory positive groups. An unresolved exit can break an OR cycle. A known mandatory edge survives an unresolved sibling. A cycle is a diagnostic on the supplied graph. Exclusions, proxies and breadcrumbs cannot create a prerequisite deadlock.

`preview(id, "accept" or "turnIn", snapshot)` returns direct risks and possible downstream losses. Keep an OR path open when an unaffected alternative may still work. `hold` means stop and review missing coverage, incomplete evidence, ineligibility or a possible one-way loss. `choose` requires reciprocal confirmed exclusions and enough evidence to present an explicit decision. `no-known-loss` is scoped to the supplied model. The replay has no complete slices and always holds. No action is taken.

## In-game boundary and rollback

[Public API v1](../research/polestar-api.md) has no documented choice lookup. `docs/API.md:1–7` classifies other tables as private. The only exception here is [Choices.lua](../../addon/PolestarCompletionist/Choices.lua). It registers `/pcchoice <ID> [ID]` and queries on request. It reads no player state and never drives the guide or intercepts gameplay.

- `Core/Init.lua:19` supplies `Polestar.version`. Require 0.5.1 and `Polestar.API.version == 1`. `Lookup/Codex.lua:727–780,816–820` exposes `Codex.IsLoaded()`, `Meta()` and `Quest(id)`. Require a loaded Codex and match `Polestar_Codex/Meta.lua:64–80,426` in the pinned ZIP. Check schema 1, build `1.60.1.70888`, timestamp `2026-12-21T10:01:28.000Z`, 6,197 quests and no local extras. Metadata cannot authenticate a modified installation.
- `Lookup/Codex.lua:198–202,782` can call `Names.Cached`. `Core/Names.lua:96–101,151–154,349–355` shows why an unready language can load another pack. When Names exists require `Names.Ready()` before reading. Never request a pack. A mismatch, exception, name-only fallback or malformed reference produces an unknown result for the whole query.
- One ID tests the record and up to 12 listed blockers for reciprocity. A pair reads exactly the two requested records on success. A single ID cannot enumerate outgoing closures. Neither mode provides the offline graph, breadcrumb coverage, live history or a guarantee of safety. IDs are sorted within each displayed group. No companion cache, timer or listener is needed.
- Recheck [the full replay](../phases/08.md) on any data, code, client or license change. Set `enabled` to false in Choices.lua and rebuild to disable the private lookup. Disable the development addon and reload for immediate rollback. No data migration. Keep live sign-off open until the [manual checks](../integration.md) are recorded.
