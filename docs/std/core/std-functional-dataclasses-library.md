# VETRA `$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref` & `$std::inspect` STANDARD LIBRARY

- **NOTE**: This specification defines Vetra's native functional, data-modeling, iteration, resource-management, and introspection standard library package (`$pkg: "std-functional-dataclasses"`, registered in `$default` scope), providing **`$std::dataclasses`**, **`$std::enum`**, **`$std::functools`**, **`$std::itertools`**, **`$std::contextlib`**, **`$std::abc`**, **`$std::copy`**, **`$std::weakref`**, and **`$std::inspect`**.
- **NOTE**: For C++-style STL vocabulary/functional utilities (`Optional`, `Variant`, `Expected`, `Pair`, `Tuple`, `invoke`, `bind`), see [`std-utilities-library.md`](std-utilities-library.md). For `$std::future`, `$std::annotations`, `$std::typing`, and `$std::types`, see [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md). For `$std::collections::abc` and high-level containers, see [`std-collections-abc-library.md`](std-collections-abc-library.md). The native iterator adaptors that `$std::itertools` is a facade over are specified in [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md); smart pointers (`Rc`, `Arc`, `WeakPtr`) in [`std-memory-resources-library.md`](std-memory-resources-library.md); the hash/`Hashable` contract in [`std-hash-library.md`](std-hash-library.md).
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
- **Wrappers & Reducers**: `wraps`, `update_wrapper`, `reduce`, `cmp_to_key`, `@total_ordering`, `WRAPPER_ASSIGNMENTS`, `WRAPPER_UPDATES`. `wraps`/`update_wrapper` are **no-ops** kept for source parity: `$dec`-generated wrappers preserve metadata automatically (`$preserve_meta`, see [`std-decorators-library.md`](std-decorators-library.md)); `WRAPPER_ASSIGNMENTS`/`WRAPPER_UPDATES` are constant tuples `("name", "qualname", "module", "doc", "annotations", "type_params")` / `()` for introspection of that policy.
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
