# VETRA `$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref` & `$std::inspect` STANDARD LIBRARY

- **NOTE**: This specification defines Vetra's native functional, data-modeling, iteration, resource-management, and introspection standard library package (`$pkg: "std-functional-dataclasses"`, registered in `$default` scope), providing **`$std::dataclasses`**, **`$std::enum`**, **`$std::functools`**, **`$std::itertools`**, **`$std::contextlib`**, **`$std::abc`**, **`$std::copy`**, **`$std::weakref`**, and **`$std::inspect`**.
- **NOTE**: For C++-style STL vocabulary/functional utilities (`Optional`, `Variant`, `Expected`, `Pair`, `Tuple`, `invoke`, `bind`), see [`std-utilities-library.md`](std-utilities-library.md). For `$std::future`, `$std::annotations`, `$std::typing`, and `$std::types`, see [`std-future-typing-annotations-library.md`](std-future-typing-annotations-library.md). For `$std::collections::abc` and high-level containers, see [`std-collections-abc-library.md`](std-collections-abc-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** (`E0801`–`E0808`). Protocol hooks map cleanly to Vetra `$trait` / `$cls` methods (`post_init()`, `enter()`, `exit()`, `aenter()`, `aexit()`, `copy()`, `deepcopy()`, `missing()`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. PACKAGE LAYOUT (`$pkg: "std-functional-dataclasses"`)

| Module | Domain | Core Capabilities | `$vmem` Tier / Backing |
| :--- | :--- | :--- | :--- |
| **`$std::dataclasses`** | Structured Data Classes | `dataclass`, `field`, `Field`, `fields`, `asdict`, `astuple`, `make_dataclass`, `replace`, `is_dataclass`, `FrozenInstanceError`, `InitVar`, `KW_ONLY`, `MISSING` | `$comptime` AST Synthesis + `$vmem.$tier2_dram` |
| **`$std::enum`** | Enumerations & BitFlags | `Enum`, `IntEnum`, `StrEnum`, `Flag`, `IntFlag`, `ReprEnum`, `EnumType`, `EnumCheck`, `FlagBoundary`, `auto`, `unique`, `verify`, `member`, `nonmember`, `property`, `show_flag_values` | `$comptime` / Static Interned Table |
| **`$std::functools`** | Higher-Order Functions & Memoization | `partial`, `partialmethod`, `lru_cache`, `cache`, `cached_property`, `singledispatch`, `singledispatchmethod`, `wraps`, `update_wrapper`, `reduce`, `cmp_to_key`, `total_ordering`, `WRAPPER_ASSIGNMENTS`, `WRAPPER_UPDATES` | `$vmem.$tier2_dram` O(1) LRU Ring |
| **`$std::itertools`** | Lazy Combinatoric & Stream Iterators | `count`, `cycle`, `repeat`, `accumulate`, `batched`, `chain`, `chain_from_iterable`, `compress`, `dropwhile`, `filterfalse`, `groupby`, `islice`, `pairwise`, `starmap`, `takewhile`, `tee`, `zip_longest`, `product`, `permutations`, `combinations`, `combinations_with_replacement` | Zero-Allocation Lazy State Iterators |
| **`$std::contextlib`** | Deterministic `$with` Contexts | `AbstractContextManager`, `AbstractAsyncContextManager`, `contextmanager`, `asynccontextmanager`, `closing`, `aclosing`, `nullcontext`, `suppress`, `redirect_stdout`, `redirect_stderr`, `chdir`, `ExitStack`, `AsyncExitStack` | `$vmem` Deterministic `$with` Unwind |
| **`$std::abc`** | Abstract Base Classes | `ABC`, `ABCMeta`, `abstractmethod`, `get_cache_token`, `update_abstractmethods` | `$trait` / Virtual Subclass Registry |
| **`$std::copy`** | Shallow & Cycle-Safe Deep Copy | `copy`, `deepcopy`, `replace`, `Error` | `$vmem` Cycle-Safe Memo Table |
| **`$std::weakref`** | Non-Owning Weak References | `WeakRef`, `proxy`, `WeakKeyDictionary`, `WeakValueDictionary`, `WeakSet`, `WeakMethod`, `finalize`, `getweakrefcount`, `getweakrefs`, `ReferenceType`, `ProxyType` | `$vmem` Zero-Cycle Weak Control Blocks |
| **`$std::inspect`** | Signature & Frame Introspection | `Signature`, `Parameter`, `BoundArguments`, `signature`, `getmembers`, `getsource`, `getfile`, `stack`, `currentframe`, `isfunction`, `isclass`, `iscoroutinefunction`, `isasyncgenfunction`, `isgeneratorfunction`, `isawaitable`, `isabstract` | `$comptime` + VM RTTI Tables |

---

# 2. `$std::dataclasses` — STRUCTURED DATA CLASSES

- **`@dataclass(cls=$none, init=true, repr=true, eq=true, order=false, unsafe_hash=false, frozen=false, match_args=true, kw_only=false, slots=false, weakref_slot=false)`**:
  - Synthesizes `$init`, `$repr`, `$eq`, optional ordering (`$lt`, `$le`, `$gt`, `$ge`), `$hash` (if `frozen=true` or `unsafe_hash=true`), `match_args` tuple, and invokes `post_init(*init_vars)` if defined.
  - When `frozen=true`, field reassignment raises `ERR_STD_001` (`FrozenInstanceError`).
- **`field(default=MISSING, default_factory=MISSING, init=true, repr=true, hash=$none, compare=true, metadata=$none, kw_only=MISSING) -> Field`**:
  - Rejects simultaneous `default` and `default_factory` (`ERR_STD_002`).
- **Helpers & Sentinels**: `Field`, `InitVar[T]`, `KW_ONLY`, `MISSING`, `fields(class_or_instance)`, `asdict(obj, dict_factory=dict)`, `astuple(obj, tuple_factory=tuple)`, `make_dataclass(cls_name, fields, bases=(), namespace=$none, **kwargs)`, `replace(obj, **changes)`, `is_dataclass(obj)`.

---

# 3. `$std::enum` — ENUMERATIONS & BITFLAGS

- **Core Classes**: `Enum`, `IntEnum(int64, Enum)`, `StrEnum(string, Enum)`, `ReprEnum`, `Flag`, `IntFlag` (supporting `FlagBoundary`: `STRICT`, `CONFORM`, `EJECT`, `KEEP`, and `show_flag_values(value)`).
- **Decorators & Helpers**: `auto(value=...)`, `@unique` (raises `ERR_STD_004` on duplicate values), `@verify(*checks: EnumCheck)` (`UNIQUE`, `CONTINUOUS`, `NAMED_FLAGS`), `member(val)`, `nonmember(val)`, `property`.

---

# 4. `$std::functools` — HIGHER-ORDER FUNCTIONS & MEMOIZATION

- **`partial(func, *args, **kwargs)`** & **`partialmethod(func, *args, **kwargs)`**: Curries positional/keyword arguments with `.func`, `.args`, `.keywords`.
- **`@lru_cache(maxsize=128, typed=false)`** & **`@cache`**: Thread-safe O(1) `$vmem.$tier2_dram` doubly-linked LRU hash cache with `.cache_info() -> CacheInfo(hits, misses, maxsize, currsize)`, `.cache_clear()`, `.cache_parameters()`, and `.wrapped` (raises `ERR_STD_006` on unhashable arguments).
- **`@cached_property`**: Thread-safe lazy descriptor evaluated once per instance.
- **`@singledispatch`** & **`@singledispatchmethod`**: Type-based single-argument dispatch (`.register(cls, func)`, `.dispatch(cls)`, `.registry`).
- **Wrappers & Reducers**: `wraps`, `update_wrapper`, `reduce`, `cmp_to_key`, `@total_ordering`, `WRAPPER_ASSIGNMENTS`, `WRAPPER_UPDATES`.

---

# 5. `$std::itertools` — LAZY COMBINATORIC & STREAMING ITERATORS

- **Infinite Iterators**: `count(start=0, step=1)`, `cycle(iterable)`, `repeat(object, times=$none)`.
- **Terminating Iterators**: `accumulate(iterable, func=add, initial=$none)`, `batched(iterable, n, strict=false)` (`strict=true` raises `ERR_STD_008` on incomplete final batch), `chain(*iterables)`, `chain_from_iterable(iterable)`, `compress(data, selectors)`, `dropwhile(predicate, iterable)`, `takewhile(predicate, iterable)`, `filterfalse(predicate, iterable)`, `groupby(iterable, key=$none)`, `islice(iterable, start, stop=$none, step=1)`, `pairwise(iterable)`, `starmap(function, iterable)`, `tee(iterable, n=2)` (shared `$vmem` FIFO ring), `zip_longest(*iterables, fillvalue=$none)`.
- **Combinatoric Iterators**: `product(*iterables, repeat=1)`, `permutations(iterable, r=$none)`, `combinations(iterable, r)`, `combinations_with_replacement(iterable, r)`.

---

# 6. `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref` & `$std::inspect`

## 6.1 `$std::contextlib` & `$ExitStackFSM`
- `AbstractContextManager` (`enter()`, `exit(exc_type, exc_val, exc_tb)`), `AbstractAsyncContextManager` (`aenter()`, `aexit(...)`), `@contextmanager`, `@asynccontextmanager`, `closing`, `aclosing`, `nullcontext`, `suppress`, `redirect_stdout`, `redirect_stderr`, `chdir`, `ExitStack`, `AsyncExitStack`.
```vetra
$struct: $state_open { $var: callback_count: uint32; }
$struct: $state_unwinding { $var: active_exc: Optional[Any]; }
$struct: $state_closed { $var: suppressed: bool; }

$stmac: $ExitStackFSM {
    $states: [$state_open, $state_unwinding, $state_closed];
    $initial: $state_open;
    $transitions: [
        $state_open -> $state_unwinding,
        $state_unwinding -> $state_closed,
        $state_open -> $state_closed
    ];
}
```

## 6.2 `$std::abc`, `$std::copy`, `$std::weakref` & `$std::inspect`
- **`$std::abc`**: `ABC`, `ABCMeta`, `@abstractmethod`, `get_cache_token() -> int64`, `update_abstractmethods(cls) -> cls` (raises `ERR_STD_012` on unimplemented abstract method instantiation).
- **`$std::copy`**: `copy(x)`, `deepcopy(x, memo=$none)` (cycle-safe `$vmem` memo table), `replace(obj, **changes)`, `Error`.
- **`$std::weakref`**: `WeakRef`, `proxy`, `WeakKeyDictionary`, `WeakValueDictionary`, `WeakSet`, `WeakMethod`, `finalize`, `getweakrefcount`, `getweakrefs`, `ReferenceType`, `ProxyType`.
- **`$std::inspect`**: `Signature`, `Parameter` (`POSITIONAL_ONLY`, `POSITIONAL_OR_KEYWORD`, `VAR_POSITIONAL`, `KEYWORD_ONLY`, `VAR_KEYWORD`, `empty`), `BoundArguments` (`apply_defaults`), `signature`, `getmembers`, `getsource`, `getfile`, `stack`, `currentframe`, `isfunction`, `isclass`, `ismodule`, `ismethod`, `iscoroutinefunction`, `isasyncgenfunction`, `isgeneratorfunction`, `isawaitable`, `isabstract`, `isdatadescriptor`.

---

# 7. ERROR CODES (`ERR_STD_001`–`ERR_STD_024`)

| Error Code | Condition |
| :--- | :--- |
| `ERR_STD_001` | `FrozenInstanceError`: attribute assignment/deletion on `@dataclass(frozen=true)` |
| `ERR_STD_002` | `ValueError`: `field()` given both `default` and `default_factory`, or mutable default without `default_factory` |
| `ERR_STD_004` | `ValueError`: `@unique` or `@verify` constraint violated in `$std::enum` |
| `ERR_STD_006` | `TypeError`: unhashable argument passed to `@lru_cache` / `@cache` |
| `ERR_STD_008` | `ValueError`: `itertools.batched(..., strict=true)` encountered incomplete final batch, or `n < 1` |
| `ERR_STD_010` | `ValueError`: `itertools.islice` negative start/stop or non-positive step |
| `ERR_STD_012` | `TypeError`: instantiating `ABC` with unimplemented `@abstractmethod` members |
| `ERR_STD_014` | `copy.Error`: `copy` / `deepcopy` / `replace` failed on non-copyable or unresolvable type |
| `ERR_STD_016` | `ReferenceError`: dereferencing expired `weakref.proxy` |
| `ERR_STD_018` | `TypeError`: `weakref` created for non-weakrefable primitive/value type |
| `ERR_STD_020` | `TypeError`: `inspect.Signature.bind()` missing required argument or unexpected keyword |
| `ERR_STD_022` | `OSError`: `inspect.getsource()` / `getfile()` called on built-in or stripped AOT symbol |
| `ERR_STD_024` | `RuntimeError`: `contextlib.contextmanager` generator failed to yield or yielded more than once |

---

# 8. FULL `$export` SURFACE & USAGE EXAMPLE

```vetra
$import: { $std::dataclasses; $std::enum; $std::functools; $std::itertools; $std::contextlib; }

$enum: Color($std::enum::StrEnum) {
    RED = $std::enum::auto();
    GREEN = $std::enum::auto();
}

$fn: main() -> void {
    $var: pairs = list($std::itertools::batched([1, 2, 3, 4], 2, strict: true));
    $with: $std::contextlib::ExitStack() $as stack {
        stack.callback($fn() { print("cleaned up"); });
    }
}

$export: {
    # $std::dataclasses
    dataclass, field, Field, fields, asdict, astuple, make_dataclass, replace, is_dataclass,
    FrozenInstanceError, InitVar, KW_ONLY, MISSING,
    # $std::enum
    Enum, IntEnum, StrEnum, Flag, IntFlag, ReprEnum, EnumType, EnumCheck, FlagBoundary,
    auto, unique, verify, member, nonmember, property, show_flag_values,
    # $std::functools
    partial, partialmethod, lru_cache, cache, cached_property, singledispatch, singledispatchmethod,
    wraps, update_wrapper, reduce, cmp_to_key, total_ordering, WRAPPER_ASSIGNMENTS, WRAPPER_UPDATES,
    # $std::itertools
    count, cycle, repeat, accumulate, batched, chain, chain_from_iterable, compress,
    dropwhile, filterfalse, groupby, islice, pairwise, starmap, takewhile, tee, zip_longest,
    product, permutations, combinations, combinations_with_replacement,
    # $std::contextlib
    AbstractContextManager, AbstractAsyncContextManager, contextmanager, asynccontextmanager,
    closing, aclosing, nullcontext, suppress, redirect_stdout, redirect_stderr, chdir,
    ExitStack, AsyncExitStack, $ExitStackFSM, $state_open, $state_unwinding, $state_closed,
    # $std::abc
    ABC, ABCMeta, abstractmethod, get_cache_token, update_abstractmethods,
    # $std::copy & $std::weakref
    copy, deepcopy, Error, WeakRef, proxy, WeakKeyDictionary, WeakValueDictionary, WeakSet,
    WeakMethod, finalize, getweakrefcount, getweakrefs, ReferenceType, ProxyType,
    # $std::inspect
    Signature, Parameter, BoundArguments, signature, getmembers, getsource, getfile,
    stack, currentframe, isfunction, isclass, ismodule, ismethod,
    iscoroutinefunction, isasyncgenfunction, isgeneratorfunction, isawaitable, isabstract, isdatadescriptor
}
```

---

# 9. EXTENDED API REFERENCE: SIGNATURES, COMPLEXITY, SAFETY & PARITY

## 1. Core Signatures & Complexity Matrix

| API | Signature | Returns | Errors | Complexity |
| :--- | :--- | :--- | :--- | :-: |
| `lru_cache` | `lru_cache(maxsize: Option[u64] = Some(128u), typed: bool = false)` | `$dec` wrapper | `ERR_STD_006` | O(1) lookup / evict |
| `reduce` | `reduce[T, Acc](fn: Fn(Acc, T) -> Acc, it: Iterable[T], initial: Option[Acc] = None)` | `Result[Acc, StdError]` | `ERR_STD_003` (empty, no initial) | O(n) |
| `itertools.groupby` | `groupby[T, K](it: Iterable[T], key: Option[Fn(T) -> K] = None)` | `Iterator[(K, Iterator[T])]` | – | O(n) time, O(1) space |
| `itertools.tee` | `tee[T](it: Iterable[T], n: u64 = 2u)` | `$list[Iterator[T]]` | `ERR_STD_005` (`n < 0`) | O(1) per step; O(lag) space |
| `itertools.product` | `product(*iters, repeat: u64 = 1u)` | `Iterator[Tuple]` | – | O(1) per step |
| `itertools.permutations` | `permutations[T](it: Iterable[T], r: Option[u64] = None)` | `Iterator[Tuple[T...]]` | `ERR_STD_005` | O(1) amortized/step |
| `itertools.combinations` | `combinations[T](it: Iterable[T], r: u64)` | `Iterator[Tuple[T...]]` | `ERR_STD_005` | O(1) amortized/step |
| `copy.deepcopy` | `deepcopy[T](&x: T, memo: Option[&mut Dict[u64, Any]] = None)` | `Result[T, CopyError]` | `ERR_STD_014` | O(V + E) graph |
| `weakref.WeakRef` | `WeakRef.new[T](&obj: T, cb: Option[Fn(WeakRef[T])] = None)` | `Result[WeakRef[T], StdError]` | `ERR_STD_018` | O(1) |
| `contextlib.ExitStack` | `enter_context(&mut self, cm)` / `callback(&mut self, fn)` / `pop_all(&mut self)` | `Result[T, Any]` | `ERR_STD_024` | O(1) push, O(k) unwind |
| `inspect.signature` | `signature(callable: Any, follow_wrapped: bool = true)` | `Result[Signature, StdError]` | `ERR_STD_020` | O(params) |

## 2. Edge Cases & Behavioral Invariants

- **`itertools.groupby` consecutive-only grouping**: `groupby` yields a new group whenever the key changes; unsorted inputs produce multiple groups for the same key unless sorted first.
- **`itertools.tee` lag & thread-safety**: `tee` shares a `$vmem` FIFO ring buffer across its `n` child iterators; if one child advances `K` items ahead of another, `K` items remain buffered. Child `tee` iterators are `Send` but NOT `Sync` without locking.
- **`copy.deepcopy` cyclic graphs**: tracks visited object addresses in `memo` (`Dict[u64, Any]`) so self-referential graphs terminate in `O(V + E)` without stack overflow.
- **`weakref` zero-cycle reclamation**: `WeakRef[T]` and `WeakKeyDictionary` / `WeakValueDictionary` automatically purge expired entries when the strong refcount reaches 0; calling `WeakRef.upgrade()` returns `Option[Rc/Arc[T]]` (`None` if dead), whereas `weakref.proxy` raises `ERR_STD_016` (`ReferenceError`).
- **`ExitStack` multi-exception unwinding**: callbacks execute strictly LIFO; if multiple callbacks raise exceptions during `$with` exit, each subsequent exception chains the previous via `NestedException` (`__context__` equivalent).
- **`@dataclass(frozen=true, slots=true)`**: eliminates per-instance dynamic attribute dict (`$dict`), packs fields into a contiguous `$struct`-equivalent layout, and enforces compile-time immutability (`ERR_STD_001` on dynamic mutation).

## 3. Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `@lru_cache` / `@cache` are thread-safe (protected by an internal `$std::sync::Mutex` around the `$vmem.$tier2_dram` LRU ring). `@cached_property` uses a per-slot atomic once-guard. `WeakRef` control blocks use atomic strong/weak reference counts (`Atomic[u32]`).
- **Memory ownership**: `ExitStack.pop_all()` transfers all registered cleanup callbacks to a fresh `ExitStack`, leaving the original stack empty (essential for rollback-on-error / commit-on-success ownership transfer).

| Feature | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Data records | `struct` + `std::tie` | `@dataclass` | `#[derive(Debug, Clone, PartialEq)]` | `record` | `$@ dataclass` |
| Memoization | – | `@functools.lru_cache` | `cached` crate | Caffeine / Guava | `$@ lru_cache` / `$@ cache` |
| Lazy combinators | C++20 `<ranges>` | `itertools` | `itertools` crate | `Stream` | `$std::itertools` |
| Scope guards | RAII / `scope_exit` | `contextlib.ExitStack` | `Drop` / `scopeguard` | `AutoCloseable` | `$with` + `ExitStack` |
| Weak references | `std::weak_ptr` | `weakref` | `std::rc::Weak` / `sync::Weak` | `WeakReference<T>` | `$std::weakref` |

## 4. Test & Benchmark Guidance

- **Cycle & leak tests**: build a cyclic doubly-linked graph, `deepcopy` it, verify distinct object IDs and preserved cycle topology, then drop strong refs and assert `WeakRef.upgrade().is_none()`.
- **LRU eviction test**: verify `@lru_cache(maxsize=2)` evicts the least-recently-used key on 3rd distinct call and reports exact `CacheInfo(hits, misses, maxsize, currsize)`.

```vetra
at $env:$path::$default <- "std.functional" get { "dataclass", "lru_cache", "groupby", "WeakRef" }

$@ dataclass(frozen <- true, slots <- true)
$cls: $name <- "Point2D" {
    $var: f64 x;
    $var: f64 y;
}

$@ lru_cache(maxsize <- 64u)
$fn:"norm_sq"(Point2D p) -> f64 {
    $ret (p.x * p.x) + (p.y * p.y);
}
```

