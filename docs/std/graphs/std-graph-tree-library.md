# STANDARD GRAPHS, TREES, PROPERTY STORES & SERIALIZATION FORMATS PACKAGE ($std::graph / pkg: std-graph-tree)

- **NOTE**: This specification defines **`std-graph-tree`** (`$std::graph` / `$std::tree` / `$std::graph::io` / `$std::tree::io`, plus `$default` aliases **`$std::networkx`**, **`$std::igraph`**, and **`$std::graphs`**) — Vetra's compiler-embedded **`$default`** standard library package providing exhaustive graph and tree containers, zero-copy views, and all canonical graph/tree store & interchange formats.
- **NOTE**: Package Members:
  1. **Member #1 (`std-graph-tree-library.md` — this doc)**: Graph/Property-Graph/Dynamic-CSR containers, Zero-Copy Graph Views, Graph & Tree Store/Wire/File Formats (`.vgr`, Arrow/Parquet Graph, Matrix Market `.mtx`, DIMACS, LGF, EdgeList/AdjList, GraphML, GEXF, GML, DOT, Pajek NET, LEDA, Node-Link/Cytoscape/Tree JSON, Newick/NHX, NEXUS, PhyloXML, Merkle Proof CBOR), `$vmem` Tier Topology, and `graph_storage_lifecycle_fsm`.
  2. **Member #2 ([`std-trees-containers-library.md`](std-trees-containers-library.md))**: Exhaustive Tree Containers & Algorithms (`AVL`, `RedBlack`, `Splay`, `Treap`, `ImplicitTreap`, `Scapegoat`, `AA`, `OrderStatistic`, `BTree`, `BPlusTree`, `BStarTree`, `VanEmdeBoas`, `XFastTrie`, `YFastTrie`, `WaveletTree`/`Matrix`, `PrefixTrie`, `CompressedRadixTree`, `TernarySearchTree`, `BurstTrie`, Ukkonen `SuffixTree`, `SA-IS` `SuffixArrayLcpTree`, `DAry`/`Binomial`/`Fibonacci`/`Pairing`/`Leftist`/`Skew`/`MinMax`/`Radix` heaps, `SegmentTree`/`Beats`/`PersistentSegmentTree`, `FenwickTree1D/2D`, `LinkCutTree`, `EulerTourTree`, `HLD`, `CentroidDecomposition`, `SparseTableRmq`, `CartesianTree`, `KDTree`, `BallTree`, `VPTree`, `CoverTree`, `QuadTree`, `Octree`, `RStarTree`, `BspTree`, `BvhTree`, `IntervalTree`, `FractionalCascadingRangeTree2D`, `MerkleTree`, `SparseMerkleTree`, `VerkleTree`, `MerklePatriciaTrie`, `RopeTree`, `FingerTree`, `RoseTree`, `DisjointSetForest`, `RollbackDisjointSet`, plus all classical tree algorithms).
  3. **Member #3 ([`std-graphs-algorithms-library.md`](std-graphs-algorithms-library.md))**: Exhaustive Graph Algorithms & Generators (BFS/DFS/Bidirectional/IDDFS/Beam/LexBFS, Dijkstra/A*/0-1/Dial/Bellman-Ford/SPFA/Floyd-Warshall/Johnson/Yen/Eppstein/Contraction Hierarchies/ALT, Kruskal/Prim/Boruvka/Chu-Liu Edmonds Directed MST, Kahn/All-Topo/SimpleCycles/CycleBasis/TransitiveReduction, Tarjan/Kosaraju SCC/Articulation/Bridges/BlockCut/SPQR/KCore/KTruss/StoerWagner/KargerStein/GomoryHu/LengauerTarjan Dominators/Treewidth, EdmondsKarp/Dinic/HLPP PushRelabel/BoykovKolmogorov/MCMF/NetworkSimplex/HopcroftKarp/Edmonds Blossom/Hungarian/JonkerVolgenant/GaleShapley, PageRank/PPR/HITS/Brandes/Closeness/Harmonic/Eigenvector/Katz/Wiener, Louvain/Leiden/GirvanNewman/LPA/Infomap/MCL, DSATUR Coloring/BoyerMyrvold Planarity/VF2/Bliss/WL-Hash/GED/BronKerbosch/HeldKarp/Christofides/Hierholzer/ChinesePostman/LinkPrediction, and Synthetic Graph/Tree Generators).
- **NOTE**: Non-duplicating delegation: Dense/sparse linear-algebraic `scipy.sparse.csgraph` matrices live in [`$std::linalg::csgraph`](../math/std-linalg-vectors-matrices-library.md); kernel-level CSR `$vmem` HugePage paging lives in `CsrGraphEngine` ([`database-engine.md`](../../engines/database-engine.md)); XML/JSON/Parquet low-level codecs delegate to [`$std::$file::markup`](../file/std-file-xml-html-library.md), [`$std::$file::json`](../file/std-file-json-jsonl-library.md), and [`$std::$file::columnar`](../file/std-file-parquet-arrow-library.md); unified `$std::model` save/load/transfer for `.vgr`/`.vtr` bridges [`std-model-format-and-serialization-library.md`](../ml-dl/std-model-format-and-serialization-library.md); and graph/tree exceptions `E8101..E8116` live in [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is strictly forbidden in runtime scopes.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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
    $mtd:"get_edge_data"($self_ref, &V u, &V v, &K key) -> Option<&E>;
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

## 1. Format Matrix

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

## 2. Reader & Writer Signatures (`$std::graph::io` & `$std::tree::io`)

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

---

# 6. VETRA `$vmem` TIER OPTIMIZATION MATRIX FOR GRAPHS & TREES

| Workload / Structure | Target `$vmem` Tier | Mechanism & Complexity Benefit |
| :--- | :--- | :--- |
| **Frontier Bitsets, Small B-Tree Roots, Fenwick BIT Roots, `DisjointSetForest` top ranks** | **`$tier0_cache`** | 64B cache-line aligned arrays eliminate DRAM latency during BFS frontiers and Dijkstra/A* inner loops |
| **Hot `StaticCsrGraph` / `DirectedCsrGraph` / `BPlusTree` / `PropertyGraph` index** | **`$tier2_dram`** (2MB HugePages) | Eliminates 4KB OS TLB thrashing on random vertex `row_offsets[u]` probes ($O(1)$ TLB hit) |
| **Billion-Edge Web/Social Graphs & Compressed Sparse Columns** | **`$tier3_cxl`** | Disaggregated CXL expansion keeps high-fanout graph topologies addressable without OOM |
| **Cold Historical Edge Attributes & Temporal Graph Snapshots** | **`$tier4_zram`** | Transparent LZ4 compression shrinks idle property columns by ~2–4x |
| **Zero-Copy `.vgr` Mmap & Parquet Property Stores** | **`$tier5_storage`** | Direct page-cache / NVMe DMA slice mount with **$O(1)$** startup load |

---

# 7. FORMAL STATE MACHINE (`$stmac`): GRAPH STORE LIFECYCLE (`graph_storage_lifecycle_fsm`)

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

# 8. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE

```vetra
$export: {
    $enum:   { GraphDirectionality, MultiEdgePolicy, SelfLoopPolicy, StoreBackingKind, JsonGraphSchema },
    $struct: { GraphEdgeRef, GraphProperties, VgrFileHeader, $state_graph_empty, $state_graph_building, $state_graph_csr_frozen, $state_graph_mutating_pma, $state_graph_mmap_readonly, $state_graph_corrupted },
    $obj:    { Graph, DiGraph, MultiGraph, MultiDiGraph, DAG, BipartiteGraph, HyperGraph, PropertyGraph, StaticCsrGraph, DirectedCsrGraph, PackedMemoryGraph, DenseAdjMatrixGraph, BitPackedAdjGraph, CsrBuilder, SubgraphView, EdgeSubgraphView, ReversedDiGraphView, UndirectedView, RestrictedView, EgoGraphView, GraphIo, TreeIo },
    $fn:     { subgraph_view, edge_subgraph_view, restricted_view, ego_graph, line_graph, complement, quotient_graph, condensation_dag },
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

# 9. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 9.1 Cross-Language Parity Map

| Capability | C / C++ (Boost Graph / LEMON / igraph) | Python (NetworkX / graph-tool / Bio.Phylo) | Rust (`petgraph` / `graph_builder`) | Java (JGraphT / Guava `Graph`) | Vetra `$std::graph` / `store` / `io` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Mutable graphs & multigraphs | `adjacency_list`, `ListDigraph` | `nx.Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph` | `UnGraph`, `DiGraph`, `GraphMap` | `SimpleGraph`, `DirectedMultigraph` | `Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph`, `DAG`, `BipartiteGraph`, `HyperGraph` |
| High-speed CSR / PMA | `compressed_sparse_row_graph` | `scipy.sparse.csgraph`, `graph-tool` | `Csr` (`petgraph`), `graph_builder` | `CSRGraph` | `StaticCsrGraph`, `DirectedCsrGraph`, `PackedMemoryGraph`, `BitPackedAdjGraph` |
| Lazy zero-copy views | `filtered_graph`, `reverse_graph` | `nx.subgraph`, `reverse`, `ego_graph` | `Reversed`, `EdgeFiltered` | `AsSubgraph`, `EdgeReversedGraph` | `SubgraphView`, `EdgeSubgraphView`, `ReversedDiGraphView`, `EgoGraphView` |
| Graph interchange I/O | `read_graphviz`, `read_graphml` | `read_graphml`, `read_gexf`, `read_gml`, `read_edgelist` | `dot`, `graphml` crates | `GraphMLExporter`, `DOTImporter` | `GraphIo` (`.vgr`, Parquet, GraphML, GEXF, GML, DOT, Pajek, MTX, DIMACS, JSON) |
| Phylogenetic / tree I/O | custom | `Bio.Phylo` Newick / NEXUS / PhyloXML | `newick` | `Forester` | `TreeIo` (Newick, NHX, NEXUS, PhyloXML, S-Expr, Merkle CBOR) |

## 9.2 Container & I/O Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `Graph` / `DiGraph` | `O(1)` avg `add_node`/`add_edge`; `O(deg(v))` `remove_node` | Owns adjacency hash tables in `$tier2_dram` | Concurrent `&self` reads safe; `&mut self` exclusive | `NodeNotFound`, `EdgeNotFound` |
| `DAG::add_edge_checked` | `O(1)` avg, `O(V + E)` worst (Pearce–Kelly) | Owns `DiGraph` + topological order | Exclusive `&mut self` | `CycleDetectedError` |
| `StaticCsrGraph::neighbors_slice` | `O(1)` slice borrow | Returns zero-copy `Span[u32]` into `$tier2_dram`/`$tier3_cxl` | Concurrent reads safe (`&self`) | — |
| `PackedMemoryGraph::insert_edge_pma` | `O(log² E)` amortized | Gapped sorted `$vmem` slabs (~1.4× CSR) | Exclusive `&mut self` | `GraphError` |
| `BitPackedAdjGraph::common_neighbors_popcnt` | `O(V / 64)` (`POPCNT`) | `V² / 8` bytes aligned to 64B cache lines | Concurrent reads safe | — |
| `GraphIo::mmap_read_vgr` | `O(1)` mount (`mmap`) + CRC32C header check | Read-only `$tier5_storage` `$vmem` map | Concurrent reads safe across processes | `GraphFormatParseError` |
| `TreeIo::parse_newick` | `O(N)` linear stack parser | Owns `RoseTree[str]` | Pure; thread-safe | `TreeSerializationError` |

## 9.3 Edge Cases & Security Invariants

1. **XXE & entity-expansion lockout**: `GraphIo::read_graphml`, `read_gexf`, and `TreeIo::parse_phyloxml` disable external DTDs and entity expansion (`$std::$file::markup`), rejecting XML bombs with `GraphFormatParseError` / `TreeSerializationError`.
2. **Corrupt `.vgr` header (`CRC32C`)**: `GraphIo::mmap_read_vgr` verifies `VgrFileHeader::header_crc32c` and bounds-checks `row_ptr_offset`, `col_idx_offset`, and `weight_offset` against file length before mapping, transitioning `graph_storage_lifecycle_fsm` to `$state_graph_corrupted` on mismatch.
3. **Self-loops in `DAG` and `BipartiteGraph`**: `DAG::add_edge_checked(u, u, w)` always fails with `CycleDetectedError`; `BipartiteGraph` enforces disjoint left/right vertex sets.
4. **View lifetime safety**: `SubgraphView`, `ReversedDiGraphView`, and `Span[u32]` from `neighbors_slice` borrow the underlying graph via `$borrow_checker`—mutating the parent graph while a view is live is rejected at compile time.
5. **Duplicate edges in `CsrBuilder::build_sorted_dedup`**: sorts neighbor lists per vertex and deduplicates parallel `(u, v)` edges deterministically.

## 9.4 Worked Example — `DAG` Cycle Guard + `PackedMemoryGraph` + `.vgr` Mmap + `TreeIo`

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

## 9.5 Performance, Platform & Test Guidance

- **2MB HugePages & `$tier0_cache`**: `StaticCsrGraph` and `DirectedCsrGraph` allocate `row_offsets` and `col_indices` on 2MB HugePages in `$tier2_dram` to avoid 4KB TLB misses on large random-access graph traversals.
- **Testing & Benchmarks**:
  - **Format round-trips**: test `GraphIo` write→read round-trips for `.vgr`, GraphML, GEXF, GML, DOT, Pajek, and JSON schemas, plus fuzzing malformed headers for `GraphFormatParseError`.
  - **PMA vs CSR equivalence**: insert/erase random edges in `PackedMemoryGraph`, compact to `StaticCsrGraph`, and assert identical sorted adjacency lists.
  - **Benchmarks**: measure `mmap_read_vgr` startup latency (`us`), `CsrBuilder::build_sorted_dedup` throughput (`M edges/s`), and `BitPackedAdjGraph::common_neighbors_popcnt` speed.
- **Cross-links**: [`std-trees-containers-library.md`](std-trees-containers-library.md), [`std-graphs-algorithms-library.md`](std-graphs-algorithms-library.md), [`database-engine.md`](../../engines/database-engine.md).

