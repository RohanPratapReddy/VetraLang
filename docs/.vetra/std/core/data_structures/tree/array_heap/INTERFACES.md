# tree/array_heap

Heaps stored in a flat caller slice (doc section 36).

`dary.vtra` - `DAryHeap[T, D]` generic over any ordered element type (instances named explicitly, e.g. `dary_push[int64]`, `dary_pop[float64]`); state `st` = element count and arity (runtime, because the language has no const generic parameter with a default).

| Function | Meaning |
| :--- | :--- |
| `dary_new_min(st, d)` | `new_min`: count 0, arity d (>= 2 else `ERR_TREE_INVALID_PARAM`) |
| `dary_push[T](h, st, x)` | 0, `ERR_TREE_CAPACITY_EXCEEDED` or `ERR_TREE_INVALID_PARAM` (state not initialised); sift up by moving the hole |
| `dary_pop[T](h, st)` | `Result[T, int64]`: `Ok(min)` or `Err(ERR_TREE_EMPTY)` |
| `dary_peek[T](h, st)` | `Option[T]` |
| `dary_verify[T](h, st)` | 0 or `ERR_TREE_NOT_SORTED` |

The int64 d-ary heap with in-place decrease key and heap sort stays in `heap/d_ary` (`heap_push`, `heap_pop`, `heap_decrease`).

`min_max.vtra` - `MinMaxHeap` (Atkinson, Sack, Santoro, Strothotte) over int64 in a slice with element count `*n`: `minmax_push`, `minmax_peek_min`, `minmax_peek_max`, `minmax_pop_min`, `minmax_pop_max`, `minmax_verify` (min levels not above any descendant, max levels not below). Status 0, `ERR_TREE_CAPACITY_EXCEEDED` or `ERR_TREE_EMPTY`; popped values come back through `out`. Doc `push`, `pop_min`, `pop_max` map to those.
