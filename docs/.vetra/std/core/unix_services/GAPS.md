# unix_services: gaps

| Item | Status |
| :--- | :--- |
| pwd/grp line parsing, id/name checks | done |
| pwd/grp resolver lookups | done over the files source (/etc/passwd, /etc/group): getpwuid getpwnam getgrgid getgrnam getpwall getgrall + iterators; NSS modules beyond files not reachable (needs dynamic loading and sockets to nscd/sssd), records are byte ranges into caller buffers (no `$list`) |
| resource constants, limit validation | done |
| getrlimit/setrlimit/prlimit/getrusage | done: real Linux calls, errno band status 0 - (13000 + errno), other targets ERR_UNIX_UNSUPPORTED_PLATFORM |
| termios constants, cfmakeraw/cfmakecbreak | done (Linux values only; other targets need a table per target) |
| tcgetattr and the tc* calls, setraw, setcbreak, pty | done: ioctl (TCGETS/TCSETS family, TIOCGWINSZ), /dev/ptmx openpty, fork, spawn (poll copy loop, raw mode of a tty stdin); window size change forwarding (SIGWINCH) not built: user signal handlers need a restorer stub (os_services GAPS) |
| syslog masks and option state | done; delivery done: RFC 3164 datagram to /dev/log (or syslog_set_sink), UTC stamp, LOG_PID, LOG_PERROR, LOG_CONS; local time zone stamp needs the zoneinfo module |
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
