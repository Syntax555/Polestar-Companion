# A guide menu entry for companion addons

Local design proposal only. Neither Polestar 0.5.1 nor the inspected development checkout documents a menu extension. See [Decision 033](decisions/033-native-presentation.md#capability-audit) for the source audit. No request has been sent upstream. Phase 37 installs no button, menu item, callback or worker.

## Proposed public contract

A host could document an optional `Polestar.API.GuideMenu` with `version == 1` and both functions below. These names are suggestions. Consumers would check the documented host version, extension version and both functions before use.

| Proposed operation | Behavior |
|---|---|
| `Register(owner, key, spec)` | Return an opaque session handle or nil and a reason. Require a nonempty addon name, a stable local key and a plain record containing localized `label`, optional localized `tooltip` and a function `onClick`. Copy validated fields. Reject malformed or duplicate owner/key pairs without replacing another entry. |
| `Unregister(handle)` | Remove exactly that registration and release its callback. Return true on removal, false for a foreign, unknown or stale handle. Repeated removal is harmless. A stale click cannot invoke a removed or re-registered entry. |

The host controls layout, text escaping, accessibility and availability. Sort entries by owner then key in one optional group beside the planning controls. Omit empty groups. Refresh on the next menu open. Dispatch a real player click once, after closing the menu, with error isolation and no internal frame or mutable menu reference. Never run addon code to build or measure a row. Consumers release their handle on disable or host change and discard it at logout.

## Conditional placement

If the host offers this group near Free Mode, one possible guide menu is

```text
Choose guide
Open in new tab
…
Turn on Free mode       [or the entire active Free mode group]
Polestar Companion…
…
Skip this step
```

Use owner `PolestarCompanion` and key `controls`. The row opens the same controls as the fallback. No special host logic for this addon is needed. When Free Mode is absent or Lite hides a group, respect the host's layout. Never search for translated text, insert by index, alter the selector, register a dummy guide or hook a private function.

## Clickable fallback

Plan a small visible **Polestar Companion** button on the screen edge in Companion's own frame, independent of the guide window. Reuse the [dashboard button pattern](../addon/PolestarCompanion/Dashboard.lua) after login and outside combat. Keep it reachable on a fresh install without opening chat. Clamp it to the screen and offer the same controls in the dashboard. Keep `/pcdash` as a secondary route. If registration fails, the host hides the group or the menu API is absent, the standalone button stays available. A missing client UI capability leaves the existing text commands available.

A click opens status, the selected mode and a preview. Show why a plan is unavailable. Use localized controls such as **Start** / **Starten**, **Follow** / **Folgen**, **Pause** / **Pausieren**, **Stop** / **Stoppen** and **Return** / **Zurück**. Both routes use [one controller](decisions/033-native-presentation.md#ownership-and-consent). Opening controls never selects a guide or enables Follow. Keep Pause and Stop available to revoke consent even when writes are blocked.

Before enabling this design, test duplicate registration, stale handles, callback errors, absent and hidden menus, partial host upgrades, both locales, keyboard access, combat, reload and switching away and back. Verify on the installed client that a launcher click changes no tab, target, progress or quest state. Those checks remain pending.
