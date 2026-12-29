# Decision 015 • Reserve shared materials before choosing a source

**Accepted for Phase 19, Y01–Y07.** Two quests can consume the same item. A third use can be hidden in a recipe. Sum the actual claims before spending stock, money or bag space. Keep the result advisory and local to one review.

## Evidence and reuse

Paths below refer to [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab/addon/Polestar). These internal helpers inform the design. The companion does not call them. [Decision 006](006-acquisition.md) pins the item sources and identifies unresolved uses. [Licensing](../LICENSING.md) covers the separate code and data terms.

| Source | Decision |
|---|---|
| `Core/Materials.lua` 238–304, `SelfFound()`, `CanGather(g, player)` and `Way(guide, item, player, farmMinutes)` | Adapt the separation of methods. Use current rank for each gathering or crafting option. Future training in a guide never supplies a rank. The provider checks player restrictions before offering a method. |
| Same file 382–407 and 522–534, `Have(item)` | Reuse the [character adapter](010-character-state.md). Only spend unreserved bags and current, usable character bank stock. Exclude mail, alts and past observations. |
| Same file 589–606, 652–681, 990–1095, `NoteSearch(item, rows)`, `Price(item, count)` and `Search(item, count)` | A cached or third-party price can be an estimate. Only a complete, matching, currently observed quote can supply units. No query or transaction path. |
| `Quests/AuctionBuys.lua` 158–171, 263–277, 308–345, 413–465, `tradeable(id)`, `List(scope)` and `Judge(id, count, goal, buys)` | Keep binding checks. A maximum across requirements can undercount independent spends. Use one claim per verified consuming slot. |

[Atraeau](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) documents build 1.60.1.70790, interface 16001. The following references are in `types/WowForeverAPI.lua`. [Client evidence](../research/character-auction.md) includes the event and result shapes.

- Existing readers use `C_Item.GetItemCount(itemInfo, includeBank, includeUses, includeReagentBank, includeAccountBank)` (18350), `GetMoney()` (22262), `C_SkillInfo.GetSkillLineInfoByID(id)` (27864), `C_SpellBook.IsSpellKnown(id)` (28923) and `C_TradeSkillUI.IsRecipeProfessionLearned(recipeID)` (30309).
- A future provider must validate class and binding from `C_Item.GetItemInfo(itemInfo)` (18415, returns 12 and 14), copy state from `C_Item.IsBound(itemLocation)` (18573) and vendor terms from `C_MerchantFrame.GetItemInfo(index)` (20383). Check currency and actual availability separately.
- `C_AuctionHouse.GetCommoditySearchResultInfo(itemID, index)` and `GetItemSearchResultInfo(itemKey, index)` (8728, 8766) have different price units. Check `HasFullCommoditySearchResults(itemID)` and `HasFullItemSearchResults(itemKey)` (8883, 8887). No live reader was added. The existing listener tracks `AUCTION_HOUSE_SHOW`, `AUCTION_HOUSE_CLOSED`, `COMMODITY_SEARCH_RESULTS_UPDATED` and `ITEM_SEARCH_RESULTS_UPDATED`. An untracked event disables the auction stamp. Either update invalidates all prior quotes.

## Interface

`ns.Materials.Plan(needs, run, inspect)` reviews a small scope synchronously. Supply plain tables that stay unchanged for the call. A trusted provider is responsible for scope, source identity, compatible combinations, player restrictions and current evidence. The planner makes no catalog scan and starts no worker.

- `needs` contains 1–16 distinct `{quest, slot, kind="item", item, count}` consumptions. IDs and quantities are positive integers. Slots run from 1 to 64 within a quest. Exclude reusable tools, already covered spends, kills and objectives whose actual consumption is unresolved.
- `run` includes `serial, at` from `ns.Character.Stamp()`, `safe=true` for the combined scope, a whole copper `budget`, nonnegative `secondsPerCopper`, compatible `freeSlots` and `legs[id]={travel, overlap}` in seconds. A leg can be shared only when all its uses fit one trip. Credit at most its travel time.
- `inspect(item)` returns `{id, current=true, keep, stackRoom, stackSize, offers}`. Exclude locked or previously reserved carried copies via `keep`. Count only compatible remaining stack room. For exchanges provide `class, binding, exchangeAllowed` and identify any `questItem`. Do not combine duplicate reports of the same stock. Give each independent supply a stable numeric `key` within the item. At most one bank entry is allowed.
- A method gives `key, kind, current=true, available=true, safe=true, leg, stock, lot, copper, seconds, uncertainty`. Stock is a finite quantity in units. Lot is units per action. Copper, work seconds and the nonnegative uncertainty penalty in seconds apply per whole lot. Only copper is supported. Withdrawals use lot one and the observed bank count. For drops, rewards and gathering the provider must justify the possible yield, effort and risk. Assumed yields do not update the character.
- `vendor` needs the NPC ID in `vendor`. Both vendor and `trade` require complete terms. Trades also need `bound=false`. Auction and trade exclude bound copies, quest items, pickup binding and missing transfer rights. Ordinary unbound, equip or use binding still requires explicit exchange clearance.
- `auction` needs `evidence="observed"`, matching `item`, `complete=true`, positive buyout, `session=ns.Character.AuctionStamp()` captured with the quote and `observed <= run.at < expires` in server seconds. `priceKind="unit"` requires lot one and `"stack"` requires the entire listed stock. `evidence="estimate"` can produce a labeled price in `estimates` only. Never copy a new stamp onto an old quote.
- `gather` and `craft` require `skill` and `minRank`. Crafting also requires a known `spell`, learned profession and `inputs[reagentID]=unitsPerLot`. Both direct evidence and recursive dependencies must fit the scope.

## Reservations and results

Visit at most sixteen item IDs, six offers per item and eight distinct inputs per recipe. Stop descending new items after six levels. Reject circular methods and retain alternatives. Process parents before inputs so every recipe adds its exact shortfall to outstanding demand before the input is allocated. Try mixtures of whole lots. Roll back each branch's reservations, including shared travel. Count incoming stacks using the [action check](012-actions.md) and reserve room for all inputs and outputs together. This can defer plans that would fit after intermediate consumption.

Minimize `work + travel - overlap + uncertainty + copper × secondsPerCopper` subject to cash, budget and capacity. Break ties by lower copper, uncertainty and slots, then stable numeric traversal. Stop after 128 lot attempts. A limited result gives no guarantee of optimality. Large mixes can be missed. Safety always precedes scoring.

- `feasible` contains `claims[quest][slot]`, `items[item]` with required, carried, incoming and surplus units, `cost` and prerequisite-first `steps` keyed to the offers. Check `limited` and `rejected[item][key]` for alternatives the search could not use. Key zero describes an item-level issue. Diagnostics include discarded branches.
- `blocked` indicates a known constraint within the supplied alternatives. `unknown` preserves uncertainty or an unfinished search without a complete result. Neither exposes partial steps or allocations. Bad scope, missing safety clearance, stale or changed observations and unreadable calls return `nil, reason`.
- Reservations end with this calculation. Recheck actual holdings, the quote and every [immediate suggestion](012-actions.md) before use. No automatic purchase, trade, crafting, profession change or quest progress.

## Verification and next action

[Phase 19](../phases/19.md) covers the source comparison and packaged simulations. Recheck the assumptions on client, data or schema changes. Keep live use disconnected until a provider verifies consumption, availability, binding, shared trips and frame cost. To roll back, remove this module from both manifests and the package list together, then revert the isolated auction event tracking and restore the prior package tests.
