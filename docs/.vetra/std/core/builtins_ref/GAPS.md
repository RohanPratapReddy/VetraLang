# builtins_ref: status of std-builtins-ref-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants | subset | `$debug`, `exit`, `copyright/credits/license` as functions; `$none`, `$ellipsis`, `NotImplemented` are language items |
| 3 functions | subset | integer forms of abs bin chr divmod hex oct ord pow all any sum min max sorted reversed zip_strict; compile eval exec are answered with `ERR_BUILTIN_DYNAMIC_CODE_UNSUPPORTED` (status 6) by design: they run source text, and a compiled Vetra program has no source interpreter (the compiler is a build time tool, see the reflection policy of docs/std/core/std-future-typing-annotations-library.md); the getattr family (getattr setattr delattr vars globals locals help) is excluded by the same policy and reported by `builtins_unsupported`; blocked-by-rung: aiter anext callable dir format hasattr hash help id input is_instance open print repr (reflection, io, async iterators) |
| 4 types | blocked-by-rung | classes and method sets belong to the collections and string modules |
| 5 exception checklist | done as data | table of Child>Parent lines, `builtins_is_subclass`; the classes themselves live in the exceptions module |
| 6 error band | subset | local statuses 1 to 7 until the registry assigns numbers |
| 8, 9 | subset | smoke test in `tests/stdlib/builtins_ref/builtins_ref`; needed later: chr/ord round trip over all code points, checklist count 71 and 70 assertions, divmod and pow edge matrix |
| 3 map, filter, zip, enumerate, iter, next, min\/max\/sum\/sorted with closures, abs, round, divmod, pow over float64 | done (`generic`, level 8) | `builtins_map`, `builtins_filter`, `builtins_zip`, `builtins_enumerate`, `builtins_iter`, `builtins_next`, `builtins_min_by`, `builtins_max_by`, `builtins_sum_by`, `builtins_sorted_by`, `builtins_abs_f`, `builtins_round_f`, `builtins_divmod_f`, `builtins_pow_f` |
