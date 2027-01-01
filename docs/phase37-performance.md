# Phase 37 • Completionist performance against Phase 34

**Phase 37 crossed one hard limit on the first run.** Camelot login p95 reached 1.232 CPU ms against the 1 ms limit. The benchmark exited nonzero. A second run on the identical package passed all hard limits, with Camelot login p95 at 0.048 ms. Login stability remains open. The 0.75 ms cooperative budget also remains a blocker for live use. Keep production planning off. The [Phase 37 report](phases/37.md) covers the separate offline policy switch experiment.

## Comparison

The reference is a fresh build of Phase 34 at `e0436197621cfdeaa0620f1c1ed149d835b89b7b`. The candidate is the `refactor/phase-37-shared-planning-policies` working tree based on `ee407e719de9265070c022322743346c7dca1368`. Both TOCs in both builds reproduced all of the [21 frozen decisions](../tests/fixtures/completionist.tsv) byte for byte, SHA-256 `1352cc52520a6491d247bbe4e9905409036f5c4b011995e741eb4d4c59889d63`. The [seeded ranking test](../tests/planner_stress.lua) used seed 2101 and matched 131 linear comparisons per trial. Each pinned ledger sweep held all 6,593 IDs, including 396 unresolved.

| Phase and run | Samples | Pass | Review | Report only | Hard failures |
|---|---:|---:|---:|---:|---:|
| 34 | 38,304 | 37 | 19 | 6 | 0 |
| 37, run 1 | 43,151 | 34 | 21 | 6 | 1 |
| 37, run 2 | 42,043 | 36 | 20 | 6 | 0 |

In run 1, four of 75 Camelot login samples exceeded 1 ms across all three rounds (1.655, 1.232, 1.640 and 1.583 ms). With 75 samples, nearest-rank p95 is the fourth slowest. The median held at 0.027 ms in run 2, with two samples above 1 ms (1.435 and 1.887 ms). Keep both results and isolate the two events in follow-up profiling.

[Login](../tests/performance.lua) measures the two simulated login and world-entry events after script loading. The [fixture](../tests/fixtures/character.lua) checks that the scheduler starts stopped. No quest reads occur. The [character handler](../addon/PolestarCompanion/Character.lua) resets and reconnects on both events. This measurement does not isolate a cause.

The [full comparison](phase37-performance.tsv) gives each manifest's nearest-rank p50, p95, maximum, counts and unchanged [regression rules](../tests/verify_performance.py). `review` means the checked statistic exceeded its target within the hard limit. `cpuAbove075` counts individual CPU measurements strictly above 0.75 ms, including totals where applicable. It is separate from the benchmark's `overTarget` column. The table below compares Phase 34 with Phase 37 run 1 in **p50 / p95 / max** CPU ms.

| Workload | 34 standard | 37 standard | 34 Camelot | 37 Camelot |
|---|---:|---:|---:|---:|
| Login and world entry | 0.027 / 0.163 / 2.919 | 0.035 / 0.067 / 0.155 | 0.027 / 0.056 / 1.257 | 0.027 / 1.232 / 1.655 |
| Routine quest update | 0.013 / 0.037 / 1.717 | 0.024 / 0.049 / 4.751 | 0.013 / 0.030 / 2.513 | 0.016 / 0.049 / 10.543 |
| 102 events with work | 0.160 / 1.479 / 5.030 | 0.288 / 2.594 / 5.231 | 0.163 / 1.330 / 2.464 | 0.191 / 2.367 / 4.876 |
| One read per step | 0.764 / 2.438 / 9.175 | 0.776 / 3.227 / 6.683 | 0.765 / 2.314 / 4.377 | 0.766 / 3.493 / 7.533 |
| Eight reads per step | 0.790 / 3.059 / 10.597 | 0.822 / 3.947 / 49.978 | 0.783 / 2.797 / 19.652 | 0.828 / 3.888 / 29.549 |
| Local planning callback | 0.735 / 2.183 / 5.308 | 0.799 / 3.036 / 6.133 | 0.753 / 2.364 / 37.420 | 0.761 / 3.203 / 9.375 |
| Global ranking review | 0.122 / 2.074 / 47.579 | 0.120 / 2.907 / 14.633 | 0.111 / 1.377 / 10.989 | 0.127 / 2.194 / 12.468 |
| Dashboard scan, 6,197 IDs | 0.875 / 3.407 / 11.891 | 1.008 / 3.888 / 37.893 | 0.855 / 2.808 / 13.809 | 1.019 / 3.874 / 32.220 |

Both manifests' local planning callbacks had higher p95 in Phase 37 run 1. The largest Phase 37 scheduler callback was an eight-read workload at 49.978 ms in run 1 and a local replan slice at 62.523 ms in run 2. Each run included 1,200 local replans of 17 steps on eight camps. At a modeled 60 FPS, two delays exceeded 100 ms in Phase 34 compared with 13 and five in the two Phase 37 runs. The worst modeled delay was 117.321 ms in run 1, which took up to seven frames. These are [modeled delays](../tests/objectives.lua) with simulated events. Client frame time and server latency remain unknown.

## Work and memory

Counts pool both TOCs. Each cell gives **timed callbacks / above 0.75 ms / above 1 ms**. Only the first three workloads contribute to the scheduler subtotal. Separately timed event dispatch, ranking calls and whole replans would double count work or mix different operations.

| Workload | Phase 34 | Phase 37 run 1 | Phase 37 run 2 |
|---|---:|---:|---:|
| One read per step | 1,335 / 1,054 / 314 | 1,553 / 1,266 / 567 | 1,692 / 1,409 / 543 |
| Eight reads per step | 2,717 / 2,442 / 810 | 3,627 / 3,375 / 1,445 | 3,398 / 3,135 / 1,269 |
| Local planning | 2,283 / 1,131 / 486 | 2,819 / 1,673 / 928 | 2,658 / 1,519 / 840 |
| Scheduler subtotal | 6,335 / 4,627 / 1,610 | 7,999 / 6,314 / 2,940 | 7,748 / 6,063 / 2,652 |
| Dashboard scans and material queries | 13,381 / 13,015 / 4,957 | 16,564 / 16,250 / 8,193 | 15,707 / 15,388 / 7,359 |

- The [scheduler](../addon/PolestarCompanion/Scheduler.lua) checks the clock after a step. A read, camp evaluation or final validation can continue past the deadline. The [reader stress test](../tests/scheduler_bench.lua) also charges queue sorting and publication. It limits work to 64 steps per callback. Whole-callback times include work outside internal clock readings, so external counts can differ from scheduler counters.
- In both Phase 37 runs, p95 exceeded 1 ms on both TOCs for the event burst, dispatch, disabled tracking, all three scheduler series, global ranking, both dashboard scans and material queries. Scans yield between records and material queries between steps. Final zone sorting, display and printing can still run in a single callback. Full offline ledger sweeps took up to 3,008.561 ms in run 2. Keep full scans out of event handlers, stage heavy work and profile individual reads and finalization before enabling a live provider.
- [Cancellation checks](../tests/performance.lua) passed each round. Stale callbacks did no work after cancellation or isolation. A thousand material replacements left one wake. All runs saw zero callbacks, reads or timers over 14,400 simulated idle frames each.
- Peak retained ranking heap moved from 14,473.41 to 14,474.95 KiB, within the 15,360 KiB limit. The pinned planner moved from 12,572.37 to 12,451.71 KiB. Loaded companion heap rose from 612.37 to 636.76 KiB. Phase 37 retained 160.15 KiB more after a second sweep and 200.09 KiB above baseline after dropping the planner. These are separate Lua heap deltas after collection. Combined in-game memory and transient allocation peaks remain unmeasured.

## Reproduction

Linux x86-64, Xeon Platinum 8573C, two-CPU quota, Python 3.12.14 and Lua 5.1.5. All runs used the normal preset and the [Phase 33 method](phases/33.md#method) with three rounds per TOC, fresh Lua processes, Linux `os.clock()` and normal collection during timing. Concurrent replay load varied. Differences include intervening integration and loader changes. Slice counts depend on elapsed CPU time. These sequential runs cannot isolate the cause of an outlier or attribute timing changes to the policy interface alone.

Use Bash at the repository root with the [pinned local inputs](research/inventory.md) for Polestar 0.5.1 and the Phase 05 inventory. The master SHA-256 was `3eb65a7ac0e2bc0f6bd4ed4faf8d04b3131ae16db1a8c0b7c54d2bb599e8c438`. Raw samples stay local. New timings will differ. These commands preserve the nonzero result if any run fails.

| Local samples.tsv | SHA-256 |
|---|---|
| Phase 34 | `1e6b1992abf5fd6b9eab1824d4b6ebe940a7bd302c949805d36f8a064c4ff6a5` |
| Phase 37 run 1 | `7fa38482576049d69035086550960b93ec47433202a08ac7e4aa02489dc931af` |
| Phase 37 run 2 | `0630152090283e6fe097c695e343d33b70ff3a8c6aad24edde1c0c2dbcc970f3` |

```bash
set -eo pipefail
export GIT_NO_LAZY_FETCH=1
source ../scratch/lua-tools/enable
b=$(mktemp -d /workspace/scratch/phase37-profile.XXXXXXXX)
inventory="$PWD/generated/phase05"
mkdir "$b/p34" "$b/p37"
git archive e0436197621cfdeaa0620f1c1ed149d835b89b7b | tar -xf - -C "$b/p34"
git ls-files -co --exclude-standard -z | tar -cf - --null -T - | tar -xf - -C "$b/p37"
cmp "$b/p34/tests/fixtures/completionist.tsv" "$b/p37/tests/fixtures/completionist.tsv"
status=0
for phase in 34 37; do
  name=PolestarCompletionist
  if [ "$phase" = 37 ]; then name=PolestarCompanion; fi
  (
    cd "$b/p$phase"
    python3 -B tools/addon.py build
    unzip -q "dist/$name.zip" -d "$b/zip$phase"
    for toc in standard camelot; do
      lua5.1 tests/completionist_baseline.lua "$b/zip$phase/$name" "$toc" > "$b/$phase-$toc.tsv"
      cmp "$b/$phase-$toc.tsv" tests/fixtures/completionist.tsv
    done
  )
done
for run in phase34 phase37 repeat37; do
  phase=${run: -2}
  (cd "$b/p$phase" && python3 -B tests/verify_performance.py /workspace/scratch "$inventory" \
      --out "$b/$run") 2>&1 | tee "$b/$run.log" || status=1
  test -s "$b/$run/summary.tsv"
done
for run in phase34 phase37 repeat37; do
  phase=${run: -2}
  awk -F '\t' -v OFS='\t' -v phase="$phase" -v run="$run" '
    NR == FNR { if (FNR > 1 && $5 > 0.75) over[$1,$3]++; next }
    FNR == 1 { if (phase == 34) print "phase", "run", $0, "cpuAbove075"; next }
    { print phase, (run == "repeat37" ? 2 : 1), $0, ($3 == "cpu_ms" ? over[$1,$2]+0 : "-") }
  ' "$b/$run/samples.tsv" "$b/$run/summary.tsv"
done > "$b/comparison.tsv"
test "$status" = 0
```
