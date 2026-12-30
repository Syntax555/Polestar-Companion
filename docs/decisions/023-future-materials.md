# Decision 023 • Forecast the next material needs

**Phase 27, AF01–AF07.** Answer two player questions. Which quests refer to an item, and what should I set aside for a set of quests? Keep the scope visible. Leave any decision to buy, store, sell or use an item with the player.

## Evidence and decisions

The private host paths below start at [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab/addon/Polestar). The public guide API v1 lacks this lookup. [Runtime pins](../runtime-manifest.json) and [Decision 008](008-runtime-access.md) cover the release ZIP, missing QuestDB build stamp and unsupported development variant.

| Source | Use |
|---|---|
| Quests/QuestDB.lua 148–169, 181–201 and 798–910 | REUSE `ItemQuests(itemID)` and `QuestRecord(questID)` through QuestData.lua. The host builds 100 quests per slice, then fires QUESTDB_ITEM_QUESTS. Nil can mean pending or absent. Never conclude the item has no uses. Check fields 9, 12 and 19 for starter, objective triples and handout. Only kind 2 is an item. Copy into caller-owned rows. |
| Quests/Tooltips.lua 204–262 and Core/Hooks.lua 72–136, 174–237 and 363–386 | ADAPT item decoration beyond the active guide. Register `Hooks.ItemLines(owner, fn)` for `fn(tooltip, link, itemID)`, add text via `Hooks.AddLine(tooltip, left, nil, r, g, b)` and remove with a nil callback. Leave dispatch, secret handling, forbidden frames and duplicates with the host. Require a compatible loaded reader. |
| Lookup/Codex.lua 211–222, 275–306, 345–359, 433–451, 555–573 and 798–820 | EXTEND the Choices.lua guard for loaded schema 1, build 1.60.1.70888. `Codex.Quest(id)` supplies objective, use, summon and explicit reagent fields. `Codex.Item(id)` supplies potential sources. Keep only the first numeric example per supported method in the first 96 entries. Mark truncation. Retired, absent and unrecognized records give no supply assurance. |
| [Atraeau](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) types/WowForeverAPI.lua 12293, 18350, 27864, 28923, 30309 and 31238 | REUSE [character reads](010-character-state.md) for stock, skill and recipe. EXTEND with `C_Container.GetContainerNumFreeSlots(bagIndex) → numFreeSlots, bagFamily` for bags 0–4. Only family zero contributes general space. Check `C_Timer.After(seconds, callback)` against the API export for 1.60.1 build 70790, interface 16001. [Verification](../../tests/verify_client.py) checks declarations and the globals inventory. |

No optional database supplement. Installed data stays with the host. The [license gate](../LICENSING.md) still prevents data bundling and publication.

## How to read the list

- IMPLEMENT one scoped forecast in [Future.lua](../../addon/PolestarCompletionist/Future.lua). Item mode uses the host reverse index. Quest mode builds a small reverse map by item from selected Codex slots. This covers event reagents the host index omits. Keep use and summon tools visible without assigning them a consumption quantity. Neither mode enumerates indirect recipe inputs. The [material planner](015-materials.md) still requires confirmed compatible consumptions and offers.
- Sort and deduplicate up to eight input IDs. Reject over 16 items or 64 links. Consult the [ledger](011-ledger.md) once per quest. Exclude credited goals unless an active repeat requires another set. Keep repeats without an active run, choices, profession barriers and missing credit observations separate. A potential requirement can still have other gates. A finished active event removes its reagent claim only with matching event evidence. Check each attribution in the quest lines.
- Sum explicit spends and counted objectives as a conservative forecast for the listed goals. Unknown counts stay unknown. Two objectives might share a reusable copy. No count proves a future loss, safe disposal, or a jointly feasible set of quests. Apply carried stock once per item. Show the bag gap separately. For any remaining gap, subtract only a current, usable character bank count. A closed bank leaves a historical count and unknown net shortage.
- Recheck skill rank and learned recipe for each displayed craft. A general vendor listing without a limited flag or a learned recipe suggests a way to replace stock. With at most two free general slots, suggest banking extras or obtaining them later. Otherwise favor keeping needed copies. Protect stock when replacement is uncertain. This heuristic does not verify actual fit, binding, vendor access, price, ingredients, availability or safe travel.
- Run the command in slices of up to eight steps under the [performance preset](022-settings.md). An individual host call or chat rendering may exceed the target. An interrupted or superseded draft cannot publish partial totals. The synchronous `ns.Future.Review(mode, ids)` entry point exercises the same steps in tests. No ongoing worker, automatic item action or new saved field.
- Tooltips start off each session. Cache only the latest command result. Check character serial, elapsed server time (up to 30 seconds), Codex identity and QuestDB availability on hover. A stale report offers the original command again. No reverse lookup or inventory walk runs on hover. Rerun after loading a pack or changing state.

## Rollback and next action

Disable tips with `/pcmaterials tips off`. Reverting the phase restores the old reader pins, manifests, tests and builder without a data migration. [Live checks](../integration.md) remain BLOCKED without a client. See the [phase report](../phases/27.md) for offline evidence and outstanding risks.
