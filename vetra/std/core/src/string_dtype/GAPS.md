# string_dtype: status

Rigorous tests still to write: every error code, UTF-16 and UTF-32 owned strings, growth limits, boundary traps, comparison with a reference.

| Item | Status | Notes |
| :--- | :--- | :--- |
| record, ownership, capacity growth, construction, transcoding | done | slab adoption instead of allocation |
| slicing, search, trimming, mutation, ASCII case, compare, hash, escape_unicode | done | utf8 operations |
| str16 and str32 operations other than char_count and transcoding | subset | stored as bytes; utf8 methods only |
| full case mapping, normalization, graphemes, collation, locale, intern, cstr FFI, escape_default and escape_debug | blocked | need Unicode tables and generics/closures patterns |
| libc string routines (strn*, memmem, strspn family) | done in clib and strings_format | sd_span and sd_cspan added |
