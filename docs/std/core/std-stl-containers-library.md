# STL-ALIGNED GENERIC CONTAINERS & ADAPTERS STANDARD LIBRARY ($std::stl)

- **NOTE**: This specification defines the complete STL-aligned Standard Containers Library (`$std::stl`, aliased as `$std::containers::stl`) providing idiomatic native equivalents of C++ Standard Library sequence containers (`<vector>`, `<list>`, `<forward_list>`, `<deque>`, `<array>`), ordered associative containers (`<map>`, `<set>`, `multimap`, `multiset`), unordered associative containers (`<unordered_map>`, `<unordered_set>`), flat associative containers (`<flat_map>`, `<flat_set>`), container adaptors (`<stack>`, `<queue>`, `priority_queue`), and specialized bit/view containers (`<bitset>`, `<span>`, `<mdspan>` mapping).
- **NOTE (execution model)**: container operations are pure-local `COMPUTE`: no blocking and no SYNC-GATE. The only `ASYNC` operations are far-tier reservation and migration (`reserve_async`, `place_async`), which return `$handle[...]` and complete via `$intr` / `$intr_cycle`. There are no locks inside any container; concurrent mutation needs external synchronisation (Section 9.4).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE**: Bridges cleanly with hardware-native containers in [`std-collections-library.md`](std-collections-library.md) and [`containers-and-constants.md`](../../conventions/containers-and-constants.md), adding full iterator/allocator/comparator generics, `$borrow_checker` safety, and `$@` decorator compatibility. For specialized **graphs, CSR stores, dynamic/persistent/spatial/cryptographic trees, and graph/tree file formats**, see [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md) and [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md). Iterator categories, algorithms (`sort`, `binary_search`, `make_heap`, `rotate`, ...) and ranges live in [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md).
- **NOTE (receivers)**: methods write explicit `&self` / `&mut self` receivers (dominant form; the owner has not chosen the final notation, `R2-A3-09`). Fallible forms return `Result[T, StlError]` (Section 9.2); out-of-contract plain forms `$panic`.

## TABLE OF CONTENTS

1. Architecture & Sub-Namespace Layout
2. Sequence Containers (`Vector`, `StaticArray`, `DoublyList`, `ForwardList`, `ChunkedDeque`)
3. Ordered Associative Containers (`OrderedMap`, `OrderedMultiMap`, `OrderedSet`, `OrderedMultiSet`, node handles)
4. Unordered Associative Containers (`UnorderedMap`, `UnorderedMultiMap`, `UnorderedSet`, `UnorderedMultiSet`, `UnorderedNodeMap`)
5. Flat Associative Containers (`FlatOrderedMap`, `FlatOrderedSet`)
6. Container Adaptors (`StackAdaptor`, `FifoQueue`, `PriorityQueue`)
7. Bitset, Span and Multidimensional View (`BitSet`, `Span`, `Mdspan`)
8. Allocators, Comparators & Hashers (`Alloc`, `LessCmp`, `DefaultHash`, transparent lookup)
9. Formal State Machine: Iterator Invalidation (`$stmac`)
10. Export Declarations (`$export`)
11. Extended API Reference: Complexity, Invalidation, Errors, Thread-Safety
12. Worked Examples
13. Parity & Migration (C++ / Java / Python / Rust -> Vetra)
14. Tests & Benchmarks (`$test:` / `$bench:`)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Data Structures Provided | Memory Tier & Backing |
| :--- | :--- | :--- | :--- |
| **`$std::stl::seq`** | `<vector>`, `<list>`, `<forward_list>`, `<deque>`, `<array>` | `Vector[T, A]`, `DoublyList[T, A]`, `ForwardList[T, A]`, `ChunkedDeque[T, A]`, `StaticArray[T, N]` | Stack / `$vmem.$tier2_dram` |
| **`$std::stl::ordered`** | `<map>`, `<set>` (`multimap`, `multiset`) | `OrderedMap[K, V, Cmp, A]`, `OrderedMultiMap`, `OrderedSet[T, Cmp, A]`, `OrderedMultiSet`, `NodeHandle` | `$vmem.$tier2_dram` (red-black tree with intrusive nodes) |
| **`$std::stl::unordered`** | `<unordered_map>`, `<unordered_set>` | `UnorderedMap[K, V, H, Eq, A]`, `UnorderedMultiMap`, `UnorderedSet[T, H, Eq, A]`, `UnorderedMultiSet`, `UnorderedNodeMap` | `$vmem.$tier2_dram` (SwissTable SIMD; node-based variant) |
| **`$std::stl::flat`** | `<flat_map>`, `<flat_set>` (C++23) | `FlatOrderedMap[K, V, Cmp, A]`, `FlatOrderedSet[T, Cmp, A]` | two sorted contiguous `Vector`s |
| **`$std::stl::adaptor`** | `<stack>`, `<queue>` (`priority_queue`) | `StackAdaptor[T, Ctr]`, `FifoQueue[T, Ctr]`, `PriorityQueue[T, Ctr, Cmp]` | Adapted Container Tier |
| **`$std::stl::special`** | `<bitset>`, `<span>`, `<mdspan>` | `BitSet[N]` (bit-packed `bool`/`$bool`), `Span[T, Extent]`, `Mdspan[T, Rank]` | Stack / Borrowed Fat Slice |
| **`$std::stl::alloc`** | `<memory_resource>`, `<functional>` | `DefaultAllocator`, `ArenaAllocator`, `PoolAllocator`, `LessCmp`, `GreaterCmp`, `EqualTo`, `DefaultHash` | `$vmem` slabs |

Memory and tiers: every owning container takes an allocator type parameter `A` (default `DefaultAllocator[T]` = `$vmem_default`, tier `$tier2_dram`). `$vmem` has six canonical tiers (`$tier0_cache` .. `$tier5_storage`; aliases per the conventions alias table). A container's slabs can be moved with `place(tier)` (ASYNC, logical addresses unchanged). Inline storage (`StaticArray`, `BitSet`) lives wherever its owner lives.

**Relationship to the `std::collections` types**: `Vector[T]` here and `Vector[T]` in `std::collections` are the same type re-exported; `OrderedMap` (stable nodes, C++ iterator-invalidation rules) is distinct from `BTreeMap` (cache-efficient, invalidates on mutation); `UnorderedMap` (iterator-invalidation rules of `std::unordered_map`, flat SwissTable) is the library-level name of the engine behind `$dict`/`HashMap`.

---

# 2. SEQUENCE CONTAINERS (`$std::stl::seq`)

## 2.1 Dynamic Contiguous Array: `Vector[T, Alloc]` (`<vector>`)
Contiguous heap-backed array with geometric `2x` reallocation (growth factor fixed at 2.0; first allocation 4 elements for `size_of[T]() <= 256 B`, else 1), small-buffer awareness, `$borrow_checker` slice safety, and amortized $O(1)$ tail push. Header is 24 bytes (`data_ptr`, `size_len`, `cap_len`) plus the allocator (zero-sized for `DefaultAllocator`):

```vetra
$class: "Vector"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut T data_ptr;
    $field: u64 size_len;
    $field: u64 cap_len;
    $field: Alloc allocator;

    # Construction & Capacity
    $fn:"new"() -> Vector[T, Alloc];
    $fn:"with_capacity"(u64 count) -> Vector[T, Alloc];
    $fn:"with_allocator"(Alloc alloc) -> Vector[T, Alloc];
    $fn:"from_fill"(u64 count, T val) -> Vector[T, Alloc];
    $fn:"from_range"[I: Iterator[Item: T]](I it) -> Vector[T, Alloc];        # C++23 from_range
    $fn:"reserve"(&mut self, u64 new_cap) -> void;                              # StlError::ERR_STL_LENGTH_ERROR beyond max_size() ($panic)
    $fn:"try_reserve"(&mut self, u64 new_cap) -> Result[$void, StlError];
    $fn:"reserve_async"(&mut self, u64 new_cap) -> $handle[Result[$void, StlError]];   # ASYNC: required when slabs sit on tier3..tier5
    $fn:"shrink_to_fit"(&mut self) -> void;
    $fn:"resize"(&mut self, u64 new_size, T fill_val) -> void;
    $fn:"resize_with"(&mut self, u64 new_size, $fn() -> T make) -> void;
    $fn:"size"(&self) -> u64;
    $fn:"capacity"(&self) -> u64;
    $fn:"max_size"(&self) -> u64;                                               # (isize::MAX) / size_of[T]
    $fn:"empty"(&self) -> bool;

    # Element Access & Mutators
    $fn:"at"(&self, u64 idx) -> Result[&T, StlError];                           # ERR_STL_OUT_OF_RANGE
    $fn:"at_mut"(&mut self, u64 idx) -> Result[&mut T, StlError];
    $fn:"front"(&self) -> Option[&T];
    $fn:"back"(&self) -> Option[&T];
    $fn:"data"(&self) -> *const T;
    $fn:"push_back"(&mut self, T value) -> void;
    $fn:"emplace_back"(&mut self, *args) -> &mut T;
    $fn:"pop_back"(&mut self) -> Option[T];
    $fn:"insert"(&mut self, u64 pos, T value) -> u64;                           # returns pos; pos > size -> ERR_STL_OUT_OF_RANGE ($panic)
    $fn:"insert_n"(&mut self, u64 pos, u64 count, T value) -> u64;
    $fn:"insert_range"[I: Iterator[Item: T]](&mut self, u64 pos, I it) -> u64;  # C++23 insert_range
    $fn:"append_range"[I: Iterator[Item: T]](&mut self, I it) -> void;          # C++23 append_range
    $fn:"erase"(&mut self, u64 pos) -> u64;
    $fn:"erase_range"(&mut self, u64 first, u64 last) -> u64;                   # first > last -> ERR_STL_INVALID_ITERATOR_RANGE ($panic); try_erase_range returns it
    $fn:"try_erase_range"(&mut self, u64 first, u64 last) -> Result[u64, StlError];
    $fn:"swap_remove"(&mut self, u64 pos) -> T;                                 # O(1), does not preserve order
    $fn:"assign"(&mut self, u64 count, T value) -> void;
    $fn:"assign_range"[I: Iterator[Item: T]](&mut self, I it) -> void;
    $fn:"swap"(&mut self, &mut Vector[T, Alloc] other) -> void;                 # O(1) pointer exchange; allocators must compare equal
    $fn:"clear"(&mut self) -> void;                                             # drops elements, keeps capacity

    # Iterator & View Interop
    $fn:"begin"(&self) -> ContiguousIter[T];
    $fn:"end"(&self) -> ContiguousIter[T];
    $fn:"rbegin"(&self) -> ReverseIter[ContiguousIter[T]];
    $fn:"rend"(&self) -> ReverseIter[ContiguousIter[T]];
    $fn:"as_span"(&self) -> Span[T, dynamic_extent];
    $fn:"as_bytes"(&self) -> Span[u8, dynamic_extent];                          # only for T: Plain (no padding, no pointers)
    $fn:"place"(&mut self, $vmem_tier tier) -> $handle[Result[$void, StlError]]; # ASYNC tier migration
}
```

**`vector<bool>`**: not provided. The C++ proxy-reference specialisation is a known design error; `Vector[bool]` is an ordinary byte-per-element vector, and dense bit storage is `BitSet[N]` (static) or `BitVec` in [`std-collections-library.md`](std-collections-library.md) (dynamic).

**Semantics**: moving a `Vector` is a three-word copy (the source becomes empty and unusable per ownership rules; no moved-from state exists in `$own` code). Growth moves elements by bitwise relocation when `T` is `Relocatable` (default for every type without a self-referential address), otherwise by move-construct plus drop. If a user `clone`/move panics mid-reallocation the vector keeps its old buffer (strong exception guarantee for `push_back`, `reserve`, `resize`); `insert` in the middle gives the basic guarantee (no leaks, invariants hold, contents unspecified).

## 2.2 Stack / Fixed-Size Sequence: `StaticArray[T, N: u64]` (`<array>`)
Zero-allocation fixed-capacity sequence stored inline on the stack or inside `$struct`s with compile-time bounds visibility:

```vetra
$struct: StaticArray[T, N: u64] {
    $arr[T, N]: elems;

    $fn:"fill"(&mut self, T val) -> void;
    $fn:"size"(&self) -> u64 { $ret N; }
    $fn:"empty"(&self) -> bool { $ret N == 0; }
    $fn:"at"(&self, u64 idx) -> Result[&T, StlError];
    $fn:"front"(&self) -> &T;                                     # compile error for N == 0 (E1000-range const-eval failure)
    $fn:"back"(&self) -> &T;
    $fn:"data"(&self) -> *const T;
    $fn:"swap"(&mut self, &mut StaticArray[T, N] other) -> void;  # O(N) element-wise
    $fn:"as_span"(&self) -> Span[T, N];
    $fn:"to_array_ref"[M: u64](&self, u64 offset) -> Result[&StaticArray[T, M], StlError];   # C++ subspan::as_array analogue
    $fn:"map"[U](&self, $fn(&T) -> U f) -> StaticArray[U, N];
}
```
Equality, ordering (`<=>` lexicographic) and `Hashable` are derived when `T` provides them.

## 2.3 Doubly-Linked & Singly-Linked Lists: `DoublyList[T, Alloc]` (`<list>`) & `ForwardList[T, Alloc]` (`<forward_list>`)
Pointer-stable bidirectional and forward node lists supporting constant-time $O(1)$ mid-list splice without moving active elements. Node = `{prev, next, payload}` (16 B overhead per element; 8 B for `ForwardList`); nodes come from the allocator, so a `PoolAllocator` removes per-node `malloc` cost:

```vetra
$struct: ListNode[T] {
    *mut ListNode[T] prev_ptr;
    *mut ListNode[T] next_ptr;
    T payload;
}

$class: "DoublyList"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut ListNode[T] head;
    $field: *mut ListNode[T] tail;
    $field: u64 count;

    $fn:"new"() -> DoublyList[T, Alloc];
    $fn:"push_front"(&mut self, T val) -> void;
    $fn:"push_back"(&mut self, T val) -> void;
    $fn:"pop_front"(&mut self) -> Option[T];
    $fn:"pop_back"(&mut self) -> Option[T];
    $fn:"front"(&self) -> Option[&T];
    $fn:"back"(&self) -> Option[&T];
    $fn:"insert"(&mut self, BidirIter[T] pos, T val) -> BidirIter[T];      # O(1)
    $fn:"erase"(&mut self, BidirIter[T] pos) -> BidirIter[T];              # O(1); only the erased iterator is invalidated
    $fn:"splice"(&mut self, BidirIter[T] pos, &mut DoublyList[T, Alloc] other) -> void;                 # whole list, O(1)
    $fn:"splice_one"(&mut self, BidirIter[T] pos, &mut DoublyList[T, Alloc] other, BidirIter[T] it) -> void;   # O(1)
    $fn:"splice_range"(&mut self, BidirIter[T] pos, &mut DoublyList[T, Alloc] other, BidirIter[T] first, BidirIter[T] last) -> void;   # O(1), or O(count) if size tracking is on
    $fn:"merge"(&mut self, &mut DoublyList[T, Alloc] other) -> void;       # both sorted; stable; O(n + m)
    $fn:"reverse"(&mut self) -> void;
    $fn:"unique"(&mut self) -> u64;                                        # removes consecutive duplicates, returns removed count
    $fn:"sort"(&mut self) -> void;                                         # stable merge sort, O(n log n), no allocation, iterators remain valid
    $fn:"remove"(&mut self, T value) -> u64;
    $fn:"remove_if"(&mut self, $fn(&T) -> bool pred) -> u64;
    $fn:"size"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
    $fn:"clear"(&mut self) -> void;
}

$struct: ForwardNode[T] {
    *mut ForwardNode[T] next_ptr;
    T payload;
}

$class: "ForwardList"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut ForwardNode[T] before_head;

    $fn:"new"() -> ForwardList[T, Alloc];
    $fn:"push_front"(&mut self, T val) -> void;
    $fn:"pop_front"(&mut self) -> Option[T];
    $fn:"front"(&self) -> Option[&T];
    $fn:"insert_after"(&mut self, ForwardIter[T] pos, T val) -> ForwardIter[T];
    $fn:"erase_after"(&mut self, ForwardIter[T] pos) -> ForwardIter[T];
    $fn:"splice_after"(&mut self, ForwardIter[T] pos, &mut ForwardList[T, Alloc] other) -> void;
    $fn:"reverse"(&mut self) -> void;
    $fn:"sort"(&mut self) -> void;
    $fn:"remove_if"(&mut self, $fn(&T) -> bool pred) -> u64;
    $fn:"empty"(&self) -> bool;
}
```
`ForwardList` deliberately has no `size()` (C++ parity; counting is `O(n)` via `iter().count()`).

## 2.4 Segmented Double-Ended Queue: `ChunkedDeque[T, Alloc]` (`<deque>`)
Fixed 64-byte/page block directory offering pointer stability on head/tail growth alongside $O(1)$ indexed random access (block size `max(1, 512 / size_of[T]())` elements; the directory is a growable ring of block pointers):

```vetra
$class: "ChunkedDeque"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut *mut T block_map;
    $field: u64 map_capacity;
    $field: u64 start_offset;
    $field: u64 total_size;

    $fn:"new"() -> ChunkedDeque[T, Alloc];
    $fn:"push_front"(&mut self, T val) -> void;
    $fn:"push_back"(&mut self, T val) -> void;
    $fn:"pop_front"(&mut self) -> Option[T];
    $fn:"pop_back"(&mut self) -> Option[T];
    $fn:"front"(&self) -> Option[&T];
    $fn:"back"(&self) -> Option[&T];
    $fn:"at"(&self, u64 idx) -> Result[&T, StlError];
    $fn:"insert"(&mut self, u64 pos, T val) -> u64;                # O(min(pos, n - pos)); invalidates all iterators and references
    $fn:"erase"(&mut self, u64 pos) -> u64;
    $fn:"size"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
    $fn:"clear"(&mut self) -> void;
    $fn:"shrink_to_fit"(&mut self) -> void;                         # releases empty blocks
}
```

---

# 3. ORDERED ASSOCIATIVE CONTAINERS (`$std::stl::ordered` — `<map>`, `<set>`)

Balanced tree-backed containers preserving strict weak ordering (`LessCmp[K]` by default) with logarithmic $O(\log N)$ bounds, lower/upper range queries, and bidirectional iteration. Implementation: red-black tree with intrusive nodes `{parent, left, right, color_bit packed in parent pointer, payload}` (24 B overhead + payload; node address never changes, which is what gives C++ pointer/iterator stability). Rebalancing performs at most 2 rotations on insert and 3 on erase.

| Container | Uniqueness | Value Type | Core Methods |
| :--- | :---: | :--- | :--- |
| **`OrderedMap[K, V, Cmp, A]`** | Unique Keys | `(const K, V)` | `insert`, `insert_or_assign`, `try_emplace`, `emplace_hint`, `find`, `lower_bound`, `upper_bound`, `equal_range`, `erase`, `extract`, `contains`, `merge`, `first_key_value`, `last_key_value`, `pop_first`, `pop_last` |
| **`OrderedMultiMap[K, V, Cmp, A]`** | Duplicate Keys Allowed | `(const K, V)` | `emplace`, `equal_range`, `count`, `lower_bound`, `upper_bound`, `erase`, `extract` |
| **`OrderedSet[T, Cmp, A]`** | Unique Keys | `const T` | `insert`, `emplace`, `find`, `contains`, `lower_bound`, `upper_bound`, `erase`, `extract`, `merge` |
| **`OrderedMultiSet[T, Cmp, A]`** | Duplicate Keys Allowed | `const T` | `insert`, `count`, `equal_range`, `lower_bound`, `upper_bound`, `erase` |

```vetra
$enum: RbColor : uint8 {
    Red   = 0,
    Black = 1
}

$struct: NodeHandle[K, V] { *mut void node; }                    # owning, detached node: C++17 node_type

$class: "OrderedMap"[K, V, Cmp <- LessCmp[K], Alloc <- DefaultAllocator[(K, V)]] {
    $field: *void root_node;
    $field: u64 node_count;
    $field: Cmp comparator;

    $fn:"new"() -> OrderedMap[K, V, Cmp, Alloc];
    $fn:"with_comparator"(Cmp cmp) -> OrderedMap[K, V, Cmp, Alloc];
    $fn:"insert"(&mut self, K key, V value) -> (BidirIter[(K, V)], bool);              # bool: inserted; existing mapping left untouched
    $fn:"insert_or_assign"(&mut self, K key, V value) -> (BidirIter[(K, V)], bool);
    $fn:"try_emplace"(&mut self, K key, *args) -> (BidirIter[(K, V)], bool);           # args evaluated only if inserted
    $fn:"emplace_hint"(&mut self, BidirIter[(K, V)] hint, K key, V value) -> BidirIter[(K, V)];   # amortised O(1) when hint is correct
    $fn:"find"(&self, &K key) -> Option[&V];
    $fn:"find_mut"(&mut self, &K key) -> Option[&mut V];
    $fn:"find_by"[Q](&self, &Q key) -> Option[&V];                  # heterogeneous lookup when Cmp is transparent (Section 8.3)
    $fn:"contains"(&self, &K key) -> bool;
    $fn:"count"(&self, &K key) -> u64;                              # 0 or 1
    $fn:"lower_bound"(&self, &K key) -> BidirIter[(K, V)];
    $fn:"upper_bound"(&self, &K key) -> BidirIter[(K, V)];
    $fn:"equal_range"(&self, &K key) -> (BidirIter[(K, V)], BidirIter[(K, V)]);
    $fn:"erase"(&mut self, &K key) -> u64;
    $fn:"erase_iter"(&mut self, BidirIter[(K, V)] it) -> BidirIter[(K, V)];           # amortised O(1)
    $fn:"extract"(&mut self, &K key) -> Option[NodeHandle[K, V]];                      # detach without moving: key may be mutated via NodeHandle::key_mut
    $fn:"insert_node"(&mut self, NodeHandle[K, V] nh) -> (BidirIter[(K, V)], bool);
    $fn:"merge"(&mut self, &mut OrderedMap[K, V, Cmp, Alloc] source) -> void;          # moves non-conflicting nodes, no allocation
    $fn:"first_key_value"(&self) -> Option[(&K, &V)];
    $fn:"last_key_value"(&self) -> Option[(&K, &V)];
    $fn:"pop_first"(&mut self) -> Option[(K, V)];
    $fn:"pop_last"(&mut self) -> Option[(K, V)];
    $fn:"extract_if"(&mut self, $fn(&K, &mut V) -> bool pred) -> $list[(K, V)];
    $fn:"size"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
    $fn:"clear"(&mut self) -> void;
    $fn:"swap"(&mut self, &mut OrderedMap[K, V, Cmp, Alloc] other) -> void;           # O(1)
}

$class: "OrderedSet"[T, Cmp <- LessCmp[T], Alloc <- DefaultAllocator[T]] {
    $field: *void root_node;
    $field: u64 node_count;

    $fn:"new"() -> OrderedSet[T, Cmp, Alloc];
    $fn:"insert"(&mut self, T key) -> (BidirIter[T], bool);
    $fn:"contains"(&self, &T key) -> bool;
    $fn:"find"(&self, &T key) -> Option[&T];
    $fn:"lower_bound"(&self, &T key) -> BidirIter[T];
    $fn:"upper_bound"(&self, &T key) -> BidirIter[T];
    $fn:"equal_range"(&self, &T key) -> (BidirIter[T], BidirIter[T]);
    $fn:"erase"(&mut self, &T key) -> u64;
    $fn:"extract"(&mut self, &T key) -> Option[NodeHandle[T, $void]];
    $fn:"merge"(&mut self, &mut OrderedSet[T, Cmp, Alloc] source) -> void;
    $fn:"size"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
}

$class: "OrderedMultiMap"[K, V, Cmp <- LessCmp[K], Alloc <- DefaultAllocator[(K, V)]] {
    $fn:"insert"(&mut self, K key, V value) -> BidirIter[(K, V)];          # always inserts, after existing equal keys (stable)
    $fn:"equal_range"(&self, &K key) -> (BidirIter[(K, V)], BidirIter[(K, V)]);
    $fn:"count"(&self, &K key) -> u64;                                     # O(log n + count)
    $fn:"erase"(&mut self, &K key) -> u64;                                 # removes all equal keys
}
$class: "OrderedMultiSet"[T, Cmp <- LessCmp[T], Alloc <- DefaultAllocator[T]] {
    $fn:"insert"(&mut self, T key) -> BidirIter[T];
    $fn:"count"(&self, &T key) -> u64;
    $fn:"equal_range"(&self, &T key) -> (BidirIter[T], BidirIter[T]);
    $fn:"erase"(&mut self, &T key) -> u64;
}
```

**Comparator contract**: `Cmp` must be a strict weak ordering. A violating comparator is a logic error that is memory-safe (no out-of-bounds, no double drop); lookups may then miss and the debug profile reports `ERR_ITER_BAD_COMPARATOR` (see the iterators doc). Float keys require `total_cmp` (`LessCmp[OrderedFloat[f64]]`); `f64` itself is not `Comparable`. **Key mutation**: keys are immutable through iterators (`const K`); only `extract` plus `NodeHandle::key_mut` allows changing a key without reallocation.

---

# 4. UNORDERED ASSOCIATIVE CONTAINERS (`$std::stl::unordered`)

High-throughput SIMD-probed SwissTable containers implementing `<unordered_map>` and `<unordered_set>` with average $O(1)$ lookup, configurable `max_load_factor` (default `0.875`), and bucket inspection interfaces. A "bucket" is a 16-slot control group; `bucket_count()` is a power of two times 16 (not a chain count as in libstdc++), and the bucket interface (`bucket`, `bucket_size`) exists for source parity and returns group indices. Hashing defaults to `DefaultHash[K]` = SipHash-1-3 with a per-table random key ([`std-hash-library.md`](std-hash-library.md) `DefaultBuildHasher`): iteration order is therefore unspecified and differs between runs, as in Rust and Python 3.3+ for `str` keys.

```vetra
$class: "UnorderedMap"[K: Hashable + Equatable, V, HashFn <- DefaultHash[K], Eq <- EqualTo[K], Alloc <- DefaultAllocator[(K, V)]] {
    $field: $buf[SwissTableControlByte] ctrl_bytes;
    $field: $buf[(K, V)] slots;
    $field: u64 bucket_cnt;
    $field: u64 elem_cnt;
    $field: f32 max_load;

    $fn:"new"() -> UnorderedMap[K, V, HashFn, Eq, Alloc];
    $fn:"with_buckets"(u64 n) -> UnorderedMap[K, V, HashFn, Eq, Alloc];
    $fn:"with_hasher"(HashFn h) -> UnorderedMap[K, V, HashFn, Eq, Alloc];
    $fn:"insert"(&mut self, K key, V value) -> (ForwardIter[(K, V)], bool);
    $fn:"insert_or_assign"(&mut self, K key, V value) -> (ForwardIter[(K, V)], bool);
    $fn:"try_emplace"(&mut self, K key, *args) -> (ForwardIter[(K, V)], bool);
    $fn:"find"(&self, &K key) -> Option[&V];
    $fn:"find_mut"(&mut self, &K key) -> Option[&mut V];
    $fn:"find_by"[Q](&self, &Q key) -> Option[&V];                  # heterogeneous lookup (transparent hasher + eq)
    $fn:"contains"(&self, &K key) -> bool;
    $fn:"count"(&self, &K key) -> u64;
    $fn:"erase"(&mut self, &K key) -> u64;
    $fn:"extract"(&mut self, &K key) -> Option[(K, V)];
    $fn:"merge"(&mut self, &mut UnorderedMap[K, V, HashFn, Eq, Alloc] source) -> void;
    $fn:"reserve"(&mut self, u64 count) -> void;
    $fn:"reserve_async"(&mut self, u64 count) -> $handle[Result[$void, StlError]];     # ASYNC for far-tier tables
    $fn:"rehash"(&mut self, u64 count) -> void;
    $fn:"load_factor"(&self) -> f32;
    $fn:"max_load_factor"(&self) -> f32;
    $fn:"set_max_load_factor"(&mut self, f32 ml) -> void;                              # 0.1..=0.95 else ERR_STL_INVALID_ARGUMENT
    $fn:"bucket_count"(&self) -> u64;
    $fn:"bucket"(&self, &K key) -> u64;
    $fn:"size"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
    $fn:"clear"(&mut self) -> void;                                                    # keeps capacity
}

$class: "UnorderedMultiMap"[K: Hashable + Equatable, V] {
    $fn:"insert"(&mut self, K key, V value) -> ForwardIter[(K, V)];
    $fn:"equal_range"(&self, &K key) -> (ForwardIter[(K, V)], ForwardIter[(K, V)]);    # equal keys are contiguous in iteration
    $fn:"count"(&self, &K key) -> u64;
    $fn:"erase"(&mut self, &K key) -> u64;
}

$class: "UnorderedSet"[T: Hashable + Equatable] {
    $fn:"insert"(&mut self, T key) -> (ForwardIter[T], bool);
    $fn:"contains"(&self, &T key) -> bool;
    $fn:"erase"(&mut self, &T key) -> u64;
    $fn:"rehash"(&mut self, u64 count) -> void;
    $fn:"reserve"(&mut self, u64 count) -> void;
    $fn:"union_with"(&self, &UnorderedSet[T] other) -> UnorderedSet[T];
    $fn:"intersection"(&self, &UnorderedSet[T] other) -> UnorderedSet[T];
    $fn:"difference"(&self, &UnorderedSet[T] other) -> UnorderedSet[T];
    $fn:"is_subset"(&self, &UnorderedSet[T] other) -> bool;
}

$class: "UnorderedMultiSet"[T: Hashable + Equatable] {
    $fn:"insert"(&mut self, T key) -> ForwardIter[T];
    $fn:"count"(&self, &T key) -> u64;
}

$class: "UnorderedNodeMap"[K: Hashable + Equatable, V] {      # reference/pointer-stable alternative (node-based: libstdc++/MSVC behaviour)
    $fn:"insert"(&mut self, K key, V value) -> (ForwardIter[(K, V)], bool);
    $fn:"find"(&self, &K key) -> Option[&V];
    $fn:"erase"(&mut self, &K key) -> u64;
}
```

`UnorderedNodeMap` allocates one node per element (16 B overhead plus allocation) and guarantees that references to elements survive rehash; use it only when pointer stability is a contract (intrusive indexes, `Span`s into values). Insertion into a flat `UnorderedMap` may rehash: at load factor `> max_load` the table doubles, `O(n)` for that call, amortised `O(1)`; a rehash invalidates all iterators, references and pointers.

---

# 5. FLAT ASSOCIATIVE CONTAINERS (`$std::stl::flat` — `<flat_map>`, `<flat_set>`)

Sorted-vector associative containers (C++23 `std::flat_map` / `flat_set`): keys and values in two contiguous `Vector`s (`FlatOrderedMap`) or one (`FlatOrderedSet`). Lookup `O(log n)` with excellent cache behaviour; insert/erase `O(n)` (memmove); iterators and references are invalidated by any mutation. Ideal for small, read-mostly tables and for `from_sorted_unique` bulk loads.

```vetra
$class: "FlatOrderedMap"[K, V, Cmp <- LessCmp[K], Alloc <- DefaultAllocator[K]] {
    $fn:"new"() -> FlatOrderedMap[K, V, Cmp, Alloc];
    $fn:"from_sorted_unique"($list[K] keys, $list[V] values) -> Result[FlatOrderedMap[K, V, Cmp, Alloc], StlError];   # ERR_STL_INVALID_ARGUMENT on unsorted/dup
    $fn:"insert"(&mut self, K key, V value) -> (u64, bool);
    $fn:"find"(&self, &K key) -> Option[&V];
    $fn:"lower_bound"(&self, &K key) -> u64;                       # index
    $fn:"erase"(&mut self, &K key) -> u64;
    $fn:"keys"(&self) -> Span[K, dynamic_extent];
    $fn:"values"(&self) -> Span[V, dynamic_extent];
    $fn:"extract"(&mut self) -> ($list[K], $list[V]);              # moves the containers out (C++23 extract())
    $fn:"replace"(&mut self, $list[K] keys, $list[V] values) -> Result[$void, StlError];
}
$class: "FlatOrderedSet"[T, Cmp <- LessCmp[T], Alloc <- DefaultAllocator[T]] {
    $fn:"new"() -> FlatOrderedSet[T, Cmp, Alloc];
    $fn:"from_sorted_unique"($list[T] items) -> Result[FlatOrderedSet[T, Cmp, Alloc], StlError];
    $fn:"insert"(&mut self, T key) -> (u64, bool);
    $fn:"contains"(&self, &T key) -> bool;
    $fn:"erase"(&mut self, &T key) -> u64;
}
```
Not provided: `flat_multimap`/`flat_multiset` aliases are available as `FlatOrderedMap::new_multi()` constructors (duplicate keys allowed, insertion after the equal range).

---

# 6. CONTAINER ADAPTORS (`$std::stl::adaptor` — `<stack>`, `<queue>`)

Policy-restricted wrappers layered atop sequence containers (`ChunkedDeque`, `Vector`, `DoublyList`) enforcing LIFO, FIFO, or Heap Priority order. The wrapped container is public through `inner()`/`into_inner()` for bulk inspection (C++ exposes it only through inheritance hacks):

```vetra
# LIFO Stack Adaptor (<stack>)
$class: "StackAdaptor"[T, Container <- ChunkedDeque[T]] {
    $field: Container c;

    $fn:"new"() -> StackAdaptor[T, Container];
    $fn:"from_container"(Container c) -> StackAdaptor[T, Container];
    $fn:"push"(&mut self, T value) -> void;
    $fn:"pop"(&mut self) -> Option[T];
    $fn:"try_pop"(&mut self) -> Result[T, StlError];                # ERR_STL_EMPTY_ADAPTOR_POP
    $fn:"top"(&self) -> Option[&T];
    $fn:"size"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
    $fn:"swap"(&mut self, &mut StackAdaptor[T, Container] other) -> void;
}

# FIFO Queue Adaptor (<queue>)
$class: "FifoQueue"[T, Container <- ChunkedDeque[T]] {
    $field: Container c;

    $fn:"new"() -> FifoQueue[T, Container];
    $fn:"push"(&mut self, T value) -> void;
    $fn:"pop"(&mut self) -> Option[T];
    $fn:"try_pop"(&mut self) -> Result[T, StlError];                # ERR_STL_EMPTY_ADAPTOR_POP
    $fn:"front"(&self) -> Option[&T];
    $fn:"back"(&self) -> Option[&T];
    $fn:"size"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
}

# Binary Heap Priority Queue (<queue>::priority_queue)
$class: "PriorityQueue"[T, Container <- Vector[T], Cmp <- LessCmp[T]] {
    $field: Container c;
    $field: Cmp comp;

    $fn:"new"() -> PriorityQueue[T, Container, Cmp];                # max-heap for LessCmp (C++ default); use GreaterCmp for a min-heap
    $fn:"from_vec"(Container items) -> PriorityQueue[T, Container, Cmp];     # O(n) bottom-up heapify (Floyd)
    $fn:"push"(&mut self, T value) -> void;                         # O(log n) sift-up
    $fn:"pop"(&mut self) -> Option[T];                              # O(log n) sift-down (Floyd hole technique: ~log n comparisons)
    $fn:"try_pop"(&mut self) -> Result[T, StlError];
    $fn:"top"(&self) -> Option[&T];
    $fn:"peek_mut"(&mut self) -> Option[PeekMut[T, Container, Cmp]];        # guard: re-sifts on drop
    $fn:"into_sorted_vec"(self) -> Container;                       # ascending, O(n log n) heapsort
    $fn:"append"(&mut self, &mut PriorityQueue[T, Container, Cmp] other) -> void;
    $fn:"size"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
}
```
`PriorityQueue` is **not stable** (equal-priority items pop in unspecified order); pair the priority with a monotone sequence number if FIFO tie-breaking is needed. Adaptors over `FlatOrderedSet`-style `flat_*` containers are not adaptors in Vetra: they are the types of Section 5.

---

# 7. BITSET, SPAN & MULTIDIMENSIONAL VIEW (`$std::stl::special`)

## 7.1 Dense Boolean Bit Vector: `BitSet[N: u64]` (`<bitset>`)
Compresses `N` boolean values (`bool`/`$bool`) at **1 bit per element** (`ceil(N / 64)` `u64` words) with hardware `POPCNT`, `TZCNT`, and AVX-512 bitwise ops. Bits above `N` in the last word are always zero (invariant maintained by every mutator):

```vetra
$struct: BitSet[N: u64] {
    $arr[u64, ((N + 63) // 64)]: words;

    $fn:"new"() -> BitSet[N];
    $fn:"from_u64"(u64 mask) -> BitSet[N];
    $fn:"from_string"(&str s, char8 zero_ch <- '0', char8 one_ch <- '1') -> Result[BitSet[N], StlError];   # ERR_STL_INVALID_ARGUMENT (bad char / length > N)
    $fn:"test"(&self, u64 pos) -> Result[bool, StlError];           # ERR_STL_OUT_OF_RANGE for pos >= N
    $fn:"get"(&self, u64 pos) -> bool;                              # unchecked in release, debug assert
    $fn:"all"(&self) -> bool;
    $fn:"any"(&self) -> bool;
    $fn:"none"(&self) -> bool;
    $fn:"count"(&self) -> u64;                # Hardware POPCNT sum of true bits
    $fn:"size"(&self) -> u64 { $ret N; }
    $fn:"set"(&mut self, u64 pos, bool value <- true) -> &mut BitSet[N];
    $fn:"reset"(&mut self, u64 pos) -> &mut BitSet[N];
    $fn:"reset_all"(&mut self) -> &mut BitSet[N];
    $fn:"flip"(&mut self, u64 pos) -> &mut BitSet[N];
    $fn:"flip_all"(&mut self) -> &mut BitSet[N];
    $fn:"and_with"(&mut self, &BitSet[N] o) -> &mut BitSet[N];      # operators & | ^ ~ << >> are overloaded: `a & b`, `a << 3`
    $fn:"or_with"(&mut self, &BitSet[N] o) -> &mut BitSet[N];
    $fn:"xor_with"(&mut self, &BitSet[N] o) -> &mut BitSet[N];
    $fn:"shift_left"(&mut self, u64 n) -> &mut BitSet[N];
    $fn:"shift_right"(&mut self, u64 n) -> &mut BitSet[N];
    $fn:"find_first"(&self) -> Option[u64];                         # TZCNT scan, like libstdc++ _Find_first
    $fn:"find_next"(&self, u64 pos) -> Option[u64];                 # first set bit > pos
    $fn:"iter_ones"(&self) -> BitIter;
    $fn:"to_u64"(&self) -> Result[u64, StlError];                   # ERR_STL_BITSET_OVERFLOW if N > 64 and a bit >= 64 is set
    $fn:"to_string"(&self, char8 zero_ch <- '0', char8 one_ch <- '1') -> string;      # MSB first
}
```

## 7.2 Non-Owning Contiguous Borrow View: `Span[T, Extent: u64 <- dynamic_extent]` (`<span>`)
Zero-allocation `{ ptr, len }` slice validated statically by `$borrow_checker` (static-extent spans are a bare pointer):

```vetra
$const: u64 dynamic_extent <- 0xFFFFFFFF_FFFFFFFF;

$struct: Span[T, Extent: u64 <- dynamic_extent] {
    $field: *const T data_ptr;
    $field: u64 elem_count;

    $fn:"size"(&self) -> u64;
    $fn:"size_bytes"(&self) -> u64;
    $fn:"empty"(&self) -> bool;
    $fn:"front"(&self) -> Option[&T];
    $fn:"back"(&self) -> Option[&T];
    $fn:"at"(&self, u64 idx) -> Result[&T, StlError];
    $fn:"first"(&self, u64 count) -> Span[T, dynamic_extent];
    $fn:"last"(&self, u64 count) -> Span[T, dynamic_extent];
    $fn:"subspan"(&self, u64 offset, u64 count <- dynamic_extent) -> Result[Span[T, dynamic_extent], StlError];   # ERR_STL_OUT_OF_RANGE
    $fn:"as_bytes"(&self) -> Span[u8, dynamic_extent];              # T: Plain
    $fn:"as_writable_bytes"(&mut self) -> Span[u8, dynamic_extent];
    $fn:"iter"(&self) -> ContiguousIter[T];
}
```
A `Span` is `Copy`; lifetime is tied to the owner by the borrow checker (a `Vector` cannot be resized while a `Span` into it is live: `E0502`).

## 7.3 `Mdspan[T, Rank]` (`<mdspan>`)
Multidimensional non-owning view with a layout policy (`LayoutRight` = row-major default, `LayoutLeft` = column-major, `LayoutStride`): `Mdspan[T, 2]::new(&data, [rows, cols])`, `at([i, j])`, `extent(k)`, `stride(k)`, `submdspan`. It is the same view type that `$mat`/`$tensor` expose as `as_mdspan()` ([`containers-vector,matrix,tensor-and-polynomials.md`](../../conventions/containers-vector,matrix,tensor-and-polynomials.md)); out-of-range indices return `ERR_STL_OUT_OF_RANGE`.

---

# 8. ALLOCATORS, COMPARATORS & HASHERS (`$std::stl::alloc`)

## 8.1 Allocator model
`Alloc[T]` is a trait `{ $fn:"allocate"(&mut self, u64 n) -> Result[*mut T, CollectionError]; $fn:"deallocate"(&mut self, *mut T p, u64 n) -> void; $fn:"is_equal"(&self, &Self other) -> bool; }`. `DefaultAllocator[T]` is the zero-sized `$vmem_default` (tier `$tier2_dram`) adaptor. `ArenaAllocator` (bump, frees everything at once) and `PoolAllocator[T]` (fixed-size free list, `O(1)` allocate/deallocate) cover the C++ `pmr::monotonic_buffer_resource` / `pool_resource` use cases. Allocator propagation follows the rule: allocators propagate on move, never on copy-assign/swap; two containers with unequal allocators cannot be swapped/spliced/merged in `O(1)` (`ERR_STL_ALLOCATOR_MISMATCH` for `try_*` forms).

## 8.2 Comparators and equality
`LessCmp[T]`, `GreaterCmp[T]`, `EqualTo[T]`, `Reverse[Cmp]`; `Cmp` is any `$fn(&T, &T) -> bool` strict weak order or a type implementing `Comparator[T]`. `TotalCmp` orders floats by `total_cmp` (`-NaN < -inf < ... -0 < +0 < ... < inf < +NaN`).

## 8.3 Transparent (heterogeneous) lookup
A comparator or hasher marked `$transparent` makes `find_by[Q]` / `contains_by[Q]` accept a borrowed key type `Q` without constructing a `K` (e.g. look up `OrderedMap[string, V]` by `&str`, avoiding a heap allocation). Requirement: `Q: Comparable[K]` (ordered) or `Q: Hashable + Equatable[K]` with hash equality `hash(Q) == hash(K)` for equal values; a violation is a logic error (lookup misses), not memory-unsafe.

---

# 9. FORMAL STATE MACHINE: STL ITERATOR INVALIDATION & REALLOCATION ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.
- The FSM is the debug-profile model behind the iterator-epoch check: each container carries an `iter_epoch: u64` bumped on every invalidating operation; iterators copy the epoch at creation and compare on use (`ERR_ITER_INVALIDATED`, see the iterators doc). It costs one load and compare in `dev`, nothing in `release`.

```vetra
$struct: $state_stl_empty          { $id: 0; $name: "STL_CONTAINER_EMPTY"; }
$struct: $state_stl_populated      { $id: 1; $name: "STL_CONTAINER_POPULATED"; $iter_epoch: uint64; }
$struct: $state_stl_reallocating   { $id: 2; $name: "STL_CAPACITY_REALLOCATING"; }
$struct: $state_stl_it_invalidated { $id: 3; $name: "STL_ITERATORS_INVALIDATED"; }
$struct: $state_stl_moved_from     { $id: 4; $name: "STL_MOVED_FROM_EMPTY"; }
$struct: $state_stl_span_borrowed  { $id: 5; $name: "STL_SPAN_BORROW_LOCKED"; }

$stmac: ($name <- "stl_iterator_invalidation_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_stl_empty;

    $transition: ($from <- &$state_stl_empty, $to <- &$state_stl_populated, $guard <- (elem_inserted == true)) {
        $current_state <- &$state_stl_populated;
    }
    $transition: ($from <- &$state_stl_populated, $to <- &$state_stl_reallocating, $guard <- (size_eq_capacity == true)) {
        $current_state <- &$state_stl_reallocating;
    }
    $transition: ($from <- &$state_stl_reallocating, $to <- &$state_stl_it_invalidated, $guard <- (contig_ptr_changed == true)) {
        $current_state <- &$state_stl_it_invalidated;
    }
    $transition: ($from <- &$state_stl_it_invalidated, $to <- &$state_stl_populated, $guard <- (epoch_bumped == true)) {
        $current_state <- &$state_stl_populated;
    }
    $transition: ($from <- &$state_stl_populated, $to <- &$state_stl_moved_from, $guard <- (ownership_moved == true)) {
        $current_state <- &$state_stl_moved_from;
    }
    $transition: ($from <- &$state_stl_populated, $to <- &$state_stl_span_borrowed, $guard <- (as_span_borrowed == true)) {
        $current_state <- &$state_stl_span_borrowed;
    }
}
```

---

# 10. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { dynamic_extent },
    $enum:  { RbColor, StlError },
    $struct: { StaticArray, BitSet, Span, Mdspan, NodeHandle, ListNode, ForwardNode, $state_stl_empty, $state_stl_populated, $state_stl_reallocating, $state_stl_it_invalidated, $state_stl_moved_from, $state_stl_span_borrowed },
    $obj:   { Vector, DoublyList, ForwardList, ChunkedDeque, OrderedMap, OrderedMultiMap, OrderedSet, OrderedMultiSet, UnorderedMap, UnorderedMultiMap, UnorderedSet, UnorderedMultiSet, UnorderedNodeMap, FlatOrderedMap, FlatOrderedSet, StackAdaptor, FifoQueue, PriorityQueue, ArenaAllocator, PoolAllocator, DefaultAllocator },
    $trait: { Alloc, Comparator },
    $stmac: { stl_iterator_invalidation_fsm }
}
```

---

# 11. EXTENDED API REFERENCE: COMPLEXITY, INVALIDATION, ERRORS & THREAD-SAFETY

## 11.1 Complexity summary

| Operation | `Vector` | `ChunkedDeque` | `DoublyList` | `OrderedMap` | `UnorderedMap` | `FlatOrderedMap` |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| index / `at` | O(1) | O(1) | O(n) | - | - | O(1) by position |
| push/pop back | O(1) amort. | O(1) | O(1) | - | - | - |
| push/pop front | O(n) | O(1) | O(1) | - | - | - |
| insert at middle | O(n) | O(min(i, n-i)) | O(1) given iterator | O(log n) | - | O(n) |
| find by key | O(n) | O(n) | O(n) | O(log n) | O(1) avg | O(log n) |
| iterate | O(n) contiguous | O(n) | O(n) pointer chase | O(n) in order | O(capacity/16 + n) | O(n) contiguous |
| memory / element | 0 B | ~0 B + block slack | 16 B | 24 B + alloc | ~1 B ctrl + load slack | 0 B |

## 11.2 Iterator & Reference Invalidation Matrix

| Container | On Insert / Push (no rehash/realloc) | On Realloc / Rehash | On Erase | Pointer Stability? |
| :--- | :--- | :--- | :--- | :---: |
| `Vector[T]` | Iterators `>= pos` invalidated | All iterators & refs invalidated | Iterators `>= pos` invalidated | No |
| `StaticArray[T, N]` | Never reallocates | n/a | n/a | Yes |
| `DoublyList[T]` / `ForwardList[T]` | None invalidated | n/a | Only erased element | Yes |
| `ChunkedDeque[T]` | End push: iterators invalidated, **refs valid**; middle insert invalidates all | n/a | End erase: only erased; middle erase invalidates all | Yes (ends) |
| `OrderedMap` / `OrderedSet` (+multi) | None invalidated | n/a | Only erased element | Yes |
| `UnorderedMap` / `UnorderedSet` | None invalidated (no growth) | All iterators invalidated (**refs invalidated on flat SwissTable**) | Only erased element | No (flat) |
| `UnorderedNodeMap` | None invalidated | iterators invalidated, **refs valid** | Only erased element | Yes |
| `FlatOrderedMap` / `Set` | All at/after pos | all | All at/after pos | No |

## 11.3 Edge Cases & the `StlError` enum

The legacy ordinals `ERR_STL_001`..`ERR_STL_006` are named variants of one registered enum (ordinals are names only, error doc 8.9):

```vetra
@error_band("E14080..E14099")
$enum: StlError : u16 {
    ERR_STL_OUT_OF_RANGE            = 14080,   # legacy ERR_STL_001
    ERR_STL_LENGTH_ERROR            = 14081,   # legacy ERR_STL_002
    ERR_STL_BITSET_OVERFLOW         = 14082,   # legacy ERR_STL_003
    ERR_STL_INVALID_ITERATOR_RANGE  = 14083,   # legacy ERR_STL_004
    ERR_STL_ALLOCATOR_MISMATCH      = 14084,   # legacy ERR_STL_005
    ERR_STL_EMPTY_ADAPTOR_POP       = 14085,   # legacy ERR_STL_006
    ERR_STL_INVALID_ARGUMENT        = 14086    # bad load factor, bitset string char, unsorted from_sorted_unique, rank mismatch
}
```

| Legacy | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_STL_001` | `ERR_STL_OUT_OF_RANGE` | `at(idx)`, `Span.subspan`, `BitSet.test`, `Mdspan.at` beyond bounds |
| `ERR_STL_002` | `ERR_STL_LENGTH_ERROR` | `reserve()` / `resize()` exceeds `max_size()` |
| `ERR_STL_003` | `ERR_STL_BITSET_OVERFLOW` | `BitSet[N].to_u64()` called with high bits set (`>= 64`) |
| `ERR_STL_004` | `ERR_STL_INVALID_ITERATOR_RANGE` | `erase_range(first, last)` with `first > last` or foreign iterator |
| `ERR_STL_005` | `ERR_STL_ALLOCATOR_MISMATCH` | `DoublyList.splice` / `merge` with unequal stateful allocators |
| `ERR_STL_006` | `ERR_STL_EMPTY_ADAPTOR_POP` | `try_pop` on empty `StackAdaptor` / `FifoQueue` / `PriorityQueue` |

- **`BitSet[N].to_u64()`**: returns `Err(ERR_STL_BITSET_OVERFLOW)` if `N > 64` and any bit at index `>= 64` is `1`.
- **`Span[T, Extent]`**: `at(idx)` and `subspan(offset, count)` validate `offset <= size()` and `offset + count <= size()` (`ERR_STL_OUT_OF_RANGE` on OOB); `$borrow_checker` statically forbids mutating the owning `Vector` while a `Span` borrow is live.
- **`DoublyList.splice`**: `O(1)` pointer relink when `self` and `other` share an equal allocator (`is_equal == true`); falls back to element-wise move or `ERR_STL_ALLOCATOR_MISMATCH` (`try_splice`) if allocators differ.
- **Allocation failure** in infallible forms follows the process OOM policy (error doc 2.8: `$panic` with `CollectionError::ERR_COLL_ALLOC`); `try_reserve`/`try_*` forms return it as `Err`.
- **Zero-sized `T`**: `Vector[()]` never allocates; `capacity()` is `u64::MAX`; `StaticArray[(), N]` has size 0.

## 11.4 Thread-Safety, Parity & Test Guidance

- **Thread-safety**: all `$std::stl` containers are `Send` (when `T`/`K`/`V`/`Alloc` are `Send`) and `Sync` for shared `&self` reads; concurrent mutation requires external synchronization. Lock-free alternatives live in [`std-collections-library.md`](std-collections-library.md) (`ConcurrentHashMap`, `RingBuffer`).
- **Determinism**: ordered containers iterate in key order (deterministic); `UnorderedMap`/`Set` iteration order is unspecified and randomised per table unless built with `with_hasher(DefaultBuildHasher::with_key(k0, k1))` (reproducible tests).

---

# 12. WORKED EXAMPLES

## 12.1 Basic usage
```vetra
at $env:$path::$default <- "std.stl" get { "Vector", "UnorderedMap", "BitSet", "Span", "PriorityQueue" }

$fn:"stl_containers_demo"() -> void {
    $var: Vector[i32] nums <- Vector[i32].with_capacity(64);
    nums.push_back(42);
    nums.push_back(7);

    $var: Span[i32] view <- nums.as_span();
    $var: BitSet[128] feature_flags <- BitSet[128].new();
    feature_flags.set(3, true);
    feature_flags.set(17, true);
    $var: u64 enabled_cnt <- feature_flags.count();  # 2

    $var: UnorderedMap[string, u32] routes <- UnorderedMap[string, u32].new();
    routes.insert("/health", 200);
}
```

## 12.2 O(1) LRU cache: `UnorderedMap` index over a `DoublyList` with `splice`
```vetra
at $env:$path::$default <- "std.stl" get { "DoublyList", "UnorderedMap", "StlError" }

$struct: LruCache[K: Hashable + Equatable + Clone, V] {
    DoublyList[(K, V)] order;                       # front = most recent
    UnorderedMap[K, BidirIter[(K, V)]] index;       # list iterators stay valid across splice (pointer-stable nodes)
    u64 cap;
}

$fn:"lru_get"[K: Hashable + Equatable + Clone, V](&mut LruCache[K, V] c, &K key) -> Option[&V] {
    $match: (c.index.find(key)) {
        Some(it) => {
            c.order.splice_one(c.order.begin(), &mut c.order, *it);    # same-list splice: O(1) move to front
            $ret Some(&c.order.front().unwrap().1);
        },
        None => { $ret None; }
    }
}

$fn:"lru_put"[K: Hashable + Equatable + Clone, V](&mut LruCache[K, V] c, K key, V val) -> void {
    $if (c.index.contains(&key)) { c.index.erase(&key); }      # simplified: erase stale list node via stored iterator in real code
    c.order.push_front((key.clone(), val));
    c.index.insert(key, c.order.begin());
    $if (c.order.size() > c.cap) {
        $var: (K, V) old <- c.order.pop_back().unwrap();
        c.index.erase(&old.0);
    }
}
```

## 12.3 Interval lookup with `OrderedMap.lower_bound`
```vetra
at $env:$path::$default <- "std.stl" get { "OrderedMap" }

# Non-overlapping [start, end) intervals keyed by start; returns the owner of `point`.
$fn:"owner_of"(&OrderedMap[u64, (u64, u32)] ivs, u64 point) -> Option[u32] {
    $var: BidirIter[(u64, (u64, u32))] it <- ivs.upper_bound(&point);       # first start > point
    $if (it == ivs.begin()) { $ret None; }
    it.prev();                                                               # candidate interval starting at or before point
    $var: (u64, u32) v <- it.value();                                        # (end, owner)
    if (point < v.0) { $ret Some(v.1); }
    $ret None;
}
```

## 12.4 Dijkstra with `PriorityQueue` as a min-heap
```vetra
at $env:$path::$default <- "std.stl" get { "PriorityQueue", "GreaterCmp", "Vector" }

$fn:"dijkstra"(&Vector[Vector[(u32, u64)]] adj, u32 src) -> Vector[u64] {
    $var: Vector[u64] dist <- Vector[u64].from_fill(adj.size(), 0xFFFFFFFFFFFFFFFFu64);
    $var: PriorityQueue[(u64, u32), Vector[(u64, u32)], GreaterCmp[(u64, u32)]] pq <- PriorityQueue.new();
    *dist.at_mut(src as u64).unwrap() <- 0u64;
    pq.push((0u64, src));
    while (!pq.empty()) {
        $var: (u64, u32) top <- pq.pop().unwrap();
        $if (top.0 > *dist.at(top.1 as u64).unwrap()) { continue; }      # stale entry (lazy deletion)
        for (e in adj.at(top.1 as u64).unwrap().iter()) {
            $var: u64 nd <- top.0 + e.1;
            $if (nd < *dist.at(e.0 as u64).unwrap()) {
                *dist.at_mut(e.0 as u64).unwrap() <- nd;
                pq.push((nd, e.0));
            }
        }
    }
    $ret dist;
}
```

## 12.5 Sieve of Eratosthenes with `BitSet`
```vetra
at $env:$path::$default <- "std.stl" get { "BitSet" }

$fn:"count_primes_below_1m"() -> u64 {
    $var: BitSet[1000000] composite <- BitSet[1000000].new();
    for ($var: u64 i <- 2u; i * i < 1000000u; i++) {
        $if (!composite.get(i)) {
            for ($var: u64 j <- i * i; j < 1000000u; j <- j + i) { composite.set(j, true); }
        }
    }
    $ret 1000000u - 2u - composite.count();           # 78498
}
```

---

# 13. PARITY & MIGRATION (C++ / JAVA / PYTHON / RUST -> VETRA)

| Feature | C++ STL | Python | Rust | Java | Vetra (`$std::stl`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Dynamic array | `std::vector` | `list` | `Vec<T>` | `ArrayList` | `Vector[T, A]` |
| Fixed array | `std::array` | `tuple` / `array.array` | `[T; N]` | `T[]` | `StaticArray[T, N]` |
| Node list / Deque | `std::list`, `std::deque` | `collections.deque` | `LinkedList`, `VecDeque` | `LinkedList`, `ArrayDeque` | `DoublyList`, `ChunkedDeque` |
| Singly-linked list | `std::forward_list` | - | - | - | `ForwardList` |
| Ordered tree map | `std::map`, `std::set`, `multimap`, `multiset` | `sortedcontainers` | `BTreeMap`, `BTreeSet` | `TreeMap`, `TreeSet` | `OrderedMap`, `OrderedSet` (+multi) |
| Hash map | `std::unordered_map` | `dict`, `set` | `HashMap`, `HashSet` | `HashMap`, `HashSet` | `UnorderedMap`, `UnorderedSet` (+multi, node-based) |
| Flat map/set | `std::flat_map` (C++23) | - | `Vec<(K,V)>` sorted | - | `FlatOrderedMap`, `FlatOrderedSet` |
| Adaptors | `stack`, `queue`, `priority_queue` | `queue.LifoQueue`, `heapq` | `BinaryHeap` | `ArrayDeque`, `PriorityQueue` | `StackAdaptor`, `FifoQueue`, `PriorityQueue` |
| Bitset & Span | `std::bitset`, `std::span` | `int` bitmask, `memoryview` | `bitvec`, `&[T]` | `BitSet`, `MemorySegment` | `BitSet[N]`, `Span[T]` |
| mdspan | `std::mdspan` (C++23) | `numpy` views | `ndarray` views | - | `Mdspan[T, R]` |
| `vector<bool>` | proxy specialisation | `list[bool]` | `Vec<bool>` | `BitSet` | `Vector[bool]` (byte each), `BitSet[N]`, `BitVec` |
| Node handles | `extract` / `insert(node_type&&)` | - | `entry` API | - | `extract` / `insert_node` |
| `std::valarray`, `std::hive`, `std::inplace_vector` | `<valarray>`, `<hive>`, `<inplace_vector>` | - | `smallvec`/`arrayvec` | - | N-A here: `ArrayVec`/`SmallVec` in [`std-collections-library.md`](std-collections-library.md), `Slab` for hive-like stable-handle storage, numerics in the math docs |

---

# 14. TESTS & BENCHMARKS (`$test:` / `$bench:`)

- **Invalidation tests**: for each row of the invalidation matrix, take an iterator/reference, perform the operation, and assert (`dev` profile) that the matrix prediction (`ERR_ITER_INVALIDATED` or still valid) holds; run under `--sanitize=address` so a missed invalidation is caught as use-after-free.
- **Reference model**: drive `OrderedMap` and `UnorderedMap` against each other for 1e6 random operations and compare after each step.
- **Edge cases**: verify `OrderedMap` lower/upper_bound/equal_range on duplicate-adjacent keys and `OrderedMultiMap`; test `BitSet[256]` `count()` (`POPCNT`) and `to_u64()` overflow boundary at bit 64.

```vetra
at $env:$path::$default <- "std.stl" get { "Vector", "OrderedMultiMap", "BitSet", "StlError", "PriorityQueue" }

$test: "vector_growth_doubles_and_preserves_content" {
    $var: Vector[u32] v <- Vector[u32].new();
    for (i in 0..1000u32) { v.push_back(i); }
    $assert(v.size() == 1000u && v.capacity() >= 1000u && v.capacity() <= 2048u);
    $assert(*v.at(999u).unwrap() == 999u32);
    $assert(v.at(1000u) == Err(StlError::ERR_STL_OUT_OF_RANGE));
}

$test: "multimap_equal_range_is_stable" {
    $var: OrderedMultiMap[u32, u32] m <- OrderedMultiMap[u32, u32].new();
    m.insert(1u, 10u); m.insert(1u, 11u); m.insert(2u, 20u); m.insert(1u, 12u);
    $var: $list[u32] vals <- m.equal_range(&1u).collect_values();
    $assert(vals == [10u32, 11u32, 12u32]);
    $assert(m.count(&1u) == 3u);
}

$test: "bitset_to_u64_overflow" {
    $var: BitSet[128] b <- BitSet[128].new();
    b.set(63, true);
    $assert(b.to_u64().is_ok());
    b.set(64, true);
    $assert(b.to_u64() == Err(StlError::ERR_STL_BITSET_OVERFLOW));
}

$test: "priority_queue_pops_in_order" {
    $var: PriorityQueue[u32, Vector[u32], LessCmp[u32]] q <- PriorityQueue.from_vec(Vector[u32].from_list([3u32, 9u32, 1u32, 7u32]));
    $assert(q.pop() == Some(9u32) && q.pop() == Some(7u32));
    $assert(q.try_pop().is_ok());
    $assert(q.try_pop().is_ok());
    $assert(q.try_pop() == Err(StlError::ERR_STL_EMPTY_ADAPTOR_POP));
}

$bench: "vector_push_back_1m"(iterations: 20, warmup: 3) {
    $var: Vector[u64] v <- Vector[u64].new();
    for (i in 0..1_000_000u64) { v.push_back(i); }
    black_box(v.size());
}

$bench: "unordered_map_insert_find_1m"(iterations: 10, warmup: 2) {
    $var: UnorderedMap[u64, u64] m <- UnorderedMap[u64, u64].with_buckets(1u << 21);
    for (i in 0..1_000_000u64) { m.insert(i * 2654435761u, i); }
    $var: u64 acc <- 0u;
    for (i in 0..1_000_000u64) { acc <- acc + *m.find(&(i * 2654435761u)).unwrap(); }
    black_box(acc);
}
```
