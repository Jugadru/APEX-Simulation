# Checkpoint Encoding Recovery 047 — isolated candidate

Official base: e15efce341fb417a499a97a4d7eba77891f6f152. Hub PR #35, paired hosted native runs
46940947935 and 46940945945 (Hub 1064a2f4af253a38de40b4cbebb7be4f628484cd).
At 3,000 ticks, total measured checkpoint phases decreased from 277452 to
168893 us and from 307268 to 188067 us. All ten periodic checkpoints matched
detached capture bytes in each run; the sporting prefix and retention anchors
matched the official baseline. These are instrumented hosted phase results,
not FPS or physical hardware measurements.

Candidate: serialize borrowed state synchronously, return only independent
bytes, preserve original compression, frequency, policy copy, archive schema,
hot seek and import behavior. Only the periodic live recorder path changes.
If raw bytes are empty, oversized or compression fails, use detached legacy
checkpoint. Public capture and checkpoint remain unchanged. No worker or
yield, no geometry correction in this branch. The final implementation adds
a conservative oversized fallback and still requires native validation.

Existing mandatory replay test gains 601 ticks with byte equality at 300/600,
stored snapshot independence and forward/backward replay seeks. Existing
test assertions are unchanged. Full-distance physical benchmarking, forced
compression failure, integration FAST and historical replay corpus are not
yet validated. Do not merge or release until applicable gates pass.
Rollback: revert this isolated commit; original archive schema is unchanged.
