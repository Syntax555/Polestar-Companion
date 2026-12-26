# Polestar Completionist • Phase 01

**Research gate passed.** The [capability matrix](CAPABILITIES.md) and [architecture recommendation](decisions/001-integration.md) support a separate quest ledger with advisory Polestar guides. [Phase 00](phases/00.md) established the contract. The [requirements register](REQUIREMENTS.md) now tracks 55 obligations, 17 verified, 37 planned and one unknown target-build comparison.

## What changes the design

- The [0.5.1 catalogs](research/release.md) contain the same 6,197 IDs. Prerequisite groups differ for 31. Preserve competing facts and avoid presenting this count as a completion target.
- Both source revisions report guide API v1. Only the development pin provides GetProgressSnapshot and accepts pack format 14. Use [documented calls](research/polestar-api.md) and check availability individually.
- Existing filters can hide grey quests, zero-XP losses and entire professions. Retain exclusions, unknowns and risk warnings independently of what the player routes.

## Scope and non-goals

The companion will help WoW Forever players preserve quest opportunities across both factions, all supported characters and all levels. It will use Polestar for guides and travel and the client for live observations. Completion takes priority over speed. Exclude forced profession changes, automated protected actions, Polestar core edits and runtime web services. Phase 01 covers source research and checks only.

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

The [Phase 01 report](phases/01.md) records revisions, paths, commands, results and remaining blockers. Updated STATUS, CAPABILITIES, REQUIREMENTS and tests/test_contract.py. Added the Phase 01 report, decision 001, six research notes and tests/{test_research.py,verify_upstreams.py,polestar_probe.lua}.

- `python3 -B -m unittest discover -s tests -v` passed 9 tests.
- `python3 -B tests/verify_upstreams.py ../scratch` passed the source and artifact comparisons and both isolated Lua probes.
- `cmp AGENTS-template.md AGENTS.md` and `git diff --cached --check` passed.

The next phase can begin within these limits. Live client behavior, authoritative coverage, redistribution rights and performance remain open. No production addon or release was created.
