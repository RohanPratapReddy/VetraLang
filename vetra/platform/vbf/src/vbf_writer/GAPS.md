# vbf_writer: status against docs/platform/vbf/3-container-header-and-section-table.md, 4, 5 and 18 (writing side)

The documents were consulted through the prototype oracle and the format contract with its errata; a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| header, table, hashes, sections META IMPI TYPS ENTY EXPT FLOW | done (demo_sum 156 bytes and convert 1725 bytes reproduced from their listings) |
| VLZ section compression | done through the compress interface (the VLZ convert fixture, 1127 bytes, is reproduced) |
| zstd compression, non core sections (debug, recovery, graph, profile) | blocked |
| producing canonical bytes from a non canonical in memory module | blocked (see vbf_canonical GAPS) |
| rigorous tests (round trip of generated modules, determinism, buffer exhaustion at every size) | open |
