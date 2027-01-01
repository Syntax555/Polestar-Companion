# Decision 032 • Polestar Companion identity and save transfer

**Accepted for Phase 36 development, 2027-01-01. AO01–AO07. Live migration pending under AO08.** The [Phase 35 development gate](../phases/35.md) permits independent offline work. S02, AN08 and [release requirements](../REQUIREMENTS.md) remain open. This supersedes the temporary installation hold in [Decision 030](030-companion.md). Completionist remains the default policy.

## Identity inventory

At parent [`aae0db4`](https://github.com/Syntax555/PolestarCompanion/commit/aae0db47509cd0b947ff34742c2034344a8c6422), the owner’s [Polestar Companion](https://github.com/Syntax555/PolestarCompanion) link and the checkout’s older `Syntax555/Polestar-Completionist` remote resolve to GitHub repository ID `1512750570`. Preserve the remote and history.

| Phase 35 surface | Phase 36 treatment |
|---|---|
| **Polestar Completionist** in both manifests, status, guide and spike messages, dashboard, diagnostics and the separate probe. Material tooltips used **PC** | Show **Polestar Companion**. Keep enUS and deDE messages with English fallback. Update current docs. Preserve prior reports, measured TOC labels and the original contract template. |
| `addon/PolestarCompletionist/`, `dist/PolestarCompletionist.zip`, `PolestarCompletionist.toc`, `PolestarCompletionist_Camelot.toc` | [Build](../../tools/addon.py) from `addon/PolestarCompanion/` into `dist/PolestarCompanion.zip`. One root `PolestarCompanion/`, containing `PolestarCompanion.toc` and `PolestarCompanion_Camelot.toc`. Keep interface 16001, version `0.22.0-dev` and optional dependency `Polestar`. [CI](../../.github/workflows/check.yml) tests the local package without an artifact upload. |
| Loader ID `PolestarCompletionist` | Use `PolestarCompanion` in the loader, simulator and current test fixtures. Modules share a private namespace from `local addon, ns = ...`. [Character.lua](../../addon/PolestarCompanion/Character.lua) checks the loader name on `ADDON_LOADED`. No global module table. |
| `SLASH_POLESTARCOMPLETIONIST<suffix>1`, `SlashCmdList.POLESTARCOMPLETIONIST<suffix>` | Change the key stem to `POLESTARCOMPANION`. Empty suffix for `/pcstatus`. Uppercase the part after `/pc` for `/pcchoice`, `/pcdash`, `/pcdiag`, `/pcguide`, `/pcledger`, `/pcmaterials`, `/pcsettings` and `/pcspike`. Keep one binding per command. |
| [Optional probe](../../tools/PolestarCompletionistProbe) | Keep its separate `PolestarCompletionistProbe` folder, both matching TOC names, account variable `PolestarCompletionistProbeDB`, `POLESTARCOMPLETIONISTPROBE` key and `/pcprobe` for diagnostic continuity. Exclude it from the main ZIP. |

## One active writer

The [Atraeau export](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) identifies 1.60.1 / 70790 / 16001. Its `docs/api.json` AddOns system and `types/WowForeverAPI.lua` agree on these signatures. Require **all three readable false values** for the old loader name `PolestarCompletionist`.

| Signature | Lua declaration | Required result |
|---|---:|---|
| `C_AddOns.DoesAddOnExist(name:uiAddon) → exists:bool` | 8141 | `false` |
| `C_AddOns.IsAddOnLoaded(name:uiAddon) → loadedOrLoading:bool, loaded:bool` | 8230 | `false, false` |

Move the old folder outside AddOns before launch. A disabled but detectable copy still blocks activation. In [Adapters.lua](../../addon/PolestarCompanion/Adapters.lua), `ns.Owned(loadedName)` checks the loader ID, old save and status command globals, and both native reads before binding controls. Check again on addon loads, commands and guide writes. A conflict or unreadable result blocks control until a clean reload. The historical addon cannot enforce this rule.

The [optional probe](../probe.md) records all three results at its own startup and on command. The export describes `ADDON_LOADED(addOnName:cstring, containsBindings:bool)`. It cannot establish when those reads are reliable, how a missing addon is reported, or which TOC loads on an installed client.

Polestar paths below start in `addon/Polestar/`. Line pairs follow [0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab) and [development](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) respectively.

- `Core/Compat.lua` 448/538, `Compat.AddOnPresent(name)`, can return false for missing APIs or a disabled addon. Adapt the protected native read in `Core/Data.lua` 156/157. Both upstream `tests/lua/wow_stub.lua` files at 1354 return only one boolean. A replay supplying both results simulates the loader.
- `Lookup/Guide.lua` 103 and 1827/1849. `Lookup.RegisterPlanner(kind, build)` overwrites that kind. `Lookup.BuildGuide(kind, id, ranked)` assigns pack `lookup`. Keep `lookup/polestarcompletionistroute/<chapter>` including `log` and [semantic chapter keys](020-native-guide.md), `lookup/polestarcompletionist/spike` and navigation owner `PolestarCompletionist.Spike`. These preserve existing chapter and target identities. Register no second alias or pack.
- `Polestar.toc` 32–33 and `Core/Init.lua` 1540/1554. Leave `PolestarDB`, `PolestarLanguage`, `PolestarFlightsDB` and per-character `PolestarCharDB` with Polestar. Its `CharState()` maintains manual and skipped marks. `Core/Engine.lua` 10577/11433 and 25601/27830 matches verbs and IDs during replacement. Titles enter the companion’s session revision but do not identify a saved step. A tick grants no quest credit.

The [packaged tests](../../tests/identity.lua) check distinct commands. The following search found no matching command, ID or brand on either pin. Other installed addons remain unknown.

```sh
for rev in 79cbcf04f8bce5496ad9e2faecb8aca1255f2cab 9f56f01aac0498f838c356a80ffac883a151de69; do
  rc=0
  git -C ../scratch/polestar grep -Ein 'polestar[ _-]?(completionist|companion)|/pc(status|guide|ledger|choice|settings|dash|diag|materials|spike|probe)([^[:alnum:]_]|$)' "$rev" -- 'addon/**/*.lua' 'addon/**/*.toc' || rc=$?
  test "$rc" = 1 || exit 1
done
```

## Reversible, per-character transfer

| Layer | Phase 35 | Phase 36 |
|---|---|---|
| Expected file in the character’s SavedVariables directory | `PolestarCompletionist.lua` | `PolestarCompanion.lua` |
| `SavedVariablesPerCharacter` global | `PolestarCompletionistCharDB` | `PolestarCompanionCharDB` |
| Contents | Version 2, GUID owner, `turnedIn`, `completedAt`, up to 128 timestamped bank samples, [settings](022-settings.md) version 1 | Same schema and contents. No account store. |

Atraeau’s `docs/README.md` 13–16 and Polestar’s `rust/crates/polestar-recording/src/sv.rs` 1–13 document addon-based **account** filenames. Neither proves automatic transfer across per-character filenames. A new TOC declaration alone offers no recovery guarantee.

Use the [owner-controlled procedure](../upgrade.md) with the game closed. [The offline converter](../../tools/migrate.py) follows the literal-only approach of Polestar’s `lua.rs` 75, `parse_assignments(text: &str)`. Validate the schema and expected owner. Change only the assignment name. Stage a complete file and create the destination with an exclusive hard link. Preserve the source. An identical retry is a no-op. Stop on conflicts or unsupported filesystems. Never execute a player save. The [v1 bank fixture](010-character-state.md) is separate from the Phase 35 upgrade.

The [engine replay](../../tests/verify_spike.py) uses synthetic state and compares the transferred bytes before simulating a reload. For rollback, keep both private snapshots, move the new addon out and restore only the original addon with its original save. Later progress cannot merge automatically. Require observed ownership, save, logout, reload and rollback on a supported installation before live approval. Recheck on loader, schema or host drift. See the [phase evidence](../phases/36.md) and [distribution limits](../LICENSING.md).
