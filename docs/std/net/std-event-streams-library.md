# EVENT STREAMS LIBRARY ($std::net::event_streams)

- **NOTE**: One function module for the `text/event-stream` (server-sent events) wire format. Source libraries merged: browser `EventSource` (`onmessage`, `event`, `data`, `lastEventId`, `retry`, `readyState`), Python `sseclient`, `httpx-sse`, `sse-starlette`, Go and Rust SSE crates, Java `SseEmitter`, Node `eventsource`, and the streaming response parsers of HTTP clients. Pure `COMPUTE`; transport is `std-http-client-library.md`.
- **NOTE**: Snake_case, no brand names in identifiers.

## 1. Purpose and internals
Reference algorithm (WHATWG HTML section 9.2): split the stream into lines (LF, CR or CRLF); a blank line dispatches the event; a line starting with `:` is a comment; otherwise the part before the first `:` is the field and the rest, minus one leading space, the value. `data` appends the value and a LF to the data buffer (the last LF is removed at dispatch); `event` sets the type (default `message`); `id` sets the last event id; `retry` sets the reconnection time when all digits; other fields are ignored. An event with an empty data buffer and no type is not dispatched. The writer is the inverse: one `data:` line per LF.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `EventSource` message parsing, `sseclient.SSEClient.events()`, `httpx_sse.iter_sse`, `eventsource` | `sse_next(text, &pos, out, &event)` over a complete buffer |
| event fields `event.type`, `event.data`, `event.id`, `event.retry` | `SseEvent` ranges `type_off/len`, `data_off/len`, `id_off/len`, `retry` (`SSE_NO_RETRY` when absent) |
| server writers `sse-starlette.EventSourceResponse`, `SseEmitter.send`, Go `fmt.Fprintf(w, "data: %s\n\n")` | `sse_write(type, data, id, out, &len)` |
| `readyState`, `withCredentials`, `close()`, automatic reconnect with `Last-Event-ID` | stubs: connection state machine over the http client; the parser exposes id and retry |
| incremental feed of partial chunks | `sse_next` answers `ERR_SSE_NONE` and leaves `pos` unchanged: the caller appends more bytes and calls again |
## 3. Error band
`ERR_SSE_FULL` 1, `ERR_SSE_NONE` 2.
## 4. Design in Vetra code format
```vetra
$fn:"sse_next"(&[uint8] text, &uint64 pos, &[uint8] out, &SseEvent ev) -> int64;
$class: "EventSource" { $fn:"open"(str url) -> Result[EventSource, NetError]; $method: "next"() -> Result[SseEvent, NetError]; }   # later, over the http client
```
## 5. Edge cases and notes
A line `data` with no colon appends an empty line to data. A bad `retry` value is ignored. A UTF-8 BOM at the stream start is the caller's to strip. Event size is bounded by the caller's `out` buffer (untrusted servers cannot grow memory).
## 6. Test plan
`tests/stdlib/misc_modules/event_streams_basic`: the specification examples (multi-line data, comments, fields, CRLF and CR, blank lines, bad retry), incomplete input, full buffer, writer. Later: chunk boundary fuzzing (every split point of a stream gives the same events).
