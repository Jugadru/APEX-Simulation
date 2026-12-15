# Racecraft Structural Integration R0 — consolidation candidate

Baseline main 3857962bffa5d7f0163eb6d76345cff86be84d91; source #277 952f90c3d3f8d296b9706541d1cdd1620f01eea4; common ancestor 0c282db61ce011596bde132d030dcaea9b89547a.
Main post-merge run 48860606832 PASS (31 FAST, native import first attempt).
Actual main tree ad97c6b1ce96ab0a549f86b9368b9f4431dd4609 equals #235 tested integration tree.
Tree audit: 80 non-conflicting source changes; 3 divergent paths.
- Import 80 source blobs exactly, preserving mode and path, with no source deletions.
- Retain all 51 main test suites; add 12 Racecraft suites (63 total) with all common definitions identical. Every newly registered test script exists in the resulting tree.
- Retain the exact #235 metric geometry blob 64e4c2bc7a6f30f6d051be0d304b8f04694f651f: shared switchback helper plus periodic station repair. No replacement by the older #277 blob.
- Preserve main changelog and copy historical Racecraft entries; their status text is historical, not current candidate approval.
- RaceEngine additions from the source are opt-in read-only diagnostic methods, not calls from step/replay; this requires fresh native and A/B verification.
- Keep #213, #237, #238, #242, #268, #273, #275 and #277 intact. #238 full mixed closure is not replaced by this consolidation.
- Source CI and #235 CI are historical evidence, not candidate approval. No new sporting authority, no Stage40, no release. All physical/geometry blocks remain.
- Local exact checkout/preflight NOT_RUN: git network DNS resolution fails. The candidate is a draft for exact CI, not a merge authorization.
- Next structural milestone after this consolidation: compose the existing observational graph and causal policy with robust closed-loop execution and physical veto in an experimental end-to-end scenario (#283), measure behavior, preserve all gates. No claim that this commit implements that vertical slice.
