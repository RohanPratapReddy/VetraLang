# collections_abc: status of std-collections-abc-library.md

Rigorous tests still to write: differential tests of OrdTable against an awk model under random operations, saturation edges of Counter, Python parity vectors for Counter operators and ChainMap iteration order.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 Counter | subset | update, subtract, total, elements, most and least common (quadratic selection, stable), unary plus and minus, intersect, union, sub, subset, fromkeys error; operators and iterables are function forms |
| 2.2 OrderedDict | subset | put, put_first, remove, move_to_end, popitem, first/last ids, equality, merge; `reversed` is the id walk backwards |
| 2.3 defaultdict | subset | factory function pointer over uint64 |
| 2.4 ChainMap | subset | four layers, new_child, parents, flatten |
| 2.5 namedtuple, 2.7 User* | blocked | `$comptime` type factory, inheritance |
| 2.6 BoundedDeque | done | in `collections` |
| 3 ABC traits | subset | `$trait` Sized, Container, Mapping with impls for OrdTable, Counter, DefaultDict and bounded helpers (`abc_traits`, level 8); data tables, conformance, inference, registration; traits and `$dyn` dispatch blocked |
| 4 generator and coroutine machines | blocked | `$stmac`, async |
| `str` keys | not-built | OrdTable keys are words (collections has `StrMap`) |
| 13.4 errors | done | in `collections/errors` |
