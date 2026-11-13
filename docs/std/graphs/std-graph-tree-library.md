# STANDARD GRAPHS, TREES, PROPERTY STORES & SERIALIZATION FORMATS PACKAGE ($std::graph / pkg: std-graph-tree)

- **NOTE**: This specification defines **`std-graph-tree`** (`$std::graph` / `$std::tree` / `$std::graph::io` / `$std::tree::io`, plus `$default` aliases **`$std::networkx`**, **`$std::igraph`**, and **`$std::graphs`**) — Vetra's compiler-embedded **`$default`** standard library package providing exhaustive graph and tree containers, zero-copy views, and all canonical graph/tree store & interchange formats.
- **NOTE**: Package Members:
  1. **Member #1 (`std-graph-tree-library.md` — this doc)**: Graph/Property-Graph/Dynamic-CSR containers, Zero-Copy Graph Views, Graph & Tree Store/Wire/File Formats (`.vgr`, Arrow/Parquet Graph, Matrix Market `.mtx`, DIMACS, LGF, EdgeList/AdjList, GraphML, GEXF, GML, DOT, Pajek NET, LEDA, Node-Link/Cytoscape/Tree JSON, Newick/NHX, NEXUS, PhyloXML, Merkle Proof CBOR), `$vmem` Tier Topology, and `graph_storage_lifecycle_fsm`.
  2. **Member #2 ([`std-trees-containers-library.md`](std-trees-containers-library.md))**: Exhaustive Tree Containers & Algorithms (`AVL`, `RedBlack`, `Splay`, `Treap`, `ImplicitTreap`, `Scapegoat`, `AA`, `OrderStatistic`, `BTree`, `BPlusTree`, `BStarTree`, `VanEmdeBoas`, `XFastTrie`, `YFastTrie`, `WaveletTree`/`Matrix`, `PrefixTrie`, `CompressedRadixTree`, `TernarySearchTree`, `BurstTrie`, Ukkonen `SuffixTree`, `SA-IS` `SuffixArrayLcpTree`, `DAry`/`Binomial`/`Fibonacci`/`Pairing`/`Leftist`/`Skew`/`MinMax`/`Radix` heaps, `SegmentTree`/`Beats`/`PersistentSegmentTree`, `FenwickTree1D/2D`, `LinkCutTree`, `EulerTourTree`, `HLD`, `CentroidDecomposition`, `SparseTableRmq`, `CartesianTree`, `KDTree`, `BallTree`, `VPTree`, `CoverTree`, `QuadTree`, `Octree`, `RStarTree`, `BspTree`, `BvhTree`, `IntervalTree`, `FractionalCascadingRangeTree2D`, `MerkleTree`, `SparseMerkleTree`, `VerkleTree`, `MerklePatriciaTrie`, `RopeTree`, `FingerTree`, `RoseTree`, `DisjointSetForest`, `RollbackDisjointSet`, plus all classical tree algorithms).
  3. **Member #3 ([`std-graphs-algorithms-library.md`](std-graphs-algorithms-library.md))**: Exhaustive Graph Algorithms & Generators (BFS/DFS/Bidirectional/IDDFS/Beam/LexBFS, Dijkstra/A*/0-1/Dial/Bellman-Ford/SPFA/Floyd-Warshall/Johnson/Yen/Eppstein/Contraction Hierarchies/ALT, Kruskal/Prim/Boruvka/Chu-Liu Edmonds Directed MST, Kahn/All-Topo/SimpleCycles/CycleBasis/TransitiveReduction, Tarjan/Kosaraju SCC/Articulation/Bridges/BlockCut/SPQR/KCore/KTruss/StoerWagner/KargerStein/GomoryHu/LengauerTarjan Dominators/Treewidth, EdmondsKarp/Dinic/HLPP PushRelabel/BoykovKolmogorov/MCMF/NetworkSimplex/HopcroftKarp/Edmonds Blossom/Hungarian/JonkerVolgenant/GaleShapley, PageRank/PPR/HITS/Brandes/Closeness/Harmonic/Eigenvector/Katz/Wiener, Louvain/Leiden/GirvanNewman/LPA/Infomap/MCL, DSATUR Coloring/BoyerMyrvold Planarity/VF2/Bliss/WL-Hash/GED/BronKerbosch/HeldKarp/Christofides/Hierholzer/ChinesePostman/LinkPrediction, and Synthetic Graph/Tree Generators).
- **NOTE**: Non-duplicating delegation: Dense/sparse linear-algebraic `scipy.sparse.csgraph` matrices live in [`$std::linalg::csgraph`](../math/std-linalg-vectors-matrices-library.md); kernel-level CSR `$vmem` HugePage paging lives in `CsrGraphEngine` ([`database-engine.md`](../../engines/database-engine.md)); XML/JSON/Parquet low-level codecs delegate to [`$std::$file::markup`](../file/std-file-xml-html-library.md), [`$std::$file::json`](../file/std-file-json-jsonl-library.md), and [`$std::$file::columnar`](../file/std-file-parquet-arrow-library.md); unified `$std::model` save/load/transfer for `.vgr`/`.vtr` bridges [`std-model-format-and-serialization-library.md`](../ml-dl/std-model-format-and-serialization-library.md); and graph/tree exceptions `E8101..E8116` live in [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md).
- **NOTE (execution model)**: container operations are in-lane `COMPUTE`; every file, mmap and bulk-build API is `ASYNC` (`*_async` twin returning `$handle[Result[T, GraphStoreError]]`); the only `SYNC-GATE` is the optional strict durability fence of `write_vgr(durable <- true)` (Section 9.1). New errors of this document are the `GraphStoreError` enum (`@error_band("E8160..E8179")`, Section 9.2).
- **NOTE (contents)**: 1 Architecture; 2 Core containers; 3 CSR/PMA/bit-matrix stores; 4 Views; 5 Formats (5.3 additional formats); 6 `GraphRead`/`GraphWrite` traits & attribute views; 7 Operators, products, relabel, conversions; 8 Extra stores & upstream mapping; 9 Execution model & errors; 10 `$vmem` tier matrix; 11 Lifecycle FSM; 12 Exports; 13 Addendum (parity, contracts, edge cases, tests).

> **PENDING CONVENTION (R2-A5-02)**: receiver mutability notation (`&self`, `&mut self`, `$self_ref`) is not defined by the conventions; the dominant existing form of this file is retained.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is strictly forbidden in runtime scopes.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

## Table of contents

1. Package Architecture & Sub-Namespace Layout
2. Core Graph, Multigraph, Dag, Bipartite, Hypergraph & Property Containers
3. HIGH-SPEED CSR, PACKED-MEMORY DYNAMIC CSR & BIT-MATRIX STORES (`$std::graph::store`)
4. ZERO-COPY GRAPH & TREE VIEWS (`$std::graph::view`)
5. EXHAUSTIVE GRAPH & TREE STORE / FILE / WIRE FORMATS (`$std::graph::io` & `$std::tree::io`)
6. COMPLETE CORE CONTRACT: `GraphCore` TRAIT, ATTRIBUTE VIEWS & SHARED METHOD SURFACE
7. GRAPH OPERATORS, PRODUCTS, RELABELING, CONTRACTION & CONVERSIONS (`$std::graph::ops`, `$std::graph::convert`)
8. Additional Stores, Node Order, Property Maps & External-Library Mapping
9. EXECUTION MODEL, ERRORS (`GraphStoreError`, `E8160..E8179`) & LEGACY CODE MAP
10. VETRA `$vmem` TIER OPTIMIZATION MATRIX FOR GRAPHS & TREES
11. FORMAL STATE MACHINE (`$stmac`): GRAPH STORE LIFECYCLE (`graph_storage_lifecycle_fsm`)
12. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE
13. Reference Addendum: Api Contracts, Parity Map, Edge Cases & Test Guidance

---

# 1. PACKAGE ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Namespace / Alias | Scope | Primary Containers / Capabilities | Hardware / `$vmem` Tier |
| :--- | :--- | :--- | :--- |
| **`$std::graph`** (`$std::networkx`, `$std::igraph`) | Mutable & frozen graphs | `Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph`, `DAG`, `BipartiteGraph`, `HyperGraph`, `PropertyGraph` | `$tier2_dram` / `$tier3_cxl` |
| **`$std::graph::store`** | High-speed storage backends | `StaticCsrGraph`, `DirectedCsrGraph`, `PackedMemoryGraph` (PMA), `DenseAdjMatrixGraph`, `BitPackedAdjGraph`, `CsrBuilder` | `$tier0_cache` + `$tier2_dram` + `$tier3_cxl` |
| **`$std::graph::view`** | Zero-copy virtual views | `SubgraphView`, `EdgeSubgraphView`, `ReversedDiGraphView`, `UndirectedView`, `RestrictedView`, `EgoGraphView`, `LineGraph`, `ComplementGraph`, `QuotientGraph`, `CondensationDag` | $O(1)$ borrow wrapper |
| **`$std::graph::io`** | Graph interchange & binary mmap | `.vgr`, Arrow/Parquet, `.mtx`, DIMACS, `.lgf`, EdgeList, AdjList, GraphML, GEXF, GML, DOT, Pajek `.net`, LEDA `.gw`, Cytoscape/Node-Link JSON | `$tier2_dram` / `$tier5_storage` |
| **`$std::tree::io`** | Tree, taxonomy & proof serialization | Newick (`.nwk`), Extended Newick (`.nhx`), NEXUS (`.nex`), PhyloXML (`.xml`), S-Expression (`.sexp`), JSON `tree_data`, Merkle Proof CBOR | `$tier2_dram` / `$tier5_storage` |
| **`$std::tree`** | All tree structures & tree algos | See Member #2 [`std-trees-containers-library.md`](std-trees-containers-library.md) | `$tier0_cache` / `$tier2_dram` |
| **`$std::graph::algo` & `gen`** | All graph algos & generators | See Member #3 [`std-graphs-algorithms-library.md`](std-graphs-algorithms-library.md) | `$tier0_cache` / `$tier2_dram` / `$worker_pool` |

---

# 2. CORE GRAPH, MULTIGRAPH, DAG, BIPARTITE, HYPERGRAPH & PROPERTY CONTAINERS

All containers track O(1) vertex/edge cardinality, enforce strict `$borrow_checker` ownership over node/edge attribute views, and convert zero-copy into CSR/CSC representations for batch algorithms.

```vetra
$enum: GraphDirectionality : u8 { Undirected = 0, Directed = 1 }
$enum: MultiEdgePolicy     : u8 { SimpleNoParallel = 0, AllowParallelMultiEdges = 1 }
$enum: SelfLoopPolicy      : u8 { AllowSelfLoops = 0, ForbidSelfLoops = 1 }
$enum: StoreBackingKind    : u8 { DynamicHashAdj = 0, FrozenCsrCsc = 1, PackedMemoryPma = 2, DenseBitMatrix = 3, MmapReadOnlyVgr = 4 }

$struct: GraphEdgeRef[V, E] {
    u64 edge_id;
    V u;
    V v;
    Option[u64] multi_key;
    E attr;
}

$struct: GraphProperties {
    bool is_directed;
    bool is_multigraph;
    bool allow_self_loops;
    StoreBackingKind backing;
    str name;
}

# 1. Canonical NetworkX-Parity Undirected, Directed & Multi Graphs
$cls: "Graph"[V: Hashable + Equatable, E <- f64] {
    $field: u64 $_node_count_$;
    $field: u64 $_edge_count_$;
    $field: GraphProperties $_meta_$;

    $static $method: "new"(str name <- "") -> Graph[V, E];
    $static $method: "from_edges"(&$list[(V, V, E)] edges) -> Graph[V, E];
    $mtd:"add_node"(&mut self, V node) -> void;
    $mtd:"add_nodes_from"(&mut self, &$list[V] nodes) -> void;
    $mtd:"remove_node"(&mut self, &V node) -> Result[void, NodeNotFound];
    $mtd:"add_edge"(&mut self, V u, V v, E weight) -> u64;
    $mtd:"add_edges_from"(&mut self, &$list[(V, V, E)] edges) -> void;
    $mtd:"remove_edge"(&mut self, &V u, &V v) -> Result[void, EdgeNotFound];
    $mtd:"has_node"($self_ref, &V node) -> bool;
    $mtd:"has_edge"($self_ref, &V u, &V v) -> bool;
    $mtd:"degree"($self_ref, &V node) -> Result[u64, NodeNotFound];
    $mtd:"neighbors"($self_ref, &V node) -> Result[$list[V], NodeNotFound];
    $mtd:"number_of_nodes"($self_ref) -> u64;
    $mtd:"number_of_edges"($self_ref) -> u64;
    $mtd:"to_directed"($self_ref) -> DiGraph[V, E];
    $mtd:"freeze_to_csr"($self_ref) -> StaticCsrGraph[V, E];
}

$cls: "DiGraph"[V: Hashable + Equatable, E <- f64] {
    $field: u64 $_node_count_$;
    $field: u64 $_edge_count_$;

    $static $method: "new"(str name <- "") -> DiGraph[V, E];
    $mtd:"add_node"(&mut self, V node) -> void;
    $mtd:"add_edge"(&mut self, V u, V v, E weight) -> u64;
    $mtd:"in_degree"($self_ref, &V node) -> Result[u64, NodeNotFound];
    $mtd:"out_degree"($self_ref, &V node) -> Result[u64, NodeNotFound];
    $mtd:"predecessors"($self_ref, &V node) -> Result[$list[V], NodeNotFound];
    $mtd:"successors"($self_ref, &V node) -> Result[$list[V], NodeNotFound];
    $mtd:"reverse_view"($self_ref) -> ReversedDiGraphView[V, E];
    $mtd:"to_undirected"($self_ref) -> Graph[V, E];
    $mtd:"freeze_to_csr"($self_ref) -> DirectedCsrGraph[V, E];
}

$cls: "MultiGraph"[V: Hashable + Equatable, K: Hashable + Equatable, E <- f64] {
    $static $method: "new"(str name <- "") -> MultiGraph[V, K, E];
    $mtd:"add_edge_keyed"(&mut self, V u, V v, K key, E attr) -> u64;
    $mtd:"get_edge_data"($self_ref, &V u, &V v, &K key) -> Option[&E];
    $mtd:"number_of_edges_between"($self_ref, &V u, &V v) -> u64;
    $mtd:"remove_edge_keyed"(&mut self, &V u, &V v, &K key) -> Result[E, EdgeNotFound];
}

$cls: "MultiDiGraph"[V: Hashable + Equatable, K: Hashable + Equatable, E <- f64] {
    $static $method: "new"(str name <- "") -> MultiDiGraph[V, K, E];
    $mtd:"add_edge_keyed"(&mut self, V u, V v, K key, E attr) -> u64;
    $mtd:"in_edges"($self_ref, &V node) -> Result[$list[GraphEdgeRef[V, E]], NodeNotFound];
    $mtd:"out_edges"($self_ref, &V node) -> Result[$list[GraphEdgeRef[V, E]], NodeNotFound];
}

# 2. Cycle-Free Enforced DAG, Bipartite, HyperGraph & SoA PropertyGraph
$cls: "DAG"[V: Hashable + Equatable, E <- f64] {
    $field: DiGraph[V, E] $_inner_$;
    $static $method: "new"() -> DAG[V, E];
    $mtd:"add_edge_checked"(&mut self, V u, V v, E weight) -> Result[u64, CycleDetectedError]; # Incremental cycle guard O(V+E) worst, O(1) avg via PK order
    $mtd:"add_edges_batch"(&mut self, &$list[(V, V, E)] edges) -> Result[void, CycleDetectedError];
    $mtd:"topological_order"($self_ref) -> $list[V];
    $mtd:"ancestors"($self_ref, &V node) -> Result[$set[V], NodeNotFound];
    $mtd:"descendants"($self_ref, &V node) -> Result[$set[V], NodeNotFound];
    $mtd:"lowest_common_ancestor"($self_ref, &V a, &V b) -> Option[V];
}

$cls: "BipartiteGraph"[U: Hashable + Equatable, V: Hashable + Equatable, E <- f64] {
    $static $method: "new"() -> BipartiteGraph[U, V, E];
    $mtd:"add_left"(&mut self, U u) -> void;
    $mtd:"add_right"(&mut self, V v) -> void;
    $mtd:"add_bipartite_edge"(&mut self, U u, V v, E weight) -> u64;
    $mtd:"left_nodes"($self_ref) -> $list[U];
    $mtd:"right_nodes"($self_ref) -> $list[V];
    $mtd:"project_left"($self_ref) -> Graph[U, f64];
    $mtd:"biadjacency_sparse"($self_ref) -> SparseMat[f64];
}

$cls: "HyperGraph"[V: Hashable + Equatable, E <- f64] {
    $static $method: "new"() -> HyperGraph[V, E];
    $mtd:"add_hyperedge"(&mut self, &$list[V] members, E weight) -> u64;
    $mtd:"incident_hyperedges"($self_ref, &V node) -> Result[$list[u64], NodeNotFound];
    $mtd:"hyperedge_members"($self_ref, u64 hedge_id) -> Result[$list[V], EdgeNotFound];
    $mtd:"clique_expansion"($self_ref) -> Graph[V, f64];
    $mtd:"bipartite_star_expansion"($self_ref) -> BipartiteGraph[V, u64, E];
}

$cls: "PropertyGraph"[V: Hashable + Equatable, E] {
    $field: u64 $_vertex_capacity_$;
    $field: u64 $_edge_capacity_$;
    # SoA columnar attributes backed by $tier2_dram / $tier3_cxl
    $static $method: "new"() -> PropertyGraph[V, E];
    $mtd:"define_vertex_column"(str col_name, str dtype_tag) -> void;
    $mtd:"define_edge_column"(str col_name, str dtype_tag) -> void;
    $mtd:"set_vertex_attr"(&mut self, &V node, str col_name, Any val) -> Result[void, NodeNotFound];
    $mtd:"get_vertex_attr"($self_ref, &V node, str col_name) -> Result[Any, NodeNotFound];
    $mtd:"filter_vertices_by_label"($self_ref, str label) -> $list[u32];
    $mtd:"to_arrow_tables"($self_ref) -> Result[($dict[str, ArrowArray], $dict[str, ArrowArray]), GraphError];
}
```

---

# 3. HIGH-SPEED CSR, PACKED-MEMORY DYNAMIC CSR & BIT-MATRIX STORES (`$std::graph::store`)

When graphs scale from millions to billions of edges, hash-of-lists adjacency suffers heavy pointer-chasing and heap fragmentation. `$std::graph::store` exposes contiguous `$vmem` store layouts powered by `CsrGraphEngine` ([database-engine.md](../../engines/database-engine.md)):

| Store Container | Internal Layout | Insert / Update Edge | Neighbor Scan (`deg(v)`) | Space per Graph | Optimal Workload |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`StaticCsrGraph[V, E]`** | `row_ptr[V+1]` (`u64`) + `col_idx[E]` (`u32`) + optional `weights[E]` | Batch rebuild $O(V + E)$ | **$O(\text{deg}(v))$** pure L1/L2 stream | $8V + 4E$ B (+`E` weights) | PageRank, BFS, Louvain, SSSP, HITS |
| **`DirectedCsrGraph[V, E]`** | Dual CSR (outgoing) + CSC (incoming) `$vmem` buffers | Batch rebuild $O(V + E)$ | **$O(\text{out}(v))$** & **$O(\text{in}(v))$** | $16V + 8E$ B | SCC, Bidirectional Dijkstra, Dinic, Dominators |
| **`PackedMemoryGraph[V, E]`** | Cache-oblivious PMA (gapped sorted edge blocks w/ density rebalancer) | **$O(\log^2 E)$ amortized** | **$O(\text{deg}(v))$** contiguous SIMD | $\approx 1.4\times$ CSR | Streaming dynamic edges + fast traversals |
| **`DenseAdjMatrixGraph[V, W]`** | Contiguous matrix aligned to 64B cache lines | **$O(1)$** | **$O(V / W)$** SIMD row scan | $V^2 \cdot \text{sizeof}(W)$ | Floyd-Warshall, dense spectral / cuts |
| **`BitPackedAdjGraph`** | 1 bit per potential edge ($V^2 / 8$ bytes) + hardware `POPCNT` / `TZCNT` | **$O(1)$ bitwise set** | **$O(V / 64)$** `ctz` bitset loop | $V^2 / 8$ B | Dense clique / Bron-Kerbosch / isomorphism (`VF2`) |

```vetra
$cls: "StaticCsrGraph"[V: Hashable + Equatable, E <- f64] {
    $field: $arr[u64] row_offsets;         # Length V + 1
    $field: $arr[u32] col_indices;         # Length E (or 2E for undirected)
    $field: $arr[E]   edge_weights;
    $field: $arr[V]   id_to_vertex;

    $static $method: "from_edge_list"(u64 num_v, &$list[(u32, u32, E)] edges, bool undirected <- true) -> StaticCsrGraph[V, E];
    $mtd:"neighbors_slice"($self_ref, u32 vid) -> Span[u32];             # O(1) zero-copy contiguous borrow view
    $mtd:"weights_slice"($self_ref, u32 vid) -> Span[E];
    $mtd:"degree_u32"($self_ref, u32 vid) -> u32 { $ret (self.row_offsets[vid + 1u64] - self.row_offsets[vid]) as u32; }
    $mtd:"has_edge_binary"($self_ref, u32 u, u32 v) -> bool;              # O(log deg(u)) on sorted CSR
    $mtd:"to_scipy_csgraph"($self_ref) -> SparseMat[f64];                 # Zero-copy bridge to $std::linalg::csgraph
}

$cls: "DirectedCsrGraph"[V: Hashable + Equatable, E <- f64] {
    $field: StaticCsrGraph[V, E] out_csr;
    $field: StaticCsrGraph[V, E] in_csc;

    $mtd:"out_neighbors_slice"($self_ref, u32 vid) -> Span[u32];
    $mtd:"in_neighbors_slice"($self_ref, u32 vid) -> Span[u32];
    $mtd:"transpose_zero_copy"($self_ref) -> DirectedCsrGraph[V, E];
}

$cls: "PackedMemoryGraph"[V: Hashable + Equatable, E <- f64] {
    $static $method: "with_vertex_count"(u64 num_v) -> PackedMemoryGraph[V, E];
    $mtd:"insert_edge_pma"(&mut self, u32 u, u32 v, E weight) -> Result[void, GraphError]; # O(log^2 E) amortized
    $mtd:"erase_edge_pma"(&mut self, u32 u, u32 v) -> Result[E, EdgeNotFound];
    $mtd:"scan_neighbors_pma"($self_ref, u32 u, &mut $list[(u32, E)] out_edges) -> u32;
    $mtd:"compact_to_static_csr"($self_ref) -> StaticCsrGraph[V, E];
}

$cls: "DenseAdjMatrixGraph"[V, W <- f64] {
    $field: u32 vertex_count;
    $static $method: "new"(u32 n, W inf_sentinel) -> DenseAdjMatrixGraph[V, W];
    $mtd:"set"(&mut self, u32 u, u32 v, W val) -> void;
    $mtd:"get"($self_ref, u32 u, u32 v) -> W;
}

$cls: "BitPackedAdjGraph" {
    $field: u32 vertex_count;
    $field: u32 words_per_row;
    $static $method: "new"(u32 n) -> BitPackedAdjGraph;
    $mtd:"set_edge"(&mut self, u32 u, u32 v) -> void;
    $mtd:"has_edge"($self_ref, u32 u, u32 v) -> bool;
    $mtd:"common_neighbors_popcnt"($self_ref, u32 u, u32 v) -> u32;        # Hardware SIMD/POPCNT intersection O(V/64)
}

$cls: "CsrBuilder" {
    $static $method: "new"(u64 est_v, u64 est_e) -> CsrBuilder;
    $mtd:"push_raw_edge"(&mut self, u32 u, u32 v, f64 weight) -> void;
    $mtd:"build_sorted_dedup"(bool undirected <- true) -> StaticCsrGraph[u32, f64];
}
```

---

# 4. ZERO-COPY GRAPH & TREE VIEWS (`$std::graph::view`)

Mirroring NetworkX lazy read-only views with `$borrow_checker` lifetime safety (`$O(1)` construction without cloning edge buffers):

```vetra
$cls: "SubgraphView"[V, E] {
    $mtd:"node_count"($self_ref) -> u64;
    $mtd:"contains_node"($self_ref, &V node) -> bool;
    $mtd:"materialize"($self_ref) -> Graph[V, E];
}

$cls: "EdgeSubgraphView"[V, E] { $mtd:"materialize"($self_ref) -> Graph[V, E]; }
$cls: "ReversedDiGraphView"[V, E] { $mtd:"materialize"($self_ref) -> DiGraph[V, E]; }
$cls: "UndirectedView"[V, E] { $mtd:"materialize"($self_ref) -> Graph[V, E]; }
$cls: "RestrictedView"[V, E] { $mtd:"materialize"($self_ref) -> Graph[V, E]; }
$cls: "EgoGraphView"[V, E] { $mtd:"radius"($self_ref) -> u32; $mtd:"materialize"($self_ref) -> Graph[V, E]; }

# Derived algebraic graph transforms
$fn: "subgraph_view"[V, E](&Graph[V, E] g, &$set[V] nodes) -> SubgraphView[V, E];
$fn: "edge_subgraph_view"[V, E](&Graph[V, E] g, &$set[(V, V)] edges) -> EdgeSubgraphView[V, E];
$fn: "restricted_view"[V, E](&Graph[V, E] g, &$set[V] hide_nodes, &$set[(V, V)] hide_edges) -> RestrictedView[V, E];
$fn: "ego_graph"[V, E](&Graph[V, E] g, &V center, u32 radius <- 1u, bool undirected <- false) -> EgoGraphView[V, E];
$fn: "line_graph"[V, E](&Graph[V, E] g) -> Graph[(V, V), f64];
$fn: "complement"[V, E](&Graph[V, E] g) -> Graph[V, f64];
$fn: "quotient_graph"[V, E](&Graph[V, E] g, &$list[$set[V]] partition) -> Graph[u64, f64];
$fn: "condensation_dag"[V, E](&DiGraph[V, E] g) -> DAG[u64, f64]; # Collapses every SCC into a single vertex
```

---

# 5. EXHAUSTIVE GRAPH & TREE STORE / FILE / WIRE FORMATS (`$std::graph::io` & `$std::tree::io`)

Every format includes streaming parsers (zero unbounded memory spikes) and strict security validation (`GraphFormatParseError` / `TreeSerializationError`, XXE lockouts via `$std::$file::markup`).

## 5.1 Format Matrix

| Format | Extensions | Schema / Features | Backing Codec | Complexity |
| :--- | :--- | :--- | :--- | :--- |
| **Vetra `.vgr` Binary Mmap** | `.vgr` | 64-byte aligned CSR/CSC + Parquet-like SoA cols + CRC32C header | Native `$vmem` mmap | **$O(1)$ zero-copy mount** |
| **Arrow / Parquet Graph** | `.parquet`, `.feather` | Separate vertex/edge tables + partition pruning | `$std::$file::columnar` | $O(N)$ vectorized |
| **GraphML (+ Zlib)** | `.graphml`, `.graphmlz` | Arbitrary typed `<key>`/`<data>`, nested `<graph>` ports, XXE locked | `$std::$file::markup` + `$std::compress` | $O(V+E)$ StAX pull |
| **GEXF** | `.gexf` | Dynamic temporal `<spells>`, `<viz:position>`, Gephi attributes | `$std::$file::markup` | $O(V+E)$ |
| **GML** | `.gml` | Structured hierarchical `[ id label graphics ]` text | Native recursive-descent | $O(V+E)$ |
| **Graphviz DOT** | `.dot`, `.gv` | `graph`/`digraph`, `subgraph cluster_*`, ports, rank, styles | Native lexer | $O(V+E)$ |
| **Pajek NET / LEDA** | `.net`, `.gw` | `*Vertices`, `*Arcs`, `*Edges` / LEDA typed node+edge headers | Native fast scanner | $O(V+E)$ |
| **Matrix Market** | `.mtx` | Coordinate / array, `general` / `symmetric` / `skew-symmetric` | `$std::linalg::sparse` | $O(\text{nnz})$ |
| **DIMACS / SNAP / LGF** | `.gr`, `.col`, `.max`, `.snap`, `.lgf` | 1-based / 0-based `p sp`/`p max` / LEMON `@nodes`/`@arcs` | SIMD line scanner | $O(V+E)$ |
| **EdgeList / AdjList** | `.edgelist`, `.adjlist`, `.csv` | Streaming weighted/multi/attributed edge & adjacency lists | Native SWAR scanner | $O(V+E)$ |
| **JSON Graph Models** | `.json` | `node_link`, `adjacency`, `cytoscape`, `jit`, `tree_data` | `$std::$file::json` | $O(V+E)$ |
| **Newick / NHX / NEXUS / PhyloXML** | `.nwk`, `.nhx`, `.nex`, `.xml` | Phylogenetic trees, branch lengths, bootstrap confidence, `[&&NHX:...]` | Native stack / StAX | **$O(N)$ linear** |
| **Lisp S-Expr & Merkle CBOR** | `.sexp`, `.cbor` | AST/RoseTree bracketed trees & verifiable Merkle inclusion proofs | Native / `$std::encoding` | $O(N)$ / $O(\log N)$ proof |

## 5.2 Reader & Writer Signatures (`$std::graph::io` & `$std::tree::io`)

```vetra
$enum: JsonGraphSchema : u8 { NodeLink = 0, Adjacency = 1, Cytoscape = 2, Jit = 3, TreeData = 4 }

$struct: VgrFileHeader {
    u32 magic;             # 0x5647_5231 ('VGR1')
    u16 version;
    bool directed;
    bool sorted_neighbors;
    u64 vertex_count;
    u64 edge_count;
    u64 row_ptr_offset;
    u64 col_idx_offset;
    u64 weight_offset;
    u32 header_crc32c;
}

$cls: "GraphIo" {
    # Zero-Copy Binary & Columnar Stores
    $static $method: "write_vgr"[V, E](&StaticCsrGraph[V, E] g, str path) -> Result[u64, GraphFormatParseError];
    $static $method: "mmap_read_vgr"[V, E](str path) -> Result[StaticCsrGraph[V, E], GraphFormatParseError];
    $static $method: "write_parquet_graph"[V, E](&PropertyGraph[V, E] g, str nodes_path, str edges_path) -> Result[void, GraphFormatParseError];
    $static $method: "read_parquet_graph"(str nodes_path, str edges_path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];

    # Standard Graph Interchange Formats (NetworkX & igraph Parity)
    $static $method: "read_edgelist"(str path, bool directed <- false, str delimiter <- " ") -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "write_edgelist"[V, E](&Graph[V, E] g, str path, str delimiter <- " ") -> Result[void, GraphFormatParseError];
    $static $method: "read_adjlist"(str path, bool directed <- false) -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "write_adjlist"[V, E](&Graph[V, E] g, str path) -> Result[void, GraphFormatParseError];
    $static $method: "read_graphml"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "write_graphml"[V, E](&PropertyGraph[V, E] g, str path, bool compress_z <- false) -> Result[void, GraphFormatParseError];
    $static $method: "read_gexf"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "write_gexf"[V, E](&PropertyGraph[V, E] g, str path) -> Result[void, GraphFormatParseError];
    $static $method: "read_gml"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "write_gml"[V, E](&PropertyGraph[V, E] g, str path) -> Result[void, GraphFormatParseError];
    $static $method: "read_dot"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "write_dot"[V, E](&Graph[V, E] g, str path, str graph_name <- "G") -> Result[void, GraphFormatParseError];
    $static $method: "read_pajek"(str path) -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "write_pajek"[V, E](&Graph[V, E] g, str path) -> Result[void, GraphFormatParseError];
    $static $method: "read_leda"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "read_dimacs"(str path) -> Result[DiGraph[u64, f64], GraphFormatParseError];
    $static $method: "read_lgf"(str path) -> Result[DiGraph[u64, f64], GraphFormatParseError];
    $static $method: "read_mtx"(str path) -> Result[StaticCsrGraph[u32, f64], GraphFormatParseError];
    $static $method: "to_json"[V, E](&PropertyGraph[V, E] g, JsonGraphSchema schema <- JsonGraphSchema::NodeLink) -> Result[str, GraphFormatParseError];
    $static $method: "from_json"(str json_text, JsonGraphSchema schema <- JsonGraphSchema::NodeLink) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
}

$cls: "TreeIo" {
    $static $method: "parse_newick"(str nwk_or_nhx) -> Result[RoseTree[str], TreeSerializationError];
    $static $method: "to_newick"[T](&RoseTree[T] root, bool include_lengths <- true, bool nhx_tags <- false) -> str;
    $static $method: "parse_nexus"(str nexus_text) -> Result[$list[RoseTree[str]], TreeSerializationError];
    $static $method: "parse_phyloxml"(str xml_text) -> Result[RoseTree[str], TreeSerializationError];
    $static $method: "to_sexpr"[T](&RoseTree[T] root) -> str;
    $static $method: "from_sexpr"(str sexp) -> Result[RoseTree[str], TreeSerializationError];
    $static $method: "export_merkle_proof_cbor"(&$list[(bool, $arr[u8])] siblings, &$arr[u8] root) -> $buf[u8];
}
```

## 5.3 Additional Formats, Reader Contracts & Streaming Rules

```vetra
$enum: Graph6Variant : u8 { Graph6 = 0, Sparse6 = 1, Digraph6 = 2 }

$cls: "GraphIoExt" {
    # nauty / networkx compact formats (ASCII, 6 bits per char, offset 63)
    $static $method: "read_graph6"(&str text) -> Result[$list[Graph[u64, f64]], GraphFormatParseError];      # one graph per line; header ">>graph6<<" optional
    $static $method: "write_graph6"(&Graph[u64, f64] g, Graph6Variant variant <- Graph6Variant::Graph6) -> Result[str, GraphFormatParseError];
    # multi-line adjacency list and weighted edge list (networkx read_multiline_adjlist / read_weighted_edgelist)
    $static $method: "read_multiline_adjlist"(str path, bool directed <- false, str delimiter <- " ") -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "write_multiline_adjlist"[V, E](&Graph[V, E] g, str path, str delimiter <- " ") -> Result[void, GraphFormatParseError];
    $static $method: "read_weighted_edgelist"(str path, bool directed <- false, str delimiter <- " ", str comments <- "#") -> Result[Graph[str, f64], GraphFormatParseError];
    # SNAP / KONECT whitespace edge lists with '#' or '%' comment lines
    $static $method: "read_snap"(str path, bool directed <- true) -> Result[StaticCsrGraph[u32, f64], GraphFormatParseError];
    # JGraphT-style CSV importers: edge list, adjacency list, matrix
    $static $method: "read_csv_edgelist"(str path, u8 delimiter <- 44u8, bool header <- true) -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "read_csv_matrix"(str path, u8 delimiter <- 44u8) -> Result[DenseAdjMatrixGraph[u64, f64], GraphFormatParseError];
    # human-readable tree/forest rendering (nx.write_network_text / generate_network_text)
    $static $method: "to_text_forest"[V, E](&DiGraph[V, E] g, u32 max_depth <- 64u) -> str;
    # Graphviz DOT: writer for views and subgraph clusters
    $static $method: "write_dot_clustered"[V, E](&Graph[V, E] g, &$list[$set[V]] clusters, str path) -> Result[void, GraphFormatParseError];
}
```

| Format | Detail | Bound / rule |
| :--- | :--- | :--- |
| graph6 / sparse6 / digraph6 | `N(n)` header: 1 byte for `n <= 62`, `~` + 3 bytes for `n <= 258047`, `~~` + 6 bytes beyond; upper-triangle bit vector (graph6), `(b,x)` run-length pairs (sparse6), full matrix row-major (digraph6) | `n > 2^36-1` -> `GraphFormatParseError` (`format_name = "graph6"`); a trailing `\n` is not data; non-ASCII-63..126 byte rejected with its `line_num` |
| multiline adjlist | `node degree` then `degree` lines `neighbor [attrs]` | degree line count verified; truncated block -> `E8115` |
| SNAP / KONECT | lines starting `#` or `%` skipped; ids may be sparse -> remapped to dense `u32` via a `PropertyMap[u32, u64]` returned in `id_map` | > `u32::MAX` distinct ids -> `ERR_GRAPH_STORE_INDEX_WIDTH_OVERFLOW` |
| CSV | RFC 4180 quoting through [`$std::$file::csv`](../file/std-file-csv-tsv-library.md) | |
| DOT | the lexer accepts `strict`, `node [..]` defaults, HTML-like labels (stored verbatim), `\` line continuation; **never** shells out to Graphviz (rendering is `std-flowchart`/external) | recursion depth for nested `subgraph` capped at 256 |

**Streaming rules (all readers).** Parsers pull fixed 64 KiB chunks from an `$io` async reader, hold at most one logical record plus the output builder in memory, and feed a `CsrBuilder` or `PropertyGraph` incrementally; peak extra memory is `O(max_line_len)` for line formats and `O(depth)` for DOT/GML/Newick. Line length is bounded (`max_line_bytes`, default 16 MiB) to defeat unterminated-line bombs.

**Worked example: SNAP file to frozen `.vgr` with id map.**

```vetra
$import: { $std::graph::io; }

$fn:"ingest_snap"(str src, str dst) -> Result[u64, GraphFormatParseError] {
    $var: StaticCsrGraph[u32, f64] g <- GraphIoExt::read_snap(src, true)?;
    $var: u64 n <- GraphIo::write_vgr(&g, dst)?;
    $ret Ok(n);
}

$test: "graph6_k4_round_trip" {
    $var: Graph[u64, f64] k4 <- Graph[u64, f64]::from_edges([(0u64,1u64,1.0),(0u64,2u64,1.0),(0u64,3u64,1.0),(1u64,2u64,1.0),(1u64,3u64,1.0),(2u64,3u64,1.0)]);
    $var: str enc <- GraphIoExt::write_graph6(&k4, Graph6Variant::Graph6)?;
    assert_eq(enc, "C~");                                  # nauty canonical string of K4
    assert_eq(GraphIoExt::read_graph6(&enc)?[0].number_of_edges(), 6u64);
}
```

---

# 6. COMPLETE CORE CONTRACT: `GraphCore` TRAIT, ATTRIBUTE VIEWS & SHARED METHOD SURFACE

Sections 2 and 3 list the type-specific entry points. The NetworkX `Graph` API, igraph `Graph`/`VertexSeq`/`EdgeSeq`, JGraphT `Graph<V,E>`, Guava `Graph`/`ValueGraph`/`Network` and `petgraph` visit traits all expose a much larger *shared* surface. Vetra specifies it once, as the `GraphCore` family of traits, and every mutable container (`Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph`, `DAG`, `PropertyGraph`) implements it; frozen stores (`StaticCsrGraph`, `DirectedCsrGraph`, `PackedMemoryGraph`) implement only `GraphRead` (plus `GraphWrite` for `PackedMemoryGraph`).

## 6.1 Traits

```vetra
$trait: GraphRead[V, E] {
    $mtd:"order"($self_ref) -> u64;                                           # |V|  (nx.Graph.order, igraph vcount)
    $mtd:"size"($self_ref, Option[str] weight <- None) -> f64;                # |E| or sum of attr `weight` (nx size(weight=))
    $mtd:"is_directed"($self_ref) -> bool;
    $mtd:"is_multigraph"($self_ref) -> bool;
    $mtd:"is_frozen"($self_ref) -> bool;
    $mtd:"contains"($self_ref, &V node) -> bool;                              # `node in G`
    $mtd:"nodes"($self_ref) -> NodeView[V, E];                                # live view, O(1) construction
    $mtd:"edges"($self_ref) -> EdgeView[V, E];
    $mtd:"degree_view"($self_ref, Option[str] weight <- None) -> DegreeView[V];
    $mtd:"adjacency"($self_ref) -> $iter[(V, AdjView[V, E])];                 # nx.Graph.adjacency
    $mtd:"get_edge_data"($self_ref, &V u, &V v) -> Option[&E];
    $mtd:"nbunch_iter"($self_ref, &$list[V] nbunch) -> Result[$iter[V], GraphStoreError]; # silently skips absent nodes only when `lenient`, else ERR_GRAPH_STORE_NODE_ABSENT_IN_BUNCH
    $mtd:"selfloop_edges"($self_ref) -> $iter[GraphEdgeRef[V, E]];
    $mtd:"nodes_with_selfloops"($self_ref) -> $iter[V];
    $mtd:"number_of_selfloops"($self_ref) -> u64;
    $mtd:"graph_attrs"($self_ref) -> &$dict[str, Any];                        # graph-level attribute dict (G.graph)
    $mtd:"copy"($self_ref, bool as_view <- false) -> Self;                    # deep copy; as_view=true -> read-only view (nx G.copy / as_view)
    $mtd:"subgraph"($self_ref, &$set[V] nodes) -> SubgraphView[V, E];
    $mtd:"edge_subgraph"($self_ref, &$set[(V, V)] edges) -> EdgeSubgraphView[V, E];
    $mtd:"to_undirected"($self_ref, bool as_view <- false) -> Graph[V, E];
    $mtd:"to_directed"($self_ref, bool as_view <- false) -> DiGraph[V, E];
}

$trait: GraphWrite[V, E] {
    $mtd:"add_weighted_edges_from"(&mut self, &$list[(V, V, f64)] edges, str weight <- "weight") -> void;
    $mtd:"remove_nodes_from"(&mut self, &$list[V] nodes) -> void;             # absent nodes ignored (nx semantics)
    $mtd:"remove_edges_from"(&mut self, &$list[(V, V)] edges) -> void;
    $mtd:"clear"(&mut self) -> void;                                          # drops nodes, edges, graph attrs
    $mtd:"clear_edges"(&mut self) -> void;                                    # keeps nodes
    $mtd:"update"(&mut self, &Graph[V, E] other) -> void;                     # union-in-place, attrs of `other` win
    $mtd:"freeze"(&mut self) -> void;                                         # all later writes -> ERR_GRAPH_STORE_FROZEN_MUTATION
    $mtd:"set_node_attr"(&mut self, &V node, str key, Any val) -> Result[void, NodeNotFound];
    $mtd:"set_edge_attr"(&mut self, &V u, &V v, str key, Any val) -> Result[void, EdgeNotFound];
    $mtd:"set_graph_attr"(&mut self, str key, Any val) -> void;
}

$trait: GraphObserver[V, E] {                       # JGraphT `ListenableGraph` / `GraphListener` parity
    $mtd:"on_vertex_added"(&mut self, &V node) -> void;
    $mtd:"on_vertex_removed"(&mut self, &V node) -> void;
    $mtd:"on_edge_added"(&mut self, &GraphEdgeRef[V, E] edge) -> void;
    $mtd:"on_edge_removed"(&mut self, &GraphEdgeRef[V, E] edge) -> void;
    $mtd:"on_weight_changed"(&mut self, &GraphEdgeRef[V, E] edge, f64 old_weight) -> void;
}
```

`nbunch` is the NetworkX term for "a node, or an iterable of nodes"; Vetra has no overloaded single-or-iterable parameter, so every `nbunch` parameter takes `&$list[V]` and a one-node bunch is spelled `&[v]`.

## 6.2 Live attribute views (`NodeView`, `EdgeView`, `DegreeView`, `AdjView`)

All four are `O(1)` to create, borrow the parent through `$borrow_checker` (see Section 13.3 invariant 4), never copy buffers and iterate in the container's insertion order.

| View | Produced by | Operations | Notes |
| :--- | :--- | :--- | :--- |
| `NodeView[V, E]` | `nodes()` | `len`, `contains`, `iter`, `get_attrs(&V) -> Option[&$dict[str, Any]]`, `data(str key, Any default) -> $iter[(V, Any)]`, set algebra (`union`, `intersection`, `difference`, `symmetric_difference`) returning `$set[V]` | `nodes()[v]` raises `ERR_GRAPH_STORE_NODE_ABSENT` as `NodeNotFound` |
| `EdgeView[V, E]` | `edges()` | `len`, `contains(&V, &V)`, `iter`, `data(str key, Any default)`, `nbunch(&$list[V])` (edges incident to a bunch), `keys()` (multigraphs: yields `(u, v, key)`) | undirected edges are yielded once, with `u` the earlier-inserted endpoint |
| `DegreeView[V]` | `degree_view(weight)` | `get(&V) -> Result[f64, NodeNotFound]`, `iter -> (V, f64)`, `max`, `min`, `histogram() -> $list[u64]` | a self-loop counts twice in undirected degree (NetworkX/igraph convention); `weight` sums that attribute |
| `AdjView[V, E]` | `adjacency()`, `adj(&V)` | `neighbors`, `get(&V) -> Option[&E]`, `len` | structurally read-only; to mutate use `GraphWrite` on the parent |

## 6.3 Per-container notes

| Container | Extra semantics beyond `GraphRead`/`GraphWrite` |
| :--- | :--- |
| `Graph` | Parallel `add_edge(u, v, w)` on an existing pair **overwrites** the weight (NetworkX), returns the same `edge_id`. A self-loop is stored once and counted twice in `degree`. |
| `DiGraph` | `add_edge` on an existing ordered pair overwrites; `(u, v)` and `(v, u)` are distinct. `reverse(copy <- true)` returns a new graph; `reverse_view()` is `O(1)`. |
| `MultiGraph` / `MultiDiGraph` | Edge identity is `(u, v, key)`. `add_edge_keyed` with an existing key **replaces** the attribute; `add_edge` auto-allocates key = smallest unused non-negative integer for that pair (NetworkX rule), so `K` must be an integer type for the auto form (`ERR_GRAPH_STORE_KEY_TYPE_MISMATCH` otherwise). |
| `DAG` | Maintains a Pearce-Kelly online topological order `ord: $arr[u32]`; `topological_order` is `O(V)` from the maintained order. |
| `BipartiteGraph` | The two sides are disjoint by construction; `add_bipartite_edge(u, v)` auto-adds missing endpoints to the right side. |
| `HyperGraph` | Edge ids are stable across member edits; `remove_hyperedge` frees the id for reuse only after `compact()`. |
| `PropertyGraph` | Column dtypes are fixed at `define_*_column`; `set_*_attr` with the wrong dtype tag fails `ERR_GRAPH_STORE_ATTR_TYPE_MISMATCH`. |

## 6.4 Worked example: attribute views and set algebra

```vetra
$import: { $std::graph; }

$fn:"hub_report"() -> Result[$list[(str, f64)], GraphStoreError] {
    $var: Graph[str, f64] g <- Graph[str, f64]::new("flights");
    g.add_weighted_edges_from([("AMS", "JFK", 7.2), ("AMS", "LHR", 1.1), ("LHR", "JFK", 7.0), ("JFK", "JFK", 0.0)], "weight");
    g.set_node_attr(&"AMS", "country", "NL")?;

    # weighted degree via live view, no copy of the adjacency
    $var: DegreeView[str] dv <- g.degree_view(Some("weight"));
    $var: $list[(str, f64)] ranked <- $list[(str, f64)]::new();
    $for (node, d) in dv.iter() { ranked.push((node, d)); }
    ranked.sort_by(|a, b| b.1.total_cmp(&a.1));

    # NodeView set algebra
    $var: $set[str] hubs <- g.nodes().intersection(&$set[str]::from(["AMS", "JFK", "XXX"]));
    assert_eq(hubs.len(), 2u);
    assert_eq(g.number_of_selfloops(), 1u64);
    $ret Ok(ranked);
}
```

---

# 7. GRAPH OPERATORS, PRODUCTS, RELABELING, CONTRACTION & CONVERSIONS (`$std::graph::ops`, `$std::graph::convert`)

All operators are pure (inputs `&`), return a freshly owned graph in `$tier2_dram` and run `COMPUTE` on the calling lane; results above 2^22 edges chunk across `$worker_pool` lanes and are exposed through `*_async` twins returning `$handle[Result[T, GraphStoreError]]`.

## 7.1 Binary operators and products

| Function | Semantics (NetworkX / igraph / JGraphT / Boost equivalent) | Complexity | Failure |
| :--- | :--- | :--- | :--- |
| `union(&G, &H, str rename_g <- "", str rename_h <- "")` | node-disjoint required after renaming (`nx.union`, `Graph.union`) | `O(V+E)` | `ERR_GRAPH_STORE_NODE_SETS_NOT_DISJOINT` |
| `disjoint_union(&G, &H)` | relabel to integers `0..|G|+|H|` first (`nx.disjoint_union`, `Graph.disjoint_union`) | `O(V+E)` | - |
| `compose(&G, &H)` | node/edge union, attrs of `H` win (`nx.compose`) | `O(V+E)` | - |
| `compose_all(&$list[Graph])` | left fold of `compose` | `O(sum)` | empty list -> `ERR_GRAPH_STORE_EMPTY_ARGUMENT` |
| `intersection(&G, &H)` | edges present in both over the common node set (`nx.intersection`) | `O(min)` | - |
| `difference(&G, &H)` | edges of `G` not in `H`; same node set required (`nx.difference`) | `O(E)` | `ERR_GRAPH_STORE_NODE_SETS_DIFFER` |
| `symmetric_difference(&G, &H)` | edges in exactly one; same node set required | `O(E)` | `ERR_GRAPH_STORE_NODE_SETS_DIFFER` |
| `full_join(&G, &H)` | union plus all `G x H` edges (`nx.full_join`) | `O(V_G V_H)` | - |
| `cartesian_product(&G, &H)` | `(u,x)~(v,y)` iff `u=v & x~y` or `x=y & u~v` (`nx.cartesian_product`, `Graph.product`) | `O(V_G E_H + V_H E_G)` | - |
| `tensor_product` (a.k.a. categorical) | `(u,x)~(v,y)` iff `u~v & x~y` | `O(E_G E_H)` | - |
| `strong_product` | cartesian OR tensor edges | `O(...)` | - |
| `lexicographic_product` | `(u,x)~(v,y)` iff `u~v` or `u=v & x~y` | `O(E_G V_H^2 + V_G E_H)` | - |
| `rooted_product(&G, &H, &V root)` | copy of `H` hung at `root` of every node of `G` | `O(V_G V_H)` | `ERR_GRAPH_STORE_ROOT_NOT_FOUND` |
| `corona_product(&G, &H)` | one copy of `H` per node of `G`, node joined to every vertex of its copy | `O(V_G (V_H + E_H))` | - |
| `power(&G, u32 k)` | edge `u~v` iff `dist(u,v) <= k` (`nx.power`) | `O(V (V+E))` | `k = 0` -> `ERR_GRAPH_STORE_EMPTY_ARGUMENT` |
| `transitive_closure(&DiGraph, bool reflexive <- false)` | reachability closure (`nx.transitive_closure`) | `O(V (V+E))` via bitset BFS on `BitPackedAdjGraph` | - |
| `reverse(&DiGraph, bool copy <- true)` | edge reversal | `O(E)` | - |

Node labels of products are tuples `(V, V2)`, so the result type is `Graph[(V, V2), f64]`.

## 7.2 Relabeling, contraction, line graphs

```vetra
$fn:"relabel_nodes"[V, W, E](&Graph[V, E] g, Fn[W(&V)] mapping, bool copy <- true) -> Result[Graph[W, E], GraphStoreError];
$fn:"convert_node_labels_to_integers"[V, E](&Graph[V, E] g, u64 first_label <- 0u64, NodeOrder ordering <- NodeOrder::Default, bool label_attribute <- false) -> Graph[u64, E];
$fn:"contracted_nodes"[V, E](&Graph[V, E] g, &V u, &V v, bool self_loops <- true) -> Result[Graph[V, E], GraphStoreError];
$fn:"contracted_edge"[V, E](&Graph[V, E] g, &V u, &V v, bool self_loops <- true) -> Result[Graph[V, E], GraphStoreError];
$fn:"identified_nodes"[V, E](&Graph[V, E] g, &V u, &V v) -> Result[Graph[V, E], GraphStoreError];   # alias of contracted_nodes
$fn:"induced_subgraph"[V, E](&Graph[V, E] g, &$set[V] nodes) -> Graph[V, E];                          # materialized (igraph induced_subgraph)
$fn:"edge_boundary"[V, E](&Graph[V, E] g, &$set[V] s, Option[&$set[V]] t <- None) -> $iter[GraphEdgeRef[V, E]];
$fn:"node_boundary"[V, E](&Graph[V, E] g, &$set[V] s, Option[&$set[V]] t <- None) -> $set[V];
```

- `relabel_nodes` with `copy <- false` rewrites in place only for the `Graph`/`DiGraph` hash-adjacency stores; if the mapping is not injective (two old labels -> one new label) it **fails** with `ERR_GRAPH_STORE_RELABEL_COLLISION` instead of silently merging (NetworkX merges; use `contracted_nodes` for the merging semantics). Cyclic relabel chains (`a->b, b->a`) are resolved by the copy path only.
- `NodeOrder` is `$enum: NodeOrder : u8 { Default = 0, Sorted = 1, IncreasingDegree = 2, DecreasingDegree = 3 }`; `Sorted` requires `V: Orderable`.
- `contracted_nodes` merges `v` into `u`; edges of `v` are redirected, parallel edges collapse for simple graphs (weights summed under `merge_weight <- Sum` in the `GraphContractOptions` struct) and are kept for multigraphs. The `contraction` attribute stores the absorbed node's attribute dict.

## 7.3 Conversions (`$std::graph::convert`)

| Direction | Function | Notes |
| :--- | :--- | :--- |
| to dense | `to_matrix(&Graph, Option[&$list[V]] nodelist <- None, str weight <- "weight", f64 nonedge <- 0.0) -> Mat[f64]` | `nx.to_numpy_array`; `nodelist` fixes the row order, `nonedge` fills absent entries (`+inf` for shortest-path use) |
| from dense | `from_matrix(&Mat[f64] m, bool directed <- false, f64 nonedge <- 0.0) -> Graph[u64, f64]` | `nx.from_numpy_array`; rectangular -> `ERR_GRAPH_STORE_MATRIX_NOT_SQUARE` |
| to sparse | `to_sparse(&Graph, ...) -> SparseMat[f64]` (CSR) and `StaticCsrGraph::to_scipy_csgraph` | zero-copy when `V = u32` |
| from sparse | `from_sparse(&SparseMat[f64], bool directed <- false) -> StaticCsrGraph[u32, f64]` | `scipy.sparse.csgraph`/`nx.from_scipy_sparse_array` |
| dicts | `to_dict_of_dicts`, `from_dict_of_dicts`, `to_dict_of_lists`, `from_dict_of_lists`, `to_edgelist`, `from_edgelist` | NetworkX `convert` module |
| dataframes | `from_dataframe_edgelist(&DataFrame df, str source, str target, Option[$list[str]] edge_attrs <- None) -> PropertyGraph[str, Any]` / `to_dataframe_edgelist` | `nx.from_pandas_edgelist`; delegates to [`std-dataframe-library.md`](../db/std-dataframe-library.md) |
| igraph | `from_incidence`, `from_adjacency(&Mat, AdjMode mode)` with `$enum: AdjMode : u8 { Directed = 0, Undirected = 1, Max = 2, Min = 3, Upper = 4, Lower = 5, Plus = 6 }` | `Graph.Adjacency(matrix, mode=...)` |
| Boost/Guava | `Graph::from_edges`, `Graph::from_endpoint_pairs(&$list[EndpointPair[V]])` | `EndpointPair` is `$struct: EndpointPair[V] { V u; V v; bool ordered; }` |
| Arrow | `PropertyGraph::to_arrow_tables` (Section 2) and `from_arrow_tables` | zero-copy column adoption |

`SparseMat` and `Mat` are the containers from [`std-linalg-vectors-matrices-library.md`](../math/std-linalg-vectors-matrices-library.md). No conversion pickles anything: `nx.write_gpickle`/`read_gpickle` have no Vetra equivalent (N-A: arbitrary-code deserialization is forbidden, see `.vgr`).

## 7.4 Worked example: product, closure and relabel round trip

```vetra
$import: { $std::graph; $std::graph::ops; $std::graph::convert; }

$test: "graph_ops_grid_via_cartesian_product" {
    $var: Graph[u64, f64] path3 <- Graph[u64, f64]::from_edges([(0u64, 1u64, 1.0), (1u64, 2u64, 1.0)]);
    $var: Graph[(u64, u64), f64] grid <- cartesian_product(&path3, &path3);
    assert_eq(grid.number_of_nodes(), 9u64);
    assert_eq(grid.number_of_edges(), 12u64);                 # 2 * 3 * 2

    $var: Graph[u64, f64] ints <- convert_node_labels_to_integers(&grid, 0u64, NodeOrder::Sorted, true);
    $var: Mat[f64] a <- to_matrix(&ints, None, "weight", 0.0);
    assert_eq(a.rows(), 9u);
    assert_true(a.is_symmetric(0.0));

    $var: DiGraph[u64, f64] chain <- DiGraph[u64, f64]::new("chain");
    chain.add_edge(0u64, 1u64, 1.0); chain.add_edge(1u64, 2u64, 1.0);
    assert_true(transitive_closure(&chain, false).has_edge(&0u64, &2u64));
}
```

---

# 8. ADDITIONAL STORES, NODE ORDER, PROPERTY MAPS & EXTERNAL-LIBRARY MAPPING

## 8.1 Stable-index graph, edge-list store, property maps

```vetra
$enum: NodeOrder_Policy : u8 { InsertionOrder = 0, SortedByKey = 1, Unordered = 2 }   # Guava ElementOrder; default InsertionOrder (makes nx.OrderedGraph N-A)

$cls: "SlotGraph"[N, E] {                    # petgraph StableGraph: indices stay valid after removals
    $static $method: "new"() -> SlotGraph[N, E];
    $mtd:"add_node"(&mut self, N weight) -> u32;                                   # returns slot index; reuses freed slots LIFO
    $mtd:"remove_node"(&mut self, u32 slot) -> Result[N, GraphStoreError];         # ERR_GRAPH_STORE_SLOT_FREE if already free
    $mtd:"add_edge"(&mut self, u32 a, u32 b, E weight) -> Result[u32, GraphStoreError];
    $mtd:"node_weight"($self_ref, u32 slot) -> Option[&N];
    $mtd:"slot_count"($self_ref) -> u32;                                           # high-water mark, not live count
    $mtd:"compact"(&mut self) -> $dict[u32, u32];                                  # returns old->new remap; invalidates outstanding slots
}

$cls: "EdgeListStore"[V, E] {                # Boost edge_list / SNAP-style flat (u, v, w) array, 12 B/edge for u32+f32
    $static $method: "from_sorted"(&$arr[(u32, u32)] pairs, Option[&$arr[E]] w) -> Result[EdgeListStore[V, E], GraphStoreError];
    $mtd:"iter"($self_ref) -> $iter[(u32, u32, E)];
    $mtd:"to_csr"($self_ref, bool undirected <- true) -> StaticCsrGraph[V, E];     # O(E) counting sort
}

$cls: "PropertyMap"[K, T] {                  # Boost property_map: typed side table keyed by vertex/edge index
    $static $method: "new"(u64 capacity, T default_val) -> PropertyMap[K, T];
    $mtd:"get"($self_ref, K key) -> T;
    $mtd:"put"(&mut self, K key, T val) -> void;
    $mtd:"as_span"($self_ref) -> Span[T];                                          # contiguous, SIMD-friendly, 64B aligned
}

$struct: GraphContractOptions { str merge_weight <- "sum"; bool keep_contraction_attr <- true; }
```

`PropertyMap[u32, T]` over a `StaticCsrGraph` is a flat `$arr[T]` in `$tier0_cache`/`$tier2_dram`; algorithms in [`std-graphs-algorithms-library.md`](std-graphs-algorithms-library.md) take their working arrays (distance, color, parent, low-link) as `PropertyMap`s so callers can reuse buffers between runs (zero allocation in steady state).

## 8.2 Mapping of upstream containers

| Upstream | Vetra | Notes |
| :--- | :--- | :--- |
| networkx `Graph/DiGraph/MultiGraph/MultiDiGraph` | same names | 1:1 |
| networkx `OrderedGraph` family | N-A | every container iterates in insertion order |
| networkx `GraphMatrix`, `to_numpy_array` | `DenseAdjMatrixGraph`, `to_matrix` | |
| networkx `nx.freeze`, `is_frozen` | `GraphWrite::freeze`, `GraphRead::is_frozen` | |
| networkx `subgraph_view`, `reverse_view`, `restricted_view` | Section 4 | |
| igraph `Graph(n, edges, directed)` | `Graph::from_edges` (Section 7.3 `from_edgelist`) | vertex ids dense `u32` -> use `StaticCsrGraph[u32, E]` |
| igraph `VertexSeq` / `EdgeSeq` selectors | `NodeView` / `EdgeView` `.data()` and `PropertyGraph::filter_vertices_by_label` | no string-eval selector language |
| Boost `adjacency_list<vecS,vecS>` | `PackedMemoryGraph` or `StaticCsrGraph` | |
| Boost `adjacency_matrix` | `DenseAdjMatrixGraph` / `BitPackedAdjGraph` | |
| Boost `compressed_sparse_row_graph` | `StaticCsrGraph` | |
| Boost `edge_list`, `filtered_graph`, `reverse_graph`, `labeled_graph` | `EdgeListStore`, `SubgraphView`/`RestrictedView`, `ReversedDiGraphView`, `Graph[Label, E]` | |
| Boost `subgraph<>` (hierarchical) | N-A | use nested `SubgraphView`s |
| petgraph `Graph`, `StableGraph`, `GraphMap`, `MatrixGraph`, `Csr` | `DiGraph`, `SlotGraph`, `Graph[V,E]` (hashable V), `DenseAdjMatrixGraph`, `StaticCsrGraph` | |
| petgraph visit traits (`IntoNeighbors`, `Visitable`) | `GraphRead` + `PropertyMap` | |
| JGraphT `Graph`, builders, `AsUnmodifiableGraph`, `AsUndirectedGraph`, `AsWeightedGraph`, `AsSubgraph`, `EdgeReversedGraph` | `Graph`, `from_edges`, `freeze`/`copy(as_view)`, `UndirectedView`, weights via `PropertyMap`, `SubgraphView`, `ReversedDiGraphView` | |
| JGraphT `ListenableGraph` | `GraphObserver` | observers run on the mutating lane before the call returns |
| JGraphT `Specifics` strategy | `StoreBackingKind` | |
| Guava `Graph`, `ValueGraph`, `Network` | `Graph[V, ()]`, `Graph[V, E]`, `MultiGraph` | `Network` edges are first-class objects: `GraphEdgeRef.edge_id` |
| Guava `ElementOrder`, `EndpointPair` | `NodeOrder_Policy`, `EndpointPair` | |
| Guava `Graphs.transitiveClosure/reachableNodes/inducedSubgraph/transpose/copyOf` | `transitive_closure`, algorithms doc `descendants`, `induced_subgraph`, `reverse`, `copy` | |

---

# 9. EXECUTION MODEL, ERRORS (`GraphStoreError`, `E8160..E8179`) & LEGACY CODE MAP

## 9.1 Execution classes

| API group | Class | Rationale |
| :--- | :--- | :--- |
| Container mutation/query (`add_edge`, `neighbors`, views) | in-lane `COMPUTE`, no scheduling point | pure memory operations on an exclusive/shared borrow |
| `freeze_to_csr`, `compact_to_static_csr`, `CsrBuilder::build_sorted_dedup`, operators of Section 7 above 2^22 edges | `ASYNC` via `*_async` twins -> `$handle[Result[T, GraphStoreError]]`, completes through `$intr_cycle`; the plain form is the `$await`-ed convenience twin | long loops yield to `$tc` every 64K edges |
| `GraphIo::*read*`, `*write*`, `mmap_read_vgr`, `to_json`/`from_json` | `ASYNC` (file/DMA completion through `$intr`; `mmap` first-touch faults handled by the `$vmem` pager) | no blocking syscalls on the lane |
| `.vgr` header CRC32C verification | part of the mount, not a SYNC-GATE | |
| Strict durability (`write_vgr(..., durable <- true)`) | **SYNC-GATE** only for the final `fdatasync`-class durability fence; everything before it is async | one of the permitted minimal gates |

The signatures printed in Sections 2-5 are the `$await`-ed twins; the async twins add a `_async` suffix and wrap the return type in `$handle[...]`. This keeps the tables short without hiding the class.

## 9.2 `GraphStoreError`

```vetra
@error_band("E8160..E8179")
$enum: GraphStoreError : u16 {
    ERR_GRAPH_STORE_FROZEN_MUTATION        = 8160,   # write to a frozen graph / mmap-readonly store
    ERR_GRAPH_STORE_NODE_ABSENT_IN_BUNCH   = 8161,   # nbunch contains a node not in the graph (strict mode)
    ERR_GRAPH_STORE_KEY_TYPE_MISMATCH      = 8162,   # auto-keyed add_edge on a non-integer key type
    ERR_GRAPH_STORE_ATTR_TYPE_MISMATCH     = 8163,   # PropertyGraph column dtype mismatch
    ERR_GRAPH_STORE_RELABEL_COLLISION      = 8164,   # non-injective relabel_nodes
    ERR_GRAPH_STORE_NODE_SETS_NOT_DISJOINT = 8165,   # union() on overlapping node sets
    ERR_GRAPH_STORE_NODE_SETS_DIFFER       = 8166,   # difference/symmetric_difference on different node sets
    ERR_GRAPH_STORE_ROOT_NOT_FOUND         = 8167,
    ERR_GRAPH_STORE_EMPTY_ARGUMENT         = 8168,   # compose_all([]), power(g, 0)
    ERR_GRAPH_STORE_MATRIX_NOT_SQUARE      = 8169,
    ERR_GRAPH_STORE_SLOT_FREE              = 8170,   # SlotGraph slot already free / out of range
    ERR_GRAPH_STORE_INDEX_WIDTH_OVERFLOW   = 8171,   # u32 col_idx cannot address > 2^32-1 vertices; use the u64 store variant
    ERR_GRAPH_STORE_UNSORTED_INPUT         = 8172,   # EdgeListStore::from_sorted on unsorted pairs
    ERR_GRAPH_STORE_FORMAT_VERSION         = 8173,   # unknown major .vgr version
    ERR_GRAPH_STORE_TIER_UNAVAILABLE       = 8174,   # requested $vmem tier not provisioned (e.g. $tier3_cxl absent)
    ERR_GRAPH_STORE_PMA_DENSITY            = 8175,   # PMA rebalancer cannot satisfy density bounds under quota
    ERR_GRAPH_STORE_VERTEX_ABSENT          = 8176,   # dense index out of range in a Csr/PMA store
    ERR_GRAPH_STORE_OBSERVER_PANIC         = 8177    # GraphObserver callback failed; mutation is rolled back
}
```

> **Convention (`ERR-RANGE`)**: `GraphStoreError` carries `@error_band("E8160..E8179")` inside the `E8100`-`E8199` graph block of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8; members 8178-8179 are free. Container errors that already have a legacy code keep it: `NodeNotFound` (`E8105`), `EdgeNotFound` (`E8106`), `CycleDetectedError` (`E8108`), `GraphFormatParseError` (`E8115`), `TreeSerializationError` (`E8116`), `GraphError` (`E8101`) from [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md) Section 13.6; algorithm errors (`NetworkXNoPath`, `NegativeCycleError`, ...) are returned by the algorithms package and `GraphAlgoError` (`E8130..E8159`). Registry row for §8.12 pending (post-pass).

## 9.3 Legacy code to API map

| Legacy struct (code) | Raised by in this document |
| :--- | :--- |
| `GraphError` (`E8101`) | generic container invariant violation |
| `NodeNotFound` (`E8105`) | any node lookup on a missing key; `NodeView[v]`; `degree`, `neighbors` |
| `EdgeNotFound` (`E8106`) | `remove_edge`, `remove_edge_keyed`, `erase_edge_pma`, `hyperedge_members` |
| `CycleDetectedError` (`E8108`) | `DAG::add_edge_checked`, `add_edges_batch` |
| `MerkleProofVerificationError` (`E8113`) | `export_merkle_proof_cbor` / `.vgr` Merkle root (Section 5) |
| `GraphFormatParseError` (`E8115`) | every `GraphIo` reader/writer; carries `format_name`, `line_num` |
| `TreeSerializationError` (`E8116`) | every `TreeIo` function |

---

# 10. VETRA `$vmem` TIER OPTIMIZATION MATRIX FOR GRAPHS & TREES

| Workload / Structure | Target `$vmem` Tier | Mechanism & Complexity Benefit |
| :--- | :--- | :--- |
| **Frontier Bitsets, Small B-Tree Roots, Fenwick BIT Roots, `DisjointSetForest` top ranks** | **`$tier0_cache`** | 64B cache-line aligned arrays eliminate DRAM latency during BFS frontiers and Dijkstra/A* inner loops |
| **Hot `StaticCsrGraph` / `DirectedCsrGraph` / `BPlusTree` / `PropertyGraph` index** | **`$tier2_dram`** (2MB HugePages) | Eliminates 4KB OS TLB thrashing on random vertex `row_offsets[u]` probes ($O(1)$ TLB hit) |
| **Billion-Edge Web/Social Graphs & Compressed Sparse Columns** | **`$tier3_cxl`** | Disaggregated CXL expansion keeps high-fanout graph topologies addressable without OOM |
| **Cold Historical Edge Attributes & Temporal Graph Snapshots** | **`$tier4_zram`** | Transparent LZ4 compression shrinks idle property columns by ~2–4x |
| **Zero-Copy `.vgr` Mmap & Parquet Property Stores** | **`$tier5_storage`** | Direct page-cache / NVMe DMA slice mount with **$O(1)$** startup load |

---

# 11. FORMAL STATE MACHINE (`$stmac`): GRAPH STORE LIFECYCLE (`graph_storage_lifecycle_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_graph_empty         { $id: 0; u64 allocated_bytes; }
$struct: $state_graph_building      { $id: 1; u64 dynamic_nodes; u64 dynamic_edges; }
$struct: $state_graph_csr_frozen    { $id: 2; u64 vertex_count; u64 edge_count; bool sorted_csr; }
$struct: $state_graph_mutating_pma  { $id: 3; f32 fill_density; u64 rebalances; }
$struct: $state_graph_mmap_readonly { $id: 4; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_graph_corrupted     { $id: 5; str error_code; str detail; }

$stmac: ($name <- "graph_storage_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_graph_empty;

    $transition: ($from <- &$state_graph_empty,        $to <- &$state_graph_building,      $guard <- (first_node_or_edge_added == true)) { $current_state <- &$state_graph_building; }
    $transition: ($from <- &$state_graph_building,     $to <- &$state_graph_csr_frozen,    $guard <- (freeze_to_csr_called == true))     { $current_state <- &$state_graph_csr_frozen; }
    $transition: ($from <- &$state_graph_building,     $to <- &$state_graph_mutating_pma,  $guard <- (pma_streaming_enabled == true))    { $current_state <- &$state_graph_mutating_pma; }
    $transition: ($from <- &$state_graph_mutating_pma, $to <- &$state_graph_csr_frozen,    $guard <- (compact_requested == true))        { $current_state <- &$state_graph_csr_frozen; }
    $transition: ($from <- &$state_graph_empty,        $to <- &$state_graph_mmap_readonly, $guard <- (mmap_vgr_opened == true))          { $current_state <- &$state_graph_mmap_readonly; }
    $transition: ($from <- &$state_graph_mmap_readonly,$to <- &$state_graph_corrupted,     $guard <- (crc_mismatch_detected == true))    { $current_state <- &$state_graph_corrupted; }
}
```

---

# 12. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE

```vetra
$export: {
    $enum:   { GraphDirectionality, MultiEdgePolicy, SelfLoopPolicy, StoreBackingKind, JsonGraphSchema, Graph6Variant, NodeOrder, NodeOrder_Policy, AdjMode, GraphStoreError },
    $struct: { GraphEdgeRef, GraphProperties, VgrFileHeader, EndpointPair, GraphContractOptions, $state_graph_empty, $state_graph_building, $state_graph_csr_frozen, $state_graph_mutating_pma, $state_graph_mmap_readonly, $state_graph_corrupted },
    $obj:    { Graph, DiGraph, MultiGraph, MultiDiGraph, DAG, BipartiteGraph, HyperGraph, PropertyGraph, StaticCsrGraph, DirectedCsrGraph, PackedMemoryGraph, DenseAdjMatrixGraph, BitPackedAdjGraph, CsrBuilder, SubgraphView, EdgeSubgraphView, ReversedDiGraphView, UndirectedView, RestrictedView, EgoGraphView, GraphIo, TreeIo, GraphIoExt, SlotGraph, EdgeListStore, PropertyMap, NodeView, EdgeView, DegreeView, AdjView },
    $trait:  { GraphRead, GraphWrite, GraphObserver },
    $fn:     { subgraph_view, edge_subgraph_view, restricted_view, ego_graph, line_graph, complement, quotient_graph, condensation_dag,
               union, disjoint_union, compose, compose_all, intersection, difference, symmetric_difference, full_join,
               cartesian_product, tensor_product, strong_product, lexicographic_product, rooted_product, corona_product, power,
               transitive_closure, reverse, relabel_nodes, convert_node_labels_to_integers, contracted_nodes, contracted_edge,
               identified_nodes, induced_subgraph, edge_boundary, node_boundary,
               to_matrix, from_matrix, to_sparse, from_sparse, to_dict_of_dicts, from_dict_of_dicts, to_dict_of_lists,
               from_dict_of_lists, to_edgelist, from_edgelist, from_dataframe_edgelist, to_dataframe_edgelist },
    $stmac:  { graph_storage_lifecycle_fsm }
};
```

```vetra
at $env:$path::$default <- "std.graph" get { "DiGraph", "StaticCsrGraph", "GraphIo", "condensation_dag" }

$fn:"build_freeze_and_persist_graph"() -> Result[u64, GraphFormatParseError] {
    $var: DiGraph[str, f64] net <- DiGraph[str, f64]::new("service_mesh");
    net.add_edge("gateway", "auth", 1.2);
    net.add_edge("auth", "ledger", 0.8);
    net.add_edge("gateway", "ledger", 2.5);

    # Collapse cycles to condensation DAG & freeze to cache-optimal CSR binary .vgr store
    $var: StaticCsrGraph[str, f64] csr <- net.freeze_to_csr();
    $var: u64 bytes_written <- GraphIo::write_vgr(&csr, "./service_mesh.vgr")?;
    $ret Ok(bytes_written);
}
```

---

# 13. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 13.1 Cross-Language Parity Map

| Capability | C / C++ (Boost Graph / LEMON / igraph) | Python (NetworkX / graph-tool / Bio.Phylo) | Rust (`petgraph` / `graph_builder`) | Java (JGraphT / Guava `Graph`) | Vetra `$std::graph` / `store` / `io` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Mutable graphs & multigraphs | `adjacency_list`, `ListDigraph` | `nx.Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph` | `UnGraph`, `DiGraph`, `GraphMap` | `SimpleGraph`, `DirectedMultigraph` | `Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph`, `DAG`, `BipartiteGraph`, `HyperGraph` |
| High-speed CSR / PMA | `compressed_sparse_row_graph` | `scipy.sparse.csgraph`, `graph-tool` | `Csr` (`petgraph`), `graph_builder` | `CSRGraph` | `StaticCsrGraph`, `DirectedCsrGraph`, `PackedMemoryGraph`, `BitPackedAdjGraph` |
| Lazy zero-copy views | `filtered_graph`, `reverse_graph` | `nx.subgraph`, `reverse`, `ego_graph` | `Reversed`, `EdgeFiltered` | `AsSubgraph`, `EdgeReversedGraph` | `SubgraphView`, `EdgeSubgraphView`, `ReversedDiGraphView`, `EgoGraphView` |
| Graph interchange I/O | `read_graphviz`, `read_graphml` | `read_graphml`, `read_gexf`, `read_gml`, `read_edgelist` | `dot`, `graphml` crates | `GraphMLExporter`, `DOTImporter` | `GraphIo` (`.vgr`, Parquet, GraphML, GEXF, GML, DOT, Pajek, MTX, DIMACS, JSON) |
| Phylogenetic / tree I/O | custom | `Bio.Phylo` Newick / NEXUS / PhyloXML | `newick` | `Forester` | `TreeIo` (Newick, NHX, NEXUS, PhyloXML, S-Expr, Merkle CBOR) |
| Operators & products | igraph `union`, `product` | `nx.union`, `compose`, `cartesian_product`, `power` | `petgraph::algo` (partial) | JGraphT `GraphUnion` | Section 7 (`union`..`power`, `transitive_closure`) |
| Attribute views | igraph `VertexSeq` | `G.nodes(data=True)`, `G.degree(weight=)` | `node_weight` | `Graph.nodes()` | `NodeView`, `EdgeView`, `DegreeView`, `AdjView` (Section 6.2) |
| Graph observers | Boost visitors | n/a | n/a | JGraphT `ListenableGraph` | `GraphObserver` |
| Compact text formats | nauty `geng` | `read_graph6`, `read_sparse6` | n/a | JGraphT `Graph6Sparse6Importer` | `GraphIoExt::read_graph6` (Section 5.3) |

## 13.2 Container & I/O Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `Graph` / `DiGraph` | `O(1)` avg `add_node`/`add_edge`; `O(deg(v))` `remove_node` | Owns adjacency hash tables in `$tier2_dram` | Concurrent `&self` reads safe; `&mut self` exclusive | `NodeNotFound`, `EdgeNotFound` |
| `DAG::add_edge_checked` | `O(1)` avg, `O(V + E)` worst (Pearce–Kelly) | Owns `DiGraph` + topological order | Exclusive `&mut self` | `CycleDetectedError` |
| `StaticCsrGraph::neighbors_slice` | `O(1)` slice borrow | Returns zero-copy `Span[u32]` into `$tier2_dram`/`$tier3_cxl` | Concurrent reads safe (`&self`) | — |
| `PackedMemoryGraph::insert_edge_pma` | `O(log² E)` amortized | Gapped sorted `$vmem` slabs (~1.4× CSR) | Exclusive `&mut self` | `GraphError` |
| `BitPackedAdjGraph::common_neighbors_popcnt` | `O(V / 64)` (`POPCNT`) | `V² / 8` bytes aligned to 64B cache lines | Concurrent reads safe | — |
| `GraphIo::mmap_read_vgr` | `O(1)` mount (`mmap`) + CRC32C header check | Read-only `$tier5_storage` `$vmem` map | Concurrent reads safe across processes | `GraphFormatParseError` |
| `TreeIo::parse_newick` | `O(N)` linear stack parser | Owns `RoseTree[str]` | Pure; thread-safe | `TreeSerializationError` |

## 13.3 Edge Cases & Security Invariants

1. **XXE & entity-expansion lockout**: `GraphIo::read_graphml`, `read_gexf`, and `TreeIo::parse_phyloxml` disable external DTDs and entity expansion (`$std::$file::markup`), rejecting XML bombs with `GraphFormatParseError` / `TreeSerializationError`.
2. **Corrupt `.vgr` header (`CRC32C`)**: `GraphIo::mmap_read_vgr` verifies `VgrFileHeader::header_crc32c` and bounds-checks `row_ptr_offset`, `col_idx_offset`, and `weight_offset` against file length before mapping, transitioning `graph_storage_lifecycle_fsm` to `$state_graph_corrupted` on mismatch.
3. **Self-loops in `DAG` and `BipartiteGraph`**: `DAG::add_edge_checked(u, u, w)` always fails with `CycleDetectedError`; `BipartiteGraph` enforces disjoint left/right vertex sets.
4. **View lifetime safety**: `SubgraphView`, `ReversedDiGraphView`, and `Span[u32]` from `neighbors_slice` borrow the underlying graph via `$borrow_checker`—mutating the parent graph while a view is live is rejected at compile time.
5. **Duplicate edges in `CsrBuilder::build_sorted_dedup`**: sorts neighbor lists per vertex and deduplicates parallel `(u, v)` edges deterministically.
6. **Self-loop degree**: an undirected self-loop contributes `2` to `degree`; in `StaticCsrGraph` built with `undirected <- true` a self-loop `(v, v)` is stored **once** (not mirrored) so `col_indices` length is `2E - L` for `L` loops.
7. **Weights and NaN**: containers accept a NaN weight (attribute semantics) but `CsrBuilder::build_sorted_dedup` rejects it with `ERR_GRAPH_STORE_ATTR_TYPE_MISMATCH` because NaN breaks the dedup tie-break; `+inf` is a legal "non-edge" sentinel only in `DenseAdjMatrixGraph`.
8. **Index width**: `StaticCsrGraph[V, E]` uses `u32` column ids and `u64` `row_offsets`. A graph with more than `2^32 - 1` vertices must use the `u64` store variant selected by `CsrBuilder::new(est_v, ..)` with `est_v > 4294967295`, otherwise `ERR_GRAPH_STORE_INDEX_WIDTH_OVERFLOW`.
9. **Observers and views**: a `GraphObserver` callback that mutates the graph it observes is rejected at compile time (the `&mut self` borrow is already held); a failing callback rolls back the mutation (`ERR_GRAPH_STORE_OBSERVER_PANIC`).
10. **Determinism**: iteration order is insertion order for hash-adjacency containers and ascending vertex id for CSR/PMA, so `GraphIo` writers and `to_text_forest` are byte-deterministic for identical build sequences.

## 13.4 Worked Example — `DAG` Cycle Guard + `PackedMemoryGraph` + `.vgr` Mmap + `TreeIo`

```vetra
$import: { $std::graph; $std::graph::store; $std::graph::io; $std::tree::io; }

$fn: dag_pma_and_tree_io_demo() -> Result[void, GraphError] {
    # 1. Cycle-enforced DAG
    $var: DAG[str, f64] dag <- DAG[str, f64]::new();
    dag.add_edge_checked("a", "b", 1.0)?;
    $match: dag.add_edge_checked("b", "a", 1.0) {
        Err(_cyc) => { /? CycleDetectedError caught deterministically ?/ },
        Ok(_)     => $fail("back-edge in DAG must fail"),
    }

    # 2. Streaming PMA -> StaticCsrGraph -> .vgr mmap
    $var: PackedMemoryGraph[u32, f64] pma <- PackedMemoryGraph[u32, f64]::with_vertex_count(4u64);
    pma.insert_edge_pma(0u32, 1u32, 2.5)?;
    $var: StaticCsrGraph[u32, f64] csr <- pma.compact_to_static_csr();
    GraphIo::write_vgr(&csr, "./tmp_pma.vgr")?;
    $var: StaticCsrGraph[u32, f64] mapped <- GraphIo::mmap_read_vgr("./tmp_pma.vgr")?;
    assert_eq(mapped.degree_u32(0u32), 1u32);

    # 3. Newick phylogenetic tree round-trip
    $var: RoseTree[str] phylo <- TreeIo::parse_newick("(A:0.1,B:0.2)Root;")?;
    assert_true(TreeIo::to_newick(&phylo, true, false).len() > 0u);
    $ret Ok(());
}
```

## 13.5 Performance, Platform & Test Guidance

- **2MB HugePages & `$tier0_cache`**: `StaticCsrGraph` and `DirectedCsrGraph` allocate `row_offsets` and `col_indices` on 2MB HugePages in `$tier2_dram` to avoid 4KB TLB misses on large random-access graph traversals.
- **Testing & Benchmarks**:
  - **Format round-trips**: test `GraphIo` write→read round-trips for `.vgr`, GraphML, GEXF, GML, DOT, Pajek, and JSON schemas, plus fuzzing malformed headers for `GraphFormatParseError`.
  - **PMA vs CSR equivalence**: insert/erase random edges in `PackedMemoryGraph`, compact to `StaticCsrGraph`, and assert identical sorted adjacency lists.
  - **Benchmarks**: measure `mmap_read_vgr` startup latency (`us`), `CsrBuilder::build_sorted_dedup` throughput (`M edges/s`), and `BitPackedAdjGraph::common_neighbors_popcnt` speed.
- **Property tests**: `relabel_nodes` with an injective map preserves `number_of_edges` and the degree multiset; `to_matrix(from_matrix(m)) == m` for symmetric `m`; `union(G, H)` has `|V_G| + |V_H|` nodes for disjoint inputs; `write_graph6(read_graph6(s)) == s` for canonical `s`.

```vetra
$test: "graph_freeze_rejects_mutation" {
    $var: Graph[str, f64] g <- Graph[str, f64]::new("t");
    g.add_edge("a", "b", 1.0);
    g.freeze();
    assert_true(g.is_frozen());
    $match: g.try_add_edge("b", "c", 1.0) {
        Err(e) => assert_eq(e, GraphStoreError::ERR_GRAPH_STORE_FROZEN_MUTATION),
        Ok(_)  => $fail("write to frozen graph must fail"),
    }
}

$bench: "csr_build_dedup_10m_edges"(iterations: 5, warmup: 1) {
    $var: CsrBuilder b <- CsrBuilder::new(1_000_000u64, 10_000_000u64);
    $for i in 0u32..10_000_000u32 { b.push_raw_edge(i % 1_000_000u32, (i * 2654435761u32) % 1_000_000u32, 1.0); }
    black_box(b.build_sorted_dedup(true));
}
```

> **PENDING CONVENTION (R2-E3-01)**: `try_add_edge` (fallible twin returning `Result[u64, GraphStoreError]`) is introduced here; the base `add_edge` of Section 2 returns a bare `u64` and is the infallible form (it aborts on a frozen graph). Proposed convention: every mutator has a `try_` twin.

### 13.5.1 Not provided (parity table)

| Upstream | Reason |
| :--- | :--- |
| `nx.write_gpickle` / `read_gpickle`, igraph `Graph.Read_Pickle`, Java `ObjectOutputStream` graph dumps | arbitrary-code deserialization is forbidden; use `.vgr` |
| `nx.OrderedGraph` | all containers are insertion-ordered |
| Boost hierarchical `subgraph<>` | use nested `SubgraphView` |
| NetworkX `nx.drawing.*` (matplotlib/pyvis layout and drawing) | rendering is out of this package; layouts live in the algorithms package and drawing in [`std-flowchart-library.md`](../graphics-flow/std-flowchart-library.md)/[`$std::graphics`](../graphics-flow/std-graphics-library.md) |
| NetworkX shapefile I/O, `nx.to_latex` | GIS/LaTeX-specific; out of scope (text output via `to_text_forest`) |
| Python `__getitem__` dict-of-dict protocol | replaced by typed `get_edge_data`, `AdjView` |

- **Cross-links**: [`std-trees-containers-library.md`](std-trees-containers-library.md), [`std-graphs-algorithms-library.md`](std-graphs-algorithms-library.md), [`database-engine.md`](../../engines/database-engine.md), [`std-model-format-and-serialization-library.md`](../ml-dl/std-model-format-and-serialization-library.md) (`save_graph`/`mmap_graph` bridge).

