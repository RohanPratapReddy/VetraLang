# vbf_reader: status against docs/platform/vbf/3-container-header-and-section-table.md, 4, 5 and 18 (reading side)

The documents were consulted through the prototype oracle and the format contract with its errata; a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| container, hashes, kinds, features, tables, declarations, FLOW framing | done |
| the feature rules for SPEC (V2.02), DCV (V2.03) and VLZ (V2.01) | done; other feature bits are carried in m.req without semantics |
| non core sections (debug, recovery, graph, profile, tree requirements) | blocked: refused with V7.11 except the recovery kinds 48 to 59, which are accepted as opaque hashed bytes |
| streaming reads of files larger than the in memory capacities | blocked |
| rigorous tests (truncation at every offset, section order permutations, hash flips per section) | open |
