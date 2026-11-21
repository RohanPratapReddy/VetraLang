# vbf_merge: status against docs/platform/vbf/25 section 4 and 26 section 6

| Item | Status |
| :--- | :--- |
| append with remap, associativity of the state table, import resolution, exports, instances, DIAG PERR DBGI MACX remap, INOD and ELNK re-emission, root fix-ups | done |
| function bodies | done: a body flagged as holding ids is decoded in the context of its stream, entity and type operands are remapped and the body is encoded again; type rows are raised by the type base too (V25.20 when a body or a row does not decode) |
| DBGL and DBGS keyed by uid | blocked: refused when uids move (V25.22) |
| inliner, identical function folding, dce, devirtualization analysis | done in link_passes (vbf_link_run runs them over a closed stream); see link_passes/GAPS.md |
| icf over a view | analysis (vbf_link_icf); the real folding is vbf_pass_icf |
| import def slots of inodes | open: inode ids and uids are independent here, so the def slot is not set at merge |
| tests | check_stream.vtra (merge, associativity, imports, refusals) and check_records.vtra (inode merge)
| canonical finish (canon part: stream to module, canonical numbering by the link passes, canonical writer, verifier) | done for local function entities (imports, instances, other kinds: V25.40); golden: demo_sum byte for byte, merged two module result |
| modules with CNST, DATA or global entities | refused (V25.40 for the declaration, the module to stream conversion returns failure when constants or blobs exist); merging pools of constants and data is open |
| META of the first module is kept, META of later modules is dropped | decision of the merge; module identity of the result is the new core hash |
