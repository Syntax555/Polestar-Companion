# Decision 010 • Character observations

**Accepted for Phase 14, 2026-12-28.** V01–V08 support I02, I11 and I12. Read the logged-in character by ID or row when requested. Preserve unavailable values, conflicting evidence and older samples. The [ledger design](002-scaffold.md) still separates player state from guide progress. There is no planner or gameplay automation in this change.

## Evidence and reuse

Paths below start in `addon/Polestar/` at [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab). [Development](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) supplies a second integration replay. See [rights and exclusions](../LICENSING.md).

| Host evidence | Decision |
|---|---|
| `docs/API.md` lines 31–49 and `Core/Compat.lua` lines 498–537 | REUSE `Polestar.Compat.IsOnQuest(id)`, `IsQuestCompleted(id)` and `IsQuestReadyForTurnIn(id)` under API v1. Keep positive hints in `polestar`. These helpers flatten some unreadable values to false. Native fields remain independent. |
| `Core/Compat.lua` lines 99–110, 211–225, 649–680, 818–824 and `Core/Engine.lua` lines 19167–19170 | Avoid the host's fallback level, faction, money and cap. The host reports that a standard cap of zero can be spurious. Preserve the observed quest count and both positive limits independently. |
| `Quests/QuestDB.lua` lines 934–945, `Core/Materials.lua` lines 382–407 and 448–462 | ADAPT bulk completion reads and per-item subtraction. Page over the returned ID array only on request. Sample a requested item while its bank is visible. Leave the host's bank, mail and alt tables private. |
| `Core/Compat.lua` lines 1456–1475, 1716–1744, 1778–1793 and 1873–1887 | ADAPT numeric skill, spell, map and faction reads. A spellbook result, profession eligibility and the recipe's learned hint answer different questions. |
| `GroupFinder/Group.lua` lines 67–71 and `Maps/Maps.lua` lines 129–151 | Guard the group count and saved instance tuple used on this branch. Neither a missing roster read nor absent save APIs establish a negative result. |
| `Core/Init.lua` lines 1672–1702 and `Alts/Snapshot.lua` lines 349–401 and 486–490 | IMPLEMENT local storage after login, with a separate owner check. No name fallback, cross-character lookup or writes to the host. |

The [Forever reference](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) identifies 1.60.1 build 70790, interface 16001. The [signature matrix](../research/forever-api.md) lists arguments, nullable results, event payloads and lines in `types/WowForeverAPI.lua`. [verify_client.py](../../tests/verify_client.py) checks the pinned `docs/api.json`, declarations and globals, including the 47 listener names and additional calls `GetBindLocation() → cstring` (22139), `GetMoney() → number` (22262) and `C_SpellBook.IsSpellKnown(spellID, spellBank = Player) → bool` (28923). This is a development reference. The installed client remains unverified.

## Reader contract

[Character.lua](../../addon/PolestarCompanion/Character.lua) exposes `ns.Character.Read(kind[, key, ...])` and `ns.Character.Current(result)` to companion modules. [Observations.lua](../../addon/PolestarCompanion/Observations.lua) handles the following queries. Numeric IDs are positive integers through 2147483647. Row and slot numbers start at one. Use zero for the backpack.

| Query | Reading and interpretation |
|---|---|
| `identity`, `money` | `UnitClass` and `UnitRace` third results, `UnitFactionGroup` first tag, `UnitLevel` and copper. A failed field can coexist with other usable values. |
| `log`, `entry(index)` | `C_QuestLog.GetNumQuestLogEntries()`, `GetMaxNumQuests()`, `GetMaxNumQuestsCanAccept()` and `GetInfo(index)`. Preserve headers and hidden flags. Re-read indexes on log changes. Different count populations preclude a general free-slot formula. |
| `history` | One `GetAllCompletedQuestIDs()` call. Read `ids` then call `Next()` for up to 64 IDs per page. Stop on `nil, "end"`. On `deferred` retry outside combat. Restart on `stale` and withhold coverage on failure. Treat IDs as a set. No catalog filter or guarantee of historical completeness. |
| `quest(id)` | Keep `IsOnQuest`, `IsQuestFlaggedCompleted`, `IsQuestFlaggedCompletedOnAccount`, `IsRepeatableQuest` and `turnedInAt` distinct. Active quests add `IsFailed`, `IsComplete`, `ReadyForTurnIn` and up to 64 copied `GetQuestObjectives` rows. Ready with an unfinished counted item or monster shortage yields `conflict`. Removal alone proves no completion. |
| `professions`, `skills`, `skillRow(index)`, `skill(id)` | `GetProfessions()` slots resolve via `GetProfessionInfo(index)` returns 3, 4 and 7. Prefer `C_SkillInfo.GetSkillLineInfoByID(id)` for rank. Enumerate with `GetNumSkillLines()` and `GetSkillLineInfo(index)`. Skip headers. Missing lines can be hidden or unavailable. |
| `recipe(spellID)`, `reputation(factionID)` | Keep personal `spellKnown` apart from `C_TradeSkillUI.IsRecipeProfessionLearned` and `GetRecipeInfo(...).learned`. The latter is a hint because the export omits the return fields. `C_Reputation.GetFactionDataByID` supplies reaction, standing, thresholds and account scope. |
| `bag(index[, slot])`, `item(itemID)`, `bank(itemID)` | `C_Container` supplies slots, stack size, binding and lock. An empty or unreadable slot is ambiguous. `C_Item.GetItemCount(id, includeBank, false, false, false)` excludes uses, reagent and account bank. Subtract carried count once while open with `C_Bank.CanViewBank(Enum.BankType.Character)` true. Record `CanUseBank` separately. Missing access or invalid totals yield a stale sample or unknown. |
| `map`, `travel`, `taxi(uiMapID)` | Separate `C_Map` UI fractions from `UnitPosition` world coordinates. Reject zero pairs. Keep `UnitOnTaxi` and bind location separate from `C_TaxiMap.GetTaxiNodesForMap` discovery for up to 256 nodes. No route or reachability inference. |
| `group`, `instance` | `UnitInParty("player")`, `UnitInRaid("player")`, `IsInRaid()` and `GetNumGroupMembers()`. Keep `IsInInstance()`, difficulty and `GetInstanceInfo()` result 8 independent from saved progress. |
| `lockouts`, `save(index)`, `encounter(mapID, encounterID, difficulty)` | Wait for `UPDATE_INSTANCE_INFO`. Use `GetNumSavedInstances()`, `GetSavedInstanceInfo(index)` and `C_RaidLocks.IsEncounterComplete(...)`. Preserve reset seconds, extension, difficulty, lock and counts. A save ID cannot identify a dungeon page. Encounter end or difficulty changes require another update. |

Results use `known`, `partial`, `unknown`, `conflict` or `stale`. Missing keys remain unknown. Preserve explicit false and zero. Read results as immutable observations with source, scope, server time, session and revision where available. Account completion is always a separate field. Never display raw client errors. A positive host hint or prior hand-in cannot replace a current native answer.

## Lifetime and failure behavior

One event frame has no `OnUpdate`. Login, world entry and late load establish a session via `IsLoggedIn()`, `UnitGUID("player")`, `GetServerTime()` and the existing build check. Leaving the world or logging out invalidates it. A changed owner resets the session. A missing owner or clock blocks attribution.

`Current` accepts only known or partial results with working subscriptions in their domain, a matching session and revision and age from zero through 30 server seconds. Map observations expire at the next second. Lockout age starts at the last update. These conservative limits are local policy. Check each needed field again before acting. Re-read location when precision matters. Data access stays available when a domain loses registration, but its results cannot be reused as current.

Watch updates and faction changes invalidate a single ID where possible. After 128 distinct keys or an unreadable key, invalidate that whole domain. Bags invalidate affected counts and quest objectives. Skills changes invalidate profession and recipe reads together. Movement never triggers a history scan. Bulk history and taxi lists defer in combat. Use the [scheduler](009-scheduler.md) for future multi-step reconciliation.

## Storage and rollback

Both Phase 14 manifests declared `SavedVariablesPerCharacter: PolestarCompletionistCharDB`. [Decision 032](032-companion-identity.md) changes the file and global names while keeping the v2 record. Schema 2 stores `owner`, `version`, `turnedIn[questID] = serverTime` and `bank[itemID] = {count, at}`. Only `QUEST_TURNED_IN` writes hand-in evidence. Bank samples update on request. At 128 keys new items remain readable without persistence. Existing samples can still refresh. Keep the GUID and file private. No roster, location, recipe list or Polestar data is persisted.

The version 1 input is a test migration shape with `owner`, `version`, one `bankAt` and numeric counts by item. Phase 13 shipped no store. Validate the complete bounded bank before replacing the root. Reject other owners, unsupported versions, malformed bank samples and future timestamps. Validate individual hand-in timestamps on read. Failed migration leaves the original root in place. Live reads can continue without persistence.

To roll back, close the client, back up the per-character SavedVariables file locally and restore the previous companion package. The prior build ignores this store. See [test results](../phases/14.md). Next, check the [live checklist](../integration.md) before relying on registration, time limits, the bank enum or globals with inventory evidence only. These include profession slots, group size, raid membership and the saved-instance tuple. No external supplement or distribution is authorized here.
