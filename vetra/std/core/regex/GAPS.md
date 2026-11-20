# Regex module: status of std-regex-library.md

Words: `done`, `subset` (what is built is tested; the rest is named), `blocked` (needs a rung, a table or a daemon the module does not have).

| Section | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| 1 | architecture | informative | folder mirrors compile, match, api |
| 2 | pattern syntax | subset | built: literals, escapes, classes, POSIX classes, `\d\w\s\h\v`, `\p{}` for the covered tables, anchors, `\b` forms, `\G`, groups, named groups, inline flags, comments, `\Q..\E`, alternation, all greedy and lazy repetitions. Not built: class set operations (`&&`, `--`, `~~`) and nested classes, `\X`, `\R`, possessive (all `ERR_RE_UNSUPPORTED_FEATURE`); extended-mode inside classes |
| 3 | flags and options | subset | `IgnoreCase Multiline DotAll Extended AsciiOnly Unicode SwapGreed Literal LeftmostLongest Bytes` and the conflicts (`ERR_RE_CONFLICTING_FLAGS`). Not built: `InvertMatch LineNumbers CountOnly MemoryMapped CrLf NoCaptures` (use 2 slots) `PosixBasic PosixExtended PythonRe`, `Engine`, tuning options |
| 4 | match object | subset | caps slice and group names; no `expand` method (use `regex_sub`) |
| 5 | `Pattern` | subset | `is_match search find find_at match_prefix fullmatch findall(iter) count split sub sub_literal escape group_index`. Not built: `shortest_match`, `to_bytes`, `from_bytes`, `sub_func` (closures), `PatternSet` (5.2) |
| 5.3 | replacement templates | done | `$1 ${1} ${name} $name $$ \1 \g<name> \\` |
| 6 | streaming matcher | blocked | needs the streams module and a window API; the engine is restartable only by whole texts |
| 7, 9 | grep engine, mmap | blocked | needs fs and the `std::fs` readers |
| 10 | state machine model | informative | |
| 11 | SIMD prefix | blocked | no vector rung |
| 12 | engines, semantics, limits | subset | one engine (the Pike VM; no lazy DFA accelerator, no one-pass, no recurrent memory); limits: pattern 1 MiB, nesting (`nest_limit`), repeat (`max_repeat`), program and group storage |
| 15.1 | linear time guarantee | done | by construction |
| 15.2 | `RegexError` | done | all 20 codes defined; `ERR_RE_DFA_STATE_LIMIT_EXCEEDED`, `COST_BUDGET`, `STREAM_WINDOW`, `SET_TOO_LARGE`, `CANCELLED`, `GREP` are never produced yet |
| 17 | parallel API | blocked | threads |
| 18 | `pyre` module | blocked | the dialect flag is not built |
| 19 to 22 | adaptive limits, frozen lane, learning, CONV | blocked | engine lanes that do not exist here |

Unicode: `\w \d \s \p{L Lu Ll N Nd P S Z Zs Cc}` and scripts Latin, Greek, Cyrillic, Han, Hiragana, Katakana, Arabic, Hebrew use block level range tables (`tables.vtra`): exact for ASCII and Latin-1, approximate elsewhere. A generated Unicode property database is blocked until the encoding module has one.

## Tests the module will need later

Oracle differential against `grep -E` and Python `re` over generated pattern and text pairs (anchors, lazy, nesting, folding, UTF-8 text); program size and error offset cases for every error code; linear time check with scaling input sizes; leftmost-longest against POSIX `grep -o`; `find_at` context cases (`\b`, `^`, `\G`); iteration and split edge cases (empty matches, final empty piece); `sub` template malformed forms; `regex_work_words` boundary (work one word short); fuzz of pattern bytes (no trap); the Unicode tables against a property source once one exists.
