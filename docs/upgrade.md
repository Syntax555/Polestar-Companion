# Polestar Companion • install, transfer and rollback

**The [Phase 37C preview](preview-37C.md) has no character storage.** Do not run migration or login tests with it. Its rollback consists of removing the diagnostic folder with the game closed and restoring the previous folder. Leave every save in place.

**Phase 37B blocks live upgrades.** Start with [F1](field-checks-37B.md). Stop before installation on 71619. Keep the full package offline. The diagnostic archive has no save declaration and cannot migrate a character. Do not mix the two packages. The procedure below is for a future, independently approved trial on copies.

**Development testing only.** Actual Forever loading and persistence are pending. Use an authorized test installation and disposable characters. Keep your normal installation unchanged until those checks pass. No automatic import runs at login.

## Before opening the game

1. Close the game completely. Copy the original addon folder and the entire `WTF` directory to a private, dated backup outside the game. Include the account and per-character SavedVariables for Polestar and its companion. Verify the backup opens locally. Never share these files, GUIDs or account paths.
2. Move `Interface/AddOns/PolestarCompletionist` outside AddOns. Keep it intact for rollback. Remove any additional copies from the active directory by moving them aside separately. Disabling a detected old folder is insufficient. Leave **Polestar** and its saved files untouched.
3. For an upgrade, complete the transfer **for each affected character before its first login**. For a fresh install with no prior history, skip to [installation](#install-and-check). Never start a character with expected but missing history as a fresh install.

## Transfer one character at a time

The expected directory is `WTF/Account/<account>/<realm>/<character>/SavedVariables` under the selected installation. Confirm the actual account, realm, character, and file names on your test copy. The top-level account SavedVariables directory is a different location. Stop if anything is missing or ambiguous.

| Per-character data | Previous build | Polestar Companion |
|---|---|---|
| Addon file | `PolestarCompletionist.lua` | `PolestarCompanion.lua` |
| Table assigned inside it | `PolestarCompletionistCharDB` | `PolestarCompanionCharDB` |
| Record format | Character v2, settings v1 | Same fields, values and versions |

Use [the offline tool](../tools/migrate.py) from this source checkout with Python 3.12 or later. No need to install Python for ordinary addon use. Run the first command in a terminal after replacing the example directory. At the private prompt enter the expected GUID for that test character, checked against your own trusted records. Compare it with `owner` in a plain-text view of the backup. If you cannot establish ownership, stop. Never run a save as Lua.

```sh
python3 -B tools/migrate.py "/path/to/character/SavedVariables"
```

**Only after a successful dry run**, with the client still closed and the private backup verified, run the following command and confirm the same owner at the prompt.

```sh
python3 -B tools/migrate.py "/path/to/character/SavedVariables" --apply
```

- A successful transfer creates one new file beside the old file. The tool changes only the global name on the left of the assignment. It never writes to the original, its backup or Polestar’s files. Manual ticks and skips remain in Polestar’s own state.
- The parser accepts a restricted literal format for the reviewed v2 schema. It validates quest timestamps, bank samples, settings and owner. Unsupported syntax, unknown versions, future timestamps or mismatched owners stop the transfer. Check the computer clock if appropriate. Leave rejected data intact.
- A different destination, including a newer save or another character’s data, is never overwritten. A destination backup without its primary file also stops migration. Keep both versions for review. Never delete the newer file to force a retry.
- After interruption, keep any temporary file private. Repeat the dry run and apply for that same character. A complete, byte-identical result reports `Already migrated`. Installation requires same-directory hard links. On unsupported storage or any error, stop and retain the original installation.
- Finish all intended characters separately. Never copy one character’s save to another or combine tables manually.

## Install and check

Extract the [development package](phases/37.md#development-artifacts) `PolestarCompanion.zip` directly into `Interface/AddOns`. Keep only one companion directory. Both manifests must be directly inside it.

```text
Interface/AddOns/PolestarCompanion/
    PolestarCompanion.toc
    PolestarCompanion_Camelot.toc
    … 27 Lua files
```

From the source checkout an optional read-only check prints the single matching folder, reports no known installation or refuses a conflicting layout.

```sh
python3 -B tools/addon.py check-install "/path/to/Interface/AddOns"
```

This checks known folder names and TOC filenames. Arbitrary renames, unrelated addons and actual loader behavior need separate verification. If the game reports two copies, an incompatible version, a paused companion or a Lua error, stop. The new addon refuses control when it cannot rule out the previous addon. **The old version can still handle commands.** Close the client and resolve the installation before using any `/pc…` commands.

On a test character check the title **Polestar Companion** and `/pcdiag` for `phase=37B` and `field=no` for the full Phase 37B build, healthy storage and `scheduler=stopped`. Compare `/pcsettings`, `/pcledger Q` for a known completed quest, `/pcstatus item 733` if previously sampled and known manual marks in Polestar. Old bank counts may be historical. A guide mark never grants quest credit. Repeat after `/reload` and a full logout and login. Check a second character independently. Follow the [live checklist](integration.md#phase-36-test-session). If progress differs, stop before repair, reset or new guide changes.

## Roll back with the game closed

Preserve the test state in a separate private backup. Move `PolestarCompanion` out of AddOns. For each transferred character move the **new** `PolestarCompanion.lua` and its `.bak` if present into that character’s separate backup. Keep the original `PolestarCompletionist.lua` and host files intact. Restore only the old addon folder from the original backup. For a fresh test, leave both addons out. Verify the original history and marks on the test character before resuming use.

Changes made after the switch will not automatically transfer back. If a save is damaged, restore only the matching affected files from a verified backup after preserving the current ones. Restoring an older snapshot can lose later progress.

**Deutsch** · Nur im Testsystem prüfen. Spiel schließen, bisherigen Addon-Ordner und `WTF` privat sichern. Verschiebe `PolestarCompletionist` aus `AddOns`. Prüfe vor dem ersten Login für jeden Charakter einzeln die GUID und den Probelauf. Führe erst dann denselben Befehl mit `--apply` aus. Entpacke ausschließlich `PolestarCompanion.zip`. Bei Konflikten oder fehlendem Fortschritt sofort anhalten. Sichere den Teststand getrennt und stelle bei geschlossenem Spiel den alten Ordner mit den ursprünglichen Daten wieder her.
