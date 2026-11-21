# Regex module: interfaces and conventions

Facade `../regex/base.vtra`, parts in this folder. Import `$import: $sc::regex;` (compile with `--root sc=<vetra>/std/core`). Every part also imports on its own (`$sc::regex::parse`). Language level 1c, no allocation: the caller owns every buffer.

## Spelling of the document surface

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, RegexError]` | `int64`: 0 or a count on success, `0 - code` on failure (`ERR_RE_*`, codes 14200 to 14219 as in the registry) | payload enums and generics |
| `Pattern` class | `RegexProg` record filled by `regex_compile`; storage from `regex_prog_init(&RegexProg, &[uint64] mem)` | classes |
| `Option[Match]`, `Match` | status 1 / 0 and a caps slice: slot `2g` start, `2g+1` end, `RE_NONE` when the group did not take part | `Option`, owned lists |
| `RegexFlags` | `RE_FLAG_*` bit constants | flag enums |
| `RegexOptions` | `nest_limit` and `max_repeat` fields of `RegexProg`, program size from the storage given | float and struct defaults |
| `$list` results (`findall`, `split`) | iterator records `RegexIter`, `RegexSplit` | collections |
| scratch of the engine | `work` slice of `regex_work_words(p, slots)` words | allocator |

## Names

`status`: `ERR_RE_*`, `RE_FLAG_*`, `RE_NONE`, `regex_error_name`. `tables`: `RE_TBL_*`, `re_table_text`, `re_prop_lookup`, `re_posix_lookup`, `re_is_word`, `re_other_case`. `parse`: `RegexProg`, `regex_prog_init`, `regex_compile`, `regex_group_count/index/name`, `regex_program_words`. `exec`: `regex_work_words`, `regex_run`, `RE_MODE_*`. `api`: `regex_is_match/find/search/match_prefix/fullmatch/count`, `RegexIter`, `regex_iter_*`, `RegexSplit`, `regex_split_*`, `regex_sub`, `regex_sub_literal`, `regex_escape`. Helpers keep the prefix `re_`.

## Behaviour that callers can observe

* Matching is a Pike VM over a Thompson NFA: time O(text x program x tracked slots), memory fixed by `work`; no pattern can make it superlinear (the doc's ReDoS class does not exist). Leftmost-first by default, `RE_FLAG_LEFTMOST_LONGEST` for POSIX.
* A counted repetition is expanded into copies; a program larger than the storage is `ERR_RE_SIZE_LIMIT_EXCEEDED` (the doc's counting states would not expand).
* Text must be valid UTF-8 (`ERR_RE_INVALID_UTF8_INPUT`) unless the pattern has `RE_FLAG_BYTES`. Case folding is simple folding of ASCII, Latin-1, Greek and Cyrillic letters.
* Empty matches follow the Rust rule (skip an empty match adjacent to the previous match; advance one scalar). `$` is a text anchor unless multiline.
* `regex_run` with a 2 slot caps slice skips capture bookkeeping.
