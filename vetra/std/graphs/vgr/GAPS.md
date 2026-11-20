# vgr: coverage of std-graphs-vgr-format

Status: `done`, `subset`, `later`.

| Section | Status | Notes |
| :--- | :--- | :--- |
| header, table, trailer, hashes, canonical bytes | done | plain and streaming files, core and full hash, FNV section checks |
| schema (struct, dtype, conditional union) | done | scalar tags 0x4_ int, 0x5_ uint, 0x6_ float, 0x80 byte only |
| node and edge tables, plain and column codecs | done | codecs raw, for, delta, rle, dict chosen by smallest body; entropy stage: codec byte must be zero (`ERR_VGR_UNSUPPORTED`) |
| order builders (dijkstra, astar, bfs, dfs) | subset | one start node; quadratic selection loop (small graphs); integer costs |
| topology: explicit, louds (chunked), bp | subset | graphs store the parent array only; bp is one chunk; chunk parallel decode and lazy chunk expansion not built |
| delta CSR with Elias-Fano offsets | done | decoded sequentially at load |
| hash consed subtree sharing (shared form flag) | later | flag reserved, rejected with `ERR_VGR_UNSUPPORTED` |
| name index (NAME section) | later | flag reserved, rejected |
| memory mapped zero decode load | later | plain form is read from the bytes only through `vgr_load` (copy into the pool) |
| convert | subset | csr stores (int64) both ways; GraphML, DOT, Newick not built |
| verifier | subset | rules R1 to R12; decoders are bounded but only run after hashes pass; no decoder fuzzing |
| rigorous tests later | later | decoder robustness with forged hashes, multi start, large graphs, load time and size tables measured |

## Value container mapping
The unified value container is the storage format (docs/conventions/unified-value-container-format.md section 15); in memory values and the existing byte formats are unchanged. Part `vgr_container`.

| Stored form | Domain and subtype | What remains |
| :--- | :--- | :--- |
| .vgr image | image wrap: text schema, uint version, text kind, byte run, SHA-256 address | see note |

Wrap only (file image kept byte exact); column level mapping lives in the platform storage container profile, not here.
