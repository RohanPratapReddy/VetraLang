# operator_funcs: status

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 2.1 comparison, logic, identity | subset | int64/uint64, slice identity, generic `op_lt_by/le_by/eq_by` with a `less` closure |
| 2.2 arithmetic, bitwise | subset | int64; `op_truediv`, `op_truediv_f`, `op_matmul` (float64, n by n) in `dynamic`; `op_pow` non-negative exponent |
| 2.3 sequence, mapping | subset | `&[int64]` only; `op_call` blocked (callables) |
| 2.4 in-place | subset | value returning forms |
| 2.5 classes | subset | `ItemGetter`; field getter and method caller as closure calls `op_field_getter_call[T, R]`, `op_method_caller_call[T, A, R]` |

Rigorous tests later: overflow edges, all sign combinations, `i64` min, shifts at 62/63.
