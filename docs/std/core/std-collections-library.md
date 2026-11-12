# STANDARD ADVANCED COLLECTIONS & DATA STRUCTURES LIBRARY ($std::collections)

- **NOTE**: This specification defines the complete Standard Collections Library (`$std::collections`, aliased as `$std::container`). It provides high-performance, cache-conscious data structures including SwissTable Robin Hood `HashMap`, `BTreeMap`, inline `SmallVec`, `Deque`, `BinaryHeap`, and concurrent lock-free channels. For full **graph containers, balanced/spatial/persistent/cryptographic trees, graph algorithms, and graph/tree store formats** (`.vgr`, `GraphML`, `DOT`, `Newick`, `LinkCutTree`, `SuffixTree`, `MerkleTree`), see the [`std-graph-tree`](../graphs/std-graph-tree-library.md) package ([`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md)). For **high-level containers & `$std::collections::abc` abstract collection traits** (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`, and all 26 ABC traits), see [`std-collections-abc-library.md`](std-collections-abc-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::collections` provides memory-efficient, cache-aligned containers optimized for predictable latency:

| Sub-Namespace | Core Data Structures | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::collections::vec`** | `Vector<T>`, `SmallVec<T, N>` (inline stack storage with heap fallback) | `$vmem.$tier2_dram` |
| **`$std::collections::deque`** | `Deque<T>` (circular ring-buffer double-ended queue) | `$vmem.$tier2_dram` |
| **`$std::collections::map`** | `HashMap<K, V>` (SwissTable SIMD 16-group probing), `BTreeMap<K, V>` (B-Tree cache lines) | `$vmem.$tier2_dram` |
| **`$std::collections::set`** | `HashSet<T>`, `BTreeSet<T>` | `$vmem.$tier2_dram` |
| **`$std::collections::heap`** | `BinaryHeap<T>` (4-ary cache-friendly max/min priority queue) | `$vmem.$tier0_cache` |
| **`$std::collections::concurrent`** | `ConcurrentHashMap<K, V>`, `LockFreeQueue<T>` (Michael-Scott atomic CAS), `RingBuffer<T>` | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |

---

# 2. CONTIGUOUS & INLINE CONTAINERS ($std::collections::vec & deque)

## 1. Zero-Allocation `SmallVec<T, N>`
Provides inline stack allocation for $N$ elements, automatically migrating to heap DRAM if capacity exceeds $N$:

```vetra
$class: "SmallVec"[T, N: u32] {
    $field: $arr[T, N]: inline_buffer;
    $field: *mut T: heap_buffer;
    $field: u32 length;
    $field: u32 capacity;
    $field: bool is_heap_allocated;

    $fn:"new"() -> SmallVec[T, N];
    $fn:"push"(T item) -> void;
    $fn:"pop"() -> Option<T>;
    $fn:"get"(u32 index) -> Option<&T>;
    $fn:"get_mut"(u32 index) -> Option<&mut T>;
    $fn:"len"() -> u32;
    $fn:"clear"() -> void;
}
```

## 2. Double-Ended Ring-Buffer `Deque<T>`
Provides $O(1)$ push/pop at both head and tail using circular buffer indexing:

```vetra
$class: "Deque"[T] {
    $field: $buf[T]: ring_buffer;
    $field: u64 head_idx;
    $field: u64 tail_idx;
    $field: u64 length;
    $field: u64 capacity;

    $fn:"new"(u64 initial_capacity) -> Deque[T];
    $fn:"push_front"(T item) -> void;
    $fn:"push_back"(T item) -> void;
    $fn:"pop_front"() -> Option<T>;
    $fn:"pop_back"() -> Option<T>;
    $fn:"peek_front"() -> Option<&T>;
    $fn:"peek_back"() -> Option<&T>;
}
```

---

# 3. SWISSTABLE SIMD-ACCELERATED HASH MAP ($std::collections::map)

The primary associative container is modeled after Google's SwissTable architecture:
1. **Control Byte Table**: 1 byte of metadata per bucket storing top 7 bits of hash or special states (`EMPTY`, `DELETED`).
2. **SIMD 16-Group Probing**: Evaluates 16 control bytes simultaneously in a single CPU cycle using AVX2/SSE/NEON vector instructions.
3. **High Load Factor**: Operates efficiently up to 87.5% capacity before resizing.

```vetra
$struct: SwissTableControlByte {
    u8 tag; # 0x80 = Empty, 0xFE = Deleted, 0x00..0x7F = H2 hash bits
}

$class: "HashMap"[K: Hashable + Equatable, V] {
    $field: $buf[SwissTableControlByte]: control_table;
    $field: $buf[(K, V)]: slot_table;
    $field: u64 capacity;
    $field: u64 active_count;
    $field: u64 growth_threshold;

    $fn:"new"() -> HashMap[K, V];
    $fn:"with_capacity"(u64 capacity) -> HashMap[K, V];
    $fn:"insert"(K key, V value) -> Option<V>;
    $fn:"get"(&K key) -> Option<&V>;
    $fn:"get_mut"(&K key) -> Option<&mut V>;
    $fn:"remove"(&K key) -> Option<V>;
    $fn:"contains_key"(&K key) -> bool;
    $fn:"len"() -> u64;
    $fn:"clear"() -> void;
}
```

---

# 4. CACHE-CONSCIOUS B-TREE MAP ($std::collections::map::btree)

Provides sorted, deterministic ordered traversals with nodes sized to match 64-byte or 128-byte cache lines:

```vetra
$class: "BTreeMap"[K: Comparable, V] {
    $field: *void root_node_ptr;
    $field: u64 length;

    $fn:"new"() -> BTreeMap[K, V];
    $fn:"insert"(K key, V value) -> Option<V>;
    $fn:"get"(&K key) -> Option<&V>;
    $fn:"range_query"(&K start_bound, &K end_bound) -> $list<(&K, &V)>;
    $fn:"min_entry"() -> Option<(&K, &V)>;
    $fn:"max_entry"() -> Option<(&K, &V)>;
}
```

---

## 2. SwissTable `HashSet<T>` & Cache-Line `BTreeSet<T>` (`$std::collections::set`)
Implements the `$std::collections::set` sub-namespace promised in Section 1 for unique membership sets and ordered range sets:
```vetra
$class: "HashSet"[T: Hashable + Equatable] {
    $field: HashMap[T, bool] inner_map;
    $fn:"new"() -> HashSet[T];
    $fn:"insert"(T value) -> bool;
    $fn:"contains"(&T value) -> bool;
    $fn:"remove"(&T value) -> bool;
    $fn:"len"() -> u64;
}

$class: "BTreeSet"[T: Comparable] {
    $field: BTreeMap[T, bool] inner_tree;
    $fn:"new"() -> BTreeSet[T];
    $fn:"insert"(T value) -> bool;
    $fn:"contains"(&T value) -> bool;
    $fn:"range"(&T lo, &T hi) -> $list<&T>;
}
```

---

# 5. PRIORITY QUEUES & CONCURRENT CONTAINERS

## 1. 4-ary Cache-Aligned `BinaryHeap<T>`
Provides max/min priority queue operations with branch-free indexing:
```vetra
$class: "BinaryHeap"[T: Comparable] {
    $field: $buf[T]: heap_data;
    $field: bool is_min_heap;

    $fn:"new_max"() -> BinaryHeap[T];
    $fn:"new_min"() -> BinaryHeap[T];
    $fn:"push"(T item) -> void;
    $fn:"pop"() -> Option<T>;
    $fn:"peek"() -> Option<&T>;
}
```

## 2. Lock-Free Atomic Multi-Producer Multi-Consumer `RingBuffer<T>`
```vetra
$class: "RingBuffer"[T] {
    $field: $buf[T]: storage;
    $field: u64 capacity;
    $field: $atomic[u64]: write_cursor;
    $field: $atomic[u64]: read_cursor;

    $fn:"new"(u64 power_of_two_capacity) -> RingBuffer[T];
    $fn:"try_push"(T item) -> bool;
    $fn:"try_pop"() -> Option<T>;
    $fn:"available_read"() -> u64;
    $fn:"available_write"() -> u64;
}
```

---

# 6. FORMAL STATE MACHINE: HASH MAP RESIZING & MIGRATION ($stmac)

The lifecycle of an associative hash map encountering load factor thresholding is modeled by **`hash_map_rehash_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_map_idle {
    $id: 0;
    $name: "MAP_IDLE_OPERATION";
    $desc: "Table serving read/write probes within safe capacity limits";
}

$struct: $state_map_probing {
    $id: 1;
    $name: "MAP_SIMD_PROBING";
    $desc: "AVX2 SIMD 16-group vector scanning for matching control tag";
}

$struct: $state_map_load_exceeded {
    $id: 2;
    $name: "LOAD_FACTOR_EXCEEDED";
    $desc: "Active elements exceeded 87.5% capacity; triggering geometric resize";
}

$struct: $state_map_allocating_table {
    $id: 3;
    $name: "ALLOCATING_NEW_TABLE";
    $desc: "Allocating 2x capacity control table and slot table memory buffer";
}

$struct: $state_map_migrating_keys {
    $id: 4;
    $name: "MIGRATING_KEYS";
    $desc: "Rehashing existing keys into newly allocated larger bucket arrays";
}

$struct: $state_map_complete {
    $id: 5;
    $name: "REHASH_COMPLETED";
    $desc: "All slots migrated; old memory released; back to operational state";
}

# State machine declaration
$stmac: ($name <- "hash_map_rehash_fsm"; $model <- "collection-lifecycle") {
    $current_state: &$state_map_idle;

    $transition: ($from <- &$state_map_idle, $to <- &$state_map_probing, $guard <- (lookup_or_insert_called == true)) {
        $current_state <- &$state_map_probing;
    }

    $transition: ($from <- &$state_map_probing, $to <- &$state_map_idle, $guard <- (operation_completed == true)) {
        $current_state <- &$state_map_idle;
    }

    $transition: ($from <- &$state_map_probing, $to <- &$state_map_load_exceeded, $guard <- (load_factor_gt_87_5 == true)) {
        $current_state <- &$state_map_load_exceeded;
    }

    $transition: ($from <- &$state_map_load_exceeded, $to <- &$state_map_allocating_table, $guard <- (memory_available == true)) {
        $current_state <- &$state_map_allocating_table;
    }

    $transition: ($from <- &$state_map_allocating_table, $to <- &$state_map_migrating_keys, $guard <- (buffer_ready == true)) {
        $current_state <- &$state_map_migrating_keys;
    }

    $transition: ($from <- &$state_map_migrating_keys, $to <- &$state_map_complete, $guard <- (migration_done == true)) {
        $current_state <- &$state_map_complete;
    }

    $transition: ($from <- &$state_map_complete, $to <- &$state_map_idle, $guard <- (ready == true)) {
        $current_state <- &$state_map_idle;
    }
}
```

---

# 7. CONCURRENT WORK-STEALING & CHANNEL COLLECTIONS (`$std::collections::concurrent`)

High-concurrency wait-free and lock-free containers designed for H-T-W-R multi-scale `$routine`, `$micro_routine`, and `$nano_routine` worker pools under `$tc` schedulers:

- **`ChaseLevWorkStealingDeque[T]`**: Cache-padded dynamic circular deque allowing O(1) wait-free owner LIFO push/pop and lock-free FIFO remote thief steals across SMT hyperthreads.
- **`LockFreeChannelRing[T]`**: Bounded MPMC sequence-tagged ring buffer powering `$chan<T>` and `$tc` `$p0`/`$p1`/`$p2` priority lanes for asynchronous routine pools.
- **`CachePaddedWorkerArray[T]`**: Forces 64-byte hardware cache line alignment (`@align(64)`) per worker slot to eliminate cross-core false sharing when scaling `$micro_routine` and `$nano_routine` execution.

```vetra
$class: "ChaseLevWorkStealingDeque"[T] {
    $attr: capacity: uint64;
    $method: "push_bottom"(T item) -> void {}
    $method: "pop_bottom"() -> Option<T> { ret None; }
    $method: "steal_top"() -> Option<T> { ret None; }
}

$class: "LockFreeChannelRing"[T] {
    $attr: capacity: uint64;
    $method: "try_enqueue"(T item) -> bool { ret true; }
    $method: "try_dequeue"() -> Option<T> { ret None; }
}

$class: "CachePaddedWorkerArray"[T] {
    $attr: worker_slots: uint32;
}

$class: "ConcurrentHashMap"[K: Hashable + Equatable, V] {
    $attr: shard_count: uint32;
    $method: "insert"(K key, V value) -> Option<V> { ret None; }
    $method: "get"(&K key) -> Option<V> { ret None; }
    $method: "remove"(&K key) -> Option<V> { ret None; }
}
```


---

# 8. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        SmallVec,
        Deque,
        HashMap,
        BTreeMap,
        HashSet,
        BTreeSet,
        BinaryHeap,
        ConcurrentHashMap,
        RingBuffer,
        ChaseLevWorkStealingDeque,
        LockFreeChannelRing,
        CachePaddedWorkerArray
    };
    $struct: {
        SwissTableControlByte,
        $state_map_idle,
        $state_map_probing,
        $state_map_load_exceeded,
        $state_map_allocating_table,
        $state_map_migrating_keys,
        $state_map_complete
    };
    $stmac: {
        hash_map_rehash_fsm
    }
}
```

---

# 9. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Zero-Allocation Stack Operations with `SmallVec`
```vetra
at $env:$path::$default <- "std.collections" get { "SmallVec" }

$fn:"compute_packet_headers"() -> void {
    # 8 elements allocated directly on CPU stack; no heap overhead
    $var: SmallVec[u32, 8] header_tags <- SmallVec[u32, 8].new();
    header_tags.push(0x8100);
    header_tags.push(0x8847);
    header_tags.push(0x0800);

    for (i in 0..header_tags.len()) {
        $std::io::println("Header tag #{i}: 0x{header_tags.get(i).unwrap():X}");
    }
}
```

## 2. High-Throughput Thread-Safe Lock-Free RingBuffer
```vetra
at $env:$path::$default <- "std.collections" get { "RingBuffer" }

$fn:"producer_consumer_stream"() -> void {
    $class: RingBuffer[u64] ring <- RingBuffer[u64].new(1024);

    # Producer thread pushes data
    ring.try_push(42001);
    ring.try_push(42002);

    # Consumer thread reads data
    $var: Option<u64> item <- ring.try_pop();
    $match (item) {
        Some(val) -> $std::io::println("Popped ring value: {val}"),
        None      -> $std::io::println("Ring empty")
    }
}
```
