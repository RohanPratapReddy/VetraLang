# END-TO-END HIGH-SPEED DSA EXECUTION ENGINE SPECIFICATION (`DsaEngine`)

- **NOTE**: This specification defines Vetra's native **Data Structures & Algorithms Execution Engine (`DsaEngine`)**, providing cache-line-packed `$vmem` storage substrates, zero-header slab allocators, branchless SIMD lookup/sort/search primitives, and parallel work-stealing execution kernels powering **`$std::dsa`** ([`std-data-structures-library.md`](../std/core/std-data-structures-library.md), [`std-data-structures-library.md`](../std/core/std-data-structures-library.md), [`std-algorithms-library.md`](../std/core/std-algorithms-library.md)) and its cross-language parity layers (C++ STL through C++26, Python, Java, Rust).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Top-level **Phase-0 engine dunders (`__dsae_*__`)** execute **before** AST compilation and runtime step `0` to pre-initialize L1/DRAM slab node pools, per-core work-stealing deques, `splitmix64` randomized DoS seeds, and CSR/external-sort scratch buffers — **100% forbidden inside functions, routines, classes, structs, traits, or `$export`** (`E0801`–`E0808`). Internal engine members strictly use **`$_`**, **`_$`** , **`$_..._$`** anti-dunder sigils.
- **NOTE**: Every `$stmac` state machine uses the v2 12-component format ([`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md)), with each `$state_*` declared directly inside `$state:: $struct: { ... };` (`E4001`) and supporting `Any -> Any` (`* -> *`) transitions.

---

## 1. Engine Position, Pipeline Architecture & Phase-0 `__dsae_*__` Initialization

```mermaid
flowchart LR
    P0["Phase-0 Engine Dunders (__dsae_*__)<br/>Pre-boot Slab Pools, SIMD ISA, DoS Hash Seeds & $vmem Tiers"]
    SELECT["Hardware Cost Selector<br/>Cache-Line Prefetch vs Node Chasing + Container Router"]
    ALLOC["DsaSlabPool & $vmem Arena<br/>Zero-16B Malloc Overhead + Quarter-Shrink & Sentinel Pools"]
    KERNELS["DsaContainerEngine & DsaAlgoEngine<br/>SIMD Swiss/RobinHood, Branchless Search, Sorting Nets, CSR Graph, FFT/NTT, DP, Geo"]
    SCHED["Hyper-Async Scheduler & $stmac<br/>COMPUTE ($yield 2^14) + ASYNC ($handle/$intr) + $deque[work_steal]"]
    VMEM["Vetra $vmem Hierarchy<br/>$tier0_cache <-> $tier1_vram <-> $tier2_dram <-> $tier3_cxl <-> $tier4_zram <-> $tier5_storage"]

    P0 --> SELECT --> ALLOC --> KERNELS --> SCHED --> VMEM
```

### 1.1 Phase-0 Top-Level Engine Startup Controls (`__dsae_*__`, Pre-AST & Pre-Step 0)

Evaluated before AST compilation and step `0` so core DSA scratch arenas, randomized hash seeds, and work-stealing queues start resident in `$vmem`:

```vetra
# Top-level Phase-0 Engine Scope ONLY (strictly forbidden inside $fn / $cls / $struct / $export)
__dsae_slab_pool__        <- "huge2mb_slab_node";       # Pre-commit contiguous $vmem node slabs (eliminates 16B malloc hdr)
__dsae_simd_isa__         <- "avx512_avx2_neon";        # Dispatch SIMD control-byte probing (SwissTable), bitonic nets & RMQ
__dsae_hash_seed__        <- "splitmix64_hw_clock";     # High-resolution randomized per-process seed blocking hash-flooding DoS
__dsae_sort_net__         <- "pdq_tim_lsd_bitonic";     # Hybrid CPU/GPU sort dispatch (pdqsort / timsort / radix / bitonic)
__dsae_graph_csr__        <- "csr_row64_col32_pref";    # Cache-aligned Compressed Sparse Row layout for static/heavy graph kernels
__dsae_dp_arena__         <- "tier0_scratch_1mb";       # Pinned L1/L2 DP / stack-mark rollback arena
__dsae_vmem_tier_layout__ <- "l1_vram_dram_cxl_nvme";   # Tier migration policy across $tier0_cache .. $tier5_storage
__dsae_work_steal_pool__  <- "chase_lev_per_core";      # Per-worker Chase-Lev work-stealing deque for parallel algorithms
```

---

## 2. Asymptotic & Hardware-Realized Complexity Matrix

`DsaEngine` resolves the core hardware bottlenecks identified in [`dsa.pdf`](../../.dmp/.oth/.docs/dsa.pdf) (64-byte cache-line streaming vs `50–100 ns` pointer chasing for $N \approx 1,000\text{–}10,000$, per-allocation `16 B` malloc metadata/lock contention, tombstone buildup, and hash-flooding attacks):

| Subsystem / Container / Algorithm | Conventional Bottleneck | `DsaEngine` Kernel & Hardware Mechanism | Realized Time | Realized Space |
| :--- | :--- | :--- | :---: | :--- |
| **Dynamic Sequence (`DynamicArray`)** | Heap reallocation storms; dangling vector front-erasures | `$vmem` virtual-remap growth (`2x`, shrink at `<= 25%`) + `$deque` block routing for front/back workloads | $\Theta(1)$ index & amortized append | `32 B` hdr + contiguous cache-line stream (`1–4 ns`) |
| **Doubly Linked List & LRU (`DoublyLinkedList`)** | Dummy `T` construction on sentinel; `16 B` malloc header + lock per node | Circular `NodeBase` (`prev`, `next` only) carved from per-core `SlabNodePool` + $O(1)$ `move_to_front` | $\Theta(1)$ splice, front/back push/pop | `0` malloc header overhead; spatial slab locality |
| **Hash Maps (`SwissTable` / `RobinHoodHashMap`)** | Chained bucket pointer misses; tombstone clustering degradation; adversarial DoS | 16-way SIMD `ctrl` probing (`SwissTable`), Robin Hood swap + **backward-shift deletion** (0 tombstones), `splitmix64` randomized seed | $\Theta(1)$ expected ($O(\log \log n)$ max probe) | Packed open table ($\alpha \le 0.75$ or `0.875`) |
| **Heaps (`BinaryHeap` / `DAryHeap` / `FibonacciHeap` / `SoftHeap`)** | $O(N \log N)$ naïve build; two-pass extract+push; cache misses on 2-ary tree | $O(N)$ Floyd bottom-up build, $O(\log N)$ single-pass `replace`, $d=4$/$8$-ary cache-line heap, intrusive Fibonacci/Pairing/Soft heaps | $O(N)$ build; $O(1)$ amortized Fib decrease-key / merge | Flat contiguous array or pooled handles |
| **Balanced / Multiway / Succinct Trees** | 3-pointer node cache misses; large alphabet overhead | SIMD-prefix `BTree`/`BPlusTree`/`BStarTree`, `AdaptiveRadixTree` (`Node4..256`), `VanEmdeBoasTree`, `WaveletTree` succinct bitvector rank/select | $O(\log_B N)$, $O(k)$, $O(\log \log U)$, $O(\log \|\Sigma\|)$ | Condensed slab nodes or $O(N \log \|\Sigma\|)$ bits |
| **Probabilistic Structures** | High false-positive RAM footprint; no deletion | Block-aligned `BloomFilter`, `CuckooFilter`/`CountingBloom`, SIMD `CountMinSketch`, 6-bit register `HyperLogLog` | $O(k)$ / $O(1)$ streaming | Sublinear bit/register arrays in `$tier0_cache` |
| **Sorting & Selection** | Recursive call overhead; worst-case $O(N^2)$ pivot; RAM overflow | Branchless `Pdqsort`, `Timsort`/`Powersort`, 8-bit `RadixSort` (LSD/MSD), GPU `BitonicMergeSort`, External $k$-Way Loser Tree (`$tier5_storage`), `Introselect`/`BFPRT` | $O(N \log N)$ / $O(d(N+b))$ / $O(\log^2 N)$ depth | Thread-local `$tc` scratch arena + `$vmem` streaming |
| **Graphs, Flow, Matching & Trees** | `dict`-of-lists pointer chasing; recursive DFS stack overflow | Static `CsrGraph` (`row_ptr + col_idx`), Direction-Optimizing BFS, `Dinic`/`PushRelabel` Highest-Label, `Hungarian`, `EdmondsBlossom`, `HLD`/`LinkCutTree`/`Centroid` | $O(V+E)$ / $O(E \sqrt{V})$ / $O(V^3)$ / $O(\log N)$ | Contiguous CSR + flat `$parent/$rank` $2N$ DSU |
| **Strings, Compression & Geometry** | Quadratic backtracking; precision drift | KMP/Z/Aho-Corasick/Two-Way, Ukkonen/SA-IS+Kasai, Myers/Hirschberg, ANS/Huffman/LZ/BWT, Predicates w/ adaptive expansion + Bentley-Ottmann/Chan/Delaunay | $O(N+M)$ / $O(N \log h)$ / $O(N \log N)$ | Compact integer offset tables + `$vmem` bitstreams |

---

## 3. Container Subsystem Architecture (`DsaContainerEngine`)

### 3.1 `DsaSlabPool` & Zero-Overhead Node Management

To eliminate the `~16 B` heap allocator metadata and multi-thread lock contention on every node insertion into linked lists, Red-Black/AVL/Splay trees, tries, or chained hash buckets:
* **Slab Allocation (`$vmem.$tier2_dram` HugePages):** Nodes of uniform byte stride are carved from thread-local `SlabPage` arenas (`64 KiB`–`2 MiB`) backed by a lock-free `mpmc` `$stack` free-list of recycled slots (`0x46` container).
* **Generation-Tagged Node Handles (`u64 = (gen << 32) | slot_idx`):** Allows stable handle references (required by `DoublyLinkedList.move_to_front`, `FibonacciHeap.decrease_key`, and `OrderedMap` iterator stability) without arbitrary raw heap fragmentation.

### 3.2 Hardware-Accelerated Container Kernels

```vetra
$struct: DsaEngineConfig {
    uint64  slab_page_bytes;          # Default 65536 (64 KiB) or 2 MiB HugePage
    uint64  pointer_chase_cutoff;     # Contiguous scan favored up to N <= 4096 elements
    float64 robin_hood_load_factor;   # Canonical 0.75
    uint64  do_s_hash_seed;           # Initialized at Phase-0 via clock + splitmix64
    uint32  d_ary_heap_fanout;        # Default 4 (cache-line optimized)
    uint32  yield_step_quantum;       # Canonical 2^14 steps for cooperative COMPUTE $yield
    bool    enable_simd_probing;      # AVX2/AVX-512/NEON 16-32-slot group matching
}
```

| Engine Component | Managed Containers | Execution Highlights |
| :--- | :--- | :--- |
| **`LinearSequenceKernel`** | `StaticArray`, `DynamicArray`, `SinglyLinkedList`, `DoublyLinkedList`, `CircularLinkedList`, `UnrolledLinkedList`, `SkipList`, `XorLinkedList`, `InplaceVector`, `ChunkedDeque` | Software-prefetched sequential loops; quarter-threshold shrink on `DynamicArray`; cache-line sized `UnrolledLinkedList` chunks; bit-packed `XorLinkedList` (`uintptr` single-link); lock-free `$stack` & `RingBuffer` power-of-2 bitmask indexing. |
| **`AssociativeHashKernel`** | `SeparateChainingHashTable`, `OpenAddressingHashTable` (`Linear`, `Quadratic`, `DoubleHash`), `RobinHoodHashMap`, `CuckooHashTable`, `HopscotchHashTable`, `SwissTable`, `ExtendibleHashTable`, `LinearHashTable` | `SwissTable` loads 16/32 control bytes into vector register for `_mm_cmpeq_epi8` bitmask probing; `RobinHoodHashMap` performs tombstone-free backward-shift erasure; `CuckooHashTable` bounds worst-case lookup to $\le 2$ cache lines; `HopscotchHashTable` tracks $W=64$-bit neighborhood bitmaps; `splitmix64` randomized seeding blocks collision flooding. |
| **`ProbabilisticSketchKernel`** | `BloomFilter`, `CountingBloomFilter`, `CuckooFilter`, `CountMinSketch`, `HyperLogLog` | Register-resident bit probes (`Arr[uint64:M]`) using Kirsch-Mitzenmacher double hashing ($h_1 + i \cdot h_2$); SSE2/AVX2 horizontal min across Count-Min rows; SIMD CLZ (`lzcnt`) loops for HyperLogLog stream ingestion. |
| **`HierarchicalTreeKernel`** | `BinaryTree`, `BinarySearchTree`, `AvlTree`, `RedBlackTree`, `SplayTree`, `Treap`, `ImplicitTreap`, `ScapegoatTree`, `BTree`, `BPlusTree`, `BStarTree`, `TwoThreeTree`, `TwoThreeFourTree`, `OrderStatisticTree`, `CartesianTree`, `WaveletTree`, `MerkleTree` | Node-base RB/AVL rotations with zero-alloc `extract`/`merge`; SIMD 16-key pivot comparison inside `BTree`/`BPlusTree`/`BStarTree` nodes (`fanout >= 64`); hardware `popcnt` rank/select acceleration inside `WaveletTree`; batched `$worker_pool` SHA-256/BLAKE3 hashing for `MerkleTree` levels. |
| **`RangeDynamicTreeKernel`** | `SegmentTree` (Lazy), `FenwickTree` (1D/2D), `IntervalTree`, `RangeTree` (Fractional Cascading), `LinkCutTree`, `EulerTourTree`, `HeavyLightDecomposition`, `CentroidDecomposition` | Flat 1-indexed array layout for Segment/Fenwick trees ($O(N)$ storage); splay-based `access/evert/link/cut` in `LinkCutTree`; pointerless Euler-tour RMQ sparse tables for $O(1)$ LCA. |
| **`PriorityHeapKernel`** | `BinaryHeap`, `DAryHeap`, `BinomialHeap`, `FibonacciHeap`, `PairingHeap`, `LeftistHeap`, `SkewHeap`, `MinMaxHeap`, `Deap`, `SoftHeap`, `VanEmdeBoasTree`, `XFastTrie`, `YFastTrie` | $O(N)$ Floyd `sift_down`; single-pass `replace`; $d$-ary cache-aligned branching; hardware `bsr`/`tzcnt` bit-scan acceleration inside `vEB` summary clusters & `X-Fast`/`Y-Fast` hash-level binary search. |
| **`TextSpatialSparseKernel`** | `PrefixTrie`, `RadixTree`, `AdaptiveRadixTree`, `TernarySearchTree`, `SuffixTree`, `SuffixArray` (+`LcpArray`), `SuffixAutomaton`, `Rope`, `GapBuffer`, `PieceTable`; `KdTree`, `QuadTree`, `Octree`, `RTree`, `RStarTree`, `BallTree`, `VpTree`, `BkTree`, `BvhTree`; `DisjointSetUnion`, Graphs & `CsrMatrix`/`CscMatrix`/`CooMatrix`/`DokMatrix`/`LilMatrix` | `ART` SIMD 16-byte key scan in `Node16`; $O(N)$ SA-IS + Kasai LCP over `$vmem`; SAH-binned GPU/SIMD `BvhTree`; branchless iterative path-halving DSU in flat $2N$ array; vectorized `CsrMatrix` SpMV and zero-copy `COO -> CSR -> CSC` radix transpose. |

---

## 4. Algorithm Subsystem Architecture (`DsaAlgoEngine`)

### 4.1 Search & Selection Execution Pipelines (`$std::dsa::search`)

* **Branchless Binary & Meta Binary Search:** Eliminates mispredicted conditional jumps via conditional move (`cmov` / `csel`) index advancement (`idx += mask & step`) over sorted `DynamicArray`/`StaticArray`/`FlatOrderedMap` buffers; supports Sentinel Linear (unrolled 4-wide loop ending at appended sentinel), Interpolation, Exponential (galloping), Fibonacci, Jump ($\lfloor \sqrt{n} \rfloor$), Ternary (unimodal optimization), and Ubiquitous Fractional Cascading across $k$ cataloged sorted lists in $O(k + \log n)$.
* **Deterministic & Adaptive Selection:** `Quickselect` with median-of-ninthers pivot switches cleanly into `BFPRT (Median of Medians)` inside `Introselect` once recursion depth exceeds $\lfloor 2 \log_2 n \rfloor$ to strictly enforce $O(n)$ worst-case bounds; pairs with `Floyd-Rivest` sampling for large arrays and streaming single-pass `Boyer-Moore Majority` ($O(1)$ space) / `Misra-Gries Heavy Hitters` ($O(k)$ space).

### 4.2 Vectorized, Hybrid, GPU & External Sorting Pipelines (`$std::dsa::sort`)

| Sort Tier | Algorithms Dispatched | Hardware Optimization |
| :--- | :--- | :--- |
| **Tiny Partitions ($n \le 32$)** | `InsertionSort`, `BinaryInsertionSort`, `SortingNetworks` | Inline register bitonic/optimal compare-and-exchange sequences; 0 branches. |
| **Elementary & Niche** | `BubbleSort`/`OptBubble`, `CocktailShaker`, `CombSort` (1.3 shrink), `SelectionSort` / `DoubleSelection`, `ShellSort` (Shell/Hibbard/Knuth/Sedgewick/Ciura/Tokuda), `GnomeSort`, `OddEvenBrickSort`, `CycleSort` (min writes) | Cache-local sequential sweeps; `CycleSort` exposed explicitly for flash/NVMe write-wear minimization. |
| **General Comparison Hybrids** | `Pdqsort` (unstable default), `Timsort` / `Powersort` (stable default), `Introsort`, `DualPivotQuicksort` (Yaroslavskiy), `Quicksort` (Lomuto/Hoare/3-Way Dutch Flag), `MergeSort` (Top-Down/Bottom-Up/Natural/In-Place), `Heapsort`/`Smoothsort`, `TreeSort`, `PatienceSort` (+ LIS), `BlockSort` (`WikiSort`/`GrailSort`), `TournamentSort`, `LibrarySort` | Block-partitioning in `Pdqsort` beats branch misprediction completely using $64$-element `offsets` stacks in `$tier0_cache`; `Powersort` computes near-optimal merge trees for real-world partially ordered runs. |
| **Non-Comparison & Distribution** | `CountingSort`, `PigeonholeSort`, `RadixSort` (`LSD` 8-bit/11-bit histograms & `MSD` string), `BucketSort`, `Spreadsort`, `AmericanFlagSort`, `Flashsort`, `BeadSort`, `Burstsort` | Multi-pass unrolled histogram accumulators fit in L1 (`$tier0_cache`); `Burstsort` bursts cache-full trie buckets on string keys. |
| **Parallel / GPU / External (`ASYNC`)** | `BitonicMergeSort`, `BatcherOddEvenMergeSort`, `SampleSort`, `ExternalKWayMergeSort` | GPU `$tier1_vram` warp-shuffle bitonic nets ($O(\log^2 n)$ parallel depth); `$deque[work_steal]` `SampleSort` w/ $p-1$ splitters; asynchronous double-buffered DMA `ExternalKWayMergeSort` merging sorted `$tier5_storage` runs via a $k$-way min-heap / `LoserTree`. |

### 4.3 Graph, Shortest Path, Flow & Tree-Query Kernels (`$std::dsa::graph_algo`)

1. **CSR-Backed Traversal & Connectivity:** `BFS`, `0-1 BFS` (`ChunkedDeque`), `Bidirectional BFS` ($O(b^{d/2})$), `DFS` (iterative explicit `$stack` avoiding call-stack overflow), `IDDFS`, `Kosaraju`, `Tarjan SCC` (low-link stack), `Gabow Path-Based SCC` (dual stack), `Tarjan Bridges & Articulation Points`, `Hopcroft-Tarjan Biconnected Components`, and linear-time `2-SAT Solver`.
2. **DAG & Shortest Paths:** `Kahn`, `DFS Post-Order Reversal`, `Lexicographically Smallest TopoSort`, `Critical Path Method (CPM)`; `Dijkstra` (`BinaryHeap` / `DAryHeap` / `FibonacciHeap`), `Dial` (bucket array for integer weights $\le W$), `A*`, `IDA*`, `Jump Point Search (JPS)`, `D* Lite`, `Bellman-Ford`, `SPFA`, `Yen k-Shortest Loopless Paths`, `Eppstein`, `Floyd-Warshall` (tiled SIMD $O(V^3)$ inner min-plus loop), `Johnson`, and `Suurballe` vertex/edge-disjoint pair paths.
3. **MST, Network Flow, Matching & Cycles:** `Kruskal` (Radix/Pdqsort edge sort + flat DSU), `Prim`, `Boruvka` (data-parallel component contraction), `Reverse-Delete`, `Edmonds Chu-Liu Arborescence`, `Karger-Klein-Tarjan Randomized MST`, `Dreyfus-Wagner Steiner Tree`; `Ford-Fulkerson`, `Edmonds-Karp`, `Dinic` (current-arc pointer + BFS level graph), `Push-Relabel` (FIFO & Highest-Label + global relabel heuristic), `ISAP` & `MPM`, `Stoer-Wagner` & `Karger-Stein` Min-Cut, `Gomory-Hu Tree`, `MCMF` (`Successive Shortest Path` w/ Johnson potentials + `Cycle Canceling`), `Hopcroft-Karp`, `Kuhn`, `Hungarian (Kuhn-Munkres)`, `Edmonds Blossom`, `Gale-Shapley`; `Hierholzer`, `Fleury`, `Floyd` & `Brent` cycle finding, `Johnson Elementary Cycles`, `Karp Minimum Mean Weight Cycle`, `Welsh-Powell`, `DSatur`, `Bron-Kerbosch` (Tomita pivot), `Prufer`, `AHU Tree Isomorphism`; `Binary Lifting LCA`, `Euler Tour + RMQ / Farach-Colton-Bender LCA`, `Tarjan Offline LCA`, `HLD`, `Centroid Decomposition`, `DSU on Tree (Sack)`, `Link-Cut Tree` & `Euler Tour Tree`.

### 4.4 String, Compression, Paradigm, Math/NT & Computational Geometry Kernels

* **Strings & Compression:** Exact match (`Naive`, `KMP`, `Z`, `Boyer-Moore`/`Horspool`, `Rabin-Karp`, `Aho-Corasick`, `Bitap` word-parallel, `Two-Way`), palindromes/suffixes (`Manacher`, `Eertree`, `Ukkonen`, `SA-IS` / `DC3` Skew, `Kasai`, `Booth`, `Duval` Lyndon), DP alignment & encoding (`Needleman-Wunsch`, `Smith-Waterman`, `Hirschberg`, `Myers Diff` bit-parallel, `Soundex`, `Metaphone`, `Jaro-Winkler`, `Huffman`, `Arithmetic`, `ANS` table-driven state entropy coder, `LZ77`/`LZ78`/`LZW`/`LZSS`/`LZMA`, `BWT` + `MTF`).
* **Design Paradigms:** Master Theorem & Akra-Bazzi recurrence solver; `Karatsuba`, `Toom-Cook`, `Schonhage-Strassen`/`Harvey-Hoeven`; `Strassen` & `Coppersmith-Winograd`; `Cooley-Tukey FFT`, modular `NTT`, `FWHT`, `SOS DP`, `CDQ`; Complete DP Suite + `Convex Hull Trick` / `Li Chao Tree`, `Divide & Conquer DP`, `Knuth-Yao`, `Aliens Trick (WQS)`, `Slope Trick`; Greedy (`ActivitySelection`, `IntervalScheduling`/`Partitioning`, `JobSequencing` w/ DSU, `Matroid`/`Greedoid`); Backtracking/Search (`N-Queens` bitboard, `Sudoku`, `Knight's Tour`, `Algorithm X + Dancing Links DLX`, `Meet-in-the-Middle`, `Branch & Bound`, `Alpha-Beta Minimax`, `MCTS`).
* **Math, Numerical & Streaming:** Euclid / Extended Euclid, Stein Binary GCD, Eratosthenes / Euler Linear / Atkin Sieves ($\phi$, $\mu$), Binary Exponentiation & Montgomery Multiplication, CRT & Garner, Miller-Rabin / Solovay-Strassen / AKS, Pollard Rho / $p-1$ / Dixon / Quadratic Sieve, BSGS / Pollard Rho Log / Pohlig-Hellman, Tonelli-Shanks & Cipolla; Gaussian & Gauss-Jordan (Real, Modular, `GF(2)` XOR Basis), LU / Cholesky / QR / SVD, Newton-Raphson / Secant / Bisection, Simpson / Adaptive Simpson / Gaussian Quadrature, Simplex & Interior-Point LP; Fisher-Yates, Reservoir Sampling (`Algorithm R` & `Algorithm L`), Freivalds ($O(n^2)$), Schwartz-Zippel, Simulated Annealing, Genetic Algorithms, Square-Root Decomposition & Mo's Algorithm (standard, with updates, on trees).
* **Computational Geometry & STL `<algorithm>`/`<numeric>`:** Robust orientation predicates (`CCW` + Shewchuk adaptive fallback) & Bentley-Ottmann Sweep-Line; Convex Hulls (`Graham`, `Andrew Monotone`, `Jarvis`, `Quickhull`, `Chan`); Rotating Calipers; Closest Pair; Point-in-Polygon (`Even-Odd` & `Winding Number`) + Shoelace; Fortune's Sweep-Line Voronoi & Bowyer-Watson Delaunay; Ear Clipping, Seidel/Monotone Polygon Triangulation & Welzl Minimum Enclosing Circle; Minkowski Sum & Half-Plane Intersection; plus full SIMD/`$deque[work_steal]` lowering of all **107 C++ STL `<algorithm>` and `<numeric>` functions** across Non-Modifying, Modifying, Partitioning, Sorting, Binary Search, Set/Merge, Heap, Min/Max/Cmp, Permutations, and Scans/Reductions.

---

## 5. Formal Engine State Machine (`$stmac: "DsaEngineExecutionFSM"`)

Complies strictly with [`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md) — every `$state_*` is declared individually inside `$state:: $struct: { ... };`, supporting `Any -> Any` (`* -> *`) emergency fault/preemption transitions, zero-allocation cache-line packing (`__attribute__((aligned(64)))` twin-slot `state_data[2]` union), and Tier A/B/C compiler lowering:

```vetra
$stmac: "DsaEngineExecutionFSM" {

    $state:: $struct: {
        $state_idle {
            uint64 ready_epoch;
        }
        $state_slab_allocating {
            uint64 requested_bytes;
            uint8  target_tier;           # 0=$tier0_cache .. 5=$tier5_storage
        }
        $state_compute_executing {
            uint64 step_counter;
            uint64 yield_interval;        # 16384 (2^14) element-steps
        }
        $state_rehash_or_rebalance {
            uint64 old_cap;
            uint64 new_cap;
            uint64 items_migrated;
        }
        $state_parallel_stealing {
            uint32 active_workers;
            uint64 pending_subtasks;
        }
        $state_async_waiting {
            uint64 waiter_token;
            uint64 deadline_ns;
        }
        $state_completed {
            uint64 elapsed_ns;
            uint64 items_processed;
        }
        $state_fault {
            uint32 error_code;            # DsaError E14500..E14599
            uint64 failing_step;
        }
    };

    $stdef: $n = 8;

    $stvar: {
        uint64 active_task_id;
        uint64 yield_count;
        uint64 simd_lanes_used;
        bool   determinism_pinned;
    }

    $stmtd: {
        $mtd: should_yield() -> bool {
            $ret ($state_compute_executing.step_counter & 0x3FFFu64) == 0u64;
        }
        $mtd: reset_epoch() -> void {
            yield_count <- 0u64;
        }
    }

    $stev: {
        ev_submit_compute(task_id: uint64);
        ev_need_slab_grow(bytes: uint64, tier: uint8);
        ev_slab_committed(ok: bool);
        ev_rebalance_required(old_c: uint64, new_c: uint64);
        ev_fanout_parallel(workers: uint32);
        ev_park_async(token: uint64);
        ev_intr_resume(bytes_or_count: uint64);
        ev_yield_quantum;
        ev_complete(processed: uint64);
        ev_abort(err_code: uint32);
        ev_reset;
    }

    $stinit: $state_idle;
    $stend:  $state_completed, $state_fault;

    $sthooks: {
        $on_enter($state_slab_allocating) {
            # Engine-owned SYNC-GATE boundary for $vmem page-table commit
        }
        $on_stay($state_compute_executing) {
            if (should_yield()) { yield_count <- yield_count + 1u64; $trigger(ev_yield_quantum); }
        }
        $on_transition($state_idle -> $state_compute_executing) {
            reset_epoch();
        }
        $on_timeout($state_async_waiting, 30000ms) {
            $trigger(ev_abort(14509u32)); # ERR_DSA_ASYNC_TIMEOUT
        }
    }

    $stgph: {
        # Primary execution pipeline edges
        $state_idle                 -> $state_compute_executing     on ev_submit_compute;
        $state_idle                 -> $state_slab_allocating     on ev_need_slab_grow;
        $state_compute_executing    -> $state_slab_allocating     on ev_need_slab_grow;
        $state_slab_allocating      -> $state_compute_executing     on ev_slab_committed if (ok == true);
        $state_slab_allocating      -> $state_fault                 on ev_slab_committed else;

        $state_compute_executing    -> $state_rehash_or_rebalance on ev_rebalance_required;
        $state_rehash_or_rebalance  -> $state_compute_executing     on ev_slab_committed;

        $state_compute_executing    -> $state_parallel_stealing     on ev_fanout_parallel;
        $state_parallel_stealing    -> $state_compute_executing     on ev_intr_resume;

        $state_compute_executing    -> $state_async_waiting         on ev_park_async;
        $state_async_waiting        -> $state_compute_executing     on ev_intr_resume;

        $state_compute_executing    -> $state_compute_executing     on ev_yield_quantum;
        $state_compute_executing    -> $state_completed             on ev_complete;

        # Wildcard & Any -> Any transitions (lowered into Tier B .rodata transition matrix)
        *                           -> $state_fault                 on ev_abort;
        $state_fault                -> $state_idle                  on ev_reset;
        *                           -> *                            on ev_reset; # Any -> Any recovery reset across non-terminal states
    }

    $sterr: {
        on_invalid_event: fallback -> $state_fault;
    }
}
```

* **Compiler Lowering Notes:**
  - **Zero-Allocation Cache-Line Context:** All `$state_*` variants pack into a twin-slot `union state_data[2]` (64-byte aligned) with `u8 current_state`, `u8 prev_state`, `uint64 state_entered_ns`, and `uint64 timeout_deadline_ns`, eliminating dynamic allocations inside state transitions.
  - **Tier B Wildcard Expansion:** `* -> $state_fault` and `* -> *` (`Any -> Any`) pre-expand during compilation into a static $8 \times 11$ `.rodata` transition matrix so runtime dispatch executes in a single $O(1)$ table lookup with zero extra branch mispredictions.

