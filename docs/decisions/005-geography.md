# Decision 005 • Geography and objective clusters

**Accepted for Phase 09, 2026-12-28.** L01–L06. Use the existing [quest inventory](../research/inventory.md) and [typed references](003-logical-model.md). Keep this analysis offline. A cluster identifies work worth checking together. It confers no eligibility, guaranteed drop, safety decision or navigation instruction. The [dependency graph](004-dependency-graph.md) remains independent.

## Why a location needs more than a distance

A player above Goldtooth on the hill may be close to the target on a map while standing on a different surface. Polestar's guide explicitly leads through the Fargodeep mouth. Its Jasperlode entrance also demonstrates how a missing height changes the mesh result. A spawn near another point gives insufficient evidence of a shared floor or an accessible entrance.

Paths below refer to [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) or its [digest-pinned ZIP](../research/release.md). The [development pin](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) has the same Codex and dungeon readers but changes `data/places.json`. Keep the release and its fixes together.

| Evidence | Decision |
|---|---|
| `addon/Polestar/Nav/Regions.lua:1–44,82`, `Regions.Of(cs, xs, ys, radii, work)` and `rust/crates/forge-guide/src/cluster.rs:1–52` | Upstream hulls and centroids summarize spawn density in yards. Preserve the underlying place alternatives. A centroid would lose the entrance and floor distinction. |
| `addon/Polestar/Core/Compat.lua:1543–1560`, `Compat.MapToWorld(uiMapID, x, y, frame)` and ZIP `Polestar_Guides/MapFrames.lua:4,22` | Scale Era percentage x between left and right for the west axis and y between top and bottom for the north axis. World point order is north, west, height. Keep world map zero. Blank guide or Codex frame takes the live branch. Live region joins use `forever-db/data/ui_map.jsonl`. |
| `addon/Polestar/Lookup/Codex.lua:205–224,272–337,363–430,612–634` | Reopen the Codex records behind `Npc(id)`, `Object(id)`, `Item(id)` and `Instance(key)`. Preserve height order and missing slots, wing tags, drop and object sources, their gates and the alternate Alliance door. Ignore approximate corpse points for entry. |
| `addon/Polestar/Dungeons/Dungeons.lua:560–598`, `Bosses(key)` and `QuestWings(key, q)` | Adapt target and source links to objective slots. Only use explicit actor wing and instance pairs. Read wing doors from `Polestar_Codex/Dungeons1.lua`. Journal page and boss-only quest associations remain in Phase 05. Neither gives a specific objective slot by itself. |
| `addon/Polestar/Nav/NpcFloor.lua:1–18`, `NpcFloor.Near(c, x, y)` and `NpcFloor.Talked(c, x, y)` | An actor can have spawns on several levels. Preserve each height as evidence. No inference of player height or floor from a nearby NPC. |

## Lookup contracts

`tools.clusters.load(root, directory)` verifies the archive and master digests before indexing. The root contains the release ZIP and `polestar` checkout. Read Git data from the release object. The directory holds `master.jsonl`. `tools.spatial.read(z)` expects that checked archive. It joins complete Codex source and spawn fields which the Phase 05 entity summary cannot reconstruct. Strict decoding rejects malformed IDs, non-finite heights and misaligned lists. Out-of-bounds spawns retain their raw evidence outside the location index.

`Geography` in `tools/geography.py` keys work by quest ID, role, one-based objective position when present and typed target. Equal assertions share a result with every original locator. Distinct readings, missing targets and opaque event markers remain visible. `master.jsonl#q/sources/provider/objectives/i` uses the quest ID and a zero-based list offset. Forge supplies its own objective number. `codex/item/i/n` means item ID and zero-based raw field. Empty locations and missing actors leave a task unlocated.

| Query | Interpretation |
|---|---|
| `--area region/0` or `--area zone/1429` | Broad candidate membership from reported points and source spawns. Region uses world map ID. Zone uses UI map ID as the lookup key, which can include a world view. Quest log filing alone adds no membership. Missing projections retain the UI key. |
| `--area mine/57`, `mine/54`, `cave/1426/218`, `hub/87`, `farm/63` or `camp/88` | Reviewed guide tasks. Use AreaTable IDs where available. The unnamed troll cave uses its map and quest IDs. Doors and interior targets have separate roles. Each mine reports possible drops from its kill targets separately. |
| `--area floor/57/ground`, `floor/57/lower-tunnels` or `floor/87/upstairs` | A descriptive guide reference scoped to the named place. These labels give no numeric floor elevation. A missing height remains unknown even with a floor label. |
| `--area instance/dire-maul` or `--area wing/dire-maul/west` | Work linked by an actor or source to the instance, plus applicable doors. A wing is scoped to an instance. A multi-zone object can provide outdoor spawns without placing those coordinates in the wing. |
| `--npc 476` or `--object 562114` | Group pickup, turn-in, talk, kill, direct interaction, drop and loot links by typed ID. Codex `d` and `o` identify direct item sources. Vendor, nested container, crafting and other indirect channels provide no direct drop edge here. Preserve held-or-completed requirements. |
| `--quest 151` | Compare all placements and independent proposals. `data/places.json` records retain their original ID, objective selector, faction, ordered path or point and source locator. Look up the associated rationale and source list by that ID in the pinned file. Missing or multiple matches remain open. No automatic application. |

Positions use `Location.from_percent` exactly once. JSON uses fractional x and y, explicit frame and optional z in yards. The [inspection table](../cluster-inspection.md) shows percentages. Query output is ordered by numeric quest and slot then typed target, with sorted locators. A null walk indicates no verified replay for the selected goal and area. An unknown ID and a ledger ID without primary data are separate states.

## How entrance evidence is checked

The compiled ZIP `Polestar_Guides_Alliance/Guides.lua` supplies the specific lines in `tools.clusters.GROUPS` and `MOUTHS`. Parse only the reviewed literal tables. Match each role, objective and actor or item to the ledger. Other goals in the same step can belong elsewhere. In particular, lines 21098 and 21119 cannot establish mine membership. The authoring guide `guides/forever/alliance/human/01-elwynn-forest.guide:155–165,344–350,369–398,402–403,492–499,517–528` explains the hub, farm, floors, camp and mine approaches. `data/route-fixes.json:14949–14973` links the Fargodeep tasks for a shared visit. `guides/forever/alliance/dwarf/01-dun-morogh.guide:101–105` and `rust/crates/forge-judge/src/seed/caves.rs:17–25` identify the separate troll cave mouth.

`tools.walks.verify(root)` verifies the release ZIP and the bytes of `tools/lib/nav/eval/harness.lua` and `tests/lua/stub_encoding.lua` before staging them in a temporary directory. The optional CLI replay runs upstream Lua locally. It follows `tools/lib/nav/eval/run.js:55–82` and `harness.lua:199–216,378–447` using `Path.Find(map, from, to, callback, opts)` from `Polestar_Nav/Routing/PathJobs.lua:703`. The 47 loaded files include the 23 Eastern Kingdoms parts. `Polestar_Nav/PACK.json` reports format 6, tier v5, grid build 1.60.1.70532. This is separate from Codex 70888, Forge 71346 and the client API reference 70790.

Require a full successful walk, finite vertices, matching map, both horizontal endpoints within 0.001 yard of the inputs at harness precision, and destination height within six yards per `tools/lib/nav/eval/acceptance.json:34,38–39`. Check known start heights independently. For these curved paths both the drawn length and router yards exceed the straight horizontal distance. Use the router's reported yards. Bind results only to the same guide door and exact destination including height. A shared route needs matching targets. Never concatenate independent walks.

The guide mouths omit z. The mesh can select a different start surface via `Polestar_Nav/Nav3D/Backend3D.lua:526–552`. Replay the independent world-space starts in `Polestar_Nav/Nav/Chokepoints.lua:76,83,98` separately. Report shifted starts as rejected evidence. A failed gate stops the replay. Static queries remain available without Lua.

## Limits and rollback

Recheck on any release, schema, rights or build change. Subzone assignments are curated for the reviewed examples. The broad map and actor indexes cover the pinned inventory. Unknowns include other interiors, player-specific access, actual player height and live walkability. Stop using these offline commands to roll back. No addon change, SavedVariables migration or upstream patch is required. See the [phase report](../phases/09.md) and [license review](../LICENSING.md).
