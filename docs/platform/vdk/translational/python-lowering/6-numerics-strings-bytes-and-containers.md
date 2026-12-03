# NUMBERS, STRINGS, BYTES AND CONTAINERS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Refines TE Sections 3, 23.2 and 26.12.

## 1. `int`

### 1.1 Width (decision D-PY-06)

| Annotation or setting | Representation | Overflow |
| :--- | :--- | :--- |
| `int` (default `$int_width: 64`) | `i64` (`0x21_000000_40004000`) | error, never wrap |
| `$int_width: 1024` or annotation `vetra.int1k` (P-PY-06) | `i1024` (`0x21_000000_40040000`), feature `WIDEINT` | error |
| `$int_width: big` (proposal P-PY-07) or annotation `vetra.bigint` | runtime handle (`FTYP` `fscalar`, repr 6 "big integer handle"), operations `frt_py_big_*`(+) | `MemoryError` only |
| `wrapping` annotations `vetra.wrapping_int64` (P-PY-06) | `i64`, wrap operations (`add.wrap`, `frt_py_wrap_signed`) | defined wrap |

There is no automatic promotion on overflow: a value that changes representation at run time would need a tagged universal integer (rejected under D-PY-05; open question Q-PY-04 asks whether a two-form tagged `int` should be added later, since it is the single largest source of refusals of ordinary Python code).

Range analysis removes overflow tests where it proves the bounds (loop counters over `range`, `len` arithmetic below `2^62`, masked values).

### 1.2 Operations

Arithmetic: doc 3 Section 5.3. Further:

| Operation | Lowering |
| :--- | :--- |
| `abs(x)` | checked negate |
| `bit_length` | `64 - clz(abs)` (`ctlz`) with `MIN` handled |
| `bit_count` | population count of the magnitude |
| `to_bytes`, `from_bytes` | inline with `bswap` for 8 bytes, else runtime; `OverflowError` rules |
| `int(str, base)` | `frt_py_int_parse`(+): whitespace, sign, underscores, base prefixes; `ValueError` text as CPython; the digit limit of the reference applies |
| `int(float)` | NaN → `ValueError`, infinity → `OverflowError`, out of range → overflow; else `fptosi` |
| `str(int)`, formatting | runtime formatter |
| `hash(int)` | reduction modulo `2^61 - 1`, `-1` mapped to `-2` (reference rule, reproducible) |
| `int.__index__` of user classes | called where the reference calls it |

### 1.3 `bool`

Subtype of `int`: arithmetic widens; `isinstance(True, int)` is true; `repr` is `True`/`False`; dict keys `1`, `1.0` and `True` collide (the key type of a lowered dict is a single static type, so a mix needs a union key whose equality follows numeric equality). `~bool` is deprecated in the reference and refused (`ERR_PYL_DEPRECATED_OPERATION`).

## 2. `float`

IEEE 754 binary64 (`0x21_000000_60004000`), round to nearest even, no fused multiply-add contraction, no reassociation, no flush to zero: the header order/float field is `$strict_fp` (`02EA40`) on every floating operation, and the profile must not enable fast math.

| Behaviour | Rule |
| :--- | :--- |
| division by zero | `ZeroDivisionError` (test before `fdiv`) |
| `inf`, `nan` from `+ - *` | allowed |
| `**`, `math.exp` overflow | `OverflowError` |
| math domain errors | `ValueError("math domain error")` or the 3.15 message of the function |
| `math.sqrt` | domain test then `fsqrt` |
| transcendental functions | the reference calls the platform C library, so results can differ between hosts in the last bit. The engine lowers to its pinned kernels, which are deterministic across hosts; differential tests compare with tolerance 1 ulp for this function list only (doc 16) |
| `repr`, `str`, default format | shortest round-trip digits (`frt_py_repr_float`), `repr` switches to exponent form below `1e-4` and from `1e16` |
| comparison with `int` | exact |
| `float(str)`, `float.hex`, `fromhex` | runtime, exact |
| `hash(float)` | reference algorithm; `hash(nan)` is identity based in the reference: hashing NaN keys is refused where statically known, otherwise DIFF-4 |
| `x == x` for NaN inside containers | identity shortcut: a NaN stored in a list is found by `in` only if it is "the same object". Value types have no identity, so containers of floats treat bit-identical NaNs as the same (recorded as part of DIFF-4) |

## 3. `complex`

Pair of `f64` (`vec(f64,2)`); `+ - *` follow the reference formulas (3.14 mixed-mode rules with real operands: the real operand is not converted to complex first); division uses the reference's scaled algorithm in a runtime routine `frt_py_complex_div`(+); `**` and `abs` runtime; comparisons other than `==`, `!=` are translation errors. A real `**` producing a complex result requires the base to be typed `complex` (DIFF-2).

## 4. `fractions`, `decimal`, `random`, `math.integer`

| Library | Treatment |
| :--- | :--- |
| `decimal` | the reference context (precision, rounding, traps) must be explicit; lowered through the Vetra decimal library only where the ledger marks the operation as built (doc 12); otherwise L3 |
| `fractions` | big integers needed: `big` width or L3 |
| `random` | the Mersenne Twister must be bit exact (`frt_py_random_*`(+)) so that `random.seed(n)` reproduces; unseeded use takes OS entropy and requires the entropy capability |
| `math.integer` (3.15, PEP 791) | as the `math` integer functions with `i64` checks |

## 5. `str`

### 5.1 Representation

`FTYP` `fstr`: UTF-8 bytes, byte length, code point count, and for non-ASCII strings an index table (every 64th code point, built lazily) so that `s[i]` is bounded work (TE 26.12.3). Immutable; literals live in `DATA`.

| Point | Rule |
| :--- | :--- |
| lone surrogates | `str` of CPython may hold them (`surrogateescape`, `"\ud800"`); UTF-8 cannot. A literal with a surrogate is refused (`ERR_PYL_SURROGATE`); operations that would produce one (`errors="surrogateescape"`) are refused. L3 handles them (Q-PY-08) |
| `len`, index, slice, iteration | by code point |
| `ord`, `chr` | range checked |
| comparison | code point order |
| `hash` | seeded in the reference (`PYTHONHASHSEED`); the engine uses a fixed seed, so `hash(str)` values differ from an unpinned host: DIFF-4; programs that print hashes are flagged |
| case mapping, `isdigit`, `split()` whitespace, `casefold`, `unicodedata` | from a Unicode database **of the pinned provider version**, shipped as engine data |
| `%`, `str.format` | constant format strings are compiled; dynamic format strings are refused for `format` with attribute or index access (an information disclosure path), allowed for plain fields |
| `str.join` | one allocation after a length pass |
| accumulation `s += t` in a loop | builder when the string does not escape inside the loop |
| `encode`, `bytes.decode` | codecs `utf-8` (default, and the PEP 686 default encoding of 3.15), `ascii`, `latin-1`, `utf-16*`, `utf-32*`; error handlers `strict`, `ignore`, `replace`, `backslashreplace`; other codecs L3 or refused |

### 5.2 `bytes`, `bytearray`, `memoryview`

| Type | Representation |
| :--- | :--- |
| `bytes` | `(ptr, len)` immutable |
| `bytearray` | `(ptr, len, cap)` owned or managed; resizing while a view exports it raises `BufferError` (export counter) |
| `memoryview` | struct `(ptr, shape, strides, format, readonly, owner)`; lifetime tied to the owner by the borrow checker; `release()` ends the borrow; `cast` for the native formats; use after release raises `ValueError` through a flag |

## 6. Containers

| Type | Representation | Notes |
| :--- | :--- | :--- |
| `tuple` | struct, or `(ptr,len)` immutable | element types per position |
| `list[T]` | `(ptr, len, cap)`; growth rule is internal (`frt_py_list_grow`) | `sys.getsizeof` refused |
| `dict[K,V]` | insertion-ordered hash table (entry array plus index), version stamp for the "changed size during iteration" check | deletion keeps order; `popitem` LIFO; views are live borrows |
| `set[T]`, `frozenset` | insertion-ordered table | DIFF-3 |
| `frozendict` (3.15, PEP 814) | immutable ordered table, hashable when the values are | equality ignores order, as for `dict` |
| `deque` | ring of blocks | `maxlen` discard rule |
| `heapq`, `bisect` | translated algorithms over `list`, bit-exact order | |
| `array.array` | typed buffer, supports the buffer protocol | |
| `range` | struct | length computed without overflow |
| `slice` (generic since 3.15) | struct of three `Option` ints | |

Container words (registry, for recovery display only, doc 18 Section 7.3): `$list` `0x20_000000_00020001`, `$tuple` `…00020002`, `$dict` `…00020003`, `$set` `…00020004`, `$deque` `…00020008`, `$str` `…0002000F`.

### 6.1 Keys, equality and hashing

Key types: `int`, `bool`, `str`, `bytes`, `float` (not NaN), tuples and frozensets of key types, frozen dataclasses and classes with `__eq__`/`__hash__`, enums, class ids. User `__hash__` and `__eq__` run in the order of CPython's probe only where they are pure; if they have observable effects the order cannot be guaranteed and the type is refused as a key (`ERR_PYL_IMPURE_HASH`).

### 6.2 Aliasing

Python containers are references. `b = a; b.append(1)` changes `a`. A container whose static alias analysis proves a single owner may be an owned value moved along; otherwise it is a `$shared` handle in the managed arena (doc 8). Copy elision must never change which names observe a mutation.

### 6.3 Mutation during iteration

Lists: defined behaviour (length re-read). Dicts and sets: size check raising `RuntimeError`. Because VBF has no undefined behaviour, every element access after a possible reallocation reloads `ptr` and re-checks bounds.

## 7. Iteration protocol

`iter(x)` produces a statically typed iterator value; `next(it)` returns the element or raises `StopIteration`; `next(it, default)` does not raise. Internally the lowered `__next__` returns `(i1 has, T value)`; the exception object exists only when user code observes it. `iter(callable, sentinel)` is lowered as a loop. Two iterations over a one-shot iterator behave as in the reference (the state is consumed).
