# Decision 030 • One engine, two selectable planning policies

**Accepted for Phase 34, 2026-12-31, AM01–AM07 and EX01–EX10.** This decision registers the product direction. The [parent inventory](../handoff-34.md) and [regression report](../phases/34.md) describe what runs today.

## Product boundary

[Polestar Companion](https://github.com/Syntax555/PolestarCompanion) is the owner's public project name. It is an independent WoW Forever addon for use with Polestar. Keep the existing repository and verify the actual remote each phase. [Decision 032](032-companion-identity.md) supersedes the original hold on changing the loader ID and character variable. Preserve both manifest variants, player commands and guide progress. Require live migration, rollback, single-install checks and verified platform metadata before release.

- **Completionist** remains the default for existing users. Account for all quest IDs, preserve missables and limit redundant travel. XP and levels can constrain feasibility. XP cannot rank or filter work. Keep exclusive, unresolved, unavailable and missed outcomes distinct.
- **Speed Leveling** will minimize expected time to a player-selected target and readiness goals. Compare feasible segments including setup, prerequisite chains, pickup, combat, loot, transit, waits, hand-in and downstream value. Include reputation, travel unlocks, gear effects, materials and instance access only to the extent supported by evidence. Strict leveling is a preference within Speed. Default to readiness-aware planning and protect known opportunities. Warn before irreversible choices. Record efficiency skips separately from ledger states.
- **Both** start from observations, including irregular history, with player control over grouping, professions, purchases, goals and risk. No automated actions. Stop pure leveling at its target. At verified cap, XP has no value. Offer readiness and cleanup, keeping the chosen policy and outstanding work until the player decides.

## Evidence and options

At `de3fa2baaae4f9af316b923494f1379f0dbf56e6`, [Planner.lua](../../addon/PolestarCompanion/Planner.lua) lines 59–100 and 144–185 reduce the candidate pool and compare orders. Reordering the final list could never recover a discarded candidate. The price callback only compares independently cleared orders for the same pair. It cannot represent long-term goal value. Two workers would duplicate caches and risk publishing conflicting advice. Keep a single active policy and an independent ledger.

[Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) provides leads for the later audit.

| Source at the pin | Use and limits |
|---|---|
| `addon/Polestar/QoL/XP.lua:134–137` | Local `readClient()` reads `UnitLevel("player")`, `UnitXP("player")` and `UnitXPMax("player")`. This helper is private. |
| `addon/Polestar/Dungeons/XP.lua:179,241` | Review `Dungeons.QuestXP(key, p)` and `Dungeons.ChainXP(key, id, p)` for applicable dungeon estimates and missing fields. Confirm compatibility before reliance. |
| `rust/crates/forge-guide/src/xp.rs:23,153,188` | `MAX_LEVEL = 60`, `base_quest_xp(qlvl: f64)` and `quest_xp(quest: &V, player_level: f64)` include model assumptions and an interpolation fallback. Preserve their provenance. The installed cap and actual rewards remain unknown. |
| [Atraeau types](https://github.com/Atraeau/WoW-Addons/blob/3ac333828e758b56643d405c38959cd01a49f655/types/WowForeverAPI.lua) lines 22253, 32471, 32475 and `docs/api.json` | `GetMaxPlayerLevel()`, `UnitXP(unit)`, `UnitXPMax(unit)` and `PLAYER_XP_UPDATE` are development references for build 70790. Check event delivery, payload, readable values and cap behavior in the target client. |

Reuse the [release and reader checks](008-runtime-access.md). QuestDB has no build stamp. Codex 70888, Forge 71346 and the API reference differ. Preserve source, build, locale, confidence and freshness for each observation or estimate. Historical simulated reputation, synthetic extra XP and missing rewards cannot establish actual rates. Keep absent facts unknown. [License limits](../LICENSING.md) cover GPL-3.0-only code and separate data rights. No new dependency, database or supplement.

## Implementation record

[Decision 034](034-shared-engine.md) implements policy selection before retention and a bounded offline job in Phase 37. [Decision 033](033-native-presentation.md) records the presentation and consent design. Use `:Switch` on a single planner for an ephemeral policy change. `Settings.Revision()` and `Character.InvalidateReviews()` still protect actual settings changes. [Decision 035](035-completionist-worker.md) adds the gated Completionist worker in Phase 37A. No stored mode or Speed provider. The following table records the original expansion plan.

## Minimum future changes

| Boundary in `addon/PolestarCompanion/` | Required change and invariants |
|---|---|
| [Settings](../../addon/PolestarCompanion/Settings.lua) and [Character](../../addon/PolestarCompanion/Character.lua) | Extend validated per-character defaults and `Settings.Load(db)`, `Replace(db, value)` and `Character.SaveSettings(value)` with a versioned policy, target and preferences. Migrate known saves, preserve future schemas and opt-ins, keep positive credit independent of policy. |
| [Observations](../../addon/PolestarCompanion/Observations.lua) and [Ledger](../../addon/PolestarCompanion/Ledger.lua) | Extend guarded observations and invalidation for verified XP, readiness and cost evidence. Keep one shared `Ledger.Rules(id)` and loss preview. Require current eligibility, access and safety before comparison. No policy can turn an estimate into credit. |
| [Planner](../../addon/PolestarCompanion/Planner.lua) | Place policy selection at `Planner.New(expected, rules, observe)`. Make retention before `shortlist`, successor lookahead, comparison and explanations policy-aware. Keep bounded heaps, stable ties and Completionist's overdue protection. Preserve `:Refresh(q, fact)`, `:Invalidate(kind, key)`, `:Review(price)`, `:Explain(q)` and `:Acknowledge(result)` as shared operations. |
| [Scheduler](../../addon/PolestarCompanion/Scheduler.lua), [Actions](../../addon/PolestarCompanion/Actions.lua) and [Guide](../../addon/PolestarCompanion/Guide.lua) | One verified provider would call `Scheduler.Start(step, inspectAction)`. Invalidate stale drafts, commitments and displays on switch through `Settings.Revision()` and `Character.InvalidateReviews()`. Rebuild only affected policy state in bounded steps. Publish atomically after fresh checks. Keep `mode = "advisory"` for guide validation and use a separate policy key. |

Retain current inspection and manual guidance if no safe provider is available. Preserve guide ownership, track player decisions and avoid idle work. A policy switch must preserve the ledger even when a draft fails or the player disconnects.

## Verification and rollback

Both manifests must reproduce [Completionist decisions](../../tests/fixtures/completionist.tsv) before policy changes. Future checks must cover reward perturbations, stale work after a switch, missing evidence, late starts, cap, bilingual explanations, observed consent and frame costs. See the [roadmap](../roadmap-34-60.md). On a regression hold the new path, keep the known Completionist path available and preserve the save. Phase 34 has no runtime or storage change to roll back. Review this decision before changing identity, worker ownership, evidence or public APIs.
