# unix_services: gaps

| Item | Status |
| :--- | :--- |
| pwd/grp line parsing, id/name checks | done |
| pwd/grp resolver lookups | blocked: file and NSS access, `$list` |
| resource constants, limit validation | done |
| getrlimit/setrlimit/prlimit/getrusage | blocked: system calls |
| termios constants, cfmakeraw/cfmakecbreak | done (Linux values only; other targets need a table per target) |
| tcgetattr and the tc* calls, setraw, setcbreak, pty | blocked: ioctl and process plane |
| syslog masks and option state | done; message delivery blocked: socket |
| spwd, nis | stubs returning `ERR_UNIX_REMOVED_MODULE` |

Rigorous tests needed later: all constants against the headers, passwd/group edge lines, mask arithmetic, raw-mode matrix.

| constant tables (fcntl_constants:fcntl termios_constants:termios) | vars | built | data tables added by the constants pass |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (passwd, group, rlimit, window_size) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
