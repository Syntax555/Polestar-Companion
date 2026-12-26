# Polestar Completionist • Phase 00

**Documentation gate passed.** The [matrix](REQUIREMENTS.md) assigns 48 IDs and verification methods. Nine Phase 00 deliverables are verified, 38 requirements are planned and one live-build comparison is unknown. See the [phase report](phases/00.md) and [source evidence](CAPABILITIES.md).

## Scope and non-goals

The companion will help WoW Forever players preserve quest opportunities across both factions, all supported characters and all levels. It will use Polestar for guides and travel and the client for live observations. Completion takes priority over speed. Exclude forced profession changes, automated protected actions, Polestar core edits and runtime web services. Phase 00 delivers documentation and its checks only.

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

Read [AGENTS.md](../AGENTS.md), this status, decisions and relevant tests first. The matrix takes contract clauses and produces stable IDs, checks and states. Missing IDs or methods fail the gate. The capability record ties IDs to source evidence. Record unresolved assumptions in the [decision form](decisions/TEMPLATE.md) and outcomes in a [phase report](phases/TEMPLATE.md). A missing observation cannot certify a feature.

Changed files are AGENTS.md, docs/STATUS.md, docs/REQUIREMENTS.md, docs/CAPABILITIES.md, docs/decisions/TEMPLATE.md, docs/phases/TEMPLATE.md, docs/phases/00.md and tests/test_contract.py.

From the repository root, `python3 -B -m unittest discover -s tests -v` passed five tests including Markdown whitespace and local link checks. `cmp AGENTS-template.md AGENTS.md` and `git diff --exit-code HEAD` returned 0. `git status --short -uall` listed only the eight additions. No project linter was configured.

Next phase may begin with source and build verification when supplied. Phase 00 contains documentation and checks only. Live client testing and release remain pending.
