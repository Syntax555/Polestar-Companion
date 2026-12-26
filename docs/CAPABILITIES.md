# Capability matrix and provenance

These are candidate dispositions from static inspection. No upstream code or databases were imported. Paths below are relative to the named revision. [Requirements](REQUIREMENTS.md) define future checks.

| IDs | Capability | Disposition | Evidence and limits |
|---|---|---|---|
| D01–D09, W01–W07 | Project workflow | REUSE | Local AGENTS-template.md at 4fa47cfe9dc940b520cbe361ffc69bb8e192ff08 supplies the full contract. Only tracked file at intake. |
| I01, I03, P11 | Dynamic guides | EXTEND | Polestar docs/API.md and addon/Polestar/Lookup/Guide.lua:103 expose Polestar.Lookup.RegisterPlanner(kind, build). Check version and registration availability before offering a guide. |
| P03, P10, P12, S01 | Travel | REUSE | Polestar addon/Polestar/Nav/Journey.lua:401–414 exposes Polestar.Nav.API v1 Estimate(fromMap, fromX, fromY, toMap, toX, toY) and Navigate(owner, map, x, y, title). Missing estimate with busy, invalid or unknown reason cannot rank as zero cost. |
| P13–P14 | Item needs | ADAPT | Polestar addon/Polestar/Core/API.lua:14–19,41 and docs/API.md:207 document Polestar.API.IsItemNeeded(itemID). False can mean database absent. Preserve uncertainty and check additional sources before disposal advice. |
| P04–P09, I01 | Complete quest universe | BLOCKED | Polestar.API.GetProgressSnapshot() in the same file at line 37 covers an active guide. Full enumeration, field coverage and exclusions remain unverified. |
| P01–P02, I02, S02 | Live quest flags | REUSE | Atraeau types/WowForeverAPI.lua:23560–23562 declares C_QuestLog.IsQuestFlaggedCompleted(questID) returning boolean. Verify in target client. Missing observation stays unknown. |
| P03–P12, W07, S03 | Planner comparison | ADAPT | Every Quest planner/Plan.lua:476,628,708 separates BuildInstance(env), Solve(inst, places, info, makeTick) and WriteRoute(result). Evaluate injected state for deterministic tests before considering code reuse. |
| P10, P15 | Loss warnings | IMPLEMENT | Proposed policy if audit finds no suitable public feature. Require user choice and never invoke protected actions. |
| I04–I06, S05 | Additional fields | OPTIONAL SUPPLEMENT | QuestieDB rights and need unresolved. ForeverDB remains BLOCKED and untouched because no qualifying field gap has been established. |
| I07–I09, S04 | Offline packaging | ADAPT | BigWigs release.sh:257 and README.md:362 document -d to skip upload. Target compatibility untested. No tooling decision. |
| I10–I12 | Localization and performance | BLOCKED | Polestar addon/Polestar_deDE exists. Companion string coverage, workload and numeric limits require future evidence. |

## Immutable source references

- [Polestar](https://github.com/Polestar-Guides/polestar/tree/9f56f01aac0498f838c356a80ffac883a151de69) • LICENSE GPLv3, see LICENSE-EXCEPTION.md and THIRD_PARTY.md before reuse. addon/Polestar/Polestar.toc declares interface 16001.
- [Atraeau](https://github.com/Atraeau/WoW-Addons/tree/3ac333828e758b56643d405c38959cd01a49f655) • docs/api.json metadata identifies wow_classic_beta 1.60.1 build 70790, interface 16001. No root license found. Reference only. No live build confirmed.
- [Every Quest](https://github.com/bmagic/every-quest/tree/9ced8e590eca24b54bc8b4a5c19095811a4d7410) • LICENSE GPLv3. Review NOTICE.md separately for data terms.
- [BigWigs](https://github.com/BigWigsMods/packager/tree/e45e037683fa92761a836be9f35833248e813c16) • release.sh:12–28 contains an Unlicense dedication for the script.

## Web observations

SHA-256 identifies the fetched response. Dynamic pages may change. Public availability alone grants no redistribution rights. Website terms remain unverified.

| Source | SHA-256 | Observation |
|---|---|---|
| [Polestar](https://polestar.guide/) | d531167b596c1402ae9b8cfbe441cac60c1a3d5acca11ab1ae35e1255a95bfbf | Leveling guide landing page |
| [Atraeau](https://atraeau.github.io/WoW-Addons/) | 548267fb357a1e117d2979a00f6971f8c5f084c7c93acc7e469c1cd0db1c7c5f | Forever API reference |
| [API export](https://atraeau.github.io/WoW-Addons/api.json) | 7eddf516c84021f5904723960075f0f184c70751c009e3ae8962c208518a15f2 | Byte hash matches pinned docs/api.json |
| [Magic Magnat](https://www.curseforge.com/wow/addons/magic-magnat-for-polestar) | f71d093522df9e7b06d565caa84d113cf90ca1ceab057f5316f16abae29e27dc | Listing reports GPLv3. Implementation and version unverified, reuse BLOCKED |
| [Warcraft Wiki](https://warcraft.wiki.gg/wiki/World_of_Warcraft_API) | 3348945447bdad508a057c12f42b799f7ad29f35d0871a7ffdc8726fd23991a7 | General API index, Forever compatibility unknown |

For each future field record source, revision, path or signature, license, build, transformation, conflicts and validation fixture. Keep missing or conflicting data visible until resolved.
