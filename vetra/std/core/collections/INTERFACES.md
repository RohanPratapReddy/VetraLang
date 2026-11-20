# Collections module: interfaces and conventions

Facade `../collections.vtra`, parts in this folder; generated parts are produced from `<name>.stamp` by `tests/tools/stamp.awk` with `stamp.list` (checked by `tests/tools/stamp_check.sh`). Import `$import: $stdlib::collections;` with `--root stdlib=<vetra>/std/core` (the same root as `mem`, `errors`, `sync`; the spelling `$std::` is rejected by the bootstrap compiler, see `tests/tools/compiler_requests.table`). Every part also imports on its own, for example `$import: $stdlib::collections::btree;`. Language level 1c (`$lang: 1;`). The module sits on `$stdlib::mem` (the `Allocator` function table) and `$stdlib::hash::murmur` and `::simple` (hashing).

Documents: `std-collections-library.md` (the hardware containers), `std-collections-library.md` sections 11 to 23 (ordered containers, abstract interfaces, `BoundedDeque` and the error enumeration), `std-stl-containers-library.md` (the STL names). The three share one set of concrete types, so the surfaces below are listed once.

## Spelling of the doc surface

| Doc spelling | Concrete spelling here | Removal condition |
| :--- | :--- | :--- |
| `Vector[T]`, `SmallVec[T, N]`, `HashMap[K, V]` ... generic classes | one struct and one function family per element or key type, suffix `_u64 _i64 _u32 _u8`: `Vec_i64`, `Vec_i64_push(&Vec_i64, int64)`, `HashMap_u32_insert` ... (the doc's `Vector` is `Vec_<s>`, `HashSet` is `HashSet_<s>`, `PriorityQueue` is `PriorityQueue_<s>`) | generics (rung G3a): the `.stamp` templates become the generic sources and the suffixed names stay as `$alias` lines |
| `str` keys | `HashMap_str_*`, `HashSet_str_*` over the type `StrMap` (key bytes are borrowed) | ownership and generics |
| map values `V` | one 64 bit word (`uint64` slot) for every map (`HashMap`, `BTreeMap`, `FlatMap`) | generics |
| `Result[T, E]` | return `int64`: 0 on success, the registered code (`E13260 ..`) on failure; the value through an out parameter | `Result` (rung G3b) |
| `Option[T]` | return `bool` (found) plus an out parameter | `Option` (rung G3b) |
| `insert(k, v) -> Option[V]` | return `int64`: 0 new key, 1 replaced (old value in the out parameter), above 1 an error code. `HashSet::insert` and `BTreeSet::insert`: 0 new, 1 present | `Option`/`Result` |
| out parameters of narrow types | a 64 bit slot (`&uint64`) holding the value zero or sign extended (the address of a narrow variable cannot be taken) | the address-of rung |
| `$class` with methods | `Type_method(&Type self, ...)` | classes (rung G5b) |
| `Fn(&K, &mut V) -> bool`, `$lambda` | `$fn(uint64, uint64) -> bool` over the widened elements (`retain`, `with_cmp`, `remove_if`, `and_modify` take `$fn(&uint64)`) | closures (rung G6) |
| iterators, `$iter[T]`, cursors | concrete cursors: `HashMap_<s>_iter_next(&m, &cursor, &k, &v)` (cursor starts at 0), `BTreeMap_<s>_next/prev/lower_bound`, `Vec_<s>_as_slice`, `Deque_<s>_front_slice/back_slice`, `DoublyList_<s>_begin/next/prev` (nodes are `&uint64`) | traits and generics (rung G5a) |
| `Bound[K]` | the flags `has_lo, lo_incl, has_hi, hi_incl` of `BTreeMap_<s>_range` | payload enums are available at level 2 (see GAPS.md) |
| `&[T]` slices | native `&[T]` | none |
| `$panic` on out of contract | the `try_*` status form is the only form (no trap): out of range answers `ERR_STDCOL_INDEX_OUT_OF_BOUNDS` (13280) or `ERR_STL_OUT_OF_RANGE` (14080) | none |
| `f32` load factor | fixed 7/8 (`hm_capacity_of`) | float rung |
| CSPRNG seed of the default hasher | a `seed` field, default 0, `HashMap_<s>_with_hasher(m, a, hasher, seed)`; the ERR_STDCOL_HASH_SEED code exists but is never produced | `$std::random` |

## CollStore (store.vtra): the storage under every container

`CollStore` is a block of `cap` elements of `elem_size` bytes in one of two modes. **Over mode** (`CollStore_over`, and the `_over` constructors of the containers) adopts a caller region (`Arr`, `$buf`, a block of any allocator), the capacity is fixed and growth answers `ERR_COLL_FULL` (13262); nothing is allocated or freed. **Growable mode** (`CollStore_new`, and the `_new` constructors) takes a `std::mem` `Allocator` by value, grows geometrically (first block 4 elements, then x2), copies, frees the old block, answers `ERR_COLL_ALLOC` (13260) when the allocator refuses (the container is left unchanged) and `ERR_COLL_CAPACITY_OVERFLOW` (13261) when the byte size overflows 64 bits. `_release` returns the block. Containers built from several stores (`HashMap`, `StrMap`) or from nodes (`BTreeMap`, `DoublyList`, `ForwardList`) use the allocator directly; `_over` exists for the array containers, `HashMap`/`HashSet` (one region split into control bytes and slots), `Bitset`, `RingBuffer`, `Heap` and the adaptors.

## Names of the exported functions (per suffix `<s>`)

`errors`: `CollectionError`, `StdCollectionError`, `CollectionInterfaceError`, `StlError`, `COL_E_*`, `STL_E_*`, `CollectionError_name` (the name of any registered code of the four enumerations).
`store`: `CollStore`, `CollStore_over/new/empty/reserve/reserve_exact/shrink/release/ptr/is_fixed`, helpers `col_move/zero/fill/mul/ceil_pow2/is_pow2`.
`vec`: `Vec_<s>`, `ArrayVec_<s>` (capacity 32), `SmallVec_<s>` (8 inline elements, spill to twice that).
`deque`: `Deque_<s>`, `BoundedDeque_<s>` (the ABC `BoundedDeque`, `maxlen` through `bounded` and `maxlen`).
`hashcore`, `hashmap`: `HashCore` (`hm_*`), `HashMap_<s>`, `HashSet_<s>`; `strmap`: `StrMap`, `HashMap_str_*`, `HashSet_str_*`.
`heap`: `Heap_<s>` (the doc's `BinaryHeap`), `ring`: `RingBuffer_<s>`, `adaptors`: `StackAdaptor_<s>`, `FifoQueue_<s>`, `PriorityQueue_<s>`.
`btreecore`, `btree`: `BTreeCore` (`bt_*`), `BTreeMap_<s>`, `BTreeSet_<s>` (the doc's `OrderedMap` and `OrderedSet` map here too, see GAPS.md); `flat`: `FlatMap_<s>`, `FlatSet_<s>` (also the doc's `FlatOrderedMap`, `FlatOrderedSet`).
`list`: `DoublyList_<s>`, `ForwardList_<s>`; `bitset`: `Bitset`.

## Behaviour notes worth knowing

* `HashMap`: control bytes (0x80 empty, 0xFE deleted, 7 bit tag), 16 byte slots, power of two buckets (8 at least), load factor 7/8, triangular probing, all probe loops bounded by the bucket count, `remove` always leaves a DELETED mark (a group of width one has no other EMPTY byte) and the next insert of the same probe path reuses it. Iteration is bucket order: deterministic for a fixed hasher and seed, never sorted. `with_capacity(n)` gives the smallest power of two bucket count >= 8 whose capacity (buckets - buckets / 8) holds n.
* `BTreeMap`: minimum degree `t` (2 .. 64; default 11 = the doc's 21 keys per node), insert splits full nodes on the way down, remove fills thin nodes on the way down, `validate` checks every invariant (order, fill, uniform leaf depth, entry count). `range` copies into caller slices; `lo > hi` or equal excluded bounds answer `ERR_STDCOL_INVALID_RANGE` (13283), `[k, k)` is a valid empty range.
* `Deque`, `RingBuffer`: power of two capacity; growth of a `Deque` re-linearises (head becomes 0). In over mode the capacity is the largest power of two that fits.
* `Heap`: 4-ary, children of `i` at `4i+1 .. 4i+4`, `new_max`/`new_min` fixed at construction, `with_cmp` takes a `less` over the elements widened to 64 bits, `into_sorted` leaves ascending order, `push_pop` and `replace_top` do one sift.
* `DoublyList` splice and merge refuse lists with different allocator states (`ERR_STL_ALLOCATOR_MISMATCH`, 14084); `sort` is a stable merge sort that relinks nodes and allocates nothing.
* The `Bitset` keeps the bits above its size at zero, `shift_left` moves bit `i` to `i + n` (the std::bitset `<<`).
* Everything is single threaded: plain loads and stores (see `sync/GAPS.md` for the atomic rung). The `RingBuffer` keeps the Vyukov cell layout so its bodies become atomic operations without a layout change.

`generic` (level 8): `GVec[T]` (`gvec_over/push/pop/get/insert/remove/find_by/retain/sort_by/for_each`), `GRing[T]` (`gring_over/push_back/push_front/pop_front/pop_back/get`); statuses 0, 1 empty or range, 2 full.

## Ordered containers and abstract interfaces

Facade `../collections.vtra`; import `$import: $sc::collections;` with `--root sc` and `--root stdlib` both set to `std/core`. Level 1. `OrdTable` (insertion ordered hash table: keys, values, links and an index in caller slices; index length a power of two of at least 2 * capacity) is the base of the OrderedDict operations, `DefaultDict`, `Counter` (counts are `int64` words, saturating) and `ChainMap` (up to four borrowed layers). Keys and values are 64 bit words. `abstract_table` holds the 26 abstract base traits as masks over 55 method names. Errors are the `COL_E_*` constants of `collections/errors` (CollectionInterfaceError 13371 .. 13376, CollectionError 13260 ..). BoundedDeque is in `collections`.
`abstract_traits` (level 8): traits Sized (`abstract_len`, `abstract_is_empty`), Container (`abstract_has`), Mapping (`abstract_lookup`); `abstract_count_present[T: Container]`, `abstract_sum_lookup[T: Mapping]`.

