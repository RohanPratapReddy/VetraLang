# mail_protocols: status of the document sections

Rigorous tests still to write: RFC 5322 address and date corpora (CPython `test_email`), QP and base64 round trips on random bytes, encoded word corpus, multipart nesting and preamble/epilogue, SMTP reply and dot stuffing corpus, IMAP literal and flags corpus, mbox and Maildir fixtures.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 constants, charsets, policies | subset | charset encodings for common names, policy constants, MIME kinds; the `add_charset` registry and `CODEC_MAP` blocked |
| 2.2 functions | subset | parse_addr, format_addr, get_addresses iteration, quote, unquote, parse_date, format_date, make_msgid, RFC 2231, base64mime, quoprimime, encoded words; `decode_header` with several words and charset conversion blocked; `localtime`, `mktime_tz` blocked |
| 2.3 classes | subset | message header parse, content type and parameters, multipart splitting, folding; generator, feed parser, content manager, header registry, MimeBuilder blocked |
| 3 smtplib | subset | quoteaddr, quotedata, replies, EHLO features, command lines with injection check, AUTH PLAIN and LOGIN, plaintext rule; CRAM-MD5 and the client blocked |
| 4 imaplib, poplib | subset | command state table, tags, Int2AP, flags, internal dates, status and literal lines, quoting; POP replies, STAT, LIST, dot unstuffing; APOP, CRAM-MD5 and clients blocked |
| 5 mailbox | subset | mbox From_ line, mangling, splitting; Maildir names and flags; MMDF delimiter; folders, locking, MH and Babyl blocked |
| 6 error band | done | provisional numbers E7870 .. E7893 (`ERR_MAIL_SHORT_BUFFER` is an addition); registry row still to be added |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (message, reply) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
