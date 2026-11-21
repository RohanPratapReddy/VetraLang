# unix_services: interfaces

Facade `../unix_services.vtra`; import `$import: $sc::unix_services;` (`--root sc=<vetra>/std/core`). Statuses are `int64`: 0 success, negative = minus an `ERR_UNIX_*` value. Constants hold Linux x86_64 values.

| Part | Exports |
| :--- | :--- |
| `account` | `Passwd`, `Group` (byte ranges into the parsed line), `unix_passwd_parse`, `unix_group_parse`, `unix_group_member_count`, `unix_passwd_index`, `unix_name_valid`, `unix_id_valid`; `unix_getpwuid/getpwnam/getgrgid/getgrnam/getpwall/getgrall`, `unix_passwd_next`, `unix_group_next` (files source); `unix_getsp*`, `unix_nis_*` answer ERR_UNIX_REMOVED_MODULE (removed upstream) |
| `resource` | `RLIM_INFINITY`, `RLIMIT_*`, `RUSAGE_*`, `Rlimit`, `Rusage`, `resource_supported`, `resource_limit_valid`, `resource_setrlimit_check`, `resource_getpagesize`; `resource_getrlimit`, `resource_setrlimit`, `resource_prlimit`, `resource_prlimit_set`, `resource_getrusage` |
| `termios` | every termios, tty and ioctl constant, `TermiosAttrs`, `WinSize`, `termios_cc_get/set`, `termios_attrs_init`, `tty_cfmakeraw`, `tty_cfmakecbreak`; device calls `termios_tc*`, `tty_setraw`, `tty_setcbreak` |
| `pty` | `STDIN_FILENO`, `STDOUT_FILENO`, `STDERR_FILENO`, `CHILD`; `pty_openpty`, `pty_fork`, `pty_spawn`, `pty_spawn_capture` |
| `syslog` | `LOG_*`, `syslog_log_mask`, `syslog_log_upto`, `syslog_setlogmask`, `syslog_openlog/closelog`, `syslog_check` (1 = filtered by mask), `syslog_send`, `syslog_set_ident`, `syslog_set_sink` |
| `errors` | `ERR_UNIX_*` local values (band pending) |

## Container adapters (part `container`)

Names `unix_services_container_<record>_encode` and `unix_services_container_<record>_decode` for passwd, group, rlimit, window_size; helpers `unix_services_container_schema_put` and `unix_services_container_schema_check`. Encode takes the profile `&ValueLimits`, the fields, a scratch body buffer, the destination, the start bit and `&end`; decode takes the profile, the buffer, the start bit, one out per field (byte and text fields give a slice and `<field>_len`) and `&end`. Statuses are `ERR_VALUE_CONTAINER_*`. Imports are the submodules `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<std/core>`; the tests also need `--root cr=<std/crypto>`).

## Host calls

Statuses of the real calls: 0 or a positive count, `0 - ERR_UNIX_*` for library kinds, `0 - (13000 + errno)` for a kernel error (helpers `unix_status_from_sys`, `unix_status_from_tty` (ENOTTY is ERR_UNIX_NOT_A_TTY), `unix_status_errno`). `ERR_UNIX_NOT_IMPLEMENTED` is removed: no function answers it.

| Document spelling | Spelling here |
| :--- | :--- |
| `getpwuid(uid)` returning `Passwd` | `unix_getpwuid(uid, &[uint8] line, &Passwd p)`: the matching line is copied into `line`, `p` holds byte ranges into it; same for getpwnam, getgrgid, getgrnam |
| `getpwall()` / `getgrall()` returning a list | `unix_getpwall(&[uint8] db, &uint64 used)` returns the entry count, `unix_passwd_next` / `unix_group_next` walk the copied database |
| `tcgetattr(fd)` returning `TermiosAttrs` | `termios_tcgetattr(fd, &TermiosAttrs)`; speeds are Bxxx codes |
| `pty::spawn(argv, readers)` | `pty_spawn(argv_lines)` (stdin to the pty, pty to stdout, returns the wait status) and `pty_spawn_capture(argv_lines, &cap, &len, &status)` |
| `syslog(priority, message)` | `syslog_send`; `syslog_set_ident`, `syslog_set_sink` added for the identifier and the socket path |
