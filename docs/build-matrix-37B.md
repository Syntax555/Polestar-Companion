# Phase 37B • Supported builds and evidence

**PLAYER ALPHA BLOCKED. No live combination has passed.** Rechecked public metadata on 2027-01-02 UTC. The public Forever feed lists **71619**. The approved declaration reference remains **70790**. No installed client, authorized play session, actual pack state, selected manifest, owner-approved save copy or live server observation was available here. Do not enable a worker, change a guide, write character data or override a loader warning on the basis of this matrix.

## Compatibility decisions

| Input | Evidence observed | Decision |
|---|---|---|
| Forever public channel | Battle.net [US](https://us.version.battle.net/v2/products/wowf/versions) and [EU](https://eu.version.battle.net/v2/products/wowf/versions) returned identical `wowf` bodies. Sequence 4207362, US and EU rows `1.60.1.71619`, BuildId 71619. SHA-256 `737c609731c7f60e28ee173b2fa141bb8eea5c4237fd3f34feac90ff12776ae6`. | **BLOCKED** for 71619. The feed supplies neither interface nor runtime evidence. A reported 1.60.1 prefix alone cannot pass. |
| Separate beta channel | [Beta feed](https://us.version.battle.net/v2/products/wow_classic_beta/versions) sequence 4207056 lists `1.60.2.71567`. Atraeau's `wow-dev.config.json:4–9` identifies Forever as `wowf`. Its exporter hardcodes the beta label in `src/WowApiExport/Core.lua:246`. | **BLOCKED**. Record the actual installation channel independently. See [product evidence](research/forever-tooling.md). |
| Declaration reference | Atraeau [pinned source](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) and [current main](https://github.com/Atraeau/WoW-Addons/tree/f587d48435640c28e0d7b3c9cc53dddf213547e0) have identical `docs/api.json` and `types/WowForeverAPI.lua` bytes. [Published JSON](https://atraeau.github.io/WoW-Addons/api.json) also matched. All describe 1.60.1 / 70790 / 16001. | **REUSE** for offline checks. The [three intervening commits](https://github.com/Atraeau/WoW-Addons/compare/3ac333828e758b56643d405c38959cd01a49f655...f587d48435640c28e0d7b3c9cc53dddf213547e0) supply no new declarations for 71619. Even an exact 70790 match remains pending live checks. |
| Companion | `PolestarCompanion`, `0.22.0-dev`, `phase=37B`. Standard `PolestarCompanion.toc` and `PolestarCompanion_Camelot.toc` target interface 16001. [Package checksums](phases/37B.md). | **Offline only**. Manifest simulations cannot identify which file an actual client will select. No production approval profile. |
| Private diagnostic build | `PolestarCompanion-Field.zip` uses that same root and interface. Check `alpha=blocked field=yes` and `variant=standard` or `variant=Camelot` in the local report. No SavedVariables declaration, Character, worker, controls or Guide. | **Read-only diagnostics only**. Never install alongside the full addon or legacy copy. A missing, restricted or mismatched client tuple skips private pack reads. The [field simulations](../tests/field.lua) use 16001 as a test value for 71619. Its actual interface remains unobserved. |
| Polestar release | [Latest release v0.5.1](https://github.com/Polestar-Guides/polestar/releases/tag/v0.5.1), peeled tag and `main` at `79cbcf04f8bce5496ad9e2faecb8aca1255f2cab`. Local `Polestar-0.5.1.zip` matched the published SHA-256 `b0e25a8f6e8e354f6c16d5fda062148c34aa00df2f7819ff516dd3918150762b`. The host and both pack TOCs declare 0.5.1 / 16001. | **REUSE** for source and replay. All 14 listed [runtime input hashes](runtime-manifest.json) matched the archive. Actual on-disk files and loading remain unverified. |
| Polestar development branch | [Pinned replay](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) versus [public next](https://github.com/Polestar-Guides/polestar/compare/9f56f01aac0498f838c356a80ffac883a151de69...faf271e1798a8e984bcf1983a5a5deb93d971d59). Nine commits ahead, 23 changed files, none under `addon/` or `docs/`. | **BLOCKED**. The older replay pin adds `Q.FollowUpsReady()` in `Quests/QuestDB.lua:727`, rejected by the private reader. Keep both development revisions excluded even when host metadata shows 0.5.1. No replay of the newer head is claimed. |

## What still needs direct observation

[Client verification](../tests/verify_client.py) passed for 66 character events, seven copy-box methods and the reference inputs. SHA-256 of the JSON was `7eddf516c84021f5904723960075f0f184c70751c009e3ae8962c208518a15f2` and of the Lua declarations `88ce8922fb368c0264a8957bdc49e586700af93a7b0ac0b138ee2f0866d733ba`. Use the [probe](probe.md) and [integration checklist](integration.md) before considering any new pin.

| Surface | 70790 declaration or released host contract | Installed evidence needed, including on 71619 |
|---|---|---|
| Identity and loader | `types/WowForeverAPI.lua:9602–9608`, `GetBuildInfo()` returns version, build number, build date, interface number, localized version and build info. Lines 8141 and 8230 declare `C_AddOns.DoesAddOnExist(name)` and `IsAddOnLoaded(name)`. | Check readable results 1, 2 and 4, installation channel, actual TOC marker and legacy absence. Both loaded-or-loading and loaded must be readable. Confirm own `ADDON_LOADED(addOnName, containsBindings)`, `PLAYER_LOGIN()`, `PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi)`, late load and reload. |
| Progress and safety | `docs/api.json` declares `QUEST_ACCEPTED(questId)`, `QUEST_LOG_UPDATE()`, `QUEST_WATCH_UPDATE(questID)`, `QUEST_TURNED_IN(questID, xpReward, moneyReward)`, `PLAYER_MAP_CHANGED(oldMapID, newMapID)` and both zero-argument combat transitions. | Verify delivery, order, readable argument types, login readiness and combat behavior. Registration alone cannot verify payload semantics. |
| Player observations | `C_QuestLog.GetQuestObjectives(questID)`, `IsOnQuest(questID)`, `IsQuestFlaggedCompleted(questID)` and `ReadyForTurnIn(questID)` at lines 23437, 23537, 23562 and 23633. JSON allows nil readiness, `C_Map.GetBestMapForUnit(unitToken)` and `GetPlayerMapPosition(uiMapID, unitToken)`. | Confirm actual offers, objective fields, flag changes, server hand-in, map validity and unambiguous `UnitAffectingCombat("player")`. Check restricted and unavailable results. Never infer completion from a tick. Record pass or hold locally without coordinates, player identifiers or raw saved data. |
| Native guide | [Public API](https://github.com/Polestar-Guides/polestar/blob/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab/docs/API.md#new-steps-for-an-open-guide) and [signature inventory](decisions/033-native-presentation.md#capability-audit). Guide and Nav v1 are independent. Release lacks optional `GetProgressSnapshot()`. | Verify unmodified host, click path, ordinary selection, `GUIDE_CHANGED(guideId)`, `Engine.SetGuide(id)`, `API.ReplaceSteps(guideId, steps)`, `Nav.API.Active()` and optional `Target()`. Missing or ambiguous ownership blocks action. |
| QuestDB | `Polestar_QuestDB/MapFrames.lua:7` declares schema 2 with 6,197 quests, 5,864 NPCs, 1,231 objects and 3,146 items. No comparable client build stamp. | Check loader completion, `Q.IsLoaded()`, `Q.IsEnabled()`, `Q.QuestRecord(id)`, version and field positions through [QuestData.lua](../addon/PolestarCompanion/QuestData.lua). No forced load. |
| Codex | `Polestar_Codex/Meta.lua:65–74,426` identifies schema 1, 6,197 quests, build 1.60.1.70888, generated 2026-12-21T10:01:28.000Z. | Verify language readiness, `Codex.IsLoaded()`, `Meta()`, `Quest(id)` and local extras through [Choices.lua](../addon/PolestarCompanion/Choices.lua). Neither 70888 nor the separate Forge 71346 evidence establishes server behavior. |

## Repeat the source checks

Run from the checkout with the pinned local archives and Lua 5.1. Public responses can change. Keep the existing pins until new declarations, loader observations, player evidence and safety tests pass review.

```bash
set -eo pipefail
for z in us eu; do
  for product in wowf wow_classic_beta; do
    url="https://$z.version.battle.net/v2/products/$product/versions"
    curl -fsSL "$url" | tee >(sha256sum >&2) | sed -n '1,4p'
  done
done
git ls-remote https://github.com/Polestar-Guides/polestar refs/heads/main refs/heads/next 'refs/tags/v0.5.1^{}'
gh api repos/Polestar-Guides/polestar/releases/latest --jq '[.tag_name,.assets[].digest]'
gh api repos/Polestar-Guides/polestar/compare/9f56f01aac0498f838c356a80ffac883a151de69...faf271e1798a8e984bcf1983a5a5deb93d971d59 --jq '[.ahead_by,.behind_by,.files[].filename]'
git ls-remote https://github.com/Atraeau/WoW-Addons refs/heads/main
rev=f587d48435640c28e0d7b3c9cc53dddf213547e0
for path in types/WowForeverAPI.lua docs/api.json; do
  curl -fsSL "https://raw.githubusercontent.com/Atraeau/WoW-Addons/$rev/$path" | cmp - "../scratch/WoW-Addons/$path"
done
curl -fsSL https://atraeau.github.io/WoW-Addons/api.json | cmp - ../scratch/WoW-Addons/docs/api.json
sha256sum ../scratch/Polestar-0.5.1.zip ../scratch/WoW-Addons/{types/WowForeverAPI.lua,docs/api.json}
python3 -B tests/verify_client.py ../scratch/WoW-Addons
python3 -B tests/verify_runtime.py ../scratch generated/phase05
```

## Owner observation

After the 37C rehearsal, the owner reported these direct read-only results with Companion disabled. This supersedes the earlier lack of an observed interface for 71619. Only compatibility fields are retained.

| Check | Observed |
|---|---|
| GetBuildInfo() and GetLocale() | 1.60.1 / 71619 / Dec 21 2026 / 16001, deDE |
| Polestar.version, API.version, Nav.API.version | 0.5.1, 1, 1 |
| C_AddOns.IsAddOnLoaded for Polestar_QuestDB and Polestar_Codex | Both returned true, true |
| Host UI | German guide picker and ordinary guide visible. Free Mode entry visible. |

The tuple matches the existing 71619 refusal fixture. Matching interface numbers and loader flags do not verify the installed revision, schemas, API behavior, safe persistence or Companion playback. Keep 71619 blocked. No chat transcript, character details or screenshot is included.
