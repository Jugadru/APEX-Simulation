# Native strategy A/B 047 — experimental, not released

Parent PR #227 b8e596e2761a52cb8019cea665bfef91f7bb57e5, FAST 47574845718 PASS (259 checks). Retention stable trace 944/944 new states, scan pressure 7552/5664, phase change 4720/3776. Dry Monza kernel: 640 hashes per mode equal; original 11462 vs compact/adaptive 6248 states, no eviction. No real-race retention gain established.

This new harness is derived from the repository's versioned sporting_geometry_catalog_047_test.gd fixture, not the earlier external frame-spike shell script (not available here). It drives the actual main scene at requested 32x, stock Ferrari, seed 660, Monza 53-lap track, canonical 047 geometry and segmented checkpoint storage, two order_pit commands at tick 3. It checks the pinned official 144-hash prefix, exact A/B hashes, presentation handoff, process RSS/HWM, raw render intervals and optional per-draw inclusive scope snapshots for ticks 400–530. It never changes the scheduler. A natural frame may cross tick 640; report the actual endpoint and mark exact_endpoint false; do not compare elapsed or frame statistics as an exact 640-tick pair in that case. No full-race claim.

Mandatory existing FAST performance suite adds headless 144-tick smoke for control/adaptive on the actual UI fixture. Physical mode is separate, explicit idle approval only; never dispatched by CI or a personal runner automatically. Require Godot 4.7.2, GTX 1650 Forward+, 1920x1080, isolated disposable checkout and XDG data/config/cache, no existing output. Verify the executable hash, exact candidate commit and clean worktree independently before running. Use separate processes with identical options. Variant control = all four optimization flags off; compact = prefix/cross-lap/compact on, retention off; adaptive = all on. Keep profiler off for primary timing; repeat with profiler on for attribution, never mix profiler settings. Alternate execution order, at least three pairs per comparison on idle hardware. Require identical initial/command and every sporting hash, exact endpoints, zero sync mismatches, identical renderer/adapter/viewports and valid frame/RSS samples before claiming comparable. Report median, P95/P99/max, elapsed, FPS, frame coverage, spike scopes and RSS/HWM separately; CPU scopes overlap. GPU independent telemetry, historical comparison, full race and cross-host parity remain separate gates.

Example only, do not run without explicit idle approval and isolated data directories:
```bash
APEX_STRATEGY_BENCH_APPROVED=1 APEX_STRATEGY_BENCH_VARIANT=control APEX_STRATEGY_BENCH_PROFILE=0 APEX_STRATEGY_BENCH_OUTPUT=user://strategy_047_control_01.json godot --path . --rendering-method forward_plus --rendering-driver vulkan --audio-driver Dummy --disable-vsync --fullscreen --resolution 1920x1080 --script res://tests/strategy_native_benchmark_047.gd
```
New physical harness and CI smoke not yet executed. No default activation, release, merge or main change.

## Receipt comparison (experimental)

PR #228 FAST 47582685599 PASS, 266 checks, control and adaptive each matched all 144 official hashes on the actual headless UI fixture. No physical runs. Use `python3 tools/compare_strategy_native_047.py --pair control1.json adaptive1.json --pair control2.json adaptive2.json --pair control3.json adaptive3.json` with chronological, alternating execution order and independent processes. Separate profiler settings. Comparator requires exact 640 endpoints, pinned official prefix and all hashes, identity, valid synchronized frame and RSS/HWM coverage, and at least 95% draw interval wall coverage (new diagnostic floor, not a release threshold). Percentiles use nearest rank; FPS is interval count divided by interval duration. Results are receipt consistency only, not independent verification of host, source commit, binary hash, GPU/VRAM or idle approval. Keep raw receipts and independent provenance; no automatic release acceptance. Missing exact tick scope is null, never interpolated. Synthetic unit tests do not count as physical evidence.

## Operator-only runner (experimental)

PR #229 corrective commit 00bc70a13390cfb44ad85f8e1637cbb84c68eb52 FAST 47589182687 PASS: six analyzer unit tests, 266 Godot checks and both official 144-hash smoke observations. The new runner `tools/run_strategy_native_047.py` requires an explicit idle confirmation, exact independently approved source commit and executable SHA256 (not the download archive). It never dispatches a remote runner, downloads software, deletes receipts, or retries failed measurements. It uses a clean disposable checkout, output outside checkout, fresh XDG data/config/cache/state per process, native import outside the measured window, timeouts, logs, receipt hashes and comparison. Each invocation compares one variant pair at one profiler setting. Run control/compact before compact/adaptive; keep the profiler-on attribution separate. A receipt rejection (including natural endpoint overshoot) stops the batch and preserves evidence. The local operator must separately verify the actual hardware/driver and idle state. Synthetic runner tests are not a physical execution. Do not run before this candidate's CI is approved and operator explicitly confirms availability.

## Physical control BLOCKED — timing boundary accounting, schema 2

Operator-provided first control run on GTX 1650, exact 640 ticks, zero handoff mismatches, 587 draw-to-draw intervals totaling 18,521,440 us, race window 22,826,038 us, coverage 81.1417206963381%, unallocated boundary time 4,304,598 us, first tick 1 and last tick 640. Analyzer correctly refused the old receipt; no candidate observation and no speedup established. Old schema cannot distinguish startup from tail. Schema 2 records actual first and last post-draw timestamps relative to the existing race start; raw interval sum must exactly equal last minus first. The 95% floor applies to the explicitly measured start-to-last-draw coverage, not an inferred gap. Original draw-to-draw coverage remains reported. Time to first draw is included in primary latency (including max), with separate steady metrics and total-window FPS; any unobserved tail over 5% is still rejected. No warmup, scheduler edit, shortened race, retrospective approval of schema 1 or automatic retry. Synthetic tests use supplied aggregate values in alternative boundary scenarios; this is not a diagnosis of which boundary actually accounts for the gap. CI and physical revalidation pending. Preserve all prior receipts.

## Physical worktree BLOCKED — generated UID integrity

Operator's reused and fresh checkouts both reported worktree not clean; the fresh checkout had no status output before launch. Exact local changed paths and completed receipt count are not yet supplied. Source tree inspection confirms many tracked GDScripts lack tracked .gd.uid sidecars, including both new benchmark scripts; native editor import may generate these. The runner previously demanded a completely clean checkout after import too. Keep the strict clean initial check; only after successful import inspect NUL-delimited Git status, accept untracked .gd.uid sidecars with a matching tracked .gd, bounded valid UID text and no symlink, hash every allowed sidecar, reject all tracked changes and any other untracked path. Verify the exact sidecar set before subsequent imports/runs and after rendering; retain prior sidecar hashes, reject mutations. Save post-import and post-run status and UID hashes; do not add, delete, ignore or commit any sidecar. A real temporary Git checkout regression test exercises positive sidecar and negative source/unknown/malformed/mutated cases. No physical revalidation yet, no performance threshold or sporting change.

Operator follow-up confirms the fresh checkout generated only untracked `.gd.uid` sidecars in Git status; `results/01-control/data/APEX_0650_SOUL_STAFF/strategy_047_receipt.json` exists and blocked.json reports completed_receipts=1. Thus the schema-2 control passed the existing receipt validator before the second run's worktree guard, but no candidate comparison exists. CI 47703851256 stopped before contract tests: event base 0c282db61ce011596bde132d030dcaea9b89547a differed from actual synthetic merge parent 2e13042ab5a42d9918761d674339ec06f1e027cd (head 1e1cc29fc26ae683c935c73f9da4e384a752e954). No guard weakening; refresh CI via this evidence-only commit. Physical candidate code remains unchanged; do not mix earlier receipts into a new paired batch. No physical rerun until CI passes.

## Early Frame & Pipeline Diagnostics 1.0 — experimental schema 3

Operator's three completed schema-2 batches at f13b6fca035c747976cd40e9cf2f6f1c93545b10 report 18 comparable runs (11,520 hash entries; no reported sporting divergence). Unprofiled control/compact P99 steady 68.300/48.853 ms; compact/adaptive 54.464/64.612 ms (adaptive not selected); profiled control/compact 89.165/46.355 ms. Largest interval in every profiled run at tick 3–5, 127.986–134.898 ms; also compact tick 136/139 hitches. Prior receipt window 400–530 cannot attribute these. No independent raw receipt inspection or full-distance proof. No change in default flags.

Schema 3 retains all existing sporting and timing gates; schema 2 remains readable for historical analysis, mixed schemas rejected, new runner demands 3. In explicit profile mode capture first post-draw scope, intervals at ticks 0–160 and 400–530, and every interval >=100 ms anywhere. Sample five Godot Performance.PIPELINE_COMPILATIONS_* monitors (canvas, mesh, surface, draw, specialization) before activation and at every post-draw, ordered exactly with first draw and frame rows. Validate shape, integer values and alignment; report top five slow frames, corresponding scopes where captured, counter differences and steady hitch counts/total durations at >=33.334, >=50 and >=100 ms. A decreasing counter produces null for that delta. Counts may be delayed; no causal or GPU-duration claim. First draw remains after fixture setup and not whole process startup; the original timed interval, scheduler, rendering quality and commands are unchanged. Sampling itself may perturb timings; never combine profile-on with unprofiled batches. Fresh XDG directories do not attest every driver cache. See https://docs.godotengine.org/en/latest/classes/class_performance.html and https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html. No external package added; MangoHud separate next phase after these diagnostics and license/compatibility review. Synthetic parser and headless smoke tests are not physical GPU evidence. Physical phase pending CI and explicit idle hardware confirmation; no release.

## MangoHud external sampled telemetry 1.0 (experimental)

Operator supplied successful Vulkan vkcube preflight on Mint 22.3, GTX 1650 4096 MiB, driver 595.99.02, package 0.6.9.1-2build1. Raw CSV 51 lines (3 header rows, 48 samples), summary 2 lines, mean FPS 58.9, GPU 8.4%; not APEX performance. Upstream v0.6.9-1 src/logging.cpp confirms progressive flush and elapsed nanoseconds; package patch equivalence not independently audited. Optional --mangohud wraps only rendered benchmark, not editor import, strips inherited MangoHud overrides, uses fixed package/launcher identity and per-run temporary output, no uploads, 100 ms polling, no fixed cutoff. Retain raw CSV and SHA256; require one detailed CSV, exact headers, >=50 samples, >=4 s span, finite nonnegative numeric values, plausible utilization, increasing elapsed, GTX 1650 metadata and consistent environment. No direct tick-clock alignment or per-frame external percentile, zero sensor values can mean unsupported. Separate overlay-enabled cohort; keep native receipt sporting/time requirements unchanged. Synthetic parser tests do not validate actual capture; CI and physical APEX integration pending. No game changes.

## Replay Renderer fixed-tick separation 1.0 (experimental)

Physical MangoHud batch at 9daae6b: 3 pairs, 3840 hash entries, zero reported sporting divergences; steady P99 65.705 -> 48.634 ms (-25.98%), elapsed 21936.519 -> 21769.186 ms, steady max 122.329 -> 129.446 ms. 2493 sampled external rows; spans 40.14–42.65 s vs race windows 21–22 s, GPU maximum sampled 40–54%, VRAM up to 1.2373 reported units, CPU max 96.21%, GPU 44 C, CPU 71 C. External frametime up to 8226740 ms is inconsistent with process window; no clock alignment, GPU duration or race-specific saturation claim. Native hashes remain valid independently. Retain raw values as reported; no cleaning to force acceptance.

Fixed-tick renderer fixture shares native stock setup. Generate canonical 144 (headless smoke) or 640 (physical) sporting ticks via the existing step_tick, record detached presentation arrays at phase 1.0, fixed motion delta 1/30, record simulation tick time separately from capture. Playback feeds only world_view.set_race_cars, no live scheduler, seek or tick; check exact official prefix, canonical geometry, command consumption, 24 IDs, unchanged sporting hash/history/trace, draw coverage when physical. Record timings separately, trace SHA/payload size, model counts and pose digest. Headless does not measure graphics. Physical mode requires explicit approval, exact Godot/GTX1650/Forward+ and 1920x1080, unused user:// output, bounded externally by operator timeout. Same-process setup and recording may warm caches, static HUD/camera and fixed tick sequence differ from full game; not a like-for-like FPS A/B or independent cold start. Existing live benchmark unchanged except shared setup extraction. New smoke attached to existing performance suite, no new workflow. No default game code change, no release. Local container preflight unavailable; CI and physical run pending.

## NVIDIA-SMI phase telemetry 1.0 (experimental)

Physical renderer 2151b79: 640 draws, canonical 144-prefix, final sporting SHA 32e9d672a6cdc13aadd4f0f117180be7a605fc8da9dd92651b82ff55945b8c6d, trace SHA b0892f5a69e32152754db221a80a6e9d59f96210778e07c74ba786c35d0f7d51. Simulation sum 10764.034 ms, capture elapsed 11392.353 ms, renderer elapsed 11439.871 ms; draws 1 and 21 1629.173 and 2415.583 ms, first world update 1057.317 ms. Draws 28–640 selected exploratorily, P99 18.398 ms, 613 draws in 6264.297 ms. Not live FPS. Preserve exact physical trace and final sporting hash for the next same-fixture observation.

Renderer receipt schema 2 adds eight phase markers, /proc/uptime in centiseconds and local monotonic microseconds; no production changes. Optional separate Python operator runner uses /usr/bin/nvidia-smi read-only CSV queries, 500 ms target, raw rows and boot-time query brackets, 20 ms conservative boundary guard, an extra 1 s guard for backwards-looking utilization (NVIDIA documentation https://docs.nvidia.com/deploy/nvidia-smi/index.html). Verify source/binary, isolated XDG, import, generated UIDs, exact physical receipt, GPU UUID and 4096 MiB capacity. Unsupported optional sensors null, short phases marked insufficient, capture and steady require >=3 contained queries. No per-frame GPU attribution, no power inference from unsupported sensor, no comparable performance claim from instrumented cohort. Synthetic test coverage; local container unavailable; physical telemetry pending. No changes to game runtime.

## RenderDoc held-frame inspection 1.0 (experimental)

NVIDIA physical phase report at 3e9ea2f passed with exact reference trace; 117 queries, 98 assigned, steady GPU median/max 68/85%, VRAM 1170/4096 MiB, max phase GPU temperature 51 C, power unavailable. Initial playback phase utilization 6.5% median (4 samples); no causal GPU attribution. Raw telemetry remains on operator machine.

RenderDoc inspection-only entry point accepts one fixed snapshot (1,21,66,285,446), requires explicit operator approval, holds the world state for 25 seconds, emits a marker, checks pose digest and frozen sporting history. Capture via RenderDoc F12 while held; subsequent frame, NOT original stall. Separate receipt mode renderdoc_inspection deliberately rejected by physical performance validators. Operator capture association is not cryptographically proven. No auto-install, injection into already-running processes, asset changes, or native extension. Python analyzer uses RenderDoc replay API (upstream v1.31 example https://raw.githubusercontent.com/baldurk/renderdoc/v1.31/docs/python_api/examples/renderdoc_intro.py), validates receipt and exact physical trace, requires Vulkan, hashes capture before/after, traverses action hierarchy, counts draw/dispatch/copy/clear/resolve/present actions with marker ancestry. Bounds capture size and action tree; operator runs with external timeout and local replay approval. No GPU times or claim of redundant draws; actual capture/replay and package compatibility pending. Synthetic action tree coverage in existing Python suite. Local preflight not run. Preserve mechanical/artistic model requirements, no promotion based on polygon or draw counts alone.

### RenderDoc first APEX capture and diagnostic revision

Operator log for 3a5cb12: official Godot binary SHA verified, Vulkan 1.4.0 exposed under RenderDoc 1.47, GTX 1650 Forward+, snapshot 66 with 2620 viewport draw calls and exact physical trace SHA. Capture apex66_frame443.rdc reported 300 MB, SHA256 32b4a0876884b72868ca6ed5fe8ba86f773474bd61ed5ae9c79e2b9468a504c7. HOLD emitted, then BLOCKED inspection state changed. No final receipt. Preserve capture only as exploratory; root cause unresolved because original compound condition did not report the failed member. RenderDoc launcher returning normally is not a success gate. No evidence of sporting mutation specifically. Vkcube capture loaded and integrated Python 3.8.20 replay probe returned Vulkan and four root actions. External module not installed.

Diagnostic revision: same 25s hold, exact 1920x1080 root gate, explicit eleven-field observed state/invariant classifier before hold, each process frame and post-draw. Require positive held draws, occupation digest unchanged, original full sporting/trace gates unchanged; expose violations and actual state in failure log before cleanup. Record successful before/after state, elapsed and held-draw count; strict analyzer refuses earlier missing hold evidence. No relaxation, no causal fix claimed. Synthetic classifier tests cover individual field mutations and missing field. No production code changes. Physical retest only after CI and explicit idle approval. Existing capture may be inspected in qrenderdoc as unqualified exploratory evidence, never promoted into a validated receipt.

### First APEX Vulkan replay action histogram (exploratory)

Operator-provided integrated Python RenderDoc 1.47 replay report, capture apex66_frame443.rdc, source 3a5cb12, previously reported SHA256 32b4a0876884b72868ca6ed5fe8ba86f773474bd61ed5ae9c79e2b9468a504c7. Capture loaded with no problems detected; original hold failed, no valid receipt or exact snapshot attestation. Do not treat as certified capture. Raw reported aggregate:

```json
{
  "status": "EXPLORATORY_CAPTURE",
  "api": "GraphicsAPI.Vulkan",
  "total_actions": 8396,
  "counts": {
    "Copy": 20,
    "Clear": 5,
    "Drawcall": 8310,
    "Dispatch": 20,
    "Resolve": 2,
    "Present": 1
  },
  "draw_groups": [
    [
      "Depth-only Pass #1",
      2786
    ],
    [
      "Colour Pass #2 (1-2 Targets)",
      2621
    ],
    [
      "Colour Pass #1 (1 Targets + Depth)",
      2600
    ],
    [
      "Colour Pass #4 (1 Targets)",
      301
    ],
    [
      "Colour Pass #3 (1 Targets)",
      1
    ],
    [
      "Colour Pass #5 (1 Targets)",
      1
    ]
  ],
  "draw_types": [
    [
      "vkCmdDrawIndexed()",
      8256
    ],
    [
      "vkCmdDraw()",
      54
    ]
  ]
}
```

Top three pass groups sum to 8007/8310 draws (96.35%); indexed draws 8256/8310 (99.35%). Group sums and type sums match total. Godot viewport count 2620 before hold is not the same scope as the full captured Vulkan frame. Depth-only pass purpose requires resource/pipeline evidence; counts do not measure GPU time or demonstrate redundancy. No visual simplification or performance improvement authorized by these counts. Next diagnostic: per-group instance counts and submitted index/vertex counts; distinguish repeated draw signatures from confirmed shared geometry/material. No need to recapture to obtain these exploratory statistics.

CI 48321745770 blocked at exact merge guard, before import or native tests: event expected base 8d85c47, checkout merged into 8ea70d9. Retain failure, synchronize current main non-destructively and revalidate without changing guard.
