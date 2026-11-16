# Testing module: status per section of std-testing-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1, 2 layering, module layout | informative | folder mirrors `testing::*` sub-namespaces |
| 3 items, naming, `@cases` | subset | explicit tables, `name[id]`, default `case_<index>`, empty table error, duplicate id error; no `$comptime $for` generation |
| 4.1 failure introspection | subset | caller supplies expression text; no power-assert operand tree |
| 4.2 rich diffs | subset | line diff (LCS, 64 lines a side), bytes first difference; no Myers, word level, map, set, tree diffs |
| 4.3 matchers | subset | contains, starts_with, ends_with, in_range, close (fixed point tolerance); no trait based matchers |
| 4.4 failure behaviour | subset | no unwinding: assertions return false; body returns early |
| 5 fixtures | subset | scopes, dependencies, scope rule F2, cycle F3, setup failure F4, teardown F5; no factories, no guards, no `$defer` |
| 6.1, 6.2 markers, tags | subset | skip, xfail (strict), ignore, tags by declared name (64 max); capability and resource markers blocked |
| 6.3 outcomes | subset | Passed, Failed, Error, Skipped, Ignored, XFailed, XPassed, Panicked produced; TimedOut and Flaky declared only |
| 6.4 selection language | done | tag, path, name, kind, outcome predicates, syntax error offset; `changed(since:)` is a syntax error |
| 7.2, 7.3 scheduling, determinism | subset | declaration order, flat or module aware shuffle, shard, per item seed (D1 D2 D6), report order; one worker, no timeouts, repeat or matrix |
| 8 property testing | subset (`property`, level 8) | `testing_prop_check[T]` with generator, property and shrink closures, shrunk counterexample; no stateful or collection strategies |
| 9 mocking | subset | `TestMock` call recorder over a stub closure; trait based mocks not built |
| 10 snapshot and golden | subset | in memory compare with trailing whitespace normalisation, accept mode, path form; file IO and inline rewrite not built |
| 11 doubles for time, fs, network | blocked | the time module offers a scripted backend already |
| 12 to 16 bench, coverage, mutation, fuzz | blocked | engine services |
| 17 reports | subset | TAP, JUnit XML, JSON Lines, summary, exit class 0 or 4; SARIF and console colour not built |
| 18 doctests | blocked | needs the doc extractor |
| 21 errors | done | band declared, reachable codes used |

Tests still needed (final pass): selection grammar table with hostile input, glob matcher property, diff reconstruction property (applying the diff yields the right text), shuffle permutation and determinism property, fixture scope and teardown order matrix, JUnit and TAP escaping, report byte goldens, snapshot normalisation table.
