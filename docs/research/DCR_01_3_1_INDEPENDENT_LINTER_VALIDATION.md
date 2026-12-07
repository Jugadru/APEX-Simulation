# DCR.01.3.1 — Independent Linter Validation (research evidence)

2026-12-07. Stacked on PR #239 at 8b1efa24f45dd4477e06602160c4e83d6e058d19; no changes to #213 or main. #213 head d8752f57dbbb554bd46ee1172d32c55f42fa8da4 was reconfirmed. No release, merge, FULL, or personal-runner execution. This is not a production gate.

## Reproduction and provenance
Local Python 3.13.5/PyYAML 6.0.3: archive manifest 18/18 verified, 10 original detector tests, 7 preflight and 12 tier tests PASS; seven additional detector tests PASS, 17/17 detector total. Hosted Linux Python 3.12.3/PyYAML 6.0.3, exact wheel hash; same 17 tests PASS, original test blob 12c0111134b65712bca3e0ef19e193c132c67ad7 unchanged. New source blob 9351632e5cc16a7bfb1d6c58d20eb1980c8af08b and additional test blob 56750148b64dc12222f2e43ae13905641632d7c6 match locally tested files.

Official release asset hashes (verified against downloaded bytes before executing):
- Actionlint 1.7.12: archive 8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8; binary c872d6db8c6bf83a8eaa704fc93999f027d55dffbc63b8a6abdccb47df5f4cd4.
- Zizmor 1.20.0: archive 42fc3dcb9242261309fef0156213c5cb7a7179c1a0693ac8d067cc308f3a55cf; binary 83137440101cc7954ca142ccbdebb68c97aa4f65d1413bde45c4bdadf1c48678.
https://github.com/rhysd/actionlint/releases/tag/v1.7.12
https://github.com/zizmorcore/zizmor/releases/tag/v1.20.0
Release API digests are transport integrity checks, not independent signature attestations.

Direct local DNS blocked. Three isolated hosted runs in the authorized private lab: first FAIL (unauthenticated API rate limit, private lazy blob access after credential removal); second SUCCESS with exact baseline corpus; third SUCCESS with frozen manifest, added heredoc coverage and candidate diff checks. All receipts retained in private workspace, no private paths/source/findings copied here. Final artifact SHA256 cf53a8aef0fff072f4bf85ccbeae65ce209a25251ada9711a32336630d37450a verified locally and CRC PASS. Source/fixture/corpus inputs never executed. Runner 15-minute timeout, read-only repository token, no self-hosted jobs.

## Comparison on frozen cases
Preflight original DCR.01.3 static comparison: 0/6 faults; not its intended scope. New actual Actionlint: 3/6; Zizmor: 4/6 including two malformed-input rejections (not security-rule findings); APEX: 6/6. Original five detector controls clean; Zizmor separately reported checkout credential persistence in fake-pin control, not a false positive on pin shape. Real pinned checkout with persist-credentials false and real local composite controls clean. Actionlint optional ShellCheck and Pyflakes disabled for this comparison; Zizmor offline, not all rules. No claim of general zero false positives or complete security.

## Public frozen corpus
| Repository | Revision | Workflows | Recognized literal Python heredocs compiled | Mutable uses |
|---|---|---:|---:|---:|
| Simulation | 2e13042ab5a42d9918761d674339ec06f1e027cd | 43 | 18 | 2 |
| Engineering Lab | b4e2aa8ef50ee37fb7d7e97f9722e1dfbe6f0aa4 | 12 | 1 | 16 |
| Asset Factory | d130b0c608685f2709eb63313b540abca097a4f4 | 4 | 0 | 0 |
| Foundation | 57d82064684ddb1f40ae2f5f4af6295d93cf8d50 | 1 | 0 | 0 |
| Hyper Engine | d1c853c07a1c8b55c9c204c144bbc846a083d12e | 18 | 12 | 0 |
| Lab Hub | b68deda9ddc2bb12f11dc303f49c35c0501d08d1 | 4 | 13 | 0 |
| Simulation historical #213 | d8752f57dbbb554bd46ee1172d32c55f42fa8da4 | 47 | 24 | 2 |

Public 129/129 YAML mappings parsed and Actionlint exit 0; 68 recognized blocks compile, 0 skipped or Python diagnostics. Original detector recognized 22 historical blocks, skipped 2; expanded coverage gives 24. The historical reported 4 mutable references was not reproduced on this exact tree (2 found), DCR.01.1 original report still unavailable. Private inventory and diagnostic details remain in private evidence.

## Pin candidates
Simulation main advanced to 66bd304d36f03e8e02fc0656632273b5490a7acb; the relevant security workflow blob is unchanged from frozen main. Candidate branch research/dcr-01-3-1-action-pins at 8d5839a7822828beda6d542a6ab4c495f1cd8995 (2 occurrences). Engineering Lab same branch name at ef3522a78fc915d882117ad1006eb6b7abb61b4b (16 occurrences). Upstream resolved targets, GitHub commit verification valid: setup-python a26af69be951a213d495a4c3e4e4022e16d87065; upload-artifact ea165f8d65b6e75b540449e92b4886f43607fa02; download-artifact d3f86a106a0bac45b974a628896c90dbdf5c8093; codeql-action 915412ff23e8b7659517e607487dbeae018f2934 (init and analyze). Candidate content exact expected ref replacements and comments only; public 11/11 Actionlint clean, 18/18 targeted unpinned-uses eliminated by both detectors. Runtime/CI owner gates NOT_RUN; no merge. Node20 Actions emitted deprecation warning, which needs version migration assessment separately; pinning is not an upgrade.

## Remaining findings and scope
Simulation frozen main Zizmor reported 61 artipacked occurrences (medium severity/low confidence), 1 excessive-permissions (medium/medium), 2 unpinned-uses; historical 64, 1, 2 respectively. Pin candidate still has two artipacked findings. These are diagnostic leads, not proven compromise. Do not suppress or merge automatically; review whether checkout needs persisted credentials, set minimum permissions where supported, and validate owner workflows. Private findings stay in private workspace. No gameplay tests were executed in this linter experiment. Research scope: comparison, frozen corpus coverage and static pin-candidate evidence complete; no overall production homologation, no DCR.02 advancement. Follow-up: review credential/permissions findings and run exact owner candidate workflow tests under current policies before promotion.
