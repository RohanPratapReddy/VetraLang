# Files outside `vdk/tools/vetrac/engines` and `vdk/tools/vetrac/lookups` that import them

Made on 2026-12-03 by a path scan of tracked `.vtra` files (`$import`, `$module` and `$export` lines with relative paths). It replaces an earlier count of 128, which wrongly included files inside the two folders.
5 files import by path; none names them as a package.
Each must keep working through the rewrite of those folders for `mvc`, or be listed as broken with the reason.

| File | Targets | State on 2026-12-04 |
| :--- | :--- | :--- |
| `tests/vdk/engines/math/selftest.vtra` | `engines/math/core/vpi`, `engines/math/router/vpi` | compiles with `compl` after one `str` parameter became `ptr` (change not committed); runs to the end and reports only the expected failure of case 10. The case on the derivative catalog moved to `catalog_reciprocal.vtra` beside it, which passes since the binding layers declare no externals (3fb7b17a8) |
| `vetra/vdk/vre/vlib/_base/pipe/pipe.vtra` | `engines/pipe/graph` | rewritten over the new engine; builds with `compl` |
| `vetra/vdk/vre/vlib/_base/pipe/vpi.vtra` | `./pipe` | builds with `compl` |
| `vetra/vdk/vre/vlib/_base/re/re.vtra` | `engines/re/linear` | rewritten over the linear engine; builds with `mvc` and `compl` |
| `vetra/vdk/vre/vlib/_base/re/vpi.vtra` | `./re`, `./regex` | builds with `compl` (`./regex` uses `$switch`, which `mvc` does not read) |

## `engines/re`

`engines/re/vpi` is `./linear`, built by both `mvc` and `compl` (`tests/vdk/engines/re/mvc/linear_match.vtra` and
`byte_operations.vtra`, not committed). Byte patterns run as a thread machine with captures, in time proportional to program length
times text length, with all storage in three caller variables (`RxlProgram`, `RxlScratch`, `RxlMatch`). `engines/re/parser.vtra`,
the earlier draft of the whole design, stays in the tree, builds with neither compiler and is imported by nothing.

* Implemented: literals (a multi byte UTF-8 character is one atom), `.`, bracket classes and ranges, `\d \w \s` and complements, simple
  escapes, `^ $ \b \B`, capturing (at most 9) and `(?:...)` groups, `|`, `* + ? {m} {m,} {m,n}` greedy and lazy, case folding of ASCII,
  dot matching newline, anchored search, full match. In `_base/re/re`: counting, splitting and replacing with a `$0`..`$9` template.
* Refused with a status: back references, look ahead and behind, named groups, inline flags, possessive and atomic forms, POSIX classes,
  non ASCII class members, unknown escapes, more than 9 captures, bounds above 255, programs above 512 instructions, nesting above 64.
* Not there: Unicode classes and folding, multi line anchors, pattern sets, streaming, serialisation, the cost, frozen, learning and
  parallel layers of `docs/engines/regex-parser-engine.md`.
* Raw `ptr`: the pattern, the subject and a template only, read through functions that check the bounds. The caller states the
  length; a wrong length reads outside the buffer.
* Gone from `_base/re/re` (none of it ever compiled): grep over files, the pattern cache, pattern sets, the Python names. `_base/re/regex`
  is unchanged.

## `engines/pipe`

`engines/pipe/vpi` is `./graph`, built by both compilers (`tests/vdk/engines/pipe/mvc/flow_graph.vtra`, not committed).
`engines/pipe/parser.vtra`, the earlier draft, stays in the tree and is imported by nothing.

* Implemented: `graph` / `flowchart` with `TD TB BT LR RL`, `%%` comments, ids of ASCII letters, digits and `_`, the forms
  `[] () ([]) [[]] [()] (()) ((())) {} {{}}` with plain or quoted labels, links `--> --- -.-> -.- ==> === ~~~` and their longer forms,
  `|labels|`, chains and `&` groups; a builder; entries, exits, reachability, cycles, topological order, ranks; the rules of a runnable
  chart (one entry, no cycle, decisions with labelled distinct arms); canonical Mermaid and DOT output. 256 nodes, 1024 edges, 16 KiB
  of text, 64 KiB of source.
* Refused with a status: every other dialect and statement (`subgraph`, `style`, `class`, `click`, `direction`, directives), the
  `-- text -->` label form, `--o --x <-->`, other shapes.
* Not there: the rest of `docs/engines/flowchart-parser-engine.md` (the PPL dialect, code nodes, lowering, execution, switching
  variants, layout, other render targets). `_base/pipe` offers compile (read and check), render and translate only.
