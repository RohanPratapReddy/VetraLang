# graph_tree: coverage of std-graph-tree-library

Status: `done`, `subset`, `blocked`, `later` (rigorous work for a later pass).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 containers (Graph, DiGraph, Multi, DAG, Bipartite, Hyper, PropertyGraph) | subset | dense id CSR store plus DAG cycle guard and topological order; attribute maps, multigraph, hypergraph blocked (generics, dicts) |
| 3 stores (CSR, PMA, bit matrix) | subset | static CSR build, degree, neighbor, has_edge, transpose; PMA and bit matrix later |
| 4 views | later | |
| 5 formats | subset | edge list reader and writer done; every other format answers ERR_GRAPH_STORE_NOT_IMPLEMENTED (blocked: floats, strings, mmap) |
| 6 GraphCore trait, attribute views | blocked | traits, generics |
| 7 operators | subset | relabel check and rewrite, disjoint check, line graph and complement sizes; products, contraction later |
| 9 errors | done | 8160..8177 plus 8178 capacity, 8179 not implemented (own additions) |
| 10 vmem tiers, 11 state machine | blocked | compiler request |

Later (rigorous): CSR round trips against a model, malformed edge list corpus, DAG cycle guard properties, error code coverage.
