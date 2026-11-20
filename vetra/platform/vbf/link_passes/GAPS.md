# vbf_link_passes: status against docs/platform/vbf/25 section 4

| Item | Status |
| :--- | :--- |
| body encoder (inverse of the decoder), operand remap | done; identity on every body of the demo and convert fixtures |
| inliner | subset: leaf callees with one block (no call, no alloca); callees with several blocks, calls inside the callee, hot function selection (PROF) are open |
| identical function folding | done for functions of the same type with byte-identical bodies (after canonical numbering); structural folding of bodies that differ only in value order is open |
| dead code elimination of functions | done through the canonical discovery numbering; dead blocks cannot occur: the decoder refuses a block without an earlier incoming edge (V10.08), so block removal has no input until a branch folding pass exists |
| devirtualization | blocked: the operation table has no indirect call and no variant set entity, so no call names a function by value; `vbf_pass_devirtualize` reports zero |
| imports and non function entities | open: only kinds 0 and 8 exist in the module library |
| golden vectors | tests/platform/vbf/check_passes.vtra with pass_before, pass_inline, pass_icf_dce, pass_dce, pass_all, merge_a, merge_b, merge_ab (bytes compared with the module written from the golden listing, then verified by vbf_verify) |
