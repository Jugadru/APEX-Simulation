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


## 2026-12-08 — DCR.01.3.7 official completion / receipt reconciliation

Supersedes pending CI observations, not historical evidence. Current main and #256 base remain `c4ee5c994848148e380e33ee68ab6383eb0d7ecd`; head `8d350777d5f1d2ebb4bcb948a0d148b3b0f577d5`, merge `f3464ef3ec50e14c67ca8df49557b7d6e2337440`. #213 read-only recheck: `d8752f57dbbb554bd46ee1172d32c55f42fa8da4`, draft, unmerged. No gameplay, guard, test, workflow, label, branch protection, personal runner or DCR.02 change. No reruns dispatched. Preserve 1037 historical distinct tests and 36 profile controls without adding overlapping new CI counts or claiming a fresh full-suite run. Prior four hosted REV3 jobs and advisory Bandit findings retained as recorded above, not rerun.

### Official check pagination
Two pages 100+79, filter=all, 179 unique IDs, all completed: 150 success, 29 skipped, zero failure, queued or in progress. Extra check relative to previous 178 is hybrid-evidence (job 147209024822, run 47978270784): exact merge checkout and APEX_HYBRID_MATRIX_PASS with 60 comparisons, 5 fixtures, 16 jobs, 4 anchor boundaries and 76 primary calls verified in job log. Eight applicable workflows SUCCESS and ten skipped by existing conditions.

| Run | Scope | Success | Skipped |
|---|---|---:|---:|
| 47978270730 | FAST | 1 | 0 |
| 47978270784 | Tactical | 17 | 2 |
| 47978270811 | Overtaking | 27 | 0 |
| 47978270774 | Slipstream | 31 | 2 |
| 47978270764 | Metric geometry | 1 | 0 |
| 47978270844 | Race Engineer | 13 | 0 |
| 47978271106 | Side-by-side | 33 | 0 |
| 47978270761 | Braking | 27 | 0 |

Ten legacy workflow skips (25 jobs) audited in exact head YAML: race traffic, motion, season preparation, driver HUD, independent racecraft, racing completion, navigation, racing line, competitive traffic, main menu, all gated by unrelated historic head refs (competitive traffic dependent job follows preflight). Tactical legacy-coordination/grouped-pilot are explicit manual/label paths; aero full/source package restricted to PR 126 or existing full label as applicable (#256 labels empty). Skips are not PASS; no new waiver or change of criteria.

### #260 independent HTTPS transport
Exact base/head/merge: `c4ee5c994848148e380e33ee68ab6383eb0d7ecd` / `7ebb002ac958a9a4cc85926af2956672aef5edad` / `a24461bb424852d6afead5cb03dd0c1c1f52dc42`. Lab Command Bridge 47982456134 job 147194768821 SUCCESS: checkout exact merge, 51 unittest cases OK, architecture read-only smoke complete (179 scripts, 331 edges, 0 cyclic components, 100 registered fixtures, 0 missing; existence only). Authorize/execute/receipt jobs skipped because existing workflow requires owner issue_comment /lab authorization, not a pull_request. No live authenticated command or personal runner used. FAST 47982456152 job 147194769323 SUCCESS: exact merge identity tree bb97a618ffa9f6f4464b08c862423b1418d34395, import, track 57, perf 16, APEX_PREMERGE_PASS tests=5. Artifact 16134577989 sha256 ba5fed4388db806f220be12a443962f188735fa13c0b7d888fd7ed2b5bad4afa: downloaded ZIP digest and CRC match; internal receipt PASS FAST_ONLY, all five individual log SHA256 and markers match. Observation artifact 16135032088 sha256 adf882e104f323f1e2f5518361daeba27237ae2bfdb0bb026ba1102f0acb0938 also downloaded, SHA256/CRC match and exact candidate/run/checkout validated. No claimed performance improvement or GPU evidence. #260 stays independent, draft and unmerged.

### Directed artifact evidence
148 unique unexpired artifact metadata records recovered from seven runs, all catalogued below with ID, digest and size. 16 downloaded locally, SHA256/CRC verified and PASS evidence inspected; remaining 132 metadata only, not independently inspected ZIP contents. Verified coverage includes one per directed workflow, all seven endurance outputs, radio UI, P15 capture. Metric geometry four shard markers, tactical grouped summary PASS, overtaking/braking/side-by-side/aero/engineer PASS markers, native radio UI markers and P15 capture PASS. P15 captures not visually reviewed. Hybrid aggregation consumes 16 job artifacts and has separately verified aggregate log. #256 original FAST receipt remains historical verified evidence. Terminal ClientError; alternative Python route succeeded on actual downloaded ZIPs. No speculative code fixes: no failing checks or new reproduced regressions.

### Gate
Official applicable PR CI complete, #260 transport PR CI complete. DCR.01.3.7 overall remains BLOCKED pending any mandatory owner/manual evidence and independent full receipt-content audit if required; 132 catalogued ZIPs not independently downloaded, CodeQL opt-in NOT_RUN, personal runner NOT_RUN by explicit instruction, warm-cache runtime not independently repeated, full JS source-to-bundle attestation incomplete. No suppression of Bandit findings, no inferred owner authorization, no merge, no DCR.02. Existing mandatory versus optional status must follow original gate; absence is not PASS.

### Complete check ID ledger (#256)
| Run | Check ID | Name | Conclusion |
|---|---:|---|---|
| 47978270784 | 147209024822 | hybrid-evidence | success |
| 47978270830 | 147181071635 | line | skipped |
| 47978270733 | 147181070145 | source-package | skipped |
| 47978270766 | 147181069519 | p15-native | skipped |
| 47978270830 | 147181068603 | following | skipped |
| 47978270843 | 147181065959 | visual-ab | skipped |
| 47978270843 | 147181065459 | motion | skipped |
| 47978270767 | 147181063448 | preflight | skipped |
| 47978270766 | 147181058594 | independent | skipped |
| 47978270845 | 147181052903 | Paired visual benchmark / ${{ matrix.profile }} / seed ${{ matrix.seed }} / ${{ matrix.step }}s | skipped |
| 47978270843 | 147181050701 | space-ab | skipped |
| 47978270843 | 147181048501 | traffic | skipped |
| 47978270845 | 147181012684 | Monaco native graphics capture | skipped |
| 47978270769 | 147181012654 | full-gp | skipped |
| 47978270830 | 147181012642 | motion | skipped |
| 47978270845 | 147181012543 | Live recording isolation and numbered grid | skipped |
| 47978270845 | 147181012448 | Historical replay / corrected candidate | skipped |
| 47978270774 | 147181011694 | full-gp | skipped |
| 47978270843 | 147181011337 | arc-high-speed | skipped |
| 47978270845 | 147181011266 | Compile and verify motion prerequisites | skipped |
| 47978270775 | 147181011176 | navigation-native | skipped |
| 47978270774 | 147181011141 | source-package | skipped |
| 47978271106 | 147181011136 | matrix (SIN, Chuva intensa, 42) | success |
| 47978271106 | 147181011101 | matrix (GBR, Chuva intensa, 123) | success |
| 47978271106 | 147181011045 | matrix (JPN, Seco, 123) | success |
| 47978271106 | 147181011024 | matrix (ITA, Chuva intensa, 42) | success |
| 47978271106 | 147181011020 | matrix (MON, Chuva intensa, 42) | success |
| 47978271106 | 147181010988 | matrix (MON, Chuva intensa, 123) | success |
| 47978271106 | 147181010985 | matrix (ITA, Seco, 123) | success |
| 47978270767 | 147181010978 | multiseed | skipped |
| 47978271106 | 147181010962 | matrix (BEL, Seco, 42) | success |
| 47978271106 | 147181010961 | matrix (JPN, Chuva intensa, 123) | success |
| 47978270733 | 147181010954 | native-layout | skipped |
| 47978271106 | 147181010942 | matrix (SIN, Seco, 123) | success |
| 47978271106 | 147181010938 | matrix (MON, Seco, 42) | success |
| 47978271106 | 147181010926 | matrix (BEL, Seco, 123) | success |
| 47978271106 | 147181010925 | matrix (GBR, Chuva intensa, 42) | success |
| 47978271106 | 147181010921 | matrix (BEL, Chuva intensa, 123) | success |
| 47978271106 | 147181010884 | matrix (JPN, Seco, 42) | success |
| 47978271106 | 147181010883 | matrix (GBR, Seco, 42) | success |
| 47978271106 | 147181010864 | matrix (BEL, Chuva intensa, 42) | success |
| 47978271106 | 147181010860 | matrix (JPN, Chuva intensa, 42) | success |
| 47978271106 | 147181010859 | matrix (SIN, Chuva intensa, 123) | success |
| 47978271106 | 147181010848 | matrix (ITA, Seco, 42) | success |
| 47978271106 | 147181010847 | matrix (MON, Seco, 123) | success |
| 47978271106 | 147181010835 | matrix (ITA, Chuva intensa, 123) | success |
| 47978270784 | 147181010804 | grouped-pilot | skipped |
| 47978271106 | 147181010765 | matrix (SIN, Seco, 42) | success |
| 47978270769 | 147181010758 | completion | skipped |
| 47978270784 | 147181010735 | legacy-coordination | skipped |
| 47978270843 | 147181010599 | full-gp | skipped |
| 47978271106 | 147181010572 | matrix (GBR, Seco, 123) | success |
| 47978271106 | 147181010566 | isolated-performance (MON, Chuva intensa, 123, perf_short) | success |
| 47978270731 | 147181010553 | native-menu | skipped |
| 47978271106 | 147181010523 | isolated-performance (ITA, Seco, 42, perf_full) | success |
| 47978271106 | 147181010518 | isolated-performance (JPN, Seco, 42, perf_short) | success |
| 47978271106 | 147181010474 | isolated-performance (GBR, Seco, 42, perf_short) | success |
| 47978271106 | 147181010453 | endurance (JPN, Seco, 42, full) | success |
| 47978271106 | 147181010404 | endurance (ITA, Seco, 42, full) | success |
| 47978271106 | 147181010400 | isolated-performance (BEL, Seco, 123, perf_short) | success |
| 47978271106 | 147181010200 | isolated-performance (SIN, Chuva intensa, 42, perf_short) | success |
| 47978271106 | 147181009949 | endurance (GBR, Chuva intensa, 42, v21) | success |
| 47978270774 | 147181009718 | aero (MON, Chuva intensa, 123) | success |
| 47978270811 | 147181009711 | matrix (GBR, Seco, 123) | success |
| 47978270811 | 147181009705 | matrix (BEL, Chuva intensa, 42) | success |
| 47978270735 | 147181009681 | native-preparation | skipped |
| 47978270774 | 147181009662 | aero (MON, Chuva intensa, 42) | success |
| 47978270774 | 147181009656 | aero (MON, Chuva intensa, 7) | success |
| 47978270774 | 147181009652 | aero (MON, Chuva intensa, 2026) | success |
| 47978270811 | 147181009645 | matrix (BEL, Chuva intensa, 123) | success |
| 47978270774 | 147181009616 | aero (MON, Seco, 19) | success |
| 47978270774 | 147181009607 | aero (MON, Seco, 7) | success |
| 47978270774 | 147181009593 | aero (MON, Chuva intensa, 19) | success |
| 47978270774 | 147181009579 | aero (ITA, Seco, 2026) | success |
| 47978270774 | 147181009576 | aero (MON, Seco, 2026) | success |
| 47978270811 | 147181009573 | matrix (BEL, Seco, 123) | success |
| 47978270774 | 147181009570 | aero (GBR, Chuva intensa, 19) | success |
| 47978270774 | 147181009565 | aero (ITA, Chuva intensa, 19) | success |
| 47978270774 | 147181009548 | aero (GBR, Chuva intensa, 7) | success |
| 47978270774 | 147181009546 | aero (ITA, Chuva intensa, 2026) | success |
| 47978270774 | 147181009544 | aero (GBR, Seco, 123) | success |
| 47978270774 | 147181009540 | aero (MON, Seco, 123) | success |
| 47978270774 | 147181009534 | aero (MON, Seco, 42) | success |
| 47978270774 | 147181009520 | aero (ITA, Seco, 42) | success |
| 47978270774 | 147181009515 | aero (GBR, Seco, 19) | success |
| 47978270774 | 147181009507 | aero (GBR, Seco, 2026) | success |
| 47978270811 | 147181009506 | matrix (SIN, Chuva intensa, 42) | success |
| 47978270811 | 147181009505 | matrix (MON, Chuva intensa, 42) | success |
| 47978270811 | 147181009493 | matrix (BEL, Seco, 42) | success |
| 47978270811 | 147181009462 | matrix (SIN, Seco, 42) | success |
| 47978270774 | 147181009461 | aero (GBR, Seco, 42) | success |
| 47978270774 | 147181009459 | aero (ITA, Chuva intensa, 42) | success |
| 47978270774 | 147181009457 | aero (ITA, Seco, 123) | success |
| 47978270774 | 147181009453 | aero (GBR, Chuva intensa, 123) | success |
| 47978270811 | 147181009451 | matrix (MON, Chuva intensa, 123) | success |
| 47978270774 | 147181009441 | aero (GBR, Chuva intensa, 42) | success |
| 47978270774 | 147181009436 | aero (ITA, Seco, 19) | success |
| 47978270774 | 147181009435 | aero (ITA, Seco, 7) | success |
| 47978270774 | 147181009406 | aero (GBR, Chuva intensa, 2026) | success |
| 47978270774 | 147181009405 | aero (ITA, Chuva intensa, 123) | success |
| 47978270774 | 147181009404 | aero (GBR, Seco, 7) | success |
| 47978270811 | 147181009400 | matrix (MON, Seco, 123) | success |
| 47978270811 | 147181009379 | matrix (MON, Seco, 42) | success |
| 47978270774 | 147181009349 | aero (ITA, Chuva intensa, 7) | success |
| 47978270811 | 147181009348 | matrix (SIN, Chuva intensa, 123) | success |
| 47978270811 | 147181009327 | matrix (ITA, Seco, 123) | success |
| 47978270811 | 147181009298 | matrix (GBR, Chuva intensa, 123) | success |
| 47978270811 | 147181009297 | matrix (SIN, Seco, 123) | success |
| 47978270844 | 147181009286 | contextual_radio (ITA, Seco, 123) | success |
| 47978270811 | 147181009278 | matrix (ITA, Seco, 42) | success |
| 47978270844 | 147181009251 | contextual_radio (ITA, Chuva intensa, 123) | success |
| 47978270811 | 147181009230 | matrix (ITA, Chuva intensa, 123) | success |
| 47978270811 | 147181009221 | matrix (GBR, Chuva intensa, 42) | success |
| 47978270844 | 147181009217 | contextual_radio (MON, Seco, 42) | success |
| 47978270844 | 147181009214 | contextual_radio (MON, Chuva intensa, 42) | success |
| 47978270844 | 147181009212 | contextual_radio (ITA, Chuva intensa, 42) | success |
| 47978270811 | 147181009208 | matrix (GBR, Seco, 42) | success |
| 47978270844 | 147181009099 | contextual_radio (GBR, Seco, 123) | success |
| 47978270844 | 147181009098 | contextual_radio (ITA, Seco, 42) | success |
| 47978270811 | 147181009054 | endurance (ITA, Seco, 42, full) | success |
| 47978270811 | 147181009041 | isolated-performance (BEL, Seco, 123, perf_short) | success |
| 47978270784 | 147181009039 | coordination (ITA, Seco, 42) | success |
| 47978270844 | 147181009032 | contextual_radio (MON, Chuva intensa, 123) | success |
| 47978270811 | 147181009019 | isolated-performance (SIN, Chuva intensa, 42, perf_short) | success |
| 47978270844 | 147181008990 | contextual_radio (GBR, Seco, 42) | success |
| 47978270774 | 147181008988 | camera | success |
| 47978270811 | 147181008981 | endurance (GBR, Chuva intensa, 42, v21) | success |
| 47978270784 | 147181008980 | coordination (GBR, Seco, 123) | success |
| 47978270844 | 147181008957 | contextual_radio (GBR, Chuva intensa, 42) | success |
| 47978270844 | 147181008932 | contextual_radio (MON, Seco, 123) | success |
| 47978270844 | 147181008931 | contextual_radio (GBR, Chuva intensa, 123) | success |
| 47978270811 | 147181008930 | isolated-performance (MON, Chuva intensa, 123, perf_short) | success |
| 47978270811 | 147181008928 | isolated-performance (GBR, Seco, 42, perf_short) | success |
| 47978270784 | 147181008916 | coordination (GBR, Seco, 42) | success |
| 47978270784 | 147181008880 | coordination (MON, Chuva intensa, 42) | success |
| 47978270811 | 147181008875 | matrix (ITA, Chuva intensa, 42) | success |
| 47978270784 | 147181008840 | coordination (ITA, Chuva intensa, 123) | success |
| 47978270784 | 147181008800 | coordination (GBR, Chuva intensa, 42) | success |
| 47978270761 | 147181008796 | matrix (SIN, Chuva intensa, 42) | success |
| 47978270761 | 147181008795 | matrix (BEL, Chuva intensa, 42) | success |
| 47978270784 | 147181008789 | coordination (MON, Chuva intensa, 123) | success |
| 47978270784 | 147181008783 | coordination (GBR, Chuva intensa, 123) | success |
| 47978270784 | 147181008761 | coordination (MON, Seco, 42) | success |
| 47978270784 | 147181008758 | coordination (MON, Seco, 123) | success |
| 47978270784 | 147181008753 | coordination (ITA, Chuva intensa, 42) | success |
| 47978270784 | 147181008746 | coordination (ITA, Seco, 123) | success |
| 47978270784 | 147181008736 | historical-anchor (corner) | success |
| 47978270761 | 147181008724 | matrix (BEL, Seco, 42) | success |
| 47978270761 | 147181008691 | matrix (MON, Chuva intensa, 42) | success |
| 47978270844 | 147181008645 | radio_ui | success |
| 47978270761 | 147181008622 | matrix (ITA, Chuva intensa, 42) | success |
| 47978270730 | 147181008619 | Import and Core 2 regression tests | success |
| 47978270784 | 147181008608 | historical-anchor (traffic) | success |
| 47978270761 | 147181008602 | matrix (SIN, Seco, 123) | success |
| 47978270811 | 147181008587 | isolated-performance (ITA, Seco, 42, perf_full) | success |
| 47978270761 | 147181008580 | matrix (BEL, Chuva intensa, 123) | success |
| 47978270784 | 147181008577 | historical-anchor (error) | success |
| 47978270761 | 147181008568 | matrix (SIN, Chuva intensa, 123) | success |
| 47978270761 | 147181008566 | matrix (GBR, Seco, 42) | success |
| 47978270761 | 147181008543 | matrix (BEL, Seco, 123) | success |
| 47978270761 | 147181008541 | matrix (MON, Seco, 42) | success |
| 47978270761 | 147181008522 | matrix (GBR, Seco, 123) | success |
| 47978270761 | 147181008519 | matrix (GBR, Chuva intensa, 123) | success |
| 47978270761 | 147181008505 | isolated-performance (GBR, Seco, 42, perf_short) | success |
| 47978270761 | 147181008492 | isolated-performance (SIN, Chuva intensa, 42, perf_short) | success |
| 47978270761 | 147181008486 | matrix (ITA, Chuva intensa, 123) | success |
| 47978270761 | 147181008469 | matrix (ITA, Seco, 123) | success |
| 47978270761 | 147181008461 | matrix (MON, Seco, 123) | success |
| 47978270761 | 147181008455 | matrix (MON, Chuva intensa, 123) | success |
| 47978270761 | 147181008453 | isolated-performance (ITA, Seco, 42, perf_full) | success |
| 47978270761 | 147181008426 | endurance (GBR, Chuva intensa, 42, v21) | success |
| 47978270761 | 147181008416 | matrix (GBR, Chuva intensa, 42) | success |
| 47978270761 | 147181008396 | isolated-performance (MON, Chuva intensa, 123, perf_short) | success |
| 47978270761 | 147181008361 | matrix (ITA, Seco, 42) | success |
| 47978270764 | 147181008346 | geometry | success |
| 47978270761 | 147181008338 | isolated-performance (BEL, Seco, 123, perf_short) | success |
| 47978270784 | 147181008236 | historical-anchor (mega) | success |
| 47978270761 | 147181008168 | matrix (SIN, Seco, 42) | success |
| 47978270761 | 147181007892 | endurance (ITA, Seco, 42, full) | success |

### Directed artifact catalog
| Run | Artifact ID | Name | SHA256 (GitHub metadata) | Bytes | Independent ZIP check |
|---|---:|---|---|---:|---|
| 47978270784 | 16135430343 | apex-grouped-production-MON-Seco-123 | sha256:d1bbca050888057424be3f38194131c9edba6e947c61445f1a5cb4e6ccf10761 | 32930 | PASS |
| 47978270784 | 16135377126 | apex-grouped-production-ITA-Seco-42 | sha256:0cd1fdae9a260b9a001b151c2415baf85ab1d35f927c407d662e3f59bc9e71e2 | 7634 | NOT_RUN |
| 47978270784 | 16135350117 | apex-grouped-production-MON-Chuva intensa-42 | sha256:8e0697a3973f4fa84922177f44245e18bee25b83f6609680e50881ec80e6d5fa | 6474 | NOT_RUN |
| 47978270784 | 16134996129 | apex-grouped-production-ITA-Chuva intensa-123 | sha256:c4be0e03af497d2e8f32a05fbb3c7f0dcd14a30a2517296c809099f806e81473 | 6383 | NOT_RUN |
| 47978270784 | 16134706917 | apex-grouped-production-GBR-Seco-123 | sha256:20f628f22b5d60df8711db51ad387390147328c21b68d3650ebe846b1623032d | 6544 | NOT_RUN |
| 47978270784 | 16134333552 | apex-grouped-production-MON-Seco-42 | sha256:5cc752c5086ba2ca129b20ba35fdb0b89bbf4f73c039731801b85d3faf9913f0 | 28423 | NOT_RUN |
| 47978270784 | 16134102421 | apex-grouped-production-GBR-Chuva intensa-42 | sha256:6f5419b84c325c216b170c4241a82ece271d5fcf39a26e304a745b55e466692a | 6804 | NOT_RUN |
| 47978270784 | 16133943972 | apex-grouped-production-GBR-Seco-42 | sha256:e968e15803f5ed8a575c58760290f3b96acbe241b5c4466a94be7c45a406bff4 | 6557 | NOT_RUN |
| 47978270784 | 16133667564 | apex-grouped-production-ITA-Chuva intensa-42 | sha256:46b499a17cfbed11798aeea141f821317db7d49b0e3793202a133aa82db7d6e6 | 6281 | NOT_RUN |
| 47978270784 | 16133664404 | apex-grouped-production-MON-Chuva intensa-123 | sha256:dd6f55f87a2badde41bc70923ccaec89670a1c487df3d6f6ddb937522efa6d9e | 6338 | NOT_RUN |
| 47978270784 | 16133438936 | apex-grouped-production-ITA-Seco-123 | sha256:abfcf33d00803b41fad898e3d91ef75b7e40e314a839fe94f4a3cdf02cec9496 | 8622 | NOT_RUN |
| 47978270784 | 16133374384 | apex-grouped-production-GBR-Chuva intensa-123 | sha256:f4d1f571a67cfa1feb2642bc038b1416e2c4bb2670264cfa53dd780cc6ac5045 | 7560 | NOT_RUN |
| 47978270784 | 16133344947 | apex-grouped-production-anchor-error | sha256:300f7e9ac7f0bb9122185ecee47640a25e68d51213edc648141a23850b046052 | 6034 | NOT_RUN |
| 47978270784 | 16133253546 | apex-grouped-production-anchor-corner | sha256:071caf3c4750c75eae896395a53c1b8effdfce3162ceeb80bfc62a524abb0019 | 7261 | NOT_RUN |
| 47978270784 | 16133193409 | apex-grouped-production-anchor-traffic | sha256:b8785b5bd04e56a86fd54a523ba70d32e0b1406f69dd152424e0ce098e733481 | 5485 | NOT_RUN |
| 47978270784 | 16132297606 | apex-grouped-production-anchor-mega | sha256:296ed3b3696a0039646cc7ecc2ed44b5ba6d38b597faa5218c548882eea2bc02 | 5893 | NOT_RUN |
| 47978270811 | 16135515269 | 073-matrix-GBR-Seco-123 | sha256:baf3e7fc3ea17f7cf93fb2ca5ce8812670da3bb50709a6cd485bb3b767aae8ed | 3901 | PASS |
| 47978270811 | 16135115563 | 073-matrix-MON-Chuva intensa-42 | sha256:8618ec33edda917ec5134427f69d8e5f8211b73bddbdd6b0e4eeb9d0510a9ab8 | 3898 | NOT_RUN |
| 47978270811 | 16135110061 | 073-matrix-ITA-Seco-123 | sha256:0647448d1d3d7bf6d2b64f247e3372c56e14f538a4e23293eae1df77e8194f03 | 3900 | NOT_RUN |
| 47978270811 | 16134975752 | 073-matrix-SIN-Chuva intensa-123 | sha256:230f180dcdb22f0fdd30e3b62c2299d7db083eb183168e8cf6a0898b39e49357 | 3908 | NOT_RUN |
| 47978270811 | 16134907011 | 073-matrix-MON-Chuva intensa-123 | sha256:79183a315038276b8a2ca43526d7078405357ada1b8c1d1f7caaa0f9690e4969 | 3904 | NOT_RUN |
| 47978270811 | 16134856073 | 073-matrix-SIN-Chuva intensa-42 | sha256:f50039d5d6d25f841af40cac477e4809cf9bf21402c078020c36ad79090e0316 | 3900 | NOT_RUN |
| 47978270811 | 16134656602 | 073-matrix-ITA-Seco-42 | sha256:74df70a1c3279b27ddd5b0b06ffbbbe07cd4a1fe782834824d81b1d9994da0b4 | 3900 | NOT_RUN |
| 47978270811 | 16134645558 | 073-matrix-BEL-Chuva intensa-42 | sha256:75cae00daf3df487f0e460224beb51ad3e0ea2dd4646c3cc3b472d0313c0a0ff | 3900 | NOT_RUN |
| 47978270811 | 16134558263 | 073-matrix-BEL-Chuva intensa-123 | sha256:2c6548bac99a01a251e2de5b1069ac95c43e3ce59d6a5fa669e979f15edc6ef8 | 3892 | NOT_RUN |
| 47978270811 | 16134551197 | 073-isolated-perf-BEL | sha256:701e927a17b37fb23ae1f23fc79deca13a9765627646badc3f1c27766fb822d4 | 5222 | NOT_RUN |
| 47978270811 | 16134382520 | 073-matrix-GBR-Chuva intensa-123 | sha256:0a8a2c465c9263c5d4fcf7f1d0fa855f9ab4cdd393c9b3cd2562ec8f75c247f5 | 3903 | NOT_RUN |
| 47978270811 | 16134348315 | 073-matrix-BEL-Seco-42 | sha256:671f00e86a649da672a7c684ca3ded1981d0d59f7cb83a1e3510c43c37e648aa | 3895 | NOT_RUN |
| 47978270811 | 16134333910 | 073-matrix-SIN-Seco-42 | sha256:a0fbc8c8f8796d2c354c423903b6c70cb837c1ae64fab44cea5f0ac4cbbfa52b | 3892 | NOT_RUN |
| 47978270811 | 16134311747 | 073-matrix-SIN-Seco-123 | sha256:adae1b280b4d7dc43fef24e3e86fec379b3f72fc9e079e5723680d6c7e9468e8 | 3891 | NOT_RUN |
| 47978270811 | 16134269185 | 073-matrix-MON-Seco-123 | sha256:5457cd4e02a937fcf386360ff717b4cd2323a1da04e0817345b41ba968af9255 | 3898 | NOT_RUN |
| 47978270811 | 16134017705 | 073-matrix-MON-Seco-42 | sha256:d15cd4f8ca1db9ea433189ce38a470a78ecd86a65a40be468a81f5f7020307f2 | 3897 | NOT_RUN |
| 47978270811 | 16133920772 | 073-endurance-v21 | sha256:cceca56e385e219f2af2e17ad4de687159c4176ed202e917aac1dcf2b2968c85 | 3605 | PASS |
| 47978270811 | 16133671713 | 073-isolated-perf-SIN | sha256:d3ef8875fe53ae62d57deab0632f865563fc34b1a02085789a95e3d8c429ccda | 5224 | NOT_RUN |
| 47978270811 | 16133668360 | 073-matrix-BEL-Seco-123 | sha256:fbef0473fbcb6eb73b892ff36f20597aad2f993a7ce52859861a1d6a2dd99705 | 3896 | NOT_RUN |
| 47978270811 | 16133019187 | 073-matrix-ITA-Chuva intensa-123 | sha256:8949c89ad1bc17ecde65418121979297b7d5e6dd19a3b12ba5312c016a750660 | 3904 | NOT_RUN |
| 47978270811 | 16132999953 | 073-matrix-GBR-Chuva intensa-42 | sha256:7f0dc5d79168bc05dd6c0487e38aba66ed3362629ec3aa8c61005eb5ae691781 | 3902 | NOT_RUN |
| 47978270811 | 16132984998 | 073-endurance-full | sha256:aebeac34fe846479b33b5816a3f1befdc6d133e70bf2f5283e1462b24ddd80c9 | 3809 | PASS |
| 47978270811 | 16132718735 | 073-matrix-GBR-Seco-42 | sha256:3acdbd07f244bfbf0c06e9169946225aa4eb00e9981683ae70ab2a4828a00040 | 3895 | NOT_RUN |
| 47978270811 | 16132693103 | 073-isolated-perf-GBR | sha256:2fd911281909bb355648e02d7f58eb36f8fc563117bf9194bfa3f36369c702ed | 5220 | NOT_RUN |
| 47978270811 | 16132644614 | 073-isolated-perf-ITA | sha256:600104aa86d5a68b388ecd41eecfaadebcacc66d45682a4c728045787af55553 | 5262 | NOT_RUN |
| 47978270811 | 16132599642 | 073-isolated-perf-MON | sha256:324407cf52437148c7d12d005b9bd9c9f9490090b8b31f450735d08df4246b23 | 5244 | NOT_RUN |
| 47978270811 | 16132433210 | 073-matrix-ITA-Chuva intensa-42 | sha256:6158d0cf928973fe84d3b84c8588458520b50b66618da7e9ca831dbc08356372 | 3905 | NOT_RUN |
| 47978270774 | 16136035044 | apex-aero-MON-Chuva intensa-123 | sha256:57647f0bc50287225c82841fdc616e64b2a1c2bbfdcd478a2b6e0a2dfc80bc2b | 4327 | PASS |
| 47978270774 | 16135760932 | apex-aero-ITA-Chuva intensa-2026 | sha256:1ae9bfe25c7d416d26a0e07bf9a41c7e8b95287849f5aa5717512762c4a28e88 | 5112 | NOT_RUN |
| 47978270774 | 16135705447 | apex-aero-MON-Seco-19 | sha256:cdb91bedd0adef45bd93de69fdfa90131f63bfb0d41a6634055aa32bb89177fd | 28100 | NOT_RUN |
| 47978270774 | 16135467631 | apex-aero-MON-Chuva intensa-42 | sha256:03fdcc3645638c25c2be6982c925639274716e06926269bb47ece6a81cdc108c | 4793 | NOT_RUN |
| 47978270774 | 16135415014 | apex-aero-MON-Chuva intensa-7 | sha256:2aca68f62100cf17ac65a7979a4431a0e6b212402899f33d2c52d529ca0ce53f | 4800 | NOT_RUN |
| 47978270774 | 16135251614 | apex-aero-MON-Chuva intensa-2026 | sha256:9764fb11d4c3184feb53a4d7dff954b9c66e50f8a20f3d202e452be5a783ed7e | 4326 | NOT_RUN |
| 47978270774 | 16135211662 | apex-aero-MON-Seco-123 | sha256:f6a38a70d8e989f94495478ba61c64d668fd10df72bd38bfe4a04b1f693bcc57 | 28597 | NOT_RUN |
| 47978270774 | 16135186695 | apex-aero-GBR-Seco-19 | sha256:d1c085bacedfb98bdc10543cfdf48da79a52e3b45812e6f2f7af9c98079ea9c2 | 21315 | NOT_RUN |
| 47978270774 | 16135148179 | apex-aero-ITA-Seco-19 | sha256:501bee6b70c06e1edfbee4f52260aeb7ce7f595bc25447dc03c4d84c5e837265 | 22472 | NOT_RUN |
| 47978270774 | 16135087232 | apex-aero-GBR-Chuva intensa-19 | sha256:bcf5c9ffa5e4308353c862c161119cf412fd056d92378a819a81628809cf095f | 5582 | NOT_RUN |
| 47978270774 | 16134934020 | apex-aero-ITA-Seco-2026 | sha256:fe2bebbc14a874c9bfbfc62be62b5b331116907c00dc56b8469d1fc6c740d934 | 22388 | NOT_RUN |
| 47978270774 | 16134891728 | apex-aero-GBR-Seco-123 | sha256:59886bd82e983dbc7d0f4a2d32d7104431097de309162736c287c383c83423ef | 20795 | NOT_RUN |
| 47978270774 | 16134862335 | apex-aero-GBR-Seco-2026 | sha256:af460eac494f437afa6362ed01345f241fbc447b4a49706105c48195ae66909e | 21268 | NOT_RUN |
| 47978270774 | 16134713667 | apex-aero-ITA-Chuva intensa-42 | sha256:747b04fc24137fb0d1ba4788a365cf3e0e6b150b708e02691a8c01cbba4d78f2 | 5372 | NOT_RUN |
| 47978270774 | 16134618248 | apex-aero-ITA-Seco-42 | sha256:20224b1450b5092c6f8a0b0eb56c3d6e3aa2cd387cc9fe2942cf309add9669ee | 39594 | NOT_RUN |
| 47978270774 | 16134516635 | apex-aero-MON-Chuva intensa-19 | sha256:93c1a304929272f2449991624f2e27866c17b12f11e0cf9cb54945abcdaaf5cb | 4627 | NOT_RUN |
| 47978270774 | 16134472482 | apex-aero-GBR-Chuva intensa-2026 | sha256:aadd6072fc02deb5f4bf7e3d14eed81917adb835d5df0952963007d3a0078c1a | 5582 | NOT_RUN |
| 47978270774 | 16134425175 | apex-aero-MON-Seco-2026 | sha256:848b00113f404707ab7f5089a5f03bc7e48ceb13f6812922aa0a960ba91158bd | 27561 | NOT_RUN |
| 47978270774 | 16134417415 | apex-aero-ITA-Chuva intensa-7 | sha256:209f803ac928fcc0263fc9ec4557e4a3213a4a5b2af63b250a82ec2779228c8e | 5846 | NOT_RUN |
| 47978270774 | 16134416381 | apex-aero-ITA-Chuva intensa-19 | sha256:4f08847ab8a13c876be47b8ef79fe8e92cb2e492edfc4ec037ad687e8b45af68 | 4920 | NOT_RUN |
| 47978270774 | 16134398215 | apex-aero-GBR-Chuva intensa-123 | sha256:90517768b76b09e52aeba625503f3d2b59a374b2f7947160d6b87bfc74bed77c | 5603 | NOT_RUN |
| 47978270774 | 16134283836 | apex-aero-ITA-Chuva intensa-123 | sha256:1e13fcb8a3d04b8dd4b4e0e74bef17826c64863cf64c97fee5054c57079b262f | 5104 | NOT_RUN |
| 47978270774 | 16134219787 | apex-aero-ITA-Seco-123 | sha256:3132367cc872452bc157ac3cd9d128d31d945774fe05e0e8355bbbee03d4feff | 22563 | NOT_RUN |
| 47978270774 | 16134033512 | apex-aero-GBR-Seco-42 | sha256:83d3e63383b1deb31a8487a28e77f1d73db670554b2c3e26f3483f7b8690da1e | 21056 | NOT_RUN |
| 47978270774 | 16133914919 | apex-aero-ITA-Seco-7 | sha256:4f7494a6de3f09cc708b65b3159a78b340cb3777c72eba3e79905ad3ad9d18cc | 23131 | NOT_RUN |
| 47978270774 | 16133797839 | apex-aero-MON-Seco-7 | sha256:92fd7b307123e5494afacfcd825ad415c442eeea3fd3932f0696ad7b136fccba | 28602 | NOT_RUN |
| 47978270774 | 16133726473 | apex-aero-p15 | sha256:06ff87c4914db36dfce8fb8a41bf2835f4c819e5a76cb403d8dc346fd2bb9698 | 19045016 | PASS |
| 47978270774 | 16133224508 | apex-aero-GBR-Seco-7 | sha256:465464576ef8e59ad684e5a700f16fcbf5e5ea439b6aef1ff3482a775b6da073 | 21118 | NOT_RUN |
| 47978270774 | 16132574974 | apex-aero-GBR-Chuva intensa-7 | sha256:9248c76e452eb907c3dce62b8105d84190c31e3224fbf1647d8042a9783a1b0e | 5427 | NOT_RUN |
| 47978270774 | 16132384732 | apex-aero-GBR-Chuva intensa-42 | sha256:1e12c9c1f797b7bf40697d15df51673f3d2e9f43d80246a74de734344c15eef0 | 4970 | NOT_RUN |
| 47978270774 | 16132144982 | apex-aero-MON-Seco-42 | sha256:f402b8b37e761390e86ae98732e48e23d199063e15746e21febfc10d5c71322b | 26805 | NOT_RUN |
| 47978270764 | 16132744388 | metric-geometry-research | sha256:c8748475e811004ed5431c22d6ef592665e89a0a9a1fdc9e35f937046c5f6b47 | 144210 | PASS |
| 47978270844 | 16135125404 | apex-engineer-ITA-Seco-42 | sha256:b747f3348feb14763daeb6bfc70bca730463e3364b516cc1c35f5310c6fa427a | 3509 | PASS |
| 47978270844 | 16135095312 | apex-engineer-MON-Seco-42 | sha256:5d4c16ccbb9c821d0734dad6985b66f54cd7ba29f44e60fd595b3e073b2f242d | 3511 | NOT_RUN |
| 47978270844 | 16134995483 | apex-engineer-MON-Chuva intensa-42 | sha256:0b7cb891f88946618488eb8c5c171b0d266bb6c8b853c1ed18d2ab2e085e7047 | 3515 | NOT_RUN |
| 47978270844 | 16134855082 | apex-engineer-GBR-Chuva intensa-42 | sha256:a7a1d55b465daa13d6d1f52eaebca8889b6ec1d19453867fdc2452e1007efab3 | 3516 | NOT_RUN |
| 47978270844 | 16134705564 | apex-engineer-ITA-Chuva intensa-42 | sha256:9f7be65d4e2edb09d18cd9cc46d66cfb00fffe6983002f2b5b7a77448d95a5f5 | 3515 | NOT_RUN |
| 47978270844 | 16134530786 | apex-engineer-MON-Chuva intensa-123 | sha256:d2a4656269e94b5067c73c011ef5b0f0de78fed7c79ba780f7b85a88f9a24ed7 | 3517 | NOT_RUN |
| 47978270844 | 16134227413 | apex-engineer-ITA-Seco-123 | sha256:a776692d013ba3adcaa844625555ebf9bce3ada0b9a9ee010311a0af2a3da179 | 3512 | NOT_RUN |
| 47978270844 | 16134174112 | apex-engineer-ITA-Chuva intensa-123 | sha256:0ff79bec8fbdbf341772d1f5d144e57b105769a855d3bec9d98ae3bbf08d396c | 3519 | NOT_RUN |
| 47978270844 | 16133878158 | apex-engineer-GBR-Seco-123 | sha256:a5a53d57a489971b99367fd3ff514b62b9266e7095c2558d9482891fafbf8635 | 3512 | NOT_RUN |
| 47978270844 | 16133648487 | apex-engineer-GBR-Seco-42 | sha256:39a3d06caedda6620c28719aa344d94d7bf8bcb11da445f25b6520dadf1c8cf4 | 3512 | NOT_RUN |
| 47978270844 | 16132852683 | apex-engineer-native-ui | sha256:b8d179f440da86ff02bd1d610fe425a2e4871daa25b61cf97bca4e8c1b184d1b | 3122876 | PASS |
| 47978270844 | 16132837263 | apex-engineer-MON-Seco-123 | sha256:9acdf7a16ae2259bb5c21349ff4ecd90fe808f6b522d9310668ced7653f55859 | 3513 | NOT_RUN |
| 47978270844 | 16131999980 | apex-engineer-GBR-Chuva intensa-123 | sha256:49ab73472a2b88751ed57a86d15d85766a1315913b548d0690c3ce15726425a7 | 3519 | NOT_RUN |
| 47978271106 | 16135751493 | 074-isolated-perf-ITA | sha256:281e441523f1c0cc3e79659136bdd9e79f2c618fed7d90229b09cb870fb6c720 | 5241 | PASS |
| 47978271106 | 16135710026 | 074-matrix-JPN-Chuva intensa-42 | sha256:98ae4bc2057d98ce774eb2745ad501bb49c5207a99966aabb14a304d50f07333 | 3915 | NOT_RUN |
| 47978271106 | 16135595842 | 074-matrix-GBR-Chuva intensa-123 | sha256:9317b5a779cce4a1afd30aba2f931d42741602727c2a540be55592cdae727986 | 3912 | NOT_RUN |
| 47978271106 | 16135586001 | 074-matrix-JPN-Seco-123 | sha256:e7c7cc4c5f20f767f52b779a81358248780637fd3a262acf0f90347de01ff86f | 3903 | NOT_RUN |
| 47978271106 | 16135570744 | 074-matrix-MON-Chuva intensa-123 | sha256:7a455a99701e5aa7a4f9fd9ed544e523712174797ef5ea80e7ebdf12a1d5cc8c | 3788 | NOT_RUN |
| 47978271106 | 16135440923 | 074-matrix-BEL-Chuva intensa-42 | sha256:612713da30cec8addbace4650451c278f68961414a37cdf15b217cf1d567593f | 3862 | NOT_RUN |
| 47978271106 | 16135256013 | 074-matrix-MON-Seco-42 | sha256:86ce657032482382c05e0bdf158db7911816a8a22fda416c87388a9db550b9d2 | 3899 | NOT_RUN |
| 47978271106 | 16135175543 | 074-isolated-perf-JPN | sha256:f7d3cca5214ad0ad6813a3124f1b9ae54d0ab8c27f6a54ea6bdbea2da1916e06 | 5252 | NOT_RUN |
| 47978271106 | 16135158931 | 074-matrix-ITA-Chuva intensa-123 | sha256:4067031be791f70b6035f2baf95d463ebab4a86554a4b0d2ca9704b48cb0247c | 3862 | NOT_RUN |
| 47978271106 | 16135111612 | 074-matrix-BEL-Seco-123 | sha256:49dde7bdae40f5545d09fbf22c1a23bb184d2603963ccd750b0ad0d7f59c0f63 | 3859 | NOT_RUN |
| 47978271106 | 16135090821 | 074-matrix-GBR-Seco-123 | sha256:ca99f1ace0b1a058c932d31ffd04b78740521d7932f75a9029debf9e8a0b41b4 | 3896 | NOT_RUN |
| 47978271106 | 16135061048 | 074-matrix-BEL-Seco-42 | sha256:90057f7c39f5e31777b3bf99d188536ac965a2ef411fb00970d3fd31c2e0221d | 3856 | NOT_RUN |
| 47978271106 | 16135046001 | 074-isolated-perf-BEL | sha256:71a5dbe0e0aa33de719347e2a5fd5b1ee584cf2ed4460111bc00113a28b960f1 | 5161 | NOT_RUN |
| 47978271106 | 16135037025 | 074-matrix-ITA-Chuva intensa-42 | sha256:46ad4c0372c57523b887655bc3f6da4c19e2171517a303ea7e485867928079a9 | 3861 | NOT_RUN |
| 47978271106 | 16134876908 | 074-matrix-SIN-Seco-123 | sha256:f5dda72093d2114138681dc00f4ccc6e4d9a4b8bbba4c5e7931f201bbb8b4e2c | 3858 | NOT_RUN |
| 47978271106 | 16134792233 | 074-matrix-BEL-Chuva intensa-123 | sha256:0d37f845df1847a8d53b5e76bf6a819cf5956a2198ce4f617c4ffa4f13a07bea | 3861 | NOT_RUN |
| 47978271106 | 16134588452 | 074-matrix-ITA-Seco-123 | sha256:dfb9a46d3d7033461d6e9b36eb04af1614ef2adcff5475303162a6bd9f1e78d7 | 3877 | NOT_RUN |
| 47978271106 | 16134576246 | 074-matrix-SIN-Seco-42 | sha256:ba232f4a7dd380c06c61587d002c1e81f7863b84e91c7388ff9e8e41308faa2c | 3882 | NOT_RUN |
| 47978271106 | 16134567424 | 074-matrix-JPN-Chuva intensa-123 | sha256:7486b84a199b9aa422c0a0056ef480d248358558cb8fc083b3e0aaa305a14661 | 3911 | NOT_RUN |
| 47978271106 | 16134513357 | 074-matrix-SIN-Chuva intensa-42 | sha256:8cc1799ae2a4d271baaa7502e8f82cdf33ec6e5212fce0a1b688c569ad080f9f | 3897 | NOT_RUN |
| 47978271106 | 16134512595 | 074-endurance-JPN-full | sha256:2042b0651cfd49ff797322fc69fb4011ff47044431ed23c284643901e568a5ae | 3818 | PASS |
| 47978271106 | 16134503711 | 074-matrix-JPN-Seco-42 | sha256:faeda7d219b40ef68dc83a91ffdea90d4874aea14dccdb269f99757476db226a | 3912 | NOT_RUN |
| 47978271106 | 16134438552 | 074-matrix-MON-Chuva intensa-42 | sha256:dc061c6d6d8be4ada49354238007b835c57d0d7dcfc1f62db5b05b156d94ebd8 | 3881 | NOT_RUN |
| 47978271106 | 16134242245 | 074-isolated-perf-MON | sha256:55390db5fe82333fed9720bb69ab0550994ffcd29fb361f99bfd7219d94fe619 | 5023 | NOT_RUN |
| 47978271106 | 16134153410 | 074-isolated-perf-GBR | sha256:9dbec134979a86e8aeebb4b168b2b2606743a87c6e5c507ecb385bbe73f21cde | 5243 | NOT_RUN |
| 47978271106 | 16134149711 | 074-matrix-ITA-Seco-42 | sha256:c45af75bcad60cb91eaf7e4e878c5f40e73f7825b9e9a44f5748df98606e1713 | 3864 | NOT_RUN |
| 47978271106 | 16134073259 | 074-matrix-GBR-Chuva intensa-42 | sha256:456338e46fcfbac77df8a9a5bdbf3f1268e4397b562fbda93277e70cdf6890c0 | 3886 | NOT_RUN |
| 47978271106 | 16133773183 | 074-matrix-SIN-Chuva intensa-123 | sha256:108aa44dacbf7431394a765c84b5aa6cb18ae26b18935ebb4cf0c9067ded5d20 | 3868 | NOT_RUN |
| 47978271106 | 16133674031 | 074-matrix-MON-Seco-123 | sha256:1217bb896802ca78f95658579aec384a62689c5db590b627580ee575a7e82d46 | 3906 | NOT_RUN |
| 47978271106 | 16133574860 | 074-matrix-GBR-Seco-42 | sha256:f16349a88942c467b78619accc6272374d9169748cb7f314394fd3d28a7456a1 | 3898 | NOT_RUN |
| 47978271106 | 16133513082 | 074-endurance-GBR-v21 | sha256:09fd77434daff9572aa6c2dec0a544bcbadc26f6f64e0b7e85f451467c10fbca | 3604 | PASS |
| 47978271106 | 16133358689 | 074-endurance-ITA-full | sha256:d167d372e5a0fb2e29457245547db5253e97ced70e9b9e258fa6b2b29dda29a0 | 3794 | PASS |
| 47978271106 | 16133228721 | 074-isolated-perf-SIN | sha256:739de1a93dda67a561055f45f0fdbb52aed81ff7dd46bf4f4de26aa9c46c9807 | 5243 | NOT_RUN |
| 47978270761 | 16135515672 | 0731-matrix-GBR-Seco-42 | sha256:ef862dbc1c99cc46153766702db0c8a8dc04a150da6df4c33317944dd69fbeeb | 3857 | PASS |
| 47978270761 | 16135355424 | 0731-matrix-ITA-Seco-42 | sha256:023c9cf9e09c09959edc3ae4002e6814f0fbce655384370c6e734cc12c1d8989 | 3858 | NOT_RUN |
| 47978270761 | 16135025560 | 0731-matrix-BEL-Seco-42 | sha256:ab0e8ee7b9b64d98f36b81bd7712918c7bde3294e21304727ed5669a79efa2fd | 3855 | NOT_RUN |
| 47978270761 | 16134851438 | 0731-matrix-ITA-Chuva intensa-42 | sha256:3b0319c87e025e582de06daaa3658f3057bc71d8042a11f34f5048cb7936e1ab | 3859 | NOT_RUN |
| 47978270761 | 16134691896 | 0731-matrix-BEL-Chuva intensa-42 | sha256:22b5400fe46cf5fac02d51eb43c631432bdeab2ea9e4b9b01f63e959c07d973b | 3857 | NOT_RUN |
| 47978270761 | 16134592384 | 0731-matrix-GBR-Seco-123 | sha256:7667b8d979937af5b9b2c641b813373f79e03c9574baa20a724a31f47a37de68 | 3854 | NOT_RUN |
| 47978270761 | 16134465894 | 0731-matrix-MON-Seco-42 | sha256:515c908aa74757ac0e8015f72aa511360741a6c079289c8430bc3de955645253 | 3856 | NOT_RUN |
| 47978270761 | 16134440964 | 0731-matrix-MON-Chuva intensa-123 | sha256:b21d78d18f4d76f8722f445ce5bc0b24b1418ca3eb1adbaf56ef970a095887ff | 3859 | NOT_RUN |
| 47978270761 | 16134225775 | 0731-matrix-GBR-Chuva intensa-123 | sha256:22de018060fb018b26f26897cb7f1bc128f7b88a9518c5c1ed71ace6a8b8a165 | 3865 | NOT_RUN |
| 47978270761 | 16134205318 | 0731-matrix-BEL-Seco-123 | sha256:e72fe680bd0e258d46f1ab9dc41d0d6c2187e3d59c9d3390266e3ef7cc77f925 | 3859 | NOT_RUN |
| 47978270761 | 16134168783 | 0731-isolated-perf-ITA | sha256:355e01524dd7a71444a03884fc188a734b8537fec8fe5fbe646e83fe5f05f21c | 5159 | NOT_RUN |
| 47978270761 | 16134150275 | 0731-matrix-MON-Seco-123 | sha256:27e50637c3ba036f0e72b42d17c357ae073a999b551c625c4ab64ddd67938d4b | 3855 | NOT_RUN |
| 47978270761 | 16133980890 | 0731-matrix-ITA-Seco-123 | sha256:154837030c44e1392ca651272175eb15acf440138caa94c53bf27cb3b9f6f3f3 | 3858 | NOT_RUN |
| 47978270761 | 16133803790 | 0731-matrix-SIN-Chuva intensa-42 | sha256:50343689a9af873c875a091132e5e7c449729c0c17e3fdbe57bfcf8d32c427cd | 3863 | NOT_RUN |
| 47978270761 | 16133761560 | 0731-endurance-v21 | sha256:31eb3bfdaefe96073405b750b88467e66b1e2ed1503689def196508285faf505 | 3565 | PASS |
| 47978270761 | 16133644837 | 0731-isolated-perf-BEL | sha256:c9a7bbe78b5d3eafeb92c3c838fba998da622bccb28706e6848f1e7afdd2cd2f | 5135 | NOT_RUN |
| 47978270761 | 16133465694 | 0731-matrix-SIN-Seco-42 | sha256:a7d63db2873147797a74224f36b4f19a02e8382e552e30d34decb91521d7b28d | 3861 | NOT_RUN |
| 47978270761 | 16133329927 | 0731-isolated-perf-SIN | sha256:195aa8ff71f218d0952fc01cb584ab2ed6929524ae6bf2f967feb917fbe3169c | 5148 | NOT_RUN |
| 47978270761 | 16133282870 | 0731-matrix-SIN-Chuva intensa-123 | sha256:bd60d3720a16b054c13540fa9e48f79187493d3e29374798c0fbd038e10bfa93 | 3860 | NOT_RUN |
| 47978270761 | 16133174777 | 0731-matrix-MON-Chuva intensa-42 | sha256:96ff3a3754dc27788fcd9b4dda1de75f8a66f59ae4b21b506e9a459dcd804349 | 3860 | NOT_RUN |
| 47978270761 | 16133073369 | 0731-matrix-ITA-Chuva intensa-123 | sha256:a768a9ab92b68ccc6f1c95a1621f79324910973618f5eb557c35cca9f7ae8afa | 3863 | NOT_RUN |
| 47978270761 | 16132764088 | 0731-matrix-SIN-Seco-123 | sha256:6dd29d64f77780d07a67996be32cace4ef3cbc5f29393d31e969c8d437f22112 | 3857 | NOT_RUN |
| 47978270761 | 16132661702 | 0731-endurance-full | sha256:fbc8ddb66b05ce6ea33bd1ed91c81789f881b84d48589f950eac13234aa487fc | 3764 | PASS |
| 47978270761 | 16132502711 | 0731-isolated-perf-MON | sha256:7e39a2b68ebee8b1058de5a00bed71a344cc781f08ac1b02d4e4ddf5a571964f | 5152 | NOT_RUN |
| 47978270761 | 16132484801 | 0731-matrix-BEL-Chuva intensa-123 | sha256:e9993ce7278befe2908e5ea2796b9398f557ca8afc2e0d1ebec7c56804ff2256 | 3862 | NOT_RUN |
| 47978270761 | 16132124782 | 0731-isolated-perf-GBR | sha256:e931df0d625eac9b13a2c3eefb1bee4e223d84b041d109f7af59d9533aba443c | 5133 | NOT_RUN |
| 47978270761 | 16131754242 | 0731-matrix-GBR-Chuva intensa-42 | sha256:9a0999557fca73664fc30da0bd86af93f4d00cb20bbea9045d343dd359976a5c | 3864 | NOT_RUN |


## DCR.01.3.7 — independent receipt closure (2026-12-08)

Supersedes the 16/148 independent ZIP audit snapshot above. All 132 remaining directed artifacts downloaded via the official artifact endpoint. All 148 original directed ZIP files present, Python 3.13.5 zipfile.testzip returns None for each (148/148 CRC PASS). SHA256 computed over original ZIP bytes, size checked against exact GitHub catalogue via sorted ASCII manifest lines `artifact_id:sha256_without_prefix:size_in_bytes\\n`, 148 unique entries, 12162 bytes, manifest SHA256 `5262565e8fc43b5c833f679aa1b92fe70b303f4be5e78ed1e9ac747c91b413b2` identical for independently computed local records and published catalogue (separate implementations; JS SHA256 abc known-vector check PASS). Thus all 148 catalogue ID/digest/size tuples match. All previous NOT_RUN entries in the historical catalogue are superseded by ZIP integrity and log marker audit PASS, without changing old evidence.

175 non-import logs inspected: all contain anchored success markers (including APEX 0637 PASS), zero detected anchored SCRIPT ERROR / Parse Error / ERROR / *_FAIL lines. 146 import logs inspected, zero detected SCRIPT ERROR / Parse Error / ERROR lines. 108 parseable JSON report records containing failures arrays, all empty. 16 tactical summary JSONs status PASS and checkout exactly `f3464ef3ec50e14c67ca8df49557b7d6e2337440`. These checks are receipt/content validation, not a new execution, exhaustive semantic validation of every metric, or subjective review of images. P15 captures not visually certified. No actual new runtime or gameplay change.

Current GitHub read-only recheck: main `c4ee5c994848148e380e33ee68ab6383eb0d7ecd`; #256 exact original head/merge unchanged, two pages 179 unique checks: 150 success, 29 skipped, zero failure; #260 exact original head/merge unchanged, 2 success and 3 owner-comment-only skips; #213 head `d8752f57dbbb554bd46ee1172d32c55f42fa8da4` unchanged and draft/unmerged. Prior FAST receipts #256 and #260 retained. 1037 distinct historical unit tests and 36 profile controls preserved, not represented as newly rerun. No new regressions observed that justify code changes.

Gate: technical directed CI and independent receipt audit PASS. Overall DCR.01.3.7 certification remains BLOCKED/INCONCLUSIVE pending resolution of original mandatory owner/manual requirements and unavailable original DCR.01.1 report (documented in #255); CodeQL opt-in/license not verified, official manual dispatch not available through current connector, personal host explicitly prohibited, warm-cache runtime not separately repeated, complete JS supply-chain/source-to-bundle attestation not demonstrated, Bandit advisory findings not waived. Do not count optional or owner-only checks as failures or assume they are mandatory without the original gate. No claim of complete security attestation. No merge, no FULL, no personal runner, no #213 change, no DCR.02.


## DCR.01.3.7 — acceptance provenance and cache integrity controls (2026-12-08)

Read-only source reconciliation: complete untruncated tree of historical #213 head d8752f57dbbb554bd46ee1172d32c55f42fa8da4 and current #259 checkpoint; original DCR.01.1 report not present in those trees. Repository PR/issue search (13 DCR PRs, 0 DCR issues), exact branch-name search infrastructure-dcr01 in Simulation, Engineering Lab, Foundation and Architect (no result), Simulation commit search DCR.01.1 (no result), project/library search and local APEX_MEMORIA_TECNICA_2026-12-06.zip inventory (10 entries, no matching DCR report or literal DCR.01.1/infrastructure-dcr01 in eligible text members) did not recover original report. Search absence is not proof of deletion. No reconstructed report represented as original.

Recovered actual DCR.01.2 frozen experiment in docs/research/DCR_01_2_AUDIT_CHECKPOINT.md, and DCR.01.3.1/2/3/4/5/6/7 checkpoints at exact prior #259 head. Frozen DCR.01.3 gate: detect all seeded faults, accept valid controls, no deletion of existing coverage, measure runtime and false positives. Recorded APEX detector 6/6 seeded faults and 5/5 original valid controls, 17 local and hosted detector tests, 7 preflight, 12 tier tests. Recorded actual Actionlint 3/6 and Zizmor 4/6 (includes malformed-input rejection) on frozen faults, different diagnostic scope; do not misstate either external tool as covering all faults. Original detector timing 0.009 s for 10 unit methods and 0.186 s one local archived Simulation audit; comparative external timings not established in recovered reports. Frozen fixture results do not prove universal zero false positives. Historical #213 47 workflows/24 compiled recognized heredocs (expanded detector), 2 mutable references at exact historical tree; earlier reported 22 blocks/4 refs/3 tests not independently recoverable as the original run. No claim of original report recovery.

Exact #256 head 8d350777d5f1d2ebb4bcb948a0d148b3b0f577d5 security workflow inspected: title states CodeQL optional, trigger workflow_dispatch, condition explicitly requires APEX_ENABLE_CODEQL == 'true' and owner confirmation of license/availability. CodeQL NOT_RUN, opt-in state unknown; no change to variables/permissions. Bandit exit 1 is explicitly advisory, >1 scanner failure; retained 64 findings and 26 unit tests from hosted reproduction, not a clean scan. GdUnit4 and visual workflows also dispatch-only; prior exact job-body reproduction evidence is valid within that scope, not original dispatch receipts. Branch protection GET returned HTTP 403 integration permission; effective branch rules endpoint rejected by connector. Therefore actual owner-level required check policy not verified. No new mandatory gate inferred solely from an optional tool; no existing owner gate waived. Full source-to-bundle reproducibility not proven and must remain disclosed, not presented as completed.

New local cache verifier experiment, Python 3.13.5 + bash -e -o pipefail, exact candidate root composite blob 2f3d2b26ed715782ea30b9ea4e022dcfc2aee879, provenance blob 252f870b347b021135319c446959578e088218e9. Root cache key includes binary digest; install conditional on cache miss; checksum and --version step is unconditional following install/cache. Reproduced its two shell lines with only path substitution to isolated temporary directory (no GitHub cache service, no personal runner). Original supplied Godot archive SHA256 cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4, CRC clean, extracted binary SHA256 8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e. Five controls:
| Scenario | Exit | Expected result |
|---|---:|---|
| Original binary | 0 | PASS, Godot 4.7.2.stable.official.ed1daf0bf |
| Repeat on same binary | 0 | PASS, same version |
| Substituted executable with side-effect sentinel | 1 | rejected, sentinel absent (not executed) |
| Missing file | 1 | rejected |
| Original binary with one byte changed | 1 | rejected |
5/5 local controls, 2 positive/3 negative. Temporary directory cleaned. Does not establish real hosted cache-hit restoration, actual Actions cache service operation, full GdUnit warm-cache run or performance comparison. New controls separate from historical 1037 tests and 36 profile controls.

Final read-only recheck: main c4ee5c994848148e380e33ee68ab6383eb0d7ecd; #256 exact head/base/merge unchanged, 179 unique checks 150 success/29 skipped; #260 unchanged, 2 success/3 skipped; #213 head unchanged, draft/unmerged. Prior 148/148 receipt audit preserved, no new CI run, no new code changes. Technical CI and receipt gates PASS; additional local checksum integrity controls PASS; original DCR.01.1 exact provenance and effective owner mandatory policy remain unverified, comparative linter runtime not demonstrated. No promotion, no merge, no FULL, no DCR.02. Overall integral certification remains INCONCLUSIVE/BLOCKED, not a new demonstrated regression.


## DCR.01.3.7 — original scope reconciliation and linter timing recovery (2026-12-08)

Historical conversation context recovered from 2026-12-06/07: initial DCR.01 intent was deep infrastructure/workflow audit, differentiate absent vs approved, preventive CI protection, then DCR.02 reproducible Python environment. Historical DCR.01.1 report was described as 47 workflows, 22 Python blocks, 3/3 tests, 4 mutable references across two workflows, zero recognized syntax errors. User requested independent reconfirmation. This is reported conversation history, not an exact SHA-bound receipt. Original file/commit/branch not recovered; later exact #213 inventory remains 47 workflows, 24 compiled blocks under expanded detection, 2 mutable occurrences. Do not replace historical figures or claim the original evidence was recovered. Full JS source-to-bundle, real warm cache service and personal-runner execution were not identified as mandatory in recovered initial context; later checkpoints explicitly retain transitive/runtime limitations, no waiver or retrospective modification.

Repository policy recovered using GET /rulesets?includes_parents=true and GET /rulesets/27409587: one active branch ruleset, default branch condition, rule copilot_code_review (review_on_push false, review_draft_pull_requests true), no bypass actors, current_user_can_bypass never, no required_status_checks rule. GET /branches/main shows protected true, legacy protection enabled false and enforcement_level off, contexts/checks empty. Direct legacy protection endpoint still previously 403. #256 review list empty at observation; commit combined legacy status pending with zero status entries, separate from 179 check-run API records. Policy read-only, no change, no bypass, no claim of Copilot approval or permission to merge.

Recovered original hosted linter artifact in previously authorized private lab (private run details remain in private workspace), 38,397 bytes, SHA256 cf53a8aef0fff072f4bf85ccbeae65ce209a25251ada9711a32336630d37450a, matches prior recorded digest and official artifact metadata, ZIP CRC PASS. Python read original fixtures.json, corpus.json, unit-tests.json; inspected exact harness source (run() measures time.monotonic() around subprocess.run). The 11 original fixture records reconfirm APEX 6/6 expected diagnostics and 5/5 valid controls clean; Actionlint 3/6, Zizmor 4/6 including parse rejections. Zizmor also reports separate checkout credential concern on fake pin control; not counted as APEX false positive or suppressed. No fresh linter execution in this session.

| Tool | Original 11 fixtures median ms | Min/max ms | Sum ms | 129 public corpus median ms | Sum ms |
|---|---:|---:|---:|---:|---:|
| Actionlint 1.7.12 | 4.069124 | 3.654310 / 4.735873 | 45.020099 | 4.396860 | 548.736367 |
| Zizmor 1.20.0 | 33.549357 | 5.591493 / 37.000292 | 321.029347 | 34.653059 | 4515.669683 |

129/129 public YAML mappings valid and Actionlint rc=0. Detector hosted unit tests 17/17, unittest output 0.010 s, subprocess elapsed 0.081052 s. Earlier local single 43-workflow archive detector audit 0.186 s remains historical; original harness did not individually time audit() for the fixtures/corpus, so no like-for-like detector speedup or repeated benchmark claim. Actual external runtime measurements recovered, no fabricated comparative measurements. No private source or individual private diagnostics published.

Final GitHub read-only recheck: main c4ee5c994848148e380e33ee68ab6383eb0d7ecd; #256 head 8d350777d5f1d2ebb4bcb948a0d148b3b0f577d5 and exact merge f3464ef3ec50e14c67ca8df49557b7d6e2337440 unchanged, 179 unique checks 150 success/29 skipped. #260 head 7ebb002ac958a9a4cc85926af2956672aef5edad and merge a24461bb424852d6afead5cb03dd0c1c1f52dc42 unchanged, 2 success/3 skipped. #213 head d8752f57dbbb554bd46ee1172d32c55f42fa8da4 unchanged, draft/unmerged. Preserve 1037 historical distinct tests, 36 profile controls and 5 separate checksum controls, 148 original directed receipts. No new regression or need for code edits.

Technical scoped workflow/receipt/fixture evidence PASS; policy inventory recovered, external linter timing recovered. Historical DCR.01.1 provenance remains INCONCLUSIVE, no original exact receipt; later stated complete transitive attestation and actual hosted warm-cache runtime remain unproven. CodeQL explicitly optional/NOT_RUN and owner authorization not bypassed. No universal security or production certification, no reduction of criteria, no merge, no FULL, no personal runner, no DCR.02. Do not endlessly rerun unchanged successful matrices to resolve missing historical provenance. Distinguish missing documentation and unproven extended assurance from an actual failed regression.


## DCR.01.3.7 — original DCR.01.1 receipt recovered; upstream rebuild evidence (2026-12-08)

Supersedes all earlier historical-provenance NOT_RUN/INCONCLUSIVE statements. Original report located by enumerating all 49 PR #213 commits rather than relying on branch/commit search. Original commit f56fc27423ea5d3f46f78869f65f3d89b5f18f62 (2026-12-06T16:11:33Z), tree 39de38758cdf4b1abeaa535ad14f1f17e9cea525, adds infrastructure-dcr01 job to .github/workflows/apex-metric-geometry-research.yml, blob 535ae18c35c2dc86c431124ddd28cbc7cd627612. Original run 47671519362 job 146151501518 conclusion SUCCESS: https://github.com/Jugadru/APEX-Simulation/actions/runs/47671519362/job/146151501518. Log explicitly checks out merge ee898bf974782c28e1e2d828a17c8208759c237f; independent Git commit API verifies ordered parents 0c282db61ce011596bde132d030dcaea9b89547a and f56fc27423ea5d3f46f78869f65f3d89b5f18f62, same tree as candidate head. Historical commit check pagination 100+69 unique checks, 145 success/24 skipped; not a new execution.

Original APEX_DCR01_REPORT JSON: Python 3.14.4, 47 workflows, 22 recognized PY heredocs, 3/3 self tests, errors empty, four mutable references in two files. Scope explicitly exact PY heredoc form only, not full YAML validation or scheduling proof. Original script gates missing four expected files, unterminated heredoc and Python AST errors; mutable references reported, not a fail condition. Later commit d6fb4e28c2bd75799066718ab0e596b46851f0d6 changes Valencia setup-python@v5 and upload-artifact@v4 to exact SHAs a26af69be951a213d495a4c3e4e4022e16d87065 and ea165f8d65b6e75b540449e92b4886f43607fa02. #256 candidate security workflow pins both CodeQL init/analyze to 915412ff23e8b7659517e607487dbeae018f2934; does not modify #213. This explains historical 4 vs later 2 mutable occurrences; expanded detector recognizes 24 instead of 22 blocks.

Independent byte provenance: complete untruncated base and merge trees confirm 43 base workflows, 47 merge workflows, 42 unchanged and five added/modified. Python zipfile CRC PASS on original project archive with ZIP comment exactly 0c282db61ce011596bde132d030dcaea9b89547a; independently compute SHA256 of all 42 unchanged workflow bytes. Sorted ASCII manifest `path:sha256\\n` hash 3e3c218e7a3a7a7bb7c2e39a6d176f2933b01675e60137ba2d3b39fba1beb3aa matches 42 original log entries. Five changed files fetched at exact merge, each SHA256 matched original log via independent JavaScript SHA256 implementation (abc known-vector PASS). Thus 47/47 workflow byte digests independently verified. All-47 sorted manifest SHA256 f71dd76c82f357c917486d42c77f60a3d9544df351b82cf112d45cb57a231e8e. Original JSON payload SHA256 b979c82f984e7376bef56ff68b34505d95e1f64d55a2da57bff4081499db4694. Original raw payload preserved below, not a reconstructed historical result.

### JavaScript supply-chain evidence

Re-downloaded prior isolated static artifact, SHA256 25d17d6b4e8f553d061fd2691696904a17e6fd6eedc7e69eb460455b251eca63, CRC PASS, 7 lockfile and 9 exact bundle-byte receipts intact. Seven exact upstream package.json and complete dist trees reviewed, source build scripts inventoried, and seven lockfile blob identities match prior receipt. All 4355 non-root lockfile entries (810 nondev, 3545 dev; entries not unique packages) resolve to HTTPS registry.npmjs.org and have syntactically valid SRI: 4337 SHA512, 18 SHA1 (2 runtime and 16 dev in github-script). Weak runtime entries balanced-match 1.0.0 and concat-map 0.0.1; lockfile SHA1 is a limitation, not proof of actual compromise or demonstrated defect in the pinned bundle. Fourteen entries declare install scripts (2 runtime, 12 dev); runtime ones @parcel/watcher 2.6.0 and unrs-resolver 1.12.2 in setup-godot. No npm tarballs independently authenticated here, no changes to upstream dependencies.

| Action | Pinned revision check-dist run/job | Exact check result | Step detail |
|---|---|---|---|
| actions/cache | 28055002616 / 83054992166 | SUCCESS | install, rebuild, compare all success |
| actions/github-script | 24216825913 / 70699255503 | SUCCESS | step metadata unavailable |
| actions/upload-artifact | 37604537388 / 112736700372 | SUCCESS | install, rebuild, compare all success |
| actions/checkout | 29604990556 / 87965952027 | SUCCESS | step metadata unavailable |
| chickensoft-games/setup-godot | 36887329838 / 110453875059 | SUCCESS | step metadata unavailable |
| actions/setup-dotnet | 41567496765 / 125692447009 | SUCCESS | install, rebuild, compare all success |
| dorny/test-reporter | 37124172493 / 111206028019 | SUCCESS | install, rebuild, compare all success |

All seven exact job head SHAs matched pinned revisions through official run-jobs metadata. Source check-dist workflows read at exact revisions. Checkout, github-script, upload-artifact, test-reporter compare git diff ignoring end-of-line whitespace; setup-godot ignores all whitespace; cache/setup-dotnet use shared upstream workflow @main, exact historical reusable implementation not recovered, successful named steps retained. These are upstream build-consistency receipts, not independent byte-for-byte rebuilds or universal supply-chain attestation. Original upload-artifact check history includes failed earlier build attempts and later successful attempts; check-dist success independent, no deletion of upstream failures. Local Python probe Node v22.16.0/npm 10.9.2, no npm cache, DNS lookup failed for both GitHub and npm registry. Cannot independently rebuild in that local environment.

One isolated hosted reproduction experiment submitted to existing authorized private lab, distinct from production PRs; seven separate upstream source builds only, no racing matrix, no personal runner. Inherited 33 workflow triggers inspected; no personal runner on this exact research push. Experiment uses verified pinned setup-node action, exact source/lock identities, npm ci --ignore-scripts, clean environment, no private checkout, non-root build in isolated network namespace after explicit probe, compare exact SHA256/size/file sets in dist. setup-godot upstream build uses Node20 (not action runtime); other six Node24. New experiment commit and raw receipts remain in private workspace. At observation queued, independent byte-equivalence NOT_RUN; upstream successful checks not counted as that experiment. No full source-to-bundle or warm-cache completion claimed.

### Current integration baseline changed during audit

Current main now 204176a9bff18489279a241ce849d21ee7bff539, two commits ahead of c4ee5c994848148e380e33ee68ab6383eb0d7ecd, PR #261 Staff Bridge 0.5. Five changed paths: .github/apex-quality-suites.json, docs/APEX_STAFF_HUMAN_MARKET_05.md, scripts/core/staff_human_market_index.gd, scripts/garage.gd, tests/staff_human_market_05_test.gd. Zero path overlaps with #256 45 paths or #260 two paths. PR metadata still reports original base/merge and head; #256 179 unique checks 150 success/29 skipped, #260 2 success/3 skipped, original receipts valid only for their tested SHAs. No claim of current-main merge certification. #213 exact head remains d8752f57dbbb554bd46ee1172d32c55f42fa8da4, draft/unmerged. #259 append-only. No candidate rebasing, duplicate broad CI, promotion, merge, FULL, personal runner or DCR.02. Preserve 1037 historical distinct tests, 36 profile controls, five checksum controls, 148 directed receipts. Original historical provenance gate PASS; scoped prior technical evidence PASS; new exact-base integration and independent bundle experiment remain pending/inconclusive. No new game regression demonstrated.

### Original report payload (verbatim JSON from original hosted job)

```json
{"runtime": "3.14.4 (main, Aug 20 2026, 10:41:58) [GCC 15.2.0]", "self_tests": 3, "inventory": [{"file": ".github/workflows/apex-aero-wake.yml", "sha256": "832ec97ac1d06062ca8bbd1167d2b94ddc8bdf0d588ae75334071a0c3c64841e", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-benchmark-ab.yml", "sha256": "c2e9c78e71add2c1312094c9cd658e81eaf81226d0de599f9f162e73ad246600", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/apex-benchmark.yml", "sha256": "ed56736d4f963e0f4a02f65efaac86d98b4f579eff5997d472cf999a0cda1037", "python_blocks_checked": 2, "mutable_action_refs": []}, {"file": ".github/workflows/apex-braking-intelligence-0731.yml", "sha256": "f4c62d32008ac01aa09ea4cf74e003d708577d9b5319e723d2d13ddd17acbfe7", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/apex-capturas-ci.yml", "sha256": "ee756521b16ea327c3af0bd028756cbfaad9ecd493fbfb822ab1b2a66e3610d3", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/apex-competitive-traffic.yml", "sha256": "896bc003b9c21378ad33f0e91206b5d49fdee4be723d5916967072540a949838", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-corner-battle.yml", "sha256": "14138a01774c180a53af26c2831b57badfea4dfaf00a5bfa36e7ca4fe6156866", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-driver-error-0921.yml", "sha256": "6dcc131bfdbe60582b93035b9668b777ef0b576df551b9d4202039fbf370bab5", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-driver-hud.yml", "sha256": "a32c419283d6c0cfbc4f563419366d8f4ea2c658b239ff812298a7d40feb8499", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-driver-traffic-0920.yml", "sha256": "259dd9350e81cc9e8999b6c1b9a339580572df2883ae4c7fc8bfc582c80b48c5", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-endurance-ci.yml", "sha256": "bf999dbb768ea5359f3902b246f0508d5bd95fa4a94fd16e60c10c3cbd4a80bf", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/apex-export-desktop.yml", "sha256": "ac476374178af3533d4edb33f5cecb7c51e74563a36b903e09a3cb6c3c5af3e0", "python_blocks_checked": 2, "mutable_action_refs": []}, {"file": ".github/workflows/apex-gdscript-toolkit.yml", "sha256": "24ebc5c9cbac0cb1d6270a646111bfc5c07598c479ba5033c0d755abe366ec1f", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-independent-racecraft.yml", "sha256": "dc86876f8073d203db68422cafb75f9fd63f8be047914948a213002d2903a7c0", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-lab-command.yml", "sha256": "88f139095efdb42dc993d2756515ccf335e85326f3ba5471a4c1a32b8b6186d1", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-lab-graphics.yml", "sha256": "a8ce66098288bd29eb9079cab3ceba5ed523347a69802f40bea7fac2bfba4ad1", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-lab-history-evidence.yml", "sha256": "ca9eb153fdf95be01f0495f0ee830015c88a92e012499c1a1425200a9053c4d9", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-lab-release.yml", "sha256": "952679666b11989f7f85ccdb3cb9d00e9ce94348effb44883327b0579c4ac6ee", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-main-menu.yml", "sha256": "c7e5e210c084b4f1b4cb2566868a249d7a92429e24d4e8d4dd535bfe1951b1bb", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-metric-geometry-research.yml", "sha256": "901f3f950f814de2233b8decdbbe13b186d021259830bcd1d67dcf39acacc3f3", "python_blocks_checked": 2, "mutable_action_refs": []}, {"file": ".github/workflows/apex-natural-overtaking-038.yml", "sha256": "0a00711e52f3483ec77cf8d4aa7392e8d6218dad063a2f4a8b05f4bd9d013f8d", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/apex-navigation-hotfix.yml", "sha256": "fb7ae7a02df0e6f34d5f8a0356d4594ef3358e75985f811eed28505758407845", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-overtaking-preparation-073.yml", "sha256": "f5d55d3c4832e2449e4144483081379bf535892c4585545363144c7b08b05300", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/apex-pitwall-intelligence-ci.yml", "sha256": "72accd83ca5cfb98eee05f378c5485b5eb8be5b327f8b2e49184b364612cc445", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-quality-gate.yml", "sha256": "7dc6c5871708044fad80a552a7af838d663a6d9d8b6418d9c6376f9d65b62a6a", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/apex-race-engineer-0922.yml", "sha256": "e0d2c50d8f0dea0ba74c3d219ef259cfde9fddc58e3460aa0ae089ad6e11b0bb", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-race-intelligence-ci.yml", "sha256": "f986d67595e9e8a4a93fd392d85f8bd1107fa288cf6bb2ab207d79f5be00f9bf", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-race-motion-diagnostic.yml", "sha256": "146ce208dab54ab7ce6553f1537789019ee9b29385ac08d0cc800ebd09fa0134", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-race-traffic-hotfix.yml", "sha256": "e7627af6d109c4a1c803d5b4f17c480bd4a1a6b017ea39eb462ca9ff9dca2c7a", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-racing-completion.yml", "sha256": "71f0bb24e1b6476ac3c7d75c59debb3ac405a6f23b45b148ae64222dc2e4a60f", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-racing-line.yml", "sha256": "c8c0019d662a09c0c452c11db6d219509c9dfc73623b1af3009f5419d46ec61c", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-regressao-visual-ab.yml", "sha256": "d4dcb304ce37d6eed70a51c589cdf5fa1a421b2d5e05d8ec8d20b23463f2134c", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-release-v0731-desktop.yml", "sha256": "c8b575cc50c4d70c6f79798c1230ab57ae8a4ac930b349e4e3301d1b2bf4e22a", "python_blocks_checked": 4, "mutable_action_refs": []}, {"file": ".github/workflows/apex-saveguard-ci.yml", "sha256": "48866387820bf0ddb1185c49c7193685b4b2a649736dceec4eccc6a83653194b", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-scenario-matrix-ci.yml", "sha256": "a1eaa016100135e5aaf91f6eb3fdd041b68e963e17beaf05d59feb2bd0dcc643", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-season-preparation.yml", "sha256": "970f525a671ac67f9514b7e6b433f6cc924aa7a91ff329eee3fa92351ea0409d", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-seguranca-python.yml", "sha256": "2b01d3ccd9734c78167d94402d0a7fc108eb04b6470d54f4c2b98b1c9c3b8838", "python_blocks_checked": 0, "mutable_action_refs": ["github/codeql-action/init@v4", "github/codeql-action/analyze@v4"]}, {"file": ".github/workflows/apex-side-by-side-074.yml", "sha256": "182d4538b54d40908c6f3627812501e5a71db30dbc26813904e7a61045334a27", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/apex-tactical-coordination.yml", "sha256": "e971e0071f561ad4488ac3a3f581feffb027dcbe82a2e14957b7b05f4ca28ecb", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-traffic-mega-09201.yml", "sha256": "a488bf0836c5f03086b424e4b6407b1a9d87763f8f9b6587357bc1572af087ce", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/apex-visual-smoke.yml", "sha256": "4f949d4fecfe6b824de85532c81304dd9d3f4806f5f875a01c14f4dc763e1eab", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/gdunit4-ci.yml", "sha256": "35bef4a168ffa3f2a1967bb949446f221634c6fd0ac82f5be0ff3b08f2b7d656", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/godot-setup.yml", "sha256": "9f6fcf43bfff1130575fabd80094cdadc6ae8c08ab88c29cd5dbe9179746bb2b", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/native-core-experimental.yml", "sha256": "78b0e4da1c6e7302aeb211f47eb2517890d6db9ecf8ea1885c0a7fb0266a9367", "python_blocks_checked": 0, "mutable_action_refs": []}, {"file": ".github/workflows/valencia-orthophoto-039a5.yml", "sha256": "f01b69b9509d9f0a78a0528405ab1d3c4944834b2c1e338809472eafcb6d43ae", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/valencia-raster-039a51.yml", "sha256": "f18a18f6ab9f307e53c6015c6b22bc08ee8a914265f7541ab77f6709e72047a1", "python_blocks_checked": 1, "mutable_action_refs": []}, {"file": ".github/workflows/valencia-tiles-039a52.yml", "sha256": "535fc8adfc3fbce16e57e2161bd87b9d6aa75ffdd0b97344cc356b5fee8a7d8c", "python_blocks_checked": 2, "mutable_action_refs": ["actions/setup-python@v5", "actions/upload-artifact@v4"]}], "errors": [], "scope": "exact PY heredoc form only; not full YAML validation or proof of scheduling"}
```


## DCR.01.3.7 — isolated bundle reproduction partial results (2026-12-08)

Existing isolated experiment, no new workflow or rerun requested in this observation. Four of seven hosted jobs completed SUCCESS; three remain queued (checkout, upload-artifact, setup-godot). Actual four ZIPs downloaded, Python independently verified each official ZIP SHA256 and CRC and parsed receipt.json. Exact source/lock identity, all recorded steps rc=0, isolation.log DCR_ISOLATION_PASS, published and rebuilt full dist file maps equal by SHA256/size, no added/removed/changed files. Node v24.22.3/npm 11.19.1 for all four. Upstream npm ci with lifecycle scripts disabled, build nonroot with separate network namespace, no personal runner. No private run identifiers or raw private files published here.

| Upstream action | Rebuilt dist files | ZIP SHA256 |
|---|---:|---|
| actions/github-script | 1 | e7760c1de2e251fa5d5c92279cabc3e6642216eb462199ec6247540ee0f09ee2 |
| actions/cache | 8 | 3a5e7f6bd40ac36546900a6bb500156d9edda4c1706bf8662fa51f04027f84ba |
| actions/setup-dotnet | 4 | 6632c89189035d9ab83dbdfdbf3ebd46a5c9c42b115e19194baee96531c5d80f |
| dorny/test-reporter | 5 | 610f18d7ffffd567fe6cc6dacbfff138be02d2f57bf2ef1351c1390ede28a74d |

18/18 distributed files exactly equal, 4/4 completed builds PASS, 3 NOT_RUN (queued), no observed divergence. Also independently cross-checked all four rebuilt receipts against previous static artifact (SHA256 25d17d6b4e8f553d061fd2691696904a17e6fd6eedc7e69eb460455b251eca63, CRC PASS): four source and lock identity tuples and 6/6 previously pinned JS entrypoint SHA256/size match. This establishes reproducibility for these exact four sources in this experiment, not universal dependency safety. Remaining three builds and actual warm-cache hosted runtime not certified.

Current main remains 204176a9bff18489279a241ce849d21ee7bff539. Full untruncated Git trees compared for prior base c4ee5c994848148e380e33ee68ab6383eb0d7ecd, current main, #256 head and #260 head. Compared every non-tree path including mode/type/blob identity (2784, 2787, 2798 and 2784 entries respectively). Exactly five base changes, 45 CI candidate changes, two Lab transport candidate changes, zero pairwise path overlaps, all 47 candidate preimage entries unchanged on current main (including absence for added files). This is deterministic path-level compatibility only, not runtime certification of a new integrated tree. No new branch/PR or extra broad CI started pending isolated experiment. #256 and #260 metadata retain original base/merge, and #213 exact head unchanged, all draft/unmerged. Existing 1037 historical tests, 36 profile controls, 5 checksum controls and 148 directed receipts retained. No code change justified by observed results, no FULL, no merge, no DCR.02. Historical provenance PASS; independent bundle certification partial; new-base exact integration NOT_RUN. 


## DCR.01.3.7 — complete isolated bundle reproduction and current-base candidate (2026-12-08)

Supersedes partial 4/7 snapshot above. All seven original isolated hosted jobs completed SUCCESS, no rerun. Downloaded final three ZIPs and independently rechecked all seven in Python with SHA256 against official artifact catalogue, byte size and zipfile.testzip() (7/7). Parsed all seven original receipt.json files: exact experiment SHA, source SHA, lock Git blob and lock SHA256 matched previous static receipt; every recorded command rc=0; seven isolation.log files contain DCR_ISOLATION_PASS; exact published/rebuilt file maps equal by path, SHA256 and size, zero additions/removals/changes. All nine prior pinned JS entrypoint digests and sizes cross-checked against rebuilt maps. No tarballs independently rehashed beyond npm ci lock verification; no claim of complete security or reproducibility on arbitrary environments.

| Action | Exact dist files | Original ZIP SHA256 | ZIP bytes |
|---|---:|---|---:|
| actions/cache | 8 | 3a5e7f6bd40ac36546900a6bb500156d9edda4c1706bf8662fa51f04027f84ba | 2826 |
| actions/github-script | 1 | e7760c1de2e251fa5d5c92279cabc3e6642216eb462199ec6247540ee0f09ee2 | 2052 |
| actions/setup-dotnet | 4 | 6632c89189035d9ab83dbdfdbf3ebd46a5c9c42b115e19194baee96531c5d80f | 2457 |
| dorny/test-reporter | 5 | 610f18d7ffffd567fe6cc6dacbfff138be02d2f57bf2ef1351c1390ede28a74d | 2640 |
| actions/checkout | 3 | 9a0d7aa2221cb6c71b767c3413399eb1dd2d3aec1b3942aa20a01d7d96ef73d8 | 2064 |
| actions/upload-artifact | 4 | 896e4947366ce46bd9c6254ffe8a5c256c7f9fbed455ce5cc4a134d7a8395271 | 2466 |
| chickensoft-games/setup-godot | 2 | d10c102f76a70b207175571aa3d92629e93cff062dc2f3f3f6033d6488e3f4cd | 2838 |

27/27 exact dist files, 9/9 pinned entrypoints, 7/7 source+lock tuples, 7/7 isolation controls and ZIP receipts. Six builds Node v24.22.3/npm 11.19.1, setup-godot Node v20.20.2/npm 10.8.2 per upstream build configuration (not action runtime). Builds use npm ci --ignore-scripts and non-root isolated network namespace. Prior 18 SHA1 SRI entries remain documented, no modification or claim of modern strong integrity for those entries. Actual hosted warm-cache GdUnit execution not demonstrated; CodeQL optional NOT_RUN, official manual dispatch not available. Bandit advisories retained.

New independent draft integration PR #265 https://github.com/Jugadru/APEX-Simulation/pull/265 on exact main 204176a9bff18489279a241ce849d21ee7bff539. Reused all 45 exact #256 and 2 exact #260 blob identities and modes on current base, no deletions, no overlaps, verified complete resulting tree dcec18ea6e3d89416c01b0c36dd1c34e11ad5274 and all five staff changes retained. Single-parent candidate commit 8506be2b1b530aabb85c0381b752deb44ced7db3. Decision: one combined integration draft rather than duplicate two broad PR matrices; earlier independent PRs remain intact. No new workflow, no FULL label, no owner command, no merge. Lab workflow PR contract is hosted, owner-comment-only jobs guarded. Current observation PR head 8506be2b1b530aabb85c0381b752deb44ced7db3, base 204176a9bff18489279a241ce849d21ee7bff539, merge 81794541eb5b63d4b67e17c36efc0bd136da1f02, draft true; existing PR run observations [{"id":48093582915,"name":"APEX - Race Engineer 9.22 validation","status":"queued","conclusion":null},{"id":48093582753,"name":"APEX - Overtaking Preparation 073 validation","status":"queued","conclusion":null},{"id":48093582891,"name":"APEX Core 2 - Godot 4.7.2 CI","status":"queued","conclusion":null},{"id":48093583063,"name":"APEX - Racing Completion validation","status":"completed","conclusion":"skipped"},{"id":48093583046,"name":"APEX - Metric geometry research","status":"queued","conclusion":null},{"id":48093582752,"name":"APEX - Season Preparation Rework validation","status":"completed","conclusion":"skipped"},{"id":48093582875,"name":"APEX - Braking Intelligence 0731 validation","status":"queued","conclusion":null},{"id":48093582824,"name":"APEX - Racing Line Intelligence validation","status":"completed","conclusion":"skipped"},{"id":48093583131,"name":"APEX - Driver HUD identity validation","status":"completed","conclusion":"skipped"},{"id":48093583022,"name":"APEX - Competitive traffic multiseed","status":"completed","conclusion":"skipped"},{"id":48093582737,"name":"APEX - Race Traffic Hotfix validation","status":"completed","conclusion":"skipped"},{"id":48093582802,"name":"APEX - Race Motion diagnostics","status":"completed","conclusion":"skipped"},{"id":48093582796,"name":"APEX - Tactical coordination validation","status":"queued","conclusion":null},{"id":48093582688,"name":"APEX - Side-by-Side Dynamics 074 validation","status":"queued","conclusion":null},{"id":48093582774,"name":"APEX - Slipstream and Dirty Air validation","status":"queued","conclusion":null},{"id":48093582911,"name":"APEX - Main Menu Rework validation","status":"completed","conclusion":"skipped"},{"id":48093585013,"name":"APEX - Navigation Hotfix validation","status":"completed","conclusion":"skipped"},{"id":48093582868,"name":"APEX Lab Command Bridge","status":"queued","conclusion":null},{"id":48093582859,"name":"APEX - Independent Racecraft validation","status":"completed","conclusion":"skipped"}]. No current-base CI PASS inferred until exact receipts. 1037 historical tests, 36 profile controls, five checksum controls, 148 directed artifacts preserved. Seven independent rebuilds are new scoped evidence, not gameplay tests. #213 unchanged. DCR.02 NOT_STARTED; current-base certification pending. 


## DCR.01.3.7 — PR #265 exact current-base integration CI and cache experiment (2026-12-08)

Read-only PR #265 head 8506be2b1b530aabb85c0381b752deb44ced7db3, base/main 204176a9bff18489279a241ce849d21ee7bff539, exact merge 81794541eb5b63d4b67e17c36efc0bd136da1f02, tree dcec18ea6e3d89416c01b0c36dd1c34e11ad5274, draft/unmerged. All check-runs paginated (100+83, 183 unique): 151 success, 32 skipped, zero failure/pending/cancelled. 19 workflows: 9 success, 10 skipped. The 29 prior conditional skips recur plus three owner-comment-only Lab jobs (authorize/receipt/execute); no approval inferred from skip. Exact workflow and candidate blobs previously verified, no FULL label or owner comment. Official FAST, metric geometry and six directed matrices, plus Lab contracts PASS.

| Workflow | Run | Success | Skipped |
|---|---:|---:|---:|
| Core 2 FAST | 48093582891 | 1 | 0 |
| Metric geometry | 48093583046 | 1 | 0 |
| Overtaking | 48093582753 | 27 | 0 |
| Slipstream | 48093582774 | 31 | 2 |
| Lab Command Bridge | 48093582868 | 1 | 3 |
| Race engineer | 48093582915 | 13 | 0 |
| Tactical coordination | 48093582796 | 17 | 2 |
| Side-by-side | 48093582688 | 33 | 0 |
| Braking | 48093582875 | 27 | 0 |
| Ten conditional workflows | prior unchanged scope | 0 | 25 |

Original job logs independently checked: jobs 147573519330 (FAST), 147573518599 (geometry), 147573521850 (Lab), 147603621754 (hybrid) all checkout exact merge. FAST import PASS; track smoke 57 checks, performance 16 checks (headless CPU only), premerge 5 fixtures. Actual FAST ZIP, observation ZIP, geometry ZIP downloaded and verified SHA256/size/CRC; all five FAST fixture logs match receipt hashes and markers. Geometry PASS plus base/lateral_0/lateral_1/lateral_2 shard PASS markers. Observation exact checkout and Godot 4.7.2. Lab 51 tests OK, architecture 180 scripts/334 edges/0 cycles, 101 registered fixtures with none missing (existence only). Hybrid 60 comparisons, 5 fixtures, 16 jobs, 76 calls, 4 anchor boundaries and exact merge PASS. All 16 tactical ZIPs downloaded and independently verified SHA256/size/CRC against official metadata; all summary.json PASS and exact checkout. 19/150 original current-base artifacts independently audited; 131 remaining NOT_RUN, not conflated with historical 148/148 audited directed artifacts. New current-base catalog 150 unique unexpired artifacts, including 148 directed (geometry and six matrices) and two FAST/observation. Existing historical evidence retained.

Warm cache: isolated hosted lab experiment on exact merge, no production workflow or personal runner changes. Initial harness used upload-report false to avoid duplicate artifact name; strict reviewed profile correctly rejected upload field exit 64 before download/cache or runtime. Warm dependent job skipped. This is an experimental harness error, not a demonstrated production regression, and must not be counted as a cache restoration result. Corrected harness seeds verified binary using exact reviewed installer, SHA256 and version checks, pinned cache/save; separate hosted job requires empty path, exact cache lookup-only hit and unchanged full approved GdUnit profile (upload-report true). No guard relaxation, no duplicate report name. Corrected experiment submitted; seed queued at last observation, warm runtime NOT_RUN. Private run details remain in private workspace. No actual cache hit certified yet.

All prior 1037 historical tests, 36 profile controls, five checksum controls, 148 historical directed receipts and seven independent bundle rebuilds (27 dist files) preserved. Current-base official CI PASS within applicable scope; independent current-base receipt audit partial; real warm-cache runtime pending. CodeQL optional NOT_RUN, authenticated owner command not executed, Bandit advisories retained. No merge, FULL, promotion, personal runner or DCR.02. 

### PR #265 current-base artifact ledger

| Run | Artifact | Name | Official SHA256 | Bytes | Independent ZIP audit |
|---|---:|---|---|---:|---|
| 48093582753 | 16182499203 | 073-isolated-perf-GBR | sha256:346464a7b26a106607aa4b3333534ece0f2fd0f375b18f8d8b3902d6a37103d3 | 5213 | NOT_RUN |
| 48093583046 | 16182824989 | metric-geometry-research | sha256:0df0b0a01402f7a8a88a0bb68fbe916fb7f6afe6534f358bde43617feee6ad54 | 144203 | PASS |
| 48093582774 | 16182839774 | apex-aero-MON-Chuva intensa-2026 | sha256:a844933795c26180820432ee6dfec457614d6edb1118dd9b86ab549f5945bb4a | 4327 | NOT_RUN |
| 48093582753 | 16182924595 | 073-matrix-ITA-Seco-42 | sha256:4c11b382e89649ef3832264a17e7377d9977393f2a5b4d1744b5e08209215878 | 3893 | NOT_RUN |
| 48093582753 | 16183108986 | 073-matrix-MON-Seco-42 | sha256:cbbe858c51dcceb6cd2acd68907fb8d49e8ecbb877610171fdab30ecdc5c432c | 3891 | NOT_RUN |
| 48093582796 | 16183263013 | apex-grouped-production-anchor-traffic | sha256:6c727a0d3c611010fafde8bbd24c41daa31225782989b0350abf9b61b26e090f | 5475 | PASS |
| 48093582753 | 16183409817 | 073-isolated-perf-ITA | sha256:3760329768c1a5a494458c451dcc7494bdf152124f871e1f0fe3bad21ae7f01f | 5254 | NOT_RUN |
| 48093582796 | 16183464030 | apex-grouped-production-GBR-Seco-42 | sha256:5596936dab3d3be0c4ab4cc252be326c7eccdf5ef1c613fc76f64884991cbdeb | 6556 | PASS |
| 48093582774 | 16183559654 | apex-aero-p15 | sha256:373a8bf6683b7207ca2672b06fce0854104d74f314576fc734d62179c02394f1 | 19045016 | NOT_RUN |
| 48093582796 | 16183608787 | apex-grouped-production-MON-Seco-123 | sha256:94f1040a33abcc89ea8d0a4351cccc98b48354ffb9796987a0f9f3faf4337061 | 32949 | PASS |
| 48093582688 | 16183671714 | 074-endurance-GBR-v21 | sha256:5defcfca0dbf2073b43eac0c4bb6b6bc61ea18dfd5cd6f46fd911b51ebad4dfd | 3599 | NOT_RUN |
| 48093582688 | 16183789417 | 074-matrix-BEL-Chuva intensa-42 | sha256:c97e696233d5e7d934057da6ba1ce45fda1406c491b4ce791397d643a639cf8e | 3859 | NOT_RUN |
| 48093582774 | 16183794236 | apex-aero-GBR-Seco-2026 | sha256:4ce19f1ddffc3dc25cca5aa81968b15bc3e5c90fb9c5ac4e97b1b04b4812d169 | 21268 | NOT_RUN |
| 48093582688 | 16183887971 | 074-matrix-MON-Chuva intensa-123 | sha256:e70938db15be40114cb846c35e4d61f8c091884e8a0f4c46c4b7758fc0fa3149 | 3786 | NOT_RUN |
| 48093582753 | 16183989959 | 073-endurance-full | sha256:ef88502003d45fd84ac069a1e7b8b52c4b9f5b170014a343fb06f505231ddd9f | 3805 | NOT_RUN |
| 48093582753 | 16184028384 | 073-isolated-perf-MON | sha256:a27d493b78abb2e9852c5768923e2529e117202a6659af233832f1237efbc963 | 5228 | NOT_RUN |
| 48093582753 | 16184112569 | 073-endurance-v21 | sha256:6b626f8599afc28a817313a6f5fe0738adce97451672467288a0acfab0a53e1d | 3605 | NOT_RUN |
| 48093582753 | 16184169161 | 073-matrix-MON-Chuva intensa-42 | sha256:099937dacd2c475895700b376a685cdf4ab1e8abfd01fe1328438c02154103e2 | 3899 | NOT_RUN |
| 48093582891 | 16184179081 | apex-core2-ci-logs | sha256:e7d2abafb8d30a240bcb7f35ad5a6e793b4c2a64fc612f278a98fff8e5060291 | 14662 | PASS |
| 48093582796 | 16184183684 | apex-grouped-production-GBR-Chuva intensa-42 | sha256:c22e9fda88021aa297ab4bc5fae65e45c8696e54af23838f9b23f3630e6e3b01 | 6806 | PASS |
| 48093582774 | 16184194551 | apex-aero-ITA-Chuva intensa-123 | sha256:ccb72fb0afee9b2c4354b67e289d7d284cd8eea3b962cd496a38c70e19ffedd1 | 5105 | NOT_RUN |
| 48093582774 | 16184303018 | apex-aero-ITA-Chuva intensa-2026 | sha256:24d8c85f66fd03aab05c294252de677988850ec7811c858426e8bf27c6e2473a | 5109 | NOT_RUN |
| 48093582753 | 16184311354 | 073-matrix-GBR-Seco-123 | sha256:07bb325e2867990edf2dec2102fba64af5358023be022b72bf142f8d913cc9f6 | 3900 | NOT_RUN |
| 48093582774 | 16184352987 | apex-aero-ITA-Seco-42 | sha256:8d35287ddbdfbac23b568b8e7506c56efd50d705f97fa093b94ea10fa01d363c | 39596 | NOT_RUN |
| 48093582796 | 16184368701 | apex-grouped-production-anchor-mega | sha256:ed665bbba8481d7995733615e9f4c50b515634348883f856a41116b5836c7021 | 5890 | PASS |
| 48093582796 | 16184369093 | apex-grouped-production-ITA-Seco-42 | sha256:0b0867eafd31595d106e3354056c1e275c52263279f7b14747965305bdcd972b | 7627 | PASS |
| 48093582774 | 16184388481 | apex-aero-MON-Chuva intensa-7 | sha256:050434a73bf8309f5d22e51df2ed228049d286d0c9f5c367158a2a928c52f56f | 4794 | NOT_RUN |
| 48093582875 | 16184409020 | 0731-isolated-perf-ITA | sha256:f343f7988c4d47df671d167bbd889d824180f9660ff7504d355430d53d8e151d | 5159 | NOT_RUN |
| 48093582915 | 16184413102 | apex-engineer-GBR-Seco-42 | sha256:02f5b7e13f56df2fee89e1e7734f4ea2ad824f773b5e96ba40fddec7fe8e0f50 | 3510 | NOT_RUN |
| 48093582774 | 16184584692 | apex-aero-ITA-Seco-19 | sha256:6624c9506e7b97a1478831eb9d4fb7f5795132dca919195f56346310a19bc06a | 22472 | NOT_RUN |
| 48093582915 | 16184593286 | apex-engineer-GBR-Seco-123 | sha256:c15a2e1f38ad8ec686cee16411ba950f6310dacced531e6a9325668adc4ab126 | 3509 | NOT_RUN |
| 48093582753 | 16184606645 | 073-isolated-perf-BEL | sha256:e18865de9f36c030340cff4bb570759ac75164ee6cd6d1b993035a1a045662b1 | 5215 | NOT_RUN |
| 48093582774 | 16184622679 | apex-aero-GBR-Seco-123 | sha256:65cd516a76025cbb1aaf10e5333fc77bdaccd389bd8ee3eaf45aa1e4245925f5 | 20790 | NOT_RUN |
| 48093582915 | 16184630945 | apex-engineer-ITA-Chuva intensa-123 | sha256:33a30642f6a81da85519206df44ef563447a4beccc83900407e9d5334ee132d8 | 3515 | NOT_RUN |
| 48093582753 | 16184637480 | 073-isolated-perf-SIN | sha256:f6518873148b54a95c77280db44b6d6c3b449617141383928dc341969d368184 | 5230 | NOT_RUN |
| 48093582688 | 16184644779 | 074-isolated-perf-ITA | sha256:f743fb4ee33b8c62cf67fb08700cf32800d76131362fb4717f9bd7f9c7ea386e | 5232 | NOT_RUN |
| 48093582774 | 16184675121 | apex-aero-GBR-Chuva intensa-123 | sha256:a2f6803a8ed76d5a4922880a638092a03137a83bfc5e5f6a574ac59df350be57 | 5596 | NOT_RUN |
| 48093582774 | 16184729592 | apex-aero-GBR-Chuva intensa-19 | sha256:1387d3719bbad1c33bc8ea2606f612c0f96df2ef3295a1f6354293ec1f3d416f | 5578 | NOT_RUN |
| 48093582688 | 16184764297 | 074-matrix-JPN-Chuva intensa-42 | sha256:862414599a3c8b0596e29fad93ac7788cea308cad3d94a76d34555e023928cb2 | 3912 | NOT_RUN |
| 48093582796 | 16184797059 | apex-grouped-production-anchor-corner | sha256:a54e015c852070496bdca6dc976a7ac2341e79df7bc4fe648ecd4d6266bca9e9 | 7251 | PASS |
| 48093582688 | 16184797265 | 074-isolated-perf-SIN | sha256:f84eb23d549dfb11586bceb521401c9a3b8151dcaaee06a642ef4ed2b54095d0 | 5240 | NOT_RUN |
| 48093582875 | 16184823518 | 0731-endurance-full | sha256:22a029a60acdeb18f480e575a7e09fdb8553a3a832a59cd64c5ff5492c9511d2 | 3761 | NOT_RUN |
| 48093582915 | 16184870072 | apex-engineer-GBR-Chuva intensa-42 | sha256:c232f3e5df59422d56d9254b1dbd32eda92d383a261684884509470cc225ab23 | 3517 | NOT_RUN |
| 48093582774 | 16184888104 | apex-aero-GBR-Seco-19 | sha256:5613cf333a9683bdb81ac36c13993ab218b474b6bb1c73c75681d3712fa7387d | 21308 | NOT_RUN |
| 48093582915 | 16184890948 | apex-engineer-ITA-Seco-42 | sha256:51c3f83e50e14818a642d759fb987fe32e45112bbe206d452134e13caf431865 | 3508 | NOT_RUN |
| 48093582753 | 16184902777 | 073-matrix-SIN-Chuva intensa-42 | sha256:da6cc8467fa79b72fa9608657358c0a654f4479391532966262f6c6058f0b604 | 3899 | NOT_RUN |
| 48093582796 | 16184982505 | apex-grouped-production-ITA-Chuva intensa-123 | sha256:5133e5fd5f333e8841f592fe1ad723481e6a43129462751ac73d661474cc7ff7 | 6373 | PASS |
| 48093582875 | 16185014065 | 0731-matrix-MON-Seco-42 | sha256:527b628a2304ba347fc3064f3361c2c88090a2ba6bbf4433520d1b76051c5e02 | 3857 | NOT_RUN |
| 48093582915 | 16185038804 | apex-engineer-ITA-Seco-123 | sha256:5482f9fe8ba7717c43d60af030786eafb9676553ab1324ca2e1e2750937cd332 | 3509 | NOT_RUN |
| 48093582774 | 16185069162 | apex-aero-ITA-Chuva intensa-42 | sha256:6a7169350a757dbbc53d020bd2d759f51a8c73885acb6d13dacfe5824493def9 | 5364 | NOT_RUN |
| 48093582753 | 16185097914 | 073-matrix-SIN-Seco-42 | sha256:92a75f584606599b5b0e23e97b0c69d941623dbf0ed7aca3c201ebafc31d1220 | 3895 | NOT_RUN |
| 48093582915 | 16185150912 | apex-engineer-ITA-Chuva intensa-42 | sha256:e1b766394660c9a45d01f5abae2785826a4ae551709d07b3a8d30fd3b927f3e1 | 3516 | NOT_RUN |
| 48093582774 | 16185153106 | apex-aero-ITA-Seco-123 | sha256:4f9333bc540f547bf3b16e48c93d7a37f8e6a8e383e99b0f9392db5193ca85b1 | 22557 | NOT_RUN |
| 48093582796 | 16185183848 | apex-grouped-production-MON-Chuva intensa-123 | sha256:26f2db74223199291b2f44075085c35892733c0204354c52a971bb3d1245c778 | 6323 | PASS |
| 48093582753 | 16185238734 | 073-matrix-BEL-Seco-42 | sha256:2fa88c642bd41e7e16e50201a144528a8ce8b3bf14d9a5483daeaad39ada9079 | 3891 | NOT_RUN |
| 48093582915 | 16185259189 | apex-engineer-MON-Seco-123 | sha256:bc0bec906d7dae3e23f524f6b364d8ddc54854370917f789cde58210e70de3fe | 3510 | NOT_RUN |
| 48093582688 | 16185263630 | 074-matrix-JPN-Seco-123 | sha256:f1f9536bd945d3300cfa93399224a03ef383e0812f4058d9c74604c93d3d767f | 3900 | NOT_RUN |
| 48093582774 | 16185273235 | apex-aero-MON-Seco-42 | sha256:3f0382b555ef3bf5f165fc461f2971de782215469387d1ae664bff95943a76a3 | 26805 | NOT_RUN |
| 48093582688 | 16185324032 | 074-matrix-JPN-Chuva intensa-123 | sha256:08debee560723d0be87fd20c18dd509f5b0504de79b3b51e689a3c083f248a5f | 3909 | NOT_RUN |
| 48093582688 | 16185388569 | 074-isolated-perf-BEL | sha256:a48e22027c0d639c51ef1eee3bd3a26f2ab257b56c66b7cda8caa63e416fc65a | 5167 | NOT_RUN |
| 48093582753 | 16185397143 | 073-matrix-MON-Chuva intensa-123 | sha256:bfa1ee23192499110045a5e10ffc74b2bd38f3b472b746daa34758d5d0337b04 | 3900 | NOT_RUN |
| 48093582796 | 16185411659 | apex-grouped-production-anchor-error | sha256:e8b5d0f3c0fcb2d3349deaf05e86e50d2e6969cbe7e208ddeff7d2bf93a1872a | 6031 | PASS |
| 48093582891 | 16185435501 | apex-lab-observation-1 | sha256:7ad17aa58a8907bea031ce407086dccca76c0c57e5b4befa46df8440d872b532 | 879 | PASS |
| 48093582796 | 16185457296 | apex-grouped-production-ITA-Chuva intensa-42 | sha256:b555830ce324afb12432eb0710520d53a5649ae97b7fa2f858da64f2d9588453 | 6286 | PASS |
| 48093582774 | 16185465089 | apex-aero-GBR-Chuva intensa-7 | sha256:f41a2ad561eaf7e167b5233beebc3677a193418d997c005eca1b9fcb1051771a | 5422 | NOT_RUN |
| 48093582688 | 16185490564 | 074-isolated-perf-JPN | sha256:93fecf83f016540b61d83a5b141028c48d70e5d7924414adc0a4868ff7db8d6f | 5246 | NOT_RUN |
| 48093582875 | 16185553237 | 0731-isolated-perf-GBR | sha256:254c49fff76a903d6ec9ae81bee209c20f5be4cd28ea6b771bf17c97d2367eaf | 5124 | NOT_RUN |
| 48093582774 | 16185561509 | apex-aero-ITA-Seco-7 | sha256:77564778e7bc2ee5245cfbbe8b2935d9c007693e529ef785a5febf2b67d23402 | 23125 | NOT_RUN |
| 48093582688 | 16185571772 | 074-matrix-MON-Chuva intensa-42 | sha256:28795a2536072d4e85e159b17bb27f9b8bb49b36bbd682b25a90f8a64af8b3d6 | 3881 | NOT_RUN |
| 48093582915 | 16185601289 | apex-engineer-native-ui | sha256:5ea912072c03f63abe40c2b849c11ebd5bc00c7cef6d591986bf470dc2fbfe90 | 3122873 | NOT_RUN |
| 48093582875 | 16185677464 | 0731-isolated-perf-BEL | sha256:60babac9add3b2cdde7113a50c4e99a601f6b54ae14c23983352201e126c7643 | 5130 | NOT_RUN |
| 48093582915 | 16185730833 | apex-engineer-GBR-Chuva intensa-123 | sha256:95c826c86c1661acd95237d00d498e7b9028a92b4ca664713bf548d1d449c62e | 3518 | NOT_RUN |
| 48093582753 | 16185778204 | 073-matrix-BEL-Seco-123 | sha256:c50cd02cd4fa97d12a490cfb9982e67bf375d84d49f486e2e643d70c1c11ab62 | 3897 | NOT_RUN |
| 48093582774 | 16185811593 | apex-aero-MON-Chuva intensa-123 | sha256:0a231ab5852fe421334bf06ac2195f44cf41d0426f4860a21729d57e17a73248 | 4324 | NOT_RUN |
| 48093582774 | 16185852041 | apex-aero-GBR-Seco-42 | sha256:b07da69f14a099f7d93d97c25e2062339c41ec4dd0d468e97b8c4ddb862d9b4b | 21060 | NOT_RUN |
| 48093582688 | 16185867705 | 074-endurance-JPN-full | sha256:dee23287fa16dbeea11210ab061f858348d4a8ac058121abcfe37bce0b1ed5cf | 3816 | NOT_RUN |
| 48093582688 | 16185892000 | 074-isolated-perf-MON | sha256:48756625298e10afdddd66e7d04f2cb209b5fff600905c2273d985e96b769223 | 5033 | NOT_RUN |
| 48093582774 | 16185896493 | apex-aero-MON-Seco-123 | sha256:e15c6dc82b663349016634e175fd1d56cc73913e445b88432dbb57200022a842 | 28601 | NOT_RUN |
| 48093582915 | 16185911069 | apex-engineer-MON-Chuva intensa-42 | sha256:8f1ac7359fc7b6f7e11e4e4fe26cd87d6ec6e246c2200255e1aaf7bf20ccbc5b | 3514 | NOT_RUN |
| 48093582753 | 16185951290 | 073-matrix-SIN-Seco-123 | sha256:f23c174c0d342398d5d55ada84ae3479c620313cbb05e9ec2a2a3c9c06626aab | 3895 | NOT_RUN |
| 48093582753 | 16185955513 | 073-matrix-ITA-Seco-123 | sha256:de7f1a38234d4318062d6acdeee72e8bb7ae8f382f8b8e1d6a87501439fa8541 | 3895 | NOT_RUN |
| 48093582875 | 16185988004 | 0731-matrix-GBR-Seco-123 | sha256:f36f18d18543443b8b8f2a6d60107ff7d844772c5ade199d1fabcd14b1cc7b2a | 3853 | NOT_RUN |
| 48093582774 | 16186003755 | apex-aero-MON-Seco-7 | sha256:60f03733592d6b88d83147387de18a31469c96ddc77913f0fc07df3fb5dd7f10 | 28596 | NOT_RUN |
| 48093582774 | 16186035858 | apex-aero-ITA-Seco-2026 | sha256:c701ef7c8a785bfdff1054bbf80b303f5230dc9d82d68e832a3bad6fe30c0596 | 22391 | NOT_RUN |
| 48093582774 | 16186045892 | apex-aero-MON-Chuva intensa-19 | sha256:ee5f6d344227e628eb4e716b92e7bb7eb78c490d5d0e093f23fefe809f2f093b | 4624 | NOT_RUN |
| 48093582688 | 16186197541 | 074-matrix-GBR-Seco-123 | sha256:a279a257fd5baa1d54a8a20a2fe650c22a19df2aba950275c2c825f1ab72aae0 | 3894 | NOT_RUN |
| 48093582688 | 16186250659 | 074-matrix-SIN-Chuva intensa-123 | sha256:c8f50dcb5164d3321668813bb310d0af2c97fce274e1b7243933e2e0771347f3 | 3865 | NOT_RUN |
| 48093582796 | 16186306054 | apex-grouped-production-ITA-Seco-123 | sha256:a0c0cee9642cd83475c1641b00714cb7eb19c29a86f303d6ee7db7bbf25f7cf7 | 8624 | PASS |
| 48093582796 | 16186338766 | apex-grouped-production-MON-Chuva intensa-42 | sha256:223c9fa30183aa9fd2af57985cf9d1f8d2aa480dd8d65708c23900cf927b380f | 6475 | PASS |
| 48093582753 | 16186345907 | 073-matrix-BEL-Chuva intensa-123 | sha256:dcc5231069058c653c49044e517668d630b287a619ff35edf6ff277b5a28e350 | 3892 | NOT_RUN |
| 48093582774 | 16186379673 | apex-aero-MON-Seco-2026 | sha256:065dcce97aa9b380fa6a8f5b67b3839c90025b7d998cbf164226ccdf1b2fc3d6 | 27562 | NOT_RUN |
| 48093582774 | 16186386796 | apex-aero-ITA-Chuva intensa-7 | sha256:22bbf62e1936030d78b0307b1d067eb3ab128db3e62781ecd4ad50d46d8b3875 | 5841 | NOT_RUN |
| 48093582688 | 16186397679 | 074-matrix-ITA-Chuva intensa-42 | sha256:ead9f87b7b4770d929e9cb3d882b8bc7119a37cc92f4bcb38d22b2542cd9f6d2 | 3863 | NOT_RUN |
| 48093582688 | 16186475270 | 074-matrix-ITA-Seco-123 | sha256:2b54ca91c713a6346b02f9eb3b27648fb87be97f99241b4bcbc8d5a5b92559e7 | 3878 | NOT_RUN |
| 48093582915 | 16186496404 | apex-engineer-MON-Chuva intensa-123 | sha256:f86c0af11c6772ff4c32e88de957f03dc5f3563c61fcfeb01af20bf94c30e6d3 | 3516 | NOT_RUN |
| 48093582753 | 16186501941 | 073-matrix-ITA-Chuva intensa-42 | sha256:396495d8c595521ab349dab24627b2fcfcba589520270c7e0a4a21a686c29f89 | 3902 | NOT_RUN |
| 48093582753 | 16186525597 | 073-matrix-ITA-Chuva intensa-123 | sha256:e15e99bd9aec0bd63953204341a146e1b8ed3d0669b215592c55f2466b904e52 | 3904 | NOT_RUN |
| 48093582688 | 16186551277 | 074-endurance-ITA-full | sha256:cc5eb5ac49d20edbeb7f07da1a9a20a87b5af56c307a9b042991fc16fbbadfec | 3790 | NOT_RUN |
| 48093582796 | 16186591727 | apex-grouped-production-GBR-Seco-123 | sha256:b831e68ba2c373664e9de4f6f2752f1423cf399548eba33d349bd5a8a31be33a | 6542 | PASS |
| 48093582753 | 16186592768 | 073-matrix-SIN-Chuva intensa-123 | sha256:59385167f6340e13c4cadff084546613b268eec2a01e9b10d8bfc2e40aab857f | 3905 | NOT_RUN |
| 48093582688 | 16186615148 | 074-matrix-MON-Seco-42 | sha256:f8c821bac176c354ecb93a0b7a5e5c1e3eb5aeb9a6a636eb7c8565d3bacf9b65 | 3895 | NOT_RUN |
| 48093582774 | 16186628781 | apex-aero-GBR-Chuva intensa-2026 | sha256:b53f453767477aa45a41c1d2603c1bcf6867bc730f25ef47ffe5bfcfa4f8f1f3 | 5576 | NOT_RUN |
| 48093582875 | 16186683346 | 0731-matrix-SIN-Seco-123 | sha256:328522f0cf82ad5e5022be0ac4fd2bb8b16241e0ce8125a95fb483a02cf4681d | 3846 | NOT_RUN |
| 48093582688 | 16186812433 | 074-matrix-SIN-Seco-123 | sha256:fba316a575fa5f4e7103f548b23200949aded12035280971f5d82392ea49970d | 3859 | NOT_RUN |
| 48093582774 | 16186845266 | apex-aero-ITA-Chuva intensa-19 | sha256:b0c42141ae0002e76d93a02ab8a0bdeddc5bc81ef2954685c8bcb70a1b183c57 | 4917 | NOT_RUN |
| 48093582915 | 16186951063 | apex-engineer-MON-Seco-42 | sha256:191c62b39c460a5f9b4e28045630d12124e63270652ff6eab8a782ad1ad27438 | 3509 | NOT_RUN |
| 48093582796 | 16187010503 | apex-grouped-production-MON-Seco-42 | sha256:bb6d8f16c2b9773b05b32ae51fa4d450e897498fd60ca5b3c1caec68475fe038 | 28409 | PASS |
| 48093582774 | 16187075696 | apex-aero-GBR-Chuva intensa-42 | sha256:d7ac5c33a19bf8a9234605d69a8bc27eb1c4c7b749950cf6e611ea6da08cb94b | 4969 | NOT_RUN |
| 48093582796 | 16187080475 | apex-grouped-production-GBR-Chuva intensa-123 | sha256:dc756d1e2d655e3394821562a6ca1d7ca40475fec29c44ffbc2eaaf4c631c763 | 7549 | PASS |
| 48093582688 | 16187099446 | 074-matrix-ITA-Seco-42 | sha256:8cfa4500c621a1d7175b140866fc2eb31d987d277f9555716352574acdaeb704 | 3860 | NOT_RUN |
| 48093582753 | 16187111361 | 073-matrix-GBR-Chuva intensa-123 | sha256:304a657efa6e6e7c2cd975999046de63f0b63f0c809517d4fd9adf866ec252f1 | 3901 | NOT_RUN |
| 48093582753 | 16187113577 | 073-matrix-GBR-Chuva intensa-42 | sha256:af0bbb46f2341a0b45d1bde18261dd254bc5ff5d1af8d46231f2db80dfab7697 | 3896 | NOT_RUN |
| 48093582753 | 16187115125 | 073-matrix-BEL-Chuva intensa-42 | sha256:79780b1082c99b6b1491918f0eace82fe419780883aa9b55642116f8aa27befc | 3893 | NOT_RUN |
| 48093582875 | 16187124980 | 0731-matrix-ITA-Chuva intensa-123 | sha256:415ce6353a7c49af0fe2613079c0b2e7444fd403519a0cbd8de35eeef22f7343 | 3854 | NOT_RUN |
| 48093582753 | 16187127711 | 073-matrix-MON-Seco-123 | sha256:88f3cebe1846efe533d9c89aa0aea81b8656aa82216f6f1b2c5b589a2a3ce796 | 3894 | NOT_RUN |
| 48093582688 | 16187140126 | 074-isolated-perf-GBR | sha256:43236ce8b26f2c911bbc23d95e1cb05b0d4a10d96d7b3ed0a20cbd7040698dc9 | 5243 | NOT_RUN |
| 48093582688 | 16187191456 | 074-matrix-SIN-Seco-42 | sha256:3f09c4f52b0bda1c48c5f9a831999e1754de194020c559fc3efa38f99fb4b8eb | 3880 | NOT_RUN |
| 48093582774 | 16187245696 | apex-aero-GBR-Seco-7 | sha256:d32443ef9cae661ea2e38ae4c4525c6d9c2736691d440181de6a6e00c5fdf3e3 | 21119 | NOT_RUN |
| 48093582688 | 16187320452 | 074-matrix-GBR-Seco-42 | sha256:42de248db6a00fb97afbd255675194416fcf0fd35eeeb2988b1d78ab0ca68885 | 3898 | NOT_RUN |
| 48093582774 | 16187330781 | apex-aero-MON-Seco-19 | sha256:9b90a1bd5a2c344a0dbfd9915e86106bf9a94152e08828be9bbbc369364f8dd9 | 28099 | NOT_RUN |
| 48093582875 | 16187350443 | 0731-endurance-v21 | sha256:995d4271f666309bbad0d0a7f43d8697789663e6fe5ef54d73d24e50a5fd908a | 3563 | NOT_RUN |
| 48093582875 | 16187449371 | 0731-matrix-GBR-Chuva intensa-42 | sha256:6c6379545f3855100b0a4addcf039750871897f3bf7edac8aeb1037487ccc6b6 | 3859 | NOT_RUN |
| 48093582688 | 16187475160 | 074-matrix-ITA-Chuva intensa-123 | sha256:3b30727a2f06315bbed217da5de93b74260b0474e4cdf469f2294d6f643d6bae | 3863 | NOT_RUN |
| 48093582753 | 16187880566 | 073-matrix-GBR-Seco-42 | sha256:6a0a9b582644eef41edd2c38208a83b1acb7d039c6431a63b527cc4e0189ad30 | 3897 | NOT_RUN |
| 48093582688 | 16188095383 | 074-matrix-GBR-Chuva intensa-123 | sha256:0fd0be54d1daa65a00b43487451c820c993d81b94fd25109a9c89dd5f80daeae | 3908 | NOT_RUN |
| 48093582774 | 16188501755 | apex-aero-MON-Chuva intensa-42 | sha256:036ec3ee53835d8b8fc8afd246609ec8018b94b66ced7d4507a5deff96993a70 | 4785 | NOT_RUN |
| 48093582875 | 16188505051 | 0731-matrix-BEL-Chuva intensa-123 | sha256:5bd51bb232c7998a10b928906cfe5093b19e0c72ef7154e9f3ac81eb8ea8dc88 | 3855 | NOT_RUN |
| 48093582688 | 16188686732 | 074-matrix-GBR-Chuva intensa-42 | sha256:6973f5b9cde26bb0450c774b158fc714370a3fb0475a14906a6ae975d9af0128 | 3881 | NOT_RUN |
| 48093582875 | 16189003040 | 0731-matrix-BEL-Chuva intensa-42 | sha256:09fdb738ddc0eac2ac0e2692ef16ca26c7061a0309afdafee80a4787a1ce361e | 3852 | NOT_RUN |
| 48093582875 | 16189108708 | 0731-matrix-BEL-Seco-42 | sha256:603b75bfd126375ed649cb4e4074187036a738afcefaa49bb044acecc3342a2e | 3851 | NOT_RUN |
| 48093582688 | 16189797353 | 074-matrix-SIN-Chuva intensa-42 | sha256:43b14774a51210be236d311a33f7adc7706392c4f0c07a2aa186b1dc02a6ea7d | 3890 | NOT_RUN |
| 48093582875 | 16189801539 | 0731-matrix-MON-Chuva intensa-123 | sha256:8f91e2abbeb5c1995a133e977a78942b1709f143b7208801f5491e1a4b5bdca2 | 3852 | NOT_RUN |
| 48093582688 | 16189960941 | 074-matrix-BEL-Seco-42 | sha256:18a895d852feaf2ab5610c6fa897e6ef5c167f5631a50b8db6da3ce9c78d2807 | 3857 | NOT_RUN |
| 48093582875 | 16190215463 | 0731-matrix-GBR-Chuva intensa-123 | sha256:bda4129c21bda1d18fb49589d5b6bdf13e8bcddd3751d6d9a5ae413b65e3a305 | 3862 | NOT_RUN |
| 48093582875 | 16190263666 | 0731-isolated-perf-MON | sha256:e2f82475574de40f4a0ccf0ef6e001b9ae6dde8314f57d31a08380600075f0b4 | 5145 | NOT_RUN |
| 48093582875 | 16190273644 | 0731-matrix-BEL-Seco-123 | sha256:018012218ab117cc7eb6c72457b1c82e93c02e22085b9c722be1bfd6b4b0a579 | 3853 | NOT_RUN |
| 48093582875 | 16190717429 | 0731-matrix-SIN-Seco-42 | sha256:04e2b57cd9fbada1d51cd88b8eb411c874397562bedc5b34e57294322e56f3b0 | 3856 | NOT_RUN |
| 48093582875 | 16190727379 | 0731-matrix-MON-Seco-123 | sha256:bd35e034a1cff199cbe737e3209ebcd07604a84134f0e0657b5236d279461ef6 | 3859 | NOT_RUN |
| 48093582875 | 16190758152 | 0731-matrix-SIN-Chuva intensa-42 | sha256:c98961c6b254f232d14dfbdc7231526690c206a13e64d8bd25bbfaa168ef0790 | 3859 | NOT_RUN |
| 48093582875 | 16190783566 | 0731-matrix-GBR-Seco-42 | sha256:b95f9b7779708ad8c5c8327290ed4926f5a6a51ddeb25ced8eed1007b4eb94a4 | 3856 | NOT_RUN |
| 48093582875 | 16191046983 | 0731-matrix-SIN-Chuva intensa-123 | sha256:8de927be38d23f7a4669229b731043204257b6aad751baad4e5bb5fc5ea57d25 | 3863 | NOT_RUN |
| 48093582688 | 16191100877 | 074-matrix-BEL-Seco-123 | sha256:584ffe51bb244bfb9fa076cf07cecab4889a74fedeb96cc3cf9277c5884af965 | 3861 | NOT_RUN |
| 48093582688 | 16191146973 | 074-matrix-JPN-Seco-42 | sha256:30fe3e2e0526c177a8ee9c19080d2c3cea144ffa47601b8dce4edab65c8c181f | 3905 | NOT_RUN |
| 48093582688 | 16191162392 | 074-matrix-BEL-Chuva intensa-123 | sha256:fa8dbe0164c268423ed35dea07a9f907339071bfd433ad28762a20a65c0d5ade | 3856 | NOT_RUN |
| 48093582875 | 16191291774 | 0731-matrix-ITA-Chuva intensa-42 | sha256:68454578812a15df142f3bb6135c267e56f7b51e69799e23b8bccb30dc812575 | 3853 | NOT_RUN |
| 48093582875 | 16191296658 | 0731-matrix-MON-Chuva intensa-42 | sha256:34dc327fa0df93ebcdda9981a6581ff6749b770976ced4a34ebde807efdbffa3 | 3860 | NOT_RUN |
| 48093582688 | 16191490651 | 074-matrix-MON-Seco-123 | sha256:e7b748d94bec5e8fa76c462681da21a67a4be56a83edc53523b8a22bd3f5e8da | 3906 | NOT_RUN |
| 48093582875 | 16191508327 | 0731-isolated-perf-SIN | sha256:5d80c22f65052bf81aa9ef45347118d0ff73db5998f0556472192b5f86714b33 | 5147 | NOT_RUN |
| 48093582875 | 16191562864 | 0731-matrix-ITA-Seco-123 | sha256:3de991fc2480586326d85aeaa42f23cb1c71aadb89df036a84746c6f15b01009 | 3859 | NOT_RUN |
| 48093582875 | 16192470374 | 0731-matrix-ITA-Seco-42 | sha256:5174519cb4246785b42e50da68cbcdea07ea805913901b57ee1774d99e144716 | 3856 | NOT_RUN |


## DCR.01.3.7 — complete independent PR #265 receipt audit (2026-12-08)

Supersedes the 19/150 independent ZIP audit above. Downloaded all 131 remaining artifacts from the official endpoint, all successful, and independently inspected all 150 original ZIPs in Python. Total original archive bytes 23333695. All ZIP CRC checks PASS. Independent Python digest over sorted ASCII lines `artifact_id:sha256_without_prefix:size_in_bytes\n` matches separate JavaScript SHA256 implementation over frozen official catalogue: 150 unique entries, 12326 bytes, SHA256 `08c9ca670bf7560723881d297b0f77cf5d8204b6f4dac33f187d923d39f63173`; JS abc known-vector PASS. Therefore all prior 131 NOT_RUN catalogue rows superseded by independent ZIP integrity PASS, no historical ledger edited. 327 logs inspected: 147 import logs, 179 non-import logs with anchored PASS markers, one FAST incident double-stack log with explicit APEX INCIDENT DOUBLE STACK OK marker. Zero anchored SCRIPT ERROR, Parse Error, ERROR or uppercase *_FAIL markers after ANSI escape removal. 108 parseable embedded JSON records with failures arrays, all empty. All 16 tactical summary.json status PASS and checkout exactly 81794541eb5b63d4b67e17c36efc0bd136da1f02. Scope receipt integrity and marker audit; not new execution, exhaustive semantic metrics or subjective review of 17 PNG captures. 148 historical directed receipts retained separately.

Read-only recheck #265 head 8506be2b1b530aabb85c0381b752deb44ced7db3, original base 204176a9bff18489279a241ce849d21ee7bff539, merge 81794541eb5b63d4b67e17c36efc0bd136da1f02, 183 unique checks across two pages, 151 success/32 conditional skips, unchanged draft/unmerged. #256 and #260 head/base/merge unchanged; #213 head d8752f57dbbb554bd46ee1172d32c55f42fa8da4 unchanged. Current main advanced to cc3c92612edef4cf8d633b43f1312d9e62613539 by merged PR #266 Staff Bridge 0.5.1 (two commits ahead, 12 changed files); zero path overlaps with 47 PR #265 candidate files. Path disjointness is not new runtime certification. Historical exact-base #265 CI and receipt evidence PASS, current main integration NOT_RUN. Do not start a new broad matrix merely because an unrelated main change occurred while the remaining experimental cache gate is pending; no gate waiver.

Corrected isolated hosted cache experiment still queued (seed job), no artifact and no cache hit or native GdUnit warm-run evidence yet. Do not submit another duplicate run or count pending work as PASS. CodeQL optional NOT_RUN and owner-only command not executed; original manual dispatch and Bandit advisory limitations remain disclosed. Preserve 1037 historical tests, 41 controls, 148 prior receipts, seven independent rebuilds, and 150 newly verified receipts. No promotion, no merge, no FULL, no personal runner, no DCR.02. Overall integral certification remains pending.


## DCR.01.3.7 — verified hosted cache seed and Staff 0.5.1 baseline evidence (2026-12-08)

Corrected isolated hosted cache experiment seed job completed SUCCESS. All eight operational/setup/post steps and job completion successful. Original seed job log read: exact candidate checkout 81794541eb5b63d4b67e17c36efc0bd136da1f02; clean path guard PASS; exact reviewed installer verified original Godot ZIP SHA256 cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4; extracted binary SHA256 8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e checksum OK; executable version 4.7.2.stable.official.ed1daf0bf; actual cache service log "Cache saved with key: Linux-Godot_v4.7.2-stable-sha256-8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e". This closes hosted seed/save only. Dependent warm job queued at latest observation, no restored cache, checksum-on-hit or native GdUnit report yet. No duplicate run, no new production changes. Private run details remain in private workspace.

Current main cc3c92612edef4cf8d633b43f1312d9e62613539 unchanged from previous checkpoint. Independently checked PR #266 head a77d29172bbc8882d2e0d142d7f4f0384150f859: seven unique check runs, one success (FAST) and six skipped. Actual FAST run 48095769339 job 147581318172 logs confirm checkout 3541648d5ae36dac18d776a6d0265b29487ad18f, APEX_PREMERGE_PASS with 46 fixtures, STAFF_EXCLUSIVITY_051_PASS, STAFF_PROFESSIONAL_IDENTITY_PASS and other staff parity/market markers. Git commit metadata proves tested merge and actual main merge share identical tree 4f9020004774d45b56bf4a334ff72bda9ccae6f5 and ordered parents 204176a9bff18489279a241ce849d21ee7bff539, a77d29172bbc8882d2e0d142d7f4f0384150f859. Thus separate staff baseline FAST evidence is valid for exact source tree; not proof of combined DCR/Staff integration. No new integration matrix launched pending remaining cache job. No reduction of acceptance criteria. Earlier PR #265 scoped CI and 150 independent receipts remain valid for tested merge, 148 earlier directed receipts, 1037 historical tests, 41 controls, seven bundle rebuilds retained. Current main combined certification NOT_RUN, actual warm runtime pending, DCR.02 NOT_STARTED. No merge, FULL, owner-command impersonation, personal runner or #213 changes.


## DCR.01.3.7 — actual hosted warm-cache runtime PASS; updated baseline candidate (2026-12-08)

The corrected isolated hosted experiment completed with both jobs SUCCESS. Seed/save evidence above retained. Independent warm runner checked out exact PR #265 merge 81794541eb5b63d4b67e17c36efc0bd136da1f02. Clean path before lookup; exact cache lookup-only hit and absent binary guard emitted DCR_WARM_CACHE_LOOKUP_PASS. Unchanged reviewed composite emitted APEX_GDUNIT_PROFILE_PASS; actual cache restore SUCCESS, exact key Linux-Godot_v4.7.2-stable-sha256-8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e, 75803825 bytes compressed. Installer branch not needed, restored binary checksum OK, version 4.7.2.stable.official.ed1daf0bf. GdUnit native headless 2/2, zero errors/failures/flaky/skipped/orphans, exit 0. Actual original report ZIP downloaded and independently verified in Python, 113586 bytes, SHA256 30f851819a7935425e56311d77b808afa9b18e41c2044e3dcde7ed2c2b8a4b52 matches official catalogue, CRC clean; results.xml parsed with tests=2, failures=0, skipped=0, flaky=0, test_season_catalog_2012 and test_race_initializes_24_cars. No private run identifiers or raw syslog published. Exact scoped warm-cache evidence PASS; not general GdUnit coverage or proof of all runner/OS profiles. First rejected harness retained as negative evidence, not hidden. No guard modification.

While preparing Staff 0.5.1 integration, exact main guard detected advance to ae88bf08a2ca48cdf3cade8320dc3e931305b76a (PR #269 Staff Bridge 0.5.2, two commits, nine changed paths versus 0.5.1). No commit/PR created on obsolete 0.5.1 baseline. Recomputed full untruncated Git tree deltas against original #265 base and candidate: 17 distinct baseline changes since 0.5, 47 exact DCR changes, zero overlap. Constructed and verified tree bf7c7179beced699d76bd18f57cbae238df31b9f on new main, all 17 staff entries retained and all 47 exact candidate blobs/modes preserved. New single-parent commit 78367bb8d1ee227a7e2e4b01f9e4eaeb03b537ff, isolated draft PR #271 https://github.com/Jugadru/APEX-Simulation/pull/271. Decision: one exact current-base candidate instead of two overlapping matrices; no changes to #265 historical certificate. At observation: head 78367bb8d1ee227a7e2e4b01f9e4eaeb03b537ff, base ae88bf08a2ca48cdf3cade8320dc3e931305b76a, merge 4ff51010a210f34834c79cacb92bfd99ebc50d1d, draft true; runs [{"id":48131537921,"name":"APEX - Slipstream and Dirty Air validation","status":"queued","conclusion":null},{"id":48131537518,"name":"APEX - Race Engineer 9.22 validation","status":"queued","conclusion":null},{"id":48131537830,"name":"APEX Core 2 - Godot 4.7.2 CI","status":"queued","conclusion":null},{"id":48131537482,"name":"APEX - Metric geometry research","status":"queued","conclusion":null},{"id":48131537302,"name":"APEX Lab Command Bridge","status":"queued","conclusion":null},{"id":48131537556,"name":"APEX - Navigation Hotfix validation","status":"completed","conclusion":"skipped"},{"id":48131537353,"name":"APEX - Competitive traffic multiseed","status":"completed","conclusion":"skipped"},{"id":48131537631,"name":"APEX - Tactical coordination validation","status":"queued","conclusion":null},{"id":48131537420,"name":"APEX - Overtaking Preparation 073 validation","status":"queued","conclusion":null},{"id":48131537345,"name":"APEX - Braking Intelligence 0731 validation","status":"queued","conclusion":null},{"id":48131537309,"name":"APEX - Season Preparation Rework validation","status":"completed","conclusion":"skipped"},{"id":48131537599,"name":"APEX - Independent Racecraft validation","status":"completed","conclusion":"skipped"},{"id":48131537373,"name":"APEX - Side-by-Side Dynamics 074 validation","status":"queued","conclusion":null},{"id":48131537361,"name":"APEX - Race Traffic Hotfix validation","status":"completed","conclusion":"skipped"},{"id":48131537423,"name":"APEX - Driver HUD identity validation","status":"completed","conclusion":"skipped"},{"id":48131537354,"name":"APEX - Racing Completion validation","status":"completed","conclusion":"skipped"},{"id":48131537338,"name":"APEX - Racing Line Intelligence validation","status":"completed","conclusion":"skipped"},{"id":48131537470,"name":"APEX - Race Motion diagnostics","status":"completed","conclusion":"skipped"},{"id":48131537363,"name":"APEX - Main Menu Rework validation","status":"completed","conclusion":"skipped"}]. No PASS inferred for new integration until actual applicable CI receipts. Existing 1037 historical tests, 41 controls, 148 historical and 150 #265 receipts, seven isolated bundle rebuilds, warm-cache native report preserved. Optional CodeQL not run, owner-only authenticated command not executed, Bandit advisories retained. No FULL, no merge, no personal runner, no #213 changes or DCR.02. Overall integral certification remains pending exact new-base integration.


## DCR.01.3.7 — PR #271 partial exact integration receipts (2026-12-08)

PR #271 head 78367bb8d1ee227a7e2e4b01f9e4eaeb03b537ff, base ae88bf08a2ca48cdf3cade8320dc3e931305b76a, merge 4ff51010a210f34834c79cacb92bfd99ebc50d1d, tree bf7c7179beced699d76bd18f57cbae238df31b9f, draft/unmerged. Main at observation ae88bf08a2ca48cdf3cade8320dc3e931305b76a. Initial pagination 183 unique checks (100+83), 96 success, 55 queued, 32 conditional skips; intermediate 98 success, 51 queued, 2 in_progress, 32 skips. Latest paginated observation {"queued":49,"skipped":32,"success":100,"in_progress":2}; 183 unique. No pending check treated as PASS. Four initial completed workflows FAST, geometry, Lab and race engineer. Original logs on exact merge: FAST job 147708717299 import PASS, track 57, performance 16, five premerge fixtures PASS; geometry job 147708713568 exact checkout; Lab job 147708713219 51 tests OK and read-only inventory 181 scripts, 337 edges, zero cyclic components, 103 registered fixtures none missing (existence only). Actual three central ZIPs SHA256/size/CRC independently verified in Python, all five FAST fixture log hashes and markers match premerge-receipt.json; FAST_ONLY status PASS exact merge and tree; geometry main and four shards PASS; observation exact checkout and Godot 4.7.2. Headless CPU timing only, not GPU benchmark. All 13 race engineer ZIPs independent SHA256/size/CRC PASS, 12 ENGINEER_0922_PASS markers, native UI ENGINEER_0922_UI_PASS, legacy radio 69 checks and reactive radio PASS; three PNGs retained without subjective visual review. All 16 tactical ZIPs independent SHA256/size/CRC PASS, 16 summary.json status PASS with checkout exactly 4ff51010a210f34834c79cacb92bfd99ebc50d1d; aggregate job still pending in intermediate observation. 32 original ZIPs independently verified on new revision, no new execution or broad rerun. Remaining current-base receipts and applicable queued jobs not certified. Historical 1037 tests, 41 controls, 298 previous receipts, seven rebuilds and warm cache report retained. No production edits, no merge, no FULL, no personal runner, no #213 changes, no DCR.02.

| Run | Artifact | Name | Official SHA256 | Bytes | Independent ZIP audit |
|---|---:|---|---|---:|---|
| 48131537631 | 16200464169 | apex-grouped-production-anchor-mega | sha256:bcf6963dcec10d285cf0b005e8b3848dfdfd0784561e6772d6a3df580a43be86 | 5892 | PASS |
| 48131537518 | 16200679146 | apex-engineer-MON-Seco-42 | sha256:49d450a0cf3bd802c0cab60b130c9dc752bb5ffacb74d55700525c08f2ace65a | 3511 | PASS |
| 48131537631 | 16200723069 | apex-grouped-production-anchor-error | sha256:74fa7f27e48ffffb9d72220227bffae1b74e5b4a0d33c0f7e133b938f0f83a0e | 6031 | PASS |
| 48131537482 | 16200804347 | metric-geometry-research | sha256:47ecd9696847162dd649c06392f1dc8cb1ea77d43960f6af069a97bc950a65ea | 144205 | PASS |
| 48131537518 | 16201384427 | apex-engineer-native-ui | sha256:4561dec84e81a085a23bab36ea27ea82b80d690f810cac140d1987dbe8d00a3d | 3122871 | PASS |
| 48131537631 | 16201399684 | apex-grouped-production-MON-Seco-123 | sha256:abd896a29bf424c3d5a9f5cbfddeb766d1c3f075c08756cbedff4cfcb89e08d4 | 32944 | PASS |
| 48131537518 | 16201414273 | apex-engineer-GBR-Chuva intensa-123 | sha256:7619a73afc79eaaacfb43df09dc0eddf6818ecbeb41aff1ec1676a1b792e26ab | 3515 | PASS |
| 48131537631 | 16201568645 | apex-grouped-production-GBR-Seco-42 | sha256:f8689d6e23d3da7e5bf7c81c110267e5b1e09cb01206988f2834dc9fe578984e | 6554 | PASS |
| 48131537631 | 16201764425 | apex-grouped-production-GBR-Chuva intensa-42 | sha256:6f53777eea050c35d45590912fb1dae2ee3837878b9dd13c07e10168d0b75779 | 6797 | PASS |
| 48131537518 | 16201788941 | apex-engineer-GBR-Chuva intensa-42 | sha256:57384f71ac1e04262c14da359f8b68d5e5bee8ec4ec324c5e8852fdb07f86ba5 | 3515 | PASS |
| 48131537631 | 16202098212 | apex-grouped-production-MON-Chuva intensa-42 | sha256:c87745e620b1eff76618be354b0d0335d0f251e2ae4d25e58ec47ac2a7a938e6 | 6472 | PASS |
| 48131537631 | 16202119523 | apex-grouped-production-ITA-Seco-123 | sha256:0509ae1be0e3e3b6c9fc034a717a38ab0c644838a49c2d6bef9cb9f1104f64ac | 8623 | PASS |
| 48131537631 | 16202192797 | apex-grouped-production-ITA-Seco-42 | sha256:06e7b1a4627e30ce9e53a704a206c733a0674a52793f0483e1ea91131a6e43b1 | 7627 | PASS |
| 48131537518 | 16202347596 | apex-engineer-ITA-Chuva intensa-42 | sha256:0473913fbc70f0ce024337d62fa2431edb3054dce4e066a6eab8b8876fa2f2c1 | 3515 | PASS |
| 48131537631 | 16202427845 | apex-grouped-production-MON-Chuva intensa-123 | sha256:fa9ba18371263444c42313621a81da1f6ed25232d20204554047fbeb8ee074ee | 6330 | PASS |
| 48131537631 | 16202479286 | apex-grouped-production-GBR-Chuva intensa-123 | sha256:15980c43e12467e3aa347c27dd56103f4a7739f540edba8cfbbb8b74928addc6 | 7552 | PASS |
| 48131537631 | 16202657138 | apex-grouped-production-anchor-corner | sha256:97256ba37501a5bcb845fc52f0dacb0e8575f9ed0a116cf5f19c832306198464 | 7254 | PASS |
| 48131537518 | 16202707841 | apex-engineer-MON-Chuva intensa-42 | sha256:e60bc2d610037751c34c689604c5ae05c40205964f6c0aed7218694f1b0c08e9 | 3515 | PASS |
| 48131537631 | 16202763793 | apex-grouped-production-ITA-Chuva intensa-42 | sha256:b5b019f84d8f60225679d2c41cd518faf26c01476a25841bff887c03d95a0773 | 6284 | PASS |
| 48131537830 | 16202788223 | apex-lab-observation-1 | sha256:7bbe8f0b9fd7418f245c8b5f690c4ac8507ab011d458fff1e3619d26b30b6ac6 | 879 | PASS |
| 48131537631 | 16202789271 | apex-grouped-production-ITA-Chuva intensa-123 | sha256:d5ab29f263099eea626c985f799e8909577bac4a7ce3a68eec1f403c5e4d147f | 6376 | PASS |
| 48131537518 | 16202811834 | apex-engineer-ITA-Seco-123 | sha256:3fa06d7eae75d2ceabb978cc0fb7bb819c4dd5a0f7e4556d2dc943a0a79644bc | 3510 | PASS |
| 48131537518 | 16202845977 | apex-engineer-GBR-Seco-123 | sha256:b35a0cb858f88a9461ddb9acbd50c6cfdf46541e835c91e3aa220e5b5dfe3202 | 3510 | PASS |
| 48131537830 | 16203027457 | apex-core2-ci-logs | sha256:074310a377f268219977e405ec7fe51aa18eac03f39e94765987b1fdbd65dbd0 | 14677 | PASS |
| 48131537631 | 16203126623 | apex-grouped-production-MON-Seco-42 | sha256:453b0454058fc87339253c42a9cc00b9f7a2472719ce377cdcd40704972fd2e4 | 28415 | PASS |
| 48131537631 | 16203180075 | apex-grouped-production-anchor-traffic | sha256:0323ce08495a8fd25189a5a111bb4747f5d11825fe62f96c3b551b49b2a2ca6e | 5480 | PASS |
| 48131537631 | 16203287815 | apex-grouped-production-GBR-Seco-123 | sha256:06b60fe3d43f61c874b2b1d7eb457e96a3e7214c20c3273cee1f97c4ed721c1e | 6543 | PASS |
| 48131537518 | 16203299430 | apex-engineer-MON-Chuva intensa-123 | sha256:7d68f648fe7c6c42347c1305e861490bd564217de32d7def3065ed7c80b8d110 | 3516 | PASS |
| 48131537518 | 16203830906 | apex-engineer-ITA-Chuva intensa-123 | sha256:35f07a5e7244692c32f3e93f0424929f575d85f41d195bfd9cbfc9deca578826 | 3518 | PASS |
| 48131537518 | 16204406540 | apex-engineer-MON-Seco-123 | sha256:08d714482efa304954d155632a43d176826ea19ad080a9fd25fd575c26351b57 | 3510 | PASS |
| 48131537518 | 16205450204 | apex-engineer-GBR-Seco-42 | sha256:89b90da389c9c679df065975f72b9b1ded4bdc55f47c2556ac450e450f44ce5f | 3510 | PASS |
| 48131537518 | 16205905456 | apex-engineer-ITA-Seco-42 | sha256:1d264acc7a958971361c79f194ef3412b6251a4d5827b81f3fea4e7be7ed15a3 | 3509 | PASS |


## DCR.01.3.7 — complete Staff 0.5.2 certificate; fast-forward candidate update (2026-12-08)

Prior exact PR #271 revision head 78367bb8d1ee227a7e2e4b01f9e4eaeb03b537ff, base ae88bf08a2ca48cdf3cade8320dc3e931305b76a, merge 4ff51010a210f34834c79cacb92bfd99ebc50d1d, tree bf7c7179beced699d76bd18f57cbae238df31b9f: 183 unique checks paginated, 151 success/32 conditional skips, 9 successful and 10 skipped workflows, zero pending/failures. Aggregate hybrid job 147735928453 logged 60 comparisons, 5 fixtures, 16 jobs, 76 primary calls, 4 anchor boundaries with exact merge PASS. Retrieved remaining 118 receipts; all 150 ZIPs verified with Python actual bytes and CRC, official catalogue independently hashed with JavaScript (abc known-vector PASS). Sorted ASCII manifest `artifact_id:sha256_without_prefix:size_in_bytes\n` 150 entries, 12326 bytes, exact digest fa6139a8eff3fa359c5cce8653943138ae297c0e3600abb85680bd90d51671ba, total archive bytes 23333766. All 327 logs inspected, 147 import and 180 other (all anchored PASS/OK markers), zero anchored error/failure markers; 108 JSON failures arrays empty; 16 tactical summary.json PASS exact checkout; 17 PNGs retained without subjective visual review. All 118 outstanding receipts closed. Scoped prior integration CI and independent receipt certificate PASS. 448 audited previous and current integration/historical receipts (148+150+150), separate warm cache and rebuild reports. No reclassification of skips or new gameplay tests.

Main advanced to 8d85c473c22704fd691e559aae20358f678b5513, PR #272 Staff 0.5.2.1, ten changed files and zero overlap with the 47 DCR candidate files. To avoid accumulating new draft PRs, updated the existing PR #271 branch by a normal two-parent merge commit (parents prior candidate and exact new main), not force push or rewritten history. Verified full untruncated Git tree, 47 candidate blob/mode identities unchanged, all ten new staff changes preserved, exact tree 58a5d6267f5458149211579461b7121b29aa8f57. Guarded update_ref force=false expected_sha=78367bb8d1ee227a7e2e4b01f9e4eaeb03b537ff succeeded; GitHub PR metadata subsequently confirmed head 192f11fbe87852e83a0a2f9299aceb28e953f2bf, base 8d85c473c22704fd691e559aae20358f678b5513, merge 17862bec796037ff85b4a077897bfab85389b6a3, identical merge tree 58a5d6267f5458149211579461b7121b29aa8f57, draft true, unmerged. Current new-base checks NOT_RUN/pending at initial observation; existing automatic PR workflows scheduled, no manual extra matrix or FULL label. Plan Mestre 3.0 section 29.3 requires new-base revalidation, and section 29.2 forbids bypass or coverage loss. Historical certificate remains keyed to original SHA and run IDs above, not transferred to new SHA. Current #213 head d8752f57dbbb554bd46ee1172d32c55f42fa8da4, unchanged, no personal runner, no main merge, no DCR.02. New run observations [{"id":48152003576,"name":"APEX - Braking Intelligence 0731 validation","status":"queued","conclusion":null},{"id":48152003699,"name":"APEX - Overtaking Preparation 073 validation","status":"queued","conclusion":null},{"id":48152003746,"name":"APEX - Tactical coordination validation","status":"queued","conclusion":null},{"id":48152003822,"name":"APEX - Side-by-Side Dynamics 074 validation","status":"queued","conclusion":null},{"id":48152004691,"name":"APEX - Slipstream and Dirty Air validation","status":"queued","conclusion":null},{"id":48152003873,"name":"APEX - Race Engineer 9.22 validation","status":"queued","conclusion":null},{"id":48152004187,"name":"APEX Core 2 - Godot 4.7.2 CI","status":"queued","conclusion":null},{"id":48152003698,"name":"APEX Lab Command Bridge","status":"queued","conclusion":null},{"id":48152003730,"name":"APEX - Competitive traffic multiseed","status":"completed","conclusion":"skipped"},{"id":48152003602,"name":"APEX - Racing Line Intelligence validation","status":"completed","conclusion":"skipped"},{"id":48152003701,"name":"APEX - Racing Completion validation","status":"completed","conclusion":"skipped"},{"id":48152003907,"name":"APEX - Main Menu Rework validation","status":"completed","conclusion":"skipped"},{"id":48152003811,"name":"APEX - Navigation Hotfix validation","status":"completed","conclusion":"skipped"},{"id":48152003958,"name":"APEX - Driver HUD identity validation","status":"completed","conclusion":"skipped"},{"id":48152003739,"name":"APEX - Race Motion diagnostics","status":"completed","conclusion":"skipped"},{"id":48152003926,"name":"APEX - Independent Racecraft validation","status":"completed","conclusion":"skipped"},{"id":48152004040,"name":"APEX - Season Preparation Rework validation","status":"completed","conclusion":"skipped"},{"id":48152003987,"name":"APEX - Metric geometry research","status":"queued","conclusion":null},{"id":48152004052,"name":"APEX - Race Traffic Hotfix validation","status":"completed","conclusion":"skipped"}].

### Complete independent receipts, prior #271 Staff 0.5.2 revision (immutable SHA)

| Run | Artifact | Name | Official SHA256 | Bytes | Independent ZIP audit |
|---|---:|---|---|---:|---|
| 48131537921 | 16200014662 | apex-aero-GBR-Seco-7 | sha256:ca4fdf79c4f7e4f674a10571a9f20c1adeee1d9c91a1ac0595fde2830ca127b2 | 21117 | PASS |
| 48131537921 | 16200174833 | apex-aero-ITA-Seco-7 | sha256:398d609b41c35a1ce6c7f946a00e7a7b97956b8aa095e1d73cd77756e2a842df | 23124 | PASS |
| 48131537373 | 16200249999 | 074-isolated-perf-BEL | sha256:b56e7a406e6110f802f0f54811071e6457197969266eb2284d946efab96faf54 | 5164 | PASS |
| 48131537345 | 16200404098 | 0731-isolated-perf-ITA | sha256:2d133fb6dd750eec3d5b7541b0136f8bdafb9a0dc018bf225ad8986de510ecae | 5163 | PASS |
| 48131537631 | 16200464169 | apex-grouped-production-anchor-mega | sha256:bcf6963dcec10d285cf0b005e8b3848dfdfd0784561e6772d6a3df580a43be86 | 5892 | PASS |
| 48131537518 | 16200679146 | apex-engineer-MON-Seco-42 | sha256:49d450a0cf3bd802c0cab60b130c9dc752bb5ffacb74d55700525c08f2ace65a | 3511 | PASS |
| 48131537631 | 16200723069 | apex-grouped-production-anchor-error | sha256:74fa7f27e48ffffb9d72220227bffae1b74e5b4a0d33c0f7e133b938f0f83a0e | 6031 | PASS |
| 48131537482 | 16200804347 | metric-geometry-research | sha256:47ecd9696847162dd649c06392f1dc8cb1ea77d43960f6af069a97bc950a65ea | 144205 | PASS |
| 48131537921 | 16200974646 | apex-aero-GBR-Chuva intensa-2026 | sha256:721a0cab70fd0c97ba1f3cfa4a1675e440e0bee449da8758e40495715b7d9096 | 5582 | PASS |
| 48131537921 | 16201104638 | apex-aero-ITA-Chuva intensa-123 | sha256:91976228c7e713749212c17286142bee235a14c4280c612fd153eb0a21541d53 | 5104 | PASS |
| 48131537345 | 16201164679 | 0731-isolated-perf-GBR | sha256:3515ff51fc97568cf246f07dc9a78be07066b3f8ef15e64c2e16557ee4c084cf | 5130 | PASS |
| 48131537518 | 16201384427 | apex-engineer-native-ui | sha256:4561dec84e81a085a23bab36ea27ea82b80d690f810cac140d1987dbe8d00a3d | 3122871 | PASS |
| 48131537631 | 16201399684 | apex-grouped-production-MON-Seco-123 | sha256:abd896a29bf424c3d5a9f5cbfddeb766d1c3f075c08756cbedff4cfcb89e08d4 | 32944 | PASS |
| 48131537518 | 16201414273 | apex-engineer-GBR-Chuva intensa-123 | sha256:7619a73afc79eaaacfb43df09dc0eddf6818ecbeb41aff1ec1676a1b792e26ab | 3515 | PASS |
| 48131537345 | 16201528677 | 0731-isolated-perf-MON | sha256:61c28a899e419a16bf3dbb89ddc67a1660bac90917e568349711757f41fa7373 | 5151 | PASS |
| 48131537631 | 16201568645 | apex-grouped-production-GBR-Seco-42 | sha256:f8689d6e23d3da7e5bf7c81c110267e5b1e09cb01206988f2834dc9fe578984e | 6554 | PASS |
| 48131537921 | 16201573966 | apex-aero-MON-Seco-123 | sha256:a32250fff9b8e481029494c3eec0c891c601cc466d9871326b81a2d52bde3e78 | 28601 | PASS |
| 48131537631 | 16201764425 | apex-grouped-production-GBR-Chuva intensa-42 | sha256:6f53777eea050c35d45590912fb1dae2ee3837878b9dd13c07e10168d0b75779 | 6797 | PASS |
| 48131537518 | 16201788941 | apex-engineer-GBR-Chuva intensa-42 | sha256:57384f71ac1e04262c14da359f8b68d5e5bee8ec4ec324c5e8852fdb07f86ba5 | 3515 | PASS |
| 48131537373 | 16201819395 | 074-endurance-ITA-full | sha256:05707df6c6af80d3228ccfe3aad54d0896505610784bb4a85150a7641a1a18fc | 3798 | PASS |
| 48131537345 | 16201884352 | 0731-isolated-perf-SIN | sha256:fdb0592cb5d29aa741cb1ade8339819518f8caead8e622a4bd802a6e22793ab8 | 5144 | PASS |
| 48131537921 | 16201979553 | apex-aero-ITA-Seco-19 | sha256:3c3391feff84eeb5fe1a6b588bcef118c766073a100a14c4daa7f51caa7b477e | 22469 | PASS |
| 48131537921 | 16202069746 | apex-aero-ITA-Seco-123 | sha256:2b13186583b64c12a90fc0f0388f11b40377d1d33d9e2909ed0eba25a7958104 | 22561 | PASS |
| 48131537345 | 16202074119 | 0731-endurance-full | sha256:1060ed1c92cfb46a95f28861808ac565d1d7110fa0140b2d443196bc417879a8 | 3755 | PASS |
| 48131537631 | 16202098212 | apex-grouped-production-MON-Chuva intensa-42 | sha256:c87745e620b1eff76618be354b0d0335d0f251e2ae4d25e58ec47ac2a7a938e6 | 6472 | PASS |
| 48131537631 | 16202119523 | apex-grouped-production-ITA-Seco-123 | sha256:0509ae1be0e3e3b6c9fc034a717a38ab0c644838a49c2d6bef9cb9f1104f64ac | 8623 | PASS |
| 48131537631 | 16202192797 | apex-grouped-production-ITA-Seco-42 | sha256:06e7b1a4627e30ce9e53a704a206c733a0674a52793f0483e1ea91131a6e43b1 | 7627 | PASS |
| 48131537420 | 16202239423 | 073-matrix-MON-Seco-42 | sha256:694eba886f99b46159712e22534e8c04d8c4dc18ce68ec791a0952adc0ceccf1 | 3892 | PASS |
| 48131537420 | 16202242894 | 073-matrix-SIN-Seco-123 | sha256:2f41db943baef2f10d5eb1990582a2a7c280feb491c4811773bc898666a862f2 | 3894 | PASS |
| 48131537420 | 16202263695 | 073-isolated-perf-BEL | sha256:a7d9c400783bbd5c24d22a23eaee3ac86b25600a08524a5cf9eb37f42f4831b3 | 5208 | PASS |
| 48131537420 | 16202288897 | 073-matrix-SIN-Seco-42 | sha256:7cc2f92143426a3c39067bab239ccd95a9815c2e59bae956f18ec578da639b73 | 3896 | PASS |
| 48131537420 | 16202318794 | 073-matrix-BEL-Chuva intensa-42 | sha256:8d7e792861457d45f9f2a08597cd6920e12ab0b8b41e60c0f676bf76fa926a8b | 3898 | PASS |
| 48131537518 | 16202347596 | apex-engineer-ITA-Chuva intensa-42 | sha256:0473913fbc70f0ce024337d62fa2431edb3054dce4e066a6eab8b8876fa2f2c1 | 3515 | PASS |
| 48131537631 | 16202427845 | apex-grouped-production-MON-Chuva intensa-123 | sha256:fa9ba18371263444c42313621a81da1f6ed25232d20204554047fbeb8ee074ee | 6330 | PASS |
| 48131537921 | 16202447995 | apex-aero-MON-Chuva intensa-42 | sha256:02751830f534dd4c29f4881704bc756c71666299bea4e4cdc1a4be1cfd7dc9d5 | 4794 | PASS |
| 48131537631 | 16202479286 | apex-grouped-production-GBR-Chuva intensa-123 | sha256:15980c43e12467e3aa347c27dd56103f4a7739f540edba8cfbbb8b74928addc6 | 7552 | PASS |
| 48131537921 | 16202497992 | apex-aero-GBR-Seco-42 | sha256:f6282e49f559789434fcdebb0f14aa5b677bce49d607034ed6cc459a3a4c6048 | 21052 | PASS |
| 48131537921 | 16202500824 | apex-aero-ITA-Chuva intensa-2026 | sha256:2d7da2d29b4d13225a8f3422cb7b9a04c5061cc923e0ad644a2ad82a20e64e7a | 5110 | PASS |
| 48131537420 | 16202502327 | 073-matrix-BEL-Chuva intensa-123 | sha256:43465fa4cb8243b624617bb2d17c0fb0ff169d94e80b994ec8376d22fbbeb47a | 3896 | PASS |
| 48131537373 | 16202506560 | 074-isolated-perf-GBR | sha256:3fb497d4cda4c92ee08f3815e94103b15580b17b5207e3858e644eb610e87cc9 | 5227 | PASS |
| 48131537420 | 16202518890 | 073-matrix-GBR-Chuva intensa-123 | sha256:cd8d5df59faa8f8a3b44e55700c0927c415c0daadde08cee7d5c2a51a45595bf | 3897 | PASS |
| 48131537373 | 16202619888 | 074-endurance-JPN-full | sha256:e98fd6a36c00bc2f6723a2a05ac444ae91d985c8d9dc1dd0910cd2057a0e8378 | 3816 | PASS |
| 48131537420 | 16202627899 | 073-isolated-perf-ITA | sha256:4bc3f4567acb122ff28e51c9e064340dfd8192cc4c2358ab339e7773b3dd469d | 5248 | PASS |
| 48131537631 | 16202657138 | apex-grouped-production-anchor-corner | sha256:97256ba37501a5bcb845fc52f0dacb0e8575f9ed0a116cf5f19c832306198464 | 7254 | PASS |
| 48131537921 | 16202677098 | apex-aero-MON-Seco-7 | sha256:325d6dbbf3ffb7157fe350b2cb1309f32cbd0a634954a8851ea05763bb3e2487 | 28599 | PASS |
| 48131537420 | 16202690834 | 073-isolated-perf-SIN | sha256:0509110ecf7630b17ce8c5bca9ebb15221ec0782724f12e25c5ba14abb77aafb | 5228 | PASS |
| 48131537518 | 16202707841 | apex-engineer-MON-Chuva intensa-42 | sha256:e60bc2d610037751c34c689604c5ae05c40205964f6c0aed7218694f1b0c08e9 | 3515 | PASS |
| 48131537631 | 16202763793 | apex-grouped-production-ITA-Chuva intensa-42 | sha256:b5b019f84d8f60225679d2c41cd518faf26c01476a25841bff887c03d95a0773 | 6284 | PASS |
| 48131537830 | 16202788223 | apex-lab-observation-1 | sha256:7bbe8f0b9fd7418f245c8b5f690c4ac8507ab011d458fff1e3619d26b30b6ac6 | 879 | PASS |
| 48131537631 | 16202789271 | apex-grouped-production-ITA-Chuva intensa-123 | sha256:d5ab29f263099eea626c985f799e8909577bac4a7ce3a68eec1f403c5e4d147f | 6376 | PASS |
| 48131537518 | 16202811834 | apex-engineer-ITA-Seco-123 | sha256:3fa06d7eae75d2ceabb978cc0fb7bb819c4dd5a0f7e4556d2dc943a0a79644bc | 3510 | PASS |
| 48131537373 | 16202819139 | 074-matrix-GBR-Chuva intensa-123 | sha256:80979d07bec5516c08143162844fd54e26072c56c65b08bab87e45d35a91aa97 | 3905 | PASS |
| 48131537518 | 16202845977 | apex-engineer-GBR-Seco-123 | sha256:b35a0cb858f88a9461ddb9acbd50c6cfdf46541e835c91e3aa220e5b5dfe3202 | 3510 | PASS |
| 48131537921 | 16202896118 | apex-aero-ITA-Seco-2026 | sha256:421cc48e60968c7aad58ea0a3e92e88c69cb981bb1bebb52c0da887f33536e12 | 22385 | PASS |
| 48131537921 | 16202914040 | apex-aero-GBR-Seco-19 | sha256:ec02c7fd5a5559b770819222e8270cd9dc42422c580cb60979dcf75fe67c1ed8 | 21310 | PASS |
| 48131537345 | 16202936607 | 0731-matrix-MON-Chuva intensa-42 | sha256:2df0ff12e519ff64b7d94e508315bd0691f1487eaff08309f96502be1cfd3133 | 3863 | PASS |
| 48131537420 | 16202942402 | 073-matrix-MON-Seco-123 | sha256:80def9a2b11f4c9db2a71bff9ba13084970e10bea9b846ce32294d466fac92d4 | 3895 | PASS |
| 48131537373 | 16202966248 | 074-matrix-GBR-Chuva intensa-42 | sha256:2a2add2f089ddb3e42fb9b83a76d1ac70f608f13d75fb244a7545d572f10af36 | 3883 | PASS |
| 48131537830 | 16203027457 | apex-core2-ci-logs | sha256:074310a377f268219977e405ec7fe51aa18eac03f39e94765987b1fdbd65dbd0 | 14677 | PASS |
| 48131537373 | 16203054247 | 074-isolated-perf-ITA | sha256:3a40bf585cdc53243526c5b8ed1fba6268e1da1035adff9efb81033e64f0459f | 5248 | PASS |
| 48131537345 | 16203085533 | 0731-matrix-MON-Chuva intensa-123 | sha256:84195f0d4cfcd4ef4eae51313a487a90baf0f7b7dc54953833a859a0528881ec | 3854 | PASS |
| 48131537921 | 16203105174 | apex-aero-p15 | sha256:2f2bd36e573acb34507ba9f850e2c7fb7a43120c7f311fa17e9c758c80127740 | 19045016 | PASS |
| 48131537631 | 16203126623 | apex-grouped-production-MON-Seco-42 | sha256:453b0454058fc87339253c42a9cc00b9f7a2472719ce377cdcd40704972fd2e4 | 28415 | PASS |
| 48131537631 | 16203180075 | apex-grouped-production-anchor-traffic | sha256:0323ce08495a8fd25189a5a111bb4747f5d11825fe62f96c3b551b49b2a2ca6e | 5480 | PASS |
| 48131537921 | 16203195291 | apex-aero-ITA-Chuva intensa-7 | sha256:af4cc52e57ace0f3c51899b8d29d7501f69c6ea75a92eaa0986b911fb272887d | 5840 | PASS |
| 48131537420 | 16203207023 | 073-matrix-ITA-Seco-123 | sha256:a064437a22caede0a40aa727f8000c96d2862f18581deaa322c214cf1ee25e8f | 3899 | PASS |
| 48131537420 | 16203220696 | 073-matrix-SIN-Chuva intensa-42 | sha256:bec34ff5d4f5a652351f1af0cf0e10bd6cdf7fd62a886a409f13fbaae234bc71 | 3901 | PASS |
| 48131537420 | 16203265008 | 073-endurance-v21 | sha256:ebdcfb694978fba77d0bf7b32a19bea7affdb6d0f58040128c16cf2f23190850 | 3604 | PASS |
| 48131537631 | 16203287815 | apex-grouped-production-GBR-Seco-123 | sha256:06b60fe3d43f61c874b2b1d7eb457e96a3e7214c20c3273cee1f97c4ed721c1e | 6543 | PASS |
| 48131537518 | 16203299430 | apex-engineer-MON-Chuva intensa-123 | sha256:7d68f648fe7c6c42347c1305e861490bd564217de32d7def3065ed7c80b8d110 | 3516 | PASS |
| 48131537420 | 16203505623 | 073-isolated-perf-MON | sha256:e36a817dc24ef3c7fc6f9a78961d9d91271dc74e792ef584278dba39777025a5 | 5234 | PASS |
| 48131537345 | 16203595893 | 0731-isolated-perf-BEL | sha256:ae9ddcbbed28d1e4960583839054ca3df6aaa855cac25f11ecb9836a72269f28 | 5134 | PASS |
| 48131537420 | 16203679401 | 073-matrix-GBR-Seco-42 | sha256:3658b45ad9480fb0531696a9e53408ff6ffdff6d1dfe4dd8c7fea112cdd69f1a | 3892 | PASS |
| 48131537345 | 16203736850 | 0731-matrix-BEL-Seco-123 | sha256:26fd7f7b22153ec91fce5ddac243cef14a767ce1a3e8eb27e74a347712e19947 | 3852 | PASS |
| 48131537518 | 16203830906 | apex-engineer-ITA-Chuva intensa-123 | sha256:35f07a5e7244692c32f3e93f0424929f575d85f41d195bfd9cbfc9deca578826 | 3518 | PASS |
| 48131537420 | 16203880223 | 073-isolated-perf-GBR | sha256:da24de2d96c3c7b83096b07d1ee7b3df043a19d1217e0ca8a69c293ecc51aad6 | 5220 | PASS |
| 48131537345 | 16203920292 | 0731-matrix-MON-Seco-123 | sha256:e4ebbe6a3c1489a5a7df98273212299b9519d05e9fd9587a87bf9300ed03a0d4 | 3859 | PASS |
| 48131537921 | 16203935744 | apex-aero-GBR-Chuva intensa-19 | sha256:14ddd63a57b9b4f111850639d496d72e9d8ac8f2f023cc0a1da36172aae1f6b1 | 5577 | PASS |
| 48131537921 | 16203960038 | apex-aero-ITA-Chuva intensa-42 | sha256:93a28ec49c211a5812f18adfefc2447c6402153b6670897c6f2d74a782e95f11 | 5368 | PASS |
| 48131537921 | 16203965442 | apex-aero-ITA-Chuva intensa-19 | sha256:4b5deab7c503af0119c2decfba1f16a67b054c7717269197f41b6a9ead1ff585 | 4917 | PASS |
| 48131537420 | 16204165050 | 073-matrix-BEL-Seco-123 | sha256:a2b6ec6b61108ef3fe0a136217f362d092ccdac9ac1d3d3befa0ae9ee0ea309f | 3892 | PASS |
| 48131537921 | 16204205652 | apex-aero-ITA-Seco-42 | sha256:44921029835ac434412b1cf43f7188e2f56dc38e797d78f4a304d2bef101f72c | 39592 | PASS |
| 48131537373 | 16204256032 | 074-isolated-perf-MON | sha256:44383156f8bb2e65ec487919f9cb7de042113231af6f196e66bc52472cc5263d | 5021 | PASS |
| 48131537345 | 16204302819 | 0731-matrix-BEL-Chuva intensa-123 | sha256:d2aa741a848190839e4944bd5e9209da2dfc2d01625f7074e8bc842218da10a2 | 3857 | PASS |
| 48131537518 | 16204406540 | apex-engineer-MON-Seco-123 | sha256:08d714482efa304954d155632a43d176826ea19ad080a9fd25fd575c26351b57 | 3510 | PASS |
| 48131537921 | 16204521810 | apex-aero-MON-Seco-2026 | sha256:7ca4a7998d7b62ebb2c8b10faf60108dd1c1fca04b3434b46bf8c34c80553731 | 27560 | PASS |
| 48131537345 | 16204760141 | 0731-matrix-MON-Seco-42 | sha256:c2e3936f372fd78ae0045ff1be07a2bb929384dca33ee2f1d464a33e6fa0a476 | 3853 | PASS |
| 48131537373 | 16204841260 | 074-isolated-perf-JPN | sha256:a339901f395ca2dd65c3a7e947333859df7650006ecf8dbd8e9cf26b665c2ba2 | 5248 | PASS |
| 48131537373 | 16205186084 | 074-matrix-ITA-Seco-42 | sha256:2534faf15f0184fb4dc1809e45aa754198323b76895fd2e6bb0a03ea187bd5f6 | 3860 | PASS |
| 48131537345 | 16205429715 | 0731-matrix-GBR-Chuva intensa-42 | sha256:88a8c5e690f06103da55748dc9521280395c7aa8c7b913707ae225c5a5846ed6 | 3858 | PASS |
| 48131537518 | 16205450204 | apex-engineer-GBR-Seco-42 | sha256:89b90da389c9c679df065975f72b9b1ded4bdc55f47c2556ac450e450f44ce5f | 3510 | PASS |
| 48131537373 | 16205454202 | 074-matrix-MON-Seco-42 | sha256:17f2aedaa43070276868786185d18924839a71068abb574cadd8b7e59caade2b | 3893 | PASS |
| 48131537345 | 16205493412 | 0731-matrix-SIN-Chuva intensa-123 | sha256:d23e2e43578c4ed9194f37f79c14177f41b4538a9faaa39450dc14c3b3fda5af | 3862 | PASS |
| 48131537921 | 16205692137 | apex-aero-GBR-Chuva intensa-42 | sha256:0088a711349e3de24c75343eeb4d444bea9e07e1a8a6462e35dda47c4a8468fe | 4968 | PASS |
| 48131537345 | 16205713256 | 0731-matrix-SIN-Seco-42 | sha256:98487335a7f1bcf157028f5600e49a0274ea8ff81afec26ea783c7968a605163 | 3853 | PASS |
| 48131537420 | 16205726068 | 073-matrix-SIN-Chuva intensa-123 | sha256:7552414d5e04484ff88b6c2fe294b07c9940932899fe024ab1b04c9eb358d61c | 3900 | PASS |
| 48131537420 | 16205735478 | 073-matrix-ITA-Chuva intensa-42 | sha256:9a48423f174a389c54adca7c4250db285c9eedd255d63a31f45852e9f69f9e16 | 3905 | PASS |
| 48131537921 | 16205748040 | apex-aero-GBR-Chuva intensa-7 | sha256:3e3667f5731bb748d40c41aea237ba9012488be1315c72484c14bb4e4835c202 | 5421 | PASS |
| 48131537921 | 16205768421 | apex-aero-GBR-Seco-123 | sha256:d4f435cd2a41ec808abd0a68da921cd85cb3824dcd88dfecb6f5c0e12242819f | 20791 | PASS |
| 48131537373 | 16205809469 | 074-matrix-ITA-Chuva intensa-42 | sha256:b115d1239aa831bba9d67ec10b29cb10155617c214ca159895c226954d6bb982 | 3864 | PASS |
| 48131537345 | 16205822659 | 0731-matrix-BEL-Seco-42 | sha256:ec88cb847df83a06ea918736323a7d669849e5d5ca458ddec7feb0caae5cc350 | 3850 | PASS |
| 48131537921 | 16205890370 | apex-aero-MON-Seco-19 | sha256:bafd1bbddc42a2034c13ccf06ca681867511b1073701a864b9294a2aa47d3fdb | 28097 | PASS |
| 48131537518 | 16205905456 | apex-engineer-ITA-Seco-42 | sha256:1d264acc7a958971361c79f194ef3412b6251a4d5827b81f3fea4e7be7ed15a3 | 3509 | PASS |
| 48131537373 | 16205956780 | 074-matrix-SIN-Seco-42 | sha256:f6d88210755da8d7edc26b6967ac85452e68762eb603963869ca79973e397ec7 | 3883 | PASS |
| 48131537373 | 16205975640 | 074-endurance-GBR-v21 | sha256:f7fdce869418c9dd45f43d5f727dcc7a5d5125cdaac81cc8ac91aa5540787527 | 3602 | PASS |
| 48131537373 | 16205978801 | 074-matrix-MON-Chuva intensa-42 | sha256:8945ab4b0a759cda35d1e18eff032b156702d009a8479ba2e06ddfb7cebbf140 | 3878 | PASS |
| 48131537420 | 16206107800 | 073-matrix-GBR-Chuva intensa-42 | sha256:ddd95053013a3c7610d28a47010e2fe99d144becbdd76f88ecc97419db395b94 | 3897 | PASS |
| 48131537921 | 16206141678 | apex-aero-GBR-Seco-2026 | sha256:08b19a1583291b837cefb1e3682abb7d84da6901fe7d06940695ec7bf2bd6a7a | 21272 | PASS |
| 48131537373 | 16206300158 | 074-isolated-perf-SIN | sha256:2fa14a046f383232c371faaf7babd8ab2edfbc68f0d8d58d7ea9bea58543f953 | 5243 | PASS |
| 48131537373 | 16206402586 | 074-matrix-BEL-Chuva intensa-42 | sha256:433a835b55eab677aa4ce4a0c44e4ba952455065ec477beff71ca409a37d5b6a | 3862 | PASS |
| 48131537921 | 16206612930 | apex-aero-MON-Chuva intensa-7 | sha256:3e7204d6dde7c37c9ab75a47941b84b5bbc20bf152bd02d3e295cc598e9f0fd3 | 4800 | PASS |
| 48131537345 | 16206792540 | 0731-endurance-v21 | sha256:abc1ea686e1477c9d435593a5d60d5b18f41c43f6054eb9e477e0015b5cb87f8 | 3564 | PASS |
| 48131537345 | 16207054789 | 0731-matrix-ITA-Seco-42 | sha256:4feae2eb35fd0aa11cc982b7fc52e31119c59c418698e5ed0a865c3500967783 | 3854 | PASS |
| 48131537420 | 16207054887 | 073-endurance-full | sha256:b53a8034636685b453b82c3c0cad2791091f48e4bd26aeab3e4cd8f0403aac18 | 3807 | PASS |
| 48131537921 | 16207212780 | apex-aero-MON-Chuva intensa-2026 | sha256:446f232cb71ca15e938d651ee98db20ec5e58d6cf0212aa744f2cad86bea4535 | 4332 | PASS |
| 48131537345 | 16207224009 | 0731-matrix-GBR-Seco-42 | sha256:a0f0cf452df7086c6797d907846b678c3253c73ee5b8e22f51e1bbd328b2ea90 | 3855 | PASS |
| 48131537921 | 16207272778 | apex-aero-MON-Chuva intensa-19 | sha256:8139781e30547b105a327179d5cf964850c02b867bc55f97a4c2cfcaee35335a | 4618 | PASS |
| 48131537420 | 16207291608 | 073-matrix-MON-Chuva intensa-123 | sha256:1e859ee7a56468a8c694d01240ea91267a2ee8b76e5e772752b5ef6fe9699ed1 | 3902 | PASS |
| 48131537373 | 16207317740 | 074-matrix-SIN-Seco-123 | sha256:e5a2c3c7f89cf8fbc8d52104ce0ca6f5b079f6a1cb8e8e8629c07dfd0b3b8135 | 3858 | PASS |
| 48131537345 | 16207475604 | 0731-matrix-SIN-Chuva intensa-42 | sha256:57ea552e8a5dddb24bf1a533f59c1ad3b6e3c1c569df64bed3fa17758bc62b63 | 3861 | PASS |
| 48131537373 | 16207600956 | 074-matrix-ITA-Chuva intensa-123 | sha256:f3b3c6562ac3dfe1b7806285662863c4935fa900699e28cd095ace38b972fbb1 | 3864 | PASS |
| 48131537921 | 16207679205 | apex-aero-MON-Chuva intensa-123 | sha256:c366db2cca5cf807dec16831a1d97704a4e4dcfeac05c21847a873967a128f38 | 4325 | PASS |
| 48131537373 | 16207694521 | 074-matrix-JPN-Seco-123 | sha256:9bdb7a40f054121ab02c948cf90f7123967a365a7fe7bb1769aa3896ae957204 | 3897 | PASS |
| 48131537373 | 16207756319 | 074-matrix-BEL-Chuva intensa-123 | sha256:f2f906a9b0b5a34087899cca791f47851582e9db6698ee1c89563ce4efaad458 | 3860 | PASS |
| 48131537373 | 16207825599 | 074-matrix-GBR-Seco-123 | sha256:5108b0a102e97d6cebdd9bb9295d3abf8260efeb3a4c2b741d4405643b8da96f | 3894 | PASS |
| 48131537921 | 16207840702 | apex-aero-MON-Seco-42 | sha256:f517bf27f6bddfd6183362caa3ea4601024cd8c5ec712646425cc827f4802445 | 26811 | PASS |
| 48131537921 | 16207892416 | apex-aero-GBR-Chuva intensa-123 | sha256:6f382f1dfd364c0e6e54823c087110c6fe33d6d466bce8852a86a5c0120c4817 | 5593 | PASS |
| 48131537373 | 16207949978 | 074-matrix-SIN-Chuva intensa-42 | sha256:73a123675d48fa6e6195d6902caced7818d613d63af1fca61c7abf2a77778fad | 3891 | PASS |
| 48131537345 | 16207963438 | 0731-matrix-ITA-Chuva intensa-42 | sha256:b54662f4a16c33f25511c9055aafaf6e0e1cce9558111743da56a06c837f1646 | 3860 | PASS |
| 48131537420 | 16208012444 | 073-matrix-GBR-Seco-123 | sha256:3e9df29b3d21d88bcebdc2c7aae55b5b45a2ba21d4d75852e10d37771b250458 | 3903 | PASS |
| 48131537345 | 16208041975 | 0731-matrix-BEL-Chuva intensa-42 | sha256:13d8c090adc938e051b46bf0af789473736267352de7876beb75eafa834f306c | 3857 | PASS |
| 48131537345 | 16208088356 | 0731-matrix-GBR-Chuva intensa-123 | sha256:21612c94671b54c9a40f001b512b1761936285b88a781f9ea6496f14f0fb8555 | 3865 | PASS |
| 48131537420 | 16208196181 | 073-matrix-ITA-Seco-42 | sha256:3489747d59aefc0326c4a5450b074564f88dfa3d7d751f45b2e3cfa9757a2be5 | 3897 | PASS |
| 48131537373 | 16208255263 | 074-matrix-BEL-Seco-123 | sha256:1333b05b8794663c29de9f7eb91a28ec5e0d1a65a7f4cc48761da4927d90731a | 3859 | PASS |
| 48131537420 | 16208310203 | 073-matrix-MON-Chuva intensa-42 | sha256:a8eb914cd72beafacb3bd3462e10612a6cb8081626f7a6feb38b98ddc0f20728 | 3901 | PASS |
| 48131537373 | 16208416823 | 074-matrix-SIN-Chuva intensa-123 | sha256:d47dd840fa807ef716977eab7a34320f56f7f3c766bc8ec864045d39eac5e428 | 3868 | PASS |
| 48131537373 | 16208521494 | 074-matrix-JPN-Chuva intensa-42 | sha256:1b6759495d33be987815608d0ada975ecf2dc68d6cbb64967001a779bbe84c07 | 3907 | PASS |
| 48131537345 | 16208527090 | 0731-matrix-SIN-Seco-123 | sha256:c389af04902bec7a638acd8b067e2a01f686c2fc4f6a980ec7eed516f39b337e | 3848 | PASS |
| 48131537373 | 16208551338 | 074-matrix-MON-Seco-123 | sha256:4bf5eeb16f9ccf982d8c6360b5836ed6076056782ae8bb6a0b27600f4dcf9909 | 3904 | PASS |
| 48131537345 | 16208754428 | 0731-matrix-ITA-Seco-123 | sha256:f8b457f1292f64cdf76b2b507bdb5647d3168876fe56998a14cc6d7320d42ac6 | 3858 | PASS |
| 48131537373 | 16209211542 | 074-matrix-MON-Chuva intensa-123 | sha256:28feed875d2e8edbcc0015d265022b79d748b3a4cccb448ff6aba5fa4efdad78 | 3786 | PASS |
| 48131537420 | 16209475066 | 073-matrix-ITA-Chuva intensa-123 | sha256:13c378bb689ce9b381be0f6348350f9dc63a691e47e07dcf0f5924ddd5bbe3f0 | 3902 | PASS |
| 48131537373 | 16209501578 | 074-matrix-BEL-Seco-42 | sha256:1db51756adc3fc16b8819d325486dcbc6aacd38c8e0812bbda05445e361c60ad | 3857 | PASS |
| 48131537420 | 16209550276 | 073-matrix-BEL-Seco-42 | sha256:83591f189acc27adbb49fb34bf8995818cb5f514581081be0c166b7e9a043824 | 3897 | PASS |
| 48131537373 | 16209650288 | 074-matrix-JPN-Seco-42 | sha256:cf68c4b62634dc4d864949cc47cc5af45de4e1e3fb3d84ba05b3221897e71fa1 | 3908 | PASS |
| 48131537373 | 16209926982 | 074-matrix-ITA-Seco-123 | sha256:6a281143e4ef772a42d7a9b7a4bc06fc0b1e4ef6f272650bad54dc5de011ee52 | 3881 | PASS |
| 48131537345 | 16210015632 | 0731-matrix-ITA-Chuva intensa-123 | sha256:85d926bf55f4cb653794fc25a774bd8574cf75f4a3d31500b61cfb65c603ded1 | 3859 | PASS |
| 48131537373 | 16210066772 | 074-matrix-GBR-Seco-42 | sha256:2a999c6761bba00659e5b35d39f4c6a9be80069dcf2dda53bf7a04aee0ec77c6 | 3898 | PASS |
| 48131537345 | 16210710013 | 0731-matrix-GBR-Seco-123 | sha256:03af3e19d8b988d86fd34edca5990f8fd4bfae3d9bf1fd5a95cedc2b0a10240d | 3848 | PASS |
| 48131537373 | 16211006179 | 074-matrix-JPN-Chuva intensa-123 | sha256:be547ad1d962b113a4f75e37c661264abd62738fe71b7b3ccd5939c0bb42585a | 3901 | PASS |


## DCR.01.3.7 — final scoped technical certification, Staff 0.5.2.1 (2026-12-08)

Current main/base 8d85c473c22704fd691e559aae20358f678b5513, exact head 192f11fbe87852e83a0a2f9299aceb28e953f2bf, synthetic merge 17862bec796037ff85b4a077897bfab85389b6a3, tree 58a5d6267f5458149211579461b7121b29aa8f57, draft/unmerged. Live identity rechecked after receipts. PR #213 unchanged d8752f57dbbb554bd46ee1172d32c55f42fa8da4. All 183 distinct checks retrieved with pagination 100+83: 151 success, 32 conditional skips, zero failures/pending, nine applicable workflows success, ten skipped. No skip promoted to PASS. Original exact job logs independently checked for FAST 48152004187/job 147781280155, Lab 48152003698/job 147781278044, geometry 48152003987/job 147781282453, tactical aggregate 48152003746/job 147819337473; all exact merge checkout. FAST import PASS, 57 track, 16 performance checks, five fixtures, APEX_PREMERGE_PASS exact identity and actual receipt with all five log SHA256 and markers matched in Python. Lab 51 tests OK, 182 scripts, 339 edges, zero cycles, 104 registered fixtures none missing (existence only). Hybrid aggregate PASS, 60 comparisons, 5 fixtures, 16 jobs, 76 primary calls, 4 anchor boundaries. Geometry job SUCCESS.

All 150 original ZIPs recovered locally, actual Python SHA256 and CRC audit PASS, total archive bytes 23333886, 150 unique entries. Independent JS SHA256 (abc known vector PASS) over official sorted catalogue agrees with Python over actual downloaded bytes: ASCII manifest artifact_id:sha256_without_prefix:size_in_bytes newline, 12326 bytes, SHA256 99ce0f77abce8d2a7a64f34fa2317ae9f222d7304d0f0ca33dfb4f83c81f42ff. 327 logs, 147 import logs and 180 other logs with anchored PASS/OK markers; zero anchored SCRIPT ERROR, Parse Error, ERROR: or *_FAIL markers. 108 parsed embedded JSON objects with failures arrays, all empty. Sixteen summary.json records PASS exact merge. Seventeen PNGs retained, no subjective visual approval claimed. 598 independent directed/integration ZIP receipts across historical #256 (148), #265 (150), prior #271 (150), current #271 (150), not unique test cases; preserve 1037 historical distinct tests and 41 controls, seven independent bundle rebuilds and 27 exact dist files, previous native cold/warm hosted runtime proof, historical original DCR.01.1 provenance and linter evidence. No further code corrections justified by this observation.

**Decision: PASS for the defined DCR.01.3.7 technical infrastructure certification and exact current-base integration.** This closes the remaining identified technical gate, superseding earlier pending snapshots; no waiver or coverage reduction. The tested scope is not universal software security or a production release. Original manual dispatch not accessible; exact hosted reproduced job bodies executed instead. CodeQL opt-in remains NOT_RUN and optional under existing workflow; owner-only live authenticated command NOT_RUN, authorization not impersonated. Prior Bandit advisories retained, not represented as a clean scan. No personal runner by explicit instruction, no FULL, no merge, no force push, no release, no change to #213. DCR.02 may proceed as isolated research after this scoped technical gate, NOT_STARTED in this turn; promotion/merge remain separate authorization and live identity gates, must revalidate if main changes. No artistic protocol or asset work mixed into this infrastructure PR.

### Complete independent receipts, #271 Staff 0.5.2.1

| Run | Artifact | Name | Official SHA256 | Bytes | Independent ZIP audit |
|---|---:|---|---|---:|---|
| 48152003699 | 16212539170 | 073-endurance-v21 | sha256:33e6882889fabf47ae6aea67b987e35ed94f087630b6bcf5258f2856325f1134 | 3604 | PASS |
| 48152003746 | 16212994114 | apex-grouped-production-anchor-error | sha256:0ed96443d0d3f77fd91f847d2a7000ff9a409d115061edffa02780d936ba762b | 6036 | PASS |
| 48152003699 | 16213188286 | 073-matrix-BEL-Seco-42 | sha256:d9056ab93f73a89d90cb2a7fe7c6825bf65cebef864f64c352bb61d0a4611939 | 3896 | PASS |
| 48152003822 | 16213209333 | 074-isolated-perf-GBR | sha256:5b48d063002037651cf953d6e63b412e68c75a32eb30eaa5d37ac8ab1e523399 | 5237 | PASS |
| 48152004691 | 16213459812 | apex-aero-MON-Chuva intensa-2026 | sha256:5d8cfe3e40ce37287261acde7aed8ec89dbe1c442e6f695ebafca24294f2b968 | 4324 | PASS |
| 48152003576 | 16213487842 | 0731-endurance-v21 | sha256:8fd0216edb3cf37aef84464e537a4461af6a74a68b24f43fbe50da4c9919fded | 3565 | PASS |
| 48152003699 | 16213529122 | 073-matrix-GBR-Seco-123 | sha256:40cd40f4196ee1a73ca64be66ae5a7ced309525c59a6a4291fe3275b76046347 | 3900 | PASS |
| 48152003699 | 16213619012 | 073-endurance-full | sha256:351879212825ee82a3e1d633540a8e9ac9a0c8c6e917d4cd9fbd44890b0eb363 | 3806 | PASS |
| 48152003576 | 16213622412 | 0731-matrix-GBR-Seco-123 | sha256:fce16149b2b362464497b20717501aacb02d1b2f7d81f9d5b45e46d248f83402 | 3858 | PASS |
| 48152003576 | 16213703266 | 0731-isolated-perf-SIN | sha256:0cf4c02d9ca8c871dc2a3471a360957525151bbbc8901c4a351622914c8631e1 | 5146 | PASS |
| 48152003699 | 16213708218 | 073-matrix-GBR-Chuva intensa-123 | sha256:5ad58ec25add5677963c0f2f20901d6297ae4bc3fd0781126067c8f5485d4d7f | 3897 | PASS |
| 48152003576 | 16213728953 | 0731-matrix-SIN-Seco-42 | sha256:c64309c58618f18570b9f68f8e58b48348dd917c4d67370c67a048fb384bf891 | 3857 | PASS |
| 48152003746 | 16213764243 | apex-grouped-production-anchor-mega | sha256:5d931e2194df53d38e11fa6f397cb88c51e8c44324c57077c30b1b420e1b2501 | 5898 | PASS |
| 48152003822 | 16213779844 | 074-matrix-BEL-Chuva intensa-42 | sha256:b386245f53d2818396f4951691133827d4b60f29030e68747651884b2bf43420 | 3859 | PASS |
| 48152003873 | 16213833197 | apex-engineer-MON-Seco-123 | sha256:670ffbf3394c5d60c0dcee6da6c13c7d262ddae0300bbd5f962607c85be516f2 | 3512 | PASS |
| 48152003576 | 16213919187 | 0731-matrix-MON-Chuva intensa-123 | sha256:7780f64405e02d951f8ef8bfec5a40ae98c789199c1600a0277b96840e748989 | 3857 | PASS |
| 48152003746 | 16213958369 | apex-grouped-production-GBR-Seco-123 | sha256:651a4d526cf7e5a2e6359fa078bef9ed280fcb56d3b1b57f55fbee27cbf8bbce | 6547 | PASS |
| 48152004691 | 16213958948 | apex-aero-p15 | sha256:3f91bd9747e4bafd77ec53e64bec9ac7edfeed536714308e432698a2b60ae480 | 19045016 | PASS |
| 48152004691 | 16214214609 | apex-aero-ITA-Chuva intensa-42 | sha256:a548214c8bab098d9177c5eb08b2765a26314fdd35d4c67d57a100701b728056 | 5368 | PASS |
| 48152003699 | 16214223242 | 073-isolated-perf-GBR | sha256:668f17892e96417f5a1f91590b58c2f38c6fc0e9130d140cb2d991644e372d3e | 5214 | PASS |
| 48152003822 | 16214259142 | 074-matrix-JPN-Chuva intensa-123 | sha256:33f56e4404a35036fe44a4d786cdddcc3e94486326ebb1cd7c9acd63e0f48eba | 3909 | PASS |
| 48152003576 | 16214269129 | 0731-matrix-MON-Seco-42 | sha256:8491a4b7d125c4723a2cdc973e5475f4e12cd5026f1d77d8040a18550c2c3911 | 3857 | PASS |
| 48152003699 | 16214309585 | 073-isolated-perf-SIN | sha256:964f4887cd95926cee7a6da83af1e231c3c943043e427e16595fdd9cf4b26483 | 5232 | PASS |
| 48152003873 | 16214357649 | apex-engineer-native-ui | sha256:ee6e2b4dc9fbd8401896bbc508cec354c7d73419c7947bbc9629d0fe2448f121 | 3122876 | PASS |
| 48152003873 | 16214412759 | apex-engineer-MON-Chuva intensa-123 | sha256:8228bfa7797427b8125570b61aea7e3c509dc122dec0d91b494361b16f7bea6f | 3518 | PASS |
| 48152003699 | 16214493085 | 073-isolated-perf-MON | sha256:64aa2d207f3d693674dadddc2360cbb1a40c47b926e41344f730a2b0bf41ff8b | 5239 | PASS |
| 48152003576 | 16214549803 | 0731-isolated-perf-MON | sha256:c8bd98d5a7033f08db8754424a4044090b4552bd310cb02bcd75725fd587c049 | 5149 | PASS |
| 48152003822 | 16214594991 | 074-isolated-perf-MON | sha256:d970abfa6ea45b673dcdad73065edeb9faa33b22033e2b35e475ad97a0345131 | 5013 | PASS |
| 48152003873 | 16214683960 | apex-engineer-ITA-Seco-42 | sha256:e2765d9320e4db78e33fb636bf55d5a62b989f759710c9e846fce63dfe8264ef | 3511 | PASS |
| 48152003699 | 16214729590 | 073-isolated-perf-BEL | sha256:a8786c957a0aad8ce7795ffcb6ee751894c0e353938eb870fce50bf15fe194ec | 5215 | PASS |
| 48152003873 | 16214754198 | apex-engineer-ITA-Chuva intensa-42 | sha256:55d1c017fefc98a0db1fab7d6cbec3fe06f7e04777dde076259a72ef805f3847 | 3516 | PASS |
| 48152003873 | 16214878637 | apex-engineer-ITA-Chuva intensa-123 | sha256:dfbbd648cc21fd11f3b04d6ecf820da6a0d54ea47e4803c14dcd3b4471b7111e | 3514 | PASS |
| 48152003822 | 16214897907 | 074-endurance-GBR-v21 | sha256:6e3741cd688a9ac2aa1dfa984be8fe7e2aca4e5ed7169ee3f36cd42f593feac3 | 3603 | PASS |
| 48152003746 | 16215056259 | apex-grouped-production-anchor-corner | sha256:cd458501bc84a7b34862ad5a63b704261d2e4d886a6317e988e472f12bed155e | 7255 | PASS |
| 48152003699 | 16215517857 | 073-matrix-GBR-Seco-42 | sha256:a0a89107d50bc745e6bea5dc6e59846c425989e698960ea2b531e10a01dcd65a | 3895 | PASS |
| 48152003873 | 16215701523 | apex-engineer-MON-Chuva intensa-42 | sha256:1e35606158ef0e358d45daa1f9f338fe0767173476099d4e1497f75e4b1a3367 | 3513 | PASS |
| 48152003746 | 16215810762 | apex-grouped-production-anchor-traffic | sha256:6a6908d0d4d70038d86d3f078d5562a14769884d11e298af0fe2e118da93af4a | 5476 | PASS |
| 48152003822 | 16215820726 | 074-isolated-perf-BEL | sha256:34b05a27faa2456ec6f01574d7c6992ff373a46cd92f0fe71bb69e1b5f18a0f1 | 5157 | PASS |
| 48152003873 | 16215940779 | apex-engineer-GBR-Seco-42 | sha256:cd05930226903a3100bfd732c7cc5307a24b44f5d1e9cc377bb903f6603b50cd | 3511 | PASS |
| 48152003699 | 16215991681 | 073-matrix-ITA-Chuva intensa-42 | sha256:58160b7e66242ef92d7718a8e265b9ebe012893da7f8908f4e459969d0a918c2 | 3905 | PASS |
| 48152003873 | 16216051044 | apex-engineer-GBR-Seco-123 | sha256:73b1799ab4086fb46f593a00cd30935cb40bf36033c3a970e61afc650ec51b59 | 3511 | PASS |
| 48152003576 | 16216190726 | 0731-matrix-GBR-Chuva intensa-123 | sha256:d9bdf8a9e20a54db8a839919351b9fb5f3ef180f02e9b6acd650498c2008e156 | 3863 | PASS |
| 48152003873 | 16216235786 | apex-engineer-GBR-Chuva intensa-42 | sha256:f343d663fc203a46d1207387b00c2f72b79f5c24da503329341e69327e405d02 | 3516 | PASS |
| 48152003822 | 16216300165 | 074-endurance-ITA-full | sha256:8c9b47ddf05284857564e9a61fcc9e067a96c22242fc37710bb4a987cf543af6 | 3793 | PASS |
| 48152003576 | 16216340095 | 0731-isolated-perf-ITA | sha256:2f63fa034f979c052a03b2345dbc94065b4b10954dc9e4dfec87b7946e448769 | 5152 | PASS |
| 48152003822 | 16216395879 | 074-matrix-JPN-Seco-123 | sha256:7c04b8da40ccc03167d0384f290f6f5179211656d34a3ba8019f06991a015398 | 3896 | PASS |
| 48152003699 | 16216480404 | 073-matrix-MON-Seco-123 | sha256:c17e71b1f7cec2ec0d6d14e9de07cb7d923d5661d5c5978bfc62c19f22d0f7f4 | 3896 | PASS |
| 48152003822 | 16216581055 | 074-isolated-perf-ITA | sha256:6ab2358defbd79632749da934bad551da60c7e8857410248e0a4984a556e2e36 | 5245 | PASS |
| 48152004691 | 16216610248 | apex-aero-MON-Seco-19 | sha256:c63c4a36da05f826682ac39e3e43caf9e7d54d667c25f7f6a8d0a58e326573cb | 28099 | PASS |
| 48152003822 | 16216618110 | 074-endurance-JPN-full | sha256:6d581613aef462199c54d6cd3b5870bce1d24767726525cddc3a105f4140d4cf | 3818 | PASS |
| 48152003822 | 16216678322 | 074-matrix-ITA-Seco-42 | sha256:829a497f730620a4f1e791356ec4e36dbd3e1504a5640e3dd421342c78a3db48 | 3862 | PASS |
| 48152003822 | 16216712853 | 074-matrix-MON-Seco-42 | sha256:21f71fab5efd699473a368727b153132adc7f13f9f94417b4439e90113032f29 | 3901 | PASS |
| 48152003576 | 16216722204 | 0731-matrix-SIN-Chuva intensa-123 | sha256:327833e33aded4435a2490cf244b9735e53dde0e1a6977c5b6c32418feabbe1d | 3865 | PASS |
| 48152003822 | 16216726371 | 074-matrix-GBR-Seco-42 | sha256:277d997848bf80048f332d873c139088f3856a5f07d7f9617d006582a63031c9 | 3899 | PASS |
| 48152004691 | 16216743127 | apex-aero-ITA-Chuva intensa-7 | sha256:54aeaebc974e96a1a4b28d5bc5e49dd51c013aa994d1848139a6b387eac49095 | 5842 | PASS |
| 48152003699 | 16216757204 | 073-matrix-SIN-Seco-42 | sha256:9410eb7ed8dc7d352531bc463a1bb9d4cdfcab7540edc50cbcaba90a728c16cb | 3894 | PASS |
| 48152003746 | 16216795576 | apex-grouped-production-ITA-Seco-42 | sha256:fa56fc75f6557ff17e9c1063ac85ec43ba3db181d66fabf25fdf2fd11ade4a23 | 7637 | PASS |
| 48152003576 | 16216830227 | 0731-matrix-MON-Seco-123 | sha256:5020da8a573359dce322a6ef0acb4acef2a06da7b96d323c6e4e0ae45b8f2c3d | 3861 | PASS |
| 48152004691 | 16216857398 | apex-aero-ITA-Chuva intensa-2026 | sha256:efcfde5902a763886b36c17437ffd585c3b7b120595698ae76fc0af3a6b70bca | 5109 | PASS |
| 48152003746 | 16216870024 | apex-grouped-production-MON-Seco-123 | sha256:b820bd5f7662e3199337e2a95164e7297f30851322dc2b562dd176dc0a20850c | 32941 | PASS |
| 48152003746 | 16216890402 | apex-grouped-production-ITA-Chuva intensa-42 | sha256:5472d02fad6c7845197a63ce07e645caa4f53b3943aa9a848e14be02d2e1b65c | 6289 | PASS |
| 48152003822 | 16216925193 | 074-matrix-SIN-Seco-42 | sha256:2ba77f20044d34434d1ceea121005f12ba04cdf40c6a95bcdc378333d3311d79 | 3883 | PASS |
| 48152003822 | 16216966348 | 074-matrix-MON-Chuva intensa-42 | sha256:18ce9207f760d1f866b7abd51e7f20206f34c312baeb020b5b1cb1caab2c12ab | 3882 | PASS |
| 48152003576 | 16216976587 | 0731-matrix-ITA-Seco-123 | sha256:a8b86ba564cf15dc1da6baeeffb2c9df0543c33ffca6674c8fae649ba8d74a9d | 3859 | PASS |
| 48152003822 | 16216988113 | 074-matrix-MON-Chuva intensa-123 | sha256:369355a80322aeb169e08ddba469c1732668c444c56a5205272e7461ec705310 | 3789 | PASS |
| 48152003576 | 16217002021 | 0731-matrix-BEL-Seco-42 | sha256:201396491108bfc6bbc8d0909f9f38c9627acca5395f8c7d45541c5c86dacc86 | 3853 | PASS |
| 48152004691 | 16217023077 | apex-aero-GBR-Seco-123 | sha256:b2ed9440847d6731311d386f6a689e1c1fdb81b358893be5e4a1b7612edd6f06 | 20799 | PASS |
| 48152004691 | 16217023257 | apex-aero-ITA-Seco-7 | sha256:f9c5bec106f61cf16840f99635db5bd5a3b4745f8995172af2fed205089610b3 | 23125 | PASS |
| 48152003576 | 16217031039 | 0731-isolated-perf-BEL | sha256:83947d8c5144425c2cf2a35a20a3a583acdee876294d76197b80f2732fc0eb4d | 5129 | PASS |
| 48152003873 | 16217060194 | apex-engineer-ITA-Seco-123 | sha256:fcaf59184a5b6684d39845c2f37b5da4e4ccf7960110c584cb799dd4d4468f4d | 3508 | PASS |
| 48152003822 | 16217086531 | 074-matrix-SIN-Chuva intensa-42 | sha256:3cbaf0467a361d1c89c9004bf24d2dbbbb70cf8b1e0a629bb1828ad188c81445 | 3895 | PASS |
| 48152003576 | 16217121969 | 0731-matrix-GBR-Chuva intensa-42 | sha256:d80388b97b0db8827da2447e8d36420a2f2f3b4422e6489e7274ed81a69c0337 | 3864 | PASS |
| 48152003746 | 16217146353 | apex-grouped-production-GBR-Seco-42 | sha256:ebeba5597c07ab4e3cb2c06f255b2337768d52c53a8a282328e1092abd52ab2b | 6552 | PASS |
| 48152003746 | 16217156063 | apex-grouped-production-ITA-Seco-123 | sha256:74846696043105f18c9be7a90715f45d807054ad618d0f793b1d78d6be1b2bc7 | 8623 | PASS |
| 48152003822 | 16217176066 | 074-matrix-JPN-Chuva intensa-42 | sha256:49f45570acc618895003fc1f3bfd46a20ac335efb61e847161874fb6886194e6 | 3909 | PASS |
| 48152003746 | 16217206186 | apex-grouped-production-GBR-Chuva intensa-123 | sha256:059c0c0e7aa15e5cca7ca75e4d41fb357332b29714766363eae8f4a4d7d7041e | 7550 | PASS |
| 48152003576 | 16217231198 | 0731-matrix-ITA-Chuva intensa-123 | sha256:41f122b00e15b665ff59a7742507ebc01e772932e884f7350364a0f430e35374 | 3860 | PASS |
| 48152003746 | 16217231273 | apex-grouped-production-GBR-Chuva intensa-42 | sha256:f6b7f7ab7b6bee63ba348c6ba41637097cc9349ea44bb1ccd98a3ca998d61ad1 | 6801 | PASS |
| 48152004691 | 16217231862 | apex-aero-MON-Chuva intensa-19 | sha256:2998a46fc806d9708f5d19c5e865c6d1de51231a8db713a3fec3e3ace2ff14ce | 4625 | PASS |
| 48152003699 | 16217250062 | 073-matrix-BEL-Chuva intensa-42 | sha256:3a580c35c2307b6be2108f3a6d745022602d1c8c0ee0b945891c7cee6d69b9be | 3903 | PASS |
| 48152003576 | 16217265187 | 0731-matrix-MON-Chuva intensa-42 | sha256:262829d77bc7bb69cdc9910c42ffbdc239033ea9c4ff6fec64eb37b4a23eb6ba | 3860 | PASS |
| 48152003576 | 16217272401 | 0731-matrix-SIN-Chuva intensa-42 | sha256:4078244bc3c463842f1eaa3f30ce1c364776d9783d587ca39df723e6870d6685 | 3864 | PASS |
| 48152003576 | 16217356235 | 0731-endurance-full | sha256:d7c73af79b16f3d3da4dd8b39eba4385f3c6339eee72d1cd9fd11681e6a73312 | 3760 | PASS |
| 48152003822 | 16217402355 | 074-matrix-ITA-Chuva intensa-123 | sha256:db33a4a6fcc57bac2c7343928ff54b56541525769f7586e696cd0084c85a2dc4 | 3864 | PASS |
| 48152003822 | 16217417481 | 074-matrix-GBR-Seco-123 | sha256:b14fb862c86ceef4b1653457ee0494b56a0f7a536922c00a1c62722aaefbf3b1 | 3901 | PASS |
| 48152003699 | 16217431013 | 073-matrix-MON-Chuva intensa-42 | sha256:e6c8cdd3d292a7326bd1ed8ece1f8e51b9ea3034553760d9732d0aba94e6b1dd | 3901 | PASS |
| 48152003576 | 16217435222 | 0731-isolated-perf-GBR | sha256:f12ee0b7381c871c316518c6829ad97f8be8bb6e4051aa998e95ed7636c0dfe1 | 5125 | PASS |
| 48152003822 | 16217485182 | 074-isolated-perf-JPN | sha256:670f6ccd5a48746d3e7b55fe84b727232d6c397a2a360ddb560bc785b09a7766 | 5242 | PASS |
| 48152003746 | 16217486473 | apex-grouped-production-MON-Seco-42 | sha256:0f06ace2349a2527b4ae46e1bc8adfbf90c52505e6d1906a058d4e75de9bd42c | 28408 | PASS |
| 48152003699 | 16217490622 | 073-isolated-perf-ITA | sha256:34ff37cbaae283a1bbd87e92e22cded47b6d818c49c3b8740a953daa3e1406d2 | 5259 | PASS |
| 48152003746 | 16217496515 | apex-grouped-production-MON-Chuva intensa-123 | sha256:58c7732c0b1ae21ed2864429038a6a50d0506b48c00c3bc33fcff85cb53ad22a | 6326 | PASS |
| 48152003699 | 16217511001 | 073-matrix-ITA-Seco-42 | sha256:47d79e5896049c24062d532ccbade73ded5706c934f5384642a742d1c34c146d | 3896 | PASS |
| 48152003873 | 16217515456 | apex-engineer-MON-Seco-42 | sha256:a6586e36beabd43268aa86b82834ecdd75166100c540ce8116a8fdbb355f3266 | 3510 | PASS |
| 48152003576 | 16217520384 | 0731-matrix-GBR-Seco-42 | sha256:24b3ad3607b9e301013ec991e9739a179669426b1a973b1c18bd064cc13ea435 | 3855 | PASS |
| 48152004187 | 16217550614 | apex-lab-observation-1 | sha256:a54708f4d486da0d29808080396c39fb5387439df15edbf227bc5974f7bc03e6 | 882 | PASS |
| 48152004691 | 16217602164 | apex-aero-MON-Seco-42 | sha256:191b01ddfd888c861f05e3096efc5fb476fd4db79188f41d405404bd9f788719 | 26805 | PASS |
| 48152004691 | 16217706975 | apex-aero-MON-Chuva intensa-123 | sha256:479ee72e96a3c7059af8a37d80c8e99c5c29a62be39e45a496156f4b6dcb1b1c | 4321 | PASS |
| 48152004691 | 16217717230 | apex-aero-MON-Seco-123 | sha256:b028879108b78ec4854c8d320390acf7de1c4acd4d7d4d28d772032b69d626ff | 28592 | PASS |
| 48152004691 | 16217717351 | apex-aero-ITA-Chuva intensa-19 | sha256:0051b458da4774a11756d0a3896c1da8605c57e4f055e5ecc72b42fc90121861 | 4922 | PASS |
| 48152004691 | 16217731229 | apex-aero-ITA-Seco-42 | sha256:c8beb29ce6a2ff121108f2a1afa17f40c692d6935e3d6a1ca082206141098b23 | 39588 | PASS |
| 48152004187 | 16217735416 | apex-core2-ci-logs | sha256:8b99dd439c5216f96c130dcc8b4fd7663d33f38ddc46830e66f59c0c69a54843 | 14683 | PASS |
| 48152003873 | 16217780262 | apex-engineer-GBR-Chuva intensa-123 | sha256:d44066c76221354f3f28275b97bb4fd819635c1f0b47efde9272e84a57b4cca3 | 3516 | PASS |
| 48152004691 | 16217785737 | apex-aero-GBR-Seco-7 | sha256:8239d02fd30bfb7d2e38d7e6353f80d4d60ef82ecb7277034d7f3c96953f5990 | 21122 | PASS |
| 48152003699 | 16218151123 | 073-matrix-ITA-Seco-123 | sha256:afa91dfb72bf03f4fea39b26edfbb69622836aefb84ba30b888d1ed43efd542e | 3898 | PASS |
| 48152004691 | 16218161900 | apex-aero-GBR-Chuva intensa-123 | sha256:f4e8ef9452366c1d67936664627ff8432ce7d9aa45af66eca88a0677150a588a | 5589 | PASS |
| 48152003699 | 16218325825 | 073-matrix-MON-Chuva intensa-123 | sha256:ffca93d561cf488b6d80adde50baa0f9403efc8423b04f1682c21db3b4203e84 | 3903 | PASS |
| 48152004691 | 16218365152 | apex-aero-GBR-Seco-19 | sha256:d9c431d78856f1e9568ff6105bfbeeb13e75c81762b2ecbe5cb65e5923644cbf | 21309 | PASS |
| 48152003746 | 16218805254 | apex-grouped-production-MON-Chuva intensa-42 | sha256:3c0392bf016f50a3e86149a56750f41e335ecb2a6c257e9b531c2c00b6841c8c | 6476 | PASS |
| 48152003822 | 16218836088 | 074-isolated-perf-SIN | sha256:70ae6f8fea6f637730cd42a369da5be8aa891b385936a8a1b49f34fbe506dcc7 | 5236 | PASS |
| 48152003822 | 16218940593 | 074-matrix-SIN-Chuva intensa-123 | sha256:893240eea7cce5a8d0fb44d3bbcfba7214f37ddce8d1a5c6c6a8794cddaa492a | 3866 | PASS |
| 48152003987 | 16218975394 | metric-geometry-research | sha256:da558f3b8e0ac90c1acac39b395ca22a945f319fd874df89c62e338a0709cfa9 | 144200 | PASS |
| 48152004691 | 16218980076 | apex-aero-MON-Seco-7 | sha256:8125e51407692efebd7d753550893f91f8b11bd65123774d956d3ae069a9bb95 | 28602 | PASS |
| 48152003822 | 16218985857 | 074-matrix-SIN-Seco-123 | sha256:5fad17e1d3b8cb03966bc91fc5ba831dc0178f7565cb562bd7dda1b87ea9c0bd | 3861 | PASS |
| 48152003822 | 16219006474 | 074-matrix-BEL-Seco-42 | sha256:7f0ad8cf3c6256afb1641df77c9d912c8d23e592688979f27c0613a0d4d6e885 | 3857 | PASS |
| 48152003822 | 16219030330 | 074-matrix-JPN-Seco-42 | sha256:f1f08ee7a20a0fbbb1b9d9f28bc19f77f9cdf5f28e8c52b5978da53815ff1578 | 3907 | PASS |
| 48152003822 | 16219040983 | 074-matrix-ITA-Seco-123 | sha256:f929994438de6f01317e4a99b2b8091eac7abba1dc647c51cbb7d8ab22e73580 | 3875 | PASS |
| 48152003576 | 16219065035 | 0731-matrix-SIN-Seco-123 | sha256:ce8e61d0229e6483c4e4a6f514f669a63f242f10a1bf41b818f7e7ba6b4a02b8 | 3852 | PASS |
| 48152004691 | 16219120710 | apex-aero-GBR-Seco-2026 | sha256:8926e3c971afa23644089ef57036df5d1fa533bc3d49cc00836f3de9f2b76c35 | 21268 | PASS |
| 48152003822 | 16219132004 | 074-matrix-GBR-Chuva intensa-123 | sha256:829cdea237263d5fce68b795e1f6d6b18ff7bd56208582d290760af4bd116b7f | 3911 | PASS |
| 48152003746 | 16219395027 | apex-grouped-production-ITA-Chuva intensa-123 | sha256:12cb08ab9769ec81408ab5e8020d38917cc5f893ad4eb73f6df97e0b308dbac8 | 6376 | PASS |
| 48152004691 | 16219461309 | apex-aero-ITA-Seco-123 | sha256:f8901148ed9cb22f8dcea52a74243c6aa6e24b31448003158e3e7a0e132ed227 | 22558 | PASS |
| 48152003699 | 16219470466 | 073-matrix-SIN-Seco-123 | sha256:29aa7677e63ae48ab5331978efd9d517c08b894933fe7b529f82c0dd1126de8c | 3889 | PASS |
| 48152003699 | 16219495610 | 073-matrix-MON-Seco-42 | sha256:9c4d10e2f52fc331dcf6c819cdd9ede34106ce8196ff58694e13a0cbb4e0694c | 3896 | PASS |
| 48152004691 | 16219600489 | apex-aero-MON-Chuva intensa-42 | sha256:8762ebed578832467ded373ac5d1fa291b32a1e076481d6e8b1f02e20b38f71a | 4790 | PASS |
| 48152003699 | 16219640559 | 073-matrix-GBR-Chuva intensa-42 | sha256:08f3596193570dc8e52f1c513ba4e21232747f996c5e8d7cffc8edfc48dd9019 | 3903 | PASS |
| 48152003576 | 16219685765 | 0731-matrix-BEL-Chuva intensa-123 | sha256:77514525e97bfa5279ea6f7b16aa7ed1891f0dfe20f1a5fea7e1ed1dc362e873 | 3858 | PASS |
| 48152003699 | 16219690973 | 073-matrix-BEL-Chuva intensa-123 | sha256:b0a31ae59ebf4a6d5d550b273e29c84cfe966c6fb40dd3954d8d56a82c2bb969 | 3897 | PASS |
| 48152003822 | 16219715807 | 074-matrix-BEL-Chuva intensa-123 | sha256:72b62c7329cb41db7aed7b47bd4df4db0509cd5558dbd708481778ae58ac2ee5 | 3856 | PASS |
| 48152003822 | 16219791687 | 074-matrix-GBR-Chuva intensa-42 | sha256:39528285825212efd6e0261f0deeefbfbb86ce5d1584cd6a697d449cb6879cbc | 3886 | PASS |
| 48152003699 | 16219845137 | 073-matrix-SIN-Chuva intensa-42 | sha256:c6899a8771c5360c21a1ba3bfdcebe5dd798d74c15909316316eae1dd4e2de30 | 3895 | PASS |
| 48152004691 | 16219916111 | apex-aero-MON-Seco-2026 | sha256:8a8e21e5a450a6e6f570e11ef25a7bb25c4fc6f6d4926ffdaafe7b438307bc07 | 27561 | PASS |
| 48152004691 | 16219941152 | apex-aero-GBR-Chuva intensa-42 | sha256:842b950de13eef450f298853ea68d492ac67f5bd4d39efbbb179c41a3a8e239c | 4969 | PASS |
| 48152004691 | 16219961049 | apex-aero-GBR-Chuva intensa-2026 | sha256:40b7f0903a6f079930c9c2bd1b953492c745bd616e62c5aa71df78e07669facf | 5584 | PASS |
| 48152004691 | 16219966738 | apex-aero-GBR-Chuva intensa-19 | sha256:3c991c9d16aeaafd274449325ba2430c6644e4f600f7f4b650ae1ccea07f6f8c | 5579 | PASS |
| 48152004691 | 16219971229 | apex-aero-ITA-Chuva intensa-123 | sha256:d818bb0e73973c13a7cd0bb462712e0d9ee8914ce659143d352ccde66d62ec12 | 5108 | PASS |
| 48152003576 | 16219985453 | 0731-matrix-BEL-Seco-123 | sha256:8e3e195c9b48561818b85380a4e0f676c2092d77d6b97922269a8f3e27a22165 | 3852 | PASS |
| 48152003822 | 16220006087 | 074-matrix-ITA-Chuva intensa-42 | sha256:b4abd12892d35fcf14962e51cc1ecac4a7c2c8f3928e7011c648a2ba9edd4df1 | 3865 | PASS |
| 48152004691 | 16220016763 | apex-aero-ITA-Seco-2026 | sha256:6cb09a18e454012a7d9c1bb44b44041c9bb92ff401301762d2ced95566902d60 | 22392 | PASS |
| 48152003576 | 16220046062 | 0731-matrix-BEL-Chuva intensa-42 | sha256:58f687af77003f39f38c27e57fc5e2d103e3f5da4ca96e3d866fed17197505d4 | 3856 | PASS |
| 48152003822 | 16220155857 | 074-matrix-MON-Seco-123 | sha256:56923e73e17da6dfec524b1b7a2fa514c7ba2688214044916c45b80389716cfc | 3905 | PASS |
| 48152003576 | 16220235067 | 0731-matrix-ITA-Seco-42 | sha256:dd9bd8f858a261d684dcbc5ce9e2323bf6b4860dfdd9529d61823e9b1ae43568 | 3858 | PASS |
| 48152004691 | 16220241207 | apex-aero-MON-Chuva intensa-7 | sha256:3f3951cda129b9ddc9c2b9e2f01f4ee1ca4484599c4d479dfe4c88be65dd4f1e | 4803 | PASS |
| 48152004691 | 16220270290 | apex-aero-GBR-Chuva intensa-7 | sha256:e688e7aa0cc673c312795b1d07ad52012deb1b111727e5a6cfbdc88d299097ae | 5428 | PASS |
| 48152003699 | 16220335332 | 073-matrix-SIN-Chuva intensa-123 | sha256:911b19559ea6cd4aedc54eaf02e99f69ca6b3e3fdbac7b73ec98d7c1a4009195 | 3901 | PASS |
| 48152003576 | 16220390674 | 0731-matrix-ITA-Chuva intensa-42 | sha256:611da4fe2cc534dd5bed49115e13dcf084b4f4736ff1bcb76688334943414031 | 3864 | PASS |
| 48152003699 | 16220410995 | 073-matrix-ITA-Chuva intensa-123 | sha256:e7f799ccebade6df7bca4c048f00ee5b678bdb8aca1a4c9d6f20843f157d500a | 3903 | PASS |
| 48152003822 | 16220415491 | 074-matrix-BEL-Seco-123 | sha256:7b6d57c92b52a15222f98dd2c000d2799876485bd8bfa59de08c17700d3b8968 | 3861 | PASS |
| 48152004691 | 16220431169 | apex-aero-GBR-Seco-42 | sha256:e6c6ef351805ac4031c23b826d282fb266d08127556c59280947e12828bc6c21 | 21057 | PASS |
| 48152004691 | 16220445786 | apex-aero-ITA-Seco-19 | sha256:8785c4cc5ac16cc82a79ad7f46424c0a2eed754e8bf887c48f8048ac275596a5 | 22470 | PASS |
| 48152003699 | 16220455486 | 073-matrix-BEL-Seco-123 | sha256:417c0eaf37aca9b02b37f0dbaeaf33492df43e5df616c8394b5ce8f7ef83935d | 3895 | PASS |
