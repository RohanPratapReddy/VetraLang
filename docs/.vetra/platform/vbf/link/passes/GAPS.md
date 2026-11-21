# vbf_link_passes: status against docs/platform/vbf/25 section 4

| Item | Status |
| :--- | :--- |
| body encoder (inverse of the decoder), operand remap | done; identity on every body of the demo and convert fixtures |
| inliner | subset: leaf callees with one block (no call, no alloca); callees with several blocks, calls inside the callee, hot function selection (PROF) are open |
| identical function folding | done for functions of the same type with byte-identical bodies (after canonical numbering); structural folding of bodies that differ only in value order is open |
| dead code elimination of functions | done through the canonical discovery numbering; dead blocks cannot occur: the decoder refuses a block without an earlier incoming edge (V10.08), so block removal has no input until a branch folding pass exists |
| devirtualization | blocked: the operation table has no indirect call and no variant set entity, so no call names a function by value; `vbf_pass_devirtualize` reports zero |
| globals and constants | dead code elimination numbers global entities by discovery (gaddr) and keeps exported ones, renumbers the types of the constants; constants and data are never pruned; inlining and folding work on bodies with the new operands |
| imported data entities in the passes | open |
| golden vectors | tests/platform/vbf/check_passes.vtra with pass_before, pass_inline, pass_icf_dce, pass_dce, pass_all, merge_a, merge_b, merge_ab (bytes compared with the module written from the golden listing, then verified by vbf_verify) |
| GRAD and SEMH payloads of the module | `vbf_pass_dce` keeps them consistent with the new entity numbering (derivative entities of kept functions are kept, rows renumbered or dropped); inlining and folding do not touch them |
| canonical_dataflow and semantic hash | done for functions of one block that use pure operations (docs/platform/vbf/29); open: several blocks, loops, a body rewrite (the pass outputs the normal form and the hash, not a rewritten body), numeric folding of literal arithmetic |
