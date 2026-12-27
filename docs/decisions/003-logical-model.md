# Decision 003 • Field evidence and Polestar references

**Accepted for Phase 07, 2026-12-27.** M01–M06. This implements the offline evidence boundary from [001](001-integration.md) and [002](002-scaffold.md). The [field review](../research/gaps.md) remains the authority for which facts are usable. The model describes a fact separately from any decision to trust, ship or act on it.

## Why preserve alternatives

The earliest catalog can lack a field. Two packs can encode different conditions. A later correction can contradict three agreeing readers. Selecting a single row would lose the distinction. Reuse existing identifiers and compare one field at a time. Never reconstruct a full Polestar table for the addon.

The [version 1 manifest](../model-v1.json) describes the immutable Python records and allowed fields in [tools/model.py](../../tools/model.py). Generate it with `python3 -B -m tools.model`. Lists of literal strings in the manifest are closed choices. `tuple[T]` identifies a collection of T. Every field can also carry `Unknown(reason)`. Constructors enforce additional constraints below. The manifest is a description for review, with validation performed in Python.

## Reference contract

| Key or value | Meaning and checks |
|---|---|
| Quest, Actor, Item | Positive integer game IDs. NPCs, game objects, items and quests have distinct identities. A quest start can be an actor or item. A turn-in uses actors. Preserve nominal level −1 where encoded, zero masks and higher race bits. |
| Objective, Goal, Event | Compare by quest and one-based position, retaining source and revision. Position can change across builds. Kill and talk reference NPCs. Item and object goals use their own namespaces. Event markers are opaque. Missing targets stay explicit. Count, optional status and point are separate fields. |
| Requirement | One group on the dependent quest with a predicate and positive group number. Keep ALL, ANY, active requirements, active parent, exclusions, completion proxies and both breadcrumb modes separate. Members are a nonempty unordered tuple of distinct quest references. A parent has one member. Self-edges fail. |
| ObservedOrder | Earlier and later quest, observation time, scope and evidence. Only a positive sighting or unknown is valid. Evidence tagged `order` can describe only this relation. A required edge needs its own independent assertion. No transitive closure or inferred prerequisite. |
| Gate | Native skill line, reputation faction, spell or holiday ID qualified by kind and quest. Skills and reputation carry thresholds. Other gates use the required flag with the named predicate. |
| Supply | Item and channel. Drops use an actor, vendors use an NPC and containers use a different item. Keep bag, bank, auction, trade, gathering and crafting distinct. Stock can be zero. A missing unit price remains unpriced. |
| Instance | Use the original journal key, such as `gnomeregan`. Distinguish entrance, page members and chain members. A chain membership alone gives no objective location or ordering. |
| UiMap, Location | Positive UI map ID, explicit live or Era frame, finite floating-point fractions in [0, 1]. `Location.from_percent(map_id, frame, x, y)` accepts Phase 05 frame codes l/e and [0, 100]. Project world coordinates using the existing Forge reader before conversion. |
| Travel | Directed origin, destination and method. Both points must use the same frame. Keep an unknown estimate separate from zero seconds. A valid coordinate alone cannot establish navigation reachability. |
| Availability | Separate eligibility now, lifetime potential, exclusivity, missed, unavailable, completion, disabled for session and server policy. Distinguish account and character completion. Server policy needs catalog evidence. No eligibility or routing evaluation occurs here. |

`Catalog(known, unresolved)` takes disjoint frozen reference sets produced by a trusted caller. Declare objective positions, gate keys and owners. `review` checks nested references against these sets, including map IDs at both ends of a leg. An undeclared key fails the batch with `ValueError`. An explicitly unresolved key survives with a diagnostic. Construct the catalog from independent inventories before allowing supplemental claims. A positive integer alone cannot establish membership.

## Evidence contract

A `Fact(subject, field, value, evidence, scope)` describes one scoped value. Complete endpoint or prerequisite sets are atomic alternatives. Partial sets from two sources must never be merged into a stronger gate. Omit a claim when no comparison was attempted. Use an attributed unknown when a source was checked and the value is absent, restricted, stale, unresolved, unsupported or otherwise unknown.

- `Source` carries provider, revision or digest, build, schema and rights status. Use an explicit null build for an unstamped artifact such as QuestDB. Neither review-only nor blocked status authorizes distribution.
- `Evidence` carries source, field locator, transformation, confidence and basis. Native and order observations require a positive Unix timestamp. Use a character, account or session key for the relevant scope. Keep these private. A missing key cannot identify a player. Only the catalog scope has no key.
- `Correction` pairs the exact original fact with a different value, evidence tagged correction and a rationale. Subject, field and scope must match. A proposal without its original fails. No edits to Polestar or automatic overrides.
- `review(catalog, facts, corrections=())` returns one finding per subject, field and scope. Exact duplicate assertions collapse. Distinct sources, builds, confidence ratings, times and paths survive. Group members sort by typed identity and numeric ID where applicable. A canonical comparison orders alternatives. `canonical(findings)` emits stable tagged JSON text for inspection. No input-order or confidence tie can choose a winner.

| Finding | Interpretation |
|---|---|
| conflict | At least two populated alternatives disagree, including proposals. Keep both and all unresolved references. |
| unknown | No populated assertion, only explicit reasons. |
| incomplete | A value exists alongside missing evidence, an unresolved join or a pending edit. Missing markers and targets alone cannot contradict a known target. |
| known | Supplied values agree and references resolve. This describes the supplied evidence only. Authority, freshness, cross-build applicability and permission remain separate checks. |

## Upstream evidence and reuse

Paths below use [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab). The [inventory](../research/inventory.md) records exact build, artifact digest and [license limits](../LICENSING.md). The model calls no private runtime interfaces.

- `addon/Polestar/Quests/QuestDB.lua:346–360,604–634` implements GetQuest(id) and CheckAvailable(id, ctx, isDone, isOn, opts). Its pre means ANY. `Lookup/Codex.lua:442,798–823,878` under the same addon exposes Quest(id), Item(id), Npc(id), Object(id) and Instance(key). Here pre means ALL and preAny means ANY. The Phase 05 reader already normalizes those predicates.
- `rust/crates/forge-data/src/publish/schema.rs:55–117,142–188,204` separates objective order, typed targets, prerequisites, breadcrumb flags, item sources, map frames and step display order. `forever-db/README.md:82–115` describes original corrections and source references. The [development pin](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) changes nine entries in `forever-db/corrections/quests.json`. The replay verifies each changed field against its source and keeps all proposals separate.
- `addon/Polestar/Dungeons/Dungeons.lua:491–507,541–568,668` exposes Quests(key, faction), Quest(key, id), QuestFor(q), QuestWings(key, q) and Attunements(key, faction). `Nav/Journey.lua:390–411` validates map IDs and fractions for `Polestar.Nav.API.Estimate(fromMap, fromX, fromY, toMap, toX, toY)`. A nil estimate can indicate invalid, busy or unknown.
- The [client matrix](../research/forever-api.md) at Atraeau 3ac3338, build 70790, lists `C_QuestLog.IsQuestFlaggedCompleted(questID)` and `IsQuestFlaggedCompletedOnAccount(questID)` as separate calls at `types/WowForeverAPI.lua:23562–23566`. See the [observation limits](../research/forever-behavior.md) before considering live use.

## Verification and rollback

[Replay and tests](../phases/07.md) use the Phase 05 master and entity digests, the release instance catalog, published UI maps and correction pins. The test locator `master.jsonl#4604/sources/codex/any` means row with quest ID 4604 followed by its field path. Array offsets in paths start at zero. Objective positions start at one. Correction locators point to the changed field in the Git file. Its sibling source list carries the supporting references.

For 4604, Codex includes 2955 among alternatives where QuestDB omits it. The comparison preserves the conflicting groups and the unresolved reference. For 86752, one missing ALL field and one populated field give incomplete evidence. No observation can resolve either dispute on its own.

Recheck the version and replay on any contract, source, build or rights change. A change to field meaning requires a new version. Stop using the offline model to roll back. There is no saved data migration, production package change or runtime connection to undo. Next work can use these contracts while retaining uncertainty.
