# Requirements traceability

Source keys refer to AGENTS.md lines 3 (P), 5 (I), 7 (S) and 9 (W), and the supplied Phase 00 task, execution and gate (D). R identifies Phase 01 research deliverables, C identifies Phase 02 audit deliverables and A identifies Phase 03 scaffold deliverables. T identifies Phase 04 integration tests and their supporting implementation. Q identifies Phase 05 inventory deliverables at the pinned release. G identifies Phase 06 field decisions and provider review. M identifies Phase 07 logical contracts and validation. H covers the Phase 08 graph and choice checks under simulated conditions. L covers Phase 09 geography and offline navigation evidence. J covers offline item acquisition in Phase 10. K covers the Phase 11 instance inventory and simulated preparation checks. Research verification covers evidence at pinned revisions only. It leaves product requirements and live validation open. IDs remain stable. PLANNED means a future check, UNKNOWN means missing evidence, VERIFIED applies only to the stated deliverable. See [capabilities](CAPABILITIES.md) for evidence and dependencies.

| ID | Obligation | Verification method and expected outcome | State |
|---|---|---|---|
| P01 | Standalone WoW Forever companion for Polestar, level 1 through endgame | Install beside unmodified Polestar and exercise fresh, midlevel and capped characters | PLANNED |
| P02 | Both factions and all supported race/class pairs | Enumerate valid pairs from pinned build and require a passing eligibility fixture for each | PLANNED |
| P03 | Maximize completion ahead of XP per hour | Compare two safe routes and require the one preserving more completions despite lower XP | PLANNED |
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
