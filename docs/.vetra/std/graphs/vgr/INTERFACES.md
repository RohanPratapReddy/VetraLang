# vgr: interface conventions

Facade `std/graphs/vgr/vpi.vtra` (`$import: $sg::vgr;`, roots `sg=<std/graphs>` and `sc=<std/core>`). Specification: `docs/std/graphs/std-graphs-vgr-format.md`. Level 8.

**Owner rule.** Graphs and trees are processed, loaded and cached in the explicit inode form (`VgrMem`: parent, first_child, next_sibling, subtree_end, level offsets, CSR links, struct columns). LOUDS, balanced parentheses, delta CSR and the column codecs are storage and transport encodings only; they are decoded when a file is loaded. No query runs on them.

* Statuses are `int64` (0 or an `ERR_VGR_*` code, registered in the global registry); counts come back through `&uint64`.
* All in memory arrays are runs of `uint64` words of one pool slice; `vgr_mem_layout` fixes the offsets (`mm.o_*`), `mm.total` is the pool size in words. NONE is `0xFFFFFFFF`.
* Parts: errors, header (magic, table, trailer, hashes), schema, columns (codecs raw, for, delta, rle, dict), succinct (bit vectors with rank and select, Elias-Fano, ULEB, delta CSR, LOUDS chunks, balanced parentheses), model, order (tree and search builders, ORDR, TOPO), nodes, edges, writer, reader (open, load, navigation), verifier, convert (csr stores), dump (text view on demand).
* Write: fill `VgrView` (schema, flags), `vgr_mem_layout`, a builder (`vgr_tree_build`, `vgr_graph_search` + `vgr_graph_relabel`, or `vgr_graph_from_store`, `vgr_tree_from_store`), `vgr_nodes_apply`, then `vgr_write`. Read: `vgr_open_view`, `vgr_verify` (full checks and load) or `vgr_load`, then the navigation functions.
* `vgr_load` trusts the section bytes it decodes: run `vgr_verify` (hashes first) on untrusted files.

Value container mapping (part `vgr_container`; status `int64`, 0 or an ERR_VALUE_CONTAINER_* code; import `$sc::value_container::base` needs `--root cr=<std/crypto>` at build):
* `vgr_to_container`, `vgr_from_container`: .vgr image (image wrap: text schema, uint version, text kind, byte run, SHA-256 address)
