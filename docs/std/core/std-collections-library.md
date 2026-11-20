# STANDARD ADVANCED COLLECTIONS & DATA STRUCTURES LIBRARY ($std::collections)

- **NOTE**: This specification defines the complete Standard Collections Library (`$std::collections`, aliased as `$std::container`). It provides high-performance, cache-conscious data structures including SwissTable `HashMap` (open addressing with SIMD control-byte group probing), `BTreeMap`, inline `SmallVec`, `Deque`, `BinaryHeap`, and concurrent lock-free channels. For full **graph containers, balanced/spatial/persistent/cryptographic trees, graph algorithms, and graph/tree store formats** (`.vgr`, `GraphML`, `DOT`, `Newick`, `LinkCutTree`, `SuffixTree`, `MerkleTree`), see the [`std-graph-tree`](../graphs/std-graph-tree-library.md) package ([`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md)). For **high-level containers & `$std::collections::abc` abstract collection traits** (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`, and all 26 ABC traits), see [`std-collections-library.md`](std-collections-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution model)**: container operations are pure-local `COMPUTE` (no blocking, no SYNC-GATE). The only `ASYNC` operations are tier migration / reservation on far tiers (`reserve_async`, `place_async`, `bulk_load_async`) and the `BoundedQueue` wait forms (`push_wait`, `pop_wait`), which return `$handle[...]` and complete via `$intr`. Lock-free containers never park a thread. `$vmem` has six canonical tiers (`$tier0_cache` .. `$tier5_storage`); aliases resolve per [`containers-and-constants.md`](../../conventions/containers-and-constants.md).
- **NOTE (errors)**: recoverable failures use `CollectionError` (conventions, `E13260..E13279`) and `StdCollectionError` (this file, `E13280..E13299`); both are `Result[T, E]`-style with `try_*` forms, programming errors `$panic`.

## Table of Contents

1. Architecture & sub-namespace layout
2. Contiguous & inline containers: `SmallVec`, `Deque` (2.1-2.3), `ArrayVec`/`FlatMap`/`FlatSet`/`Slab`/`EnumMap` (2.3.1)
3. SwissTable `HashMap` (3), full method surface + `Entry` (3.1), hashers & DoS resistance (3.2)
4. B-Tree map (4), sets (4.0), `BTreeMap` full surface (4.1), set algebra (4.2)
5. Priority queues & concurrent containers: heap (5.1, 5.3), ring (5.2), concurrent catalogue (5.4), selection guide (5.5)
6. Formal state machine: hash-map resize
7. Work-stealing & channel stubs (superseded in detail by 5.4)
8. `$export`
9. Practical examples
10. Extended reference: signatures, complexity, errors, thread-safety, parity, migration, tests

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::collections` provides memory-efficient, cache-aligned containers optimized for predictable latency:

| Sub-Namespace | Core Data Structures | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::collections::vec`** | `Vector[T]`, `SmallVec[T, N]` (inline stack storage with heap fallback) | `$vmem.$tier2_dram` |
| **`$std::collections::deque`** | `Deque[T]` (circular ring-buffer double-ended queue) | `$vmem.$tier2_dram` |
| **`$std::collections::map`** | `HashMap[K, V]` (SwissTable SIMD 16-group probing), `BTreeMap[K, V]` (B-Tree cache lines) | `$vmem.$tier2_dram` |
| **`$std::collections::set`** | `HashSet[T]`, `BTreeSet[T]` | `$vmem.$tier2_dram` |
| **`$std::collections::heap`** | `BinaryHeap[T]` (4-ary cache-friendly max/min priority queue) | `$vmem.$tier0_cache` |
| **`$std::collections::concurrent`** | `ConcurrentHashMap[K, V]`, `LockFreeQueue[T]` (Michael-Scott atomic CAS), `RingBuffer[T]`, `ConcurrentSkipListMap[K, V]`, `CopyOnWriteList[T]`, `BoundedQueue[T]`, `ChaseLevWorkStealingDeque[T]` | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::collections::flat`** | `FlatMap[K, V]`, `FlatSet[T]`, `ArrayVec[T, N]`, `Slab[T]`, `EnumMap[E, V]` | `$vmem.$tier2_dram` |

---

# 2. CONTIGUOUS & INLINE CONTAINERS ($std::collections::vec & deque)

## 2.1 Zero-Allocation `SmallVec[T, N]`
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
    $fn:"pop"() -> Option[T];
    $fn:"get"(u32 index) -> Option[&T];
    $fn:"get_mut"(u32 index) -> Option[&mut T];
    $fn:"len"() -> u32;
    $fn:"clear"() -> void;
}
```

## 2.2 Double-Ended Ring-Buffer `Deque[T]`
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
    $fn:"pop_front"() -> Option[T];
    $fn:"pop_back"() -> Option[T];
    $fn:"peek_front"() -> Option[&T];
    $fn:"peek_back"() -> Option[&T];
}
```

## 2.3 `SmallVec[T, N]` and `Deque[T]` full method surface

Execution class of every method in this section: pure-local `COMPUTE` (no blocking, no gates) unless a row says `ASYNC`. All `$vmem` allocation goes through the container's allocator parameter (default `$vmem_default`, tier `$tier2_dram`); a spill to the heap is the only allocation `SmallVec` ever performs.

| Group | `SmallVec[T, N]` signature | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new() -> SmallVec[T, N]` | no allocation, `is_heap_allocated == false` | `O(1)` | `N * size_of[T]` bytes live in the object itself |
| Construct | `with_capacity(u64 cap) -> SmallVec[T, N]` | heap-allocates only if `cap > N` | `O(1)` | |
| Construct | `from_slice(&[T] s) -> SmallVec[T, N]` (`T: Clone`), `from_array($arr[T, M] a)` | spills iff `len > N` | `O(len)` | |
| Size | `len() -> u64`, `is_empty() -> bool`, `capacity() -> u64`, `inline_size() -> u64` (= `N`), `spilled() -> bool` | | `O(1)` | `capacity() == N` while inline |
| Access | `get(u64 i) -> Option[&T]`, `get_mut(u64 i) -> Option[&mut T]`, `first()`, `last()`, `as_slice() -> &[T]`, `as_mut_slice() -> &mut [T]` | `None` out of range | `O(1)` | |
| Add | `push(T item)`, `insert(u64 i, T item)`, `extend[I: $iter[T]](I it)`, `insert_many(u64 i, I it)` | `push` past `N` triggers one spill (copy to heap slab of `2 * N`) | amort. `O(1)` / `O(len - i)` | after a spill, borrows from the inline buffer are invalidated (borrow checker rejects them) |
| Add | `try_push(T item) -> Result[$void, CollectionError]` | `ERR_COLL_ALLOC` | | no panic on OOM |
| Remove | `pop() -> Option[T]`, `remove(u64 i) -> T`, `swap_remove(u64 i) -> T`, `truncate(u64 n)`, `clear()`, `drain(range r) -> $iter[T]`, `retain(pred)`, `dedup()` | panics if `i >= len` | as `$list` | semantics identical to `$list[T]` (see [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md) 1.1.2) |
| Capacity | `reserve(u64 additional)`, `try_reserve(u64) -> Result[$void, CollectionError]`, `shrink_to_fit()` | `shrink_to_fit` moves the data back inline when `len <= N` and frees the slab | `O(len)` | demotion is the inverse of the spill |
| Convert | `into_vec() -> Vector[T]` (moves the heap slab when spilled, otherwise allocates), `into_inner() -> Result[$arr[T, N], SmallVec[T, N]]` (only when `len == N`) | | `O(1)` / `O(len)` | |
| Compare | `eq`, `cmp`, `hash` lexicographic | | `O(len)` | |

| Group | `Deque[T]` signature | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new(u64 initial_capacity) -> Deque[T]`, `from_vec(Vector[T] v) -> Deque[T]` (adopts the slab, `O(1)`), `from_iter[I: $iter[T]](I it)` | capacity is rounded up to a power of two so `idx & (cap - 1)` wraps | `O(1)` / `O(n)` | |
| Size | `len()`, `is_empty()`, `capacity()` | | `O(1)` | |
| Ends | `push_front`, `push_back`, `pop_front`, `pop_back`, `peek_front -> Option[&T]`, `peek_back`, `front_mut`, `back_mut` | `push_*` grows geometrically (x2) when full | amort. `O(1)` | growth re-linearises the ring: `head_idx` becomes `0` |
| Index | `get(u64 i) -> Option[&T]`, `get_mut`, `swap(u64 i, u64 j)`, `index(u64 i) -> &T` (panics out of range) | logical index `0` = front | `O(1)` | |
| Middle | `insert(u64 i, T v)`, `remove(u64 i) -> Option[T]`, `swap_remove_front(u64 i)`, `swap_remove_back(u64 i)`, `split_off(u64 at) -> Deque[T]`, `append(&mut Deque[T] other)` | moves the shorter side | `O(min(i, len - i))` | |
| Views | `as_slices() -> (&[T], &[T])` (front part, wrapped part), `as_mut_slices()`, `make_contiguous() -> &mut [T]` (rotates in place, `O(len)`), `range(range r) -> $iter[&T]`, `iter()`, `iter_mut()`, `drain(range r)` | slices alias the ring | `O(1)` | `make_contiguous` invalidates borrows |
| Order | `rotate_left(u64 k)`, `rotate_right(u64 k)`, `truncate(u64 n)`, `retain(pred)`, `resize(u64 n, T v)`, `binary_search(&T) -> Result[u64, u64]` (sorted deque), `partition_point(pred)` | `rotate_*` panics if `k > len` | `O(min(k, len - k))` | |
| Capacity | `reserve`, `try_reserve`, `shrink_to_fit`, `clear` | | `O(len)` | `clear` drops front-to-back |

### 2.3.1 Additional contiguous containers

```vetra
# Fixed-capacity vector: never allocates, never spills. Equivalent of arrayvec::ArrayVec / C++26 std::inplace_vector.
$class: "ArrayVec"[T, N: u32] {
    $field: $arr[T, N]: storage;
    $field: u32 length;

    $fn:"new"() -> ArrayVec[T, N];
    $fn:"push"(T item) -> void;                                         # $panic if full
    $fn:"try_push"(T item) -> Result[$void, CollectionError];           # ERR_COLL_FULL
    $fn:"pop"() -> Option[T];
    $fn:"len"() -> u32;
    $fn:"capacity"() -> u32;                                            # == N, const
    $fn:"as_slice"() -> &[T];
    $fn:"remove"(u32 index) -> T;
    $fn:"swap_remove"(u32 index) -> T;
    $fn:"clear"() -> void;
}

# Sorted-vector map and set: O(log n) lookup, O(n) insert, contiguous iteration, no per-node allocation.
# Equivalent of C++23 std::flat_map / std::flat_set and Boost flat_map; best for read-mostly data < 4096 entries.
$class: "FlatMap"[K: Comparable, V] {
    $field: Vector[K] keys;
    $field: Vector[V] values;

    $fn:"new"() -> FlatMap[K, V];
    $fn:"from_sorted_unique"(Vector[K] keys, Vector[V] values) -> Result[FlatMap[K, V], CollectionError];   # ERR_COLL_NOT_SORTED
    $fn:"insert"(K key, V value) -> Option[V];
    $fn:"get"(&K key) -> Option[&V];
    $fn:"remove"(&K key) -> Option[V];
    $fn:"range"(&K lo, &K hi) -> $iter[(&K, &V)];
    $fn:"lower_bound"(&K key) -> u64;
}

$class: "FlatSet"[T: Comparable] {
    $field: Vector[T] items;
    $fn:"new"() -> FlatSet[T];
    $fn:"insert"(T value) -> bool;
    $fn:"contains"(&T value) -> bool;
    $fn:"remove"(&T value) -> bool;
}

# Generational slab: stable u64 keys (index + generation), O(1) insert/remove/get, freed slots are reused.
# Equivalent of the Rust slab / slotmap crates and the "handle" pattern used by game engines.
$struct: SlabKey { $field: u32 index; $field: u32 generation; }
$struct: SlabEntry[T] { $field: Option[T] value; $field: u32 generation; $field: u32 next_free; }

$class: "Slab"[T] {
    $field: Vector[SlabEntry[T]] entries;
    $field: u32 free_head;
    $field: u64 live;

    $fn:"new"() -> Slab[T];
    $fn:"insert"(T value) -> SlabKey;
    $fn:"get"(SlabKey k) -> Option[&T];            # None for a stale generation (ABA-safe)
    $fn:"get_mut"(SlabKey k) -> Option[&mut T];
    $fn:"remove"(SlabKey k) -> Option[T];
    $fn:"len"() -> u64;
    $fn:"iter"() -> $iter[(SlabKey, &T)];
}

# Enum-indexed dense map: one array slot per enum variant (EnumMap / EnumSet of Java, enum_map of Rust).
$class: "EnumMap"[E: $enum, V] {
    $field: $arr[Option[V], E::VARIANT_COUNT]: slots;
    $fn:"new"() -> EnumMap[E, V];
    $fn:"insert"(E key, V value) -> Option[V];
    $fn:"get"(E key) -> Option[&V];
    $fn:"remove"(E key) -> Option[V];
    $fn:"iter"() -> $iter[(E, &V)];                 # variant (discriminant) order, deterministic
}
```

```vetra
# Worked example: bounded packet scratch list that must never touch the heap in the ISR bottom half.
$fn:"collect_vlan_stack"(&[u8] frame) -> Result[ArrayVec[u16, 4], CollectionError] {
    $var: ArrayVec[u16, 4] tags <- ArrayVec[u16, 4]::new();
    $var: u64 off <- 12u;
    while (off + 4u <= frame.len()) {
        $var: u16 tpid <- (frame[off] as u16 << 8) | frame[off + 1u] as u16;
        if (tpid != 0x8100 && tpid != 0x88A8) { break; }
        $try: tags.try_push((frame[off + 2u] as u16 << 8) | frame[off + 3u] as u16)?;   # ERR_COLL_FULL on a 5th tag
        off <- off + 4u;
    }
    $ret Ok(tags);
}
```

Memory and tier behaviour of the section-2 types: `ArrayVec`, `EnumMap` and the inline buffer of `SmallVec` live wherever their owner lives (stack = `$tier0_cache`-resident frame, or inside a heap object on `$tier2_dram`); `FlatMap`, `FlatSet`, `Slab` and a spilled `SmallVec` own `$vmem` slabs that may be placed with `place($tier3_cxl)` / `place_async($tier5_storage)` (ASYNC, logical addresses unchanged, see conventions Section 13). Thread-safety: all are `Send` if their elements are, `Sync` for shared reads only; none is internally synchronised.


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
    $fn:"insert"(K key, V value) -> Option[V];
    $fn:"get"(&K key) -> Option[&V];
    $fn:"get_mut"(&K key) -> Option[&mut V];
    $fn:"remove"(&K key) -> Option[V];
    $fn:"contains_key"(&K key) -> bool;
    $fn:"len"() -> u64;
    $fn:"clear"() -> void;
}
```

## 3.1 `HashMap[K, V, H]` full method surface and the `Entry` API

`HashMap[K, V, H <- DefaultHasher]` is the `$std::collections` counterpart of the language-level `$hash_table[K, V, H]` / `$dict` (conventions 3.1-3.2): same SwissTable engine, but a plain library class usable from code that does not import the container keywords. Execution class: every method is pure-local `COMPUTE`; only `reserve_async`/`place_async` are `ASYNC`. Rehash (resize at load factor `> 0.875`) is performed inline by the inserting call, `O(n)` for that call, amortised `O(1)`; it invalidates all borrows of keys and values.

| Group | Signature | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new()`, `with_capacity(u64 n)`, `with_hasher(H h)`, `with_capacity_and_hasher(u64 n, H h)`, `from_iter[I: $iter[(K, V)]](I it)` | `with_capacity` allocates `ceil_pow2(n * 8 / 7)` buckets | `O(1)` / `O(n)` | no allocation for `new()` |
| Construct | `try_with_capacity(u64 n) -> Result[HashMap[K, V, H], CollectionError]` | `ERR_COLL_CAPACITY_OVERFLOW`, `ERR_COLL_ALLOC` | `O(1)` | |
| Query | `get(&K k) -> Option[&V]`, `get_key_value(&K k) -> Option[(&K, &V)]`, `contains_key(&K k) -> bool`, `len()`, `is_empty()`, `capacity()` | | `O(1)` avg | key may be any `Q` with `K: Borrow[Q]` (e.g. `str` lookup in `HashMap[String, V]`) |
| Query | `get_many_mut[M: u32]([&K; M] ks) -> Option[[&mut V; M]]` | `None` if any key missing or two keys are equal | `O(M^2)` | disjoint exclusive borrows |
| Mutate | `insert(K k, V v) -> Option[V]` | returns the displaced value; the *old key is kept* | amort. `O(1)` | |
| Mutate | `try_insert(K k, V v) -> Result[&mut V, OccupiedError[K, V]]` | `Err` when present, value not moved in | | |
| Mutate | `remove(&K k) -> Option[V]`, `remove_entry(&K k) -> Option[(K, V)]` | tombstone (`0xFE`) unless the group still has an `EMPTY` byte, then the slot is reset to `EMPTY` directly | `O(1)` avg | |
| Mutate | `get_mut(&K k) -> Option[&mut V]`, `retain(Fn(&K, &mut V) -> bool)`, `clear()`, `drain() -> $iter[(K, V)]`, `extend[I: $iter[(K, V)]](I it)` | `clear` keeps capacity; `drain` empties even if dropped early | `O(capacity)` | |
| Capacity | `reserve(u64 n)`, `try_reserve(u64 n) -> Result[$void, CollectionError]`, `shrink_to_fit()`, `shrink_to(u64 n)`, `reserve_async(u64 n) -> $handle[Result[$void, CollectionError]]` | `reserve_async` is `ASYNC`, required when the table sits on `$tier3_cxl`/`$tier4_zram`/`$tier5_storage` | `O(n)` | |
| Iterate | `iter() -> $iter[(&K, &V)]`, `iter_mut()`, `keys()`, `values()`, `values_mut()`, `into_keys()`, `into_values()`, `into_iter()` | order = bucket order, hash-seeded, NOT stable across runs | `O(capacity)` | `vetra test --deterministic` fixes the seed |
| Entry | `entry(K k) -> Entry[K, V]` | see below | `O(1)` avg, one probe | |
| Hasher | `hasher() -> &H` | | | |
| Compare | `eq` (same key set and equal values; order-insensitive), `hash` is NOT provided (no canonical order) | | `O(n)` | |

```vetra
$enum: Entry[K, V] {
    Occupied(OccupiedEntry[K, V]),
    Vacant(VacantEntry[K, V])
}

# Entry methods (one hash computation + one probe sequence for the whole chain)
#   or_insert(V default) -> &mut V
#   or_insert_with(Fn() -> V f) -> &mut V
#   or_insert_with_key(Fn(&K) -> V f) -> &mut V
#   or_default() -> &mut V                       (V: Default)
#   and_modify(Fn(&mut V) f) -> Entry[K, V]
#   key() -> &K
#   OccupiedEntry: get(), get_mut(), into_mut(), insert(V) -> V, remove() -> V, remove_entry() -> (K, V)
#   VacantEntry:   insert(V) -> &mut V, into_key() -> K

$fn:"word_histogram"(&[str] words) -> HashMap[str, u64] {
    $var: HashMap[str, u64] counts <- HashMap[str, u64]::with_capacity(words.len());
    for (w in words.iter()) {
        counts.entry(*w).and_modify($lambda(c): *c <- *c + 1u).or_insert(1u);
    }
    $ret counts;
}
```

## 3.2 Hashers, DoS resistance and key requirements

- **`Hasher` / `BuildHasher` traits**: `$trait: Hasher { write(&[u8] bytes); write_u64(u64 v); finish() -> u64 }`, `$trait: BuildHasher { type H: Hasher; build_hasher() -> H }`. Keys implement `Hashable`, derived by `@derive(Hashable)` (field-wise, order-sensitive) and consistent with `Equatable` (`a == b => hash(a) == hash(b)`; violating it is a logic error that loses entries, never UB).
- **Default hasher** `DefaultHasher`: SipHash-1-3 keyed with a per-table 128-bit seed drawn from the CSPRNG at `new()` (HashDoS resistant). Seed failure raises `ERR_STDCOL_HASH_SEED`. `FoldHasher` (non-keyed-per-key fast path, 8 B/cycle) and `Xxh3Hasher` (see [`std-hash-library.md`](std-hash-library.md)) are opt-in via the `H` parameter; `IdentityHasher` is for already-hashed keys (`u64` ids from `Slab`).
- **Float keys**: `float32/float64` are not `Hashable`; wrap in `OrderedFloat[F]` (total order, all NaNs equal, `-0.0 == +0.0`) or `$frozen`-quantise before use (conventions 16.4).
- **Iteration + mutation**: mutation of structure during iteration is rejected at compile time; there is no `ConcurrentModificationException` in single-owner containers. `ERR_STDCOL_CONCURRENT_MODIFICATION` exists only for the dynamic (`$any`/FFI) path where the borrow checker cannot see the aliasing.
- **SIMD probing**: control group width is 16 B on SSE2/NEON, 32 B with AVX2, 64 B with AVX-512BW and SVE2 `match` when the vector length allows it; the scalar fallback (`riscv64`, `wasm32` without simd128) uses 8-byte SWAR (`0x80808080_80808080` high-bit mask). All variants produce identical iteration order for the same seed.


---

# 4. CACHE-CONSCIOUS B-TREE MAP ($std::collections::map::btree)

Provides sorted, deterministic ordered traversals with nodes sized to match 64-byte or 128-byte cache lines:

```vetra
$class: "BTreeMap"[K: Comparable, V] {
    $field: *void root_node_ptr;
    $field: u64 length;

    $fn:"new"() -> BTreeMap[K, V];
    $fn:"insert"(K key, V value) -> Option[V];
    $fn:"get"(&K key) -> Option[&V];
    $fn:"remove"(&K key) -> Option[V];
    $fn:"range"(Bound[K] lo, Bound[K] hi) -> $iter[(&K, &V)];
    $fn:"try_range"(Bound[K] lo, Bound[K] hi) -> Result[$iter[(&K, &V)], StdCollectionError];   # ERR_STDCOL_INVALID_RANGE
    $fn:"range_query"(&K start_bound, &K end_bound) -> $list[(&K, &V)];   # legacy allocating form, kept for compatibility
    $fn:"min_entry"() -> Option[(&K, &V)];
    $fn:"max_entry"() -> Option[(&K, &V)];
}
```

---

## 4.0 SwissTable `HashSet[T]` & Cache-Line `BTreeSet[T]` (`$std::collections::set`)
Implements the `$std::collections::set` sub-namespace promised in Section 1 for unique membership sets and ordered range sets:
```vetra
$class: "HashSet"[T: Hashable + Equatable] {
    $field: HashMap[T, $void] inner_map;   # zero-sized value, see 4.2
    $fn:"new"() -> HashSet[T];
    $fn:"insert"(T value) -> bool;
    $fn:"contains"(&T value) -> bool;
    $fn:"remove"(&T value) -> bool;
    $fn:"len"() -> u64;
}

$class: "BTreeSet"[T: Comparable] {
    $field: BTreeMap[T, $void] inner_tree;
    $fn:"new"() -> BTreeSet[T];
    $fn:"insert"(T value) -> bool;
    $fn:"contains"(&T value) -> bool;
    $fn:"range"(Bound[T] lo, Bound[T] hi) -> $iter[&T];
}
```

## 4.1 `BTreeMap[K, V]` full method surface (cursor, range and bulk operations)

Nodes hold `B = 11` keys (`2B - 1 = 21` max, ~64 B-aligned key array + child array), so a lookup touches `ceil(log_12 n)` cache-line groups. Iteration order is key order and deterministic. Execution class: `COMPUTE` throughout; `bulk_load_async` is `ASYNC`.

| Group | Signature | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new()`, `from_sorted_iter[I: $iter[(K, V)]](I it) -> Result[BTreeMap[K, V], CollectionError]` | bottom-up bulk load, `ERR_COLL_NOT_SORTED` if the input is not strictly increasing | `O(n)` | 100% leaf fill option: `with_fill(percent)` |
| Query | `get(&K)`, `get_key_value(&K)`, `contains_key(&K)`, `len()`, `is_empty()` | | `O(log n)` | |
| Query | `first_key_value() -> Option[(&K, &V)]`, `last_key_value()`, `first_entry()`, `last_entry()` | | `O(log n)` | min/max |
| Query | `range(Bound[K] lo, Bound[K] hi) -> $iter[(&K, &V)]` (double-ended), `range_mut(...)` | **`$panic`** if `lo > hi` or both bounds are `Excluded` and equal (use `try_range` for `ERR_STDCOL_INVALID_RANGE`) | `O(log n + k)` | replaces the legacy `range_query(&K, &K) -> $list` which allocated |
| Mutate | `insert(K, V) -> Option[V]`, `remove(&K) -> Option[V]`, `remove_entry(&K)`, `pop_first() -> Option[(K, V)]`, `pop_last()`, `retain(Fn(&K, &mut V) -> bool)`, `clear()` | | `O(log n)` | |
| Mutate | `entry(K) -> BTreeEntry[K, V]` | same chain as `HashMap::entry` | `O(log n)` | |
| Bulk | `append(&mut BTreeMap[K, V] other)` (other wins on duplicate keys, left empty), `split_off(&K key) -> BTreeMap[K, V]` (keys `>= key`), `extend` | | `O(n + m)` / `O(log n)` | |
| Cursor | `lower_bound(Bound[K]) -> Cursor[K, V]`, `upper_bound(Bound[K])`, `Cursor::{peek_next, peek_prev, move_next, move_prev, key, value}`, `CursorMut::{insert_before, insert_after, remove_current}` | cursors borrow the map; `insert_*` errors if order would break (`ERR_COLL_NOT_SORTED`) | `O(1)` per step | |
| Iterate | `iter()`, `iter_mut()`, `keys()`, `values()`, `values_mut()`, `into_iter()`, `rev()` | key order | `O(n)` | |
| Persist | `bulk_load_async(path) -> $handle[Result[BTreeMap[K, V], CollectionError]]` | `ASYNC`, streams sorted runs from a `$tier5_storage` file | `O(n)` | |

`Bound[K]` is the enum `Included(K) | Excluded(K) | Unbounded`; range literals `a..b`, `a..=b`, `..b`, `a..` convert to it.

```vetra
# Worked example: time-window scan over an event index, then eviction of everything older than the window.
$fn:"scan_and_evict"(&mut BTreeMap[u64, Event] index, u64 now, u64 window_ms) -> u64 {
    $var: u64 cutoff <- now - window_ms;
    $var: u64 recent <- 0u;
    for ((ts, ev) in index.range(cutoff..=now)) {
        if (ev.severity >= Severity::Warn) { recent <- recent + 1u; }
    }
    $var: BTreeMap[u64, Event] keep <- index.split_off(&cutoff);   # keep = keys >= cutoff, index = keys < cutoff
    $var: u64 evicted <- index.len();
    index.clear();
    index.append(&mut keep);                                        # O(n + m) re-merge of the retained suffix
    $std::io::println("evicted {evicted} events, {recent} warnings in window");
    $ret recent;
}
```

## 4.2 `HashSet[T]` / `BTreeSet[T]` full method surface and set algebra

`HashSet[T, H]` wraps `HashMap[T, $void, H]` (zero-sized value, no per-slot payload); `BTreeSet[T]` wraps `BTreeMap[T, $void]`. The earlier `HashMap[T, bool]` representation is replaced: `$void` values occupy 0 bytes, so a `HashSet[u64]` costs `1 B + 8 B` per bucket, not `1 B + 16 B`.

| Group | `HashSet` / `BTreeSet` signature | Returns | Complexity |
| :--- | :--- | :--- | :--- |
| Mutate | `insert(T v) -> bool` (true if newly inserted), `replace(T v) -> Option[T]`, `remove(&T v) -> bool`, `take(&T v) -> Option[T]`, `retain(Fn(&T) -> bool)`, `clear()`, `drain()`, `extend(it)` | | `O(1)` avg / `O(log n)` |
| Query | `contains(&T v)`, `get(&T v) -> Option[&T]`, `len()`, `is_empty()`, `is_subset(&Self)`, `is_superset(&Self)`, `is_disjoint(&Self)` | `bool` | `O(min(n, m))` hash / `O(n + m)` ordered |
| Algebra (lazy) | `union(&Self) -> $iter[&T]`, `intersection(&Self)`, `difference(&Self)`, `symmetric_difference(&Self)` | lazy iterators; `BTreeSet` variants yield in sorted order and merge in `O(n + m)` | `O(n + m)` |
| Algebra (operators) | `a \| b`, `a & b`, `a - b`, `a ^ b` on `&HashSet`/`&BTreeSet` return a new owned set | owned set, allocates | `O(n + m)` |
| BTreeSet only | `range(Bound[T], Bound[T])`, `first()`, `last()`, `pop_first()`, `pop_last()`, `split_off(&T)`, `append(&mut Self)` | | `O(log n)` |

Operators `|`, `&`, `-`, `^` on sets are the library `BitOr/BitAnd/Sub/BitXor` trait implementations; they are not new operators.


---

# 5. PRIORITY QUEUES & CONCURRENT CONTAINERS

## 5.1 4-ary Cache-Aligned `BinaryHeap[T]`
Provides max/min priority queue operations with branch-free indexing:
```vetra
$class: "BinaryHeap"[T: Comparable] {
    $field: $buf[T]: heap_data;
    $field: bool is_min_heap;

    $fn:"new_max"() -> BinaryHeap[T];
    $fn:"new_min"() -> BinaryHeap[T];
    $fn:"push"(T item) -> void;
    $fn:"pop"() -> Option[T];
    $fn:"peek"() -> Option[&T];
}
```

## 5.2 Lock-Free Atomic Multi-Producer Multi-Consumer `RingBuffer[T]`
```vetra
$class: "RingBuffer"[T] {
    $field: $buf[T]: storage;
    $field: u64 capacity;
    $field: $atomic[u64]: write_cursor;
    $field: $atomic[u64]: read_cursor;

    $fn:"new"(u64 power_of_two_capacity) -> Result[RingBuffer[T], StdCollectionError];   # ERR_STDCOL_CAPACITY_NOT_POW2
    $fn:"new_spsc"(u64 power_of_two_capacity) -> Result[RingBuffer[T], StdCollectionError];   # wait-free single-producer single-consumer mode
    $fn:"push_checked"(T item) -> Result[$void, CollectionError];   # ERR_COLL_FULL
    $fn:"capacity"() -> u64;
    $fn:"try_push"(T item) -> bool;
    $fn:"try_pop"() -> Option[T];
    $fn:"available_read"() -> u64;
    $fn:"available_write"() -> u64;
}
```

## 5.3 `BinaryHeap[T]` full method surface

The heap is an implicit 4-ary array heap (children of `i` at `4i+1 .. 4i+4`), so a sift touches `log_4 n` levels and each level's four children share one 64-byte line for 8-byte elements. `new_max()` / `new_min()` choose the ordering at construction; `is_min_heap` is fixed for the life of the heap. Execution class: `COMPUTE`.

| Group | Signature | Returns / errors | Complexity |
| :--- | :--- | :--- | :--- |
| Construct | `new_max()`, `new_min()`, `with_capacity(u64 n, bool min)`, `from_vec(Vector[T])` (Floyd heapify), `from_iter(it)`, `with_cmp(Fn(&T, &T) -> Ordering)` | | `O(1)` / `O(n)` |
| Query | `peek() -> Option[&T]`, `len()`, `is_empty()`, `capacity()`, `iter() -> $iter[&T]` (arbitrary order), `as_slice() -> &[T]` | | `O(1)` |
| Mutate | `push(T)`, `pop() -> Option[T]`, `push_pop(T) -> T` (fused, one sift), `replace_top(T) -> Option[T]`, `peek_mut() -> Option[PeekMut[T]]` (sifts down on drop of the guard if the top was mutated), `append(&mut BinaryHeap[T])`, `retain(pred)`, `clear()`, `drain() -> $iter[T]` | `append` uses rebuild when the other heap is large (`O(n + m)`) else repeated push | `O(log n)` |
| Convert | `into_vec() -> Vector[T]` (heap order), `into_sorted_vec() -> Vector[T]` (ascending, in place heapsort), `into_iter_sorted() -> $iter[T]` (lazy, pops one by one) | | `O(1)` / `O(n log n)` |
| Capacity | `reserve`, `try_reserve`, `shrink_to_fit` | `ERR_COLL_ALLOC` | `O(n)` |

- The comparison must be a strict weak ordering consistent over the heap's lifetime; changing a key through interior mutability while it is in the heap is a logic error (the heap stays memory-safe, ordering becomes unspecified). For float priorities use `OrderedFloat[F]`.
- **Not provided**: decrease-key / indexed heaps (use `Slab` keys with lazy deletion, or a `BTreeMap[(Priority, SlabKey), V]`), pairing/Fibonacci heaps (`$std::graphs` provides them with graph algorithms).

```vetra
# Worked example: k-way merge of sorted runs with a min-heap (external merge sort inner loop).
$struct: RunHead { $field: u64 key; $field: u32 run; $field: u32 pos; }

$fn:"k_way_merge"(&[Vector[u64]] runs) -> Vector[u64] {
    $var: BinaryHeap[RunHead] heap <- BinaryHeap[RunHead]::with_cmp($lambda(a, b): b.key.cmp(&a.key));   # reversed => min-heap
    $var: u64 total <- 0u;
    for ((i, r) in runs.iter().enumerate()) {
        total <- total + r.len();
        if (!r.is_empty()) { heap.push(RunHead { key: r[0], run: i as u32, pos: 0u32 }); }
    }
    $var: Vector[u64] out <- Vector[u64]::with_capacity(total);
    while (!heap.is_empty()) {
        $var: RunHead h <- heap.pop().unwrap();
        out.push(h.key);
        $var: u32 nxt <- h.pos + 1u32;
        if (nxt as u64 < runs[h.run].len()) {
            heap.push(RunHead { key: runs[h.run][nxt], run: h.run, pos: nxt });
        }
    }
    $ret out;
}
```

## 5.4 Concurrent containers: full specification

Execution classes: `LockFreeQueue`, `RingBuffer`, `ChaseLevWorkStealingDeque`, `ConcurrentHashMap`, `ConcurrentSkipListMap` are lock-free or wait-free and perform no blocking; their `try_*` methods are pure-local atomic sequences (not SYNC-GATEs: the only SYNC-GATE-class atomic is the engine's `__pipeline__` slot commit, which these containers do not use). The blocking-looking forms (`push_wait`, `pop_wait`, `recv`) exist only on `BoundedQueue` and are `ASYNC`: they return `$handle[T]` and complete through `$intr` / `$intr_cycle` when a slot or item becomes available; there is no thread parking.

| Type | Algorithm | Progress | Key operations | Memory reclamation | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `RingBuffer[T]` | Vyukov bounded MPMC ring, per-slot sequence number, power-of-two capacity | lock-free (wait-free SPSC mode via `new_spsc`) | `try_push`, `try_pop`, `available_read`, `available_write`, `capacity` | none (slots reused) | `try_push` on full returns `false`; `push_checked` returns `Err(ERR_COLL_FULL)` |
| `LockFreeQueue[T]` | Michael-Scott linked queue | lock-free (MPMC), wait-free enqueue in MPSC mode | `enqueue`, `try_dequeue`, `is_empty`, `approx_len` | epoch-based reclamation (EBR); hazard pointers selectable via `new_hp()` | unbounded: enqueue allocates a node (`$tier2_dram`), failure -> `ERR_COLL_ALLOC` through `try_enqueue` |
| `ChaseLevWorkStealingDeque[T]` | Chase-Lev dynamic circular deque | owner ops wait-free, `steal_top` lock-free | `push_bottom`, `pop_bottom`, `steal_top -> StealResult[T]` (`Empty`, `Success(T)`, `Retry`), `len_hint` | grown buffers retired through EBR | owner thread only for `*_bottom`; used by `$tc` worker pools |
| `ConcurrentHashMap[K, V]` | `shard_count` independent SwissTables, each guarded by a sharded reader-writer spin word, resize per shard | lock-free reads (optimistic version check), blocking-free writers (CAS the shard word; contended writers retry, never park) | `insert`, `get` (returns a clone: `Option[V]`, `V: Clone`), `get_with(&K, Fn(&V) -> R) -> Option[R]`, `remove`, `entry_and_modify`, `compute_if_absent(K, Fn() -> V)`, `len_approx`, `iter_snapshot()` | per-shard epoch | `shard_count` default `next_pow2(4 * core_count)`; `iter_snapshot` is weakly consistent (never sees a torn entry) |
| `ConcurrentSkipListMap[K, V]` | lock-free skip list (Fraser/Herlihy), probabilistic level `p = 1/4`, max level 32 | lock-free | `insert`, `get`, `remove`, `range(lo, hi) -> $iter[(K, V)]`, `first_entry`, `pop_first` | EBR | sorted concurrent map; Java `ConcurrentSkipListMap` / Rust `crossbeam-skiplist` |
| `CopyOnWriteList[T]` | immutable snapshot swapped via one `$atomic` pointer | reads wait-free, writes copy `O(n)` | `snapshot() -> $arc[[T]]`, `push`, `set`, `remove`, `iter()` (over a snapshot) | `$arc` refcount | for read-mostly listener lists |
| `BoundedQueue[T]` | ring + two async wait lists (`$chan_ring` parity) | lock-free fast path; slow path registers a waker | `push_wait(T) -> $handle[Result[$void, CollectionError]]`, `pop_wait() -> $handle[Result[T, CollectionError]]`, `try_push`, `try_pop`, `close()` | n/a | `ERR_COLL_CLOSED` after `close()` and drain; replaces Java `ArrayBlockingQueue`/`LinkedBlockingQueue`/`SynchronousQueue` (capacity `0` = rendezvous) and Python `queue.Queue` |

```vetra
$enum: StealResult[T] { Empty, Success(T), Retry }

$async $fn:"drain_pipeline"(&BoundedQueue[Frame] q, &ConcurrentHashMap[u64, FlowStats] flows) -> Result[u64, CollectionError] {
    $var: u64 handled <- 0u;
    loop {
        $match: q.pop_wait().await {
            Ok(frame) => {
                flows.entry_and_modify(frame.flow_id, $lambda(s): s.bytes <- s.bytes + frame.len as u64);
                handled <- handled + 1u;
            },
            Err(e) => { if (e == CollectionError::ERR_COLL_CLOSED) { break; } $ret Err(e); }
        }
    }
    $ret Ok(handled);
}
```

- **Memory ordering** (see [`std-concurrency-library.md`](std-concurrency-library.md) for `MemoryOrder`): producers publish with `Release`, consumers observe with `Acquire`; `RingBuffer` slot sequence numbers use `Acquire` loads / `Release` stores, cursor CAS uses `AcqRel`. `Consume` is treated as `Acquire` (conventions alias).
- **ABA**: `LockFreeQueue` and `ChaseLevWorkStealingDeque` are ABA-immune under EBR (a node address is not reused while any pinned reader can still see it); `Slab` keys carry a generation for the same reason.
- **Linearizability**: all of the above are linearizable except `iter_snapshot` and `len_approx`/`approx_len`/`len_hint`, which are explicitly approximate.
- **False sharing**: producer cursor, consumer cursor and each `ConcurrentHashMap` shard word sit on separate `@align(64)` lines (`@align(128)` on Apple-silicon-class targets).

## 5.5 Container selection guide

| Need | First choice | Why | Alternative |
| :--- | :--- | :--- | :--- |
| Sequential, push at end | `Vector[T]` | contiguous, `O(1)` amortised | `SmallVec[T, N]` when length is usually `<= N` |
| Fixed upper bound, no heap | `ArrayVec[T, N]` | never allocates | `$arr[T, N]` + length |
| Queue (single owner) | `Deque[T]` | `O(1)` both ends | `$queue[T]` (concurrent) |
| Lookup by hashable key | `HashMap[K, V]` | `O(1)` avg | `FlatMap` if `< 4096` entries and read-mostly |
| Sorted iteration / range | `BTreeMap[K, V]` | `O(log n)` + ordered | `ConcurrentSkipListMap` if shared |
| Priority scheduling | `BinaryHeap[T]` | 4-ary, cache-friendly | `BTreeMap` when you need removal by key |
| Stable handles | `Slab[T]` | generational keys | `$hash_table[u64, T]` |
| Small dense enum-keyed table | `EnumMap[E, V]` | array, no hashing | |
| Cross-routine hand-off | `BoundedQueue[T]` | async backpressure | `RingBuffer[T]` for busy-poll |
| Read-mostly shared list | `CopyOnWriteList[T]` | wait-free reads | `$frozen $list[T]` |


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

> Section 5.4 is the authoritative algorithm, progress and reclamation specification of these types; this section keeps the original class stubs and their `$tc` integration notes.

High-concurrency wait-free and lock-free containers designed for H-T-W-R multi-scale `$routine`, `$micro_routine`, and `$nano_routine` worker pools under `$tc` schedulers:

- **`ChaseLevWorkStealingDeque[T]`**: Cache-padded dynamic circular deque allowing O(1) wait-free owner LIFO push/pop and lock-free FIFO remote thief steals across SMT hyperthreads.
- **`LockFreeChannelRing[T]`**: Bounded MPMC sequence-tagged ring buffer powering `$chan[T]` and `$tc` `$p0`/`$p1`/`$p2` priority lanes for asynchronous routine pools.
- **`CachePaddedWorkerArray[T]`**: Forces 64-byte hardware cache line alignment (`@align(64)`) per worker slot to eliminate cross-core false sharing when scaling `$micro_routine` and `$nano_routine` execution.

```vetra
$class: "ChaseLevWorkStealingDeque"[T] {
    $attr: capacity: uint64;
    $method: "push_bottom"(T item) -> void {}
    $method: "pop_bottom"() -> Option[T] { $ret None; }
    $method: "steal_top"() -> Option[T] { $ret None; }
}

$class: "LockFreeChannelRing"[T] {
    $attr: capacity: uint64;
    $method: "try_enqueue"(T item) -> bool { $ret true; }
    $method: "try_dequeue"() -> Option[T] { $ret None; }
}

$class: "CachePaddedWorkerArray"[T] {
    $attr: worker_slots: uint32;
}

$class: "ConcurrentSkipListMap"[K: Comparable, V] {
    $attr: max_level: uint32;
    $method: "insert"(K key, V value) -> Option[V] { $ret None; }
    $method: "get"(&K key) -> Option[V] { $ret None; }
    $method: "remove"(&K key) -> Option[V] { $ret None; }
    $method: "pop_first"() -> Option[(K, V)] { $ret None; }
}

$class: "CopyOnWriteList"[T] {
    $attr: version: uint64;
    $method: "snapshot"() -> $arc[[T]] { $ret $arc::new([]); }
    $method: "push"(T item) -> void {}
}

$class: "BoundedQueue"[T] {
    $attr: capacity: uint64;
    $method: "try_push"(T item) -> Result[$void, CollectionError] { $ret Ok(()); }
    $method: "try_pop"() -> Option[T] { $ret None; }
    $method: "close"() -> void {}
}

$class: "ConcurrentHashMap"[K: Hashable + Equatable, V] {
    $attr: shard_count: uint32;
    $method: "insert"(K key, V value) -> Option[V] { $ret None; }
    $method: "get"(&K key) -> Option[V] { $ret None; }
    $method: "remove"(&K key) -> Option[V] { $ret None; }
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
        CachePaddedWorkerArray,
        ConcurrentSkipListMap,
        CopyOnWriteList,
        BoundedQueue,
        Vector,
        LockFreeQueue,
        ArrayVec,
        FlatMap,
        FlatSet,
        Slab,
        EnumMap
    };
    $enum: {
        Entry,
        StealResult,
        Bound,
        StdCollectionError
    };
    $struct: {
        SlabKey,
        SlabEntry,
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

## 9.1 Zero-Allocation Stack Operations with `SmallVec`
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

## 9.2 High-Throughput Thread-Safe Lock-Free RingBuffer
```vetra
at $env:$path::$default <- "std.collections" get { "RingBuffer" }

$fn:"producer_consumer_stream"() -> void {
    $var: RingBuffer[u64] ring <- RingBuffer[u64].new(1024).unwrap();

    # Producer thread pushes data
    ring.try_push(42001);
    ring.try_push(42002);

    # Consumer thread reads data
    $var: Option[u64] item <- ring.try_pop();
    $match: item {
        Some(val) => { $std::io::println("Popped ring value: {val}"); },
        None      => { $std::io::println("Ring empty"); }
    }
}
```

---

# 10. EXTENDED API REFERENCE: MISSING TYPES, COMPLEXITY, ERRORS & PARITY (`$std::collections`)

## 10.1 Complete `Vector[T]`, `LockFreeQueue[T]` & Extended Container Signatures

```vetra
$class: "Vector"[T] {
    $field: $buf[T]: data;
    $field: u64 length;
    $field: u64 capacity;

    $fn:"new"() -> Vector[T];
    $fn:"with_capacity"(u64 cap) -> Vector[T];
    $fn:"push"(T item) -> void;
    $fn:"pop"() -> Option[T];
    $fn:"insert"(u64 index, T item) -> Result[void, CollectionError];
    $fn:"remove"(u64 index) -> Result[T, CollectionError];
    $fn:"swap_remove"(u64 index) -> Result[T, CollectionError];
    $fn:"reserve"(u64 additional) -> void;
    $fn:"shrink_to_fit"() -> void;
    $fn:"as_slice"() -> &[T];
    $fn:"as_mut_slice"() -> &mut [T];
    $fn:"len"() -> u64;
    $fn:"clear"() -> void;
}

$class: "LockFreeQueue"[T] {
    $field: *void head;
    $field: *void tail;
    $field: $atomic[u64]: approx_len;

    $fn:"new"() -> LockFreeQueue[T];
    $fn:"enqueue"(T item) -> void;             # Michael-Scott lock-free CAS push; wait-free on MPSC mode
    $fn:"try_dequeue"() -> Option[T];          # Atomic CAS pop with EBR hazard-pointer reclamation
    $fn:"is_empty"() -> bool;
}
```

- **Additional `HashMap` / `BTreeMap` / `HashSet` / `BinaryHeap` methods**:
  - `HashMap`: `reserve(u64 additional)`, `shrink_to_fit()`, `entry(K key) -> Entry[K, V]` (`or_insert`, `or_insert_with`, `and_modify`), `iter() -> Iterator[(&K, &V)]`.
  - `BTreeMap`: `remove(&K key) -> Option[V]`, `split_off(&K key) -> BTreeMap[K, V]`, `first_key_value()`, `last_key_value()`.
  - `HashSet` / `BTreeSet`: `union(&Self)`, `intersection(&Self)`, `difference(&Self)`, `symmetric_difference(&Self)`, `is_subset(&Self)`.
  - `BinaryHeap`: `from_vec(Vector[T]) -> BinaryHeap[T]` (O(n) Floyd heapify), `into_sorted_vec() -> Vector[T]` (O(n log n)).

## 10.2 Complexity & Memory Overhead Matrix

| Container | Lookup | Insert (avg / worst) | Delete | Space Overhead | `$vmem` Backing |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `Vector[T]` | O(1) | O(1) amort / O(n) | O(n) / O(1) `swap_remove` | `24 B` header | `$tier2_dram` |
| `SmallVec[T, N]` | O(1) | O(1) amort / O(n) | O(n) | `N*sizeof(T) + 24 B` inline | Stack → `$tier2_dram` |
| `Deque[T]` | O(1) | O(1) amort ends | O(1) ends | `32 B` header | `$tier2_dram` |
| `HashMap[K, V]` | O(1) avg | O(1) amort / O(n) | O(1) avg | `1 B` ctrl + slot per bucket (~87.5% max LF) | `$tier2_dram` |
| `BTreeMap[K, V]` | O(log n) | O(log n) | O(log n) | ~1.3× payload (cache-line nodes `B=11`) | `$tier2_dram` |
| `BinaryHeap[T]` | O(1) peek | O(log n) | O(log n) pop | `0 B` per element (4-ary array) | `$tier0_cache` / `$tier2_dram` |
| `RingBuffer[T]` | – | O(1) wait-free (SPSC) / CAS (MPMC) | O(1) | `64 B` cache-padded cursors | `$tier0_cache` |
| `ChaseLevWorkStealingDeque[T]` | – | O(1) wait-free owner | O(1) CAS thief | `128 B` padded `top`/`bottom` | `$tier0_cache` |
| `ConcurrentHashMap[K, V]` | O(1) avg | O(1) sharded | O(1) sharded | `64 * shard_count` B | `$tier2_dram` |
| `ArrayVec[T, N]` | O(1) | O(1) / `ERR_COLL_FULL` | O(n) / O(1) `swap_remove` | `4 B` length + `N*sizeof(T)` inline | owner's tier |
| `FlatMap[K, V]` | O(log n) | O(n) | O(n) | 2 vectors, no per-entry overhead | `$tier2_dram` |
| `Slab[T]` | O(1) | O(1) | O(1) | `8 B` per entry (generation + next-free) | `$tier2_dram` |
| `EnumMap[E, V]` | O(1) | O(1) | O(1) | `(1 + size_of[V])` per variant | owner's tier |
| `ConcurrentSkipListMap[K, V]` | O(log n) exp. | O(log n) exp. | O(log n) exp. | ~1.33 pointers/entry (p=1/4) | `$tier2_dram` |
| `CopyOnWriteList[T]` | O(1) | O(n) copy | O(n) copy | one snapshot per live reader | `$tier2_dram` |
| `BoundedQueue[T]` | – | O(1) / ASYNC wait | O(1) / ASYNC wait | ring + 2 wait lists | `$tier0_cache` / `$tier2_dram` |

## 10.3 Error codes (`StdCollectionError`, extending the conventions `CollectionError`)

Recoverable allocation, capacity, full/closed and ordering failures reuse the `CollectionError` variants of [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md) Section 14 (`ERR_COLL_ALLOC`, `ERR_COLL_CAPACITY_OVERFLOW`, `ERR_COLL_FULL`, `ERR_COLL_CLOSED`, `ERR_COLL_KEY_MISSING`, `ERR_COLL_TIER_PIN`, `ERR_COLL_FROZEN`, `ERR_COLL_NOT_SORTED`; band `E13260..E13279`). The library-specific failures below are the legacy `ERR_COL_101`-`ERR_COL_108` set, re-homed into their own enum so the conventions band stays closed:

```vetra
@error_band("E13280..E13299")
$enum: StdCollectionError : u16 {
    ERR_STDCOL_INDEX_OUT_OF_BOUNDS      = 13280,   # legacy ERR_COL_101
    ERR_STDCOL_CAPACITY_NOT_POW2        = 13281,   # legacy ERR_COL_102
    ERR_STDCOL_HASH_SEED                = 13282,   # legacy ERR_COL_105
    ERR_STDCOL_INVALID_RANGE            = 13283,   # legacy ERR_COL_106
    ERR_STDCOL_CONCURRENT_MODIFICATION  = 13284,   # legacy ERR_COL_107
    ERR_STDCOL_STALE_KEY                = 13285,   # Slab / generational handle with old generation
    ERR_STDCOL_BAD_SHARD_COUNT          = 13286,   # ConcurrentHashMap shard_count == 0 or not a power of two
    ERR_STDCOL_ORDER_VIOLATION          = 13287    # CursorMut::insert_* / FlatMap::from_sorted_unique break key order
}
```

| Legacy code | Now | Trigger | Panics or returns |
| :--- | :--- | :--- | :--- |
| `ERR_COL_101` | `ERR_STDCOL_INDEX_OUT_OF_BOUNDS` | `Vector.insert/remove/swap_remove`, `Deque.index`, `SmallVec.remove` with `index >= len` | `try_*` returns it; plain forms `$panic` |
| `ERR_COL_102` | `ERR_STDCOL_CAPACITY_NOT_POW2` | `RingBuffer::new(cap)` / `ChaseLevWorkStealingDeque::new(cap)` with `cap == 0` or not a power of two | returns `Err` (the ring constructors are fallible: `-> Result[RingBuffer[T], StdCollectionError]`); `Deque::new` rounds up instead |
| `ERR_COL_103` | `ERR_COLL_CAPACITY_OVERFLOW` | `reserve()` / geometric growth beyond `isize::MAX` bytes | `try_reserve` returns; `reserve` `$panic`s |
| `ERR_COL_104` | `ERR_COLL_ALLOC` | `$vmem` slab / page allocation failure | `try_*` returns; infallible forms `$panic` |
| `ERR_COL_105` | `ERR_STDCOL_HASH_SEED` | CSPRNG seed read failed at table creation | constructors `$panic` (`HashMap::try_new` returns) |
| `ERR_COL_106` | `ERR_STDCOL_INVALID_RANGE` | `BTreeMap::try_range(lo, hi)` with `lo > hi` | `Result`; `range` itself `$panic`s |
| `ERR_COL_107` | `ERR_STDCOL_CONCURRENT_MODIFICATION` | structural mutation observed through a dynamic (`$any`/FFI) iterator | `Result` |
| `ERR_COL_108` | `ERR_COLL_FULL` | `RingBuffer::push_checked`, `ArrayVec::try_push` on a full container | `Result`; plain `try_push` on `RingBuffer` returns `false` |

The legacy spellings `ERR_COL_101`-`ERR_COL_108` are still quoted by [`containers-and-constants.md`](../../conventions/containers-and-constants.md) Section 5; they are documentation aliases of the members in the table above (same meaning, no separate numeric code).

Registry follow-up: both `StdCollectionError` (`E13280..E13299`) and the sibling bands `E13300..E13399` used by the other `std/core` libraries in this wave are logged as `R2-C3-01` for the registrar (Section 8.12 rows).

## 10.4 Thread-Safety, Memory Ownership & Platform Notes

- **Ownership**: all containers own their elements and invoke `$drop` on each element in reverse/slot order when cleared or dropped. `get(&K)` returns a borrow-checked `Option[&V]` tied to the lifetime of the container borrow.
- **Thread-safety**: `Vector`, `SmallVec`, `Deque`, `HashMap`, `BTreeMap`, `HashSet`, `BTreeSet`, and `BinaryHeap` are `Send` (if `T`/`K`/`V` are `Send`) and `Sync` for read-only operations. `RingBuffer`, `LockFreeQueue`, and `ConcurrentHashMap` are `Send + Sync` for concurrent mutation. `ChaseLevWorkStealingDeque` requires single-owner `push_bottom`/`pop_bottom` and allows multi-thread `steal_top`.
- **SIMD & Cache-Line Notes**: `HashMap` uses AVX2 (`_mm256_cmpeq_epi8` / 32-slot) or SSE2/NEON (`16`-slot) group probing; on scalar targets it falls back to SWAR 8-byte bit-twiddling (`0x80` high-bit mask). `RingBuffer` aligns `write_cursor` and `read_cursor` to 64-byte (`@align(64)`) boundaries to prevent false sharing.

## 10.5 Parity with Other Standard Libraries

| Feature | C | C++ (STL) | Python | Rust (`std`) | Java (`java.util`) | Vetra (`$std::collections`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Growable array | – | `std::vector` | `list` | `Vec<T>` | `ArrayList<E>` | `Vector[T]` |
| Small-buffer vector | – | `llvm::SmallVector` | – | `smallvec::SmallVec` | – | `SmallVec[T, N]` |
| Double-ended queue | – | `std::deque` | `collections.deque` | `VecDeque<T>` | `ArrayDeque<E>` | `Deque[T]` |
| SwissTable / Hash map | – | `absl::flat_hash_map` | `dict` | `hashbrown::HashMap` | `HashMap[K, V]` | `HashMap[K, V]` |
| Ordered B-Tree map | – | `std::map` (RB-Tree) | – | `BTreeMap[K, V]` | `TreeMap<K, V>` | `BTreeMap[K, V]` |
| Priority queue | – | `std::priority_queue` | `heapq` | `BinaryHeap[T]` | `PriorityQueue<E>` | `BinaryHeap[T]` |
| Concurrent map | – | `tbb::concurrent_hash_map` | – | `dashmap::DashMap` | `ConcurrentHashMap` | `ConcurrentHashMap[K, V]` |
| Sorted concurrent map | – | `tbb` (none) | – | `crossbeam-skiplist` | `ConcurrentSkipListMap` | `ConcurrentSkipListMap[K, V]` |
| Flat sorted map | – | `std::flat_map` (C++23) | `sortedcontainers` | `vec_map`/`BTreeMap` | – | `FlatMap[K, V]` |
| Stable-handle arena | – | `std::hive` (C++26) | – | `slab` / `slotmap` | – | `Slab[T]` |
| Fixed-capacity vector | – | `std::inplace_vector` (C++26) | – | `arrayvec` | – | `ArrayVec[T, N]` |
| Blocking bounded queue | – | `tbb::concurrent_bounded_queue` | `queue.Queue` | `crossbeam::bounded` | `ArrayBlockingQueue` | `BoundedQueue[T]` (ASYNC, no thread parking) |
| Copy-on-write list | – | – | – | `arc-swap` + `Vec` | `CopyOnWriteArrayList` | `CopyOnWriteList[T]` |
| Enum-indexed map / set | – | `std::array` indexed by enum | `enum.Flag` | `enum_map` | `EnumMap` / `EnumSet` | `EnumMap[E, V]` |

## 10.6 Test & Benchmark Guidance

- **Differential & property tests**: compare `HashMap` and `BTreeMap` against a reference associative array across 10⁵ random `insert`/`remove`/`get` sequences including high-collision keys (`hash % 16 == 0`) to exercise tombstone (`0xFE`) recycling.
- **Concurrency stress**: run `RingBuffer` and `LockFreeQueue` under 8 producers + 8 consumers verifying strict FIFO per-producer ordering and zero lost or duplicated items.
- **Benchmarking**: measure L1-resident `SmallVec[u64, 8]` vs heap `Vector[u64]` allocation latency and SwissTable probe throughput at 85% load factor.

```vetra
at $env:$path::$default <- "std.collections" get { "HashMap", "BTreeMap", "BinaryHeap" }

$fn:"ordered_top_k"() -> void {
    $var: HashMap[string, u64] scores <- HashMap[string, u64].with_capacity(16u);
    scores.insert("alpha", 42u);
    scores.insert("beta", 99u);
    scores.insert("gamma", 17u);

    $var: BTreeMap[u64, string] by_score <- BTreeMap[u64, string].new();
    $var: BinaryHeap[u64] max_heap <- BinaryHeap[u64].new_max();
    max_heap.push(42u);
    max_heap.push(99u);
    max_heap.push(17u);
    $assert(max_heap.pop() == Some(99u));
}
```

## 10.7 Migration table: C / C++ / Java / Python / Rust to Vetra `$std::collections`

| Upstream | Symbol | Vetra | Status |
| :--- | :--- | :--- | :--- |
| C++ | `std::vector` (all members) | `Vector[T]` / `$list[T]` | covered 10.1 |
| C++ | `std::deque` (`push_*`, `emplace_*`, `insert`, `erase`, `shrink_to_fit`) | `Deque[T]` 2.3 | covered |
| C++ | `std::map` / `std::set` (RB-tree), `lower_bound/upper_bound/equal_range` | `BTreeMap`/`BTreeSet` 4.1-4.2 (`range(Bound, Bound)` replaces the iterator pair) | covered |
| C++ | `std::multimap` / `multiset` | `BTreeMap[K, Vector[V]]` | N-A as a type (documented replacement) |
| C++ | `std::unordered_map` bucket interface (`bucket_count`, `load_factor`, `max_load_factor`, `rehash`) | `capacity()`, `reserve`; load factor fixed 0.875 (not user tunable: tuning it would break SIMD group invariants) | N-A with reason |
| C++ | `std::flat_map`, `std::flat_set` (C++23) | `FlatMap`, `FlatSet` 2.3.1 | added |
| C++ | `std::inplace_vector` (C++26), `boost::static_vector` | `ArrayVec[T, N]` | added |
| C++ | `std::hive` (C++26), `plf::colony` | `Slab[T]` (stable handles; no pointer stability guarantee across `Slab` growth because handles, not pointers, are stable) | added (different guarantee) |
| C++ | `std::priority_queue`, `make_heap/push_heap/pop_heap/sort_heap` | `BinaryHeap[T]` 5.3; free functions in [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md) | covered |
| C++ | `std::list` / `forward_list` | `$linked_list[T]` (conventions 2.1) | covered elsewhere |
| C++ | `std::bitset`, `vector<bool>` | `$set[uintN]` dense form / `BitVec` in `$std::bits` | covered elsewhere |
| C++ | `tbb::concurrent_hash_map`, `tbb::concurrent_queue`, `tbb::concurrent_bounded_queue` | `ConcurrentHashMap`, `LockFreeQueue`, `BoundedQueue` 5.4 | covered |
| Java | `ArrayList`, `LinkedList`, `ArrayDeque`, `Stack`, `Vector` | `Vector`, `$linked_list`, `Deque`; `Stack`/`Vector` N-A (legacy synchronized) | covered / N-A |
| Java | `HashMap`, `LinkedHashMap`, `TreeMap`, `IdentityHashMap`, `WeakHashMap`, `Hashtable` | `HashMap`, `$dict` (insertion order), `BTreeMap`; `IdentityHashMap` = `HashMap[usize, V]` over `addr()`; `WeakHashMap` N-A (no GC, use `$weak`) | covered / N-A |
| Java | `EnumMap`, `EnumSet` | `EnumMap[E, V]`; `EnumSet[E]` = `$set[uintN]` bitmask | added |
| Java | `PriorityQueue` | `BinaryHeap` | covered |
| Java | `ConcurrentHashMap`, `ConcurrentSkipListMap`, `ConcurrentLinkedQueue`, `CopyOnWriteArrayList` | 5.4 | covered |
| Java | `ArrayBlockingQueue`, `LinkedBlockingQueue`, `SynchronousQueue`, `DelayQueue`, `LinkedTransferQueue` | `BoundedQueue[T]` (rendezvous at capacity 0); `DelayQueue` = `BinaryHeap` keyed by deadline + `$timer` | covered |
| Java | `Collections.unmodifiableList`, `List.of`, `Map.of` | `$frozen` qualifier (conventions 11.3) | covered elsewhere |
| Python | `list`, `dict`, `set`, `frozenset`, `collections.deque` | `Vector`/`$list`, `$dict`, `$set`, `$frozen_set`, `Deque` | covered |
| Python | `heapq` (`heappush`, `heappop`, `heapify`, `nlargest`, `nsmallest`, `merge`) | `BinaryHeap`, `into_iter_sorted().take(k)`, `k_way_merge` example | covered |
| Python | `bisect`, `sortedcontainers.SortedDict/SortedList` | `Vector::binary_search`, `BTreeMap`, `FlatMap` | covered |
| Python | `queue.Queue/LifoQueue/PriorityQueue/SimpleQueue` | `BoundedQueue`, `Vector` as stack, `BinaryHeap` | covered |
| Rust | `Vec`, `VecDeque`, `HashMap`, `HashSet`, `BTreeMap`, `BTreeSet`, `BinaryHeap`, `LinkedList` | as table above | covered |
| Rust | `smallvec`, `arrayvec`, `slab`, `slotmap`, `indexmap`, `hashbrown`, `dashmap`, `crossbeam::{ArrayQueue, SegQueue, deque, skiplist}` | `SmallVec`, `ArrayVec`, `Slab`, `$dict`, `HashMap`, `ConcurrentHashMap`, `RingBuffer`/`LockFreeQueue`/`ChaseLevWorkStealingDeque`/`ConcurrentSkipListMap` | covered / added |
| Rust | `im`/`rpds` persistent collections | graph/persistent trees: [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md) | cross-link |

## 10.8 Tests and benchmarks (`$test:` / `$bench:`)

```vetra
$test: "hashmap_matches_btreemap_reference_100k_ops" {
    $var: HashMap[u64, u64] h <- HashMap[u64, u64]::new();
    $var: BTreeMap[u64, u64] b <- BTreeMap[u64, u64]::new();
    $var: u64 seed <- 0x9E3779B97F4A7C15u;
    for (i in 0..100000u) {
        seed <- seed * 6364136223846793005u + 1442695040888963407u;
        $var: u64 k <- (seed >> 33) % 4096u;           # heavy collisions, exercises tombstone recycling
        $match: (seed >> 62) {
            0 => { $assert(h.insert(k, i) == b.insert(k, i)); },
            1 => { $assert(h.remove(&k) == b.remove(&k)); },
            _ => { $assert(h.get(&k) == b.get(&k)); }
        }
    }
    $assert(h.len() == b.len());
}

$test: "deque_wraparound_keeps_order" {
    $var: Deque[u32] d <- Deque[u32]::new(4u);
    for (i in 0..3u32) { d.push_back(i); }
    $assert(d.pop_front() == Some(0u32));
    d.push_back(3u32); d.push_back(4u32);                 # head wraps, then growth re-linearises
    $assert(d.make_contiguous() == [1u32, 2u32, 3u32, 4u32]);
}

$test: "ring_rejects_non_power_of_two" {
    $assert(RingBuffer[u64]::new(1000u).is_err());
    $assert(RingBuffer[u64]::new(1024u).is_ok());
}

$test: "slab_stale_key_is_none" {
    $var: Slab[str] s <- Slab[str]::new();
    $var: SlabKey k <- s.insert("a");
    s.remove(k);
    $var: SlabKey k2 <- s.insert("b");                    # reuses the slot, new generation
    $assert(s.get(k).is_none() && s.get(k2) == Some(&"b"));
}

$bench: "swiss_probe_hit_85pct_load"(iterations: 100, warmup: 5) {
    $var: HashMap[u64, u64] m <- HashMap[u64, u64]::with_capacity(1u << 20);
    for (i in 0..(((1u << 20) * 85u) / 100u)) { m.insert(i * 2654435761u, i); }
    $var: u64 acc <- 0u;
    for (i in 0..1000000u) { acc <- acc + *m.get(&((i % 900000u) * 2654435761u)).unwrap(); }
    black_box(acc);
}

$bench: "mpmc_ring_8p8c_throughput"(iterations: 20, warmup: 2) {
    $var: RingBuffer[u64] r <- RingBuffer[u64]::new(1u << 16).unwrap();
    black_box(run_8_producers_8_consumers(&r, 10_000_000u));
}
```

Additional guidance: run concurrency stress under `vetra test --sanitize=thread`; verify EBR safety with `--sanitize=address` (freed node must not be touched after the epoch advances); the HashDoS test feeds colliding keys for `FoldHasher` and asserts `DefaultHasher` keeps `get` at `<= 3x` the random-key probe count.


---

# ADDENDUM: `array` MODULE PARITY (add-only)

Python `array` public names: variables `typecodes`, `ArrayType`; class `array`. Vetra: `TypedArray[T]` over a typecode enum, contiguous, `T` a fixed-width primitive. Errors use `StdCollectionError` names with PENDING numbers (`ERR_ARRAY_BAD_TYPECODE`, `ERR_ARRAY_BAD_LENGTH`, `ERR_ARRAY_FROM_LIST_TYPE`, `ERR_ARRAY_EMPTY_POP`, `ERR_ARRAY_VALUE_NOT_FOUND`, `ERR_ARRAY_UNICODE_UNSUPPORTED_TYPECODE`); the three typecode-dependent names below are the ones missing before this addendum.

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `typecodes` | `$const ARRAY_TYPECODES: str` | `"bBuwhHiIlLqQfd"`; float codes `f d` need the float gate |
| `ArrayType` | alias of `TypedArray` | |
| `array(typecode, initializer)` | `TypedArray[T]::new(ArrayTypecode tc) -> Result[TypedArray[T], StdCollectionError]` | `tc` enum: `SignedChar UnsignedChar WideChar Short UnsignedShort Int UnsignedInt Long UnsignedLong LongLong UnsignedLongLong Float Double` (`b B u h H i I l L q Q f d`, `w` = `Utf32Char`) |
| `.typecode` | `$method: "typecode"() -> ArrayTypecode` | missing before |
| `.itemsize` | `$method: "itemsize"() -> uint32` | |
| `.fromlist(list)` | `$method: "from_list"(&[T] items) -> Result[void, StdCollectionError]` | all-or-nothing: no partial append on type error; missing before |
| `.buffer_info()` | `$method: "buffer_info"() -> (uint64, uint64)` | (address, length in items); missing before |
| `.append .extend .insert .pop .remove .reverse .count .index` | `append extend insert pop remove reverse count index` | `pop` returns `Result` |
| `.byteswap` | `byteswap() -> void` | item sizes 1,2,4,8 |
| `.frombytes .tobytes` | `from_bytes(&[uint8]) -> Result[void, ...]`, `to_bytes() -> $list[uint8]` | length must be a multiple of `itemsize` |
| `.fromfile .tofile` | `from_file(&Read f, uint64 n)`, `to_file(&Write f)` | std-io |
| `.fromunicode .tounicode` | `from_str(str s)`, `to_str() -> str` | only `WideChar`/`Utf32Char` arrays |
| `.tolist` | `to_list() -> $list[T]` | |
| slicing, `+`, `*`, `==`, ordering | operators via traits | |

Tests: typecode table round trip, `from_list` atomicity on a bad item, `buffer_info` length, `byteswap` twice is identity, `from_bytes` length guard.

> **RESOLVED (owner decision 2026-11-19): `$stack` and growth rules.** `$stack[T]` (see [`stack-container-and-operations.md`](../../conventions/stack-container-and-operations.md)) lives in `std/dsa`, not here; this library's `Vector[T]` growth must follow the container rules in `.dmp/.fmt/vetra-containers.md` §9 (lazy empty, geometric growth). No signature changes found.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.

# 11. ORDERED CONTAINERS AND ABSTRACT INTERFACES ($std::collections, $std::collections::abstract_interfaces)

- **NOTE**: This specification extends `std-collections-library.md` (this document, sections 1 to 10) (`$pkg: "std-collections"`, registered in `$default` scope) with Vetra's high-level associative/sequence containers (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`) and all 26 **`$std::collections::abstract_interfaces`** abstract base traits/protocols, backed by `$vmem` arenas and the SwissTable / ring-buffer primitives of `std-collections-library.md` (this document, sections 1 to 10).
- **NOTE**: For low-level systems containers (`Vector`, `SmallVec`, `Deque`, `HashMap`, `BTreeMap`, `BinaryHeap`, `ConcurrentHashMap`, `LockFreeQueue`), see `std-collections-library.md` (this document, sections 1 to 10). The language-level container conventions (`$list`, `$dict`, `$set`, `$deque`, tuples) are in [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md); iterator vocabulary (`Iterator`, `DoubleEndedIterator`, `FromIterator`, `Extend`, `IntoIterator`) is owned by [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md) and is reused here, not redefined.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** (`E0801`-`E0808`). Collection protocol hooks map to Vetra `$trait` methods (`iter()`, `next()`, `len()`, `contains()`, `get_item()`, `set_item()`, `del_item()`, `missing()`, `reversed()`, `hash()`, `call()`). Inside classes the anti-dunder forms `$_x` / `x_$` are used for private members.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: the 18 legacy ordinal ids `ERR_COL_001`..`ERR_COL_018` are retired as *codes*. Recoverable failures that already exist in the shared collection vocabulary are reported with [`CollectionError`](../../conventions/collections-and-data-structures.md) (`E13260..E13279`) or [`StdCollectionError`](std-collections-library.md) (`E13280..E13299`); the remaining abstract interface-protocol failures are the typed `$enum` [`CollectionInterfaceError`](#134-error-enum-collectioninterfaceerror-e13371e13376) (`E13371..E13376`). The legacy ordinals survive only as the mapping table of section 13.4. Signature tables carry no receiver parameter (the instance is reached through `$cslf` in bodies); read-only versus mutating operations are stated in each contract.

## 11.0 Sub-table of contents

12. Architecture & `$vmem` backing, execution classes
13. `$std::collections` high-level containers (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`/`UserList`/`UserString`)
14. `$std::collections::abstract_interfaces` abstract base traits (26) + registration, mixin methods, virtual subclassing
15. Coroutine / generator state machines (`$stmac`)
16. Export surface
17. Full signature reference for every container (6.1-6.8)
18. Worked examples
19. Mapping of the abstract interface set to C++ concepts, Java interfaces and Rust traits
20. Mutation during iteration, ordering and equality rules
21. Memory, tiers and thread-safety
22. Platform / numerics notes
23. Migration tables (C / C++ / Java / Python / Rust -> Vetra)
24. Extended API reference: complexity, errors (`CollectionInterfaceError`), tests & benchmarks

---

# 12. ARCHITECTURE & `$vmem` BACKING (`$pkg: "std-collections"`)

| Sub-Namespace | Domain | Core Constructs | `$vmem` Backing |
| :--- | :--- | :--- | :--- |
| **`$std::collections`** | High-Level Containers | `Counter[K]`, `OrderedDict[K, V]`, `defaultdict[K, V]`, `ChainMap[K, V]`, `namedtuple`, `BoundedDeque[T]`, `UserDict[K, V]`, `UserList[T]`, `UserString` | `$vmem.$tier2_dram` (SwissTable + intrusive linked ring) |
| **`$std::collections::abstract_interfaces`** | Abstract Collection Traits | All 26 abstract interface traits (`Container`, `Hashable`, `Iterable`, `Iterator`, `Reversible`, `Generator`, `Sized`, `Callable`, `Collection`, `Sequence`, `MutableSequence`, `ByteString`, `Buffer`, `Set`, `MutableSet`, `Mapping`, `MutableMapping`, `MappingView`, `KeysView`, `ItemsView`, `ValuesView`, `Awaitable`, `Coroutine`, `AsyncIterable`, `AsyncIterator`, `AsyncGenerator`) + `register()` | Zero-overhead `$trait` static dispatch + optional `$dyn` vtable (a `.rodata` table; no heap) |

## 12.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** (synchronous, never parks) | every container method of section 2 and 6 on data resident in `$tier0_cache`..`$tier2_dram` | pure CPU work on the calling `$routine`; no lock, no `SYNC-GATE`; operations that may touch many elements (`Counter.elements`, `rotate`, `most_common`) insert `$yield` points every `2^14` element-steps so a `$tc` quantum is never starved |
| **ASYNC** | `AsyncIterable`/`AsyncIterator`/`AsyncGenerator`/`Awaitable`/`Coroutine` protocol methods; `*_async` variants of the tier-migrating operations (`place_async`) | return `$handle[T]` / `Awaitable[T]` immediately; completion via `$intr_cycle` |
| **SYNC-GATE** | none | the library owns no ISR ack, page-table commit, ECC trap or durability fence; slab growth reaches the TLB commit through the allocator, which is the allocator's gate, not this library's |

Nothing in this library blocks the OS thread: the only suspension points are explicit (`await`, `$yield`). A container located in a slow tier (`$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) is accessed only through the `*_async` placement API of `std-collections-library.md`; the high-level containers here are always `$tier2_dram` resident (BoundedDeque with `maxlen <= 4096` elements of at most 16 bytes may be placed in `$tier0_cache` by the allocator hint `place_hint($tier0_cache)`).

---

# 13. `$std::collections` — HIGH-LEVEL CONTAINERS

## 13.1 `Counter[K]` (Multiset / Bag)
Hashable-key tally mapping returning `0` on missing keys without inserting them (Python `collections.Counter`, Guava `Multiset`, C++ `std::unordered_map<K, size_t>` + helpers):
- **Constructors**: `Counter()`, `Counter(iterable)`, `Counter(mapping)`, `Counter(**kwargs)`.
- **Methods**:
  - `elements() -> Iterator[K]`: Yields each element repeated as many times as its count (ignores counts `<= 0`); order is first-insertion order of the keys.
  - `most_common(n: Optional[int64] = $none) -> List[Tuple[K, int64]]`: Returns top-`n` `(elem, count)` pairs in descending order (or all if `n == $none`) using an O(N log n) heap select; ties keep first-insertion order (stable).
  - `subtract(iterable_or_mapping) -> void`: Subtracts counts in-place (negative and zero counts allowed).
  - `update(iterable_or_mapping) -> void`: Adds counts in-place.
  - `total() -> int64`: Sum of all counts (may be negative if negative counts were stored).
  - `clear()`, `copy()`, `fromkeys(...)` (fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT`; legacy `ERR_COL_009`).
- **Multiset Operators**: `c1 + c2`, `c1 - c2`, `c1 & c2` (min), `c1 | c2` (max), unary `+c`, unary `-c`, `==`, `!=`, `<=` / `<` / `>=` / `>` (multiset inclusion, counts compared per key; Python 3.10 semantics) plus the in-place forms `+=`, `-=`, `&=`, `|=`.

## 13.2 `OrderedDict[K, V]`
Insertion-ordered SwissTable with an intrusive doubly-linked node ring in `$vmem.$tier2_dram` for O(1) reordering:
- `move_to_end(key: K, last: bool = true) -> void`: Moves existing `key` to the right (`last=true`) or left (`last=false`) in O(1); fails with `ERR_COLL_KEY_MISSING` if missing (legacy `ERR_COL_003`).
- `popitem(last: bool = true) -> Tuple[K, V]`: Removes and returns `(key, value)` in LIFO (`last=true`) or FIFO (`last=false`) order; fails with `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` if empty.
- `reversed() -> Iterator[K]`: Reverse key iteration in O(1) per step.
- **Order-Sensitive Equality**: `od1 == od2` is `true` iff keys, values, **and insertion order** match. `|` / `|=` merge (Python 3.9): right operand wins on conflict, ordering follows the left operand then new keys.

## 13.3 `defaultdict[K, V]`
- **Fields**: `default_factory: Optional[Callable[[], V]]`.
- **Behavior**: On `d[key]` lookup miss, invokes `missing(key)`: if `default_factory != $none`, calls `default_factory()`, inserts `d[key] = val`, and returns `val`; if `default_factory == $none`, fails with `ERR_COLL_KEY_MISSING`. `get(key)` and `contains(key)` never invoke the factory.
- **Methods**: `copy() -> defaultdict[K, V]` (shares the factory, shallow-copies the entries).

## 13.4 `ChainMap[K, V]`
Multi-scope layered mapping view without copying underlying dictionaries:
- **Fields**: `maps: List[MutableMapping[K, V]]`.
- **Properties & Methods**: `new_child(m: Optional[MutableMapping[K, V]] = $none, **kwargs) -> ChainMap[K, V]`, `parents -> ChainMap[K, V]`. Reads search `maps[0] -> maps[1] -> ...` in priority order; writes/deletes affect **only `maps[0]`**. `len()` is the size of the union of key sets; iteration order is the reverse of `maps` order of first appearance (Python semantics).

## 13.5 `namedtuple` Factory
```vetra
$fn: namedtuple(
    typename: string,
    field_names: Union[string, Sequence[string]],
    rename: bool = false,
    defaults: Optional[Iterable[Any]] = $none,
    module: Optional[string] = $none
) -> Type[Tuple]
```
Generates an immutable `$cls` backed by a packed tuple record with positional/keyword constructors, `make(iterable)`, `asdict()`, `replace(**kwargs)`, `fields`, and `field_defaults` (fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` on invalid/duplicate names when `rename=false`; legacy `ERR_COL_010`). Because Vetra resolves types at compile time, the factory is `$comptime`: `field_names` MUST be a compile-time constant and the generated type is an ordinary nominal `$struct`-layout record (field order = declaration order, no padding beyond natural alignment). For static code prefer `$struct` with `$derive(Eq, Ord, Hash, Copy)`; `namedtuple` exists for Python-parity data-driven schemas and for `UserDict`-style dynamic field lists.

## 13.6 `BoundedDeque[T]` (Bounded Double-Ended Ring Buffer)
Backed by `$std::collections::deque::Deque[T]` in `$vmem.$tier2_dram` with optional `maxlen: Optional[int64]`:
- **O(1) Ends**: `append(x)`, `appendleft(x)`, `pop()`, `popleft()`. When `len == maxlen`, appending at one end atomically evicts the opposite end.
- **Bulk & Index Ops**: `extend(iterable)`, `extendleft(iterable)` (reverses input order, Python semantics), `rotate(n: int64 = 1)`, `clear()`, `copy()`, `count(x)`, `index(x, start=0, stop=$none)`, `insert(i, x)` (fails with `ERR_COLL_FULL` if `len == maxlen`), `remove(value)`, `reverse()`, `maxlen` read-only property.

## 13.7 `UserDict[K, V]`, `UserList[T]`, `UserString`
Subclass-friendly wrapper classes exposing `.data` (`Dict[K, V]`, `List[T]`, `string`) so user subclasses can override `get_item`, `set_item`, `append`, etc. cleanly. They implement `MutableMapping[K, V]`, `MutableSequence[T]` and `Sequence[char32]` respectively purely through the abstract interface mixin methods, so overriding the five required abstract methods changes the behaviour of every derived method (`update`, `setdefault`, `extend`, `pop`, ...). `UserString` additionally forwards the full `str` method set (`upper`, `split`, `format`, ...) to `.data` and re-wraps results in the subclass type.

---

# 14. `$std::collections::abstract_interfaces` — ALL 26 ABSTRACT BASE TRAITS

Every abstract interface is defined as a Vetra `$trait` with structural satisfaction, virtual `register(subclass)` support, and default mixin methods:

| Abstract Interface Trait | Required Abstract Methods | Provided Mixin Methods | Inherits From |
| :--- | :--- | :--- | :--- |
| **`Container[T]`** | `contains(x: Any) -> bool` | — | — |
| **`Hashable`** | `hash() -> int64` | — | — |
| **`Iterable[T]`** | `iter() -> Iterator[T]` | — | — |
| **`Iterator[T]`** | `next() -> T`, `iter() -> Iterator[T]` | `iter() -> $cslf` | `Iterable[T]` |
| **`Reversible[T]`** | `reversed() -> Iterator[T]` | — | `Iterable[T]` |
| **`Generator[Y, S, R]`** | `send(val: S) -> Y`, `throw(exc) -> Y` | `iter()`, `next()`, `close()` | `Iterator[Y]` |
| **`Sized`** | `len() -> int64` | — | — |
| **`Callable[P, R]`** | `call(*args) -> R` | — | — |
| **`Collection[T]`** | `contains`, `iter`, `len` | — | `Sized`, `Iterable[T]`, `Container[T]` |
| **`Sequence[T]`** | `get_item(index)`, `len()` | `contains`, `iter`, `reversed`, `index(val, start, stop)`, `count(val)` | `Reversible[T]`, `Collection[T]` |
| **`MutableSequence[T]`** | `get_item`, `set_item`, `del_item`, `len`, `insert(i, val)` | `append`, `clear`, `reverse`, `extend`, `pop`, `remove`, `iadd` | `Sequence[T]` |
| **`ByteString`** | `get_item`, `len` | `Sequence[uint8]` mixins | `Sequence[uint8]` |
| **`Buffer`** | `buffer(flags: int32) -> memoryview`, `release_buffer(view)` | — | — |
| **`Set[T]`** | `contains`, `iter`, `len` | `le`, `lt`, `eq`, `ne`, `gt`, `ge`, `and`, `or`, `sub`, `xor`, `isdisjoint` | `Collection[T]` |
| **`MutableSet[T]`** | `contains`, `iter`, `len`, `add(v)`, `discard(v)` | `clear`, `pop`, `remove`, `ior`, `iand`, `ixor`, `isub` | `Set[T]` |
| **`Mapping[K, V]`** | `get_item(k)`, `iter`, `len` | `contains`, `keys()`, `items()`, `values()`, `get(k, default)`, `eq`, `ne` | `Collection[K]` |
| **`MutableMapping[K, V]`** | `get_item`, `set_item`, `del_item`, `iter`, `len` | `pop`, `popitem`, `clear`, `update`, `setdefault` | `Mapping[K, V]` |
| **`MappingView`** | — | `len()` | `Sized` |
| **`KeysView[K]`** | — | `contains`, `iter` | `MappingView`, `Set[K]` |
| **`ItemsView[K, V]`** | — | `contains`, `iter` | `MappingView`, `Set[Tuple[K, V]]` |
| **`ValuesView[V]`** | — | `contains`, `iter` | `MappingView`, `Collection[V]` |
| **`Awaitable[T]`** | `await() -> Generator[Any, $none, T]` | — | — |
| **`Coroutine[Y, S, R]`** | `send(val: S) -> Y`, `throw(exc) -> Y` | `await()`, `close()` | `Awaitable[R]` |
| **`AsyncIterable[T]`** | `aiter() -> AsyncIterator[T]` | — | — |
| **`AsyncIterator[T]`** | `anext() -> Awaitable[T]`, `aiter()` | `aiter() -> $cslf` | `AsyncIterable[T]` |
| **`AsyncGenerator[Y, S]`** | `asend(val: S) -> Awaitable[Y]`, `athrow(exc) -> Awaitable[Y]` | `aiter()`, `anext()`, `aclose()` | `AsyncIterator[Y]` |

## 14.1 Trait declarations (normative signatures)

```vetra
$trait: Container[T]      { $fn:"contains"(&T x) -> bool; }
$trait: Hashable          { $fn:"hash"() -> int64; }
$trait: Sized             { $fn:"len"() -> int64; }
$trait: Iterable[T]       { $fn:"iter"() -> Iterator[T]; }
$trait: Reversible[T]: Iterable[T] { $fn:"reversed"() -> Iterator[T]; }
$trait: Callable[P, R]    { $fn:"call"(P args) -> R; }

$trait: Collection[T]: Sized + Iterable[T] + Container[T] {}

$trait: Sequence[T]: Reversible[T] + Collection[T] {
    $fn:"get_item"(int64 index) -> Result[T, CollectionInterfaceError];     # negative index counts from the end
    $fn:"get_slice"(int64 start, int64 stop, int64 step = 1) -> Result[$list[T], CollectionInterfaceError];
    # mixins (defaulted, may be overridden for speed)
    $fn:"contains"(&T x) -> bool;                                    # O(n) linear scan through iter()
    $fn:"index"(&T val, int64 start = 0, Option[int64] stop = $none) -> Result[int64, CollectionInterfaceError];
    $fn:"count"(&T val) -> int64;
    $fn:"reversed"() -> Iterator[T];                                    # indexes len-1 .. 0 through get_item
}

$trait: MutableSequence[T]: Sequence[T] {
    $fn:"set_item"(int64 index, T val) -> Result[void, CollectionInterfaceError];
    $fn:"del_item"(int64 index) -> Result[void, CollectionInterfaceError];
    $fn:"insert"(int64 index, T val) -> Result[void, CollectionError];
    $fn:"append"(T val) -> Result[void, CollectionError];         # insert(len, val)
    $fn:"clear"() -> void;                                          # repeated pop() until empty
    $fn:"reverse"() -> void;                                        # swaps through get_item/set_item
    $fn:"extend"[I: Iterable[T]](I values) -> Result[void, CollectionError];
    $fn:"pop"(int64 index = -1) -> Result[T, CollectionInterfaceError]; # ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER if empty
    $fn:"remove"(&T val) -> Result[void, CollectionInterfaceError];     # ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND
    $fn:"iadd"[I: Iterable[T]](I values) -> Result[void, CollectionError];
}

$trait: Set[T]: Collection[T] {
    $fn:"le"(&Set[T] other) -> bool;       $fn:"lt"(&Set[T] other) -> bool;
    $fn:"ge"(&Set[T] other) -> bool;       $fn:"gt"(&Set[T] other) -> bool;
    $fn:"eq"(&Set[T] other) -> bool;       $fn:"ne"(&Set[T] other) -> bool;
    $fn:"and"(&Set[T] other) -> $set[T];   $fn:"or"(&Set[T] other) -> $set[T];
    $fn:"sub"(&Set[T] other) -> $set[T];   $fn:"xor"(&Set[T] other) -> $set[T];
    $fn:"isdisjoint"(&Set[T] other) -> bool;
}

$trait: MutableSet[T]: Set[T] {
    $fn:"add"(T v) -> Result[void, CollectionError];
    $fn:"discard"(&T v) -> void;                                   # never fails
    $fn:"remove"(&T v) -> Result[void, CollectionInterfaceError];        # ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND
    $fn:"pop"() -> Result[T, CollectionInterfaceError];                    # ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER
    $fn:"clear"() -> void;
    $fn:"ior"(&Set[T] other) -> void;  $fn:"iand"(&Set[T] other) -> void;
    $fn:"ixor"(&Set[T] other) -> void; $fn:"isub"(&Set[T] other) -> void;
}

$trait: Mapping[K, V]: Collection[K] {
    $fn:"get_item"(&K key) -> Result[&V, CollectionError];             # ERR_COLL_KEY_MISSING
    $fn:"get"(&K key, V default) -> V;                                 # never fails
    $fn:"keys"() -> KeysView[K];
    $fn:"items"() -> ItemsView[K, V];
    $fn:"values"() -> ValuesView[V];
}

$trait: MutableMapping[K, V]: Mapping[K, V] {
    $fn:"set_item"(K key, V val) -> Result[void, CollectionError];
    $fn:"del_item"(&K key) -> Result[void, CollectionError];       # ERR_COLL_KEY_MISSING
    $fn:"pop"(&K key) -> Result[V, CollectionError];
    $fn:"popitem"() -> Result[Tuple[K, V], CollectionInterfaceError];      # ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER
    $fn:"clear"() -> void;
    $fn:"update"[I: Iterable[Tuple[K, V]]](I other) -> Result[void, CollectionError];
    $fn:"setdefault"(K key, V default) -> Result[&V, CollectionError];
}

$trait: Buffer {
    $fn:"buffer"(int32 flags) -> Result[memoryview, CollectionInterfaceError];
    $fn:"release_buffer"(memoryview view) -> Result[void, CollectionInterfaceError];
}

$trait: Generator[Y, S, R]: Iterator[Y] {
    $fn:"send"(S val) -> Result[Option[Y], CollectionInterfaceError];
    $fn:"throw"(AnyError exc) -> Result[Option[Y], CollectionInterfaceError];
    $fn:"close"() -> void;
}
```

`Iterator.next()` is declared in the abstract table as `next() -> T` for Python parity; the Vetra iterators doc (`std-iterators-and-algorithms-library.md`) defines the concrete `Iterator[T]` as returning `Option[T]` (exhaustion = `$none`), and a generator `$fn` returning `$iter[T]` lowers to exactly this protocol. Therefore **exhaustion is not an error code**: the legacy `ERR_COL_001` (`StopIteration`) and `ERR_COL_002` (`StopAsyncIteration`) are retired and map to the value `$none` / `Poll::Done`; they never carry a number. Code that ported a Python `except StopIteration` writes `$match it.next() { Some(x) -> ..., $none -> ... }`.

## 14.2 Mixin contracts (what an implementer gets for free)

| Mixin | Defined in terms of | Complexity | Override when |
| :--- | :--- | :-: | :--- |
| `Sequence.contains` | `iter()` linear scan with `==` | O(n) | the container has an index or hash |
| `Sequence.index` / `count` | `iter()` with early exit (`index`) | O(n) | sorted or hashed storage |
| `Sequence.reversed` | `get_item(len()-1 .. 0)` | O(1) per step | contiguous or doubly-linked storage |
| `MutableSequence.append` | `insert(len(), v)` | amortised by `insert` | always (O(1) tail push) |
| `MutableSequence.extend` | repeated `append` | O(m) | bulk reserve |
| `MutableSequence.reverse` | pairwise `get_item`/`set_item` swap | O(n/2) | contiguous storage (`memswap`) |
| `MutableSequence.pop` | `get_item` then `del_item` | O(n) shift | tail pop of `$list` |
| `MutableSet.pop` | first element of `iter()` then `discard` | O(1) typical | n/a |
| `Mapping.get` | `get_item` catching `ERR_COLL_KEY_MISSING` | O(lookup) | n/a |
| `Mapping.keys/items/values` | zero-copy views holding a shared borrow of the mapping (borrow-checked) | O(1) construct | n/a |
| `MutableMapping.update` | repeated `set_item` | O(m) | bulk reserve |
| `MutableMapping.setdefault` | `get_item` then `set_item` | 2 lookups | single-probe entry API |
| `Set.and/or/sub/xor` | `contains` + `iter` of `$cslf`/`other` | O(min(n,m)) for `and` with O(1) contains | n/a |
| `Set.le/lt/ge/gt/eq` | cardinality check then subset scan | O(n) | n/a |

## 14.3 Virtual subclassing: `register`
> **PENDING CONVENTION (R2-C5-04)**: `$dyn_register`, `is_random_access[T]()` and `is_mapping[T]()` are proposed library names (compile-time predicates in the style of `std-concepts-and-traits-library.md`); the `$dyn` registry itself is defined in the conventions only by `$dyn` dispatch, not by a registration API.

`Trait.register[ImplT]() -> void` records that `ImplT` structurally satisfies the abstract interface without inheriting from it (Python `ABCMeta.register`, C++ concept satisfaction, Rust blanket `impl`). Registration is **compile-time**: the compiler checks that every required abstract method exists with a compatible signature; a missing one is the compile diagnostic `E_INTERFACE_ABSTRACT_MISSING` (symbolic; legacy `ERR_COL_011`, see gap `R2-C5-03`). Registration only populates the static `$dyn` vtable registry (`.rodata`); it does **not** import mixin methods (unlike inheritance), so a registered type that wants `Sequence.index` must implement it. Dynamic registration at run time (plugin load) is performed through `$dyn_register` of the `$dyn` registry and fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` if the vtable is already frozen (`$release` seals the registry after `$init`).

---

# 15. COROUTINE / GENERATOR STATE MACHINES (`$stmac`)

## 15.1 `$GeneratorFSM` & `$CoroutineFSM`
```vetra
$struct: $state_created { $var: frame_ptr: $tny-ptr; }
$struct: $state_running { $var: worker_id: uint32; }
$struct: $state_suspended { $var: resume_pc: uint64; }
$struct: $state_closed { $var: exit_reason: uint32; }

$stmac: ($name <- "GeneratorFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_created, $struct:$state_running, $struct:$state_suspended, $struct:$state_closed];
    $init: $struct:$state_created;
    $transition: (from: $state_created, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_suspended, on: trigger);
    $transition: (from: $state_suspended, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_closed, on: trigger);
    $transition: (from: $state_created, to: $state_closed, on: trigger);
    $transition: (from: $state_suspended, to: $state_closed, on: trigger);
}

$stmac: ($name <- "CoroutineFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_created, $struct:$state_running, $struct:$state_suspended, $struct:$state_closed];
    $init: $struct:$state_created;
    $transition: (from: $state_created, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_suspended, on: trigger);
    $transition: (from: $state_suspended, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_closed, on: trigger);
    $transition: (from: $state_created, to: $state_closed, on: trigger);
    $transition: (from: $state_suspended, to: $state_closed, on: trigger);
}
```

## 15.2 Protocol-state table (`Generator` / `Coroutine`)

| Call | `$state_created` | `$state_running` | `$state_suspended` | `$state_closed` |
| :--- | :--- | :--- | :--- | :--- |
| `next()` / `send($none)` | runs to first `$yld` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` (already executing) | resumes after the `$yld` | `Ok($none)` (exhausted) |
| `send(non_none)` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` (must prime with `$none`) | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | resumes; the `$yld` expression evaluates to the value | `Ok($none)` |
| `throw(exc)` | transitions to `$state_closed`, returns `Err(exc)` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | raises `exc` at the suspended `$yld`; handler may yield again | returns `Err(exc)` |
| `close()` | to `$state_closed` without running | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | injects a cancellation at `$yld`, runs `$defer` blocks, to `$state_closed` | no-op (idempotent) |
| `await()` (Coroutine) | drives as `Awaitable` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | resumes | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` (awaited after close; legacy `ERR_COL_018`) |

A generator never owns an OS thread: its frame is a heap record (`frame_ptr`, `$tier2_dram`, 64 byte aligned, size known at compile time per generator `$fn`), resumed on whichever `$routine` calls `next()`. `AsyncGenerator.asend/athrow/aclose` return `Awaitable` and complete through `$intr_cycle` (ASYNC); the sync generator methods are COMPUTE.

---

# 16. FULL `$export` SURFACE & USAGE EXAMPLE

```vetra
$import: { $std::collections; $std::collections::abstract_interfaces; }

$fn: main() -> void {
    $var: counts = $std::collections::Counter(["a", "b", "a", "c", "a"]);
    $var: top = counts.most_common(1);   # [("a", 3)]

    $var: dq = $std::collections::BoundedDeque[int64]([1, 2, 3], maxlen: 3);
    dq.append(4);                        # evicts 1 -> [2, 3, 4]
    dq.rotate(1);                        # [4, 2, 3]

    $var: od = $std::collections::OrderedDict[string, int64]({"x": 1, "y": 2});
    od.move_to_end("x", last: true);
}

$export: {
    # $std::collections (high-level)
    Counter, OrderedDict, defaultdict, ChainMap, namedtuple, BoundedDeque, UserDict, UserList, UserString,
    # $std::collections::abstract_interfaces
    Container, Hashable, Iterable, Iterator, Reversible, Generator, Sized, Callable, Collection,
    Sequence, MutableSequence, ByteString, Buffer,
    Set, MutableSet, Mapping, MutableMapping, MappingView, KeysView, ItemsView, ValuesView,
    Awaitable, Coroutine, AsyncIterable, AsyncIterator, AsyncGenerator,
    # errors
    CollectionInterfaceError,
    # FSMs
    $GeneratorFSM, $CoroutineFSM, $state_created, $state_running, $state_suspended, $state_closed
}
```

---

# 17. FULL SIGNATURE REFERENCE FOR EVERY CONTAINER

All methods are COMPUTE (section 1.1) unless marked otherwise. `K: Hash + Eq` for hashed containers; an unhashable key type is rejected at compile time (`E1000`-range trait-bound diagnostic) and, for dynamic (`$any`) keys, at run time with `ERR_COLLECTION_INTERFACE_UNHASHABLE` (legacy `ERR_COL_005`).

## 17.1 `Counter[K]`

```vetra
$class: "Counter"[K: Hash + Eq] impl MutableMapping[K, int64] {
    $fn:"new"() -> Counter[K];
    $fn:"from_iter"[I: Iterable[K]](I it) -> Counter[K];
    $fn:"from_map"(&Mapping[K, int64] m) -> Counter[K];
    $fn:"with_capacity"(int64 n) -> Result[Counter[K], CollectionError];     # ERR_COLL_ALLOC / ERR_COLL_CAPACITY_OVERFLOW
    $fn:"get_item"(&K key) -> int64;                                  # missing -> 0, never inserts
    $fn:"set_item"(K key, int64 count) -> void;
    $fn:"del_item"(&K key) -> void;                               # missing key is a no-op (Python semantics)
    $fn:"elements"() -> Iterator[K];
    $fn:"most_common"(Option[int64] n = $none) -> $list[Tuple[K, int64]];
    $fn:"least_common"(Option[int64] n = $none) -> $list[Tuple[K, int64]];   # Vetra addition, same cost
    $fn:"update"[S: Iterable[K] | Mapping[K, int64]](S src) -> void;
    $fn:"subtract"[S: Iterable[K] | Mapping[K, int64]](S src) -> void;
    $fn:"total"() -> int64;
    $fn:"positive"() -> Counter[K];                                     # unary +c
    $fn:"negated_nonpositive"() -> Counter[K];                          # unary -c
    $fn:"copy"() -> Counter[K];
    $fn:"clear"() -> void;
    $fn:"len"() -> int64;                                               # number of distinct keys (incl. zero/negative counts)
    $fn:"fromkeys"(Iterable[K] it, int64 v) -> Result[Counter[K], CollectionInterfaceError];  # always Err(ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT)
}
```
Counts are `int64` with **checked** arithmetic in `update`/`+`: overflow is a `$panic` in the `debug` profile and saturates at `INT64_MAX` in `release` (section 11); `subtract` saturates symmetrically at `INT64_MIN`. `most_common(n)` with `n <= 0` returns the empty list; `n >= len()` is a full sort of the entries by `(-count, first_insertion_index)`.

## 17.2 `OrderedDict[K, V]`

```vetra
$class: "OrderedDict"[K: Hash + Eq, V] impl MutableMapping[K, V] + Reversible[K] {
    $fn:"new"() -> OrderedDict[K, V];
    $fn:"from_pairs"[I: Iterable[Tuple[K, V]]](I it) -> OrderedDict[K, V];
    $fn:"move_to_end"(K key, bool last = true) -> Result[void, CollectionError];
    $fn:"popitem"(bool last = true) -> Result[Tuple[K, V], CollectionInterfaceError];
    $fn:"first"() -> Option[Tuple[&K, &V]];                             # Vetra addition (Java 21 SequencedMap.firstEntry)
    $fn:"last"() -> Option[Tuple[&K, &V]];
    $fn:"put_first"(K key, V val) -> void;                        # Java 21 SequencedMap.putFirst
    $fn:"put_last"(K key, V val) -> void;
    $fn:"reversed"() -> Iterator[K];
    $fn:"eq_ordered"(&OrderedDict[K, V] other) -> bool;               # the == operator for two OrderedDict
    $fn:"merge"(&Mapping[K, V] other) -> OrderedDict[K, V];           # the | operator
}
```
Layout: SwissTable control bytes (16 byte SIMD group) + per-entry `{key, value, prev: u32, next: u32}` arena indices; `move_to_end` rewires four indices (O(1), no rehash). `==` between two `OrderedDict` is O(N) in insertion order; `OrderedDict == Dict` ignores order.

## 17.3 `defaultdict[K, V]`

```vetra
$class: "defaultdict"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: Option[Fn[() -> V]] default_factory;
    $fn:"new"(Option[Fn[() -> V]] factory) -> defaultdict[K, V];
    $fn:"get_item"(K key) -> Result[&mut V, CollectionError];     # miss: factory() inserted; no factory -> ERR_COLL_KEY_MISSING
    $fn:"missing"(K key) -> Result[&mut V, CollectionError];      # hook called by get_item on miss; overridable in subclasses
    $fn:"copy"() -> defaultdict[K, V];
}
```
Factories that panic leave the dictionary unchanged (the insert happens after the factory returns). A factory is invoked at most once per miss; with `$std::sync` wrappers, concurrent misses of the same key from two routines each call the factory once and the second insert is discarded (use `ConcurrentHashMap.entry().or_insert_with` for exactly-once).

## 17.4 `ChainMap[K, V]`

```vetra
$class: "ChainMap"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: $list[MutableMapping[K, V]] maps;
    $fn:"new"($list[MutableMapping[K, V]] maps) -> ChainMap[K, V];
    $fn:"new_child"(Option[MutableMapping[K, V]] m = $none) -> ChainMap[K, V];   # prepends m (or a fresh empty map)
    $fn:"parents"() -> ChainMap[K, V];                                  # maps[1:]
    $fn:"get_item"(&K key) -> Result[&V, CollectionError];
    $fn:"set_item"(K key, V val) -> Result[void, CollectionInterfaceError];  # writes maps[0]; ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER if maps empty
    $fn:"del_item"(&K key) -> Result[void, CollectionInterfaceError];   # only maps[0]
    $fn:"flatten"() -> $dict[K, V];                                     # Vetra addition: one materialised dict, O(total)
}
```
`ChainMap` holds *borrowed* layers (`&mut` reborrow through `$rc`/`$arc` handles when layers are shared); mutating a layer through another handle while a `ChainMap` iterator is live is rejected statically for `&mut` borrows and detected dynamically for shared handles via `mod_epoch` (section 9).

## 17.5 `BoundedDeque[T]`

```vetra
$class: "BoundedDeque"[T] impl MutableSequence[T] {
    $fn:"new"(Option[int64] maxlen = $none) -> Result[BoundedDeque[T], CollectionInterfaceError];  # negative maxlen -> ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT
    $fn:"append"(T x) -> void;                 $fn:"appendleft"(T x) -> void;
    $fn:"pop"() -> Result[T, CollectionInterfaceError];   $fn:"popleft"() -> Result[T, CollectionInterfaceError];
    $fn:"extend"[I: Iterable[T]](I it) -> void;    $fn:"extendleft"[I: Iterable[T]](I it) -> void;
    $fn:"rotate"(int64 n = 1) -> void;
    $fn:"insert"(int64 i, T x) -> Result[void, CollectionError];  # ERR_COLL_FULL when len == maxlen
    $fn:"remove"(&T v) -> Result[void, CollectionInterfaceError];
    $fn:"index"(&T v, int64 start = 0, Option[int64] stop = $none) -> Result[int64, CollectionInterfaceError];
    $fn:"count"(&T v) -> int64;                    $fn:"reverse"() -> void;
    $fn:"maxlen"() -> Option[int64];                 $fn:"copy"() -> BoundedDeque[T];
    $fn:"as_slices"() -> Tuple[&[T], &[T]];          # the two contiguous halves of the ring (zero-copy)
    $fn:"make_contiguous"() -> &mut [T];         # O(n) rotate so the ring is one slice
}
```
`maxlen == 0` is valid and discards every append. With a power-of-two `maxlen` the ring index is `head & (maxlen-1)`; otherwise a conditional subtract (no division).

## 17.6 `namedtuple` records

Generated type members (all COMPUTE): `new(positional..., keyword...)`, `make(iterable) -> Result[Self, CollectionInterfaceError]` (arity mismatch is `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT`), `asdict() -> OrderedDict[string, Any]`, `replace(**kwargs) -> Self`, `fields() -> [string; N]`, `field_defaults() -> $dict[string, Any]`, `get_item(i)`, `len()`, `iter()`, `eq/hash/cmp` derived lexicographically. `rename=true` replaces illegal names by `f_<index>` (Vetra identifiers cannot begin with `_` in tier-1 rules; Python would use `_0`).

## 17.7 `UserDict` / `UserList` / `UserString`

```vetra
$class: "UserDict"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: $dict[K, V] data;
    $fn:"new"(Option[Mapping[K, V]] initial = $none) -> UserDict[K, V];
    $fn:"copy"() -> UserDict[K, V];                                     # re-wraps via the subclass constructor
    $fn:"fromkeys"[I: Iterable[K]](I keys, V value) -> UserDict[K, V];
}
$class: "UserList"[T] impl MutableSequence[T] {
    $field: $list[T] data;
    $fn:"new"(Option[Iterable[T]] initial = $none) -> UserList[T];
    $fn:"copy"() -> UserList[T];     $fn:"sort"(Option[Fn[(&T) -> Any]] key = $none, bool reverse = false) -> void;
}
$class: "UserString" impl Sequence[char32] + Hashable {
    $field: string data;
    $fn:"new"(string seq) -> UserString;
    # forwards every `string` method of std-strings-and-format-library.md, wrapping `string` results in UserString
}
```
`.data` is a public field by design (the Python contract); the anti-dunder rule forbids `$_`-prefixed members being overridden by subclasses.

## 17.8 Views and `ByteString` / `Buffer`

`KeysView[K]`, `ItemsView[K, V]`, `ValuesView[V]` are zero-copy borrows of the parent mapping (a shared `$borrow` of the mapping); they are *live*: reflecting later mutations is a borrow error for `&mut` parents (so a view cannot outlive a mutation) and defined for `$arc`-shared parents (views observe the current state, iteration detects mutation by `mod_epoch`). `KeysView` and `ItemsView` implement the full `Set` algebra (`keys() & other`, `keys() - other`, `items() | other` ...) producing `$set` values; `ValuesView` is a plain `Collection` (values need not be hashable). `ByteString` is `Sequence[uint8]` whose `get_item(slice)` returns the same byte-string type; `Buffer.buffer(flags)` returns a `memoryview` pinned against reallocation until `release_buffer`; `flags` use the PEP 3118 bit meanings (`WRITABLE = 1`, `FORMAT = 2`, `ND = 4`, `STRIDES = 8`, `C_CONTIGUOUS = 16`, `F_CONTIGUOUS = 32`, `ANY_CONTIGUOUS = 64`).

---

# 18. WORKED EXAMPLES

## 18.1 Word-frequency report with `Counter` (streaming, no full sort)

```vetra
$import: { $std::collections::Counter; $std::io; $std::fs; $std::strings; }

$fn:"top_words"(string path, int64 n) -> Result[$list[Tuple[string, int64]], IoError] {
    $var: Counter[string] freq <- Counter::new();
    $var: $list[string] lines <- $std::fs::read_lines(path)?;                 # ASYNC: awaited by `?` inside an $async caller
    for (line in lines) {
        for (w in line.to_lowercase().split_whitespace()) {
            freq.update([w.trim_matches(is_punct)]);
        }
    }
    $ret Ok(freq.most_common(Some(n)));                                       # heap select, O(N log n)
}

$test: "top_words_counts_and_ties" {
    $var: Counter[string] c <- Counter::from_iter(["b", "a", "b", "a", "c"]);
    assert_eq(c.most_common(Some(2)), [("b", 2), ("a", 2)]);                  # tie keeps first-insertion order
    assert_eq(c.get_item("zzz"), 0);                                          # missing -> 0
    assert_eq(c.len(), 3);                                                    # lookup of "zzz" did NOT insert
    c.subtract(["a", "a", "a"]);
    assert_eq(c.get_item("a"), -1);                                           # negative counts are kept
    assert_eq(c.positive().get_item("a"), 0);                                 # +c drops non-positive
}
```

## 18.2 LRU cache from `OrderedDict`

```vetra
$class: "LruCache"[K: Hash + Eq, V] {
    $field: OrderedDict[K, V] map;
    $field: int64 capacity;

    $fn:"new"(int64 capacity) -> LruCache[K, V] { $ret LruCache { map: OrderedDict::new(), capacity: capacity }; }

    $fn:"get"(&K key) -> Option[&V] {
        if ($cslf.map.move_to_end(key.clone(), true).is_err()) { $ret $none; }   # absent: ERR_COLL_KEY_MISSING ignored
        $ret $cslf.map.last().map($lambda(e): e.1);
    }

    $fn:"put"(K key, V val) -> void {
        $cslf.map.put_last(key, val);
        if ($cslf.map.len() > $cslf.capacity) { $var: _ <- $cslf.map.popitem(false); }   # evict least-recent (FIFO end)
    }
}

$bench: "lru_get_hit_1m"(iterations: 10, warmup: 2) {
    $var: LruCache[u64, u64] c <- LruCache::new(65536);
    for (i in 0..65536u64) { c.put(i, i); }
    for (i in 0..1_000_000u64) { black_box(c.get(&(i % 65536))); }
}
```

## 18.3 Sliding-window `Sequence` + layered configuration

```vetra
$import: { $std::collections::BoundedDeque; $std::collections::ChainMap; $std::collections::abstract_interfaces::Sequence; }

$cls: $name <- "RingWindow" impl Sequence[f64] {
    $var: BoundedDeque[f64] buf;
    $mtd: $init(int64 cap) { $cslf.buf <- BoundedDeque[f64]::new(Some(cap)).unwrap(); }
    $mtd: $name <- "push"(f64 v) -> void { $cslf.buf.append(v); }
    $mtd: $name <- "get_item"(int64 idx) -> Result[f64, CollectionInterfaceError] { $ret $cslf.buf.get_item(idx); }
    $mtd: $name <- "len"() -> int64 { $ret $cslf.buf.len(); }
}

$fn:"test_chain_and_window"() -> void {
    $var: $dict[string, string] defaults <- {"host": "localhost", "port": "8080"};
    $var: $dict[string, string] cli_overrides <- {"port": "9090"};
    $var: ChainMap[string, string] cfg <- ChainMap::new([cli_overrides, defaults]);
    assert_eq(cfg.get_item("port").unwrap(), "9090");
    assert_eq(cfg.get_item("host").unwrap(), "localhost");
    cfg.set_item("host", "example.org");                                      # lands in maps[0] only
    assert_eq(defaults.get("host", ""), "localhost");                         # parent layer untouched
    $var: RingWindow w <- RingWindow::new(3);
    for (x in [1.0, 2.0, 3.0, 4.0]) { w.push(x); }
    assert_eq(w.index(&2.0, 0, $none).unwrap(), 0);                           # window is [2.0, 3.0, 4.0]
    assert_eq(w.index(&1.0, 0, $none).unwrap_err(), CollectionInterfaceError::ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND);   # 1.0 was evicted
}
```


## 18.4 Implementing a custom `Mapping` and getting the mixins

```vetra
$cls: $name <- "SortedPairs" impl Mapping[string, i64] {
    $var: $list[Tuple[string, i64]] rows;                                      # sorted by key
    $mtd: $init($list[Tuple[string, i64]] sorted_rows) { $cslf.rows <- sorted_rows; }
    $mtd: $name <- "len"() -> int64 { $ret $cslf.rows.len(); }
    $mtd: $name <- "iter"() -> Iterator[string] { $ret $cslf.rows.iter().map($lambda(r): r.0.clone()); }
    $mtd: $name <- "get_item"(&string k) -> Result[&i64, CollectionError] {
        $match $cslf.rows.binary_search_by_key(k, $lambda(r): &r.0) {
            Ok(i)  => { $ret Ok(&$cslf.rows[i].1); },
            Err(_) => { $ret Err(CollectionError::ERR_COLL_KEY_MISSING); }
        }
    }
}
# free mixins: keys(), values(), items(), get(k, default), contains(k), eq/ne
```

---

# 19. MAPPING OF THE abstract interface SET TO C++ CONCEPTS, JAVA INTERFACES AND RUST TRAITS

| Vetra abstract interface | C++23 (named requirement / concept) | Java 21 (`java.util`) | Rust (`std`) | Python (`collections.abc`) |
| :--- | :--- | :--- | :--- | :--- |
| `Container`/`Collection` | Container named requirement; `std::ranges::range` | `Collection<E>` | `IntoIterator` + `len()` (no single trait) | `Container`, `Collection` |
| `Sized` | `std::ranges::sized_range` | `Collection.size()` | `ExactSizeIterator::len` | `Sized` |
| `Iterable`/`Iterator` | `std::ranges::input_range` / `std::input_iterator` | `Iterable<T>` / `Iterator<E>` | `IntoIterator` / `Iterator` | `Iterable` / `Iterator` |
| `Reversible` | `std::ranges::bidirectional_range` | `SequencedCollection.reversed()` (21) | `DoubleEndedIterator` | `Reversible` |
| `Sequence` | SequenceContainer; `random_access_range` | `List<E>` (read-only part) | `Index<usize>` + slice | `Sequence` |
| `MutableSequence` | `std::vector`/`std::deque` surface | `List<E>` | `Vec<T>` inherent + `Extend` | `MutableSequence` |
| `Set`/`MutableSet` | AssociativeContainer (`set`) | `Set<E>` | `HashSet`/`BTreeSet` inherent + `BitAnd/BitOr/Sub/BitXor` | `Set`/`MutableSet` |
| `Mapping`/`MutableMapping` | AssociativeContainer (`map`) | `Map<K, V>` | `HashMap`/`BTreeMap` inherent + `Index<&Q>` | `Mapping`/`MutableMapping` |
| `KeysView`/`ItemsView`/`ValuesView` | `std::views::keys/values`; map views | `Map.keySet()/entrySet()/values()` | `HashMap::keys()/values()` iterators | the three views |
| `Hashable` | `std::hash<T>` specialisation | `Object.hashCode` | `Hash` | `Hashable` |
| `Callable` | `std::invocable` | `java.util.function.*` | `Fn`/`FnMut`/`FnOnce` | `Callable` |
| `Generator`/`Coroutine`/`Awaitable` | C++20 coroutines (`std::generator`, awaiter) | none (virtual threads) | `Future`/`Coroutine` (unstable) | the three abstract interfaces |
| `AsyncIterable`/`AsyncIterator`/`AsyncGenerator` | `std::generator` over awaitables (library) | `Flow.Publisher` (partial) | `Stream` (futures crate) | the three abstract interfaces |
| `Buffer`/`ByteString` | `std::span<std::byte>` | `ByteBuffer`/`CharSequence` | `AsRef<[u8]>` | `Buffer`/`ByteString` |

Java `AbstractList`/`AbstractMap` correspond to inheriting the mixins; `RandomAccess` is the marker `$trait: RandomAccess {}` implied by `Sequence` whose `get_item` is O(1) (a compile-time property `is_random_access[T]()` of `std-concepts-and-traits-library.md`). Not provided: Python `ABCMeta` metaclass machinery (registration is compile-time), `__subclasshook__` (structural satisfaction replaces it), Java `Collections.synchronizedX` wrappers (use `$std::sync`), C++ allocator-aware container requirements (the allocator is the `$vmem` tier of the container).

---

# 20. MUTATION DURING ITERATION, ORDERING AND EQUALITY RULES

- **Iterator invalidation**: `OrderedDict`, `BoundedDeque`, `ChainMap`, `Counter` and the views keep a 64-bit structural `mod_epoch` that is incremented by every insert/remove/clear/rehash/rotate (not by value-only `set_item` on an existing key). A live iterator stores the epoch seen at creation; `next()` compares and, on mismatch, ends the iteration with the *dynamic* error `CollectionError`-class `ERR_STDCOL_CONCURRENT_MODIFICATION` (the same variant used by `std-collections-library.md`, legacy `ERR_COL_008`). For plain `&mut` single-owner use the borrow checker already rejects the mutation at compile time (`E2000`-range), so this check exists for `$arc`/`$any` aliasing only; in `$release` with `$fast_iter` the check is compiled out.
- **Ordering**: `Counter` and `defaultdict` iterate in SwissTable slot order unless built on top of `OrderedDict` (`Counter` documents *insertion order of first appearance* because it stores a parallel dense entry array like CPython 3.7+). Hash seeds are per-table random; **iteration order of `Set`/`Dict` is therefore not stable across runs** except for `OrderedDict` and `Counter`; `vetra test` fixes the seed (`0x5EED_C0DE_5EED_C0DE`) so tests are reproducible.
- **Equality**: `Mapping.eq` is key-set equality plus per-key value equality, independent of order; `Set.eq` requires equal `len()` and mutual containment; `Sequence` equality is element-wise with equal `len()`; `OrderedDict == OrderedDict` additionally compares order. Float values use `==` (so `NaN != NaN` and a `Counter` of float keys containing NaN never finds its entry: NaN keys are rejected with `ERR_COLLECTION_INTERFACE_UNHASHABLE` at insertion, matching the `$dict` rule in the conventions).
- **Hashing contract**: `a == b` implies `a.hash() == b.hash()`; mutable containers are not `Hashable` (compile error); `namedtuple` is hashable iff every field type is.

---

# 21. MEMORY, TIERS AND THREAD-SAFETY

- **Single-writer / shared-reader**: `Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `BoundedDeque`, `UserDict`, `UserList`, and `UserString` are `Send` when their `K`/`V`/`T` elements are `Send`, and `Sync` for shared read-only operations only. Concurrent mutation requires `$std::sync::Mutex` or `$std::sync::RwLock` (see [`std-sync-library.md`](std-sync-library.md)). There is **no GIL** and no implicit locking (unlike CPython `collections.deque`, whose individual operations are atomic under the GIL); `BoundedDeque.append`/`popleft` from two routines without a lock is a data race and rejected by the borrow/`Send` rules unless wrapped.
- **`$vmem` arena placement**: all backing nodes and ring buffers are allocated in `$vmem.$tier2_dram` via the thread-local slab allocator; `BoundedDeque` with `maxlen != None` pre-allocates a single contiguous circular buffer of `maxlen * size_of[T]()` bytes with zero reallocations after construction. Memory per entry: `OrderedDict` = `size_of[K] + size_of[V] + 8` (two `u32` links) + 1 control byte (7/8 max load, so ~1.14x slots); `Counter` = `size_of[K] + 8` + 1; `ChainMap` = one pointer + handle per layer, no entry copies.
- **Ownership**: `namedtuple` records are immutable value types (`Copy` if all fields are `Copy`); `ChainMap` holds borrowed or reference-counted handles to underlying `MutableMapping` layers without cloning their entries; views borrow their parent.
- **Allocation failure**: constructors with an explicit capacity are fallible (`Result[..., CollectionError]`: `ERR_COLL_ALLOC`, `ERR_COLL_CAPACITY_OVERFLOW`); growth in mutators (`update`, `append` on an unbounded deque) `$panic`s on OOM exactly as `$list.push` does, with a `try_*` twin where the conventions define one.
- **Ordering of eviction** (`BoundedDeque`): an `append` on a full deque evicts the opposite end *before* the new element becomes visible; observers on other routines (through a lock) never see `len > maxlen`.

---

# 22. PLATFORM / NUMERICS NOTES

- **Counts**: 64-bit platforms use `int64` counts in `Counter`; on 32-bit embedded targets `total()` and `update` use the same `int64` (software-emulated add-with-carry) and check overflow: `debug` profile `$panic`s, `release` saturates. `BoundedDeque` indices are `usize` internally; `maxlen` above `isize::MAX / size_of[T]` is `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT`.
- **SIMD**: SwissTable group probing uses SSE2 (`pcmpeqb`/`pmovmskb`, 16 slots) on x86-64, NEON (`vceqq_u8` + shrn) on ARM64, SWAR 8-byte on scalar targets; `Counter.most_common` uses `std::algo::select` (introselect for `n > 64`, partial heap for small `n`).
- **Endianness**: `namedtuple` records and `Buffer` views expose native-endian memory; serialization goes through `std-serialization-and-marshal-library.md`.
- **GPU/TPU**: none of these containers exists device-side; device code uses fixed `$arr`/`$fenced_ring` structures (see `std-collections-library.md` Section 5).
- **Determinism**: all operations are deterministic given the table seed (section 9); with the fixed test seed output order of `Dict`-based types is reproducible bit-for-bit across x86-64 and ARM64.

---

# 23. MIGRATION TABLES (C / C++ / JAVA / PYTHON / RUST -> VETRA)

| Source | Idiom | Vetra equivalent |
| :--- | :--- | :--- |
| Python | `Counter(words).most_common(10)` | `Counter::from_iter(words).most_common(Some(10))` |
| Python | `d = defaultdict(list); d[k].append(v)` | `d.get_item(k)?.push(v)` with `defaultdict[K, $list[V]](Some(|| $list::new()))` |
| Python | `OrderedDict.move_to_end(k)` | `od.move_to_end(k, true)?` |
| Python | `deque(maxlen=N)` | `BoundedDeque[T]::new(Some(N))?` |
| Python | `ChainMap(a, b)`; `.new_child()` | `ChainMap::new([a, b])`; `.new_child($none)` |
| Python | `namedtuple("P", "x y")` | `$struct: P { f64 x; f64 y; }` with `$derive(Eq, Hash, Copy)` or `namedtuple("P", "x y")` |
| Python | `isinstance(x, Mapping)` | `is_mapping[T]()` (`$comptime`) or `x is Mapping` for `$dyn` values |
| Python | `class M(MutableMapping): ...` | `$cls: $name <- "M" impl MutableMapping[K, V] {...}` (5 abstract methods) |
| C++ | `std::map<K, int> counts; ++counts[k];` | `counts.update([k])` |
| C++ | `boost::circular_buffer<T>` | `BoundedDeque[T]` |
| C++ | `std::flat_map`, `std::mdspan` | `FlatMap` of `std-collections-library.md`; `Mapping` implementors |
| Java | `LinkedHashMap(cap, lf, true)` (access-order LRU) | `OrderedDict` + `move_to_end` (section 7.2) |
| Java | `ArrayDeque`, `Collections.unmodifiableList` | `BoundedDeque` (unbounded); `$frozen` slab wrapper |
| Java | `AbstractMap` subclass | `impl Mapping[K, V]` with 3 abstract methods |
| Rust | `HashMap<K, V>::entry().or_default()` | `defaultdict` or `Entry` API of `std-collections-library.md` |
| Rust | `indexmap::IndexMap` | `OrderedDict` |
| Rust | `impl IntoIterator for X` | `impl Iterable[T] for X` (`iter()` returns an `Iterator[T]`) |
| C | hand-rolled hash tables, `qsort` + counts | `Counter`, `$std::algo::Sorter` |

---

# 24. EXTENDED API REFERENCE: COMPLEXITY, ERRORS, TESTS & BENCHMARKS

## 24.1 Container Signature & Complexity Matrix

| Type / Method | Signature | Returns | Errors | Complexity |
| :--- | :--- | :--- | :--- | :-: |
| `Counter.new` | `Counter[K].new()` / `.from_iter(Iterable[K])` / `.from_map(Mapping[K, int64])` | `Counter[K]` | `ERR_COLLECTION_INTERFACE_UNHASHABLE` (dynamic keys) | O(n) |
| `Counter.elements` | `elements() -> Iterator[K]` | `Iterator[K]` | – | O(1) per step; O(total) full |
| `Counter.most_common` | `most_common(n: Option[int64] = $none) -> $list[Tuple[K, int64]]` | `$list[Tuple[K, int64]]` | – | O(N log n) / O(N log N) if `$none` |
| `Counter.update` / `subtract` | `update(src)` / `subtract(src)` | `void` | `ERR_COLLECTION_INTERFACE_UNHASHABLE` | O(m) |
| `Counter.total` | `total() -> int64` | `int64` | – | O(N) |
| `OrderedDict.move_to_end` | `move_to_end(key: K, last: bool = true) -> Result[void, CollectionError]` | `Result[void, CollectionError]` | `ERR_COLL_KEY_MISSING` | O(1) |
| `OrderedDict.popitem` | `popitem(last: bool = true) -> Result[Tuple[K, V], CollectionInterfaceError]` | `Result[Tuple[K, V], CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` | O(1) |
| `OrderedDict.reversed` | `reversed() -> Iterator[K]` | `Iterator[K]` | `ERR_STDCOL_CONCURRENT_MODIFICATION` on `next()` after mutation | O(1) per step |
| `defaultdict.get_item` | `get_item(key: K) -> Result[&mut V, CollectionError]` | `Result[&mut V, CollectionError]` | `ERR_COLL_KEY_MISSING`, `ERR_COLLECTION_INTERFACE_UNHASHABLE` | O(1) avg |
| `ChainMap.new_child` | `new_child(m: Option[MutableMapping[K, V]] = $none) -> ChainMap[K, V]` | `ChainMap[K, V]` | – | O(L) (L = number of maps) |
| `ChainMap.parents` | `parents() -> ChainMap[K, V]` | `ChainMap[K, V]` | – | O(L) |
| `ChainMap.get_item` | as `Mapping` | `Result[&V, CollectionError]` | `ERR_COLL_KEY_MISSING` | O(L) |
| `BoundedDeque.append` / `appendleft` | `append(x: T)` / `appendleft(x: T)` | `void` | – | O(1) |
| `BoundedDeque.pop` / `popleft` | `pop() -> Result[T, CollectionInterfaceError]` / `popleft(...)` | `Result[T, CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` | O(1) |
| `BoundedDeque.rotate` | `rotate(n: int64 = 1) -> void` | `void` | – | O(min(\|n\|, len)) |
| `BoundedDeque.insert` | `insert(i: int64, x: T) -> Result[void, CollectionError]` | `Result[void, CollectionError]` | `ERR_COLL_FULL` | O(n) |
| `BoundedDeque.index` / `remove` | as `Sequence` | `Result[int64 \| void, CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND`, `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` (bad `start`/`stop`; legacy `ERR_COL_017`) | O(n) |
| `AbstractInterface.register` | `Trait.register[ImplT]() -> void` | `void` | `E_INTERFACE_ABSTRACT_MISSING` (compile) | O(1) compile/init |
| `Buffer.release_buffer` | `release_buffer(view) -> Result[void, CollectionInterfaceError]` | `Result[void, CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_BUFFER_LOCKED` | O(1) |
| `Generator.send` / `throw` / `close` | section 4.2 | `Result[Option[Y], CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | O(resume) |

## 24.2 Edge Cases & Behavioral Invariants

- **`Counter` arithmetic vs. `subtract`**: binary `+`, `-`, `&`, `|` drop entries whose resulting count is `<= 0`; unary `+c` drops non-positive counts; unary `-c` keeps negated negative counts as positive. `subtract()` and `update()` mutate in-place and preserve zero and negative counts.
- **`OrderedDict` equality**: `od1 == od2` compares `(key, value)` pairs in exact insertion order (`O(N)`); comparing an `OrderedDict` against an unordered `Dict` ignores order.
- **`ChainMap` empty-map guard**: if `ChainMap.maps` is empty, `get_item` fails with `ERR_COLL_KEY_MISSING`, while `set_item` / `del_item` fail with `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` (legacy `ERR_COL_013` `EMPTY_CHAINMAP_WRITE`).
- **`BoundedDeque(maxlen=0)`**: valid configuration; every `append` / `appendleft` immediately discards the pushed element so `len() == 0` always. Negative `maxlen` fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` (legacy `ERR_COL_007`).
- **`namedtuple` field sanitization**: when `rename=true`, invalid identifiers, Vetra keywords, duplicate names, or leading-underscore names are deterministically renamed to `f_<index>` (`f_0`, `f_1`, ... where Python would produce `_0`, `_1`, ...) to obey tier-1 identifier rules.
- **Virtual abstract interface registration (`register`)**: registering a `$cls` with an abstract interface `$trait` records structural conformance in the static `$dyn` vtable registry; failing to implement a required abstract method is a compile-time diagnostic (`E_INTERFACE_ABSTRACT_MISSING`); a dynamic-dispatch call to a method that a late-registered type does not implement returns `Err(ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT)` (legacy `ERR_COL_015` semantics for dispatch failure).
- **Read-only mutation**: a mutating call through a `&Sequence`/`&Mapping`/`&Set` is a compile-time borrow error; through an `$any`/`$dyn` handle to a `$frozen` slab it returns `Err(ERR_COLL_FROZEN)` (legacy `ERR_COL_012`).
- **Slicing**: `get_slice` clamps `start`/`stop` Python-style (negative from end, out-of-range clamped) and `step == 0` fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT`.

## 24.3 Partial-order and total-order guarantees

`Set.le/lt/ge/gt` implement the **subset partial order** (two incomparable sets give `false` for all four), so `Set` is not `Ord`; `Counter` inclusion is also a partial order. `Sequence` comparison (`<`) is lexicographic when `T: Ord`. `sort`-style APIs on `UserList` use the stable `Sorter.timsort` of `std-algo-library.md` and are COMPUTE.

## 24.4 Error enum `CollectionInterfaceError` (`E13371..E13376`)

> **Registry note (was R2-C5-01)**: band `E13371..E13376` (`CollectionInterfaceError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E13371..E13376")
$enum: CollectionInterfaceError : u16 {
    ERR_COLLECTION_INTERFACE_UNHASHABLE        = 13371,
    ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND   = 13372,
    ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER   = 13373,
    ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT  = 13374,
    ERR_COLLECTION_INTERFACE_PROTOCOL_STATE    = 13375,
    ERR_COLLECTION_INTERFACE_BUFFER_LOCKED     = 13376
}
```

| Legacy ordinal | Now | Trigger |
| :--- | :--- | :--- |
| `ERR_COL_001` | none (value `$none`) | `Iterator.next()` exhausted; not an error |
| `ERR_COL_002` | none (`Poll::Done`) | `AsyncIterator.anext()` exhausted; not an error |
| `ERR_COL_003` | `CollectionError::ERR_COLL_KEY_MISSING` | missing key in `OrderedDict`, `defaultdict` (no factory), `ChainMap.del_item`, `Mapping.get_item` |
| `ERR_COL_004` | `ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND` | `index()` / `remove()` value absent in `BoundedDeque` / `Sequence` / `MutableSet` |
| `ERR_COL_005` | `ERR_COLLECTION_INTERFACE_UNHASHABLE` | unhashable (incl. NaN) key inserted into `Counter`, `OrderedDict`, `defaultdict` or `Set` through a dynamic handle |
| `ERR_COL_006` | `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` (pop on empty) / `CollectionError::ERR_COLL_FULL` (insert into full bounded deque) | `pop()` / `popleft()` / `popitem()` on empty; `insert()` at `maxlen` |
| `ERR_COL_007` | `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` | negative `maxlen` |
| `ERR_COL_008` | `StdCollectionError::ERR_STDCOL_CONCURRENT_MODIFICATION` | container mutated during active iteration |
| `ERR_COL_009` | `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` | `Counter.fromkeys()` |
| `ERR_COL_010` | `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` | invalid or duplicate `namedtuple` field name with `rename=false` |
| `ERR_COL_011` | `E_INTERFACE_ABSTRACT_MISSING` (compile diagnostic, symbolic) | `$cls` registered to an abstract interface lacks a required method |
| `ERR_COL_012` | `CollectionError::ERR_COLL_FROZEN` | mutation through read-only/frozen `Sequence` / `Mapping` / `Set` |
| `ERR_COL_013` | `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` | write/delete on a `ChainMap` with `maps.len() == 0` |
| `ERR_COL_014` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | `Generator.send(non_none)` on an unprimed generator |
| `ERR_COL_015` | `ERR_COLLECTION_INTERFACE_BUFFER_LOCKED` | `Buffer.release_buffer` on an invalid/double-released view or an active export pin |
| `ERR_COL_016` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | `Generator` / `Coroutine` already executing |
| `ERR_COL_017` | `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` | `index(x, start, stop)` / `remove(val)` with invalid bounds |
| `ERR_COL_018` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | coroutine awaited after reaching `$state_closed` |

The ordinals are names only (error document section 8.9): they never appear as numeric codes. `E_INTERFACE_ABSTRACT_MISSING` is a compile-stage diagnostic id with no numeric code yet (registry post-pass decision shared with the control-flow diagnostics of gap `R2-A1-10`).

## 24.5 Thread-Safety & Memory Ownership
See sections 9 and 10.

## 24.6 Parity with Other Standard Libraries

| Feature | C | C++ (STL) | Python (`collections`) | Rust (`std::collections`) | Java (`java.util`) | Vetra (`$std::collections`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Multiset / Tally | – | `std::multiset` | `collections.Counter` | `HashMap<K, usize>` | Guava `Multiset` | `Counter[K]` |
| Insertion-ordered map | – | `boost::multi_index` | `collections.OrderedDict` | `indexmap::IndexMap` | `LinkedHashMap` | `OrderedDict[K, V]` |
| Default-on-miss map | – | `operator[]` default | `collections.defaultdict` | `entry().or_insert_with()` | `computeIfAbsent` | `defaultdict[K, V]` |
| Layered scope map | – | – | `collections.ChainMap` | – | – | `ChainMap[K, V]` |
| Bounded ring deque | – | `std::deque` (unbounded) | `collections.deque(maxlen=N)` | `VecDeque` (unbounded) | `ArrayDeque` | `BoundedDeque[T]` |
| Named record | – | `std::tuple` / struct | `collections.namedtuple` | tuple struct | `record` (16+) | `namedtuple` / `$struct` |
| Subclassable wrappers | – | – | `UserDict`/`UserList`/`UserString` | – | `AbstractMap`/`AbstractList` | `UserDict`/`UserList`/`UserString` |
| Collection abstract interfaces | – | C++20 Ranges concepts | `collections.abc` (26 abstract interfaces) | `Iterator`, `IntoIterator` | `Collection`, `Map`, `Set` | `$std::collections::abstract_interfaces` |
| Not provided | – | allocator-aware containers | GIL-atomic `deque` ops, `ABCMeta` | `BTreeMap` entry cursors here (see `std-collections-library.md`) | `Collections.synchronized*` | – |

## 24.7 Performance, Platform Notes & Test Guidance

- **Performance**: `OrderedDict` stores its SwissTable control bytes (`16B` SIMD group) alongside `prev`/`next` 32-bit arena indices in `$vmem.$tier2_dram`, avoiding pointer-chasing cache misses during `move_to_end` and iteration. `BoundedDeque` uses power-of-two masking when `maxlen` is a power of two. Targets: `Counter.update` of one short string key <= 60 ns, `OrderedDict.move_to_end` <= 15 ns, `BoundedDeque.append` <= 3 ns (reference core, hot cache).
- **Platform notes**: see section 11.
- **Test guidance**: verify `OrderedDict` insertion-order equality vs `Dict` unordered equality; fuzz `BoundedDeque` with `maxlen = 0, 1, 7, 64` across interleaved `append`/`appendleft`/`pop`/`popleft`/`rotate`; test `ChainMap` write-isolation so mutations never leak into `parents`; property tests: `Counter(a) + Counter(b) == Counter(a ++ b)` for non-negative counts, `sorted(c.elements()) == sorted(a)`, `c - c == Counter()`.

```vetra
$test: "bounded_deque_ring_matches_model" {
    $var: BoundedDeque[i64] dq <- BoundedDeque::new(Some(4)).unwrap();
    $var: $list[i64] model <- $list::new();
    $var: Rng rng <- Rng::seeded(0x5EED);
    for (step in 0..10_000) {
        $var: i64 v <- rng.next_i64();
        match (rng.range(0, 4)) {
            0 -> { dq.append(v);     model.push(v);     if (model.len() > 4) { model.remove(0); } }
            1 -> { dq.appendleft(v); model.insert(0, v); if (model.len() > 4) { model.pop(); } }
            2 -> { assert_eq(dq.pop().ok(),     model.pop()); }
            _ -> { assert_eq(dq.popleft().ok(), if (model.is_empty()) { $none } else { Some(model.remove(0)) }); }
        }
        assert_eq(dq.len() as usize, model.len());
    }
}

$test: "generator_protocol_states" {
    $var: g <- first_n_squares(2);                          # $fn returning $iter[u32]
    assert_eq(g.send($none).unwrap(), Some(0u32));          # primed
    # sending a non-none value into a generator that is not suspended at a $yld is a protocol error:
    $var: g2 <- first_n_squares(2);
    assert_eq(g2.send(Some(7)).unwrap_err(), CollectionInterfaceError::ERR_COLLECTION_INTERFACE_PROTOCOL_STATE);
    g.close();
    assert_eq(g.next(), $none);                             # closed generators are exhausted, not errors
}

$bench: "counter_update_1m_keys"(iterations: 5, warmup: 1) {
    $var: Counter[u64] c <- Counter::new();
    for (i in 0..1_000_000u64) { c.update([i % 4096]); }
    black_box(c.total());
}
```

