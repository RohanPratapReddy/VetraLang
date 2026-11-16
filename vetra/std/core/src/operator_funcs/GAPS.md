# operator_funcs: status

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 2.1 comparison, logic, identity | subset | int64/uint64 and slice identity; generic `T: Ord/Eq/Truthy` and `Option` need generics |
| 2.2 arithmetic, bitwise | subset | int64 only; `op_truediv` and `op_matmul` blocked (floats, generics); `op_pow` non-negative exponent |
| 2.3 sequence, mapping | subset | `&[int64]` only; `op_call` blocked (callables) |
| 2.4 in-place | subset | value returning forms |
| 2.5 classes | subset | `ItemGetter` built; `FieldGetter`, `MethodCaller` stubs (`OP_ERR_NO_FIELD/NO_METHOD`) need descriptors and closures |

Rigorous tests later: overflow edges, all sign combinations, `i64` min, shifts at 62/63.
