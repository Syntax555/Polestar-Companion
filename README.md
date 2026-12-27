# Polestar Completionist

A standalone WoW Forever companion for players who want to preserve quest opportunities across the life of a character. **Phase 07** adds an offline [data model](docs/decisions/003-logical-model.md) for comparing quest facts and tracing them to their sources. The addon needs no ForeverDB subscription or key. The two-step integration test remains available. The development addon can register a guide, update it while preserving manual progress, navigate to an explicit point and return to your guide. Quest tracking and planning remain future work.

## Try the companion

1. Build the [development ZIP](#development) and close the client. Extract `dist/PolestarCompletionist.zip` into `Interface/AddOns`. Both TOCs should sit directly inside `PolestarCompletionist`.
2. Run `/pcstatus` after login. Status works without Polestar. The test requires the [reference client](docs/research/forever-api.md) 1.60.1 build 70790, interface 16001, plus Polestar guide and navigation API v1. Live compatibility remains unverified.
3. Use a test character. Select an ordinary pack guide with no navigation target. Polestar can persist guide ticks and tab choices. See the [live checklist](docs/integration.md) for setup, limits and recovery.

| Command | Expected result |
|---|---|
| `/pcspike open` | Open the test guide from a known normal guide. Active Lookup guides including Free Mode are protected. |
| `/pcspike update` | After you check task one, update the second task to revision 2 in place. |
| `/pcspike nav <uiMapID> <x> <y>` | Request an estimate, then a test target if navigation is idle. Use fractions from 0 to 1. |
| `/pcspike cancel` | Clear only the target set by this test. |
| `/pcspike back` | Return to your previously observed guide while the test is active and navigation is idle. |

Commands use German on deDE and English otherwise. The companion stores no player data and does not automate gameplay. The separate [diagnostic probe](docs/probe.md) stays outside the package.

## Quest data inventory

The [Phase 05 audit](docs/phases/05.md) accounts for 6,593 IDs in the pinned Polestar evidence. Of these, 396 have no primary quest record. The [reproduction guide](docs/research/inventory.md) explains how to generate and verify the local master ledger, inspect disagreements and trace missing fields. No database ships in the addon. Server availability and character completion totals remain unknown.

The [Phase 06 register](docs/research/gaps.md) covers 175 fields and review questions. Run `python3 -B -m tools.gaps` to validate it against the [coverage report](docs/inventory-coverage.json). With the local ledgers available, `python3 -B -m tools.gaps generated/phase05` also verifies the missing records and the scope of the documentation review. Both commands work offline.

## Logical data model

The [version 1 field manifest](docs/model-v1.json) describes typed Polestar references, objectives, requirement groups, travel, supply and scoped availability. Each claim retains its source, build, confidence and evidence. Observed order stays separate from requirements. A proposed correction never replaces the original.

Run `python3 -B -m tools.model` to print the manifest. The [Phase 07 report](docs/phases/07.md) includes tests and an optional replay against the pinned inventory. No database or player data is required for the standard checks.

## Development

From the repository root, use Python 3.12+, Git, Lua 5.1 (`lua5.1` and `luac5.1`) and Luacheck (`luacheck`). On Ubuntu 24.04 the package names are `python3 git lua5.1 lua-check`. No pip dependencies, game files, tokens or upstream checkouts are required.

```sh
python3 -B tools/addon.py check
```

This is the local and CI entry point. It runs lint, syntax checks, Python tests and the probe simulation, builds the ZIP, then loads each packaged TOC under simulated client conditions. Tests use disposable directories. To replay the packaged addon against both real Polestar engines under their WoW stubs, see the [pinned integration replay](docs/phases/04.md). The optional [source replay](docs/phases/01.md) and [client matrix comparison](docs/phases/02.md) require the separately pinned inputs.

- `python3 -B tools/addon.py build` rebuilds only the ZIP. Fixed file order, timestamps, permissions and uncompressed bytes make identical sources reproducible.
- `python3 -B tools/addon.py deploy "/path/to/Interface/AddOns"` builds the same package in memory and installs it into a new directory. Supply the actual existing AddOns directory with the client closed. The command refuses an existing installation. Move any prior copy aside yourself. No game path is discovered or recorded.

See [current status](docs/STATUS.md), [architecture](docs/decisions/002-scaffold.md), [requirements](docs/REQUIREMENTS.md), [license review](docs/LICENSING.md) and [Phase 04 evidence](docs/phases/04.md). This repository has no automatic publishing or live-client deployment.
