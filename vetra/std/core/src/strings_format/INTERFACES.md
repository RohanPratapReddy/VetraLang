# Strings and format module: interfaces and conventions

Facade `../strings_format.vtra`, parts in this folder. Import `$import: $sc::strings_format;` (compile with `--root sc=<vetra>/std/core/src`).

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `StringView`, `&[u8]` views | `str` (the language slice of bytes) | none |
| `String` (24 byte SSO record, heap) | `Sbuf { buf, len }` over caller storage | allocator and classes |
| `Result[T, StrError]` | `int64`: 0 or a count, or the negated code (`0 - 13321` ...) | payload enums |
| `ToCharsResult`, `FromCharsResult` | records `{ written/consumed, ok, error_code }` | none |
| `to_chars_float[F]`, `from_chars_float[F]` | `fc_*` over bit patterns with a `width` of 64 or 32 | float rung |
| variadic `printf(fmt, *args)`, `format(fmt, *args)` | `fmt_printf`, `fmt_format` over `&[FmtArg]` | variadics |
| `Formatter[T]`, `$derive` | not provided | traits |

Parts: `status`, `view` (`sv_`), `ascii` (`ascii_`), `charconv` (`cc_`), `floatconv` and `floatparse` (`fc_`), `printf` (`fmt_printf`, `fmt_sink_*`), `braceformat` (`fmt_format`), `builder` (`sbuf_`). Dependencies: `encoding/unicode`. Parameters are never named `in` (keyword at this level); `uint8` locals cannot have their address taken, so out parameters are `uint64`.
