# VETRA `$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref` & `$std::inspect` STANDARD LIBRARY

- **NOTE**: This specification defines Vetra's native functional, data-modeling, iteration, resource-management, and introspection standard library package (`$pkg: "std-functional-dataclasses"`, registered in `$default` scope), providing **`$std::dataclasses`**, **`$std::enum`**, **`$std::functools`**, **`$std::itertools`**, **`$std::contextlib`**, **`$std::abc`**, **`$std::copy`**, **`$std::weakref`**, and **`$std::inspect`**.
- **NOTE**: For C++-style STL vocabulary/functional utilities (`Optional`, `Variant`, `Expected`, `Pair`, `Tuple`, `invoke`, `bind`), see [`std-utilities-library.md`](std-utilities-library.md). For `$std::future`, `$std::annotations`, `$std::typing`, and `$std::types`, see [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md). For `$std::collections::abc` and high-level containers, see [`std-collections-library.md`](std-collections-library.md). The native iterator adaptors that `$std::itertools` is a facade over are specified in [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md); smart pointers (`Rc`, `Arc`, `WeakPtr`) in [`std-memory-resources-library.md`](std-memory-resources-library.md); the hash/`Hashable` contract in [`std-hash-library.md`](std-hash-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** in user-facing code (`E0801`–`E0808`). Protocol hooks map cleanly to Vetra `$trait` / `$cls` methods (`post_init()`, `enter()`, `exit()`, `aenter()`, `aexit()`, `copy()`, `deepcopy()`, `missing()`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model)**: everything in this package is pure-local `COMPUTE` (no blocking, no SYNC-GATE) with these exceptions, which are `ASYNC` (return `$handle[...]`, complete through `$intr` / `$intr_cycle`): `AsyncExitStack` and its `aclose`/`aenter_context`, `aclosing`, `asynccontextmanager` bodies, `@lru_cache`/`@cache` applied to an `$async $fn` (the *cached value* is the awaited result; concurrent callers with equal keys share one in-flight `$handle`: single-flight), and `finalize` callbacks (queued on the cleanup routine of the owning `$tc`, never run inside the dropping routine). `inspect.stack()` / `currentframe()` read debug-profile frame tables and are available only with debug info.
- **NOTE (reflection policy)**: Vetra provides **no runtime reflection by name** ([`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) §9.3). The Python-derived entry points `fields`, `signature`, `getmembers`, `make_dataclass`, `new_class`-style synthesis are therefore **compile-time** (`$comptime`) facilities over `$fields_of[T]()`, `$methods_of[T]()`, `$variants_of[E]()`, `$traits_of[T]()`, or are generated tables (`$@derive`). Gap `R2-C4-02`.
- **NOTE (errors)**: all recoverable failures use `FunctoolsError` (band `E14020..E14039`, Section 11); the legacy ids `ERR_STD_001`..`ERR_STD_024` survive only as the mapping table there.

## TABLE OF CONTENTS

1. Package Layout
2. `$std::dataclasses`: Structured Data Classes
3. `$std::enum`: Enumerations & BitFlags
4. `$std::functools`: Higher-Order Functions & Memoization
5. `$std::itertools`: Lazy Combinatoric & Streaming Iterators
6. `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref` & `$std::inspect`
7. `FunctoolsError` and the Legacy Ordinal Map (summary; full table in Section 11)
8. Full `$export` Surface
9. Worked Examples
10. Extended API Reference: Signatures, Complexity, Edge Cases, Thread-Safety
11. Error Enum `FunctoolsError`
12. Parity & Migration Tables
13. Tests & Benchmarks

---

# 1. PACKAGE LAYOUT (`$pkg: "std-functional-dataclasses"`)

| Module | Domain | Core Capabilities | `$vmem` Tier / Backing |
| :--- | :--- | :--- | :--- |
| **`$std::dataclasses`** | Structured Data Classes | `dataclass`, `field`, `Field`, `fields`, `asdict`, `astuple`, `make_dataclass`, `replace`, `is_dataclass`, `FrozenInstanceError`, `InitVar`, `KW_ONLY`, `MISSING` | `$comptime` AST Synthesis + `$vmem.$tier2_dram` |
| **`$std::enum`** | Enumerations & BitFlags | `Enum`, `IntEnum`, `StrEnum`, `Flag`, `IntFlag`, `ReprEnum`, `EnumType`, `EnumCheck`, `FlagBoundary`, `auto`, `unique`, `verify`, `member`, `nonmember`, `property`, `show_flag_values` | `$comptime` / Static Interned Table |
| **`$std::functools`** | Higher-Order Functions & Memoization | `partial`, `partialmethod`, `Placeholder`, `lru_cache`, `cache`, `cached_property`, `singledispatch`, `singledispatchmethod`, `wraps`, `update_wrapper`, `reduce`, `cmp_to_key`, `total_ordering`, `WRAPPER_ASSIGNMENTS`, `WRAPPER_UPDATES` | `$vmem.$tier2_dram` O(1) LRU Ring |
| **`$std::itertools`** | Lazy Combinatoric & Stream Iterators | `count`, `cycle`, `repeat`, `accumulate`, `batched`, `chain`, `chain_from_iterable`, `compress`, `dropwhile`, `filterfalse`, `groupby`, `islice`, `pairwise`, `starmap`, `takewhile`, `tee`, `zip_longest`, `product`, `permutations`, `combinations`, `combinations_with_replacement` | Zero-Allocation Lazy State Iterators |
| **`$std::contextlib`** | Deterministic `$with` Contexts | `AbstractContextManager`, `AbstractAsyncContextManager`, `contextmanager`, `asynccontextmanager`, `closing`, `aclosing`, `nullcontext`, `suppress`, `redirect_stdout`, `redirect_stderr`, `chdir`, `ExitStack`, `AsyncExitStack` | `$vmem` Deterministic `$with` Unwind |
| **`$std::abc`** | Abstract Base Classes | `ABC`, `ABCMeta`, `abstractmethod`, `get_cache_token`, `update_abstractmethods` | `$trait` / Virtual Subclass Registry |
| **`$std::copy`** | Shallow & Cycle-Safe Deep Copy | `copy`, `deepcopy`, `replace`, `Error` | `$vmem` Cycle-Safe Memo Table |
| **`$std::weakref`** | Non-Owning Weak References | `WeakRef`, `proxy`, `WeakKeyDictionary`, `WeakValueDictionary`, `WeakSet`, `WeakMethod`, `finalize`, `getweakrefcount`, `getweakrefs`, `ReferenceType`, `ProxyType` | `$vmem` Zero-Cycle Weak Control Blocks |
| **`$std::inspect`** | Signature & Frame Introspection | `Signature`, `Parameter`, `BoundArguments`, `signature`, `getmembers`, `getsource`, `getfile`, `stack`, `currentframe`, `isfunction`, `isclass`, `iscoroutinefunction`, `isasyncgenfunction`, `isgeneratorfunction`, `isawaitable`, `isabstract` | `$comptime` + debug-info tables |

`$vmem` has six canonical tiers (`$tier0_cache` .. `$tier5_storage`; aliases per [`containers-and-constants.md`](../../conventions/containers-and-constants.md)). Memoization tables and weak control blocks default to `$tier2_dram`; `lru_cache(tier <- $tier3_cxl)` moves the table to CXL memory for large caches (ASYNC migration on first use, logical addresses unchanged).

Notation used below: named arguments at call sites are written `name <- value`; positional variadics `...T xs` and keyword variadics `**kwargs` follow [`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) §3.4. Signatures carry no receiver parameter (owner rule R3-1); bodies reach the instance through `$cslf`.

---

# 2. `$std::dataclasses` — STRUCTURED DATA CLASSES

`@dataclass` is a **compile-time derive**: it synthesizes members in the AST of the decorated `$cls`/`$struct` before type checking, so a dataclass is an ordinary Vetra type with zero runtime overhead and no per-instance dictionary. Layout is always fixed (the Python `slots` option is accepted and is the permanent behaviour).

## 2.1 `@dataclass` parameters

- **`@dataclass(cls=$none, init=true, repr=true, eq=true, order=false, unsafe_hash=false, frozen=false, match_args=true, kw_only=false, slots=true, weakref_slot=false)`**:
  - Synthesizes `$init`, `$repr`, `$eq`, optional ordering (`$lt`, `$le`, `$gt`, `$ge`), `$hash` (per the table below), the `match_args` tuple (positional `$match` patterns `Point2D(x, y)`), and invokes `post_init(...init_vars)` after the generated initializer if defined.
  - Fields are collected in declaration order; for single inheritance base-class fields come first (a derived field with the same name replaces the base field's type/default but keeps the base position). A field without default after one with default is `E1000`-range `FieldOrderError` unless `kw_only` (Python's "non-default argument follows default argument").
  - When `frozen=true`, field reassignment through any path is a compile error where the borrow checker can see it and raises `FunctoolsError::ERR_FUNC_FROZEN_INSTANCE` on dynamic paths (unsafe/FFI writers); a frozen dataclass cannot inherit from a non-frozen one and vice versa (compile error).
  - `order=true` requires `eq=true`; comparison is lexicographic over fields with `compare=true`, only between two instances of the *same* class (never with a subclass or unrelated type).
  - `slots=true` (default): fixed-layout, packed per `$struct` rules; `weakref_slot=true` adds a weak control block header (8 bytes) so `Weak[T]` can refer to instances.
  - `match_args=true` makes `Point2D(x, y)` patterns bind fields by position; `kw_only` fields are excluded from it.

| `eq` | `frozen` | `unsafe_hash` | Generated `hash` |
| :-: | :-: | :-: | :--- |
| false | any | false | inherited from the base (identity hash for `$cls`, none for `$struct`) |
| true | true | false | field-wise hash over fields with `hash=true` (default: `compare`) via `Hasher` |
| true | false | false | **not hashable** (`Hashable` bound unsatisfied: `E1000`-range) |
| true | any | true | field-wise hash (mutable fields hashed: caller guarantees no mutation while the key is in a table) |
| any | any | true with explicit user-defined `hash` | compile error (conflict) |

## 2.2 `field(...)`

- **`field(default=MISSING, default_factory=MISSING, init=true, repr=true, hash=$none, compare=true, metadata=$none, kw_only=MISSING) -> Field`**:
  - Rejects simultaneous `default` and `default_factory` (`ERR_FUNC_INVALID_FIELD_DEFAULT`).
  - A default of a mutable container type (`$list`, `$dict`, `$set`, `$buf`, any type that is not `Copy + Hashable` immutable) without `default_factory` is rejected at compile time with the same variant (Python raises `ValueError` for unhashable defaults; Vetra additionally evaluates defaults **per construction**, so a literal like `$list[i32] xs <- []` is legal and creates a fresh list each time, *unlike* Python's definition-time defaults).
  - `metadata` is an immutable `$dict[str, any]` available to `fields()` consumers at compile time (e.g. validators, serializers) and erased at runtime unless `$rtti` is enabled.
- **Helpers & Sentinels**: `Field`, `InitVar[T]` (constructor-only pseudo-field passed to `post_init`), `KW_ONLY` (marker: following fields are keyword-only), `MISSING`, `fields[T]() -> $arr[Field, N]` (`$comptime`), `asdict(obj, dict_factory=$dict)`, `astuple(obj, tuple_factory=$tuple)`, `make_dataclass(cls_name, fields, bases=(), namespace=$none, **kwargs)` (`$comptime $fn` producing a type; runtime synthesis is not provided), `replace(obj, **changes)`, `is_dataclass(obj)` (compile-time predicate `is_dataclass[T]()`; runtime form only under `$rtti`).

```vetra
$struct: FieldSpec {
    $name: str;
    $ty: $typeid_t;
    $default: Option[$const_expr];
    $default_factory: Option[$fn_ref];
    $init: bool;  $repr: bool;  $hash: Option[bool];  $compare: bool;  $kw_only: bool;
    $metadata: $dict[str, any];
}
$fn:"fields"[T]() -> $arr[FieldSpec, N] $comptime;            # N = number of dataclass fields (in declaration order)
$fn:"replace"[T](&T obj, **changes) -> Result[T, FunctoolsError];   # re-runs the generated init + post_init; changing an InitVar-only name -> ERR_FUNC_INVALID_ARGUMENT
$fn:"asdict"[T](&T obj) -> $dict[str, any];                    # recursive: nested dataclasses, $list/$dict/tuples copied; other values cloned
$fn:"astuple"[T](&T obj) -> $tuple;
```

- `asdict`/`astuple` recurse into nested dataclass instances, `$list`, `$dict`, tuples, and copy leaf values; they are `O(size of the object graph)`. Cyclic graphs are rejected with `ERR_FUNC_COPY_FAILED` (use `deepcopy` for cycle-safe copies).
- `post_init` receives the `InitVar` values in field order; it may mutate the instance (even when `frozen`, via the initialization window) but cannot change `InitVar` names.

## 2.3 Dataclass vs `$struct` vs `$@derive`

| Need | Use |
| :--- | :--- |
| value type, stack-copied, `Copy` | `$struct` + `$@derive(Debug, Clone, PartialEq)` |
| class with defaults, `replace`, `post_init`, keyword-only fields, ordering by field order | `@dataclass` |
| wire serialization | `$@derive(Serialize, Deserialize)` ([`std-serialization-and-marshal-library.md`](std-serialization-and-marshal-library.md)) |
| immutable record with value-based `eq`/`hash` | `@dataclass(frozen <- true)` (Java `record`, Rust `#[derive(PartialEq, Eq, Hash)]` struct) |

---

# 3. `$std::enum` — ENUMERATIONS & BITFLAGS

Vetra has language-level `$enum` (closed, discriminant-typed, `@error_band` for errors). `$std::enum` adds the Python-style *behavioural* layer for enums that need named-constant protocols: `auto()` numbering, aliases, flag algebra and value coercion. They are used as `$enum: Color($std::enum::StrEnum) { ... }`.

- **Core Classes**: `Enum`, `IntEnum(int64, Enum)`, `StrEnum(string, Enum)`, `ReprEnum`, `Flag`, `IntFlag` (supporting `FlagBoundary`: `STRICT`, `CONFORM`, `EJECT`, `KEEP`, and `show_flag_values(value)`).
- **Decorators & Helpers**: `auto(value=...)`, `@unique` (raises `ERR_FUNC_ENUM_CONSTRAINT` on duplicate values), `@verify(...EnumCheck checks)` (`UNIQUE`, `CONTINUOUS`, `NAMED_FLAGS`), `member(val)`, `nonmember(val)`, `property`.

| Base | `auto()` yields | Iteration | Coercion `Color(value)` | Bitwise ops |
| :--- | :--- | :--- | :--- | :--- |
| `Enum` | `1, 2, 3, ...` (`last + 1`) | declaration order, aliases skipped | exact value match else `missing(value)` else `ERR_FUNC_ENUM_MISSING` | none |
| `IntEnum` | same, plain integers | declaration order | also accepts equal integer | none; compares/hashes as `i64` |
| `StrEnum` | lowercased member name | declaration order | string equality | none; `str` methods apply |
| `Flag` | next power of two | **canonical** (single-bit) members, then composites on request | combination of known bits; unknown bits per `FlagBoundary` (default `STRICT`) | `|`, `&`, `^`, `~` (complement within defined bits), `in` |
| `IntFlag` | next power of two | like `Flag` | like `Flag`, default boundary `KEEP` | as `Flag`, plus arithmetic as `i64` |

`FlagBoundary` on out-of-range bits: `STRICT` returns `Err(ERR_FUNC_UNKNOWN_FLAG_BITS)`; `CONFORM` drops unknown bits; `EJECT` returns the raw integer (not a flag value); `KEEP` keeps the extra bits as an anonymous value. `~flag` for `Flag` is the complement within the *declared* mask (so `~Perm::READ` never contains undefined bits), for `IntFlag` it is the infinite-width complement `-(x + 1)` restricted by the boundary.

Hooks: `missing(value: T) -> Option[Self]` (Python `_missing_`), `next_value(name, start, count, last_values) -> T` (`_generate_next_value_`), `members() -> $list[(str, Self)]` including aliases (`__members__`). `member(v)` forces a callable/descriptor to become a member; `nonmember(v)` keeps a value as a plain class attribute. Aliases (`$enum: E { A = 1, B = 1 }`) are legal unless `@unique`; `@verify(EnumCheck::CONTINUOUS)` requires no gaps between min and max; `NAMED_FLAGS` requires every multi-bit value to be fully covered by named single-bit members. `show_flag_values(v) -> $list[int64]` lists the single-bit components of `v`. `EnumType` (the Python metaclass) is **not provided**: the compiler's enum lowering plays its role; user code never subclasses it.

---

# 4. `$std::functools` — HIGHER-ORDER FUNCTIONS & MEMOIZATION

- **`partial(func, ...any args, **kwargs)`** & **`partialmethod(func, ...any args, **kwargs)`**: Curries positional/keyword arguments with `.func`, `.args`, `.keywords`. `Placeholder` (Python 3.14) reserves a positional slot to be filled at call time: `partial(f, Placeholder, 10)` binds the second argument; trailing placeholders are an error (`ERR_FUNC_INVALID_ARGUMENT`). With static signatures the compiler resolves `partial` at compile time into a closure with the remaining parameter list; type errors in bound arguments are compile-time (`E1000` range). `partial` objects are `Clone` when their captures are.
- **`@lru_cache(maxsize=128, typed=false)`** & **`@cache`** (`maxsize=None`, unbounded): Thread-safe `O(1)` doubly-linked LRU hash cache in `$vmem.$tier2_dram` with `.cache_info() -> CacheInfo(hits, misses, maxsize, currsize)`, `.cache_clear()`, `.cache_parameters()`, and `.wrapped`. Keys are built from the *positional and named arguments* in call order; `typed=true` makes `3` and `3.0` distinct keys. Arguments must be `Hashable + Equatable` (checked statically; for `$any`/FFI values dynamically, raising `ERR_FUNC_UNHASHABLE_ARGS`). The cached function must be pure for correctness: results are shared as `Clone`d values (or `Arc[T]` for large values when `share=true`). Eviction: when `currsize == maxsize` the least recently used entry is dropped *before* insertion; `maxsize=0` disables caching (still counts misses). A `$panic` in the wrapped function caches nothing. Concurrency: lookups take a per-shard lock (16 shards by key hash) *inside the cache*, never across the user function call, so two threads may compute the same key concurrently and the later `insert` wins (matching CPython); for `$async $fn` the in-flight entry is shared (single-flight, ASYNC).
- **`@cached_property`**: Thread-safe lazy field evaluated once per instance via a per-slot atomic once-guard (`Atomic[u8]` state: 0 empty, 1 computing, 2 ready); a second thread arriving while state is `computing` waits asynchronously (it awaits the in-flight cell, `ASYNC`), never spins. Setting/deleting the value is allowed unless the class is frozen.
- **`@singledispatch`** & **`@singledispatchmethod`**: single-argument dispatch. Static dispatch (argument type known at compile time) resolves to a direct call (zero cost). For `$dyn`/`any` arguments, dispatch uses the `TypeInfo` subtype test of [`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) §9.3 (`O(1)` pre-order interval check) against the registry (`.register(cls, func)`, `.dispatch(cls)`, `.registry`). Ambiguity between two unrelated base matches raises `ERR_FUNC_DUPLICATE_DISPATCH` at registration (Python picks the MRO-first match and warns; Vetra rejects).
- **Wrappers & Reducers**: `wraps`, `update_wrapper`, `reduce`, `cmp_to_key`, `@total_ordering`, `WRAPPER_ASSIGNMENTS`, `WRAPPER_UPDATES`. `wraps`/`update_wrapper` are **no-ops** kept for source parity: `$dec`-generated wrappers preserve metadata automatically (`$preserve_meta`, see [`std-higher-order-functions-library.md`](std-higher-order-functions-library.md)); `WRAPPER_ASSIGNMENTS`/`WRAPPER_UPDATES` are constant tuples `("name", "qualname", "module", "doc", "annotations", "type_params")` / `()` for introspection of that policy.
  - `reduce[T, Acc](fn, it, initial=None) -> Result[Acc, FunctoolsError]`: left fold; empty iterable without `initial` is `ERR_FUNC_EMPTY_REDUCE`.
  - `cmp_to_key(cmp: Fn(&T, &T) -> Ordering) -> KeyWrapper[T]`: adapts an old-style three-way comparator into a `Comparable` key.
  - `@total_ordering`: given `eq` and exactly one of `lt/le/gt/ge`, derives the other three at compile time (`E1000`-range `MissingOrderingBase` if none). For partial orders the derived operators preserve `Unordered` (`NaN`) semantics instead of Python's `NotImplemented` fallback.

```vetra
$struct: CacheInfo { u64 hits; u64 misses; Option[u64] maxsize; u64 currsize; }
$trait: Cached[R] {
    $fn:"cache_info"() -> CacheInfo;
    $fn:"cache_clear"() -> void;
    $fn:"cache_parameters"() -> CacheParameters;      # { maxsize, typed, share, tier }
}
$fn:"partial"[F](F f, ...any args, **kwargs) -> Partial[F];
$fn:"reduce"[T, Acc](Fn(Acc, T) -> Acc f, Iterable[T] it, Option[Acc] initial <- None) -> Result[Acc, FunctoolsError];
```

---

# 5. `$std::itertools` — LAZY COMBINATORIC & STREAMING ITERATORS

`$std::itertools` is a thin Python-name facade: every function returns a lazy `$iter[T]` implemented by the corresponding adaptor of the iterators library (no new engines, no intermediate allocation unless stated). The mapping:

| `itertools` | Signature (Vetra) | Native adaptor | Semantics / buffering |
| :--- | :--- | :--- | :--- |
| `count(start=0, step=1)` | `count[T: Number](T start, T step) -> $iter[T]` | `successors` | infinite; integer overflow follows the project overflow policy (debug `$panic`, `count_wrapping` for wrap) |
| `cycle(iterable)` | `cycle[T: Clone](I) -> $iter[T]` | `Iterator::cycle` | buffers the first pass (saves elements) or re-clones a `Clone` iterator; empty input yields nothing |
| `repeat(object, times=$none)` | `repeat[T: Clone](T, Option[u64]) -> $iter[T]` | `repeat` / `repeat_n` | infinite when `times` is `None` |
| `accumulate(iterable, func=add, initial=$none)` | `accumulate[T, F](I, F, Option[T]) -> $iter[T]` | `scan` | yields the running result; with `initial` the first item is `initial` |
| `batched(iterable, n, strict=false)` | `batched[T](I, u64 n, bool strict) -> $iter[$list[T]]` | `chunks(n)` | last batch may be shorter; `strict=true` raises `ERR_FUNC_INVALID_BATCH` on a short final batch or `n < 1` |
| `chain(...iterables)` / `chain_from_iterable(iterable)` | `chain[T](...I) -> $iter[T]` | `chain` / `flatten` | no buffering |
| `compress(data, selectors)` | `compress[T](I, I2: Iterator[bool]) -> $iter[T]` | `zip`+`filter` | stops at the shorter |
| `dropwhile` / `takewhile` / `filterfalse` | predicate first | `skip_while` / `take_while` / `filter(!p)` | no buffering |
| `groupby(iterable, key=$none)` | `groupby[T, K: Equatable](I, Option[Fn(&T) -> K]) -> $iter[(K, $iter[T])]` | `group_by` | **consecutive** runs only; the inner iterator is invalidated when the outer advances (borrow checked) |
| `islice(iterable, start, stop=$none, step=1)` | `islice[T](I, u64 start, Option[u64] stop, u64 step) -> Result[$iter[T], FunctoolsError]` | `skip` + `step_by` + `take` | negative values are unrepresentable (`u64`); `step == 0` is `ERR_FUNC_INVALID_SLICE` |
| `pairwise(iterable)` | `pairwise[T: Clone](I) -> $iter[(T, T)]` | `pairwise` | overlapping pairs; fewer than 2 items yields nothing |
| `starmap(function, iterable)` | `starmap[A, R](Fn(A) -> R, I: Iterator[A]) -> $iter[R]` | `map` over tuples | tuple unpacked into the callee |
| `tee(iterable, n=2)` | `tee[T: Clone](I, u64 n) -> Result[$list[$iter[T]], FunctoolsError]` | `tee` | shared `$vmem` FIFO ring; `n == 0` returns an empty list, a negative `n` is unrepresentable (`ERR_FUNC_BAD_COUNT` for the dynamic path) |
| `zip_longest(...iterables, fillvalue=$none)` | `zip_longest[T](...I, T fill) -> $iter[$tuple]` | `zip_longest` | pads shorter inputs |
| `product(...iterables, repeat=1)` | `product[T: Clone](...I, u64 repeat) -> $iter[$list[T]]` | `multi_cartesian_product` | `prod(len_i)^repeat` items, lexicographic by input order; buffers each input once |
| `permutations(iterable, r=$none)` | `permutations[T: Clone](I, Option[u64] r) -> $iter[$list[T]]` | `permutations(k)` | `n! / (n - r)!` items in lexicographic position order; `r > n` yields nothing |
| `combinations(iterable, r)` | `combinations[T: Clone](I, u64 r) -> $iter[$list[T]]` | `combinations(k)` | `C(n, r)` items; sorted-input order preserved |
| `combinations_with_replacement(iterable, r)` | same | `combinations_with_replacement(k)` | `C(n + r - 1, r)` items |

`itertools.pairwise`, `batched`, `starmap` over `$async` iterators have `a`-prefixed counterparts in [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md) (`AsyncIterator`), which are `ASYNC`. Combinatoric iterators compute the next tuple in place with the standard index-array algorithm (`O(r)` per item worst case, `O(1)` amortised) and allocate one `$list` per yielded item unless `into_buf(&mut $list[T])` is used to reuse a buffer.

---

# 6. `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref` & `$std::inspect`

## 6.1 `$std::contextlib` & `exit_stack_fsm`

Vetra's primary resource mechanism is deterministic scope exit (`$defer`, `$drop`, `$with`); `$std::contextlib` supplies the dynamic, programmatic layer.

```vetra
$trait: AbstractContextManager[T] {
    $fn:"enter"() -> Result[T, AnyError];
    $fn:"exit"(Option[&AnyError] exc) -> Result[bool, AnyError];   # true = the context handled (suppressed) exc
}
$trait: AbstractAsyncContextManager[T] {
    $fn:"aenter"() -> $handle[Result[T, AnyError]];                  # ASYNC
    $fn:"aexit"(Option[&AnyError] exc) -> $handle[Result[bool, AnyError]];   # ASYNC
}
```

- `@contextmanager` turns a generator `$fn:"name"(...) -> $iter[T]` with **exactly one** `$yld` into a context manager; zero or more than one yield raises `ERR_FUNC_CONTEXT_PROTOCOL` (generator `$yld` is distinct from the cooperative scheduler `$yield`). Code after the `$yld` runs on exit (also on error: the pending error is made available through `$err`, and swallowing it requires `$ret` of a handled marker). `@asynccontextmanager` is the `$async` counterpart; its enter/exit are ASYNC.
- `closing(thing)` calls `thing.close()` on exit; `aclosing(thing)` awaits `thing.aclose()` (ASYNC).
- `nullcontext(enter_result=$none)` is a no-op context; `suppress(...ErrorKind kinds)` swallows the listed error kinds raised from `Result` returns in the body (it never swallows a `$panic`: panics are not recoverable by library contexts, error doc §2).
- `redirect_stdout(target)` / `redirect_stderr(target)` replace the standard stream of the **current routine context** (`$std::io` stream handles are routine-local overrides), restoring on exit; they never mutate process-global state, so concurrent routines are unaffected (deliberate deviation from Python, whose redirect is process-global and not thread-safe).
- `chdir(path)` sets the routine-local working directory used by `$std::fs` path resolution for the duration of the context (OS-level `chdir` is not used: it is process-global); restoring on exit is guaranteed even on `?` early return.
- `ExitStack` / `AsyncExitStack`: `enter_context(cm) -> Result[T, AnyError]`, `push(exit_fn)`, `callback(fn, ...args)`, `pop_all() -> ExitStack`, `close()` / `aclose()` (ASYNC). Callbacks run strictly LIFO. If several callbacks fail, the failures are aggregated in an `ErrorGroup` ([`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §1.9), `source()` chain preserved in LIFO order; the first error in LIFO order is the group's primary. `pop_all()` transfers the registered callbacks to a fresh stack (commit-on-success / rollback-on-error idiom).

```vetra
$struct: $state_open      { $id: 0; $name: "EXITSTACK_OPEN";      $var: callback_count: uint32; }
$struct: $state_unwinding { $id: 1; $name: "EXITSTACK_UNWINDING"; $var: active_exc: Option[AnyError]; }
$struct: $state_closed    { $id: 2; $name: "EXITSTACK_CLOSED";    $var: suppressed: bool; }

$stmac: ($name <- "exit_stack_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_open;

    $transition: ($from <- &$state_open, $to <- &$state_unwinding, $guard <- (close_requested == true && callback_count > 0)) {
        $current_state <- &$state_unwinding;
    }
    $transition: ($from <- &$state_unwinding, $to <- &$state_closed, $guard <- (all_callbacks_ran == true)) {
        $current_state <- &$state_closed;
    }
    $transition: ($from <- &$state_open, $to <- &$state_closed, $guard <- (close_requested == true && callback_count == 0)) {
        $current_state <- &$state_closed;
    }
}
```

## 6.2 `$std::abc`, `$std::copy`, `$std::weakref` & `$std::inspect`

- **`$std::abc`**: `ABC`, `ABCMeta`, `@abstractmethod`, `get_cache_token() -> int64`, `update_abstractmethods(cls) -> cls`. Vetra models abstractness with `$trait` required methods and abstract `$cls`; `ABC`/`ABCMeta` are **marker aliases kept for source parity** (a class deriving `ABC` is an abstract `$cls`: instantiating it with unimplemented `@abstractmethod` members is a compile error, and `ERR_FUNC_ABSTRACT_INSTANTIATION` on dynamic construction through `new_dyn`). `get_cache_token()` returns the current revision of the dynamic `$dyn` impl registry (changes only when `register_dyn` adds a virtual subclass); `update_abstractmethods` re-evaluates abstractness after dynamic registration.
- **`$std::copy`**: `copy(x)` (shallow: `Clone` for value types, new top-level container sharing elements via `Rc`/`Arc` clones), `deepcopy(x, memo=$none)` (cycle-safe `$vmem` memo table keyed by object address; requires the `DeepClone` trait, derivable: `$@derive(DeepClone)`), `replace(obj, **changes)` (dataclass `replace` / `copy.replace` for objects defining `replace`), `Error` (= `FunctoolsError::ERR_FUNC_COPY_FAILED`).
- **`$std::weakref`**: `WeakRef`, `proxy`, `WeakKeyDictionary`, `WeakValueDictionary`, `WeakSet`, `WeakMethod`, `finalize`, `getweakrefcount`, `getweakrefs`, `ReferenceType`, `ProxyType`. `WeakRef[T]` is the Python-named alias of `WeakPtr[T]`; `upgrade()` is one atomic compare-exchange loop (`COMPUTE`); weak dictionaries purge dead entries lazily on access and on `purge()` (`O(n)`). `finalize(obj, callback, ...args)` registers a once-only callback (`alive`, `detach()`, `peek()`, `atexit` flag); callbacks are queued on the cleanup routine (ASYNC) and never run inside `drop`. Only heap objects behind `Rc`/`Arc` are weak-referenceable; primitives and plain `$struct` values fail with `ERR_FUNC_NOT_WEAKREFABLE`.
- **`$std::inspect`**: compile-time `Signature` descriptors: `Signature::of[F]() -> Signature` (`$comptime`), `Parameter` with kinds `POSITIONAL_ONLY`, `POSITIONAL_OR_KEYWORD`, `VAR_POSITIONAL`, `KEYWORD_ONLY`, `VAR_KEYWORD` (Vetra's `...T`, `name <- default`, `**kwargs` forms) and `empty`, `BoundArguments` (`apply_defaults`), `signature`, `getmembers` (`$members_of[T]()`), `getsource`, `getfile`, `stack`, `currentframe`, `isfunction`, `isclass`, `ismodule`, `ismethod`, `iscoroutinefunction`, `isasyncgenfunction`, `isgeneratorfunction`, `isawaitable`, `isabstract`, `isdatadescriptor`. The `is*` predicates are compile-time (`isfunction[T]()`); runtime forms exist only under `$rtti`. `getsource`/`getfile`/`stack`/`currentframe` use the debug-info source map and return `ERR_FUNC_SOURCE_UNAVAILABLE` for stripped/AOT release symbols.

---

# 7. `FunctoolsError` AND THE LEGACY ORDINAL MAP (SUMMARY)

The legacy table `ERR_STD_001`..`ERR_STD_024` is replaced by the registered enum of Section 11; every legacy row maps to exactly one named variant (see Section 11 table). Python exception classes map as `TypeError`/`ValueError` -> `ERR_FUNC_INVALID_ARGUMENT`-family, `ReferenceError` -> `ERR_FUNC_DEAD_WEAKREF`, `OSError` -> `ERR_FUNC_SOURCE_UNAVAILABLE`, `RuntimeError` -> `ERR_FUNC_CONTEXT_PROTOCOL`.

---

# 8. FULL `$export` SURFACE

```vetra
$export: {
    $fn: {
        # $std::dataclasses
        dataclass, field, fields, asdict, astuple, make_dataclass, replace, is_dataclass,
        # $std::enum
        auto, unique, verify, member, nonmember, property, show_flag_values,
        # $std::functools
        partial, partialmethod, lru_cache, cache, cached_property, singledispatch, singledispatchmethod,
        wraps, update_wrapper, reduce, cmp_to_key, total_ordering,
        # $std::itertools
        count, cycle, repeat, accumulate, batched, chain, chain_from_iterable, compress,
        dropwhile, filterfalse, groupby, islice, pairwise, starmap, takewhile, tee, zip_longest,
        product, permutations, combinations, combinations_with_replacement,
        # $std::contextlib
        contextmanager, asynccontextmanager, closing, aclosing, nullcontext, suppress,
        redirect_stdout, redirect_stderr, chdir,
        # $std::abc, copy, weakref, inspect
        abstractmethod, get_cache_token, update_abstractmethods, copy, deepcopy, proxy, finalize,
        getweakrefcount, getweakrefs, signature, getmembers, getsource, getfile, stack, currentframe,
        isfunction, isclass, ismodule, ismethod, iscoroutinefunction, isasyncgenfunction,
        isgeneratorfunction, isawaitable, isabstract, isdatadescriptor
    };
    $obj: {
        Field, InitVar, KW_ONLY, MISSING,
        Placeholder, Partial, KeyWrapper, CacheInfo,
        AbstractContextManager, AbstractAsyncContextManager, ExitStack, AsyncExitStack,
        ABC, ABCMeta, Error, WeakRef, WeakKeyDictionary, WeakValueDictionary, WeakSet, WeakMethod,
        ReferenceType, ProxyType, Signature, Parameter, BoundArguments
    };
    $enum: { Enum, IntEnum, StrEnum, Flag, IntFlag, ReprEnum, EnumType, EnumCheck, FlagBoundary, FunctoolsError };
    $const: { WRAPPER_ASSIGNMENTS, WRAPPER_UPDATES };
    $struct: { FieldSpec, FrozenInstanceError, $state_open, $state_unwinding, $state_closed };
    $stmac: { exit_stack_fsm }
}
```

---

# 9. WORKED EXAMPLES

## 9.1 Dataclass with defaults, `InitVar`, `post_init`, `replace`, ordering
```vetra
$import: { $std::dataclasses; $std::enum; $std::functools; $std::itertools; $std::contextlib; }

$@ dataclass(order <- true, frozen <- true)
$cls: $name <- "Version" {
    $var: u32 major;
    $var: u32 minor <- 0u;
    $var: u32 patch <- 0u;
    $var: str pre <- "" ;
    $var: InitVar[bool] strict <- false;

    $mtd: "post_init"(bool strict) -> Result[$void, FunctoolsError] {
        if (strict && $cslf.pre != "" ) { $ret Err(FunctoolsError::ERR_FUNC_INVALID_ARGUMENT); }
        $ret Ok(());
    }
}

$fn:"bump_minor"(&Version v) -> Version {
    $ret replace(v, minor <- v.minor + 1u, patch <- 0u).unwrap();      # re-runs init, produces a new frozen value
}
# Version(1,2,0) < Version(1,10,0) by lexicographic field order; Version is Hashable because eq and frozen.
```

## 9.2 Flags with boundaries
```vetra
$enum: Perm($std::enum::Flag) {
    READ  = $std::enum::auto();     # 1
    WRITE = $std::enum::auto();     # 2
    EXEC  = $std::enum::auto();     # 4
    RW    = READ | WRITE;           # alias composite (3)
}

$fn:"demo_flags"() -> void {
    $var: Perm p <- Perm::READ | Perm::EXEC;                     # 5
    $assert((p & Perm::WRITE) == Perm::from_bits(0u).unwrap());
    $assert(Perm::from_bits(8u) == Err(FunctoolsError::ERR_FUNC_UNKNOWN_FLAG_BITS));   # STRICT default
    $assert((~Perm::READ) == (Perm::WRITE | Perm::EXEC));
}
```

## 9.3 Memoization, partial application, reduce, ordering
```vetra
at $env:$path::$default <- "std.functional" get { "lru_cache", "partial", "reduce", "total_ordering" }

$@ lru_cache(maxsize <- 4096u)
$fn:"fib"(u64 n) -> u64 {
    if (n < 2u) { $ret n; }
    $ret fib(n - 1u) + fib(n - 2u);                              # linear time thanks to the cache: cache_info().hits grows by n-2
}

$fn:"powers"() -> Result[u64, FunctoolsError] {
    $var: Partial[$fn(u64, u64) -> u64] pow2 <- partial(pow_u64, 2u);      # binds base = 2
    $ret reduce($lambda(acc, x): acc + pow2(x), 0u64..10u64, Some(0u64));           # sum of 2^0..2^9 = 1023
}
```

## 9.4 Lazy pipeline with `itertools`
```vetra
at $env:$path::$default <- "std.functional" get { "batched", "groupby", "islice", "count", "pairwise" }

$fn:"first_batches_of_even_squares"() -> Result[$list[$list[u64]], FunctoolsError] {
    $var: $iter[u64] evens <- count(0u, 2u);                                 # infinite
    $var: $iter[u64] sq <- evens.map($lambda(x): x * x);
    $var: $iter[u64] head <- islice(sq, 0u, Some(10u), 1u)?;                 # first 10
    $ret Ok(batched(head, 4u, false).collect());                              # [[0,4,16,36],[64,100,144,196],[256,324]]
}
```
With `strict <- true` the final short batch `[256, 324]` would instead yield `ERR_FUNC_INVALID_BATCH` (10 items do not divide by 4).

## 9.5 Rollback-on-error with `ExitStack`
```vetra
at $env:$path::$default <- "std.functional" get { "ExitStack", "FunctoolsError" }

$fn:"install_all"(&$list[str] pkgs) -> Result[$void, AnyError] {
    $var: ExitStack stack <- ExitStack::new();
    for (p in pkgs) {
        install(p)?;                                       # on Err: stack drops here, rollbacks below run LIFO
        stack.callback($lambda: uninstall(p));                   # registered only after success of install(p)
    }
    stack.pop_all();                                       # commit: callbacks transferred to a temporary and discarded
    $ret Ok(());
}
```

## 9.6 Cycle-safe `deepcopy` and weak parents
```vetra
at $env:$path::$default <- "std.functional" get { "deepcopy", "WeakRef" }

$@ derive(DeepClone)
$cls: $name <- "TreeNode" {
    $var: str label;
    $var: $list[Rc[TreeNode]] children;
    $var: Option[WeakRef[TreeNode]] parent;           # weak back-edge: never forms a strong cycle
}

$fn:"clone_subtree"(&Rc[TreeNode] root) -> Result[Rc[TreeNode], FunctoolsError] {
    $ret deepcopy(root, $none);                       # memo table keyed by address: each node copied exactly once, O(V + E)
}
```

## 9.7 Compile-time signature binding
```vetra
at $env:$path::$default <- "std.functional" get { "signature" }

$fn:"connect"(str host, u16 port <- 443u, ...any extra, **kwargs) -> bool { $ret true; }

$const: Signature CONNECT_SIG <- signature[connect]();                                       # evaluated at $comptime
$static_assert(CONNECT_SIG.parameters().len() == 4u, "host, port, extra, kwargs");
$static_assert(CONNECT_SIG.parameters()[1].default().is_some(), "port has a default");
$static_assert(CONNECT_SIG.bind("db.example", 5432u).is_ok(), "positional binding");
$static_assert(CONNECT_SIG.bind().is_err(), "ERR_FUNC_BIND_FAILED: missing host");
```

---

# 10. EXTENDED API REFERENCE: SIGNATURES, COMPLEXITY, SAFETY & PARITY

## 10.1 Core Signatures & Complexity Matrix

| API | Signature | Returns | Errors | Complexity |
| :--- | :--- | :--- | :--- | :-: |
| `lru_cache` | `lru_cache(maxsize: Option[u64] = Some(128u), typed: bool = false, tier: $vmem_tier = $tier2_dram)` | `$dec` wrapper | `ERR_FUNC_UNHASHABLE_ARGS` | O(1) lookup / evict |
| `reduce` | `reduce[T, Acc](fn: Fn(Acc, T) -> Acc, it: Iterable[T], initial: Option[Acc] = None)` | `Result[Acc, FunctoolsError]` | `ERR_FUNC_EMPTY_REDUCE` (empty, no initial) | O(n) |
| `itertools.groupby` | `groupby[T, K](it: Iterable[T], key: Option[Fn(T) -> K] = None)` | `$iter[(K, $iter[T])]` | – | O(n) time, O(1) space |
| `itertools.tee` | `tee[T](it: Iterable[T], n: u64 = 2u)` | `Result[$list[$iter[T]], FunctoolsError]` | `ERR_FUNC_BAD_COUNT` | O(1) per step; O(lag) space |
| `itertools.product` | `product(...iters, repeat: u64 = 1u)` | `$iter[$list[T]]` | – | O(1) amortised per step |
| `itertools.permutations` | `permutations[T](it: Iterable[T], r: Option[u64] = None)` | `$iter[$list[T]]` | `ERR_FUNC_BAD_COUNT` (dynamic negative) | O(1) amortised/step |
| `itertools.combinations` | `combinations[T](it: Iterable[T], r: u64)` | `$iter[$list[T]]` | `ERR_FUNC_BAD_COUNT` | O(1) amortised/step |
| `itertools.islice` | `islice[T](it, start, stop, step)` | `Result[$iter[T], FunctoolsError]` | `ERR_FUNC_INVALID_SLICE` | O(start) skip |
| `copy.deepcopy` | `deepcopy[T: DeepClone](&x: T, memo: Option[&mut $dict[u64, any]] = None)` | `Result[T, FunctoolsError]` | `ERR_FUNC_COPY_FAILED` | O(V + E) graph |
| `weakref.WeakRef` | `WeakRef.new[T](&obj: Rc[T], cb: Option[Fn(WeakRef[T])] = None)` | `Result[WeakRef[T], FunctoolsError]` | `ERR_FUNC_NOT_WEAKREFABLE` | O(1) |
| `contextlib.ExitStack` | `enter_context(cm)` / `callback(fn)` / `pop_all()` | `Result[T, AnyError]` | `ERR_FUNC_CONTEXT_PROTOCOL` | O(1) push, O(k) unwind |
| `inspect.signature` | `signature[F]()` (`$comptime`) | `Signature` | `ERR_FUNC_BIND_FAILED` (on `bind`) | O(params) |
| `dataclasses.replace` | `replace[T](&T, **changes)` | `Result[T, FunctoolsError]` | `ERR_FUNC_INVALID_ARGUMENT` | O(fields) |

## 10.2 Edge Cases & Behavioral Invariants

- **`itertools.groupby` consecutive-only grouping**: `groupby` yields a new group whenever the key changes; unsorted inputs produce multiple groups for the same key unless sorted first. The inner group iterator is a borrow of the outer; advancing the outer invalidates it (compile error if retained).
- **`itertools.tee` lag & thread-safety**: `tee` shares a `$vmem` FIFO ring buffer across its `n` child iterators; if one child advances `K` items ahead of another, `K` items remain buffered. Child `tee` iterators are `Send` but NOT `Sync` without locking.
- **`copy.deepcopy` cyclic graphs**: tracks visited object addresses in `memo` (`$dict[u64, any]`) so self-referential graphs terminate in `O(V + E)` without stack overflow (traversal is iterative with an explicit work stack).
- **`weakref` zero-cycle reclamation**: `WeakRef[T]` and `WeakKeyDictionary` / `WeakValueDictionary` automatically purge expired entries when the strong refcount reaches 0; calling `WeakRef.upgrade()` returns `Option[Rc/Arc[T]]` (`None` if dead), whereas `weakref.proxy` raises `ERR_FUNC_DEAD_WEAKREF` on access.
- **`ExitStack` multi-failure unwinding**: callbacks execute strictly LIFO; failures are collected into an `ErrorGroup` (Section 6.1) instead of Python's chained `__context__`.
- **`@dataclass(frozen=true, slots=true)`**: eliminates per-instance dynamic attribute dict (`$dict`), packs fields into a contiguous `$struct`-equivalent layout, and enforces compile-time immutability (`ERR_FUNC_FROZEN_INSTANCE` on dynamic mutation).
- **`lru_cache` and `$panic`**: a panic in the wrapped function leaves the cache unchanged and the in-flight marker removed; no poisoned entry.
- **Integer keys and `typed`**: with `typed=false`, `1u8` and `1u64` are *different* keys (the static type is part of the key) unless both are converted to the same declared parameter type at the call site (which they always are for a statically typed `$fn`); `typed=true` only matters for `any`-typed/FFI parameters.

## 10.3 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `@lru_cache` / `@cache` are thread-safe (16 sharded locks around the `$vmem.$tier2_dram` LRU table, never held across user code). `@cached_property` uses a per-slot atomic once-guard. `WeakRef` control blocks use atomic strong/weak reference counts (`Atomic[u32]`).
- **Memory ownership**: `ExitStack.pop_all()` transfers all registered cleanup callbacks to a fresh `ExitStack`, leaving the original stack empty (essential for rollback-on-error / commit-on-success ownership transfer). `lru_cache` owns its cached values (`Clone`); `cache(share <- true)` stores `Arc[R]` and hands out clones of the pointer.

---

# 11. ERROR ENUM `FunctoolsError`

```vetra
@error_band("E14020..E14039")
$enum: FunctoolsError : u16 {
    ERR_FUNC_FROZEN_INSTANCE          = 14020,   # legacy ERR_STD_001 (FrozenInstanceError)
    ERR_FUNC_INVALID_FIELD_DEFAULT    = 14021,   # legacy ERR_STD_002
    ERR_FUNC_EMPTY_REDUCE             = 14022,   # legacy ERR_STD_003
    ERR_FUNC_ENUM_CONSTRAINT          = 14023,   # legacy ERR_STD_004
    ERR_FUNC_BAD_COUNT                = 14024,   # legacy ERR_STD_005
    ERR_FUNC_UNHASHABLE_ARGS          = 14025,   # legacy ERR_STD_006
    ERR_FUNC_INVALID_BATCH            = 14026,   # legacy ERR_STD_008
    ERR_FUNC_INVALID_SLICE            = 14027,   # legacy ERR_STD_010
    ERR_FUNC_ABSTRACT_INSTANTIATION   = 14028,   # legacy ERR_STD_012
    ERR_FUNC_COPY_FAILED              = 14029,   # legacy ERR_STD_014 (copy.Error)
    ERR_FUNC_DEAD_WEAKREF             = 14030,   # legacy ERR_STD_016
    ERR_FUNC_NOT_WEAKREFABLE          = 14031,   # legacy ERR_STD_018
    ERR_FUNC_BIND_FAILED              = 14032,   # legacy ERR_STD_020
    ERR_FUNC_SOURCE_UNAVAILABLE       = 14033,   # legacy ERR_STD_022
    ERR_FUNC_CONTEXT_PROTOCOL         = 14034,   # legacy ERR_STD_024
    ERR_FUNC_UNKNOWN_FLAG_BITS        = 14035,   # Flag with FlagBoundary::STRICT
    ERR_FUNC_ENUM_MISSING             = 14036,   # Enum(value) with no member and no missing() hook
    ERR_FUNC_DUPLICATE_DISPATCH       = 14037,   # singledispatch ambiguous or duplicate register
    ERR_FUNC_INVALID_ARGUMENT         = 14038    # Placeholder misuse, InitVar replace, bad parameter combination
}
```

| Legacy | Variant | Condition |
| :--- | :--- | :--- |
| `ERR_STD_001` | `ERR_FUNC_FROZEN_INSTANCE` | attribute assignment/deletion on `@dataclass(frozen=true)` |
| `ERR_STD_002` | `ERR_FUNC_INVALID_FIELD_DEFAULT` | `field()` given both `default` and `default_factory`, or mutable default without `default_factory` |
| `ERR_STD_003` | `ERR_FUNC_EMPTY_REDUCE` | `reduce` of an empty iterable with no `initial` |
| `ERR_STD_004` | `ERR_FUNC_ENUM_CONSTRAINT` | `@unique` or `@verify` constraint violated in `$std::enum` |
| `ERR_STD_005` | `ERR_FUNC_BAD_COUNT` | `tee` / `permutations` / `combinations` with invalid count on the dynamic path |
| `ERR_STD_006` | `ERR_FUNC_UNHASHABLE_ARGS` | unhashable argument passed to `@lru_cache` / `@cache` (dynamic path) |
| `ERR_STD_008` | `ERR_FUNC_INVALID_BATCH` | `batched(..., strict=true)` encountered incomplete final batch, or `n < 1` |
| `ERR_STD_010` | `ERR_FUNC_INVALID_SLICE` | `islice` non-positive step |
| `ERR_STD_012` | `ERR_FUNC_ABSTRACT_INSTANTIATION` | instantiating `ABC` with unimplemented `@abstractmethod` members (dynamic) |
| `ERR_STD_014` | `ERR_FUNC_COPY_FAILED` | `copy` / `deepcopy` / `replace` / `asdict` failed on non-copyable or cyclic type |
| `ERR_STD_016` | `ERR_FUNC_DEAD_WEAKREF` | dereferencing expired `weakref.proxy` |
| `ERR_STD_018` | `ERR_FUNC_NOT_WEAKREFABLE` | `weakref` created for non-weakrefable primitive/value type |
| `ERR_STD_020` | `ERR_FUNC_BIND_FAILED` | `inspect.Signature.bind()` missing required argument or unexpected keyword |
| `ERR_STD_022` | `ERR_FUNC_SOURCE_UNAVAILABLE` | `inspect.getsource()` / `getfile()` on built-in or stripped AOT symbol |
| `ERR_STD_024` | `ERR_FUNC_CONTEXT_PROTOCOL` | `@contextmanager` generator failed to yield or yielded more than once |

---

# 12. PARITY & MIGRATION TABLES

| Feature | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Data records | `struct` + `std::tie` | `@dataclass` | `#[derive(Debug, Clone, PartialEq)]` | `record` | `$@ dataclass` |
| Enum with behaviour | `enum class` + traits | `enum.Enum/Flag` | `enum` + `bitflags!` | `enum` + `EnumSet` | `$std::enum` bases / language `$enum` |
| Memoization | – | `@functools.lru_cache` | `cached` crate | Caffeine / Guava | `$@ lru_cache` / `$@ cache` |
| Partial application | `std::bind_front` | `functools.partial` | closures | `Function.andThen` | `partial`, `Placeholder` |
| Single dispatch | overload resolution | `functools.singledispatch` | traits | visitor / sealed + pattern | `singledispatch` (static + `$dyn`) |
| Lazy combinators | C++20 `<ranges>` | `itertools` | `itertools` crate | `Stream` | `$std::itertools` over iterator adaptors |
| Scope guards | RAII / `scope_exit` | `contextlib.ExitStack` | `Drop` / `scopeguard` | `AutoCloseable` | `$with` + `ExitStack` |
| Weak references | `std::weak_ptr` | `weakref` | `std::rc::Weak` / `sync::Weak` | `WeakReference<T>` | `$std::weakref` |
| Deep copy | copy-ctor | `copy.deepcopy` | `Clone` | `Cloneable` | `DeepClone` + `deepcopy` |
| Signature introspection | – | `inspect.signature` | – | `reflect.Method` | compile-time `Signature` |
| Abstract base | pure virtual | `abc.ABC` | traits | `abstract class` | `$trait` / abstract `$cls` |

Not provided (with reason): `EnumType`/`ABCMeta` metaclasses (no metaclasses: use `$trait`/`$@derive`), `__init_subclass__` (use `$@derive`), `copyreg`/pickle reductions (serialization doc), Python `functools.singledispatch` on annotations strings, `dataclass(slots=false)` (layout always fixed), runtime `make_dataclass` (compile-time only, `$comptime`), `inspect.getmembers` on live objects without `$rtti`.

---

# 13. TESTS & BENCHMARKS

- **Cycle & leak tests**: build a cyclic doubly-linked graph, `deepcopy` it, verify distinct object IDs and preserved cycle topology, then drop strong refs and assert `WeakRef.upgrade().is_none()`.
- **LRU eviction test**: verify `@lru_cache(maxsize=2)` evicts the least-recently-used key on 3rd distinct call and reports exact `CacheInfo(hits, misses, maxsize, currsize)`.
- **Single-flight test**: 64 concurrent callers of an `$async` cached function with equal keys execute the body once.
- **Dataclass derive test**: compare generated `eq`/`hash`/`ord` against hand-written references for random field values; `frozen`/`unsafe_hash` hashability table of Section 2.1.

```vetra
at $env:$path::$default <- "std.functional" get { "dataclass", "lru_cache", "groupby", "WeakRef", "reduce", "FunctoolsError", "batched" }

$@ dataclass(frozen <- true, slots <- true)
$cls: $name <- "Point2D" {
    $var: f64 x;
    $var: f64 y;
}

$@ lru_cache(maxsize <- 64u)
$fn:"norm_sq"(Point2D p) -> f64 {
    $ret (p.x * p.x) + (p.y * p.y);
}

$test: "lru_cache_evicts_least_recently_used" {
    $@ lru_cache(maxsize <- 2u)
    $fn:"sq"(u32 n) -> u32 { $ret n * n; }
    sq(1u); sq(2u); sq(1u); sq(3u);                    # evicts 2 (1 was touched after 2)
    $var: CacheInfo ci <- sq.cache_info();
    $assert(ci.hits == 1u && ci.misses == 3u && ci.currsize == 2u);
    sq(2u);                                            # miss again: it was evicted
    $assert(sq.cache_info().misses == 4u);
}

$test: "reduce_empty_without_initial_errors" {
    $var: $list[i32] empty <- [];
    $assert(reduce($lambda(a, b): a + b, empty.iter(), None) == Err(FunctoolsError::ERR_FUNC_EMPTY_REDUCE));
    $assert(reduce($lambda(a, b): a + b, empty.iter(), Some(0)) == Ok(0));
}

$test: "batched_strict_rejects_short_tail" {
    $var: $list[u32] v <- [1u, 2u, 3u, 4u, 5u];
    $assert(batched(v.iter(), 2u, false).collect() == [[1u, 2u], [3u, 4u], [5u]]);
    $assert(batched(v.iter(), 2u, true).try_collect().is_err());
}

$test: "weakref_dies_with_last_strong_ref" {
    $var: Rc[Point2D] p <- Rc::new(Point2D { x: 1.0, y: 2.0 });
    $var: WeakRef[Point2D] w <- WeakRef.new(&p, None).unwrap();
    $assert(w.upgrade().is_some());
    drop(p);
    $assert(w.upgrade().is_none());
}

$bench: "lru_cache_hit_path"(iterations: 100, warmup: 10) {
    $var: f64 acc <- 0.0;
    for (i in 0..1_000_000u32) { acc <- acc + norm_sq(Point2D { x: (i % 64u) as f64, y: 1.0 }); }
    black_box(acc);
}

$bench: "itertools_product_3x1000"(iterations: 20, warmup: 2) {
    $var: u64 n <- 0u;
    for (t in product(0u..1000u, 0u..1000u, 0u..1000u)) { n <- n + t.len() as u64; }
    black_box(n);
}
```

---

# ADDENDUM: `enum`, `contextlib`, `abc` PUBLIC-NAME CHECKLIST (add-only)

Named gaps: `global_enum`, `ContextDecorator`, `abstractproperty`. The rest are listed so the checklist is complete; names already documented above need no change.

## C.1 enum

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `Enum IntEnum StrEnum Flag IntFlag ReprEnum` | `$enum`, `IntEnum`, `StrEnum`, `Flag`, `IntFlag`, `ReprEnum` | B | section 3 |
| `EnumType`, `EnumMeta` | `$typeid` of an enum | S | members iterate at compile time |
| `EnumDict` | `EnumBuilder` | S | compile-time member table used by `$@derive` helpers |
| `auto` | `auto_value` | B | |
| `unique` | `$@unique` | B | duplicate values: `ERR_FUNC_ENUM_DUPLICATE` |
| `member`, `nonmember` | `$attr member`, `$attr nonmember` | B | |
| `property` (enum) | `$attr enum_property` | B | |
| `verify`, `EnumCheck` (`CONTINUOUS NAMED_FLAGS UNIQUE`) | `$@verify(check)`, `EnumCheck` enum | B | |
| `FlagBoundary` (`STRICT CONFORM EJECT KEEP`) | `FlagBoundary` enum | B | |
| `global_enum` | `$@global_enum` | missing | exports members into the enclosing namespace; name clash is `ERR_FUNC_GLOBAL_ENUM_CLASH` |
| `global_enum_repr`, `global_flag_repr`, `global_str` | `global_enum_repr global_flag_repr global_str` | missing | repr/str helpers used with `global_enum` |
| `show_flag_values` | `show_flag_values(Flag f) -> $list[uint64]` | missing | single-bit values of a flag value |
| `pickle_by_global_name`, `pickle_by_enum_name` | `serialize_by_global_name`, `serialize_by_member_name` | S | std-serialization hooks |

## C.2 contextlib

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `AbstractContextManager`, `AbstractAsyncContextManager` | traits `ContextManager`, `AsyncContextManager` | B | |
| `ContextDecorator` | `$attr context_decorator` / `ContextDecorator` trait | missing | a context manager usable as a function wrapper: each call runs inside `enter`/`exit`; method `recreate() -> Self` |
| `AsyncContextDecorator` | `AsyncContextDecorator` | missing | async form |
| `contextmanager`, `asynccontextmanager` | `$@context_manager`, `$@async_context_manager` | B | |
| `closing`, `aclosing` | `closing`, `aclosing` | B | |
| `nullcontext` | `null_context` | B | |
| `suppress` | `suppress` | B | |
| `redirect_stdout`, `redirect_stderr` | `redirect_stdout`, `redirect_stderr` | B | |
| `chdir` | `change_dir` | B | |
| `ExitStack`, `AsyncExitStack` | `ExitStack`, `AsyncExitStack` | B | `enter_context push callback pop_all close` (+ async forms) |

## C.3 abc

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `ABC`, `ABCMeta` | `$trait` with required methods | S | abstractness is a compile-time check |
| `abstractmethod` | required `$method` (no body) | B | |
| `abstractclassmethod`, `abstractstaticmethod` | required associated function | B | deprecated forms; same |
| `abstractproperty` | required `$property` | missing | deprecated in Python; maps to a trait getter |
| `get_cache_token` | `abstract_cache_token() -> uint64` | S | constant: no runtime registration |
| `update_abstractmethods` | none | O | classes are closed at compile time |
| `register` | `$impl Trait for Type` | B | virtual subclass = explicit impl |

New error names (PENDING numbers in `FunctoolsError`): `ERR_FUNC_GLOBAL_ENUM_CLASH`, `ERR_FUNC_DECORATOR_NOT_REENTRANT`.

Tests: `global_enum` export visible, clash fails, `show_flag_values` for combined flags, `ContextDecorator` wraps ten calls with ten enter/exit pairs, trait with unimplemented required method fails to compile.

---

# ADDENDUM: `inspect` PUBLIC-NAME CHECKLIST (add-only)

Named gaps: `getdoc`, `getmodule`, `getmro`, `cleandoc`, `getsourcelines`, `getcallargs`, `getclosurevars`. Signatures:

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `getdoc(object)` | `getdoc[T](&T item) -> Option[str]` | missing | doc comment of the item, cleaned; inherits from the trait or base when absent |
| `getcomments(object)` | `getcomments[T](&T item) -> Option[str]` | missing | leading `#` comment block |
| `cleandoc(doc)` | `cleandoc(str doc) -> str` | missing | strips common indentation and blank edges, `COMPUTE` |
| `getmodule(object)` | `getmodule[T](&T item) -> Option[ModuleRef]` | missing | defining module via `$typeid` |
| `getmro(cls)` | `getmro[T]() -> slice[$typeid]` | missing | `$comptime`: linearized base list, self first |
| `getsourcelines(object)` | `getsourcelines[T](&T item) -> Result[(slice[str], uint64), FunctoolsError]` | missing | lines and start line; needs source retention, else `ERR_FUNC_NO_SOURCE` |
| `getsource`, `getsourcefile`, `findsource` | `getsource`, `getsourcefile`, `findsource` | missing | `findsource` returns `(slice[str], uint64)` |
| `getcallargs(func, *args, **kwds)` | `getcallargs[F](args: ...Value, kwargs: map[str, Value]) -> Result[map[str, Value], FunctoolsError]` | missing | binds like a call, defaults applied; `ERR_FUNC_BIND_FAILED` |
| `getclosurevars(func)` | `getclosurevars[F]() -> ClosureVars` | missing | `$struct ClosureVars { map[str, Value] nonlocals; map[str, Value] globals; map[str, Value] builtins; slice[str] unbound }` |
| `getfullargspec`, `getargs`, `formatargvalues` | `getfullargspec[F]() -> FullArgSpec`, `getargs`, `formatargvalues` | missing | `FullArgSpec { args varargs varkw defaults kwonlyargs kwonlydefaults annotations }` |
| `getattr_static`, `getmembers_static` | `getattr_static`, `getmembers_static` | missing | no descriptor/dunder invocation |
| `getmembers(object, predicate)` | `getmembers` | B | see section 6.2 |
| `getgeneratorstate`, `getcoroutinestate`, `getasyncgenstate` | same snake names; `GeneratorState`: `CREATED RUNNING SUSPENDED CLOSED` | missing | |
| `getgeneratorlocals`, `getcoroutinelocals` | same | missing | snapshot map |
| `getframeinfo`, `getouterframes`, `getinnerframes`, `trace`, `getlineno` | same names; `Traceback`/`FrameInfo` structs | missing | `FrameInfo { frame filename lineno function code_context index positions }` |
| `unwrap(func, stop)` | `unwrap[F](Option[Fn] stop) -> F` | missing | follows `wrapped` links |
| `get_annotations`, `formatannotation`, `formatannotationrelativeto` | same | missing | |
| `signature`, `Signature`, `Parameter`, `BoundArguments`, `Signature.replace/bind/bind_partial/from_callable` | `Signature::replace`, `bind`, `bind_partial`, `from_callable` | missing | `Parameter::replace`; `Parameter.empty`, `Signature.empty` |
| predicates `isabstract isasyncgen isasyncgenfunction isawaitable isbuiltin iscode iscoroutine isdatadescriptor isframe isgenerator isgeneratorfunction isgetsetdescriptor ismemberdescriptor ismethoddescriptor ismethodwrapper isroutine istraceback markcoroutinefunction` | same snake names (`is_abstract`, `is_async_gen`, ...) returning `bool` | missing | `is_*` forms; Python-spelled aliases kept |
| `CO_*` flags, `TPFLAGS_IS_ABSTRACT`, `BufferFlags` | `CodeFlags` enum, `ABSTRACT_FLAG`, `BufferFlags` | missing | consts |
| `ClosureVars`, `Arguments`, `Attribute`, `ArgInfo`, `FrameInfo`, `Traceback`, `ClassFoundException`, `EndOfBlock`, `BlockFinder` | `ClosureVars Arguments Attribute ArgInfo FrameInfo Traceback` structs; others O | missing | `Attribute { name kind defining_class object }` |

New error names (PENDING numbers in `FunctoolsError`): `ERR_FUNC_NO_SOURCE`, `ERR_FUNC_BIND_FAILED`.

Tests: `cleandoc` on indented doc, `getmro` order, `getcallargs` defaults and a bad call, `getclosurevars` split, `getsourcelines` start line, `unwrap` chain, generator state transitions.

---

# 14. STANDARD SIMPLE CUSTOM DECORATORS BUILDER LIBRARY ($std::decorators)

- **NOTE (merged document)**: this part was the document `std-decorators-library.md`; its sections keep their order and are numbered here as former number + 14 (its former section k is section 14+k of this document); a textual "Section k" inside this part means section 14+k.

- **NOTE**: This specification defines the complete Standard Custom Decorators Library (`$std::decorators`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.decorators" get .`).
- **NOTE**: `$std::decorators` makes authoring custom **`$@` decorators** from **functions, classes, structs, state machines, pipelines (`$pl`/`$pipeline` & `$std::flowchart` graphs), routines, and containers** effortless, flat, and intuitive—deliberately eliminating Python's nested 3-layer closures, manual `@functools.wraps`, `*args/**kwargs` forwarding boilerplate, dual factory signatures, and metaclass complexity.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form (preserving `$preserve_meta` on `$dec` targets without `__name__`/`__doc__`, and banning `__xxx__` inside decorator bodies/functions/classes per [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md)).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_...`.
- **NOTE (execution model)**: decorator *expansion* is a compile-time (`$comptime`) transformation and has no run-time execution class of its own. The expanded hooks inherit the execution class of the decorated target: pure-local `COMPUTE` for a plain `$fn`; `ASYNC` (hooks run inside the target's `$handle[T]` continuation, completing through `$intr` / `$intr_cycle`) when the target is an `$async $fn`, `$routine` or `$micro_routine`. No hook introduces a SYNC-GATE; the library decorators that look blocking (`Retry` backoff, `RateLimit` token wait) are `ASYNC` suspend points (`$await` on a timer/token `$handle`), never thread parking. `Timed` reads the monotonic hardware clock (wait-free `COMPUTE`).
- **NOTE (errors)**: runtime-observable failures use `DecoratorError` (band `E14060..E14079`); expansion-time failures are symbolic compile diagnostics (`E_DEC_*`), mapped in Section 13.3. The legacy ordinals `ERR_DEC_001`..`ERR_DEC_007` survive as the mapping table there.
- **NOTE (receivers)**: method signatures carry no receiver parameter (owner rule R3-1); bodies reach the instance through `$cslf`.

## TABLE OF CONTENTS

15. Architecture, Simplicity Philosophy & `$default` Registration
16. Core Enumerations
17. Descriptors & Context Structs
18. Simple Builder & Adapter Classes
19. Declarative Flat `$dec` Syntax & Hook Phases (5.1 hook reference, 5.2 formal grammar, 5.3 parameters, 5.4 hook semantics matrix)
20. One-Line Construct Builders (`dec_from_*`)
21. Built-In Compiler Pipeline (`$pl`) & Formal State Machines (`$stmac`)
22. Ready-to-Use Combinators & Custom Decorator Cookbook
23. Usage-Site Decoration & One-Off Block Wrapping
24. Export Declarations (`$export`) & `$default` Prelude Manifest
25. Zero-Cost Lowering, Borrow Safety & Diagnostic Guarantees
26. Interoperability with Dynamic Runtime Hooks (`$std::hooks`)
27. Extended API Reference: Combinators, Edge Cases, Errors & Parity
28. Decorator Semantics in Depth (hygiene, async, generics, caching, ordering algebra)
29. Library Decorator Catalogue
30. Worked Examples
31. Migration Tables (Python / Java / Rust / C++ / TypeScript -> Vetra)
32. Tests & Benchmarks for Decorators

---

# 15. ARCHITECTURE, SIMPLICITY PHILOSOPHY & `$default` REGISTRATION

## 15.1 Why `$std::decorators` Eliminates Python Decorator Complexity

In Python, writing even a simple parameterized decorator requires three nested closures (`factory -> decorator -> wrapper`), `@functools.wraps` to avoid losing metadata, `*args, **kwargs` forwarding, and completely separate hacks (metaclasses/descriptors) if you want to modify classes—while structs, state machines, containers, or hardware pipelines cannot be cleanly decorated at all.

**In Vetra, building custom `$@` decorators uses ONE flat declarative form (`$dec`) or ONE-LINE construct builders (`dec_from_*`):**

| Complexity in Python `@` Decorators | Clean `$std::decorators` Design |
| :--- | :--- |
| 3 nested functions just to accept a parameter (`def log(lvl): def dec(fn): def wrap(*a, **kw): ...`) | **Single flat `$dec` block**—no nested closures ever required! |
| Needs `@dec` vs `@dec()` conditional argument hacks (`_func=None, *, ...`) | **Optional inline defaults** work natively with both `$@ MyDec` and `$@ MyDec(x <- 10)` automatically! |
| Must remember `@functools.wraps(fn)` or metadata breaks | **Metadata preserved automatically (`$preserve_meta: true` by default)** with zero code needed. |
| Only works cleanly on functions/classes | **Uniform flat hooks** cover functions, classes, structs, containers, state machines, pipelines, and usage blocks equally. |
| Combining decorators requires manual wrapper nesting | **Single call composition** (`dec_compose(A, B, C)`) or clean `$@` stacking. |

### Side-by-Side Comparison (Timed Retry Decorator):
```vetra
# Built in a few flat, readable lines — works with BOTH `$@ Retry` and `$@ Retry(max_tries <- 5)`:
$dec: "Retry"(u32 max_tries <- 3, u32 backoff_ms <- 10) for [Function, Routine] {
    $around($proceed): {
        for ($var: u32 attempt <- 1; attempt <= max_tries; attempt++) {
            $var: Result[$ret_t, $err_t] r <- $proceed_result();      # re-invokes the target with the original arguments
            if (r.is_ok() || attempt == max_tries) { $ret r.into_target_return(); }
            $await sleep_ms(backoff_ms * attempt);                    # ASYNC suspend point, never a thread park
        }
    }
}
```

> **PENDING CONVENTION (R2-C4-03)**: the older example of this file used Python-style `try { } except (Error e) { raise e; }`; Vetra has no exception statements, only `Result`/`?`/`$recover`/`$panic` ([`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §1-2). `$proceed_result() -> Result[R, E]` (non-propagating call of the wrapped target, `Err(PanicPayload)` after catching a `$panic` only when the decorator declares `$recover`), `$ret_t` / `$err_t` (the target's return/error types) and `into_target_return()` are proposed `$dec`-body helpers, not yet in conventions §14.3.

> **RESOLVED (R2 audit; conventions keywords §14.3 now states the single-shot / re-entrant split) (was PENDING R2-C4-11)**: [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) §14.3 says `$around` "must call `$proceed(...)` zero or one times", while this library's `Retry` calls the target up to `max_tries` times. Proposed reconciliation (documented in Section 13.2): `$proceed()` is the single-shot form (zero or one call, argument ownership may be consumed); `$proceed_result()` is the *re-entrant* form and is only legal when every argument is re-readable (borrowed or `Clone`; an `$own` argument moved by the first attempt makes the second call a use-after-move compile error `E0382`).

## 15.2 Sub-Namespace Layout & `$default` Prelude Integration
Because `$std::decorators` is embedded inside Vetra's **`$default`** standard library:
1. Direct `$default` imports resolve without filesystem searches or external dependencies.
2. Any `$dec` definition or `dec_from_*` builder exported under `$std::decorators` is resolved automatically inside `$@` chains unless shadowed locally.

| Sub-Namespace | Core Responsibilities | Compilation / Runtime Binding |
| :--- | :--- | :--- |
| **`$std::decorators::core`** | Flat `$dec` engine, `DecoratorSpec`, `InvocationContext`, `ProceedHandle` | Compile-time monomorphized / inline |
| **`$std::decorators::builders`** | 1-line constructors: `dec_from_fn`, `dec_from_class`, `dec_from_struct`, `dec_from_stmac`, `dec_from_pipeline`, `dec_from_container`, `dec_from_routine` | Zero-boilerplate adapter synthesis |
| **`$std::decorators::hooks`** | Structured flat phases (`$before`, `$after`, `$around`, `$on_error`, `$finally`, `$mix_fields`, `$mix_methods`, `$wrap_container`, `$on_transition`, `$on_stage`) | Direct AST hook injection |
| **`$std::decorators::compose`** | Ready combinators: `dec_compose`, `dec_chain`, `dec_conditional`, `dec_retry`, `dec_memoize`, `dec_timed`, `dec_rate_limit` | Stacks cleanly with `$std::routines` |
| **`$std::decorators::validate`** | Target-scope type checking, state-struct verification, post-expansion `$borrow_checker` validation | Static compile-time check |

```vetra
# Wildcard or selective $default ingestion:
at $env:$path::$default <- "std.decorators" get .
at $env:$path::$default <- "std.decorators.builders" get { "dec_from_fn", "dec_from_struct", "dec_from_pipeline" }
```

---

# 16. CORE ENUMERATIONS (`$enum`)

```vetra
$enum: DecoratorTargetScope {
    Any,             # Applicable across any target construct
    Function,        # Plain $fn functions
    Routine,         # $routine / $micro_routine / $nano_routine / $pico_routine
    Class,           # $cls / $obj OOP blueprints
    Struct,          # $struct value layouts
    Container,       # $buf, $arr, $list, $queue, $dict, $set, $chan, $deque
    Pipeline,        # $pl hardware/software staged pipelines
    ParamPipeline,   # $ppl / $parampipeline differentiable DL pipelines (LLMs, Transformers, MoE)
    StateMachine,    # $stmac state machines (with individual $struct states)
    UsageBlock       # Call-site expressions, loops, or scoped { ... } blocks
}

$enum: HookPhase {
    Before,          # Runs immediately before target callable executes
    After,           # Runs after successful return with access to $result
    Around,          # Full intercept receiving $proceed() handle
    OnError,         # Runs only if target raises an error ($err)
    Finally,         # Always runs on exit (success or error)
    MixFields,       # Injects fields/defaults into target $struct or $cls
    MixMethods,      # Injects methods into target $cls or trait interface
    OnInit,          # Runs after $cls/$struct construction ($build tail)
    WrapContainer,   # Upgrades/wraps target container storage or policies
    OnPush,          # Intercepts container insert / enqueue / push
    OnPop,           # Intercepts container remove / dequeue / pop
    OnEnterState,    # Intercepts $stmac entering any $struct: $state_*
    OnExitState,     # Intercepts $stmac leaving a $struct: $state_*
    OnTransition,    # Intercepts $stmac edge transition before commit
    OnStage,         # Injects logic before/after a $pl pipeline stage
    OnStall,         # Triggers on $pl hazard or $tc backpressure stall
    OnFlush          # Triggers when speculative $pl / $rob flushes
}

$enum: CompositionOrder {
    BottomUpStack,   # Python-identical default: inner wraps target first, outer wraps inner
    PipelineOrdered  # Left-to-right stage pipe order: dec_chain(A |> B |> C)
}

$enum: DecoratorLoweringMode {
    ZeroCostMonomorphized,   # Release/realtime default: flattens & inlines completely at compile time
    DynamicDispatch,         # Dev/JIT runtime-configurable wrapper table
    ScopedBlock              # Temporary usage-site wrapper active inside { ... } scope
}
```

---

# 17. DESCRIPTORS & CONTEXT STRUCTS (`$struct`)

Clean, small metadata structs passed into custom decorator hooks only when requested (omitting them incurs zero allocation):

```vetra
$struct: DecoratorSpec {
    $name: string;
    $allowed_targets: Arr[DecoratorTargetScope:8];
    $order: CompositionOrder;
    $preserve_meta: bool;        # Always true by default (no functools.wraps needed)
    $zero_cost: bool;
}

$struct: InvocationContext {
    $target_name: string;
    $arg_count: uint16;
    $caller_file: string;
    $caller_line: uint32;
    $timestamp_ns: uint64;
}

$struct: ProceedHandle {
    $can_proceed: bool;
    $attempt_num: uint32;
    $elapsed_ns: uint64;
}

$struct: StructMixinSpec {
    $field_prefix: string;
    $align_bytes: uint16;
    $overwrite_existing: bool;
}

$struct: ClassMixinSpec {
    $inject_methods: bool;
    $inject_build_hook: bool;
    $override_mode: string;   # "reject" | "wrap" | "replace"
}

$struct: ContainerWrapperSpec {
    $thread_safe: bool;
    $cache_aligned: bool;
    $max_capacity: uint64;
}

$struct: PipelineWrapperSpec {
    $target_stage: string;    # "ALL" | "IF" | "ID" | "EX" | "MEM" | "WB"
    $position: string;        # "before" | "after" | "around"
}

$struct: StmacWrapperSpec {
    $audit_transitions: bool;
    $enforce_guards: bool;
    $attach_supervisor_fsm: string;
}

$struct: DecoratorChainEntry {
    $decorator_id: uint32;
    $name: string;
    $priority: int16;
}

$struct: ComposedDecoratorConfig {
    $name: string;
    $chain: $list[DecoratorChainEntry];
    $lowering: DecoratorLoweringMode;
}
```

---

# 18. SIMPLE BUILDER & ADAPTER CLASSES (`$cls` / `$obj`)

If you prefer object-style builders over declarative `$dec` blocks—or want to assemble decorators dynamically at runtime—every adapter class below exposes clean, one-step methods:

```vetra
$cls: ($name <- "SimpleDecoratorBuilder") {
    $attr: spec: DecoratorSpec;

    $build: (string name) {
        $cslf.spec = DecoratorSpec { $name: name; $order: CompositionOrder.BottomUpStack; $preserve_meta: true; $zero_cost: true; };
    }

    $method: "for_targets"(Arr[DecoratorTargetScope:8] scopes) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "before"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "after"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "around"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "on_error"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "finally"($fn hook) -> SimpleDecoratorBuilder { $ret $cslf; }
    $method: "build"() -> DecoratorSpec { $ret $cslf.spec; }

    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "FunctionDecoratorAdapter") {
    $attr: phases: $list[HookPhase];
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "StructFieldInjector") {
    $attr: spec: StructMixinSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "ClassCapabilityMixer") {
    $attr: spec: ClassMixinSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "ContainerBehaviorWrapper") {
    $attr: spec: ContainerWrapperSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "PipelineStageDecorator") {
    $attr: spec: PipelineWrapperSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "StmacSupervisionDecorator") {
    $attr: spec: StmacWrapperSpec;
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "DecoratorComposer") {
    $attr: config: ComposedDecoratorConfig;
    $method: "append"(DecoratorSpec dec) -> DecoratorComposer { $ret $cslf; }
    $method: "$wrap"[Target](Target target) -> Target { $ret target; }
}

$cls: ($name <- "DecoratorContractVerifier") {
    $method: "validate"(DecoratorSpec spec, DecoratorTargetScope target_kind) -> Result[bool, string] {
        $ret Ok(true);
    }
}
```

---

# 19. DECLARATIVE FLAT `$dec` SYNTAX & HOOK PHASES

The **`$dec`** keyword eliminates nested closures completely. Every custom decorator is written in one flat block:

```text
$dec: "<DecoratorName>"(<optional_typed_params_with_defaults>) for [<AllowedTargets>] {
    <hook_phase_clauses>
}
```

## 19.1 Complete Flat Hook Phase Reference

| Hook Clause | Valid Targets | What It Receives Automatically | Typical Usage |
| :--- | :--- | :--- | :--- |
| **`$before`** | `Function`, `Routine`, `UsageBlock` | `$ctx` (`InvocationContext`), target params | Validation, auth checks, timer start, trace log |
| **`$after($result)`** | `Function`, `Routine`, `UsageBlock` | Return value `$result`, `$ctx` | Metrics emit, post-condition verify, result transform |
| **`$around($proceed)`** | `Function`, `Routine`, `UsageBlock` | `$proceed()` call handle, `$ctx` | Retries, caching/memoization, conditional skip |
| **`$on_error($err)`** | `Function`, `Routine`, `UsageBlock` | Raised error `$err`, `$ctx` | Error mapping, telemetry alert, DLQ push |
| **`$finally`** | `Function`, `Routine`, `UsageBlock` | `$ctx` | Guaranteed cleanup, mutex/channel release |
| **`$mix_fields`** | `Struct`, `Class` | Target layout builder | Injecting shared `$id`, timestamps, `@align(64)`, headers |
| **`$mix_methods`** | `Class` | Target class interface | Injecting `.serialize()`, `.lock()`, `.metrics()` |
| **`$on_init`** | `Struct`, `Class` | Newly constructed `$cslf` | Post-build field validation & registration |
| **`$wrap_container`** | `Container` | Container config (`cap`, `tier`) | Upgrading `$arr`/`$buf` into ring/deque/bounded |
| **`$on_push` / `$on_pop`** | `Container` | Element `item` | Bounds checks, filtering, counters, `$tc` push notify |
| **`$on_enter_state` / `$on_exit_state` / `$on_transition`** | `StateMachine` | `$from_state`, `$to_state` (`&$state_*`) | Transition logging, invariants, supervisor triggers |
| **`$on_stage` / `$on_stall` / `$on_flush`** | `Pipeline` | Stage ID (`IF..WB`), `$latch` ref | Per-stage PMU timing, hazard recovery hooks |

> **Zero Optional-Argument Confusion**: When all `$dec` parameters define defaults (e.g. `(string tag <- "DEFAULT", bool log_args <- false)`), callers can invoke **either** `$@ TagIt` **or** `$@ TagIt(tag <- "AUTH")` with zero extra wrapper code!

## 19.2 Formal Grammar

```text
dec_decl    := "$dec" ":" STRING [ "(" param_list ")" ] "for" "[" target { "," target } "]" "{" { dec_var | hook_clause } "}"
target      := "Any" | "Function" | "Routine" | "Class" | "Struct" | "Container" | "Pipeline" | "ParamPipeline" | "StateMachine" | "UsageBlock"
param_list  := param { "," param }                       # typed parameter with optional "<- default", exactly as for a $fn (struct,classes-and-functions 3.4)
dec_var     := "$var" ":" type ident [ "<-" expr ] ";"   # per-application state (see 5.3)
hook_clause := HOOK [ "(" ident { "," ident } ")" ] ":" block
HOOK        := "$before" | "$after" | "$around" | "$on_error" | "$finally"
             | "$mix_fields" | "$mix_methods" | "$on_init"
             | "$wrap_container" | "$on_push" | "$on_pop"
             | "$on_enter_state" | "$on_exit_state" | "$on_transition"
             | "$on_stage" | "$on_stall" | "$on_flush"
use_site    := "$@" name [ "(" [ arg { "," arg } ] ")" ] NEWLINE target          # arg: positional or `name <- value`
```

Rules: a `$dec` is *declared* once and *applied* any number of times; each application gets its own copy of the `$var` state (Section 5.3). Parameter defaults make both `$@ Name` and `$@ Name()` and `$@ Name(p <- v)` legal. Hook clauses not valid for a declared target scope are rejected at declaration (`E_DEC_INVALID_HOOK_PHASE`, Section 13.3). Declaring two hooks of the same phase in one `$dec` is an error (merge them); multiple *decorators* may of course be stacked.

## 19.3 Parameters and Per-Application State

- **Parameters** are ordinary typed parameters. An argument that is a compile-time constant is substituted at expansion (constant-folded: `Retry(max_tries <- 5)` unrolls nothing, it just fixes the bound); an argument that is a run-time value (`Retry(max_tries <- cfg.retries)`) is captured *by value* into the wrapper's frame at the application site (for a function target: evaluated once per **definition** is impossible for a run-time value, so such an application is only legal at a `UsageBlock` or on a nested `$fn` defined inside the scope that owns the value). Zero-cost inlining is unaffected in both cases.
- **`$var` inside a `$dec`** (e.g. `Timed`'s `$var: uint64 t0;`) declares state with the lifetime of **one invocation** of the decorated callable (it lives in the generated wrapper's frame, `COMPUTE`, no heap). Cross-invocation state (counters, caches, token buckets) is declared `$static $var` (one copy per *application*, shared by all invocations and therefore `$atomic` or lock-protected; `E_DEC_BORROW_CONFLICT` otherwise).

> **PENDING CONVENTION (R2-C4-04)**: conventions §14.3 state only that shared decorator state must be `$atomic`/locked; the per-invocation vs per-application distinction (`$var` vs `$static $var` inside `$dec`) is proposed here.

## 19.4 Hook Semantics Matrix

| Hook | Runs when | Can read | Can change | Order with several decorators (outer = listed first) | On `Err` / `$panic` of the target |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `$before` | before the target body | args, `$ctx` | may replace arguments by returning a new argument tuple (`$ret Args(...)`); may abort by `$ret` of a target-typed value (short-circuit) | outer before inner | not run if an earlier `$before` short-circuited |
| `$after($result)` | after normal return | `$result`, `$ctx` | may rewrite `$result` (`$ret new`) | inner before outer (unwinding) | skipped |
| `$around($proceed)` | wraps the call | all | everything | outer wraps inner | the decorator sees the failure through `$proceed_result()` and decides |
| `$on_error($err)` | target returned `Err` / `$err` raised / `$panic` caught under `$recover` | error value, `$ctx` | may map the error (`$ret Err(new)`), or recover with `$ret Ok(v)` | inner before outer | this *is* the failure path |
| `$finally` | always, last | `$ctx` | nothing (cannot change result or suppress a panic) | inner before outer | runs, then failure continues |
| `$mix_fields` | at expansion, on `Struct`/`Class` | layout builder | adds fields | declaration order of decorators | collisions: `E_DEC_MIXIN_COLLISION` |
| `$mix_methods` | at expansion, on `Class` | class interface | adds methods | same | same |
| `$on_init` | after construction | `$cslf` | may validate/register; returns `Result` | same | constructor `Err` propagates |
| `$wrap_container` / `$on_push` / `$on_pop` | container policy / per element | config, `item` | `$ret Skip` drops the item | decl order | must be non-blocking |
| `$on_enter_state` / `$on_exit_state` / `$on_transition` | `$stmac` events | `$from_state`, `$to_state` | `$ret Veto` blocks the transition (guards only) | decl order | `E_DEC_STMAC_INVALID` if non-`$struct` state |
| `$on_stage` / `$on_stall` / `$on_flush` | `$pl` events | stage id, `$latch` | none (observe only) | decl order | n/a |

Stacking order (`$@ A` above `$@ B` above `$fn`): `A.$before -> B.$before -> body -> B.$after -> A.$after` (Section 13.2).

---

# 20. ONE-LINE CONSTRUCT BUILDERS (`dec_from_*`)

When you already have a normal **function, class, struct, state machine, pipeline, routine, or container** written in your codebase, `$std::decorators` lets you convert it into a reusable `$@` decorator in **one line** using the `dec_from_*` builder family:

| Builder Function | Source Input | Resulting `$@` Decorator Behavior |
| :--- | :--- | :--- |
| **`dec_from_fn`** | Plain `$fn` hooks (`before`, `after`, `around`, `on_error`) | Turns ordinary helper functions into an instant `$@` function/routine/block decorator. |
| **`dec_from_class`** | Any `$cls` blueprint (attributes + methods) | Injects that class's attributes & methods cleanly onto any target `$cls` or instance (mixin with zero metaclasses). |
| **`dec_from_struct`** | Any `$struct` layout | Prepends/appends that struct's fields & alignment onto any target `$struct`, `$cls`, or state struct. |
| **`dec_from_stmac`** | Any `$stmac` FSM | Attaches that FSM as a lifecycle supervisor or transition guard atop another `$stmac`, `$cls`, or `$worker_pool`. |
| **`dec_from_pipeline`** | Any `$pl` pipeline | Turns an existing `$pl` (`none`/`serial`/`parallel`) into a `$@` decorator wrapping functions, loops, or containers inside that pipeline! |
| **`dec_from_container`** | Any container (`$buf`, `$chan`, `$deque`, `$queue`) | Upgrades plain variables, structs, or targets to use that container's backing buffer/ring/deque semantics. |
| **`dec_from_routine`** | Any `$routine` / `$micro_routine` / `$nano_routine` | Runs any decorated function or block asynchronously via `~>` at that routine tier! |

```vetra
# Function signatures of all 7 one-line builders in $std::decorators::builders:
$fn:"dec_from_fn"($fn before_fn <- null, $fn after_fn <- null, $fn on_err_fn <- null) -> DecoratorSpec {}
$fn:"dec_from_class"(string class_name, bool inject_init <- true) -> DecoratorSpec {}
$fn:"dec_from_struct"(string struct_name, uint16 align_bytes <- 8) -> DecoratorSpec {}
$fn:"dec_from_stmac"(string stmac_name, bool enforce_guards <- true) -> DecoratorSpec {}
$fn:"dec_from_pipeline"(string pipeline_name, string stage_target <- "ALL") -> DecoratorSpec {}
$fn:"dec_from_container"(string container_type_name, uint64 cap <- 1024) -> DecoratorSpec {}
$fn:"dec_from_routine"(RoutineTier tier, string pool_name <- "default_ht_pool") -> DecoratorSpec {}
```

### Concrete One-Line Builder Examples (Zero Boilerplate!):
```vetra
# 1. From plain Functions -> TimedAudit decorator:
$fn:"log_start"(InvocationContext ctx) { log("[START]", ctx.$target_name); }
$fn:"log_end"(InvocationContext ctx)   { log("[DONE]", ctx.$target_name); }
$var: DecoratorSpec TimedAudit <- dec_from_fn(before_fn: log_start, after_fn: log_end);

# 2. From a Struct -> TraceHeader fields decorator:
$struct: TraceHeader { $trace_id: uint64; $span_id: uint32; $created_ns: uint64; }
$var: DecoratorSpec WithTraceHeader <- dec_from_struct("TraceHeader", align_bytes: 64);

# 3. From a Class -> MetricsMixin decorator:
$cls: ($name <- "MetricsMixin") {
    $attr: call_count: atomic[uint64];
    $method: "get_calls"() -> uint64 { $ret $cslf.call_count.load(); }
}
$var: DecoratorSpec WithMetrics <- dec_from_class("MetricsMixin");

# 4. From a State Machine -> AuditFsm decorator:
$var: DecoratorSpec SuperviseWithTc <- dec_from_stmac("stmac_tc_watermark_orchestrator_fsm");

# 5. From a Pipeline -> FastParallelPipe decorator:
$var: DecoratorSpec WithParallel8W <- dec_from_pipeline("pl_parallel_superscalar_rob_8w");

# 6. From a Container -> LockFreeRing decorator:
$var: DecoratorSpec AsMpmcRing <- dec_from_container("BoundedMpmcChanRing", cap: 4096);

# Now attach ANY of them cleanly via $@ at top of definitions or usages!
$@ WithTraceHeader
$struct: OrderEvent { $order_id: uint64; $amount_cents: int64; }

$@ TimedAudit
$@ WithMetrics
$cls: ($name <- "OrderService") {
    $@ WithParallel8W
    $fn:"process_batch"($arr[OrderEvent:1024] orders) -> uint32 { $ret 1024; }
}
```

---

# 21. BUILT-IN COMPILER PIPELINE (`$pl`) & FORMAL STATE MACHINES (`$stmac`)

## 21.1 Decorator Resolution & Zero-Cost Expansion Pipeline (`pl_decorator_lowering_4stage`)
```vetra
$pl: ($name <- "pl_decorator_lowering_4stage"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $stage: "RESOLVE"    <- $fn:"resolve_dec_symbol_in_default"() |> $latch[IF_ID];
    $stage: "TYPECHECK"  <- $fn:"verify_target_scope_and_params"() |> $latch[ID_EX];
    $stage: "FLATTEN"    <- $fn:"expand_hooks_bottom_up"()         |> $latch[EX_MEM];
    $stage: "MONOMORPH"  <- $fn:"inline_release_zero_overhead"();
}
```

## 21.2 Formal State Machines (`$stmac`)
Strictly honoring the **State Struct Invariant**, every individual state is declared as its own `$struct: $state_...`:

```vetra
# 1. Custom Decorator Lifecycle FSM (stmac_custom_decorator_lifecycle_fsm)
$struct: $state_dec_unregistered   { $id: 0; $name: "DEC_UNREGISTERED";   }
$struct: $state_dec_factory_eval   { $id: 1; $name: "DEC_FACTORY_EVAL";   }
$struct: $state_dec_binding_target { $id: 2; $name: "DEC_BINDING_TARGET"; }
$struct: $state_dec_weaving_hooks  { $id: 3; $name: "DEC_WEAVING_HOOKS";  }
$struct: $state_dec_active         { $id: 4; $name: "DEC_ACTIVE";         }
$struct: $state_dec_scoped_exit    { $id: 5; $name: "DEC_SCOPED_EXIT";    }

$stmac: ($name <- "stmac_custom_decorator_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dec_unregistered;

    $transition: ($from <- &$state_dec_unregistered, $to <- &$state_dec_factory_eval, $guard <- (has_args == true)) {
        $current_state <- &$state_dec_factory_eval;
    }
    $transition: ($from <- &$state_dec_unregistered, $to <- &$state_dec_binding_target, $guard <- (has_args == false)) {
        $current_state <- &$state_dec_binding_target;
    }
    $transition: ($from <- &$state_dec_factory_eval, $to <- &$state_dec_binding_target, $guard <- (config_ready == true)) {
        $current_state <- &$state_dec_binding_target;
    }
    $transition: ($from <- &$state_dec_binding_target, $to <- &$state_dec_weaving_hooks, $guard <- (scope_valid == true)) {
        $current_state <- &$state_dec_weaving_hooks;
    }
    $transition: ($from <- &$state_dec_weaving_hooks, $to <- &$state_dec_active, $guard <- (hooks_inlined == true)) {
        $current_state <- &$state_dec_active;
    }
    $transition: ($from <- &$state_dec_active, $to <- &$state_dec_scoped_exit, $guard <- (usage_scope_ended == true)) {
        $current_state <- &$state_dec_scoped_exit;
    }
}

# 2. Around/Hook Execution State Machine (stmac_around_invocation_fsm)
$struct: $state_inv_ready        { $id: 0; $name: "INV_READY";        }
$struct: $state_inv_before       { $id: 1; $name: "INV_BEFORE";       }
$struct: $state_inv_proceeding   { $id: 2; $name: "INV_PROCEEDING";   }
$struct: $state_inv_after_ok     { $id: 3; $name: "INV_AFTER_OK";     }
$struct: $state_inv_on_error     { $id: 4; $name: "INV_ON_ERROR";     }
$struct: $state_inv_finally_done { $id: 5; $name: "INV_FINALLY_DONE"; }

$stmac: ($name <- "stmac_around_invocation_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_inv_ready;

    $transition: ($from <- &$state_inv_ready, $to <- &$state_inv_before, $guard <- (invoked == true)) {
        $current_state <- &$state_inv_before;
    }
    $transition: ($from <- &$state_inv_before, $to <- &$state_inv_proceeding, $guard <- (before_ok == true)) {
        $current_state <- &$state_inv_proceeding;
    }
    $transition: ($from <- &$state_inv_proceeding, $to <- &$state_inv_after_ok, $guard <- (returned_ok == true)) {
        $current_state <- &$state_inv_after_ok;
    }
    $transition: ($from <- &$state_inv_proceeding, $to <- &$state_inv_on_error, $guard <- (raised_error == true)) {
        $current_state <- &$state_inv_on_error;
    }
    $transition: ($from <- &$state_inv_after_ok, $to <- &$state_inv_finally_done, $guard <- (after_done == true)) {
        $current_state <- &$state_inv_finally_done;
    }
    $transition: ($from <- &$state_inv_on_error, $to <- &$state_inv_finally_done, $guard <- (error_handled == true)) {
        $current_state <- &$state_inv_finally_done;
    }
}
```

---

# 22. READY-TO-USE COMBINATORS & CUSTOM DECORATOR COOKBOOK

`$std::decorators::compose` provides reusable combinators and built-in everyday custom decorators ready out of the box from `$default`:

```vetra
$fn:"dec_compose"(DecoratorSpec a, DecoratorSpec b) -> ComposedDecoratorConfig {}
$fn:"dec_chain"($list[DecoratorSpec] chain) -> ComposedDecoratorConfig {}
$fn:"dec_conditional"(bool cond, DecoratorSpec then_dec, DecoratorSpec else_dec) -> DecoratorSpec {}

$dec: "Timed"(string unit <- "us") for [Function, Routine, Pipeline, UsageBlock] {
    $var: uint64 t0;
    $before: { t0 <- hw_clock_ns(); }
    $after($result): { log("Elapsed", unit, ":", (hw_clock_ns() - t0)); }
}

$dec: "Memoize"(uint32 max_entries <- 1024) for [Function] {
    $around($proceed): { $ret cache_lookup_or_compute(max_entries, $proceed); }
}

$dec: "RateLimit"(uint32 ops_per_sec <- 10_000) for [Function, Routine, Container] {
    $before: { token_bucket_acquire(ops_per_sec); }
}
```

## 22.1 Custom Container, Pipeline & State Machine Decorators via `$dec`
```vetra
# Custom Container Decorator: bounds check + counter telemetry on push/pop
$dec: "BoundedTelemetryQueue"(uint64 max_len <- 2048) for [Container] {
    $wrap_container: { $capacity <- max_len; $thread_safe <- true; }
    $on_push($item): { metrics.incr("enqueued"); }
    $on_pop($item):  { metrics.incr("dequeued"); }
}

$@ BoundedTelemetryQueue(max_len <- 4096)
$var: $queue[TaskPacket] work_queue;

# Custom Pipeline Decorator: traces every stage latch & recovers cleanly on $stall
$dec: "StageLatencyMonitor"(string tag <- "PIPE") for [Pipeline] {
    $on_stage($stage_id): { log(tag, "stage active:", $stage_id); }
    $on_stall($cycles):    { metrics.add("stall_cycles", $cycles); }
}

$@ StageLatencyMonitor(tag <- "INGEST")
$pl: ($name <- "custom_ingest_pl"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 4) {
    $stage: "IF" <- fetch_packets() |> $latch[IF_ID];
    $stage: "EX" <- decode_packets();
}

# Custom State Machine Decorator: audits every state struct transition cleanly
$dec: "AuditTransitions"() for [StateMachine] {
    $on_transition($from_state, $to_state): {
        log("FSM transition:", $from_state.$name, "->", $to_state.$name);
    }
}

$struct: $state_idle   { $id: 0; $name: "IDLE"; }
$struct: $state_active { $id: 1; $name: "ACTIVE"; }

$@ AuditTransitions
$stmac: ($name <- "audited_device_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_idle;
    $transition: ($from <- &$state_idle, $to <- &$state_active, $guard <- (enable == true)) {
        $current_state <- &$state_active;
    }
}
```

## 22.2 Composing Custom `$std::decorators` Alongside `$std::routines` Parallel Accelerators
```vetra
# Combine user-built Retry & Timed with $std::routines worker pool + superscalar pipeline!
$var: ComposedDecoratorConfig FastSafeBulk <- dec_compose(
    Timed(unit <- "us"),
    Retry(max_tries <- 3)
);

$@ TrafficControllerGovernor($high_watermark <- 85%, $low_watermark <- 30%)
$@ FastSafeBulk
$@ HyperthreadWorkerPool($hyperthreads <- 8, $tier <- MicroRoutine)
$fn:"bulk_process_records"(Arr[Record:8192] recs) -> uint64 {
    $ret process_all(recs);
}
```

---

# 23. USAGE-SITE DECORATION & ONE-OFF BLOCK WRAPPING

Without changing any global function, struct, or class definition, place any custom **`$@`** decorator immediately above a **single call**, **loop**, **container expression**, or **scoped `{ ... }` block**:

```vetra
$fn:"run_workload"(Arr[Packet:2048] pkts) {
    # 1. One-off call-site decoration (applies Timed + Retry to ONLY this call)
    $@ Timed(unit <- "ms")
    $@ Retry(max_tries <- 5)
    sync_remote_checkpoint();

    # 2. Scoped block decoration (runs plain loop on parallel worker pool + timing)
    $@ Timed(unit <- "us")
    $@ HyperthreadWorkerPool($hyperthreads <- 8, $tier <- NanoRoutine) {
        for ($var: u32 i <- 0; i < 2048; i++) {
            hash_and_sign(pkts[i]);
        }
    }
}
```

---

## 23.1 Deep Learning & `$ppl` / `$parampipeline` Built-In Decorators (`$std::dl` / `$std::flowchart`)
```vetra
$dec: "flowchart_parampipeline"(str schedule <- "1f1b", bool force_static <- true) for [ParamPipeline] {
    $before: { $target.enforce_static_non_parametric(force_static, schedule); }
}
$dec: "torch_compile"(str backend <- "inductor", str mode <- "default", bool fullgraph <- true) for [Function, Class, ParamPipeline] {
    $around($proceed): { $ret DlCompiler::compile_callable($proceed, backend, mode, fullgraph); }
}
$dec: "tf_function"(bool jit_compile <- true, bool reduce_retracing <- true) for [Function, ParamPipeline] {
    $around($proceed): { $ret TfFunction::trace_callable($proceed, jit_compile, reduce_retracing); }
}
$dec: "no_grad"() for [Function, UsageBlock] {
    $around($proceed): { $var: NoGradGuard g <- NoGradGuard::enter(); $ret $proceed(); }
}
$dec: "custom_gradient"(str vjp_rule_name) for [Function, Routine] {
    $around($proceed): { $ret AutogradFunction::bind_custom_vjp($proceed, vjp_rule_name); }
}
$dec: "ml_static_lane"(str lane_prefix <- "ml::") for [Class, Struct, ParamPipeline] {
    $before: { $target.freeze_for_ppl_static_lane(lane_prefix); }
}
$dec: "dl_diff_lane"(str lane_prefix <- "dl::") for [Class, ParamPipeline] {
    $before: { $target.bind_differentiable_lane(lane_prefix); }
}
$dec: "hybrid_ste_bridge"(str bridge_policy <- "StraightThrough") for [Function, ParamPipeline] {
    $around($proceed): { $ret $proceed.with_surrogate_jacobian(bridge_policy); }
}
```

- **Standard Library `$@` Interrupt Decorators (`$std::interrupts`)**: Declarative interrupt decorators `$@ InterruptHandler(vector, priority, ist, auto_eoi)`, `$@ CustomInterrupt(name, trigger, storm_hz)`, `$@ IrqCriticalSection`, and `$@ IrqNoAllocGuard` are defined via the same `$dec` hook model in [`std-interrupts-library.md`](../systems/std-interrupts-library.md).

---

# 24. EXPORT DECLARATIONS (`$export`) & `$default` PRELUDE MANIFEST

Public APIs exported by [`std-higher-order-functions-library.md`](std-higher-order-functions-library.md) conforming to the 22-category `$export` taxonomy (available under `$default` via `at $env:$path::$default <- "std.decorators" get .`):

```vetra
$export: {
    $obj: {
        SimpleDecoratorBuilder,
        FunctionDecoratorAdapter,
        StructFieldInjector,
        ClassCapabilityMixer,
        ContainerBehaviorWrapper,
        PipelineStageDecorator,
        StmacSupervisionDecorator,
        DecoratorComposer,
        DecoratorContractVerifier
    };
    $fn: {
        dec_from_fn,
        dec_from_class,
        dec_from_struct,
        dec_from_stmac,
        dec_from_pipeline,
        dec_from_container,
        dec_from_routine,
        dec_compose,
        dec_chain,
        dec_conditional,
        dec_retry,
        dec_memoize,
        dec_timed,
        dec_rate_limit,
        dec_to_hook,
        hook_to_dec,
        Retry,
        Timed,
        Memoize,
        RateLimit,
        BoundedTelemetryQueue,
        StageLatencyMonitor,
        AuditTransitions,
        flowchart_parampipeline,
        torch_compile,
        tf_function,
        no_grad,
        custom_gradient,
        ml_static_lane,
        dl_diff_lane,
        hybrid_ste_bridge
    };
    $pl: {
        pl_decorator_lowering_4stage
    };
    $struct: {
        DecoratorSpec,
        InvocationContext,
        ProceedHandle,
        StructMixinSpec,
        ClassMixinSpec,
        ContainerWrapperSpec,
        PipelineWrapperSpec,
        StmacWrapperSpec,
        DecoratorChainEntry,
        ComposedDecoratorConfig,
        $state_dec_unregistered,
        $state_dec_factory_eval,
        $state_dec_binding_target,
        $state_dec_weaving_hooks,
        $state_dec_active,
        $state_dec_scoped_exit,
        $state_inv_ready,
        $state_inv_before,
        $state_inv_proceeding,
        $state_inv_after_ok,
        $state_inv_on_error,
        $state_inv_finally_done
    };
    $enum: {
        DecoratorTargetScope,
        HookPhase,
        CompositionOrder,
        DecoratorLoweringMode,
        DecoratorError
    };
    $stmac: {
        stmac_custom_decorator_lifecycle_fsm,
        stmac_around_invocation_fsm
    }
}
```

---

# 25. ZERO-COST LOWERING, BORROW SAFETY & DIAGNOSTIC GUARANTEES

| Diagnostic Code | Condition | Compiler Resolution |
| :--- | :--- | :--- |
| `E_DEC_TARGET_MISMATCH` | `$@` applied to construct outside declared `for [...]` scope | Rejected at AST expansion with valid target scope hint |
| `E_DEC_BORROW_CONFLICT` | `$before`/`$after` hook aliases mutable borrow held by `$proceed` | Caught by post-expansion `$borrow_checker` pass |
| `E_DEC_STMAC_INVALID` | State machine decorator references non-`$struct` state | Enforces strict `$struct: $state_*` invariant |

- **Zero Runtime Closure Overhead**: In `release` and `realtime` profiles, `pl_decorator_lowering_4stage` evaluates static `$dec` parameters at compile time and inlines `$before`/`$after`/`$around` hooks directly into target SSA IR—producing machine code identical to hand-written inline logic.
- **Post-Expansion Borrow Safety**: Because `$borrow_checker` runs *after* `$@` expansion and `$mix_fields`/`$wrap_container` injections, custom decorators can never introduce use-after-move bugs, unaligned structs, or cross-hyperthread data races.
- **State Struct Invariant Preservation**: `StmacSupervisionDecorator` and `$on_transition` hooks statically guarantee every state attached or inspected remains a valid individual `$struct: $state_...` descriptor.

---

# 26. INTEROPERABILITY WITH DYNAMIC RUNTIME HOOKS (`$std::hooks`)

While `$std::decorators` (`$dec`) performs **compile-time static aspect injection** with zero runtime dispatch overhead, [`std-hooks-library.md`](std-hooks-library.md) (`$std::hooks`) provides **dynamic, attachable/detachable, priority-ordered runtime hooks** (`RemovableHandle`, `HookGuard`, `HookRegistry`) across PyTorch-parity ML/DL modules, `$vmem` slabs, loops, functions, and engine passes:

| Dimension | `$std::decorators` (`$dec`) | `$std::hooks` (`HookRegistry` / `RemovableHandle`) |
| :--- | :--- | :--- |
| **Binding Time** | Compile-time AST/SSA expansion | Runtime dynamic attach/detach/suspend |
| **Removal** | Permanent for the decorated symbol | Instant via `handle.remove()` or RAII `HookGuard` |
| **Target Scope** | Annotated declarations (`$fn`, `$cls`, `$struct`, `$stmac`, `$pl`) | Any live instance, `Module`, `$param`, `$vmem` slab, loop, or engine pass |
| **Interop** | `dec_to_hook($dec)` wraps a static decorator into a `RemovableHandle` callback | `hook_to_dec(hook_fn)` promotes a runtime hook into a zero-cost compile-time `$dec` |

---

# 27. EXTENDED API REFERENCE: COMBINATORS, EDGE CASES, ERRORS & PARITY (`$std::decorators`)

## 27.1 Ready Combinator Signatures (`$std::decorators::compose`)

```vetra
$fn:"dec_retry"(u32 max_tries <- 3u, u32 backoff_ms <- 10u) -> DecoratorSpec;
$fn:"dec_memoize"(u32 max_entries <- 1024u, bool thread_safe <- true) -> DecoratorSpec;
$fn:"dec_timed"(string unit <- "us") -> DecoratorSpec;
$fn:"dec_rate_limit"(u32 ops_per_sec <- 10_000u) -> DecoratorSpec;
$fn:"dec_to_hook"(DecoratorSpec spec) -> $std::hooks::HookCallback;
$fn:"hook_to_dec"($std::hooks::HookCallback cb) -> DecoratorSpec;
```

## 27.2 Stacking Order, `$proceed()` Semantics & Edge Cases

- **Stacking order**: when multiple `$@` decorators are stacked above a declaration (`$@ A` above `$@ B` above `fn`), `BottomUpStack` wraps `B` around `fn` first and `A` around `B(fn)` (identical to Python `@A` / `@B` execution order: `A.$before` -> `B.$before` -> `fn` -> `B.$after` -> `A.$after`). Use `CompositionOrder::PipelineOrdered` in `dec_chain` for left-to-right `A |> B |> C`.
- **`$around($proceed)` call multiplicity**: the single-shot `$proceed()` is called `0` times (short-circuit / cache hit in `Memoize`) or `1` time (normal pass-through), per [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) §14.3; calling it twice is a compile error where visible and `ERR_DEC_PROCEED_REUSE` under `DynamicDispatch`. Re-invocation (`Retry`, `CircuitBreaker` half-open probes) uses `$proceed_result()`, which re-runs the target with the original argument tuple and is legal only when every argument is re-readable (borrowed or `Clone`; see `R2-C4-11`). Calling either form without forwarding arguments reuses the original call's argument tuple with zero copy.
- **`$finally` guarantee**: `$finally` executes on normal return, `$err` propagation, and `$panic` unwinding; it may NOT suppress a `$panic` or overwrite a non-error return value.
- **`$mix_fields` collision policy**: if an injected field already exists on the target `$struct` or `$cls`, `StructMixinSpec.override_mode` (`"reject"` default, `"wrap"`, `"replace"`) governs resolution (`ERR_DEC_004` on `"reject"`).
- **Generic targets**: decorating a generic `$fn[T]` or `$cls[T]` expands the `$dec` body *before* monomorphization so `$borrow_checker` and `$requires` constraints are verified per concrete `T`.
- **Cycle detection**: a `$dec` body that directly or indirectly triggers itself at compile-time expansion fails with `ERR_DEC_005` (`E_DEC_CYCLE_DETECTED`).

## 27.3 Error Codes: `DecoratorError` and Compile-Time Diagnostics

The legacy table `ERR_DEC_001`..`ERR_DEC_007` mixes *expansion-time* diagnostics (the compiler rejects the program) and *run-time* conditions. Per error doc §8.9 ordinal ids are names, not numbers, so the six expansion-time diagnostics keep their symbolic names (`E_DEC_*`), and the run-time-observable conditions form the registered enum `DecoratorError`:

```vetra
@error_band("E14060..E14079")
$enum: DecoratorError : u16 {
    ERR_DEC_MEMO_UNHASHABLE     = 14060,   # legacy ERR_DEC_007 (dynamic path: Memoize over any/FFI parameters that are not Hashable)
    ERR_DEC_RATE_LIMITED        = 14061,   # RateLimit(policy <- Reject): no token available
    ERR_DEC_INVALID_PARAM       = 14062,   # decorator argument out of range (max_tries == 0, ops_per_sec == 0, empty chain) in a dec_* builder
    ERR_DEC_PROCEED_REUSE       = 14063,   # single-shot $proceed() called twice under DynamicDispatch lowering
    ERR_DEC_BUILD_FAILED        = 14064,   # dec_from_* cannot resolve the named construct, or dec_compose has no common target scope
    ERR_DEC_RETRY_EXHAUSTED     = 14065    # Retry over a target whose error type cannot carry the last failure (unit-returning, panic converted)
}
```

| Legacy | Kind | Name | Trigger |
| :--- | :--- | :--- | :--- |
| `ERR_DEC_001` | compile diagnostic | `E_DEC_TARGET_MISMATCH` | `$@` applied to construct outside declared `for [...]` `DecoratorTargetScope` |
| `ERR_DEC_002` | compile diagnostic | `E_DEC_BORROW_CONFLICT` | `$before`/`$after` hook aliases a `&mut` borrow held by `$proceed` |
| `ERR_DEC_003` | compile diagnostic | `E_DEC_STMAC_INVALID` | State machine decorator references non-`$struct` state (an `E4001`-class violation) |
| `ERR_DEC_004` | compile diagnostic | `E_DEC_MIXIN_COLLISION` | `$mix_fields` / `$mix_methods` collides with existing member under `"reject"` mode |
| `ERR_DEC_005` | compile diagnostic | `E_DEC_CYCLE_DETECTED` | Recursive compile-time `$dec` expansion cycle |
| `ERR_DEC_006` | compile diagnostic | `E_DEC_INVALID_HOOK_PHASE` | Hook clause (e.g. `$on_stage`) used in a `$dec` whose scope excludes that target |
| `ERR_DEC_007` | compile diagnostic + `DecoratorError::ERR_DEC_MEMO_UNHASHABLE` | `E_DEC_MEMO_UNHASHABLE` | `@Memoize` applied to a function whose parameters do not satisfy `Hashable + Equatable` (static: compile error; dynamic parameters: run-time `Err`) |

> **PENDING CONVENTION (R2-C4-12)**: the six `E_DEC_*` compile diagnostics have no numeric registry slot (symbolic names only; `E_DEC_STMAC_INVALID` is an instance of `E4001`). Proposal: six consecutive numbers in the `E4000`-range `$stmac`/decorator sub-slot or a new `E1500`-range macro/decorator sub-slot assigned by the registrar.

## 27.4 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: stateless `$dec` wrappers (`Timed`, `Retry`) add zero shared state and are `Send + Sync`. `Memoize(thread_safe: true)` backs its LRU table in `$vmem.$tier2_dram` guarded by a sharded `SharedMutex`; `RateLimit` uses a lock-free `Atomic[u64]` token bucket.
- **Ownership**: `InvocationContext` is stack-allocated with call-scoped borrow lifetime; strings inside `$ctx` are `.rodata` slices (`&str` into `.rodata`) with zero heap allocation.

| Feature | C++ | Python | Rust | Java | Vetra (`$std::decorators`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Function wrapping | Templates / lambdas | `@decorator` (nested closures) | `#[proc_macro_attribute]` | `@Aspect` / dynamic proxy | Flat `$dec` (`$before`/`$after`/`$around`) |
| Metadata preservation | n/a | `@functools.wraps` | Preserved by macro | Reflection `@Retention` | Automatic (`$preserve_meta: true`) |
| Struct/Class mixins | CRTP / inheritance | Metaclasses / `__init_subclass__` | `#[derive(...)]` | Annotation processors | `$mix_fields`, `$mix_methods`, `dec_from_class` |
| Call-site block wrap | RAII scope guard | `with contextmanager:` | Macro block | Try-with-resources | Usage-site `$@ Dec { ... }` |

## 27.5 Test & Benchmark Guidance

- **Zero-cost verification**: inspect emitted MIR/assembly in `release` profile for `$@ Timed` / `$@ Retry` to confirm closure elimination and inline expansion.
- **Stacking order test**: stack `$@ LogA` over `$@ LogB` and assert exact `A_before -> B_before -> body -> B_after -> A_after` trace order.

```vetra
at $env:$path::$default <- "std.decorators" get { "dec_compose", "Timed", "Memoize" }

$@ Memoize(max_entries <- 256u)
$@ Timed(unit <- "ns")
$fn:"fib_fast"(u64 n) -> u64 {
    if (n <= 1u) { $ret n; }
    $ret fib_fast(n - 1u) + fib_fast(n - 2u);
}
```

---

# 28. DECORATOR SEMANTICS IN DEPTH

## 28.1 Hygiene

Names introduced by a hook body (`t0`, `attempt`, `r`) live in a generated scope and are *hygienic*: they can never capture or shadow a name of the decorated target, and the target cannot see them. Hooks reach the target only through the explicit channels: the argument tuple (`$args`, read-only unless the hook is `$around`/`$before` returning a replacement), `$ctx` (`InvocationContext`), `$result`, `$err`, `$proceed`/`$proceed_result`, and (for mixin hooks) the layout/interface builders. A hook cannot name a local variable of the target (the same boundary as Rust proc-macro hygiene and a stronger one than Python closures).

## 28.2 Async targets and `$await` inside hooks

- Target is `$async $fn` / `$routine`: `$before` runs synchronously before the first poll of the target body, `$after`/`$on_error`/`$finally` run in the continuation that receives the result, and `$around` wraps the `$handle[T]`: `$proceed()` returns the awaited value inside the (async) wrapper. The decorated symbol keeps the type `$handle[T]`.
- Hooks may `$await` (timers, tokens, I/O). If a hook uses `$await` and the target is a plain `$fn`, the compiler *lifts* the decorated symbol to return `$handle[R]` and reports the lifted signature at every call site (an `E1000`-range type error for callers that ignore the handle), so asynchrony is never hidden.
- Cancellation: a cancelled `$handle` runs `$finally` hooks (cleanup is part of the unwinding contract) and never `$after`.

> **PENDING CONVENTION (R2-C4-13)**: the lifting rule of a plain `$fn` target by an `$await`-using hook is proposed; conventions §14.3 only state that hooks have "the same [execution class] as the wrapped callable".

## 28.3 Generic targets and constraints

A decorator expands before monomorphization (Section 13.2), so `$requires`-constraints of the target stay checkable per concrete `T`. A `$dec` may itself carry `$requires` on its parameters or on the target (`$dec: "Memoize"(...) for [Function] $requires (all params: Hashable + Equatable)`); an unsatisfied requirement is the ordinary unsatisfied-bound diagnostic (`E1000` range) with a note pointing at the application site.

## 28.4 Composition algebra

| Law | Statement |
| :--- | :--- |
| Associativity | `dec_compose(dec_compose(A, B), C) == dec_compose(A, dec_compose(B, C))`: identical expansion (both equal `A(B(C(target)))`) |
| Identity | `dec_identity()` (a `$dec` with no hooks) is a two-sided identity of `dec_compose` |
| Stacking | `$@ A $@ B f` is `dec_compose(A, B)` applied to `f` (`CompositionOrder::BottomUpStack`); `dec_chain([A, B, C])` with `PipelineOrdered` is `C(B(A(f)))` |
| Non-commutativity | `Timed` outside `Retry` measures *all attempts*, inside it measures *each attempt*; `Memoize` outside `Retry` caches the final result, inside it can cache a transient failure (never do that: `Memoize` does not cache `Err` unless `cache_errors <- true`) |
| Idempotent decorators | applying `Timed` twice is allowed (independent instances); applying `Once` twice has the effect of one |

## 28.5 Incremental compilation, debugging and limits

- **Caching**: the expansion of a decorator application is part of the interface-cache key (`.vdep`) of the decorated module: decorator source hash + application arguments. Editing a `$dec` body invalidates exactly the modules that apply it. The post-expansion IR can be inspected with `vetrac emit-ir` (CLI doc).
- **Source maps**: instructions generated from a hook body carry the decorator's source span and an "inlined from `$dec Name`" note, so panics, `$assert` failures and profiler samples inside hooks point at the decorator source. In the `dev` profile a hook that is not inlined appears as a frame `[decorator Name]`; `release` and `realtime` inline everything (no frames).
- **Limits**: at most 64 decorators stacked on one target, and expansion shares the `$comptime` step budget of the compilation engine (`E_DEC_CYCLE_DETECTED` on exhaustion of recursion, the generic comptime-budget diagnostic otherwise).
- **Interplay with `$@derive`**: `$@derive(...)` implementations and `$dec` decorators are independent mechanisms that both complete before borrow checking; a decorator sees the items synthesised by a `$@derive` on the same declaration only if written below it.

---

# 29. LIBRARY DECORATOR CATALOGUE

| Decorator | Defined in | Targets | Parameters (defaults) | Class | Behaviour |
| :--- | :--- | :--- | :--- | :-: | :--- |
| `Retry` | here | Function, Routine | `max_tries <- 3`, `backoff_ms <- 10`, `backoff <- Exponential` | ASYNC when it sleeps | re-invokes via `$proceed_result()` up to `max_tries`; sleeps `backoff_ms * 2^(attempt-1)` (cap 30 s) with full jitter; returns the last `Err` |
| `Timed` | here | Function, Routine, Pipeline, UsageBlock | `unit <- "us"` | COMPUTE | records elapsed time with the monotonic hardware clock; emits to `$std::profiler` |
| `Memoize` | here | Function | `max_entries <- 1024`, `thread_safe <- true`, `cache_errors <- false` | COMPUTE | LRU table in `$vmem.$tier2_dram`; key = arguments; same engine as [`lru_cache`](std-higher-order-functions-library.md) |
| `RateLimit` | here | Function, Routine, Container | `ops_per_sec <- 10_000`, `burst <- ops_per_sec`, `policy <- Wait` | ASYNC (Wait) / COMPUTE (Reject) | token bucket (`Atomic[u64]`); `Reject` returns `DecoratorError::ERR_DEC_RATE_LIMITED` |
| `Deadline` | here | Function, Routine | `ms` | ASYNC | wraps the call in a `Deadline`/`CancelToken` ([`std-concurrency-library.md`](std-concurrency-library.md)); on expiry cancels and returns the timeout error of the target's error type |
| `CircuitBreaker` | here | Function, Routine | `failure_threshold <- 5`, `reset_ms <- 30_000`, `half_open_probes <- 1` | COMPUTE + timer | closed -> open after N consecutive `Err`; open fails fast; half-open lets probes through (`$proceed_result()`) |
| `Synchronized` | here | Function, Class | `lock <- Mutex` | ASYNC (lock wait) | serialises calls with an async mutex (`$std::sync`), never a thread park |
| `Once` | here | Function | none | COMPUTE | runs the target at most once per application (atomic once-guard), later calls return the stored `Clone` of the first result |
| `BoundedTelemetryQueue`, `StageLatencyMonitor`, `AuditTransitions` | here (8.1) | Container / Pipeline / StateMachine | see 8.1 | COMPUTE | container, pipeline and `$stmac` instrumentation |
| `flowchart_parampipeline`, `torch_compile`, `tf_function`, `no_grad`, `custom_gradient`, `ml_static_lane`, `dl_diff_lane`, `hybrid_ste_bridge` | here (9.1) | ParamPipeline, Function, Class | see 9.1 | per target | DL/`$ppl` decorators |
| `dataclass`, `lru_cache`, `cache`, `cached_property`, `singledispatch`, `contextmanager`, `total_ordering` | [`std-higher-order-functions-library.md`](std-higher-order-functions-library.md) | various | see there | per target | Python-parity decorators implemented as `$dec` |
| `runtime_checkable`, `overload`, `final`, `override`, `dataclass_transform` | [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md) | Class / Function | see there | COMPUTE | type-system decorators |
| `InterruptHandler`, `CustomInterrupt`, `IrqCriticalSection`, `IrqNoAllocGuard` | [`std-interrupts-library.md`](../systems/std-interrupts-library.md) | Function / UsageBlock | see there | per target | interrupt-context decorators |

```vetra
$dec: "Once"() for [Function] {
    $static $var: Atomic[u8] state <- Atomic::new(0u8);        # 0 empty, 1 running, 2 done (per application)
    $static $var: Option[$ret_t] stored <- None;
    $around($proceed): {
        if (state.load(Acquire) == 2u8) { $ret stored.clone().unwrap(); }
        if (state.compare_exchange(0u8, 1u8, AcqRel, Acquire).is_ok()) {
            $var: $ret_t v <- $proceed();
            stored <- Some(v.clone());
            state.store(2u8, Release);
            $ret v;
        }
        $ret $await_once_done(&state, &stored);                  # a concurrent caller waits asynchronously for completion
    }
}

$dec: "CircuitBreaker"(u32 failure_threshold <- 5u, u64 reset_ms <- 30_000u) for [Function, Routine] {
    $static $var: Atomic[u32] consecutive_failures <- Atomic::new(0u32);
    $static $var: Atomic[u64] opened_at_ms <- Atomic::new(0u64);
    $around($proceed): {
        $var: u64 now <- monotonic_ms();
        if (consecutive_failures.load(Acquire) >= failure_threshold && now - opened_at_ms.load(Acquire) < reset_ms) {
            $ret $err_t::circuit_open();                            # fail fast; target error type must implement CircuitOpen
        }
        $var: Result[$ret_t, $err_t] r <- $proceed_result();
        if (r.is_ok()) { consecutive_failures.store(0u32, Release); }
        else {
            if (consecutive_failures.fetch_add(1u32, AcqRel) + 1u32 >= failure_threshold) { opened_at_ms.store(now, Release); }
        }
        $ret r.into_target_return();
    }
}
```
`$await_once_done` and `$err_t::circuit_open()` are decorator-helper intrinsics of the same family as `$proceed_result` (`R2-C4-03`); `Once`/`CircuitBreaker` use only `$static $var` state, which is per application (`R2-C4-04`).

---

# 30. WORKED EXAMPLES

## 30.1 Retry + Timed on `Result`-returning targets
```vetra
at $env:$path::$default <- "std.decorators" get { "Retry", "Timed", "dec_compose" }

$@ Timed(unit <- "ms")                     # outer: measures all attempts together
$@ Retry(max_tries <- 4u, backoff_ms <- 5u)
$fn:"fetch_config"(&str url) -> Result[str, HttpError] {
    $ret http_get_text(url);               # an ASYNC call lifted by the decorator: caller receives $handle[Result[str, HttpError]]
}

$@ Retry(max_tries <- 2u)
$@ Timed(unit <- "us")                     # inner: measures each attempt separately
$fn:"parse_header"(&$buf[u8] raw) -> Result[Header, ParseError] { $ret Header::parse(raw); }
```

## 30.2 Mixing fields into structs and methods into classes
```vetra
$struct: TraceHeader { $trace_id: uint64; $span_id: uint32; $created_ns: uint64; }
$var: DecoratorSpec WithTraceHeader <- dec_from_struct("TraceHeader", align_bytes: 64);

$@ WithTraceHeader                          # prepends TraceHeader's fields, 64-byte aligned
$struct: OrderEvent { $order_id: uint64; $amount_cents: int64; }

$dec: "Counted"() for [Class] {
    $mix_fields: { $field: Atomic[u64] call_count <- Atomic::new(0u64); }
    $mix_methods: { $method: "calls"() -> u64 { $ret $cslf.call_count.load(Relaxed); } }
}
```

## 30.3 Per-application state: a call counter
```vetra
$dec: "CountCalls"(str label <- "calls") for [Function, Routine] {
    $static $var: Atomic[u64] n <- Atomic::new(0u64);       # one counter per application, shared by all invocations
    $before: { n.fetch_add(1u64, Relaxed); }
    $finally: { metrics.gauge(label, n.load(Relaxed)); }
}

$@ CountCalls(label <- "parse.calls")
$fn:"parse_line"(&str s) -> Result[Record, ParseError] { $ret Record::parse(s); }
```

## 30.4 Rate-limited ingest with rejection policy
```vetra
$@ RateLimit(ops_per_sec <- 5_000u, policy <- Reject)
$fn:"ingest_event"(Event e) -> Result[$void, IngestError] { $ret enqueue(e); }
# When the bucket is empty the decorated function returns IngestError::from(DecoratorError::ERR_DEC_RATE_LIMITED)
# (the target's error type must implement From[DecoratorError]; otherwise the application is E1000-range type error).
```

---

# 31. MIGRATION TABLES (PYTHON / JAVA / RUST / C++ / TYPESCRIPT -> VETRA)

| Source construct | Source language | Vetra equivalent |
| :--- | :--- | :--- |
| `def deco(fn): ... return wrapper` | Python | `$dec: "Deco"() for [Function] { $around($proceed): { ... } }` |
| `def deco(arg): def decorator(fn): def wrapper(*a, **kw)` | Python | `$dec: "Deco"(T arg <- default) for [Function] { ... }` (no nesting) |
| `functools.wraps(fn)` | Python | automatic (`$preserve_meta: true`) |
| class decorator returning a modified class | Python | `$dec ... for [Class] { $mix_fields / $mix_methods }` |
| `@classmethod` / `@staticmethod` / `@property` stacked on decorators | Python | language-level `$static`/accessor forms; decorators apply to the `$method` |
| `@Aspect` + `@Around("execution(...)")`, `@Transactional`, `@Retryable` | Java / Spring | `$dec` with `$around`; pointcut = explicit `$@` application (no pattern-matching pointcuts) |
| annotation + annotation processor generating a class | Java | `$@derive(...)` / `$dec ... for [Struct, Class]` at `$comptime` |
| `#[proc_macro_attribute]` fn wrapper (`#[tracing::instrument]`, `#[tokio::main]`) | Rust | `$dec` with hooks; for item-generating macros `$@derive` / `$template` |
| `#[derive(Trait)]` | Rust | `$@derive(Trait)` |
| RAII scope guard or CRTP mixin | C++ | usage-site `$@ Dec { ... }` / `$mix_methods` |
| `[[nodiscard]]`, `[[deprecated]]` | C++ | attributes `@must_use`, `@deprecated` (not decorators) |
| `@Decorator()` class/method/property decorators | TypeScript | `$dec` for the matching target scope |
| Resilience4j `@CircuitBreaker`, `@RateLimiter`, `@TimeLimiter` | Java | `CircuitBreaker`, `RateLimit`, `Deadline` |
| `tenacity.retry`, `backoff.on_exception` | Python | `Retry` |
| `functools.lru_cache`, Caffeine `@Cacheable` | Python / Java | `Memoize`, `lru_cache` |

---

# 32. TESTS & BENCHMARKS FOR DECORATORS

- **Expansion tests**: for every hook, a `vetra`-fenced expected-expansion fixture compared with the post-expansion IR (`vetrac emit-ir`); stacking, composition-law and hygiene tests (a hook-local `t0` must not capture a target local named `t0`).
- **Diagnostic tests**: one `[HARD ERROR ...]` fixture per `E_DEC_*` name of Section 13.3.
- **Concurrency tests**: `Memoize`, `RateLimit`, `Once`, `CircuitBreaker` under `--sanitize=thread` with 64 racing callers.

```vetra
at $env:$path::$default <- "std.decorators" get { "Retry", "Timed", "Once", "CountCalls", "DecoratorError" }

$static $var: Atomic[u32] ATTEMPTS <- Atomic::new(0u32);

$@ Retry(max_tries <- 3u, backoff_ms <- 0u)
$fn:"flaky"() -> Result[u32, str] {
    $if (ATTEMPTS.fetch_add(1u32, Relaxed) < 2u32) { $ret Err("transient"); }
    $ret Ok(7u32);
}

$test: "retry_succeeds_on_third_attempt" {
    $assert($await flaky() == Ok(7u32));
    $assert(ATTEMPTS.load(Relaxed) == 3u32);
}

$test: "retry_returns_last_error_after_exhaustion" {
    ATTEMPTS.store(0u32, Relaxed);
    $@ Retry(max_tries <- 2u, backoff_ms <- 0u)
    $fn:"always_fails"() -> Result[u32, str] { ATTEMPTS.fetch_add(1u32, Relaxed); $ret Err("down"); }
    $assert($await always_fails() == Err("down"));
    $assert(ATTEMPTS.load(Relaxed) == 2u32);
}

$test: "stacking_order_is_outer_first" {
    $static $var: Guarded[$list[str]] trace <- Guarded::new([]);
    $dec: "LogA"() for [Function] { $before: { trace.lock().push("A_before"); } $after($result): { trace.lock().push("A_after"); } }
    $dec: "LogB"() for [Function] { $before: { trace.lock().push("B_before"); } $after($result): { trace.lock().push("B_after"); } }
    $@ LogA
    $@ LogB
    $fn:"body"() -> u32 { trace.lock().push("body"); $ret 1u32; }
    body();
    $assert(trace.lock().as_slice() == ["A_before", "B_before", "body", "B_after", "A_after"]);
}

$bench: "once_hit_path"(iterations: 100, warmup: 10) {
    $@ Once
    $fn:"expensive"() -> u64 { $ret 42u64; }
    $var: u64 acc <- 0u;
    for (i in 0..1_000_000u32) { acc <- acc + expensive(); }
    black_box(acc);
}
```


## Additional source libraries: rust macros (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `proc-macro2` | token stream types for macros | decorators module token streams |
| `derive_more` | derive macros for common traits | decorators module derive attributes |
