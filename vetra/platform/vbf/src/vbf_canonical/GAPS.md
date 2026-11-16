# vbf_canonical: status against docs/platform/vbf/9-canonical-form-and-determinism.md

The document was consulted through the prototype oracle and the format contract with its errata; a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| the canonical rows V2-01 to V2-05 and V2-07, V9.06 | done as checks |
| V2-06 (sorted arrays) | done by construction for IMPI ordinals (delta coded); other arrays belong to blocked sections |
| the canonicalizer (dead code removal, pruned SSA construction, congruent parameter merge, parameter ordering by value numbers, uid and type numbering from the traversal) | blocked: not ported; the text assembler and writer take an already canonical listing |
| determinism rules for the producer (iteration orders, hashing of entity names) | blocked with the canonicalizer |
| rigorous tests (every V2 row with a minimal mutated module, idempotence of the canonicalizer) | open |

Done in `vbf_logic::order`: generic strict-ascending check, sort and dedup with a closure comparison (V2-06 for any array); the canonicalizer stays blocked.
