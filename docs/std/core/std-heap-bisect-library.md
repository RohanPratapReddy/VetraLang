# HEAP QUEUE & BISECTION LIBRARY ($std::heap_bisect)

- **NOTE**: Covers Python `heapq` and `bisect` (public constants, functions, classes only). Pure `COMPUTE`: no blocking, no allocation beyond the caller's container, wait-free.
- **NOTE**: Snake_case, no dunder names. Comparison uses `T: Ord`; the `key` parameter is `Option[Fn[(&T) -> K]]` with `K: Ord`.

## 1. Purpose and dependencies

Binary min-heap operations over a mutable slice and binary search/insertion into sorted slices. Depends on `std-algorithms-library.md` (`make_heap`, `push_heap`, `pop_heap`, `lower_bound`, `upper_bound`) and `std-iterators-and-algorithms-library.md` (`Iterator`). `heapq` is a min-heap (algo heaps are max-heaps); every function here is defined on the min order and implemented with the inverted comparator.

## 2. Python-to-Vetra mapping

### 2.1 heapq (functions)

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `heappush(heap, item)` | `heap_push[T: Ord](&$list[T] heap, T item) -> void` | `O(log n)` |
| `heappop(heap)` | `heap_pop[T: Ord](&$list[T] heap) -> Result[T, HeapBisectError]` | `ERR_HEAP_EMPTY` when empty |
| `heappushpop(heap, item)` | `heap_push_pop[T: Ord](&$list[T] heap, T item) -> T` | push then pop, one sift |
| `heapreplace(heap, item)` | `heap_replace[T: Ord](&$list[T] heap, T item) -> Result[T, HeapBisectError]` | pop then push; `ERR_HEAP_EMPTY` |
| `heapify(x)` | `heapify[T: Ord](&[T] x) -> void` | `O(n)` in place |
| `merge(*iterables, key, reverse)` | `heap_merge[T: Ord](slice[Iterator[T]] its, Option[Fn] key, bool reverse) -> Iterator[T]` | lazy k-way merge, stable |
| `nlargest(n, iterable, key)` | `n_largest[T: Ord](uint64 n, Iterable[T] it, Option[Fn] key) -> $list[T]` | descending order |
| `nsmallest(n, iterable, key)` | `n_smallest[T: Ord](uint64 n, Iterable[T] it, Option[Fn] key) -> $list[T]` | ascending order |
| `heappush_max` `heappop_max` `heappushpop_max` `heapreplace_max` `heapify_max` | `heap_push_max heap_pop_max heap_push_pop_max heap_replace_max heapify_max` | max-heap variants (public since Python 3.14) |
| `_heapify_max`, `_siftup`, `_siftdown` and other underscore names | none | internal, not public |

### 2.2 heapq (variables/classes)

No public variables or classes in Python. Vetra adds the typed wrapper:

```vetra
$class: "MinHeap"[T: Ord] {
    $fn:"new"() -> MinHeap[T];
    $fn:"from_slice"(&[T] s) -> MinHeap[T];          # heapify
    $method: "push"(T item) -> void;
    $method: "pop"() -> Result[T, HeapBisectError];
    $method: "peek"() -> Option[&T];
    $method: "len"() -> uint64;
    $method: "is_empty"() -> bool;
    $method: "into_sorted"() -> $list[T];
}
```

### 2.3 bisect (functions)

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `bisect_left(a, x, lo, hi, key)` | `bisect_left[T: Ord, K: Ord](&[T] a, K x, uint64 lo, Option[uint64] hi, Option[Fn[(&T) -> K]] key) -> Result[uint64, HeapBisectError]` | `ERR_BISECT_BAD_RANGE` if `lo > hi` or `hi > len`; `key` applies to elements only |
| `bisect_right(a, x, lo, hi, key)` | `bisect_right[...]` same shape | insertion point after equals |
| `bisect(a, x, ...)` | `bisect[...]` | alias of `bisect_right` |
| `insort_left(a, x, lo, hi, key)` | `insort_left[T: Ord, K: Ord](&$list[T] a, T x, uint64 lo, Option[uint64] hi, Option[Fn[(&T) -> K]] key) -> Result[void, HeapBisectError]` | key applied to `x` too, as Python |
| `insort_right(a, x, ...)` | `insort_right[...]` | |
| `insort(a, x, ...)` | `insort[...]` | alias of `insort_right` |

`bisect` has no public variables or classes.

## 3. Error band

Band `HeapBisectError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_HEAP_EMPTY` | pop/replace on an empty heap |
| `ERR_BISECT_BAD_RANGE` | `lo`/`hi` outside the slice |
| `ERR_HEAP_NOT_ORDERED` | debug check: slice is not a heap / not sorted when `--check-invariants` |

## 4. Decisions

| Item | Decision |
| :--- | :--- |
| underscore helpers (`_siftup` ...) | not exposed |
| `key` on `heap_*` push/pop | not supported (Python does not either); use `n_largest`/`n_smallest`/`heap_merge` for key use |
| mixed-type items | rejected at compile time by `T: Ord` |
| float elements | allowed only when the float gate is open; NaN ordering follows total order of std-numerics |

## 5. Examples

```vetra
$var: $list[int64] h <- $list::new();
heap_push(&h, 5); heap_push(&h, 1); heap_push(&h, 3);
assert_eq(heap_pop(&h).unwrap(), 1);
$var: $list[int64] a <- [1, 2, 4, 4, 9];
assert_eq(bisect_left(&a, 4, 0, None, None).unwrap(), 2);
assert_eq(bisect_right(&a, 4, 0, None, None).unwrap(), 4);
insort(&a, 5, 0, None, None);
```

## 6. Tests

1. `heap_push`/`heap_pop` returns sorted order for 1000 random items (fixed seed).
2. `heapify` equals push-all invariant; `heap_push_pop` and `heap_replace` edge cases (empty heap, smaller/larger item).
3. `n_largest`/`n_smallest` with `n` zero, over length, and with `key`; stability on ties.
4. `heap_merge` of three sorted iterators, with `reverse` and `key`.
5. `bisect_left/right` at both ends, duplicates, `lo`/`hi` bounds and `ERR_BISECT_BAD_RANGE`.
6. `insort_*` keeps the slice sorted and places equal items left/right of equals.
7. Max-heap variants mirror the min-heap results.
