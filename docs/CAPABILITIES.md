# Capability matrix and provenance

**Phase 37C** • [Private preview](phases/37C.md) and [release decisions](release-37C.md).

| Capability | Decision | Evidence and boundary |
|---|---|---|
| Package and support signals | REUSE | Pinned field archive, both TOCs, existing private readers, diagnostic export and single-install checks. |
| Preview identification | ADAPT | [Offline recipe](../tools/preview.py) labels the archive, version and diagnostic phase. Missing markers block commands and host observation. |
| Integrity and rollback | EXTEND | [Archive simulation](../tests/test_preview.py) compares exact bytes, layout, restart and synthetic saves, including negative cases. |
| Release review | IMPLEMENT | [Manifest](preview-37C.json), bilingual [draft](release-notes-37C.md), [tester guide](preview-37C.md), approval and feedback log. |
| Additional data | OPTIONAL SUPPLEMENT | None. No new provider or redistributed catalog. |
| Alpha, Speed, tag and distribution | BLOCKED | No live GO, authority over redistribution, exact owner approval or verified public asset. |

**Phase 37B** • [No playable alpha](phases/37B.md). Evidence covers local checks only.

| Capability | Decision | Evidence and boundary |
|---|---|---|
| Host, packs, APIs and loader | REUSE | [Build matrix](build-matrix-37B.md) pins the public release independently from the declaration reference and installed state. |
| Save safety and observation validity | ADAPT | [Drift tests](../tests/gate37b.lua) protect existing character state on both simulated manifests. |
| Worker cost and cancellation | EXTEND | Reuse a current membership set for the same kill counter only. [Measurements](phase37B-performance.md) include mixed bursts, repeated Stop and idle panels. |
| Isolated diagnostic ZIP | IMPLEMENT | [Field tests](../tests/field.lua) check distinct markers, one command and no save, planner or guide path. |
| Supplemental data | OPTIONAL SUPPLEMENT | No new gap requires another provider. No ForeverDB use. |
| Installed client, migration, player guidance and performance | BLOCKED | [Live card](field-checks-37B.md) requires actual authorization and a verified scope. No Speed, preview or 37C. |

**Phase 37A** • [Decision 035](decisions/035-completionist-worker.md) connects one default-off worker. See the [development report](phases/37A.md) for proof boundaries.

| Capability | Decision | Evidence and boundary |
|---|---|---|
| Identity, log, current objective, retained credit, map and travel state | REUSE | Character reads, recovery and readiness checks. [Alternate and dungeon controls](../tests/alpha_dungeons.lua) keep independent route and entry evidence. |
| One ordinary objective | ADAPT | [Guarded Codex reader](../addon/PolestarCompanion/Choices.lua) and [released packs](../tests/verify_alpha.py). Require both primary rows and independent local review. |
| Dirty scope, lifecycle and presentation | EXTEND | One existing planner, scheduler, event frame, guide adapter and settings revision. [Both engine replays](host-replay-37A.md) exercise public playback. |
| Worker session and clickable controls | IMPLEMENT | [Status and settings](controls-37A.md), explicit consent and guarded updates. Test-only approval, access and cost. |
| Additional data | OPTIONAL SUPPLEMENT | None used. A missing fact withholds the suggestion. |
| Supported live profile and distribution | BLOCKED | No certified build and pack combination, rights clearance or live frame evidence. [37B checks](integration.md#phase-37b-evidence-needed) remain pending. |

**Phase 37** • The [shared planning engine](decisions/034-shared-engine.md) supports a second policy in [offline tests](phases/37.md). Completionist remains the only production definition. [Decision 033](decisions/033-native-presentation.md#capability-audit) separates public, optional and private host surfaces.

| Capability | Decision | Evidence and boundary |
|---|---|---|
| Observation, quest credit, evidence and feasibility | REUSE | Character, QuestData, Ledger, Settings, Actions and Recovery keep existing authority. No estimate, skip or suggestion grants credit. |
| Ranking and lookahead | ADAPT | Move existing Completionist comparisons ahead of every shortlist cut. Keep readiness, commitment, loss guards, player settings, bounded quotes and ties. |
| One planning lane | EXTEND | Bind optional policy, plan, settings, character and observation stamps to the existing scheduler. Retire obsolete drafts on switches. No automatic start. |
| Offline integration | IMPLEMENT | [One test worker](../tests/policies.lua) uses three feasible rows, a toy policy, the original ledger and a read-only sink on both manifests. Record [costs](phase37-performance.md). |
| Additional data | OPTIONAL SUPPLEMENT | No new field gap. No ForeverDB access, copied database, reward source or runtime dependency. |
| Native guide shell | REUSE | Preserve existing manual guide and selection ownership. [Proposal](native-menu-proposal.md) is local design only. |
| Picker and Free Mode placement, Speed Leveling, deployment | BLOCKED | No documented menu hook on either revision. Require verified cost and XP evidence, installed-client checks, migration, frame measurements and distribution rights. |


**Phase 36** • [Polestar Companion](phases/36.md) uses a new loader ID and a validated per-character transfer. The [identity inventory](decisions/032-companion-identity.md) explains why. Use the [upgrade procedure](upgrade.md) for a single installation.

**Phase 35** • The [integration gate](phases/35.md) separates the tested development package from [pending installed-client checks](integration.md). [Decision 031](decisions/031-integration-gate.md) covers guide ownership, combat, contradictory observations and reload.

**Phase 34** • The [inventory](handoff-34.md) compares Phases 00–33 with the actual package. [Decision 030](decisions/030-companion.md) separates shared facts from future policy choices. The [report](phases/34.md) records regression results and blockers.

**Phase 33** • The [performance audit](decisions/029-performance.md) measures both manifests, limits pending material work and reduces planner memory. See [measurements and remaining latency spikes](phases/33.md).

**Phase 32** • The [worldwide audit](decisions/028-worldwide.md) reconciles every ID across 76 profiles. The [report](phases/32.md) separates catalog coverage, simulated credit and potential losses.

**Phase 31** • The [starting roster](decisions/027-starts.md) covers both factions, all 56 class combinations and ten separate arrivals. The [report](phases/31.md) compares profession changes and scheduled travel.

**Phase 30** • The [Alliance replay](decisions/026-alliance.md) reconciles 607 regional IDs per profile. The [report](phases/30.md) traces shared work, city returns, travel and exclusions.

**Phase 29** • The [offline simulator](decisions/025-offline-simulator.md) compares three policies on equal targets. The [report](phases/29.md) separates travel, visits and waiting.

**Phase 28** • [Local diagnostics](decisions/024-diagnostics.md) expose compatibility, sanitized decisions, counters and recovery guidance. The [report](phases/28.md) includes a reproducible sample.

**Phase 27** • [Future materials](decisions/023-future-materials.md) forecast one selected set of items or quests. [Tests and limits](phases/27.md) cover the pinned readers and a simulated client.

**Phase 26** • [Character settings](decisions/022-settings.md) control advisory spending, deferral, route changes and workload. The [offline gate](phases/26.md) checks both languages, migration and preservation of lifetime goals.

**Phase 25** • The [completion dashboard](decisions/021-dashboard.md) shows world and map snapshots without touching the guide. The [UI replay](phases/25.md) checked paging, memory and guide independence with simulated client calls.

**Phase 24** • [Native guides](decisions/020-native-guide.md) display chosen active quests, player waypoints and checked actions in Polestar. The [offline replay](phases/24.md) checks two engine revisions, including their progress retention and navigation behavior.

[Recovery](decisions/019-recovery.md) rechecks quest advice after interruptions and holds timed starts until the route through delivery is ready. [Scenarios](phases/23.md) cover ten quests and manual guidance in both locales.

The [local optimizer](decisions/018-objectives.md) combines work at verified sources while retaining separate progress for each objective. [Mine replays](phases/22.md) check shared attempts and directed exits. The [global planner](decisions/017-planner.md) holds risky quests and ranks work across regions, zones and areas. The [comparison](phases/21.md) measures four simulated journeys with identical quest coverage. [City visits](decisions/016-travel.md) combine errands and compare travel options using verified connections. [Stormwind returns](phases/20.md) exercise both manifests. The [material planner](decisions/015-materials.md) reserves items across quests and recipes. [Source checks and simulations](phases/19.md) cover professions, prices, binding and shared capacity. The [dungeon planner](decisions/014-dungeons.md) checks external preparation, access and conditional returns. [Stockade and Deadmines simulations](phases/18.md) cover both manifests. [Area readiness](decisions/013-readiness.md) compares preparation with a shared return trip. [Mine simulations](phases/17.md) exercise both manifests. [Action checks](decisions/012-actions.md) guard one immediate suggestion before publication. [Rejection tests](phases/16.md) cover both manifests. The [ledger](decisions/011-ledger.md) explains current and lifetime outcomes and [counts each quest once](ledger-coverage.md). The [character adapter](decisions/010-character-state.md) reads one requested observation and tracks changes by event. [Fixture results](phases/14.md) cover both manifests. The [scheduler](decisions/009-scheduler.md) coalesces events and runs a private worker on demand. [Offline measurements](phases/13.md) include frame overruns. [Runtime access](decisions/008-runtime-access.md) checks an already loaded QuestDB. [Benchmarks](phases/12.md) measure the packaged reader and local indexes. The [instance review](decisions/007-instances.md) reconciles [coverage](instance-coverage.md), access and possible returns. [Item source checks](decisions/006-acquisition.md) preserve alternative methods, player restrictions and missing observations. The [geography index](decisions/005-geography.md) groups work by location and checks [mine paths](cluster-inspection.md) in the pinned navigation mesh. The [dependency graph](decisions/004-dependency-graph.md) separates offline loss previews from a bounded [player command](phases/08.md). The [logical model](decisions/003-logical-model.md) compares attributed field values without modifying source records. The [field register](research/gaps.md) assigns a source and disposition to each inventoried field and preserves unresolved questions. [The offline quest inventory](research/inventory.md) reconciles the release catalogs, Forge export and extra quest references. [The integration spike](phases/04.md) exercises the [standalone scaffold](decisions/002-scaffold.md) against both Polestar revisions. The [ledger design](decisions/001-integration.md) keeps coverage independent of playback. See [traceability](REQUIREMENTS.md), [upstream research](phases/01.md), [client audit](phases/02.md) and [scaffold verification](phases/03.md).

| IDs | Capability | Disposition | Evidence and limits |
|---|---|---|---|
| AO01, AO03 | Repository, loader and host identity | REUSE | Verify repository ID and history. Keep slash commands, navigation owner, guide kinds, pack and record versions. Check collisions at both host pins. |
| AO02 | Public identity | ADAPT | Rename folder, TOCs, saved table, slash keys, labels and ZIP. Keep Completionist as the mode. No OPTIONAL SUPPLEMENT needed. |
| AO04–AO05 | Upgrade and reload | EXTEND | [Replay](../tests/verify_spike.py) saved state across processes from a digest-checked prior ZIP. Test Polestar marks separately from companion credit. IMPLEMENT an [offline transfer](../tools/migrate.py) with owner validation, retry and rollback tests. |
| AO06 | Install safety | IMPLEMENT | [Inspect](../tools/addon.py) known names and both TOCs offline. Refuse duplicates before writing. Check both native loader calls and [refuse shared controls](../addon/PolestarCompanion/Adapters.lua) on ambiguous or duplicate ownership. |
| AO07 | Planner regression | REUSE | [Compare](../tests/test_baseline.py) the 21 frozen decisions per TOC. Require no planner changes. |
| AO08 | Live migration | BLOCKED | No observed Forever loader or persistence results. Require [client evidence](integration.md), AN08, S02 and [rights](LICENSING.md) before distribution. |
| AN01–AN02 | Compatibility and baseline | REUSE | Run the [probe](probe.md), packaged diagnostics and 21-decision comparison. The Phase 35 build reports `phase=35`. No provider starts. |
| AN03 | Shared guide safety | EXTEND | [Gate](../addon/PolestarCompanion/Adapters.lua) both command paths. Recheck combat, host and selection around callbacks. [Test](../tests/guide.lua) active-log disagreement and retries. |
| AN04–AN05 | Lifecycle and progress | ADAPT | [Load each real host engine](../tests/verify_spike.py) with simulated game calls. IMPLEMENT a fresh-process replay of synthetic persisted state. Preserve guide ticks separately from server credit. |
| AN06 | Preparation | REUSE | Compare the two mines, Deadmines and Stockade with local catalogs, journals and 11 regional profiles. No OPTIONAL SUPPLEMENT required. |
| AN07 | Local verification procedure | EXTEND | [Check](integration.md) the precise ZIP, probe, startup state, active guide, observed progress, recovery and rollback. |
| AN08 | Installed behavior and live planning | BLOCKED | No target client or installed probe result. Keep manual guidance separate and live routing off. |
| AM01, AM03 | Source and package | REUSE | Audit the [allowlist](../tools/addon.py), CI, pins, storage and all earlier gates. Confirm repository identity independently of install identity. |
| AM02, AM07 | Contract and policy boundaries | ADAPT | Scope P03 to Completionist, retain shared protections and identify [future changes](roadmap-34-60.md). |
| AM04 | Character, mine, travel and dungeon traces | EXTEND | Use [packaged scenarios](../tests/completionist_baseline.lua) with controlled inputs and preserve observed decisions, holds and ordering. |
| AM04–AM05 | Repeatable regression check | IMPLEMENT | [Compare](../tests/test_baseline.py) the 21 frozen decisions against both manifests during the existing check. Verify the parent ZIP separately. |
| AM06 | Workload and universe | REUSE | Keep [limits](../tests/verify_performance.py), [all series](phase34-performance.tsv) and the [worldwide comparison](../tests/verify_world.py). No OPTIONAL SUPPLEMENT needed. |
| EX01–EX10 | Two-mode product and distribution | BLOCKED | Future work. No policy switch, Speed engine, verified live provider or release permission. Preserve unknown evidence in both modes. |
| AL01 | Startup and idle work | REUSE | Use the [packaged character fixture](../tests/fixtures/character.lua). Separate fixture load, login, world entry and quiet callbacks. |
| AL02 | Event dispatch and work budgets | ADAPT | [Measure](../tests/performance.lua) routine changes and repeated log and bag updates. Reuse the real scheduler and guarded readers. |
| AL03 | Local response | EXTEND | Drive the [eight-camp review](../tests/objectives.lua) through the scheduler. Record CPU, frames and modeled latency separately. |
| AL04 | Planner memory | ADAPT | Share one private ranking row between heaps. Check [full coverage](../tests/performance_replay.lua), memory growth and independent ordering. |
| AL05 | UI collection and painting | EXTEND | Time [page changes](../tests/fixtures/dashboard.lua), every collection callback and ten 49-link material requests per trial. |
| AL06 | Cancellation and disabled state | EXTEND | Limit [material wakes](../addon/PolestarCompanion/Future.lua) to one. Block [scheduler starts](../addon/PolestarCompanion/Scheduler.lua) while isolated. |
| AL07 | Regression limits | IMPLEMENT | [Validate](../tests/verify_performance.py) complete sample sets per manifest and report threshold crossings and worst values. |
| AL01–AL07 | Client and GPU timings | BLOCKED | [Live checks](integration.md) require the target client. No OPTIONAL SUPPLEMENT needed for offline measurements. |
| AK01 | Inventory and reporting geography | REUSE | Join the [master](research/inventory.md), ledger map rule and pinned frame tables. Retain every [unknown world](world/zones.tsv). |
| AK02 | Overlapping content | EXTEND | Preserve [journal roles](world/instances.tsv), authoring exclusions, historical gates, reputation effects, seasonal, grey and hidden markers. |
| AK03 | Profile replay | ADAPT | [Feed](../tools/world.lua) 70 histories and six boundary controls into the packaged ledger in both manifests. |
| AK04 | Unresolved records and reasons | IMPLEMENT | [Reconcile](../tools/world.py) every ID against the profile and source evidence. List the [396 unresolved IDs](world/unresolved.tsv) separately. |
| AK05 | Structural deadlocks and loss | EXTEND | Check four graph readings and replay acceptances and deliveries in order. Preserve five disputed opportunities for review. |
| AK06 | Planner starvation | ADAPT | [Stress](../tools/fairness.lua) first selection under continuous simulated eligibility. Reject a stalled planner. |
| AK07 | Reproducible accounting | IMPLEMENT | Compare [76 summaries](world/profiles.tsv), [checksums](world/worldwide.json) and negative tests. Leave personal completion undefined. |
| AK01–AK07 | Live achievement and route safety | BLOCKED | No target client, server census or complete loss and reset evidence. No OPTIONAL SUPPLEMENT needed for the offline audit. |
| AJ01 | Race tokens and class sets | REUSE | Check the pinned Forge matrix and [loaded QuestDB](../tests/runtime_replay.lua), including both Skyborne bits and Scourge. |
| AJ02 | Native starts and class chains | ADAPT | Use [ten guide openings](../tools/starts.py), actor evidence and the existing ledger. Check every introduction and deeper branches. |
| AJ03 | Closure protection and adjacent city endpoints | EXTEND | Keep local primers and an actionable remote prerequisite ahead of competing errands. [Test](../tests/test_starts.py) the 787 and 788 disagreement. |
| AJ04 | Alternate arrivals | ADAPT | Preserve identity in a second region. Require a separate arrival observation and reject foreign letters and unsupported walks. |
| AJ05 | Faction-safe transport | EXTEND | [Compare](../tests/travel.lua) all scheduled directions and the restricted Stormwind portal on both manifests. Require explicit access and schedule evidence. |
| AJ06 | Training and skill replacement | EXTEND | Simulate changed skill observations after delivery. Preserve prior credit and reject an absent trigger or stale skill gate. |
| AJ07 | Reproducible comparison | IMPLEMENT | [Reconcile](../tests/verify_starts.py) every profile against three catalogs and reproduce [70 rows](starts.tsv) with reversed input. |
| AJ01–AJ07 | Live availability and transit | BLOCKED | Creation, training, boarding and quest observations need the client. No optional source required for this offline gate. |
| AI01 | Regional denominator and actor evidence | REUSE | Read the [inventory](research/inventory.md), spawn points, mine clusters, map frames and two dungeon journals locally. |
| AI02–AI03 | Progression and breadcrumb safety | EXTEND | Reuse the simulator, ledger and planner. Preserve external protection even with no local route to the earlier quest. |
| AI04 | Visit preparation and shared objectives | ADAPT | Use [entrance groups](../tools/regional.lua) and direct unlocks. A source may serve multiple objectives. Credit each slot independently. |
| AI05 | Journey and return accounting | IMPLEMENT | [Replay](../tools/regional.py) projected legs, portal transitions and later visits to Stormwind. Surface estimates exclude interior paths. |
| AI06 | Character comparisons | EXTEND | [Check](../tests/verify_alliance.py) seven class letters, five skill gates and a solo control. No actual character changes. |
| AI07 | Regional acceptance | IMPLEMENT | Reconcile 6,677 outcomes with [all 11 summaries](alliance.tsv) and compare reversed input byte for byte. |
| AI01–AI07 | Live eligibility, actual drops, group access and timing | BLOCKED | No live observations or build equivalence. No supplementary source required for the regional comparison. |
| AH01 | Early level curve and quest facts | REUSE | [Verify](../tests/verify_simulator.py) three Forge thresholds and the two starting areas against pinned sources. Keep the 787 disagreement visible. |
| AH02 | Level 1 to first hand-ins | ADAPT | Use Forge's step model with the [existing ledger](decisions/011-ledger.md). Preserve accepted quests through log pressure. |
| AH03–AH04 | Resources, groups, log and movement | IMPLEMENT | [Model](../tools/simulator.lua) one stack slot, copper, rank, standing, group availability, two log entries and synthetic walking times. |
| AH05 | Fixed-seed attempts | EXTEND | Separate streams per quest. [Replay](../tests/simulator.lua) drop outcomes across orders, seeds and policies. |
| AH06 | Equal targets and safe alternatives | EXTEND | Run the [planner](decisions/017-planner.md) and both baselines against the same eligible actions and loss guards. |
| AH07 | Termination and comparison report | IMPLEMENT | [Compare](simulation.tsv) first credit, travel, visits, returns and waiting. Explain unfinished targets without discarding them. |
| AH01–AH07 | Generalization to live play | BLOCKED | No observed client events, travel calibration or verified full-world scenarios. No supplemental data needed for this experiment. |
| AG01 | Build, API, event and storage status | REUSE | Use the existing [client checks](../addon/PolestarCompanion/Adapters.lua) and mounted state. No character read or login initiated. |
| AG02 | Data gaps and feature probes | EXTEND | Check reader readiness and function presence separately. Distinguish failed calls and missing records from the [pinned gap](runtime-manifest.json). |
| AG03–AG04 | Decisions and performance | EXTEND | Count scheduler and UI slices and retain allowlisted review, explanation and refusal categories. [Test](../tests/diagnostics.lua) changing inputs and invalid clocks. |
| AG05 | Copyable support report | ADAPT | Use native edit box methods and [localized](../tests/localization.lua) instructions. Omit host logs, personal fields and automatic submission. |
| AG06 | Session isolation | IMPLEMENT | [Replay](../tests/runtime_replay.lua) both private readers off and on. Existing public guide and native character guards stay independent. |
| AG07 | Explicit storage repair | EXTEND | Salvage supported same-owner records only. Reuse preference reset. Keep unsupported files intact. |
| AG01–AG07 | Live client and frame measurements | BLOCKED | No target client. [Checklist](integration.md) covers copy, isolation, storage, privacy and timing. |
| AF01 | Reverse links | REUSE | [QuestDB replay](../tests/future_replay.lua) checks the host's asynchronous index. Pending and absent both return nil. |
| AF02–AF03 | Scoped shopping list and character gates | EXTEND | Group distinct quest slots by item. Reuse ledger credit and current ranks in [simulations](../tests/future.lua). |
| AF04 | Reagent consumption | ADAPT | Use Codex event spends in quest mode. Objective counts alone leave consumption unknown. |
| AF05 | Bag and bank ownership | REUSE | The character adapter separates carried items, accessible bank stock and historical observations. |
| AF06 | Storage advice and alternative sources | IMPLEMENT | [Native free slots](../tests/verify_client.py) and Codex leads inform advisory text only. Live stock and actual fit remain unknown. |
| AF07 | Optional tooltip lines | ADAPT | Use the pinned host dispatcher for a recent review. No cold catalog query on hover. |
| AF01–AF07 | Live validation | BLOCKED | No installed client. Follow the [checklist](integration.md) before relying on behavior or timings. |
| AE01 | Locale and numeric identity | REUSE | Centralize client language selection in Adapters.lua. [Compare packaged keys](../tests/localization.lua) and format fields. |
| AE02–AE03 | Character preferences, validation and reset | EXTEND | [Settings tests](../tests/settings.lua) cover the owner boundary, nested version, bank migration and unknown versions. |
| AE04–AE05 | Spending, opt-in and deferral | ADAPT | Check joint budgets, city errands, special mechanics, dungeon decisions and [global holds](decisions/022-settings.md). Retain loss guards. |
| AE06 | Manual destination and scope | EXTEND | Save a validated travel request. Reuse guide guards only on explicit selection. Keep the full dashboard available. |
| AE07 | Stability and performance presets | IMPLEMENT | [Recovery](../tests/recovery.lua), [scheduler](../tests/settings.lua) and [dashboard](../tests/dashboard.lua) simulations. Live timing remains blocked. |
| AD01–AD03 | Loaded quest IDs, current and lifetime counts, reasons | EXTEND | [QuestDB guard](decisions/021-dashboard.md) borrows sorted IDs, reuses ledger policy and includes the unassigned map. No complete public enumeration. |
| AD04–AD05 | Visit readiness, return gates, shopping and decisions | ADAPT | [Packaged tests](../tests/dashboard.lua) check review inputs, log needs and stale reports. Live recommendations remain blocked. |
| AD06 | Lazy native controls and bounded work | IMPLEMENT | [Replay](../tests/dashboard_replay.lua) checks eight reusable rows, lookup by ID and full traversal under both manifests. Timing overruns remain open. |
| AD07 | Independent guide operation | REUSE | [Pinned engines](../tests/replay_spike.lua) advance an ordinary guide without a dashboard. Client rendering remains unverified. |
| D01–D09, W01–W07 | Project workflow | REUSE | Contract and reporting forms established in [Phase 00](phases/00.md). |
| R01, S01, I03 | Compatibility | ADAPT | [Two Polestar pins](research/release.md) share a version but disagree on snapshot and pack support. Check each callable. |
| R02, P03–P09 | Free Mode | ADAPT | [Log-driven planner](research/quest-data.md) offers grouping and replan patterns. Its hint filters omit grey and unseen quests. Keep the existing tab intact. |
| R02, P04–P09, I01 | Complete public catalog enumeration or unrestricted private access | BLOCKED | [6,197 shared IDs](research/release.md) and 31 prerequisite discrepancies. No complete public enumeration verified. H06 covers one isolated read-only exception. |
| R02, I08 | Forge | ADAPT | [Build and validation stages](research/quest-data.md) demonstrate provenance and gate checks. No compiler requirement for dynamic guides. |
| R03, I03 | RegisterPack | REUSE | [Separate pack contract](research/polestar-api.md) only if a compiled pack is needed. Skip for dynamic Lookup. |
| R03, P11, I01 | RegisterGuide and Lookup | EXTEND | [Register a new planner kind](research/polestar-api.md) and submit a fresh guide. No core modification. |
| R03, I03 | Guides and Pins.OnWorldClick | BLOCKED | [Internal tables and filters](research/polestar-api.md) lack public stability. Exclude from runtime dependencies. |
| R03, P15 | Engine and API.ReplaceSteps | REUSE | [SetGuide and public refresh](research/polestar-api.md) only. Reject invalid inputs and defer busy requests. Manual test tasks provide checkmarks. Notes provide instructions only. |
| R04, P03, P12 | Travel | REUSE | [Nav API v1](research/polestar-api.md) estimates and owner-scoped targets. Preserve other owners and unknown costs. |
| R04, I11–I12 | Scheduler | ADAPT | No public engine queue verified. The [companion](decisions/009-scheduler.md) uses native events and a temporary frame callback. |
| R04, I10 | UI | REUSE | [Guide window](research/polestar-api.md) for playback. Supply localized companion text and separately retain unresolved work. |
| R05, P01–P02, I02, S02 | Character state | REUSE | [Native ID, log, skill and reputation reads](research/character-auction.md). Build 70790 is a reference. Installed build unknown. |
| R05, P13–P14 | Items, bank and auctions | ADAPT | [Demand and supply](research/character-auction.md) are separate. Public item checks cannot prove disposal safety. Native results may be incomplete. |
| R06, S03, P13 | Magic Magnat | ADAPT | [Registration sequence](research/magic-magnat.md) is informative. Avoid internal hooks and distinguish API refusal from call failure. |
| R06, S03, P03–P12 | Every Quest | ADAPT | [Injected planner state](research/every-quest.md) and exclusion reports. Its level-60 scope removes profession and repeatable content. |
| R06, I04–I06 | QuestieDB | OPTIONAL SUPPLEMENT | [Contracts and rights](research/quest-data.md) differ across pins. Direct reuse and redistribution remain blocked pending a justified gap and clearance. |
| S05, I05, G04, G05 | External ForeverDB importer | BLOCKED | [Four residual sightings](phases/06.md) warranted public documentation review only. No documented server rule for the target build. No API call, paid plan or export. |
| R07, P04, P10, P15 | Coverage and loss policy | IMPLEMENT | [Existing warning filters](research/character-auction.md) suppress some irreversible losses. [Separate ledger and warnings](decisions/001-integration.md) remain necessary. |
| A01, I08, S04 | Upstream build patterns | ADAPT | [Decision 002](decisions/002-scaffold.md) records BigWigs Forever recognition, Atraeau TOC checks and Forge limits. No external build stack selected. |
| A02, I03, I10 | Standalone status | IMPLEMENT | [Read-only adapters](decisions/002-scaffold.md) check the reference build and public APIs independently. Both TOCs and locales tested in mocks. |
| A03, I01, P04 | Logical model and supplemental indexes | IMPLEMENT | [Field, edge and manifest contracts](decisions/002-scaffold.md) preserve conflicts and dangling IDs. Generation waits for an approved gap. |
| A04, I11–I12, P10 | Ledger, planner and UI | IMPLEMENT | [Runtime contracts](decisions/002-scaffold.md) define priorities and deferred states. The scheduler and ledger are available separately. Player planning remains a design. |
| A05, I07, I09 | Packaging and local deploy | IMPLEMENT | [One ZIP workflow](../README.md) with an exact file list and fresh-directory deployment. No uploads or game installation tested. |
| A06, W03 | Lint, fixtures and regression tests | EXTEND | [Source and packaged tests](phases/03.md) add Lua 5.1 checks and disposable filesystem fixtures to the Python suite. |
| A07, W03 | CI | REUSE | [Local check command](../README.md) shared with the read-only workflow. No secrets or release job. |
| A08, I06–I07 | License and secret exclusions | IMPLEMENT | [Rights review](LICENSING.md) and tests cover package boundaries and ignored paths. Distribution remains blocked. |
| C01, C03, I04 | Forever reference | REUSE | [Matrix v1](research/forever-api.md) distinguishes 77 signatures, 15 inventory-only paths and three paths absent from both. The 50 event payloads are documented only. |
| C02, S02 | Loader and environment | ADAPT | [Scaffolds and examples](research/forever-tooling.md) support interface 16001 at the pin. Test both TOC filenames. Product, Lua runtime and startup sequence remain open. |
| C04, I02, P02–P14 | Player and world state | ADAPT | [Interpretation and live checks](research/forever-behavior.md) separate accessible state from partial logs, cached stock, unavailable prices, estimated transit and stale lockouts. |
| C04, I11–I12 | Timing and profiling | REUSE | [Native callbacks and clocks](research/forever-behavior.md) are candidates. Budget, units and callback delivery require live evidence. |
| C05, C06 | Compatibility evidence | IMPLEMENT | [Optional standalone probe](probe.md) records bounded observations without player records. Its mock results validate only probe behavior. |
| C06, S02 | Live compatibility sign-off | BLOCKED | No target client capture. Keep mismatches and missing observations explicit. |
| T01, I03 | Load and detect | ADAPT | [Optional host](phases/04.md), safe absence, API checks and a session listener for observed guide IDs. |
| T02, R03 | Publish one chapter | EXTEND | [Lookup v1](research/polestar-api.md) builds our registered test guide. No direct registry writes. |
| T03, R04 | Retain progress | REUSE | [Real ReplaceSteps replay](phases/04.md) keeps the first manual tick and second live step on both pins. One deferred busy retry. |
| T04, I01 | Test navigation | REUSE | [Public Nav v1](research/polestar-api.md) estimates an explicit point and sets a target only when idle. Cancellation requires matching ownership. |
| T05, R02 | Return and Free Mode isolation | IMPLEMENT | [Session return point](phases/04.md) from GUIDE_CHANGED. Refuse active Lookup origins, preserve the separate Free tab. No persistence or private runtime calls. |
| T06, S01–S02 | Live integration | BLOCKED | [Checklist](integration.md) supplied. Engine replay under stubs cannot certify client behavior. |
| Q01, I01 | Forge publication | REUSE | [Polestar's checked-in JSONL](research/inventory.md) has 15 tables, field schemas and manifest hashes. Keep build 71346 separate from Codex 70888 and client reference 70790. |
| Q02, P04 | Quest set union | IMPLEMENT | [6,593 IDs](phases/05.md) preserve 396 without primary rows, including explicit removals and unresolved links. No observed ID discarded. |
| Q03, Q04 | Catalog readers | ADAPT | [Offline decoders](research/inventory.md) preserve source counts, typed endpoints, goal modifiers, gate direction, high masks and unencoded values. No runtime registration. |
| Q05, P11 | Position and instance evidence | ADAPT | Match ToUiMap geometry, preserve unmatched points and compare all journal pages, marks, attunement steps and gear flags separately. |
| Q06, W07 | Regression and accounting checks | EXTEND | Share release pins with Phase 01, compare [coverage](inventory-coverage.json), verify counts and independently reconstruct the output ID set. |
| Q04, P04, S02 | Server disable list, full raw flags and character availability | BLOCKED | No complete upstream cache or live client. Record corrections and hidden entries with unknown server state. No new supplement or runtime dependency. |
| G01, I01 | Data reuse | REUSE | [Field decisions](research/gaps.md) distinguish Q/C/F evidence, native observations, derivations, optional sources and manual review. |
| G02, Q02 | Reconcile gaps | EXTEND | Recheck ledger digests, absent fields across catalogs and all 16 unmatched targets in tools/gaps.py. |
| G03, S02 | Resolve disputed records | BLOCKED | Keep the 31 prerequisite disputes, unknown availability and missing server facts visible. Require build-specific evidence for corrections. |
| G04, G05, I06 | Provider evaluation | ADAPT | [Documentation, cost and notices](research/gaps.md) distinguish NYI, player observations and server policy. Conditional redistribution terms leave [clearance](LICENSING.md) open. |
| G06, I07 | Offline independence | IMPLEMENT | Reject provider access in the register. Test the packaged TOCs without an importer, paid service or key. |
| M01, A04 | Logical records and field vocabulary | IMPLEMENT | [Version 1](model-v1.json) describes the checked immutable records and fields. Compare the [current version](model-v2.json) in CI and check original field types. |
| M02, Q02, Q03 | Typed Polestar references | REUSE | Read quest IDs, objective positions, actor and item namespaces, journal keys and UI maps from pinned evidence. Explicitly retain unresolved references. |
| M03, G01 | Field provenance | EXTEND | Require source, revision, build or explicit absence, schema, rights, locator, transformation, basis and confidence. Keep scope and time for observations. |
| M04, Q04 | Requirements and observed order | ADAPT | Preserve source-specific groups. Keep earlier observations, exclusions and breadcrumbs separate from blocking prerequisites. |
| M05, Q05 | Coordinates and travel | ADAPT | Convert UI percentages to fractions. Check frame, map membership, finiteness and bounds. Preserve unknown cost. |
| M06, G03 | Evidence and correction review | IMPLEMENT | [Conflict tests and replay](phases/07.md) keep contradictory groups and nine correction proposals with their original facts. |
| M06, S02 | Apply disputed data to characters | BLOCKED | No target installation or authority to settle conflicting builds. No player ledger or eligibility decisions. |
| H01, M02–M04 | Source predicates | REUSE | Read the [normalized Phase 05 groups](research/inventory.md). Preserve original evidence, unsupported fields and source-specific omissions through the Phase 07 review. |
| H01, H02 | Gate evaluation | ADAPT | [Decision 004](decisions/004-dependency-graph.md) maps QuestDB.CheckAvailable and Codex.Quest to three-valued predicates. Use standing and points separately. Omitted player signals stay unknown. |
| H03, H04 | Cycles and unlocks | IMPLEMENT | Resolve satisfiable branches before identifying cyclic components. Recompute affected statuses from observation differences and reverse indexes across zones. |
| H05, P06–P07 | Loss warnings | EXTEND | Preserve risky branches skipped by upstream hint filters. Check accept and turn-in separately, including held windows, directional exclusions, downstream links and repeatability. |
| H06, I03, I10 | Player-requested choice check | ADAPT | Private 0.5.1 Codex.IsLoaded(), Meta(), Quest(id) and Names.Ready() guards. Two reads for a pair or at most 13 for a single quest. [Replay both locales](phases/08.md) and degrade to unknown. |
| H07, G03 | Relationship audit | EXTEND | Verify the master digest, predicate counts, directional closures, separate breadcrumbs and unknowns. Keep unreviewed sources outside the graph. |
| H02, H05–H07, S02 | Live loss guarantees | BLOCKED | No target client, authoritative server gates or comprehensive in-game reverse index. The advisory command cannot prevent a manual or automated action. |
| L01, M05 | Coordinates and heights | REUSE | [Existing typed positions](decisions/003-logical-model.md), live and Era frames and Codex heights. Keep missing or out-of-range values separate. |
| L02, P11 | Place hierarchy | ADAPT | [Compiled guide and instance evidence](decisions/005-geography.md) separate named stops, floors and wings. Radius overlap alone cannot establish access. |
| L03, Q03 | Area and actor indexes | EXTEND | Reopen the pinned Codex records to recover exact sources, gates and alternative spawns omitted from the inventory summaries. Check [reverse links](phases/09.md) including object interactions. |
| L04, G03 | Alternatives and corrections | ADAPT | Inspect the release's 319 place records separately. Keep source, faction, target, order and unmatched references. No automatic overrides. |
| L05, R04 | Door and floor checks | REUSE | [Polestar mesh replay](cluster-inspection.md) runs its own Lua harness at the release pin. Check both endpoints. Keep shifted departures out of accepted walks. |
| L06, W03 | Offline inspection | IMPLEMENT | Deterministic area, quest and actor queries plus the [reviewed report](cluster-inspection.md). Reproduce from local data only. |
| L02, L05, S02 | Complete subzone and live walking coverage | BLOCKED | No universal indoor assignments or live position evidence. Unverified paths stay unknown. |
| J01, M02 | Item and quest identities | REUSE | [Phase 05 master](research/inventory.md), Polestar's item and recipe records, and [typed references](decisions/003-logical-model.md). |
| J01, J04 | Source conditions | EXTEND | Reopen [source-specific fields](decisions/006-acquisition.md) absent from entity summaries. Keep seller gates, reward choices and conflicting rates separate. |
| J02–J03, P13 | Stock and exchange | ADAPT | Apply [client observation rules](research/character-auction.md) and Polestar binding rules to scoped offline observations. Require usable stock and explicit exchange evidence. |
| J05–J06, P14 | Profession paths and consumption | ADAPT | Join node IDs, guide goals, recipe links and disenchant bands. Preserve [unknowns and independent ways](phases/10.md) without changing professions. |
| J01–J06 | Item inspection | IMPLEMENT | [Lookup and offer tests](../tests/test_acquisition.py) cover typed costs, unknowns, held or completed gates and skill alternatives. |
| J02–J06, S02 | Live supply and restrictions | BLOCKED | No observed target client, fresh stock, actual trade or market terms, comprehensive specialization rules or proof of item disposal safety. |
| K01–K02 | Instance maps and quest roles | REUSE | [Pinned Polestar journal and actor tables](decisions/007-instances.md), typed geography and Phase 05 associations. [Counts by key](instance-coverage.md) preserve two additional raid leads. |
| K02–K03 | Wing, roster and chain evidence | ADAPT | [Offline reader](../tools/instances.py) retains object encounters, optional targets, exterior work, alternatives and unplaced quests. Actor flags do not prove hostility. |
| K03–K04 | Character preparation | EXTEND | Reuse graph checks and add entry history, door-specific keys, party coverage, historical availability and fresh encounter observations. [Fixtures](../tests/test_visits.py) simulate player state. |
| K05–K06 | Repeat visits and consolidation | IMPLEMENT | [Conditional proofs](../tools/visits.py) and [Forever examples](instance-audit.md) distinguish forced re-entry, a possible shared visit and unresolved work. |
| K01–K06, S02 | Live instance coverage | BLOCKED | [Phase 11](phases/11.md) lacks client verification of encounter state, resets, current openings, omitted raid details and exhaustive server spawns. No third-party supplement used. |
| N01, N02 | QuestDB raw access | REUSE | [QuestRecord and LuaChunks](decisions/008-runtime-access.md) decode on demand. Leave pack loading and weak caching with Polestar. |
| N01–N02 | Reader readiness | ADAPT | [QuestData.lua](../addon/PolestarCompanion/QuestData.lua) requires a finished client load, enabled state and matching metadata and layout. Bound every group and copy returned IDs. |
| N03 | Missing reverse metadata | EXTEND | [Local compiler](../tools/runtime_index.py) retains 78 additional dependency links. Preserve competing predicates and unresolved references. Exclude both encodings from deployment. |
| N04–N06 | Build and verification | IMPLEMENT | [Manifest](runtime-manifest.json), restricted allowlist and [full 0.5.1 replay](../tests/verify_runtime.py) test reproducibility, loading, read costs, cache behavior and retention. |
| N04–N06, S02 | Distribution and live measurements | BLOCKED | A local Lua benchmark cannot establish client frame costs. The data pack lacks a build stamp. Additional data redistribution has no approval. |
| B01, B04, B05 | Event delivery, combat and clock | REUSE | [Pinned declarations](decisions/009-scheduler.md) and [input verification](../tests/verify_client.py) cover 14 events, secret values, player combat and millisecond timing. |
| B01, B02 | Burst coalescing and local work | ADAPT | Follow the private Tracker and QoL patterns without importing either. [Burst fixtures](../tests/scheduler_bursts.lua) trap catalog calls on movement and kills. |
| B02, B03 | Cancellation and publication | IMPLEMENT | [Scheduler.lua](../addon/PolestarCompanion/Scheduler.lua) bounds dirty IDs, retains invalidations across restarts and swaps one complete draft at the current generation. |
| B04, B06 | Recovery and cost measurement | EXTEND | [Packaged tests](../tests/scheduler.lua) exercise interruptions. The [runtime replay](../tests/scheduler_bench.lua) measures real QuestDB reads inside simulated frames. |
| B05, B06, S02 | In-game execution and timing | BLOCKED | A matching client and a planning worker are needed for the [live checks](integration.md). Continuous changes can postpone publication. |
| V01–V06, I02 | Active character observations | REUSE | [Native functions](research/forever-api.md) supply scoped values. [Character inputs](decisions/010-character-state.md) include money, bind location and spellbook checks. |
| V02, V03, V05 | Polestar state | ADAPT | Keep positive guide API v1 quest observations separate. Follow the host's numeric skill lookup and bank subtraction patterns. Never read a private saved character table. |
| V04, V06, V07 | Local persistence and changes | IMPLEMENT | [Character.lua](../addon/PolestarCompanion/Character.lua) checks the schema and owner and invalidates by domain or ID. [Observations.lua](../addon/PolestarCompanion/Observations.lua) handles current and stale reads. |
| V01–V08 | Integration and verification | EXTEND | Two opt-in status queries, [packaged scenarios](../tests/character.lua), pinned client checks and [upstream replay](../tests/replay_spike.lua). |
| V01–V08, S02 | Live compatibility | BLOCKED | Confirm actual build, bank enum, profession slots, recipe fields, group size, saved instance shape and event delivery in the [client](integration.md). |
| E01, E02, E05 | Catalog and character inputs | REUSE | [Inventory](research/inventory.md), scoped observations and Polestar player mask conversion under the existing version guards. |
| E02–E04 | Eligibility and history | ADAPT | [Dependency rules](decisions/004-dependency-graph.md) inform the Lua gates. Scope native completion, observed hand-ins, visible offers and session disablement separately. |
| E01, E06–E08 | Map and delta verification | EXTEND | [Release replay](../tests/ledger_replay.lua) checks the real readers against each inventoried ID. [Map reconciliation](../tools/ledger.py) is reproducible. |
| E02–E08 | Ledger and status explanations | IMPLEMENT | [Ledger.lua](../addon/PolestarCompanion/Ledger.lua) evaluates current and lifetime outcomes and replaces each ID's contribution once. No profession changes or quest actions. |
| E01–E08, S02, P04–P07 | Live universe and personal completion percentage | BLOCKED | The [fixture gate](phases/15.md) cannot confirm installed rules, full histories, reset windows or the server disable list. |
| F02–F05 | Eligibility, resources and observed state | REUSE | [Ledger](decisions/011-ledger.md) and [character reads](decisions/010-character-state.md) supply current gates, active objectives, carried amounts, money, skill and group size. |
| F02–F05 | Acceptance and acquisition constraints | ADAPT | [Source review](decisions/012-actions.md) preserves missing limits and separates offer terms from player resources. Require proof for comparable log counts, specific slot needs and loss review. |
| F06, F07 | Scheduled publication | EXTEND | [Scheduler](../addon/PolestarCompanion/Scheduler.lua) validates the last candidate and generation before replacing the old result. A refusal leaves the last plan stale. |
| F01–F07 | Typed actions | IMPLEMENT | [Actions.lua](../addon/PolestarCompanion/Actions.lua) defines 13 data-only requests, preconditions, cost units, possible effects and explicit refusals. [Fixtures](../tests/actions.lua) cover both manifests. |
| F02–F07, P10, P15 | Live recommendations and irreversible safety | BLOCKED | No complete live provider of target, availability, inventory fit or loss evidence. Keep guide automation disconnected and [client checks](integration.md) open. |
| U01, U02 | Objective membership and progress | REUSE | [Area keys and slots](decisions/005-geography.md), [character observations](decisions/010-character-state.md) and [quest ledger](decisions/011-ledger.md) keep geography separate from live progress. |
| U03–U05 | Preparation and visit boundaries | ADAPT | [Upstream evidence](decisions/013-readiness.md) for grouped opportunity costs, level deferral and commitment. Keep measured time, pickup eligibility and unconfirmed effects separate. |
| U01, U05, U06 | Input validity | EXTEND | A ledger row can identify one necessary predecessor. A character observation stamp invalidates a batch if a fact changes. [Replay](../tests/verify_readiness.py) reconciles all 111 area keys. |
| U02–U07 | Area review and return triggers | IMPLEMENT | [Readiness.lua](../addon/PolestarCompanion/Readiness.lua) classifies objectives, compares joint costs, fixes a cutoff and records a reason to return. [Mine tests](../tests/readiness.lua) cover both manifests. |
| U01–U07, P11, P12 | Live area recommendations | BLOCKED | No complete live join from area to objective, safe pickup and priced detour. Keep [client verification](integration.md) and distribution open. |
| X01–X03 | Quest and access evidence | REUSE | [Instance inventory](decisions/007-instances.md), character reads, ledger and area classifier. [Pinned replay](../tests/verify_dungeons.py) checks the selected tasks independently of leveling guide omissions. |
| X03–X05 | Preparation and visit order | ADAPT | [Polestar pickup, attunement and run logic](decisions/014-dungeons.md) informs the distinction between carried items, key goals, handoffs and a possible return. No additional private host calls. |
| X02, X04 | Deliveries without objective rows | EXTEND | [Readiness.lua](../addon/PolestarCompanion/Readiness.lua) checks active, nonfailed, complete and ready state for explicit hand-ins. A valid empty objective list is allowed. |
| X02–X07 | Dungeon planning | IMPLEMENT | [Dungeons.lua](../addon/PolestarCompanion/Dungeons.lua) reviews ordered work, keys, group and save compatibility. [Packaged tests](../tests/dungeons.lua) exercise deferred and opportunistic visits with reasons. |
| X01–X07, P09, P12 | Live dungeon advice | BLOCKED | No complete live provider for task assignment, access, group intent or encounter resets. [Client checks](integration.md) and [distribution](LICENSING.md) remain open. |
| Y01–Y06, P13–P14 | Player evidence and source identity | REUSE | [Character reads](decisions/010-character-state.md), [item source replay](decisions/006-acquisition.md) and shared action slot arithmetic. |
| Y02–Y04 | Gathering and price checks | ADAPT | Apply [Polestar method distinctions](decisions/015-materials.md) with current skills, complete observed terms and separate estimates. |
| Y04–Y05 | Market invalidation | EXTEND | Track open, close and both search result events on the existing listener. Keep historical bank counts out of supply. |
| Y05–Y07 | Combined acquisition | IMPLEMENT | [Compare bounded plans](phases/19.md) with one budget, shared legs, whole lots, input reservations and compatible slots. |
| Y01–Y07, P13–P15 | Live sourcing | BLOCKED | No complete live provider of spends, current offers, routes, risk and slot compatibility. [Client checks](integration.md) remain open. No purchase automation. |
| Z01, Z07, I01 | Navigation and handoffs | REUSE | [Polestar Nav API v1](research/polestar-api.md), [character state](decisions/010-character-state.md), [ledger](decisions/011-ledger.md) and [delivery checks](decisions/013-readiness.md). |
| Z02–Z05 | Route evidence | ADAPT | [Travel and Transit](decisions/016-travel.md) distinguish known flights, faction, transfers, personal returns and transit waits. Require separate access evidence. |
| Z02–Z03 | Travel observations | EXTEND | Read mount usability, Hearthstone wait and spell availability for a selected leg. Keep observations local. |
| Z05–Z07, P11–P12 | City batching | IMPLEMENT | [Compare journeys](../addon/PolestarCompanion/Travel.lua) with [one grouped visit](../addon/PolestarCompanion/City.lua). Hold locked work and list training separately. |
| Z01–Z07 | Live journeys | BLOCKED | No complete live provider of connections, access, prices, stop order or schedule. [Client checks](integration.md) and distribution gates remain open. |
| O01, O05 | Character gates and incremental observations | REUSE | [Ledger](decisions/011-ledger.md) owns credit, current eligibility and watched facts. [Scheduler](decisions/009-scheduler.md) can cancel partial work. |
| O03, O04, O06 | Shortlists and journey comparisons | ADAPT | [Polestar ordering and routing](decisions/017-planner.md) inform grouping, numeric ties and lookahead. Score expected seconds after safety and first credit. |
| O02, O05 | Global loss witnesses | EXTEND | Reuse the exact rule from each ledger refresh. Index closures, active requirements and conditional successors across map boundaries. |
| O03, O04, O06, O07 | Bounded advisory selection | IMPLEMENT | [Planner.lua](../addon/PolestarCompanion/Planner.lua) indexes each level, reserves a place for overdue work and explains holds, costs and ordering. [Offline comparisons](phases/21.md) retain every ID. |
| O01–O07 | Live recommendations | BLOCKED | No complete live rule, safety, placement and cost provider. [Client checks](integration.md) must measure refresh, memory, frame cost and route accuracy. |
| AA01, AA06 | Live objective evidence interface | REUSE | [Readiness](decisions/013-readiness.md) and [character reads](decisions/010-character-state.md) classify accepted slots and invalidate old observations. |
| AA02–AA04 | Source sharing, uncertainty and cost | ADAPT | [Polestar hunt and field logic](decisions/018-objectives.md) informs source grouping and selection. Require explicit chance ranges and sharing evidence. |
| AA05 | Directed mesh walks | EXTEND | [Walk replay](../tools/walks.py) independently queries outbound paths. Reject a shifted mouth or unsuitable floor. |
| AA02–AA07 | Local camp decisions | IMPLEMENT | [Objectives.lua](../addon/PolestarCompanion/Objectives.lua) prices alternate work, keeps commitments, checks exits and supports one step at a time. |
| AA01–AA07 | In-game guidance | BLOCKED | No complete live source, rate, access or attempt provider. [Client checks](integration.md) remain open for objective types, shared credit, exits and frame costs. |
| AB01–AB03 | Quest state and safety | REUSE | [Character observations](decisions/010-character-state.md), [ledger](decisions/011-ledger.md) and [action checks](decisions/012-actions.md) establish credit, capacity and loss risk. |
| AB03, AB04, AB06 | Timers, escorts and route changes | ADAPT | [Polestar behavior](decisions/019-recovery.md) informs deadline tracking, escort protection and the minimum savings needed to switch stops. |
| AB01–AB03, AB06 | Recovery evidence and invalidation | EXTEND | [QuestDB reads](../addon/PolestarCompanion/QuestData.lua) expose time limits and starter items. Character events and [scheduler checks](../addon/PolestarCompanion/Scheduler.lua) invalidate stale actions. |
| AB01–AB07 | Recovery decisions and manual guidance | IMPLEMENT | [Recovery.lua](../addon/PolestarCompanion/Recovery.lua) reviews up to eight proposed quest actions and explains holds in English and German. [Offline scenarios](phases/23.md) check both manifests. |
| AB01–AB07 | Live recovery recommendations | BLOCKED | No complete live provider for mechanics, routes, sightings or event windows. [Client checks](integration.md) remain open for timer units, event delivery and performance. |
| AC01, AC02, AC05 | Guide, navigation and progress | REUSE | [Polestar v1](decisions/020-native-guide.md) supplies native goals, waypoints, map pins, step tracking and tab selection. The scheduler supplies a checked action. |
| AC03, AC04 | Step identities and replacement | ADAPT | Scope ambiguous native goals by objective slot or typed action. Replace all rows together and keep accepted progress under Polestar's remapping rules. |
| AC01, AC05 | Shared host session | EXTEND | The [version checks and listener](../addon/PolestarCompanion/Adapters.lua) serve both the spike and normal playback. Other Lookup tabs and external navigation targets stay protected. |
| AC02–AC06 | Advisory chapter and commands | IMPLEMENT | [Guide.lua](../addon/PolestarCompanion/Guide.lua) converts one immediate action and selected trackers to at most eight rows. Use manual tasks in both locales for decisions and unsupported operations. |
| AC07 | Installed-client behavior | BLOCKED | [Packaged tests](../tests/guide.lua) and [pinned replays](../tests/replay_spike.lua) passed. The [live checklist](integration.md) awaits client evidence. No live plan provider is enabled. |

## Immutable source references

- [Polestar release v0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) • [artifact comparison](research/release.md).
- [Magic Magnat v1.5.15](https://github.com/Eldengrove/MagicMagnat_InSiteGuide/tree/f4dc7d8ddbe13bf97ee9daf46adef135341e7de8) • GPL-3.0-only.
- QuestieDB [1.1.5](https://github.com/Questie/QuestieDB/tree/47a4756b775e8c73687fd3066d6c13f0bc43a55e) and [1.1.17](https://github.com/Questie/QuestieDB/tree/f310acfb7b5ab4b07231596264d84e75794ecbc8) • file-specific terms and unresolved historical rights.
- [Polestar development](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) • LICENSE GPLv3, see LICENSE-EXCEPTION.md and THIRD_PARTY.md before reuse. addon/Polestar/Polestar.toc declares interface 16001.
- [Atraeau](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) • docs/api.json records 1.60.1 build 70790, interface 16001. The exporter sets the wow_classic_beta label literally. No root license found. Reference only. No live build confirmed.
- [Every Quest](https://github.com/bmagic/every-quest/tree/9ced8e590eca24b54bc8b4a5c19095811a4d7410) • LICENSE GPLv3. Review NOTICE.md separately for data terms.
- [BigWigs](https://github.com/BigWigsMods/packager/tree/e45e037683fa92761a836be9f35833248e813c16) • release.sh:12–28 contains an Unlicense dedication for the script.

## Web observations

SHA-256 identifies the fetched response. Dynamic pages may change. Public availability alone grants no redistribution rights. The [Phase 06 review](research/gaps.md) pins three additional public pages and examines ForeverDB terms. Other website terms remain unverified.

| Source | SHA-256 | Observation |
|---|---|---|
| [Polestar](https://polestar.guide/) | d531167b596c1402ae9b8cfbe441cac60c1a3d5acca11ab1ae35e1255a95bfbf | Leveling guide landing page |
| [Atraeau](https://atraeau.github.io/WoW-Addons/) | 548267fb357a1e117d2979a00f6971f8c5f084c7c93acc7e469c1cd0db1c7c5f | Forever API reference |
| [API export](https://atraeau.github.io/WoW-Addons/api.json) | 7eddf516c84021f5904723960075f0f184c70751c009e3ae8962c208518a15f2 | Byte hash matches pinned docs/api.json |
| [Magic Magnat](https://www.curseforge.com/wow/addons/magic-magnat-for-polestar) | f71d093522df9e7b06d565caa84d113cf90ca1ceab057f5316f16abae29e27dc | Listing reports GPLv3. Tagged source inspected, ZIP equivalence unverified |
| [Warcraft Wiki](https://warcraft.wiki.gg/wiki/World_of_Warcraft_API) | 3348945447bdad508a057c12f42b799f7ad29f35d0871a7ffdc8726fd23991a7 | General API index, Forever compatibility unknown |

For each future field record source, revision, path or signature, license, build, transformation, conflicts and validation fixture. Keep missing or conflicting data visible until resolved.
