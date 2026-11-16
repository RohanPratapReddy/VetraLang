# String methods module: interfaces and conventions

Facade `../string_methods.vtra`, parts in this folder. Import `$import: $sc::string_methods;` (compile with `--root sc=<vetra>/std/core/src`). Language level 1c. The module adds only what `strings_format` (`sv_`, `ascii_`, `str_` status) and `clib` (`c_`) do not already provide; it imports them.

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `StringView`, `&[u8]` | `str` (the byte slice; one type) | none |
| `Option[u64]` (`find`) | `int64`, -1 when absent | `Option` |
| `Result[T, StrError]` | `int64`: 0 or a count, `0 - code`; codes of `strings_format/status` (13321 to 13332; `index` without a match is 13332) | payload enums |
| `py_bounds` | two `int64` arguments, `SM_OMIT` for an absent bound | default arguments |
| `split_iter` | record `PySplit` and `sm_split_next` | iterators |
| `&[StringView]` prefixes | `&[str]` | none |
| classes with hidden state (`strtok`) | `StrTok` record | classes |

Names carry the prefix `sm_`. `pystr`: bounds, count, find, rfind, index, rindex, startswith, endswith, istitle, strip family, `PySplit` (split, rsplit, splitlines), maketrans, translate, capwords. `pybytes`: `sm_bytes_hex`, `sm_bytes_fromhex`. `cstring`: `sm_memchr`, `sm_memrchr`, `sm_strncasecmp`, `sm_strlcpy`, `sm_strlcat`, `sm_strsep`, `StrTok`, `sm_basename`, `sm_dirname`. `glob`: `sm_fnmatch`, `SM_FNM_*`. `textwrap`: `sm_dedent`, `sm_indent`, `sm_wrap`. `shlex`: `sm_shlex_split`, `sm_shlex_quote`. `difflib`: `sm_diff_matches`, `sm_diff_ratio_permille`, `sm_diff_blocks`.

Rules callers can observe: offsets are bytes; `rsplit` yields pieces right to left (the remainder last); the white space of `split()` and `strip()` is the Python set (ASCII 9 to 13 and 28 to 31 plus the Unicode spaces); `istitle` and case mapping are ASCII; `sm_fnmatch` is scalar aware for `?` and brackets; difflib works on bytes with autojunk off.
