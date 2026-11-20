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
