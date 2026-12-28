# Decision 012 • Check one immediate action

**Accepted for Phase 16, 2026-12-28.** F01–F07 cover advisory data and simulated publication. Future planning can consider several stops, but only the next step can use the current log, carried inventory and budget. A suggested pickup cannot grant quest credit. A suggested hand-in cannot free a slot.

## Evidence and reuse

Paths below refer to [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab). The [development pin](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) supplies a second integration comparison. Polestar code has GPL-3.0-only terms with scoped exceptions and distinct pack data notices. The [license review](../LICENSING.md) keeps host code, catalogs and client data out of the addon.

| Path and signature | Decision |
|---|---|
| `docs/API.md` lines 90–108 and `addon/Polestar/Core/Automation.lua` lines 250–287 | `Polestar.API.ReplaceSteps(guideId, steps)` retains supplied step tables and matches goals by verb and target. The host can call `AcceptQuest()`, `CompleteQuest()` and `GetQuestReward(index)`. Keep the companion's action records private. Never pass them to guide playback, the macro system or a secure button. |
| `addon/Polestar/Core/Engine.lua` lines 19156–19172 and `Core/Compat.lua` lines 818–824 | ADAPT the capacity check in `Own.logRoom()`. The guide reserves two slots and `Compat.GetLogCap()` substitutes 40 for an unreadable or zero cap. Require actual comparable counts for a standard pickup. Never borrow spare capacity from a planned hand-in. |
| `addon/Polestar/Core/Compat.lua` lines 498–537, 583–595 and `Core/Materials.lua` lines 382–399 | ADAPT the active quest and counted objective checks behind `Compat.IsQuestReadyForTurnIn(id)`. Use current native observations. Treat carried units separately from bank snapshots, mail and future receipts. |
| `addon/Polestar/Nav/Journey.lua` lines 384–438 and `Nav/Travel.lua` lines 4068–4076, 4140–4153 | `Polestar.Nav.API.Estimate(nil, nil, nil, map, x, y)` can supply seconds for a shortlisted destination. An estimate cannot establish access. Use supplied evidence, avoid cold calls at publication and never start navigation. |

REUSE the [character adapter](010-character-state.md), [quest ledger](011-ledger.md) and [acquisition evidence](006-acquisition.md). The [Atraeau export](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) describes interface 16001, build 1.60.1.70790. It is a development reference with no assumed redistribution rights. No new client call or event is needed. See [verified signatures](../research/forever-api.md), `docs/api.json` and `types/WowForeverAPI.lua` at that pin.

- `C_QuestLog.GetNumQuestLogEntries() → numShownEntries, numQuests` (23382), `GetMaxNumQuests()` and `GetMaxNumQuestsCanAccept()` (23358–23362) supply the counts. Compare occupied quests to both positive limits only after the resolver establishes comparable populations. A missing limit stays unknown. A known full applicable limit blocks acceptance.
- `C_QuestLog.IsOnQuest(id)` (23537), `GetQuestObjectives(id)` (23437), `IsFailed(id)` (23520), `IsComplete(id)` (23512) and nullable `ReadyForTurnIn(id)` (23633) supply the active attempt. `IsQuestDisabledForSession(id)` (23558) guards a new acceptance. Prior hand-ins and account flags cannot substitute for an active log entry.
- `C_Item.GetItemCount(id, false, false, false, false)` (18350) and `GetMoney()` (22262) supply carried counts and copper. `C_SkillInfo.GetSkillLineInfoByID(id)` (27864), `C_SpellBook.IsSpellKnown(id)` (28923) and `C_TradeSkillUI.IsRecipeProfessionLearned(id)` (30309) supply skill and recipe checks. `UnitOnTaxi("player")` (32189) guards travel. `GetNumGroupMembers()` is a globals-only lead. Keep group support provisional.

## Request and result

[Actions.lua](../../addon/PolestarCompletionist/Actions.lua) implements `ns.Actions.Check(request, inspect, token)`. A request is a plain table with a `kind` and exactly the listed fields. IDs are positive integers through 2,147,483,647. Objective indexes are 1–64 under the existing adapter bound. Unknown verbs, extra fields, executable payloads, metatables and malformed values are invalid.

| Kind | Other fields | Additional prerequisites and possible effects |
|---|---|---|
| `accept` | `quest` | Inactive, enabled for this session, ledger `canAccept` true and a free standard log slot. May activate the quest and occupy one slot. |
| `turnIn` | `quest` | Active, successful, complete, ready and coherent objectives. May finish the quest and release one slot. |
| `travel` | `map, x, y` | Positive UI map and finite fractions in [0, 1]. Check access and taxi state. Destination is a proposed position. |
| `kill` | `quest, objective, npc` | Matching open monster objective. Attempt credit on a kill. |
| `loot` | `quest, objective, item, quantity` | Matching open item objective and room for the proposed units. May acquire items and advance that objective. |
| `interact` | `quest, objective, targetKind, target` | Match an NPC or object to an open objective before attempting the interaction. Use `npc` or `object`. |
| `useItem` | `quest, objective, item` | Match an open objective and carry the item plus any consumed inputs. A reusable item requires one carried copy. |
| `buy` | `vendor, item, quantity` | Confirm the offered lot, usable stock in units, capacity and total price. May receive the specified units. |
| `gather` | `node, skill, item, quantity` | Confirm the node, current rank and output space. Yield remains unconfirmed. |
| `craft` | `spell, skill, item, quantity` | Confirm the rank, known spell, learned profession, total inputs and output space. No profession change is ever proposed. |
| `wait` | `seconds` | Positive finite duration. Proposes elapsed time only. No timer or assumed reset. |
| `group` | `members` | Desired size from 2 through 40 in this model, larger than the current group. The resolver must check the actual group limit. Never invite anyone. |
| `defer` | `quest, reason` | Record an intention to revisit for `blocked`, `unknown`, `choice` or `later`. Leave the quest and its history unchanged. |

For a successful check, `state` is `feasible` and `mode` is `advisory`. The result owns a fresh `request`, `requires`, `cost` and `effects`. Its `outcome` is `unconfirmed`. The caller must wait for new observations before relying on any effect. Refusals contain only `state` and a reason. A proven negative is `blocked`. Missing, stale, contradictory or unreadable evidence is `unknown`. An unsupported request is `invalid`. A known block takes priority over a missing field in the same current check. No command, guide, world mutation or background scan is installed.

## Independent observations

Except for wait and defer, call `inspect(requestCopy, token)` on demand. This is a trusted internal provider separate from the proposed data. It must recheck the exact method, actor, target, quantities, current character and location for that generation. Return a plain table. Incomplete evidence must stay absent. The positive fixtures exercise this contract. Production has no general provider yet.

- Require `current` and `available` true. Availability covers all method-specific restrictions, including location, access, availability of the actor or source, cooldowns, lot terms and other costs. Decline unsupported currencies, bindings or conditions. For quest changes and objective attempts require `lossClear` from an independent review of [choice and window risks](004-dependency-graph.md). Require `logComparable` for accept and `matches` for each objective target. A visible offer alone is insufficient.
- For a quest attempt require that exact active, nonfailed quest, a confirmed unfinished objective and no prior readiness. Only the current accepted attempt can earn new credit. The four objective actions record an attempt without writing a count. Use acquisition kinds for preparation without quest credit.
- Supply `copper` for the entire action, including a known zero. Missing price holds the step. Supply finite nonnegative `seconds` when known. An absent estimate stays `"unknown"`. If a time limit applies, supply `remaining` in seconds and require a known duration within it. Supply `stock` for purchases and `minRank` for gathering and crafting.
- `inputs` maps at most 16 consumed item IDs to positive total units, including reagents. Supply an explicit empty table for a known empty set. Require this map for accept, turn-in, use-item and craft. Check carried counts in numerical ID order. Keep consumption separate from the presence of a reusable item.
- For a positive integral output `quantity`, require `stackSize` and compatible partial `stackRoom` in units. Reserve `ceil(max(0, quantity - stackRoom) / stackSize)` slots. For other quest work supply the assessed `slots`, including starter items and selected rewards. Compare positive demand to `freeSlots` compatible with this output. The provider must account for locked stacks, restricted bags, unique limits and any other outputs. Ambiguous slots cannot establish space. Never count future consumption as free space.

## Publication, review and rollback

EXTEND [Scheduler.Start](009-scheduler.md) to accept `Start(step, inspect)` for an action worker. Stage one `draft.action`. On the final step, check reconciliation, rebuild the advisory from the request and current facts, recheck native observation revisions and verify generation and clock before the swap. Only `{ action = checked }` is published. Reject `draft.actions` lists. Existing diagnostic workers retain their ordinary draft contract. The reserved action field always passes through validation, even without an inspector.

`Status()` exposes `blockedAction`, `unknownAction` or `invalidAction` and a refusal code for checked requests. Refusal discards the draft, retains pending changes and leaves any previous plan stale. Resume explicitly or invalidate again. Recheck evidence before presentation if the consumer has waited. A current token alone cannot guarantee live affordability or availability.

[Fixture results](../phases/16.md) cover both manifests. Revisit the contract when a provider, planning worker, new client build or new action kind arrives. Keep [live checks](../integration.md) open. To roll back, stop the worker and restore the preceding companion package with the client closed. No persistence migration is needed.
