# END-TO-END COLLECTIONS, ASSOCIATIVE MAPS & DATA STRUCTURES SPECIFICATION

- **NOTE**: This specification defines the complete syntax, memory allocation, API interfaces, and performance characteristics of high-level dynamic collections in Vetra: dynamic arrays (`$list`), heterogeneous tuples (`$tuple`), linked lists (`$linked_list`), concurrent queues (`$queue`), Robin Hood hash tables (`$hash_table`), associative dictionaries (`$dict`), and unique sets (`$set`), plus ordered maps/heaps, frozen collections, concurrent worker deques/channel rings, and the algebraic containers.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: For the unified, exhaustive catalog of **every** container construct (hardware registers/buffers, built-in collections, `$std::collections`, concurrency/pipeline primitives, allocators, smart pointers) and **all** constants (including `bool`/`$bool`), see `containers-and-constants.md`. For dedicated **graph & tree containers, algorithms, and store formats** (`Graph`, `DiGraph`, `DAG`, `StaticCsrGraph`, `AVL`/`RB`/`Treap`/`B+`/`LinkCutTree`/`SuffixTree`/`MerkleTree`, `.vgr`/`GraphML`/`DOT`/`Newick`), see [`std-data-structures-library.md`](../std/core/std-data-structures-library.md), [`std-data-structures-library.md`](../std/core/std-data-structures-library.md), and [`std-algorithms-library.md`](../std/core/std-algorithms-library.md).
- **NOTE (execution model)**: Every collection operation in this document is **non-blocking CPU work executed on the calling routine** (class `COMPUTE`: it never parks the routine and is never one of the minimal `SYNC-GATE`s). Operations that can genuinely wait (a full/empty `$queue`, growth of a backing slab into a slow `$vmem` tier, spill/persist) have an `*_async` form returning `$handle[T]` that completes via `$intr` / `$intr_cycle`. Where a table lists an `Exec` column, `COMPUTE` / `ASYNC` / `SYNC-GATE` are the only legal values. No collection method is a `SYNC-GATE`; the only gates touched indirectly are the TLB/page-table commit performed by `$vmem` when a slab grows, and the atomic slot commit of `__pipeline__` when a `$queue` wakeup is scheduled (both engine-owned, never user-callable).
- **NOTE (receiver notation, R3-1)**: method signatures in this file declare **no receiver parameter**; inside bodies the object is `$cslf` (see [`struct,classes-and-functions.md`](struct,classes-and-functions.md) Section 4.5). Whether an operation only reads or also mutates the collection is stated in its contract text (read-only versus mutating access through `$cslf`), not in the signature. `out: &mut T` out-parameters are ordinary reference parameters and are unaffected.

## Table of Contents

1. [Dynamic Arrays & Sequences (`$list`, `$tuple`)](#1-dynamic-arrays--sequences-list-tuple)
2. [Node-Based Collections & Concurrent Buffers (`$linked_list`, `$queue`)](#2-node-based-collections--concurrent-buffers-linked_list-queue)
3. [Associative Collections & Sets (`$hash_table`, `$dict`, `$set`)](#3-associative-collections--sets-hash_table-dict-set)
4. [Collection Complexity & Memory Tiering Reference](#4-collection-complexity--memory-tiering-reference)
5. [State Machine Integration with Collections (`$stmac`)](#5-state-machine-integration-with-collections-stmac)
6. [Concurrent Worker Deques, Channel Rings & Cache-Padded Arrays](#6-concurrent-worker-deques-channel-rings--cache-padded-arrays)
7. [Multidimensional Tensor Collections & `$diagconv`](#7-multidimensional-tensor-collections-operators--zero-memory-diagonal-views-diagconv)
8. [First-Class Algebraic & Polynomial Containers](#8-first-class-algebraic--polynomial-containers-vec-mat-tensor-poly)
9. [Collection API Reference](#9-collection-api-reference)
10. [Key-Constraint & Comparison Traits (`GAP-CONV-01`)](#10-key-constraint--comparison-traits-gap-conv-01)
11. [Ordered Maps, Heaps & Frozen Collections (`GAP-CONV-02`)](#11-ordered-maps-heaps--frozen-collections-gap-conv-02)
12. [Iteration, Views, Slicing & Adaptors](#12-iteration-views-slicing--adaptors)
13. [Allocation, Growth, Tier Placement & Failure Modes](#13-allocation-growth-tier-placement--failure-modes)
14. [Errors & Diagnostics (`CollectionError`)](#14-errors--diagnostics-collectionerror)
15. [Cross-Language Collection Comparison & Migration](#15-cross-language-collection-comparison--migration)
16. [Edge Cases, Ownership & Determinism Rules](#16-edge-cases-iteration--ownership-rules)
17. [Platform, Performance, Testing & Benchmarks](#17-platform-performance--testing-guidance)
18. [Cross-Links](#18-cross-links)

---

# 1. DYNAMIC ARRAYS & SEQUENCES ($list, $tuple)

## 1.1 Dynamic Resizable Arrays ($list)
- `$list`: A contiguous, dynamic array allocated in Unified Virtual Memory (`$vmem`). It supports amortized $O(1)$ append operations, random indexing, and automatic capacity expansion.
- Layout: a 3-word header `{ ptr: $tny-ptr, len: u64, cap: u64 }` (24 B) plus a slab in `$vmem` (default `$tier2_dram`; see Section 13). The header is the value; the slab is owned by it. A moved `$list` transfers the header; the slab is never copied by a move.
- Growth: geometric. Default factor `2x` for `cap < 1 Mi` elements-bytes, `1.5x` beyond (limits worst-case slack on large slabs); minimum non-zero capacity is `max(4, 64 / size_of[T])` so the first slab fills one cache line. A zero-sized `T` never allocates (`cap` is reported as `u64::MAX`).
- Indexing: `xs[i]` is bounds-checked (compile-time `E0401` when `i` and `len` are both known constants and `i >= len`; otherwise a runtime `$panic` carrying `index out of bounds: the len is {len} but the index is {i}`). `xs.get(i)` never panics.

```vetra
# Declaring a dynamic list of integers in $vmem
$own $list[int32] sensor_readings = $list:new();

# Appending elements
sensor_readings.push(101);
sensor_readings.push(102);
sensor_readings.push(103);

# Indexing and bounds checking
int32 first = sensor_readings[0];
int32 popped = sensor_readings.pop();

# Iteration
for (item in sensor_readings){
    log("Reading: ", item);
}
```

### 1.1.1 Worked example: rolling window with in-place maintenance

```vetra
$fn:"rolling_median_filter"(&mut $list[float32] samples, uint64 window) -> $list[float32] {
    $var: $list[float32] out <- $list::with_capacity(samples.len());
    $var: $list[float32] scratch <- $list::with_capacity(window);

    for (w in samples.windows(window)) {
        scratch.clear();
        scratch.extend_from_slice(w);
        scratch.sort_unstable_by($lambda(a, b): a.total_cmp(b));
        out.push(scratch[window / 2]);
    }

    out.shrink_to_fit();
    $ret out;
}
```

### 1.1.2 `$list[T]` full method surface

Notation: `COMPUTE` = non-blocking, runs on the caller; `amort.` = amortized. "Panics" means `$panic` unless a `try_` form exists. "Invalidates" lists which outstanding borrows the borrow checker kills (`E2000`-range `BorrowInvalidatedByMutation`).

| Group | Signature | Returns / Errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new() -> $list[T]` | no allocation | `O(1)` | `cap == 0`, `ptr` dangling-aligned |
| Construct | `with_capacity(n: uint64) -> $list[T]` | panics `E8300`-family `ERR_COLL_ALLOC` via `$panic` on OOM; `try_with_capacity` returns `Result` | `O(1)` | one slab alloc |
| Construct | `try_with_capacity(n: uint64) -> Result[$list[T], CollectionError]` | `ERR_COLL_CAPACITY_OVERFLOW` if `n * size_of[T] > isize::MAX`, `ERR_COLL_ALLOC` on OOM | `O(1)` | never panics |
| Construct | `from_elem(v: T, n: uint64) -> $list[T]` (`T: Clone`) | clones `n-1` times, moves last | `O(n)` | `vec![v; n]` / `std::vector(n, v)` |
| Construct | `from_fn(n: uint64, f: Fn(uint64) -> T) -> $list[T]` | | `O(n)` | `Array.from({length}, f)` / `[f(i) for i in range(n)]` |
| Construct | `from_iter[I: $iter[T]](it: I) -> $list[T]` | pre-sizes from `size_hint().0` | `O(n)` | `collect()` target |
| Construct | `from_slice(s: &[T]) -> $list[T]` (`T: Clone`) / `from_slice_copy` (`T: Copy`, `memcpy`) | | `O(n)` | |
| Size | `len() -> uint64`, `is_empty() -> bool`, `capacity() -> uint64` | | `O(1)` | |
| Access | `get(i: uint64) -> Option[&T]`, `get_mut(i) -> Option[&mut T]`, `first()`, `last()`, `first_mut()`, `last_mut()` | `None` out of range | `O(1)` | |
| Access | `get_range(r: range) -> Option[&[T]]` | `None` if `r.end > len` or `r.start > r.end` | `O(1)` | |
| Access | `get_unchecked(i) -> &T` (`$unsafe`) | UB if `i >= len`; debug builds trap `E0401` | `O(1)` | `$release` only elides the check, never the type check |
| Add | `push(v: T)` | amort. `O(1)`; reallocation invalidates all borrows | amort. `O(1)` | |
| Add | `try_push(v: T) -> Result[$void, CollectionError]` | `ERR_COLL_ALLOC` | | no panic on OOM |
| Add | `insert(i: uint64, v: T)` | panics if `i > len` | `O(len - i)` | memmove tail |
| Add | `extend[I: $iter[T]](it: I)`, `extend_from_slice(s: &[T])`, `append(other: &mut $list[T])` | `append` leaves `other` empty (slab retained) | `O(m)` | |
| Add | `resize(n: uint64, v: T)`, `resize_with(n: uint64, f: Fn() -> T)` | truncates or grows | `O(\|n-len\|)` | |
| Add | `splice(r: range, repl: $iter[T]) -> $iter[T]` | returns removed items lazily | `O(len)` | |
| Remove | `pop() -> Option[T]`, `pop_if(pred) -> Option[T]` | | `O(1)` | |
| Remove | `remove(i: uint64) -> T` | panics if `i >= len` | `O(len - i)` | order preserving |
| Remove | `swap_remove(i: uint64) -> T` | panics if `i >= len` | `O(1)` | order not preserved |
| Remove | `truncate(n: uint64)`, `clear()` | drops in index order `0..len-1` | `O(len)` | capacity kept |
| Remove | `drain(r: range) -> $iter[T]` | removes the range even if the iterator is dropped early | `O(len)` | |
| Remove | `retain(pred: Fn(&T) -> bool)`, `retain_mut(pred)` | | `O(len)` | single pass, panic-safe (poisoned tail truncated) |
| Remove | `dedup()`, `dedup_by_key(f)`, `dedup_by(f)` | removes consecutive duplicates | `O(len)` | |
| Remove | `split_off(at: uint64) -> $list[T]` | panics if `at > len` | `O(len - at)` | |
| Capacity | `reserve(n: uint64)`, `reserve_exact(n)`, `try_reserve(n) -> Result[$void, CollectionError]`, `shrink_to_fit()`, `shrink_to(n)` | `reserve` panics on overflow/OOM | `O(len)` worst | |
| Capacity | `reserve_async(n) -> $handle[Result[$void, CollectionError]]` | ASYNC; needed when the slab sits on `$tier3_cxl`/`$tier4_zram`/`$tier5_storage` | | completes via `$intr` |
| Search | `contains(&T) -> bool`, `position(pred) -> Option[uint64]`, `rposition`, `starts_with`, `ends_with` | | `O(len)` | |
| Search | `binary_search(&T) -> Result[uint64, uint64]`, `binary_search_by(f)`, `binary_search_by_key(k, f)`, `partition_point(pred) -> uint64` | `Ok(idx)` hit / `Err(insert_idx)` | `O(log n)` | requires sorted input; unsorted input is a logic error, never UB |
| Order | `sort()` (stable, `T: Ord`), `sort_by(cmp)`, `sort_by_key(f)`, `sort_unstable()`, `sort_unstable_by(cmp)`, `select_nth_unstable(k)`, `reverse()`, `rotate_left(k)`, `rotate_right(k)`, `swap(i, j)`, `fill(v)`, `fill_with(f)`, `is_sorted()` | | `sort`: `O(n log n)` time, `O(n/2)` aux; `sort_unstable`: `O(n log n)`, in place | stable sort is a driftsort/timsort hybrid; unstable is pdqsort/ipnsort |
| Views | `as_slice() -> &[T]`, `as_mut_slice()`, `slice(s, e)`, `split_at(i) -> (&[T], &[T])`, `split_at_mut`, `chunks(n)`, `chunks_exact(n)`, `rchunks(n)`, `windows(n)`, `split(pred)`, `concat()` (`$list[$list[T]]`), `join(sep)` | `chunks(0)`/`windows(0)` panic | `O(1)` per view | views borrow the list |
| Convert | `into_boxed_slice() -> $own [T]`, `leak() -> &'static mut [T]` | `leak` forfeits `$drop` (explicit, `$unsafe`-free but lint `W_LEAK`) | `O(1)` | |
| Compare | `eq`, `cmp`, `partial_cmp`, lexicographic; `hash` (`T: Hash`) | | `O(len)` | |
| Bytes | `$list[uint8]::from_utf8(bytes) -> Result[str, Utf8Error]`, `as_bytes()` | | `O(len)` | see [`strings-and-encoding.md`](strings-and-encoding.md) |

- **Concurrency class**: single-owner. `&$list[T]` is `Sync` if `T: Sync`; `&mut` is exclusive. Sharing across routines requires `$frozen` (Section 11.3), `$arc`, or a channel. `Send` if `T: Send`.
- **Panic safety**: on a panic inside a user callback (`retain`, `sort_by`, `dedup_by`, `drain` consumer, `extend` iterator), the list is left in a valid state: elements that were already moved out are logically forgotten, never double-dropped (the length is set to the committed prefix before each callback and restored by a drop guard).

## 1.2 Heterogeneous Immutable Tuples ($tuple)
- `$tuple`: A fixed-size, heterogeneous collection of values with compile-time verified types. It provides constant-time $O(1)$ unrolled indexing without dynamic heap overhead:

```vetra fragment
# Heterogeneous tuple declaration
$tuple[int32, str, float64] telemetry_point = (101, "TEMP_HIGH", 98.6);

# Destructuring assignment
(int32 id, str status, float64 val) = telemetry_point;

# Direct index access
str label = telemetry_point.1;       # accesses 2nd element ("TEMP_HIGH")
```

- Arity `0` is the unit tuple `()` (`$void`-equivalent value, ZST); arity `1` requires the trailing comma form `(x,)` to disambiguate from a parenthesized expression. Maximum arity is `64` (diagnostic `E1000`-range `TupleArityExceeded` beyond it; use a `$struct`).
- Layout: fields are laid out in declaration order with natural alignment; the compiler MAY reorder fields of a non-`@repr(C)` tuple to remove padding (`size_of[($tuple[uint8, uint64, uint8])]` is `16`, not `24`). Tuple field offsets are therefore not an ABI; use `@repr(C)` structs for FFI.
- Traits: a tuple implements `Eq`, `Ord`, `Hash`, `Clone`, `Copy`, `Default` element-wise (lexicographic `Ord`) when every element does; this makes tuples directly usable as `$hash_table` / `$btree_map` composite keys.
- `.0 .. .63` positional access is a compile-time constant; a non-constant index is rejected (`E1000`-range). For runtime-indexed homogeneous data use `Arr[T:N]` or `$list`.
- Execution class: `COMPUTE`; destructuring never allocates.

```vetra fragment
$fn:"min_max_mean"(&[float64] xs) -> $tuple[float64, float64, float64] {
    $var: float64 lo <- xs[0];
    $var: float64 hi <- xs[0];
    $var: float64 acc <- 0.0;
    for (x in xs) {
        if (x < lo) { lo <- x; }
        if (x > hi) { hi <- x; }
        acc += x;
    }
    $ret (lo, hi, acc / xs.len() as float64);
}

$var: $tuple[float64, float64, float64] stats <- min_max_mean(&readings);
(float64 lo, float64 hi, float64 mean) = stats;
```

---

# 2. NODE-BASED COLLECTIONS & CONCURRENT BUFFERS ($linked_list, $queue)

## 2.1 Chunked Cache-Conscious Linked Lists ($linked_list)
- `$linked_list`: A sequence of dynamic data nodes connected via verified `$vmem` pointers.
- To eliminate standard linked list pointer-chasing cache penalties, Vetra implements **Unrolled Chunked Nodes**, storing a cache line (64 bytes) of elements per node before linking to the next node:
- Node layout: `{ prev: $tny-ptr, next: $tny-ptr, count: u8, items: Arr[T:K] }` with `K = max(1, (64 - 2*size_of[$tny-ptr] - 1) / size_of[T])` so one node occupies exactly one 64-byte line (128 B on `aarch64` Apple parts, see Section 17). Nodes are 64-byte aligned slab objects from the `$vmem` slab class matching their size.
- Chunk-aware cursor API (`cursor_front()`, `cursor_back()`, `cursor_at(i)`) supports `insert_before`, `insert_after`, `remove_current`, `split_after`, `splice_after` in `O(1)` once positioned. Invalidation: structural edits through a `CursorMut` do not invalidate other cursors on different chunks; the borrow checker still forbids two live `CursorMut`s on one list.

```vetra
$own $linked_list[float32] audit_trail = $linked_list:new();

audit_trail.push_back(1.05);
audit_trail.push_front(0.95);

# Splitting and splicing in O(1) time
$linked_list[float32] tail_segment = audit_trail.split_at(100);
```

> Note: `split_at(idx)` is `O(N / chunk)` to locate the chunk plus `O(chunk)` to split it (Section 9); "O(1)" refers to the structural relink after the chunk has been found, and `splice` of two lists is genuinely `O(1)`.

## 2.2 Lock-Free Concurrent Queues ($queue)
- `$queue`: A First-In-First-Out (FIFO) concurrent queue optimized for high-throughput pipeline communication between worker threads and handles:
- Operates via atomic compare-and-swap (`CAS` / `lock cmpxchg` / `ldaxr`/`stlxr`) ring-buffer pointers with zero lock contention.
- Algorithm: Vyukov bounded MPMC ring. Each slot carries a 64-bit sequence stamp; `enq` and `deq` cursors are on separate cache lines. Capacity is rounded up to the next power of two (a request of `4000` yields `4096`; `capacity()` reports the effective value) so `idx & (cap - 1)` replaces modulo.

```vetra
$own $queue[Packet] ingress_queue = $queue:new(capacity <- 4096);

# Enqueue operation from producer thread
bool pushed = ingress_queue.try_enqueue(new_packet);

# Dequeue operation in consumer handle
if (ingress_queue.try_dequeue(out_packet)){
    process_packet(out_packet);
}
```

### 2.2.1 `$queue[T]` blocking-looking operations: execution classes

| Operation | Signature | Exec | Behaviour |
| :--- | :--- | :-: | :--- |
| `try_enqueue` | `(v: T) -> bool` | COMPUTE | wait-free fast path; `false` = full, `v` NOT consumed (caller keeps ownership; `try_enqueue_owned(v) -> Result[$void, T]` hands it back) |
| `try_dequeue` | `(out: &mut T) -> bool` | COMPUTE | `false` = empty, `out` untouched |
| `enqueue_async` | `(v: T) -> $handle[$void]` | ASYNC | registers a waiter; the handle completes (via `$intr_cycle` wake) when a slot frees; dropping the handle cancels and returns `v` to the canceller via `$handle::cancel() -> Option[T]` |
| `dequeue_async` | `() -> $handle[T]` | ASYNC | completes when an item arrives; FIFO among waiters |
| `enqueue_many` | `(items: &[T]) -> uint64` | COMPUTE | reserves a contiguous run of `n` slots with a single CAS (`fetch_add` on `enq`), returns number enqueued (batching reduces coherence traffic ~`n`x) |
| `dequeue_many` | `(out: &mut $list[T], max: uint64) -> uint64` | COMPUTE | symmetric batch pop |
| `close` | `()` | COMPUTE | idempotent; pending `*_async` waiters complete with `Err(ERR_COLL_CLOSED)`; `try_enqueue` returns `false`; remaining items still drain |
| `len` / `peek` | `() -> uint64` / `() -> Option[&T]` | COMPUTE | `len` is a racy snapshot under concurrency; `peek` is only valid for the single-consumer variant `$queue[T, spsc]` (MPMC returns `None` always and lints `W_PEEK_MPMC`) |

- Variants selected by the second type argument: `$queue[T]` (MPMC default), `$queue[T, spsc]` (single-producer/single-consumer, plain load/store with release/acquire, no CAS), `$queue[T, mpsc]`, `$queue[T, spmc]`. SPSC is `~4x` the throughput of MPMC on x86-64 (no `lock` prefix).
- Memory ordering: enqueue is a release store of the slot stamp; dequeue is an acquire load of the stamp; the pair forms the happens-before edge (see [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md) Section 15.1 for the memory model).
- ABA: not applicable (sequence stamps are monotonic 64-bit, wrap after `2^64` operations).

---

# 3. ASSOCIATIVE COLLECTIONS & SETS ($hash_table, $dict, $set)

## 3.1 High-Performance Robin Hood Hash Tables ($hash_table)
- `$hash_table`: An open-addressed hash map utilizing Robin Hood displacement hashing and SIMD-accelerated metadata probing (Control Byte Groups):
  - 1-byte metadata tags per bucket checked in 16-element parallel chunks via AVX2 / ARM NEON.
  - Zero pointer overhead; entries reside contiguously in `$vmem` memory arenas.
- Control byte: `0xFF` = empty, `0x80` = tombstone, otherwise `0b0hhhhhhh` = 7 high hash bits (`h2`). A lookup computes `h1 = hash >> 7` (group index) and `h2`, loads one 16-byte group, `vpcmpeqb`/`vceqq_u8` against `h2`, and verifies only matching lanes by key equality (false-positive rate `1/128` per occupied lane). A group containing an empty tag ends an unsuccessful probe; each group also carries a 1-byte `max_disp` (Robin Hood bound) so a miss in a group whose `max_disp` is less than the current probe distance terminates early.
- Growth: rehash at load factor `0.875` (`14/16` per group); shrink only via explicit `shrink_to_fit()`. Rehash is incremental for tables above `2^20` buckets (old+new tables coexist, each mutation migrates one group; lookups probe both) so no single insert pays `O(N)`.
- Hashing: default hasher is SipHash-1-3 keyed per table from the process CSPRNG (HashDoS resistant); `$hash_table:with_hasher(h)` accepts any `Hasher` (e.g. `$std::hash::Fx`, `Wyhash`) for deterministic or faster non-adversarial workloads. Iteration order is **unspecified and may differ between runs and between rehashes**; use `$btree_map` or `$dict` (insertion-ordered, Section 3.2) when order matters.

```vetra
$own $hash_table[uint32, SensorMetric] metrics_table = $hash_table:new();

# Inserting key-value pairs
metrics_table.insert(0x10A4, current_metric);

# Querying with O(1) average lookup
if (metrics_table.contains(0x10A4)){
    SensorMetric m = metrics_table.get(0x10A4);
}
```

### 3.1.1 `$hash_table[K, V, H]` full method surface

| Group | Signature | Notes |
| :--- | :--- | :--- |
| Construct | `new()`, `with_capacity(n)`, `with_hasher(h: H)`, `with_capacity_and_hasher(n, h)`, `from_iter[I: $iter[($tuple[K, V])]](it)` | `with_capacity(n)` allocates `ceil(n / 0.875)` rounded to a power-of-two group count |
| Query | `get(&k) -> Option[&V]`, `get_mut(&k) -> Option[&mut V]`, `get_key_value(&k) -> Option[($tuple[&K, &V])]`, `contains(&k) -> bool`, `len()`, `is_empty()`, `capacity()` | borrowed-key lookup: `get[Q](&Q)` where `K: Borrow[Q]` and `Q: Eq + Hash` (e.g. `$hash_table[str, V]` queried with `&str`) |
| Mutate | `insert(k, v) -> Option[V]`, `remove(&k) -> Option[V]`, `remove_entry(&k) -> Option[($tuple[K, V])]`, `clear()`, `retain(pred: Fn(&K, &mut V) -> bool)` | `insert` on an existing key keeps the OLD key, replaces the value and returns the old value |
| Entry | `entry(k) -> Entry[K, V]` with `or_insert(v) -> &mut V`, `or_insert_with(f)`, `or_default()`, `and_modify(f)`, `key()`, `remove()` | single probe for read-modify-write; `Entry` borrows the table mutably |
| Iterate | `iter() -> $iter[($tuple[&K, &V])]`, `iter_mut()`, `keys()`, `values()`, `values_mut()`, `into_iter()`, `drain()` | `drain` empties the table even if dropped early |
| Capacity | `reserve(n)`, `try_reserve(n) -> Result[$void, CollectionError]`, `shrink_to_fit()`, `shrink_to(n)` | `reserve` never shrinks |
| Raw | `raw_entry(&k, hash: u64)` (`$unsafe`) | hash-supplied lookup for interners |

```vetra
# Word-frequency count with the entry API (single probe per word)
$fn:"count_words"(&[str] words) -> $hash_table[str, uint32] {
    $var: $hash_table[str, uint32] freq <- $hash_table::with_capacity(words.len() / 4);
    for (w in words) {
        *freq.entry(w).or_insert(0u) += 1u;
    }
    $ret freq;
}
```

## 3.2 Associative Dictionaries ($dict)
- `$dict`: An ergonomic associative dictionary mapping keys of any hashable type to values:
> **PENDING CONVENTION (R2-A5-03)**: `$dict` iteration order (insertion-ordered) is a proposed owner decision.

- **Ordering contract (proposed)**: `$dict[K, V]` is an **insertion-ordered** map (dense entries array + index table, as in Python `dict` / Rust `indexmap`): iteration yields entries in first-insertion order, `remove` is `swap_remove` by default (`shift_remove` preserves order at `O(N)`), and literal `{ k: v, ... }` iterates in written order. `$hash_table` stays unordered. Layout: `entries: [(hash: u64, key: K, value: V)]` contiguous + `indices: [u32 or u64]` open-addressed; this halves cache misses on iteration compared with `$hash_table` at the cost of `8-16 B/entry`.

```vetra
$own $dict[str, float64] calibration_offsets = {
    "temperature": 0.04,
    "pressure": -1.25,
    "voltage": 0.00
};

# Reading with fallback default
float64 offset = calibration_offsets.get_or_default("humidity", 0.0);
```

- Additional `$dict[K, V]` methods beyond `$hash_table`: `get_index(i) -> Option[($tuple[&K, &V])]`, `get_index_of(&k) -> Option[uint64]`, `shift_remove(&k) -> Option[V]`, `swap_remove(&k) -> Option[V]`, `sort_keys()`, `sort_by(cmp)`, `reverse()`, `first()`, `last()`, `pop() -> Option[($tuple[K, V])]` (last), `merge(other: $dict[K, V], on_conflict: Fn(&K, V, V) -> V)`, `get_or_default(&k, default: V) -> V`, `setdefault(k, v) -> &mut V`, `update(other)` (right wins), `from_keys(keys, v)`, `items()`, `keys()`, `values()`.
- `d[k]` panics on missing key (`KeyError`-equivalent); `d.get(&k)` returns `Option`.
- Interop: a `$dict[str, V]` with `V` JSON-compatible serializes in order (see [`std-json-library.md`](../std/file/std-file-json-jsonl-library.md)).

## 3.3 Mathematical Sets & Bitsets ($set)
- `$set`: An unordered collection of unique elements supporting standard mathematical set algebra:
  - Union (`|`): Combines all elements from both sets.
  - Intersection (`&`): Retains only common elements.
  - Difference (`-`): Removes elements present in the second set.
  - Symmetric Difference (`^`): Retains elements present in either set but not both.

```vetra
$own $set[int32] active_nodes = [1, 2, 3, 4];
$own $set[int32] healthy_nodes = [3, 4, 5, 6];

# Set algebra operations
$set[int32] online_healthy = active_nodes & healthy_nodes; # {3, 4}
$set[int32] all_observed    = active_nodes | healthy_nodes; # {1, 2, 3, 4, 5, 6}
```

- Representation switch: when `T` is an integer type and the observed universe `max - min < 64 * len`, `$set` uses a dense `u64`-word bitset over `[min, min + 64*words)` (union/intersection/difference are word-wise `|`, `&`, `&!`, `^` via AVX2/NEON, `64`-`256` elements per cycle; `len()` is a `popcnt` sweep); otherwise it is a hash set with the same control-byte layout as `$hash_table` (value-less).
- Methods: `insert(v) -> bool`, `remove(&v) -> bool`, `take(&v) -> Option[T]`, `replace(v) -> Option[T]`, `contains(&v)`, `len()`, `is_empty()`, `clear()`, `retain(pred)`, `drain()`, `iter()`, `union(&other) -> $iter[&T]` (lazy), `intersection`, `difference`, `symmetric_difference`, `is_subset(&other)`, `is_superset`, `is_disjoint`, in-place `|=`, `&=`, `-=`, `^=`, `extend(it)`, `from_iter(it)`, `reserve(n)`, `shrink_to_fit()`.
- Operators allocate a new set; the in-place forms reuse the left operand. Operator operands must have the same `T` and the same hasher type.

---

# 4. COLLECTION COMPLEXITY & MEMORY TIERING REFERENCE

| Collection Type | Structure Model | Memory Footprint | Lookup Complexity | Insertion Complexity | Best Use Case |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`$list`** | Contiguous Array | Vectorized Slice in `$vmem` | $O(1)$ random access | Amortized $O(1)$ append | General indexed sequences, buffers |
| **`$tuple`** | Stack / Inlined Record | Zero-overhead heterogeneous struct | $O(1)$ compile-time offset | N/A (Immutable) | Multiple function return values |
| **`$linked_list`** | Unrolled Chunked Nodes | 64-byte chunks + forward/back pointers | $O(N)$ traversal | $O(1)$ front/back/splice | Frequent mid-sequence insertions |
| **`$queue`** | Atomic Ring-Buffer | Contiguous ring in `$vmem` | $O(1)$ peek head/tail | $O(1)$ lock-free enqueue | Inter-handle pipeline queues |
| **`$hash_table`** | Open-Addressed Robin Hood | Contiguous buckets + 1B SIMD tags | $O(1)$ average | $O(1)$ average | Ultra-low latency keyed lookup |
| **`$dict`** | Associative Key-Value Map | Dynamic table in `$vmem` | $O(1)$ average | $O(1)$ average | Configuration registries, symbol lookup |
| **`$set`** | Unique Hash Set / Bitset | Dense Bitset or Hash buckets | $O(1)$ average | $O(1)$ average | Membership testing, deduplication |
| **`$btree_map` / `BTreeSet`** | B-tree, node = 4-8 cache lines | `~1.2x` payload (nodes 66-100% full) | $O(\log N)$ | $O(\log N)$ | Ordered iteration, range queries |
| **`$heap`** | Array-backed binary max-heap | contiguous, `0` overhead | $O(1)$ peek | $O(\log N)$ push/pop | Priority scheduling, top-k |
| **`$deque[work_steal]`** | Chase-Lev circular array | power-of-two ring + two padded indices | $O(1)$ | $O(1)$ owner / amort. $O(1)$ thief | Per-worker task queues |
| **`$chan_ring`** | Vyukov MPMC ring | ring + per-slot 8 B stamps | $O(1)$ | $O(1)$ wait-free | Channel (`$chan[T]`) backing store |

### 4.1 Per-tier placement, ECC and cost model

Slab placement is a hint resolved by the `$vmem` controller (`$tc`-aware); logical addresses never change when a slab migrates (see `__addr_trans_table__` in [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)). The six canonical tiers apply to every collection backing slab:

| Tier | Typical collection placement | Access cost (order of magnitude) | Notes |
| :-: | :--- | :--- | :--- |
| `$tier0_cache` | tiny `$queue`/`$deque` rings pinned for hot paths (`$pin_cache`); `SmallVec`-style inline buffers | `1-10 ns` | capacity bounded by cache size; pinning beyond `1/2` of L2 per worker is refused (`ERR_COLL_TIER_PIN`) |
| `$tier1_vram` | `$vec`/`$mat`/`$tensor`/`$list[float32]` consumed by GPU kernels | `~300 ns` host-side, device-local high BW | alias `$tier1_hbm` resolves here (containers-and-constants.md alias table) |
| `$tier2_dram` | default for everything | `~80-100 ns` | default `$list`, `$hash_table`, `$dict`, `$set`, `$queue` |
| `$tier3_cxl` | cold/large `$list`, `$hash_table`, `$btree_map` | `~200-400 ns` | accessed via CXL.mem load/store, no page fault |
| `$tier4_zram` | rarely touched large `$list[uint8]`/column buffers | decompress `~1-5 us` per 4 KiB page | compressed paging pool |
| `$tier5_storage` | append-only logs, spilled `$list` runs, `$dict` snapshots | `~10-100 us` NVMe | direct-I/O backing; growth is ASYNC (Section 13) |

---

# 5. STATE MACHINE INTEGRATION WITH COLLECTIONS ($stmac)

When managing dynamic collection states inside state machines:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_empty {
    $id: 0;
    $name: "EMPTY";
}

$struct: $state_buffering {
    $id: 1;
    $name: "BUFFERING";
}

$struct: $state_saturated {
    $id: 2;
    $name: "SATURATED";
}

$struct: $state_rehashing_robin_hood {
    $id: 3;
    $name: "REHASHING_ROBIN_HOOD";
    $load_factor_pct: uint8;
}

$struct: $state_work_stealing_active {
    $id: 4;
    $name: "WORK_STEALING_ACTIVE";
    $stolen_batch: uint32;
}

$struct: $state_compacted_drained {
    $id: 5;
    $name: "COMPACTED_DRAINED";
    $freed_slots: uint64;
}

# Queue management state machine
$stmac: ($name <- "queue_controller_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_empty;

    $transition: ($from <- &$state_empty, $to <- &$state_buffering, $guard <- (queue_count > 0)){
        $current_state <- &$state_buffering;
    }

    $transition: ($from <- &$state_buffering, $to <- &$state_saturated, $guard <- (queue_count >= max_capacity)){
        $current_state <- &$state_saturated;
    }

    $transition: ($from <- &$state_saturated, $to <- &$state_rehashing_robin_hood, $guard <- (grow_needed == true)){
        $current_state <- &$state_rehashing_robin_hood;
    }

    $transition: ($from <- &$state_buffering, $to <- &$state_work_stealing_active, $guard <- (thief_arrived == true)){
        $current_state <- &$state_work_stealing_active;
    }

    $transition: ($from <- &$state_work_stealing_active, $to <- &$state_compacted_drained, $guard <- (queue_count == 0)){
        $current_state <- &$state_compacted_drained;
    }
}
```

- The FSM is a *model* of the lifecycle the collections already implement internally; the transitions map to real events: `EMPTY -> BUFFERING` = first successful `try_enqueue`; `BUFFERING -> SATURATED` = `len == capacity`; `SATURATED -> REHASHING` = a growable table crossing load factor `0.875` (for `$queue` this transition instead triggers back-pressure through `$tc`); `-> WORK_STEALING_ACTIVE` = first successful `steal_top`; `-> COMPACTED_DRAINED` = `len == 0` after drain with slab trimmed. See [`state-machines.md`](state-machines.md) for transition guard semantics.

---

# 6. CONCURRENT WORKER DEQUES, CHANNEL RINGS & CACHE-PADDED ARRAYS

High-throughput `$routine`, `$micro_routine`, and `$nano_routine` scheduling requires wait-free and lock-free collections engineered to eliminate cross-core cache-line bouncing (false sharing) across hyperthreads.

## 6.1 Chase-Lev Work-Stealing Deque (`$deque[work_steal]`)
- **Owner Worker End (Bottom)**: LIFO push/pop (`O(1)`, wait-free using relaxed/acquire-release atomics) maximizing L1/L2 temporal cache locality for newly spawned child routines.
- **Thief Worker End (Top)**: FIFO steal (`O(1)` amortized CAS) by idle peer workers governed by `$tc` (`steal_half` or `steal_one` policy).

```vetra
$own $deque[work_steal, RoutineHandle, cap: 2048] worker_local_dq;

# Local owner LIFO push & pop
worker_local_dq.push_bottom(my_micro_routine);
$var: Option[RoutineHandle] local_task <- worker_local_dq.pop_bottom();

# Remote SMT sibling / $tc thief FIFO steal
$var: Option[RoutineHandle] stolen <- sibling_worker_dq.steal_top();
```

- Growth: the circular buffer doubles when `bottom - top == cap`; the old buffer is retired through epoch-based reclamation (EBR) so racing thieves may still read it. `cap: N` sets the initial (power-of-two) capacity; a fixed-capacity variant `cap: N, fixed` returns `Err(ERR_COLL_FULL)` from `push_bottom` instead of growing (used on `$nano_routine` paths where allocation is forbidden).
- Ordering: `push_bottom` = relaxed write to buffer, release store to `bottom`; `pop_bottom` = relaxed store `bottom-1`, `seq_cst` fence, load `top`, CAS on `top` only for the last element; `steal_top` = acquire load `top`, `seq_cst` fence, acquire load `bottom`, CAS `top`. The `seq_cst` fence is required for correctness (Le et al., PPoPP'13) and is the only full barrier on the owner path.
- `steal_half(n)` batches up to `min(n, (bottom - top) / 2)` items with one CAS advancing `top` by `k`; `steal_one` is `k = 1`.
- Exec: `COMPUTE`; none of these touch `__pipeline__` directly; an idle worker parks via `$yield` / the scheduler, not by spinning here.

## 6.2 Wait-Free MPMC Channel Rings (`$chan_ring`) & Cache-Line Padded Worker Arrays
- **`$chan_ring[T]`**: Sequence-stamped Vyukov bounded ring buffer using separate cache-line padded `head` and `tail` counters, guaranteeing lock-free safe delivery for `$chan[T]` multi-producer/multi-consumer workloads.
- **`$padded_array[T, align: 64]`**: Automatically aligns every element to a 64-byte hardware cache line boundary (`@align(64)`), preventing SMT sibling false sharing when tracking per-worker metrics or active `$nano_routine` states.

| Concurrent Collection | Algorithm | Contention Model | Time Complexity | False-Sharing Mitigation |
| :--- | :--- | :--- | :---: | :--- |
| **`$deque[work_steal]`** | Dynamic Circular Chase-Lev | 1 Owner (LIFO) / N Thieves (FIFO) | `O(1)` lock-free | Separate 64B cache lines for `top` & `bottom` indices |
| **`$chan_ring[T]`** | Sequence-Numbered MPMC Ring | N Producers / M Consumers | `O(1)` wait-free per slot (lock-free overall under CAS retry) | Per-slot 64B sequence tags + padded `enq`/`deq` cursors |
| **`$padded_array[T]`** | Cache-Line Padded Dense Slice | Per-Hyperthread Direct Index | `O(1)` zero-lock | Forced `@align(64)` stride per worker slot |

- `$chan_ring[T]` API: `try_send(v) -> bool`, `try_recv() -> Option[T]`, `send_async(v) -> $handle[$void]`, `recv_async() -> $handle[T]` (ASYNC; wake via `$intr_cycle`), `close()`, `capacity()`; wait-free in the uncontended case, bounded retry (`<= cap` CAS failures) under contention, and `send_async`/`recv_async` never busy-wait: the routine is parked and the waiter token is committed through the supervisory `__pipeline__` slot commit (one atomic `SYNC-GATE`, engine-owned).
- `$padded_array[T, align: 64]`: `new(n)`, `get(i) -> &T`, `get_mut(i) -> &mut T`, `len()`, `stride() -> uint64` (`= round_up(size_of[T], align)`), `iter()`. Memory cost `n * stride`; pick `align: 128` on Apple Silicon (Section 17).

---

# 7. MULTIDIMENSIONAL TENSOR COLLECTIONS, OPERATORS & ZERO-MEMORY DIAGONAL VIEWS (`$diagconv`)

Multi-dimensional matrices, tensors, and parametric arrays (`$parray`, `$preg`, `$pbuf`, `$param`, `Mat[T]`, `Tensor[T:N]`) natively support linear algebra and contraction operations managed by the [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`):

1. **Matrix & Tensor Products**:
   - `A @ B` or `$matmul(A, B)`: Matrix multiplication on 2D matrices and batched trailing 2 dimensions of $N$-D tensors.
   - `A @* B` or `A * B` or `$elemul(A, B)`: Elementwise multiplication with multi-dimensional broadcasting across collection dimensions.
   - `A @@ B` or `$tprod(A, B)` or `$tensorproduct(A, B)`: Tensor product expanding collection rank to $\operatorname{rank}(A) + \operatorname{rank}(B)$.
   - `u *@ v` or `$dotprod(u, v)` or `$dotproduct(u, v)`: Vector dot product, Frobenius inner product, and full tensor contractions.
2. **Eigenvalue and Eigenvector Decompositions**:
   - `$eigval(A)` returns an eigenvalue vector $\mathbf{\lambda}$ from square matrix collections.
   - `$eigvec(A)` returns a modal matrix $\mathbf{V}$ of eigenvectors.
3. **Zero-Memory Virtual Diagonal Conversion (`$diagconv`)**:
   - Converts an $n$-dimensional tensor or vector collection into an $(n+k)$-dimensional diagonal tensor view **without allocating additional physical storage** ($\Delta \text{Bytes} = 0$).
   - Uses the Tensor Engine's virtual strided view mechanism where off-diagonal indices map to branchless hardware zero-registers, eliminating $O(N^2)$ memory bloat.
4. **Einstein Summation on Tensor Collections (`$einsum`)**:
   - Evaluates multi-tensor equations parsed through the [Regex Parser Engine](../engines/regex-parser-engine.md) (`$std::regex`), such as `$einsum("bij,bjk->bik", A, B)` for batched collection GEMM.

```vetra
# Declaring multidimensional tensor collections
$var: Mat[float32] A <- Mat::from_shape([512, 256]);
$var: Mat[float32] B <- Mat::from_shape([256, 128]);

# Linear algebra & contraction operations
$var: Mat[float32] C <- A @ B;                 # Matrix multiplication
$var: Mat[float32] H <- A @* A;                # Elementwise Hadamard multiplication
$var: float32 frob  <- A *@ A;                 # Frobenius inner product
$var: Tensor[float32:4] K <- A @@ B;           # Tensor Kronecker product

# Zero-memory virtual diagonal tensor
$var: Vec[float32] diag_elements <- Vec::from([1.0, 2.0, 3.0, 4.0]);
$var: Mat[float32] D <- $diagconv(diag_elements); # (4) -> (4, 4) diagonal view with ZERO extra memory!

# Einstein summation over tensor collections
$var: Tensor[float32:3] M_batched <- $einsum("bij,bjk->bik", T1, T2);
```

- Shape/strides: a tensor view is `{ ptr, shape: Arr[u64:N], strides: Arr[i64:N], offset }`; `$diagconv` of a length-`n` vector yields shape `[n, n]` with strides `[s, 0]` plus a diagonal-mask flag so reads off the diagonal return the type's zero without touching memory and writes off the diagonal are rejected (`E9000`-range tensor-engine diagnostic `ERR_TENSOR_DIAG_WRITE`, see [`tensor-engine.md`](../engines/tensor-engine.md)).
- Tensor operators are `ASYNC` when the operands live on `$tier1_vram` (they enqueue a kernel and return `$handle[Tensor[...]]`; `await` on the handle) and `COMPUTE` when both operands are host-resident and small (`< 4 KiB` result, no kernel launch); the tensor engine documents the dispatch threshold.
- Rank mismatch in `@` (inner dims differ) is a compile-time shape error when shapes are `$const` generic arguments, else a runtime `Err` in the `Result`-returning `try_matmul` form (`E9000`-range).

---

# 8. FIRST-CLASS ALGEBRAIC & POLYNOMIAL CONTAINERS (`$vec`, `$mat`, `$tensor`, `$poly`)

The core language grammar specifies native first-class container types for algebraic computation ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)):

| Container Token | Mathematical Concept | Collection Protocol & Slicing | Primary Operators |
| :--- | :--- | :--- | :--- |
| **`$vec[T, N]` / `$vec[T]`** | 1D Algebraic Vector | Random-access 1D indexing `v[i]`, range slicing `v[start..end:stride]`, SIMD contiguous iterator. | `*@` (dot), `%*` (cross), `@*` (Hadamard), `@@` (dyadic outer), `+++` (prefix sum), `<<&s` (shift), `<<&r` (roll) |
| **`$mat[T, R, C]` / `$mat[T]`** | 2D Algebraic Matrix | 2D coordinate indexing `M[r, c]`, row/column slicing `M[r, ..]` or `M[.., c]`, sub-block tiling. | `@` (matmul), `@*` (Hadamard), `*@` (Frobenius inner), `@@` (Kronecker), `**` (power), `$eigval`, `$eigvec` |
| **`$tensor[T, [Dims...]]`** | $N$-D Strided Tensor | Arbitrary multi-axis slicing `T[b, c, .., ..]`, Ellipsis expansion `T[..., 0]`, zero-copy strided views. | `@` (batch matmul), `@*` (broadcast), `@@` (tensor product), `*@` (contraction), `$diagconv`, `$einsum` |
| **`$poly[T, Deg]` / `$poly[T]`** | Algebraic Polynomial | Degree-indexed coefficient buffer `P[k]`, dual basis support (Monomial, Chebyshev, Legendre). | `+`, `-`, `*` (Cauchy/FFT product), `/` & `%` (Euclidean divmod), `/*` (GCD), `*/` (LCM), `$deriv`, `$integ`, `$roots` |

```vetra eol
# Vector, Matrix, and Tensor collection instantiation
$var: v <- $vec[f64, 4][1.0, 2.0, 3.0, 4.0]
$var: M <- $mat[f64, 2, 2][[1.0, 2.0], [3.0, 4.0]]
$var: T <- $tensor[f32, [4, 16, 64, 64]]::zeros()

# Polynomial collection over coefficient vector
$var: p <- $poly[f64][2.0, -3.0, 1.0]          # Represents x^2 - 3x + 2
$var: roots <- $roots(p)                       # [1.0, 2.0] via companion matrix eigensolver
```

- Collection protocol: all four implement `Index`, `IndexMut`, `$iter`, `Clone`, `Eq` (exact; use `approx_eq(&other, rel_tol, abs_tol)` for floats), `Display`; `$vec[T, N]` with compile-time `N` is a value type living in registers/stack for `N * size_of[T] <= 256 B` (spills to a `$tier2_dram` slab beyond that); dynamic `$vec[T]` owns a slab like `$list`.
- Float-keyed use: `$vec`/`$mat` are NOT `Hash`/`Ord` when `T` is `float32`/`float64` (NaN); wrap `T` in `OrderedFloat[T]` to use as map keys.
- Platform: dense kernels are dispatched by the tensor engine to AVX2/AVX-512 (x86-64), NEON/SVE2/SME (AArch64), PTX/RDNA/CDNA on GPU; results of floating-point reductions are deterministic given fixed `$tc` worker count and `$deterministic` mode (pairwise/tree reduction with fixed association), otherwise reduction order may vary run to run.

---

# 9. COLLECTION API REFERENCE

## 9.1 Core Collection API Reference

| Type | Key Methods & Signatures | Return / Error Behavior | Complexity | Thread-Safety & Ownership |
| :--- | :--- | :--- | :--- | :--- |
| **`$list[T]`** | `new() -> $list[T]`, `with_capacity(n: uint64) -> $list[T]`, `push(v: T) -> void`, `pop() -> Option[T]`, `get(i: uint64) -> Option[&T]`, `len() -> uint64`, `capacity() -> uint64`, `clear() -> void`, `reserve(n: uint64) -> void`, `slice(s: uint64, e: uint64) -> &[T]` (full surface in Section 1.1.2) | `[]` traps with `$panic` on out-of-bounds; `get()` returns `None`; `pop()` returns `None` when empty | `get`/`push` amortized $O(1)$, `insert`/`remove` $O(N)$ | Single-owner (`$own`); `Send`-safe if `T` is `Send`; `$drop` drops elements `0..len-1` |
| **`$tuple[Ts...]`** | Positional `.0`, `.1`, ...; destructuring `(a, b) = t` | Compile-time bounds check (`E1000`-range if index $\ge$ arity) | $O(1)$ zero-overhead offset | Value/copy if all `Ts` are Copy, else moved; dropped in reverse field order |
| **`$linked_list[T]`** | `new() -> $linked_list[T]`, `push_front(v: T)`, `push_back(v: T)`, `pop_front() -> Option[T]`, `pop_back() -> Option[T]`, `split_at(idx: uint64) -> $linked_list[T]`, `splice(other: $linked_list[T]) -> void` | `pop_*` returns `None` if empty; `split_at` panics if `idx > len` | `push_*`/`pop_*`/`splice` $O(1)$; `split_at` $O(N/\text{chunk})$ | Single-owner (`$own`); 64B unrolled chunk nodes in `$vmem` |
| **`$queue[T]`** | `new(capacity: uint64) -> $queue[T]`, `try_enqueue(v: T) -> bool`, `try_dequeue(out: &mut T) -> bool`, `peek() -> Option[&T]`, `len() -> uint64`, `is_full() -> bool` (async forms: Section 2.2.1) | `try_enqueue` returns `false` on full ring; `try_dequeue` returns `false` on empty | Wait-free / lock-free $O(1)$ | Multi-producer / multi-consumer safe via atomic CAS |
| **`$hash_table[K, V]`** | `new() -> $hash_table[K, V]`, `insert(k: K, v: V) -> Option[V]`, `get(k: &K) -> Option[&V]`, `get_mut(k: &K) -> Option[&mut V]`, `remove(k: &K) -> Option[V]`, `contains(k: &K) -> bool`, `len() -> uint64` (full surface in Section 3.1.1) | `insert` returns previous `Some(V)` if key existed; direct `get` panics if missing unless `Option` form used | Average $O(1)$, worst-case $O(N)$ | Single-owner; requires `K` to be hashable and equality-comparable |
| **`$dict[K, V]`** | Literal `{ k: v, ... }`, `get_or_default(k: &K, default: V) -> V`, `insert(k: K, v: V)`, `remove(k: &K) -> Option[V]`, `keys() -> Iter[&K]`, `values() -> Iter[&V]` | `d[k]` panics on missing key; `get_or_default` returns fallback | Average $O(1)$ | Single-owner; backed by `$vmem` dynamic table |
| **`$set[T]`** | Literal `[a, b, ...]` (typed `$set[T]`), `insert(v: T) -> bool`, `remove(v: &T) -> bool`, `contains(v: &T) -> bool`, `\|`, `&`, `-`, `^` | `insert` returns `true` if newly inserted; set algebra allocates a new `$set[T]` | Average $O(1)$ lookup/insert; $O(N+M)$ set algebra | Single-owner; switches to dense bitset when `T` is small integral |
| **`$deque[work_steal, T]`** | `push_bottom(v: T)`, `pop_bottom() -> Option[T]`, `steal_top() -> Option[T]` | Returns `None` on empty or lost CAS race | $O(1)$ owner, amortized $O(1)$ thief | 1 owner + $N$ thieves; 64B cache-line separated indices |
| **`$chan_ring[T]`** | `try_send(v: T) -> bool`, `try_recv() -> Option[T]` | Bounded sequence-stamped Vyukov ring | $O(1)$ wait-free | MPMC safe across `$routine` / `$micro_routine` |

## 9.2 Worked example: LRU cache from `$dict` + `$linked_list` cursors

```vetra
$struct: LruCache[K, V] {
    $field: $dict[K, V] map;
    $field: $linked_list[K] recency;     # front = most recent
    $field: uint64 cap;
}

$impl: LruCache[K, V] {
    $fn: "new"(uint64 cap) -> LruCache[K, V] {
        $ret LruCache { map: $dict::with_capacity(cap), recency: $linked_list::new(), cap: cap };
    }

    $fn: "get"(&K k) -> Option[&V] {
        $match: $cslf.map.get(k) {
            Some(v) => { $cslf.touch(k); $ret Some(v); },
            None    => { $ret None; },
        }
    }

    $fn: "put"(K k, V v) {
        if ($cslf.map.len() >= $cslf.cap && !$cslf.map.contains(&k)) {
            $match: $cslf.recency.pop_back() {
                Some(old) => { $cslf.map.remove(&old); },
                None      => {},
            }
        }
        $cslf.map.insert(k.clone(), v);
        $cslf.touch(&k);
    }
}
```

## 9.3 Migration table: C / C++ / Java / Python / Rust to Vetra (core collections)

| Source construct | Vetra |
| :--- | :--- |
| C `T arr[n]; realloc` / C++ `std::vector<T>` / Java `ArrayList<T>` / Python `list` / Rust `Vec<T>` | `$list[T]` |
| C++ `std::array<T, N>`, Rust `[T; N]` / `[v; N]`, C array `T a[N] = {0}`, Python `[v] * N` | `Arr[T:N]` (fixed-size, struct file Section "ARRAYS"), initialised at the start with the repeat literal `[v; N]` (`[0u8; 64]`) or the element list `[a, b, c]` ([`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md) Section 6.7) |
| C++ `std::tuple`, Python `tuple`, Rust `(A, B)` | `$tuple[A, B]` |
| C++ `std::list`/`std::forward_list`, Java `LinkedList`, Rust `LinkedList` | `$linked_list[T]` (chunked) |
| C++ `std::unordered_map`, Java `HashMap`, Rust `HashMap`, Python `dict` (unordered use) | `$hash_table[K, V]` |
| Python `dict` / Java `LinkedHashMap` / Rust `indexmap::IndexMap` | `$dict[K, V]` |
| C++ `std::unordered_set` / `std::bitset` / `std::vector<bool>`, Java `HashSet`/`BitSet`, Python `set`, Rust `HashSet`/`bitvec` | `$set[T]` (bitset form automatic for dense integers) |
| C++ `std::queue`+mutex, Java `ArrayBlockingQueue`/`ConcurrentLinkedQueue`, Python `queue.Queue`, Rust `crossbeam::ArrayQueue` | `$queue[T]` (+ `enqueue_async`/`dequeue_async`) |
| C++ `std::deque`, Java `ArrayDeque`, Python `collections.deque`, Rust `VecDeque` | `$std::collections::Deque[T]` ([std-data-structures-library.md](../std/core/std-data-structures-library.md)) |
| C++ `std::map`/`std::set`, Java `TreeMap`/`TreeSet`, Rust `BTreeMap`/`BTreeSet`, Python `sortedcontainers` | `$btree_map[K, V]` / `BTreeSet[T]` |
| C++ `std::priority_queue`, Java `PriorityQueue`, Python `heapq`, Rust `BinaryHeap` | `$heap[T]` |
| Python `collections.Counter`, `defaultdict` | `$hash_table[K, uint64]` + `entry().or_insert` / `or_default` |
| Java `Collections.unmodifiableList`, `List.of`, Python `frozenset`/`tuple`, Rust `Arc<[T]>` | `$frozen $list[T]`, `$frozen_set[T]` |
| C++ `std::sort`/`std::stable_sort`/`std::nth_element`/`std::binary_search`, Rust `sort`/`select_nth_unstable`, Python `sorted`/`bisect` | `sort`, `sort_unstable`, `select_nth_unstable`, `binary_search`, `partition_point` on `$list` |
| C++ `<algorithm>` `std::accumulate`/`std::transform`, Rust iterator adaptors, Python `itertools`/`functools.reduce`, Java Streams | `$iter[T]` adaptors (Section 12) |

---

# 10. KEY-CONSTRAINT & COMPARISON TRAITS (`GAP-CONV-01`)

Associative and ordered collections enforce compile-time key and element constraints via standard traits in `$std::core`:

| Trait | Required Methods / Supertraits | Invariant | Primary Consumers |
| :--- | :--- | :--- | :--- |
| **`$trait: PartialEq`** | `eq(other: &Self) -> bool`, default `ne(other: &Self) -> bool` | Symmetry and transitivity (reflexivity not required; e.g., `float32`/`float64` `NaN != NaN`) | `==`, `!=` operators |
| **`$trait: Eq`** | Supertrait: `PartialEq` (marker trait) | Total equivalence: `a == a` MUST hold for all `a` | `$hash_table`, `$dict`, `$set`, `Ord` |
| **`$trait: PartialOrd`** | Supertrait: `PartialEq`; `partial_cmp(other: &Self) -> Option[Ordering]` | Partial order (`Less \| Equal \| Greater \| None`) | `<`, `<=`, `>`, `>=` operators |
| **`$trait: Ord`** | Supertraits: `Eq + PartialOrd`; `cmp(other: &Self) -> Ordering` | Total strict weak ordering; `cmp` MUST agree with `Eq` | `$btree_map`, `BTreeSet`, `$heap`, `sort()` |
| **`$trait: Hash`** | `hash[H: Hasher](state: &mut H) -> void` | Hash-Eq contract: `a == b` MUST imply `a.hash(s) == b.hash(s)` | `$hash_table[K, V]`, `$dict[K, V]`, `$set[T]` |
| **`$trait: Borrow[Q]`** | `borrow() -> &Q` | `Eq`/`Hash`/`Ord` of `Q` MUST agree with the owner's | borrowed-key lookup (`String` key, `&str` query) |
| **`$trait: Hasher`** | `write(bytes: &[uint8])` (mutating: absorbs bytes into the hasher state through `$cslf`), `finish() -> uint64` (read-only), provided `write_u32`, `write_u64`, ... | `finish` is deterministic for identical write sequences | `$hash_table[K, V, H]`, `with_hasher` |

1. **Collection Trait Bounds**:
   - `$hash_table[K, V]`, `$dict[K, V]`, and `$set[T]` require `K: Eq + Hash` (and `T: Eq + Hash`). Passing a key type that does not implement both `Eq` and `Hash` is rejected at compile time with an `E1000`-range trait-bound error.
   - `$btree_map[K, V]` (`$std::collections::BTreeMap`), `BTreeSet[T]`, and `$heap[T]` (`$std::collections::BinaryHeap`) require `K: Ord` / `T: Ord`.
2. **`$derive(...)` Protocol**:
   - `$@derive(PartialEq, Eq, PartialOrd, Ord, Hash)` (shorthand `$derive(Eq, Hash, Ord)` when supertraits are implied) synthesizes structural field-by-field implementations at `$comptime` in declaration order.
   - Attempting to `$derive(Eq)` or `$derive(Ord)` on a `$struct` containing `float32` or `float64` fields without an `OrderedFloat` wrapper fails at compile time (`E1000`-range) because IEEE-754 `NaN` violates reflexivity.
3. **Key mutation rule**: a key whose `Eq`/`Hash`/`Ord` result changes while stored (interior mutability through `$cell`/`$atomic`) is a logic error: lookups may miss and iteration may yield it twice, but memory safety is preserved (no UB).

```vetra
$import: $std::core::{Eq, PartialEq, Ord, PartialOrd, Hash, Hasher};

$@derive(PartialEq, Eq, PartialOrd, Ord, Hash)
$struct: EndpointKey {
    $field: host_id: uint64;
    $field: port: uint16;
}

# Manual Hash implementation when custom normalization is needed
$struct: CaseInsensitiveTag {
    $field: raw: str;
}

$impl: PartialEq for CaseInsensitiveTag {
    $fn: "eq"(other: &CaseInsensitiveTag) -> bool {
        $ret $cslf.raw.to_lower() == other.raw.to_lower();
    }
}
$impl: Eq for CaseInsensitiveTag {}

$impl: Hash for CaseInsensitiveTag {
    $fn: "hash"[H: Hasher](state: &mut H) -> void {
        $cslf.raw.to_lower().hash(state);
    }
}

$var: $hash_table[EndpointKey, str] routes <- $hash_table::new();
routes.insert(EndpointKey { host_id: 42u, port: 8443u16 }, "edge-01");
```

---

# 11. ORDERED MAPS, HEAPS & FROZEN COLLECTIONS (`GAP-CONV-02`)

## 11.1 Ordered B-Tree Map & Set (`$btree_map`, `$std::collections::BTreeMap`, `BTreeSet`)
   - `$btree_map[K, V]` (canonical alias for `$std::collections::BTreeMap[K, V]`) and `$std::collections::BTreeSet[T]` maintain keys in ascending total order (`K: Ord`, `T: Ord`).
   - Operations `get`, `insert`, `remove`, and `contains` run in $O(\log N)$ time; `range(lo..hi)` yields sorted slices in $O(\log N + k)$ using cache-aligned B-tree nodes ($B = 6$ or $12$).
   - Extra API: `first_key_value()`, `last_key_value()`, `pop_first()`, `pop_last()`, `range(r)`, `range_mut(r)`, `split_off(&k) -> $btree_map[K, V]`, `append(&mut other)`, `entry(k)`, `retain(pred)`, `iter()` (ascending), `iter().rev()` (descending), `lower_bound(&k)`, `upper_bound(&k)` cursors. Iteration while mutating is rejected by the borrow checker.
   - Complexity of `append`/bulk-load from a sorted `$iter` is `O(N)` (bottom-up build, nodes ~100% full).

## 11.2 Binary Heap / Priority Queue (`$heap`, `$std::collections::BinaryHeap`)
   - `$heap[T]` (canonical alias for `$std::collections::BinaryHeap[T]`) implements an array-backed max-heap requiring `T: Ord`.
   - `peek() -> Option[&T]` is $O(1)$; `push(v: T)` and `pop() -> Option[T]` are $O(\log N)$; `from_list(xs: $list[T])` constructs the heap in-place in $O(N)$ Floyd's heapify time.
   - Extra API: `peek_mut() -> Option[PeekMut[T]]` (re-sifts on drop), `into_sorted_list() -> $list[T]` (`O(N log N)`, ascending), `into_list()`, `append(&mut other)` (picks rebuild vs. push-each by size ratio), `drain()`, `retain(pred)`, `len()`, `capacity()`, `reserve(n)`. A min-heap is `$heap[Reverse[T]]`. A heap with a custom key is `$heap[($tuple[Key, T])]` or a newtype with a hand-written `Ord`.
   - Not stable: equal elements pop in unspecified order; add a monotonically increasing sequence number to the key for FIFO tie-breaking.

## 11.3 Immutable / Frozen Qualifier (`$frozen`, `$frozen_set`)
   - `$frozen` is a collection type/value modifier (`$frozen $list[T]`, `$frozen $dict[K, V]`, `$frozen $set[T]`, `$frozen $btree_map[K, V]`) that produces a deeply immutable, thread-safe (`Send + Sync`) collection.
   - `$frozen_set[T]` is the canonical shorthand for `$frozen $set[T]`. Unlike mutable `$set[T]`, `$frozen_set[T]` implements `Eq + Hash` (when `T: Eq + Hash`) and may be used directly as a key in `$hash_table` or `$dict`.
   - Static `$frozen` literals are placed in `$rodata`; runtime-frozen collections (`col.freeze()`) seal their `$vmem` backing slab read-only and reject any mutating operation, i.e. mutating access through `$cslf` (`push`, `insert`, `remove`, `clear`) at compile time with an `E2000`-range immutability diagnostic.
   - `freeze()` is a one-way `$vmem` protection change on the slab (page-table permission commit: one `SYNC-GATE`, TLB/page-table commit, bounded by `O(pages)`); `freeze_async() -> $handle[$frozen $list[T]]` is the form to use for slabs larger than `2 MiB` so the shootdown IPIs are batched off the caller. The frozen hash is computed lazily once and cached in the header (`u64`), making `$frozen_set` keys `O(1)` to hash after the first use.
   - **Edge Cases**:
     - Attempting to instantiate `$btree_map` or `$heap` with `float32`/`float64` keys directly fails the `Ord` bound (`E1000`-range); wrap with `OrderedFloat[f64]`.
     - Calling `freeze()` on a collection with active `&mut` borrows fails `$borrow_checker` (`E0382` / `E2000`-range).

```vetra
$import: $std::collections::{BTreeMap, BinaryHeap};

# Ordered B-tree map and binary max-heap
$var: $btree_map[str, uint32] scores <- $btree_map::new();
scores.insert("alpha", 10u);
scores.insert("beta", 25u);
$var: Option[&uint32] top <- scores.get(&"beta");

$var: $heap[uint32] pq <- $heap::from_list([4u, 1u, 9u, 2u]);
$var: Option[uint32] max_item <- pq.pop();        # Some(9u)

# Frozen immutable collections & $frozen_set as a map key
$var: $frozen_set[str] perm_read <- $frozen_set::of(["read", "list"]);
$var: $frozen $dict[str, uint16] ports <- $frozen { "http": 80u16, "https": 443u16 };
$var: $hash_table[$frozen_set[str], str] role_map <- $hash_table::new();
role_map.insert(perm_read, "viewer");
```

### 11.4 Worked example: top-k and range scan

```vetra
$fn:"top_k"(&[uint32] xs, uint64 k) -> $list[uint32] {
    # Min-heap of size k via Reverse: pop the smallest when over capacity
    $var: $heap[Reverse[uint32]] h <- $heap::with_capacity(k + 1);
    for (x in xs) {
        h.push(Reverse(x));
        if (h.len() > k) { h.pop(); }
    }
    $var: $list[uint32] out <- $list::with_capacity(k);
    for (Reverse(x) in h.into_sorted_list()) { out.push(x); }
    $ret out;                          # ascending order of the k largest values
}

$fn:"latency_between"(&$btree_map[uint64, float64] series, uint64 t0, uint64 t1) -> float64 {
    $var: float64 sum <- 0.0;
    for (($tuple[&uint64, &float64]) (_, v) in series.range(t0..t1)) { sum += *v; }
    $ret sum;
}
```

---

# 12. ITERATION, VIEWS, SLICING & ADAPTORS

- **Iterator trait**: `$trait: Iterator[T] { next() -> Option[T]; size_hint() -> ($tuple[uint64, Option[uint64]]) }` (`next` is a mutating method: it advances the iterator through `$cslf`; `size_hint` is read-only). `$iter[T]` is the opaque generator/iterator type produced by `$yld` generators and by every adaptor. `for (x in c)` desugars to `into_iter()` (by value), `iter()` (`for (x in &c)`), `iter_mut()` (`for (x in &mut c)`).
- **Adaptors** (lazy, zero-allocation, fused at `$comptime` when the chain is statically known): `map(f)`, `filter(p)`, `filter_map(f)`, `flat_map(f)`, `flatten()`, `enumerate()`, `zip(other)`, `chain(other)`, `take(n)`, `skip(n)`, `take_while(p)`, `skip_while(p)`, `step_by(n)`, `peekable()`, `rev()` (double-ended only), `cloned()`, `copied()`, `inspect(f)`, `scan(init, f)`, `windows`/`chunks` (slice views), `cycle()`, `fuse()`.
- **Consumers** (eager): `collect[C]()` (into `$list`, `$hash_table`, `$dict`, `$set`, `$btree_map`, `str`, `Result[C, E]`, `Option[C]`), `fold(init, f)`, `reduce(f)`, `sum()`, `product()`, `count()`, `min()`, `max()`, `min_by_key(f)`, `max_by(cmp)`, `all(p)`, `any(p)`, `find(p)`, `position(p)`, `last()`, `nth(n)`, `for_each(f)`, `partition(p) -> ($tuple[C, C])`, `unzip()`.
- **Views**: slices `&[T]` / `&mut [T]` are `{ ptr, len }` fat borrows of any contiguous collection; `xs[a..b]`, `xs[a..=b]`, `xs[..b]`, `xs[a..]`, `xs[..]`, and strided `xs[a..b:s]` (for `$vec`). Slicing is `O(1)`, bounds-checked (`panic` / `get_range`).
- **Invalidation rules** (borrow-checked, `E2000`-range): `push`, `insert`, `remove`, `extend`, `reserve`, `shrink_to_fit`, `clear`, `sort*`, `retain`, `drain`, `dedup`, `swap_remove` invalidate every outstanding borrow of the list or its elements; `get_mut` of one element excludes all others; `split_at_mut`/`chunks_mut` give disjoint exclusive views.
- **Parallel iteration**: `par_iter()`, `par_iter_mut()`, `par_chunks(n)` split on `$tc` worker boundaries and return `$handle[...]` consumers (`par_sum`, `par_collect`, `par_for_each`); reductions require an associative closure and declare `$deterministic` ordering when the config flag is set. Exec class: ASYNC.

```vetra
$fn:"error_rate"(&$list[Event] events) -> float64 {
    $var: ($tuple[uint64, uint64]) (bad, total) <- events
        .iter()
        .filter($lambda(e): e.ts > 0u)
        .fold((0u, 0u), $lambda(acc, e): (acc.0 + (if (e.is_error) { 1u } else { 0u }), acc.1 + 1u));
    $ret bad as float64 / total as float64;
}

$var: $dict[str, $list[uint32]] by_user <- $dict::new();
for (e in events.iter()) { by_user.entry(e.user.clone()).or_default().push(e.id); }
```

---

# 13. ALLOCATION, GROWTH, TIER PLACEMENT & FAILURE MODES

- **Allocator parameter**: every growable collection takes an optional allocator type argument (`$list[T, A]`, default `A = $vmem_default`), where `A` implements `$trait: Allocator { alloc(layout) -> Result[ptr, AllocError]; dealloc(ptr, layout); grow(...); shrink(...) }` (see [`containers-and-constants.md`](containers-and-constants.md) allocators). `$list::new_in(alloc)` / `with_capacity_in(n, alloc)`.
- **Tier hints**: `xs.place($tier3_cxl)` records a placement hint; `xs.place_async($tier5_storage) -> $handle[Result[$void, CollectionError]]` migrates the slab (ASYNC; logical addresses stay invariant, readers are redirected through `__addr_trans_table__`). Aliases such as `$tier1_hbm`, `$tier2_ram`, `$tier1_gpucache` are accepted and resolve to their canonical tier (alias table in `containers-and-constants.md`); the deprecated `$tier3_gpuram`/`$tier3_nvme` spellings emit `W_DEPRECATED_TIER_ALIAS`.
- **Failure modes**: (1) capacity overflow (`n * size_of[T]` exceeds `isize::MAX`) -> `ERR_COLL_CAPACITY_OVERFLOW`; (2) allocator failure -> `ERR_COLL_ALLOC` (infallible APIs `$panic`, `try_*` return the error); (3) `$vmem` exhaustion with `$stackpointer`-managed anti-OOM spill -> allocation succeeds on a lower tier instead of failing, as the engine contract states; (4) ECC uncorrectable error in a slab page -> page retired by the engine, access traps with the VMEM diagnostics (`E8312` family, see error registry Section 8.6), never silently corrupting a collection.
- **Zeroization**: collections of secret material (`$list[uint8]` in a secure region, keys in `$hash_table`) use `$tier1_secure_sram`-class (alias of `$tier1_vram` secure region) with zero-on-drop; `clear()`/`drop` of such a slab is a `constant-time zeroization` `SYNC-GATE` (one of the permitted minimal gates).
- **Memory accounting**: `mem_usage() -> MemUsage { len_bytes, cap_bytes, overhead_bytes, tier }` exists on every collection for `vetra bench --mem`.

```vetra
$async $fn:"build_big_index"(&[Row] rows) -> Result[$hash_table[uint64, uint32], CollectionError] {
    $var: $hash_table[uint64, uint32] idx <- $hash_table::new();
    $try: idx.reserve_async(rows.len()).await?;     # ASYNC: slab may sit on $tier3_cxl
    idx.place_async($tier3_cxl).await?;
    for ((i, r) in rows.iter().enumerate()) { idx.insert(r.key, i as uint32); }
    $ret Ok(idx);
}
```

---

# 14. ERRORS & DIAGNOSTICS (`CollectionError`)

Collection runtime failures that are recoverable are reported through `CollectionError`; programming errors (index out of bounds, `RefCell`-style double mutable access, missing key via `d[k]`) are `$panic`s (see [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)). Compile-time diagnostics reuse the registered type-system/borrow-checker bands (`E1000`-range trait bounds and arity, `E2000`-range borrow invalidation / immutability, `E0401` constant index bounds, `E0382` use-after-move).

> **PENDING CONVENTION (R2-A5-01)**: `CollectionError` has no allocated band in the registry (Section 8.12 of the error document lists none for conventions/collections). The band below is the next free core-std block and must be confirmed by the registrar before it is final.

```vetra
@error_band("E13260..E13279")
$enum: CollectionError : u16 {
    ERR_COLL_ALLOC              = 13260,
    ERR_COLL_CAPACITY_OVERFLOW  = 13261,
    ERR_COLL_FULL               = 13262,
    ERR_COLL_CLOSED             = 13263,
    ERR_COLL_KEY_MISSING        = 13264,
    ERR_COLL_TIER_PIN           = 13265,
    ERR_COLL_FROZEN             = 13266,
    ERR_COLL_NOT_SORTED         = 13267
}
```

| Variant | Raised by | Meaning |
| :--- | :--- | :--- |
| `ERR_COLL_ALLOC` | `try_*`, `reserve_async`, `place_async` | allocator/`$vmem` returned no slab |
| `ERR_COLL_CAPACITY_OVERFLOW` | `try_with_capacity`, `try_reserve` | `n * size_of[T]` overflows `isize::MAX` |
| `ERR_COLL_FULL` | fixed-capacity `$deque[..., fixed]`, `try_enqueue_owned` | no slot available |
| `ERR_COLL_CLOSED` | `*_async` on a closed `$queue`/`$chan_ring` | channel closed |
| `ERR_COLL_KEY_MISSING` | `try_index(&k)` | key absent |
| `ERR_COLL_TIER_PIN` | `$pin_cache` placement | pin budget exceeded |
| `ERR_COLL_FROZEN` | dynamic (`$any`/FFI) mutation attempt of a frozen slab | write to read-only slab caught at runtime |
| `ERR_COLL_NOT_SORTED` | `binary_search_checked` | debug-build detection of unsorted input |

---

# 15. CROSS-LANGUAGE COLLECTION COMPARISON & MIGRATION

| Collection Concept | Vetra | C | C++ (STL) | Python | Rust (`std`) | Java (`java.util`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Dynamic array | `$list[T]` | `malloc`/`realloc` array | `std::vector<T>` | `list` | `Vec<T>` | `ArrayList<T>` |
| Fixed heterogeneous tuple | `$tuple[Ts...]` | `struct` | `std::tuple<Ts...>` | `tuple` | `(A, B, ...)` | `record` / `Pair` |
| Doubly-linked list | `$linked_list[T]` (chunked) | manual `struct node*` | `std::list<T>` | `collections.deque` (block-linked) | `LinkedList<T>` | `LinkedList<T>` |
| Hash map | `$hash_table[K, V]` / `$dict[K, V]` | manual | `std::unordered_map` | `dict` | `HashMap<K, V>` | `HashMap<K, V>` |
| Hash set | `$set[T]` | manual | `std::unordered_set` | `set` | `HashSet<T>` | `HashSet<T>` |
| Concurrent lock-free queue | `$queue[T]` / `$chan_ring[T]` | atomics + ring | `std::atomic` ring (manual) | `queue.Queue` (locked) | `crossbeam::ArrayQueue` | `ConcurrentLinkedQueue` |
| Ordered map / B-tree | `$btree_map[K, V]` / `$std::collections::BTreeMap` | manual | `std::map` (RB-tree) | `bisect` / `sortedcontainers` | `BTreeMap<K, V>` | `TreeMap<K, V>` |
| Priority queue / heap | `$heap[T]` / `$std::collections::BinaryHeap` | manual | `std::priority_queue` | `heapq` | `BinaryHeap<T>` | `PriorityQueue<T>` |
| Immutable / frozen collection | `$frozen $list[T]`, `$frozen $dict[K, V]`, `$frozen_set[T]` | `const` array | `const` container | `frozenset`, `MappingProxyType` | immutable binding / `Arc<[T]>` | `List.of`, `Set.of`, `Map.of` |
| Work-stealing deque | `$deque[work_steal, T]` | none | none (TBB `concurrent_*`) | none | `crossbeam::deque` | `ForkJoinPool` work queue |
| Insertion-ordered map | `$dict[K, V]` | none | none | `dict` | `indexmap::IndexMap` | `LinkedHashMap` |
| Bitset | `$set[uintN]` (dense form) | manual | `std::bitset` / `vector<bool>` | `int`/`bitarray` | `bitvec`/`fixedbitset` | `BitSet` |
| Inline small vector | `$std::collections::SmallVec` | `alloca`/VLA | `boost::small_vector` | none | `smallvec::SmallVec` | none |

**Not provided (by design)**: Java `Vector`/`Hashtable`/`Stack` (legacy synchronized classes: use `$list` + channels), `WeakHashMap` (no GC; use `$weak` references), Python `OrderedDict.move_to_end` (use `$dict::shift_remove` + `insert`), C++ `std::multimap` (use `$btree_map[K, $list[V]]`), `java.util.concurrent.ConcurrentHashMap` (a sharded `$hash_table` is provided by `$std::collections::concurrent`, see [`std-data-structures-library.md`](../std/core/std-data-structures-library.md)), Python GIL-protected atomicity guarantees (not applicable: Hyper-Async has no GIL).

---

# 16. EDGE CASES, ITERATION & OWNERSHIP RULES
1. **Iterator Invalidation**: Mutating a `$list`, `$hash_table`, `$dict`, or `$set` while holding an active immutable or mutable borrow (`&T` / `&mut T`) from iteration is rejected at compile time by `$borrow_checker` (`E0382` / `E2000`-range).
2. **Capacity Growth & Rehash**: `$list` grows geometrically (typically $2\times$); `$hash_table` rehashes at load factor $\ge 0.875$ (SwissTable/Robin-Hood 16-slot group threshold), invalidating existing element references.
3. **Zero-Capacity `$queue` / `$chan_ring`**: Constructing `$queue:new(capacity <- 0)` or non-power-of-two capacity when hardware ring mode is requested fails with a runtime/compile diagnostic (`E1000`–`E3000` range); power-of-two capacities enable bitmask wraparound (`idx & (cap - 1)`). Outside hardware ring mode a non-power-of-two request is rounded up (Section 2.2).
4. **Floating-Point Keys**: `NaN` keys violate reflexivity (`NaN != NaN`); inserting `NaN` into `$hash_table`/`$set` is either rejected or canonicalized per `$std::collections` total-order wrapper.
5. **Memory Ownership (`$vmem`)**: Collections tagged `$own` are freed deterministically on scope exit via `$drop` (including phase-2 unwind). `$vmem` tier hints route cold/large `$list` or `$hash_table` backing buffers to `$tier2_dram` or `$tier3_cxl` transparently.
6. **Determinism**: iteration order is deterministic for `$list`, `$tuple`, `$linked_list`, `$queue` (FIFO), `$dict` (insertion), `$btree_map`/`BTreeSet` (key order), `$heap::into_sorted_list`; it is explicitly NOT deterministic for `$hash_table` and `$set` (hash-seeded). Under `vetra test --deterministic` the per-table hash seed is fixed so tests are reproducible, but production code must not depend on it.
7. **Zero-sized elements**: `$list[$void]` / `$set[()]` hold `len` as a counter and never allocate; iterating yields `len` unit values.
8. **Self-referential operations**: `xs.extend_from_slice(&xs)` is rejected by the borrow checker (shared borrow while mutably borrowed); use `xs.extend_from_within(r)`.
9. **Overflow of `len`**: `push` past `isize::MAX` elements panics before wrapping; `len` is `uint64` but the usable limit is `isize::MAX / size_of[T]`.
10. **Drop order**: `$list`/`$linked_list`/`$queue` drop elements front-to-back; `$tuple` back-to-front; `$hash_table`/`$set` in unspecified order; a panic in an element's `$drop` during collection drop continues dropping the remaining elements, then re-raises (abort if a second panic occurs).
11. **Moved-from state**: a moved `$list` is inaccessible (`E0382`); `mem::take(&mut xs)` leaves an empty list.

---

# 17. PLATFORM, PERFORMANCE & TESTING GUIDANCE
- **SIMD Probing**: `$hash_table` uses 16-byte control groups via AVX2 (`_mm_cmpeq_epi8` / `vpcmpeqb`) on `x86_64` and NEON (`vceqq_u8`) on `aarch64`, falling back to SWAR 64-bit bit-parallel probing on `riscv64`. SVE2 `match` is used for 32/64-byte groups when the vector length is `>= 256` bits.
- **Cache-Line Padding**: `$padded_array[T, align: 64]` uses 64B alignment on x86-64; on Apple Silicon (`aarch64` M-series) where L1/L2 spatial prefetchers operate on 128B lines, use `align: 128` for contended per-worker counters.
- **Prefetch**: `$list` iteration over `> 4 KiB` issues software prefetch `+8` lines ahead on `$tier3_cxl`/`$tier4_zram`; `$hash_table` batched lookups (`get_many(&[K]) -> $list[Option[&V]]`) interleave `N` probes to hide miss latency (`N = 8`).
- **Huge pages**: slabs `>= 2 MiB` are 2 MiB-page aligned in `$tier2_dram` (fewer TLB entries); the TLB/page-table commit remains the engine's `SYNC-GATE`.
- **Testing & Benchmarking**:
  - Test empty, 1-element, power-of-two boundary (`15`, `16`, `17`), and rehash-triggering sizes for `$list`, `$hash_table`, and `$queue`.
  - Run `vetra test --vmem-ecc-inject` and `vetra bench --big-o` to verify $O(1)$ lookup scaling and zero memory leaks on `$drop`.

```vetra
$test: "hash_table_rehash_preserves_all_entries" {
    $var: $hash_table[uint64, uint64] t <- $hash_table::new();
    for (i in 0..100000) { t.insert(i as uint64, i as uint64 * 3u64); }
    assert_eq(t.len(), 100000u64);
    for (i in 0..100000) { assert_eq(t.get(&i), Some(&(i * 3u64))); }
    for (i in (0..100000).step_by(2)) { assert_eq(t.remove(&i), Some(i * 3u64)); }
    assert_eq(t.len(), 50000u64);
}

$routine:"producer"(&$queue[uint64] q, uint64 p) -> uint64 {
    $var: uint64 s <- 0u64;
    for (i in 0..10000) { while (!q.try_enqueue(p * 10000u64 + i as uint64)) { $yield; } s += 1u64; }
    $ret s;
}

$test: "queue_mpmc_no_loss_no_dup" {
    $var: $queue[uint64] q <- $queue::new(1024u64);
    $var: $list[$handle[uint64]] producers <- $list::new();
    for (p in 0..4) {
        producers.push(~> $routine:"producer"(&q, p));
    }
    $var: uint64 got <- 0u64; $var: uint64 v <- 0u64;
    while (got < 40000u64) { if (q.try_dequeue(&mut v)) { got += 1u64; } else { $yield; } }
    assert_eq(got, 40000u64);
}

$bench: "list_push_1m_u64"(iterations: 100, warmup: 5) {
    $var: $list[uint64] xs <- $list::new();
    for (i in 0..1000000) { xs.push(i); }
    black_box(&xs);
}

$bench: "hash_table_get_hit_1m"(iterations: 50, warmup: 5) {
    $var: $hash_table[uint64, uint64] t <- $hash_table::with_capacity(1000000u64);
    for (i in 0..1000000) { t.insert(i, i); }
    $var: uint64 acc <- 0u64;
    for (i in 0..1000000) { acc += *t.get(&i).unwrap(); }
    black_box(acc);
}
```

---

# 18. CROSS-LINKS
- Exhaustive container & constant catalog: [`containers-and-constants.md`](containers-and-constants.md)
- Algebraic containers (`$vec`, `$mat`, `$tensor`, `$poly`): [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)
- Standard collections library: [`std-data-structures-library.md`](../std/core/std-data-structures-library.md)
- Error & borrow-checker diagnostics: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
- State machine rules (`$state_*` structs, `E4001`): [`state-machines.md`](state-machines.md)
- Struct/class/function declarations (`Arr[T:N]`, `$queue`/`$ht` declaration forms): [`struct,classes-and-functions.md`](struct,classes-and-functions.md)
- Tensor engine (operator dispatch, `ASYNC` kernels): [`tensor-engine.md`](../engines/tensor-engine.md)

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype layout.** `$cmplx`, `$byte`, `$frac`, `$decimal`, `$str` and `$stack` are specified by [`complex-dtype-and-operations.md`](complex-dtype-and-operations.md), [`byte-dtype-and-operations.md`](byte-dtype-and-operations.md), [`fraction-and-decimal-dtypes-and-operations.md`](fraction-and-decimal-dtypes-and-operations.md), [`string-dtype-and-operations.md`](string-dtype-and-operations.md) and [`stack-container-and-operations.md`](stack-container-and-operations.md); summary of layout and dynamic allocation rules (empty never allocates, geometric growth, owned vs borrowed, `$vmem` elastic and SoA storage) in `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9. Where this file omits or differs, those files win until the owner decides.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.
