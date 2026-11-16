# OPERATOR FUNCTIONS LIBRARY ($std::operator_funcs)

- **NOTE**: Covers Python `operator` (public constants, functions, classes only). Pure `COMPUTE`: no blocking, no allocation except where a returned container is built.
- **NOTE**: Snake_case, no dunder aliases (`__add__` style names are not exported), no digits/hyphens in Vetra identifiers. Names that collide with Vetra keywords or carry a trailing underscore get a readable spelling (section 2.1).

## 1. Purpose and dependencies

Operators as first-class function values for use with `map`, `sort` keys, `reduce`, `fold`. Depends on `std-utilities-library.md` (`Fn`, `Option`), `std-routines-library.md` (callable adapters), `std-concepts-and-traits-library.md` (`Add`, `Sub`, `Ord`, `Eq`, `Index`, `Contains`), `std-iterators-and-algorithms-library.md` (`Iterator`). Float-dependent members (`truediv` on floats) follow the float gate of `std-numerics-library.md`.

## 2. Python-to-Vetra mapping

Generic parameters are bound by the matching trait (`T: Add[T, R]` etc.); a missing impl is a compile error, not a runtime error.

### 2.1 Comparison and logic

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `lt(a,b)` `le` `eq` `ne` `ge` `gt` | `op_lt[T: Ord](&T a, &T b) -> bool`; `op_le op_ge op_gt`; `op_eq op_ne[T: Eq]` | |
| `not_(a)` | `op_not[T: Truthy](&T a) -> bool` | |
| `truth(a)` | `op_truth[T: Truthy](&T a) -> bool` | |
| `is_(a,b)` `is_not(a,b)` | `op_is[T](&T a, &T b) -> bool`; `op_is_not` | identity = same address |
| `is_none(a)` `is_not_none(a)` | `op_is_none[T](&Option[T] a) -> bool`; `op_is_not_none` | |

### 2.2 Arithmetic and bitwise

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `abs(a)` | `op_abs[T: Abs[R], R](T a) -> R` | |
| `add(a,b)` `sub` `mul` | `op_add[T: Add[U, R], U, R](T a, U b) -> R`; `op_sub`, `op_mul` | integer overflow follows the checked-arithmetic policy of std-math |
| `truediv(a,b)` | `op_truediv[T: Div[U, R], U, R](T a, U b) -> R` | float gate; integer operands use `Rational` |
| `floordiv(a,b)` | `op_floordiv[T: FloorDiv[U, R], U, R](T a, U b) -> Result[R, OperatorError]` | `ERR_OP_DIV_BY_ZERO` |
| `mod(a,b)` | `op_mod[T: Rem[U, R], U, R](T a, U b) -> Result[R, OperatorError]` | sign follows divisor, as Python |
| `pow(a,b)` | `op_pow[T: Pow[U, R], U, R](T a, U b) -> Result[R, OperatorError]` | |
| `matmul(a,b)` | `op_matmul[T: MatMul[U, R], U, R](T a, U b) -> R` | |
| `neg(a)` `pos(a)` | `op_neg[T: Neg[R], R](T a) -> R`; `op_pos` | |
| `inv(a)` `invert(a)` | `op_invert[T: BitNot[R], R](T a) -> R` | `op_inv` alias |
| `and_` `or_` `xor` | `op_bit_and[T: BitAnd[U, R], U, R](T a, U b) -> R`; `op_bit_or`; `op_bit_xor` | |
| `lshift` `rshift` | `op_lshift[T: Shl[U, R], U, R](T a, U b) -> Result[R, OperatorError]`; `op_rshift` | negative or oversize count: `ERR_OP_BAD_SHIFT` |
| `index(a)` | `op_index[T: ToIndex](T a) -> int64` | |

### 2.3 Sequence and mapping

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `concat(a,b)` | `op_concat[S: Concat[R], R](S a, S b) -> R` | |
| `contains(a,b)` | `op_contains[C: Contains[T], T](&C a, &T b) -> bool` | |
| `countOf(a,b)` | `op_count_of[C: Iterable[T], T: Eq](&C a, &T b) -> uint64` | |
| `indexOf(a,b)` | `op_index_of[C: Iterable[T], T: Eq](&C a, &T b) -> Result[uint64, OperatorError]` | `ERR_OP_NOT_FOUND` |
| `getitem(a,b)` | `op_get_item[C: Index[K, V], K, V](&C a, K k) -> Result[V, OperatorError]` | `ERR_OP_KEY_ERROR` / `ERR_OP_INDEX_RANGE` |
| `setitem(a,b,c)` | `op_set_item[C: IndexMut[K, V], K, V](&mut C a, K k, V v) -> Result[void, OperatorError]` | |
| `delitem(a,b)` | `op_del_item[C: IndexDel[K], K](&mut C a, K k) -> Result[void, OperatorError]` | |
| `length_hint(obj, default)` | `op_length_hint[T](&T obj, uint64 default_hint) -> uint64` | uses `len`, then `size_hint` lower bound, else default |
| `call(obj, *args, **kw)` | `op_call[F: Callable[A, R], A, R](F f, A args) -> R` | args as one tuple |

### 2.4 In-place forms

Python in-place forms return the (possibly mutated) left operand; Vetra mutates through `&mut` and returns `void`.

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `iadd` `isub` `imul` `imatmul` `itruediv` `ifloordiv` `imod` `ipow` | `op_iadd[T: AddAssign[U], U](&mut T a, U b) -> void`; `op_isub op_imul op_imatmul op_itruediv op_ifloordiv op_imod op_ipow` | fallible forms (`ifloordiv imod ipow`) return `Result[void, OperatorError]` |
| `iand` `ior` `ixor` `ilshift` `irshift` | `op_ibit_and op_ibit_or op_ibit_xor op_ilshift op_irshift` | |
| `iconcat` | `op_iconcat[S: ExtendAssign](&mut S a, &S b) -> void` | |

### 2.5 Classes

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `itemgetter(item, ...)` | `$class: "ItemGetter"[C, K, V] { $fn:"new"(slice[K] keys) -> ItemGetter; $method:"call"(&C c) -> Result[V, OperatorError]; $method:"call_multi"(&C c) -> Result[$list[V], OperatorError]; }` | one key returns the value, several keys return a tuple (`call_multi`) |
| `attrgetter(attr, ...)` | `$class: "FieldGetter"[T, V] { $fn:"new"(slice[str] paths) -> FieldGetter; $method:"call"(&T o) -> Result[V, OperatorError]; }` | dotted paths resolved against a compile-time field table (`$struct`/`$cls` reflection descriptor); unknown field: `ERR_OP_NO_FIELD`; no runtime reflection on opaque types |
| `methodcaller(name, *args, **kw)` | `$class: "MethodCaller"[T, A, R] { $fn:"new"(str name, A args) -> MethodCaller; $method:"call"(&mut T o) -> Result[R, OperatorError]; }` | dispatch through the type's method table; missing method: `ERR_OP_NO_METHOD` |

Python dunder aliases (`__lt__`, `__add__`, ...) and `__all__` are not exported. The module has no public variables.

## 3. Error band

Band `OperatorError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_OP_DIV_BY_ZERO` | `op_floordiv`, `op_mod`, in-place forms |
| `ERR_OP_BAD_SHIFT` | negative or width-exceeding shift count |
| `ERR_OP_NOT_FOUND` | `op_index_of` miss |
| `ERR_OP_KEY_ERROR` | `op_get_item` / `op_del_item` missing key |
| `ERR_OP_INDEX_RANGE` | index outside a slice/list |
| `ERR_OP_NO_FIELD` | `FieldGetter` path not in descriptor |
| `ERR_OP_NO_METHOD` | `MethodCaller` name not in method table |
| `ERR_OP_OVERFLOW` | `op_pow` or shift result exceeds the type |

## 4. Decisions

| Item | Decision |
| :--- | :--- |
| dunder aliases | not exposed |
| `attrgetter` on arbitrary objects | restricted to types with a compile-time field descriptor |
| `is_` on small values | compares addresses of the referenced slots, never value-interned |
| `index` on floats | compile error (no `ToIndex` for float) |

## 5. Examples

```vetra
$var: $list[int64] xs <- [3, 1, 2];
sort_by_key(&mut xs, op_neg);                      # descending
$var: int64 total <- fold(xs.iter(), 0, op_add);
$var: ItemGetter[$list[int64], uint64, int64] g <- ItemGetter::new([1u]);
assert_eq(g.call(&xs).unwrap(), 2);
```

## 6. Tests

1. Every comparison/logic function over int64, str, Option.
2. Arithmetic and bitwise parity table against fixed known answers (including negative floor division and modulo).
3. Shift errors, division by zero, `op_pow` overflow.
4. `op_count_of`, `op_index_of` hit/miss, `op_get_item`/`op_set_item`/`op_del_item` on list and map.
5. `op_length_hint` with len, size hint, and default.
6. In-place forms mutate the operand and fallible forms report errors.
7. `ItemGetter` single and multi key; `FieldGetter` nested path; `MethodCaller` with and without arguments; unknown names.
