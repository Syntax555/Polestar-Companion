# Deadmines to the Stockade • Forever quest audit

**Prepare the Westfall and Stormwind chains together.** The same VanCleef encounter can supply the head for 166 and the letter that starts 373. Take the letter back to Stormwind, follow 389 and pick up 391 before entering the Stockade. Collect 377 in Duskwood on the way. A character who has already accepted 373 has no reason to repeat VanCleef for that starter.

This is an offline reading of Polestar 0.5.1. See the [complete instance counts](instance-coverage.md), [pinned sources and rules](decisions/007-instances.md) and [replay](../tests/verify_instances.py). Check prerequisites, current log, retained items, active events, capacity, party and encounter state before acting. A drop, pickup or full clear can still fail.

## The Deadmines

Instance 36 has ten boss rows. Eight have encounter IDs. NPCs 1725 and 642 are optional journal rows. The compiled Westfall entrance is UI map 1436 at 41.9, 72.8 in the live frame. The authoring and route records give 42.5, 71.7. Preserve both readings and use Polestar for travel.

| Quests | Prepare before the portal | Work and follow-up |
|---|---|---|
| 214 and 166 | Follow 65 → 132 → 135 → 141 → 142 → 155. Take both branches in Westfall from NPCs 820 and 234. | Collect ten of 915 for 214. Ten NPC candidates include 1725. NPC 639, Edwin VanCleef, supplies 3637 for 166. Both hand-ins are outside. |
| 373 | Check for item 2874 and existing quest progress. | Encounter 2747, NPC 639, has a separate starter link. Follow the Stormwind sequence below. |
| 167 and 168 | NPC 656 in Stormwind, map 1453 at 70.2, 40.9, gives both. | Look for 1875 from 626 and four of 1894 from 623, 624 or 625 in the outer mine. The release marks exterior spawns. The development revision explicitly locates this work before the portal. Return to 656. |
| 2040 | **Check 2041 first.** Taking 2040 can close 2041. No hard dependency requires 2041. Both lead to NPC 6579 in Stormwind at 62.5, 34.1. | Include optional NPC 642 for item 7365. Return to 6579. |
| 92753 | The Forever event path requires 92742 and 92744 for 92745, then 92747 → 92748. Meet NPC 11026 in Stormwind. The branches through 92749 and 92750 → 92751 converge at 92752. | Accept 92753 from 253092 and finish at 253279 in Westfall. The event lacks a precise interior target. Follow-up 92819 names object 581792. No forced return inferred. |
| 1654 and 1806 | Alliance Paladin chain, class bit 2 and race mask 5. Check 1653 first. | NPC 641 can supply 6994. Three other items have separate requirements. Hand in outside to 6181. Follow-up 1806 has no independent interior work here. |
| 95036 | Horde Paladin chain, class bit 2 and race mask 16, after 95034. | Also needs 6994 via 641 alongside three other items. NPCs 259620 and 248840 are outside. |

The Alliance leveling entry in `data/dungeon-runs.json`, `runs[0]`, selects 214 and 166 plus the item start for 373. Its six explicit omissions account for the remaining Alliance rows. The Horde row stays visible separately. Plan 166, 214, eligible class work and the optional 2040 target together when already active. Keep the letter visible even with no quest in the log. Event placement and loot remain uncertain.

## The Stockade (Stormwind Stockades)

Instance 34 has five encounter IDs and a rare row for 1720. The compiled and route entrances agree on Stormwind map 1453 at 50.8, 67.0 in the live frame. The route describes the older 52.4, 70.0 authoring coordinates as Era coordinates. All six quest pages are Alliance. This does not establish a Horde entry restriction.

| Quests | Preparation and return | Shared work |
|---|---|---|
| 377 • Crime and Punishment | Pick up and return to Councilman Millstipe, NPC 270, in Duskwood on map 1431 at 71.9, 47.6. The primary records list no predecessor or successor. | Dextren Ward, NPC 1663, supplies 3628. He is also a candidate for 388. |
| 391 • The Stockade Riots | Turn in 373 at Baros Alexston, NPC 1646. Follow 389 to Warden Thelwater, NPC 1719. Pick up 391 there and return to him. | Bazil Thredd, NPC 1716, encounter 2760, supplies 2926 and can also contribute to 388. |
| 387 • Quell the Uprising | Pick up and return at the warden. | Ten kills of 1706, eight of 1711 and eight of 1715. All three are among the eight reported sources for 388. |
| 388 • The Color of Blood | Visit NPC 1721 in Stormwind at 75.4, 62.8 before and after the run. | Collect ten of 2909. Shared kills make this a consolidation candidate. |
| 386 | Visit Guard Berton, NPC 859, in Redridge, map 1433. | Collect 3630 from 1696. |
| 378 | Finish 303 and visit NPC 1074 in the Wetlands, map 1437. | Collect 3640 from 1666. |

**Stormwind continues outside.** The three source readings agree on each link from 373 → 389 → 391 → 392 → 393 → 350 → 2745 → 2746 → 434 → 394 → 395 → 396. Retain the downstream chain even when the Stockade objectives are complete.

**Duskwood scheduling is conditional.** Under `guides/forever/alliance/`, `04-redridge-mountains.guide` lines 232–236 pick up 377 in Duskwood. The guide file name alone would put this in the wrong zone. `06-wetlands.guide` lines 939–968 take the warden steps and group 387, 377 and 391. `07-thousand-needles.guide` lines 41–51 put 377 near the turn-in for 58. Their completion checks are independent.

`data/dungeon-runs.json`, `runs[1]`, schedules pickups 389, 377, 387 and 391. It leaves out 378, 386 and 388. All six Stockade quests have interior work in the simulated full log. No agreed chain requires a mid-run exit for these six. A missed pickup, an unavailable encounter or insufficient drops could still require another visit.

## When a return really is required

Start with fresh, compatible quests and the recorded actors. The [visit evidence](../tools/visits.py) identifies these paths with an exterior stop between two required interior steps.

| Instance | Paths | Exterior hand-in NPC, in path order |
|---|---|---|
| Blackrock Depths | 4001 → 4002 → 4003, 4081 → 4082, 4082 → 4122 → 4121 → 4132, 4242 → 4264, 4361 → 4362 | 4949, 9077, 9077, 9560, 2784 |
| Blackrock Spire | 4734 → 4735, 5002 → 5081 | 10267, 9560 |
| Dire Maul | 7481 → 7478, 7481 → 7479, 7481 → 7480 | 14373 for all three |
| Scholomance | 5382 → 5515 → 5384 | 11216 |

For example, Horde quest 4081 requires kills inside Blackrock Depths including NPC 8891. Return to 9077 on map 1418. Object 164868 starts 4082, which requires 4081 and sends the character back for kills including 8894. This proves an exit and re-entry under those records. The same saved run might still be usable. The three Dire Maul paths can share one exit.

In Uldaman, 2200 ends and 2201 begins at NPC 6912 inside. This is one of 78 possible indoor handoffs. Gnomeregan 2926 uses an item with an exterior candidate. Ordering it before 2962 alone cannot prove a second trip. A repeatable quest flag, another wing or an ordered list of guide steps also cannot prove one.
