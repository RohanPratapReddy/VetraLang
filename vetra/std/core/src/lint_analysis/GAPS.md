# Lint and analysis module: status of std-lint-and-analysis-library.md

Status words: done, subset, blocked-by-rung, not built. Rungs: payload enums and lists, traits and classes (3a, 5), the parser and type checker of the compiler (not a library yet), async (8).

| Section | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| 1 | scope, execution classes | informative | |
| 2.1 | files, spans, positions | subset | byte spans, 1 based line and column (scalar values); no LSP position encodings, no `SourceFile` hash |
| 2.2 | tolerant lexer | subset | totality (lossless with trivia), error codes, import path token; no restartable state, no virtual semicolons, no differential test against the compiler lexer |
| 2.3 to 2.7 | CST, queries, editing, incremental, semantic view | blocked-by-rung | need the syntax tree and resolver |
| 3.1 | rule model | subset | token scope rules only; registry values as constants |
| 3.2 to 3.4 | run structure, level resolution, suppression, baselines | subset | levels and a config; no attributes, no suppression, no baselines |
| 4 | catalog | subset | `naming` group: NAME-L01, L02, L03 (allow by default), L06, L07, L08 and the lexical E0816 to E0818; L04, L05, L09 to L13 not built; other groups not built |
| 5 | autofix | not built | |
| 6 | formatter | blocked-by-rung | needs the syntax tree; recorded |
| 7 | type-check sessions | blocked-by-rung | needs the compiler type checker as a library; recorded |
| 8 to 10 | architecture, dead code, dependencies | not built | project scope needs the import graph |
| 11 | configuration | not built | `LintConfig` is set from code |
| 12 | output formats | subset | short and JSON Lines; human, sarif, github, gitlab, junit not built |
| 13 to 20 | hooks, performance, exports, errors, parity, tests, corrections, pending | not built | |

Rigorous tests needed later: agreement of token kinds and spans with the bootstrap lexer over the whole source tree, totality over random byte strings, every lexical rule row of the specification (numbers, escapes, comments, operators longest match), full naming rule matrix from the naming document tables, declaration detection on every construct form, output escaping.
