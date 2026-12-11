# E1.4.4 — Regime-Aware Robust Policy Selection (experimental, performance gate FAIL)

Base: PR #282, HEAD `c22defd4d93a211cc99edf31a439b9e1ed332945`, integrated candidate `2c3221c2a5b8bf5c401e7376e5f7d18ed01229a9`. Eight applicable automatic workflows PASS, 137 successful jobs, 22 branch/mode-specific jobs skipped; 141 artifacts present, not expired. Main CI artifact downloaded, SHA256 and CRC verified; all 93 receipt log hashes and markers checked. Other artifacts catalog-only. FAST_ONLY; no manual FULL run. E143 report: 411040 native assertions, 4128 trajectories, 123840 comparative intervals, 17664 stress intervals, zero failures; previous E143 Python reproduction retained unmodified. No merge.

## Architecture and protocol
- New selector is isolated; no existing controller, production driver memory, C2 auditor, veto, or historical fixture modified. Every original checkpoint file verified against its original manifest (101/101). Selector owns caller-supplied per-instance memory, updates it only after accepted physical execution, and resets only at a certified independent recovery. A separate physical gate still authorizes nothing sporting.
- Three objective policies from E143 on the **same refined common tube**: smooth_1 (0.1,0.05), smooth_4 (3,1), smooth_5 (6,2). Causal inputs: current observation and reference, cadence and wetness, past accepted regime and elapsed dwell. Risk (transition or delay >0.4 s) selects smooth_4 immediately; otherwise threshold hysteresis and quiet/dwell 0.8 s. No assumption that external switching obeys dwell. No plant-oracle data passed into selector. Fixed baselines legacy_fixed, legacy_guarded, smooth_1, smooth_4, smooth_5; raw vs hysteretic selector. No claim that this is security-hardened external memory validation or continuous adaptation.
- Protocol e144_protocol.json fixed before tests. Acceptance: hysteretic candidate no worse than smooth_4 on all three metrics in each confirmation regime, strict improvement at least once; zero assertion/oracle failures. Developer chose thresholds/acceptance as experimental design, not production requirement. Six new seeds, four regimes (dry, wet, per-step random switches, six-step block switches), two speeds, four reference profiles, 30 steps. Development and confirmation disjoint. No parameters tuned on confirmation. First confirmation attempt timed out before report; preserved log. Retried via two seed shards with exact same code except seed list; frozen original selector/fixture/protocol/oracle hashes retained. Derived combined report deduplicates the identical stress sequence; native assertion totals count real executed shards. A separate independent oracle reconstructs histories, inputs, policy and finite-grid objective and plant equations; reused E143 independent mathematical functions.

## Results
- Native: 3 completed runs x 41568 = 124704 checks, zero failures. 1344 distinct trajectories, 40320 comparative intervals, 384 distinct boundary stress intervals (1152 executions, three identical stress sequences). Python: 1025912 dev + 2026696 confirm + 102 additional certificate/coverage checks = 3052710; zero failures. 4 comparable C2 seams accepted, 40316 rejected (comparative intervals only). Existing strict C2 tolerance 1e-6. Recovery corner, understated sensor, unrecognized cadence, invalid memory, tampered selector, excess disturbance, uncertified wet switch: native negative controls. No sporting authorization.
- Common refined certificate: 12 wet-floor/cadence/gain combinations; independent max homogeneous gauge contraction factor 0.99906693711562; maximum normalized unit-radius successor bound including uncertainty 0.9999736389359346; minimum facet slack 0.00019999246468805623. Only conditional scalar bounded discrete-mode error dynamics; not full tracking asymptotic stability, real vehicle guarantee or exact arithmetic proof. Physical bounds and recursive backup are inherited/checked, not relaxed.
- Confirmation: raw 874 policy switches, hysteresis 282 (-67.73%). Relative to smooth_4, hysteresis dry MAE -2.4387%, jerk RMS +16.3316%, issued delta jerk RMS +30.4533%; wet MAE +0.05757%, jerk -0.38540%, delta -0.17376%; random switch MAE -0.06340%, jerk +0.86631%, delta +0.08690%; block MAE +0.03244%, jerk +0.93208%, delta +1.43983%. Performance gate FAIL; no universal dominance. Preserve both development and confirmation negative outcomes. No tuning after confirmation. Future experiment: compare causal predicted Pareto guard or continuous weight adaptation on new preregistered seeds; no E144 promotion.

## Reproduce
Run from isolated project root with Godot 4.7.2 and Python 3.13.5, NumPy 2.3.5, SciPy 1.17.0. Use a fresh output directory; do not overwrite original evidence. Example:
```
mkdir -p /tmp/e144_run
godot --headless --path . --script tests/regime_policy_e144_test.gd -- /tmp/e144_run/dev.json dev
godot --headless --path . --script tests/regime_policy_e144_confirm_a_test.gd -- /tmp/e144_run/confirm_a.json confirm
godot --headless --path . --script tests/regime_policy_e144_confirm_b_test.gd -- /tmp/e144_run/confirm_b.json confirm
python tools/research/merge_e144_confirmation.py /tmp/e144_run
python tools/research/verify_regime_policy_e144.py /tmp/e144_run/dev.json
python tools/research/verify_regime_policy_e144.py /tmp/e144_run/confirm.json
python tools/research/analyze_regime_certificate_e144.py /tmp/e144_run/dev.json /tmp/e144_run/confirm_a.json /tmp/e144_run/confirm_b.json
```
The fixture marker PASS refers to assertions, not behavioral acceptance; the Python report explicitly records `passes_performance_gate: false`. Local isolated experiment only, new full-repository preflight and E144 CI NOT_RUN; no remote E144 PR, merge, promotion, or stage 40.

## Background research
- Mayne et al., robust MPC with bounded disturbances, https://www.sciencedirect.com/science/article/pii/S0005109804002870
- Robust output feedback MPC, https://www.sciencedirect.com/science/article/pii/S0005109806001221
- Switch-robust control invariant sets, https://onlinelibrary.wiley.com/doi/full/10.1002/rnc.4509
- Switched MPC with dwell time, https://www.sciencedirect.com/science/article/pii/S000510981600011X
