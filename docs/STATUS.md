# Polestar Completionist • Phase 31

**Phase 31 passed the offline Horde and alternate-start gate.** See the [evidence and limits](phases/31.md) and [70 profiles](starts.tsv). [Requirements](REQUIREMENTS.md) cover 258 obligations, 223 verified, 34 planned and one unknown target-build comparison (S02).

## What changes the design

- The [starting roster](decisions/027-starts.md) covers 56 playable race, faction and class combinations. Identity follows the character across regions. A shared race token can have different faction masks. Keep a distant mandatory pickup ahead of local errands when the next quest can close it.
- Zeppelins and airships now join boats and trams in scheduled travel comparisons. Require an explicit faction or confirmed neutral service, current access and timing evidence. Verify onward portal access independently. The offline checks assume arrival in alternate regions. Four credited IDs lack Codex observation markers and 69 profiles needed external XP.
- The [regional replay](decisions/026-alliance.md) retains 607 IDs, including late levels and uncertain placements. Prepare directly reachable unlocks before entering a mine or dungeon. Distinguish exterior work, individual item credit, entry and later delivery.
- A group warrior delivered 234 quests, a solo warrior 203. Each visited both Elwynn mines once. Only the group entered the Deadmines and Stockade, once each. No modeled breadcrumb was missed and every exclusion had a witness. All characters needed supplemental XP. Travel covers projected surface legs only.
- The [simulator](decisions/025-offline-simulator.md) runs the existing ledger and planner against the same starting conditions and seeded drops as both baselines. It preserves missing targets and distinguishes deadlocks, policy stalls, unknown evidence and event limits.
- The [100-seed comparison](phases/29.md) completed six Alliance and seven Horde targets in all 600 runs. Relative to nearest, the planner walked four seconds longer for Alliance and 16 seconds less for Horde. The latter saving became group wait time. Sites, costs and resource conditions are simulated.
- [Diagnostics](decisions/024-diagnostics.md) report compatibility, missing data, planner reasons and measured work. Use `/pcdiag disable` to isolate the private readers for a session. Reopen reviews after `/pcdiag enable`.
- [Failure tests and sample report](phases/28.md) cover privacy and corrupt storage. Back up SavedVariables with the client closed. Use `/pcsettings reset` for preferences. Explicit `/pcdiag repair` can discard damaged sections of a recognized character store.
- [Future materials](decisions/023-future-materials.md) group selected requirements by item before subtracting carried and usable bank stock. Conditional needs stay separate. Use quest mode to include explicit reagent spends. No automatic inventory actions.
- The [Phase 27 replay](phases/27.md) checked 6,556 links over 4,157 item IDs. Enable `/pcmaterials tips on` for the latest review. A 49-link command yielded between slices, with a peak of 11.125 ms in simulation.
- [Character settings](decisions/022-settings.md) constrain advisory work. Auction House methods start off. Deferral keeps lifetime goals and loss guards. The existing version 2 store holds a separate versioned section. Reset preserves credit and bank records.
- The [Phase 26 tests](phases/26.md) checked 299 English and German text pairs, invalid edits, owner changes, migration and workload presets. Use `/pcguide destination` to open a saved point explicitly. Rebuild stale planner indexes after a settings change.
- The [dashboard](decisions/021-dashboard.md) distinguishes current gates, lifetime credit and one-time goals. Choose a map or enter a quest ID. Review item deficits and conditions for returning. Upcoming visits, material plans and decision rankings depend on fresh reports.
- The [Phase 25 replay](phases/25.md) covered 6,197 loaded IDs and the 6,593-ID offline union with eight reusable rows. The window shows the 396-ID gap. Collection stops on hide. Individual callbacks exceeded the time target. No guide or planner needs the window.
- The [guide adapter](decisions/020-native-guide.md) projects selected log entries and one current checked action into a native chapter. A player command selects the guide. Quest offers, reward decisions and unsupported actions remain manual. A tick cannot establish credit.
- The [Phase 24 replay](phases/24.md) confirmed reordered ticks and skips, busy recovery, native waypoint and pin, previous guide restoration and Free Mode isolation with both pinned engines. The live client, visible UI and complete planning provider remain open. No automatic route worker starts.
- The [recovery review](decisions/019-recovery.md) observes changes to the quest log, location and player condition. Recheck a proposed retake after a removal. Keep an active timer or escort ahead of ordinary work. Withhold an unsafe step and give manual guidance in English or German.
- [Phase 23](phases/23.md) verifies ten quest examples and replays all 35 timer fields and 486 quests with item starters. Use the staged review for a shortlist of up to eight actions. Some steps exceeded the scheduler target in simulations. Live evidence and profiling remain open.
- The [local optimizer](decisions/018-objectives.md) preserves a committed camp through ordinary movement and partial gains. A changed requirement, regressing count, unlikely dry streak or unsafe route prompts another comparison. Only observed quest state grants credit.
- The [Phase 22 replay](phases/22.md) confirmed ten fixture rows for eight objectives, five disputed drop rates and five independent outbound mesh walks. Two shifted doors were rejected. Use staged reviews and profile frame time before connecting live providers.
- The [global planner](decisions/017-planner.md) holds risky work across regions. It compares up to 16 ordinary candidates plus one overdue goal. Acknowledging a suggestion advances fairness. Only observed progress can unlock the next quest.
- The [Phase 21 replay](phases/21.md) retained all 6,593 IDs including 396 unresolved. Without live safety, placement and cost evidence it suggested nothing. The separate synthetic stress test matched 131 linear comparisons. Budget for memory and high-fanout changes before connecting a live worker.
- The [city review](decisions/016-travel.md) accounts for access, faction, transport, waits, money and time. A Polestar estimate can represent a straight run. Require separate proof that the journey is usable. Keep uncertain routes and held work visible.
- [Phase 20](phases/20.md) checks Stormwind handoffs, including the chain from 373 through 392. Wait for observed completion before the next pickup. A provider must verify the exact connections and city work. No live routing worker or automatic travel runs.
- The [material planner](decisions/015-materials.md) compares complete alternatives under a shared budget and bag limit. Reserve carried copies once, expand recipe inputs and charge shared travel once. Verify claimed spends and offer identity before calling it. Historical bank counts and auction estimates supply no units.
- [Phase 19](phases/19.md) checks seven objective slots and two explicit spends. A 128-attempt limit can leave alternative mixes unexplored. Recheck offers and actual character state before using any suggestion. The addon neither queries the market nor performs transactions.
- The [dungeon planner](decisions/014-dungeons.md) separates pickups, access checks, ordered interior work, handoffs and conditional returns. A group opportunity warns about omitted preparation. A required key, unsafe entry or incompatible save still blocks entry.
- [Phase 18](phases/18.md) checks 16 journal quests in two dungeons and accounts for 59 other linked IDs offline. Only a selected scope is reviewed. Do not equate group membership with agreement, an encounter kill with loot, or re-entry with a reset.
- [Area readiness](decisions/013-readiness.md) distinguishes prepared objectives, nearby and external unlocks, later conditions and uncertain work. Compare preparation against one shared return. A fixed cutoff, commitment or departure closes the preparation window. Recheck actual quest state before credit.
- [Phase 17](phases/17.md) replayed 111 area keys. Keep 85 conflicting groups uncertain. The five-objective mine visit and cost comparisons use synthetic observations. No background planner, automatic detours or live recommendations run.
- [Decision 012](decisions/012-actions.md) checks one immediate advisory at the end of a scheduler job. A worker supplies the request. An independent provider must confirm external facts. Missing or stale evidence withholds the action and preserves the previous result as stale. Only observed changes can support subsequent steps.
- [Phase 16](phases/16.md) checks carried items, compatible space, money, time, profession and loss evidence. An unknown duration cannot satisfy a deadline. No protected operations, automatic guides or planner were added. The log limits, inventory fit and method-specific facts still need live confirmation.
- Use `/pcledger 555` to check one quest in English or German. [Decision 011](decisions/011-ledger.md) separates present start conditions from lifetime credit. Positive character observations survive a profession change. An NPC offer indicates current visibility only. No profession changes or quest actions run.
- [Phase 15](phases/15.md) assigns 3,813 IDs to the log map, 2,215 to a fallback and 565 to the unassigned group. The [coverage table](ledger-coverage.md) includes all 396 unresolved IDs. Each ID counts once. Keep the 80 reader disagreements and missing server rules explicit. There is no certified personal completion percentage.
- [Character observations](decisions/010-character-state.md) use the logged-in owner, server clock and client build. Use `/pcstatus character` for identity and capacity checks and `/pcstatus item 733` to sample carried and bank quantities. A closed bank can supply historical evidence only.
- [Phase 14](phases/14.md) keeps account flags, native completion, prior hand-ins and public Polestar hints separate. The character listener invalidates observations without running a planner. Keep SavedVariables private. Confirm actual registration, bank types, skill and lockout fields in game.
- The [scheduler](decisions/009-scheduler.md) starts only with an internal worker. It stages up to 128 distinct quest IDs, pauses in combat and replaces the last plan only on successful completion. A worker must explicitly reconcile overflow. No planner starts in this build.
- [Phase 13](phases/13.md) measured median callback times of 0.705 and 0.762 ms with a 0.75 ms target and 64-step cap. Three of 258 heavier callbacks exceeded 1 ms. The maximum was 1.781 ms. These are Lua CPU times with simulated client events. Sustained changes can postpone publication.
- [Phase 12](phases/12.md) verified 6,197 QuestDB rows and 396 unresolved IDs with both packaged manifests. `/pcstatus` checks pack readiness without starting a load. Use one guarded record at a time. Cold host reverse lookups took 13.7–14.6 ms in the offline replay.
- The [runtime manifest](runtime-manifest.json) keeps the QuestDB build unknown, pins the reviewed inputs and blocks shipping supplemental data. Two local indexes represent 78 additional Codex edges over 57 keys. No new cache runs in the addon.
- [Instance coverage](instance-coverage.md) reconciles all 28 dungeons and seven raids in the journal. Two further raid references have no pages.
- [Phase 11](phases/11.md) found 11 conditional re-entry paths and 78 direct indoor handoffs. Three Dire Maul paths can share an exit. Actual resets, raid opening and boss availability require fresh game evidence. [Decision 007](decisions/007-instances.md) keeps the 51 dungeon or raid IDs absent from pages visible.
- The [Deadmines and Stockade audit](instance-audit.md) follows 373 to 389 and 391 in Stormwind. The leveling run includes 377 from Duskwood but omits three other Stockade quests. Check 2041 before taking 2040.
- The [item index](decisions/006-acquisition.md) covers 26,156 IDs. Of 2,841 distinct quest-objective items, 268 still lack a reported acquisition method.
- [Phase 10](phases/10.md) found 115 craftable items with a vendor or quest reward that lists no skill requirement. Keep those options visible to unskilled characters. Check binding, trade restrictions and the specific offered copy separately. The tests use simulated observations.
- Four items have conflicting reputation terms at one seller. Keep them unresolved. Preserve explicit reagent spending separately from ordinary quest objectives. No live market prices, stock or character state were collected.
- [Phase 09](phases/09.md) replayed four guide walks for six objectives. Jasperlode has another verified start at a different height. Two other navigation starts shifted horizontally and remain rejected. A shared UI position cannot establish a floor.
- The [offline inspection tool](../README.md) covers 54 UI map keys, four world maps, 35 instance keys and nine wings with work. Smaller named groups are curated examples. Keep candidate drops separate from required stops and exterior spawns separate from wing membership.
- [Phase 08](phases/08.md) distinguishes 1,014 reciprocal pairs from 338 one-way closures. Taking 287 may close 282. The converse is absent. A single-ID check cannot see every outgoing closure. Use a pair to compare both directions. Keep 13 additional breadcrumb risks in the offline graph.
- The private 0.5.1 Codex reader is isolated in Choices.lua. It needs matching loaded data, reads at most 13 records on request and declines on incompatibility. No automatic warnings, gameplay interception or live guarantee.
- [Phase 07](phases/07.md) retained 396 unresolved quests and 16 typed targets. Observed order cannot become a prerequisite. Eight optional goals and one revised hand-in remain proposals. No runtime database or live state was added.
- [Phase 06](phases/06.md) traced four residual sightings and 16 globally missing typed targets. Server policy needs authoritative evidence. A session flag, NYI marker or removed row cannot settle it. Keep newer corrections separate from the published build.
- [Phase 05](phases/05.md) found 6,065 IDs in all three catalogs, 132 in both addon catalogs alone and 396 without any primary record. Preserve 83 explicit removals, 140 search omissions and unresolved references. Neither live availability nor the upstream server disable list is known.
- The [coverage report](inventory-coverage.json) separates Codex build 70888, Forge build 71346 and the client API reference. Gear flags miss dungeon associations. Query page membership and chains separately.
- `/pcspike` is opt-in. The companion listens for a previous ordinary guide, protects active Lookup and Free Mode tabs and requires idle navigation before guide changes. `/pcstatus` remains available without Polestar.
- Manual `task` goals carry checkmarks. Informational notes alone cannot demonstrate progress. The test chapter uses fresh step tables, stable goal identities and a single bounded retry for busy updates.
- The [Atraeau export](research/forever-tooling.md) supports interface 16001 for 1.60.1 build 70790. Its product name is hardcoded. Confirm the installation channel, build, selected TOC, Lua and load order in the target client.
- The [observation rules](research/forever-behavior.md) keep names, signatures, registration, delivery and usable data separate. Matrix v1 covers 95 function paths and 50 events. All live outcomes remain unknown.
- The [0.5.1 catalogs](research/release.md) contain the same 6,197 IDs. Prerequisite groups differ for 31. Preserve competing facts and avoid presenting this count as a completion target.
- Both source revisions report guide API v1. Only the development pin provides GetProgressSnapshot and accepts pack format 14. Use [documented calls](research/polestar-api.md) and check availability individually.
- Existing filters can hide grey quests, zero-XP losses and entire professions. Retain exclusions, unknowns and risk warnings independently of what the player routes.

## Scope and non-goals

The companion will help WoW Forever players preserve quest opportunities across both factions, all supported characters and all levels. It will use Polestar for guides and travel and the client for live observations. Completion takes priority over speed. Exclude forced profession changes, automated protected actions, Polestar core edits and runtime web services. Native playback and the integration test use documented guide and navigation APIs only. The [diagnostic probe](probe.md) stays separate. The per-character file holds a local owner key, observed hand-in times, positive character flag timestamps and bank samples. Recovery and the local, global, dungeon, material and city planners need explicit callers. No background planning worker runs. [Decision 001](decisions/001-integration.md) keeps the quest ledger independent of guide playback.

## Acceptance gates

1. Contract — map each clause to a unique ID and observable method. Review the mapping manually and run the documentation suite.
2. Source readiness — before relying on an integration, verify revision, license, target build, signature and fallback. Offline source inventory verified. Open for client observations, actual server coverage and third-party rights.
3. Behavior — require repeatable eligibility, loss, route and missing-data tests plus separate live evidence for client behavior. Pending.
4. Distribution — check both locales, performance budgets, dependencies, packaging and rights. Publishing requires explicit authorization. Pending.

## Glossary

| Term | Meaning |
|---|---|
| Current eligibility | The character can satisfy the start conditions now. |
| Lifetime potential | A feasible future path exists under the character's choices. Alternatives may conflict. |
| Exclusive | Choosing one option closes another. Keep both visible with reasons. |
| Repeatable | Can recur under its reset rules. Track separately from unique completion. |
| Missed | Evidence confirms irreversible loss for this character. |
| Unavailable | A known restriction bars access in the relevant context. |
| Unknown | Evidence is absent or conflicting. Preserve the ID and reason. |
| Adapter | A version-checked boundary that reports unsupported calls explicitly. |
| Provenance | The source, version and transformation history behind a field. |

## Handoff

For authorized work on behalf of the owner, confirm the connected GitHub account is `Syntax555`. Use GitHub-signed commits on the working branch (for example, via `createCommitOnBranch`). Check that GitHub reports `author.login` as `Syntax555` and `commit.verification.verified` as true for each new commit before merging. Check the merge commit too. If signing is unavailable, keep changes local and report the blocker.

Read [AGENTS.md](../AGENTS.md), this status, decisions and relevant tests first. The matrix takes contract clauses and produces stable IDs, checks and states. Missing IDs or methods fail the gate. The capability record ties IDs to source evidence. Record unresolved assumptions in the [decision form](decisions/TEMPLATE.md) and outcomes in a [phase report](phases/TEMPLATE.md). A missing observation cannot certify a feature.

[Phase 00](phases/00.md) established the contract. [Phase 01](phases/01.md) documented upstreams. [Phase 02](phases/02.md) audited client APIs. [Phase 03](phases/03.md) set up the [scaffold and architecture](decisions/002-scaffold.md). [Phase 04](phases/04.md) verified guide integration under simulated client conditions.

[Phase 05](phases/05.md) added tools/{catalogs,forge,journal,inventory}.py, tests/{test_inventory,verify_inventory}.py, docs/research/inventory.md, docs/inventory-coverage.json and docs/phases/05.md. Updated tests/{test_contract,verify_upstreams}.py, README.md and docs/{STATUS,CAPABILITIES,REQUIREMENTS,LICENSING}.md. Addon files unchanged.

- `GIT_NO_LAZY_FETCH=1 python3 -B -m tools.inventory ../scratch generated/phase05 --check` matched both ledger digests and all field counts.
- `GIT_NO_LAZY_FETCH=1 python3 -B tests/verify_inventory.py ../scratch generated/phase05` passed 6,593 IDs, 83 removals, 10,875 typed targets and both Phase 01 prerequisite comparisons.
- `python3 -B tools/addon.py check` passed 34 Python tests, syntax and lint on 13 Lua files, and all packaged Lua fixtures. See the [full check log](phases/05.md) for prior upstream, client and integration replays.

[Phase 06](phases/06.md) added tools/gaps.py, tests/test_gaps.py, docs/research/gaps.md and docs/phases/06.md. Updated README.md, docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS}.md and tests/test_contract.py. The addon ZIP remains byte-identical.

- `python3 -B -m tools.gaps generated/phase05` verified 175 decisions and both ledger hashes. Among 6,197 primary IDs, 235 lack an encoded starter everywhere, 245 lack an ender and 2,237 lack an objective list. These categories overlap.
- `python3 -B tools/addon.py check` passed 42 Python tests, syntax and lint on 13 Lua files and all offline Lua fixtures. See the [phase report](phases/06.md) for additional replays, hashes and limits.

[Phase 07](phases/07.md) added tools/model.py, tests/{test_model,verify_model}.py, docs/model-v1.json, docs/decisions/003-logical-model.md and docs/phases/07.md. Updated tests/test_contract.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS}.md. Addon and Polestar unchanged.

- `python3 -B -m tools.model | cmp - docs/model-v1.json` matched the manifest. `python3 -B tools/addon.py check` passed 53 Python tests, syntax and lint on 13 Lua files and all offline Lua fixtures.
- `GIT_NO_LAZY_FETCH=1 python3 -B tests/verify_model.py ../scratch generated/phase05` verified selected fields across 6,593 IDs, 18,348 objective records, 2,811 UI points and nine proposals. See the [complete checks and limitations](phases/07.md).

[Phase 08](phases/08.md) added tools/{graph,graph_audit,cycles}.py, tests/{test_graph,test_cycles,verify_choices}.py, tests/choices.lua, addon/PolestarCompletionist/Choices.lua, docs/model-v2.json, docs/decisions/004-dependency-graph.md and docs/phases/08.md. Updated both TOCs, tools/{model,addon}.py, tests/{test_model,test_addon,test_contract}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `python3 -B -m tools.graph_audit generated/phase05 --quest 555` retained all 6,593 IDs and 18,025 primary-source links. No structural cycles were found in the unambiguous positive groups. Indexed changes matched full reevaluation.
- `python3 -B tests/verify_choices.py ../scratch/Polestar-0.5.1.zip` matched the independently decoded expectations for all 6,197 Codex records under both manifests and both simulated host languages.
- `python3 -B tools/addon.py check` passed 78 Python tests, syntax and lint on 15 Lua files, and all packaged fixtures. See the [complete checks and limitations](phases/08.md).

[Phase 09](phases/09.md) added tools/{clusters,geography,spatial,walks}.py, tests/{test_geography,test_spatial,verify_clusters}.py, docs/cluster-inspection.md, docs/decisions/005-geography.md and docs/phases/09.md. Updated README.md, docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS}.md and tests/test_contract.py.

- `python3 -B tests/verify_clusters.py ../scratch generated/phase05` retained 6,593 IDs and 18,348 source objective records. Verified both mine clusters, separated nine Mining Tools spots and preserved 319 place records. The mesh checks are offline.
- `python3 -B -m tools.clusters ../scratch generated/phase05 --report | cmp - docs/cluster-inspection.md` matched. `python3 -B tools/addon.py check` passed 92 tests and 15 Lua lint and syntax checks, plus packaged fixtures. Addon ZIP identical to Phase 08. See the [complete checks and limitations](phases/09.md).

[Phase 10](phases/10.md) added tools/{acquisition,item_sources}.py, tests/{test_acquisition,verify_acquisition}.py, docs/decisions/006-acquisition.md and docs/phases/10.md. Updated README.md, docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS}.md and tests/test_contract.py.

- `python3 -B tests/verify_acquisition.py ../scratch generated/phase05` verified 189,639 source assertions and 17,632 uses across all indexed items. Binding and offer checks use fixtures. All 13 targeted tests passed under two hash seeds.
- `python3 -B -m tools.item_sources ../scratch generated/phase05 --item 733` produced identical JSON under both seeds. `python3 -B tools/addon.py check` passed 105 Python tests, lint and syntax checks on 15 Lua files and all offline fixtures. The addon ZIP remains byte-identical. See the [full checks](phases/10.md).

[Phase 11](phases/11.md) added tools/{instances,visits}.py, tests/{test_visits,verify_instances}.py, docs/{instance-audit,instance-coverage}.md, docs/decisions/007-instances.md and docs/phases/11.md. Updated tools/spatial.py, tests/test_contract.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS}.md.

- `python3 -B tests/verify_instances.py ../scratch generated/phase05` verified 894 page entries covering 820 quest IDs, 408 boss rows, 49 door records and 21 access rules. `python3 -B -m tools.instances ../scratch generated/phase05 --report | cmp - docs/instance-coverage.md` matched. Thirteen targeted tests and three JSON comparisons passed across two hash seeds.
- `python3 -B tools/addon.py check` passed 118 Python tests, lint and syntax checks on 15 Lua files and all packaged simulations. The development ZIP remains byte-identical. See the [full replay commands and limits](phases/11.md).

[Phase 12](phases/12.md) added addon/PolestarCompletionist/QuestData.lua, tools/{runtime_index.py,Reverse.lua}, tests/{quest_data.lua,runtime_replay.lua,test_runtime_index.py,verify_runtime.py}, docs/runtime-manifest.json, docs/decisions/008-runtime-access.md and docs/phases/12.md. Updated both TOCs, Status.lua, tools/addon.py, tests/{test_addon,test_contract}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `python3 -B -m tools.runtime_index ../scratch generated/phase05 | cmp - docs/runtime-manifest.json` matched. Two seeds gave identical local indexes and development ZIP. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` verified the real release loader and data under simulated client calls. The idle companion used 54.63 KiB of Lua heap in this harness.
- `python3 -B tools/addon.py check` passed 126 Python tests, syntax and lint on 19 Lua files and all simulations. The 0.4.0-dev ZIP is 24,482 bytes. See the [complete checks and measurements](phases/12.md).

[Phase 13](phases/13.md) added addon/PolestarCompletionist/Scheduler.lua, tests/{scheduler,scheduler_bursts,scheduler_bench}.lua, docs/decisions/009-scheduler.md and docs/phases/13.md. Updated both TOCs, tools/addon.py, tests/runtime_replay.lua, tests/{test_addon,test_contract,verify_client}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `python3 -B tests/verify_client.py ../scratch/WoW-Addons` checked three scheduler inputs and 14 event signatures against the pinned client reference. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` replayed all 6,197 QuestDB IDs and tested a 129-ID overflow. Previous phase replays passed. See the [commands, timing distribution and limits](phases/13.md).
- `python3 -B tools/addon.py check` passed 126 Python tests, lint and syntax checks on 23 Lua files and all simulations. A clean export reproduced the eight-file, 32,622-byte `0.5.0-dev` ZIP.

[Phase 14](phases/14.md) added addon/PolestarCompletionist/{Character,Observations}.lua, tests/character.lua, docs/decisions/010-character-state.md and docs/phases/14.md. Updated both TOCs, Adapters.lua, Status.lua, tools/addon.py, tests/replay_spike.lua, tests/{test_addon,test_contract,verify_client,verify_runtime}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `python3 -B tests/verify_client.py ../scratch/WoW-Addons` checked 47 listener names and additional signatures. `python3 -B tests/verify_spike.py ../scratch/polestar` exercised real public quest helpers on both pinned engines under client stubs. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` verified 6,197 simulated completion IDs across 97 pages per manifest and broad invalidation after 128 keys.
- `python3 -B tools/addon.py check` passed 126 Python tests, lint and syntax checks on 26 Lua files and all simulations. A clean export reproduced the ten-file, 60,094-byte `0.6.0-dev` ZIP. See the [complete checks and limits](phases/14.md).

[Phase 15](phases/15.md) added addon/PolestarCompletionist/Ledger.lua, tools/ledger.py, tests/{ledger.lua,ledger_replay.lua,test_ledger.py}, docs/decisions/011-ledger.md, docs/ledger-coverage.md and docs/phases/15.md. Updated both TOCs, Character.lua, Choices.lua, Observations.lua, QuestData.lua, tools/addon.py, tests/{character,runtime_replay}.lua, tests/{test_addon,test_contract,verify_client,verify_runtime}.py, README.md, docs/runtime-manifest.json and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `python3 -B tests/verify_client.py ../scratch/WoW-Addons` checked 50 listener names and additional calls. `python3 -B -m tools.ledger generated/phase05 | cmp - docs/ledger-coverage.md` matched. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` reconciled 65 reporting groups on each manifest. A simulated quest 27 completion affected two rows and a skill 185 change affected 13.
- `python3 -B tools/addon.py check` passed 129 Python tests, syntax and lint on 29 Lua files and all packaged simulations. The `0.7.0-dev` ZIP contains eleven files. See the [complete checks and limitations](phases/15.md).

[Phase 16](phases/16.md) added addon/PolestarCompletionist/Actions.lua, tests/actions.lua, tests/fixtures/character.lua, docs/decisions/012-actions.md and docs/phases/16.md. Updated both TOCs, Scheduler.lua, tools/addon.py, tests/character.lua, tests/{test_addon,test_contract,verify_acquisition,verify_runtime}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/actions.lua addon/PolestarCompletionist` passed all 13 advisory types and refusal tests in both manifests. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` verified four quest targets and replayed all 6,593 IDs. `python3 -B tests/verify_acquisition.py ../scratch generated/phase05` verified the supply fixtures and all 189,639 source assertions.
- `python3 -B tools/addon.py check` passed 129 Python tests, syntax and lint on 32 Lua files and all simulations. A clean export reproduced the twelve-file, 94,090-byte `0.8.0-dev` ZIP. See the [complete checks and timing limits](phases/16.md).

[Phase 17](phases/17.md) added addon/PolestarCompletionist/Readiness.lua, tests/{readiness.lua,readiness_replay.lua,verify_readiness.py}, docs/decisions/013-readiness.md and docs/phases/17.md. Updated both TOCs, Character.lua, Ledger.lua, tools/addon.py, tests/{test_addon,test_contract}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/readiness.lua addon/PolestarCompletionist` verified five readiness states, single-trip pricing, the fixed horizon, changing observations and both mine visits. `GIT_NO_LAZY_FETCH=1 python3 -B tests/verify_readiness.py ../scratch generated/phase05` verified 13,769 readings, 13,683 distinct groups and nine assigned mine objectives in three catalogs.
- `python3 -B tools/addon.py check` passed 129 Python tests, syntax and lint on 35 Lua files and all simulations. A clean export reproduced the thirteen-file, 106,208-byte `0.9.0-dev` ZIP. See the [complete checks and timing limits](phases/17.md).

[Phase 18](phases/18.md) added addon/PolestarCompletionist/Dungeons.lua, tests/{dungeons.lua,verify_dungeons.py}, docs/decisions/014-dungeons.md and docs/phases/18.md. Updated both TOCs, Readiness.lua, tools/addon.py, tests/{test_addon,test_contract}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/dungeons.lua addon/PolestarCompletionist` passed the Stockade and Deadmines traces, class and profession checks, deferred groups, key and attunement cases, inside handoffs, wing order and re-entry proofs.
- `GIT_NO_LAZY_FETCH=1 PYTHONHASHSEED=1 python3 -B tests/verify_dungeons.py ../scratch generated/phase05` and the same command with seed 742 matched the pinned inputs. The [report](phases/18.md) records all replays, hashes and timing limits.
- `python3 -B tools/addon.py check` passed 129 Python tests, syntax and lint on 37 Lua files and all packaged simulations. A clean export reproduced the fourteen-file, 121,608-byte `0.10.0-dev` ZIP.

[Phase 19](phases/19.md) added addon/PolestarCompletionist/Materials.lua, tests/materials.lua, docs/decisions/015-materials.md and docs/phases/19.md. Updated both TOCs, Actions.lua, Character.lua, tools/addon.py, tests/{test_addon,test_contract,verify_acquisition}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/materials.lua addon/PolestarCompletionist --bench` covered both Skinning profiles, vendor limits, unavailable auctions, binding, cumulative spending, recursive recipes, bank access, capacity and 52 comparisons with enumeration per manifest. Simulated review times can exceed the frame target.
- `GIT_NO_LAZY_FETCH=1 PYTHONHASHSEED=1 python3 -B tests/verify_acquisition.py ../scratch generated/phase05` and the same command with seed 742 matched 26,156 items, 189,639 source assertions and 17,632 uses. `python3 -B tests/verify_client.py ../scratch/WoW-Addons` verified 54 event references. See [all commands and measurements](phases/19.md).
- `python3 -B tools/addon.py check` passed 129 Python tests, syntax and lint on 39 Lua files and all packaged simulations. A clean export reproduced the fifteen-file, 138,393-byte `0.11.0-dev` ZIP.

[Phase 20](phases/20.md) added addon/PolestarCompletionist/{Travel,City}.lua, tests/{travel.lua,verify_travel.py}, docs/decisions/016-travel.md and docs/phases/20.md. Updated both TOCs, Adapters.lua, Observations.lua, Spike.lua, tools/addon.py, tests/replay_spike.lua, tests/{test_addon,test_contract,verify_client}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/travel.lua addon/PolestarCompletionist --bench` covered the city visits, current capabilities, spending, waits and unknown routes under both manifests. The [report](phases/20.md) records timings, scope and exact replay commands.
- `GIT_NO_LAZY_FETCH=1 PYTHONHASHSEED=1 python3 -B tests/verify_travel.py ../scratch generated/phase05` and the same command with seed 742 verified six quests, three actors and transport data. `python3 -B tests/verify_spike.py ../scratch/polestar` checked both pinned navigation implementations. `python3 -B tests/verify_client.py ../scratch/WoW-Addons` checked native declarations and 54 event references.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 42 Lua files. A clean export reproduced the seventeen-file, 155,782-byte `0.12.0-dev` ZIP.

[Phase 21](phases/21.md) added addon/PolestarCompletionist/Planner.lua, tests/{planner.lua,planner_compare.lua,planner_stress.lua,verify_planner.py}, docs/decisions/017-planner.md and docs/phases/21.md. Updated Ledger.lua, both TOCs, tools/addon.py, tests/{ledger_replay,runtime_replay}.lua, tests/{test_addon,test_contract}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/planner.lua addon/PolestarCompletionist` checked both manifests, reversed input, closures, active requirements, conditional unlocks, invalidation and fairness. Eight continuously eligible goals received a turn within 12 acknowledgements.
- `GIT_NO_LAZY_FETCH=1 PYTHONHASHSEED=1 python3 -B tests/verify_planner.py ../scratch generated/phase05` and the same command with seed 742 matched three catalogs, eight pairs of quest endpoints, two regions and four maps. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` retained the full pinned ledger. The simulated index and ledger added about 18.65 MiB. The [report](phases/21.md) lists commands, timings and limits.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 46 Lua files. A clean export reproduced the eighteen-file, 171,296-byte `0.13.0-dev` ZIP.

[Phase 22](phases/22.md) added addon/PolestarCompletionist/Objectives.lua, tests/{objectives.lua,verify_objectives.py}, docs/decisions/018-objectives.md and docs/phases/22.md. Updated both TOCs, tools/{addon,walks}.py, tests/{test_addon,test_contract}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/objectives.lua addon/PolestarCompletionist --bench` checked the five kinds, shared attempts, seeded drops, alternate camps, commitment, exits and cancellation. The [report](phases/22.md) records 500 simulated reviews, 8,500 steps and observed overruns.
- `GIT_NO_LAZY_FETCH=1 PYTHONHASHSEED=1 python3 -B tests/verify_objectives.py ../scratch generated/phase05` and the same command with seed 742 checked both mines and the three catalogs. `GIT_NO_LAZY_FETCH=1 python3 -B -m tools.walks ../scratch --exits` checked seven outbound queries independently of the approaches. The full runtime replay retained 6,593 IDs on both manifests.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 48 Lua files. A clean export reproduced the nineteen-file, 185,711-byte `0.14.0-dev` ZIP.

[Phase 23](phases/23.md) added addon/PolestarCompletionist/Recovery.lua, tests/{recovery.lua,verify_recovery.py}, docs/decisions/019-recovery.md and docs/phases/23.md. Updated {Actions,Character,Observations,QuestData,Scheduler,Status}.lua and both TOCs in the addon, tools/addon.py, tests/{actions,character,fixtures/character,ledger_replay,quest_data,scheduler_bursts}.lua, tests/{test_addon,test_contract,verify_client,verify_runtime}.py, README.md, docs/runtime-manifest.json and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/recovery.lua addon/PolestarCompletionist --bench` checked interruptions, credit, timing, item starters, special mechanics, commitment, cancellation and localized fallback. The [report](phases/23.md) records 500 simulated reviews and 4,500 steps per sample.
- `GIT_NO_LAZY_FETCH=1 PYTHONHASHSEED=1 python3 -B tests/verify_recovery.py ../scratch generated/phase05` and the same command with seed 742 checked ten quests. `python3 -B tests/verify_client.py ../scratch/WoW-Addons` checked 64 character events and 35 scheduler events. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` retained all 6,593 IDs on both manifests.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 50 Lua files. A clean export reproduced the twenty-file, 210,749-byte `0.15.0-dev` ZIP.

[Phase 24](phases/24.md) added addon/PolestarCompletionist/Guide.lua, tests/guide.lua, docs/decisions/020-native-guide.md and docs/phases/24.md. Updated {Actions,Adapters,Spike}.lua and both TOCs in the addon, tools/addon.py, tests/replay_spike.lua, tests/{test_addon,test_contract,verify_runtime}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/guide.lua addon/PolestarCompletionist` checked both manifests, all 13 action kinds, manual guidance, invalid inputs, stale actions, busy retries, navigation ownership and version mismatch.
- `GIT_NO_LAZY_FETCH=1 PYTHONHASHSEED=1 python3 -B tests/verify_spike.py ../scratch/polestar` and the same command with seed 742 replayed Polestar release and development against a stub client. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` checked guide objective identities and retained all 6,593 IDs. See the [report](phases/24.md) for all commands.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 52 Lua files. A clean export reproduced the twenty-one-file, 228,585-byte `0.16.0-dev` ZIP.

[Phase 25](phases/25.md) added addon/PolestarCompletionist/Dashboard.lua, tests/{dashboard,dashboard_replay,fixtures/dashboard}.lua, docs/decisions/021-dashboard.md and docs/phases/25.md. Updated {Character,Choices,Ledger,QuestData}.lua and both TOCs in the addon, docs/runtime-manifest.json, tools/addon.py, tests/{quest_data,replay_spike,runtime_replay}.lua, tests/{test_addon,test_contract}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/dashboard.lua addon/PolestarCompletionist` and `lua5.1 tests/quest_data.lua addon/PolestarCompletionist` passed localized display, stale and missing evidence, search, cancellation, report projections and catalog guards.
- With `GIT_NO_LAZY_FETCH=1`, `python3 -B tests/verify_runtime.py ../scratch generated/phase05` traversed 775 and 825 pages under each TOC. Final pack scans measured 1,518–1,646 KiB of added Lua memory and up to 10.880 ms per callback. `python3 -B tests/verify_client.py ../scratch/WoW-Addons` and `python3 -B tests/verify_choices.py ../scratch/Polestar-0.5.1.zip` passed. `python3 -B tests/verify_spike.py ../scratch/polestar` advanced ordinary guides with the dashboard unopened on both pins.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 56 Lua files. A clean export reproduced the 22-file, 255,218-byte `0.17.0-dev` ZIP. See the [phase report](phases/25.md) for all commands and timing limits.

[Phase 26](phases/26.md) added addon/PolestarCompletionist/Settings.lua, tests/{settings,localization}.lua, docs/decisions/022-settings.md and docs/phases/26.md. Updated {Actions,Adapters,Character,Choices,City,Dashboard,Dungeons,Guide,Ledger,Materials,Planner,Recovery,Scheduler,Travel}.lua and both TOCs in the addon, docs/runtime-manifest.json, tools/addon.py, tests/{actions,dashboard,dungeons,guide,materials,recovery,travel}.lua, tests/{test_addon,test_contract}.py, README.md and docs/{STATUS,CAPABILITIES,LICENSING,REQUIREMENTS,integration}.md.

- `lua5.1 tests/settings.lua addon/PolestarCompletionist`, `lua5.1 tests/localization.lua addon/PolestarCompletionist` and `lua5.1 tests/dashboard.lua addon/PolestarCompletionist` passed on both manifests. Invalid input preserved valid settings. A settings reset kept completion and bank records.
- With `GIT_NO_LAZY_FETCH=1`, `python3 -B tests/verify_client.py ../scratch/WoW-Addons`, `python3 -B tests/verify_choices.py ../scratch/Polestar-0.5.1.zip` and `python3 -B tests/verify_spike.py ../scratch/polestar` passed. The [report](phases/26.md) lists the six additional pinned replays including `python3 -B tests/verify_runtime.py ../scratch generated/phase05`. Both manifests kept 6,593 IDs. The normal dashboard scan peaked at 61.171 ms in simulation.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 59 Lua files. The clean build matched the 23-file, 268,010-byte `0.18.0-dev` package.

[Phase 27](phases/27.md) added addon/PolestarCompletionist/Future.lua, tests/{future,future_replay}.lua, docs/decisions/023-future-materials.md and docs/phases/27.md. Updated {Choices,QuestData,Observations}.lua and both TOCs in the addon, docs/runtime-manifest.json, tools/addon.py, tests/{localization,runtime_replay}.lua, tests/{test_addon,test_contract,verify_client,verify_runtime}.py, README.md and docs/{CAPABILITIES,LICENSING,REQUIREMENTS,STATUS,integration}.md.

- `lua5.1 tests/future.lua addon/PolestarCompletionist` passed shared materials, credit, stale bank and profession change tests. `lua5.1 tests/localization.lua addon/PolestarCompletionist` checked 343 bilingual pairs.
- With `GIT_NO_LAZY_FETCH=1`, `python3 -B tests/verify_runtime.py ../scratch generated/phase05` checked both pinned reader paths and tooltip dispatch. `python3 -B tests/verify_acquisition.py ../scratch generated/phase05` checked 17,632 uses. Client, choice and guide replays passed. The [report](phases/27.md) lists commands and limitations.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 62 Lua files. The clean build matched the 24-file, 288,432-byte `0.19.0-dev` ZIP.

[Phase 28](phases/28.md) added addon/PolestarCompletionist/Diagnostics.lua, tests/diagnostics.lua, docs/decisions/024-diagnostics.md and docs/phases/28.md. Updated {Adapters,Character,Choices,Dashboard,Future,Planner,QuestData,Scheduler,Settings}.lua and both TOCs in the addon, docs/runtime-manifest.json, tools/addon.py, tests/{localization,runtime_replay}.lua, tests/{test_addon,test_contract,verify_client}.py, README.md and docs/{CAPABILITIES,LICENSING,REQUIREMENTS,STATUS,integration}.md.

- `lua5.1 tests/diagnostics.lua addon/PolestarCompletionist --sample` checked fault handling, local copy fallback, planner reasons, counters, reader isolation and bounded repair on both manifests. `lua5.1 tests/localization.lua addon/PolestarCompletionist` passed 364 bilingual pairs.
- With `GIT_NO_LAZY_FETCH=1`, `python3 -B tests/verify_client.py ../scratch/WoW-Addons` verified 64 character events and seven copy box methods. `python3 -B tests/verify_runtime.py ../scratch generated/phase05` checked both UI counters, disabled and restored both loaded readers and kept all 6,593 IDs. Choice, guide and planner replays passed. The [report](phases/28.md) lists all commands. Dashboard and material callbacks peaked at 69.109 and 65.984 ms in simulation.
- `python3 -B tools/addon.py check` passed 129 Python tests, packaged simulations, syntax and lint on 64 Lua files. The clean build matched the 25-file, 308,937-byte `0.20.0-dev` ZIP.

[Phase 29](phases/29.md) added tools/{simulator,simulate,sim_worlds}.lua, tests/simulator.lua, tests/{test_simulator,verify_simulator}.py, docs/simulation.tsv, docs/decisions/025-offline-simulator.md and docs/phases/29.md. Updated tools/addon.py, tests/test_contract.py, README.md and docs/{CAPABILITIES,LICENSING,REQUIREMENTS,STATUS}.md.

- `lua5.1 tests/simulator.lua addon/PolestarCompletionist` passed 30 paired input-order checks plus deadlock, resource, unknown and limit tests. `lua5.1 tools/simulate.lua | cmp - docs/simulation.tsv` matched all 18 default rows. `lua5.1 tools/simulate.lua --sweep` completed 600 runs. See the [report](phases/29.md) for trace and no-group commands.
- With `GIT_NO_LAZY_FETCH=1`, `python3 -B tests/verify_simulator.py ../scratch generated/phase05` checked three catalogs, 13 IDs, the 787 discrepancy and three Forge XP costs. Inventory and planner replays passed. The two examples reach level 3. No full-world or live result is implied.
- `python3 -B tools/addon.py check` passed 132 Python tests, packaged simulations, syntax and lint on 68 Lua files. Working and clean builds reproduced the unchanged 25-file, 308,937-byte Phase 28 addon ZIP, version `0.20.0-dev`.

[Phase 30](phases/30.md) added tools/{alliance.py,regional.lua,regional.py}, tests/{test_alliance,verify_alliance}.py, docs/alliance.tsv, docs/decisions/026-alliance.md and docs/phases/30.md. Updated tools/simulator.lua, tests/test_contract.py, README.md and docs/{CAPABILITIES,LICENSING,REQUIREMENTS,STATUS}.md.

- With `GIT_NO_LAZY_FETCH=1`, `python3 -B -m tools.alliance ../scratch generated/phase05 --out ../scratch/phase30-checked` produced 6,994 events. `python3 -B tests/verify_alliance.py ../scratch generated/phase05 ../scratch/phase30-checked` reproduced every output in reversed quest order and reconciled 6,677 outcomes. Seven class masks and five skills yielded 256 distinct delivered IDs.
- The earlier readiness, dungeon, objective, travel and simulator verifiers passed. The [report](phases/30.md) includes commands, assumptions, XP gaps, outcomes and hashes. The 600-run Phase 29 comparison reproduced exactly.
- `python3 -B tools/addon.py check` passed 138 Python tests, packaged simulations, syntax and lint on 69 Lua files. Clean and working builds reproduced the unchanged 25-file, 308,937-byte addon ZIP, version `0.20.0-dev`.

[Phase 31](phases/31.md) added tools/starts.py, tests/{test_starts,verify_starts}.py, docs/starts.tsv, docs/decisions/027-starts.md and docs/phases/31.md. Updated Travel.lua, Diagnostics.lua, both manifests, tools/{alliance.py,regional.py,regional.lua}, tests/{test_alliance,verify_alliance,test_contract,test_addon}.py, tests/{travel,diagnostics,runtime_replay}.lua, README and docs/{CAPABILITIES,LICENSING,REQUIREMENTS,STATUS}.md.

- With `GIT_NO_LAZY_FETCH=1`, `python3 -B -m tools.starts ../scratch generated/phase05 --out ../scratch/phase31-current` and a second run with `--reverse` in a separate directory produced identical summaries, 10,697 events and 12,092 outcomes. `python3 -B tests/verify_starts.py ../scratch generated/phase05 ../scratch/phase31-current` confirmed 448 distinct hand-ins, 56 introductions, ten alternate arrivals, four profession comparisons and 31 directed travel legs per start per manifest.
- Runtime, travel, simulator and Phase 30 source checks passed. The [report](phases/31.md) records commands, assumptions, outstanding IDs and hashes. `python3 -B tools/addon.py check` passed 144 Python tests, packaged simulations, syntax and lint across 69 Lua files. Clean and working ZIPs matched at 309,200 bytes, version `0.21.0-dev`.

Phase 32 can begin from the offline evidence. Keep [live checks](integration.md), server eligibility, real travel, progression, the live provider, full-world scenarios and [distribution rights](LICENSING.md) open. Stop after Phase 31.
