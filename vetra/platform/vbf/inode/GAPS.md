# vbf_inode: status against docs/platform/vbf/26

| Item | Status |
| :--- | :--- |
| kinds 0 to 57, kind sets, record field sets and sizes, child grammar, direct slots, preorder encoding with checkpoints, renumbering, navigation | done |
| tree form (direct slots, indirect blocks) and array form for five graphs, ELNK encode decode shift append | done; the indirect table is one chain of blocks, not three levels |
| VI.01 to VI.23 except the open rows below, VI.20 with the code set of the kind, link rules per class for the five graphs | done |
| VI.16 per ccode arity (branch order, expr_op child counts, stmt) | open: needs the ccode column during the structural pass; one body last, loop scope last, arm pattern first are done |
| VI.18 layout words | done for the bit rules (own, lazy, elastic, fixed, growth, min capacity, tag zero); reserved tags and the header unit table are open |
| VI.21 qualifier lists | done (INDIRECT lists after the records, sorted, unique, class qual by high byte, at most one ownership code, Q kinds only); the excluded pairs of the conventions beyond ownership are open |
| VI.22 derived graphs | done for capture, state (endpoints of one machine), attribute and pipeline chain, recomputed from the tree slots; override and flow graphs open; the graphs are not serialized in ELNK |
| VI.23 | done: the code set table is generated from section 9 (codes.vtra) |
| VI.12 recomputation of the other derived graphs | open: only the scope graph is recomputed from the slots |
| WIDE form, fold to a lower kind set | open |
| manifest_item slots L and D share the def slot (raw) | decision of this library, the document lists both letters |
| tests | check_records.vtra: hand vectors, rule sweeps, examples 13.1 to 13.6, ELNK, stream, merge
