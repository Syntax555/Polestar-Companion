# Quest inventory • Polestar 0.5.1

**6,593 distinct quest IDs, including 396 without a primary quest record.** This is an offline inventory of the pinned evidence. The server total and the number available to a character remain unknown. The [machine-readable coverage report](../inventory-coverage.json) gives exact per-source field counts, comparisons, missing targets and output hashes. See the [phase report](../phases/05.md) for reproduction results.

## Reproduce the ledger

Use Python 3.12+ and Git from the repository root. Supply the [release ZIP and checkout](release.md) under a local input directory. The checkout needs the Git objects for the release's `forever-db/`, `data/recorded/`, `data/mechanics-public.json` and `data/codex/`. A shallow clone at the release tag is sufficient. The files are read from Git by commit, never from uncommitted changes. No Forge installation, live client, third-party service or executable Lua input is needed.

```sh
GIT_NO_LAZY_FETCH=1 python3 -B -m tools.inventory ../scratch generated/phase05 --check
GIT_NO_LAZY_FETCH=1 python3 -B tests/verify_inventory.py ../scratch generated/phase05
```

Choose a fresh output directory for each run. The generator verifies the archive digest, catalog counts, chunk bounds, duplicate IDs, Forge manifest, table sizes, field layouts and row accounting. It creates the directory only after successful validation. The optional `--check` also requires a byte match against the committed report including both file digests. Omit it only to review a proposed new baseline. A failed parse, missing object, drift or existing output stops the run. The independent verifier rereads the serialized files, separately derives the ID set and checks the Phase 01 regressions.

| Local artifact | How to read it |
|---|---|
| `master.jsonl` | UTF-8, one object per numeric quest `id`, ascending. `sources` holds separate `questdb`, `codex` and `forge` records when present. `evidence` groups auxiliary rows by channel. `incoming` pairs a source-qualified predicate with the referring quest. `dungeons` preserves repeated associations. `indicators` and `differences` point to cases worth checking. |
| `entities.jsonl` | Sorted by `kind` then `id`. One record per distinct typed target in the primary quest and journal link audit. A source may supply zero points or be missing entirely. Empty `sources` means no table matched. Location summaries include frame keys, counts, one example where available, and unresolved direct dropper, container-object or vendor references. |
| `coverage.json` | Same schema 1 report as in Git. `inputAndAccounted` pairs input and accounted counts. `fieldCoverage` counts quests with each normalized field and objective rows with each attribute. `forge.fieldRows` counts publication columns before normalization. `typedLinks` counts occurrences. `targetCatalogMatches` counts unique typed keys. `supplementary` records overlapping channels and comparisons. |

Example for inspecting a known discrepancy without loading a database server

```sh
python3 -c 'import json,sys; print(next(r for r in map(json.loads,sys.stdin) if r["id"]==4604))' < generated/phase05/master.jsonl
```

The [rights review](../LICENSING.md) keeps both detailed files local. They are audit projections, with title and prose presence in place of text. Use each source path and numeric ID to inspect the full original record. The inventory never loads a player profile or changes the addon.

## Scope and provenance

All source paths use [Polestar 79cbcf04f8bce5496ad9e2faecb8aca1255f2cab](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab). ZIP paths refer to [Polestar-0.5.1.zip](https://github.com/Polestar-Guides/polestar/releases/download/v0.5.1/Polestar-0.5.1.zip), SHA-256 `b0e25a8f6e8e354f6c16d5fda062148c34aa00df2f7819ff516dd3918150762b`. Rust paths below start at `rust/crates/forge-data/src/`. Polestar readers are internal, inspected for offline interpretation only.

| Channel | Records, accessors and limits |
|---|---|
| QuestDB | `Polestar_QuestDB/{MapFrames,Quests,Items,Npcs,Objects}.lua`, schema 2. Client build absent from SetMeta. `Polestar/Quests/QuestDB.lua:128–169,284–305,350–380,407–428,498–522,584–646,699–753` implements QuestIds(), QuestRecord(id), GetQuest(id), EachSpawn(ref,fn,a,b), GetNpc(id), GetObject(id), GetItem(id), GetObjectiveRaisers(questID,oi), CheckAvailable(id,ctx,isDone,isOn,opts), ClosedBy(id) and FollowUps(id). Read all 22 slots, including the high mask, handed-over items, completion proxies and raisers omitted by GetQuest. See `questdb.rs:14–55,368–498`. |
| Codex | `Polestar_Codex/Meta.lua` reports schema 1 and 1.60.1.70888. Quests1–2, Items1–6, Npcs1–3, Objects1 and Instances1 contain paired name and data blocks. `Polestar/Lookup/Codex.lua:205–232,279–330,345–603,695–735,798–890,1125–1137` defines Register(group,names,recs,lo,hi), Each(kind,fn), Quest(id), Npc(id), Object(id), Item(id), Instance(key), FollowUps(id) and Index(kind). Decode every quest tag, including modifiers attached to the preceding objective. Compare against the separate filtered quest search block in Index.lua. See `codex/pack.rs:402–628,997–1026`. |
| Forge publication | Polestar's own `forever-db/index.json` and `datapackage.json` identify version 2026.12.1, schema 1, build 1.60.1.71346, producer `5308aec7e79de87e0d6fcff13ac9e8c612c8cdbb`. All 15 `data/*.jsonl` tables and their schemas were checked at the release pin. This checked-in export is independent of the external ForeverDB service. The declared producer was not rebuilt. |
| Forge access | `publish/lua_core.lua:74–92,147–182,241–280` defines LibForeverData.Ids(kind), Get(kind,id), Quest(id), Spawns(kind,id), ToUiMap(map,x,y), Steps(questId) and Notes(questId). The Lua view defaults missing masks to zero and repeatability to false. Use the actual published JSONL columns to preserve absence. No library was installed. |
| Instance journal | `Polestar_Codex/Dungeons1.lua`, schema 3. `Polestar/Dungeons/Dungeons.lua:121–137,491–507,541–568,668` exposes Quests(key,faction), Quest(key,id), QuestFor(q), Bosses(key), QuestWings(key,q) and Attunements(key,faction). Mark.lua:18–49 explains QuestMark(id). Decode page literals without executing strings, retain both factions and distinguish marks from direct page membership. |
| Other packaged evidence | `Polestar/Quests/NewQuestIds.lua` and NewQuests.lua:25–58, Register(width,text) and IsNew(id), use QuestV2 from 1.60.1.70862 and Classic subtraction per `newquests.rs:1–55`. Core/EscortQuests.lua supplies IsEscort(q). Gear/ItemDB.lua:242–286 reads Quest(id) from `Polestar_ItemDB/Forever.lua`, build 70888. Core/Names.lua:220 reads Quest(id) using the nine available locale Names.lua quest blocks. The three Guides.lua packs supply explicit numeric quest, q, pre, preAll and closedBy references, including deferred source strings. Count these as mentions only. |

Auxiliary Git evidence includes `forever-db/corrections/{quests,mechanics,notes}.json`, `data/recorded/{quests,seen,escorts}.json`, `data/mechanics-public.json` and the quest-bearing sections of `data/codex/{recorded,repgates,journal-quests,attunements}.json`. Keep correction field names, references and removal decisions apart from build output. Preserve historical observation states, including gaps, stale and conflicting evidence. Neither guide prose, test fixtures nor untranslated text is scanned for arbitrary numbers. The unpublished Forge cache, alternate revisions and live server records are outside this run.

## Reconciliation

| Disjoint group, in order | IDs |
|---|---:|
| QuestDB, Codex and Forge | 6,065 |
| QuestDB and Codex only | 132 |
| Explicitly removed in corrections, absent from all three | 83 |
| Remaining additions from the new-quest list | 308 |
| Remaining IDs from recorded sightings | 4 |
| Referenced only, Codex alternative 2955 for 4604 | 1 |
| **Union** | **6,593** |

The unfiltered new-quest list contributes 312 IDs outside the catalogs before deduplication against removals. Recorded sightings contribute nine before deduplication. The 77 localized IDs outside the catalogs were already accounted for. The nine locale blocks contain 42,437 quest labels across 5,496 IDs, including 4,951 deDE labels. The three guide packs contain 28,146 references across 3,961 IDs. Neither membership nor a translated title proves availability.

**Disabled and unknown.** All rows have `availability` and `serverDisabled` set to `unknown`. Forge reads a local server disable table with sourceType 1 in `publish/inputs.rs:519–521`. Its publication can filter disabled and placeholder IDs before further quality checks in `publish/tables.rs:522–558`. With no local database the filter is unavailable per `publish/mod.rs:284–292`. The shipped sources lack the server list and full raw flags. The older publication's internal coverage denominator of 6,195 cannot identify its excluded IDs. Do not assign server status from set subtraction.

- Retain 83 remove directives (`corrections.rs:201–207`), including 2358. For 6824 and 7848 the removed records coexist with closed Molten Core attunement goals. Keep the two facts separate.
- Lookup hides 140 catalog entries, including 137. Forge still publishes 16 of these. See `rust/crates/forge-guide/src/placeholder.rs:1–20,63–74`. Separate 67 Codex unseen tags, 4,483 seen tags and 342 QuestDB holiday filters. The 4,698 recorded sighting rows have their own scope.
- QuestDB may reject an active, completed, grey or high-level quest or accept a skill of unknown rank. CheckAvailable is contextual. No row is deleted or promoted to currently obtainable on its answer.

## Field coverage and comparison rules

| Measure | QuestDB | Codex | Forge |
|---|---:|---:|---:|
| Primary quest rows | 6,197 | 6,197 | 6,065 |
| With a starter | 5,962 | 5,962 | 5,827 |
| With an ender | 5,952 | 5,952 | 5,903 |
| With objectives | 3,937 | 3,937 | 3,913 |
| Objective rows | 6,117 | 6,117 | 6,114 |
| Objective rows carrying a count | 5,605 | 5,842 | 5,789 |
| Objective rows with direct coordinates | 179 | 2,632 | 0 |
| With minimum level | 6,076 | 6,076 | 5,945 |
| With race mask, including encoded zero | 3,951 | 3,951 | 6,063 |
| With class mask, including encoded zero | 1,089 | 1,089 | 6,063 |
| With blocking ALL / ANY groups | 148 / 3,061 | 171 / 3,048 | 345 / 2,975 |
| With repeatable flag | Unencoded | 906 | 927 |
| NPC / object / item records | 5,864 / 1,231 / 3,146 | 10,650 / 1,517 / 22,313 | 15,310 / 10,917 / 26,039 |

Every pairwise comparison is limited to shared quest IDs. Report equal populated values, differing populated values, present only on one side and absent on both separately. An absent field conveys no evidence of false or zero. Titles compare in memory. Rewards compare item IDs by choice or guaranteed category. Evidence often shares provenance. Agreement does not supply independent confirmation.

1. **Endpoints.** QuestDB signs positive NPC and negative object IDs and stores item starts separately. Compare typed multisets, preserving duplicates. QuestDB and Codex agree on all populated start and end lists. Against Forge, Codex has 103 different populated starter lists and 129 additional populated starts. There are 29 differing populated end lists and 46 additional populated ends. An ender summoned by item differs from an item starter.
2. **Objectives.** Compare position, kind and target, then include count and opaque event ID separately in the full comparison. Event indexes in QuestDB select coordinate groups. They are never entity IDs. All 3,937 populated packaged target sequences agree, yet full tuples differ on 198 quests. Against Forge the Codex target comparison has 83 differing populated sequences and 43 one-sided sequences. Keep item use, taming, summon, reagent and raising links separate from objective targets.
3. **Requirements.** Compare QuestDB slots 17 and 10 to Codex slots 12 and 15 as unordered ALL and ANY sets. The [31 affected quests](release.md) remain visible, including 86752. Forge has 232 breadcrumb rows separate from its 4,452 blocking rows. Retain active-in-log predicates, 43 parent links, directional closures and completion proxies separately. QuestDB tests both active and completed exclusions. Codex has 293 acceptance reputation gates and 410 reward gates, 232 skills with 231 specified ranks, and distinct required and excluded spells.
4. **Masks and flags.** Combine QuestDB's low and high masks using 2³². Its Era fallback can set both high bits. There are 24 mask and 26 side differences against Codex. An unspecified pack side imposes no side filter for comparison. Forge's explicit zero side means both. Raw mask zero is kept distinct from omission. Codex's 440 repeatable category codes differ in purpose from 906 repeatable flags. The 3,180 absent category codes default to solo in the reader. A time limit in seconds (35 quests) differs from a timed objective tag (one).
5. **Spatial evidence.** Coordinates use map percentages. QuestDB clusters include radius in yards and frame 0 Era or 1 live. Codex spawn and objective XY values divide by ten. `[uiMapID, frame, x, y]` keeps Era `e` and live `l` separate. Forge's 99,745 raw spawns use world Map IDs and yards. Apply the smallest enclosing UI frame among 59 with swapped axes as in ToUiMap. Keep the 15 unmatched points counted by world map and one out-of-bounds Codex NPC point flagged. Forge quest_objective has no coordinate column. Step places, spawn estimates and the 8,328 historical locations are separate. No routing precision is claimed.
6. **Entity resolution.** Of 10,875 unique direct typed targets, 16 have no matching entity row in any catalog. For 4,482 packaged item objective links, QuestDB gives 2,301 with a located direct NPC, object or vendor source and Codex gives 2,210. These checks cover one hop. Forge item_source covers NPCs and objects. They do not prove drops, stock or a route. The ledger reports 1,237 quests with a missing same-source entity reference, including handed-over item links. Counts are by role and can overlap.
7. **Dungeons.** Across 35 instances, 894 page rows cover 820 quests. Retain 640 chain rows, 1,757 boss links, 1,624 side-specific marks, 65 attunement quest steps and 13 goal references. The 4,993 associations cover 1,216 IDs. Of the 820 page quests, 367 have dungeon and 276 raid categories. Conversely 51 dungeon or raid categories lack a direct page. The gear projection has zero dungeon bits set across 1,230 quests, including 406 with dungeon or raid categories. Keep page, prerequisite, encounter, first-entry, closed gate and inside flags distinct. A quest's log area is an AreaTable ID, distinct from its UI map, instance map or dungeon key.

No ledger counts are completion targets. Recheck the archive, build, source rights and server evidence before any runtime adoption.
