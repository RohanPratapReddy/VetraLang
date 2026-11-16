# operator_funcs: interfaces

Facade `../operator_funcs.vtra`; import `$import: $sc::operator_funcs;`. Level 1, no allocation. Concrete subset: `int64` scalars and `&[int64]` slices (no generics or traits yet).

* Fallible forms return `int64` status (0 ok) and write through `*out`; codes `OP_ERR_*` 1 div by zero, 2 bad shift, 3 not found, 4 key error, 5 index range, 6 no field, 7 no method, 8 overflow.
* `compare`: `op_lt/le/eq/ne/ge/gt` (int64), `op_*_u` (uint64), `op_truth`, `op_not`, `op_is_slice`, `op_is_none(present)`.
* `arith`: add sub mul neg pos abs invert inv bit_and bit_or bit_xor index floordiv mod pow lshift rshift (floor semantics as Python).
* `sequence`: concat, count_of, contains, index_of, get_item, set_item, del_item, length_hint over `&[int64]`.
* `inplace`: `op_i*` return the new value (no mutable scalar reference); `op_iconcat` extends within capacity.
* `getters`: `ItemGetter` record + `op_item_getter_one/two/call`.

`dynamic` (level 8): `op_truediv(int64, int64, &float64)`, `op_truediv_f`, `op_matmul`, `op_lt_by`, `op_le_by`, `op_eq_by`, `op_field_getter_call`, `op_method_caller_call`, `op_item_at[T]`.
