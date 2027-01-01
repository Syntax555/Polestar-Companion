# Decision 033 • One presenter for native guidance

**Phase 37 design only.** At `ee407e719de9265070c022322743346c7dca1368` the manual [guide](020-native-guide.md), [callback guards](031-integration-gate.md) and [single-writer checks](032-companion-identity.md) remain in force. Both manifests use the same private namespace. Keep the existing manual commands. The Phase 37 integration test ends at a dry-run sink. No automatic publication, menu hook, live planning or separate navigation controller is authorized by this decision.

## Ownership and consent

Use one session controller for both policies and every entry point. The controller owns intent, the selected chapter, the previously observed ordinary guide and one replaceable pending revision. Reuse [Adapters.lua](../../addon/PolestarCompanion/Adapters.lua) for the shared observer and publication lock. [Guide.lua](../../addon/PolestarCompanion/Guide.lua) alone would translate and submit the controller’s checked plans. The diagnostic spike shares the lock and stays outside Follow. Neither a policy nor a button receives a host writer. Polestar owns its tabs, rendering, progress, arrow and pins. The character adapter and ledger own character evidence and credit.

| Future interaction | Allowed effect |
|---|---|
| Open controls or select a mode | Preview status and constraints only. Loading the addon, reading a saved preference or selecting an existing tab cannot grant consent. |
| Start | Explicit click after reviewing the plan. Require compatible host, confirmed login, unique addon, current character, policy, settings and checked advisory, no combat, idle navigation and an observed ordinary guide. Protect Free Mode, other Lookup guides and foreign targets. Register a fresh chapter if necessary and select only the approved ID. Record the return point only on confirmed activation. |
| Follow | Separate explicit session opt-in for the active owned chapter. Bind permission to character, host, policy and settings revisions, selection generation and exact chapter. Require a fresh checked action and current character revision for each publication. Coalesce newer work, cancel superseded work and replace only changed steps of that same chapter. Ordinary progress invalidates stale drafts. It grants no additional control. |
| Pause or Stop | Revoke Follow synchronously and invalidate queued callbacks before any host interaction. Pause keeps the last guide as a stale snapshot. Stop also discards the active plan. Keep a safe return option only while the same chapter remains ours. Neither action selects, closes or clears a tab or target. Resume requires fresh consent. |
| Return | Explicit click only. Revalidate ownership, selection, prior ordinary ID and safe navigation before one selection attempt. On failure keep control with the player. Never guess a return point or reverse an intervening choice. |

Revoke consent on logout, reload, owner drift, ambiguous loader state, host change, policy or settings switch, lost eligibility or safety, combat, foreign navigation, external selection or closure, or unconfirmed publication. A switch away and back invalidates the old generation. An expected same-ID replacement notification cannot itself trigger publication. An ambiguous same-ID change needs revalidation or a hold. Never save consent or return points. Require a fresh Start for a different chapter and fresh Follow after revocation.

## Step identity and failure

Retain pack `lookup`, kind `polestarcompletionistroute`, ID `lookup/polestarcompletionistroute/<chapter>` and the separate spike ID `lookup/polestarcompletionist/spike`. Preserve the `log` chapter across modes. Keep `mode = "advisory"` distinct from the policy. Reuse [semantic mapping](020-native-guide.md#adapter-contract) and the existing eight-row submission and 32-chapter session bounds. Track quests by numeric ID. Use distinct objective chapters by slot, and typed action keys for manual tasks, waits and destinations. Never derive identity from translated prose, score, position in the list or policy.

Host v1 matches goal verbs and IDs. Different coordinates on one map, different objective slots and different task text can collide. On an ambiguous mapping pause and require a distinct approved chapter. Never translate a manual choice into an automated acceptance or hand-in. An omitted future step can lose its marks. A skip, estimate or mark grants no server credit.

Build fresh rows off to the side. Check ID, pack and row ownership and revalidate the session and revisions before every subsequent write. A successful registration can survive failed selection. Never re-register to refresh a tab. A busy response permits one deferred retry of the latest still-authorized work outside host dispatch. Otherwise hold with an explanation. No polling, second worker, corrective tab switch or automatic waypoint change.

## Capability audit

Source inspection only. The [release pin](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) matched all 13 Lua files checked in the local 0.5.1 archive. The actual upstream working tree was clean on [next](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69). No installed client or loaded host was available. Neither source identifies a player's installation. Keep the [live gates](../phases/35.md) open.

Line pairs below give 0.5.1 / next, with a single number when unchanged. Lua paths start at `addon/Polestar/` unless specified. Both [release](https://github.com/Polestar-Guides/polestar/blob/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab/docs/API.md#L1-L30) and [next](https://github.com/Polestar-Guides/polestar/blob/9f56f01aac0498f838c356a80ffac883a151de69/docs/API.md#L1-L30) `docs/API.md` lines 1–30 reserve undocumented internals and version navigation separately. Check `Polestar.API.version == 1` and each required function. Additions can keep version 1.

| Capability | Contract and evidence | Decision |
|---|---|---|
| Guide builder and registration | Public. `Lookup.RegisterPlanner(kind, build)` returns nothing and replaces a matching letters-only kind. `Lookup.BuildGuide(kind, id)` returns a guide or nil and reason. `RegisterGuide(guide)` returns success or false and reason. `docs/API.md` 52–79 / 53–80, `Lookup/Guide.lua` 103 and 1838 / 1860, `Core/Guides.lua` 1236 / 1262. | REUSE existing unique kind and transient builder. No extra internal `ranked` argument. The host retains tables. Registration alone neither selects a tab nor provides a menu action. |
| Selection and replacement | Public. `Engine.SetGuide(guideId)` returns a boolean. `API.ReplaceSteps(guideId, steps)` returns success or false and reason. `docs/API.md` 81–122 / 82–123, `Core/Engine.lua` 15907 / 17128 and 25601 / 27830, `Core/API.lua` 31 / 32. | REUSE selection only for Start or Return. It selects an already open tab, replaces the active one or opens the first. Before login it saves a choice. Replace in place only for the active owned ID, even though the host accepts inactive guides. |
| Observation | Public. `On(message, handler)` returns a handle for `Off(handle)`. `GUIDE_CHANGED(guideId)`, `STEP_CHANGED(index)`, `TABS_CHANGED(tabs, activeIndex)` in `docs/API.md` 170–186 / 236–252. | REUSE one subscription set. A changed step can reflect browsing. Invalidate stale intent and defer any work outside dispatch. With no trustworthy selection, wait. |
| Progress | Optional public. Absent in 0.5.1. On next `API.GetProgressSnapshot()` returns a copy. `Core/API.lua` 37, `docs/API.md` 125–189. | ADAPT only schema 1 outside dispatch. Distinguish `live` from `viewed` and partial previews. Hold on `not_ready`, `unavailable` or unknown schema. `no_guide` and `no_live_step` give no action. Without it retain observed events and manual controls. |
| Quest facts | Public. `Compat.IsOnQuest(questID)`, `IsQuestCompleted(questID)`, `IsQuestReadyForTurnIn(questID)` return booleans. `docs/API.md` 124–131 / 190–197. | REUSE with [character checks](010-character-state.md). Missing calls can yield false. Treat conflicts and missing evidence as unknown. Ready and handed in are distinct. |
| Navigation | Separate public `Nav.API.version == 1`. `Active()` returns active and optional owner. `Estimate(fromMap, fromX, fromY, toMap, toX, toY)` returns seconds or nil and reason. Optional minor 1 `Target()` returns a copy or nil. `docs/ARCHITECTURE.md` 4938–4958 / 5018–5038, `Nav/Journey.lua` 384–438, 473. | REUSE the existing safety check. Protect unknown or occupied navigation. Allow only the [existing exact native point exception](020-native-guide.md#publication-and-recovery) for our current chapter. Never call `Navigate` or `Cancel`. |
| Guide selector | Private. `UI/GuideFrameMenu.lua` 106, 109 opens `UI.ShowPicker(opts)`. `UI/Picker.lua` 869–918 separates selection and load, 2624 covers generated categories, 2678 / 2683 defines `UI.RegisterSection(spec)`, 3488 / 3499 defines `ShowPicker`. | BLOCKED for extensions. The picker can prompt before replacing a guide, open a new tab up to the six-tab limit, or resume a matching open tab. Observe results. Never call private tab or picker methods. |
| Menu and Free Mode | Private. `UI/GuideFrameMenu.lua` 160–164 / 173–177 adds `ns.Free.MenuItems()` only outside Lite with `has("free")`. `UI/FreeMode.lua` 66–108 registers the picker section. `Lookup/Free.lua` 110–127 supplies a lazy toggle. | BLOCKED on both hosts. [Propose a generic extension and independent launcher](../native-menu-proposal.md). Never patch the menu, wrap callbacks or reuse Free Mode. |
| Client | Independent [Forever reference](https://github.com/Atraeau/WoW-Addons/blob/3ac333828e758b56643d405c38959cd01a49f655/types/WowForeverAPI.lua) 1.60.1 / 70790 / 16001. `C_AddOns.DoesAddOnExist(name)`, `IsAddOnLoaded(name)` 8141, 8230. `GetBuildInfo()`, `IsLoggedIn()`, `UnitAffectingCombat(unit)` 9608, 22506, 31615. `C_QuestLog.GetQuestObjectives(questID)`, `IsOnQuest(questID)`, `IsQuestFlaggedCompleted(questID)` 23437, 23537, 23562. | REUSE existing probes. A source declaration does not confirm the runtime build, addon identity, event order, click behavior or safety. Fail closed independently of the host API version. |
| Data packs | Optional private. `Quests/QuestDB.lua` 133, 138 `Q.IsLoaded()`, `IsEnabled()`. Next adds `Q.FollowUpsReady()` at 727. `Core/Names.lua` 100 `Names.Ready()`. `Lookup/Codex.lua` 727, 731, 816 `Codex.IsLoaded()`, `Meta()`, `Quest(id)`. | ADAPT through the [pinned readers](008-runtime-access.md) only. Keep the incompatible next QuestDB blocked. Check load, enablement, language, schema and provenance separately. Show missing inputs without forcing a pack load. Public guide playback cannot certify any pack. |

Free Mode is a separate owner. In `addon/Polestar_FreeMode/Free.lua`, `Free.Start()` (1287 / 1451) selects an existing tab or loads Codex and builds its own Lookup guide. `Free.Stop()` (1329 / 1493) can reselect and close tabs. `Free.MenuItems()` (1516 / 1700) changes from a toggle to several rows, including a zone control on next. No stable row number exists. The picker section, guide listing and direct menu command are three different interfaces.

## Reproduce the inspection

Run from the Companion root with the local checkouts and archive. Compare the printed HEADs to the pins above.

```bash
export GIT_NO_LAZY_FETCH=1
up=../scratch/polestar
pin=79cbcf04f8bce5496ad9e2faecb8aca1255f2cab
dev=9f56f01aac0498f838c356a80ffac883a151de69
git -C "$up" status --short --branch
git -C "$up" rev-parse HEAD
git -C "$up" remote get-url origin
git -C ../scratch/WoW-Addons rev-parse HEAD
git -C ../scratch/WoW-Addons remote get-url origin
git -C ../scratch/WoW-Addons grep -nE 'function (C_AddOns\.(DoesAddOnExist|IsAddOnLoaded)|GetBuildInfo|IsLoggedIn|C_QuestLog\.(GetQuestObjectives|IsOnQuest|IsQuestFlaggedCompleted)|UnitAffectingCombat)\(' HEAD -- types/WowForeverAPI.lua
for rev in "$pin" "$dev"; do
  git -C "$up" show "$rev":docs/API.md | nl -ba | head -252
  git -C "$up" grep -nE '### Nav API|Polestar.Nav.API\.' "$rev" -- docs/ARCHITECTURE.md
  git -C "$up" grep -nE 'function [A-Za-z]+\.(RegisterPlanner|BuildGuide|RegisterGuide|SetGuide|ReplaceSteps|GetProgressSnapshot|Estimate|Active|Target|IsLoaded|IsEnabled|FollowUpsReady|Ready|Meta|Quest|ShowPicker|LoadSelected|RegisterSection|MenuItems|Start|Stop)\(|ShowPicker\(|MenuItems\(|UI.RegisterSection\(' "$rev" -- addon/Polestar/{Core/{API,Engine,Guides,Names},Lookup/{Guide,Free,Codex},Quests/QuestDB,Nav/Journey,UI/{Picker,FreeMode,GuideFrameMenu}}.lua addon/Polestar_FreeMode/Free.lua
  git -C "$up" show "$rev":addon/Polestar/UI/Picker.lua | nl -ba | sed -n '869,918p'
done
python3 -B - "$up" "$pin" <<'PY'
import subprocess, sys, zipfile
paths = "Core/API Core/Engine Core/Guides Core/Names Lookup/Guide Lookup/Free Lookup/Codex Quests/QuestDB Nav/Journey UI/Picker UI/FreeMode UI/GuideFrameMenu".split()
with zipfile.ZipFile("../scratch/Polestar-0.5.1.zip") as z:
    for name in ["Polestar/" + p + ".lua" for p in paths] + ["Polestar_FreeMode/Free.lua"]:
        src = subprocess.check_output(["git", "-C", sys.argv[1], "show", sys.argv[2] + ":addon/" + name])
        print(name, z.read(name) == src)
PY
```
