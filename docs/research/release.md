# What Polestar 0.5.1 actually ships

**The two shipped catalogs agree on 6,197 IDs. They disagree on prerequisite groups for 31 of them.** Equal ID sets establish parity inside this package only. The set includes entries a character might never receive. It cannot establish the server's full quest list or the number a character can complete.

## Release and development are different

The [v0.5.1 source](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) and [development snapshot](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) both declare version 0.5.1 and interface 16001. The [release archive](https://github.com/Polestar-Guides/polestar/releases/download/v0.5.1/Polestar-0.5.1.zip) matched the [GitHub release asset digest](https://api.github.com/repos/Polestar-Guides/polestar/releases/tags/v0.5.1) `b0e25a8f6e8e354f6c16d5fda062148c34aa00df2f7819ff516dd3918150762b` (SHA-256). Seven packaged Lua files matched the tag byte for byte. Paths in the table are relative to the tag's `addon/Polestar/` and the ZIP's `Polestar/`.

| File | Release evidence | Difference or constraint |
|---|---|---|
| Core/API.lua | API v1, ReplaceSteps at 31 | GetProgressSnapshot absent in release, present in development at 37. Both use v1. |
| Core/Guides.lua | Formats at 803, RegisterPack at 956, RegisterGuide at 1236 | Formats 1–13 accepted. Development adds 14. |
| Lookup/Guide.lua | RegisterPlanner at 103, BuildGuide at 1838 | Documented two-argument builder call works on both. |
| Core/Engine.lua | SetGuide at 15907 | Same public entry point. Tab evaluation remains untested. |
| Nav/Journey.lua | Estimate at 401, Navigate at 414 | Separate Nav API v1. No route measured. |
| Quests/QuestDB.lua | GetQuest at 350, field mapping at 360 | Internal schema only. |
| Lookup/Codex.lua | decodeQuest at 433, Register at 695, Each at 1125 | Internal schema only. |

The six [candidate interfaces](polestar-api.md) have definitions on both pins. In the release, Guides.Get and List are at Core/Guides.lua:1892,1938 and Pins.OnWorldClick is at Nav/Pins.lua:1244. Require the exact public functions used. A matching version string cannot authorize internal access.

## Paired data check

The offline verifier reads the ID prefix of each record in `Polestar_QuestDB/Quests.lua` and the names and records from `Polestar_Codex/Quests1.lua` and `Quests2.lua`. It checks duplicates and chunk bounds and compares key sets. It treats this pinned archive's register arguments as JSON-compatible literals, without running the data files. The counts agree with `Polestar_QuestDB/MapFrames.lua` (schema 2) and `Polestar_Codex/Meta.lua`.

| Semantics | QuestDB field, one-based | Codex field, one-based | Different ID sets per row |
|---|---|---|---:|
| All completions required | 17, preAll | 12, pre | 24 |
| Any alternative sufficient | 10, pre | 15, preAny | 14 |

Seven rows differ in both comparisons. The check compares unordered referenced IDs, ignoring repetition. It excludes active-in-log predicates and makes no claim that every difference changes eligibility in play.

- **86752** has no required-all field in QuestDB. Codex requires **86746**, present in both catalogs. Do not promise this offer without confirmation.
- **4604** lists **4605** or **4606** in QuestDB. Codex also lists **2955**, absent from both catalogs. Preserve that unresolved reference. The release's `rust/crates/forge-data/src/questdb.rs:438–442` filters missing targets, while `codex/merge.rs:2549–2556` in the same crate assigns the groups directly. This explains a mechanism for divergence. It does not settle the correct live rule.

The two `LICENSE-DATA.txt` files credit QuestieDB **1.1.5** at [47a4756](https://github.com/Questie/QuestieDB/tree/47a4756b775e8c73687fd3066d6c13f0bc43a55e) and pfQuest (MIT), among others. That QuestieDB TOC declares contract 4. The separately inspected [newer version](quest-data.md) declares 7. Both have a LICENSE.md with historic rights caveats, despite older wording in Polestar's notices. Distinguish input provenance from runtime compatibility. No grant to redistribute these data was assumed.

## Reproduction

Use [the phase commands](../phases/01.md). The Lua fixture runs the real Guides, Lookup guide builder and API wrappers in isolation with stubs for events, localization, engine forwarding and UI. It builds and registers an advisory note and tests invalid input, format acceptance, snapshot presence, the busy refusal, retry forwarding and missing item data. Neither SetGuide nor real tab replacement runs. This is a source comparison and a partial Lua integration test, with no WoW client.
