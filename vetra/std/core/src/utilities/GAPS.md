# Utilities module: status of every section of std-utilities-library.md

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-utilities-library#table-of-contents, #1, #8.3 | contents, architecture, thread safety | informative | |
| std-utilities-library#2, #2.1 | utility, Pair, swap family, integer sequences | subset | Pair, swap, exchange, replace, take, cmp_* and in_range (cross sign, mathematical), index sequence as a filled slice; `move_val forward_val drop forget as_const identity to_underlying size_of` are compiler or ownership features (rung 5); `ignore`, `Reverse[T]` blocked-by-rung 3a |
| std-utilities-library#2.2 | ordering, min, max, clamp | subset | Ordering enums and helpers, min, max, minmax, clamp (and the checked form), compare, lexicographic compare over bytes, total order of binary64 bit patterns; `min_by`, `then_with`, `partial_compare` over floats need closures or floats (3a, 2f) |
| std-utilities-library#2.3 | tuples | blocked-by-rung | variadic generics (3a); `Pair` covers the two element case |
| std-utilities-library#3 | vocabulary types (heading) | subset | |
| std-utilities-library#3.1 | Optional | subset | integer instances: some, none, get, value_or, take, replace, reset, comparisons; `map and_then` need closures |
| std-utilities-library#3.2 | Variant, Monostate | blocked-by-rung | payload enums, rung 2a |
| std-utilities-library#3.3 | Any | blocked-by-rung | RTTI and heap, rung 3a and `mem` |
| std-utilities-library#3.4 | Expected, Unexpected | subset | integer instances with a numeric error |
| std-utilities-library#3.5 | Either, ControlFlow, Cow | subset | Either and ControlFlow for integers; `Cow` blocked-by-rung 2a |
| std-utilities-library#4 | function objects, chrono, source location, type info (heading) | subset | |
| std-utilities-library#4.1 | functional | subset | Function over `int64 -> int64`, bind_front and bind_back of a binary function, invoke, all operator functors, hash_combine (shifts 6 and 2 of this document; the hash document uses 12 and 4: both exist, `util_hash_combine` and `hash_traits_combine`, a documented inconsistency of the specification); `MoveOnlyFunction`, `FunctionRef`, `ReferenceWrapper`, general `bind` with placeholders blocked-by-rung 3a |
| std-utilities-library#4.2 | chrono bridge | subset | durations with rational periods, exact casts (truncate, floor, ceil, round half even), sums, differences, comparison, civil date from and to days (checked against GNU date), weekday, leap years, time of day split; `TimePoint`/`Clock` bridges need the `time` module, `YearMonthWeekday`, `ZonedTime` not built |
| std-utilities-library#4.3 | source location | subset | the record and accessors, text form; the compile time capture needs a compiler feature |
| std-utilities-library#4.4 | type info | subset | name, size, align record with an FNV-1a id and ordering; `$typeid[T]` is a compiler feature |
| std-utilities-library#5 | variant and expected state machine | blocked-by-rung | `$stmac`, rung 7 |
| std-utilities-library#6 | `$export` | blocked-by-rung | rung 4a |
| std-utilities-library#7, #7.1 | worked example | blocked-by-rung | uses `Expected`, `Variant`, closures |
| std-utilities-library#8, #8.2 | errors | done | the five codes used by the built items; the others belong to blocked types |
| std-utilities-library#8.1 | signature roster | subset | cmp_* family and operator functors built; `bind`, `Placeholder` blocked-by-rung 3a |
| std-utilities-library#8.4 | tests | subset | `tests/stdlib/core/utilities`; `$test:` and `$bench:` items need rung 4 |

Doc example census: 19 blocks, 16 gated, 2 module, 1 decl-only.
