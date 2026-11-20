# legacy_net_clients: status of the document sections

Rigorous tests still to write: ftplib parse corpus from CPython `test_ftplib`, scripted FTP server fixtures (needs sockets), telnet negotiation corpus with split reads, nntplib overview and capability corpus, RFC 2047 corpus.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 ftplib functions | subset | parse150, parse227, parse229, parse257, command line, sanitize, PORT, EPRT, reply reader; `ftp_copy`, `print_line` blocked |
| 2.2 FtpClient | blocked | login, transfers, TLS verbs, MLSD fact parsing only (`ftp_mlsd_*`) |
| 3 telnetlib | subset | all command and option constants, escape, unescape, negotiation scanner, default refusal; client and expect blocked |
| 4 nntplib | subset | ports, reply classification, group and overview parsing, capabilities, header decoding, dot unstuffing; client is a stub as the document states |
| 5 decisions | done | plaintext rule (`ERR_LEGACY_PLAINTEXT_DENIED`), peer address for PASV |
| 6 error band | done | provisional numbers E7910 .. E7922 (`ERR_LEGACY_SHORT_BUFFER` is an addition); registry row still to be added |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (reply, command) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
