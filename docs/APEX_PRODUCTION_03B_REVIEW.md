# Production 03B — review-only handoff

Source: Asset Factory PR #30 at 20d452a3e4a4620c77153872848954041f18d4b1. Native run 47890157754: 3/3 jobs PASS. Contracts 47890157749: 255 tests PASS. Nine GLB hashes, byte counts, component/material inventories, per-corner pivot/radius and 33 LOD distance observations are frozen verbatim from the native receipts in qa/production_03b/review-lock.json. No asset or publication approval. Seven historical workflows skipped. PR #29 stays separate.

The retained Actions artifacts contain receipts, baking PNGs and logs, not the nine final GLBs. To produce a local review set, use a verified checkout of the exact factory SHA, pinned Blender/Godot archives and a fresh disposable workspace per family:

```sh
python3 -I tools/asset_factory/legacy_connected_atlas.py --intelligent-projection --current-bake-all --current-detail-transfer --production-review --family 2012 --candidate-sha 20d452a3e4a4620c77153872848954041f18d4b1 --blender /verified/blender --godot /verified/godot --workspace /new/workspace/2012
```

Repeat for gt/endurance with distinct workspaces. From the game checkout run `python3 qa/production_03b/verify_review.py 2012 /new/workspace/2012` (or each other family). Require exact hashes; if regeneration differs, investigate and obtain new native evidence and human approval; never edit the lock to fit. Review actual GLBs and visual captures privately; no binaries are committed. Record origin/rights and explicit human approval tied to all nine hashes before staging in an isolated local preview directory. Current visual acceptance NOT_RUN.

The independent three-LOD adapter consumes explicitly supplied PackedScenes and receipt corner data, with 25/70m thresholds and 3m hysteresis. It preserves separate wheel spin, steering, calipers, suspension and pit-service visibility. A 24-car synthetic headless fixture exercises motion and LOD state using receipt pivots/radii, not actual GLBs. It neither loads assets automatically nor registers a track selector. No racing physics, save/replay, existing Next-Gen models or default presentation modified. DRS articulation and livery parity NOT_RUN/unsupported in this preview; do not enable 2012 production until qualified. No claim about GPU or real race visuals.

FAST uses the existing workflow and a new additive targeted fixture registration. Local preflight BLOCKED (subprocess timeout); GitHub result not yet available at commit. Actual asset motion, game visual regression and promotion remain BLOCKED pending approval and availability of exact GLBs.
