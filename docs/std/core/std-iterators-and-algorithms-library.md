# ITERATORS, STL ALGORITHMS, NUMERIC SCANS & EXECUTION POLICIES ($std::iter / $std::algorithms)

- **NOTE**: This specification defines the complete Iterator & Algorithm Standard Library covering `<iterator>` categories/adaptors/sentinels, `<algorithm>` (non-modifying, modifying, partitioning, sorting, binary search, merge, set, heap, min/max, permutations), `<numeric>` (`accumulate`, `reduce`, `inclusive_scan`/`+++`, `exclusive_scan`, `transform_reduce`, `adjacent_difference`/`---`, `iota`, `gcd`/`/*`, `lcm`/`*/`, `midpoint`), and `<execution>` (`seq`, `unseq`, `par`, `par_unseq` mapped natively to `SISE`, `SIME`, `MIME`, `$par_for`, and `$tc`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Complements domain graph/spatial algorithms in [`std-algo-library.md`](std-algo-library.md).

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Execution Tier / Lowering |
| :--- | :--- | :--- | :--- |
| **`$std::iter`** | `<iterator>` | Iterator traits/concepts, `ReverseIterator`, `BackInsertIterator`, `FrontInsertIterator`, `MoveIterator`, `DefaultSentinel`, `advance`, `distance`, `next`, `prev` | Zero-cost inline pointer/index arith |
| **`$std::algorithms::ops`** | `<algorithm>` | 75+ sequence algorithms (search, transform, partition, sort, binary search, merge, set ops, heap ops, permutations) | SIMD + `$routine` parallel split |
| **`$std::algorithms::numeric`** | `<numeric>` | `accumulate`, `reduce`, `transform_reduce`, `inclusive_scan`, `exclusive_scan`, `adjacent_difference`, `inner_product`, `iota`, `gcd`, `lcm`, `midpoint` | `+++` / `---` / `/*` / `*/` & AVX-512 |
| **`$std::algorithms::exec`** | `<execution>` | `SequencedPolicy`, `UnsequencedPolicy`, `ParallelPolicy`, `ParallelUnsequencedPolicy` | `SISE` / `SIME` / `MIME` + `$worker_pool` |

---

# 2. ITERATOR TAXONOMY, CONCEPTS & ADAPTORS (`$std::iter` — `<iterator>`)

## 1. Iterator Concept Hierarchy & Tag Structs
| Category Tag / Concept | Capabilities | Advance Complexity | Typical Backing Containers |
| :--- | :--- | :---: | :--- |
| `InputIteratorTag` | Single-pass dereference read + `++` | $O(1)$ amortized | Stream readers, `istream_iterator` |
| `OutputIteratorTag` | Single-pass write dereference + `++` | $O(1)$ amortized | `BackInsertIterator`, `FrontInsertIterator` |
| `ForwardIteratorTag` | Multi-pass read/write + `++` | $O(1)$ | `ForwardList`, `UnorderedMap`, `UnorderedSet` |
| `BidirectionalIteratorTag` | Forward + `--` reverse traversal | $O(1)$ | `DoublyList`, `OrderedMap`, `OrderedSet` |
| `RandomAccessIteratorTag` | Bidirectional + `+ n`, `- n`, `[i]`, `<` | $O(1)$ | `ChunkedDeque`, `BTreeMap` |
| `ContiguousIteratorTag` | RandomAccess + contiguous physical memory | $O(1)$ | `Vector`, `StaticArray`, `Span`, `Arr`, `String` |

```vetra
$struct: InputIteratorTag        {}
$struct: OutputIteratorTag       {}
$struct: ForwardIteratorTag      {}
$struct: BidirectionalIteratorTag {}
$struct: RandomAccessIteratorTag {}
$struct: ContiguousIteratorTag   {}
$struct: DefaultSentinel         {}

$struct: IteratorTraits[Iter] {
    $type: ValueType;
    $type: DifferenceType;
    $type: Pointer;
    $type: Reference;
    $type: IteratorCategory;
}

$class: "ReverseIterator"[Iter] {
    $field: Iter current;
    $fn:"new"(Iter it) -> ReverseIterator[Iter];
    $fn:"base"() -> Iter;
    $fn:"next"() -> void;
    $fn:"deref"() -> &Iter::ValueType;
}

$class: "BackInsertIterator"[Container] {
    $field: *mut Container ctr_ptr;
    $fn:"assign_push"(Container::ValueType val) -> &mut BackInsertIterator[Container];
}

$class: "FrontInsertIterator"[Container] {
    $field: *mut Container ctr_ptr;
    $fn:"assign_push_front"(Container::ValueType val) -> &mut FrontInsertIterator[Container];
}

$class: "MoveIterator"[Iter] {
    $field: Iter current;
    $fn:"deref_move"() -> Iter::ValueType;
}

# Iterator advancement primitives
$fn:"advance"[Iter](&mut Iter it, i64 n) -> void;
$fn:"distance"[Iter](Iter first, Iter last) -> i64;
$fn:"next"[Iter](Iter it, i64 n <- 1) -> Iter;
$fn:"prev"[Iter](Iter it, i64 n <- 1) -> Iter;
```

---

# 3. EXECUTION POLICIES (`$std::algorithms::exec` — `<execution>`)

Maps `<execution>` tags directly onto the compiler's 4 hardware concurrency architectures (`SISE`, `SIME`, `MIME`) and H-T-W-R scheduler (`$tc`):

```vetra
$enum: ExecutionPolicyKind : uint8 {
    Sequenced           = 0,  # SISE: single-thread strict in-order execution
    Unsequenced         = 1,  # SIME: vectorized across CPU AVX-512 / GPU SIMD lanes
    Parallel            = 2,  # MIME: partitioned across $worker_pool ($routine/$micro_routine)
    ParallelUnsequenced = 3   # MIME + SIME: multi-worker + SIMD vectorization ($par_for + $pico_routine)
}

$struct: SequencedPolicy           { $const: ExecutionPolicyKind kind <- ExecutionPolicyKind::Sequenced; }
$struct: UnsequencedPolicy         { $const: ExecutionPolicyKind kind <- ExecutionPolicyKind::Unsequenced; }
$struct: ParallelPolicy            { $const: ExecutionPolicyKind kind <- ExecutionPolicyKind::Parallel; }
$struct: ParallelUnsequencedPolicy { $const: ExecutionPolicyKind kind <- ExecutionPolicyKind::ParallelUnsequenced; }

$const: SequencedPolicy           seq       <- SequencedPolicy {};
$const: UnsequencedPolicy         unseq     <- UnsequencedPolicy {};
$const: ParallelPolicy            par       <- ParallelPolicy {};
$const: ParallelUnsequencedPolicy par_unseq <- ParallelUnsequencedPolicy {};
```

---

# 4. COMPLETE STL ALGORITHM SUITE (`$std::algorithms::ops` — `<algorithm>`)

Every function below accepts both sequential bounds and optional `ExecutionPolicy` first arguments:

## 1. Non-Modifying Sequence Operations
`for_each`, `for_each_n`, `all_of`, `any_of`, `none_of`, `count`, `count_if`, `find`, `find_if`, `find_if_not`, `find_end`, `find_first_of`, `adjacent_find`, `mismatch`, `equal`, `lexicographical_compare`, `search`, `search_n`.

## 2. Modifying, Copy, Move, Fill & Permutation Operations
`copy`, `copy_if`, `copy_n`, `move_range`, `fill`, `fill_n`, `transform`, `generate`, `generate_n`, `remove`, `remove_if`, `replace`, `replace_if`, `swap_ranges`, `iter_swap`, `reverse`, `rotate`, `shift_left`, `shift_right`, `unique`, `unique_copy`, `shuffle`, `sample`, `next_permutation`, `prev_permutation`, `is_permutation`.

## 3. Partitioning, Sorting, Binary Search, Set & Heap Operations
- **Partitioning**: `is_partitioned`, `partition`, `stable_partition`, `partition_copy`, `partition_point`.
- **Sorting**: `sort` (Introsort / Radix), `stable_sort` (Timsort), `partial_sort`, `is_sorted`, `is_sorted_until`, `nth_element` (Introselect $O(N)$).
- **Binary Search**: `lower_bound`, `upper_bound`, `equal_range`, `binary_search`.
- **Merge & Sorted Set Algebra**: `merge`, `inplace_merge`, `includes`, `set_union`, `set_intersection`, `set_difference`, `set_symmetric_difference`.
- **Heap & Bounds**: `make_heap`, `push_heap`, `pop_heap`, `sort_heap`, `is_heap`, `min`, `max`, `minmax`, `clamp`, `min_element`, `max_element`, `minmax_element`.

```vetra
# Core representative STL signatures (policy-enabled)
$fn:"sort"[Iter, Policy <- SequencedPolicy](Policy pol, Iter first, Iter last) -> void;
$fn:"stable_sort"[Iter](Iter first, Iter last) -> void;
$fn:"nth_element"[Iter](Iter first, Iter nth, Iter last) -> void;
$fn:"find_if"[Iter, Pred](Iter first, Iter last, Pred p) -> Iter;
$fn:"transform"[Policy, InIter, OutIter, Fn](Policy pol, InIter first, InIter last, OutIter dst, Fn op) -> OutIter;
$fn:"lower_bound"[Iter, T](Iter first, Iter last, &T val) -> Iter;
$fn:"binary_search"[Iter, T](Iter first, Iter last, &T val) -> bool;
$fn:"make_heap"[Iter](Iter first, Iter last) -> void;
$fn:"clamp"[T](&T v, &T lo, &T hi) -> &T;
```

---

# 5. NUMERIC ALGORITHMS (`$std::algorithms::numeric` — `<numeric>`)

Bridges hardware prefix operators (**`+++`**, **`---`**, **`/*`**, **`*/`**) and parallel associative reductions:

| Function | C++ Origin | Native Acceleration / Semantics |
| :--- | :--- | :--- |
| `accumulate(first, last, init, binop)` | `<numeric>` | Strict left-to-right fold ($O(N)$) |
| `reduce(pol, first, last, init, binop)` | `<numeric>` | Associative/commutative SIMD & parallel `$par_for` reduction |
| `transform_reduce(pol, ...)` | `<numeric>` | Fused map + tree reduction |
| `inclusive_scan(pol, first, last, out, ...)` | `<numeric>` | Lowers directly to hardware SIMD prefix sum `+++` |
| `exclusive_scan(pol, first, last, out, init)` | `<numeric>` | Shifted hardware prefix scan excluding current lane |
| `transform_inclusive_scan` / `transform_exclusive_scan` | `<numeric>` | Fused transform + prefix scan |
| `adjacent_difference(pol, first, last, out)` | `<numeric>` | Lowers directly to hardware prefix difference `---` |
| `inner_product(first1, last1, first2, init)` | `<numeric>` | Dot product via FMA lanes |
| `partial_sum(first, last, out)` | `<numeric>` | Sequential inclusive prefix sum |
| `iota(first, last, start_val)` | `<numeric>` | Monotonic fill `[start_val, start_val+1, ...]` |
| `gcd(a, b)` / `lcm(a, b)` | `<numeric>` | Evaluates natively via `a /* b` and `a */ b` (`$comptime` capable) |
| `midpoint(a, b)` | `<numeric>` | Overflow-free midpoint `(a, b)` for integers, floats, and pointers |

```vetra
$fn:"iota"[Iter, T](Iter first, Iter last, T value) -> void;
$fn:"reduce"[Policy, Iter, T](Policy pol, Iter first, Iter last, T init) -> T;
$fn:"inclusive_scan"[Policy, InIter, OutIter](Policy pol, InIter first, InIter last, OutIter d_first) -> OutIter;
$fn:"exclusive_scan"[Policy, InIter, OutIter, T](Policy pol, InIter first, InIter last, OutIter d_first, T init) -> OutIter;
$fn:"transform_reduce"[Policy, InIter1, InIter2, T](Policy pol, InIter1 f1, InIter1 l1, InIter2 f2, T init) -> T;
$fn:"gcd"[T: Integral](T m, T n) -> T { $ret m /* n; }
$fn:"lcm"[T: Integral](T m, T n) -> T { $ret m */ n; }
$fn:"midpoint"[T](T a, T b) -> T;
```

---

# 6. FORMAL STATE MACHINE: PARALLEL POLICY EXECUTION & WORK-STEALING DISPATCH ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_alg_policy_eval   { $id: 0; $name: "ALG_POLICY_EVALUATED"; }
$struct: $state_alg_sequential    { $id: 1; $name: "ALG_SEQUENTIAL_SISE"; }
$struct: $state_alg_simd_chunked  { $id: 2; $name: "ALG_UNSEQ_SIMD_SIME"; }
$struct: $state_alg_worker_forked { $id: 3; $name: "ALG_PARALLEL_MIME_FORKED"; $chunk_count: uint32; }
$struct: $state_alg_tree_joined   { $id: 4; $name: "ALG_REDUCTION_JOINED"; }
$struct: $state_alg_work_stolen   { $id: 5; $name: "ALG_THIEF_WORK_STOLEN"; }

$stmac: ($name <- "parallel_exec_policy_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_alg_policy_eval;

    $transition: ($from <- &$state_alg_policy_eval, $to <- &$state_alg_sequential, $guard <- (policy == ExecutionPolicyKind::Sequenced)) {
        $current_state <- &$state_alg_sequential;
    }
    $transition: ($from <- &$state_alg_policy_eval, $to <- &$state_alg_simd_chunked, $guard <- (policy == ExecutionPolicyKind::Unsequenced)) {
        $current_state <- &$state_alg_simd_chunked;
    }
    $transition: ($from <- &$state_alg_policy_eval, $to <- &$state_alg_worker_forked, $guard <- (policy == ExecutionPolicyKind::Parallel || policy == ExecutionPolicyKind::ParallelUnsequenced)) {
        $current_state <- &$state_alg_worker_forked;
    }
    $transition: ($from <- &$state_alg_worker_forked, $to <- &$state_alg_work_stolen, $guard <- (idle_worker_stole_chunk == true)) {
        $current_state <- &$state_alg_work_stolen;
    }
    $transition: ($from <- &$state_alg_work_stolen, $to <- &$state_alg_tree_joined, $guard <- (all_chunks_complete == true)) {
        $current_state <- &$state_alg_tree_joined;
    }
    $transition: ($from <- &$state_alg_worker_forked, $to <- &$state_alg_tree_joined, $guard <- (all_chunks_complete == true)) {
        $current_state <- &$state_alg_tree_joined;
    }
}
```

---

# 7. EXPORT DECLARATIONS ($export) & USAGE EXAMPLE

```vetra
$export: {
    $const: { seq, unseq, par, par_unseq },
    $enum:  { ExecutionPolicyKind },
    $struct: { InputIteratorTag, OutputIteratorTag, ForwardIteratorTag, BidirectionalIteratorTag, RandomAccessIteratorTag, ContiguousIteratorTag, DefaultSentinel, IteratorTraits, SequencedPolicy, UnsequencedPolicy, ParallelPolicy, ParallelUnsequencedPolicy, $state_alg_policy_eval, $state_alg_sequential, $state_alg_simd_chunked, $state_alg_worker_forked, $state_alg_tree_joined, $state_alg_work_stolen },
    $obj:   { ReverseIterator, BackInsertIterator, FrontInsertIterator, MoveIterator },
    $fn:    { advance, distance, next, prev, sort, stable_sort, nth_element, find_if, transform, lower_bound, binary_search, make_heap, clamp, iota, reduce, inclusive_scan, exclusive_scan, transform_reduce, gcd, lcm, midpoint },
    $stmac: { parallel_exec_policy_fsm }
}
```

```vetra
at $env:$path::$default <- "std.stl"        get { "Vector" }
at $env:$path::$default <- "std.algorithms" get { "par_unseq", "iota", "inclusive_scan", "reduce", "sort" }

$fn:"parallel_prefix_pipeline"() -> i64 {
    $var: Vector[i64] data <- Vector[i64].with_capacity(4096);
    data.resize(4096, 0);
    iota(data.begin(), data.end(), 1);

    $var: Vector[i64] prefix <- Vector[i64].with_capacity(4096);
    prefix.resize(4096, 0);
    inclusive_scan(par_unseq, data.begin(), data.end(), prefix.begin());

    $ret reduce(par, prefix.begin(), prefix.end(), 0);
}
```

---

# 8. EXTENDED API REFERENCE: EDGE CASES, ERRORS, SAFETY & PARITY (`$std::iter` / `$std::algorithms`)

## 1. Mathematical & Iterator Edge Cases

- **`accumulate` vs `reduce`**: `accumulate` evaluates strictly left-to-right (`O(N)` sequential), preserving floating-point non-associativity. `reduce(par, ...)` may reorder and tree-reduce chunks in any order; the binary operator MUST be associative and commutative.
- **`midpoint(a, b)`**: never overflows `T::MAX` or underflows `T::MIN`; rounds half-way cases toward `a` (integers) and avoids overflow/underflow near `DBL_MAX`/`DBL_MIN` (floats).
- **`gcd` / `lcm`**: `gcd(0, 0) == 0`; `lcm(0, x) == 0`; negative signed inputs take absolute value in wider unsigned arithmetic (`ERR_ITER_003` if result overflows `T`).
- **`unique` / `remove_if`**: compacts surviving elements to the front and returns the new logical `end` iterator without shrinking container capacity; callers must call `vec.truncate(new_end)` to drop trailing elements.
- **`advance` / `next` / `prev`**: `O(1)` for `RandomAccessIteratorTag` / `ContiguousIteratorTag`, `O(|n|)` for `Forward` / `Bidirectional`; passing negative `n` to a `ForwardIteratorTag` is a compile-time concept error (`ERR_ITER_001`).

## 2. Error Codes (`ERR_ITER_001`–`ERR_ITER_006`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_ITER_001` | `ITERATOR_CATEGORY_UNSUPPORTED` | Negative `advance`/`prev` on forward-only iterator, or `sort` on non-random-access iterator |
| `ERR_ITER_002` | `UNSORTED_OR_INVALID_RANGE` | `first > last` or unsorted input to `binary_search` / `merge` / `set_*` (debug profile) |
| `ERR_ITER_003` | `NUMERIC_LCM_OVERFLOW` | `lcm(a, b)` result cannot be represented in `T` |
| `ERR_ITER_004` | `CLAMP_INVALID_BOUNDS` | `clamp(v, lo, hi)` called with `lo > hi` |
| `ERR_ITER_005` | `PARALLEL_WORKER_FAULT` | Worker `$routine` panicked during `par` / `par_unseq` execution |
| `ERR_ITER_006` | `DANGLING_ITERATOR_ACCESS` | Iterator dereferenced after underlying container reallocation (debug profile) |

## 3. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `seq` / `unseq` run on the calling thread; `par` / `par_unseq` require element access and user predicates/operators to be `Sync` and free of data races across disjoint subranges.
- **`MoveIterator`**: dereferencing moves ownership out of the source range; source elements are left in a moved-from state and not double-dropped.

| Feature | C | C++20 | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Iterator adaptors | – | `<iterator>` | `itertools` | `Iterator` adaptors | `Iterator` | `$std::iter` |
| Sequence algorithms | `qsort` / `bsearch` | `<algorithm>` | `sorted`, `bisect` | `slice` / `Iterator` | `Collections`, `Arrays` | `$std::algorithms::ops` |
| Prefix scans / gcd | – | `<numeric>` | `itertools.accumulate`, `math.gcd` | `scan`, `num::integer` | `Arrays.parallelPrefix` | `inclusive_scan` (`+++`), `gcd` (`/*`) |
| Execution policies | – | `<execution>` (`par_unseq`) | `multiprocessing` | `rayon` | `parallelStream` | `seq`, `unseq`, `par`, `par_unseq` |

## 4. Test & Benchmark Guidance

- **Differential policy tests**: assert `sort(seq, ...)` == `sort(par_unseq, ...)` and `inclusive_scan(seq, ...)` == `inclusive_scan(par_unseq, ...)` across sizes `0, 1, 15, 16, 17, 4096, 1_000_000`.
- **Edge-value tests**: test `midpoint(i64::MAX, i64::MAX - 2)` and `gcd(0, 0)` for zero overflow.

