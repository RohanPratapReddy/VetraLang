# VETRA HIGH-LEVEL COLLECTIONS & ABSTRACT COLLECTION TRAITS ($std::collections, $std::collections::abc)

- **NOTE**: This specification extends [`std-collections-library.md`](std-collections-library.md) (`$pkg: "std-collections-abc"`, registered in `$default` scope) with Vetra's high-level associative/sequence containers (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`) and all 26 **`$std::collections::abc`** abstract base traits/protocols, backed by `$vmem` arenas and the SwissTable / ring-buffer primitives of [`std-collections-library.md`](std-collections-library.md).
- **NOTE**: For low-level systems containers (`Vector`, `SmallVec`, `Deque`, `HashMap`, `BTreeMap`, `BinaryHeap`, `ConcurrentHashMap`, `LockFreeQueue`), see [`std-collections-library.md`](std-collections-library.md). The language-level container conventions (`$list`, `$dict`, `$set`, `$deque`, tuples) are in [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md); iterator vocabulary (`Iterator`, `DoubleEndedIterator`, `FromIterator`, `Extend`, `IntoIterator`) is owned by [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md) and is reused here, not redefined.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** (`E0801`-`E0808`). Collection protocol hooks map to Vetra `$trait` methods (`iter()`, `next()`, `len()`, `contains()`, `get_item()`, `set_item()`, `del_item()`, `missing()`, `reversed()`, `hash()`, `call()`). Inside classes the anti-dunder forms `$_x` / `x_$` are used for private members.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: the 18 legacy ordinal ids `ERR_COL_001`..`ERR_COL_018` are retired as *codes*. Recoverable failures that already exist in the shared collection vocabulary are reported with [`CollectionError`](../../conventions/collections-and-data-structures.md) (`E13260..E13279`) or [`StdCollectionError`](std-collections-library.md) (`E13280..E13299`); the remaining ABC-protocol failures are the typed `$enum` [`CollectionAbcError`](#134-error-enum-collectionabcerror-e13371e13376) (`E13371..E13376`). The legacy ordinals survive only as the mapping table of section 13.4. Receiver notation of the signature tables is `&self` / `&mut self` (dominant form of the std tree; the owner has not chosen the final notation, gap `R2-A5-02`).

## Table of contents

1. Architecture & `$vmem` backing, execution classes
2. `$std::collections` high-level containers (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`/`UserList`/`UserString`)
3. `$std::collections::abc` abstract base traits (26) + registration, mixin methods, virtual subclassing
4. Coroutine / generator state machines (`$stmac`)
5. Export surface
6. Full signature reference for every container (6.1-6.8)
7. Worked examples
8. Mapping of the ABC set to C++ concepts, Java interfaces and Rust traits
9. Mutation during iteration, ordering and equality rules
10. Memory, tiers and thread-safety
11. Platform / numerics notes
12. Migration tables (C / C++ / Java / Python / Rust -> Vetra)
13. Extended API reference: complexity, errors (`CollectionAbcError`), tests & benchmarks

---

# 1. ARCHITECTURE & `$vmem` BACKING (`$pkg: "std-collections-abc"`)

| Sub-Namespace | Domain | Core Constructs | `$vmem` Backing |
| :--- | :--- | :--- | :--- |
| **`$std::collections`** | High-Level Containers | `Counter[K]`, `OrderedDict[K, V]`, `defaultdict[K, V]`, `ChainMap[K, V]`, `namedtuple`, `BoundedDeque[T]`, `UserDict[K, V]`, `UserList[T]`, `UserString` | `$vmem.$tier2_dram` (SwissTable + intrusive linked ring) |
| **`$std::collections::abc`** | Abstract Collection Traits | All 26 ABC traits (`Container`, `Hashable`, `Iterable`, `Iterator`, `Reversible`, `Generator`, `Sized`, `Callable`, `Collection`, `Sequence`, `MutableSequence`, `ByteString`, `Buffer`, `Set`, `MutableSet`, `Mapping`, `MutableMapping`, `MappingView`, `KeysView`, `ItemsView`, `ValuesView`, `Awaitable`, `Coroutine`, `AsyncIterable`, `AsyncIterator`, `AsyncGenerator`) + `register()` | Zero-overhead `$trait` static dispatch + optional `$dyn` vtable (a `.rodata` table; no heap) |

## 1.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** (synchronous, never parks) | every container method of section 2 and 6 on data resident in `$tier0_cache`..`$tier2_dram` | pure CPU work on the calling `$routine`; no lock, no `SYNC-GATE`; operations that may touch many elements (`Counter.elements`, `rotate`, `most_common`) insert `$yield` points every `2^14` element-steps so a `$tc` quantum is never starved |
| **ASYNC** | `AsyncIterable`/`AsyncIterator`/`AsyncGenerator`/`Awaitable`/`Coroutine` protocol methods; `*_async` variants of the tier-migrating operations (`place_async`) | return `$handle[T]` / `Awaitable[T]` immediately; completion via `$intr_cycle` |
| **SYNC-GATE** | none | the library owns no ISR ack, page-table commit, ECC trap or durability fence; slab growth reaches the TLB commit through the allocator, which is the allocator's gate, not this library's |

Nothing in this library blocks the OS thread: the only suspension points are explicit (`await`, `$yield`). A container located in a slow tier (`$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) is accessed only through the `*_async` placement API of `std-collections-library.md`; the high-level containers here are always `$tier2_dram` resident (BoundedDeque with `maxlen <= 4096` elements of at most 16 bytes may be placed in `$tier0_cache` by the allocator hint `place_hint($tier0_cache)`).

---

# 2. `$std::collections` — HIGH-LEVEL CONTAINERS

## 2.1 `Counter[K]` (Multiset / Bag)
Hashable-key tally mapping returning `0` on missing keys without inserting them (Python `collections.Counter`, Guava `Multiset`, C++ `std::unordered_map<K, size_t>` + helpers):
- **Constructors**: `Counter()`, `Counter(iterable)`, `Counter(mapping)`, `Counter(**kwargs)`.
- **Methods**:
  - `elements() -> Iterator[K]`: Yields each element repeated as many times as its count (ignores counts `<= 0`); order is first-insertion order of the keys.
  - `most_common(n: Optional[int64] = $none) -> List[Tuple[K, int64]]`: Returns top-`n` `(elem, count)` pairs in descending order (or all if `n == $none`) using an O(N log n) heap select; ties keep first-insertion order (stable).
  - `subtract(iterable_or_mapping) -> void`: Subtracts counts in-place (negative and zero counts allowed).
  - `update(iterable_or_mapping) -> void`: Adds counts in-place.
  - `total() -> int64`: Sum of all counts (may be negative if negative counts were stored).
  - `clear()`, `copy()`, `fromkeys(...)` (fails with `ERR_COLABC_INVALID_ARGUMENT`; legacy `ERR_COL_009`).
- **Multiset Operators**: `c1 + c2`, `c1 - c2`, `c1 & c2` (min), `c1 | c2` (max), unary `+c`, unary `-c`, `==`, `!=`, `<=` / `<` / `>=` / `>` (multiset inclusion, counts compared per key; Python 3.10 semantics) plus the in-place forms `+=`, `-=`, `&=`, `|=`.

## 2.2 `OrderedDict[K, V]`
Insertion-ordered SwissTable with an intrusive doubly-linked node ring in `$vmem.$tier2_dram` for O(1) reordering:
- `move_to_end(key: K, last: bool = true) -> void`: Moves existing `key` to the right (`last=true`) or left (`last=false`) in O(1); fails with `ERR_COLL_KEY_MISSING` if missing (legacy `ERR_COL_003`).
- `popitem(last: bool = true) -> Tuple[K, V]`: Removes and returns `(key, value)` in LIFO (`last=true`) or FIFO (`last=false`) order; fails with `ERR_COLABC_EMPTY_CONTAINER` if empty.
- `reversed() -> Iterator[K]`: Reverse key iteration in O(1) per step.
- **Order-Sensitive Equality**: `od1 == od2` is `true` iff keys, values, **and insertion order** match. `|` / `|=` merge (Python 3.9): right operand wins on conflict, ordering follows the left operand then new keys.

## 2.3 `defaultdict[K, V]`
- **Fields**: `default_factory: Optional[Callable[[], V]]`.
- **Behavior**: On `d[key]` lookup miss, invokes `missing(key)`: if `default_factory != $none`, calls `default_factory()`, inserts `d[key] = val`, and returns `val`; if `default_factory == $none`, fails with `ERR_COLL_KEY_MISSING`. `get(key)` and `contains(key)` never invoke the factory.
- **Methods**: `copy() -> defaultdict[K, V]` (shares the factory, shallow-copies the entries).

## 2.4 `ChainMap[K, V]`
Multi-scope layered mapping view without copying underlying dictionaries:
- **Fields**: `maps: List[MutableMapping[K, V]]`.
- **Properties & Methods**: `new_child(m: Optional[MutableMapping[K, V]] = $none, **kwargs) -> ChainMap[K, V]`, `parents -> ChainMap[K, V]`. Reads search `maps[0] -> maps[1] -> ...` in priority order; writes/deletes affect **only `maps[0]`**. `len()` is the size of the union of key sets; iteration order is the reverse of `maps` order of first appearance (Python semantics).

## 2.5 `namedtuple` Factory
```vetra
$fn: namedtuple(
    typename: string,
    field_names: Union[string, Sequence[string]],
    rename: bool = false,
    defaults: Optional[Iterable[Any]] = $none,
    module: Optional[string] = $none
) -> Type[Tuple]
```
Generates an immutable `$cls` backed by a packed tuple record with positional/keyword constructors, `make(iterable)`, `asdict()`, `replace(**kwargs)`, `fields`, and `field_defaults` (fails with `ERR_COLABC_INVALID_ARGUMENT` on invalid/duplicate names when `rename=false`; legacy `ERR_COL_010`). Because Vetra resolves types at compile time, the factory is `$comptime`: `field_names` MUST be a compile-time constant and the generated type is an ordinary nominal `$struct`-layout record (field order = declaration order, no padding beyond natural alignment). For static code prefer `$struct` with `$derive(Eq, Ord, Hash, Copy)`; `namedtuple` exists for Python-parity data-driven schemas and for `UserDict`-style dynamic field lists.

## 2.6 `BoundedDeque[T]` (Bounded Double-Ended Ring Buffer)
Backed by `$std::collections::deque::Deque[T]` in `$vmem.$tier2_dram` with optional `maxlen: Optional[int64]`:
- **O(1) Ends**: `append(x)`, `appendleft(x)`, `pop()`, `popleft()`. When `len == maxlen`, appending at one end atomically evicts the opposite end.
- **Bulk & Index Ops**: `extend(iterable)`, `extendleft(iterable)` (reverses input order, Python semantics), `rotate(n: int64 = 1)`, `clear()`, `copy()`, `count(x)`, `index(x, start=0, stop=$none)`, `insert(i, x)` (fails with `ERR_COLL_FULL` if `len == maxlen`), `remove(value)`, `reverse()`, `maxlen` read-only property.

## 2.7 `UserDict[K, V]`, `UserList[T]`, `UserString`
Subclass-friendly wrapper classes exposing `.data` (`Dict[K, V]`, `List[T]`, `string`) so user subclasses can override `get_item`, `set_item`, `append`, etc. cleanly. They implement `MutableMapping[K, V]`, `MutableSequence[T]` and `Sequence[char32]` respectively purely through the ABC mixin methods, so overriding the five required abstract methods changes the behaviour of every derived method (`update`, `setdefault`, `extend`, `pop`, ...). `UserString` additionally forwards the full `str` method set (`upper`, `split`, `format`, ...) to `.data` and re-wraps results in the subclass type.

---

# 3. `$std::collections::abc` — ALL 26 ABSTRACT BASE TRAITS

Every ABC is defined as a Vetra `$trait` with structural satisfaction, virtual `register(subclass)` support, and default mixin methods:

| ABC Trait | Required Abstract Methods | Provided Mixin Methods | Inherits From |
| :--- | :--- | :--- | :--- |
| **`Container[T]`** | `contains(x: Any) -> bool` | — | — |
| **`Hashable`** | `hash() -> int64` | — | — |
| **`Iterable[T]`** | `iter() -> Iterator[T]` | — | — |
| **`Iterator[T]`** | `next() -> T`, `iter() -> Iterator[T]` | `iter() -> $self` | `Iterable[T]` |
| **`Reversible[T]`** | `reversed() -> Iterator[T]` | — | `Iterable[T]` |
| **`Generator[Y, S, R]`** | `send(val: S) -> Y`, `throw(exc) -> Y` | `iter()`, `next()`, `close()` | `Iterator[Y]` |
| **`Sized`** | `len() -> int64` | — | — |
| **`Callable[P, R]`** | `call(*args) -> R` | — | — |
| **`Collection[T]`** | `contains`, `iter`, `len` | — | `Sized`, `Iterable[T]`, `Container[T]` |
| **`Sequence[T]`** | `get_item(index)`, `len()` | `contains`, `iter`, `reversed`, `index(val, start, stop)`, `count(val)` | `Reversible[T]`, `Collection[T]` |
| **`MutableSequence[T]`** | `get_item`, `set_item`, `del_item`, `len`, `insert(i, val)` | `append`, `clear`, `reverse`, `extend`, `pop`, `remove`, `iadd` | `Sequence[T]` |
| **`ByteString`** | `get_item`, `len` | `Sequence[uint8]` mixins | `Sequence[uint8]` |
| **`Buffer`** | `buffer(flags: int32) -> memoryview`, `release_buffer(view)` | — | — |
| **`Set[T]`** | `contains`, `iter`, `len` | `le`, `lt`, `eq`, `ne`, `gt`, `ge`, `and`, `or`, `sub`, `xor`, `isdisjoint` | `Collection[T]` |
| **`MutableSet[T]`** | `contains`, `iter`, `len`, `add(v)`, `discard(v)` | `clear`, `pop`, `remove`, `ior`, `iand`, `ixor`, `isub` | `Set[T]` |
| **`Mapping[K, V]`** | `get_item(k)`, `iter`, `len` | `contains`, `keys()`, `items()`, `values()`, `get(k, default)`, `eq`, `ne` | `Collection[K]` |
| **`MutableMapping[K, V]`** | `get_item`, `set_item`, `del_item`, `iter`, `len` | `pop`, `popitem`, `clear`, `update`, `setdefault` | `Mapping[K, V]` |
| **`MappingView`** | — | `len()` | `Sized` |
| **`KeysView[K]`** | — | `contains`, `iter` | `MappingView`, `Set[K]` |
| **`ItemsView[K, V]`** | — | `contains`, `iter` | `MappingView`, `Set[Tuple[K, V]]` |
| **`ValuesView[V]`** | — | `contains`, `iter` | `MappingView`, `Collection[V]` |
| **`Awaitable[T]`** | `await() -> Generator[Any, $none, T]` | — | — |
| **`Coroutine[Y, S, R]`** | `send(val: S) -> Y`, `throw(exc) -> Y` | `await()`, `close()` | `Awaitable[R]` |
| **`AsyncIterable[T]`** | `aiter() -> AsyncIterator[T]` | — | — |
| **`AsyncIterator[T]`** | `anext() -> Awaitable[T]`, `aiter()` | `aiter() -> $self` | `AsyncIterable[T]` |
| **`AsyncGenerator[Y, S]`** | `asend(val: S) -> Awaitable[Y]`, `athrow(exc) -> Awaitable[Y]` | `aiter()`, `anext()`, `aclose()` | `AsyncIterator[Y]` |

## 3.1 Trait declarations (normative signatures)

```vetra
$trait: Container[T]      { $fn:"contains"(&self, &T x) -> bool; }
$trait: Hashable          { $fn:"hash"(&self) -> int64; }
$trait: Sized             { $fn:"len"(&self) -> int64; }
$trait: Iterable[T]       { $fn:"iter"(&self) -> Iterator[T]; }
$trait: Reversible[T]: Iterable[T] { $fn:"reversed"(&self) -> Iterator[T]; }
$trait: Callable[P, R]    { $fn:"call"(&self, P args) -> R; }

$trait: Collection[T]: Sized + Iterable[T] + Container[T] {}

$trait: Sequence[T]: Reversible[T] + Collection[T] {
    $fn:"get_item"(&self, int64 index) -> Result[T, CollectionAbcError];     # negative index counts from the end
    $fn:"get_slice"(&self, int64 start, int64 stop, int64 step = 1) -> Result[$list[T], CollectionAbcError];
    # mixins (defaulted, may be overridden for speed)
    $fn:"contains"(&self, &T x) -> bool;                                    # O(n) linear scan through iter()
    $fn:"index"(&self, &T val, int64 start = 0, Option[int64] stop = $none) -> Result[int64, CollectionAbcError];
    $fn:"count"(&self, &T val) -> int64;
    $fn:"reversed"(&self) -> Iterator[T];                                    # indexes len-1 .. 0 through get_item
}

$trait: MutableSequence[T]: Sequence[T] {
    $fn:"set_item"(&mut self, int64 index, T val) -> Result[void, CollectionAbcError];
    $fn:"del_item"(&mut self, int64 index) -> Result[void, CollectionAbcError];
    $fn:"insert"(&mut self, int64 index, T val) -> Result[void, CollectionError];
    $fn:"append"(&mut self, T val) -> Result[void, CollectionError];         # insert(len, val)
    $fn:"clear"(&mut self) -> void;                                          # repeated pop() until empty
    $fn:"reverse"(&mut self) -> void;                                        # swaps through get_item/set_item
    $fn:"extend"[I: Iterable[T]](&mut self, I values) -> Result[void, CollectionError];
    $fn:"pop"(&mut self, int64 index = -1) -> Result[T, CollectionAbcError]; # ERR_COLABC_EMPTY_CONTAINER if empty
    $fn:"remove"(&mut self, &T val) -> Result[void, CollectionAbcError];     # ERR_COLABC_VALUE_NOT_FOUND
    $fn:"iadd"[I: Iterable[T]](&mut self, I values) -> Result[void, CollectionError];
}

$trait: Set[T]: Collection[T] {
    $fn:"le"(&self, &Set[T] other) -> bool;       $fn:"lt"(&self, &Set[T] other) -> bool;
    $fn:"ge"(&self, &Set[T] other) -> bool;       $fn:"gt"(&self, &Set[T] other) -> bool;
    $fn:"eq"(&self, &Set[T] other) -> bool;       $fn:"ne"(&self, &Set[T] other) -> bool;
    $fn:"and"(&self, &Set[T] other) -> $set[T];   $fn:"or"(&self, &Set[T] other) -> $set[T];
    $fn:"sub"(&self, &Set[T] other) -> $set[T];   $fn:"xor"(&self, &Set[T] other) -> $set[T];
    $fn:"isdisjoint"(&self, &Set[T] other) -> bool;
}

$trait: MutableSet[T]: Set[T] {
    $fn:"add"(&mut self, T v) -> Result[void, CollectionError];
    $fn:"discard"(&mut self, &T v) -> void;                                   # never fails
    $fn:"remove"(&mut self, &T v) -> Result[void, CollectionAbcError];        # ERR_COLABC_VALUE_NOT_FOUND
    $fn:"pop"(&mut self) -> Result[T, CollectionAbcError];                    # ERR_COLABC_EMPTY_CONTAINER
    $fn:"clear"(&mut self) -> void;
    $fn:"ior"(&mut self, &Set[T] other) -> void;  $fn:"iand"(&mut self, &Set[T] other) -> void;
    $fn:"ixor"(&mut self, &Set[T] other) -> void; $fn:"isub"(&mut self, &Set[T] other) -> void;
}

$trait: Mapping[K, V]: Collection[K] {
    $fn:"get_item"(&self, &K key) -> Result[&V, CollectionError];             # ERR_COLL_KEY_MISSING
    $fn:"get"(&self, &K key, V default) -> V;                                 # never fails
    $fn:"keys"(&self) -> KeysView[K];
    $fn:"items"(&self) -> ItemsView[K, V];
    $fn:"values"(&self) -> ValuesView[V];
}

$trait: MutableMapping[K, V]: Mapping[K, V] {
    $fn:"set_item"(&mut self, K key, V val) -> Result[void, CollectionError];
    $fn:"del_item"(&mut self, &K key) -> Result[void, CollectionError];       # ERR_COLL_KEY_MISSING
    $fn:"pop"(&mut self, &K key) -> Result[V, CollectionError];
    $fn:"popitem"(&mut self) -> Result[Tuple[K, V], CollectionAbcError];      # ERR_COLABC_EMPTY_CONTAINER
    $fn:"clear"(&mut self) -> void;
    $fn:"update"[I: Iterable[Tuple[K, V]]](&mut self, I other) -> Result[void, CollectionError];
    $fn:"setdefault"(&mut self, K key, V default) -> Result[&V, CollectionError];
}

$trait: Buffer {
    $fn:"buffer"(&self, int32 flags) -> Result[memoryview, CollectionAbcError];
    $fn:"release_buffer"(&self, memoryview view) -> Result[void, CollectionAbcError];
}

$trait: Generator[Y, S, R]: Iterator[Y] {
    $fn:"send"(&mut self, S val) -> Result[Option[Y], CollectionAbcError];
    $fn:"throw"(&mut self, AnyError exc) -> Result[Option[Y], CollectionAbcError];
    $fn:"close"(&mut self) -> void;
}
```

`Iterator.next()` is declared in the abstract table as `next() -> T` for Python parity; the Vetra iterators doc (`std-iterators-and-algorithms-library.md`) defines the concrete `Iterator[T]` as returning `Option[T]` (exhaustion = `$none`), and a generator `$fn` returning `$iter[T]` lowers to exactly this protocol. Therefore **exhaustion is not an error code**: the legacy `ERR_COL_001` (`StopIteration`) and `ERR_COL_002` (`StopAsyncIteration`) are retired and map to the value `$none` / `Poll::Done`; they never carry a number. Code that ported a Python `except StopIteration` writes `$match it.next() { Some(x) -> ..., $none -> ... }`.

## 3.2 Mixin contracts (what an implementer gets for free)

| Mixin | Defined in terms of | Complexity | Override when |
| :--- | :--- | :-: | :--- |
| `Sequence.contains` | `iter()` linear scan with `==` | O(n) | the container has an index or hash |
| `Sequence.index` / `count` | `iter()` with early exit (`index`) | O(n) | sorted or hashed storage |
| `Sequence.reversed` | `get_item(len()-1 .. 0)` | O(1) per step | contiguous or doubly-linked storage |
| `MutableSequence.append` | `insert(len(), v)` | amortised by `insert` | always (O(1) tail push) |
| `MutableSequence.extend` | repeated `append` | O(m) | bulk reserve |
| `MutableSequence.reverse` | pairwise `get_item`/`set_item` swap | O(n/2) | contiguous storage (`memswap`) |
| `MutableSequence.pop` | `get_item` then `del_item` | O(n) shift | tail pop of `$list` |
| `MutableSet.pop` | first element of `iter()` then `discard` | O(1) typical | n/a |
| `Mapping.get` | `get_item` catching `ERR_COLL_KEY_MISSING` | O(lookup) | n/a |
| `Mapping.keys/items/values` | zero-copy views holding `&self` (borrow-checked) | O(1) construct | n/a |
| `MutableMapping.update` | repeated `set_item` | O(m) | bulk reserve |
| `MutableMapping.setdefault` | `get_item` then `set_item` | 2 lookups | single-probe entry API |
| `Set.and/or/sub/xor` | `contains` + `iter` of `self`/`other` | O(min(n,m)) for `and` with O(1) contains | n/a |
| `Set.le/lt/ge/gt/eq` | cardinality check then subset scan | O(n) | n/a |

## 3.3 Virtual subclassing: `register`
> **PENDING CONVENTION (R2-C5-04)**: `$dyn_register`, `is_random_access[T]()` and `is_mapping[T]()` are proposed library names (compile-time predicates in the style of `std-concepts-and-traits-library.md`); the `$dyn` registry itself is defined in the conventions only by `$dyn` dispatch, not by a registration API.

`Trait.register[ImplT]() -> void` records that `ImplT` structurally satisfies the ABC without inheriting from it (Python `ABCMeta.register`, C++ concept satisfaction, Rust blanket `impl`). Registration is **compile-time**: the compiler checks that every required abstract method exists with a compatible signature; a missing one is the compile diagnostic `E_ABC_ABSTRACT_MISSING` (symbolic; legacy `ERR_COL_011`, see gap `R2-C5-03`). Registration only populates the static `$dyn` vtable registry (`.rodata`); it does **not** import mixin methods (unlike inheritance), so a registered type that wants `Sequence.index` must implement it. Dynamic registration at run time (plugin load) is performed through `$dyn_register` of the `$dyn` registry and fails with `ERR_COLABC_INVALID_ARGUMENT` if the vtable is already frozen (`$release` seals the registry after `$init`).

---

# 4. COROUTINE / GENERATOR STATE MACHINES (`$stmac`)

## 4.1 `$GeneratorFSM` & `$CoroutineFSM`
```vetra
$struct: $state_created { $var: frame_ptr: $tny-ptr; }
$struct: $state_running { $var: worker_id: uint32; }
$struct: $state_suspended { $var: resume_pc: uint64; }
$struct: $state_closed { $var: exit_reason: uint32; }

$stmac: ($name <- "GeneratorFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_created, $struct:$state_running, $struct:$state_suspended, $struct:$state_closed];
    $init: $struct:$state_created;
    $transition: (from: $state_created, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_suspended, on: trigger);
    $transition: (from: $state_suspended, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_closed, on: trigger);
    $transition: (from: $state_created, to: $state_closed, on: trigger);
    $transition: (from: $state_suspended, to: $state_closed, on: trigger);
}

$stmac: ($name <- "CoroutineFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_created, $struct:$state_running, $struct:$state_suspended, $struct:$state_closed];
    $init: $struct:$state_created;
    $transition: (from: $state_created, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_suspended, on: trigger);
    $transition: (from: $state_suspended, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_closed, on: trigger);
    $transition: (from: $state_created, to: $state_closed, on: trigger);
    $transition: (from: $state_suspended, to: $state_closed, on: trigger);
}
```

## 4.2 Protocol-state table (`Generator` / `Coroutine`)

| Call | `$state_created` | `$state_running` | `$state_suspended` | `$state_closed` |
| :--- | :--- | :--- | :--- | :--- |
| `next()` / `send($none)` | runs to first `$yld` | `ERR_COLABC_PROTOCOL_STATE` (already executing) | resumes after the `$yld` | `Ok($none)` (exhausted) |
| `send(non_none)` | `ERR_COLABC_PROTOCOL_STATE` (must prime with `$none`) | `ERR_COLABC_PROTOCOL_STATE` | resumes; the `$yld` expression evaluates to the value | `Ok($none)` |
| `throw(exc)` | transitions to `$state_closed`, returns `Err(exc)` | `ERR_COLABC_PROTOCOL_STATE` | raises `exc` at the suspended `$yld`; handler may yield again | returns `Err(exc)` |
| `close()` | to `$state_closed` without running | `ERR_COLABC_PROTOCOL_STATE` | injects a cancellation at `$yld`, runs `$defer` blocks, to `$state_closed` | no-op (idempotent) |
| `await()` (Coroutine) | drives as `Awaitable` | `ERR_COLABC_PROTOCOL_STATE` | resumes | `ERR_COLABC_PROTOCOL_STATE` (awaited after close; legacy `ERR_COL_018`) |

A generator never owns an OS thread: its frame is a heap record (`frame_ptr`, `$tier2_dram`, 64 byte aligned, size known at compile time per generator `$fn`), resumed on whichever `$routine` calls `next()`. `AsyncGenerator.asend/athrow/aclose` return `Awaitable` and complete through `$intr_cycle` (ASYNC); the sync generator methods are COMPUTE.

---

# 5. FULL `$export` SURFACE & USAGE EXAMPLE

```vetra
$import: { $std::collections; $std::collections::abc; }

$fn: main() -> void {
    $var: counts = $std::collections::Counter(["a", "b", "a", "c", "a"]);
    $var: top = counts.most_common(1);   # [("a", 3)]

    $var: dq = $std::collections::BoundedDeque[int64]([1, 2, 3], maxlen: 3);
    dq.append(4);                        # evicts 1 -> [2, 3, 4]
    dq.rotate(1);                        # [4, 2, 3]

    $var: od = $std::collections::OrderedDict[string, int64]({"x": 1, "y": 2});
    od.move_to_end("x", last: true);
}

$export: {
    # $std::collections (high-level)
    Counter, OrderedDict, defaultdict, ChainMap, namedtuple, BoundedDeque, UserDict, UserList, UserString,
    # $std::collections::abc
    Container, Hashable, Iterable, Iterator, Reversible, Generator, Sized, Callable, Collection,
    Sequence, MutableSequence, ByteString, Buffer,
    Set, MutableSet, Mapping, MutableMapping, MappingView, KeysView, ItemsView, ValuesView,
    Awaitable, Coroutine, AsyncIterable, AsyncIterator, AsyncGenerator,
    # errors
    CollectionAbcError,
    # FSMs
    $GeneratorFSM, $CoroutineFSM, $state_created, $state_running, $state_suspended, $state_closed
}
```

---

# 6. FULL SIGNATURE REFERENCE FOR EVERY CONTAINER

All methods are COMPUTE (section 1.1) unless marked otherwise. `K: Hash + Eq` for hashed containers; an unhashable key type is rejected at compile time (`E1000`-range trait-bound diagnostic) and, for dynamic (`$any`) keys, at run time with `ERR_COLABC_UNHASHABLE` (legacy `ERR_COL_005`).

## 6.1 `Counter[K]`

```vetra
$class: "Counter"[K: Hash + Eq] impl MutableMapping[K, int64] {
    $fn:"new"() -> Counter[K];
    $fn:"from_iter"[I: Iterable[K]](I it) -> Counter[K];
    $fn:"from_map"(&Mapping[K, int64] m) -> Counter[K];
    $fn:"with_capacity"(int64 n) -> Result[Counter[K], CollectionError];     # ERR_COLL_ALLOC / ERR_COLL_CAPACITY_OVERFLOW
    $fn:"get_item"(&self, &K key) -> int64;                                  # missing -> 0, never inserts
    $fn:"set_item"(&mut self, K key, int64 count) -> void;
    $fn:"del_item"(&mut self, &K key) -> void;                               # missing key is a no-op (Python semantics)
    $fn:"elements"(&self) -> Iterator[K];
    $fn:"most_common"(&self, Option[int64] n = $none) -> $list[Tuple[K, int64]];
    $fn:"least_common"(&self, Option[int64] n = $none) -> $list[Tuple[K, int64]];   # Vetra addition, same cost
    $fn:"update"[S: Iterable[K] | Mapping[K, int64]](&mut self, S src) -> void;
    $fn:"subtract"[S: Iterable[K] | Mapping[K, int64]](&mut self, S src) -> void;
    $fn:"total"(&self) -> int64;
    $fn:"positive"(&self) -> Counter[K];                                     # unary +c
    $fn:"negated_nonpositive"(&self) -> Counter[K];                          # unary -c
    $fn:"copy"(&self) -> Counter[K];
    $fn:"clear"(&mut self) -> void;
    $fn:"len"(&self) -> int64;                                               # number of distinct keys (incl. zero/negative counts)
    $fn:"fromkeys"(Iterable[K] it, int64 v) -> Result[Counter[K], CollectionAbcError];  # always Err(ERR_COLABC_INVALID_ARGUMENT)
}
```
Counts are `int64` with **checked** arithmetic in `update`/`+`: overflow is a `$panic` in the `debug` profile and saturates at `INT64_MAX` in `release` (section 11); `subtract` saturates symmetrically at `INT64_MIN`. `most_common(n)` with `n <= 0` returns the empty list; `n >= len()` is a full sort of the entries by `(-count, first_insertion_index)`.

## 6.2 `OrderedDict[K, V]`

```vetra
$class: "OrderedDict"[K: Hash + Eq, V] impl MutableMapping[K, V] + Reversible[K] {
    $fn:"new"() -> OrderedDict[K, V];
    $fn:"from_pairs"[I: Iterable[Tuple[K, V]]](I it) -> OrderedDict[K, V];
    $fn:"move_to_end"(&mut self, K key, bool last = true) -> Result[void, CollectionError];
    $fn:"popitem"(&mut self, bool last = true) -> Result[Tuple[K, V], CollectionAbcError];
    $fn:"first"(&self) -> Option[Tuple[&K, &V]];                             # Vetra addition (Java 21 SequencedMap.firstEntry)
    $fn:"last"(&self) -> Option[Tuple[&K, &V]];
    $fn:"put_first"(&mut self, K key, V val) -> void;                        # Java 21 SequencedMap.putFirst
    $fn:"put_last"(&mut self, K key, V val) -> void;
    $fn:"reversed"(&self) -> Iterator[K];
    $fn:"eq_ordered"(&self, &OrderedDict[K, V] other) -> bool;               # the == operator for two OrderedDict
    $fn:"merge"(&self, &Mapping[K, V] other) -> OrderedDict[K, V];           # the | operator
}
```
Layout: SwissTable control bytes (16 byte SIMD group) + per-entry `{key, value, prev: u32, next: u32}` arena indices; `move_to_end` rewires four indices (O(1), no rehash). `==` between two `OrderedDict` is O(N) in insertion order; `OrderedDict == Dict` ignores order.

## 6.3 `defaultdict[K, V]`

```vetra
$class: "defaultdict"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: Option[Fn[() -> V]] default_factory;
    $fn:"new"(Option[Fn[() -> V]] factory) -> defaultdict[K, V];
    $fn:"get_item"(&mut self, K key) -> Result[&mut V, CollectionError];     # miss: factory() inserted; no factory -> ERR_COLL_KEY_MISSING
    $fn:"missing"(&mut self, K key) -> Result[&mut V, CollectionError];      # hook called by get_item on miss; overridable in subclasses
    $fn:"copy"(&self) -> defaultdict[K, V];
}
```
Factories that panic leave the dictionary unchanged (the insert happens after the factory returns). A factory is invoked at most once per miss; with `$std::sync` wrappers, concurrent misses of the same key from two routines each call the factory once and the second insert is discarded (use `ConcurrentHashMap.entry().or_insert_with` for exactly-once).

## 6.4 `ChainMap[K, V]`

```vetra
$class: "ChainMap"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: $list[MutableMapping[K, V]] maps;
    $fn:"new"($list[MutableMapping[K, V]] maps) -> ChainMap[K, V];
    $fn:"new_child"(&self, Option[MutableMapping[K, V]] m = $none) -> ChainMap[K, V];   # prepends m (or a fresh empty map)
    $fn:"parents"(&self) -> ChainMap[K, V];                                  # maps[1:]
    $fn:"get_item"(&self, &K key) -> Result[&V, CollectionError];
    $fn:"set_item"(&mut self, K key, V val) -> Result[void, CollectionAbcError];  # writes maps[0]; ERR_COLABC_EMPTY_CONTAINER if maps empty
    $fn:"del_item"(&mut self, &K key) -> Result[void, CollectionAbcError];   # only maps[0]
    $fn:"flatten"(&self) -> $dict[K, V];                                     # Vetra addition: one materialised dict, O(total)
}
```
`ChainMap` holds *borrowed* layers (`&mut` reborrow through `$rc`/`$arc` handles when layers are shared); mutating a layer through another handle while a `ChainMap` iterator is live is rejected statically for `&mut` borrows and detected dynamically for shared handles via `mod_epoch` (section 9).

## 6.5 `BoundedDeque[T]`

```vetra
$class: "BoundedDeque"[T] impl MutableSequence[T] {
    $fn:"new"(Option[int64] maxlen = $none) -> Result[BoundedDeque[T], CollectionAbcError];  # negative maxlen -> ERR_COLABC_INVALID_ARGUMENT
    $fn:"append"(&mut self, T x) -> void;                 $fn:"appendleft"(&mut self, T x) -> void;
    $fn:"pop"(&mut self) -> Result[T, CollectionAbcError];   $fn:"popleft"(&mut self) -> Result[T, CollectionAbcError];
    $fn:"extend"[I: Iterable[T]](&mut self, I it) -> void;    $fn:"extendleft"[I: Iterable[T]](&mut self, I it) -> void;
    $fn:"rotate"(&mut self, int64 n = 1) -> void;
    $fn:"insert"(&mut self, int64 i, T x) -> Result[void, CollectionError];  # ERR_COLL_FULL when len == maxlen
    $fn:"remove"(&mut self, &T v) -> Result[void, CollectionAbcError];
    $fn:"index"(&self, &T v, int64 start = 0, Option[int64] stop = $none) -> Result[int64, CollectionAbcError];
    $fn:"count"(&self, &T v) -> int64;                    $fn:"reverse"(&mut self) -> void;
    $fn:"maxlen"(&self) -> Option[int64];                 $fn:"copy"(&self) -> BoundedDeque[T];
    $fn:"as_slices"(&self) -> Tuple[&[T], &[T]];          # the two contiguous halves of the ring (zero-copy)
    $fn:"make_contiguous"(&mut self) -> &mut [T];         # O(n) rotate so the ring is one slice
}
```
`maxlen == 0` is valid and discards every append. With a power-of-two `maxlen` the ring index is `head & (maxlen-1)`; otherwise a conditional subtract (no division).

## 6.6 `namedtuple` records

Generated type members (all COMPUTE): `new(positional..., keyword...)`, `make(iterable) -> Result[Self, CollectionAbcError]` (arity mismatch is `ERR_COLABC_INVALID_ARGUMENT`), `asdict() -> OrderedDict[string, Any]`, `replace(**kwargs) -> Self`, `fields() -> [string; N]`, `field_defaults() -> $dict[string, Any]`, `get_item(i)`, `len()`, `iter()`, `eq/hash/cmp` derived lexicographically. `rename=true` replaces illegal names by `f_<index>` (Vetra identifiers cannot begin with `_` in tier-1 rules; Python would use `_0`).

## 6.7 `UserDict` / `UserList` / `UserString`

```vetra
$class: "UserDict"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: $dict[K, V] data;
    $fn:"new"(Option[Mapping[K, V]] initial = $none) -> UserDict[K, V];
    $fn:"copy"(&self) -> UserDict[K, V];                                     # re-wraps via the subclass constructor
    $fn:"fromkeys"[I: Iterable[K]](I keys, V value) -> UserDict[K, V];
}
$class: "UserList"[T] impl MutableSequence[T] {
    $field: $list[T] data;
    $fn:"new"(Option[Iterable[T]] initial = $none) -> UserList[T];
    $fn:"copy"(&self) -> UserList[T];     $fn:"sort"(&mut self, Option[Fn[(&T) -> Any]] key = $none, bool reverse = false) -> void;
}
$class: "UserString" impl Sequence[char32] + Hashable {
    $field: string data;
    $fn:"new"(string seq) -> UserString;
    # forwards every `string` method of std-strings-and-format-library.md, wrapping `string` results in UserString
}
```
`.data` is a public field by design (the Python contract); the anti-dunder rule forbids `$_`-prefixed members being overridden by subclasses.

## 6.8 Views and `ByteString` / `Buffer`

`KeysView[K]`, `ItemsView[K, V]`, `ValuesView[V]` are zero-copy borrows of the parent mapping (`$borrow` of `&self`); they are *live*: reflecting later mutations is a borrow error for `&mut` parents (so a view cannot outlive a mutation) and defined for `$arc`-shared parents (views observe the current state, iteration detects mutation by `mod_epoch`). `KeysView` and `ItemsView` implement the full `Set` algebra (`keys() & other`, `keys() - other`, `items() | other` ...) producing `$set` values; `ValuesView` is a plain `Collection` (values need not be hashable). `ByteString` is `Sequence[uint8]` whose `get_item(slice)` returns the same byte-string type; `Buffer.buffer(flags)` returns a `memoryview` pinned against reallocation until `release_buffer`; `flags` use the PEP 3118 bit meanings (`WRITABLE = 1`, `FORMAT = 2`, `ND = 4`, `STRIDES = 8`, `C_CONTIGUOUS = 16`, `F_CONTIGUOUS = 32`, `ANY_CONTIGUOUS = 64`).

---

# 7. WORKED EXAMPLES

## 7.1 Word-frequency report with `Counter` (streaming, no full sort)

```vetra
$import: { $std::collections::Counter; $std::io; $std::fs; $std::strings; }

$fn:"top_words"(string path, int64 n) -> Result[$list[Tuple[string, int64]], IoError] {
    $var: Counter[string] freq <- Counter::new();
    $var: $list[string] lines <- $std::fs::read_lines(path)?;                 # ASYNC: awaited by `?` inside an $async caller
    for (line in lines) {
        for (w in line.to_lowercase().split_whitespace()) {
            freq.update([w.trim_matches(is_punct)]);
        }
    }
    $ret Ok(freq.most_common(Some(n)));                                       # heap select, O(N log n)
}

$test: "top_words_counts_and_ties" {
    $var: Counter[string] c <- Counter::from_iter(["b", "a", "b", "a", "c"]);
    assert_eq(c.most_common(Some(2)), [("b", 2), ("a", 2)]);                  # tie keeps first-insertion order
    assert_eq(c.get_item("zzz"), 0);                                          # missing -> 0
    assert_eq(c.len(), 3);                                                    # lookup of "zzz" did NOT insert
    c.subtract(["a", "a", "a"]);
    assert_eq(c.get_item("a"), -1);                                           # negative counts are kept
    assert_eq(c.positive().get_item("a"), 0);                                 # +c drops non-positive
}
```

## 7.2 LRU cache from `OrderedDict`

```vetra
$class: "LruCache"[K: Hash + Eq, V] {
    $field: OrderedDict[K, V] map;
    $field: int64 capacity;

    $fn:"new"(int64 capacity) -> LruCache[K, V] { $ret LruCache { map: OrderedDict::new(), capacity: capacity }; }

    $fn:"get"(&mut self, &K key) -> Option[&V] {
        if (self.map.move_to_end(key.clone(), true).is_err()) { $ret $none; }   # absent: ERR_COLL_KEY_MISSING ignored
        $ret self.map.last().map(|e| e.1);
    }

    $fn:"put"(&mut self, K key, V val) -> void {
        self.map.put_last(key, val);
        if (self.map.len() > self.capacity) { $var: _ <- self.map.popitem(false); }   # evict least-recent (FIFO end)
    }
}

$bench: "lru_get_hit_1m"(iterations: 10, warmup: 2) {
    $var: LruCache[u64, u64] c <- LruCache::new(65536);
    for (i in 0..65536u64) { c.put(i, i); }
    for (i in 0..1_000_000u64) { black_box(c.get(&(i % 65536))); }
}
```

## 7.3 Sliding-window `Sequence` + layered configuration

```vetra
$import: { $std::collections::BoundedDeque; $std::collections::ChainMap; $std::collections::abc::Sequence; }

$cls: $name <- "RingWindow" impl Sequence[f64] {
    $var: BoundedDeque[f64] buf;
    $mtd: $init(int64 cap) { $cslf.buf <- BoundedDeque[f64]::new(Some(cap)).unwrap(); }
    $mtd: $name <- "push"(f64 v) -> void { $cslf.buf.append(v); }
    $mtd: $name <- "get_item"(int64 idx) -> Result[f64, CollectionAbcError] { $ret $cslf.buf.get_item(idx); }
    $mtd: $name <- "len"() -> int64 { $ret $cslf.buf.len(); }
}

$fn:"test_chain_and_window"() -> void {
    $var: $dict[string, string] defaults <- {"host": "localhost", "port": "8080"};
    $var: $dict[string, string] cli_overrides <- {"port": "9090"};
    $var: ChainMap[string, string] cfg <- ChainMap::new([cli_overrides, defaults]);
    assert_eq(cfg.get_item("port").unwrap(), "9090");
    assert_eq(cfg.get_item("host").unwrap(), "localhost");
    cfg.set_item("host", "example.org");                                      # lands in maps[0] only
    assert_eq(defaults.get("host", ""), "localhost");                         # parent layer untouched
    $var: RingWindow w <- RingWindow::new(3);
    for (x in [1.0, 2.0, 3.0, 4.0]) { w.push(x); }
    assert_eq(w.index(&2.0, 0, $none).unwrap(), 0);                           # window is [2.0, 3.0, 4.0]
    assert_eq(w.index(&1.0, 0, $none).unwrap_err(), CollectionAbcError::ERR_COLABC_VALUE_NOT_FOUND);   # 1.0 was evicted
}
```


## 7.4 Implementing a custom `Mapping` and getting the mixins

```vetra
$cls: $name <- "SortedPairs" impl Mapping[string, i64] {
    $var: $list[Tuple[string, i64]] rows;                                      # sorted by key
    $mtd: $init($list[Tuple[string, i64]] sorted_rows) { $cslf.rows <- sorted_rows; }
    $mtd: $name <- "len"() -> int64 { $ret $cslf.rows.len(); }
    $mtd: $name <- "iter"() -> Iterator[string] { $ret $cslf.rows.iter().map(|r| r.0.clone()); }
    $mtd: $name <- "get_item"(&string k) -> Result[&i64, CollectionError] {
        $match $cslf.rows.binary_search_by_key(k, |r| &r.0) {
            Ok(i)  => { $ret Ok(&$cslf.rows[i].1); },
            Err(_) => { $ret Err(CollectionError::ERR_COLL_KEY_MISSING); }
        }
    }
}
# free mixins: keys(), values(), items(), get(k, default), contains(k), eq/ne
```

---

# 8. MAPPING OF THE ABC SET TO C++ CONCEPTS, JAVA INTERFACES AND RUST TRAITS

| Vetra ABC | C++23 (named requirement / concept) | Java 21 (`java.util`) | Rust (`std`) | Python (`collections.abc`) |
| :--- | :--- | :--- | :--- | :--- |
| `Container`/`Collection` | Container named requirement; `std::ranges::range` | `Collection<E>` | `IntoIterator` + `len()` (no single trait) | `Container`, `Collection` |
| `Sized` | `std::ranges::sized_range` | `Collection.size()` | `ExactSizeIterator::len` | `Sized` |
| `Iterable`/`Iterator` | `std::ranges::input_range` / `std::input_iterator` | `Iterable<T>` / `Iterator<E>` | `IntoIterator` / `Iterator` | `Iterable` / `Iterator` |
| `Reversible` | `std::ranges::bidirectional_range` | `SequencedCollection.reversed()` (21) | `DoubleEndedIterator` | `Reversible` |
| `Sequence` | SequenceContainer; `random_access_range` | `List<E>` (read-only part) | `Index<usize>` + slice | `Sequence` |
| `MutableSequence` | `std::vector`/`std::deque` surface | `List<E>` | `Vec<T>` inherent + `Extend` | `MutableSequence` |
| `Set`/`MutableSet` | AssociativeContainer (`set`) | `Set<E>` | `HashSet`/`BTreeSet` inherent + `BitAnd/BitOr/Sub/BitXor` | `Set`/`MutableSet` |
| `Mapping`/`MutableMapping` | AssociativeContainer (`map`) | `Map<K, V>` | `HashMap`/`BTreeMap` inherent + `Index<&Q>` | `Mapping`/`MutableMapping` |
| `KeysView`/`ItemsView`/`ValuesView` | `std::views::keys/values`; map views | `Map.keySet()/entrySet()/values()` | `HashMap::keys()/values()` iterators | the three views |
| `Hashable` | `std::hash<T>` specialisation | `Object.hashCode` | `Hash` | `Hashable` |
| `Callable` | `std::invocable` | `java.util.function.*` | `Fn`/`FnMut`/`FnOnce` | `Callable` |
| `Generator`/`Coroutine`/`Awaitable` | C++20 coroutines (`std::generator`, awaiter) | none (virtual threads) | `Future`/`Coroutine` (unstable) | the three ABCs |
| `AsyncIterable`/`AsyncIterator`/`AsyncGenerator` | `std::generator` over awaitables (library) | `Flow.Publisher` (partial) | `Stream` (futures crate) | the three ABCs |
| `Buffer`/`ByteString` | `std::span<std::byte>` | `ByteBuffer`/`CharSequence` | `AsRef<[u8]>` | `Buffer`/`ByteString` |

Java `AbstractList`/`AbstractMap` correspond to inheriting the mixins; `RandomAccess` is the marker `$trait: RandomAccess {}` implied by `Sequence` whose `get_item` is O(1) (a compile-time property `is_random_access[T]()` of `std-concepts-and-traits-library.md`). Not provided: Python `ABCMeta` metaclass machinery (registration is compile-time), `__subclasshook__` (structural satisfaction replaces it), Java `Collections.synchronizedX` wrappers (use `$std::sync`), C++ allocator-aware container requirements (the allocator is the `$vmem` tier of the container).

---

# 9. MUTATION DURING ITERATION, ORDERING AND EQUALITY RULES

- **Iterator invalidation**: `OrderedDict`, `BoundedDeque`, `ChainMap`, `Counter` and the views keep a 64-bit structural `mod_epoch` that is incremented by every insert/remove/clear/rehash/rotate (not by value-only `set_item` on an existing key). A live iterator stores the epoch seen at creation; `next()` compares and, on mismatch, ends the iteration with the *dynamic* error `CollectionError`-class `ERR_STDCOL_CONCURRENT_MODIFICATION` (the same variant used by `std-collections-library.md`, legacy `ERR_COL_008`). For plain `&mut` single-owner use the borrow checker already rejects the mutation at compile time (`E2000`-range), so this check exists for `$arc`/`$any` aliasing only; in `$release` with `$fast_iter` the check is compiled out.
- **Ordering**: `Counter` and `defaultdict` iterate in SwissTable slot order unless built on top of `OrderedDict` (`Counter` documents *insertion order of first appearance* because it stores a parallel dense entry array like CPython 3.7+). Hash seeds are per-table random; **iteration order of `Set`/`Dict` is therefore not stable across runs** except for `OrderedDict` and `Counter`; `vetra test` fixes the seed (`0x5EED_C0DE_5EED_C0DE`) so tests are reproducible.
- **Equality**: `Mapping.eq` is key-set equality plus per-key value equality, independent of order; `Set.eq` requires equal `len()` and mutual containment; `Sequence` equality is element-wise with equal `len()`; `OrderedDict == OrderedDict` additionally compares order. Float values use `==` (so `NaN != NaN` and a `Counter` of float keys containing NaN never finds its entry: NaN keys are rejected with `ERR_COLABC_UNHASHABLE` at insertion, matching the `$dict` rule in the conventions).
- **Hashing contract**: `a == b` implies `a.hash() == b.hash()`; mutable containers are not `Hashable` (compile error); `namedtuple` is hashable iff every field type is.

---

# 10. MEMORY, TIERS AND THREAD-SAFETY

- **Single-writer / shared-reader**: `Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `BoundedDeque`, `UserDict`, `UserList`, and `UserString` are `Send` when their `K`/`V`/`T` elements are `Send`, and `Sync` for shared `&self` reads only. Concurrent mutation requires `$std::sync::Mutex` or `$std::sync::RwLock` (see [`std-sync-library.md`](std-sync-library.md)). There is **no GIL** and no implicit locking (unlike CPython `collections.deque`, whose individual operations are atomic under the GIL); `BoundedDeque.append`/`popleft` from two routines without a lock is a data race and rejected by the borrow/`Send` rules unless wrapped.
- **`$vmem` arena placement**: all backing nodes and ring buffers are allocated in `$vmem.$tier2_dram` via the thread-local slab allocator; `BoundedDeque` with `maxlen != None` pre-allocates a single contiguous circular buffer of `maxlen * size_of[T]()` bytes with zero reallocations after construction. Memory per entry: `OrderedDict` = `size_of[K] + size_of[V] + 8` (two `u32` links) + 1 control byte (7/8 max load, so ~1.14x slots); `Counter` = `size_of[K] + 8` + 1; `ChainMap` = one pointer + handle per layer, no entry copies.
- **Ownership**: `namedtuple` records are immutable value types (`Copy` if all fields are `Copy`); `ChainMap` holds borrowed or reference-counted handles to underlying `MutableMapping` layers without cloning their entries; views borrow their parent.
- **Allocation failure**: constructors with an explicit capacity are fallible (`Result[..., CollectionError]`: `ERR_COLL_ALLOC`, `ERR_COLL_CAPACITY_OVERFLOW`); growth in mutators (`update`, `append` on an unbounded deque) `$panic`s on OOM exactly as `$list.push` does, with a `try_*` twin where the conventions define one.
- **Ordering of eviction** (`BoundedDeque`): an `append` on a full deque evicts the opposite end *before* the new element becomes visible; observers on other routines (through a lock) never see `len > maxlen`.

---

# 11. PLATFORM / NUMERICS NOTES

- **Counts**: 64-bit platforms use `int64` counts in `Counter`; on 32-bit embedded targets `total()` and `update` use the same `int64` (software-emulated add-with-carry) and check overflow: `debug` profile `$panic`s, `release` saturates. `BoundedDeque` indices are `usize` internally; `maxlen` above `isize::MAX / size_of[T]` is `ERR_COLABC_INVALID_ARGUMENT`.
- **SIMD**: SwissTable group probing uses SSE2 (`pcmpeqb`/`pmovmskb`, 16 slots) on x86-64, NEON (`vceqq_u8` + shrn) on ARM64, SWAR 8-byte on scalar targets; `Counter.most_common` uses `std::algo::select` (introselect for `n > 64`, partial heap for small `n`).
- **Endianness**: `namedtuple` records and `Buffer` views expose native-endian memory; serialization goes through `std-serialization-and-marshal-library.md`.
- **GPU/TPU**: none of these containers exists device-side; device code uses fixed `$arr`/`$fenced_ring` structures (see `std-collections-library.md` Section 5).
- **Determinism**: all operations are deterministic given the table seed (section 9); with the fixed test seed output order of `Dict`-based types is reproducible bit-for-bit across x86-64 and ARM64.

---

# 12. MIGRATION TABLES (C / C++ / JAVA / PYTHON / RUST -> VETRA)

| Source | Idiom | Vetra equivalent |
| :--- | :--- | :--- |
| Python | `Counter(words).most_common(10)` | `Counter::from_iter(words).most_common(Some(10))` |
| Python | `d = defaultdict(list); d[k].append(v)` | `d.get_item(k)?.push(v)` with `defaultdict[K, $list[V]](Some(|| $list::new()))` |
| Python | `OrderedDict.move_to_end(k)` | `od.move_to_end(k, true)?` |
| Python | `deque(maxlen=N)` | `BoundedDeque[T]::new(Some(N))?` |
| Python | `ChainMap(a, b)`; `.new_child()` | `ChainMap::new([a, b])`; `.new_child($none)` |
| Python | `namedtuple("P", "x y")` | `$struct: P { f64 x; f64 y; }` with `$derive(Eq, Hash, Copy)` or `namedtuple("P", "x y")` |
| Python | `isinstance(x, Mapping)` | `is_mapping[T]()` (`$comptime`) or `x is Mapping` for `$dyn` values |
| Python | `class M(MutableMapping): ...` | `$cls: $name <- "M" impl MutableMapping[K, V] {...}` (5 abstract methods) |
| C++ | `std::map<K, int> counts; ++counts[k];` | `counts.update([k])` |
| C++ | `boost::circular_buffer<T>` | `BoundedDeque[T]` |
| C++ | `std::flat_map`, `std::mdspan` | `FlatMap` of `std-collections-library.md`; `Mapping` implementors |
| Java | `LinkedHashMap(cap, lf, true)` (access-order LRU) | `OrderedDict` + `move_to_end` (section 7.2) |
| Java | `ArrayDeque`, `Collections.unmodifiableList` | `BoundedDeque` (unbounded); `$frozen` slab wrapper |
| Java | `AbstractMap` subclass | `impl Mapping[K, V]` with 3 abstract methods |
| Rust | `HashMap<K, V>::entry().or_default()` | `defaultdict` or `Entry` API of `std-collections-library.md` |
| Rust | `indexmap::IndexMap` | `OrderedDict` |
| Rust | `impl IntoIterator for X` | `impl Iterable[T] for X` (`iter()` returns an `Iterator[T]`) |
| C | hand-rolled hash tables, `qsort` + counts | `Counter`, `$std::algo::Sorter` |

---

# 13. EXTENDED API REFERENCE: COMPLEXITY, ERRORS, TESTS & BENCHMARKS

## 13.1 Container Signature & Complexity Matrix

| Type / Method | Signature | Returns | Errors | Complexity |
| :--- | :--- | :--- | :--- | :-: |
| `Counter.new` | `Counter[K].new()` / `.from_iter(Iterable[K])` / `.from_map(Mapping[K, int64])` | `Counter[K]` | `ERR_COLABC_UNHASHABLE` (dynamic keys) | O(n) |
| `Counter.elements` | `elements(&self) -> Iterator[K]` | `Iterator[K]` | – | O(1) per step; O(total) full |
| `Counter.most_common` | `most_common(&self, n: Option[int64] = $none) -> $list[Tuple[K, int64]]` | `$list[Tuple[K, int64]]` | – | O(N log n) / O(N log N) if `$none` |
| `Counter.update` / `subtract` | `update(&mut self, src)` / `subtract(&mut self, src)` | `void` | `ERR_COLABC_UNHASHABLE` | O(m) |
| `Counter.total` | `total(&self) -> int64` | `int64` | – | O(N) |
| `OrderedDict.move_to_end` | `move_to_end(&mut self, key: K, last: bool = true) -> Result[void, CollectionError]` | `Result[void, CollectionError]` | `ERR_COLL_KEY_MISSING` | O(1) |
| `OrderedDict.popitem` | `popitem(&mut self, last: bool = true) -> Result[Tuple[K, V], CollectionAbcError]` | `Result[Tuple[K, V], CollectionAbcError]` | `ERR_COLABC_EMPTY_CONTAINER` | O(1) |
| `OrderedDict.reversed` | `reversed(&self) -> Iterator[K]` | `Iterator[K]` | `ERR_STDCOL_CONCURRENT_MODIFICATION` on `next()` after mutation | O(1) per step |
| `defaultdict.get_item` | `get_item(&mut self, key: K) -> Result[&mut V, CollectionError]` | `Result[&mut V, CollectionError]` | `ERR_COLL_KEY_MISSING`, `ERR_COLABC_UNHASHABLE` | O(1) avg |
| `ChainMap.new_child` | `new_child(&self, m: Option[MutableMapping[K, V]] = $none) -> ChainMap[K, V]` | `ChainMap[K, V]` | – | O(L) (L = number of maps) |
| `ChainMap.parents` | `parents(&self) -> ChainMap[K, V]` | `ChainMap[K, V]` | – | O(L) |
| `ChainMap.get_item` | as `Mapping` | `Result[&V, CollectionError]` | `ERR_COLL_KEY_MISSING` | O(L) |
| `BoundedDeque.append` / `appendleft` | `append(&mut self, x: T)` / `appendleft(&mut self, x: T)` | `void` | – | O(1) |
| `BoundedDeque.pop` / `popleft` | `pop(&mut self) -> Result[T, CollectionAbcError]` / `popleft(...)` | `Result[T, CollectionAbcError]` | `ERR_COLABC_EMPTY_CONTAINER` | O(1) |
| `BoundedDeque.rotate` | `rotate(&mut self, n: int64 = 1) -> void` | `void` | – | O(min(\|n\|, len)) |
| `BoundedDeque.insert` | `insert(&mut self, i: int64, x: T) -> Result[void, CollectionError]` | `Result[void, CollectionError]` | `ERR_COLL_FULL` | O(n) |
| `BoundedDeque.index` / `remove` | as `Sequence` | `Result[int64 \| void, CollectionAbcError]` | `ERR_COLABC_VALUE_NOT_FOUND`, `ERR_COLABC_INVALID_ARGUMENT` (bad `start`/`stop`; legacy `ERR_COL_017`) | O(n) |
| `ABC.register` | `Trait.register[ImplT]() -> void` | `void` | `E_ABC_ABSTRACT_MISSING` (compile) | O(1) compile/init |
| `Buffer.release_buffer` | `release_buffer(&self, view) -> Result[void, CollectionAbcError]` | `Result[void, CollectionAbcError]` | `ERR_COLABC_BUFFER_LOCKED` | O(1) |
| `Generator.send` / `throw` / `close` | section 4.2 | `Result[Option[Y], CollectionAbcError]` | `ERR_COLABC_PROTOCOL_STATE` | O(resume) |

## 13.2 Edge Cases & Behavioral Invariants

- **`Counter` arithmetic vs. `subtract`**: binary `+`, `-`, `&`, `|` drop entries whose resulting count is `<= 0`; unary `+c` drops non-positive counts; unary `-c` keeps negated negative counts as positive. `subtract()` and `update()` mutate in-place and preserve zero and negative counts.
- **`OrderedDict` equality**: `od1 == od2` compares `(key, value)` pairs in exact insertion order (`O(N)`); comparing an `OrderedDict` against an unordered `Dict` ignores order.
- **`ChainMap` empty-map guard**: if `ChainMap.maps` is empty, `get_item` fails with `ERR_COLL_KEY_MISSING`, while `set_item` / `del_item` fail with `ERR_COLABC_EMPTY_CONTAINER` (legacy `ERR_COL_013` `EMPTY_CHAINMAP_WRITE`).
- **`BoundedDeque(maxlen=0)`**: valid configuration; every `append` / `appendleft` immediately discards the pushed element so `len() == 0` always. Negative `maxlen` fails with `ERR_COLABC_INVALID_ARGUMENT` (legacy `ERR_COL_007`).
- **`namedtuple` field sanitization**: when `rename=true`, invalid identifiers, Vetra keywords, duplicate names, or leading-underscore names are deterministically renamed to `f_<index>` (`f_0`, `f_1`, ... where Python would produce `_0`, `_1`, ...) to obey tier-1 identifier rules.
- **Virtual ABC registration (`register`)**: registering a `$cls` with an ABC `$trait` records structural conformance in the static `$dyn` vtable registry; failing to implement a required abstract method is a compile-time diagnostic (`E_ABC_ABSTRACT_MISSING`); a dynamic-dispatch call to a method that a late-registered type does not implement returns `Err(ERR_COLABC_INVALID_ARGUMENT)` (legacy `ERR_COL_015` semantics for dispatch failure).
- **Read-only mutation**: a mutating call through a `&Sequence`/`&Mapping`/`&Set` is a compile-time borrow error; through an `$any`/`$dyn` handle to a `$frozen` slab it returns `Err(ERR_COLL_FROZEN)` (legacy `ERR_COL_012`).
- **Slicing**: `get_slice` clamps `start`/`stop` Python-style (negative from end, out-of-range clamped) and `step == 0` fails with `ERR_COLABC_INVALID_ARGUMENT`.

## 13.3 Partial-order and total-order guarantees

`Set.le/lt/ge/gt` implement the **subset partial order** (two incomparable sets give `false` for all four), so `Set` is not `Ord`; `Counter` inclusion is also a partial order. `Sequence` comparison (`<`) is lexicographic when `T: Ord`. `sort`-style APIs on `UserList` use the stable `Sorter.timsort` of `std-algo-library.md` and are COMPUTE.

## 13.4 Error enum `CollectionAbcError` (`E13371..E13376`)

> **PENDING CONVENTION (R2-C5-01)**: the band `E13371..E13376` is claimed by this document (last free core-std pocket `E13365..E13379`, shared with `ExceptionError` and `RttiError`) and needs its row in the master slot table of the error document (section 8.12). Width 6 is the exact variant count; no growth slots remain (see gap R2-C5-01).

```vetra
@error_band("E13371..E13376")
$enum: CollectionAbcError : u16 {
    ERR_COLABC_UNHASHABLE        = 13371,
    ERR_COLABC_VALUE_NOT_FOUND   = 13372,
    ERR_COLABC_EMPTY_CONTAINER   = 13373,
    ERR_COLABC_INVALID_ARGUMENT  = 13374,
    ERR_COLABC_PROTOCOL_STATE    = 13375,
    ERR_COLABC_BUFFER_LOCKED     = 13376
}
```

| Legacy ordinal | Now | Trigger |
| :--- | :--- | :--- |
| `ERR_COL_001` | none (value `$none`) | `Iterator.next()` exhausted; not an error |
| `ERR_COL_002` | none (`Poll::Done`) | `AsyncIterator.anext()` exhausted; not an error |
| `ERR_COL_003` | `CollectionError::ERR_COLL_KEY_MISSING` | missing key in `OrderedDict`, `defaultdict` (no factory), `ChainMap.del_item`, `Mapping.get_item` |
| `ERR_COL_004` | `ERR_COLABC_VALUE_NOT_FOUND` | `index()` / `remove()` value absent in `BoundedDeque` / `Sequence` / `MutableSet` |
| `ERR_COL_005` | `ERR_COLABC_UNHASHABLE` | unhashable (incl. NaN) key inserted into `Counter`, `OrderedDict`, `defaultdict` or `Set` through a dynamic handle |
| `ERR_COL_006` | `ERR_COLABC_EMPTY_CONTAINER` (pop on empty) / `CollectionError::ERR_COLL_FULL` (insert into full bounded deque) | `pop()` / `popleft()` / `popitem()` on empty; `insert()` at `maxlen` |
| `ERR_COL_007` | `ERR_COLABC_INVALID_ARGUMENT` | negative `maxlen` |
| `ERR_COL_008` | `StdCollectionError::ERR_STDCOL_CONCURRENT_MODIFICATION` | container mutated during active iteration |
| `ERR_COL_009` | `ERR_COLABC_INVALID_ARGUMENT` | `Counter.fromkeys()` |
| `ERR_COL_010` | `ERR_COLABC_INVALID_ARGUMENT` | invalid or duplicate `namedtuple` field name with `rename=false` |
| `ERR_COL_011` | `E_ABC_ABSTRACT_MISSING` (compile diagnostic, symbolic) | `$cls` registered to an ABC lacks a required method |
| `ERR_COL_012` | `CollectionError::ERR_COLL_FROZEN` | mutation through read-only/frozen `Sequence` / `Mapping` / `Set` |
| `ERR_COL_013` | `ERR_COLABC_EMPTY_CONTAINER` | write/delete on a `ChainMap` with `maps.len() == 0` |
| `ERR_COL_014` | `ERR_COLABC_PROTOCOL_STATE` | `Generator.send(non_none)` on an unprimed generator |
| `ERR_COL_015` | `ERR_COLABC_BUFFER_LOCKED` | `Buffer.release_buffer` on an invalid/double-released view or an active export pin |
| `ERR_COL_016` | `ERR_COLABC_PROTOCOL_STATE` | `Generator` / `Coroutine` already executing |
| `ERR_COL_017` | `ERR_COLABC_INVALID_ARGUMENT` | `index(x, start, stop)` / `remove(val)` with invalid bounds |
| `ERR_COL_018` | `ERR_COLABC_PROTOCOL_STATE` | coroutine awaited after reaching `$state_closed` |

The ordinals are names only (error document section 8.9): they never appear as numeric codes. `E_ABC_ABSTRACT_MISSING` is a compile-stage diagnostic id with no numeric code yet (registry post-pass decision shared with the control-flow diagnostics of gap `R2-A1-10`).

## 13.5 Thread-Safety & Memory Ownership
See sections 9 and 10.

## 13.6 Parity with Other Standard Libraries

| Feature | C | C++ (STL) | Python (`collections`) | Rust (`std::collections`) | Java (`java.util`) | Vetra (`$std::collections`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Multiset / Tally | – | `std::multiset` | `collections.Counter` | `HashMap<K, usize>` | Guava `Multiset` | `Counter[K]` |
| Insertion-ordered map | – | `boost::multi_index` | `collections.OrderedDict` | `indexmap::IndexMap` | `LinkedHashMap` | `OrderedDict[K, V]` |
| Default-on-miss map | – | `operator[]` default | `collections.defaultdict` | `entry().or_insert_with()` | `computeIfAbsent` | `defaultdict[K, V]` |
| Layered scope map | – | – | `collections.ChainMap` | – | – | `ChainMap[K, V]` |
| Bounded ring deque | – | `std::deque` (unbounded) | `collections.deque(maxlen=N)` | `VecDeque` (unbounded) | `ArrayDeque` | `BoundedDeque[T]` |
| Named record | – | `std::tuple` / struct | `collections.namedtuple` | tuple struct | `record` (16+) | `namedtuple` / `$struct` |
| Subclassable wrappers | – | – | `UserDict`/`UserList`/`UserString` | – | `AbstractMap`/`AbstractList` | `UserDict`/`UserList`/`UserString` |
| Collection ABCs | – | C++20 Ranges concepts | `collections.abc` (26 ABCs) | `Iterator`, `IntoIterator` | `Collection`, `Map`, `Set` | `$std::collections::abc` |
| Not provided | – | allocator-aware containers | GIL-atomic `deque` ops, `ABCMeta` | `BTreeMap` entry cursors here (see `std-collections-library.md`) | `Collections.synchronized*` | – |

## 13.7 Performance, Platform Notes & Test Guidance

- **Performance**: `OrderedDict` stores its SwissTable control bytes (`16B` SIMD group) alongside `prev`/`next` 32-bit arena indices in `$vmem.$tier2_dram`, avoiding pointer-chasing cache misses during `move_to_end` and iteration. `BoundedDeque` uses power-of-two masking when `maxlen` is a power of two. Targets: `Counter.update` of one short string key <= 60 ns, `OrderedDict.move_to_end` <= 15 ns, `BoundedDeque.append` <= 3 ns (reference core, hot cache).
- **Platform notes**: see section 11.
- **Test guidance**: verify `OrderedDict` insertion-order equality vs `Dict` unordered equality; fuzz `BoundedDeque` with `maxlen = 0, 1, 7, 64` across interleaved `append`/`appendleft`/`pop`/`popleft`/`rotate`; test `ChainMap` write-isolation so mutations never leak into `parents`; property tests: `Counter(a) + Counter(b) == Counter(a ++ b)` for non-negative counts, `sorted(c.elements()) == sorted(a)`, `c - c == Counter()`.

```vetra
$test: "bounded_deque_ring_matches_model" {
    $var: BoundedDeque[i64] dq <- BoundedDeque::new(Some(4)).unwrap();
    $var: $list[i64] model <- $list::new();
    $var: Rng rng <- Rng::seeded(0x5EED);
    for (step in 0..10_000) {
        $var: i64 v <- rng.next_i64();
        match (rng.range(0, 4)) {
            0 -> { dq.append(v);     model.push(v);     if (model.len() > 4) { model.remove(0); } }
            1 -> { dq.appendleft(v); model.insert(0, v); if (model.len() > 4) { model.pop(); } }
            2 -> { assert_eq(dq.pop().ok(),     model.pop()); }
            _ -> { assert_eq(dq.popleft().ok(), if (model.is_empty()) { $none } else { Some(model.remove(0)) }); }
        }
        assert_eq(dq.len() as usize, model.len());
    }
}

$test: "generator_protocol_states" {
    $var: g <- first_n_squares(2);                          # $fn returning $iter[u32]
    assert_eq(g.send($none).unwrap(), Some(0u32));          # primed
    # sending a non-none value into a generator that is not suspended at a $yld is a protocol error:
    $var: g2 <- first_n_squares(2);
    assert_eq(g2.send(Some(7)).unwrap_err(), CollectionAbcError::ERR_COLABC_PROTOCOL_STATE);
    g.close();
    assert_eq(g.next(), $none);                             # closed generators are exhausted, not errors
}

$bench: "counter_update_1m_keys"(iterations: 5, warmup: 1) {
    $var: Counter[u64] c <- Counter::new();
    for (i in 0..1_000_000u64) { c.update([i % 4096]); }
    black_box(c.total());
}
```
