# [Polestar Companion](https://github.com/Syntax555/PolestarCompanion)

An independent WoW Forever addon for use with Polestar. **Completionist** helps you track quests, spot choices that could close off other quests and review supplies. Live route recommendations remain disabled. [Speed Leveling](docs/roadmap-34-60.md) is planned.

**[Phase 37C](docs/phases/37C.md) · Private Developer Preview** · The candidate `0.22.0-preview.1` offers local diagnostics only. It has no character saves, migration, guide controls or Speed Leveling. There is no public download. Keep it offline. See the [English and German test guide](docs/preview-37C.md), [draft notes](docs/release-notes-37C.md) and [release decisions](docs/release-37C.md).

**[Phase 37B](docs/phases/37B.md) · Player alpha blocked.** The [public build](docs/build-matrix-37B.md) is 71619. The only API reference is 70790. Neither has passed live testing. Keep the full development ZIP offline. For an authorized private check, start with the [diagnostic test card](docs/field-checks-37B.md) and stop before installation on 71619 or any uncertain build.

**For a future authorized upgrade**, close the game and [back up and transfer each character’s saved data](docs/upgrade.md). Move `PolestarCompletionist` out of AddOns before installing `PolestarCompanion`. A folder rename alone cannot transfer your saves. The [offline migration tests](docs/phases/36.md) passed. [Live verification](docs/integration.md#phase-36-test-session) is pending.

[Phase 37A](docs/phases/37A.md) adds [clickable controls](docs/controls-37A.md) and a Completionist worker. On a matching client, look under **Settings → AddOns → Polestar Companion** or use the fallback button if registration fails. You can review settings and see why guidance is on hold. **Live Start stays locked.** The worker and automatic guide updates run only in offline tests.

The [performance audit](docs/phases/33.md) covers both manifests. Version `0.22.0-dev` limits pending material work to one callback, keeps the scheduler stopped while private readers are disabled and reduces global planner memory.

The [worldwide audit](docs/phases/32.md) tracks 6,593 known quest IDs for 76 simulated characters, including [396 IDs without primary records](docs/world/unresolved.tsv). Personal completion remains unknown.

[Phase 31](docs/phases/31.md) checks all 56 supported race, faction and class combinations offline. The travel planner can now compare scheduled zeppelins and airships when the caller provides access and timing evidence.

Phase 28 adds [diagnostics and compatibility checks](docs/phases/28.md). Run `/pcdiag` to see which integrations are available.

Use [future material checks](docs/phases/27.md) with an aggregated shopping list and optional tooltips.

The companion has [per-character settings](docs/decisions/022-settings.md). Use `/pcsettings` to see your preferences and command syntax in English or German.

The [completion dashboard](docs/decisions/021-dashboard.md) shows world and map totals. Run `/pcdash` to check your progress, inspect blocked quests or review item needs.

The companion supports [native Polestar guides](docs/decisions/020-native-guide.md). Track quests from your log, set a guide waypoint and return to your previous guide. Select each change yourself with `/pcguide`.

The [recovery checks](docs/decisions/019-recovery.md) cover interrupted plans, timed starts and special quest mechanics. Use `/pcstatus recovery 654` to see what to check manually. A timed pickup needs enough time for the work, travel, hand-in and a safety margin. Every quest action stays with the player.

The [local objective optimizer](docs/decisions/018-objectives.md) groups objectives at a camp, checks the way out and uses observed progress to decide when to move. The [global planner](docs/decisions/017-planner.md) checks which quests could be lost, looks ahead to the next unlock and gives overlooked work a turn. The [city planner](docs/decisions/016-travel.md) groups errands into one visit, checks travel options and leaves training optional. The [material planner](docs/decisions/015-materials.md) compares ways to gather, craft or buy supplies while reserving enough for each quest. The [dungeon planner](docs/decisions/014-dungeons.md) checks pickups, access and possible return trips for one run. The [area review](docs/decisions/013-readiness.md) groups objectives for a visit. The [quest ledger](docs/decisions/011-ledger.md) explains current eligibility and lifetime credit separately. The companion provides [read-only QuestDB access](docs/decisions/008-runtime-access.md) and reports pack readiness in English and German. Offline tools cover [dungeons and raids](docs/instance-coverage.md), the [Deadmines and Stockade chains](docs/instance-audit.md), [item source checks](docs/decisions/006-acquisition.md) and [objective clusters](docs/decisions/005-geography.md). The [mine report](docs/cluster-inspection.md) shows where quests share a walk and where a path is still unknown. The development addon can also register a test guide, update it while preserving manual progress, navigate to an explicit point and return to your guide. There is no automatic routing or ForeverDB subscription.

## Try the companion

The steps below describe the **full development build** for future controlled tests after approval. The private diagnostic package only supports `/pcdiag` and `/pcdiag export`. It omits saved data and guide controls. Both packages use the same addon folder. Never install them together.

1. Follow the [install and upgrade guide](docs/upgrade.md). The [development build](#development) produces `dist/PolestarCompanion.zip`. Both TOCs belong directly inside `Interface/AddOns/PolestarCompanion`.
2. If the companion reports a conflict, close the game and [check the installation](docs/upgrade.md) before entering commands. Otherwise run `/pcdiag` for `phase=37B` and `field=no` and `/pcstatus` after login. Check the client, guide, travel and QuestDB states. `QuestDB ready` means the loaded reader matches the expected interface. The command never loads a pack. Status works without Polestar. Live compatibility remains unverified.
3. Before accepting a quest, try `/pcchoice 555` to see whether another quest could close it. Use `/pcchoice 287 282` to check both directions for a specific pair. In the reviewed Codex, 555 and 7321 exclude each other. Taking 287 may close 282, with no reverse closure listed.

**Choice checks are advisory.** One ID checks its listed blockers and required active quests. Two IDs compare only that pair. The check requires the matching Polestar 0.5.1 Codex and any language data to be ready. It reports unknown if the data is unavailable or incompatible. It cannot detect every outgoing risk, check your progress or stop a quest action. A blank result gives no assurance of safety.

**Deutsch** · Prüfe vor der Annahme mit `/pcchoice 555`, welche Quests diese Quest sperren könnten. Mit `/pcchoice 287 282` prüfst du beide Richtungen für genau dieses Paar. Die Abfrage zeigt nur bekannte Hinweise aus dem geladenen Polestar-Codex. Sie prüft weder deinen Fortschritt noch alle Risiken und verhindert keine Spielaktion.

### Troubleshoot an issue

1. Reproduce the problem and run `/pcdiag`. Check the client build, API versions, data packs, event registration and storage. A question mark means the check lacks evidence. `lastReview=notRun` and `scheduler=stopped` are normal without a planner worker.
2. Run `/pcdiag export` to select a short report for copying. If the window is unavailable, the same report appears in local chat. Add what you did, what you expected and what happened. **Keep SavedVariables, names and screenshots with private details out of bug reports.** Nothing is sent automatically.
3. To isolate a compatibility problem, use `/pcdiag disable` and retry a native check such as `/pcstatus character`. This stops the scheduler, closes the dashboard and turns off private QuestDB and Codex reads and material tooltips for this session. Public guide controls stay available subject to their own checks. Use `/pcdiag enable` or reload to restore the readers. Reopen reviews and re-enable tips manually.

**Before repair, back up the character’s SavedVariables with the client closed.** For `settings=corrupt` use `/pcsettings reset`. For `storage=invalid` try `/pcdiag repair` outside combat. It can discard broken bank samples or replace a malformed history section. It preserves valid history tables. Check the result with `/pcdiag`. For another owner, an unknown format or a failed repair, restore a compatible private backup. See the [recovery limits](docs/decisions/024-diagnostics.md).

**Deutsch** · `/pcdiag` prüft Versionen, Daten und Speicher. Mit `/pcdiag export` kannst du den Bericht kopieren. Teile nur den Bericht und die Schritte zum Nachstellen. `/pcdiag disable` schaltet die privaten Datenzugriffe aus, `/pcdiag enable` wieder ein. Sichere vor einer Reparatur die SavedVariables bei geschlossenem Spiel. Bei defekten Einstellungen hilft `/pcsettings reset`. Bei `storage=invalid` kann `/pcdiag repair` beschädigte Bereiche verwerfen.

### Check future materials

After login, use up to eight space-separated IDs per review. Commands work in English and German.

| Command | What it checks |
|---|---|
| `/pcmaterials 2318 2320` | Find quests that reference either item in the loaded Polestar 0.5.1 QuestDB. Retry after the first lookup while Polestar builds its index. |
| `/pcmaterials quest 768 769` | Build one shopping list from selected Codex objectives. Shared stock counts once. Use quest mode for explicit reagents such as those in quest 96018. |
| `/pcmaterials tips on` | Add the last review to tooltips for those items this session. Requires the loaded QuestDB and compatible Polestar hooks. Use `tips off` to remove it. |

**Read the forecast before buying.** The total assumes separate provision for each potential objective. The explicit spend is part of that total. Conditional needs stay separate. Check the quest lines for credit, exclusions, tools and handouts. A bag gap can remain even when bank stock covers it. A question mark means the evidence is insufficient. Old bank counts never reduce a shortage.

Check any suggested seller, recipe or drop yourself. Full bags can favor storing extras, especially when another source exists. No sale, deletion, purchase or transfer is automatic. Rerun your command after changes or when the 30-second tooltip snapshot expires.

**Deutsch** · `/pcmaterials 2318` zeigt Quests zu einem Gegenstand. Mit `/pcmaterials quest 768 769` erhältst du eine gemeinsame Einkaufsliste. Der ausgewiesene Verbrauch ist im Bedarf enthalten. Bedingter Bedarf steht separat. Frühere Bankbestände werden nicht angerechnet. `/pcmaterials tips on` zeigt die letzte Prüfung im Tooltip, `tips off` schaltet sie aus.

### Set preferences for this character

Enter `/pcsettings` followed by one of the commands below. Changes apply to the current character. Refresh an open dashboard after an edit.

| Command after `/pcsettings` | Effect |
|---|---|
| `show` or `help` | See the saved values or syntax. |
| `budget 5000` or `budget wallet` | Limit a review to 5,000 copper in this example. Zero prevents paid suggestions. The default `wallet` keeps existing funds and planner limits. |
| `ah on` or `ah off` | Allow or exclude observed Auction House offers and auction errands. Off by default. No queries or purchases. |
| `pvp defer` or `group defer` | Postpone that work while keeping lifetime targets and warnings. Use `pvp allow` or `group allow` to restore consideration. Participation and readiness still require evidence. |
| `scope 1429` or `scope world` | Start on one map or use the world view. Limit global recommendations to that map where selected. |
| `destination 1429 0.3 0.8` or `destination clear` | Save or forget a map point. Coordinates range from 0 to 1. Run `/pcguide destination` separately to open it. Clearing a preference leaves current navigation alone. |
| `stability flexible`, `stability balanced` or `stability steady` | Adjust how long recovery keeps a safe route. Balanced is the default. |
| `performance low` or `performance normal` | Reduce work per scan and scheduler slice, or restore normal limits. A scan may take more frames in low mode. |
| `reset` | Restore preferences and clear the saved destination. Keep the character’s bank records, turn-ins and completion history. |

**Deutsch** · `/pcsettings` zeigt die Einstellungen dieses Charakters. Die Befehle bleiben gleich. `budget 5000` begrenzt die Kosten pro Prüfung auf 5.000 Kupfer. Das Auktionshaus ist standardmäßig aus. `pvp defer` und `group defer` verschieben Aufgaben, ohne Ziele zu löschen. Mit `allow` lässt du sie wieder zu. `destination 1429 0,3 0,8` speichert ein Ziel. Öffne es mit `/pcguide destination`. `reset` setzt nur die Einstellungen zurück.

The [Phase 26 report](docs/phases/26.md) covers migration and tests. Planner controls take effect when a caller supplies a review. There is no live planning worker.

### Explore completion

Run `/pcdash` after login with the supported Polestar 0.5.1 QuestDB loaded. Keep the window open during the scan. Select a map to narrow **Quests** and **Blocked**, or choose **All maps**. Use the wheel or page buttons. Select a quest or enter its ID and press Enter to see the reasons for its current and lifetime status.

**Returns** lists conditions worth checking again. **Shopping** shows remaining item counts by log objective. Verify any Codex item hint in the game. Visits, material plans and recommendations need current planner reports. This build has no live planning worker. Use **Refresh** after changes. Close the window or repeat `/pcdash` to stop the scan. Normal Polestar guides work independently.

**Deutsch** · Öffne die Übersicht mit `/pcdash`. Wähle eine Karte oder gib eine Quest-ID ein und drücke die Eingabetaste. **Warum?** erklärt die Einstufung. **Einkauf** zeigt den Restbedarf pro Questziel. Prüfe Gegenstände im Spiel. Nutze **Aktualisieren** nach Änderungen.

See the [Phase 25 results](docs/phases/25.md) and [in-game checklist](docs/integration.md#completion-dashboard).

### Check a quest

Run `/pcledger 555` after login. Replace 555 with a numeric quest ID. The command explains the current status, lifetime outlook and reporting map in English or German. It checks the current character and any compatible Polestar 0.5.1 packs already loaded. A missing pack leaves some rules unknown.

An NPC offer can show that a quest is available now. It cannot establish that accepting is safe. Check `/pcchoice` for possible exclusions. Past completions remain credited if a profession changes. A disabled session flag says nothing about future sessions.

The [coverage table](docs/ledger-coverage.md) assigns 6,593 reviewed IDs to 64 UI maps and an unassigned group. It includes 396 unresolved IDs. No server-wide completion percentage is established. See the [counting rules](docs/decisions/011-ledger.md) and [fixture results](docs/phases/15.md).

**Deutsch** · `/pcledger 555` zeigt den aktuellen Status, die langfristige Einschätzung und die zugeordnete Karte. Frühere Abschlüsse bleiben auch nach einem Berufswechsel erhalten. Prüfe mögliche Ausschlüsse mit `/pcchoice`.

### Check your character

On the reference build, use these commands after login. A `?` means the client could not confirm a value.

| Command | What it shows |
|---|---|
| `/pcstatus recovery 654` | Manual guidance for a quest ID. With matching QuestDB data, 654 has a timer and starts from an item. Check both before using it. |
| `/pcstatus character` | Level, numeric class and race IDs, quest count, standard quest cap, copper and local storage status |
| `/pcstatus item 733` | Carried and character-bank quantities for item 733. Substitute another numeric item ID to check it. |

Check an item while your character bank is open to save a sample. After closing it, the same command labels the last readable quantity as historical. Recheck at the bank after moving items. The addon never treats historical stock as available.

Both manifests declare `PolestarCompanionCharDB` per character. It contains the character GUID, observed hand-in times, timestamps of positive character completion flags and up to 128 requested bank samples. Keep your SavedVariables file private. The companion never uploads it. See [storage and rollback](docs/decisions/010-character-state.md) and [what was tested](docs/phases/14.md).

**Deutsch** · `/pcstatus recovery 654` gibt Hinweise zur manuellen Prüfung. Achte vor der Verwendung des Questgegenstands auf das Zeitlimit. `/pcstatus character` zeigt Charakterwerte und den Speicherstatus. Mit `/pcstatus item 733` prüfst du den Bestand. Öffne dafür die Charakterbank. Bei geschlossener Bank ist der gespeicherte Wert ein früherer Stand. Ein `?` bedeutet, dass der Wert unbekannt ist.

### Use a native Polestar guide

On the [reference build](docs/research/forever-api.md), sign in with Polestar enabled. Select an ordinary guide on a step without a navigation target. If Polestar loaded late, try the tracking command once, reselect the ordinary guide and try again. Both guide and navigation API v1 are required.

| Command | What it does |
|---|---|
| `/pcguide track 287 151` | Replace the example numbers with up to eight distinct active quest IDs in your preferred order. Polestar tracks the objectives. An unavailable row holds the entire update. |
| `/pcguide point 1429 0.3 0.8` | Use your own UI map ID and decimal coordinates from 0 to 1. A comma is accepted in place of a dot. This example means 30%, 80%. Polestar supplies the arrow and pin. Verify the destination yourself. |
| `/pcguide update` | Refresh the current chapter. Repeat `track` with a different order to move quests. |
| `/pcguide back` | Return to the ordinary guide observed before opening the Completionist guide. The return point expires at reload. |

`/pcguide open` requires a current action from the internal planner. This development build starts no planning worker. Use `track` or `point` independently. A manual tick in Polestar records checklist progress only. Confirm actual credit with `/pcledger`. The adapter leaves active Free Mode, other Lookup guides and unrelated navigation alone. Finish or clear an ambiguous target in Polestar first.

**Deutsch** · Wähle einen normalen Guide ohne aktives Navigationsziel. Mit `/pcguide track` und bis zu acht aktiven Quest-IDs legst du die Reihenfolge fest. `/pcguide point` erwartet eine Karten-ID und Koordinaten zwischen 0 und 1. Ein Komma ist wie ein Punkt zulässig. Mit `/pcguide back` kehrst du zurück. Ein Häkchen allein bestätigt keinen Questabschluss.

See the [Phase 24 report](docs/phases/24.md) and [live checklist](docs/integration.md) for limits, tests and instructions after a reload.

### Optional guide test

The test requires the [reference client](docs/research/forever-api.md) 1.60.1 build 70790, interface 16001, plus Polestar guide and navigation API v1. Use a test character. Select an ordinary pack guide with no navigation target. Polestar can persist guide ticks and tab choices. See the [live checklist](docs/integration.md) for setup, limits and recovery.

| Command | Expected result |
|---|---|
| `/pcspike open` | Open the test guide from a known normal guide. Active Lookup guides including Free Mode are protected. |
| `/pcspike update` | After you check task one, update the second task to revision 2 in place. |
| `/pcspike nav <uiMapID> <x> <y>` | Request an estimate, then a test target if navigation is idle. Use fractions from 0 to 1. A comma is accepted in place of a dot. |
| `/pcspike cancel` | Clear only the target set by this test. |
| `/pcspike back` | Return to your previously observed guide while the test is active and navigation is idle. |

Commands use German on deDE and English otherwise. The companion keeps character records locally and does not automate gameplay. The separate [diagnostic probe](docs/probe.md) stays outside the package.

## Quest data inventory

The [Phase 05 audit](docs/phases/05.md) accounts for 6,593 IDs in the pinned Polestar evidence. Of these, 396 have no primary quest record. The [reproduction guide](docs/research/inventory.md) explains how to generate and verify the local master ledger, inspect disagreements and trace missing fields. No database ships in the addon. Server availability and character completion totals remain unknown.

The [Phase 06 register](docs/research/gaps.md) covers 175 fields and review questions. Run `python3 -B -m tools.gaps` to validate it against the [coverage report](docs/inventory-coverage.json). With the local ledgers available, `python3 -B -m tools.gaps generated/phase05` also verifies the missing records and the scope of the documentation review. Both commands work offline.

## Inspect runtime data access

The development ZIP includes a private, single-record adapter for Polestar 0.5.1. Polestar controls when its optional QuestDB loads. The companion reads no quest records at startup. `/pcchoice` continues to use its separately checked Codex reader.

To reproduce the [loading tests, size and memory report](docs/phases/12.md), use the local [Phase 05 inputs](docs/research/inventory.md). Run from the repository root.

```sh
python3 -B -m tools.runtime_index ../scratch generated/phase05 | cmp - docs/runtime-manifest.json
python3 -B tests/verify_runtime.py ../scratch generated/phase05
```

The generator writes two private evaluation files under `generated/phase12/` and prints the [versioned manifest](docs/runtime-manifest.json). Keep the generated files local. Normal builds need neither those files nor an upstream installation. The builder checks both private reader hashes and the license gate. Recheck the manifest and rerun the replay when changing either reader.

## Replay native guides

Run `lua5.1 tests/guide.lua addon/PolestarCompanion` for both manifests. With the [pinned checkout](docs/phases/04.md) available locally, run `GIT_NO_LAZY_FETCH=1 python3 -B tests/verify_spike.py ../scratch/polestar`. The optional replay checks both packaged manifests against both pinned Polestar engines, including a separate process for simulated reload. It uses synthetic character data only. Add `--phase35 ../Phase-35-PolestarCompletionist.zip` to replay an upgrade from the [verified parent package](docs/phases/36.md#reproduction).

## Replay interrupted plans

Run `lua5.1 tests/recovery.lua addon/PolestarCompanion --bench` for both manifests and an optional timing sample. With the [pinned inventory](docs/phases/05.md), run `python3 -B tests/verify_recovery.py ../scratch generated/phase05` and `python3 -B tests/verify_client.py ../scratch/WoW-Addons`.

The [scenarios](docs/phases/23.md) cover out-of-order credit, abandonment, reconnects, changes of location, invitations and time-sensitive decisions. The internal review needs a trusted caller with current routes and mechanic evidence. The slash command offers manual checks only. It never accepts a quest, answers a prompt or starts a planner.

## Replay local objectives

Run `lua5.1 tests/objectives.lua addon/PolestarCompanion --bench` to compare camps, replay a sequence of random drops and check cave exits under both manifests. In the Jasperlode example, a kill can advance three objectives. Only the player's quest log confirms which ones advanced.

With the [pinned inventory](docs/phases/05.md) and local upstream inputs, run `python3 -B tests/verify_objectives.py ../scratch generated/phase05` and `python3 -B -m tools.walks ../scratch --exits`. The [Phase 22 report](docs/phases/22.md) separates the verified source links and mesh walks from simulated rates and player state. Live recommendations remain disabled.

## Compare routes offline

From the repository root, use Lua 5.1 to compare the companion planner, nearest quest and accepted-only strategies. No client, Rust build, network or upstream checkout is needed.

```sh
lua5.1 tools/simulate.lua
lua5.1 tools/simulate.lua 29 --trace
lua5.1 tools/simulate.lua 29 --no-group
lua5.1 tools/simulate.lua --sweep > comparison.tsv
```

The default [results](docs/simulation.tsv) cover seeds 29, 742 and 2026. Choose an integer seed from 1 to 2147483646. The sweep uses seeds 1–100. The trace shows each pickup, attempt, wait and hand-in. Removing group availability shows why a run stopped and which IDs remain.

Compare coverage first. Then compare walking seconds, site visits, returns, waiting and elapsed time. The [model](docs/decisions/025-offline-simulator.md) uses 13 verified early quests and synthetic sites, resource gates, group timing and drop rates. The [report](docs/phases/29.md) explains the results and limits. Nothing changes in the installed addon.

## Replay the Alliance region

With the [local release and inventory](docs/research/inventory.md) and Lua 5.1, run the following from the repository root. Choose a fresh output directory for the three TSV files.

```sh
export GIT_NO_LAZY_FETCH=1
python3 -B -m tools.alliance ../scratch generated/phase05 --out ../scratch/phase30-run
python3 -B tests/verify_alliance.py ../scratch generated/phase05 ../scratch/phase30-run
```

Open `summary.tsv` for visits and travel, filter `events.tsv` by profile and quest, then check `coverage.tsv` for its prerequisites and outcome. For one character, add `--profile solo` to the first Python command. The verifier expects all 11 profiles. The [regional report](docs/phases/30.md) explains the 607-ID denominator, supplemental XP and limits on travel estimates. Only [aggregate results](docs/alliance.tsv) are checked in.

## Check both factions and alternate starts

Use the same [local inputs](docs/research/inventory.md) as the Alliance replay. Run from the repository root with Lua 5.1 and Python 3.12.

```sh
export GIT_NO_LAZY_FETCH=1
python3 -B -m tools.starts ../scratch generated/phase05 --out ../scratch/phase31-run
python3 -B tests/verify_starts.py ../scratch generated/phase05 ../scratch/phase31-run
```

Open [starts.tsv](docs/starts.tsv) to compare native starts, separate arrivals in another region and profession changes. For an individual case, filter the generated `events.tsv` and `coverage.tsv` by profile. The [report](docs/phases/31.md) explains the 31 directed travel links, assumed arrivals and supplemental XP. These checks use simulated characters and leave the game untouched.

## Audit worldwide coverage

Start with the [alternate-start replay](#check-both-factions-and-alternate-starts) above. Pick a fresh output directory.

```sh
export GIT_NO_LAZY_FETCH=1
python3 -B tests/verify_world.py ../scratch generated/phase05 ../scratch/phase31-run --out ../scratch/phase32-run
```

Compare [profiles](docs/world/profiles.tsv), [reporting zones](docs/world/zones.tsv) and [instance evidence](docs/world/instances.tsv). Filter the generated `outcomes.tsv` by profile and quest. In `exposures.tsv`, filter for `review` to see which characters need checks before turning in 310, 409 or 812. The [report](docs/phases/32.md) explains the 55 warnings, the limits of the simulation and the [checksums](docs/world/worldwide.json). Keep generated results local.

## Measure performance offline

Use the [local inventory inputs](docs/research/inventory.md) on Linux with Python 3.12 and Lua 5.1. Choose a fresh directory. The command runs three rounds for both manifests and writes `samples.tsv` and `summary.tsv`.

```sh
export GIT_NO_LAZY_FETCH=1
python3 -B tests/verify_performance.py ../scratch generated/phase05 --out ../scratch/phase33-run
```

Compare [the measured baseline](docs/performance.tsv) with the [workloads and thresholds](docs/phases/33.md). A `review` row exceeds a target but stays within the regression limit. Check the worst value and the number over target even for passing rows. The simulated replan assumes 60 FPS. UI timings cover Lua work on simulated widgets. [In-game measurements](docs/integration.md) remain open.

## Replay global planning

With Lua 5.1 on your path, run `lua5.1 tests/planner.lua addon/PolestarCompanion`. The planner and a nearest-safe baseline each finished all eight quests from four starts. They tied three times. Starting in Ironforge, the planner saved 85 simulated seconds. The [phase report](docs/phases/21.md) explains the cost assumptions and the separate 6,593-ID replay.

To check the endpoints and dependencies against the local [inventory](docs/phases/05.md) and pinned sources, run `python3 -B tests/verify_planner.py ../scratch generated/phase05`. The [planner](docs/decisions/017-planner.md) requires an explicit caller with current safety, placement and cost evidence. It does not start a live route or perform any quest actions.

## Replay a Stormwind return

Run `lua5.1 tests/travel.lua addon/PolestarCompanion` from the repository root. The [Stormwind scenarios](docs/phases/20.md) combine nine errands into five stops with one fare. They recheck the Stockade chain after each observed hand-in. Training stays optional.

The planner compares a supplied set of routes. It checks access separately from Polestar's travel estimate, leaves unknown connections unresolved and never moves the character. It has no player command or automatic worker. With the local [inventory inputs](#quest-data-inventory), run `python3 -B tests/verify_travel.py ../scratch generated/phase05` to check the quests and transport links against the pinned release.

## Replay material planning

Run `lua5.1 tests/materials.lua addon/PolestarCompanion` from the repository root. The [scenarios](docs/phases/19.md) use simulated players and prices.

- For ten Medium Leather, a character without Skinning can use a stocked vendor. At rank 50, gathering becomes an option. With a shared trip and a 600 copper budget, the plan buys three and gathers seven.
- Ten Light Leather reserved for quest 8511 leave none for the gloves in quest 1582. The example crafts three more leather from nine scraps before making the gloves.

With the [local source inputs](#inspect-item-sources), run `python3 -B tests/verify_acquisition.py ../scratch generated/phase05` to check the fixture evidence. The planner needs an explicit caller. It issues no searches or purchases. Estimates never count as stock.

## Replay dungeon preparation

Run `lua5.1 tests/dungeons.lua addon/PolestarCompanion` from the repository root. The [traces](docs/phases/18.md) use quests from the pinned Polestar release with simulated characters, groups and saves.

- **The Stockade** — Check quest 377 in Duskwood before joining a group. A partial visit lists missed pickups. A prepared visit can cover six quests in eight objective slots.
- **The Deadmines** — Check 2041 before taking 2040. Handle 167 and 168 outside the portal. VanCleef can supply both the head for 166 and the letter for 373. An accepted letter quest needs no second kill for its starter.

The planner runs only when called with evidence for a specific visit. It adds no command or automatic gameplay. With the local [instance inputs](#inspect-dungeons-and-raids-offline), run `python3 -B tests/verify_dungeons.py ../scratch generated/phase05` to compare the Lua fixtures with the journal and three catalogs.

## Replay a mine visit

Run `lua5.1 tests/readiness.lua addon/PolestarCompanion` from the repository root. The [mine examples](docs/phases/17.md) use verified quest objectives and simulated player observations and times.

- At Fargodeep, three pickups can join two prepared objectives. They appear in the visit only after the simulated player accepts the quests. One more objective has an uncertain location.
- At Jasperlode, a player already inside can finish the current work. Quest 76 requires completing quest 62 elsewhere and accepting 76 before returning. A future level requirement never holds up a prepared visit.

The [area model](docs/decisions/013-readiness.md) keeps preparation separate from the [action checks](docs/decisions/012-actions.md). It starts no automatic route and adds no in-game command.

## Check an action in development

The [action model](docs/decisions/012-actions.md) checks one proposed step before the scheduler makes it available. A full quest log blocks a pickup. A suggested hand-in leaves the slot occupied until the character state changes. A kill can count toward a quest only after the client confirms the quest is active.

Run `lua5.1 tests/actions.lua addon/PolestarCompanion` to exercise all 13 kinds with simulated observations, or use the [full check](#development) for both packaged manifests. The [Phase 16 results](docs/phases/16.md) describe the remaining evidence needed for live suggestions. This build adds no command, automatic route or gameplay action.

## Inspect scheduling

Version `0.22.0-dev` includes the [internal scheduler](docs/decisions/009-scheduler.md). The standard development check sends 20,000 simulated events through each packaged manifest. The optional runtime replay above also measures two workloads against Polestar's quest records. See the [timings and overruns](docs/phases/13.md) before choosing a work unit.

A worker can process up to 64 steps per frame, checking elapsed time after each step against a 0.75 ms target. Combat pauses planning. While a new plan is pending, the last complete plan remains available as stale. No player-facing planner or background scan runs in this build.

## Dependency graph and logical model

The [version 2 field manifest](docs/model-v2.json) describes typed Polestar references, objectives, requirement groups, travel, supply and scoped availability. Each claim retains its source, build, confidence and evidence. Observed order stays separate from requirements. A proposed correction never replaces the original.

Run `python3 -B -m tools.model` to print the manifest. The [Phase 07 report](docs/phases/07.md) covers the original evidence contracts. With the local Phase 05 ledger, `python3 -B -m tools.graph_audit generated/phase05 --quest 555` verifies relationship counts and previews risks for the supplied ID. It assumes no character state. The [Phase 08 report](docs/phases/08.md) includes the optional replay against the actual 0.5.1 reader. No database or player data is required for standard checks.

## Inspect objective clusters

The [Fargodeep and Jasperlode inspection](docs/cluster-inspection.md) is readable without game files. The offline tool uses the [Phase 05 inputs](docs/research/inventory.md) plus a checkout containing the pinned guides, corrections and navigation tests. Use the repository root and adjust both local paths as needed.

```sh
python3 -B -m tools.clusters ../scratch generated/phase05 --area mine/57
python3 -B -m tools.clusters ../scratch generated/phase05 --area wing/dire-maul/west
python3 -B -m tools.clusters ../scratch generated/phase05 --quest 151
python3 -B -m tools.clusters ../scratch generated/phase05 --npc 476
python3 -B -m tools.clusters ../scratch generated/phase05 --object 562114
python3 -B -m tools.clusters ../scratch generated/phase05 --report
```

The default JSON covers both mines. Add `--walks` to run the pinned Lua 5.1 walking harness. `--report` includes this replay and renders Markdown. Numeric JSON locations use UI fractions and a separate height in yards. The report displays percentages. A null walk means no path was verified for that task. Area membership and possible drops do not establish eligibility. The development addon remains unchanged.

## Inspect item sources

Use the [Phase 05 inputs](docs/research/inventory.md) and the same release checkout with `data/disenchant.json`. The lookup works offline. Run these commands from the repository root.

```sh
python3 -B -m tools.item_sources ../scratch generated/phase05 --item 733
python3 -B -m tools.item_sources ../scratch generated/phase05 --item 981
python3 -B tests/verify_acquisition.py ../scratch generated/phase05
```

Westfall Stew (733) has both a recipe and a reward from quest 38. Bernice's Necklace (981) has a quest-item flag and three different reported drop rates for the same NPC. Inspect `methods` for alternatives, `uses` for demand and `recipes` for spell links. Repeated evidence adds no stock. `candidate` means the listed checks found no blocker. Current availability remains unverified.

The CLI assumes no player observations. [Decision 006](docs/decisions/006-acquisition.md) explains how to check a character snapshot, owned counts and individual offers in Python. The [Phase 10 report](docs/phases/10.md) records the gaps. No live inventory scan, transactions or profession changes.

### Inspect dungeons and raids offline

Use the [Phase 05 inputs](docs/phases/05.md) with the pinned Polestar checkout and release ZIP in `../scratch`. Keep the detailed results local.

```sh
python3 -B -m tools.instances ../scratch generated/phase05 --report
python3 -B -m tools.instances ../scratch generated/phase05 --instance deadmines --side A
python3 -B -m tools.instances ../scratch generated/phase05 --instance stormwind-stockade --side A
```

Omit the options for coverage JSON including off-page quests. Use the [instance key](docs/instance-coverage.md) for doors, actors, objectives, external chains, return paths and access rules. `--side A` or `--side H` adds a checklist with only faction known. [Decision 007](docs/decisions/007-instances.md) explains how to pass a character snapshot and fresh lockout observations in Python. A possible shared visit does not guarantee a single clear.

## Development

From the repository root, use Python 3.12+, Git, Lua 5.1 (`lua5.1` and `luac5.1`) and Luacheck (`luacheck`). On Ubuntu 24.04 the package names are `python3 git lua5.1 lua-check`. No pip dependencies, game files, tokens or upstream checkouts are required.

```sh
python3 -B tools/addon.py check
```

This is the local and CI entry point. It runs lint, syntax checks, Python tests and the probe simulation, builds the ZIP, then loads each packaged TOC under simulated client conditions. Tests use disposable directories. To replay the packaged addon against both real Polestar engines under their WoW stubs, see the [pinned integration replay](docs/phases/04.md). The optional [source replay](docs/phases/01.md) and [client matrix comparison](docs/phases/02.md) require the separately pinned inputs.

- `python3 -B -m tools.preview build` reproduces the separate private review ZIP from the exact Phase 37B field input. Run `python3 -B -m tools.preview verify dist/PolestarCompanion-0.22.0-preview.1.zip` to check it against the [review manifest](docs/preview-37C.json). The source ZIP is unsuitable for installation. No upload or deployment occurs.
- `python3 -B tools/addon.py field` creates the separate `dist/PolestarCompanion-Field.zip`. Verify `phase=37B`, `alpha=blocked field=yes` and the selected manifest marker. See [field checks](docs/field-checks-37B.md) for restrictions and [offline performance](docs/phase37B-performance.md) for timings.
- `python3 -B tools/addon.py build` rebuilds only `dist/PolestarCompanion.zip`. Fixed file order, timestamps, permissions and uncompressed bytes make identical sources reproducible.
- `python3 -B tools/addon.py check-install "/path/to/Interface/AddOns"` checks the known folder names and TOCs without reading saved data.
- `python3 -B tools/addon.py deploy "/path/to/Interface/AddOns"` installs the full build into a new directory for offline tests. With the game closed, supply the existing AddOns directory. It refuses an existing, duplicate or misnamed install. No game path is discovered or recorded.

See [current status](docs/STATUS.md), [shared architecture](docs/decisions/034-shared-engine.md), [requirements](docs/REQUIREMENTS.md), [license review](docs/LICENSING.md) and [Phase 04 evidence](docs/phases/04.md). This repository has no automatic publishing or live-client deployment.

## License

Polestar Companion's original source code is licensed under the [GNU General Public License, version 3 only](LICENSE) (SPDX `GPL-3.0-only`). There is no warranty. Third-party code, data, artwork and trademarks remain subject to their own terms. See the [license review](docs/LICENSING.md) for exclusions.
