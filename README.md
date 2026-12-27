# Polestar Completionist

A standalone WoW Forever companion for players who want to preserve quest opportunities across the life of a character. The project is in **Phase 03**. This development build checks the client and optional Polestar interfaces. Quest tracking, planning and route guidance are future work.

## Try the scaffold

1. Build the [development ZIP](#development) and close the client. Extract `dist/PolestarCompletionist.zip` into your installation's `Interface/AddOns` directory. The folder `PolestarCompletionist` should contain the two TOCs directly.
2. Enable the addon and enter `/pcstatus` after login. The command reports whether the client matches the reference build and whether the guide and travel estimate APIs are present. It uses German on deDE and English otherwise.
3. Polestar is optional. The command never opens a guide, changes a target or writes player data. If a check fails, the other results remain available. Disable the addon and remove only its folder to uninstall.

The [reference export](docs/research/forever-api.md) reports version 1.60.1, build 70790 and interface 16001. A live installation has yet to be verified. Do not override a client incompatibility warning. The separate [diagnostic probe](docs/probe.md) can collect evidence and is excluded from this package.

## Development

From the repository root, use Python 3.12+, Git, Lua 5.1 (`lua5.1` and `luac5.1`) and Luacheck (`luacheck`). On Ubuntu 24.04 the package names are `python3 git lua5.1 lua-check`. No pip dependencies, game files, tokens or upstream checkouts are required.

```sh
python3 -B tools/addon.py check
```

This is the local and CI entry point. It runs lint, syntax checks, Python tests and the probe simulation, builds the ZIP, then loads each packaged TOC under simulated client conditions. Tests use disposable directories. The optional [source replay](docs/phases/01.md) and [client matrix comparison](docs/phases/02.md) require the separately pinned inputs.

- `python3 -B tools/addon.py build` rebuilds only the ZIP. Fixed file order, timestamps, permissions and uncompressed bytes make identical sources reproducible.
- `python3 -B tools/addon.py deploy "/path/to/Interface/AddOns"` builds the same package in memory and installs it into a new directory. Supply the actual existing AddOns directory with the client closed. The command refuses an existing installation. Move any prior copy aside yourself. No game path is discovered or recorded.

See [current status](docs/STATUS.md), [architecture](docs/decisions/002-scaffold.md), [requirements](docs/REQUIREMENTS.md), [license review](docs/LICENSING.md) and [Phase 03 evidence](docs/phases/03.md). This repository has no automatic publishing or live-client deployment.
