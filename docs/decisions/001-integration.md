# Decision 001 • Separate quest coverage from guide playback

**Recommended for Phase 01, 2026-12-26.** Applies to P01–P15, I01–I12 and S01–S05. This decision describes design responsibilities. It introduces no runtime dependency or published addon API.

The [release comparison](../research/release.md) found equal catalog ID sets with contradictory prerequisite fields. [Free Mode](../research/quest-data.md) filters hints, [Magic Magnat](../research/magic-magnat.md) selects leveling guides and [Every Quest](../research/every-quest.md) deliberately excludes professions. Building the ledger from any one of these views would hide work. Forking the engine would duplicate supported guide and navigation features.

## Smallest useful design

| Responsibility | Inputs and outputs | Failure behavior |
|---|---|---|
| Observe and reconcile | Accept native observations and separately attributed catalog facts. Index by numeric ID and character. Preserve source, revision, build, time, scope and confidence per field. Reconcile all observed IDs including unresolved references. | If no catalog is approved, show observed IDs and an unknown denominator. Keep a disputed requirement visible with both readings. Never infer eligibility, loss or safe disposal from absence. |
| Plan and explain | Derive current eligibility, lifetime potential, alternatives and repeat status independently. Warn about possible irreversible choices before scoring travel. Produce an advisory list and a bounded set of safe stops. | Defer risky steps under uncertainty. Include reasons for every omission. Preserve player restrictions and preferences. Break equivalent choices deterministically by numeric ID. No known route cost means unpriced. |
| Present | Use an independent list for unresolved work and [Polestar's documented guide calls](../research/polestar-api.md) for a player-selected chapter. Build fresh note goals, open only on request, and use the separately versioned navigation API when available. | On missing or incompatible interfaces keep the list accessible. Preserve the last accepted guide revision on refusal. On a busy response retry the latest pending revision outside dispatch. Suppress stale or unchanged updates. |

These can share one event loop. After login coalesce dirty IDs, bound the pending work, process it in slices and invalidate cached results by input revision. A bounded queue overflow must request a staged reconciliation and mark the view incomplete. Measure costs before choosing numeric budgets. Keep compact character state in the companion's own saved variables. Rebuild guide projections after reload. Avoid direct writes to Polestar settings, tabs, pin filters or private character state.

## Integration choices

- **Default path.** Load after Polestar via OptionalDeps so an unavailable guide host still allows native observations. Check guide API v1 and function presence. Register a project-specific planner, build a nonempty chapter, register it and request SetGuide on user action. Only after confirmed acceptance advance the applied revision. Use separate version and ownership checks for optional navigation. No dependency on GetProgressSnapshot or a compiled pack.
- **Safety.** Use informational output only. Polestar's own automation may act on accept or turn-in goals and its [loss warnings](../research/character-auction.md) can omit zero-XP goals. Do not drive protected actions, alter automation settings or imply interception. Keep estimates separate from auction transactions.
- **Catalog boundary.** Prefer a supported Polestar export if one becomes available. A private read-only adapter requires explicit justification, exact tested artifact and schema checks, workload bounds and a disable switch. Neither the TOC version nor API v1 identifies the internal format. Do not parse the ZIP at runtime. No automatic fallback to QuestieDB or external services.
- **Licensing.** Polestar's GPLv3 section 7 exceptions for compiler output and skin-only addons do not establish blanket permission for a companion, copied guides or raw databases. See LICENSE-EXCEPTION.md:6–31 and THIRD_PARTY.md at the [development pin](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69). Audit rights per field and asset before shipping anything. No offline build stack is selected.

## Verification and rollback

Recheck on any release, schema, rights or client change. Replay login with and without Polestar, stale data and busy handlers, test advisory steps in combat and out, inspect event and cache budgets and verify the expected active-tab change while other open tabs and unrelated navigation survive. Until live and catalog evidence exists, keep uncertain integrations off. Disconnect listeners with Polestar.Off using the saved handles, cancel only owned navigation and fall back to the list. No planner removal is promised by v1. Disable new builds and reload to clear a registered planner.
