# Phase 37A • Offline cost and robustness

**All existing hard regression checks passed. The worker exceeded its 0.75 ms target on 419 of 4,345 measured callbacks.** Live frame cost remains unverified. Keep live planning off. Results are Linux Lua 5.1 CPU measurements on synthetic clients. The worker test uses simulated readers, not a loaded game or a rendered host.

## Scoped worker

[Raw measurement code](../tests/alpha_bench.lua) uses `os.clock()` around each complete scheduler callback, including fresh action validation or delivery. Initial indexing sums planner construction and three `Refresh` calls. First result spans the Start click and all callbacks through activation, without waiting between simulated frames. Index time excludes quote acquisition and observation. The [full table](phase37A-performance.tsv) gives nearest ranks, callback counts and separate click costs. All times below are CPU ms in **p50 / p95 / max** order.

| Work | Standard | Camelot |
|---|---:|---:|
| Start through first result, 100 trials each | 1.892 / 4.832 / 7.687 | 1.729 / 4.883 / 6.129 |
| Initial three-row index | 0.164 / 0.957 / 2.707 | 0.165 / 0.923 / 2.110 |
| Callbacks per initial job | 3 / 4 / 6 | 3 / 4 / 5 |
| Planning and independent checks | 0.200 / 2.082 / 15.842 | 0.189 / 1.429 / 4.987 |
| Delivery including unchanged goals | 0.045 / 1.093 / 5.085 | 0.043 / 0.905 / 5.450 |
| All callbacks | 0.178 / 1.824 / 15.842 | 0.172 / 1.293 / 5.450 |
| Dispatch 102 events, 100 bursts each | 0.213 / 1.761 / 5.282 | 0.193 / 1.278 / 2.607 |

- Standard used 835.267 CPU ms across 2,184 callbacks. 232 exceeded 0.75 ms, including 46 deliveries. Camelot used 654.990 CPU ms across 2,161 callbacks. 187 exceeded 0.75 ms, including 46 deliveries. The scheduler's narrower clock recorded 226 and 179 respectively. Raw callback samples use three decimal places. Internal and complete callback counters use unrounded times.
- Early profiling found repeated independent inspection and host checks even for unchanged counters. A standard development run recorded 675 complete callbacks over target in 1,544. Splitting validation from planning and delivery, checking pack readiness at reader boundaries and avoiding unchanged submissions reduced that to 166 in 2,163 on the next exploratory pass. The table records the separate final run, including its higher counts. There is still no hard bound on an individual client, host, validation or collection cost.
- Each long session retains **one three-row planner**. Initial pickup and acceptance refresh all three rows twice. The next 500 progress batches include 100 bursts of 102 signals. No additional ranking, refresh or replacement is permitted during this phase. Each of 100 subsequent 783 invalidations refreshes one dependent row. A final ready signal refreshes one more. The session ends at 107 cumulative row refreshes, two replacements and one selection. These rows include one unresolved and one out-of-zone case.
- Across both manifests, 400 forced interruptions after a single step produced no stale publication. Old callbacks after supersession and Stop could neither advance slices nor register, replace or select a guide. Synthetic timing for those interruptions is excluded. No armed update, extra slice or additional quest flag read appeared across 600 idle opportunities per manifest.
- Lua heap after collection, including harness and addon, started at 886.406 / 886.359 KiB, peaked at 929.289 / 929.242 KiB and fell to 894.123 / 895.467 KiB after Stop (standard / Camelot). The peak increase was 42.883 KiB each. The 62 samples per session were taken after acceptance, every tenth progress or invalidation job and after readiness, outside timing. No transient allocation or actual game memory claim.

## Existing workload

The [unchanged regression runner](../tests/verify_performance.py) measured 36,615 samples in three rounds. [All 62 outcomes](phase37A-regression.tsv) include 43 passes, 13 review flags, six report-only metrics and zero hard failures. All 21 [golden decisions](../tests/fixtures/completionist.tsv) matched on both manifests. The [earlier measurements](phase37-performance.tsv) include both Phase 37 runs. Run 2 appears below. Run 1 had a Camelot login p95 failure at 1.232 ms.

| Local replan slice, same regression workload | Standard p50 / p95 / max | Camelot p50 / p95 / max | Above 0.75 ms | Peak ranking KiB |
|---|---:|---:|---:|---:|
| Phase 34 | 0.735 / 2.183 / 5.308 | 0.753 / 2.364 / 37.420 | 1,131 / 2,283 | 14,473.413 |
| Phase 37 run 2 | 0.787 / 3.982 / 62.523 | 0.756 / 3.205 / 7.322 | 1,519 / 2,658 | 14,474.946 |
| Phase 37A | 0.719 / 2.487 / 82.848 | 0.714 / 2.106 / 5.222 | 984 / 2,138 | 14,475.415 |

Phase 37A login p95 was 0.168 / 0.059 ms and maximum 1.885 / 1.916 ms. The two idle measurements were zero. Long-session growth reached 160.010 KiB on both manifests. **The 82.848 ms standard slice is a regression in the observed maximum.** Its cause is unresolved. A local job reached 100.223 ms at a modeled 60 FPS. Investigate long individual callbacks, rendering, loaded private readers, initial activation and collection behavior on a supported test client. No thresholds changed.

Phase 34 had no worker session. The [Phase 37 switch test](phases/37.md#switch-trials) had 400 cancellations, 23 internal overruns across 415 dry-run callbacks, a peak sampled heap of 787.50 KiB and no idle work. It did not perform native delivery. The earlier switch experiment and new scoped worker are distinct workloads.

## Reproduction

Run after the [packaged checks](phases/37A.md#reproduction). Use a new directory each time.

```sh
bench=$(mktemp -d)
unzip -q dist/PolestarCompanion.zip -d "$bench"
for m in standard camelot; do
  lua5.1 tests/alpha_bench.lua "$bench/PolestarCompanion" "$m" > "$bench/$m.tsv"
done
python3 -B tests/profile_alpha.py "$bench"
python3 -B tests/verify_performance.py ../scratch generated/phase05 --out "$bench/legacy"
sha256sum "$bench"/{standard,camelot}.tsv "$bench/legacy/samples.tsv"
```

The measured worker streams had SHA-256 `4c3eb8ac46068ab130fde2244d06bf38eeb5d497249d8f4461609d6068c1eb00` and `7018a8d65e59b04a4b7134cc61bfc3a5ad71e81ab11a3d706cfc25a621bdbe33` respectively. The regression samples had SHA-256 `bf334c23ec5bb091b96259610b765adacd8c2de835fdc10bce75aed45bc6e588`. Times and sample hashes vary between runs.
