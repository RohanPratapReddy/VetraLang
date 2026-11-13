# VETRA HIGH-LEVEL COLLECTIONS & ABSTRACT COLLECTION TRAITS ($std::collections, $std::collections::abc)

- **NOTE**: This specification extends [`std-collections-library.md`](std-collections-library.md) (`$pkg: "std-collections-abc"`, registered in `$default` scope) with Vetra's high-level associative/sequence containers (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`) and all 26 **`$std::collections::abc`** abstract base traits/protocols, backed by `$vmem` arenas and the SwissTable / ring-buffer primitives of [`std-collections-library.md`](std-collections-library.md).
- **NOTE**: For low-level systems containers (`Vector`, `SmallVec`, `Deque`, `HashMap`, `BTreeMap`, `BinaryHeap`, `ConcurrentHashMap`, `LockFreeQueue`), see [`std-collections-library.md`](std-collections-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** (`E0801`–`E0808`). Collection protocol hooks map cleanly to Vetra `$trait` methods (`iter()`, `next()`, `len()`, `contains()`, `get_item()`, `set_item()`, `del_item()`, `missing()`, `reversed()`, `hash()`, `call()`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & `$vmem` BACKING (`$pkg: "std-collections-abc"`)

| Sub-Namespace | Domain | Core Constructs | `$vmem` Backing |
| :--- | :--- | :--- | :--- |
| **`$std::collections`** | High-Level Containers | `Counter[K]`, `OrderedDict[K, V]`, `defaultdict[K, V]`, `ChainMap[K, V]`, `namedtuple`, `BoundedDeque[T]`, `UserDict[K, V]`, `UserList[T]`, `UserString` | `$vmem.$tier2_dram` (SwissTable + Intrusive Linked Ring) |
| **`$std::collections::abc`** | Abstract Collection Traits | All 26 ABC traits (`Container`, `Hashable`, `Iterable`, `Iterator`, `Reversible`, `Generator`, `Sized`, `Callable`, `Collection`, `Sequence`, `MutableSequence`, `ByteString`, `Buffer`, `Set`, `MutableSet`, `Mapping`, `MutableMapping`, `MappingView`, `KeysView`, `ItemsView`, `ValuesView`, `Awaitable`, `Coroutine`, `AsyncIterable`, `AsyncIterator`, `AsyncGenerator`) + `register()` | Zero-overhead `$trait` static dispatch + optional `$dyn` vtable |

---

# 2. `$std::collections` — HIGH-LEVEL CONTAINERS

## 2.1 `Counter[K]` (Multiset / Bag)
Hashable-key tally mapping returning `0` on missing keys without inserting them:
- **Constructors**: `Counter()`, `Counter(iterable)`, `Counter(mapping)`, `Counter(**kwargs)`.
- **Methods**:
  - `elements() -> Iterator[K]`: Yields each element repeated as many times as its count (ignores counts `<= 0`).
  - `most_common(n: Optional[int64] = $none) -> List[Tuple[K, int64]]`: Returns top-`n` `(elem, count)` pairs in descending order (or all if `n == $none`) using an O(N log n) heap select.
  - `subtract(iterable_or_mapping) -> void`: Subtracts counts in-place (negative and zero counts allowed).
  - `update(iterable_or_mapping) -> void`: Adds counts in-place.
  - `total() -> int64`: Sum of all counts.
  - `clear()`, `copy()`, `fromkeys(...)` (raises `ERR_COL_009`).
- **Multiset Operators**: `c1 + c2`, `c1 - c2`, `c1 & c2`, `c1 | c2`, unary `+c`, unary `-c`, `==`, `!=`, `<`, `<=`, `>`, `>=`.

## 2.2 `OrderedDict[K, V]`
Insertion-ordered SwissTable with an intrusive doubly-linked node ring in `$vmem.$tier2_dram` for O(1) reordering:
- `move_to_end(key: K, last: bool = true) -> void`: Moves existing `key` to the right (`last=true`) or left (`last=false`) in O(1); raises `ERR_COL_003` (`KeyError`) if missing.
- `popitem(last: bool = true) -> Tuple[K, V]`: Removes and returns `(key, value)` in LIFO (`last=true`) or FIFO (`last=false`) order; raises `ERR_COL_003` if empty.
- `reversed() -> Iterator[K]`: Reverse key iteration in O(1) per step.
- **Order-Sensitive Equality**: `od1 == od2` is `true` iff keys, values, **and insertion order** match.

## 2.3 `defaultdict[K, V]`
- **Fields**: `default_factory: Optional[Callable[[], V]]`.
- **Behavior**: On `d[key]` lookup miss, invokes `missing(key)`: if `default_factory != $none`, calls `default_factory()`, inserts `d[key] = val`, and returns `val`; if `default_factory == $none`, raises `ERR_COL_003` (`KeyError`).
- **Methods**: `copy() -> defaultdict[K, V]`.

## 2.4 `ChainMap[K, V]`
Multi-scope layered mapping view without copying underlying dictionaries:
- **Fields**: `maps: List[MutableMapping[K, V]]`.
- **Properties & Methods**: `new_child(m: Optional[MutableMapping[K, V]] = $none, **kwargs) -> ChainMap[K, V]`, `parents -> ChainMap[K, V]`. Reads search `maps[0] -> maps[1] -> ...` in priority order; writes/deletes affect **only `maps[0]`**.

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
Generates an immutable `$cls` backed by a packed tuple record with positional/keyword constructors, `make(iterable)`, `asdict()`, `replace(**kwargs)`, `fields`, and `field_defaults` (raises `ERR_COL_010` on invalid/duplicate names when `rename=false`).

## 2.6 `BoundedDeque[T]` (Bounded Double-Ended Ring Buffer)
Backed by `$std::collections::deque::Deque[T]` in `$vmem.$tier2_dram` with optional `maxlen: Optional[int64]`:
- **O(1) Ends**: `append(x)`, `appendleft(x)`, `pop()`, `popleft()`. When `len == maxlen`, appending at one end atomically evicts the opposite end.
- **Bulk & Index Ops**: `extend(iterable)`, `extendleft(iterable)`, `rotate(n: int64 = 1)`, `clear()`, `copy()`, `count(x)`, `index(x, start=0, stop=$none)`, `insert(i, x)` (raises `ERR_COL_006` if `len == maxlen`), `remove(value)`, `reverse()`, `maxlen` read-only property.

## 2.7 `UserDict[K, V]`, `UserList[T]`, `UserString`
Subclass-friendly wrapper classes exposing `.data` (`Dict[K, V]`, `List[T]`, `string`) so user subclasses can override `get_item`, `set_item`, `append`, etc. cleanly.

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

## 3.1 `$GeneratorFSM` & `$CoroutineFSM` (`$stmac`)
```vetra
$struct: $state_created { $var: frame_ptr: $tny-ptr; }
$struct: $state_running { $var: worker_id: uint32; }
$struct: $state_suspended { $var: resume_pc: uint64; }
$struct: $state_closed { $var: exit_reason: uint32; }

$stmac: $GeneratorFSM {
    $states: [$state_created, $state_running, $state_suspended, $state_closed];
    $initial: $state_created;
    $transitions: [
        $state_created -> $state_running,
        $state_running -> $state_suspended,
        $state_suspended -> $state_running,
        $state_running -> $state_closed,
        $state_created -> $state_closed,
        $state_suspended -> $state_closed
    ];
}

$stmac: $CoroutineFSM {
    $states: [$state_created, $state_running, $state_suspended, $state_closed];
    $initial: $state_created;
    $transitions: [
        $state_created -> $state_running,
        $state_running -> $state_suspended,
        $state_suspended -> $state_running,
        $state_running -> $state_closed,
        $state_created -> $state_closed,
        $state_suspended -> $state_closed
    ];
}
```

---

# 4. ERROR CODES (`ERR_COL_001`–`ERR_COL_018`)

| Error Code | Condition |
| :--- | :--- |
| `ERR_COL_001` | `StopIteration` raised when `Iterator.next()` is exhausted |
| `ERR_COL_002` | `StopAsyncIteration` raised when `AsyncIterator.anext()` is exhausted |
| `ERR_COL_003` | `KeyError`: missing key in `OrderedDict`, `defaultdict` (with `default_factory == $none`), `ChainMap.del_item`, or empty `popitem()` |
| `ERR_COL_004` | `ValueError`: `index()` / `remove()` item not found in `BoundedDeque` / `Sequence` / `MutableSet` |
| `ERR_COL_005` | `TypeError`: unhashable key inserted into `Counter`, `OrderedDict`, `defaultdict`, or `Set` |
| `ERR_COL_006` | `IndexError`: `pop()` / `popleft()` on empty `BoundedDeque`, or `insert()` into full bounded `BoundedDeque` |
| `ERR_COL_007` | `ValueError`: `BoundedDeque` initialized with negative `maxlen` |
| `ERR_COL_008` | `RuntimeError`: `BoundedDeque` / `OrderedDict` mutated during active iteration |
| `ERR_COL_009` | `NotImplementedError`: `Counter.fromkeys()` called |
| `ERR_COL_010` | `ValueError`: invalid or duplicate `namedtuple` field name with `rename=false` |
| `ERR_COL_012` | `TypeError`: mutation attempted on read-only `Sequence` / `Mapping` / `Set` |
| `ERR_COL_014` | `ValueError`: `Generator.send(non_none)` on just-started generator (`$state_created`) |
| `ERR_COL_016` | `ValueError`: `Generator` / `Coroutine` already executing (`$state_running`) |
| `ERR_COL_018` | `RuntimeError`: coroutine awaited after reaching `$state_closed` |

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
    # FSMs
    $GeneratorFSM, $CoroutineFSM, $state_created, $state_running, $state_suspended, $state_closed
}
```

---

# 6. EXTENDED API REFERENCE: SIGNATURES, COMPLEXITY, SAFETY & PARITY

## 1. High-Level Container Signature & Complexity Matrix

| Type / Method | Signature | Returns | Errors | Complexity |
| :--- | :--- | :--- | :--- | :-: |
| `Counter.new` | `Counter[K].new()` / `.from_iter(Iterable[K])` / `.from_map(Mapping[K, int64])` | `Counter[K]` | `ERR_COL_005` | O(n) |
| `Counter.elements` | `elements(&self) -> Iterator[K]` | `Iterator[K]` | – | O(1) per step; O(total) full |
| `Counter.most_common` | `most_common(&self, n: Option[int64] = None) -> $list[Tuple[K, int64]]` | `$list[Tuple[K, int64]]` | – | O(N log n) / O(N log N) if `None` |
| `Counter.update` / `subtract` | `update(&mut self, src)` / `subtract(&mut self, src)` | `void` | `ERR_COL_005` | O(m) |
| `Counter.total` | `total(&self) -> int64` | `int64` | – | O(N) |
| `OrderedDict.move_to_end` | `move_to_end(&mut self, key: K, last: bool = true) -> Result[void, CollectionError]` | `Result[void, CollectionError]` | `ERR_COL_003` | O(1) |
| `OrderedDict.popitem` | `popitem(&mut self, last: bool = true) -> Result[Tuple[K, V], CollectionError]` | `Result[Tuple[K, V], CollectionError]` | `ERR_COL_003` | O(1) |
| `OrderedDict.reversed` | `reversed(&self) -> Iterator[K]` | `Iterator[K]` | `ERR_COL_008` | O(1) per step |
| `defaultdict.get_or_insert` | `get_item(&mut self, key: K) -> Result[&mut V, CollectionError]` | `Result[&mut V, CollectionError]` | `ERR_COL_003`, `ERR_COL_005` | O(1) avg |
| `ChainMap.new_child` | `new_child(&self, m: Option[MutableMapping[K, V]] = None) -> ChainMap[K, V]` | `ChainMap[K, V]` | – | O(L) (L = number of maps) |
| `ChainMap.parents` | `parents(&self) -> ChainMap[K, V]` | `ChainMap[K, V]` | – | O(L) |
| `BoundedDeque.append` / `appendleft` | `append(&mut self, x: T)` / `appendleft(&mut self, x: T)` | `void` | – | O(1) |
| `BoundedDeque.pop` / `popleft` | `pop(&mut self) -> Result[T, CollectionError]` / `popleft(...)` | `Result[T, CollectionError]` | `ERR_COL_006` | O(1) |
| `BoundedDeque.rotate` | `rotate(&mut self, n: int64 = 1) -> void` | `void` | – | O(min(\|n\|, len)) |
| `BoundedDeque.insert` | `insert(&mut self, i: int64, x: T) -> Result[void, CollectionError]` | `Result[void, CollectionError]` | `ERR_COL_006` | O(n) |
| `ABC.register` | `Trait.register[ImplT]() -> void` | `void` | `ERR_COL_011` | O(1) compile/init |

## 2. Edge Cases & Behavioral Invariants

- **`Counter` arithmetic vs. `subtract`**: binary `+`, `-`, `&`, `|` drop entries whose resulting count is `<= 0`; unary `+c` drops non-positive counts; unary `-c` keeps negated negative counts as positive. `subtract()` and `update()` mutate in-place and preserve zero and negative counts.
- **`OrderedDict` equality**: `od1 == od2` compares `(key, value)` pairs in exact insertion order (`O(N)`); comparing an `OrderedDict` against an unordered `Dict` ignores order.
- **`ChainMap` empty-map guard**: if `ChainMap.maps` is empty, `get_item` raises `ERR_COL_003`, while `set_item` / `del_item` raise `ERR_COL_013` (`EMPTY_CHAINMAP_WRITE`).
- **`BoundedDeque(maxlen=0)`**: valid configuration; every `append` / `appendleft` immediately discards the pushed element so `len() == 0` always. Negative `maxlen` fails with `ERR_COL_007`.
- **`namedtuple` field sanitization**: when `rename=true`, invalid identifiers, Vetra keywords, duplicate names, or leading-underscore names are deterministically renamed to `field_<index>` (`_0`, `_1`, … in Python becomes `f_0`, `f_1` in Vetra to obey Tier-1 identifier rules).
- **Virtual ABC registration (`register`)**: registering a `$cls` with an ABC `$trait` records structural conformance in the static `$dyn` vtable registry; failing to implement a required abstract method triggers `ERR_COL_011` (`ABC_ABSTRACT_MISSING`) at compile time (or `ERR_COL_015` on dynamic dispatch).
- **Iterator invalidation**: `OrderedDict`, `BoundedDeque`, and `ChainMap` maintain a 64-bit structural `mod_epoch` counter; mutating the underlying container during active iteration raises `ERR_COL_008` on the next `next()` step.

## 3. Additional Error Codes (`ERR_COL_011`, `ERR_COL_013`, `ERR_COL_015`, `ERR_COL_017`)

| Error Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_COL_011` | `ABC_ABSTRACT_MISSING` | `$cls` registered to an ABC `$trait` lacks a required abstract method |
| `ERR_COL_013` | `EMPTY_CHAINMAP_WRITE` | Write or delete attempted on a `ChainMap` with `maps.len() == 0` |
| `ERR_COL_015` | `BUFFER_LOCKED` | `Buffer.release_buffer` called with invalid/double-released view or active export pin |
| `ERR_COL_017` | `DEQUE_SLICE_OUT_OF_RANGE` | `BoundedDeque.index(x, start, stop)` or `remove(val)` invalid bounds |

## 4. Thread-Safety & Memory Ownership

- **Single-writer / shared-reader**: `Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `BoundedDeque`, `UserDict`, `UserList`, and `UserString` are `Send` when their `K`/`V`/`T` elements are `Send`, and `Sync` for shared `&self` reads only. Concurrent mutation requires `$std::sync::Mutex` or `$std::sync::RwLock` (see [`std-sync-library.md`](std-sync-library.md)).
- **`$vmem` arena placement**: all backing nodes and ring buffers are allocated in `$vmem.$tier2_dram` via the thread-local slab allocator; `BoundedDeque` with `maxlen != None` pre-allocates a single contiguous circular buffer of `maxlen * sizeof(T)` bytes with zero heap reallocations after construction.
- **Ownership**: `namedtuple` records are immutable value types (`Copy` if all fields are `Copy`); `ChainMap` holds borrowed or reference-counted handles to underlying `MutableMapping` layers without cloning their entries.

## 5. Parity with Other Standard Libraries

| Feature | C | C++ (STL) | Python (`collections`) | Rust (`std::collections`) | Java (`java.util`) | Vetra (`$std::collections`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Multiset / Tally | – | `std::multiset` | `collections.Counter` | `HashMap<K, usize>` | Guava `Multiset` | `Counter[K]` |
| Insertion-ordered map | – | `boost::multi_index` | `collections.OrderedDict` | `indexmap::IndexMap` | `LinkedHashMap` | `OrderedDict[K, V]` |
| Default-on-miss map | – | `operator[]` default | `collections.defaultdict` | `entry().or_insert_with()` | `computeIfAbsent` | `defaultdict[K, V]` |
| Layered scope map | – | – | `collections.ChainMap` | – | – | `ChainMap[K, V]` |
| Bounded ring deque | – | `std::deque` (unbounded) | `collections.deque(maxlen=N)` | `VecDeque` (unbounded) | `ArrayDeque` | `BoundedDeque[T]` |
| Collection ABCs | – | C++20 Ranges concepts | `collections.abc` (26 ABCs) | `Iterator`, `IntoIterator` | `Collection`, `Map`, `Set` | `$std::collections::abc` |

## 6. Performance, Platform Notes & Test Guidance

- **Performance**: `OrderedDict` stores its SwissTable control bytes (`16B` SIMD group) alongside `prev`/`next` 32-bit arena indices in `$vmem.$tier2_dram`, avoiding pointer-chasing cache misses during `move_to_end` and iteration. `BoundedDeque` uses power-of-two masking when `maxlen` is a power of two.
- **Platform notes**: 64-bit platforms use 64-bit `int64` counts in `Counter`; on 32-bit embedded targets, `total()` checks for overflow and saturates or raises `ERR_COL_006` in `debug` profile.
- **Test guidance**: verify `OrderedDict` insertion-order equality vs `Dict` unordered equality; fuzz `BoundedDeque` with `maxlen = 0, 1, 7, 64` across interleaved `append`/`appendleft`/`pop`/`popleft`/`rotate`; test `ChainMap` write-isolation so mutations never leak into `parents`.

```vetra
at $env:$path::$default <- "std.collections" get { "ChainMap", "BoundedDeque" }
at $env:$path::$default <- "std.collections.abc" get { "Sequence" }

$cls: $name <- "RingWindow" impl Sequence[f64] {
    $var: BoundedDeque[f64] buf;
    $mtd: $init(int64 cap) { $cslf.buf <- BoundedDeque[f64].new(maxlen: cap); }
    $mtd: "push"(f64 v) -> void { $cslf.buf.append(v); }
    $mtd: "get_item"(int64 idx) -> f64 { $ret $cslf.buf.get_item(idx); }
    $mtd: "len"() -> int64 { $ret $cslf.buf.len(); }
}

$fn: "test_chain_and_window"() -> void {
    $var: $dict[string, string] defaults <- {"host": "localhost", "port": "8080"};
    $var: $dict[string, string] cli_overrides <- {"port": "9090"};
    $var: ChainMap[string, string] cfg <- ChainMap.new([cli_overrides, defaults]);
    $assert(cfg.get_item("port") == "9090");
    $assert(cfg.get_item("host") == "localhost");
}
```

