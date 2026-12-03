# EXPRESSION LOWERING

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Reference: language reference chapter 6.
- **NOTE (notation)**: operations are named as in vbf/6. The lead word of an operation `op` with opcode `n` is `0x20_hhhhhh_010C0000 + n` (mirror, P-PY-20) unless a registry word is named. `frt_py_*` names are runtime imports (a `call` of a `FRIT` entity, preceded in the function run by its `0x83` word). **New** runtime names introduced by this set are marked (+) and listed in doc 13 Section 6.

## 1. Universal rules

| Rule | Statement |
| :--- | :--- |
| E-1 order | operands are evaluated left to right; every expression with effects is lowered to SSA in that order; no reordering across a possible raise |
| E-2 raise | an operation that can raise in Python lowers to a test plus a branch to the raise path (doc 7 Section 6), or to a runtime import that returns through the unwind edge of `invoke` |
| E-3 temporaries | every temporary that owns a resource is dropped on both the normal and the unwind edge |
| E-4 no undefined behaviour | checked arithmetic, bounds test before `gep.elem`, divisor test before division, `.def` shifts only after the count test |
| E-5 constants | constant folding is done only for operations whose result and failure are identical to CPython's (integer within width, binary64 without environment dependence, concatenation of string constants) |

## 2. Atoms

| Node | Lowering |
| :--- | :--- |
| `Constant` `None` | unit in result position; in a typed slot the `None` tag of `foption` |
| `Constant` bool | `iconst` `i1`, or `0x24` words `…2E`/`…2F` in operand position |
| `Constant` int | `iconst.8/16/32/64` (`0x20_…_010C0018`..`1B`); wider than 64 bits: `cref` of a `WIDEINT` constant (`…010C0014`), only where the static type is `int1k` or `big`; an `int64` context with an out-of-range literal is `ERR_PYL_CONSTANT_RANGE` |
| `Constant` float | `fconst` (`…010C0012`) with the exact bits |
| `Constant` complex | two `fconst`, `vec.build` |
| `Constant` str, bytes | `DATA` blob (UTF-8 or raw); `gaddr`/`cref` gives `(ptr, len)`; `str` constants also carry the code point count and, if not ASCII, the index table (doc 6 Section 5) |
| `Constant` `...` | singleton of its own type; only identity and `repr` |
| `Name` load | by symbol class (doc 2): SSA value; `load.n` from a cell; `gaddr`+`load.n` for a module variable; `cref` for a module constant; definite assignment test where needed |
| `Name` store / del | slot write; drop of the old owned value after the new one is evaluated; `del` clears the bound flag |
| parenthesised | no node |

## 3. Displays

| Node | Lowering |
| :--- | :--- |
| `Tuple` load | evaluate elements, `insert` into the struct; a tuple of constants goes to `CNST` (`agg`) |
| `List` | `frt_py_list_new`(+) with capacity hint, then `frt_py_list_grow` as needed and element `store`; `*it` elements: `frt_py_list_extend`(+) |
| `Set` | `frt_py_set_new`(+) and `frt_py_dict_op` (add); `*it` extends |
| `Dict` | `frt_py_dict_new`(+) and `frt_py_dict_op` (insert) in written order; duplicate keys: last value wins, first position kept; `**m` merges in order |
| empty `{}` | a dict |
| `Starred` in a display | as above; in a call or assignment see Sections 8 and doc 4 |

## 4. Comprehensions and generator expressions

| Node | Lowering |
| :--- | :--- |
| `ListComp` | inlined loop in the enclosing function with private iteration variables; pre-sized when the source has a known length and there is no `if`; loop shape hint `EMHT` idiom 1 |
| `SetComp`, `DictComp` | same with set add / dict insert; in a dict comprehension the key is evaluated before the value |
| unpacking comprehensions (3.15, PEP 798): `[*x for x in it]`, `{**d for d in ds}` | the element step is the extend or merge operation of Section 3 |
| nested `for` and `if` clauses | nested loops; only the outermost iterable is evaluated outside |
| `GeneratorExp` | a generator function (doc 7) whose parameter is the already created outermost iterator; if consumed immediately by a closed reducer (`sum`, `any`, `all`, `min`, `max`, `list`, `tuple`, `set`, `dict`, `sorted`, `join`) it is fused into a loop with the same early exit and no state struct |
| unpacking genexp `(*x for x in it)` | generator that yields each element of `x` in turn |
| async comprehensions | only inside `async def`; the loop awaits `__anext__` (doc 7) |

## 5. Operators

### 5.1 Unary

| Python | Static type | Lowering | Word identity |
| :--- | :--- | :--- | :--- |
| `+x` | numbers | value (bool becomes int by `zext`) | |
| `-x` | `int` | `neg` checked: `sub.ovf.s 0, x` | `…010C0026` |
| `-x` | `float` | `fneg` | `…010C006E` |
| `~x` | `int` | `not` | `0x20_…_00010000` (`$bnot`, E) |
| `not x` | any | truth test (Section 5.2), `xor 1` | `$bxor` |
| user class | | static call of the special method found by doc 5 | `call` |

### 5.2 Truth value

| Type | Test |
| :--- | :--- |
| `bool` | itself |
| `int` | `icmp.ne x, 0` (`$neq`) |
| `float` | `fcmp une x, 0.0` (NaN is true) |
| `str`, `bytes`, containers, `range` | length `!= 0` |
| `None`, `Optional[T]` | tag is not `None`, then the truth of `T` |
| class instance | `__bool__`, else `__len__() != 0`, else true; resolved statically |
| `NotImplemented` | refused (`TypeError` in the reference) |

### 5.3 Binary arithmetic on `int` (int64)

| Python | Lowering | Failure |
| :--- | :--- | :--- |
| `a + b`, `a - b`, `a * b` | `add.ovf.s`, `sub.ovf.s`, `mul.ovf.s`; these trap with reason `overflow` (2) on overflow | trap, reported as `OverflowError` at the unit boundary; not catchable inside the unit (DIFF-1: the reference has no exception here at all) |
| `a // b` | test `b == 0` → `ZeroDivisionError("division by zero")`; `sdiv.fl` (traps `overflow` for the minimum value divided by `-1`) | |
| `a % b` | zero test; if `b == -1` the result is 0 without dividing (`srem.fl` would trap for the minimum value, the reference gives 0); else `srem.fl` (sign of the divisor) | |
| `divmod(a, b)` | one zero test, both operations | |
| `a / b` | zero test; convert both with the correctly rounded integer-quotient rule: `frt_py_int_truediv`(+) (a direct `fcvt` pair is wrong above 2^53); when both are proven within ±2^53, `fcvt` + `fdiv` | |
| `a ** b` | `b < 0`: result type is `float`, so a statically unknown sign of a non-constant `b` requires a constant, a proven range, or annotation of the result; `b >= 0`: `frt_py_int_pow` (checked) | overflow |
| `pow(a, b, m)` | `frt_py_int_pow` with modulus form: refused until `frt_py_int_powmod`(+) exists | |
| `a << n` | `n < 0` → `ValueError("negative shift count")`; `n >= 64` and `a != 0`, or bits lost → overflow; else `shl.def` and check by shifting back | |
| `a >> n` | negative count raises; `n >= 64` gives `0` or `-1`; else `ashr.def` | |
| `a & b`, `a \| b`, `a ^ b` | `and`, `or`, `xor` | |
| `a @ b` | not defined for `int`: type error at translation | |

`bool` operands are `zext` to `i64`, except `&`, `|`, `^` of two bools which stay `i1`.

### 5.4 Binary arithmetic on `float`

| Python | Lowering |
| :--- | :--- |
| `+ - *` | `fadd`, `fsub`, `fmul` (registry `$add $sub $mul` with `float64`), strict header `02EA40` |
| `/` | test divisor `== 0.0` → `ZeroDivisionError("float division by zero")`; `fdiv` |
| `//`, `%`, `divmod` | `frt_py_divmod` float form: zero test; `fmod = frem(a, b)`; adjust so that the remainder has the sign of the divisor, `-0.0` rules as CPython `float_divmod` |
| `**` | `frt_py_float_pow`(+): CPython special cases (`0.0 ** -1` raises, `(-8) ** (1/3)` raises under DIFF-2, overflow raises `OverflowError`) |
| mixed `int`/`float` | the int converts: `fcvt` after the exactness test (`frt_py_int_to_float`(+) raising `OverflowError` is needed only for `int1k`/`big`) |
| overflow to infinity | `+ - *` produce `inf` as in the reference; `**` and math functions raise |

### 5.5 Other types

| Operands | `+` | `*` | other |
| :--- | :--- | :--- | :--- |
| `str`, `bytes` | `frt_py_str_concat`(+); chains of three or more become one builder | repetition `frt_py_str_repeat`(+), count `<= 0` gives empty | `%` formatting: only with a constant format, lowered to the formatter; otherwise refused |
| `list`, `tuple` | new container | repetition (elements are shared references, as in the reference) | `list += it` extends in place |
| `dict` | | | `\|`, `\|=` merge |
| `set` | | | `\| & - ^` through `frt_py_set_op`(+); result order: DIFF-3 |
| class instance | `__add__`, reflected `__radd__` of the right operand when the left returns `NotImplemented` or the right type is a subclass overriding it; resolved statically over the closed set | | `NotImplemented` is a compile time result tag, never a run time object |

### 5.6 In-place forms

`x op= y`: if the static type of `x` defines `__iop__`, call it and store its result; else evaluate `x op y` and store. The target's sub-expressions (`a[i()] += 1`, `o.f().n += 1`) are evaluated **once**.

### 5.7 Comparisons

| Form | Lowering |
| :--- | :--- |
| `== != < <= > >=` on numbers | `icmp.*` / `fcmp` (registry comparison words, doc 18 Section 4.1) |
| `int` with `float` | exact comparison: `frt_py_cmp_int_float`(+); a direct conversion is wrong above 2^53 |
| `str` | code point order: `frt_py_str_cmp`(+) (byte order of UTF-8 equals code point order, so `memcmp`-like comparison is exact) |
| containers | element-wise equality with the identity shortcut (`x is y` implies equal inside containers, which matters for NaN); ordering is lexicographic for sequences |
| class instances | `__eq__` etc. with reflection; default `==` is identity |
| chains `a < b < c` | `b` evaluated once; short circuit: second comparison only if the first is true |
| `is`, `is not` | `None`: tag test; managed references and objects: pointer comparison; `bool`: value; `int`, `str`, `float`, `tuple` identity is refused (`ERR_PYL_IDENTITY_OF_VALUE`) because the reference result depends on interning |
| `in`, `not in` | `str` substring (`frt_py_str_find`(+)), `range` arithmetic test, dict/set lookup, sequence scan with identity-or-equality, class `__contains__`, else iteration |

## 6. Boolean and conditional expressions

| Node | Lowering |
| :--- | :--- |
| `BoolOp` `and` / `or` | blocks with the **operand value** as result (`x or y` yields `x` or `y`, not a bool); the join type must exist (doc 2) |
| `IfExp` | `brif` with a join block parameter; `select` only when both arms are pure and cannot raise |
| `NamedExpr` | evaluate, store in the target of the containing function, yield the value |

## 7. Primaries

### 7.1 Attribute access

`o.name` resolves at translation time (doc 5 Section 3) into one of: field load (`gep.field.p`, `load.n`), method binding (closure over `o`, or direct call when immediately called), property call, class constant, module global, builtin method of a builtin type (closed table). An unresolvable name is `ERR_PYL_ATTRIBUTE_UNKNOWN`. `AttributeError` can still occur at run time only for fields that are conditionally assigned (bound flag).

`getattr(o, "lit")`, `setattr`, `hasattr` with a literal name are rewritten to the static form (`hasattr` to a constant or a bound-flag test). A runtime name is refused.

### 7.2 Subscription and slicing

| Receiver | `x[i]` | `x[a:b:c]` | store / delete |
| :--- | :--- | :--- | :--- |
| `list` | index adjust: `i < 0` → `i + len`; unsigned compare against `len`; `IndexError("list index out of range")`; `gep.elem`, `load` | `frt_py_list_slice`(+) copy | `x[i] = v` drop old element; `x[a:b] = it` `frt_py_list_splice`(+); `del` shifts |
| `tuple` fixed | constant index → `extract`; runtime index only for homogeneous tuples | new tuple, constant bounds for heterogeneous | |
| `str` | `frt_py_str_index` (code point) | `frt_py_str_slice`(+) | immutable: refused at translation |
| `bytes`, `bytearray`, `memoryview` | `bounds`, `load` `i8`, `zext` | view (`memoryview`) or copy | `bytearray` store with range check `0..255` |
| `dict` | `frt_py_dict_op` get; missing → `KeyError(key)` | | insert / delete |
| `range` | arithmetic | new `range` | |
| class | `__getitem__` etc. with a `slice` struct value | | `__setitem__`, `__delitem__` |
| type objects `list[int]` | annotation only; as a value refused | | |

Slice bounds follow `slice.indices`: clamp, negative adjust, step zero raises `ValueError`. Multiple subscripts `x[a, b]` pass a tuple.

## 8. Calls

### 8.1 Argument binding

Binding is done **at translation time** whenever the callee is statically known:

| Call feature | Rule |
| :--- | :--- |
| positional, keyword, defaults, positional-only `/`, keyword-only `*` | resolved to a fixed argument vector; evaluation order is source order, then values are placed |
| binding errors | translation error `ERR_PYL_CALL_BINDING` with the CPython message text |
| `f(*t)` | `t` a tuple of static length: expanded; `list` or unknown length: allowed only into `*args` of the callee (copied into a tuple), else refused |
| `f(**d)` | `d` a `TypedDict` or a display with constant keys: expanded; otherwise only into `**kwargs`, passed as a dict |
| callee `*args` | homogeneous `tuple[T, ...]`, or with `Unpack`/`TypeVarTuple` a monomorphised instance per arity |
| callee `**kwargs` | `dict[str, T]`, or a `TypedDict` struct with `Unpack` |

### 8.2 Callee kinds

| Callee | Lowering |
| :--- | :--- |
| module function | `call @fn` |
| bound method, final or no override | `call` with the receiver first |
| virtual method | load class id or table pointer, `call.ind` (`…010C00C1`) with a bounds test on the slot |
| closure or function value | `call.ind` with environment first |
| class (constructor) | allocation plus `__init__` (doc 5 Section 6) |
| instance with `__call__` | `call` of that method |
| builtin function | closed builtin table (Section 9) |
| C symbol imported from a C block of the same unit | marshal, call the `IMP_NATIVE` symbol (doc 11) |
| unknown (`Any`) | refused at L1/L2; under `vm_bridge` the whole function is L3 |

A call that can raise and has cleanup or a handler in scope uses `invoke` (`…010C0006`), otherwise `call`. A call in return position is **not** turned into `tailcall`: tracebacks and recursion depth are observable.

### 8.3 `super()`

Zero-argument `super().m(...)` inside a method is resolved statically from the MRO of the concrete receiver class. When one method body is shared by several subclasses whose MROs give different next targets, the method is specialised per receiver class (cooperative multiple inheritance), or `call.ind` through a per-class "next" slot is used.

## 9. Closed builtin table

| Builtin | Treatment |
| :--- | :--- |
| `abs min max sum any all len range enumerate zip reversed iter next sorted map filter divmod round pow hash id repr str ascii format int float bool complex bytes bytearray memoryview list tuple dict set frozenset frozendict slice object type isinstance issubclass callable chr ord hex oct bin print input open super property classmethod staticmethod getattr setattr hasattr delattr sentinel aiter anext` | lowered inline or through `frt_py_*` with the static types; `getattr` family only with literal names; `type(x)` only the one-argument form over the closed world; `id` and `hash` of objects with DIFF-4; `print`, `input`, `open` need capabilities (doc 9) |
| `eval exec compile __import__ globals locals vars dir breakpoint help` | refused (`ERR_TRANSLATE_LOWERING_FORBIDDEN`) |

| Selected rules | |
| :--- | :--- |
| `len` | `int64`, no overflow possible |
| `range` | struct `(start, stop, step)`; loops over a range lower to counted loops with no allocation |
| `enumerate`, `zip`, `map`, `filter`, `reversed` | fused into the consuming loop when consumed once; otherwise iterator structs; `zip(strict=True)` raises on unequal lengths |
| `sorted`, `list.sort` | `frt_py_sort_stable` with the key evaluated once per element in order |
| `round` | half to even; `round(x, n)` for floats through `frt_py_round` (decimal-correct) |
| `isinstance` | class id range or set test; unions and tuples of classes; runtime-checkable protocols only where the answer is static |
| `print` | `frt_py_print_write` (async class), the whole line formatted first |

## 10. `lambda`, `await`, `yield`

| Node | Lowering |
| :--- | :--- |
| `Lambda` | an anonymous function (doc 2 Section 3) |
| `Await` | doc 7 Section 3 (`async.await`, `…010C00DB`, async header) |
| `Yield`, `YieldFrom` | doc 7 Section 1 |

## 11. Formatted and template strings

### 11.1 f-strings (`JoinedStr`, `FormattedValue`)

Evaluation order: parts left to right; inside a field the value, then the nested expressions of the format spec. `=` fields emit the source text of the expression (kept as a constant) followed by `repr` unless a format spec or conversion is given. Conversion `!s !r !a` first, then `format(value, spec)`. Constant specs are parsed at translation time (`ERR_PYL_FORMAT_SPEC` for invalid ones, with CPython's message); dynamic specs are parsed by the runtime and may raise `ValueError`. Lowering: one string builder, `frt_py_fmt_*`(+) per field type; floats use `frt_py_repr_float` for the default form. `EMHT` records nothing; the f-string form is recovered from `RFRC` item `0x22`.

### 11.2 t-strings (`TemplateStr`, `Interpolation`, 3.14)

A t-string yields a `Template` struct: `strings: tuple[str, ...]` (constants) and `interpolations: tuple[Interpolation[T], ...]` where each holds value, expression text, conversion and format spec. It does **not** format. Consumers must be statically typed functions; iterating a template with mixed value types needs a closed union.

## 12. Slices of the surface that are refused in expression position

| Construct | Reason |
| :--- | :--- |
| metaclass operations on a class value (`C.__subclasses__()`, `C.__dict__`) | reflection |
| `x.__class__ = y`, `__dict__` access | shape mutation |
| identity of value types (Section 5.7) | interning dependent |
| arithmetic on a value of static type `Any`/`object` | no static type (D-PY-05) |
