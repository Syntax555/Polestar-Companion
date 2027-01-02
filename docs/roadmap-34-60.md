# Polestar Companion • conditional roadmap, Phases 34–60

Phases 34–37C follow the supplied briefs. The playable alpha is blocked at 37B. Phase 37C prepared a private diagnostic candidate only. Any further Speed work needs a separate brief and must remain independent and offline. Numbers from 38 onward are provisional. Reconcile each with the owner's next brief before work begins. Every row depends on the preceding gate or an explicitly recorded independent-work exception. The [contract](../AGENTS.md), [policy decision](decisions/030-companion.md) and [EX requirements](REQUIREMENTS.md) apply throughout.

## Prerequisites for further work

Start with the [Phase 37C decision](phases/37C.md), [live blockers](phases/37B.md), [worker boundaries](decisions/035-completionist-worker.md), [ownership map](decisions/034-shared-engine.md), [storage decision](decisions/032-companion-identity.md) and [implementation inventory](handoff-34.md). Keep [one active policy](decisions/030-companion.md) with shared facts and invariants. Recheck the branch, working changes, repository identity, owner-supplied link, manifests and reader digests. Require a reproducible package and green Completionist baseline. Preserve the new loader ID, both TOCs and existing command and guide identities. Require live verification of migration, rollback and single-install behavior before general adoption. No project ID, supported build or release license is established. These unknowns permit independent design and offline tests only.

Keep the following evidence gaps visible from the start. The references for client, QuestDB, Codex and Forge have different build evidence. Quest 2607 lacks XP in the regional sources. Simulated external XP, flat reputation gains, costs, level 60 and arrival assumptions do not establish live behavior. Hold missing rewards, dependencies, objectives, access and confidence as unknown. Do not copy upstream datasets into the addon.

## Proposed sequence

| Phase | Deliverable | Evidence needed to proceed |
|---|---|---|
| 34 | Handoff and regression baseline | Reproduce Phase 33, both TOCs and AM01–AM07. |
| 35 | [Completionist live readiness and integration gate](phases/35.md) | Verify AN01–AN07 offline. AN08 remains open. Preserve install identity and storage. |
| 36 | [Polestar Companion branding and upgrades](phases/36.md) | Verify AO01–AO07 offline. Use `PolestarCompanion`, preserve Completionist decisions and keep AO08 pending. |
| 37 | [Shared engine and interchangeable policies](phases/37.md) | Verify AP01–AP08 offline. Keep live recommendations, Speed and guide writes from the planner disabled. |
| 37A | [Opt-in Completionist worker and controls](phases/37A.md) | AQ01–AQ08 cover development only. No live approval profile ships. |
| 37B | [Supported-client and performance gate](phases/37B.md) | AR01–07 cover offline evidence. AR08 remains PENDING. [Public build 71619](build-matrix-37B.md) differs from reference 70790. No live profile. |
| 37C | [Private Developer Preview](phases/37C.md) | AS01–06 cover the offline package. [Release and feedback](release-37C.md) remain separate from Speed. AS07–08 pending. No public release, tag or playable build. |
| 38 | Character observations | Use the shared engine on a separate development line. Preserve the reviewed snapshot. Gate level, XP, target and readiness updates by capability, freshness and identity. Exercise invalidation and reload. |
| 39 | Reward estimates | Distinguish observed, modelled, disputed and absent XP, reputation and unlocks. Check cap and boundary levels. |
| 40 | Activity costs | Validate pickup, combat, loot, delivery, wait and travel estimates against identified evidence with uncertainty. |
| 41 | Segment feasibility | Check prerequisites, log space, party, capability, resources, access, closures and unknowns before valuation. |
| 42 | Goal selection | Compare default readiness priorities and strict leveling within Speed. Test opt-outs and conflicting goals. |
| 43 | Unlock valuation | Measure deferred benefit from chains, travel access, reputation, instances, materials and justified gear effects once each. |
| 44 | Candidate selection | Test retention before pruning against small exhaustive controls, stable ties and unchanged Completionist fairness. |
| 45 | Route comparison | Compare expected time to common goals over feasible segments. Include a counterexample to greedy XP/hour. |
| 46 | Local work and recovery | Preserve current commitments through noise. Replan on invalid evidence, hazards or material changes. |
| 47 | Area, city and instance coordination | Replay both mines, cross-zone pickups, one-time costs and optional group detours. Preserve player choice. |
| 48 | Cap and target transitions | Verify strict stop, continued readiness, optional cleanup, retained unknowns and no silent mode switch. |
| 49 | Preferences and migration | Round-trip legacy, invalid and future saves. Preserve credit, privacy, settings and explicit opt-ins. |
| 50 | Switching and scheduling | Cancel old work, refresh affected ranks and publish a single current plan under bounded CPU and memory. |
| 51 | Explanations and controls | Check enUS/deDE reasons, missed opportunities, reversible skips, holds, goals and warnings before decisions. |
| 52 | Paired simulation | Use matched seeds, starts, targets and resources. Report gains, time, loss, coverage, stalls and unknowns separately. |
| 53 | Worldwide regression | Reconcile all source IDs and rerun alternative starts, history and choice checks. Explain each changed outcome. |
| 54 | Integration rehearsal | Exercise one disabled-by-default provider, ownership, failure isolation and switch stress under mocks and pinned replay. |
| 55 | Live readiness review | Apply the checklist below. Block activation if evidence is missing. |
| 56 | Controlled client trials | With explicit opt-in on a verified build, check events, both policies, interruption, guide return and manual recovery. |
| 57 | Performance and compatibility | Profile idle, login, bursts, p95, worst frame cost and combined heap on both policies and switches. Resolve unsafe overruns. |
| 58 | Installation and distribution rehearsal | Check metadata, licensing, backup, rollback and one installed copy on actual Forever and the intended platform. |
| 59 | Release candidate audit | Reproduce package, locale and regression results. Document supported versions, limitations, privacy and outstanding risks. |
| 60 | Release decision | Require both verified modes, owner acceptance, rights, correct platform metadata and separate authorization for publication. |

## Before live recommendations at the proposed Phase 55 review

- Close S02 with the [client checklist](integration.md). Verify installed version, loader, locale, pack identity, schema, readable XP, cap, character flags, events, restrictions, persistence and fallback. Require evidence for each enabled operation.
- Keep all [396 unresolved records](world/unresolved.tsv) visible. Verify rule disagreements and reverse links before using them. Recheck 403 and 308 before 310, 410 and 431 before 409, and 813 before 812. The [55 possible losses](phases/32.md) are unresolved. Hold affected advice where safety remains uncertain.
- Require trustworthy location, directed entrance and exit, actual path, faction, group, instance, stock and price facts for the proposed segment. Verify reward modifiers and time estimates before Speed advice. A straight-line estimate cannot certify access.
- Demonstrate a single opt-in provider, dirty updates, cancellation, stale-plan rejection and atomic publication to an owned guide. Confirm no protected actions, background polling, telemetry or credit from ticks. Test the disabled path and safe return to the previous guide.
- Investigate callback stalls from [33](performance.tsv) and [34](phase34-performance.tsv). Measure both policies and switches. Keep live enablement blocked when the provider, client evidence or performance safety is missing. Release permissions remain a separate gate.
