# builtins_ref: status of std-builtins-ref-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants | subset | `$debug`, `exit`, `copyright/credits/license` as functions; `$none`, `$ellipsis`, `NotImplemented` are language items |
| 3 functions | subset | integer forms of abs bin chr divmod hex oct ord pow all any sum min max sorted reversed zip_strict; compile eval exec stub (status 6); getattr family reported by `builtins_unsupported`; blocked-by-rung: aiter anext callable dir enumerate filter format hasattr hash help id input is_instance iter len map next open print repr round(float) zip (generics, traits, closures, async, floats) |
| 4 types | blocked-by-rung | classes and method sets belong to the collections and string modules |
| 5 exception checklist | done as data | table of Child>Parent lines, `builtins_is_subclass`; the classes themselves live in the exceptions module |
| 6 error band | subset | local statuses 1 to 7 until the registry assigns numbers |
| 8, 9 | subset | smoke test in `tests/stdlib/os_sys/builtins_ref`; needed later: chr/ord round trip over all code points, checklist count 71 and 70 assertions, divmod and pow edge matrix |
