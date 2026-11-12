# END-TO-END COLLECTIONS, ASSOCIATIVE MAPS & DATA STRUCTURES SPECIFICATION

- **NOTE**: This specification defines the complete syntax, memory allocation, API interfaces, and performance characteristics of high-level dynamic collections in Vetra: dynamic arrays (`$list`), heterogeneous tuples (`$tuple`), linked lists (`$linked_list`), concurrent queues (`$queue`), Robin Hood hash tables (`$hash_table`), associative dictionaries (`$dict`), and unique sets (`$set`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: For the unified, exhaustive catalog of **every** container construct (hardware registers/buffers, built-in collections, `$std::collections`, concurrency/pipeline primitives, allocators, smart pointers) and **all** constants (including `bool`/`$bool`), see `containers-and-constants.md`. For dedicated **graph & tree containers, algorithms, and store formats** (`Graph`, `DiGraph`, `DAG`, `StaticCsrGraph`, `AVL`/`RB`/`Treap`/`B+`/`LinkCutTree`/`SuffixTree`/`MerkleTree`, `.vgr`/`GraphML`/`DOT`/`Newick`), see [`std-graph-tree-library.md`](../std/graphs/std-graph-tree-library.md), [`std-trees-containers-library.md`](../std/graphs/std-trees-containers-library.md), and [`std-graphs-algorithms-library.md`](../std/graphs/std-graphs-algorithms-library.md).

---

# 1. DYNAMIC ARRAYS & SEQUENCES ($list, $tuple)

## 1. Dynamic Resizable Arrays ($list)
- `$list`: A contiguous, dynamic array allocated in Unified Virtual Memory (`$vmem`). It supports amortized $O(1)$ append operations, random indexing, and automatic capacity expansion.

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

## 2. Heterogeneous Immutable Tuples ($tuple)
- `$tuple`: A fixed-size, heterogeneous collection of values with compile-time verified types. It provides constant-time $O(1)$ unrolled indexing without dynamic heap overhead:

```vetra
# Heterogeneous tuple declaration
$tuple[int32, str, float64] telemetry_point = (101, "TEMP_HIGH", 98.6);

# Destructuring assignment
(int32 id, str status, float64 val) = telemetry_point;

# Direct index access
str label = telemetry_point.1;       # accesses 2nd element ("TEMP_HIGH")
```

---

# 2. NODE-BASED COLLECTIONS & CONCURRENT BUFFERS ($linked_list, $queue)

## 1. Chunked Cache-Conscious Linked Lists ($linked_list)
- `$linked_list`: A sequence of dynamic data nodes connected via verified `$vmem` pointers.
- To eliminate standard linked list pointer-chasing cache penalties, Vetra implements **Unrolled Chunked Nodes**, storing a cache line (64 bytes) of elements per node before linking to the next node:

```vetra
$own $linked_list[float32] audit_trail = $linked_list:new();

audit_trail.push_back(1.05);
audit_trail.push_front(0.95);

# Splitting and splicing in O(1) time
$linked_list[float32] tail_segment = audit_trail.split_at(100);
```

## 2. Lock-Free Concurrent Queues ($queue)
- `$queue`: A First-In-First-Out (FIFO) concurrent queue optimized for high-throughput pipeline communication between worker threads and handles:
- Operates via atomic compare-and-swap (`CAS` / `lock cmpxchg` / `ldaxr`/`stlxr`) ring-buffer pointers with zero lock contention.

```vetra
$own $queue[Packet] ingress_queue = $queue:new(capacity <- 4096);

# Enqueue operation from producer thread
bool pushed = ingress_queue.try_enqueue(new_packet);

# Dequeue operation in consumer handle
if (ingress_queue.try_dequeue(out_packet)){
    process_packet(out_packet);
}
```

---

# 3. ASSOCIATIVE COLLECTIONS & SETS ($hash_table, $dict, $set)

## 1. High-Performance Robin Hood Hash Tables ($hash_table)
- `$hash_table`: An open-addressed hash map utilizing Robin Hood displacement hashing and SIMD-accelerated metadata probing (Control Byte Groups):
  - 1-byte metadata tags per bucket checked in 16-element parallel chunks via AVX2 / ARM NEON.
  - Zero pointer overhead; entries reside contiguously in `$vmem` memory arenas.

```vetra
$own $hash_table[uint32, SensorMetric] metrics_table = $hash_table:new();

# Inserting key-value pairs
metrics_table.insert(0x10A4, current_metric);

# Querying with O(1) average lookup
if (metrics_table.contains(0x10A4)){
    SensorMetric m = metrics_table.get(0x10A4);
}
```

## 2. Associative Dictionaries ($dict)
- `$dict`: An ergonomic associative dictionary mapping keys of any hashable type to values:

```vetra
$own $dict[str, float64] calibration_offsets = {
    "temperature": 0.04,
    "pressure": -1.25,
    "voltage": 0.00
};

# Reading with fallback default
float64 offset = calibration_offsets.get_or_default("humidity", 0.0);
```

## 3. Mathematical Sets & Bitsets ($set)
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

$struct: $state_reashing_robin_hood {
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

    $transition: ($from <- &$state_saturated, $to <- &$state_reashing_robin_hood, $guard <- (grow_needed == true)){
        $current_state <- &$state_reashing_robin_hood;
    }

    $transition: ($from <- &$state_buffering, $to <- &$state_work_stealing_active, $guard <- (thief_arrived == true)){
        $current_state <- &$state_work_stealing_active;
    }

    $transition: ($from <- &$state_work_stealing_active, $to <- &$state_compacted_drained, $guard <- (queue_count == 0)){
        $current_state <- &$state_compacted_drained;
    }
}
```

---

# 6. CONCURRENT WORKER DEQUES, CHANNEL RINGS & CACHE-PADDED ARRAYS

High-throughput `$routine`, `$micro_routine`, and `$nano_routine` scheduling requires wait-free and lock-free collections engineered to eliminate cross-core cache-line bouncing (false sharing) across hyperthreads.

## 1. Chase-Lev Work-Stealing Deque (`$deque[work_steal]`)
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

## 2. Wait-Free MPMC Channel Rings (`$chan_ring`) & Cache-Line Padded Worker Arrays
- **`$chan_ring[T]`**: Sequence-stamped Vyukov bounded ring buffer using separate cache-line padded `head` and `tail` counters, guaranteeing lock-free safe delivery for `$chan<T>` multi-producer/multi-consumer workloads.
- **`$padded_array[T, align: 64]`**: Automatically aligns every element to a 64-byte hardware cache line boundary (`@align(64)`), preventing SMT sibling false sharing when tracking per-worker metrics or active `$nano_routine` states.

| Concurrent Collection | Algorithm | Contention Model | Time Complexity | False-Sharing Mitigation |
| :--- | :--- | :--- | :---: | :--- |
| **`$deque[work_steal]`** | Dynamic Circular Chase-Lev | 1 Owner (LIFO) / N Thieves (FIFO) | `O(1)` lock-free | Separate 64B cache lines for `top` & `bottom` indices |
| **`$chan_ring<T>`** | Sequence-Numbered MPMC Ring | N Producers / M Consumers | `O(1)` wait-free | Per-slot 64B sequence tags + padded `enq`/`deq` cursors |
| **`$padded_array[T]`** | Cache-Line Padded Dense Slice | Per-Hyperthread Direct Index | `O(1)` zero-lock | Forced `@align(64)` stride per worker slot |

