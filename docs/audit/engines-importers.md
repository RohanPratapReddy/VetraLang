# Files outside `vdk/engines` and `vdk/lookups` that import them

Made on 2026-12-03 by a path scan of tracked `.vtra` files (`$import`, `$module` and `$export` lines with relative paths). It replaces an earlier count of 128, which wrongly included files inside the two folders.
5 files import by path; none names them as a package.
Each must keep working through the rewrite of those folders for `mvc`, or be listed as broken with the reason.

| File | Targets | State after the first pass |
| :--- | :--- | :--- |
| `tests/vdk/engines/math/selftest.vtra` | `engines/math/core/vpi`, `engines/math/router/vpi` | compiles with `compl` after one `str` parameter became `ptr` (change not committed); runs to the end and reports only the expected failure of case 10. The case on the derivative catalog moved to `catalog_reciprocal.vtra` beside it, which stops at load: `vlib/_base/math/calculus/grad/bd.vtra` declares externals that nothing defines (`gs_abs_2` first) |
| `vetra/vdk/vre/vlib/_base/pipe/pipe.vtra` | `engines/pipe` | broken before and after: neither the engine nor this file compiles |
| `vetra/vdk/vre/vlib/_base/pipe/vpi.vtra` | `engines/pipe` | broken, same reason |
| `vetra/vdk/vre/vlib/_base/re/re.vtra` | `engines/re` | broken before and after: unknown `$stdlib` modules, then `$pl`, `$cls` and parse errors |
| `vetra/vdk/vre/vlib/_base/re/vpi.vtra` | `engines/re` | broken, same reason |

None of the four `_base` files was changed.

## `engines/re/linear`

A new engine beside the old surface, built by both `mvc` and `compl` (`tests/vdk/engines/re/mvc/linear_match.vtra`, not committed).
Byte patterns run as a thread machine with captures, in time proportional to program length times text length, with all storage in
three caller variables (`RxlProgram`, `RxlScratch`, `RxlMatch`). Nothing imports it yet and `engines/re/parser.vtra` is unchanged.

* Implemented: literals (a multi byte UTF-8 character is one atom), `.`, bracket classes and ranges, `\d \w \s` and complements, simple
  escapes, `^ $ \b \B`, capturing (at most 9) and `(?:...)` groups, `|`, `* + ? {m} {m,} {m,n}` greedy and lazy, case folding of ASCII,
  dot matching newline, anchored search.
* Refused with a status: back references, look ahead and behind, named groups, inline flags, possessive and atomic forms, POSIX classes,
  non ASCII class members, unknown escapes, more than 9 captures, bounds above 255, programs above 512 instructions, nesting above 64.
* Not there: Unicode classes and folding, multi line anchors, replacement, splitting, pattern sets, streaming, serialisation, the cost,
  frozen, learning and parallel layers of `docs/engines/regex-parser-engine.md`.
* Raw `ptr`: the pattern and the subject only, each read through one function (`rxl_peek`, `rxl_byte`) that checks the bounds. The caller
  states the length; a wrong length reads outside the buffer.
