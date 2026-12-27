# Quest data decisions

**Phase 06 • G01–G06, I05, S05.** Omit the external ForeverDB importer. No reviewed field warrants a request. Keep the 6,593 IDs from the [offline inventory](inventory.md), including 396 without primary data. Current availability, server disables and the true total remain unknown.

**175 decisions** cover 55 catalog fields, two computed quest fields, 13 objective fields and 105 evidence, context and review fields. The register retains 135, defers 37 and omits three shortcuts. All 175 exclude ForeverDB.

## How to read the register

Each space-separated field inherits the entire row. Names are relative to the scope in column one. **USE** retains attributed evidence within the stated limits. **DEFER** leaves the answer unknown pending the named check. **OMIT** rejects a particular shortcut or input while keeping the underlying evidence. The last decision column applies specifically to ForeverDB. A candidate records the question investigated, even if the answer ruled out that provider.

[Coverage](../inventory-coverage.json) gives presence counts by catalog and pairwise conflicts. Q is QuestDB schema 2, C is Codex schema 1 (70888), F is Polestar's checked-in Forge publication (71346). [Pinned reader paths and signatures](inventory.md) refer to Polestar 0.5.1 at 79cbcf04. J is its dungeon journal. These are offline readings. No internal runtime access, distribution rights or live behavior follow from USE. Absence, conflict, failed loading and explicit zero remain distinct. Preserve both sides of disagreements with source, build and predicate.

## Catalog fields

| Scope | Fields | Classification | Decision | ForeverDB | Evidence and limits |
|---|---|---|---|---|---|
| quest | title | existing accessor | USE | OMIT | Q/C/F title presence only. Use numeric ID for identity. |
| quest | level minLevel | existing accessor | USE | OMIT | Q/C/F keep nominal and required levels separate. Missing minimum stays open. |
| quest | start end | existing accessor | USE | OMIT | Q/C/F typed lists. Keep item starts and conflicting parties distinct. |
| quest | endItem bring talkBefore handsOver raisedBy | existing accessor | USE | OMIT | C and Q supplemental actions. Preserve item, NPC, quantity and objective roles. |
| quest | direct letter enterFirst | existing accessor | USE | OMIT | C quest tags only. Never infer a missing giver. |
| quest | objectives | existing accessor | USE | OMIT | Q/C/F ordered lists. Absent lists cannot establish completion. |
| quest | all any | existing accessor | USE | OMIT | Q slots 17/10 and C slots 12/15. Preserve conjunction and alternatives separately. |
| quest | parent activePre closedBy doneBy | existing accessor | USE | OMIT | C and Q distinguish active requirements, directional exclusions and completion proxies. |
| quest | breadcrumb_all breadcrumb_any | licensed open source | USE | OMIT | F quest_prereq tables, GPL-3.0-only. Optional links stay separate from blocking prerequisites. |
| quest | lowMask highMask | existing accessor | USE | OMIT | Preserve both Q words including zero and missing high bits. |
| quest | races | derivable | USE | OMIT | Q low + high × 2³² where defined. Compare C and F independently. Flag Era fallback. |
| quest | side classes | existing accessor | USE | OMIT | Q/C/F masks and side. An unspecified restriction cannot confirm an offer. |
| quest | skill rank requiredSpell excludedSpells | existing accessor | USE | OMIT | C and Q predicates. One of 232 C skill records lacks rank. Never assume a profession change. |
| quest | acceptGate rewardGate rep noRep | existing accessor | USE | OMIT | C distinguishes acceptance, reward eligibility, reputation gain and explicit absence. F supplies reward rows. |
| quest | rewards choices xp money | existing accessor | USE | OMIT | C/F distinguish fixed and selectable items. Preserve quantities where encoded and signed costs. |
| quest | repeatable holiday | existing accessor | USE | OMIT | C/F flags and Q holiday filters do not specify a reset or active window. |
| quest | kind type | existing accessor | USE | OMIT | Keep C category and F type independent. Unencoded category remains unknown. |
| quest | timeLimit timedObjective | existing accessor | USE | OMIT | Q seconds and C objective tag have different meanings. |
| quest | zone logArea logMap | existing accessor | USE | OMIT | Retain namespace. An AreaTable ID cannot substitute for a UI map. |
| quest | how acceptNote rotation | existing accessor | USE | OMIT | C presence markers only. No guide prose. |
| quest | seen unseen | existing accessor | USE | OMIT | C history flags can coexist with other observations. No current status inferred. |
| quest | mechanics step | licensed open source | USE | OMIT | F CC BY 4.0 annotations for local comparison. A step does not establish a required goal. |
| quest | searchListed unresolvedEntities | derivable | USE | OMIT | Computed after decoding. Compare C index and typed same-source joins without filtering. |
| objective | n kind id | existing accessor | USE | OMIT | F sequence number or Q/C list order. Event numbers are opaque. Preserve target namespace. |
| objective | count | existing accessor | USE | OMIT | Q/C/F explicit counts only. Avoid defaulting missing counts to one. |
| objective | point | existing accessor | USE | OMIT | Q/C retain map, coordinate frame and bounds. No F objective coordinates. |
| objective | elite tame use summon summonOn madeFrom reagent | existing accessor | USE | OMIT | C modifiers belong to the preceding goal. Keep their roles separate from the target. |
| objective | text | existing accessor | USE | OMIT | C presence only. No copied text or title matching. |

## Other ledger evidence

| Scope | Fields | Classification | Decision | ForeverDB | Evidence and limits |
|---|---|---|---|---|---|
| ledger | id sources evidence incoming differences indicators dungeons | derivable | USE | OMIT | Union by positive quest ID. Retain all references, source keys, conflicts and flags. |
| ledger | availability | unresolved | DEFER | OMIT | Needs current character, build, gates and offer evidence. |
| ledger | serverDisabled | ForeverDB candidate | DEFER | OMIT | Server rule absent. The documented NYI marker and sightings cannot settle this question. |
| evidence | correction journalEdit mechanicEdit noteEdit | manual correction | USE | OMIT | Preserve upstream edit provenance and removals. Never silently overwrite compiled records. |
| evidence | gearQuest gearSource itemRewardLink itemSourceGate vendorGate rewardGate | existing accessor | USE | OMIT | Gear and correction channels are item and gate hints. Verify stock and rewards separately. |
| evidence | observed observedQuest observedEscort observedReward | existing accessor | USE | OMIT | Historical recordings. Preserve stale and conflicting states. |
| evidence | escort newQuest search locale guide publicMechanic | existing accessor | USE | OMIT | Pack or source mentions only. No route, locale or search filter defines coverage. |
| evidence | gateGoal removedGate | existing accessor | USE | OMIT | Keep closed attunement goals alongside removal evidence. |
| journal | role key direct faction side inside level minLevel | existing accessor | USE | OMIT | J pages, encounters and marks have separate scopes. Preserve both factions. |
| journal | chain after afterAny gate goal forQuest breadcrumb closedBy | existing accessor | USE | OMIT | J chain and attunement relations. A linked prerequisite can be outside the instance. |
| journal | start startItem finish objectives item object npc | existing accessor | USE | OMIT | J typed references. Four starts and four finishes lack an ID. |
| journal | unresolvedEntities | derivable | USE | OMIT | Preserve missing J joins by role. |
| entity | points frames heights example outside instance | derivable | USE | OMIT | Q/C clusters or spawns and F world projection. Retain unmatched and out-of-bounds counts separately. |
| entity | status questItem sourceTypes | existing accessor | USE | OMIT | Item annotations from the respective catalogs. Missing metadata stays unknown. |
| entity | sourceLinks unresolvedSources locatedSources | derivable | USE | OMIT | Count one-hop references per source. A point proves neither a drop nor stock. |

## Open questions and proposed substitutes

| Scope | Fields | Classification | Decision | ForeverDB | Evidence and limits |
|---|---|---|---|---|---|
| gap | installedBuild | native API | DEFER | OMIT | GetBuildInfo in the actual client plus product and TOC checks. |
| gap | rawQuestFlags | unresolved | DEFER | OMIT | QuestieDB flag slots lack verified complete build-matched coverage and rights. |
| gap | serverDisableList | unresolved | DEFER | OMIT | Need a dated authoritative prefilter list. Never invert F membership. |
| gap | totalServerQuests | unresolved | DEFER | OMIT | Need a complete server manifest for the target build. |
| review | prerequisiteConflict maskConflict missingPrimary missingEndpoint missingTarget | manual correction | DEFER | OMIT | Require a field-specific source and review as described below. Keep original IDs. |
| review | objectiveOptional | manual correction | DEFER | OMIT | The development pin adds eight optional markers. Preserve their revision pending a matching pack or client check. |
| review | maxLevel specialization alternativeRanks hiddenObjectives | unresolved | DEFER | OMIT | QuestieDB offers possible slots. Validate lineage, encoding, rights and build first. |
| review | resetSchedule holidayWindow | unresolved | DEFER | OMIT | Need verified calendar or reset evidence for this quest and build. |
| review | gearDungeonBit | derivable | OMIT | OMIT | The bit misses all 406 categorized examples. Use J membership with separate C category. |
| review | inferredServerTotal inferredDisabled | unresolved | OMIT | OMIT | Catalog size, silence, NYI and removals are insufficient. |
| live | sessionDisabled currentOffer questLog objectiveProgress turnIn | native API | DEFER | OMIT | Check native events and results in context. A session flag never establishes a server rule. |
| live | characterCompleted accountCompleted repeatHistory | native API | DEFER | OMIT | Keep the two scopes distinct. A flag alone cannot establish repeat history. |
| live | localizedTitle itemExists | native API | DEFER | OMIT | Check cached title or item by ID. Missing cache data stays unknown. |
| live | character skillRank recipeKnown reputation | native API | DEFER | OMIT | Require identity, scope and fresh skill, trade and faction reads. |
| live | bagCount bankCount auctionPrice playerPosition lockout | native API | DEFER | OMIT | Require fresh accessible observations. Closed, incomplete and stale results remain distinct. |

## What needs review

- **Primary records.** Of 396 IDs outside Q/C/F, assign each once in order. There are 83 removals, 308 further new-list entries, four further trusted sightings and one reference alone. Five of nine outside sightings already have new-list evidence. Keep all four classes visible. Among the 6,197 with primary data, 235 lack an encoded starter everywhere, 245 lack an ender and 2,237 lack an objective list. These overlapping counts describe absence in the inspected records. Direct hand-ins may need no explicit objective.
- **Disputed restrictions.** Q and C differ for 31 distinct ALL/ANY cases, 26 sides and 24 race masks. For 86752 C requires 86746 while Q lacks the ALL edge. For 4604 only C includes alternative 2955, the sole reference-only ID. Keep the alternative unresolved. Compare each predicate before acting on any choice that might close a quest.
- **Typed targets.** 1,237 quests have a missing same-catalog join. Of 10,875 unique typed references, 16 have no record anywhere (15 NPCs and one item), all F objectives across 15 quests. For 9264 C's event 4103 and F's talk target 4103 share digits. Do not assign the event's point to an NPC. For 81570 only F lists item 217281. Client existence alone cannot locate a source or prove a requirement. Keep 15 unmatched F spawns and one out-of-bounds C NPC point out of route estimates.
- **Revision differences.** [Polestar development corrections](https://github.com/Polestar-Guides/polestar/blob/9f56f01aac0498f838c356a80ffac883a151de69/forever-db/corrections/quests.json) mark goal 2 of 92679 and goal 1 of 95998, 96101 and 96604–96608 as optional. For quest 84377 all three published sources list NPCs 332 and 466. The newer correction narrows the turn-in to 332 based on recordings and in-game checks. This is a reason to flag 466 for review even with three matching catalogs. Keep both revisions separate.
- **Correction rule.** Record quest ID, precise field and role, original value or absence, proposed value, source path or observation, build, character context where relevant, rights, rationale and a regression fixture. Verify against the same revision and review competing values before applying a separate correction. Reopen on upstream change. No new corrections are applied here.

## Why the remaining fields stay open

Polestar's [Forge input](https://github.com/Polestar-Guides/polestar/blob/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab/rust/crates/forge-data/src/publish/inputs.rs#L519-L521) uses a local ForeverTDB snapshot. See `docs/ARCHITECTURE.md:14271–14278` at that pin. The disables query has no build predicate. Even reproducing this community database would establish the publication filter only. Local corrections, [Every Quest](every-quest.md) and a successful offer on one character cannot supply the authoritative list.

[QuestieDB 1.1.17](https://github.com/Questie/QuestieDB/tree/f310acfb7b5ab4b07231596264d84e75794ecbc8) offers `LibQuestieDB.Quest.GetAll(id, keys)`, `Quest.GetAllIds()` and `LibQuestieDB.GetProvenance("Quest", id, key)` (`docs/api.md:160–177,260–278,765`). Unknown entities return nil, yet absent numerics on existing entities can become zero. `src/meta/questMeta.lua:42–91` defines questFlags, specialFlags, extraObjectives, requiredSpecialization, requiredMaxLevel and requiredRanks. Its disabledByQuest means an active quest temporarily interferes. The delta and corrections in `docs/forever.md:1–20,49–78`, shared ancestry with Forge and [rights caveats](quest-data.md) in `LICENSE.md:11–39` preclude treating the slots as complete, independent or cleared. No QuestieDB data imported.

The [native reference](forever-api.md) and [observation rules](forever-behavior.md) cover build, progress and character state. At Atraeau 3ac3338, `types/WowForeverAPI.lua` declares `C_Item.DoesItemExistByID(itemInfo) → boolean` (18257), `C_QuestLog.GetTitleForQuestID(questID)` (23493), `C_QuestLog.IsQuestDisabledForSession(questID) → boolean` (23558) and `C_QuestLog.IsRepeatableQuest(questID) → boolean` (23594). These are declarations for 70790. Session state, repeat cadence and install identity need their own observations.

## ForeverDB decision

The [prior gap record](../phases/06.md) limits this review to durable server disablement on a specific build for **7741, 96601, 100360 and 100361**. Reviewed three public HTML pages on 2026-12-27. No API responses requested, no account, key or payment used, no provider files or records included. Polestar's `forever-db/` is a separate publication. Some upstream evidence can share ancestry.

**Quality.** The [developer documentation](https://foreverdb.net/developers) under “One quest” describes `GET /api/v1/quests/{id}` with `notImplemented` for a game-data NYI marker. It describes observations, client cache and Classic fallbacks. No documented field establishes the requested build-specific server rule. Neither a missing row nor a false NYI flag answers it. Example `meta.build` 1.60.1.71619 does not certify our target. `GET /api/v1/meta` describes revision tracking via `dataUpdates`. An hourly build check cannot establish observation freshness. [Source disclosures](https://foreverdb.net/about#data-sources-and-licences) include CMaNGOS ClassicDB 1.12.1 z2815 and QuestieDB 736bca3f. Overlap with Polestar's inputs weakens independent corroboration.

**Cost.** Actual and approved API budget is **0 requests, $0**. If the missing field were documented and authorized later, a single pass would take four detail requests plus one revision check, five requests before retries. No list pagination needed. The published Standard plan costs $5.99 per month for 10,000/day and 60/minute. Plus costs $14.99 for 50,000/day and 120/minute across account keys. New access requires a subscription, so five calls would still require at least one Standard month at listed prices. The [terms](https://foreverdb.net/terms) describe monthly renewal. No subscription proposed.

**Rights.** The terms direct bulk copying through the API. “Data licenses” and “Rules” separate service quotas from data licensing. ForeverDB describes its own data as GPLv3 with attribution, retaining notices and third-party `sources` licenses. The developer page makes visible linked credit optional during active paid access. The source disclosure still specifies credit and points to Companion LICENSE.txt and NOTICE.txt. Treat the stricter notice and linked credit as necessary until reconciled. Game content has separate rights. No specific record, full Companion notice set or compatibility with a project license was verified. Redistribution remains blocked under the [license review](../LICENSING.md).

**Conclusion.** Omit the importer. Reconsider only with an exact field contract, verified build and lineage, better evidence than local alternatives, rights clearance and explicit approval of access and budget. Any future importer would need its own offline design and mocked tests. There is no runtime service dependency.

| Public document | SHA-256 of HTML |
|---|---|
| /developers | `6f4e94e5229dd2899cc15af848060042370813fea92ac0e84c717f59df34d5a7` |
| /terms | `06b2f21ab78b0bc5944f2c87502f6a7b87fa6bff606bec76b4ab59b9154acd50` |
| /about | `9de2f340e1aa0a4c6fbf88461f7efe3ceba9585e7e50e09c4c3cd3ad2b80bae6` |

## Reproduce

Run `python3 -B -m unittest discover -s tests -p test_gaps.py` for the offline register checks. After [regenerating the inventory](inventory.md), run `python3 -B -m tools.gaps generated/phase05`. The verifier reads only local files, checks the pinned digests, reconciles the register against the ledger and prints aggregate counts. Drift or missing evidence fails the check. It never writes a dataset.
