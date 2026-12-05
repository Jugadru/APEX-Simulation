# Experimental position history storage 047

Parent: d89cf6efad5436d3a2f306bb4aef474fd5fad303 (PR #215). Public diagnostic run 46960929594 in Hub.
The instrumented dry Monza experiment matched 3000 sporting hashes, 10
checkpoint states, 16 seeks, and the legacy export/import. Encoding phase
189620 -> 98163 us, retained compressed payload 1165268 -> 560691 bytes.
Not FPS or RSS. The candidate adds checksum checks and limits not present in
the diagnostic; its performance must be measured again.

Recorder-local opt-in (default false). Periodic checkpoints only; public
capture, file schema, legacy import, hot seek and retention remain unchanged.
Scalar rows are made read-only only when a segment is successfully committed.
Old checkpoint segment lists are independent; chunks are read-only and carry
their own digest and start/count. Invalid prefix or budget falls back to the
existing full checkpoint, leaving earlier anchors decodable. Internal format
is never accepted as an external archive. Limits: 20000 rows, 128 chunks,
128 MiB decompressed payload, 32 MiB compressed payload per checkpoint path.
These are not aggregate process memory limits. Existing telemetry rows become
read-only while the experimental path is active; compatibility with all
consumers, lifecycle, longer traces, physical hardware and historical corpus
remain to be tested. No release or activation by default.
