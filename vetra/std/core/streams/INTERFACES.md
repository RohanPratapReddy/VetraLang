# Streams module: interfaces and conventions

Facade `../streams.vtra`, parts in this folder, over the `io` module. Import `$import: $stdlib::streams;` (compile with `--root stdlib=<vetra>/std/core`, the root of the io module). Language level 1c.

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, StreamError]` | `int64`: 0 or a count, `0 - code` on failure (`ERR_STRM_*`, 14220 to 14229) | payload enums |
| `IosBase` classes, `ios_base::fmtflags` | record `IosBase { state flags width precision fill }`, `STRM_FMT_*`, `STRM_GOODBIT/BADBIT/EOFBIT/FAILBIT`, functions `ios_*` | classes |
| `OStream`, `IStream` over `BasicStreamBuf` | records `OStream { w ios written }`, `IStream { r buf ... }` over an io `Writer` / `Reader`; the input buffer is caller storage | allocator, traits |
| `ostream << x`, `istream >> x` | `OStream_insert_*`, `IStream_extract_*` (`>>` and `<<` do not exist) | operator overloading |
| manipulators (`hex`, `setw`, ...) | functions `OStream_hex`, `OStream_setw`, ... applied one call each | none |
| `StringStream`, `OSpanStream` | records over a caller slice (`StringStream_new`, `OSpanStream_new`); the record must not move after `_new` (it holds pointers to its own fields) | allocator |
| `TeeStream`, `LimitedStream`, `ChainStream` | records with a `_new` that fills an `OStream` writer or an `IStream` | generics |
| `copy_stream` | `strm_copy` (synchronous loop, no splice) | async rung |
| float insertion and extraction, `quoted`, `put_time` | not provided | float rung |

Parts: `state` (`ios_`, `STRM_`, `ERR_STRM_`), `ostream` (`OStream_`, `strm_print`), `istream` (`IStream_`, `Reader_of_istream`), `memory` (`OSpanStream_`, `IStringStream_`, `StringStream_`), `adapt` (`TeeStream_`, `LimitedStream_`, `ChainStream_`, `strm_copy`, `OSyncStream_`). Dependencies: `io` (Reader, Writer, Cursor, Take, Chain), `encoding/unicode` (fill scalar encoding).

Observable rules: `setw` resets after one field; all other manipulators are sticky. Hex and octal of a signed value print the 64 bit pattern. A failed extraction sets `FailBit` (and `EofBit` at the end of input) and leaves the value untouched; later reads fail until `clear`. `getline` consumes the delimiter and counts it in `gcount`. `peek` at the end sets `EofBit` and returns -1. There is no newline translation.

## Container adapters

Part `container` (`streams_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: stream_frame, stream_state. First two children: schema name (text) and version (uint 1).
