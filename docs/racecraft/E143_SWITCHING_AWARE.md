# E1.4.3 — Switching-Aware Precision & Jerk Optimization

Local experimental checkpoint. Parent PR #280 HEAD `e0eedc26abc5e967b4ed8ddf774d745e34b59b8c`; 8/8 workflows, 141/141 jobs, 92 FAST fixtures, 141/141 artifacts verified. No parent modification, merge, promotion or stage 40.

## Certificate
Common scalar longitudinal error polygon, original gain families and disturbance bounds, physical constraints and safe nominal backup. Each discrete cadence/gain mode has support inclusion checked on all facets; propagated radius is bounded by support functions. Refined envelope: 124 halfspaces; area 18.0868347361 vs 19.6261402339 (−7.84%); robust jerk margin 0.8137500654 vs 0.9008701877 (−9.67%). Velocity/acceleration margins numerically unchanged. Inclusion in old envelope within numerical tolerance, not an exact floating-point proof of strict subset. Positive facet slack approximately 0.0002. First search of 12 alternatives failed joint acceptance, second search retained in evidence. Only dry/wet binary regimes and discrete 0.2/0.4/1.0 s cadences under declared bounded uncertainties; no guarantee for arbitrary continuous cadence or actual tire/vehicle dynamics.

## Controller
Factorial 2^3 radius/gain/forecast, same candidate grid and exogenous seeds; refined and transition-guarded variants. Finite grid, not global continuous optimization. Added objective lambda*(h*j^2+u2^2)+mu*((j-prev)^2+(u2-u)^2), where j is issued jerk and u2 nominal future jerk. Guarded forecast suppressed at switches or excessive observation delay. Identical targets deduplicated after initial timeout, without relaxing criteria. Original C2 auditor and 1e-6 tolerance preserved. No sporting authority or individual memory change.

## Reproduction
Godot 4.7.2 official, Python 3.13.5, NumPy 2.3.5, SciPy. From isolated project root:
```
godot --headless --path . --script tests/switching_tube_e143_test.gd
# Detailed reports, one per split (dev, validation, stress, confirm)
godot --headless --path . --script tests/switching_tube_e143_test.gd -- /tmp/dev.json dev
python tools/research/verify_switching_tube_e143.py /tmp/dev.json tools/research/e142_design.json tools/research/e143_design.json evidence/reproduction_280/e142.json
python tools/research/measure_switching_tube_e143.py evidence/e143/dev.json evidence/e143/validation.json evidence/e143/confirm.json
```
FAST: 411040 assertions, 4128 trajectories, 123840 comparative intervals, 17664 stress intervals, zero failures. Four Python reports sum to 6428076 checks (includes repeated certificate audits across splits). 24 mode/certificate combinations. Previous three native reports byte-identical; 3081713 prior native/Python checks. Full game checkout DNS unavailable; new integration CI NOT_RUN.

## Selection and negative results
Development seeds 313,617,911,1601; first validation 1201,2401,4099,8191; fresh confirmation 10007,20011,30011,40009. First choice smooth_5 (lambda=6,mu=2) selected on development MAE <=1.01*fixed, minimum jerk. First validation failed MAE cap (+2.13%) despite lower jerk. After failure, stricter development criterion MAE<=fixed and jerk<fixed selected smooth_4 (lambda=3,mu=1) before fresh confirmation; no tuning after confirmation. Fresh switched confirmation fixed/guarded/smooth_4 MAE 3.274399/3.196386/3.173300 m/s, actual jerk RMS 0.699781/0.768494/0.649426 m/s^3, issued delta jerk RMS 0.877416/0.998691/0.710126 m/s^3. Versus fixed: −3.09%, −7.20%, −19.07%. Not universal: dry MAE worse, wet jerk worse. Delta jerk is command difference, not time derivative. First holdout factorial effects (on minus off): radius MAE −0.08118, jerk +0.07999; gain −0.00713/+0.01121; forecast +0.01924/−0.02987. Synthetic experiment, no statistical significance or real vehicle claim.

Initial oracle 31 legacy grid disagreements: ULP-scale differences in reconstructed legacy bound. Corrected oracle to use exact separately verified E1.4.2 certificate bounds, no tolerance relaxed. Failed report preserved. C2 comparative: 10 compatible, 123830 rejected, no sporting authority. Initial timeout not a pass. Initial 1536 development rows identical after expansion; no claim of repeating every new detailed trace independently.

## Background
- Tube MPC: https://www.sciencedirect.com/science/article/pii/S0005109803002838
- Switched invariant sets: https://doi.org/10.1002/rnc.4509
- Homothetic tubes: https://www.sciencedirect.com/science/article/pii/S0005109812001768
