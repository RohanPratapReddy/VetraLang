# ITERATORS, STL ALGORITHMS, NUMERIC SCANS & EXECUTION POLICIES ($std::iter / $std::algorithms)

- **NOTE**: This specification defines the complete Iterator & Algorithm Standard Library covering `<iterator>` categories/adaptors/sentinels, `<algorithm>` (non-modifying, modifying, partitioning, sorting, binary search, merge, set, heap, min/max, permutations), `<numeric>` (`accumulate`, `reduce`, `inclusive_scan`/`+++`, `exclusive_scan`, `transform_reduce`, `adjacent_difference`/`---`, `iota`, `gcd`/`/*`, `lcm`/`*/`, `midpoint`), and `<execution>` (`seq`, `unseq`, `par`, `par_unseq` mapped natively to `SISE`, `SIME`, `MIME`, `$par_for`, and `$tc`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Complements domain graph/spatial algorithms in [`std-algorithms-library.md`](std-algorithms-library.md).
- **NOTE (execution model)**: iterators, adaptors and `seq`/`unseq` algorithms are pure-local `COMPUTE`; `par`/`par_unseq` algorithms and `par_*` adaptors are `ASYNC` (return `$handle[R]`, join via `$intr_cycle`); stream iterators are `AsyncIterator`. No algorithm in this file is a SYNC-GATE. Errors: `IterError` (`E13300..E13319`), Section 8.2.
- **NOTE (hosts)**: Vetra's native iterator protocol is `Iterator[T]`/`$iter[T]` of the conventions; the C++ category tags remain as capability markers (Section 2.2).

## Table of Contents

1. Architecture & sub-namespace layout
2. Iterator taxonomy (2.1), Vetra traits (2.2), invalidation (2.2.1), sources (2.3), adaptors (2.4), consumers & collectors (2.5)
3. Execution policies, policy semantics (3.1)
4. Algorithms: non-modifying (4.1), modifying (4.2), partition/sort/search/set/heap (4.3), reference table (4.4), worked example (4.5)
5. Numeric algorithms, details (5.1)
6. State machine
7. Export & usage
8. Extended reference: edge cases (8.1), errors (8.2), thread-safety & parity (8.3), migration (8.4), tests (8.5, 8.6)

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

## 2.1 Iterator Concept Hierarchy & Tag Structs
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
    $fn:"assign_push"(Container::ValueType val) -> &$cslf;
}

$class: "FrontInsertIterator"[Container] {
    $field: *mut Container ctr_ptr;
    $fn:"assign_push_front"(Container::ValueType val) -> &$cslf;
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


## 2.2 Vetra iterator traits and the mapping from C++ iterator categories

The conventions define the single-pass protocol `$trait: Iterator[T] { next() -> Option[T]; size_hint() -> ($tuple[uint64, Option[uint64]]) }` and the opaque `$iter[T]` produced by `$yld` generators ([`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md) Section 12). The category tags of Section 1 are *capability markers* layered on top of it: a type's category is derived from the traits it implements, so generic algorithms can be written either C++-style (`[Iter]` + category concept) or Rust-style (`[I: Iterator[T]]`).

| Capability trait | Adds | Category it corresponds to | Implemented by |
| :--- | :--- | :--- | :--- |
| `Iterator[T]` | `next`, `size_hint` | `InputIteratorTag` | every generator, every adaptor |
| `FusedIterator[T]` | after the first `None`, `next` keeps returning `None` | (extra guarantee) | `fuse()`, slices, ranges, collections |
| `DoubleEndedIterator[T]` | `next_back`, `nth_back`, `rfold`, `rfind`, `rev()` | `BidirectionalIteratorTag` | slices, `Deque`, `BTreeMap`, ranges, `chars()` on valid UTF-8 |
| `ExactSizeIterator[T]` | `len()` exact, `size_hint == (n, Some(n))` | (size guarantee) | slices, ranges, `Vector`, `HashMap` iterators |
| `RandomAccessIterator[T]` | `nth(n)` in `O(1)`, `get(i)`, `+`/`-` offsets | `RandomAccessIteratorTag` | slice/`Vector`/`Deque` iterators, `Range[int]` |
| `ContiguousIterator[T]` | `as_slice() -> &[T]` | `ContiguousIteratorTag` | `Vector`, `$arr`, `$vec`, `String` byte iterators |
| `OutputIterator[T]` | `put(T)` | `OutputIteratorTag` | `BackInsertIterator`, `FrontInsertIterator`, `InsertIterator`, `SliceWriter` |
| `IntoIterator` | `into_iter() -> I` | range-for entry | all collections (`&c` -> `iter()`, `&mut c` -> `iter_mut()`) |
| `FromIterator[T]` | `from_iter(I it) -> Self` | `collect[C]()` target | every collection, `str`, `Result[C, E]`, `Option[C]` |
| `Extend[T]` | `extend(I it)` | | every growable collection |
| `Sum[T]`, `Product[T]` | `sum()`, `product()` targets | | all numeric types, `Option`/`Result` of them |

```vetra
$trait: FusedIterator[T]: Iterator[T] {}
$trait: DoubleEndedIterator[T]: Iterator[T] {
    $fn:"next_back"() -> Option[T];
    $fn:"nth_back"(u64 n) -> Option[T];
}
$trait: ExactSizeIterator[T]: Iterator[T] { $fn:"len"() -> u64; }
$trait: IntoIterator[T] { $fn:"into_iter"() -> $iter[T]; }
$trait: FromIterator[T] { $fn:"from_iter"[I: Iterator[T]](I it) -> Self; }
$trait: Extend[T] { $fn:"extend"[I: Iterator[T]](I it) -> void; }
$trait: OutputIterator[T] { $fn:"put"(T value) -> void; }

# Generator form: any $yld function is an Iterator + FusedIterator; the compiler derives size_hint = (0, None) unless bounded by an @size_hint attribute.
$fn:"collatz"(u64 start) -> $iter[u64] {
    $var: u64 n <- start;
    while (n != 1u) {
        $yld n;
        n <- if (n % 2u == 0u) { n / 2u } else { 3u * n + 1u };
    }
    $yld 1u;
}
```

Execution class: iterator adaptors and consumers over in-memory data are pure-local `COMPUTE`. An iterator whose `next` must wait for data (stream readers, channel receivers, `$std::io` line iterators) implements `$trait: AsyncIterator[T] { next() -> $handle[Option[T]] }`, is consumed with `for await (x in s)` or `s.next().await`, and every adaptor below has an `async_` twin only where the semantics differ (`async_map` with an async closure, `buffered(n)`, `merge`); there is no hidden blocking `next`.

### 2.2.1 Iterator invalidation rules (compile-time borrow errors, `E2000` range)

| Container | Operation | Invalidates | Rule enforced by |
| :--- | :--- | :--- | :--- |
| `Vector`, `SmallVec` | `push`/`insert`/`reserve` growth, `remove`, `sort`, `clear` | all iterators and element borrows | borrow checker (exclusive borrow needed) |
| `Deque` | `push_*` growth, `make_contiguous`, middle `insert`/`remove` | all | same |
| `HashMap`/`HashSet` | `insert` that rehashes, `remove`, `clear`, `reserve` | all | same |
| `BTreeMap`/`BTreeSet` | any structural mutation | all (except through `CursorMut`) | same |
| `Slab` | `insert`/`remove` | borrows only; `SlabKey`s stay valid | same / generation check |
| `$linked_list` | `remove` of the element | only borrows of that element (cursor API) | cursor ownership |
| dynamic (`$any`/FFI) | any | detected at run time: `ERR_ITER_INVALIDATED` | debug profile version stamp |

## 2.3 Sources (constructors of iterators)

| Source | Signature | Notes |
| :--- | :--- | :--- |
| `iota` (range) | `a..b`, `a..=b`, `(a..b).step_by(s)`, `iota_from(T start) -> $iter[T]` (unbounded; `$panic` on integer overflow in debug, wraps only via `iota_wrapping`) | `Range[int]` is `RandomAccess + ExactSize + DoubleEnded`; float ranges are not iterators (use `linspace`) |
| `repeat` | `repeat[T: Clone](T v) -> $iter[T]`, `repeat_n(T v, u64 n)`, `repeat_with(Fn() -> T)` | `itertools.repeat`, `views::repeat` |
| `once` / `empty` | `once(T v)`, `once_with(f)`, `empty[T]()` | `views::single`, `views::empty` |
| `from_fn` | `from_fn(Fn() -> Option[T])` | stateful closure |
| `successors` | `successors(Option[T] first, Fn(&T) -> Option[T])` | Rust `successors`, `itertools.accumulate` over a generator |
| `unfold` | `unfold(S state, Fn(&mut S) -> Option[T])` | itertools `unfold` |
| `cycle` | `it.cycle()` requires `Clone` iterator | `itertools.cycle` |
| `zip_longest` fill | see 2.4 | |
| streams | `lines(&mut Reader) -> AsyncIterator[Result[String, IoError]]`, `chars()`, `bytes()`, `split(sep)` | ASYNC; see [`std-io-library.md`](std-io-library.md) |

## 2.4 Adaptor catalogue (lazy; no allocation unless stated)

Notation: `I` = a `Iterator[T]`; "buffers" = needs `O(window)` storage, allocated once on `$tier0_cache`/`$tier2_dram`; "needs `Clone`" = requires `I: Clone`.

| Adaptor | Signature | Semantics / complexity | Upstream |
| :--- | :--- | :--- | :--- |
| `map(f)` | `Fn(T) -> U` | `O(1)` per item | Rust, `views::transform`, Java `map`, Python `map` |
| `filter(p)` / `filter_map(f)` / `filter_not(p)` | `Fn(&T) -> bool` / `Fn(T) -> Option[U]` | | `views::filter`, `itertools.filterfalse` |
| `flat_map(f)` / `flatten()` / `flatten_ok()` | nested iterator to flat | `O(1)` amortised | Java `flatMap`, `itertools.chain.from_iterable` |
| `enumerate()` | `$iter[(u64, T)]` | | Python/Rust/`views::enumerate` |
| `zip(o)` / `zip_eq(o)` / `zip_longest(o, fill)` / `unzip()` | stops at the shorter / `$panic` on length mismatch (`zip_eq`) / pads | `zip_eq` raises `ERR_ITER_LENGTH_MISMATCH` via `try_zip_eq` | Python `zip(strict=True)`, `itertools.zip_longest`, itertools `zip_eq` |
| `chain(o)` / `interleave(o)` / `interleave_shortest(o)` / `intersperse(sep)` | concatenation / alternation | | `itertools.chain`, itertools |
| `take(n)` / `skip(n)` / `take_while(p)` / `skip_while(p)` / `step_by(n)` / `map_while(f)` | | `skip(n)` on `RandomAccess` is `O(1)` | `itertools.islice/takewhile/dropwhile` |
| `peekable()` | `peek() -> Option[&T]`, `next_if(p)`, `next_if_eq(&T)`, `peek_mut()` | one-element lookahead | Rust `Peekable`, `put_back` |
| `rev()` | requires `DoubleEndedIterator` | | `views::reverse` |
| `cloned()` / `copied()` / `by_ref()` | `&T -> T` | | |
| `inspect(f)` | side effect per item | | Java `peek` |
| `scan(init, f)` / `accumulate(f)` | running fold; `accumulate` yields every partial result | | `itertools.accumulate`, Rust `scan` |
| `fuse()` | `FusedIterator` | | |
| `cycle()` | needs `Clone` | endless | |
| `windows(n)` / `tuple_windows[N]()` / `slide(n)` | overlapping views (`&[T]`) / `$tuple` of `N` | buffers `n` items for non-slice sources | `views::slide`, `itertools.pairwise`, `tuple_windows` |
| `chunks(n)` / `chunk_by(pred)` / `batched(n)` | non-overlapping groups | last chunk may be short | `views::chunk`, `chunk_by`, `itertools.batched` |
| `group_by(key_fn)` | consecutive runs `$iter[(K, $iter[T])]` | buffers one run | `itertools.groupby`, itertools `chunk_by` |
| `dedup()` / `dedup_by_key(f)` / `unique()` / `unique_by(f)` | consecutive dedup / global dedup (hash set, allocates) | `unique` is `O(n)` extra memory | itertools |
| `coalesce(f)` / `batching(f)` | merge adjacent items | | itertools |
| `merge(o)` / `merge_by(o, cmp)` / `kmerge(iters)` / `merge_join_by(o, cmp)` | merge sorted inputs | `kmerge` uses a `BinaryHeap` of heads, `O(log k)` per item | `heapq.merge`, itertools |
| `product(o)` / `multi_cartesian_product()` / `cartesian_product` | Cartesian product | buffers the inner iterator (`Clone`) | `itertools.product`, `views::cartesian_product` |
| `combinations(k)` / `combinations_with_replacement(k)` / `permutations(k)` / `powerset()` | emits fresh `$list[T]` per item (or `$arr` for const `k`) | `C(n,k)` items | `itertools.*`, itertools |
| `pairwise()` | `(a0,a1),(a1,a2)...` | | `itertools.pairwise` |
| `compress(sel)` | keep where selector true | | `itertools.compress` |
| `starmap(f)` | apply `f(*tuple)` | | `itertools.starmap` |
| `tee(n)` | `n` independent iterators over one source | buffers the lag between the fastest and slowest | `itertools.tee` |
| `sorted()` / `sorted_by(cmp)` / `sorted_by_key(f)` | eager: collects and sorts, returns `$iter[T]` | `O(n log n)`, allocates `Vector` | itertools `sorted` |
| `with_position()` | `First/Middle/Last/Only` tags | | itertools |
| `update(f)` / `map_ok(f)` / `map_err(f)` | on `Result` items | | itertools |
| `join(sep)` / `format(fmt)` | string building (eager) | allocates `String` | itertools `join` |
| `chunk_by_key` / `counts()` / `counts_by(f)` | eager `HashMap[T, u64]` | allocates | itertools `counts` |
| `buffered(n)` (async only) | prefetch up to `n` futures from `AsyncIterator` | ASYNC; preserves order | `futures::StreamExt::buffered` |
| `merge_async(o)` (async only) | interleave two streams by readiness | ASYNC | `futures::stream::select` |
| `par_*` family | `par_map`, `par_filter`, `par_for_each`, `par_chunks(n)`, `par_sum`, `par_collect` | ASYNC (`$handle[...]`) | rayon, Java parallel streams |

## 2.5 Consumers and collectors

| Consumer | Signature | Notes |
| :--- | :--- | :--- |
| `collect[C]()` | `C: FromIterator[T]` | targets: `Vector`, `$list`, `Deque`, `HashMap`, `BTreeMap`, `HashSet`, `BTreeSet`, `String`, `Result[C, E]` (stops at first `Err`), `Option[C]` |
| `fold(init, f)` / `rfold` / `try_fold(init, f)` / `fold_while(init, f)` | | `try_fold` short-circuits on `Err`/`None` |
| `reduce(f)` / `tree_fold1(f)` | no initial value; `tree_fold1` is balanced (better float error) | |
| `sum()` / `product()` | integer: `$panic` on overflow in debug, wraps in `$release` only through `wrapping_sum()`; `checked_sum() -> Option[T]`; floats: pairwise summation by default, `kahan_sum()` explicit | determinism: sequential order unless `par_sum` |
| `count()`, `last()`, `nth(n)`, `min()`, `max()`, `min_by(cmp)`, `max_by(cmp)`, `min_by_key(f)`, `max_by_key(f)`, `minmax()`, `k_smallest(k)`, `k_largest(k)`, `k_smallest_by_key(k, f)`, `k_largest_by_key(k, f)` | `k_*` use a size-`k` heap, `O(n log k)` | itertools |
| `all(p)`, `any(p)`, `none(p)`, `find(p)`, `find_map(f)`, `position(p)`, `rposition(p)`, `positions(p)`, `contains(&T)`, `all_equal()`, `exactly_one()`, `at_most_one()` | short-circuit | Java `anyMatch/allMatch/noneMatch/findFirst` |
| `for_each(f)`, `try_for_each(f)` | | |
| `partition(p)`, `partition_map(f)`, `unzip()` | two collections | |
| `is_sorted()`, `is_sorted_by(cmp)`, `is_sorted_by_key(f)`, `eq(o)`, `cmp(o)`, `partial_cmp(o)`, `lt/le/gt/ge` | lexicographic | |
| `group_into[C]` (Java `Collectors.groupingBy`) | `HashMap[K, C]` keyed by `f`, downstream collector argument | see below |

Java `Collectors` equivalents (expressed as downstream collector values passed to `collect_with`): `to_list()`, `to_set()`, `to_map(kf, vf, merge)`, `grouping_by(kf, downstream)`, `partitioning_by(p, downstream)`, `joining(sep, prefix, suffix)`, `counting()`, `summing(f)`, `averaging(f)`, `min_by(cmp)`, `max_by(cmp)`, `mapping(f, downstream)`, `filtering(p, downstream)`, `flat_mapping(f, downstream)`, `reducing(init, f)`, `teeing(c1, c2, merge)`, `summarizing(f) -> Stats { count, sum, min, max, mean }`.

```vetra
# Worked example: per-user summary in one pass using group_by on sorted input, then top-3 by spend.
$struct: Purchase { $field: u64 user; $field: u64 cents; $field: str sku; }

$fn:"top_spenders"(Vector[Purchase] purchases) -> Vector[(u64, u64)] {
    purchases.sort_by_key($lambda(p): p.user);
    $var: Vector[(u64, u64)] totals <- purchases
        .iter()
        .group_by($lambda(p): p.user)
        .map($lambda(user, run): (user, run.map($lambda(p): p.cents).sum()))
        .collect[Vector[(u64, u64)]]();
    $ret totals.into_iter().k_largest_by_key(3u, $lambda(t): t.1).collect[Vector[(u64, u64)]]();
}

$test: "group_by_sums_runs" {
    $var: Vector[u32] v <- Vector[u32]::from_slice(&[1u32, 1u32, 2u32, 3u32, 3u32, 3u32]);
    $var: Vector[(u32, u64)] runs <- v.iter().group_by($lambda(x): *x).map($lambda(k, r): (k, r.count())).collect[Vector[(u32, u64)]]();
    $assert(runs == Vector[(u32, u64)]::from_slice(&[(1u32, 2u64), (2u32, 1u64), (3u32, 3u64)]));
}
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


## 3.1 Execution-policy semantics

| Policy | Threads | Vectorisation | Element-access functions may | Return form | Exec class |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `seq` | caller only | none; strict program order | throw/`$panic`, allocate, take locks | `R` | pure-local `COMPUTE` |
| `unseq` | caller only | SIMD lanes (AVX2/AVX-512, NEON/SVE2, GPU lanes via `$tc`) | not take locks, not `$panic` between lanes, not allocate; may be interleaved within one thread | `R` | pure-local `COMPUTE` |
| `par` | `$tc` worker pool (`$routine` per chunk) | none required | run concurrently on disjoint sub-ranges; data-race-free | `$handle[R]` | ASYNC (completes via `$intr_cycle` join) |
| `par_unseq` | worker pool | SIMD within each chunk | as `unseq` + concurrent | `$handle[R]` | ASYNC |

- **Chunking**: the range is split into `min(workers * 4, ceil(n / grain))` chunks, `grain = max(4096 elements, 64 KiB / size_of[T])`; ranges below one grain run inline and return an already-completed handle (no scheduling cost). Idle workers steal chunks from `ChaseLevWorkStealingDeque`s ([`std-collections-library.md`](std-collections-library.md) 5.4).
- **Exceptions / panics**: a `$panic` in a user closure under `par` cancels the remaining chunks cooperatively, joins the running ones, and completes the handle with `Err(IterError::ERR_ITER_WORKER_FAULT)` (unwind payload attached). Under `unseq` a `$panic` is a contract violation (undefined which lanes ran) and aborts the routine with a contract-violation diagnostic in debug.
- **Determinism**: `sort`/`stable_sort`/`transform`/`copy`/`find` results are identical for every policy (`find` returns the *first* match for all policies; `find_any` is the unordered variant). `reduce` and `transform_reduce` change float association under `par*`; use `reduce_ordered` (fixed balanced tree over fixed chunk boundaries, independent of worker count) when bitwise reproducibility is required, and `accumulate` for strict left-to-right.
- **Aliasing**: `par*` over a range that overlaps its output (other than exactly in-place for `transform`) is a compile-time borrow error.
- **Cancellation**: dropping the returned `$handle` cancels outstanding chunks (cooperative at chunk boundaries).
- **Custom policies**: `$trait: ExecutionPolicy { $const: ExecutionPolicyKind KIND; $fn:"grain"() -> u64; $fn:"max_workers"() -> u32; }`; `par.with_grain(1024u)`, `par.on(&worker_pool)`, `par_unseq.with_max_workers(8u)` build derived policies. A GPU offload policy `gpu(stream)` is provided by the device libraries (`$std::gpu`) and also returns `$handle[R]`.


---

# 4. COMPLETE STL ALGORITHM SUITE (`$std::algorithms::ops` — `<algorithm>`)

Every function below accepts both sequential bounds and optional `ExecutionPolicy` first arguments:

## 4.1 Non-Modifying Sequence Operations
`for_each`, `for_each_n`, `all_of`, `any_of`, `none_of`, `count`, `count_if`, `find`, `find_if`, `find_if_not`, `find_end`, `find_first_of`, `adjacent_find`, `mismatch`, `equal`, `lexicographical_compare`, `search`, `search_n`.

## 4.2 Modifying, Copy, Move, Fill & Permutation Operations
`copy`, `copy_if`, `copy_n`, `move_range`, `fill`, `fill_n`, `transform`, `generate`, `generate_n`, `remove`, `remove_if`, `replace`, `replace_if`, `swap_ranges`, `iter_swap`, `reverse`, `rotate`, `shift_left`, `shift_right`, `unique`, `unique_copy`, `shuffle`, `sample`, `next_permutation`, `prev_permutation`, `is_permutation`.

## 4.3 Partitioning, Sorting, Binary Search, Set & Heap Operations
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
$fn:"clamp"[T](&T v, &T lo, &T hi) -> &T;                    # $panic if lo > hi
$fn:"try_clamp"[T](&T v, &T lo, &T hi) -> Result[&T, IterError];   # ERR_ITER_CLAMP_BOUNDS
```

## 4.4 Algorithm reference: signature, complexity, stability, policy support

All algorithms exist in three forms: iterator-pair (`first, last`), range (`&[T]` / any `Range[I, S]` with sentinel), and projection (`..._by_key(f)` / trailing `proj` argument, ranges-style: `sort_by_key(&mut v, |p| { $ret p.age; })`). Without a policy argument the algorithm runs as `seq`. Column "Policy" says whether `par`/`par_unseq` overloads exist. Exec class is pure-local `COMPUTE` for `seq`/`unseq` and ASYNC (`$handle[R]`) for `par`/`par_unseq` (Section 3.1).

| Algorithm | Complexity | Stable | Policy | Notes |
| :--- | :--- | :-: | :-: | :--- |
| `for_each`, `for_each_n`, `all_of`, `any_of`, `none_of`, `count`, `count_if` | `O(n)` | n/a | yes | `all_of`/`any_of` short-circuit (not required to under `par`) |
| `find`, `find_if`, `find_if_not`, `find_last`, `find_last_if`, `find_end`, `find_first_of`, `adjacent_find`, `search`, `search_n` | `O(n)`; `search` uses two-way/Boyer-Moore-Horspool for byte ranges (`O(n + m)`, no worst-case blowup) | n/a | yes | `find_last*` are C++23 ranges |
| `mismatch`, `equal`, `lexicographical_compare`, `lexicographical_compare_three_way`, `starts_with`, `ends_with`, `contains`, `contains_subrange` | `O(n)` | n/a | yes | |
| `copy`, `copy_if`, `copy_n`, `copy_backward`, `move_range`, `move_backward`, `fill`, `fill_n`, `generate`, `generate_n`, `transform`, `replace`, `replace_if`, `replace_copy`, `swap_ranges`, `iter_swap`, `reverse`, `reverse_copy` | `O(n)`; `copy`/`fill` of `Pod` lower to `mem_move`/`mem_fill` ([`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md)) | n/a | yes | overlapping ranges: `copy` requires `dst` outside `[first, last)`, `copy_backward`/`move_backward` for right shifts |
| `remove`, `remove_if`, `remove_copy`, `unique`, `unique_copy` | `O(n)` | yes | yes | returns new logical end; call `truncate` to shrink |
| `rotate`, `rotate_copy`, `shift_left`, `shift_right` | `O(n)` | yes | yes | `rotate` uses three-reversal / block-swap; `shift_*` return the new range |
| `shuffle`, `sample` | `O(n)` | n/a | no | take a `$std::random` generator by `&mut`; deterministic for a fixed seed |
| `next_permutation`, `prev_permutation`, `is_permutation` | `O(n)` / `O(n^2)` worst (`is_permutation` is `O(n)` with hashing when `T: Hashable`) | n/a | no | |
| `is_partitioned`, `partition`, `stable_partition`, `partition_copy`, `partition_point` | `O(n)`; `stable_partition` `O(n log n)` without extra memory, `O(n)` with a buffer | `stable_partition` yes | yes | `partition_point` is `O(log n)` |
| `sort` | `O(n log n)` worst (introsort heritage: pattern-defeating quicksort `ipnsort`, heapsort fallback); integral keys with `n >= 256` may use an LSD radix path (`O(n * w)`) | no | yes | not stable; deterministic for a given input |
| `stable_sort` | `O(n log n)`, `O(n)` auxiliary buffer (drift/timsort hybrid, adaptive on presorted runs) | yes | yes | falls back to in-place merge `O(n log^2 n)` if allocation fails (never errors) |
| `partial_sort`, `partial_sort_copy`, `nth_element` | `O(n log k)` / expected `O(n)` (introselect, worst `O(n)` via median-of-medians fallback) | no | yes | |
| `is_sorted`, `is_sorted_until`, `is_heap`, `is_heap_until` | `O(n)` | n/a | yes | |
| `lower_bound`, `upper_bound`, `equal_range`, `binary_search` | `O(log n)` comparisons; `O(log n)` steps on random access, `O(n)` steps on forward iterators | n/a | no | requires partitioned range; unsorted input is a logic error (checked in debug: `ERR_ITER_UNSORTED_INPUT`) |
| `merge`, `inplace_merge`, `includes`, `set_union`, `set_intersection`, `set_difference`, `set_symmetric_difference` | `O(n + m)`; `inplace_merge` `O(n)` with buffer else `O(n log n)` | yes | yes | inputs must be sorted by the same comparator |
| `make_heap`, `push_heap`, `pop_heap`, `sort_heap` | `O(n)`, `O(log n)`, `O(log n)`, `O(n log n)` | no | no | binary-heap layout for the free functions (collections `BinaryHeap` is 4-ary) |
| `min`, `max`, `minmax`, `clamp`, `min_element`, `max_element`, `minmax_element` | `O(1)` / `O(n)` | n/a | yes (elements) | `clamp` with `lo > hi` is `ERR_ITER_CLAMP_BOUNDS` via `try_clamp`, else `$panic` |
| `uninitialized_*` | see [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) | n/a | yes | |
| ranges `fold_left`, `fold_right`, `fold_left_first`, `fold_right_last`, `fold_left_with_iter` | `O(n)` | n/a | no | identical to `fold`/`rfold`/`reduce` consumers |
| `iota` | `O(n)` | n/a | no | numeric section |

Comparator contract: every comparison argument must be a strict weak ordering (`irreflexive`, `transitive`, equivalence transitive). A violating comparator is a logic error: memory-safe (no out-of-bounds, no double drop), the result order is unspecified, and the debug profile may report `ERR_ITER_BAD_COMPARATOR`. Floats are not `Comparable`; use `total_cmp` or `OrderedFloat`.

## 4.5 Worked example: policy-aware pipeline

```vetra
$async $fn:"normalise_and_rank"(Vector[f32] samples) -> Result[Vector[u32], IterError] {
    $var: f32 mean <- reduce(par, samples.begin(), samples.end(), 0.0f32).await? / samples.len() as f32;
    transform(par_unseq, samples.begin(), samples.end(), samples.begin(), $lambda(x): x - mean).await?;
    $var: Vector[u32] order <- Vector[u32]::with_capacity(samples.len());
    order.resize(samples.len(), 0u32);
    iota(order.begin(), order.end(), 0u32);
    # sort indices by value, stable so equal samples keep input order
    stable_sort_by_key(par, order.begin(), order.end(), $lambda(i): OrderedFloat[f32]::new(samples[*i as u64])).await?;
    $ret Ok(order);
}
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

## 5.1 Numeric algorithm details

| Function | Precondition on `binop` | Order / determinism | Overflow behaviour | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `accumulate(first, last, init, binop)` | none | strict left-to-right | per `binop` (integers `$panic` in debug, wrap only with explicit `wrapping_add`) | |
| `reduce(pol, first, last, init, binop)` | associative **and** commutative | unspecified under `par*` | as above | `reduce_ordered` is the deterministic variant |
| `transform_reduce(pol, f1, l1, f2, init, reduce_op, transform_op)` | `reduce_op` associative + commutative | unspecified under `par*` | | default ops: `+`, `*` (dot product); 1-range form with unary transform |
| `inclusive_scan` / `exclusive_scan` (+ `transform_*`) | associative (not necessarily commutative) | result independent of policy for integers; float result may differ in last ulps | | work-efficient two-pass parallel prefix; `unseq` lowers to in-register Hillis-Steele then carry propagation |
| `adjacent_difference(first, last, out, binop)` | none | `out[0] = in[0]`, `out[i] = binop(in[i], in[i-1])` | | `out` may alias `in` exactly (in-place) |
| `partial_sum` | none | sequential | | alias of `inclusive_scan(seq, ...)` |
| `inner_product(f1, l1, f2, init, op1, op2)` | none | sequential left-to-right | | `transform_reduce` is the parallel form |
| `iota(first, last, v)` | `T: Incrementable` | | integer overflow `$panic` in debug | |
| `gcd(m, n)` / `lcm(m, n)` | `T: Integral` (not `bool`) | | `lcm` overflow -> `Err` via `checked_lcm`, `$panic` otherwise | operators `/*` and `*/` are the same functions on integers (constants-and-operators doc) |
| `midpoint(a, b)` | `T` integral, floating-point or pointer | | never overflows; integers round toward `a`, pointers must lie in the same allocation | |
| `lerp(a, b, t)` | floats | exact at `t == 0` and `t == 1`, monotonic | | defined in `$std::math`, re-exported here for `<numeric>` parity |
| `add_sat`, `sub_sat`, `mul_sat`, `div_sat`, `saturate_cast` (C++26 `<numeric>`) | integers | | clamp to `MIN`/`MAX` | in [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) as `saturating_cast` family |

`gcd(0, 0) == 0`, `lcm(0, x) == 0`; for signed `T`, `gcd(T::MIN, 0)` and `lcm` of `T::MIN` are unrepresentable: they return `Err(ERR_ITER_NUMERIC_OVERFLOW)` from the `checked_*` forms and `$panic` otherwise.

```vetra
# Worked example: parallel histogram prefix (CDF) of 8-bit pixels, deterministic.
$async $fn:"cdf_of_image"(&[u8] pixels) -> Result[$arr[u64, 256], IterError] {
    $var: $arr[u64, 256] hist <- [0u64; 256];
    for (p in pixels.iter()) { hist[*p as u64] <- hist[*p as u64] + 1u; }
    $var: $arr[u64, 256] cdf <- [0u64; 256];
    inclusive_scan(par_unseq, hist.begin(), hist.end(), cdf.begin()).await?;     # integer scan: policy-independent result
    $assert(cdf[255] == pixels.len());
    $ret Ok(cdf);
}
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
    $trait: { FusedIterator, DoubleEndedIterator, ExactSizeIterator, IntoIterator, FromIterator, Extend, OutputIterator, ExecutionPolicy },
    $enum:  { ExecutionPolicyKind, IterError },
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

## 8.1 Mathematical & Iterator Edge Cases

- **`accumulate` vs `reduce`**: `accumulate` evaluates strictly left-to-right (`O(N)` sequential), preserving floating-point non-associativity. `reduce(par, ...)` may reorder and tree-reduce chunks in any order; the binary operator MUST be associative and commutative.
- **`midpoint(a, b)`**: never overflows `T::MAX` or underflows `T::MIN`; rounds half-way cases toward `a` (integers) and avoids overflow/underflow near `DBL_MAX`/`DBL_MIN` (floats).
- **`gcd` / `lcm`**: `gcd(0, 0) == 0`; `lcm(0, x) == 0`; negative signed inputs take absolute value in wider unsigned arithmetic (`ERR_ITER_NUMERIC_OVERFLOW` from `checked_lcm`/`checked_gcd`).
- **`unique` / `remove_if`**: compacts surviving elements to the front and returns the new logical `end` iterator without shrinking container capacity; callers must call `vec.truncate(new_end)` to drop trailing elements.
- **`advance` / `next` / `prev`**: `O(1)` for `RandomAccessIteratorTag` / `ContiguousIteratorTag`, `O(|n|)` for `Forward` / `Bidirectional`; passing negative `n` to a `ForwardIteratorTag` is a compile-time concept error (`ERR_ITER_CATEGORY_UNSUPPORTED`).

## 8.2 Error codes (`IterError`)

The legacy `ERR_ITER_001`-`ERR_ITER_006` ids are replaced by the registered enum below (band `E13300..E13319`, inside the core-std block `E13000`-`E13999`; registry row logged as `R2-C3-01`). Compile-time concept violations are diagnostics, not runtime codes (`E1000` range: unsatisfied trait bound; the legacy `ERR_ITER_001` for forward-only `advance(-n)` is such a compile-time diagnostic and also exists as a runtime variant for the dynamic path).

```vetra
@error_band("E13300..E13319")
$enum: IterError : u16 {
    ERR_ITER_CATEGORY_UNSUPPORTED = 13300,   # legacy ERR_ITER_001
    ERR_ITER_UNSORTED_INPUT       = 13301,   # legacy ERR_ITER_002 (binary_search/merge/set_* on unsorted input, debug profile)
    ERR_ITER_NUMERIC_OVERFLOW     = 13302,   # legacy ERR_ITER_003 (lcm/gcd/iota/sum overflow)
    ERR_ITER_CLAMP_BOUNDS         = 13303,   # legacy ERR_ITER_004 (lo > hi)
    ERR_ITER_WORKER_FAULT         = 13304,   # legacy ERR_ITER_005 (worker $routine panicked under par/par_unseq)
    ERR_ITER_INVALIDATED          = 13305,   # legacy ERR_ITER_006 (dynamic/FFI path: container reallocated)
    ERR_ITER_LENGTH_MISMATCH      = 13306,   # try_zip_eq
    ERR_ITER_BAD_COMPARATOR       = 13307,   # debug detection of a non-strict-weak ordering
    ERR_ITER_EMPTY                = 13308,   # exactly_one/reduce-with-checked on empty input
    ERR_ITER_MULTIPLE             = 13309,   # exactly_one/at_most_one with more than one element
    ERR_ITER_CANCELLED            = 13310    # par* handle dropped before completion (observed only through try_join)
}
```

| Variant | Raised by | Returns / panics |
| :--- | :--- | :--- |
| `ERR_ITER_CATEGORY_UNSUPPORTED` | `advance`/`prev` with negative `n` on a forward iterator, `sort` over a non-random-access iterator (dynamic path) | compile error on the static path; `Err` on the dynamic path |
| `ERR_ITER_UNSORTED_INPUT` | `binary_search`, `lower_bound`, `merge`, `set_*`, `includes` (debug) | `$panic` in debug; no check in `$release` (logic error, memory-safe) |
| `ERR_ITER_NUMERIC_OVERFLOW` | `checked_lcm`, `checked_sum`, `iota` past `T::MAX` | `Result` |
| `ERR_ITER_CLAMP_BOUNDS` | `try_clamp(v, lo, hi)` with `lo > hi` | `Result`; `clamp` `$panic`s |
| `ERR_ITER_WORKER_FAULT` | `par*` closure panicked | handle completes with `Err` |
| `ERR_ITER_INVALIDATED` | iterator dereferenced after container growth, dynamic path | `Result` |
| `ERR_ITER_LENGTH_MISMATCH` | `try_zip_eq` | `Result` |
| `ERR_ITER_BAD_COMPARATOR` | sort family in debug when `cmp(a, a) != Equal` or a 3-cycle is observed | `$panic` (debug only) |
| `ERR_ITER_EMPTY`, `ERR_ITER_MULTIPLE` | `try_exactly_one` | `Result` |
| `ERR_ITER_CANCELLED` | `try_join` on a cancelled `par*` handle | `Result` |

## 8.3 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `seq` / `unseq` run on the calling thread; `par` / `par_unseq` require element access and user predicates/operators to be `Sync` and free of data races across disjoint subranges.
- **`MoveIterator`**: dereferencing moves ownership out of the source range; source elements are left in a moved-from state and not double-dropped.

| Feature | C | C++20 | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Iterator adaptors | – | `<iterator>` | `itertools` | `Iterator` adaptors | `Iterator` | `$std::iter` |
| Sequence algorithms | `qsort` / `bsearch` | `<algorithm>` | `sorted`, `bisect` | `slice` / `Iterator` | `Collections`, `Arrays` | `$std::algorithms::ops` |
| Prefix scans / gcd | – | `<numeric>` | `itertools.accumulate`, `math.gcd` | `scan`, `num::integer` | `Arrays.parallelPrefix` | `inclusive_scan` (`+++`), `gcd` (`/*`) |
| Execution policies | – | `<execution>` (`par_unseq`) | `multiprocessing` | `rayon` | `parallelStream` | `seq`, `unseq`, `par`, `par_unseq` |

## 8.6 Test & Benchmark Guidance

- **Differential policy tests**: assert `sort(seq, ...)` == `sort(par_unseq, ...)` and `inclusive_scan(seq, ...)` == `inclusive_scan(par_unseq, ...)` across sizes `0, 1, 15, 16, 17, 4096, 1_000_000`.
- **Edge-value tests**: test `midpoint(i64::MAX, i64::MAX - 2)` and `gcd(0, 0)` for zero overflow.

## 8.4 Migration table: C / C++ / Java / Python / Rust to Vetra

| Upstream | Symbol | Vetra | Status |
| :--- | :--- | :--- | :--- |
| C | `qsort`, `bsearch`, `qsort_s`, `lfind`, `lsearch` | `sort`/`sort_by`, `binary_search`, `find` (type-safe, no `void*`/callback ABI) | mapped |
| C++ `<iterator>` | `advance`, `distance`, `next`, `prev`, `begin/end/rbegin/cbegin/size/empty/data`, `reverse_iterator`, `move_iterator`, `back_insert_iterator`, `front_insert_iterator`, `insert_iterator`, `istream_iterator`, `ostream_iterator`, `istreambuf_iterator`, `counted_iterator`, `common_iterator`, `default_sentinel`, `unreachable_sentinel`, `basic_const_iterator` | Section 2/2.2: `ReverseIterator`, `MoveIterator`, `BackInsertIterator`, `FrontInsertIterator`, `InsertIterator`, `lines`/`bytes` stream sources (ASYNC), `DefaultSentinel`, `UnreachableSentinel`, `CountedIterator` via `take(n)`; `basic_const_iterator` = `iter()` over `&T` | mapped / N-A (`istream_iterator` is replaced by ASYNC stream sources) |
| C++ `<ranges>` | `views::iota/take/drop/filter/transform/reverse/split/lazy_split/join/join_with/elements/keys/values/enumerate/zip/zip_transform/adjacent/adjacent_transform/slide/chunk/chunk_by/stride/repeat/cartesian_product/take_while/drop_while/counted/common/as_const/as_rvalue/single/empty`, `ranges::to` | `iota`, `take`, `skip`, `filter`, `map`, `rev`, `split`, `flatten`, `intersperse`, `enumerate`, `zip`, `windows`, `chunks`, `chunk_by`, `step_by`, `repeat`, `product`, `collect[C]` (see 2.2/2.3) | mapped |
| C++ `<algorithm>` | all non-modifying, modifying, partitioning, sorting, binary search, set, heap, min/max, permutation algorithms incl. `ranges::` variants and projections | Section 4/4.1 | covered/added |
| C++ `<numeric>` | `accumulate`, `inner_product`, `adjacent_difference`, `partial_sum`, `iota`, `reduce`, `transform_reduce`, `*_scan`, `gcd`, `lcm`, `midpoint`, `lerp`, saturating ops | Section 5/5.1 | covered/added |
| C++ `<execution>` | `seq`, `par`, `par_unseq`, `unseq`, `execution::sender`-based schedulers (P2300) | Section 3/3.1; senders map to `$handle[T]` + `$tc` | mapped |
| Java | `Iterator`, `ListIterator`, `Spliterator`, `Iterable`, `Stream`/`IntStream`/`LongStream`/`DoubleStream`, `Collectors`, `Collections.sort/binarySearch/shuffle/reverse/rotate/swap/fill/frequency/disjoint/nCopies/max/min`, `Arrays.sort/parallelSort/parallelPrefix/binarySearch/fill/setAll/equals/mismatch/compare` | `Iterator`/`DoubleEndedIterator` (`ListIterator` = `CursorMut`), `Spliterator` = chunking of `par_*` (not exposed), 2.3-2.4 collectors, 4.1 algorithms | mapped |
| Python | `iter`, `next`, `enumerate`, `zip`, `map`, `filter`, `reversed`, `sorted`, `min`, `max`, `sum`, `any`, `all`, `itertools.*` (all 20 functions), `functools.reduce`, `heapq.merge`, `bisect.*`, `statistics` scan helpers | 2.3-2.4 | covered |
| Rust | `Iterator` (all provided methods), `DoubleEndedIterator`, `ExactSizeIterator`, `FusedIterator`, `Peekable`, `slice::{sort*, binary_search*, chunks*, windows, rotate_*, split*, select_nth_unstable, partition_point}`, `itertools` crate (adaptors listed in 2.3), `rayon::prelude`, `num_integer::{gcd, lcm}` | 2.1-2.4, 4.1, 3.1 | covered |

| Not provided | Reason |
| :--- | :--- |
| C++ `std::sort` on `std::list`/forward iterators | not random access; use `$linked_list::sort` or collect to `Vector` |
| C++ `std::execution::sender` pipelines as a separate model | Hyper-Async `$handle[T]` + `$tc` already is the sender/receiver model |
| Java `Stream.parallel()` common-pool implicit sharing | explicit `par_*` / `par` policy with named worker pool avoids hidden global state |
| Python generator `send()`/`throw()` | generators are `$iter[T]` pull-only; two-way coroutines are `$routine` + channels |
| Rust `Iterator::by_ref` lifetimes beyond borrow rules | covered by borrow checker (`by_ref()` exists) |

## 8.5 Tests and benchmarks (`$test:` / `$bench:`)

```vetra
$test: "sort_policies_agree" {
    for (n in [0u64, 1u64, 15u64, 16u64, 17u64, 4096u64, 1_000_000u64]) {
        $var: Vector[u64] a <- pseudo_random_vec(n, 42u);
        $var: Vector[u64] b <- a.clone();
        sort(seq, a.begin(), a.end());
        sort(par_unseq, b.begin(), b.end()).await_blocking_in_test();
        $assert(a == b);
    }
}

$test: "stable_sort_preserves_equal_key_order" {
    $var: Vector[(u8, u32)] v <- Vector[(u8, u32)]::from_slice(&[(1u8, 0u32), (0u8, 1u32), (1u8, 2u32), (0u8, 3u32)]);
    stable_sort_by_key(&mut v, $lambda(p): p.0);
    $assert(v == Vector[(u8, u32)]::from_slice(&[(0u8, 1u32), (0u8, 3u32), (1u8, 0u32), (1u8, 2u32)]));
}

$test: "scan_matches_sequential_for_all_policies" {
    $var: Vector[i64] d <- Vector[i64]::from_iter(1i64..=5000i64);
    $var: Vector[i64] s1 <- Vector[i64]::with_capacity(5000u); s1.resize(5000u, 0i64);
    $var: Vector[i64] s2 <- s1.clone();
    inclusive_scan(seq, d.begin(), d.end(), s1.begin());
    inclusive_scan(par_unseq, d.begin(), d.end(), s2.begin()).await_blocking_in_test();
    $assert(s1 == s2);
}

$test: "midpoint_no_overflow_and_gcd_zero" {
    $assert(midpoint(i64::MAX, i64::MAX - 2i64) == i64::MAX - 1i64);
    $assert(gcd(0i64, 0i64) == 0i64);
    $assert(lcm(0u32, 7u32) == 0u32);
}

$test: "par_panic_surfaces_as_worker_fault" {
    $var: Vector[u32] v <- Vector[u32]::from_iter(0u32..100000u32);
    $var: Result[$void, IterError] r <- for_each(par, v.begin(), v.end(), $lambda(x): if (*x == 77777u32) { $panic("boom"); }).await_blocking_in_test();
    $assert(r == Err(IterError::ERR_ITER_WORKER_FAULT));
}

$bench: "inclusive_scan_par_unseq_64mi"(iterations: 20, warmup: 3) {
    $var: Vector[i64] d <- Vector[i64]::with_capacity(1u << 26); d.resize(1u << 26, 1i64);
    $var: Vector[i64] o <- d.clone();
    inclusive_scan(par_unseq, d.begin(), d.end(), o.begin()).await_blocking_in_test();
    black_box(&o);
}

$bench: "sort_u64_1m_random"(iterations: 50, warmup: 5) {
    $var: Vector[u64] a <- pseudo_random_vec(1_000_000u, 7u);
    sort(seq, a.begin(), a.end());
    black_box(&a);
}
```

> **PENDING CONVENTION (R2-C3-02)**: a test-only blocking wait on `$handle[T]` is not defined in `docs/conventions/` (C: `pthread_join`; C++: `std::future::get`; Java: `CompletableFuture.join`; Python: `asyncio.run`/`Future.result`; Rust: `futures::executor::block_on`). Proposed form: `$test`/`$bench` bodies may call `h.await_blocking_in_test()`; rejected (E-class diagnostic) outside `$test`/`$bench`.

`await_blocking_in_test()` is the `$test`-only adaptor that drives the `$handle` to completion on the test scheduler (tests are the one place a blocking wait is allowed; production code uses `.await`). Property tests additionally check: `sort` output is a permutation of the input and non-decreasing; `stable_sort` equals `sort_by_key` with the original index as tie-break; `partition_point` agrees with a linear scan; `reduce(par)` equals `accumulate` for associative integer ops; comparator-violation detection only triggers in debug.



## Additional source libraries: iteration utils (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `more-itertools` | extra iterator recipes (chunked, windowed, partition) | iterators and algorithms module recipes |
| `toolz` | functional helpers (pipe, compose, groupby) | functional dataclasses and iterators modules |
| `lodash-es` | utility functions for collections | iterators and algorithms module (map, filter, groupBy, chunk, uniq) |
| `es-toolkit` | modern utility functions | same |
| `samber/lo` | generic helpers over slices for Go | same |
