# License review and exclusions

**Phase 08 • local development only.** No project license has been selected. The owner must decide licensing and approve distribution before publication. No distribution rights are inferred from a public repository. No third-party data or implementation is included in the addon.

| Material | Basis and disposition |
|---|---|
| PolestarCompletionist | Original Adapters.lua, Status.lua, Spike.lua, Choices.lua and the two TOCs. These six files comprise the entire development ZIP. No media or external libraries. |
| [Polestar release and development](research/release.md) | GPL-3.0-only code with scoped exceptions and distinct third-party data terms. Guide and navigation tests use documented public calls. [Choice checks](decisions/004-dependency-graph.md) read matching private Codex records on request. The optional offline replay runs digest-checked reader and data chunks from the local ZIP in a temporary directory. Review this boundary again before distribution. The optional [source replay](phases/04.md) loads pinned code and client stubs in temporary folders. It reads internal state only for test setup and assertions. The compiler exception does not clear a database, guide text or copied Lua. See [field-level caveats](research/quest-data.md). |
| [Polestar Forge publication](research/inventory.md) | Release 79cbcf04, `forever-db/{README.md,NOTICE.md,datapackage.json}`. GPL-3.0-only for the database tables, CC BY 4.0 for mechanics, steps, notes and schemas. Game text has separate rights. This repository folder is distinct from the external ForeverDB service. See its separate review below. |
| [Offline model](decisions/003-logical-model.md) | Original contracts, field manifests, graph algorithms and reduced tests. Source metadata records review-only or blocked status. The replay reads local evidence in memory and prints counts. No catalog, upstream text, player identifying data or correction payload ships with the addon. |
| Offline inventory | Read the pinned archive in place. Data notices include Polestar_QuestDB, Polestar_Codex, Polestar_ItemDB, guide and locale pack LICENSE-DATA.txt files. Keep detailed numeric projections under ignored `generated/` for local analysis. Commit original readers, tests and aggregate results only. The addon includes no inventory or upstream assets. Review rights before any distribution of the detailed data. |
| [Atraeau 3ac3338](research/forever-tooling.md) | No root redistribution grant confirmed. Development evidence only. No upstream scripts, exports, declarations or globals in the artifact. |
| [BigWigs e45e037](https://github.com/BigWigsMods/packager/blob/e45e037683fa92761a836be9f35833248e813c16/release.sh#L5-L28) | Unlicense dedication for release.sh. Inspected for compatibility. No script copied or run. |
| [Other source pins](CAPABILITIES.md) | Magic Magnat and Every Quest are references. QuestieDB would need a documented field gap and rights review. No data from these projects added. |
| [External ForeverDB](research/gaps.md) | Reviewed public documentation and terms for server disablement only. Provider declares GPLv3 for its own data with attribution and per-record third-party terms. Retain notices and linked credit if ever cleared. Separate game rights, Companion notices, individual licenses and project compatibility remain unresolved. No API calls, subscription, data export or importer. |
| [actions/checkout v7.0.1](https://github.com/actions/checkout/blob/3d3c42e5aac5ba805825da76410c181273ba90b1/LICENSE) | MIT, pinned for CI. Python, Lua and Luacheck are development tools. None ships with the addon. |

## Review before adding material

1. Record the exact source, revision or digest, path, purpose, field scope, transformation, license and required notices. Check for a supported upstream equivalent before approving any supplement.
2. Settle conflicting terms and confirm authority to distribute. Unknown rights block inclusion. Review the package allowlist in `tools/addon.py` and independent archive expectation in `tests/test_addon.py` together. Preserve required notices.
3. Keep credentials, private captures, local exports and game directories outside the source tree. `.gitignore` excludes common paths. It cannot protect tracked files or secrets embedded in code. Inspect staged content and the final ZIP. The build rejects extra files in the addon directory.
4. Check live loader behavior, both locales, performance and applicable platform rules before a release. This workflow has no upload step or deployment credentials.
