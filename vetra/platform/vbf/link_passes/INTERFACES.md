# vbf_link_passes: interfaces and conventions

Facade `../link_passes/vpi.vtra` (import `$vbf::link_passes`), parts bodyenc, rewrite, prune; level one; docs/platform/vbf/25 section 4. Works on a read or parsed `VbfModule` (local functions kind 0 and imports kind 8) and on streams through `vbf_link_run` of the merge module.

bodyenc: `vbf_pb_encode(VbfBody)` is the inverse of `vbf_body_decode` (operand distances from the value counter, argument flag on the first edge to a block); `vbf_pb_remap` rewrites entity and type operands; `vbf_pb_calls` lists every entity operand.
rewrite: `vbf_in_ok` (one block, at most N instructions, no call, no alloca, ends in ret, ret.void or ret.i) and `vbf_in_build` (call site expansion: callee parameters become the arguments, the return value replaces the call result, later value ids shift).
prune: `vbf_pass_inline` (call graph in the inode CSR graph, callers rows pick the callers), `vbf_pass_icf` (same type and same body bytes: references remapped to the first), `vbf_pass_dce` (canonical numbering: roots first, then entities by discovery, unreachable functions removed, type table rebuilt in post-order, bodies renumbered), `vbf_pass_devirtualize` (analysis; no indirect call exists), `vbf_pass_run(flags 1 inline, 2 icf, 4 dce, 8 devirtualize)`, `vbf_pass_recheck` (decode of every body). After inline or icf the module is only valid after dce (the verifier rules V4.07 and V5.09 demand the canonical numbering).
Limits: 128 entities in the call graph, 1024 local functions and types, bodies of 65536 bytes (V16.01).
