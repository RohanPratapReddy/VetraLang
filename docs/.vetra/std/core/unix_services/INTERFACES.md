# unix_services: interfaces

Facade `../unix_services.vtra`; import `$import: $sc::unix_services;` (`--root sc=<vetra>/std/core`). Statuses are `int64`: 0 success, negative = minus an `ERR_UNIX_*` value. Constants hold Linux x86_64 values.

| Part | Exports |
| :--- | :--- |
| `account` | `Passwd`, `Group` (byte ranges into the parsed line), `unix_passwd_parse`, `unix_group_parse`, `unix_group_member_count`, `unix_passwd_index`, `unix_name_valid`, `unix_id_valid`; stubs `unix_getpw*`, `unix_getgr*`, `unix_getsp*`, `unix_nis_*` |
| `resource` | `RLIM_INFINITY`, `RLIMIT_*`, `RUSAGE_*`, `Rlimit`, `Rusage`, `resource_supported`, `resource_limit_valid`, `resource_setrlimit_check`, `resource_getpagesize`; stubs `resource_getrlimit/setrlimit/prlimit/getrusage` |
| `termios` | every termios, tty and ioctl constant, `TermiosAttrs`, `WinSize`, `termios_cc_get/set`, `termios_attrs_init`, `tty_cfmakeraw`, `tty_cfmakecbreak`; device stubs `termios_tc*`, `tty_setraw`, `tty_setcbreak` |
| `pty` | `STDIN_FILENO`, `STDOUT_FILENO`, `STDERR_FILENO`, `CHILD`; stubs `pty_openpty/fork/spawn` |
| `syslog` | `LOG_*`, `syslog_log_mask`, `syslog_log_upto`, `syslog_setlogmask`, `syslog_openlog/closelog`, `syslog_check` (1 = filtered by mask), stub `syslog_send` |
| `errors` | `ERR_UNIX_*` local values (band pending) |

## Container adapters (part `container`)

Names `unix_services_container_<record>_encode` and `unix_services_container_<record>_decode` for passwd, group, rlimit, window_size; helpers `unix_services_container_schema_put` and `unix_services_container_schema_check`. Encode takes the profile `&ValueLimits`, the fields, a scratch body buffer, the destination, the start bit and `&end`; decode takes the profile, the buffer, the start bit, one out per field (byte and text fields give a slice and `<field>_len`) and `&end`. Statuses are `ERR_VALUE_CONTAINER_*`. Imports are the submodules `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<std/core>`; the tests also need `--root cr=<std/crypto>`).
