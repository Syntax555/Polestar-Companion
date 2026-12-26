# Magic Magnat for Polestar

**ADAPT the registration sequence.** The zone index demonstrates a separate addon presenting generated guides through Polestar. Its filtered leveling catalog cannot establish lifetime completion, and its internal hooks are unsuitable as dependencies. This is static source evidence for S03, I01, I03, P04, P13 and P15.

## Identity and rights

[CurseForge file 10239772](https://www.curseforge.com/wow/addons/magic-magnat-for-polestar/files/10239772) is the v1.5.15 file named on the [listing](https://www.curseforge.com/wow/addons/magic-magnat-for-polestar). The linked [source at tag v1.5.15](https://github.com/Eldengrove/MagicMagnat_InSiteGuide/tree/f4dc7d8ddbe13bf97ee9daf46adef135341e7de8) is pinned below. The source and listing agree on version. ZIP equivalence and live client compatibility remain unknown.

Root and addon `LICENSE.txt` match and identify GPL-3.0-only, with credit to Polestar for quest and coordinate data. Inspect original data rights separately before redistribution. No files are incorporated. Paths below are relative to `MagicMagnat_InSiteGuide/`. Polestar comparisons use [9f56f01](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69).

## What the addon actually does

| Stage | Observed call and evidence | Implication |
|---|---|---|
| Load | `MagicMagnat_InSiteGuide.toc:1–15` declares interfaces 16001 and 120107, hard dependencies Polestar and Polestar_Guides, and account-wide MagicMagnatDB. PreHook loads before Builder and UI. | The Forever interface matches the Polestar TOC. A companion relying only on public dynamic guides need not read the leveling pack. |
| Register | `PreHook.lua:9–22` checks symbols and calls `Polestar.RegisterPack(meta)` with pack ID magicmagnat-insite, format 11 and metadata version 1.5.0. It ignores the result. Polestar `addon/Polestar/Core/Guides.lua:827,1030` accepts format 11. | Distinguish pack format, pack metadata, addon version and API version. Require successful registration before publishing steps. |
| Build | `Builder.lua:645–710,890–967` reads `Polestar.Guides.List()`, `Get(h.id)` and `Steps(def)` for the guides pack, releases deferred data via `Release(entry.id)`, then calls `Polestar.RegisterGuide(guideDef)` per faction and zone. | The source restricts headers to Alliance or Horde and Leveling or missing category. Missing headers can defer the build. Guide membership cannot establish the complete quest universe. |
| Refresh | `Builder.lua:970–991,1235–1277` builds immediately, retries after GUIDES_REGISTERED or world entry, and responds to level, quest and zone events. It uses `pcall(replaceSteps, meta.id, newSteps)` with `Polestar.API.ReplaceSteps`. | Its cached signature advances on a nonthrowing refusal. Check **both** call success and API acceptance. Keep the prior applied signature for a refusal, defer a busy retry outside message handlers and report other reasons. |
| Map | `Builder.lua:2827–2839,2911–2955` registers `Polestar.Pins.OnWorldClick(function(pin, layer, button) ... end)`, calls `Engine.Goto(stepIdx)` or `Engine.AimGoal(bestStep, bestGoal)` and hooks QuestDB.PinClick. | **BLOCKED** for direct reuse. Polestar `docs/API.md:3–12,36–47,238–252` limits its promises. These hooks, the guide reader and GUIDES_REGISTERED are outside that contract. Prefer public guide activation and navigation. |

## Character and auction limits

- `Builder.lua:191–209,510–530,897–900,1253–1269` uses completion and log queries, class and race tokens, level, faction and current map. Failed completion/log probes can become false. Preserve unknown instead. Reject the bulk abandonment path in `UI.lua:1569–1594` for this companion.
- `Builder.lua:1409–1579` computes `GetZoneAuctionBuys(meta)` for planned quests. It can return an empty list for absent QuestDB or Self Found mode. It uses a bounded forward search for unattributed items, keeps the maximum per quest, sums across quests and subtracts `C_Item.GetItemCount(itemId, true)` where available. Missing counts can become zero.
- `Polestar.AuctionBuys.Judge(id, count, goal, buys)` receives **total** demand here. Polestar `addon/Polestar/Quests/AuctionBuys.lua:256–270` checks vendor sources, tradeability and farming effort. The result feeds a tooltip (`UI.lua:669–707`). This does not establish a current market listing, price, accessible bank stock or safe purchase. Keep eligibility, observed quantity and market availability separate.

## Recheck at the source checkout root

```sh
git rev-parse HEAD
git rev-parse 'v1.5.15^{commit}'
cmp LICENSE.txt MagicMagnat_InSiteGuide/LICENSE.txt && git diff --exit-code HEAD
git grep -nE 'RegisterPack|RegisterGuide|ReplaceSteps|OnWorldClick|AB.Judge|AbandonQuestList' -- 'MagicMagnat_InSiteGuide/*.lua'
```

Both revisions returned `f4dc7d8ddbe13bf97ee9daf46adef135341e7de8`. Comparisons passed and the search found call sites in all three Lua files. The cached listing matched the [Phase 00 SHA-256](../CAPABILITIES.md) via `sha256sum ../../magic-magnat-for-polestar` in the audit checkout.
