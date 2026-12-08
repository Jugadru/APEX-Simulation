# DCR.01.3.7 — Final Certification checkpoint

2026-12-08. Append-only continuation of #259; no new documentation PR. No promotion, merge, FULL, personal runner or DCR.02. PR #213 head remains d8752f57dbbb554bd46ee1172d32c55f42fa8da4, draft/unmerged.

## Integrity and regression
Previous evidence package SHA256 84e4921f2e4ee75ebf3cfbf303f4f347eb02ccc6a42151b12a5988253d54205d, CRC PASS, 16/16 manifest entries match. Nested original FAST and static artifacts CRC PASS; five FAST log hashes and required markers match receipt. Terminal route ClientError, alternative Python environment works. Local detector 17/17, preflight 7/7, tier 12/12 rerun PASS; preserve 1037 distinct prior tests, 1001 prior official tests of Engineering #87, Foundation #22 and Architect #25 reconfirmed at unchanged head/base/main and successful runs, not newly executed. Exact guard blob d0f8569bd553e2306e61769768f7dc3a5a6288a4 ran 36/36 local controls again; results identical to previous hosted JSON (1 accepted, 35 rejected).

## Exact Simulation PR #256
Base/current main c4ee5c994848148e380e33ee68ab6383eb0d7ecd, head 8d350777d5f1d2ebb4bcb948a0d148b3b0f577d5, merge f3464ef3ec50e14c67ca8df49557b7d6e2337440. FAST 47978270730 remains SUCCESS, receipt scope FAST_ONLY, original 5 logs verified. No head changes.

Braking Intelligence applicable: base workflow blob 59fef2e50b21903a04726c346893514b6a01e155, candidate 79acd6db62fa7020adf58d38dd1ac13fc861cb2e. Exact text comparison confirms only three checkout persist-credentials false mappings added. The workflow path is explicitly included in its pull_request paths. Active workflow 433930631, existing run 47978270761 identified via paginated commit check-runs after summary list omitted it. 20 matrix + 2 endurance + 5 isolated performance = 27 jobs; do not dispatch duplicate or waive. At last snapshot 4 success, 22 queued, 1 in progress; includes completed full Monza endurance. Direct workflow-specific runs endpoint disallowed by connector; paginated commit check-runs successful.

All 178 distinct job checks retrieved across 2 pages, 18 run IDs, no failure observed. Last snapshot 12 success, 135 queued, 2 in progress, 29 skipped. Breakdown applicable runs:
| Run | Scope | Jobs | Success | Queued | In progress | Skipped |
|---|---|---:|---:|---:|---:|---:|
| 47978270730 | FAST | 1 | 1 | 0 | 0 | 0 |
| 47978270784 | Tactical | 18 | 2 | 13 | 1 | 2 |
| 47978270811 | Overtaking | 27 | 3 | 24 | 0 | 0 |
| 47978270774 | Slipstream | 33 | 0 | 31 | 0 | 2 |
| 47978270764 | Metric geometry | 1 | 0 | 1 | 0 | 0 |
| 47978270844 | Race Engineer | 13 | 2 | 11 | 0 | 0 |
| 47978271106 | Side-by-side | 33 | 0 | 33 | 0 | 0 |
| 47978270761 | Braking | 27 | 4 | 22 | 1 | 0 |

Other 25 checks skipped in ten runs; no skipped counted as PASS. Snapshot may change; no completion inferred.

## Exact isolated hosted REV3
Previous static PASS remains. Visual job SUCCESS verified checkout at exact candidate, Godot 4.7.2, software Mesa llvmpipe OpenGL 4.6, no dedicated GPU claim. GdUnit native SUCCESS, exact guard emitted APEX_GDUNIT_PROFILE_PASS, plugin exact commit and Godot archive/binary digest verified; 2/2 cases, 0 errors/failures/flaky/skipped/orphans, 1/1 suite. Original artifact SHA256 6fecf5ff17a747eabaf02d9af3c981ee27fa87b734c9961cfd959d98079afc08, CRC verified, JUnit XML contains exactly season catalog and 24-car initialization tests with zero failures/skips. Cold install observed, warm-cache runtime not independently repeated in this stage. Bandit remaining queued. Private raw artifacts/IDs remain in owner workspace. Hosted job result is evidence of reproduced manual job body, not official workflow_dispatch.

## Independent HTTPS candidate
PR #260 opened draft, head 7ebb002ac958a9a4cc85926af2956672aef5edad, base c4ee5c994848148e380e33ee68ab6383eb0d7ecd, merge a24461bb424852d6afead5cb03dd0c1c1f52dc42. Exact two blobs 0acb6efde247dd5ae24d55ad5c2cb1a3b58e466a / d1e5c4f8bf03d8bff2795cfd6155d908597d44b3 match local source/test, restored 29 actual fixture blobs from original ZIP, 14/14 tests rerun PASS (5 new over 9 original). Mocked HTTPS only; no live authenticated API call. Existing official APEX Lab Command Bridge run 47982456134 and FAST 47982456152 queued, no new workflow. #256 unchanged. No new SVG or other scope expansion. Prior advisory Bandit findings remain documented, no suppression, CodeQL opt-in NOT_RUN, personal host NOT_RUN and full JS reproducible attestation incomplete.

## Decision
DCR.01.3.7 not fully certified: seven targeted workflows including braking not finished, final hosted Bandit pending, independent HTTPS official gates pending. No integration, no DCR.02. Keep work in this checkpoint and existing PRs; no additional infrastructure stage necessary solely for polling.

## Final observation in this session (supersedes earlier pending snapshots)
All four isolated hosted REV3 jobs completed SUCCESS. Bandit 9+17 unit tests PASS; exact candidate scanner status FINDINGS (INFORMATIONAL), 64 findings: 2 high, 2 medium, 60 low, no scan errors. Normalized full finding records (file, rule, severity, confidence, line, issue text) match REV1 64/64, no new findings and no suppressions. Original artifact SHA256 f8aaff27501643af8d7620b4dbc4c68de2f50207c1b95d0df65c11bfd71808f2 and CRC verified locally. No claim of zero vulnerabilities. Last paginated official checks (178 distinct): {"skipped":29,"queued":133,"in_progress":2,"success":14}. Applicable groups: {"47978270774":{"count":33,"states":{"skipped":2,"queued":31}},"47978271106":{"count":33,"states":{"queued":32,"in_progress":1}},"47978270784":{"count":18,"states":{"skipped":2,"queued":13,"success":3}},"47978270811":{"count":27,"states":{"queued":24,"success":3}},"47978270844":{"count":13,"states":{"queued":11,"success":2}},"47978270761":{"count":27,"states":{"queued":22,"success":5}},"47978270730":{"count":1,"states":{"success":1}},"47978270764":{"count":1,"states":{"in_progress":1}}}. HTTPS official snapshot: [{"id":47982456134,"name":"APEX Lab Command Bridge","status":"queued","conclusion":null},{"id":47982456152,"name":"APEX Core 2 - Godot 4.7.2 CI","status":"queued","conclusion":null}]. Gates pending remain blocked; DCR.02 NOT_STARTED. No new documentation PR or duplicate matrix.
