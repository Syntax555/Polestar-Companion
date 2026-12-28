# Decision 008 • QuestDB reads and supplemental indexes

**Accepted for Phase 12, 2026-12-28.** N01–N06. Use the existing Polestar decoder for single quest reads. Keep reverse evidence that QuestDB lacks in a local experiment. The [benchmarks](../phases/12.md) show that the cost of a cold reverse query can exceed a thousand direct reads. The companion should never trigger one from a status check.

## Evidence and reuse

[Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) paths below start at `addon/Polestar/` unless otherwise indicated. The [manifest](../runtime-manifest.json) pins release and input hashes. The generator compares all three host modules used in the replay byte for byte with their Git objects.

| Source | Decision |
|---|---|
| Repository `docs/API.md` lines 1–7 and `Core/Init.lua` lines 11–19 | Public v1 covers guides. No supported dependency lookup was found. Keep the second private reader isolated in [QuestData.lua](../../addon/PolestarCompletionist/QuestData.lua). The host exposes its namespace as `Polestar`. |
| `Quests/QuestDB.lua` lines 49–169, 308–380 | `QuestRecord(id)` returns a shared raw row or nil. `GetQuest(id)` constructs a localized view without the completion proxy field. Use the former and validate the field map. Read no localized names, mutate no rows and retain no shared arrays. |
| `Core/LuaChunks.lua` lines 27–45, 52–127 | `Store:Get(kind, id, decode)` locates a text record and decodes it on first demand. Decoded values are weak. `Store:Ids(kind)` scans and sorts keys. Avoid a companion cache and ID scan. |
| `Quests/QuestDB.lua` lines 650–804 and 881–913 | `EachAvailabilityRef(id, fn)` loses predicate information. `ClosedBy(id)`, `FollowUps(id)`, `StartedByNpc(id)` and `StartedBy(itemID)` construct reverse maps on demand. `ItemQuests(itemID)` starts 100-ID slices and returns nil while pending. These methods are outside the status and single-record paths. |
| `Quests/Tracker.lua` lines 1573–1591, 1611–1615, 1661–1662 and `Quests/QuestDB.lua` lines 951–976 | Polestar may call `Load()` at its own login, mode or setting change. `IsWanted()` checks features. Off and combat are separate outcomes. Only the host decides to load and retry. |
| `Core/Data.lua` lines 60–104 and the ZIP's `Polestar_QuestDB/Polestar_QuestDB.toc` | `Data.Pack(name)` guards combat and caches outcomes. The data pack depends on Polestar and loads on demand. `MapFrames.lua` sets metadata before `Quests.lua`, `Npcs.lua`, `Objects.lua` and `Items.lua` register chunks. `IsLoaded()` alone can become true mid-load. |
| [Atraeau](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655), `types/WowForeverAPI.lua` lines 8184, 8230 and 8238 | Reference 1.60.1 build 70790, interface 16001. `C_AddOns.GetAddOnMetadata(name, variable) → value` and `C_AddOns.IsAddOnLoaded(name) → loadedOrLoading, loaded`. Require the second boolean. The host can call `C_AddOns.LoadAddOn(name)`. The companion never calls it. |
| [Development revision](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) `addon/Polestar/Quests/QuestDB.lua` line 727 | The same version string also appears on a different reader that exposes `FollowUpsReady()`. Reject this known difference pending a separate replay. |

## Runtime contract

`ns.QuestData.Status()` returns `missing`, `unloaded`, `loading`, `disabled`, `incompatible`, `unknown` or `ready`. The companion registers functions at load and performs checks only on request. The existing `/pcstatus` prints the reader state in English or German. A ready reader says nothing about total quest coverage or player eligibility.

- Check host and pack versions, API v1, the release surface, fully loaded and enabled state, metadata schema 2, four pack counts and the five field offsets used. QuestDB lacks a client build stamp. Keep it null. Codex build 70888 and client API reference 70790 have separate roles. The release digest is checked offline. Metadata and layout checks cannot authenticate a modified installation at runtime.
- `ns.QuestData.Lookup(id) → row, reason` accepts positive integral numeric IDs up to 2,147,483,647. Recheck readiness each time, so loading later, Lite Mode or a settings change takes effect on the next read. On success return `ok` with a fresh row containing `id`, `source`, `schema`, `any`, `all`, `closedBy` and `doneBy`. Keep the four predicates separate. Missing fields are empty within this specific catalog. The [graph rules](004-dependency-graph.md) still govern interpretation.
- Call `QuestRecord` once at most. Copy and sort only the requested ID groups. Observed maximum lengths are 40, 19, 12 and 1 respectively. Reject self-links, duplicates, holes, invalid values and larger groups. Return nil and `invalid` for an invalid input, `unresolved` for an absent loaded record, the reader state when unavailable, or `unknown` for errors and malformed data. Never return partial fields or exception text.
- No new player records, event scripts, timers, database downloads, saved variables or automatic actions. The [choice command](004-dependency-graph.md) retains its own Codex checks. Prerequisite differences make silent substitution unsafe.

## Supplemental evidence

[Phase 05](../research/inventory.md) supplies the only input ledger. [The generator](../../tools/runtime_index.py) checks its SHA-256, the archive, release source and pack TOC. For each primary quest, compare Codex and QuestDB triples `(member, dependent, predicate)` for ANY, ALL, parent and active prerequisite. Each predicate has one group on the dependent in these sources. Omit the 4,254 shared links and leave 22 QuestDB-only links with QuestDB. Reject duplicate or self links, unmatched catalogs, missing ledger IDs, oversized groups and unsupported numeric widths. Never take the result as a new eligibility rule.

The 78 extra links comprise 1 ANY, 33 ALL, 43 parent and 1 active prerequisite over 57 keys. For example, 86746 → 86752 is extra ALL evidence. The extra ANY member 2955 for 4604 is itself unresolved. Holding 533 can matter to 535 and holding 2841 to 2842. The dependent quest, numeric tag and release identify the original Codex assertion via `master.jsonl`. Retain the source group when resolving it. The lookup only flags work to review.

The two ignored files under `generated/phase12/` encode that same sorted, bounded shard. `Reverse.lua` returns a flat numeric array. `Reverse.bin` uses two big-endian three-byte IDs and a one-byte predicate tag. [The local reader](../../tools/Reverse.lua) binary-searches the first matching member, emits each dependent and tag, and returns a count. The compiler caps the shard at 128 triples and four links per key. A change beyond either bound requires review. A new generation gets a fresh reader. The optional eight-slot cache replaces on collision, compares the full key and caches empty results. Only verified temporary outputs enter the replay.

Prefer numeric arrays without another cache for this small local workload. Compact bytes minimized heap use. The cache benefited repeated hits and cost more on rotating keys. Neither representation enters the development addon. If data rights change, rerun the comparison on the target client before choosing a storage format.

## Gate and rollback

[Licensing](../LICENSING.md) permits no inferred redistribution. The [builder](../../tools/addon.py) accepts seven explicit files, checks the gate and compares both private reader hashes with the reviewed manifest. It never searches the generated directory. There is no publish path. Regenerate the manifest for review after any reader, generator, build, source or rights change. Compare the diff and rerun the [replay](../phases/12.md) before accepting new pins.

Disable the companion and reload for immediate rollback. To disable only the QuestDB reader, set its local `enabled` flag to false, review the changed reader digest and rebuild. No saved data needs migration. A live client must still confirm pack loading, restricted reads, mixed versions, localization and actual frame and memory costs.
