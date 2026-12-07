# DCR.01.2 — Cross-repository reliability audit checkpoint

Date: 2026-12-06 (America/Araguaina). Documentary research only; no game, CI, dependency or runtime changes. No promotion or merge authorized by this report.

## Revisions and scope
- Base main verified by commit lookup: 2e13042ab5a42d9918761d674339ec06f1e027cd.
- Source PR #213 remains draft: https://github.com/Jugadru/APEX-Simulation/pull/213 ; head d8752f57dbbb554bd46ee1172d32c55f42fa8da4 ; metadata base 0c282db61ce011596bde132d030dcaea9b89547a ; merge 61f9224dccb407a57817db2eccedd032ebf3554b. 49 commits, 56 files. No changes to that PR.
- Eight accessible repositories and README scopes observed: APEX-Simulation (official Core 2 047/v0.7.3.1, 048 experimental), APEX-Engineering-Lab (v0.10.6.1 corrective candidate), apex-asset-factory (README documents v0.3.0.3.1 homologation), APEX-Foundation (v0.8.0 candidate), APEX-Hyper-Engine (isolated stage 0 lab), Advanced-3D-Modeling (v0.1.1), Jugadru-APEX-Lab-Hub (3.1.9), apex-godot-simulation-architect (v0.2.0). README claims are not independently certified versions. Hub README locates domain-local game bridge in #141; no separate APEX Bridge repo found. Private repositories not copied into this public record.
- Historical DCR.01.1 reported 47 workflows, 22 Python blocks, 3 self-tests, 4 mutable references. Original exact checkpoint and historical failing run IDs not recovered. These counts remain historical, not revalidated.

## Observed evidence
17 runs at head: 10 success, 1 failure, 6 skipped. Core 2 FAST run 47697345055 job 146233229676 failed in Verify exact PR merge candidate, exit 2, APEX_PREMERGE_BLOCKED Tested merge does not have the expected base and candidate parents. Checkout log shows merge 61f9224 with base 2e13042ab5a42d9918761d674339ec06f1e027cd and candidate d8752f57; event expected base 0c282db61ce011596bde132d030dcaea9b89547a. Guard checks ordered parents. This is a proven identity mismatch, not proof of a Godot regression. Cause of divergence (e.g. concurrent main advance) requires historical event verification. Preserve fail-closed behavior. Godot tests in this run NOT_RUN.
https://github.com/Jugadru/APEX-Simulation/actions/runs/47697345055/job/146233229676

Five changed YAML files fetched at exact PR head. A lexical JS scan (not YAML parser or AST) found:
| file | blob | uses occurrences | python heredoc starts |
|---|---|---:|---:|
| apex-metric-geometry-research.yml | 535ae18c35c2dc86c431124ddd28cbc7cd627612 | 6 | 5 |
| apex-natural-overtaking-038.yml | c19185e9c008d0cbdfab1d3f07155a9ae5fa862b | 3 | 1 |
| valencia-orthophoto-039a5.yml | e4c1fc4aad586cb5fb7e6e76675ca6fc1a4f6e02 | 0 | 1 |
| valencia-raster-039a51.yml | 38d7ddf1145b83424a7dfad19840cbbc4b22240d | 0 | 1 |
| valencia-tiles-039a52.yml | 9387972ae59271c253816469652a74a2b75082e1 | 2 | 2 |
11 external uses, all syntactically full SHA, 0 mutable matches, 10 recognized starts, 5 declare contents: read. Not an exhaustive audit or provenance verification. No one-line run with --only-binary=:all: followed by whitespace found in these five.

Historical YAML defect: colon followed by whitespace in plain scalar is a mapping delimiter; use run: | with indented shell body (as in 039A52). Reproduce with parser plus actionlint next; local reproduction BLOCKED. https://yaml.org/spec/1.2/

039A52 run 47697345068 job 146233229552 SUCCESS: Python 3.12.16, numpy 2.2.6, Pillow 11.3.0, pyproj 3.7.2, rasterio 1.4.3; bundled GDAL 3.9.3, PROJ 9.5.1. pip check and runtime smoke passed; 48/48 primary tiles, 5 comparisons, zero transparent pixels; sporting_ready=false, motion_authorized=false. Not a fully locked environment (transitive versions unresolved in source), and not Python 3.14 certification.
https://github.com/Jugadru/APEX-Simulation/actions/runs/47697345068/job/146233229552
PyPI historical pins lack cp314 wheels: https://pypi.org/project/rasterio/1.4.3/ ; https://pypi.org/project/numpy/2.2.6/ . Candidates with 3.14 support exist: https://pypi.org/project/rasterio/1.4.4/ ; https://numpy.org/doc/stable/release/2.3.4-notes.html . Do not assume GDAL Python bindings interchangeable with bundled libgdal. Historic failure logs missing; exact error unresolved.

## Frozen next experiments (NOT_RUN)
1. DCR.01.3: inventory complete trees at pinned revisions, classify reusable/composite actions, YAML parse, compile literal Python heredocs, compare actionlint (MIT; https://github.com/rhysd/actionlint) and zizmor (MIT; https://github.com/zizmorcore/zizmor) against current preflight. Fixtures for malformed YAML, mutable ref, injection, duplicate keys and correct block. Gate: detect all seeded faults, valid controls accepted, no deletion of existing coverage; measure runtime and false positives. No new redundant CI matrix.
2. DCR.02: separate geo profile with Python 3.12 observed pins vs 3.13 and 3.14 wheel-compatible candidates in isolated venv, binary-only downloads, lock all transitives with hashes, record ABI/OS/arch/GDAL/PROJ, pip check and offline synthetic GeoTIFF roundtrip (CRS, transform, array/mask equality). Baseline 3.12 run; no global upgrade. Compare cold/warm install and RSS, three repeats per arm, retain failures.
3. DCR.03: extract cartographic logic only in owner branch after preserving exact input/output contract; no import-time network; fixtures for malformed image/XML, timeout, size limit, deterministic ordering, no weakening of sporting gates.
4. DCR.04: content-addressed bounded download cache, atomic temp-file replace, SHA/size/redirect verification, bounded retry of transient errors. Inject truncation, corrupt hash, interruption, stale cache, no silent acceptance.
5. DCR.05: compare seeded property tests with existing unittest; Hypothesis MPL-2.0 https://github.com/HypothesisWorks/hypothesis ; preserve minimized failures and replay them with standard suite.
6. DCR.06–12: profile real tick and render separately; differential scalar/SIMD batches against original, deterministic stable reductions, no fast-math until equivalence; broad-phase spatial search vs brute force incl. seam and degenerate cases; trajectory optimization vs existing constraints; independent SI physics; behavioral shadow only; memory SoA/pool/cache limits. No integration before evidence. Additional proposed DCR.13 fault injection/fuzzing, DCR.14 ABI and provenance, DCR.15 reproducible native builds, DCR.16 longitudinal QA.

## Current execution limits
Local terminal probe and one retry returned ClientError; alternate analysis Python probe did not execute. /mnt/data, hashes and native runtimes not verified this session. Local tests/benchmarks BLOCKED; no claims of local execution, no ZIP. GitHub connector read and lexical scan succeeded. Do not treat existing CI of another SHA as current branch homologation. This document is a checkpoint only; no code integration, no changed FAST gate, no release, no work on PR #213. Next action: exact-tree inventory and real YAML/AST baseline; preserve prior findings and use existing preflight + FAST, not FULL.
