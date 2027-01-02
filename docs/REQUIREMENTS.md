# Requirements traceability

Source keys refer to AGENTS.md lines 3 (P), 5 (I), 7 (S) and 9 (W), and the supplied Phase 00 task, execution and gate (D). R identifies Phase 01 research deliverables, C identifies Phase 02 audit deliverables and A identifies Phase 03 scaffold deliverables. T identifies Phase 04 integration tests and their supporting implementation. Q identifies Phase 05 inventory deliverables at the pinned release. G identifies Phase 06 field decisions and provider review. M identifies Phase 07 logical contracts and validation. H covers the Phase 08 graph and choice checks under simulated conditions. L covers Phase 09 geography and offline navigation evidence. J covers offline item acquisition in Phase 10. K covers the Phase 11 instance inventory and simulated preparation checks. N covers the Phase 12 runtime reader, local index and benchmarks. B covers the Phase 13 scheduler under simulated event and timing conditions. V covers the Phase 14 character adapter under simulated client conditions. E covers the Phase 15 ledger with the pinned inventory and fixtures. F covers Phase 16 feasibility checks under simulated conditions. U covers Phase 17 area readiness under simulated conditions and the pinned geography replay. X covers Phase 18 dungeon decisions in simulations and source-checked traces. Y covers Phase 19 material plans with simulated player and market state and pinned item evidence. Z covers Phase 20 travel and city reviews under simulated conditions with pinned navigation and endpoint evidence. O covers the Phase 21 global planner in offline comparisons and the pinned inventory replay. AA covers Phase 22 local objectives in simulations, pinned source checks and directed exit replays. AB covers Phase 23 recovery scenarios and manual guidance under simulated conditions with pinned quest and client references. AC covers Phase 24 playback in simulations and both pinned engines with a live checklist. AD covers the Phase 25 dashboard with simulated frames, pinned inventories and guide engines. AE covers Phase 26 preferences and bilingual behavior under simulated conditions. AF covers Phase 27 material forecasts in simulations and pinned release replays. AG covers Phase 28 diagnostics, failure injection, recovery and local export in simulations and pinned replays. AH covers Phase 29 offline progression, policy comparisons and stop conditions for two small starting areas. AI covers Phase 30 Alliance regional acceptance against pinned quest records and simulated character events. AJ covers Phase 31 starting characters, professions and travel under simulated conditions with pinned evidence. AK covers Phase 32 worldwide accounting, including unresolved IDs and simulated loss warnings. AL covers Phase 33 offline performance, cancellation and memory bounds. AM records the Phase 34 handoff. AN tracks Phase 35 integration and its separate live gate. AO covers the Phase 36 identity and upgrade. AP covers the Phase 37 offline policy boundary and presentation design. AQ covers Phase 37A development checks only. AR tracks Phase 37B safety, offline measurements and the separate installed-client decision. AS covers Phase 37C package review and release decisions. EX tracks the extension contract for both modes. Existing Completionist requirements remain in effect. Research verification covers evidence at pinned revisions only. It leaves product requirements and live validation open. IDs remain stable. PLANNED means a future check, UNKNOWN means missing evidence, VERIFIED applies only to the stated deliverable. See [capabilities](CAPABILITIES.md) for evidence and dependencies.

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| P01 | Standalone WoW Forever companion for Polestar, level 1 through endgame | Install beside unmodified Polestar and exercise fresh, midlevel and capped characters | PLANNED |
| P02 | Both factions and all supported race/class pairs | Enumerate valid pairs from pinned build and require a passing eligibility fixture for each | PLANNED |
| P03 | In Completionist, maximize completion without XP ranking or filtering | Compare two safe routes and require the one preserving more completions despite lower XP | PLANNED |
| P04 | Account for every quest ID without silent omissions | Reconcile source ID union against output including unresolved IDs and report any set difference | PLANNED |
| P05 | Separate current eligibility from lifetime potential | Replay unmet level and prerequisite then satisfy them and verify only current eligibility changes | PLANNED |
| P06 | Preserve exclusive alternatives and player choices | Commit either branch in fixtures and show its excluded sibling with a reason | PLANNED |
| P07 | Distinguish repeatable, missed, unavailable and unknown | Exercise reset, permanent loss, disabled content and missing data independently and check labels | PLANNED |
| P08 | Include grey, hidden, class, racial and profession quests | Require an accounted entry for a verified fixture of each type even outside the quest log | PLANNED |
| P09 | Include dungeon, raid, reputation, PvP and seasonal quests | Replay each category with gates open and closed and retain the IDs in both views | PLANNED |
| P10 | Prevent irreversible loss before travel optimization | Offer a shorter lockout route and require a warning and safe alternative before commitment | PLANNED |
| P11 | Prepare areas and instances and combine objectives | Simulate entry with missing pickups and shared targets and verify a single grouped checklist before entry | PLANNED |
| P12 | Anticipate cross-zone chains and returns | Replay A to B to A and require the later visit to survive replanning | PLANNED |
| P13 | Consider inventory, bank, vendors, auction house and trading | Vary each source independently and check deficits without double counting or assuming unseen stock | PLANNED |
| P14 | Consider gathering and crafting while preserving professions | Test skilled and unskilled profiles and reject forced profession replacement | PLANNED |
| P15 | Never automate protected actions | Inspect event paths and observe combat and out-of-combat runs for zero protected actions initiated by the addon | PLANNED |
| I01 | Reuse before extending or implementing, prioritize Polestar for integration, quests and navigation | Compare each proposed module against pinned public interfaces and require a recorded gap for new logic | PLANNED |
| I02 | Native APIs govern observable live state | Inject conflict with cached completion and require current client evidence to win | PLANNED |
| I03 | Prefer supported calls, isolate unavoidable internals behind versioned adapters, never edit core | Diff upstream tree and test missing and incompatible versions for explicit degraded behavior | PLANNED |
| I04 | Atraeau only for development, QuestieDB optional and licensed | Inspect dependency list and boot without both, require rights and utility evidence before optional use | PLANNED |
| I05 | ForeverDB only for individual fields after alternatives fail | Review the [prior gap record](phases/06.md) and reject any import outside the reviewed scope or without justification and approval | VERIFIED |
| I06 | No unauthorized paid calls, subscriptions or redistribution, avoid unnecessary database copies | Audit cost approvals, licenses and field inventory against each packaged asset and build operation | PLANNED |
| I07 | No runtime HTTP, secrets, external apps or paid dependencies | Inspect package and run offline with only supported client addons and no credentials | PLANNED |
| I08 | Select offline tools after audit with no preset TypeScript, SQLite or Rust requirement | Review [decision 002](decisions/002-scaffold.md) for alternatives, evidence and justified prerequisites | VERIFIED |
| I09 | CurseForge-ready standalone packaging | Inspect local ZIP root, TOC, dependencies and fresh install without uploading | PLANNED |
| I10 | enUS and deDE with numeric identifiers | Switch locales and compare ID sets and translations, reject name-based joins | PLANNED |
| I11 | Low overhead through event-driven incremental planning | Replay idle time and a single quest change and measure zero idle rebuilds and localized invalidation | PLANNED |
| I12 | Bound caches and frame work | Record numeric budgets before testing, stress event bursts and compare peak cache and frame cost to limits | PLANNED |
| S01 | Pin Polestar repo and site and validate integration | Recheck source hashes, license, documented signatures and installed API version against a target build | PLANNED |
| S02 | Pin Atraeau repository, docs and JSON and check Warcraft Wiki against client | Compare signatures, rights and build capture with reference versions and flag conflicts | UNKNOWN |
| S03 | Inspect Magic Magnat and Every Quest for reuse | Compare versioned sources, licenses and planner behavior in [Magic Magnat](research/magic-magnat.md) and [Every Quest](research/every-quest.md) | VERIFIED |
| S04 | Verify BigWigs packager suitability | Check script revision and terms and inspect an upload-disabled local archive for target support | PLANNED |
| S05 | Treat links as leads and conditionally verify ForeverDB | Check the [documented field semantics, versions, provenance and terms](research/gaps.md) against the recorded gap and retain blocks without evidence | VERIFIED |
| W01 | Read contract, status, decisions and relevant tests first and preserve edits | Compare preflight inventory and git diff against phase scope and record missing inputs | PLANNED |
| W02 | Classify capabilities and retain paths, revisions, signatures and data provenance | Trace each capability and imported field to a source and flag missing evidence | PLANNED |
| W03 | Limit scope and run applicable tests and lint | Compare changed paths with phase plan and replay recorded checks | PLANNED |
| W04 | Update status, phase report and traceability with commands, results, changes, limitations and next phase | Cross-check both records against actual output and affected IDs | PLANNED |
| W05 | Separate mock and live evidence, report blockers honestly and continue independent work | Remove a required capture and check gate stays open while unrelated checks still run | PLANNED |
| W06 | No publishing, spending, credential exposure or commits without authorization, scope authorized commits | Review redacted logs, permissions, history and release actions for scope and explicit approval | PLANNED |
| W07 | Reproducible fixtures, deterministic ties, explicit unknowns and regression tests | Shuffle equal-cost inputs and replay missing fields twice, compare stable results with saved expectations | PLANNED |
| D01 | Preserve existing files and install permanent AGENTS.md | Compare bytes with original template and uploaded permanent section | VERIFIED |
| D02 | Create status, scope, non-goals, glossary and acceptance gates | Inspect STATUS.md headings and gate evidence for documentation-only scope | VERIFIED |
| D03 | Create decision and phase templates | Check both forms include affected IDs, evidence, uncertainty and next action | VERIFIED |
| D04 | Inspect upstream and local work, update capability matrix | Review pinned references, local inventory and dispositions in CAPABILITIES.md | VERIFIED |
| D05 | Plan minimal work with assumptions, dependencies, interfaces and failure behavior | Review phase report plan and status handoff rules against actual files | VERIFIED |
| D06 | Add positive, negative, unknown and regression checks, use only verified quest IDs | Run documentation suite and inspect fixtures for absence of game IDs | VERIFIED |
| D07 | Run checks and record exact results and changed paths | Replay STATUS.md commands and compare phase report and working tree | VERIFIED |
| D08 | Give every requirement an ID and future verification method | Review source clauses against rows and test for missing IDs, duplicate IDs and empty methods | VERIFIED |
| D09 | Stop after Phase 00, report evidence, blockers and readiness, no production code | Inspect untracked files and history and verify report contains handoff decision | VERIFIED |
| R01 | Establish immutable source, license and compatibility evidence | Recheck the [matrix](CAPABILITIES.md), compare seven packaged modules against the release tag and rerun both revision probes | VERIFIED |
| R02 | Inspect actual Free Mode, QuestDB, Codex and Forge | Trace [load and filtering rules](research/quest-data.md), reconcile shipped names and records and reproduce differing prerequisite groups | VERIFIED |
| R03 | Classify RegisterPack, RegisterGuide, Guides, API.ReplaceSteps, Pins.OnWorldClick and Engine | Compare [six candidates](research/polestar-api.md) to documented surfaces and definitions and replay registration and busy refusal | VERIFIED |
| R04 | Audit navigation, scheduler and UI | Inspect [journey ownership, event dispatch and window redraws](research/polestar-api.md) and identify fallback for unsupported calls | VERIFIED |
| R05 | Audit character, quest, loss and auction behavior | Cross-check [client signatures](research/character-auction.md) against the export and inspect stock, warning and listing failure paths | VERIFIED |
| R06 | Evaluate Magic Magnat, Every Quest and QuestieDB | Recheck tag, exclusions, contract differences and rights against the [pinned comparisons](CAPABILITIES.md) | VERIFIED |
| R07 | Recommend minimal architecture and stop at research | Review [decision 001](decisions/001-integration.md) against classified capabilities and confirm a docs and tests only diff | VERIFIED |
| C01 | Reconcile the API export, Lua declarations and luacheck globals | Verify pinned file digests, declaration order, namespaces and lint names with tests/verify_client.py | VERIFIED |
| C02 | Audit export, compatibility checks, scaffolding, build, deployment and examples | Trace the [tooling paths](research/forever-tooling.md) and separate interface evidence from unresolved product, loader and Lua behavior | VERIFIED |
| C03 | Version the selected API and event matrix | Regenerate the [matrix](research/forever-api.md) and match 95 paths and 50 events across 16 topics to probe targets | VERIFIED |
| C04 | Identify safe reuse and unknowns across player state, travel and runtime APIs | Compare [documented calls and Polestar readers](research/forever-behavior.md) and specify missing live observations per area | VERIFIED |
| C05 | Supply an opt-in compatibility probe | Load each TOC in tests/client_probe.lua and exercise startup, drift, missing calls, guarded values, counters, snapshots and clearing | VERIFIED |
| C06 | Separate mock evidence from live results and stop at audit | Check the [capture protocol](probe.md), [phase report](phases/02.md) and unknown S02 state before handoff | VERIFIED |
| A01 | Choose minimal development tools from existing evidence | Compare Forge, Atraeau, BigWigs and existing tools in [decision 002](decisions/002-scaffold.md) and run offline without an upstream checkout | VERIFIED |
| A02 | Create an independently loadable Lua scaffold and adapter boundary | Load both packaged TOCs with and without Polestar and check version drift, missing members, enUS/deDE, fallback and no host calls | VERIFIED |
| A03 | Define normalized evidence and generated supplemental indexes | Trace conflicting and dangling references through the [model and manifest](decisions/002-scaffold.md) and check the pinned fixtures | VERIFIED |
| A04 | Define ledger, planner, scheduler and UI contracts | Inspect [data flow](decisions/002-scaffold.md) for revision handling, queue overflow, choice warnings, deterministic ordering and failure behavior | VERIFIED |
| A05 | Use one deterministic package and local deployment workflow | Rebuild after metadata changes, compare ZIP and installed bytes and confirm rejection of overwrites, unsafe TOCs and links | VERIFIED |
| A06 | Set up lint and reproducible offline tests | Run the [local check](../README.md) for all Lua files, positive, negative, unknown and regression cases from a clean tree | VERIFIED |
| A07 | Configure CI to run the local gate | Validate the read-only pull request and main workflow with actionlint and execute its check command locally | VERIFIED |
| A08 | Review licenses, restrict secrets and stop after the scaffold | Compare [license inventory](LICENSING.md) with ZIP entries and test exclusion of private paths and unreviewed content | VERIFIED |
| T01 | Guard both load orders and missing or incompatible interfaces | Run packaged TOCs with early and late hosts, absent login, mismatched builds and independently mismatched guide and navigation versions | VERIFIED |
| T02 | Publish one optional manual guide via public APIs | Replay both pins and reject wrong IDs, registration failure, repeated opens and attempted use without a known return guide | VERIFIED |
| T03 | Preserve player progress across replacement | Check one manual task in both real engines under stubs, replace steps, compare live step, title and tick, and exercise refusal and bounded busy retry | VERIFIED |
| T04 | Exercise navigation without displacing other targets | Verify estimates, fractions, ownership, cancellation and invalid or busy results against the replay and negative fixtures | VERIFIED |
| T05 | Return to a normal guide and coexist with Free Mode | Compare original progress on return, reopen the spike and confirm the Free tab, guide and exclusion survive refused commands on both pins | VERIFIED |
| T06 | Separate evidence from live testing before planner work | Review the [offline scope](phases/04.md) and [live checklist](integration.md) with S02 still open | VERIFIED |
| Q01 | Enumerate actual Polestar and Forge records and accessors | Check [catalog paths, signatures, schemas and builds](research/inventory.md) and verify all publication table digests and row counts | VERIFIED |
| Q02 | Reconcile every identified quest ID, including removals and unknowns | Independently compare sorted output against packaged catalogs, Forge, corrections, new IDs, sightings and dangling references using tests/verify_inventory.py | VERIFIED |
| Q03 | Compare starter, ender, objective and entity semantics | Check signs, entity namespaces, missing counts, event indexes, typed links and source-specific missing targets in the [coverage report](inventory-coverage.json) | VERIFIED |
| Q04 | Preserve requirement, flag and availability distinctions | Compare masks, ALL and ANY sets, active parents, breadcrumbs, repeatability, reputation, search exclusions and explicit unknown server status | VERIFIED |
| Q05 | Audit coordinates and dungeon associations | Reconcile world projections, cluster frames, outliers, marks, page duplicates, gear flags and separate chain and attunement links | VERIFIED |
| Q06 | Produce a reproducible machine-readable master ledger and coverage report with no silent loss | Regenerate both JSONL hashes, reconcile input counts, run negative and unknown fixtures and check [scope and gaps](phases/05.md) | VERIFIED |
| G01 | Decide each inventoried field and proposed fallback | Match the [register](research/gaps.md) against quest, objective, evidence and gap keys. Reject missing, duplicate and unclassified fields | VERIFIED |
| G02 | Quantify residual gaps without dropping IDs | Replay pinned ledgers, confirm all-source absence and distinguish local join failures from global gaps | VERIFIED |
| G03 | Protect unknown and disputed facts | Keep corrections separate and test overlaps, conflict examples, session scope and unknown server state | VERIFIED |
| G04 | Limit the provider comparison to an exhausted field | Verify the four residual sightings, document failed alternatives and compare build and provenance with the published quest contract | VERIFIED |
| G05 | Check cost, redistribution and importer justification | Review [terms and notices](LICENSING.md), calculate actual and hypothetical requests and reject every unapproved provider action | VERIFIED |
| G06 | Retain service-independent operation | Inspect the packaged files, compare ZIP bytes and run both TOCs under offline fixtures without a provider | VERIFIED |
| M01 | Provide typed offline records and a deterministic schema | Retain the [original manifest](model-v1.json), regenerate the [current manifest](model-v2.json) byte for byte and reject unknown fields and malformed values | VERIFIED |
| M02 | Reference existing Polestar identities without copying a database | Check nested references against typed catalogs. Reject undeclared IDs and retain declared unresolved references in the [replay](phases/07.md) | VERIFIED |
| M03 | Trace every supplemental field to evidence | Require source, revision, explicit build state, schema, rights, field locator, transformation, basis and confidence. Reject missing metadata and unscoped observations | VERIFIED |
| M04 | Distinguish observed sequence from mandatory prerequisites | Reject order evidence on gates and preserve group identity, ANY, ALL, active predicates, exclusions and breadcrumbs separately | VERIFIED |
| M05 | Validate map references, units and travel estimates | Check finite fractions, normalized percentages, map and frame mismatches, missing cost and measured zero | VERIFIED |
| M06 | Preserve conflicting values, corrections and explicit unknowns | Permute inputs and check canonical results. Require exact correction originals and review the [pinned conflicts](decisions/003-logical-model.md) without promoting any proposal | VERIFIED |
| H01 | Evaluate typed prerequisite groups | Test AND, numbered OR groups, separate NOT predicates, held parents, completion proxies and order-only evidence. Reject invalid facts and keep unknown alternatives visible | VERIFIED |
| H02 | Model character, world and seasonal gates | Exercise masks, side, level bounds, skill rank, reputation standing and points, spells, world flags, holidays and absent observations in [offline tests](../tests/test_graph.py) | VERIFIED |
| H03 | Detect invalid positive cycles | Distinguish structural deadlocks from mutual exclusions, satisfiable alternatives and blocked descendants. Check long chains without recursion | VERIFIED |
| H04 | Propagate changes across zones | Verify the reverse index for 27 → 28 across maps 1412 and 1450. Check changed statuses in both directions and ensure no automatic completion | VERIFIED |
| H05 | Preview missed opportunities and distinguish resets | Exercise both choices, one-way closures, downstream alternatives, breadcrumbs and active windows. Require confirmed evidence for permanent loss. Keep unknown reset windows explicit | VERIFIED |
| H06 | Show choices to the player on request | Run both packaged TOCs in English and German. Compare warnings with pinned Codex records and test unavailable, incompatible, malformed and unready data with no forced loads | VERIFIED |
| H07 | Preserve pinned relationships and unknowns | [Replay](phases/08.md) all 6,593 IDs and count every primary-source relationship by predicate. Preserve disputes, unlocated members and incomplete coverage | VERIFIED |
| L01 | Normalize Polestar map and height evidence | Check percentages, fractions, world-frame axes, blank and explicit frame codes, alternate spawn heights, map zero and quarantine of an actual outlier | VERIFIED |
| L02 | Identify named places and separate indoor contexts | Verify region, zone, hub, cave, mine, farm, floor, camp and wing membership from reviewed records. Reject exterior spawns as wing coordinates | VERIFIED |
| L03 | Index tasks by area and typed actor | Count all source objectives. Test pickup, turn-in, talk, kill, drop, object loot, direct interaction and quest gates. Exclude vendors from drops | VERIFIED |
| L04 | Support alternative places and reviewed corrections | Preserve the nine Mining Tools spots and 319 place records. Keep faction, source, ordered search paths, missing targets and competing assignments separate | VERIFIED |
| L05 | Validate Fargodeep and Jasperlode access | [Replay](phases/09.md) the two guide mouths to height-bearing goals using the release mesh. Compare endpoints, reject shifted departures and retain unknowns | VERIFIED |
| L06 | Provide repeatable cluster inspection | Compare [generated output](cluster-inspection.md) byte for byte, exercise actor and quest lookups, and check ordering across hash seeds without changing the addon | VERIFIED |
| J01 | Look up alternative sources by numeric item ID | [Replay](phases/10.md) Codex, QuestDB, Forge, guide and quest evidence. Retain all rates, missing records, seller conflicts and collection gates | VERIFIED |
| J02 | Separate carried stock, bank and external offers | Test coherent inclusive totals, a closed bank, partial or stale results and zero stock. Count only confirmed owned units toward a deficit | VERIFIED |
| J03 | Check ordinary auction and trade restrictions | Vary item class, binding, offered copy and exchange permissions independently. Keep quest-only and bound items out of trade while retaining owned stock | VERIFIED |
| J04 | Preserve seller and reward conditions | Exercise prices, lot size, currency, faction, reputation, explicit completion gates, fixed quantities and choices. Require uncertainty for missing terms | VERIFIED |
| J05 | Retain profession-independent alternatives | Test rank, known recipe and synthetic specialization gates. Verify [gathering, skinning, fishing, crafting and disenchanting](../tests/verify_acquisition.py) alongside independent vendors and rewards | VERIFIED |
| J06 | Track consumption and uncertain use | Compare craft inputs and per-event reagents with unconfirmed objective consumption. Keep inferred disenchant bands and unknown sources visible. Repeat deterministic offline lookups | VERIFIED |
| K01 | Account for the pinned instance inventory | [Replay](phases/11.md) all 35 journal keys, 49 door records and nine wing labels. Keep two additional raids and off-page quest IDs visible | VERIFIED |
| K02 | Distinguish bosses, trash candidates and objects | Compare roster, encounter, actor and quest roles, including the 16 additional boss flags. Separate evidence for kills and potential item sources | VERIFIED |
| K03 | Retain preparation and quest constraints | Inspect interior endpoints, external dependencies, entrance history, item starts, closed breadcrumbs and class, faction and skill restrictions on verified IDs | VERIFIED |
| K04 | Model access and saved state offline | Reconcile 21 access rules. Test personal and party keys, alternative goals, removal, missing or expired observations, difficulty and map mismatches | VERIFIED |
| K05 | Distinguish conditional re-entry from potential shared visits | Verify interior witnesses on both sides of an exterior stop, 11 paths and 78 handoffs. Reject ambiguous sources and avoid inferred reset counts | VERIFIED |
| K06 | Audit Deadmines and the Stockade against Forever evidence | [Compare](instance-audit.md) both guide subsets to all 16 page rows. Check Duskwood, Stormwind, pre-portal work, missed pickups and shared kills | VERIFIED |
| N01 | Reuse QuestDB for bounded demand reads | Replay all 6,197 primary IDs against four independently decoded dependency fields. Verify unknowns for the other 396 IDs and rejection of incompatible readers | VERIFIED |
| N02 | Respect load state and ownership | Exercise both packaged TOCs with [actual pinned modules](phases/12.md) and simulated client calls. Check partial load, disabled settings, combat retry, one host load, no eager decodes and no shared mutations | VERIFIED |
| N03 | Compile only missing dependency facts | Match 78 extra links over 57 keys, preserve predicate and unresolved membership, omit 4,254 shared links and reject missing or malformed inputs | VERIFIED |
| N04 | Version and gate source data | Reproduce the [manifest](runtime-manifest.json) with reference build, independent data stamps, schemas, revisions and digests. Reject changed reader hashes and unauthorized distribution flags | VERIFIED |
| N05 | Evaluate array, compact and cache strategies | Compare all keys in both layouts with zero and eight slots. Check collision replacement and negative hits. Record repeated and rotating lookup costs and retained Lua heap | VERIFIED |
| N06 | Demonstrate deterministic development packaging | Compare two seeds, a clean export and the source build. Record ZIP size and digest, verify the seven-file allowlist and keep both supplemental artifacts outside the package | VERIFIED |
| B01 | Coalesce events and avoid scans | [Send 20,000 simulated events](../tests/scheduler_bursts.lua) per TOC. Expect one wake, four ordered quest IDs and no catalog or completion scans on movement or kills | VERIFIED |
| B02 | Retain dirty work within a fixed bound | Hold 128 IDs. At 129 or an unreadable ID require explicit reconciliation. Replay a cross-frame burst and finish with the union when it settles | VERIFIED |
| B03 | Cancel and publish only complete current plans | [Interrupt the final step](../tests/scheduler.lua), replace work, invoke detached handlers and reject stale tokens. Keep the prior result stale until the current draft succeeds | VERIFIED |
| B04 | Defer planning in combat and sleep when idle | Pause, queue and resume under simulated combat. Exercise missing and restricted observations, failed frame registration, teardown and reuse under both manifests | VERIFIED |
| B05 | Verify timing inputs and slice limits | [Check client declarations](../tests/verify_client.py) against the reference export. Exercise 0.75 ms yield, frozen clock with 64-step cap, clock reversal and invalid samples in mocks | VERIFIED |
| B06 | Measure the initial 0.5–1 ms target offline | [Report](phases/13.md) median, p95, maximum and overruns for whole simulated updates with one and eight guarded reads per step. Keep live timing open | VERIFIED |
| V01 | Attribute observations to the active character | [Exercise](../tests/character.lua) levels 1, 31 and 60 across both factions, numeric class and race IDs, money, level changes and unreadable identity or clock. Reject build drift | VERIFIED |
| V02 | Keep quest observations distinct | Compare account flags, native completion, observed turn-ins, log headers, hidden rows, separate caps, readiness and objective conflicts. Replay positive public Polestar flags under both upstream stubs | VERIFIED |
| V03 | Observe professions, recipes and standing | Switch skill lines and invalidate old ranks and recipes. Separate spellbook evidence, profession eligibility and recipe hints. Preserve negative standing and account scope | VERIFIED |
| V04 | Separate carried quantities and bank samples | Verify a locked stack, zero, an inaccessible slot, a transfer, invalid totals and closed bank after relog. Subtract carried stock once and label historical counts | VERIFIED |
| V05 | Read movement and group context | Compare UI fractions to world coordinates, reject a zero pair, separate taxi discovery from flight state and recheck party or raid facts after roster changes | VERIFIED |
| V06 | Bound lockout evidence | Require an instance update and explicit map, encounter and difficulty to read boss flags. Separate save ID from instance ID and expire after events or timeout | VERIFIED |
| V07 | Keep character storage isolated | Check migration, repeated load, logout, another GUID, missing identity, a newer schema and malformed records. Preserve rejected roots and limit bank samples to 128 IDs | VERIFIED |
| V08 | Limit work and reject stale results | [Replay](phases/14.md) 6,197 simulated completion IDs in 97 pages per TOC. Check single-ID changes, overflow, interrupted reads, combat deferral, missing registrations and no history scans on movement | VERIFIED |
| E01 | Account for the pinned ID union | [Replay both TOCs](phases/15.md) and reconcile 6,197 primary and 396 unresolved IDs with observations, reasons and unique counts. Reject duplicate inventory IDs | VERIFIED |
| E02 | Separate current and lifetime outcomes | [Replay](../tests/ledger.lua) low level and missing prerequisites, then satisfy each. Preserve potential while changing current eligibility. Retain grey quests and high race bits | VERIFIED |
| E03 | Distinguish choice, temporary blocks and loss | Exercise both sides of a mutual choice, one-way blocks, active windows and confirmed permanent closure. Refuse a missed verdict from incomplete or disputed evidence | VERIFIED |
| E04 | Separate repetition and disablement | Test closed, open and unknown windows, active repeats, session flags and explicit server rules. Retain historical credit once per ID | VERIFIED |
| E05 | Preserve credit through profession changes | Vary skill and spell gates, re-read after rank loss and relog, and isolate owners. Reject account-only credit. No profession change operation is present | VERIFIED |
| E06 | Define denominator and zone attribution | Reproduce the [coverage table](ledger-coverage.md). Check log map precedence, one fallback, conflicts and unassigned IDs. Keep uncertain goals and repeatables separate | VERIFIED |
| E07 | Validate incremental maintenance | Compare quest, skill and history deltas against three complete rebuilds per manifest. Test replacement, zone transfer and dependency removal | VERIFIED |
| E08 | Explain all eleven statuses | Assert reason codes and lifetime explanations in [packaged tests](../tests/ledger.lua). Check English and German queries, visible offers, stale evidence and unknowns | VERIFIED |
| F01 | Model all 13 action kinds | Exercise [each schema](decisions/012-actions.md) under both TOCs. Check typed identifiers, coordinates, positive quantities, costs and possible effects. Reject unexpected fields | VERIFIED |
| F02 | Require acceptance before quest credit | [Test](../tests/actions.lua) kill, loot, interact and use-item attempts against absent, different, failed, finished and active quest evidence. A proposed pickup changes no state | VERIFIED |
| F03 | Validate quest transitions and log slots | Reject a full log at either verified cap, uncertain counts, stale eligibility, loss and unready hand-ins. A proposed turn-in frees no actual slot | VERIFIED |
| F04 | Validate supply and inventory | Compare compatible stack room, slot demand, carried items, recipe and skill. Block shortages and leave missing terms unknown. Keep profession and bank state unchanged | VERIFIED |
| F05 | Preserve costs and uncertainty | Check whole copper, stock, time limits, missing estimates, group size and travel state. Keep effects unconfirmed even on success | VERIFIED |
| F06 | Validate before publication | Exercise the [scheduler gate](phases/16.md) with blocked actions, stale observations, a newer generation, unknown evidence and recovery. No partial or obsolete replacement | VERIFIED |
| F07 | Enforce advisory boundaries | Reject executable fields, unsupported verbs and speculative lists. Verify isolated copies, zero protected calls in the fixture and no new player command | VERIFIED |
| U01 | Account for area work by quest and slot | [Replay](../tests/verify_readiness.py) the pinned geographic index under both manifests. Preserve 111 keys, empty groups and conflicting readings. Exclude incidental drops from assigned work | VERIFIED |
| U02 | Separate five readiness states | Use observed quest and objective state, match and access evidence. [Fixtures](../tests/readiness.lua) separate prepared, nearby, external, later and uncertain work plus finished rows | VERIFIED |
| U03 | Compare joint preparation and return | Count each pickup and marginal return once. Exercise equal, cheaper, missing and incompatible costs, slot shortage and input permutations | VERIFIED |
| U04 | Bound preparation and preserve commitment | Test the same deadline across repeated reviews, exact cutoff, clock rollback, explicit entry, departure and a fresh visit | VERIFIED |
| U05 | Explain return conditions | [Replay Jasperlode](phases/17.md) after commitment. Follow quest 62 completion, quest 76 acceptance and a later visit. Keep level-six work separate from a level-four scout | VERIFIED |
| U06 | Withhold stale and ambiguous work | Change the log or visit while pricing. Reject stale, disputed, incomplete and multi-alternative unlock evidence and tolerate missing providers | VERIFIED |
| U07 | Consolidate feasible mine work | [Replay Fargodeep](phases/17.md) with two active objectives and three pickups. Require observed acceptance, retain a location uncertainty and avoid duplicate quest slots | VERIFIED |
| X01 | Account for the selected dungeon quests | Compare the [Lua fixtures](../tests/dungeons.lua) with all 16 journal quests in the two [pinned instances](../tests/verify_dungeons.py). Separate 59 other linked IDs from assigned work | VERIFIED |
| X02 | Prepare external and character-specific work | Check Alliance and Horde Paladin objectives, a class mismatch, Blacksmithing and Mining thresholds. Count distinct pickups and reserve conditional slots without borrowing a hand-in | VERIFIED |
| X03 | Check keys and attunements | Test personal and shared keys, optional versus selected door, current possession, acceptance, alternative goals and historical opening flags independently | VERIFIED |
| X04 | Order work and explain returns | Exercise the Uldaman handoff, the Blackrock Depths exterior stop, Stratholme wing preference and the optional Deadmines target. Keep a required re-entry distinct from a reset | VERIFIED |
| X05 | Handle groups and lockouts | Reject missing groups, unsafe entry, incompatible saves, changed difficulty or character observations, expired saves and absent encounter evidence. Preserve explicit false observations | VERIFIED |
| X06 | Respect deferral and partial entry | [Stockade trace](phases/18.md) warns about 377 in Duskwood, follows 373 to 389 and 391, rechecks 378 after 303 and combines eight slots after observed acceptance. A held prerequisite stays held | VERIFIED |
| X07 | Explain Deadmines preparation | [Replay both manifests](phases/18.md) with exterior tasks, later class access, the 2041 risk, quest 166 and starter 373 on encounter 2747. Keep unresolved placements visible and avoid duplicate starter runs | VERIFIED |
| Y01 | Keep demand tied to verified item slots | [Replay the acquisition sources](phases/19.md) for seven objective slots and two explicit spends. Reject the NPC 2318 collision and repeated claims | VERIFIED |
| Y02 | Preserve current professions | Check zero, missing, insufficient and sufficient Skinning ranks and an unknown or unlearned recipe in [both manifests](../tests/materials.lua) | VERIFIED |
| Y03 | Check vendor stock and whole lots | Vary quantity, stock evidence, price currency and completeness. Exercise a mixed purchase and gather plan plus a whole-stack buyout | VERIFIED |
| Y04 | Separate exchange evidence from estimates | Invalidate quotes on close and result changes. Withhold partial, expired and estimated listings. Reject bound copies and require direct trade evidence | VERIFIED |
| Y05 | Reserve shared stock exactly once | Combine two quest claims with current carried and bank quantities. Close the bank and withhold the plan. Sum distinct spends on one quest | VERIFIED |
| Y06 | Expand recursive recipes and protect capacity | [Reserve leather and scraps](decisions/015-materials.md), test one missing input, a circular recipe, compatible stack space and a shared slot limit | VERIFIED |
| Y07 | Compare safe complete plans within budget | Vary cash, time preference, shared travel, overlap and uncertainty. Check stable ties, changed observations and capped searches with and without a solution | VERIFIED |
| Z01 | Reuse Polestar navigation without changing the guide | [Replay both pins](phases/20.md) and verify a city estimate through Nav API v1 with the same guide progress and inactive target | VERIFIED |
| Z02 | Require usable flight paths and mounts | [Test both manifests](../tests/travel.lua) with each node undiscovered, an absent destination, an available mount and an unusable one | VERIFIED |
| Z03 | Check personal returns | Vary the bind, carried stone, cooldown, timer, class, known spell, readiness and unreserved reagent count. Refuse a second cast in one alternative | VERIFIED |
| Z04 | Check transport and hostility | [Verify the source links](../tests/verify_travel.py) and exercise boat and tram waits, a race-restricted portal, hostile intermediate travel and opposite faction | VERIFIED |
| Z05 | Compare affordable routes and retain unknowns | Vary fares, money, budget, preference and deadline. Reject broken connections, missing prices, stale snapshots and unconfirmed Polestar timings | VERIFIED |
| Z06 | Combine errands on one city visit | Group nine tasks at five stops with one fare. Separate optional training and withhold work for an unlearned profession. Check an idle training-only request | VERIFIED |
| Z07 | Recheck Stormwind handoffs | [Follow 373 through 392](phases/20.md) with the observed ledger and delivery gates. Recheck log space and loss evidence. Verify six quests and three city actors against pinned data | VERIFIED |
| O01 | Account for the entire scoped inventory | Compare all 6,593 [planner explanations](../tests/ledger_replay.lua) to the existing ledger, retain unresolved IDs and refuse partial coverage | VERIFIED |
| O02 | Protect quest opportunities | Exercise one-way closures, mutual choices, held parents, character exclusions and missing safety evidence in [both manifests](../tests/planner.lua) | VERIFIED |
| O03 | Bound work and prevent starvation | Admit at most 16 ordinary candidates and one overdue goal. Serve eight continuously safe goals within 12 acknowledgements even when only two fit the area cut | VERIFIED |
| O04 | Price work and preview unlocks | Vary each of five expected costs, level and XP. Check conditional successors, unknown quotes and the explanation for changing order in [the planner tests](../tests/planner.lua) | VERIFIED |
| O05 | Replan incrementally | Refresh 298 and 301 after a flag changes. Reject stale, overlapping partial and superseded results and acknowledgements from another index | VERIFIED |
| O06 | Compare routes without dropping work | Verify [source facts](../tests/verify_planner.py) and compare [two heuristics](../tests/planner_compare.lua) from four starts. Require eight unique completions in each run, identical reverse-input decisions and no unsafe pickup | VERIFIED |
| O07 | Check incremental ordering at scale | Match a [linear reference](../tests/planner_stress.lua) over 131 reviews with 6,593 real IDs and simulated independent tasks. Record candidate, time and memory measurements in the [report](phases/21.md) | VERIFIED |
| AA01 | Preserve all local objective types | Check eight quest slots and ten [fixture rows](../tests/verify_objectives.py) against three catalogs. Combine kill, drop, object, exploration and interaction work in [packaged tests](../tests/objectives.lua) | VERIFIED |
| AA02 | Combine overlapping attempts only with evidence | Compare shared and separate opportunities on NPC 476. Count each slot once per camp. Withhold an unknown sharing rule or target | VERIFIED |
| AA03 | Account for uncertain loot | Verify five rate disagreements. Run seeded trials, recheck after an unlikely dry streak and derive every count from observations | VERIFIED |
| AA04 | Compare camp alternatives | Change difficulty, remaining supply, respawn delay, chance and travel separately. Require stable ordering even when inputs are reversed | VERIFIED |
| AA05 | Require a safe way out | Independently [replay outbound paths](../tools/walks.py) and reject shifted doors. Test leaving a cave before another approach, an unknown exit and a finished interior visit | VERIFIED |
| AA06 | Preserve and reconsider commitment | Retain a selected camp through price changes and partial progress. Reconsider after regressions, observed completion, unlikely misses and infeasibility | VERIFIED |
| AA07 | Bound review and reject stale work | Refuse duplicate, expired and oversized inputs. Interrupt a staged review before publication, check invalidated commitments and [measure step time](phases/22.md) | VERIFIED |
| AB01 | Reconcile progress outside the planned order | In [recovery scenarios](../tests/recovery.lua), honor observed credit, keep a removal ambiguous and require confirmation before suggesting a retake | VERIFIED |
| AB02 | Pause for interruptions and recheck position | Simulate death, ghost state, disconnect, manual travel, invitations and player summons. Wait for fresh character and location evidence before resuming | VERIFIED |
| AB03 | Guard timed pickups and item starts | Verify timer and starter fields against [QuestDB](../tests/verify_runtime.py). Require supplies, group readiness, travel, work, delivery and a reserve. Check the carried starter for 654 and refuse a late hand-in | VERIFIED |
| AB04 | Protect escorts and verify special targets | Check escort progress and failure, summoning item and site, a stale patrol sighting and a rare with no confirmed location. Withhold unverified steps | VERIFIED |
| AB05 | Respect PvP, reputation and seasonal restrictions | Require participation consent and PvP status, character standing and enough time to finish within a verified event window | VERIFIED |
| AB06 | Prevent oscillation and stale suggestions | Vary costs around the switch thresholds, change maps and invalidate work during review. Reject stale actions and give active commitments priority over cheaper detours | VERIFIED |
| AB07 | Verify scenario facts and provide manual guidance | [Check ten quests](../tests/verify_recovery.py) against pinned sources and [client inputs](../tests/verify_client.py) against the reference export. Exercise English and German guidance under both manifests | VERIFIED |
| AC01 | Share the guide listener and guard host access | [Packaged simulations](../tests/guide.lua) and the original spike check early and late load, login, build, missing APIs, version mismatches, observer confirmation and combat | VERIFIED |
| AC02 | Translate typed suggestions with supported syntax | Run all 13 action kinds through the scheduler and guide adapter under both TOCs. Check quest slots and full counts against the [pinned catalogs](../tests/verify_runtime.py) | VERIFIED |
| AC03 | Keep progress with its intended task | [Replay both engines](../tests/replay_spike.lua) with a reordered tick and skip, re-entry and live quest state in the stub. Separate slots, task identities and destinations on the same map | VERIFIED |
| AC04 | Replace only whole, fresh revisions | Test refused, repeated, stale and reentrant calls, invalid rows, capacity, latest busy retry and cancellation after a tab change. Check actual dispatch refusal in both engines | VERIFIED |
| AC05 | Use native navigation and protect other guides | Confirm the native waypoint and pin, foreign and manual target guards, original guide restoration and unchanged Free Mode state in the [Phase 24 scenarios](phases/24.md) | VERIFIED |
| AC06 | Keep unsupported steps manual | Check English and German instructions, timer readiness and refusal of executable requests. No native accept, hand-in or reward automation | VERIFIED |
| AC07 | Separate mock coverage from live testing | Maintain a [live checklist](integration.md) for switching, retention, version mismatch, pins, locale and reload. Keep S02 open | VERIFIED |
| AD01 | Declare the inventory scope | [Replay](../tests/dashboard_replay.lua) the 6,197 loaded IDs and the 6,593-ID offline union, check unresolved references and unassigned counts | VERIFIED |
| AD02 | Distinguish current and lifetime outcomes | [Simulate](../tests/dashboard.lua) world and zone views, active work, prior credit, potential, positive and missing denominators | VERIFIED |
| AD03 | Explain blocked quests | Select a map, filter blocked rows and look up a choice by numeric ID. Verify decisive reasons in English and German | VERIFIED |
| AD04 | Display upcoming visits and returns | Show area and dungeon reviews, a lockout and prerequisite triggers. Exclude stale reports | VERIFIED |
| AD05 | Separate shopping evidence and decision reasons | Check item deficits, Codex slot and quantity agreement, limited vendor plan, cost and loss protection rationale | VERIFIED |
| AD06 | Construct on demand and recycle rows | Traverse 775 and 825 pages, verify constant widget count, stop on hide or invalidation and reject obsolete callbacks | VERIFIED |
| AD07 | Keep guide use independent | [Replay](../tests/replay_spike.lua) ordinary progress with both engines and the dashboard unopened. Maintain [live checks](integration.md) separately | VERIFIED |
| AE01 | Match English and German keys | [Compare](../tests/localization.lua) the key sets and format sequences in both packaged manifests. Check unknown locale fallback and numeric map identity | VERIFIED |
| AE02 | Isolate one character and migrate safely | [Load](../tests/settings.lua) v1 bank and v2 history records, switch owners, reload and reset. Keep bank, turn-ins and credit | VERIFIED |
| AE03 | Reject invalid or unsupported preferences | Reject malformed syntax, malformed records, nonfinite values, invalid IDs and extra keys. Preserve future versions and the last valid edit | VERIFIED |
| AE04 | Enforce budget and AH opt-in | Compare paid actions, joint materials, city tasks and fares. Exclude auction offers and estimates until opted in | VERIFIED |
| AE05 | Defer without losing lifetime targets | Exercise PvP, party and dungeon holds. Preserve lifetime potential, off-map guards and protection of 2041 against 2040 | VERIFIED |
| AE06 | Apply map scope and manual destinations | Check map selection and missing maps, store decimal fractions and open a saved point only on request under normal guide guards | VERIFIED |
| AE07 | Tune route changes and bounded work | Compare three recovery presets, normal and low scan work, scheduler limits and stale draft rejection after editing | VERIFIED |
| AF01 | Reverse quest uses | [Compare](../tests/verify_runtime.py) QuestDB role, quest, slot and count for 4,157 item IDs including starters and handouts | VERIFIED |
| AF02 | Combine shared quantities once | [Simulate](../tests/future.lua) duplicate selections and two quests sharing one stack. Show one bag gap per item | VERIFIED |
| AF03 | Respect credit and profession changes | Recheck a prior completion, rank loss, missing rank, restoration and independent sources | VERIFIED |
| AF04 | Separate spending from objectives | [Replay](../tests/future_replay.lua) both explicit reagents and exercise finished events. Leave tools outside quantified demand | VERIFIED |
| AF05 | Distinguish stale and usable bank counts | Compare open, inaccessible and closed bank states. Ignore stale stock and preserve an unknown shortfall | VERIFIED |
| AF06 | Balance space and reacquisition | Simulate specialty slots, tight bags, vendor, learned and unavailable recipes and uncertain resupply without inventory actions | VERIFIED |
| AF07 | Offer localized opt-in tooltips | Exercise hook registration, changed reports, duplicate suppression, removal and [translation checks](../tests/localization.lua) | VERIFIED |
| AG01 | Identify compatibility independently | [Inject](../tests/diagnostics.lua) missing, unsupported and throwing APIs, wrong build, partial events and incomplete feature surfaces | VERIFIED |
| AG02 | Distinguish missing data and lookup failures | Separate absent, loading, incompatible and disabled packs, failed reads, misses and the pinned inventory gap in the [release replay](../tests/runtime_replay.lua) and fixtures | VERIFIED |
| AG03 | Expose planner and scheduler reasons | Exercise refused, held and feasible reviews, a safety hold, worker failure and action rejection. Remove parameter IDs | VERIFIED |
| AG04 | Report bounded session counters | Measure scheduler steps, peak time, overruns and UI callbacks. Inject unavailable and invalid clocks | VERIFIED |
| AG05 | Export a sanitized actionable report | Check the selected copy and local fallback match. Reject private text and exercise both languages, reproduction guidance and no-send behavior | VERIFIED |
| AG06 | Disable optional readers and recover | Toggle both adapters during a session with loaded Polestar and a simulated client. Keep native reads and existing host data | VERIFIED |
| AG07 | Recover recognized corrupt storage | Preserve valid bank and credit entries, migrate v1 and refuse unsafe repair across owner, version, root change and combat boundaries | VERIFIED |
| AH01 | Verify sources and reuse Forge where suitable | [Check](../tests/verify_simulator.py) all 13 fixtures against the pinned ledger, the 787 discrepancy and three Forge XP thresholds. Record [engine limits](decisions/025-offline-simulator.md) | VERIFIED |
| AH02 | Simulate level 1 progression and unlocks | [Replay](../tests/simulator.lua) both starting areas through level 3. Require pickups before work, objectives before credit, level and predecessor gates and protected hand-ins | VERIFIED |
| AH03 | Track inventory, money, professions and reputation | Reconcile every stack, fee, reward, rank and point change. Inject missing profession, insufficient rank, standing, funds and space | VERIFIED |
| AH04 | Model travel, log limits and groups | Recompute elapsed time, movement and visits from events. Exercise full and empty capacity, late, absent and unknown groups | VERIFIED |
| AH05 | Reproduce stochastic drops | Compare each quest's rolls across policies and reversed input. Check different seeds, misses, zero and unknown rates, and event exhaustion | VERIFIED |
| AH06 | Compare policies fairly | [Match](../tests/test_simulator.py) the planner, nearest and accepted-only strategies on the same IDs and seeds. Preserve the denominator under partial coverage | VERIFIED |
| AH07 | Report stops, coverage, travel and visits | Test cyclic dependencies, policy stalls, unknowns and limits separately. Reproduce the [comparison](phases/29.md) and each outstanding ID | VERIFIED |
| AI01 | Retain the full regional scope | [Project](../tools/alliance.py) five maps and two journals, deduplicate 607 IDs and keep missing evidence visible | VERIFIED |
| AI02 | Start each replay in Northshire at level 1 | [Verify](../tests/verify_alliance.py) NPC 823 and the class letters after 7. Check every level gain, pickup and hand-in against the projection | VERIFIED |
| AI03 | Preserve opportunities across boundaries | Require 5261 before 33 and protect 2041 outside the region. [Inject](../tests/test_alliance.py) an additional closure and fail the run | VERIFIED |
| AI04 | Combine mine and dungeon work | [Trace](phases/30.md) both mines, the outer Westfall objectives, the two portals and four actor links. Keep quantities per slot | VERIFIED |
| AI05 | Check later travel | [Recompute](../tools/regional.py) every surface leg and entrance. Verify the return of 377 to Duskwood, 386 to Redridge and 373 through 396 in Stormwind | VERIFIED |
| AI06 | Exercise class, profession and group gates | Compare seven Human class masks, five skills, insufficient rank and a solo control with no dungeon credit | VERIFIED |
| AI07 | Reconcile every outcome | Match [eleven summaries](alliance.tsv), all events and coverage after reversing quest input. Reject dropped records, unjustified holds and false sharing | VERIFIED |
| AJ01 | Pin supported identities | [Compare](../tests/verify_starts.py) Forge, guide labels and the loaded [QuestDB reader](../tests/runtime_replay.lua). Check nine race tokens, ten faction starts and 56 supported combinations | VERIFIED |
| AJ02 | Check native openings and class chains | [Replay](../tools/starts.py) each class at level one. Deliver its verified introduction and check longer Scourge, Dwarf and Skyborne branches | VERIFIED |
| AJ03 | Preserve opportunities across city boundaries | [Exercise](../tests/test_starts.py) both Durotar primers before 788 at level one. Keep the outside source for 96874 unresolved | VERIFIED |
| AJ04 | Test a second region per start | Require a valid same-side arrival, no foreign introduction and no inferred crossing. Reject wrong faction, impossible class and unsupported island work | VERIFIED |
| AJ05 | Validate directed travel | Check [31 legs](phases/31.md) per identity on both manifests plus [schedule, access, race and hostility cases](../tests/travel.lua) | VERIFIED |
| AJ06 | Handle existing and replaced professions | Compare two untrained controls and four skill variants. [Reconstruct](../tools/regional.py) rank, change trigger and retained completion | VERIFIED |
| AJ07 | Reconcile and reproduce every result | Match [70 summaries](starts.tsv), 10,697 events and 12,092 outcomes in reversed input order. Reproduce the prior eleven profiles | VERIFIED |
| AK01 | Count every known ID once | [Reconcile](../tools/world.py) all 6,593 IDs to 64 reporting maps plus one unassigned row. Preserve world zero and [unknown worlds](world/zones.tsv) | VERIFIED |
| AK02 | Include overlapping content | [Check](../tests/verify_world.py) dungeon and raid roles, reputation, holiday, event, search, unseen, journal exclusion and recurrence evidence independently | VERIFIED |
| AK03 | Classify every ID per profile | [Replay](../tools/world.lua) both manifests with 70 histories, two fresh starts and four level 60 boundary controls. Match 501,068 rows in opposite refresh orders | VERIFIED |
| AK04 | Explain every exclusion | Require a supported reason, lifetime state and bucket per row. List [396 unresolved IDs](world/unresolved.tsv) with their evidence. [Reject](../tests/test_world.py) dropped or extra IDs and false credit | VERIFIED |
| AK05 | Check deadlock and loss | Compare consensus and single-source cycles, preview both actions per ID and trace 55 [unresolved warnings](phases/32.md) to prior actions | VERIFIED |
| AK06 | Test starvation under controlled conditions | Exercise [6,593 candidates](../tools/fairness.lua) in the real planner through 6,597 acknowledgements and [reject](../tests/fairness.lua) a frozen clock | VERIFIED |
| AK07 | Separate database coverage and personal achievement | Match [aggregate totals and hashes](world/worldwide.json) and [profile counts](world/profiles.tsv). Preserve unknown lifetime potential and an undefined personal completion rate | VERIFIED |
| AL01 | Measure load, login and idle | [Time](../tests/performance.lua) both packaged manifests and count callbacks, timers and reads across four quiet states | VERIFIED |
| AL02 | Measure routine work and event bursts | Compare duplicate updates with 102-event bursts, verify one wake, and check [overflow reconciliation](../tests/scheduler_bench.lua) for 129 distinct IDs | VERIFIED |
| AL03 | Measure local replanning | [Stage](../tests/objectives.lua) 1,200 reviews of eight objectives and camps. Check 17 steps, complete publication and [modeled frame latency](phases/33.md) | VERIFIED |
| AL04 | Bound heap and ranking data | [Replay](../tests/performance_replay.lua) both full inventories. Compare 131 independent winners, check released weak records and reject [aliased reports](../tests/planner.lua) | VERIFIED |
| AL05 | Profile visible UI work | [Measure](../tests/dashboard_replay.lua) collection and page painting separately, verify 775 and 825 pages, reuse eight rows and [time material callbacks](../tests/future_replay.lua) | VERIFIED |
| AL06 | Check cancellation and disabled mode | [Replace](../tests/future.lua) 1,000 material requests. Test stale wakes, rejected timers, re-entry and [scheduler restart isolation](../tests/diagnostics.lua) | VERIFIED |
| AL07 | Enforce measurable regression checks without losing coverage | [Validate](../tests/test_performance.py) sample counts, thresholds and failures separately per manifest. Match [62 results](performance.tsv) and reproduce all Phase 32 classifications | VERIFIED |

## Phase 34 handoff

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| AM01 | Establish the parent and repository identity | [Preflight](phases/34.md) matches the owner's GitHub link, checkout, CI, manifests and pinned readers | VERIFIED |
| AM02 | Preserve the contract and scope XP ranking | [Contract tests](../tests/test_contract.py) retain the original rules with P03 scoped and check the merged extension and separate EX rows | VERIFIED |
| AM03 | Reconcile Phases 00–33 | [Inventory](handoff-34.md) distinguishes source, package, replay, simulation, partial, missing and blocked behavior | VERIFIED |
| AM04 | Freeze Completionist behavior | [Check](../tests/test_baseline.py) the [golden decisions](../tests/fixtures/completionist.tsv) on both packaged manifests for all eight scenarios | VERIFIED |
| AM05 | Reproduce the development artifact | Run the [full check](phases/34.md) against the parent and isolated candidate and compare ZIP bytes and hashes | VERIFIED |
| AM06 | Repeat performance and coverage checks | Record [all 62 series](phase34-performance.tsv) with the old limits. Reconcile all 501,068 profile/ID pairs and retain 396 unknown IDs | VERIFIED |
| AM07 | Bound the expansion | [Decision 030](decisions/030-companion.md) identifies code boundaries. [Roadmap](roadmap-34-60.md) identifies evidence required before 35 and 55 | VERIFIED |

## Phase 35 • Completionist integration

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| AN01 | Reproduce and preserve Completionist behavior | Compare 21 [decisions](../tests/fixtures/completionist.tsv) per manifest on parent and candidate. Check both ZIPs and probe contents | VERIFIED |
| AN02 | Separate compatibility from live enablement | [Probe mocks](../tests/client_probe.lua) and [diagnostics](../tests/diagnostics.lua) cover both TOCs, mismatch, missing or disabled readers, language waits and stopped scheduler | VERIFIED |
| AN03 | Protect the player's guide and navigation | [Spike](../tests/spike.lua) and [playback](../tests/guide.lua) reject combat, unknown state, substituted steps, intervening switches, contradictory memberships and unsafe retries | VERIFIED |
| AN04 | Exercise native integration on both pins | [Replay](../tests/verify_spike.py) both manifests per pin under stubs. Preserve ordinary ticks, skips, Free Mode exclusions, ownership and the foreign target | VERIFIED |
| AN05 | Reconcile character changes and reload offline | [Simulate](../tests/replay_spike.lua) levels 1, 50 and 59, progress, stale reads, abandonment, reacceptance, hand-in and saved state in a new process. Distinguish checklist marks from credit | VERIFIED |
| AN06 | Check actual mine and dungeon inputs | Verify [areas](../tests/verify_readiness.py), [journal](../tests/verify_dungeons.py) and [regional traces](../tests/verify_alliance.py) against pinned sources with simulated preparation and outcomes | VERIFIED |
| AN07 | Provide a development build and test procedure | [Report](phases/35.md) records package identity, costs, results, blockers and exact [client checks](integration.md) including rollback | VERIFIED |
| AN08 | Validate on the installed Forever client | Record build, host, packs, locale, quest and guide transitions, persistence, pins, combat and frame costs on authorized test characters. Require verified provider safety before live recommendations | UNKNOWN |

## Phase 36 • Polestar Companion identity

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| AO01 | Keep repository history and classify identifiers | Verify [one repository](phases/36.md) across the redirects. [Inventory](decisions/032-companion-identity.md) covers manifests, commands, globals, packs, storage, tools and docs | VERIFIED |
| AO02 | Use Polestar Companion and keep Completionist as the policy | Verify [one PolestarCompanion root](../tests/test_addon.py), both renamed TOCs, new per-character table, bilingual status, dashboard, tooltip, guide, probe and diagnostics | VERIFIED |
| AO03 | Preserve player and host contracts | [Check](../tests/identity.lua) nine distinct commands and [both host pins](decisions/032-companion-identity.md) for collisions. Keep pack, chapter, step and navigation identities | VERIFIED |
| AO04 | Validate an owner-controlled transfer offline | [Test](../tests/test_migrate.py) character isolation, v2 history, settings and bank, owner, malformed input, conflicting versions, interrupted writes, exact retry and rollback. Never execute saves | VERIFIED |
| AO05 | Preserve credit and guide progress across versions offline | [Replay](../tests/verify_spike.py) the actual Phase 35 ZIP, transfer and rollback with both engines and TOCs. Confirm ticks and skips independently of positive quest flags and hand-ins | VERIFIED |
| AO06 | Refuse duplicate or uncertain ownership | Test [fresh, prior and duplicate folders](../tests/test_addon.py), both load orders, restricted APIs, late events and deferred callbacks. No second guide writer in simulations | VERIFIED |
| AO07 | Preserve Completionist behavior | Compare both manifests against the [21 frozen decisions](../tests/fixtures/completionist.tsv) before and after the change. Reproduce the development ZIP and [backup procedure](upgrade.md) | VERIFIED |
| AO08 | Observe actual Forever migration and rollback | [Verify](integration.md) installation, loader results, transferred saves for multiple characters, host marks, logout, reload and rollback on a supported test client | UNKNOWN |

## Phase 37 • Shared engine development checks

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| AP01 | Map both loaders, owners and dependencies | [Decision 034](decisions/034-shared-engine.md) maps the inspected modules, one shared ledger, guarded adapters and one scheduler. [Package checks](../tests/test_addon.py) enforce exact contents | VERIFIED |
| AP02 | Make decisions interchangeable before pruning | [Typed policy](../addon/PolestarCompanion/Policies.lua) covers retention, rescue, forecasts, deferral, guard, terminal, comparisons, explanation, settings and version. [Mock](../tests/policies.lua) recovers the third row | VERIFIED |
| AP03 | Preserve Completionist semantics | Compare all [21 frozen decisions](../tests/fixtures/completionist.tsv) on both parent and candidate manifests. Replay the worldwide results and inspect area and dungeon commitments | VERIFIED |
| AP04 | Keep one immutable observation and independent credit | [Tests](../tests/policies.lua) freeze the book and save, vary input identity after capture, reject lost opportunities and preserve accrued age on temporary deferral | VERIFIED |
| AP05 | Cancel work and check revisions before publication | [Race tests](../tests/policy_scheduler.lua) reject old tokens, reentrant switches and stale character, settings, observation time, policy and plan revisions on both TOCs | VERIFIED |
| AP06 | Exercise one bounded offline worker only | [Dry run](../tests/policies.lua) checks a single advisory, disabled Speed fallback, inactive providers, stable ties and zero guide, navigation and ledger writes | VERIFIED |
| AP07 | Compare costs and record remaining risks | [Paired measurement](phase37-performance.md) and [switch trials](phases/37.md#switch-trials) report distributions, overruns, retained memory, idle frames and cancellations. Live frame costs remain open | VERIFIED |
| AP08 | Specify a safe native presentation path | [Decision 033](decisions/033-native-presentation.md) checks two host revisions, ownership and consent. [Menu proposal](native-menu-proposal.md) describes optional registration, removal and a clickable fallback without private hooks | VERIFIED |

## Phase 37A • Completionist development worker

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| AQ01 | Default off with independent client, host, ownership and reader gates | [Worker tests](../tests/alpha.lua) and [host replay](host-replay-37A.md) reject an absent profile and each incompatible input with no guide writes | VERIFIED |
| AQ02 | Character-owned scope and positive history | [Real reader checks](../tests/verify_alpha.py) verify 783 before 7, alternate 183 and unresolved 2955. Simulated hand-ins and positive flags survive regressions. Ticks grant no credit | VERIFIED |
| AQ03 | One shared planner and checked advisory | [Decision 035](decisions/035-completionist-worker.md) and [packaged tests](../tests/alpha.lua) bind the current character, policy, settings and generation. No Speed worker | VERIFIED |
| AQ04 | Click-only entry, status and settings | [Controls](controls-37A.md) cover both languages, capability refusal, fallback, hiding, reopening and saved edits on both manifests | VERIFIED |
| AQ05 | Explicit Start and Follow with automatic owned updates | [Pinned replay](host-replay-37A.md) checks one selection, two updates, manual progress, objective counts, return, selector model and Free Mode | VERIFIED |
| AQ06 | Revoke stale consent and bound retries | [Presentation races](../tests/presentation.lua) and [worker interruptions](../tests/alpha.lua) prevent late writes after foreign changes, combat, relog, pause, Stop or reader isolation | VERIFIED |
| AQ07 | Keep external and unsupported work explicit | [Dungeon control](../tests/alpha_dungeons.lua) checks 155 before 166. Missing route and entry evidence block independent preparation. [Scope](phases/37A.md) separates manual actions | VERIFIED |
| AQ08 | Compare offline behavior and cost with earlier phases | [Profile](phase37A-performance.md) records both manifests, 21 frozen decisions, initial indexing, dirty work, callback distribution, memory, burst, cancellation and idle checks. Live costs stay open | VERIFIED |

## Phase 37B • Completionist safety and live gate

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| AR01 | Reconcile current public build with source and release pins | [Matrix](build-matrix-37B.md) checks two regions, declarations, host and both packs. Reject 71619 and unreviewed host revisions | VERIFIED |
| AR02 | Isolate diagnostic access | [Packaged checks](../tests/field.lua) identify both manifest variants. No save declaration, worker, guide calls or private reads on mismatch | VERIFIED |
| AR03 | Invalidate stale observations and writes | [Drift tests](../tests/gate37b.lua) reject client, loader, owner, schema, settings, root and history changes, including in-flight invalidation | VERIFIED |
| AR04 | Preserve player ownership under interruption | [Replay](phases/37B.md) checks explicit control, native changes and refusal, Free Mode, manual pins, replacement runs, simulated upgrade and rollback | VERIFIED |
| AR05 | Preserve narrow eligibility and unresolved content | [Cases](phases/37B.md) distinguish ordinary progress from observed credit, scattered history, known arrivals, external preparation and blocked paths in offline fixtures | VERIFIED |
| AR06 | Bound repeated work without losing freshness | [Mixed log](../tests/gate_profile.lua) checks stable watch, full walks after expiry and changes, combat suspension, visible and hidden idle panels, restart and Return | VERIFIED |
| AR07 | Record observed offline cost and exceptions | [Paired profile and regression](phase37B-performance.md) compare both manifests with 37A. Report tails, overruns, heap, cancellation and open concerns | VERIFIED |
| AR08 | Authorize a scoped playable Completionist alpha only with direct evidence | [Live cases](field-checks-37B.md) require approved client, packs, disposable characters, real save copies, safe click-only navigation and progression, rollback, responsiveness and no critical blockers | UNKNOWN |

## Phase 37C • Private package and release decisions

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| AS01 | Identify source, owner and existing releases | [Preflight](phases/37C.md) reconciles redirects, repository ID, branch, verified base, tags and prior releases before choosing the preview suffix | VERIFIED |
| AS02 | Reproduce an isolated diagnostic package | [Recipe](../tools/preview.py) accepts the pinned field ZIP bytes only. [Manifest](preview-37C.json) binds the source, transformation, notes, eight entries, variant markers and whole archive | VERIFIED |
| AS03 | Protect the installation and saves in disposable tests | [Tests](../tests/test_preview.py) reject substitute archives, changed review inputs and folder collisions. Restart both manifests, then restore the old folder with unchanged save fixtures | VERIFIED |
| AS04 | Verify refusal and capability reporting from the candidate | [Field tests](../tests/field.lua) reject missing markers, legacy conflicts and unsupported reads. [Release reader replay](../tests/verify_alpha.py) checks loaded packs. No worker or Speed | VERIFIED |
| AS05 | Review release claims, privacy and outstanding issues | [Rights review](LICENSING.md), [draft notes](release-notes-37C.md), [tester card](preview-37C.md) and [approval matrix](release-37C.md) distinguish private diagnostics, future play and blocked distribution | VERIFIED |
| AS06 | Rerun offline regression controls and measure the preview separately | [Handoff](phases/37C.md) records clean checks, pinned host replays, migration fixtures, baseline decisions, coverage, timings and unresolved spikes | VERIFIED |
| AS07 | Clear rights and approve exact audience, source, tag, artifact and notes | [Approval matrix](release-37C.md) requires affirmative evidence for the selected scope. Play additionally requires AR08 and verified rollback | UNKNOWN |
| AS08 | Verify an authorized GitHub prerelease end to end | [After publication](release-37C.md#after-publication) require a prerelease, correct tag target, download name, size, bytes, smoke result and observed URL | UNKNOWN |

## Polestar Companion • both policies

These are product acceptance checks. Earlier verified rows establish individual components only. [Decision 030](decisions/030-companion.md) defines the policy boundary.

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| EX01 | One engine with two selectable policies | Load old and fresh saves. Require Completionist by default for existing users. Switch in flight and across reloads. Observe one worker, correct preferences and shared credit | PLANNED |
| EX02 | Completionist preserves coverage independently of XP | Replay AM04 and the world checks with different reward data. Require identical ranking at equal gates, no omissions and stable explanations | PLANNED |
| EX03 | Speed Leveling minimizes expected time to configured goals | Compare full feasible segments including prerequisites, pickup, combat, loot, travel, delivery, waits and later unlocks. Challenge a high XP/hour detour against a faster full route | PLANNED |
| EX04 | Default Speed considers readiness | Vary chosen priorities, chains, reputation, travel access, evidenced gear effects, materials and instances. Require strict leveling to stay an option within Speed | PLANNED |
| EX05 | Both policies preserve safety and choice | Test loss warnings before irreversible actions, default preservation, exclusivity and opt-outs. Distinguish optional skips, deferrals, unknowns, missed and completed work | PLANNED |
| EX06 | Adapt to real histories and constraints | Start both modes at 1, irregular 50 and verified cap across factions. Reobserve mixed logs, professions, reputation, location, stock, gold, bank freshness, available groups, travel and past dungeon completions | PLANNED |
| EX07 | Respect targets and cap | Stop strict leveling at target. At cap ignore XP, offer readiness or cleanup and retain the selected policy, unresolved IDs, unfinished goals and credit across reloads | PLANNED |
| EX08 | Require evidence for live recommendations | Check providers against the installed build, locale, source, confidence and freshness. Remove rewards, objectives, flags and route access independently. Keep unknowns visible and withhold unsupported advice | PLANNED |
| EX09 | Bound shared work and preserve player control | Profile both policies and switching through idle, bursts, login and long sessions. Verify cancellation, cache bounds, p95 and worst CPU, frame and heap costs, opt-in guidance, privacy and no automation | PLANNED |
| EX10 | Deliver a compatible two-mode release | Verify both locales, one active install, legacy state and rollback on Forever. Confirm rights, owner approval, CurseForge metadata and both modes before release | PLANNED |
