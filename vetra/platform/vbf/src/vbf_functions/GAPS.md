# vbf_functions: status against docs/platform/vbf/5-function-bodies-ssa-and-control-flow.md

The document was consulted through the prototype oracle and the format contract with its errata; a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| FLOW framing (body_size, bodies in local function order) | done (reader frames, decoder checks) |
| derived block parameters, first edge rule, edge encoding with the A flag, compact forms | done |
| operand distances, definitions dominate uses (V11.01, V11.02) | done |
| canonical layout (reverse postorder), reachability | done |
| canonical block parameter set and order (live, non trivial, no congruent, key vector order) | done |
| switch, invoke, landing pads, exception edges | blocked: opcodes recognised and refused with V9.05 |
| the SSA producer side (construction of pruned SSA, parameter merging, ordering by value numbers) | blocked: only the checks are ported; the producer is vbf_canonical GAPS |
| capacities | subset: see INTERFACES.md; exceeding a capacity is V16.02 |
| rigorous tests (every V10, V11 and V12 row with a mutated body, deep CFGs, irreducible flow) | open |
