# Collections module: status of every section of the three documents

Status words: `done` (the available subset of the section is built and tested), `subset` (part built, the rest named), `blocked-by-rung` (needs a language feature the bootstrap compiler lacks), `not-built` (writable at the current rung, not built yet), `informative`. Rungs are those of the language ladder (`2a` payload enums and `$match`, `2f` floating point, `3a` generics and traits, `3b` Option/Result and `?`, `5` classes and ownership, `6` closures, `7` `$stmac`, `8` atomics, threads and `$async`). Level 2 (payload enums, `$match`, method calls) is available in the bootstrap compiler but the module stays at `$lang: 1;` so it compiles at every level; payload enums would turn the status-plus-out-parameter forms into `Option`/`Result` style enums (`Bound`, `Entry`, `StealResult`) as thin wrappers over the present functions.

Generic spellings (`Vector[T]`, `HashMap[K, V, H]`, `OrderedMap[K, V, Cmp, A]`, ...) are **blocked by rung 3a** (generics): until then every container exists as stamped concrete instances for `uint64 int64 uint32 uint8` elements and keys (`collections/stamp.list`) and `str` keys (`StrMap`); map values are 64 bit words.

## std-collections-library.md

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-collections-library#1 | architecture, sub-namespaces | informative | the parts of this folder mirror the sub-namespaces (vec, deque, map, set, heap, flat; concurrent is not built) |
| std-collections-library#2 | contiguous and inline containers (heading) | subset | see 2.1 to 2.3.1 |
| std-collections-library#2.1 | `SmallVec[T, N]` | done | `SmallVec_<s>` with N = 8 (`COL_SMALLVEC_INLINE`), spill to twice N, demotion by `shrink_to_fit`; a variable N needs generics |
| std-collections-library#2.2 | `Deque[T]` | done | `Deque_<s>`, power of two ring |
| std-collections-library#2.3 | `SmallVec` and `Deque` full method surface | subset | built: new, with_capacity, len, get/set, first/last, push/try_push, pop, insert, remove, swap_remove, truncate, clear, reserve, shrink_to_fit, as_slice, swap, rotate, make_contiguous, front/back slices (the doc's `as_slices`), find, resize. Not built: `from_slice`, `from_array`, `from_vec`, `from_iter`, `extend` with iterators (slices are accepted), `insert_many`, `drain`, `retain` and `dedup` on `SmallVec`, `into_vec`, `into_inner`, `eq/cmp/hash`, `split_off`, `append`, `range`, `iter_mut`, `binary_search`, `partition_point`, `swap_remove_front/back` |
| std-collections-library#2.3.1 | `ArrayVec`, `FlatMap`, `FlatSet`, `Slab`, `EnumMap` | subset | `ArrayVec_<s>` (capacity 32), `FlatMap_<s>`, `FlatSet_<s>` done (`from_sorted_unique` answers `ERR_COLL_NOT_SORTED`, the doc's signature comment; the document names `ERR_STDCOL_ORDER_VIOLATION` for the same case in 10.3 and `ERR_STL_INVALID_ARGUMENT` in the STL document: the three statements conflict, the signature comment is followed). `Slab` (generational handles) and `EnumMap` (needs `E::VARIANT_COUNT`) are not built (`Slab` is integer only and writable; deferred) |
| std-collections-library#3 | SwissTable `HashMap` | subset | `HashMap_<s>`: control bytes, 7 bit tags, load factor 0.875, triangular probing with a group width of one (the scalar fallback shape of the doc); SIMD group probing is not built (no vector types, rung 10) |
| std-collections-library#3.1 | `HashMap` full surface, `Entry` | subset | built: new, with_capacity, with_hasher, insert, get, get_mut, contains_key, remove, try_insert, reserve, try_reserve, shrink_to_fit, clear, iter (cursor), retain, eq, extend (`extend_from`), drain (`drain_next`), `entry_or_insert`, `and_modify`. Not built: `get_key_value`, `get_many_mut`, `remove_entry`, `reserve_async`, `or_insert_with*`, `or_default`, `keys/values` views, `from_iter`, the `Entry` enum itself (rung 2a), `Borrow` lookup |
| std-collections-library#3.2 | hashers, DoS resistance | subset | hasher function and seed are parameters; the per-table CSPRNG seed (`ERR_STDCOL_HASH_SEED`) needs `$std::random` (not built); `FoldHasher`, `Xxh3Hasher`, `IdentityHasher` are expressible through `with_hasher` (the hash module provides the functions); `OrderedFloat` needs floats |
| std-collections-library#4 | B-tree map | subset | `BTreeMap_<s>` over a B-tree of minimum degree 2 to 64 (default 11, the doc's `B = 11`) |
| std-collections-library#4.0 | `HashSet`, `BTreeSet` | subset | `HashSet_<s>` and `BTreeSet_<s>`; the set stores 64 bit slots (the doc's zero sized `$void` value needs generics) |
| std-collections-library#4.1 | `BTreeMap` full surface | subset | built: new, new_with_degree, insert, get, get_mut, contains_key, remove, first/last, pop_first/pop_last, next/prev/lower_bound/upper_bound (replace the cursors), range and try_range (copy into slices, both bounds with inclusive and exclusive forms), append, split_off, entry_or_insert, from_sorted (`ERR_COLL_NOT_SORTED`), validate. Not built: `Cursor`, `CursorMut`, `range_mut`, `retain`, `extend`, `with_fill`, `bulk_load_async`, `BTreeEntry` chain |
| std-collections-library#4.2 | set algebra | subset | `union`, `intersection`, `difference`, `symmetric_difference`, `is_subset`, `is_superset`, `is_disjoint` write into an initialised output set (eager, not lazy iterators); operators `\| & - ^` need traits |
| std-collections-library#5 | priority queues and concurrent containers (heading) | subset | see 5.1 to 5.5 |
| std-collections-library#5.1 | `BinaryHeap` | done | `Heap_<s>` |
| std-collections-library#5.2 | `RingBuffer` | subset | `RingBuffer_<s>`: Vyukov layout and algorithm with plain loads and stores (one thread); `new_spsc` accepted; the atomic operations are rung 8 |
| std-collections-library#5.3 | `BinaryHeap` full surface | subset | built: new_max, new_min, with_capacity, with_cmp, over, peek, len, push, pop, push_pop, replace_top, append, retain, clear, iter (`iter_get`), as_slice, from_slice (Floyd), into_sorted (the doc's `into_sorted_vec`). Not built: `peek_mut` guard (needs drop), `drain`, `into_iter_sorted`, `into_vec` (use `as_slice`) |
| std-collections-library#5.4 | concurrent containers | blocked-by-rung | `LockFreeQueue`, `ChaseLevWorkStealingDeque`, `ConcurrentHashMap`, `ConcurrentSkipListMap`, `CopyOnWriteList`, `BoundedQueue`, `LockFreeChannelRing`, `CachePaddedWorkerArray` need atomics, epoch reclamation and `$async` handles (rung 8); `RingBuffer` is the one member available |
| std-collections-library#5.5 | selection guide | informative | |
| std-collections-library#6 | `hash_map_rehash_fsm` | blocked-by-rung | `$stmac` is rung 7; the resize it models is built (`hm_resize`) and tested through the growth checks |
| std-collections-library#7 | concurrent stubs | blocked-by-rung | rung 8 |
| std-collections-library#8 | `$export` declarations | blocked-by-rung | export lists are rung 4a; every function of the module is visible to importers. The exported names are accounted here: `Vector` is `Vec_<s>`, `SmallVec` is `SmallVec_<s>`, `ArrayVec`, `Deque`, `HashMap`, `HashSet`, `BTreeMap`, `BTreeSet`, `FlatMap`, `FlatSet`, `RingBuffer` carry the suffix, `BinaryHeap` is `Heap_<s>`, `Slab`, `SlabKey`, `SlabEntry`, `EnumMap`, `Entry`, `Bound`, `StealResult`, `SwissTableControlByte`, `ConcurrentHashMap`, `ConcurrentSkipListMap`, `CopyOnWriteList`, `BoundedQueue`, `ChaseLevWorkStealingDeque`, `LockFreeChannelRing`, `CachePaddedWorkerArray`, `LockFreeQueue` and the six `$state_map_*` structs with `hash_map_rehash_fsm` are not built (see their sections) |
| std-collections-library#9 | practical examples | blocked-by-rung | use generic spellings, `at $env:`, format strings; their behaviour is covered by `tests/stdlib/collections/known_answers` |
| std-collections-library#10 | extended reference (heading) | subset | |
| std-collections-library#10.1 | `Vector`, `LockFreeQueue` | subset | `Vec_<s>` done (growable and over mode, sort, dedup, retain, binary_search additions); `LockFreeQueue` blocked (rung 8) |
| std-collections-library#10.2 | complexity matrix | informative | the model tests exercise the stated costs only functionally |
| std-collections-library#10.3 | error codes | done | `CollectionError` 13260..13267, `StdCollectionError` 13280..13287, numbers and names checked against the documents (`error_codes`); `ERR_STDCOL_CONCURRENT_MODIFICATION`, `_BAD_SHARD_COUNT`, `_STALE_KEY`, `_HASH_SEED`, `ERR_COLL_TIER_PIN`, `ERR_COLL_FROZEN`, `ERR_COLL_KEY_MISSING`, `ERR_COLL_CLOSED` are registered but no built function produces them (they belong to unbuilt types) |
| std-collections-library#10.4 | thread safety, ownership | informative | `$drop` of elements is not applicable to the integer element types |
| std-collections-library#10.5 | parity table | informative | |
| std-collections-library#10.6 | tests and benchmarks | subset | the differential tests against awk reference models run 700 to 1500 random operations per container and type including a hasher that sends every key into 4 chains (tombstone recycling); the 8 producer 8 consumer stress needs threads; benchmarks need `$bench` (rung 6) |

## std-collections-library.md

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-collections-library#1 | architecture, execution classes | informative | |
| std-collections-library#2.1 | `Counter` | not-built | needs an insertion ordered table (`most_common` ties keep first insertion order); writable on `HashCore` plus a key `Vec`; deferred |
| std-collections-library#2.2 | `OrderedDict` | not-built | an index table plus a linked arena; deferred (`DoublyList` and `HashMap` exist as the parts) |
| std-collections-library#2.3 | `defaultdict` | not-built | `entry_or_insert` is the building block; the factory is a function pointer |
| std-collections-library#2.4 | `ChainMap` | not-built | layers of maps; deferred |
| std-collections-library#2.5 | `namedtuple` | blocked-by-rung | `$comptime` type factory (rung 4b) |
| std-collections-library#2.6 | `BoundedDeque` | done | `BoundedDeque_<s>`: append, appendleft, pop, popleft, extend, extendleft, insert, rotate, remove, index, count, reverse, maxlen 0 and negative maxlen; `as_slices`/`make_contiguous` through the `Deque` functions; `copy` is not built |
| std-collections-library#2.7 | `UserDict`, `UserList`, `UserString` | blocked-by-rung | inheritance and overriding (rung 5) |
| std-collections-library#3 | the 26 abstract base traits | blocked-by-rung | traits and `$dyn` (rung 5a); the concrete containers of this module have the methods the ABCs name (`len`, `contains`, `get`, `iter_next`) under suffixed names |
| std-collections-library#4 | generator and coroutine state machines | blocked-by-rung | rung 7 and 8 |
| std-collections-library#5 | `$export` and usage example | blocked-by-rung | rung 4a |
| std-collections-library#6 | signature reference (heading) | subset | see 6.5 for `BoundedDeque`; the others are not built (2.1 to 2.4, 2.7) |
| std-collections-library#7 | worked examples | blocked-by-rung | generics, classes |
| std-collections-library#8 to #12 | mapping tables, rules, migration | informative | |
| std-collections-library#13 | extended reference (heading) | subset | |
| std-collections-library#13.2 | edge cases | subset | `BoundedDeque` edge cases built (maxlen 0, negative maxlen, full insert); the `Counter`, `ChainMap` rules wait for those types |
| std-collections-library#13.4 | `CollectionInterfaceError` | done | 13371..13376 numbers and names tested; the codes produced: `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER`, `_INVALID_ARGUMENT`, `_VALUE_NOT_FOUND` |
| std-collections-library#13.5 to #13.7 | thread safety, parity, performance | informative | |

## std-stl-containers-library.md

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-stl-containers-library#1 | architecture | informative | the doc says the STL `Vector` is the collections `Vector`: both are `Vec_<s>` here |
| std-stl-containers-library#2.1 | `Vector[T, Alloc]` | subset | `Vec_<s>`: new, with_capacity, reserve, try_reserve, shrink_to_fit, resize, push/pop (the doc's `push_back`, `pop_back`), get (`at`), front/back (`first`/`last`), insert, erase (`remove`), swap_remove, assign (via `clear` and `extend`), swap, clear, as_slice. Not built: allocator parameter beyond the `Allocator` value, `emplace_back`, `insert_n`, `insert_range`, `append_range`, `erase_range`, `begin/end` iterators, `as_bytes`, `place` |
| std-stl-containers-library#2.2 | `StaticArray` | subset | the native `Arr[T:N]` is the type; helper functions are not built |
| std-stl-containers-library#2.3 | `DoublyList`, `ForwardList` | done | nodes from an `Allocator`, O(1) insert, erase, splice (whole list, one node, range), merge, reverse, unique, sort (stable merge sort), remove, remove_if; `ForwardList` without size. The allocator check answers 14084 |
| std-stl-containers-library#2.4 | `ChunkedDeque` | not-built | the segmented block directory; `Deque_<s>` provides the same interface over one ring |
| std-stl-containers-library#3 | ordered containers | subset | `BTreeMap_<s>`, `BTreeSet_<s>` serve as `OrderedMap` and `OrderedSet` (find, contains, lower_bound, upper_bound, erase, first/last, pop_first/last, merge through append). Not built: the red-black tree with stable nodes and the C++ invalidation guarantees, `OrderedMultiMap`, `OrderedMultiSet`, `NodeHandle`/`extract`, `equal_range`, transparent lookup |
| std-stl-containers-library#4 | unordered containers | subset | `HashMap_<s>`, `HashSet_<s>` serve as `UnorderedMap` and `UnorderedSet`; `UnorderedMultiMap`, `UnorderedMultiSet`, `UnorderedNodeMap`, `rehash`, `load_factor` are not built |
| std-stl-containers-library#5 | flat containers | subset | `FlatMap_<s>`, `FlatSet_<s>` serve as `FlatOrderedMap` and `FlatOrderedSet`; `extract`, `replace`, multi constructors not built |
| std-stl-containers-library#6 | adaptors | done | `StackAdaptor_<s>`, `FifoQueue_<s>`, `PriorityQueue_<s>` (max heap, `new_min` for a min heap); the container type parameter is fixed (`Vec`, `Deque`, `Heap`); `peek_mut`, `append` not built |
| std-stl-containers-library#7.1 | `BitSet` | done | `Bitset` with a size chosen at run time (`N` of the doc), all of the section except the operators and `iter_ones` (use `find_first`/`find_next`) |
| std-stl-containers-library#7.2 | `Span` | subset | the native slice `&[T]` is the view; `first/last/subspan` helpers are not built |
| std-stl-containers-library#7.3 | `Mdspan` | not-built | rank 2 row major view would be a stamped struct; deferred |
| std-stl-containers-library#8 | allocators, comparators, hashers | blocked-by-rung | traits (rung 5a); the allocator model is the `std::mem` `Allocator` table, comparators are `less` function pointers (`Heap_<s>_with_cmp`), hashers are `hasher(key, seed)` function pointers |
| std-stl-containers-library#9 | iterator invalidation state machine | blocked-by-rung | rung 7. Names: `stl_iterator_invalidation_fsm`, the six `$state_stl_*` structs |
| std-stl-containers-library#10 | `$export` declarations | blocked-by-rung | rung 4a. Names accounted: `Vector` is `Vec_<s>`; `DoublyList`, `ForwardList`, `StackAdaptor`, `FifoQueue`, `PriorityQueue` carry the suffix; `BitSet` is `Bitset`; `FlatOrderedMap`, `FlatOrderedSet`, `OrderedMap`, `OrderedSet`, `UnorderedMap`, `UnorderedSet` map as in sections 3 to 5; `OrderedMultiMap`, `OrderedMultiSet`, `UnorderedMultiMap`, `UnorderedMultiSet`, `UnorderedNodeMap`, `NodeHandle`, `ListNode`, `ForwardNode`, `RbColor`, `ChunkedDeque`, `StaticArray`, `Span`, `Mdspan`, `dynamic_extent`, `Alloc`, `DefaultAllocator`, `ArenaAllocator`, `PoolAllocator` (the allocators live in `std::mem`), `Comparator` are not built (see their sections) |
| std-stl-containers-library#11 | complexity, invalidation, `StlError` | subset | `StlError` 14080..14086 numbers and names tested; produced by built functions: out of range (14080), bitset overflow (14082), allocator mismatch (14084), empty adaptor pop (14085), invalid argument (14086); 14081 and 14083 belong to unbuilt functions (`max_size`, `erase_range`) |
| std-stl-containers-library#12 | worked examples | blocked-by-rung | generics and classes; Dijkstra with the priority queue, the sieve with the bit set and the k-way merge are reproduced concretely in `known_answers` |
| std-stl-containers-library#13 | parity and migration | informative | |
| std-stl-containers-library#14 | tests and benchmarks | subset | the doc's own `$test` blocks (vector growth, bitset overflow, priority queue order) are reproduced as known answers; `$test` and `$bench` items are rung 6 |

Doc example census for these documents: `tests/stdlib/collections/doc_census.sh` (the same tool and classes as the other groups; almost every block uses classes, `Result[...]`, `Option[...]`, generics or `$stmac` and is therefore `gated`).

Beyond the documents: `Heap_<s>_is_heap`, `BTreeMap_<s>_validate`, `HashMap` `hm_tombstones`, `Vec_<s>_sort/dedup/binary_search/lower_bound` exist for the tests and as small conveniences; the sort is a heap sort (not stable); `DoublyList` and `ForwardList` sorts are stable.

State machine struct names of the documents (all blocked-by-rung 7, not built): $state_map_idle, $state_map_probing, $state_map_load_exceeded, $state_map_allocating_table, $state_map_migrating_keys, $state_map_complete, $state_stl_empty, $state_stl_populated, $state_stl_reallocating, $state_stl_it_invalidated, $state_stl_moved_from, $state_stl_span_borrowed.

Filled with the ladder (level 8): generic containers `GVec[T]` and `GRing[T]` over caller buffers with closure find, retain and sort_by are in `collections/generic.vtra`; the growable and hashed containers keep the stamped instances (allocation and traits on generic instances are not built).

## Ordered containers and abstract interfaces (parts `ordered`, `containers`, `abstract_table`, `abstract_traits`)

This section is the status list formerly kept for the separate ordered and abstract interface module, now parts of this module; it supersedes the `not-built` rows of std-collections-library for the same sections (2.1 to 2.4 and 3 of the former abstract collections document, now sections 12 to 15 of std-collections-library.md).

Rigorous tests still to write: differential tests of OrdTable against an awk model under random operations, saturation edges of Counter, Python parity vectors for Counter operators and ChainMap iteration order.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 Counter | subset | update, subtract, total, elements, most and least common (quadratic selection, stable), unary plus and minus, intersect, union, sub, subset, fromkeys error; operators and iterables are function forms |
| 2.2 OrderedDict | subset | put, put_first, remove, move_to_end, popitem, first/last ids, equality, merge; `reversed` is the id walk backwards |
| 2.3 defaultdict | subset | factory function pointer over uint64 |
| 2.4 ChainMap | subset | four layers, new_child, parents, flatten |
| 2.5 namedtuple, 2.7 User* | blocked | `$comptime` type factory, inheritance |
| 2.6 BoundedDeque | done | in `collections` |
| 3 abstract interface traits | subset | `$trait` Sized, Container, Mapping with impls for OrdTable, Counter, DefaultDict and bounded helpers (`abstract_traits`, level 8); data tables, conformance, inference, registration; traits and `$dyn` dispatch blocked |
| 4 generator and coroutine machines | blocked | `$stmac`, async |
| `str` keys | not-built | OrdTable keys are words (collections has `StrMap`) |
| 13.4 errors | done | in `collections/errors` |

