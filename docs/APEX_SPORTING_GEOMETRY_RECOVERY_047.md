# Sporting Geometry Recovery 047 — experimental candidate

Base: e15efce341fb417a499a97a4d7eba77891f6f152 (v0.7.3.1). Hub evidence: 46921378396 and 46921364455.
20 exact Variant profiles, checked against both public CI logs; SHA-256 verified
independently in the orchestration script. The Monza local A/B experiment
eliminated the tick-121 divergence through tick 144. The hosted unmodified
engine matched the official prefix through tick 640 and six replay seeks.

The catalog loader checks the track code, exact serialized points, binary
length, digest and profile structure. It does not change the original builder,
state codec, sporting revision, save schema, hashes or rendering. An explicit
process-local experimental flag enables it in the new test only. Unknown or
changed geometry is rejected by the experimental loader. The production path
is deliberately unchanged: legacy replay recordings may contain the original
local profile semantics and a universal switch would be unsafe.

Test: verify all 20 profiles, reject altered geometry, ensure mutable profiles
are detached, run Monza with exact hosted 144-tick prefix, save/load and seek
around checkpoints 300/600 through tick 640. The remainder of the 640-tick
candidate trace is checked for self-consistency, not against the full external
baseline in this test. Cross-platform candidate, full baseline and revision-aware
migration are still required. No merge or release approval. Rollback: discard
this experimental branch; the official SHA remains unchanged.
