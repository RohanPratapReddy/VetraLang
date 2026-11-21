# vbf_inode: interfaces and conventions

Facade `../inode/vpi.vtra` (import `$vbf::inode`), parts graph, kinds, tree, links, verify, streaming; level one; docs/platform/vbf/26 (revision 2.2). Up to 128 inodes, 128 graph sources, 512 edges, 32 indirect blocks.

kinds: the table of section 9 (names, tiers, folds, slot letters as bits, Bytes column, default codes) and the grammar of section 10 (vbf_kind_children masks). tree: VbfInodes records, INOD canonical bytes (ULEB count, kset byte with bit 2 meaning a flags byte per record, checkpoint count and byte offsets, records K [F] P Z [T] [D] [S or A] [first_insn insn_count]), renumber, navigation. links: five graphs (call, type, def-use, scope, import) with transposes, ELNK bytes (sites, five graphs, range column, ccode column), queries, shift, rule checks. graph: tree form with direct slots and indirect blocks, array form (CSR), mode byte 0 or 1. verify: VI.01 to VI.17 and VI.19. streaming: INOD chunks (records and fix-ups), load, merge re-emission.
Rule ids use a dot (VI.07); slot letters: T 1, D 2, S 4, A 8, Q 16, L 32, I 64.
