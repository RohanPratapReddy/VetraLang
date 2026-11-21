# graph (std/core/algorithms/base/graph)

CSR convention: `n, off, cols[, w]`, undirected edge = two arcs. Scratch is one caller slice `ws` (ERR_GALGO_CAPACITY when short). Returns a count or value >= 0, or the negated error code.

Sub-modules: kit (access, heap, ordering, hashset, fmath), analysis (walk, components, dag, cycles, similarity, spectral, brandes, sets, measures, community), routing (flow_net, flow_cost, cuts, matching, matching_weighted, trees, paths_more, tours), construction (classic, operators, random, layout_more, smallworld, stubs).

Not built: the 23 names in construction/stubs (see ../GAPS.md, section Not built). Tests: vetra/tests/stdlib/core/algorithms/graphs/*_oracles and stubs_remaining.
