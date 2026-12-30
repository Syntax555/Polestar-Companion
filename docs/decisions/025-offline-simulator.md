# Decision 025 • Compare routes from level 1

**Accepted for Phase 29, AH01–AH07.** Test the companion's actual decision code against two simpler policies. Keep every selected target in the denominator, even when a strategy gets stuck. The experiment is offline and does not change the addon.

## Forge assessment

Inspected [Polestar 0.5.1](https://github.com/Polestar-Guides/polestar/tree/79cbcf04f8bce5496ad9e2faecb8aca1255f2cab). Paths in the table are relative to that commit. [Decision 002](002-scaffold.md) records the existing toolchain. [Licensing](../LICENSING.md) separates GPL-3.0-only code, data notices and local analysis.

| Source | Finding and use |
|---|---|
| `docs/SIMULATION.md` 3–16 and `rust/crates/forge/src/cli/sim.rs` 1–16, 102–153 | Forge replaced the legacy JavaScript simulator. Its developer replay takes a prepared world and an order. The published Rust workspace uses an internal crate with native Rayon and SQLite dependencies. Keep the existing Lua 5.1 and Python workflow. |
| `rust/crates/forge-sim/src/run.rs` 16–50, 389–475 and `eval.rs` 1446, 1561–1650, 1849–1857 | ADAPT the accept, task and turn-in model of `compile_run(world, rules, race, cls, extra_pts)` and `Evaluator::step(&mut self, st: Step) -> bool`. The evaluator can grind to a level and abandon an old quest on overflow. Its `finish()` models progress to 60. Our comparison ends on actual simulated hand-ins or a documented stop. |
| `docs/forge/model.md` 38–58, 343–362, 399–403 and `group.rs` 1–28 under the same crate's `src` | Forge assumes some items are already in bags, can price group risk and uses deterministic work costs. These behaviors would mask the supply, availability and dry-run failures this experiment needs to observe. No direct engine binding or Forge execution. |
| `rust/crates/forge-sim/src/xp.rs` 3–18 | REUSE `level_xp(l: usize) -> f64` values of 400, 900 and 1,400 XP for levels 1–3. The [verifier](../../tests/verify_simulator.py) compares the exported inputs with that pinned table through `tools.forge.read`. |

## Input provenance

[Two starting areas](../../tools/sim_worlds.lua) supply six Alliance and seven Horde quests. Only the columns emitted by `lua5.1 tools/simulate.lua --facts` and the three thresholds from `--xp` are asserted as sourced inputs. The verifier checks the [Phase 05](../research/inventory.md) master digest and exact ID set, then compares faction, minimum level, direct prerequisites, start and end NPCs, objective type, target and count against QuestDB, Codex and Forge. The reporting map comes from Codex. XP and copper rewards agree in Codex and Forge. A reporting map gives no travel distances.

- Alliance map 1429 includes 783 → 7 → 15, 783 → 18 and 783 → 5261. Accepting 33 can close 5261.
- Horde map 1411 includes 788 → 789, 788 → 4402 and 790 → 804. Accepting 788 can close both 787 and 4641. Forge requires 787. The two addon catalogs describe a closure instead. Protecting both hand-ins before 788 satisfies both interpretations. Quest 787 has reporting map 1411 and zone 1454.
- The [inventory](../research/inventory.md) records Codex build 70888, Forge build 71346 and an unknown QuestDB build. None establishes equivalence with client build 70790. In particular, reputation rewards and drop chances can disagree. No live APIs, supplementary queries, copied catalogs or user files are required for a run.

## Interface and assumptions

Load `tools/simulator.lua` with `dofile` from the repository root, or pass the packaged addon directory as the first argument of the loaded chunk. `sim.run(world, policy, seed, limit)` returns a fresh state with sorted `ids`, `done`, `pending`, `trace` and counters. The small trusted world declares a dense quest list with unique numeric IDs. Malformed structures, invalid seeds and unknown policies raise errors. Missing evidence is a modeled hold. Tools stay outside both manifests.

1. REUSE [Ledger.New](011-ledger.md) and [Planner.New](017-planner.md) with simulated flags, level, skill and reputation. Refresh every target before reading loss guards. All policies apply the same gates. No XP grinding, quest abandonment, unobserved completions or prerequisite shortcuts.
2. The planner uses `Review()` and `Acknowledge()` once per selected pickup, camp or hand-in. An action costs its approach and expected work. A kill costs 11 seconds, an item attempt 8 and an interaction 6. Only the expectation is visible to the planner. Nearest chooses the shortest approach to a legal next action. Accepted-only picks the nearest legal pickup when the log is empty. While holding work it considers only those quests. Ties in both baselines use smaller IDs. Each camp runs to completion or the event bound.
3. Start at level 1 with no XP, money, credit or items. Each explicit kill adds 50 modeled XP. Carry XP over level thresholds. The curve stops at level 4. There is no extra kill XP for item rolls. The two-entry log and one stack slot deliberately stress capacity. Store each item type as a single stack and consume the required quantity once at hand-in. Ignore gear, choice rewards, bank, vendors and trading.
4. IMPLEMENT controlled resource gates. Each hand-in adds 10 simulated points with faction 72 or 76. Practice at hand-in of 7 or 788 increases an existing skill 164 by one rank. Starting rank is one. No profession is taught or changed. Quests 18 and 789 require rank two and 30 points and charge 20 copper once at pickup. Their work needs a group available from second 600. Only idle policies wait for that event. These conditions are experimental assumptions, including the group requirement.
5. The assumed collection probabilities are 35% for 752, 45% for 750, 40% for 4862, 60% for 4905 and guaranteed collection for 11583. EXTEND the [local drop tests](../../tests/objectives.lua) with one stream per quest. Initialize to `1 + (seed - 1 + questID × 48271) mod 2147483646`. Each stochastic attempt multiplies by 48271 modulo 2147483647. Compare scaled integers. A miss consumes time and an event. Policies cannot change later quests' luck by reordering. No shared kills, respawn, damage or source competition.
6. Travel is Manhattan distance in synthetic walking seconds. Count the initial site as a visit, then one visit per site change. A return enters any previously visited site. Repeated work in place adds no visits. Elapsed time includes travel, interactions, attempts and waiting. No live geometry, mesh routing or loading costs are implied.
7. Credit only completed hand-ins. Stop on full credit, no legal transition and no future group opening (`deadlock`), a baseline refusing otherwise legal pickups (`policyStall`), missing evidence (`unknown`) or the event bound (`limit`, default 4,096). Every transition permanently advances a quest stage, advances the one group clock or spends a bounded attempt. Even a prerequisite cycle terminates. Report every remaining ID and its blocking reason.

## Consequences

The [report](../phases/29.md) compares the same 13 targets per policy across two independent starts. Results depend on the assumed sites and resources. They cannot establish all-character coverage, full-game performance or route optimality. Recheck the verifier after a source update. To roll back, remove the offline modules, reports, tests and test invocation. Neither saved data nor the addon package changes.
