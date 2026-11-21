# vbf_stream: status against docs/platform/vbf/24 and 25

| Item | Status |
| :--- | :--- |
| stream header, chunks, TRLR, pool segments, DIDX ops 0 to 4, FREC, INST rows, IMPI and EXPT rows, optional chunks | done |
| per function lhash and chash | done; chash is over the record local body (the canonical renumber needs the FLOW decoder: subset) |
| FREC uid delta | done as SLEB (the document says uid delta without a sign rule) |
| chunk compression (VLZ per chunk) | done as a storage form (pack part: vbf_strm_pack, vbf_strm_unpack; the check covers the raw payload); the view still refuses packed chunks (V25.03) |
| canonical finish | done in the merge module (canon part: vbf_strm_finish_canonical) |
| function verifier checks per chunk | the view keeps the placeholder rule (V9.02); the full checks (encoding, cfg, ssa, typing, canonical rows) run at the canonical finish through vbf_verify |
| limits | 256 declarations, 1024 chunks, 64 imports, exports and instance rows, bodies up to 60000 bytes |
| tests | tests/platform/vbf/check_stream.vtra (92 checks, mutation row in run.sh); fuzzing of bodies and a second oracle for the trailer are open
