# STL-ALIGNED GENERIC CONTAINERS & ADAPTERS STANDARD LIBRARY ($std::stl)

- **NOTE**: This specification defines the complete STL-aligned Standard Containers Library (`$std::stl`, aliased as `$std::containers::stl`) providing idiomatic native equivalents of C++ Standard Library sequence containers (`<vector>`, `<list>`, `<forward_list>`, `<deque>`, `<array>`), ordered associative containers (`<map>`, `<set>`, `multimap`, `multiset`), unordered associative containers (`<unordered_map>`, `<unordered_set>`), container adaptors (`<stack>`, `<queue>`, `priority_queue`), and specialized bit/view containers (`<bitset>`, `<span>`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Bridges cleanly with hardware-native containers in [`std-collections-library.md`](std-collections-library.md) and [`containers-and-constants.md`](../../conventions/containers-and-constants.md), adding full iterator/allocator/comparator generics, `$borrow_checker` safety, and `$@` decorator compatibility. For specialized **graphs, CSR stores, dynamic/persistent/spatial/cryptographic trees, and graph/tree file formats**, see [`std-graph-tree-library.md`](../graphs/std-graph-tree-library.md) and [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md).

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Data Structures Provided | Memory Tier & Backing |
| :--- | :--- | :--- | :--- |
| **`$std::stl::seq`** | `<vector>`, `<list>`, `<forward_list>`, `<deque>`, `<array>` | `Vector[T, A]`, `DoublyList[T, A]`, `ForwardList[T, A]`, `ChunkedDeque[T, A]`, `StaticArray[T, N]` | Stack / `$vmem.$tier2_dram` |
| **`$std::stl::ordered`** | `<map>`, `<set>` (`multimap`, `multiset`) | `OrderedMap[K, V, Cmp, A]`, `OrderedMultiMap`, `OrderedSet[T, Cmp, A]`, `OrderedMultiSet` | `$vmem.$tier2_dram` (RB / B+ Cache Tree) |
| **`$std::stl::unordered`** | `<unordered_map>`, `<unordered_set>` | `UnorderedMap[K, V, H, Eq, A]`, `UnorderedMultiMap`, `UnorderedSet[T, H, Eq, A]`, `UnorderedMultiSet` | `$vmem.$tier2_dram` (SwissTable SIMD) |
| **`$std::stl::adaptor`** | `<stack>`, `<queue>` (`priority_queue`) | `StackAdaptor[T, Ctr]`, `FifoQueue[T, Ctr]`, `PriorityQueue[T, Ctr, Cmp]` | Adapted Container Tier |
| **`$std::stl::special`** | `<bitset>`, `<span>` | `BitSet[N]` (bit-packed `bool`/`$bool`), `Span[T, Extent]` | Stack / Borrowed Fat Slice |

---

# 2. SEQUENCE CONTAINERS (`$std::stl::seq`)

## 1. Dynamic Contiguous Array: `Vector[T, Alloc]` (`<vector>`)
Contiguous heap-backed array with geometric `2x` reallocation, small-buffer awareness, `$borrow_checker` slice safety, and amortized $O(1)$ tail push:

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
    $fn:"reserve"(u64 new_cap) -> void;
    $fn:"shrink_to_fit"() -> void;
    $fn:"resize"(u64 new_size, T fill_val) -> void;
    $fn:"size"() -> u64;
    $fn:"capacity"() -> u64;
    $fn:"empty"() -> bool;

    # Element Access & Mutators
    $fn:"at"(u64 idx) -> Result[&T, string];
    $fn:"at_mut"(u64 idx) -> Result[&mut T, string];
    $fn:"front"() -> Option<&T>;
    $fn:"back"() -> Option<&T>;
    $fn:"data"() -> *const T;
    $fn:"push_back"(T value) -> void;
    $fn:"emplace_back"(*args) -> &mut T;
    $fn:"pop_back"() -> Option<T>;
    $fn:"insert"(u64 pos, T value) -> u64;
    $fn:"erase"(u64 pos) -> u64;
    $fn:"erase_range"(u64 first, u64 last) -> u64;
    $fn:"assign"(u64 count, T value) -> void;
    $fn:"swap"(&mut Vector[T, Alloc] other) -> void;
    $fn:"clear"() -> void;

    # Iterator & View Interop
    $fn:"begin"() -> ContiguousIter[T];
    $fn:"end"() -> ContiguousIter[T];
    $fn:"as_span"() -> Span[T, dynamic_extent];
}
```

## 2. Stack / Fixed-Size Sequence: `StaticArray[T, N: u64]` (`<array>`)
Zero-allocation fixed-capacity sequence stored inline on the stack or inside `$struct`s with compile-time bounds visibility:

```vetra
$struct: StaticArray[T, N: u64] {
    $arr[T, N]: elems;

    $fn:"fill"(T val) -> void;
    $fn:"size"() -> u64 { $ret N; }
    $fn:"empty"() -> bool { $ret N == 0; }
    $fn:"at"(u64 idx) -> Result[&T, string];
    $fn:"front"() -> &T;
    $fn:"back"() -> &T;
    $fn:"data"() -> *const T;
    $fn:"swap"(&mut StaticArray[T, N] other) -> void;
    $fn:"as_span"() -> Span[T, N];
}
```

## 3. Doubly-Linked & Singly-Linked Lists: `DoublyList[T, Alloc]` (`<list>`) & `ForwardList[T, Alloc]` (`<forward_list>`)
Pointer-stable bidirectional and forward node lists supporting constant-time $O(1)$ mid-list splice without moving active elements:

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
    $fn:"push_front"(T val) -> void;
    $fn:"push_back"(T val) -> void;
    $fn:"pop_front"() -> Option<T>;
    $fn:"pop_back"() -> Option<T>;
    $fn:"splice"(BidirIter[T] pos, &mut DoublyList[T, Alloc] other) -> void;
    $fn:"merge"(&mut DoublyList[T, Alloc] other) -> void;
    $fn:"reverse"() -> void;
    $fn:"unique"() -> u64;
    $fn:"sort"() -> void;
    $fn:"remove"(T value) -> u64;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
}

$struct: ForwardNode[T] {
    *mut ForwardNode[T] next_ptr;
    T payload;
}

$class: "ForwardList"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut ForwardNode[T] before_head;

    $fn:"new"() -> ForwardList[T, Alloc];
    $fn:"push_front"(T val) -> void;
    $fn:"pop_front"() -> Option<T>;
    $fn:"insert_after"(ForwardIter[T] pos, T val) -> ForwardIter[T];
    $fn:"erase_after"(ForwardIter[T] pos) -> ForwardIter[T];
    $fn:"splice_after"(ForwardIter[T] pos, &mut ForwardList[T, Alloc] other) -> void;
    $fn:"empty"() -> bool;
}
```

## 4. Segmented Double-Ended Queue: `ChunkedDeque[T, Alloc]` (`<deque>`)
Fixed 64-byte/page block directory offering pointer stability on head/tail growth alongside $O(1)$ indexed random access:

```vetra
$class: "ChunkedDeque"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut *mut T block_map;
    $field: u64 map_capacity;
    $field: u64 start_offset;
    $field: u64 total_size;

    $fn:"new"() -> ChunkedDeque[T, Alloc];
    $fn:"push_front"(T val) -> void;
    $fn:"push_back"(T val) -> void;
    $fn:"pop_front"() -> Option<T>;
    $fn:"pop_back"() -> Option<T>;
    $fn:"at"(u64 idx) -> Result[&T, string];
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"clear"() -> void;
}
```

---

# 3. ORDERED ASSOCIATIVE CONTAINERS (`$std::stl::ordered` — `<map>`, `<set>`)

Balanced tree-backed containers preserving strict weak ordering (`Less[K]` by default) with logarithmic $O(\log N)$ bounds, lower/upper range queries, and bidirectional iteration:

| Container | Uniqueness | Value Type | Core Methods |
| :--- | :---: | :--- | :--- |
| **`OrderedMap[K, V, Cmp, A]`** | Unique Keys | `(const K, V)` | `insert`, `insert_or_assign`, `try_emplace`, `find`, `lower_bound`, `upper_bound`, `equal_range`, `erase`, `contains`, `merge` |
| **`OrderedMultiMap[K, V, Cmp, A]`** | Duplicate Keys Allowed | `(const K, V)` | `emplace`, `equal_range`, `count`, `lower_bound`, `upper_bound`, `erase` |
| **`OrderedSet[T, Cmp, A]`** | Unique Keys | `const T` | `insert`, `emplace`, `find`, `contains`, `lower_bound`, `upper_bound`, `erase`, `extract` |
| **`OrderedMultiSet[T, Cmp, A]`** | Duplicate Keys Allowed | `const T` | `insert`, `count`, `equal_range`, `lower_bound`, `upper_bound`, `erase` |

```vetra
$enum: RbColor : uint8 {
    Red   = 0,
    Black = 1
}

$class: "OrderedMap"[K, V, Cmp <- LessCmp[K], Alloc <- DefaultAllocator[(K, V)]] {
    $field: *void root_node;
    $field: u64 node_count;
    $field: Cmp comparator;

    $fn:"new"() -> OrderedMap[K, V, Cmp, Alloc];
    $fn:"insert"(K key, V value) -> (BidirIter[(K, V)], bool);
    $fn:"insert_or_assign"(K key, V value) -> (BidirIter[(K, V)], bool);
    $fn:"find"(&K key) -> Option<&V>;
    $fn:"find_mut"(&K key) -> Option<&mut V>;
    $fn:"contains"(&K key) -> bool;
    $fn:"lower_bound"(&K key) -> BidirIter[(K, V)];
    $fn:"upper_bound"(&K key) -> BidirIter[(K, V)];
    $fn:"erase"(&K key) -> u64;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
}

$class: "OrderedSet"[T, Cmp <- LessCmp[T], Alloc <- DefaultAllocator[T]] {
    $field: *void root_node;
    $field: u64 node_count;

    $fn:"new"() -> OrderedSet[T, Cmp, Alloc];
    $fn:"insert"(T key) -> (BidirIter[T], bool);
    $fn:"contains"(&T key) -> bool;
    $fn:"lower_bound"(&T key) -> BidirIter[T];
    $fn:"upper_bound"(&T key) -> BidirIter[T];
    $fn:"erase"(&T key) -> u64;
    $fn:"size"() -> u64;
}
```

---

# 4. UNORDERED ASSOCIATIVE CONTAINERS (`$std::stl::unordered`)

High-throughput SIMD-probed SwissTable containers implementing `<unordered_map>` and `<unordered_set>` with average $O(1)$ lookup, configurable `max_load_factor` (default `0.875`), and bucket inspection interfaces:

```vetra
$class: "UnorderedMap"[K: Hashable + Equatable, V, HashFn <- DefaultHash[K], Eq <- EqualTo[K], Alloc <- DefaultAllocator[(K, V)]] {
    $field: $buf[SwissTableControlByte] ctrl_bytes;
    $field: $buf[(K, V)] slots;
    $field: u64 bucket_cnt;
    $field: u64 elem_cnt;
    $field: f32 max_load;

    $fn:"new"() -> UnorderedMap[K, V, HashFn, Eq, Alloc];
    $fn:"with_buckets"(u64 n) -> UnorderedMap[K, V, HashFn, Eq, Alloc];
    $fn:"insert"(K key, V value) -> (ForwardIter[(K, V)], bool);
    $fn:"insert_or_assign"(K key, V value) -> (ForwardIter[(K, V)], bool);
    $fn:"try_emplace"(K key, *args) -> (ForwardIter[(K, V)], bool);
    $fn:"find"(&K key) -> Option<&V>;
    $fn:"contains"(&K key) -> bool;
    $fn:"erase"(&K key) -> u64;
    $fn:"reserve"(u64 count) -> void;
    $fn:"rehash"(u64 count) -> void;
    $fn:"load_factor"() -> f32;
    $fn:"max_load_factor"() -> f32;
    $fn:"set_max_load_factor"(f32 ml) -> void;
    $fn:"bucket_count"() -> u64;
    $fn:"bucket"(&K key) -> u64;
}

$class: "UnorderedMultiMap"[K: Hashable + Equatable, V] {
    $fn:"insert"(K key, V value) -> ForwardIter[(K, V)];
    $fn:"equal_range"(&K key) -> (ForwardIter[(K, V)], ForwardIter[(K, V)]);
    $fn:"count"(&K key) -> u64;
}

$class: "UnorderedSet"[T: Hashable + Equatable] {
    $fn:"insert"(T key) -> (ForwardIter[T], bool);
    $fn:"contains"(&T key) -> bool;
    $fn:"erase"(&T key) -> u64;
    $fn:"rehash"(u64 count) -> void;
}

$class: "UnorderedMultiSet"[T: Hashable + Equatable] {
    $fn:"insert"(T key) -> ForwardIter[T];
    $fn:"count"(&T key) -> u64;
}
```

---

# 5. CONTAINER ADAPTORS (`$std::stl::adaptor` — `<stack>`, `<queue>`)

Policy-restricted wrappers layered atop sequence containers (`ChunkedDeque`, `Vector`, `DoublyList`) enforcing LIFO, FIFO, or Heap Priority order:

```vetra
# LIFO Stack Adaptor (<stack>)
$class: "StackAdaptor"[T, Container <- ChunkedDeque[T]] {
    $field: Container c;

    $fn:"new"() -> StackAdaptor[T, Container];
    $fn:"push"(T value) -> void;
    $fn:"pop"() -> Option<T>;
    $fn:"top"() -> Option<&T>;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
}

# FIFO Queue Adaptor (<queue>)
$class: "FifoQueue"[T, Container <- ChunkedDeque[T]] {
    $field: Container c;

    $fn:"new"() -> FifoQueue[T, Container];
    $fn:"push"(T value) -> void;
    $fn:"pop"() -> Option<T>;
    $fn:"front"() -> Option<&T>;
    $fn:"back"() -> Option<&T>;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
}

# Binary Heap Priority Queue (<queue>::priority_queue)
$class: "PriorityQueue"[T, Container <- Vector[T], Cmp <- LessCmp[T]] {
    $field: Container c;
    $field: Cmp comp;

    $fn:"new"() -> PriorityQueue[T, Container, Cmp];
    $fn:"push"(T value) -> void;
    $fn:"pop"() -> Option<T>;
    $fn:"top"() -> Option<&T>;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
}
```

---

# 6. SPECIALIZED BITSET & NON-OWNING SPAN (`$std::stl::special` — `<bitset>`, `<span>`)

## 1. Dense Boolean Bit Vector: `BitSet[N: u64]` (`<bitset>`)
Compresses `N` boolean values (`bool`/`$bool`) at **1 bit per element** (`ceil(N / 64)` `u64` words) with hardware `POPCNT`, `TZCNT`, and AVX-512 bitwise ops:

```vetra
$struct: BitSet[N: u64] {
    $arr[u64, ((N + 63) // 64)]: words;

    $fn:"new"() -> BitSet[N];
    $fn:"from_u64"(u64 mask) -> BitSet[N];
    $fn:"test"(u64 pos) -> bool;
    $fn:"all"() -> bool;
    $fn:"any"() -> bool;
    $fn:"none"() -> bool;
    $fn:"count"() -> u64;                # Hardware POPCNT sum of true bits
    $fn:"size"() -> u64 { $ret N; }
    $fn:"set"(u64 pos, bool value <- true) -> &mut BitSet[N];
    $fn:"reset"(u64 pos) -> &mut BitSet[N];
    $fn:"reset_all"() -> &mut BitSet[N];
    $fn:"flip"(u64 pos) -> &mut BitSet[N];
    $fn:"flip_all"() -> &mut BitSet[N];
    $fn:"to_u64"() -> Result[u64, string];
    $fn:"to_string"(char8 zero_ch <- '0', char8 one_ch <- '1') -> String;
}
```

## 2. Non-Owning Contiguous Borrow View: `Span[T, Extent: u64 <- dynamic_extent]` (`<span>`)
Zero-allocation `{ ptr, len }` slice validated statically by `$borrow_checker`:

```vetra
$const: u64 dynamic_extent <- 0xFFFFFFFF_FFFFFFFF;

$struct: Span[T, Extent: u64 <- dynamic_extent] {
    $field: *const T data_ptr;
    $field: u64 elem_count;

    $fn:"size"() -> u64;
    $fn:"size_bytes"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"front"() -> Option<&T>;
    $fn:"back"() -> Option<&T>;
    $fn:"at"(u64 idx) -> Result[&T, string];
    $fn:"first"(u64 count) -> Span[T, dynamic_extent];
    $fn:"last"(u64 count) -> Span[T, dynamic_extent];
    $fn:"subspan"(u64 offset, u64 count <- dynamic_extent) -> Span[T, dynamic_extent];
}
```

---

# 7. FORMAL STATE MACHINE: STL ITERATOR INVALIDATION & REALLOCATION ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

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

# 8. EXPORT DECLARATIONS ($export) & USAGE EXAMPLE

```vetra
$export: {
    $const: { dynamic_extent },
    $enum:  { RbColor },
    $struct: { StaticArray, BitSet, Span, ListNode, ForwardNode, $state_stl_empty, $state_stl_populated, $state_stl_reallocating, $state_stl_it_invalidated, $state_stl_moved_from, $state_stl_span_borrowed },
    $obj:   { Vector, DoublyList, ForwardList, ChunkedDeque, OrderedMap, OrderedMultiMap, OrderedSet, OrderedMultiSet, UnorderedMap, UnorderedMultiMap, UnorderedSet, UnorderedMultiSet, StackAdaptor, FifoQueue, PriorityQueue },
    $stmac: { stl_iterator_invalidation_fsm }
}
```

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

---

# 9. EXTENDED API REFERENCE: INVALIDATION MATRIX, ERRORS, SAFETY & PARITY (`$std::stl`)

## 1. Iterator & Reference Invalidation Matrix

| Container | On Insert / Push (no rehash/realloc) | On Realloc / Rehash | On Erase | Pointer Stability? |
| :--- | :--- | :--- | :--- | :---: |
| `Vector[T]` | Iterators `>= pos` invalidated | All iterators & refs invalidated | Iterators `>= pos` invalidated | No |
| `StaticArray[T, N]` | Never reallocates | n/a | n/a | Yes |
| `DoublyList[T]` / `ForwardList[T]` | None invalidated | n/a | Only erased element | Yes |
| `ChunkedDeque[T]` | End push: iterators invalidated, **refs valid** | n/a | Middle erase invalidates all | Yes (ends) |
| `OrderedMap` / `OrderedSet` | None invalidated | n/a | Only erased element | Yes |
| `UnorderedMap` / `UnorderedSet` | None invalidated | All iterators invalidated (**refs invalidated on flat SwissTable**) | Only erased element | No (flat) |

## 2. Edge Cases & Error Codes (`ERR_STL_001`–`ERR_STL_006`)

- **`BitSet[N].to_u64()`**: returns `Err(ERR_STL_003)` if `N > 64` and any bit at index `>= 64` is `1`.
- **`Span[T, Extent]`**: `at(idx)` and `subspan(offset, count)` validate `offset <= size()` and `offset + count <= size()` (`ERR_STL_001` on OOB); `$borrow_checker` statically forbids mutating the owning `Vector` while a `Span` borrow is live.
- **`DoublyList.splice`**: `O(1)` pointer relink when `self` and `other` share an equal allocator (`is_equal == true`); falls back to element-wise move or `ERR_STL_005` if allocators differ.

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_STL_001` | `OUT_OF_RANGE` | `at(idx)` or `Span.subspan` exceeds container `size()` |
| `ERR_STL_002` | `LENGTH_ERROR` | `reserve()` / `resize()` exceeds `max_size()` |
| `ERR_STL_003` | `BITSET_OVERFLOW` | `BitSet[N].to_u64()` called with high bits set (`>= 64`) |
| `ERR_STL_004` | `INVALID_ITERATOR_RANGE` | `erase_range(first, last)` with `first > last` or foreign iterator |
| `ERR_STL_005` | `ALLOCATOR_MISMATCH` | `DoublyList.splice` / `merge` with unequal stateful allocators |
| `ERR_STL_006` | `EMPTY_ADAPTOR_POP` | Checked access on empty `StackAdaptor` / `FifoQueue` / `PriorityQueue` |

## 3. Thread-Safety, Parity & Test Guidance

- **Thread-safety**: all `$std::stl` containers are `Send` (when `T`/`K`/`V`/`Alloc` are `Send`) and `Sync` for shared `&self` reads; concurrent mutation requires external synchronization.

| Feature | C++ STL | Python | Rust | Java | Vetra (`$std::stl`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Dynamic array | `std::vector` | `list` | `Vec<T>` | `ArrayList` | `Vector[T, A]` |
| Node list / Deque | `std::list`, `std::deque` | `collections.deque` | `LinkedList`, `VecDeque` | `LinkedList`, `ArrayDeque` | `DoublyList`, `ChunkedDeque` |
| Ordered tree map | `std::map`, `std::set` | `sortedcontainers` | `BTreeMap`, `BTreeSet` | `TreeMap`, `TreeSet` | `OrderedMap`, `OrderedSet` |
| Hash map | `std::unordered_map` | `dict`, `set` | `HashMap`, `HashSet` | `HashMap`, `HashSet` | `UnorderedMap`, `UnorderedSet` |
| Bitset & Span | `std::bitset`, `std::span` | `int` bitmask | `bitvec`, `&[T]` | `BitSet`, `MemorySegment` | `BitSet[N]`, `Span[T]` |

- **Test guidance**: verify `OrderedMap` lower/upper_bound/equal_range on duplicate-adjacent keys and `OrderedMultiMap`; test `BitSet[256]` `count()` (`POPCNT`) and `to_u64()` overflow boundary at bit 64.

