# Polestar Completionist • Phase 04

**Offline integration gate passed.** [The spike](phases/04.md) registered a two-step test guide and preserved manual progress on both pinned Polestar engines under simulated client conditions. The [requirements register](REQUIREMENTS.md) tracks 75 obligations, 38 verified, 36 planned and one unknown target-build comparison (S02).

## What changes the design

- `/pcspike` is opt-in. The companion listens for a previous ordinary guide, protects active Lookup and Free Mode tabs and requires idle navigation before guide changes. `/pcstatus` remains available without Polestar.
- Manual `task` goals carry checkmarks. Informational notes alone cannot demonstrate progress. The test chapter uses fresh step tables, stable goal identities and a single bounded retry for busy updates.
- The [Atraeau export](research/forever-tooling.md) supports interface 16001 for 1.60.1 build 70790. Its product name is hardcoded. Confirm the installation channel, build, selected TOC, Lua and load order in the target client.
- The [observation rules](research/forever-behavior.md) keep names, signatures, registration, delivery and usable data separate. Matrix v1 covers 95 function paths and 50 events. All live outcomes remain unknown.
- The [0.5.1 catalogs](research/release.md) contain the same 6,197 IDs. Prerequisite groups differ for 31. Preserve competing facts and avoid presenting this count as a completion target.
- Both source revisions report guide API v1. Only the development pin provides GetProgressSnapshot and accepts pack format 14. Use [documented calls](research/polestar-api.md) and check availability individually.
- Existing filters can hide grey quests, zero-XP losses and entire professions. Retain exclusions, unknowns and risk warnings independently of what the player routes.

## Scope and non-goals

The companion will help WoW Forever players preserve quest opportunities across both factions, all supported characters and all levels. It will use Polestar for guides and travel and the client for live observations. Completion takes priority over speed. Exclude forced profession changes, automated protected actions, Polestar core edits and runtime web services. The integration test uses documented guide and navigation APIs only. The [diagnostic probe](probe.md) stays separate. There is no quest planner or player storage yet. [Decision 001](decisions/001-integration.md) keeps the quest ledger independent of guide playback.

## Acceptance gates

1. Contract — map each clause to a unique ID and observable method. Review the mapping manually and run the documentation suite.
2. Source readiness — before relying on an integration, verify revision, license, target build, signature and fallback. Open for client observations, catalog coverage and third-party rights.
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

[Phase 00](phases/00.md) established the contract. [Phase 01](phases/01.md) documented upstreams. [Phase 02](phases/02.md) audited client APIs. [Phase 03](phases/03.md) set up the [scaffold and architecture](decisions/002-scaffold.md). [Phase 04](phases/04.md) added addon/PolestarCompletionist/Spike.lua, tests/{spike.lua,replay_spike.lua,verify_spike.py}, docs/integration.md and the phase report. Updated both addon TOCs, tools/addon.py, tests/{test_addon.py,test_contract.py}, README.md and docs/{STATUS,CAPABILITIES,REQUIREMENTS,LICENSING}.md.

- `python3 -B tools/addon.py check` passed 22 Python tests, syntax and lint on 13 Lua files, and all packaged Lua fixtures.
- `GIT_NO_LAZY_FETCH=1 python3 -B tests/verify_spike.py ../scratch/polestar` passed real engine registration, replacement, checkmarks, navigation ownership, return and Free Mode coexistence on both pins under WoW stubs.
- `python3 -B tests/verify_client.py ../scratch/WoW-Addons` and `GIT_NO_LAZY_FETCH=1 python3 -B tests/verify_upstreams.py ../scratch` passed the earlier comparisons.
- `unzip -t dist/PolestarCompletionist.zip` passed all five files. `cmp AGENTS-template.md AGENTS.md` and `git diff --cached --check` passed.

The next phase can begin on independent work. The [live checklist](integration.md) remains pending. Installed behavior, catalog coverage, performance and [distribution rights](LICENSING.md) stay open. No full planner or release.
