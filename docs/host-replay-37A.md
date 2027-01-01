# Phase 37A • Native guide replay

**Passed offline on both manifests and both engine pins. Live readiness remains pending.** The installed addon supplies no approved profile. The simulated positive case exercises native guide playback with synthetic character, access, cost and reader evidence. It does not certify either host for live planning.

## Reproduce

From the Companion checkout, with Lua 5.1 and the local Polestar repository containing both revisions, run

```sh
export GIT_NO_LAZY_FETCH=1
python3 -B tests/verify_spike.py ../scratch/polestar --phase35 ../Phase-35-PolestarCompletionist.zip
luacheck tests/replay_spike.lua tests/replay_alpha.lua
```

[The driver](../tests/verify_spike.py) builds the candidate ZIP and extracts each pinned source tree into temporary storage with `git archive`. The two manifests run in separate Lua processes per scenario. The optional [Phase 35 archive](phases/35.md) is hash checked before use. Omitting `--phase35` keeps the worker and clean reload tests but skips the old package, transfer, rollback and duplicate installation controls.

The full run recorded 80 PASS lines, including five worker checks in each of four pairings. Both Lua test files passed Luacheck. The saved-state cases and the [worker process](../tests/replay_alpha.lua) share no consent, guide state or simulated reader overrides. [The existing replay](../tests/replay_spike.lua) separately verifies the original ordinary guide, command surfaces, player marks, busy retry, explicit navigation and Free Mode.

## What ran

| Host | Public playback | Independent private reader check before any double |
|---|---|---|
| [0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) | Guide API v1 and Nav API v1. No progress snapshot function. | QuestDB unloaded. Codex unavailable. |
| [Development pin](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) | Same API majors. Optional `API.GetProgressSnapshot()` returned schema 1 and the expected active chapter and live step. | QuestDB incompatible, including `Q.FollowUpsReady()` in `Quests/QuestDB.lua` line 727. Codex unavailable. |

Both use the real host core, Lookup, navigation, QuestDB module and selected UI model files against upstream `tests/lua/wow_stub.lua` and `stub_world.lua`. The harness supplies the same synthetic `0.5.1` metadata on both pins to isolate private feature drift. No host pack is loaded for this replay. A profile alone still returns `reader` with no registered chapter. [The separate catalog check](../tests/verify_alpha.py) compares fixture fields with pinned data and packaged readers.

Only the separate positive control installs [reader and quote doubles](../tests/fixtures/alpha.lua) in the private Lua test namespace. It supplies simulated capacities, a normal active log, combat and ownership observations, build 70790, Elwynn location, credit for 783 and an observed offer for 7 from NPC 197. The replay uses the controller methods behind the buttons. [The controls tests](controls-37A.md) cover the click path and localization separately. No slash command drives the worker.

## Observed outcomes

- **Refusals.** Missing approval, unavailable readers, a changed build, combat, a failing price read and a foreign navigation target withheld the chapter. The foreign pin and owner remained unchanged. A newer ordinary selection during Start canceled the job. Returning to the original guide never resumed that job.
- **Tab ownership.** After a successful Start and Follow, the simulated player closed the last tab with a log refresh pending. The scheduler stopped and the tab stayed closed. A manual reopen did not grant Follow, Start or Return authority. After selecting the previous ordinary guide, a fresh Start reused the registered chapter.
- **Selector.** The chapter was absent before registration. After restart the pinned picker model returned one matching title and ID under `Entries("", "All")`. This is a private test observation. Neither inspected host documents an arbitrary menu extension. The addon uses the independent [settings or launcher path](controls-37A.md).
- **Playback.** In the uninterrupted run the host emitted exactly three `GUIDE_CHANGED` notifications for `lookup/polestarcompletionistroute/alpha-7`. Start selected the chapter once. The two subsequent changes used `API.ReplaceSteps` on that active chapter. Pause prevented scheduled work. Resume preserved the guide without another notification. Each action was a checked, unconfirmed Completionist advisory, with one available and two held rows.
- **Player credit.** The manual pickup task included a checklist warning. Ticking it neither accepted nor completed the quest. After simulated acceptance the engine tracked `kill` for quest 7, objective 1, NPC 6, count 10. Its view showed 3/10 without a replacement despite five additional watch events. At readiness the host kept the original pickup tick and the finished objective. A fresh, unticked hand-in task accompanied a satisfied `complete` goal. Only the simulated hand-in supplied completion and turn-in evidence. The worker requested no bulk history and the stub logged zero quest actions.
- **Return and travel.** Stop followed by explicit Return restored the ordinary guide at step 2 with step 1 done. Free Mode kept its guide, state and exclusions. Separately, explicit point selection in the existing guide test translated map 1429 at 0.3, 0.8 to a native `goto` waypoint and pin at 30, 80. The worker issued no direct waypoint instruction. No automated pickup, reward selection, movement or route to an unverified destination was tested or authorized.

## Evidence boundary

[Decision 033](decisions/033-native-presentation.md#capability-audit) records the public signatures and source locations. On release / development, `addon/Polestar/Core/Engine.lua` implements `ReplaceSteps(id, steps)` at 25601 / 27830. The engine can keep prior done rows when the new submission contains one remaining step. Test-only calls observe `GetStepView` at 18340 / 19596 and simulate the player's `ToggleGoal`, `CloseTab` and `ReopenClosedTab` at 23743 / 25808, 15643 / 16864 and 15678 / 16899. `UI/Picker.lua` lines 543 and 649 expose the private entry and folder models on both pins. These calls stay outside the addon.

The harness renders no window. Confirm the real AddOns entry or fallback, selector visibility, host layout, character and pack identity, tab behavior, navigation ownership, protected-action safety, frame costs and persistence on the authorized client in Phase 37B. The development pin remains incompatible for private reads.
