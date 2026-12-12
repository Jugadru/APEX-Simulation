# APEX CPU profiling 047 — phase 6.1, Linux perf stat

Checkpoint: PR #274, commit 894475a5db99919a5fab7cb582746e17ef937b39; CI 48347406112 exact merge, FAST 60, performance 289, six applicable workflows passed. Prior operator physical receipt validation returned dbc0bc4b3b850bcf2095195f2c474bff58f8dbd0cfa596c21744c22c327dd214, 640 ticks, 24 cars, 11 invariants, snapshot 66, 523 held draws in 25.024866 s. Five RDCs; selected frame 756 SHA fe0a9efdedbf6467ff88571a28ad23ff55761e3dd2b69b08fb16b4a5a36930d2, 3405 draw actions, 3186 single-instance, 219 multi-instance, 7786 instances, 3351 indexed draws, 3311760 submitted indices, 247802 nonindexed submitted vertices. Operator report, no direct independent artifact verification; association to hold remains inconclusive. No gain claim from 8310 vs 3405 different frames.

## Objective

Reuse the canonical fixed 640-tick renderer trace, not a new sporting fixture. One process-wide perf stat observation with exact source and executable, isolated user paths, import excluded, no RenderDoc hold or external overlay. This is diagnostic only. 0.2 s per tick at 32x requires 160 ticks/s, 6.25 ms/tick before other costs. Prior 16.82 ms mean requires approximately 62.84% reduction in simulation-only time.

## Gates

User explicitly confirms idle hardware and runs manually; never sudo, no sysctl changes, no system-wide collection or package installation. Existing perf must match kernel and permit workload profiling. Probe same event set on a small Python workload before launching game. Record task-clock, context switches, CPU migrations, page faults, grouped user-space cycles/instructions/branches/branch misses. Reject unsupported, missing, duplicate, malformed, nonpositive mandatory or <95% running counters; no zero substitution. Preserve raw CSV and logs. Verify known Godot hash, exact source, generated UID set, 640 hashes, canonical prefix, trace and final hashes, viewport, 24 cars, positive draw rows and ordered clock markers. Output must be unused outside checkout. Profile full child process, not just simulation, no per-phase attribution or A/B speedup. Cache events deferred to a separate probe to avoid PMU multiplexing.

## Next steps

1. Real perf capability probe on Linux Mint reference host without changing privileges.
2. Exact candidate CI and one authorized physical perf stat run; preserve raw evidence.
3. Separate bounded perf record cohort, sampling rate and call-chain mode chosen from host capability. Inspect symbol coverage, report unresolved symbols explicitly. No flamegraph or function claims without data.
4. Tracy requires an independently pinned Godot source/Tracy version and instrumented build with debug symbols. Official Godot 4.7.2 remains unchanged; validate canonical hashes before comparing. No Tracy installation or build on personal hardware without separate authorization.
5. Use existing GDScript sections for function-level cost; only then evaluate C++ or deterministic parallelism.

References: https://manpages.ubuntu.com/manpages/noble/man1/perf-stat.1.html ; https://manpages.ubuntu.com/manpages/noble/man1/perf-record.1.html ; https://docs.godotengine.org/en/latest/engine_details/development/profiling/tracy.html .

Status: implementation candidate, CI and hardware NOT_RUN at authoring; no merge/release or production behavior change.


## Operator probe — 2026-12-09
Operator supplied Linux Mint / i5-7500 (4 cores, 4 threads), kernel 7.3.3-1-liquorix-amd64, perf 7.3.3-lqx1, perf_event_paranoid=2. Small Python workload: all 8 events at 100.00% coverage, task clock 48.56 ms, cycles 158606452, instructions 423344362, branches 78029092, misses 360212, faults 873, switches and migrations zero. IPC 2.66914969, branch miss fraction 0.00461638. This is operator-supplied capability evidence, not APEX performance or independently observed PMU collection. Perf automatically labelled software events :u; accept only those four exact aliases and retain raw labels. Duplicate aliases, hardware scope changes, unsupported values and coverage below 95% remain rejected. No package installation or permission change needed based on this probe. The exact reported rows are a regression fixture.
