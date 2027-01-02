# Polestar Companion • live integration checklist

**PLAYER ALPHA BLOCKED.** Begin with the [private test card](field-checks-37B.md). Compare the [build matrix](build-matrix-37B.md) and [package hashes](phases/37B.md#private-artifacts) at F1. Stop before installation on 71619, uncertainty or a mismatch. Only the diagnostic archive is intended for a separately authorized read-only check. Never transfer files or change a guide as part of this check.

The full development ZIP stays offline. The steps for earlier phases below describe future authorized tests only. A full test changes the active guide only at the player's request. Polestar can remember tabs and manual ticks. Use a test character, finish any navigation you want to keep and note the original guide, active step, ticks, other tabs and Free Mode selections. The companion stores [limited character data](decisions/010-character-state.md) locally. Its guide return point expires at reload. The guide test requires no quest interaction.

## Phase 37B evidence needed

**No live result.** Record the actual installation, host revision, diagnostic marker, tuple, locale, TOC, loader ownership, storage, event registration, rollback and separately loaded reader statuses before evaluating a worker. If any mismatch occurs, stop before changes to saves, guide or navigation. The [development build](phases/37B.md) must withhold Start even on a matching reference tuple. Never copy a simulated approval into the installed addon.

- Validate both [control paths](controls-37A.md), enUS and deDE layout and scale, startup in combat, hidden panels, tab visibility, selector filtering, keyboard access and Settings save conflicts. Check the original guide before and after each trial.
- Before a supported live trial, identify a reviewed scope and actual source for exact client, host, log comparability, available actions, ordinary mechanics, timing, access, loss safety and freshness. A map match or NPC offer alone cannot establish those facts.
- On an approved test build, verify explicit Start and Follow, preserved marks, no host automation, objective progress, manual hand-in versus character credit, intentional Pause and Resume, Stop and Return. Exercise drift, combat, updated packs, stale data, interrupted jobs, closed tabs, Free Mode, foreign navigation and reload. Record every unexpected write or stale display as a blocker.
- Measure login, incremental work, initial build, host calls, event bursts, long sessions, frame tails, memory peaks, cancellation and idle behavior on actual hardware. Compare with [offline measurements](phase37B-performance.md). Require a separate release decision.

## Phase 35 test session

For the previous package use the [Phase 35 hashes and instructions](phases/35.md#development-artifacts) with `phase=35`. The same manual checks continue below for the renamed build.

## Phase 36 test session

Expect `phase=36`, `phase=37` and `phase=37A` on the respective archived packages. The current diagnostic ZIP identifies `phase=37B alpha=blocked field=yes` across two lines. It omits the entire playback and storage checklist below. The [controls](controls-37A.md) provide a settings and status surface while Start stays locked.

All installed-client results are **pending**. For AO08 record the actual file location, selected TOC and the probe’s `legacyAtLoad` and `legacyNow` results. Probe timing alone cannot establish what the companion saw. Record its own startup warning or successful command registration separately. Compare a fresh character with two migrated test characters before and after logout and reload. Check separate ownership, hand-ins, positive flags, bank history, settings, guide ticks and skips. Rehearse [rollback](upgrade.md#roll-back-with-the-game-closed) on a copy. Keep unobserved values unknown.

**Stop before entering commands on any loader conflict.** The old addon can still write. Never intentionally start both versions with real saves.

The full development build offers manual playback. The planning worker is stopped. Use the existing [detailed tests](#native-guide-playback) for individual controls. Test on a disposable character with permission. Never force-load an incompatible addon, edit a version check or change Polestar settings to obtain a pass.

1. Compare [archive hashes](phases/37B.md#private-artifacts). With the game closed follow the [backup and install procedure](upgrade.md). Extract `PolestarCompanion.zip`. Check that the only companion folder is `Interface/AddOns/PolestarCompanion/` and both TOCs are directly inside. Expect **Polestar Companion** in the addon list. Leave Polestar unmodified.
2. Install the separate `PolestarCompanionProbe.zip` the same way for one diagnostic session. Keep the two folders separate. With Polestar disabled, enable the companion and probe. Log in, wait for world entry and type `/pcprobe`. Wait several frames, then `/reload`. Follow the [probe procedure](probe.md) for the selected TOC, Lua, build, locale, missing calls and event counts. Never send a complete save or character identifier.
3. Run `/pcdiag` and `/pcstatus character`. Require `phase=37B`, `field=no` and `scheduler=stopped` in diagnostics. Record the displayed storage and event status. Try `/pcspike open` and `/pcguide open`. With Polestar absent, both should refuse, with no tab or pin change and no error. If the addon was rejected at load, stop here and record the loader message.
4. Enable unmodified Polestar and its ordinary guide pack at character selection, log in again and repeat the probe. Record the actual Polestar version and pack revisions. Run `/pcstatus` and `/pcdiag`. Require a matching client 1.60.1 / 70790 / 16001, callable guide and navigation v1 and an observed ordinary guide before exercising switches. On mismatch, missing APIs or a failed read, record the refusal and skip the dependent steps. Never assume that the companion selected the probe's TOC.
5. For each profile below, compare `/pcstatus character` with the sheet and log. Use `/pcledger Q` and `/pcstatus recovery Q`, replacing `Q` with the numeric ID being inspected. Record current and lifetime state separately. Inspect actual quests and never manufacture flags.

| Profile | Expected result |
|---|---|
| Fresh level 1 | Empty or initial log agrees with the UI. No automatic guide, credit or route appears. |
| Ongoing character around 50 | Prior hand-ins, active quests and unreadable facts remain distinct. A missing log row alone grants no credit. |
| Near the observed cap | Previously unfinished low-level and group work stays visible where data exists. Record the actual level and cap source. The offline control uses 59. |

6. **Pack isolation.** Compare `/pcdiag` before and after the host normally loads its data. Record QuestDB and Codex independently. A pending language decision may show `Codex=loading`. Try `/pcchoice 555` during that wait if possible. Expect uncertainty. With loaded data, use `/pcdiag disable`, then `/pcdiag` and `/pcledger 555`. Expect both readers disabled, no automatic pack load, no change to the host guide, and native observations still available. Run `/pcdiag enable` and inspect again. This switch controls private readers only.
7. **Transitions.** Select an ordinary guide on a step without a target. Note tabs, live step and ticks. Run `/pcguide open`. Expect no checked action. For an ordinary quest you choose to accept during normal play, run `/pcguide track Q` once it appears in the log. Record its initial count, then make one ordinary unit of progress. Compare log and guide, recheck the ledger and issue `/pcguide update`. A tick, a completed objective or a ready-to-turn-in state cannot grant hand-in credit. When you choose to deliver it, recheck the flag and ledger. Updating a list containing a removed ID must refuse the whole update. The previous chapter can remain visible as an old snapshot. Explicitly track only the remaining active IDs or use `/pcguide back`.
8. **Removal.** Observe a separate voluntary abandonment only if independently safe and intended. Never abandon a missable quest for this test. Recheck the log, recovery and ledger. Expect no new completion or permanent loss from disappearance alone. If naturally reaccepted, check fresh progress. Without a safe example mark the case pending.
9. **Guide safety.** Follow [native playback](#native-guide-playback) for reorder, saved marks and foreign pins and [one session](#one-session) for spike replacement and Free Mode. During naturally occurring combat, both `/pcguide track Q` and `/pcspike open` should pause with no new tab or target. Repeat outside combat only by explicit request. Confirm another player's or addon's target is never cleared. Repeat on enUS and deDE when available.
10. **Reload.** Return to the ordinary guide, record the current marks and use `/reload`. Check `/pcdiag`, `/pcledger Q`, `/pcguide back` and `/pcspike back`. The old return point is gone. Check that the ordinary guide and host-owned marks remain intact. Explicitly reopen the spike and inspect the saved first tick. Verify no planner startup, automatic navigation or invented quest credit.
11. **Regional evidence.** If the relevant records are available, compare 62 → 76, 166 and item starter 373, then 389 → 391 with the log, NPC offers and dungeon journal. See [area](#area-readiness) and [dungeon](#dungeon-readiness) checks. Record gaps. Internal preparation decisions require independent instrumentation. This ZIP has no command to enable a planner.
12. **Exit.** Copy only the redacted `/pcdiag export` result and the observations below. Use `/pcprobe clear` and reload, then disable the probe. On any unexpected switch, ownership change or Lua error, stop, return through Polestar's own controls, close the client, move the test folders outside AddOns and restore the old companion folder. Preserve the backup and existing host data.

For each check, record the channel, actual build/interface, observed TOC or unknown, locale, Polestar version, pack state, profile level and command. Add expected outcome, observed outcome, status (pass, fail or pending) and a redacted error if needed. Keep untouched cases pending.

## Before opening

- [ ] Record the installation channel, client version, interface, build, Lua version if available, locale, Polestar version and exact package or revision. Use the separate [probe](probe.md) for missing client evidence. Keep names and account details private.
- [ ] Install the [development build](../README.md) beside unmodified Polestar. Start with Polestar disabled. `/pcstatus` should report unavailable guide and estimate APIs. `/pcspike open` should refuse without a Lua error.
- [ ] Enable Polestar, reload and check `/pcstatus` again. Commands require login, the reference build 1.60.1 / 70790 / 16001, guide v1 including public message hooks and navigation v1 with `Active`. A detected interface does not guarantee every member or a functioning route. If the build differs, record that and stop the mutation checks. Never edit a TOC or change version flags to force a pass.
- [ ] With Polestar available first, check that loading the companion alone opens no guide. If the host becomes available late, issue `/pcspike open` once to attach, then select a different ordinary pack guide. A missing observed return point must leave the current tab alone. Record unsupported load orders as untested.

## Performance and robustness

- [ ] On the same target build, locale, hardware, graphics settings and test character, compare Polestar alone with the companion enabled. Record cold and warm starts separately. Distinguish initial load, login, world entry and the first on-demand pack read. Keep other addons and profiling settings fixed.
- [ ] If the target supports profiling, collect per-addon CPU and frame samples over a quiet minute and during repeated log, bag and movement changes. Keep missing or restricted counters unknown. Record the sampling cost separately. Sample retained memory outside timed runs, after closing the dashboard and after sustained play. Never reset a shared profiling clock.
- [ ] Record event-to-visible-result latency, frame times and actual UI rendering while opening the dashboard, paging, searching, requesting materials and closing mid-scan. Test both languages and both workload settings. Separate a delayed frame, garbage collection, GPU time when available and Lua callback cost. Preserve p50, p95, maximum and counts over the [targets](phases/33.md).
- [ ] Replace a pending material review, then disable private readers with `/pcdiag disable`. Verify no stale output, scheduler restart or lingering tooltip, and continued native character observations. Enable again and request a new review. Check that the coverage gap remains visible.
- [ ] Only with an instrumented planning provider, compare the [local replan workload](phases/33.md) under different frame rates, combat, movement and changing objectives. Check the final complete state, cancellation and memory with the dashboard open. Keep the offline model separate from observed player latency.

## Diagnostics and compatibility

**Pending on the client.** Use disposable test data and a private backup. Repeat in English and German.

- [ ] Compare `/pcdiag` with Polestar absent, present, in Lite Mode and with the quest and language packs fully loaded. Check no pack loads or navigation changes are triggered by the report. Compare the client, guide, navigation and data version codes.
- [ ] With reviews open, run `/pcdiag disable`. Check the window closes, tooltips stop, private readers report disabled and native observations still work. Run `/pcdiag enable`, reopen a review and verify the host guide still works.
- [ ] Run `/pcdiag export` twice, copy the selected text and check escape, close, focus, wrapping and local fallback in combat. Inspect the text privately for player names, location, balance, history, raw errors or saved data. Never publish the character file.
- [ ] Compare counters before and after a dashboard scan and a material review. Measure real frame cost independently. Check that unknown timings remain distinct from zero.
- [ ] On a disposable profile only, test a broken bank sample and corrupt preferences separately. Back up files with the client closed. Check repair and reset preserve existing valid credit across reload. Verify refusal for another owner and future versions.

## Future materials and tooltips

**Pending in game.** Repeat on enUS and deDE. Use existing character profiles without changing professions.

- [ ] Check the disabled and partially loaded states, then try `/pcmaterials 2318 2320` twice around the host's first index build. Time the first request and item 15407 separately.
- [ ] With Codex loaded, compare `/pcmaterials quest 768 769` for characters with different ranks and credit. Compare quest 96018 against current event progress where available.
- [ ] Compare bag and bank counts before, during and after a bank visit. Include specialty bags, locked items and a nearly full backpack. Verify that a stale count never offsets the shortage.
- [ ] Enable `/pcmaterials tips on`, hover a reviewed item in bags and in chat, change stock, reopen the tooltip and retry. Check no duplicate lines, guide changes or item operations. Disable with `/pcmaterials tips off` and verify reload defaults to off.

## Settings and localization

**Pending in game.** Use two test characters and a private backup. Keep SavedVariables and owner identifiers off public reports.

- [ ] Check `/pcsettings` on enUS and deDE. Confirm the same commands and numeric IDs. Test a decimal comma, a decimal point and an invalid fraction. Check that the invalid edit preserves the earlier destination.
- [ ] Set a small budget, opt into auction suggestions, defer PvP and groups, choose a map and try low mode. Reload and verify persistence. Switch characters and check isolation. No edits should start a guide or auction search.
- [ ] Compare normal and low dashboard scans. Measure both frame times and total scan time. Confirm an edit cancels a stale scan and All maps still shows the whole inventory.
- [ ] With an ordinary guide and idle navigation, try `/pcguide destination` and return. Confirm an existing navigation target stays protected. Reset settings and check that bank observations, quest flags and hand-ins survive a reload.
- [ ] When a live provider exists, check that deferred work still guards choices and that a numeric cap limits a whole review. Verify that disabled auction methods never supply a plan.

## Completion dashboard

**Pending on the installed client.** Repeat with both languages. Record only build, locale, timings, numeric IDs and redacted errors.

- [ ] Before using `/pcdash`, select an ordinary guide, advance a manual step, switch tabs and return. Verify saved progress, normal navigation and Free Mode.
- [ ] Check the unavailable message with QuestDB off. Let Polestar load its supported pack. Open and close during the scan. Check that work stops and the guide, pins and target stay unchanged.
- [ ] Refresh outside combat. Check the 6,197-ID scope, 396 unresolved notice, unassigned map, current and lifetime counts and unknown denominator. Compare individual rows with `/pcledger`. Test numeric search, wheel, buttons, dragging, long German labels and UI scaling.
- [ ] Check active item deficits against the log. Confirm that missing visits or material plans show unavailable evidence. Check fresh and expired recommendations when a live provider exists.
- [ ] Move during collection, then change quest state. Check refresh behavior, combat cancellation, frame spikes, memory after closing and guide progress after reload.

## Native guide playback

**Pending on the installed client.** Use a test character and unmodified Polestar. Repeat on enUS and deDE. Record only redacted build numbers, guide and quest IDs, commands, observed outcomes and errors. The [offline report](phases/24.md) uses simulated game calls.

- [ ] **Load and versions.** With Polestar absent, `/pcguide track` with an active ID must leave the guide alone. Test normal and late loading on matching versions. When a different client build or an incompatible guide or navigation API is available, check the refusal and the unchanged tab. Do not edit version fields to manufacture a mismatch.
- [ ] **Open and return.** Choose an ordinary pack guide with idle navigation. Record the active step, a manual tick and other open tabs. Use `/pcguide track` with three distinct, active, nonfailed quest IDs. Check that the selected tab shows the right quests in order. Run `/pcguide back` and compare the prior guide, progress and tabs.
- [ ] **Retain progress.** Open the same list. Tick the first step, skip the second and reverse those two IDs with `track`. Expect the tick and skip to move with the corresponding quests and the third to remain live. Try `/pcguide update` twice. Check for duplicate guides, new events or progress loss. Confirm no change to character credit. Observe a real objective update during ordinary play.
- [ ] **Refuse partial updates.** Add a duplicate or inactive ID. The prior chapter should stay intact. Test while in combat and after reconnect. If Polestar returns busy, switch tabs before the next frame and verify the retry cannot replace the new selection.
- [ ] **Navigation.** Pick a known accessible point. Use `/pcguide point <uiMapID> <x> <y>` with decimal fractions. Compare the arrow, world pin, minimap and destination. Test two points on one map. With a manual pin or another owner's target, `back` and a new command must leave it intact. Finish or clear it manually, then return. Without Nav minor 1 target evidence, wait until navigation is idle.
- [ ] **Coexistence.** Record Free Mode selections and exclusions. While it or another Lookup guide is active, try `track`, `point`, `open`, `update` and `back`. Check the original state remains intact. Repeat with Free Mode open in a background tab while switching between an ordinary guide and Completionist.
- [ ] **Action preview.** Without a worker, `/pcguide open` should report that no checked action is available. In an instrumented build check a fresh suggestion, a superseded generation, a timed hold and manual steps. No companion command should accept a quest, use an item, change an automation setting or choose a reward.
- [ ] **Reload.** Reload the UI. Re-select a normal guide before explicitly reopening the tracker. Inspect saved marks against retained goals and document any lost future marks. Confirm the old session's return point is gone. Check frame costs and errors on a full eight-step update.

## QuestDB readiness

- [ ] With Polestar absent, `/pcstatus` should show QuestDB unavailable. With Polestar enabled, record whether its quest features have already loaded the pack. Confirm the companion leaves load state unchanged.
- [ ] When Polestar loads the matching 0.5.1 data, check `/pcstatus` again. Expect ready only after the load finishes and the feature is enabled. Check Lite Mode or a disabled feature with an already loaded pack. Expect disabled. Leave missing, incompatible and restricted cases unresolved.
- [ ] Repeat on enUS and deDE. Record load order, errors, memory and frame times on the target build. The [offline replay](phases/12.md) measures a separate Lua process.

## Character adapter

These are pending checks on the target client. Record only redacted results. Never attach a SavedVariables file. Use ordinary gameplay observations. No profession change or quest abandonment is needed.

- [ ] With Polestar disabled and enabled, compare `/pcstatus character` against the character sheet and log. Check enUS and deDE. Compare a fresh character, one with active quests and an endgame character. Record a zero or missing standard cap as unknown.
- [ ] Use `/pcstatus item 733` or another known item. Compare carried quantity, bank quantity and the sum with the visible stock. Repeat after a transfer with the character bank open. Check the historical label after close, reload and relog. A second character must never inherit the first character's counts.
- [ ] In an instrumented build, check the [native input contract](decisions/010-character-state.md) including the bank type, event registration, restricted returns, hidden log rows, counted objectives and hand-in timing. Cross-check history coverage and account-only flags separately.
- [ ] Check profession slot indexes, skill ranks, recipe spellbook visibility, faction scope, map positions, taxi discovery, party and raid membership, and saved rows after a normal instance update. Record any differences from the export. Missing observations remain open.

## Eligibility ledger

- [ ] Check `/pcledger 555` with Polestar absent, with compatible packs already loaded and on both locales. A query must never initiate a pack load. Compare current and lifetime results separately.
- [ ] Check a visible grey quest ID with its NPC window open and after closing it. Recheck after a normal log change. An offer is positive evidence only while visible. Verify no interaction is initiated.
- [ ] Check an account-only completion, a character completion and a repeatable before and after a normal reset if available. A session disablement cannot prove permanent removal. Record unsupported cases as unknown.
- [ ] Compare an observed profession quest after relog, without changing professions for this test. Never share the SavedVariables file. Check a cross-zone quest against the [reporting rules](decisions/011-ledger.md).

## Recovery and special mechanics

[Decision 019](decisions/019-recovery.md) has offline coverage. All live checks below remain pending. Observe ordinary play without deliberately failing or abandoning quests.

- [ ] Try `/pcstatus recovery 654` on both locales with and without matching QuestDB data. With the record loaded and the quest inactive, expect reminders about the timer and carried item. Confirm the command leaves the log and inventory alone.
- [ ] Compare native timer units and elapsed values against the displayed timer at pickup, during work, after transfer and through hand-in. Record whether the timer survives reconnects. Compare observed credit and event order after an out-of-order hand-in or removal.
- [ ] Check ghost state, reconnect, map change, taxi arrival, invitations, group changes and player summons. Verify the addon never responds to a prompt. Confirm cancellation events on the installed client. A missing event can leave guidance on hold.
- [ ] With an instrumented provider, verify escort stage and group readiness, summoning item and site, current patrol and rare sightings, PvP consent, character standing and the exact holiday window. Keep unconfirmed mechanics manual.
- [ ] Profile individual review steps, rejected or superseded drafts and final action validation. Verify that a stale suggestion cannot replace a current one and small travel changes do not repeatedly switch quests.

## Local objectives

[Decision 018](decisions/018-objectives.md) needs a caller with current evidence. These client checks are pending.

1. Compare exact slot, type, observed count and finished flag for each objective kind, including a binary event and an item from an object. Check partial kills, shared party credit, inventory loss and simultaneous drops. Record actual attempts separately from log updates.
2. Check both Elwynn mines from verified floors. Compare as-entered and outbound walks to each exact doorway, including an alternate exit. Withhold an unsafe departure or a path whose origin does not match the door.
3. Observe camp commitment through movement, partial progress, depleted spawns, group changes and a blocked path. Confirm that a repeated poll does not register a failed drop. Confirm that an attempted action alone awards no credit.
4. Measure native reads, provider latency, step times and cancellation under the [scheduler](decisions/009-scheduler.md). Verify neither locale starts a route, targets an actor or changes the guide during review.

## Global planning

The [planner](decisions/017-planner.md) is internal. These checks require an instrumented client and a provider for the full character scope. All are pending.

1. Reconcile distinct IDs and revisions against the installed pack, including unknowns. Confirm that a partial load or an invalidated batch cannot produce a fresh suggestion. Record unresolved placement, safety and cost fields.
2. On eligible test characters, inspect 2041 before 2040 and a held parent before its child. Check the log, offer and history after a manual hand-in. Verify that previewing or acknowledging a recommendation changes no character state, guide, target or inventory. Avoid irreversible actions during this check.
3. Compare predicted travel, fighting, waiting, group formation and return times against observed trips. Check both locales and record actual evidence for each projected leg. Leave unsupported routes held.
4. Measure peak and retained memory, initial indexing, high-fanout changes, review with quotes, cancellation and combat deferral against the frame budget. Confirm at most 17 candidates, no idle worker and fair service across omitted areas.

## Travel and city visits

Pending on the target build. [City.Plan](decisions/016-travel.md) needs an explicit caller. Use an instrumented client for the following checks and keep character information private.

1. With an ordinary guide active, compare the city estimate with the journey shown by Polestar. Verify that progress and target ownership stay unchanged. Repeat with an unavailable map, an unknown connection and a busy planner. Measure cold and warm frame times.
2. Check both flight nodes and the actual fare at a flight master, mount restrictions, localized hearth bind and cooldown, reagent availability and class teleport restrictions. Compare the city and every leg with the character's faction and actual access.
3. Observe manual travel through the harbor, tram and available portals. Check wait, boarding, direction, disembarkation, timer restrictions and the complete path to the next stop. A numeric estimate alone cannot establish reachability.
4. Recheck Stormwind availability after actual quest changes. Inspect the grouped bank, merchant, auction, profession, class and dungeon preparation tasks against capacity, spending and deadlines. Decline all training and verify that the visit is still available. Confirm that no automatic actions occur.

## Economy and materials

Pending on the target build. [The planner](decisions/015-materials.md) has no live offer provider or player command. Use an instrumented client and read-only observations. Keep player and listing details private.

1. Compare bag counts, locked copies, compatible stack room and free slots against the UI. Open and close the bank and check that historical quantities cannot cover a deficit. Recheck after a bag event.
2. Compare the active skill line, rank and learned recipe with the profession window. Check an existing unskilled character separately. Confirm stock, lot size, discounts and currency at the merchant without buying.
3. Observe manual commodity and item searches. Check complete results, unit prices versus full-stack buyouts, expiry, blocked transfer and invalidation on result changes or window close. Verify that estimates supply zero units. Confirm no planner query, bid, purchase, trade or profession change.
4. Verify actual consumption at each objective, safe shared travel, time estimates and the longest review on a real frame. Recheck every action before display. Keep the planner disconnected from automatic scheduling until measured.

## Dungeon readiness

- [ ] In an instrumented client compare [the two traces](phases/18.md) with the actual log and offers. Check 377 at the Duskwood giver and 373 before and after acceptance. Verify faction, class, current profession and skill rank without changing professions.
- [ ] Confirm the group's intended wings and available keys, selected entrance, difficulty and applicable attunements. Verify that deferral keeps all skipped pickups visible and an early group never overrides a required key or risk hold.
- [ ] Compare an observed save with its independently established map, reset, extension, group compatibility and encounter flags. Recheck after roster, difficulty and encounter events. An empty list or a saved ID alone cannot clear entry. Do not trigger an invite, reset or quest action.
- [ ] Measure a full review, including the provider, in the intended scheduler workload. Check that no partial result is published after a stale observation.

## Area readiness

- [ ] In an instrumented build compare objective slots, floor, entry and active progress for [both mines](cluster-inspection.md). Check a player above the cave and one at its mouth. A reported drop alone cannot establish the intended location.
- [ ] Observe a normal pickup, completion, log change and departure. Verify that only accepted, unfinished work joins the visit. Check that the preparation cutoff survives refreshes and that a change during pricing invalidates the batch.
- [ ] Confirm compatible log capacity and compare a detour against the marginal time saved by avoiding one return. Record missing estimates. Verify that entering a mine never initiates a detour, a purchase or a protected operation.

## Action feasibility

- [ ] In an instrumented build, check that only a single advisory can leave the [validator](decisions/012-actions.md). Inspect input freshness again before using the result. No quest, purchase, item use, invitation, guide goal or macro should be triggered by a check.
- [ ] Compare log counts, headers and both caps against actual acceptance constraints, including hidden quests. Hold when the populations differ. Observe an ordinary pickup and verify that an objective suggestion requires a current active quest. A suggested turn-in cannot free a slot.
- [ ] Compare stack space and usable slots for a specific item with a full bag, a partial stack and a specialized bag. Recheck price, stock, cooldown, skill and active character. No purchases, profession changes or quest losses are required for these checks.

## Scheduler checks for a future worker

The [scheduler](decisions/009-scheduler.md) has a gated worker in Phase 37A. No approved profile ships. The following checks remain pending until an instrumented client build runs a worker. No slash command starts one.

- [ ] Check event registration, quest argument order and `debugprofilestop()` units on the recorded build. Verify no scheduler callback runs before work or after completion, cancellation or stop.
- [ ] Record frame count, median, p95, maximum and counts over 0.75 and 1 ms for representative quest bursts, including a busy zone. Include GC pauses. Check movement and party kills cause no catalog scan.
- [ ] Enter combat mid-job, change a quest and leave combat. Verify zero planning steps in combat, one current plan after the burst settles and no partial result. Record any stalled work or missing events.

## Read-only choice checks

- [ ] With Polestar disabled or its Codex unavailable, enter `/pcchoice 555`. Expect an unknown result. Confirm the command loads no packs and leaves the guide, navigation and quest log alone.
- [ ] Once Polestar 0.5.1 has loaded its matching Codex and resolved the language, compare `/pcchoice 555` and `/pcchoice 7321 555`. Expect a possible mutual exclusion. Try `/pcchoice 287 282` and expect a warning for 282 in one direction only. `/pcchoice 533 535` should flag the active parent window. No quest acceptance or hand-in is needed.
- [ ] On enUS and deDE check the warning and unknown messages, including `/pcchoice 2955`. Check repeated requests, frame cost and memory separately. Record unavailable cases. These checks cover what the reader displays. Actual server consequences remain unknown.

## One session

1. **Establish a return point.** Choose an ordinary guide from a pack in Polestar. Use a step without a navigation target. If a target is active the spike deliberately refuses guide changes, even for an ownerless pin. Finish existing navigation first. Keep other tabs open.
2. **Open.** Enter `/pcspike open`. Expect the Polestar Companion • Completionist test guide and two manual tasks. Repeat the command. No duplicate tab or progress reset should appear. If the test guide has existing ticks, note them and use a fresh test character for a clean run.
3. **Check and update.** Manually check the first task. With the second task active, run `/pcspike update`. Its heading should change from revision 1 to 2. Verify that task one stays checked and task two remains current. Repeat the command. It should report revision 2 already applied. Leave the second task unchecked.
4. **Navigate.** Use `/pcspike nav <uiMapID> <x> <y>` with an independently verified destination and decimal fractions from 0 to 1. For a test character on map 1429, `/pcspike nav 1429 0.3 0.8` requests the point at 30%, 80%. This is a coordinate test only. Do not travel there on the strength of the example. Expect an estimate and target or an explicit refusal. Record the observed result. Try `/pcspike back` with the target active and confirm the guide stays put. Run `/pcspike cancel` to release the test target.
5. **Protect other targets.** With a player-set or another addon's target active, try navigation and cancellation again. The existing target must survive. Do not dismiss it unless it is yours. Unknown estimates and invalid coordinates must never set a target.
6. **Return.** Once navigation is idle, run `/pcspike back`. The original guide, step and ticks should return. Check other tabs. Open the test guide again and confirm revision 2 and its tick remain. If the original guide is no longer available, expect a refusal. Select the desired guide manually through Polestar or its closed tabs.
7. **Coexist.** While the test guide exists, open Free Mode in another tab. Record its order, exclusions and pins. Try `open`, `update` and `back` through `/pcspike` with Free Mode active. None may replace its guide, close its tab or change its settings. Select the existing test tab yourself. Verify both tabs and the saved checkmark, then return to the ordinary guide.
8. **Reload and locales.** Reload from the ordinary guide. A fresh session must establish its own return point. No automatic test reopening or cross-session revision guarantee is provided. If Polestar restores saved progress, record it separately. Repeat on enUS and deDE where available.

**Stop on unexpected behavior.** Record the command, build, locale, before and after state, and a redacted error. Use Polestar's own controls to select your guide if needed. Disable the companion and reload to unload its planner and listener. Do not reset Polestar settings. Mark each unobserved case unknown. Send no full SavedVariables, credentials or character identifiers.
