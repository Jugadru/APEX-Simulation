# Racecraft 39R.0 — recovery and ownership ledger
Date: 2026-12-07. Research only; no sporting activation, merge or Stage40 authorization.

## Immutable checkpoints
- PR #213 original head d8752f57dbbb554bd46ee1172d32c55f42fa8da4; archive/pr213-complete-history and archive/circuit-geometry-039a524-pr213 preserve the exact head and all 49 commits. Original PR stays draft.
- Stage38 baseline 32df333560a1e50e0b6b5b6a2b7bb0713ef6729b (tree 64b688503e7829b906fcb6359ea4b2589a2093e2). Stage30–38 modules and prior tests unchanged.
- Stage39 full closure checkpoint 8b2fa6995da139b88acf853d902dd16d571874c3 (tree 80c0a01b653baa99ad860d5be3397f672b615aa7), branch research/racecraft-039-integration-gates. Includes passive metric shadow adapter, integrated tests, closure audit, geometry/footprint prerequisites and seam regression. This branch is an integration reference, not the main Racecraft development branch.
- Circuit Geometry PR #235, feat/circuit-geometry-039a53 (observed 87188d2364acfbed0997bf1bc1de23376a20394b): independent lab geometry/footprint and cartography; exact original geometry modules, tests and acquisition blobs compared. Its scoped CI does not replace mixed closure.
- Research & Reliability PR #236, research/dcr-01-2-ci-reliability (observed 9e5221a697c069bacdb9d09b1c020f49c05fd0ae): documentary checkpoint, premerge identity diagnosis and Python/CI experiments. No guard relaxation. Original embedded DCR workflow remains in archived head; further validation belongs to #236.

## Recovery change
Only production-independent test strengthening and this ledger: exact tests/natural_overtaking_038_test.gd blob 339c69ed76f5b2d9849a9fe89ffcd5b0e650dd30 from the original PR head. Pins all nine observer counters per scenario, in addition to existing historical hashes, without changing observer behavior or loosening tests. The later periodic_station seam fix and its original regression remain together in the geometry/closure branches; do not duplicate or silently drop that safety gate. Stage39-specific modules/tests and full original mixed workflow preserved in their own branches, not deleted. No race_engine.gd, pilot logic, physical coefficients, season, replay or save changes relative to stage38.

## Evidence and acceptance
Stage38 native run 47114167292: four dry 24-car races, seed42, ITA/JPN x 047/048, 101660 ticks, 5010 observed episodes, 229 longitudinal witnesses; four historical hashes match. Core2 47114166039 PASS and metric 47114165961 PASS on that historical head. Witnesses do not prove metric body clearance or new planner effectiveness.
Stage39 closure 47439198004: 12 negative controls PASS; research PASS, sporting BLOCKED, 20 circuits, 200 blocker instances, 11 categories, Stage40 unauthorized. Full mixed archive remains required for integration.
Original head Core2 47697345055 failed premerge ordered-parent identity, before Godot. Main observed at 2e13042ab5a42d9918761d674339ec06f1e027cd; two staff commits since original base, disjoint from the Stage38 changed paths. No force-push or merge.
Fresh PR CI is mandatory at its actual head/base; historical success cannot approve a new SHA. Local native tests NOT_RUN. Any skipped, pending or failed required gate blocks promotion. Preserve existing thresholds and exact counters. Do not merge or activate the planner.

## Next eligible work (not started)
39R.1 deterministic session identity and episode memory, isolated observation only, with stale/cross-session/duplicate/reset/replay cases; after recovery CI is reviewed. Racecraft owns decisions, multi-agent predictions and candidate intent; Circuit Geometry owns metric pose, legal boundaries, topology, calibrated footprints and continuous safety; Reliability owns CI/runtime. No physical override and no Stage40.
