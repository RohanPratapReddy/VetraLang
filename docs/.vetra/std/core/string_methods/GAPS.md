# String methods module: status of std-string-methods-library.md

| Section | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| 1, 2 | layout, conventions | informative | `py_bounds` and the return shapes are the int64 forms of INTERFACES.md |
| 3.1 | predicates | subset | ASCII predicates and `isidentifier` are `ascii_*` (strings_format); `istitle` here; Unicode `isalpha/isnumeric/isdecimal` blocked (no property tables) |
| 3.2 | case methods | subset | ASCII only (`ascii_upper` ...); full Unicode mapping, `casefold`, `title` with Unicode blocked by tables |
| 3.3 | search | done | count, find, rfind, index, rindex, startswith, endswith (+ tuple forms) with Python bounds |
| 3.4 | split and join | done | split, rsplit, splitlines, partition (`sv_partition`), join (`sv_join`) |
| 3.5 | strip, pad, affix | done | `sm_strip` family with chars, `sv_pad_*`, `sv_zfill`, `sv_strip_prefix` |
| 3.6 | replace, translate | done | `sv_replace_*`, `sm_maketrans`, `sm_translate` (byte tables, delete set) |
| 3.7 | `format`, `format_map` | done elsewhere | `strings_format::braceformat` |
| 3.8, 3.9 | encode, operators, `%` | done elsewhere | `encoding`, `strings_format::printf`; `repr_float` blocked (float rung) |
| 4 | Unicode behaviour | blocked | generated tables (case, categories, widths, normalisation) |
| 5 | bytes and bytearray | subset | same functions as str; `hex` with separator and `fromhex` here; mutable `bytearray` operations need a growable buffer |
| 6 | `string` module | subset | `capwords`; constants are literals in the caller; `Template` not built |
| 7 | textwrap | subset | dedent, indent, wrap, fill without hyphen breaking, `expand_tabs`, `fix_sentence_endings`, `max_lines`, `shorten` |
| 8 | difflib | subset | matching blocks and ratio; no `get_close_matches`, `unified_diff`, junk and autojunk |
| 9 | unicodedata | blocked | tables |
| 10.1 | shlex | subset | `split` (POSIX, no comments) and `quote`; no streaming lexer, non-POSIX mode, `join` |
| 10.2 | glob dialects | subset | `fnmatch` with POSIX flags and Python mode; no `glob` translation to regex, no `**` |
| 11 | `<string.h>` | subset | `c_*` (clib) plus memchr/memrchr/strncasecmp/strlcpy/strlcat/strsep/strtok state here; `strcoll/strxfrm` locale blocked |
| 12 | Annex K | blocked | not built |
| 13 | `<ctype.h>` | done elsewhere | `c_is*` in clib |
| 14, 15 | wchar, uchar | blocked | wide characters, tables |
| 16, 17 | stdlib conversions, stdio strings | done elsewhere | clib `convert`, `stdio` |
| 18 | locale | blocked | |
| 19 | strings.h, libgen, fnmatch, iconv, regex.h, stdbit | subset | strncasecmp, basename, dirname, fnmatch here; `regex.h` over the regex module is not wired; iconv and stdbit blocked |
| 20 | state machines | subset | `StrTok`; the shell lexer state machine is the inline `sm_shlex_split` |
| 21 | freestanding subset | informative | every function here is freestanding |

## Tests the module will need later

Python differential for every Python method (edge tables for bounds, empty needles, maxsplit, rsplit order, splitlines boundaries, Unicode white space, strip with multi-byte chars, translate with delete, capwords); glibc differential for strlcpy semantics and fnmatch flags; shlex and textwrap against Python over generated inputs (including hyphens and wide characters once built); difflib blocks against SequenceMatcher on random strings; output buffer one byte short for every writer; invalid UTF-8 input for the scalar aware functions.
