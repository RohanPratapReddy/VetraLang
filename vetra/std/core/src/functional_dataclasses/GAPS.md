# functional_dataclasses: status of std-functional-dataclasses-library.md

Rigorous tests still to write: every error code of the band produced by its real operation once the gates exist, edge cases of the models below.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 dataclasses | blocked | derive, attributes |
| 3 enum and flags | not-built | flag boundary arithmetic is writable (FLAG STRICT, CONFORM, EJECT, KEEP) and left for a later pass |
| 4 functools | subset (`functools`, level 8) | `ft_reduce[T]`, `ft_partial_call`, `ft_compose_call`, LRU cache `ft_lru_*`; `singledispatch`, `cached_property` blocked (classes) |
| 5 itertools | subset | `ft_next_combination` index generator; lazy iterators blocked |
| 6 contextlib, abc, copy, weakref, inspect | blocked | closures, classes, reflection |
| 11 FunctoolsError | done | numbers and names |
