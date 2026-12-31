# Decision 031 • Guard guide changes across host callbacks

**Accepted for Phase 35, 2026-12-31, AN01–AN07.** AN08 and S02 remain open. [Decision 020](020-native-guide.md) defines playback and [Decision 030](030-companion.md) separates planning from advisory presentation. Preserve the existing install identity, private reader pins, ledger and dormant worker.

## Problem and evidence

At `e0436197621cfdeaa0620f1c1ed149d835b89b7b` the test command could open during combat and change the guide or target after an intervening selection. Checking only the final guide ID misses a switch away and back. The normal tracker accepted two conflicting log-membership observations. [Phase 35](../phases/35.md) records the parent failures, new tests and pending client evidence.

Source paths below refer to [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) under `addon/Polestar/`. The separate [development pin](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) also supports the tested public v1 calls. Keep its incompatible private QuestDB surface isolated.

| Evidence | Decision |
|---|---|
| `Core/Init.lua:790,801`, `On(msg, fn)`, `Off(h)` and `GUIDE_CHANGED(guideId)` | REUSE one observer. Count changes of ID. A repeat notification for the same ID can occur on replacement. Reject a changed selection even after returning to the original ID. |
| `Lookup/Guide.lua:103,1827–1842`, `Lookup.RegisterPlanner(kind, build)`, `Lookup.BuildGuide(kind, id, ranked)` and `Core/Guides.lua:1236` `RegisterGuide(def)` | EXTEND the spike to bind its exact step table to one build call. Refuse foreign definitions before registration. Registering and selecting a guide are separate operations. |
| `Core/API.lua:31` `API.ReplaceSteps(guideId, steps)` and `Core/Engine.lua:15907` `Engine.SetGuide(id)` | Permit a single active publication across both commands. Check fresh access before each subsequent write. A busy response may queue one bounded retry. A successful registration can remain after a refused switch. Never try to undo a host call by overwriting the user's next selection. |
| `Nav/Journey.lua:401–440,473` `API.Estimate(fromMap, fromX, fromY, toMap, toX, toY)`, `Navigate(owner, map, x, y, title)`, `Cancel(owner)`, `Active()`, `Target()` | Recheck selection and idle navigation after estimation. The spike may cancel only its own observed target. Preserve existing native point matching and foreign owner protection. Guidance is advisory. |
| `Quests/QuestDB.lua:133,138` `Q.IsLoaded()`, `Q.IsEnabled()`, `Core/Names.lua:100` `Names.Ready()`, `Lookup/Codex.lua:727,731,816` `Codex.IsLoaded()`, `Meta()`, `Quest(id)` | REUSE the [guarded readers](008-runtime-access.md). When the Names API is present, wait for a positive language decision. Distinguish missing, loading, unloaded, disabled, incompatible and unknown. No forced loads. QuestDB lacks a client build stamp. Codex reports 70888 and Forge 71346. |

[Atraeau](https://github.com/Atraeau/WoW-Addons/blob/3ac333828e758b56643d405c38959cd01a49f655/types/WowForeverAPI.lua) lines 9608, 22506 and 31615 declare `GetBuildInfo()`, `IsLoggedIn()` and `UnitAffectingCombat(unit)`. The reference is 1.60.1 / 70790 / 16001. Quest reads use `C_QuestLog.GetQuestObjectives(questID)`, `IsFailed(questID)`, `IsOnQuest(questID)`, `IsQuestDisabledForSession(questID)`, `IsQuestFlaggedCompleted(questID)` and `ReadyForTurnIn(questID)` at 23437, 23520, 23537, 23558, 23562 and 23633. [Event payloads](../research/forever-api.md) still need observation. No new native call or upstream dependency.

## Contract, verification and rollback

[Adapters.lua](../../addon/PolestarCompletionist/Adapters.lua) shares `GuideCommand(check, publish, ...)` and `GuideCurrent(s, api, selection)`. Require a readable false combat result. Recheck the selected session, host and Nav reference, version, login, build and selection generation. Refuse missing evidence. A change of ID invalidates both queues. There is no polling or automatic resumption. The check relies on host notifications and cannot prevent a mutation inside an already executing host function.

[Guide.lua](../../addon/PolestarCompletionist/Guide.lua) requires active membership in both current reads and refuses the entire selection on disagreement. [Spike.lua](../../addon/PolestarCompletionist/Spike.lua) shares the guard without adding another scheduler. No new storage or public command. [Diagnostics](../../addon/PolestarCompletionist/Diagnostics.lua) identify the development build without collecting player fields.

Use the [packaged tests](../../tests/guide.lua), [spike mocks](../../tests/spike.lua), [two-engine replay](../../tests/verify_spike.py) and [manual session](../integration.md#phase-35-test-session). Revisit on API, event, locale or loader drift. Keep host and synthetic saved state outside the ZIP under the [existing terms](../LICENSING.md). If a live check fails, stop guide changes, disable the companion, retain private evidence and restore the previous folder with the game closed. Leave the host's data intact. Live recommendations remain blocked.
