# Decision 011 • Eligibility, history and quest counts

**Accepted for Phase 15, 2026-12-28.** E01–E08 cover the pinned inventory and controlled character observations. P04–P07 still require live evidence. A character can have completed a quest, lost the required profession and no longer meet its start conditions. Keep the two answers and their evidence separate.

## Evidence and options

Paths start at `addon/Polestar/` in [release 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab). [Development](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) shares the version string. The public guide API in `docs/API.md` lines 1–7 excludes private readers. Keep the [existing compatibility checks](008-runtime-access.md) and [license restrictions](../LICENSING.md). The host code is GPL-3.0-only with scoped exceptions and separate pack data notices.

| Evidence | Decision |
|---|---|
| `Quests/QuestDB.lua` lines 128–166, 550–574 | REUSE `QuestRecord(id)` and `PlayerContext(info, ctx)` on the compatible loaded pack. Validate the field positions, combine the low mask and high bits × 2³² and pass observed class, race and faction tokens. Ignore host defaults for missing fields. A missing bit leaves that check unknown. |
| `Quests/QuestDB.lua` lines 584–648 and `Core/Closes.lua` lines 206–292, 312–319 | ADAPT the gates. `IsEligible(r, ctx)` and `CheckAvailable(id, ctx, isDone, isOn, opts)` can filter seasonal or grey content. The guide warnings can omit zero-XP losses. Preserve these IDs with individual reasons. |
| `Lookup/Codex.lua` lines 433–485, 493–532, 544–550, 816–819 | EXTEND the guarded `Codex.Quest(id)` read for rank, reputation, spells, repeatability, log map, parent and required active quests. Check at most 12 blockers for a reciprocal link. A one-way closure stays directional. The [offline graph](004-dependency-graph.md) still owns full reverse previews and breadcrumb risks. |
| `Core/Compat.lua` lines 863–889 and [character observations](010-character-state.md) | ADAPT `GetOfferedQuests(source)` to use only an observed open gossip window. Read positive matches from up to 64 rows. Unknown, closed or absent offers cannot prove a block. |

The [Atraeau development reference](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) describes interface 16001, build 1.60.1.70790. It provides signatures only. See `types/WowForeverAPI.lua` lines 23537–23594 for `C_QuestLog.IsOnQuest(questID)`, `IsQuestFlaggedCompleted(questID)`, `IsRepeatableQuest(questID)` and `IsQuestDisabledForSession(questID)` returning booleans. Lines 16123 and 2762–2775 give `C_GossipInfo.GetAvailableQuests() → GossipQuestUIInfo[]` with `questID`. Keep grey rows. Lines 31719 and 32302 supply the second returns of `UnitClass("player")` and `UnitRace("player")`. The event export in `docs/api.json` lists `GOSSIP_SHOW(uiTextureKit?)`, `GOSSIP_CLOSED(interactionIsContinuing)` and `GOSSIP_OPTIONS_REFRESHED()`. Registration and actual delivery remain unverified in game.

## One row per character and ID

`ns.Ledger.Lookup(id)` implements `/pcledger <quest ID>`. Use a positive integer up to 2,147,483,647. Invalid input returns nil. The query checks the requested ID and bounded direct dependencies, never requests a pack load and discards its temporary cache. Recheck observed revisions before returning. A stale read yields unknown with reason `changed`.

`ns.Ledger.Rules(id)` accepts either compatible reader. When both supply a record, compare side, race and class masks, minimum level, fallback zone, skill, all/any prerequisites and closures. Withhold conflicting fields, mark the row disputed and preserve independent observations. Neither reader certifies complete coverage. Missing data, unsupported calls, absent seasonal information and indirect completion witnesses cannot establish success or permanent loss.

The result carries `current`, `reason`, `lifetime`, `lifetimeReason`, contributing `reasons`, `ever`, `canAccept`, `repeatable`, `choice`, `zone` and `bucket`. Boolean values can be unknown. Numeric suffixes identify gates such as a minimum level or quest. Apply the following current states in order.

| State | Decisive evidence |
|---|---|
| active | In the log, including a new run of a repeatable. |
| completed | Direct character flag with no established repeat rule. |
| disabled | Explicit server rule or current session flag. Only the former can establish lifetime disablement. |
| ineligible | Observed faction, race, class or maximum level exclusion. |
| missed | Complete, confirmed and undisputed rules plus a permanently closed opportunity. The target must be inactive, incomplete and without prior credit. Its blocker or required active quest must be complete and inactive. Both must be known one-time quests. |
| exclusive | Active or completed blocker, or conflicting specialization. An otherwise open reciprocal choice also gets this label and can be accepted under complete rules. |
| deferred | Missing profession with observed rank zero, closed season or pending reset. An unreadable rank remains unknown. |
| locked | Minimum level, rank, reputation, spell, prerequisite or active window unmet. |
| unknown | Missing, inconsistent or insufficient evidence. |
| repeatable / available | Open under complete rules, or a positive current NPC offer with no known block and explicit inactive and session-enabled observations. |

A visible offer can resolve an unknown current label while leaving `canAccept` unset. This flag concerns start gates only. It never certifies log capacity, loss safety or route feasibility. A known block sets it false. No client action, profession change or profession recommendation follows.

Lifetime credit takes priority. Retain a positive character flag, observed hand-in or previous credit for that owner even through a missing flag, profession change or reset. Add `completedAt[id]` to version 2 storage only on a positive, scoped character read. This is observation time. `turnedIn[id]` remains the separate event time. Ignore account-only flags and guide hints. Storage failures leave persistence unconfirmed. Without credit, check permanent disablement, immutable exclusions and proven loss before unknown evidence or a choice. Complete rules can establish a conditional goal for an absent profession or potential for an otherwise attainable start. This direct test cannot prove a future route.

## Denominators and updates

- **Coverage** uses the distinct IDs in the declared input union. Keep unresolved, disabled, missed and mutually exclusive IDs. Count each historical completion once in `credited`, regardless of repeat count. Treat it as a count only.
- **Personal one-time goals** use `earned / goals` only for a declared, evaluated scope with a positive denominator. Assign exactly one bucket in priority order, starting with server-disabled, ineligible, missed, repeatable and exclusive. Send incomplete, disputed or recurrence-unknown records to unknown. Separate remaining conditional and unknown lifetime cases. Only the rest enter `goals`, including known potential behind temporary gates. `earned` is the credited subset of those same IDs. Keep both alternatives outside that ratio. Prior credit remains in `credited` even when an ID moves buckets. The release readers alone yield zero certified goals, so no percentage is shown.
- **Reporting map** uses the Codex quest-log UI map (`logZone`, normalized to `logMap`), then a usable fallback `zone`, otherwise 0 for unassigned. Never substitute an AreaTable `logArea`, a travel stop or a second objective map. For quest 17 the log map 1418 wins over 1432. Sum each [map row](../ledger-coverage.md) once.

`ns.Ledger.New(rules, observe)` returns a caller-owned book scoped to one owner and catalog revision. Supply normalized rules by ID and observations by kind and key. Missing data may return nil. Only controlled tests provide `complete`, `confirmed`, global disablement and reset windows. Refresh each input ID once and treat `rows`, `totals` and `zones` as read-only. `book:Affected(kind, key)` returns sorted IDs that consumed that input. Call `book:Refresh(id)` once per affected ID to replace its contribution and subscriptions. It reads direct flags, never another row's inferred completion. Replace the book on owner or catalog change and reconcile broad invalidations before using totals. The addon starts no whole-catalog worker. The [replay](../phases/15.md) is the aggregate consumer.

## Review and rollback

Recheck [client behavior](../integration.md) and rerun both manifests when a signature, pack, rule source or build changes. Server policy, reset timing and complete eligibility remain blocked on evidence. Revert the Phase 15 change as a unit to restore the previous readers, manifest hashes and package list. Version 2 tolerates the additional history table. Preserve local SavedVariables and keep them private.
