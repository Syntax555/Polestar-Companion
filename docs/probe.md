# Polestar Companion Probe • 0.1.0

This optional development addon checks the [Phase 02 reference](research/forever-api.md). It works independently of Polestar. No player action, search, message, telemetry, database import or change to other addons is requested. Enable it only for a diagnostic session.

## Collect one observation

1. Note the launcher product or installation channel, client version and whether Polestar is enabled. Do not include an account or character name. [The exporter's product string is hardcoded](research/forever-tooling.md).
2. With the client closed, place the single `PolestarCompletionistProbe` directory from `PolestarCompanionProbe.zip` or [tools](../tools/PolestarCompletionistProbe) in the intended client's `Interface/AddOns` directory. Both TOCs must be directly inside that folder. Do not change their interface or override an incompatible-version warning. If the addon is absent or rejected, record the displayed build and warning. No capture is possible in that state.
3. Enable the probe, log in, wait for world entry and type `/pcprobe`. The command replaces one snapshot. Wait several frames for the timer and type `/reload` or log out to persist it. A new session starts fresh event counters. It leaves the last saved snapshot untouched until the next command.
4. Review only `WTF/Account/<account>/SavedVariables/PolestarCompletionistProbe.lua` in that installation, if written there. Never share the entire account directory. Copy a snapshot aside before the next capture. Note the context and channel separately. Compare against the [passive check list](research/forever-behavior.md) during normal play. Repeating with Polestar enabled and disabled can isolate load differences.
5. To erase the snapshot use `/pcprobe clear` and reload. Disable the probe and remove its addon directory when done.

## Reading schema 1

| Field | What the observation can establish |
|---|---|
| `version`, `build`, `interface`, `reference` | First, second and fourth `GetBuildInfo` results. A match needs exactly 1.60.1, 70790 and 16001. A known difference is a mismatch. Partial data otherwise remains unknown. Matching the tuple alone cannot validate behavior. |
| `variant`, `lua`, `locale`, `projectID` | The TOC-specific file that executed, runtime `_VERSION`, locale and numeric `WOW_PROJECT_ID` where readable. No project-to-product mapping is assumed. The selected file establishes selection only for this installation. |
| `order`, `polestarAtLoad`, `polestarNow` | First appearances of this addon's `ADDON_LOADED`, login and world entry. The two status readings check both `C_AddOns.IsAddOnLoaded("Polestar")` results at own load and capture. Missing one leaves status unknown. A late load cannot reconstruct earlier events. |
| `legacyAtLoad`, `legacyNow` | At probe startup and capture, query `C_AddOns.DoesAddOnExist("PolestarCompletionist")` and both `C_AddOns.IsAddOnLoaded` results for the same legacy name. Each of `exists`, `loadedOrLoading` and `loaded` is a boolean or `unknown`. Anything except three readable false values warrants a stop. Probe timing can differ from companion startup. |
| `symbols` | Each path is `callable`, `missing`, `wrong-type`, `restricted` or `unknown` on lookup error. An absent path can reflect a module that has yet to load. |
| `events` | Registration can be `registered`, `refused`, `error` or `unknown`. Count saturates at 65,535 per event. `arity` is the most recently observed argument count including nils. Only own addon loads count. Zero deliveries give no evidence about payloads or support. Other than startup order, there is no event timeline. |
| `playerReady`, `samples`, `questCountType` | Login observed or reported permits player reads only on a matching build. This gate cannot establish log readiness. Samples store the first result's Lua type or lookup status or `error`. The second log count has a separate type. A boolean false still has type `boolean`. `nil` is an observed nil result. An omitted sample was skipped. |
| `timer`, `delaySeconds` | A single zero-delay callback can be pending, fired, unavailable or failed. The optional elapsed interval uses two valid monotonic `GetTimePreciseSec` readings. A pending observation may have been saved before delivery. No performance budget follows from one measurement. |

The probe requires the normal frame, slash command and saved-variable facilities. `Base.lua` or `Camelot.lua` sets a marker. `Targets.lua` lists candidate names shared by the matrix generator and `Probe.lua`. The latter registers events once, never polls and accepts commands only after its own load event. If bootstrap fails, retain the last report as historical and record the failure separately.

Player samples check level, history, log counts, skills, reputation, map, flight, group, instance, clocks and profiler availability. At most 32 shown log rows are inspected for one non-header quest with a positive integral ID. Only that ID is used for on-quest, character completion and objective reads. No candidate leaves those samples absent. A position read needs an observed valid map ID. No quest records, IDs, player coordinates, raw event arguments, returned tables or error text are saved.

Inventory, bank, recipe, auction, taxi-node and saved-instance APIs receive presence and applicable event checks only. The probe never requests a refresh, changes settings or guesses arguments. A delivered event or plausible return type cannot certify field semantics. Retain evidence by build and context and keep unobserved cases unknown.
