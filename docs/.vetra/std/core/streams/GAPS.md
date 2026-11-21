# Streams module: status of std-streams-library.md

| Section | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| 1 | architecture | informative | |
| 2.1 | state bits, open modes, format flags | done | constants and `IosBase`; `OpenMode` values exist, file opening is not wired (see 3.1) |
| 2.2 | streambuf, istream, ostream | subset | `OStream`/`IStream` over the io `Writer`/`Reader` with a caller buffer; get, peek, unget, read, getline, ignore, put, write, flush; no `seekg/seekp/tellp` on files (tellg and tellp count bytes), no `sync_with_stdio`, no `cin/cout` singletons (use io console writers) |
| 3.1 | `IFStream`, `OFStream`, `FStream` | blocked | io `IoFile` exists; mapping `OpenMode` to open flags and seek on `OStream` is not built |
| 3.2 | string streams | subset | `StringStream`, `IStringStream` over caller storage (fixed capacity) |
| 3.3 | span streams | done | `OSpanStream` with all-or-nothing writes through `OSpanStream_write` |
| 4, 4.1 | manipulators and formatting rules | subset | integers (base, showbase, showpos, uppercase, width, fill, adjust, internal), bool, strings, chars, pointers. Not built: floating point (`fixed scientific hexfloat setprecision` only stores the value), `quoted`, `get_money`, `put_time` |
| 5.1 | `OSyncStream` | subset | staging and one-write `emit`; no cross-thread lock (needs the sync module) and no drop-time emit |
| 5.2 | print, println | subset | `strm_print`, `strm_println` of ready text; formatting with `strings_format` |
| 5.3 | stream iterators | blocked | iterators |
| 6 | state machine | informative | |
| 8 | examples | informative | line reading is `IStream_getline` |
| 9 | adaptors | subset | tee, limited, chain, copy; no splice path |
| 10.1 | stickiness and state rules | done | |
| 10.2 | `StreamError` | subset | all codes defined; `FILE_OPEN_FAILED`, `INVALID_SEEK_DIR`, `INVALID_FORMAT_STRING`, `ENCODING` (insert_char only) are partly or never produced |

## Tests the module will need later

Differential against a C++ iostream oracle (via a host program) for the integer formatting matrix (base x showbase x showpos x uppercase x width x fill x adjust, signed and unsigned, boundaries); extraction edge cases (overflow, sign on unsigned, hex prefix, EOF mid-number, white space only); getline with every buffer size from 1 to the line length; buffer sizes of 1 for `IStream`; short and failing writers and readers (BadBit paths); `OSpanStream` exact capacity; adaptors composed (limited over chain, tee into a span); a sync stream with interleaved producers once threads exist.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters stream_frame, stream_state | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `streams_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
