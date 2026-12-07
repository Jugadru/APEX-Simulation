# DCR.01.3 — Deep Workflow Intelligence (partial research checkpoint)

2026-12-07. Parent DCR.01.2 #236 (9e5221a697c069bacdb9d09b1c020f49c05fd0ae). No changes to #213, main, FAST, gameplay, or dependencies. Read-only optional prototype; not approved as a mandatory gate.

## Environment and scope
Python 3.13.5, PyYAML 6.0.3, arithmetic/read/write/subprocess PASS, memory cap 4 GiB, CPU quota 4, ~31 GB free. Direct DNS to GitHub and PyPI failed; GitHub connector worked. ZIP CRC PASS for supplied Simulation (SHA256 4b93914902138ba4f48eccaaa5cc4949634215b90587c36e81ff54419b0ffeba, comment 0c282db61ce011596bde132d030dcaea9b89547a) and Asset Factory (SHA256 9ddfa9e1f240a2a790695c30f0d8393a3a6c21264b38a1f599bd05a0c11e5565, comment be558911972d8aa977c0af31077da208f3413a00). No native Godot/Blender execution required for this research.

Eight main trees retrieved complete and untruncated; 112 workflow files, no action.yml/action.yaml found. Current Simulation main 2e13042ab5a42d9918761d674339ec06f1e027cd has 43 workflow blobs matching the historical archive; historical #213 d8752f57dbbb554bd46ee1172d32c55f42fa8da4 tree e76e4f916ea303815a089b66c2f949298f49ebde has 47 (42 unchanged, 1 modified, 4 added). Five changed workflow contents fetched and checked against tree blobs; 11 external uses, 0 mutable references, 10 lexical heredoc starts in those five. Full YAML/AST of these five not executed. Original DCR.01.1 report still missing. Historical 22 blocks/4 mutable references not confirmed.

Public repository main audit (Simulation parsed locally; others lexical scan of exact blobs, not full YAML/AST):
| Repository | Revision | Files | External uses | Mutable occurrences |
|---|---|---:|---:|---:|
| Simulation | 2e13042ab5a42d9918761d674339ec06f1e027cd | 43 | 222 | 2 |
| Engineering Lab | b4e2aa8ef50ee37fb7d7e97f9722e1dfbe6f0aa4 | 12 | 35 | 16 |
| Asset Factory | d130b0c608685f2709eb63313b540abca097a4f4 | 4 | 4 | 0 |
| Foundation | 57d82064684ddb1f40ae2f5f4af6295d93cf8d50 | 1 | 13 | 0 |
| Hyper Engine | d1c853c07a1c8b55c9c204c144bbc846a083d12e | 18 | 39 | 0 |
| Lab Hub | b68deda9ddc2bb12f11dc303f49c35c0501d08d1 | 4 | 23 | 0 |

Two private repository trees and workflow content were also inspected; no private source, individual paths or security findings reproduced in this public checkpoint. No self-hosted jobs invoked. Mutable tags are not proof of compromise. Simulation: github/codeql-action/init@v4 and analyze@v4, lines 103 and 109 of apex-seguranca-python.yml. Engineering Lab: 16 occurrences across ten files; setup-python, upload-artifact, download-artifact. Do not repin without resolving verified upstream revision and reviewing compatibility in owner PR.

## Local experiment
Optional detector: yaml.compose, duplicate keys, SHA-shape of uses, literal quoted Python heredoc AST and compile (never execute), heuristic template review, alias-cycle and node limits. PyYAML already installed, no package added to project. Run from tools/research/dcr_01_3:
  python -m unittest -v
  python workflow_audit.py /path/to/repo --output /tmp/audit.json
A finding is a diagnostic, not a new FAST gate. Empty inventory, full GitHub schema, unquoted/templated heredocs, shell/expressions, dependency provenance, docker digests, composite CLI discovery and coverage outside fixtures remain limitations.

Local source blobs: workflow_audit.py 91261c369582a5f43e03d32918737e01f4d7beca ; test_workflow_audit.py 12c0111134b65712bca3e0ef19e193c132c67ad7. Final 10 unittest methods PASS (0.009 s), including 11 frozen subcases: six faults detected and five valid detector controls clean. Added alias and env-key regression tests after first 8-method run, then reran all. Not evidence of general absence of false positives.

Simulation archive 43/43 YAML mapping parse; 16 recognized literal Python blocks compiled, 2 skipped; 222 external uses, 2 mutable occurrences, no other findings; single audit 0.186 s. Asset Factory older archive 2/2 YAML parse, 2 external uses, no findings; 0.005 s. Not performance comparison against external tools.

Original preflight suite 7/7 and CI tiers 12/12 passed on extracted ZIP; no native tests. Synthetic local Git baseline 6bc974ca7c2aef8f1a759946ec1a400768588b24 (not original repository revision), source preflight blob 40da3e3e6ecc6096ca9e9bd8e152ce8a4ec1d0c5. Eleven separately staged synthetic workflow cases: existing static preflight returned PASS on all eleven, including invalid YAML, mutable action, direct PR-title interpolation, duplicate key, invalid Python, missing heredoc terminator. This is a scope gap, not a failure of its documented Godot test selection. Detector found all six; all five controls clean. First sequential run interrupted after 10 cases by execution timeout; last control rerun independently PASS. No fixtures executed as workflows or shell commands. Full logs and local hashes included in local evidence package.

## External comparison
Actionlint: https://github.com/rhysd/actionlint/blob/main/docs/checks.md (workflow schema, expressions, duplicate keys, optional shellcheck/pyflakes). Zizmor: https://docs.zizmor.sh/audits/ and https://docs.zizmor.sh/usage/ (security including template injection/unpinned uses, offline mode). Candidate versions 1.7.12 and 1.20.0; not installed or executed. Direct DNS unavailable, alternate asset download refused. Empirical comparison BLOCKED; no claimed external detection rates or timings. Controls include fake SHA and local reference intended only for detector syntax; use real pinned action and an existing local composite for full external schema comparison, retaining originals and reporting differences. Do not integrate prototype or close DCR.01 until full frozen gate and external tests verified.

Next: DCR.01.3 continuation, complete parser/AST of remote blobs on isolated authorized environment; external binaries with verified hashes, no credentials, same fixtures, record raw diagnostics and coverage differences; separately investigate reference pins in Engineering Lab. No changes to preflight or CI until review and evidence. No FULL, no self-hosted dispatch, no merge.
