# Phase 37A • Completionist controls

**Development build. Live Start remains locked until Phase 37B.** The controls can explain this hold. Opening a panel, changing a preference and choosing a tab never grant permission to follow a route.

## Click path

1. On a matching client, try **Settings → AddOns → Polestar Companion**. If the category API is absent, refuses registration or throws, use the **Polestar Companion** button near the left edge of the screen. The panel opens on demand. No popup, new tracker, pin or arrow.
2. Check the state and reason. On a verified setup, select an ordinary guide first. **Start** requests a checked Completionist guide. **Follow** separately permits automatic updates to this guide for this session. Complete quests and choose rewards yourself. A manual tick gives no credit.
3. **Pause** suspends guidance. **Resume** checks again and restores your prior Follow choice after a manual pause. A safety interruption clears that choice. Use **Follow** again when ready. **Stop** ends the session. **Return** explicitly requests the previous ordinary guide when it is safe to do so. Closing the controls leaves the current session alone.
4. **Settings** opens the character's preferences. Click a value to cycle it. Enter whole copper for the budget, an integer map ID for the scope, or a destination as a map ID and two coordinates from 0 to 1 separated by spaces. Decimal points and commas both work. Empty fields mean available funds, world scope and no destination respectively. Saving a destination never activates navigation.
5. **Save** submits one validated copy. **Cancel** or closing the panel discards the draft. **Defaults** prepares a reset for review. A corrupt version-1 record requires explicit Defaults and Save. Unsupported versions remain untouched. Reopen Settings after a conflicting edit. **Dashboard** toggles the existing optional detail window, which works independently of these controls. Close the game menu to see it if necessary.

The client locale selects English or German. German controls include **Starten**, **Folgen**, **Pausieren**, **Fortsetzen**, **Stoppen**, **Zurück**, **Einstellungen** and **Übersicht**. No Speed control or required chat command.

## Evidence and boundaries

Reviewed the [presentation and consent decision](decisions/033-native-presentation.md), [host compatibility checks](decisions/031-integration-gate.md), [ownership checks](decisions/032-companion-identity.md), [dashboard](decisions/021-dashboard.md), [settings](decisions/022-settings.md) and [shared engine](decisions/034-shared-engine.md) against parent `5ee541cf0c5d0ac3117cd1aafece3ca6ca21b49b`.

| Evidence | Decision |
|---|---|
| Polestar [0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) and [development checkout](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69), `addon/Polestar/UI/OptionsLoader.lua` lines 89–136 on both | ADAPT the optional game calls `Settings.RegisterCanvasLayoutCategory(canvas, name)` and `Settings.RegisterAddOnCategory(category)`. Both pins use the same signatures. The release file matched the 0.5.1 archive. Check both functions, protect calls and reject a missing category or explicit refusal. The second call can return no value. A successful call cannot establish visible registration in an installed client. No host code or assets copied. |
| [Atraeau](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655), build 1.60.1 / 70790 / 16001. `src/BTPCompatCheck/Core.lua` line 27 probes the canvas function. Neither registration call is declared in `types/WowForeverAPI.lua` or `docs/api.json`. | Treat this optional Lua settings surface as a runtime capability. IMPLEMENT a clamped, owned button if unavailable or refused. Keep live registration and layout BLOCKED pending observation. No OPTIONAL SUPPLEMENT. |
| Same reference, `types/WowForeverAPI.lua` lines 25290, 25312, 25354, 25539, 25611–25696, 25952–26048, 26261, 26332–26357, 27196, 27357, 27403–27421, 27739 and 31615 | REUSE frame and button APIs, including `IsEnabled()`, `SetEnabled(enabled)`, `SetText(text)`, `GetText()`, `CreateFontString(name, drawLayer, templateName)`, `IsVisible()`, `SetScript(scriptTypeName, script)`, `SetSize(x, y)`, `SetPoint(point, relativeTo, relativePoint, offsetX, offsetY)` and `UnitAffectingCombat("player")`. Use the dashboard's existing template pattern for buttons and fields. Verify template availability in game. |
| Both host revisions, `docs/API.md` 54–88 / 55–89, `UI/Picker.lua` 543–568 and 2624, `UI/GuideFrameMenu.lua` 160–164 / 173–177 | No supported arbitrary menu registration function. The [generic menu proposal](native-menu-proposal.md) is a design document. The picker filters generated entries by character, category and search. No control relies on guide listing, ordering, translated labels or private menu functions. Use explicit Start through the shared guide adapter. |

[Controls.lua](../addon/PolestarCompanion/Controls.lua) receives login and combat-end opportunities from the existing character frame. Registration runs at most once after positive client, ownership, login and combat checks. An accepted canvas or the fallback panel builds controls on first show. It takes state from `Alpha.Status()` and visible-only refreshes. Stale advice loses its next action. Pause and Stop remain accessible in the settings page and bypass the UI's publication checks so the player can revoke consent. No controller is invoked from hidden buttons. No event subscription, polling script or worker belongs to the panel.

[Settings.lua](../addon/PolestarCompanion/Settings.lua) supplies detached drafts, localized values and the same parsing and validation rules used by the command surface. `Character.SaveSettings(value, expectedSettingsRevision)` rechecks owner and revision at the writer. Existing credit, bank and guide state belong to their original owners. [Dashboard.lua](../addon/PolestarCompanion/Dashboard.lua) exposes its existing lazy toggle to both entry points.

## Reproduction and limits

From the checkout with the pinned sources and Lua 5.1 available, inspect the APIs and run the [packaged tests](../tests/controls.lua).

```bash
export GIT_NO_LAZY_FETCH=1
up=../scratch/polestar
ref=../scratch/WoW-Addons
pin=79cbcf04f8bce5496ad9e2faecb8aca1255f2cab
git -C "$up" rev-parse HEAD
git -C "$ref" rev-parse HEAD
for rev in "$pin" 9f56f01aac0498f838c356a80ffac883a151de69; do
  git -C "$up" show "$rev":addon/Polestar/UI/OptionsLoader.lua | nl -ba | sed -n '89,136p'
  git -C "$up" show "$rev":addon/Polestar/UI/Picker.lua | nl -ba | sed -n '543,568p'
  git -C "$up" grep -nEi 'menu|selector|picker|launcher' "$rev" -- docs/API.md
done
git -C "$up" show "$pin":addon/Polestar/UI/OptionsLoader.lua | cmp - <(unzip -p ../scratch/Polestar-0.5.1.zip Polestar/UI/OptionsLoader.lua)
git -C "$ref" grep -nE 'RegisterCanvasLayoutCategory|RegisterAddOnCategory' HEAD -- src/BTPCompatCheck/Core.lua types/WowForeverAPI.lua docs/api.json
python3 -B tools/addon.py check
```

[Control tests](../tests/controls.lua) simulate category registration, failure, missing capability, login in combat, hidden clicks, reopening, stale settings, duplicate ownership, localized button geometry and session intent on both manifests. They substitute the controller for focused UI checks. No test of a proposed menu API. Neither the mocks nor the pinned source inspection establish native rendering or actual accessibility.

**Pending for 37B.** Confirm the active installation and protected UI behavior first. Verify the AddOns category or actual fallback, hidden and reopened panels, clipping, keyboard focus, English and German fonts, UI scale, gamepad, combat and ownership changes. Check whether a generated chapter is visible in the selector. Separately test Start, Follow, same-guide updates, Pause, Resume, Stop and Return with the real character, host, quest packs and saves. No alpha release follows from these controls.
