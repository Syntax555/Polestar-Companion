# Decision 022 • Character preferences and localization

**Phase 26, AE01–AE07.** Keep player preferences with the current character. Apply them to suggestions and presentation while preserving the quest inventory and every lifetime outcome. Limit each change to one validated replacement.

## Evidence and boundaries

| Source | Disposition |
|---|---|
| [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) `addon/Polestar/Core/Profiles.lua` 1–40 and 526–581 | ADAPT the migration pattern. `P.Load()` and `ns.RegisterMigration(id, fn, opts)` work on host profiles. Account and class inheritance could change another character. Leave both Polestar stores and their profile hooks alone. |
| Same pin, `addon/Polestar/Core/Locale.lua` 1–40 | ADAPT keyed strings. `Polestar.Language.Get()` and `Set(name)` use account preferences and language folders. The companion follows the client. Load no language addon. |
| [Atraeau](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) `types/WowForeverAPI.lua` 19375, 19850, 22506, 29234 and 31821 | REUSE `GetLocale()`, `IsLoggedIn()`, `GetServerTime()` and `UnitGUID("player")` through the adapters. Reference 1.60.1 build 70790, interface 16001. The installed build is unknown. |
| [Native guide adapter](020-native-guide.md) and [development pin](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) | REUSE the v1 active-guide, target ownership and combat checks. `/pcguide destination` gets a copy of the saved travel request. Saving or clearing never selects a guide or removes a waypoint. |
| [Licensing](../LICENSING.md) and [runtime manifest](../runtime-manifest.json) | No OPTIONAL SUPPLEMENT. Keep the host code and packs local. Rehash Choices.lua for the locale call only. The reader predicates are unchanged. Live verification and publishing remain BLOCKED. |

## Storage and language

EXTEND [Character.lua](../../addon/PolestarCompanion/Character.lua). Keep the owner-bound version 2 root. Phase 26 used `PolestarCompletionistCharDB`. See [Decision 032](032-companion-identity.md) for the name change. The [existing v1 bank migration](010-character-state.md) runs first. Add `settings.version = 1` only when settings are absent on an accepted store. A valid version 2 bank, hand-ins and positive history keep their identity. A failed owner, version, login or build check never authorizes a settings write.

IMPLEMENT [Settings.lua](../../addon/PolestarCompanion/Settings.lua). Validate the whole record, including the exact set of keys, enums, numeric bounds, booleans and optional travel request. Keep separate runtime and saved copies. An invalid known record suppresses paid, auction and group or PvP work and holds global recommendations. Report the problem through `/pcsettings`. Only an explicit reset repairs that section. Preserve an unsupported version even on reset. Never print a GUID or untrusted input.

`ns.Locale()` chooses deDE only for that locale and enUS on all other or failed reads. Command tokens stay identical. Both decimal separators work for saved coordinates. Labels and names are display data. Stored map IDs are integers. The [locale test](../../tests/localization.lua) inspects compiled message tables, dashboard labels and recovery pairs offline. No runtime debug access.

## Controls and consumers

| Setting | Default and effect |
|---|---|
| `budget` | `wallet` adds no extra cap to the provider budget or observed funds. A whole copper amount from 0 to 2,147,483,647 can only tighten those limits. Apply to a checked action, joint material plan or combined city spend and fare. A limit is per review, with no running expense history. |
| `ah` | Off. Exclude auction listings and estimates before scoring, and hold city auction errands. Opt-in still needs the [observed listing checks](015-materials.md). No auction queries or purchases. |
| `pvp`, `group` | Allow consideration by default. Existing participation, party, safety and readiness gates remain mandatory. Defer holds the corresponding [planner candidates](017-planner.md). Group deferral also holds group formation, dungeon errands and [run decisions](014-dungeons.md). Keep all tasks, including potential returns. |
| `scope` | World or one positive UI map ID up to 2,147,483,647. Start the dashboard on the reporting map when present, otherwise show the whole snapshot with a notice. The planner and checked quest steps compare the actionable map. Never infer one map from the other. |
| `destination` | Empty. `ns.Actions.Request` validates a travel request containing numeric map, x and y. Fractions are inclusive from 0 to 1. A syntactically valid point does not prove a reachable destination. |
| `stability` | Balanced. [Recovery](019-recovery.md) changes ordinary targets after at least 30 seconds with savings of both 15 seconds and 20%. Flexible uses 10 seconds, 5 seconds and 10%. Steady uses 60 seconds, 30 seconds and 30%. Relocation, failed checks and urgent commitments still take priority. |
| `performance` | Normal. [Scheduler](009-scheduler.md) and [visible scan](021-dashboard.md) target 0.75 ms and cap each slice at 64 steps or 32 rows respectively. Low targets 0.35 ms and caps both at 16. A single call can exceed either target. No extra refresh loop. |

## Provider contract and rollback

`ns.Settings.Hold(fact)` runs after basic placement and safety checks. Supply `zone` as the actionable UI map, `ah = true` for auction work, `pvp` and `group` as classification flags, and `copper` as a whole amount. With a deferral, only explicit false clears that classification. A numeric cap requires a known cost. For immediate quest steps the independent resolver supplies `zone`, `group` and the existing complete `mechanics` including PvP participation. Missing evidence cannot override restrictions. Keep the closing edges of held quests in the global index.

A valid edit advances character and ledger stamps. Rebuild an existing global index after a settings revision. An active worker receives `changes.settings` and `changes.reconcile` and must finish a full reconciliation before publishing. No worker starts from a command. An open dashboard rechecks on interaction. Use Refresh after changing preferences.

Revert the phase together with the reader hash and both manifests. The prior version 2 reader tolerates the extra field. Preserve the character file.
