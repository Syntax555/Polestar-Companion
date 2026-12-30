# Decision 020 • Present checked work in Polestar

**Accepted for Phase 24, 2026-12-30.** AC01–AC07 extend the [guide spike](../phases/04.md) into a player-selected guide. Reuse the native guide window, waypoint, map pin, objective progress and saved marks. Keep quest credit with the [ledger](011-ledger.md). The host can keep a tick after a move even though the character still needs the quest.

## Evidence and boundaries

Compared [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) and [development](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69). Lua paths below start in `addon/Polestar/` at the release unless specified. [Licensing](../LICENSING.md) separates GPL-3.0-only code with scoped exceptions from individual pack and navigation notices. Only original code and messages ship.

| Evidence | Decision |
|---|---|
| `docs/API.md` 1–51, 53–123, 171–186. `Core/Init.lua` 790–801. | REUSE `Polestar.API.version == 1` and test each required member. Observe `GUIDE_CHANGED(guideId)` via `On(message, handler) → handle` and release the old host with `Off(handle)`. Never require the development-only progress snapshot. |
| `Lookup/Guide.lua` 99–110 and 1827–1842, `Core/Guides.lua` 1236 onward, `Core/Engine.lua` 15907–15943. Development starts at 103, 1860, 1262 and 17128 respectively. | EXTEND via `Lookup.RegisterPlanner(kind, build)`, `Lookup.BuildGuide(kind, id) → guide or nil, reason`, `RegisterGuide(guide) → boolean, reason` and `Engine.SetGuide(guideId) → boolean`. Use an original letters-only kind. The spike retains its own kind. No pack registration, host settings or core edits. |
| `docs/PACK_FORMAT.md` 496–499, 656–722, `Core/Guides.lua` 202–240 and 523–575, `Core/Engine.lua` 6593–6620 and 6707–6717 | ADAPT the documented goal schema. A slot identifies the character's objective. A checkable `task` can present a manual decision. A note alone cannot retain a tick. |
| `Core/Automation.lua` 1–22, 240–287 | The host can accept and turn in quests according to its settings. Keep those verbs out of the guide. Never invoke protected actions, modify settings, construct macros or pass a planner request to the host. |
| `Core/API.lua` 29–35, `Core/Engine.lua` 10577–10628, 10779–10844 and 25601–25649. Development 11433 and 27830 onward. | `API.ReplaceSteps(guideId, steps) → boolean, reason` moves ticks and skips by native goal identity. The pins use the verb and first matching ID. Text, the objective index and position within a map do not distinguish two such goals. Replace the entire list once. Retry a busy refusal once outside dispatch. |
| `docs/ARCHITECTURE.md` 4938–4968, `Nav/Journey.lua` 430–441 and 473–486, `Nav/Nav.lua` 420–458, 1186–1233, `Nav/Layers.lua` 73–94. `Lookup/Free.lua` 51. | REUSE guide navigation. `Nav.API.Active() → active, owner` covers a native arrow too. Minor 1 adds `Target() → point or nil` with live map fractions. Manual overrides are cleared by guide changes. Protect those, every foreign owner, unknown targets and every other Lookup guide including `lookup/free/log`. No calls to private pin layers or engine state in the addon. |

The [Atraeau development reference](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) identifies 1.60.1 build 70790 and interface 16001. `types/WowForeverAPI.lua` 9608, 22506, 31238 and 31615 declare `GetBuildInfo()`, `IsLoggedIn() → boolean`, `C_Timer.After(seconds, callback)` and `UnitAffectingCombat(unit) → boolean`. Reuse the [character reads](010-character-state.md) and [recovery stamps](019-recovery.md). No new client events or optional data supplement. Installed compatibility and live timing remain BLOCKED.

## Adapter contract

IMPLEMENT [Guide.lua](../../addon/PolestarCompletionist/Guide.lua). No guide opens at login. `/pcguide track` takes one to eight distinct active quest IDs in player order. Require fresh membership and failure evidence and reject disabled sessions. `/pcguide point` takes a positive UI map and two fractions for a player-chosen destination. Neither command asserts route safety. `/pcguide open` requires a current, feasible [scheduler](009-scheduler.md) action and can append up to seven selected quest trackers. There is no live worker in this build. Commands accept at most 192 bytes.

| Input | Native output and identity |
|---|---|
| Selected log rows | One `complete` per quest with numeric `quest` and a localized title. The stable chapter is `log`. A hand-in or removal requires the player to choose the remaining IDs again. |
| `kill`, `loot`, object `interact` | `kill`, `collect` and `interact` with quest, one-based `oi` and typed NPC, item or object. Use the full observed objective requirement when available. Scope the chapter by slot. Native verb and quest distinguish rows. |
| `travel` or player waypoint | `goto` with map, x and y in percent. Leave the live frame implicit. The guide drives native navigation and pins. The command never overrides navigation with a second target. |
| `wait` | Native countdown in seconds. A timer does not award quest credit. |
| `accept`, `turnIn`, NPC `interact`, `useItem`, `buy`, `gather`, `craft`, `group`, `defer` | A localized `task` with relevant IDs and manual instructions. A timed offer includes the verified limit. A generic interaction cannot certify a conversation or gossip selection. |

[Actions.Request](../../addon/PolestarCompletionist/Actions.lua) copies only the allowed typed fields. It grants no feasibility. [Actions.Check](012-actions.md) supplies the confirmed objective total separately. Unknown shapes, unverifiable state or a stale generation withhold the chapter. Use the log manually in that case.

## Publication and recovery

- The shared [host adapter](../../addon/PolestarCompletionist/Adapters.lua) observes a normal guide before allowing a switch. It invalidates pending work when the active ID changes. A return requires the matching observed switch and an owned chapter. `back` never guesses an ID or closes a tab. An external target blocks changes even on identical coordinates. Only an ownerless `goto` matching our current registered point through Nav minor 1 can substitute for idle navigation.
- Use `lookup/polestarcompletionistroute/<chapter>`. For tasks, countdowns and waypoints, derive a stable chapter from the kind and sorted, schema-checked values. A different destination or manual decision must not inherit another's tick. Retain at most 32 registered chapters per session. The v1 API provides no unregister call. Further new chapters require a reload.
- Build fresh rows before changing the host. Check the returned ID, pack and step ownership. Registration and selection are separate host calls. A successful registration can survive a refused selection. Record the return point only on confirmed activation. Never re-register to update an open tab.
- `/pcguide update` and internal `ns.Guide.Update()` refresh the current owned chapter only. A different chapter needs an explicit player command. Identical revisions generate no host writes. Keep the last accepted revision on refusal. On `busy` coalesce to the latest request for one next-frame retry. Recheck session, active ID, version, combat, target, time and generation. An explicit log selection can be read afresh across a single server-second boundary. A checked action cannot outlive its original stamp. Never auto-refresh from a guide event.
- Polestar may retain completed earlier steps and discard marks on omitted future steps. The eight-row limit applies to submitted steps. A displayed guide is an advisory snapshot. The companion does not promise to erase stale host content, reselect a tab after reload or restore arbitrary player changes. Never infer credit, earned items or timing from a tick.

## Verification and rollback

[Phase 24](../phases/24.md) records the packaged scenarios and source replay. The [live checklist](../integration.md) remains open for switching, retention, version drift and rendering. To roll back, return to the ordinary guide and restore the complete Phase 23 package before reloading. No companion storage migration is needed. Leave host-owned saved state untouched. Review the adapter on guide or navigation contract changes. Next action is independent Phase 25 work.
