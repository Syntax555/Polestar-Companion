# Phase 37B • Private client test card

**PLAYER ALPHA BLOCKED. All live cases are PENDING.** The [public build check](build-matrix-37B.md) found 71619. The only client reference is 1.60.1 / 70790 / 16001. Neither has live approval. **If the launcher shows 71619, another mismatch or an uncertain channel, stop at F1 before extracting or loading anything.** Do not force-load an addon, edit a manifest, change a gate, install a test profile or use a development host in place of a release.

## Read-only checks

Use an owner-authorized, isolated test installation and disposable characters only. Keep the game closed while changing folders. If a step cannot be verified, record the missing evidence and stop the dependent tests.

1. **F1 · Identify the installation.** Record the launcher channel and version. In PowerShell, run `Get-FileHash -Algorithm SHA256 .\PolestarCompanion-Field.zip` beside the archive. Compare its hash with the [phase report](phases/37B.md). Verify installed Polestar files and packs against the untouched release in the [host matrix](build-matrix-37B.md). A version label alone cannot distinguish a development checkout.
2. **F2 · Check the loader.** Preserve the test installation privately. Move prior Companion folders outside AddOns. Extract only `PolestarCompanion-Field.zip` into `Interface/AddOns`. Expect one `PolestarCompanion/` directory containing `PolestarCompanion.toc` and `PolestarCompanion_Camelot.toc`. Verify **Polestar Companion (Diagnostics only)** in the addon list. Stop on any loader warning or collision. Keep the full development ZIP offline. Both use the same folder.
3. **F3 · Observe.** After world entry, run `/pcdiag`. Expect `phase=37B`, `alpha=blocked field=yes`, `variant=standard` or `variant=Camelot` and `storage=omitted scheduler=omitted`. Record the actual build, interface and variant. The field package only offers `/pcdiag` and `/pcdiag export`. On mismatch or an unreadable tuple, expect `QuestDB=skipped Codex=skipped` and **stop**.
4. **F4 · Check host and data independently.** Only on the reference tuple, compare separate sessions with Polestar disabled and enabled. Repeat `/pcdiag` before and after the host normally loads quest and language data. In the enabled session require `guideV1=present estimateV1=present` and `QuestDB=ready Codex=ready`. These checks cannot certify navigation ownership or pack provenance. Any unresolved dependency blocks the next stage. Diagnostics must never load a pack or change a guide, tab or target.
5. **F5 · Confirm native observations.** If separately authorized, run `/pcprobe` using the [optional probe](probe.md). It saves a separate local snapshot. Check the client tuple, load order, legacy checks, event deliveries, return types and restrictions. Its TOC only identifies the probe. Compare an NPC offer and known active quest progress with the game log without accepting or handing in anything. Record missing observations as unknown. Follow the probe cleanup steps.

**End of the supplied test kit.** Even completely successful diagnostics grant no permission to play. Close the game and move the field folder out of AddOns. Neither the offline ZIP nor this field package can establish the live results below.

## Future authorized trial only

Resume only with a separately reviewed test build covering the exact client, release, packs, observed APIs, character, safe route, loss checks, access and costs. Require explicit permission for the trial and each test-save transfer. Repeat F1 and all applicable read-only checks for that build. Use the actual build's own markers. Stop if anything differs. Leave Speed disabled.

| Case | Action and expected result | Live result |
|---|---|---|
| M1 · Upgrade | Before first login, use the [Phase 36 procedure](upgrade.md) on owner-controlled **copies** of two actual legacy test saves. Dry-run each, verify ownership locally, then apply on the copies. Confirm a conflicting destination is refused without overwriting it. Check the original files remain byte-identical. | PENDING |
| M2 · Persistence | Compare hand-ins, positive flags, bank history, preferences, guide ticks and skips before and after reload, logout, login and changing test characters. Confirm one writer and independent histories. Rehearse [rollback](upgrade.md#roll-back-with-the-game-closed) on a separate copy. Missing saves or collision evidence block upgrades. | PENDING |
| U1 · First use | On a fresh character, find [Settings → AddOns → Polestar Companion](controls-37A.md) or the fallback button near the left edge. Record the actual entry and any documented host extension. Check enUS and deDE at normal and changed scale. Reopen controls, preferences and dashboard. Expect one usable entry, no clipping or popup, default Off. | PENDING |
| U2 · Start | Without chat commands, select an ordinary pack guide with idle navigation. Note its marks and other tabs. Review a safe offer. Click **Start** once and check one native chapter, readable reason and correct current task. No automatic Follow, extra tracker, pin or arrow. | PENDING |
| Q1 · Progress | Click **Follow**, close Companion panels and manually play one eligible quest. Compare pickup, acceptance, partial progress, readiness and actual hand-in with the log. The offline example is 783 before 7, NPC 6 × 10, only if independently confirmed. Expect two changed steps in the same chapter, preserved marks and no switch per step. A manual tick, skip or full count gives no hand-in credit. | PENDING |
| Q2 · Scattered history | Repeat on a non-fresh character with mixed prior credit and active goals. Compare observed location, level, history, offers and log capacity. Confirm a new level or arrival triggers fresh advice. Keep unknown, mutually exclusive, unavailable and deferred work distinct. Never take a risky branch to test it. | PENDING |
| Q3 · Alternate arrival | After actual reachable arrival, verify the original race, class and faction and the new local offers. Compare the Human Warrior in Dun Morogh with [Phase 31](starts.tsv). The fixture starts at 179. Quest 183 was a separate simulated offer. | PENDING |
| Q4 · Alliance Skyborne in Elwynn | Test separately after an observed journey. No assumed portal, teleport, buff or access. The [Phase 31](phases/31.md) Alliance Skyborne Warrior controls were Zephras Isle (2521, 92460) and Teldrassil (1438, 456). The alternate Elwynn (1429, 783) Warriors were Dwarf, Gnome and Night Elf. None establishes this combination. | PENDING |
| D1 · Deadmines | Only with supported preparation, inspect eligible unpicked tasks and external blockers. Check 155 active versus confirmed complete before 166. Verify the actual exterior pickup, entry path, group, difficulty, lockout and encounter separately. Show held work and return conditions. No forced invite, reset or promise of one-run completion. | PENDING |
| S1 · Consent | Pause during work, let an ordinary update arrive, then Resume and check freshness. A settings change or safety suspension requires fresh Follow. Stop must leave the tab alone. Click Return only when still owned and navigation is clear. Verify the prior marks and repeat the round trip. | PENDING |
| S2 · Ownership | During pending work switch away and back, close the chapter, reopen it manually, and separately select Free Mode. Check selections, exclusions and targets. No automatic reopening, resumed consent or stale updates. A refused write cannot trigger takeover. | PENDING |
| S3 · Navigation | On a supported native navigation goal compare the usual Polestar arrow and map pin. Request a direct pin only by deliberate selection. Replace it manually and test a foreign target. No replacement, cancellation or forced return over someone else's navigation. A manual task alone cannot prove arrow behavior. | PENDING |
| S4 · Interruptions | Observe combat entry and exit, stale observations, unavailable readers, changed owner, disable, reload and relog in separate trials. Expect suspension or refusal, no stale callbacks or cross-session consent. Check legacy diagnostics separately from click-only use. | PENDING |
| P1 · Costs | Repeat the comparison below. No duplicate listener, idle polling, accumulating rows or leftover work after Stop. | PENDING |

Use approved local instrumentation to verify one explicit initial selection and automatic `API.ReplaceSteps` only for changed steps of the still-owned chapter under fresh consent. Record call counts as unknown if only visual observations are available. No private UI hooks. Stop immediately for taint, errors, automated actions, false credit, lost progress, selection theft or serious stutter. Preserve the test state privately and use the closed-client rollback procedure.

## Compare performance

Keep the hardware, graphics, locale, character state, other addons and profiling settings fixed. Compare Polestar alone, the preceding build and the candidate only where each is approved for the exact test. Record unavailable comparisons as PENDING. Never unlock a build for measurement.

Measure cold and warm startup, world entry, first data access, initial plan and event-to-visible-step latency. After work settles, observe a quiet minute with the dashboard closed and another with it visible. Repeat quest/log, inventory and location bursts, combat holds and repeated Start/Stop cycles. Compare a sustained session with the initial and stopped states. Record visible delay and actual frame times separately from Lua CPU. Sample retained memory outside timed runs. Use [the performance criteria](phase37B-performance.md) and retain the worst callback, including delivery. Missing counters are unknown.

## Local record for each case

Copy this block once per case, character type, build and variant. Use PASS only for an observed match, FAIL for an observed violation and PENDING for untested or incomplete evidence. Keep only sanitized summaries. No names, GUIDs, account paths, coordinates, movement traces, raw errors or SavedVariables. Do not share screenshots or logs without explicit permission and redaction.

```text
Case / date / fresh or scattered / authorization confirmed =
Client channel / version / build / interface / locale / scale =
Companion version / phase / variant / package SHA-256 =
Host release / archive SHA-256 / installed contents verified =
Guide and Nav capabilities / QuestDB and Codex revisions and states =
Expected result / observed result / PASS, FAIL or PENDING =
Scope / blocker and severity / rollback result / repeat needed =
Workload / sample count / CPU sum / p50 / p95 / max ms =
Callbacks >0.75 ms / >8 ms / startup and plan latency ms =
Frame delays / visible impact / memory baseline, peak, after Stop =
Idle work / listeners / cancellations / stale writes =
```
