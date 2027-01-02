# Phase 37B • Completionist cost and robustness

**Hold live activation.** The paired test eliminated 2,200 quest-log entry reads per 100 unchanged progress updates, but total callback CPU rose by **67% and 70%** in two runs. The separate short-log worker test recorded two callbacks above 8 ms in the repeat. Both regression runs passed the existing hard limits. No hardware frame, rendering, network, player responsiveness or real-time latency evidence is available.

## Criteria

- Require zero unintended guide or save changes, protected actions, orphan callbacks, duplicate planners and idle polling. Preserve all [21 decisions](../tests/fixtures/completionist.tsv) on both manifests. Require no lost progress on Stop or Return.
- Keep 0.75 ms as a cooperative target per complete worker callback at normal settings. Aim for p95 at or below it and investigate every callback above **8 ms** as a serious spike. Eight milliseconds consumes nearly half of a 16.7 ms frame and is the existing local-slice p95 alarm, used here as an additional individual review threshold. Report all overruns, including host delivery. A click through several callbacks is a separate total. Neither threshold proves actual smoothness.
- Require the [existing hard regression rules](../tests/verify_performance.py) without changes, bounded retention on repeated restarts and zero quiet activity. Investigate sustained CPU regressions, visible stalls or unexplained spikes before any player approval, even with green CI. No modeled FPS is presented as an observation.

## Matched mixed-log comparison

[Run 1](phase37B-performance.tsv) runs the archived 37A first. [Run 2](phase37B-performance-repeat.tsv) reverses the order on identical bytes. Each uses three pairs, both TOCs, Linux Lua 5.1 `os.clock()`, nearest ranks and simulated APIs. Each row measures complete scheduler callbacks, including delivery. CPU times are ms. Percentiles use individual samples. Never add nested totals.

| Run | Build and TOC | Callbacks | p50 | p95 | Max | Sum | >0.75 | >8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | 37A standard | 2,712 | 0.300 | 1.072 | 10.921 | 1,161.430 | 342 | 1 |
| 1 | 37A Camelot | 2,687 | 0.297 | 0.825 | 3.455 | 991.497 | 250 | 0 |
| 1 | 37B standard | 3,120 | 0.324 | 1.742 | 5.455 | 1,766.441 | 986 | 0 |
| 1 | 37B Camelot | 3,129 | 0.343 | 1.868 | 5.701 | 1,835.843 | 1,009 | 0 |
| 2 | 37A standard | 2,729 | 0.311 | 1.067 | 11.927 | 1,164.076 | 349 | 1 |
| 2 | 37A Camelot | 2,687 | 0.307 | 0.814 | 4.059 | 1,009.514 | 265 | 0 |
| 2 | 37B standard | 3,161 | 0.351 | 2.101 | 7.235 | 2,009.304 | 1,105 | 0 |
| 2 | 37B Camelot | 3,093 | 0.325 | 1.628 | 5.224 | 1,683.035 | 965 | 0 |

[Mixed fixture](../tests/gate_profile.lua) starts at simulated level 50 with hand-in 783, two positive flags, 20 unrelated log rows and a header. Acceptance adds 7. Per trial it runs 100 in-progress counter changes, a 31-second expiry, 50 batches of 100 mixed quest, log, inventory and zone events, 25 combat holds and 100 Stop/Start cycles. The fixture supplies the approval and safe costs absent from the shipped worker. It never uses a real player.

- Each stable series needed 2,200 `GetInfo` calls on 37A and zero on 37B. Counts, current goal and revision still matter. Expiry, the mixed batches and the change to hand-in each required all 22 reads. [A separate test](../tests/gate37b.lua) checks a new level and cost followed by stable progress, changed objective total, failed Follow wake and reentrant Stop/Start.
- Each trial checks 600 quiet opportunities before opening the dashboard, while visible, after hiding and after Stop. No update remained armed, no extra scheduler slices or quest flag reads appeared. The three-row review is simulated. The fixture verifies a single guide registration and initial selection, exactly two replacements, explicit Return, unchanged prior hand-in and no credit for 7. Each combat entry cancelled the pending work. Exit alone did not resume it.
- Restart heap deltas after collection stayed below their own starting points in both runs. The buffer flush and harness change the heap. This is a bounded test, with no conclusion about long-lived client allocations.

Run 1 time in **p50 / p95 / max** order. The linked tables include both parents and both repeats. Load includes fixture creation. Login includes world entry. Initial includes Start, delivery, assertions and Follow. Restart ends at the new ready state. Burst totals span dispatch and callbacks without intervening frame waits.

| Candidate work per TOC | Standard | Camelot |
|---|---:|---:|
| Load, 75 | 19.958 / 28.563 / 31.949 | 20.349 / 30.716 / 34.191 |
| Login, 75 | 0.039 / 0.215 / 2.233 | 0.039 / 0.073 / 0.187 |
| Initial, 3 | 2.658 / 3.697 / 3.697 | 3.759 / 4.417 / 4.417 |
| Progress through settle, 300 | 0.631 / 2.216 / 5.044 | 0.651 / 2.527 / 4.640 |
| Dispatch only, 150 | 0.184 / 1.054 / 2.792 | 0.183 / 1.468 / 2.447 |
| Whole burst, 150 | 2.092 / 5.728 / 7.452 | 2.026 / 5.422 / 11.058 |
| Combat entry, 75 | 0.009 / 0.011 / 0.140 | 0.009 / 0.010 / 1.129 |
| Restart, 300 | 2.802 / 5.908 / 11.264 | 2.838 / 5.951 / 8.229 |

**High severity regression.** In run 2 one full restart reached 22.141 ms. Repeated validation now checks the current build, loader and mounted save including settings. Both planning and delivery got more expensive on the mixed workload. The exact contribution of individual guards, allocation, host calls and collection is unresolved. Smaller event dispatch medians do not offset the total. Profile these costs independently on approved hardware. Keep all ownership and freshness checks in place.

## Short log and cancellations

The [unchanged worker driver](../tests/alpha_bench.lua) uses 100 fresh starts, a longer three-row session, 100 bursts of 102 events, 500 progress batches in total, 100 targeted invalidations, readiness and cancellation. The [37A reference](phase37A-performance.md) had 419 over target in 4,345 callbacks. The original Phase 34 had no such worker. The [37 switch workload](phases/37.md#switch-trials) used a dry-run sink with 400 cancellations. Speed remains disabled.

| Run and TOC | First result p50 / p95 / max | Callback p50 / p95 / max | CPU sum | >0.75 / total | >8 |
|---|---:|---:|---:|---:|---:|
| 1 standard | 1.910 / 3.180 / 3.421 | 0.251 / 0.775 / 2.424 | 601.154 | 120 / 2,137 | 0 |
| 1 Camelot | 2.699 / 5.512 / 8.959 | 0.256 / 1.568 / 4.809 | 891.120 | 296 / 2,178 | 0 |
| 2 standard | 2.869 / 5.314 / 16.827 | 0.254 / 1.749 / 13.932 | 932.764 | 312 / 2,176 | 1 |
| 2 Camelot | 3.026 / 5.700 / 22.917 | 0.259 / 1.713 / 8.315 | 999.535 | 349 / 2,202 | 1 |

Both serious spikes occurred in delivery. Initial indexing reached 3.601 ms. First result took a median three callbacks and at most seven. The narrower internal scheduler counted 115 / 288 and 302 / 341 overruns. Complete callback counts use the driver counter. The TSV also shows counts calculated from printed samples. Samples use three decimals for this suite and six for the paired workload.

Forced interruption trials recorded 200 cancellations per manifest per run with no stale publication. Synthetic cancellation clocks are excluded from timings. Across 62 post-collection samples per session the largest increase was 42.070 KiB. Standard and Camelot started at 895.624 KiB in run 1 and ended at 904.731 KiB after Stop. The largest sampled heap in run 2 was 938.145 KiB. These totals include the harness and exclude transient peaks.

## Existing regression workloads

[Run 1](phase37B-regression.tsv) recorded 36,245 samples, 44 passes, 12 reviews and six report-only metrics. [Run 2](phase37B-regression-repeat.tsv) recorded 35,787 samples, 48 passes, eight reviews and six report-only metrics. Both passed every hard rule. The tables retain the original review criteria. The additional counts below use raw samples and the stricter 0.75 ms target.

| Local replan slice | Standard p50 / p95 / max | Camelot p50 / p95 / max | >0.75 / total |
|---|---:|---:|---:|
| [Phase 34](phase37A-performance.md#existing-workload) | 0.735 / 2.183 / 5.308 | 0.753 / 2.364 / 37.420 | 1,131 / 2,283 |
| Phase 37A | 0.719 / 2.487 / 82.848 | 0.714 / 2.106 / 5.222 | 984 / 2,138 |
| Phase 37B run 1 | 0.762 / 1.478 / 5.942 | 0.762 / 1.588 / 6.151 | 1,541 / 2,718 |
| Phase 37B run 2 | 0.757 / 0.956 / 3.192 | 0.759 / 0.982 / 9.172 | 1,415 / 2,599 |

One local slice exceeded 8 ms in the repeat. Across the two lookup workloads, two dashboard scans, materials and local slices together, 11 callbacks exceeded 8 ms in run 1 and five in run 2. The largest were dashboard scans of **41.923** and **23.867** ms. The earlier 82.848 ms local outlier remains unexplained. Idle samples were zero. Ranking peak stayed at 14,475.415 KiB and maximum long-session growth at 160.010 KiB. The separate report-only full rebuild took up to 1,839.263 ms. Keep that workload out of interactive event handlers. Recheck all outliers and visible frame effects before 37C and again at 55–56.

## Reproduction

From the checkout with the [phase inputs](phases/37B.md#reproduction), run these commands under Bash. Repeat with `candidate parent` and `camelot standard` to reverse test order. Use a fresh directory per run. Timings vary. Compare counts, hashes, idle invariants and raw tails before interpreting deltas.

```bash
set -eo pipefail
out=$(mktemp -d)
mkdir "$out/parent"
git archive aa122f6098f8bc0bf55a6b47d2b0e7df976868e6 | tar -xf - -C "$out/parent"
(cd "$out/parent" && python3 -B tools/addon.py build)
python3 -B tools/addon.py build
unzip -q "$out/parent/dist/PolestarCompanion.zip" -d "$out/before"
unzip -q dist/PolestarCompanion.zip -d "$out/after"
for pass in 1 2 3; do
  for phase in parent candidate; do
    folder=before
    if test "$phase" = candidate; then folder=after; fi
    lua5.1 tests/gate_profile.lua "$out/$folder/PolestarCompanion" "$phase" > "$out/$phase-$pass.tsv"
  done
done
for m in standard camelot; do
  lua5.1 tests/alpha_bench.lua "$out/after/PolestarCompanion" "$m" > "$out/$m.tsv"
done
python3 -B tests/profile_gate.py "$out" > "$out/worker-summary.tsv"
python3 -B tests/verify_performance.py ../scratch generated/phase05 --out "$out/legacy"
sha256sum "$out/legacy/samples.tsv"
```

The two regression input sample hashes were `6d54993487420817dbf2a5180ae5a65cb4a5638056a59cbbb59b8ad5889e1fa8` and `72729dfcf1ffff35fe77f916bcd2d297b8dc8186878acb2c98dcd5e0635ba330`. Only simulated numeric samples were retained.
