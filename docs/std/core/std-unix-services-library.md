# UNIX SERVICES STANDARD LIBRARY SPECIFICATION ($std::unix)

- **NOTE**: Scope is the public variables/constants, functions and classes (with methods and attributes) of `pwd`, `grp`, `resource`, `termios`, `tty`, `pty`, `syslog`, plus decision entries for the removed `spwd` and `nis`. Behaviour reference, idiomatic Vetra result.
- **NOTE (execution classes)**: single non-blocking syscalls (`getrlimit`, `tcgetattr`, `setraw`, `openlog`, ...) are `COMPUTE`; database scans (`getpwall`, `getgrall` may read files/NSS/network) and anything that waits (`pty::spawn`, `tcdrain`) are `ASYNC` returning `$handle[Result[T, UnixError]]`. No `SYNC-GATE`.
- **NOTE (float gate)**: `getrusage` times and `resource` are integer microseconds; `f64` seconds forms are marked `[float gate]`.
- **NOTE (platform)**: the whole library is POSIX. On Windows every function returns `ERR_UNIX_UNSUPPORTED_PLATFORM` (the module-not-importable behaviour of the reference is mapped to a registered not-implemented error), except `syslog` which maps to the Windows event log through the daemon library.

## Table of contents

1. Purpose, dependencies, layout
2. `pwd` and `grp`
3. `resource`
4. `termios`
5. `tty`
6. `pty`
7. `syslog`
8. Error model
9. Decisions (incl. `spwd`, `nis`)
10. Examples
11. Test list

---

# 1. PURPOSE, DEPENDENCIES, LAYOUT

| Sub-namespace | Python | Backing library |
| :--- | :--- | :--- |
| `$std::unix::pwd` | `pwd` | `$std::process::info` credentials; NSS adapter |
| `$std::unix::grp` | `grp` | same |
| `$std::unix::resource` | `resource` | `$std::process::rlimit` (Section 5.3 of the process library) |
| `$std::unix::termios` | `termios` | `$std::io` terminal control (`TermMode`) |
| `$std::unix::tty` | `tty` | `termios` |
| `$std::unix::pty` | `pty` | `$std::process`, `$std::os` (`openpty`, `forkpty`) |
| `$std::unix::syslog` | `syslog` | [`std-daemon-library.md`](../systems/std-daemon-library.md) logging sink |

Dependencies: [`std-process-library.md`](../systems/std-process-library.md) Sections 5.3, 8; [`std-io-library.md`](std-io-library.md) Section 6.2; [`std-os-services-library.md`](std-os-services-library.md); [`std-daemon-library.md`](../systems/std-daemon-library.md).

---

# 2. `pwd` AND `grp`

```vetra
$struct: Passwd {                       # pwd.struct_passwd (index view 0..6 via `index(u32)`)
    str pw_name; str pw_passwd; u32 pw_uid; u32 pw_gid; str pw_gecos; str pw_dir; str pw_shell;
}
$struct: Group {                        # grp.struct_group
    str gr_name; str gr_passwd; u32 gr_gid; $list[str] gr_mem;
}
$fn:"getpwuid"(u32 uid) -> $handle[Result[Passwd, UnixError]];       # ERR_UNIX_KEY_NOT_FOUND (KeyError)
$fn:"getpwnam"(str name) -> $handle[Result[Passwd, UnixError]];
$fn:"getpwall"() -> $handle[Result[$list[Passwd], UnixError]];       # order unspecified; may include NSS sources
$fn:"getgrgid"(u32 gid) -> $handle[Result[Group, UnixError]];
$fn:"getgrnam"(str name) -> $handle[Result[Group, UnixError]];
$fn:"getgrall"() -> $handle[Result[$list[Group], UnixError]];
```

Rules: lookups go through the system resolver order (files, then NSS modules) of the target; names containing NUL are `ERR_UNIX_INVALID_ARGUMENT`; `pw_passwd` is `"x"` or `"*"` on shadow systems (never the hash). Integer overflow of ids (Python `OverflowError`) is `ERR_UNIX_OUT_OF_RANGE`.

---

# 3. `resource`

```vetra
$const: i64 RLIM_INFINITY;
$enum:  RlimitResource : i32 {          # RLIMIT_* values; aliases to process::RlimitResource
    RLIMIT_CPU, RLIMIT_FSIZE, RLIMIT_DATA, RLIMIT_STACK, RLIMIT_CORE, RLIMIT_NOFILE, RLIMIT_OFILE, RLIMIT_AS, RLIMIT_RSS, RLIMIT_NPROC,
    RLIMIT_MEMLOCK, RLIMIT_MSGQUEUE, RLIMIT_NICE, RLIMIT_RTPRIO, RLIMIT_RTTIME, RLIMIT_SIGPENDING, RLIMIT_SWAP, RLIMIT_SBSIZE, RLIMIT_NPTS, RLIMIT_KQUEUES
}                                       # members the OS lacks are absent from the enum; `supported()` lists them
$enum:  RusageWho : i32 { RUSAGE_SELF, RUSAGE_CHILDREN, RUSAGE_BOTH, RUSAGE_THREAD }
$struct: Rlimit { i64 soft; i64 hard; }
$struct: Rusage {                       # resource.struct_rusage (all field names kept)
    u64 ru_utime_us; u64 ru_stime_us;                     # microseconds primary; `ru_utime`/`ru_stime` f64 [float gate]
    i64 ru_maxrss; i64 ru_ixrss; i64 ru_idrss; i64 ru_isrss; i64 ru_minflt; i64 ru_majflt; i64 ru_nswap;
    i64 ru_inblock; i64 ru_oublock; i64 ru_msgsnd; i64 ru_msgrcv; i64 ru_nsignals; i64 ru_nvcsw; i64 ru_nivcsw;
}
$fn:"getrlimit"(RlimitResource r) -> Result[Rlimit, UnixError];                          # COMPUTE
$fn:"setrlimit"(RlimitResource r, Rlimit v) -> Result[$void, UnixError];                 # ERR_UNIX_INVALID_ARGUMENT when soft > hard; EPERM = Errc
$fn:"prlimit"(u32 pid, RlimitResource r, Option[Rlimit] new <- $none) -> Result[Rlimit, UnixError];     # Linux/FreeBSD
$fn:"getrusage"(RusageWho who) -> Result[Rusage, UnixError];
$fn:"getpagesize"() -> u64;             # COMPUTE; same as sysconf page size
$alias: error <- UnixError;             # resource.error
```

`resource.RLIM_INFINITY` is `-1` on Linux (`RLIM_INFINITY` kept as an `i64` sentinel; conversion to unsigned only at the syscall boundary). Existing process-library names (`rlimit_get`, `rlimit_set`, `rlimit_get_for`, `RlimitResource`, `Rlimit`) are the single implementation; this module is the Python-name facade over them.

---

# 4. `termios`

```vetra
$struct: TermiosAttrs {                 # the 7-list [iflag, oflag, cflag, lflag, ispeed, ospeed, cc] as a typed struct
    u32 iflag; u32 oflag; u32 cflag; u32 lflag; u32 ispeed; u32 ospeed; $list[u8] cc;
    $fn:"to_list"() -> $list[u64];  $fn:"from_list"(&$list[u64] l) -> Result[TermiosAttrs, UnixError];
}
$struct: WinSize { u16 rows; u16 cols; u16 xpixel; u16 ypixel; }
$fn:"tcgetattr"(i32 fd) -> Result[TermiosAttrs, UnixError];                                        # COMPUTE
$fn:"tcsetattr"(i32 fd, i32 when, &TermiosAttrs attrs) -> Result[$void, UnixError];                # when: TCSANOW TCSADRAIN TCSAFLUSH (TCSASOFT where defined)
$fn:"tcsendbreak"(i32 fd, i32 duration) -> Result[$void, UnixError];
$fn:"tcdrain"(i32 fd) -> $handle[Result[$void, UnixError]];                                        # ASYNC: waits until output transmitted
$fn:"tcflush"(i32 fd, i32 queue) -> Result[$void, UnixError];                                      # TCIFLUSH TCOFLUSH TCIOFLUSH
$fn:"tcflow"(i32 fd, i32 action) -> Result[$void, UnixError];                                      # TCOOFF TCOON TCIOFF TCION
$fn:"tcgetwinsize"(i32 fd) -> Result[WinSize, UnixError];
$fn:"tcsetwinsize"(i32 fd, WinSize w) -> Result[$void, UnixError];
$alias: error <- UnixError;
```

Constants (all `u32` unless noted; absent on a platform = `0` and listed absent in `supported_names()`):

```vetra eol
# tcsetattr / flush / flow
TCSANOW TCSADRAIN TCSAFLUSH TCSASOFT   TCIFLUSH TCOFLUSH TCIOFLUSH   TCOOFF TCOON TCIOFF TCION
# iflag
IGNBRK BRKINT IGNPAR PARMRK INPCK ISTRIP INLCR IGNCR ICRNL IUCLC IXON IXANY IXOFF IMAXBEL IUTF8
# oflag
OPOST OLCUC ONLCR OCRNL ONOCR ONLRET OFILL OFDEL NLDLY CRDLY TABDLY BSDLY VTDLY FFDLY NL0 NL1 CR0 CR1 CR2 CR3 TAB0 TAB1 TAB2 TAB3 XTABS BS0 BS1 VT0 VT1 FF0 FF1
# cflag
CSIZE CSTOPB CREAD PARENB PARODD HUPCL CLOCAL CIBAUD CBAUD CBAUDEX CRTSCTS CS5 CS6 CS7 CS8
# lflag
ISIG ICANON XCASE ECHO ECHOE ECHOK ECHONL ECHOCTL ECHOPRT ECHOKE FLUSHO NOFLSH TOSTOP PENDIN IEXTEN EXTPROC
# cc indices
VINTR VQUIT VERASE VKILL VEOF VTIME VMIN VSWTC VSTART VSTOP VSUSP VEOL VREPRINT VDISCARD VWERASE VLNEXT VEOL2 NCCS
# baud rates (digits are the Python-parity exemption: names mirror the header constants)
B0 B50 B75 B110 B134 B150 B200 B300 B600 B1200 B1800 B2400 B4800 B9600 B19200 B38400 B57600 B115200 B230400 B460800 B500000 B576000 B921600 B1000000 B1152000 B1500000 B2000000 B2500000 B3000000 B3500000 B4000000
# ioctl numbers
TIOCGWINSZ TIOCSWINSZ TIOCGPGRP TIOCSPGRP TIOCSCTTY TIOCNOTTY TIOCOUTQ TIOCINQ TIOCEXCL TIOCNXCL TIOCSTI TIOCMGET TIOCMSET TIOCMBIS TIOCMBIC TIOCM_LE TIOCM_DTR TIOCM_RTS TIOCM_ST TIOCM_SR TIOCM_CTS TIOCM_CAR TIOCM_CD TIOCM_RNG TIOCM_RI TIOCM_DSR TIOCGSERIAL TIOCSSERIAL TIOCCONS TIOCGSOFTCAR TIOCSSOFTCAR TIOCGETD TIOCSETD TIOCPKT TIOCPKT_DATA TIOCPKT_FLUSHREAD TIOCPKT_FLUSHWRITE TIOCPKT_STOP TIOCPKT_START TIOCPKT_NOSTOP TIOCPKT_DOSTOP TIOCSERCONFIG TIOCSERGWILD TIOCSERSWILD TIOCGLCKTRMIOS TIOCSLCKTRMIOS TIOCSERGSTRUCT TIOCSERGETLSR TIOCSERGETMULTI TIOCSERSETMULTI TIOCMIWAIT TIOCGICOUNT TIOCLINUX TIOCTTYGSTRUCT TIOCSBRK TIOCCBRK TIOCGPTN TIOCSPTLCK TIOCGDEV
FIONREAD FIONBIO FIOASYNC FIOCLEX FIONCLEX FIOQSIZE   N_TTY N_SLIP N_MOUSE N_PPP N_STRIP N_AX25 N_X25 N_6PACK N_MASC N_R3964 N_PROFIBUS_FDL N_IRDA N_SMSBLOCK N_HDLC N_SYNC_PPP N_HCI
```

Values are the host header values (a `TermiosTables` generated table per target, owned by the build-target library); nothing here is computed at run time.

---

# 5. `tty`

```vetra
$const: u32 IFLAG <- 0; $const: u32 OFLAG <- 1; $const: u32 CFLAG <- 2; $const: u32 LFLAG <- 3; $const: u32 ISPEED <- 4; $const: u32 OSPEED <- 5; $const: u32 CC <- 6;   # indices into TermiosAttrs::to_list
$fn:"setraw"(i32 fd, i32 when <- TCSAFLUSH) -> Result[TermiosAttrs, UnixError];       # COMPUTE: sets raw mode, returns the previous attrs (Python 3.12+)
$fn:"setcbreak"(i32 fd, i32 when <- TCSAFLUSH) -> Result[TermiosAttrs, UnixError];
$fn:"cfmakeraw"(&mut TermiosAttrs attrs) -> void;                                     # COMPUTE: pure attribute edit (3.12+)
$fn:"cfmakecbreak"(&mut TermiosAttrs attrs) -> void;                                  # 3.12+
```

`with_raw_mode` of the io library is the scoped, restoring form of `setraw`; `tty` is the explicit-restore form. `tty.error` = `UnixError`.

---

# 6. `pty`

```vetra
$const: i32 STDIN_FILENO <- 0; $const: i32 STDOUT_FILENO <- 1; $const: i32 STDERR_FILENO <- 2; $const: u32 CHILD <- 0;
$fn:"openpty"() -> Result[(i32, i32), UnixError];                      # (master fd, slave fd); COMPUTE; alias of os::openpty
$fn:"fork"() -> Result[(u32, i32), UnixError];                         # (pid, master fd); pid == CHILD in the child; same fork-safety rule as os::fork
$fn:"spawn"(&$list[str] argv, Option[PtyReader] master_read <- $none, Option[PtyReader] stdin_read <- $none) -> $handle[Result[i32, UnixError]];   # ASYNC: runs argv on a pty, copies until EOF, returns wait status
$typedef: PtyReader <- Fn[(i32) -> $handle[Result[$buf[u8], UnixError]]];   # replaces the callable `read(fd)` hooks
```

`pty.spawn` default copy loop uses `$std::io::DefaultSelector` between stdin and the master fd, puts the controlling terminal in raw mode for the duration (restored in `$defer`), and propagates window-size changes (SIGWINCH). Child creation uses `login_tty` semantics (`setsid`, controlling tty, dup to 0/1/2).

---

# 7. `syslog`

```vetra
$const: i32 LOG_EMERG LOG_ALERT LOG_CRIT LOG_ERR LOG_WARNING LOG_NOTICE LOG_INFO LOG_DEBUG;                       # priorities (0..7 values)
$const: i32 LOG_KERN LOG_USER LOG_MAIL LOG_DAEMON LOG_AUTH LOG_LPR LOG_NEWS LOG_UUCP LOG_CRON LOG_SYSLOG LOG_AUTHPRIV
            LOG_LOCAL0 LOG_LOCAL1 LOG_LOCAL2 LOG_LOCAL3 LOG_LOCAL4 LOG_LOCAL5 LOG_LOCAL6 LOG_LOCAL7;           # facilities (LOCAL<n> digits: Python-parity constants)
$const: i32 LOG_PID LOG_CONS LOG_NDELAY LOG_ODELAY LOG_NOWAIT LOG_PERROR;                                       # options
$fn:"openlog"(Option[str] ident <- $none, i32 logoption <- 0, i32 facility <- LOG_USER) -> Result[$void, UnixError];   # COMPUTE; default ident = program name
$fn:"syslog"(i32 priority, str message) -> Result[$void, UnixError];       # COMPUTE; `syslog(message)` form = LOG_INFO via `syslog_info(str)`; priority may OR a facility
$fn:"closelog"() -> void;
$fn:"setlogmask"(i32 maskpri) -> i32;                                      # returns previous mask
$fn:"log_mask"(i32 pri) -> i32;                                            # LOG_MASK(pri) macro
$fn:"log_upto"(i32 pri) -> i32;                                            # LOG_UPTO(pri) macro
```

Messages are single-line text (embedded NUL = `ERR_UNIX_INVALID_ARGUMENT`); the default sink is the host `syslog`/journald socket (`/dev/log`), on macOS the unified log, on Windows the event log bridged by the daemon library. Audit hook name `syslog.openlog` / `syslog.syslog` / `syslog.setlogmask` is raised before the call.

---

# 8. ERROR MODEL

`UnixError` wraps `Errc` (`E13000 + errno`) plus module tag; library codes:

```vetra
@error_band("E?????..E?????")   # PENDING: band not yet assigned in the registry
$enum: UnixErrorKind : u16 {
    ERR_UNIX_OK                   = PENDING,
    ERR_UNIX_KEY_NOT_FOUND        = PENDING,   # getpwuid/getpwnam/getgrgid/getgrnam miss
    ERR_UNIX_INVALID_ARGUMENT     = PENDING,   # NUL in name, soft > hard, bad attr list length
    ERR_UNIX_OUT_OF_RANGE         = PENDING,   # id does not fit the platform uid/gid width
    ERR_UNIX_UNSUPPORTED_PLATFORM = PENDING,   # non-POSIX target, or constant/function absent
    ERR_UNIX_NOT_A_TTY            = PENDING,   # termios/tty on a non-terminal fd (Errc::NotATerminal carried)
    ERR_UNIX_REMOVED_MODULE       = PENDING,   # spwd / nis call
}
```

---

# 9. DECISIONS

| Item | Decision |
| :--- | :--- |
| `spwd` (removed upstream) | out of scope; `getspnam`/`getspall`/`struct_spwd` resolve to a stub returning `ERR_UNIX_REMOVED_MODULE`. Password-hash access belongs to the user-credentials library; this library never returns hashes |
| `nis` (removed upstream) | out of scope; stub `match`, `cat`, `maps`, `get_default_domain` return `ERR_UNIX_REMOVED_MODULE` |
| `crypt` (removed) | out of scope (hash library `crypt`-style KDFs) |
| `pwd`/`grp` field tuple indexing | typed structs plus `index(u32)`; no implicit tuple |
| `termios` list form | `TermiosAttrs` struct plus `to_list/from_list` (the 7-list is only an interop shape) |
| `termios` platform constants | table-driven per target; `supported_names()` returns present names |
| `resource.RLIMIT_*` missing on OS | enum member absent, `getrlimit` of unknown id = `ERR_UNIX_INVALID_ARGUMENT` |
| `pty.fork` | allowed with the fork-safety rule of `os::fork`; prefer `pty::spawn` |
| Windows | all functions `ERR_UNIX_UNSUPPORTED_PLATFORM` except `syslog` (event-log bridge) |
| float forms | `ru_utime`/`ru_stime` `f64` behind the float gate |

# 10. EXAMPLES

```vetra eol
$var: Passwd me <- getpwuid(1000u).await().unwrap()
$var: Rlimit l <- getrlimit(RLIMIT_NOFILE).unwrap()
setrlimit(RLIMIT_NOFILE, Rlimit { soft: l.hard, hard: l.hard }).unwrap()
$var: TermiosAttrs old <- setcbreak(0).unwrap()
tcsetattr(0, TCSAFLUSH, &old).unwrap()
openlog($some("vetra"), LOG_PID, LOG_DAEMON).unwrap(); syslog(LOG_NOTICE, "started").unwrap()
```

# 11. TEST LIST

- `pwd/grp`: lookup of uid 0 / root and gid 0, miss returns `ERR_UNIX_KEY_NOT_FOUND`, `getpwall` contains `getpwnam` results, NUL names rejected.
- `resource`: get/set round trip on `RLIMIT_NOFILE`, soft > hard rejected, `getrusage` monotonic `ru_utime_us`, `getpagesize` equals page size, `prlimit` on self.
- `termios/tty`: on a `pty` pair (not on host stdin): `tcgetattr` / `setraw` flags (`ICANON` and `ECHO` cleared) / restore; `cfmakeraw` pure edit golden; `tcgetwinsize/tcsetwinsize` round trip; `tcflush`, `tcflow` accepted.
- `pty`: `openpty` pair read/write, `pty::spawn` of `echo` collects output and exit status, window-size propagation.
- `syslog`: `setlogmask` returns prior mask, `log_mask`/`log_upto` arithmetic, message reaches a test socket sink; `closelog` idempotent.
- Platform: Windows target returns `ERR_UNIX_UNSUPPORTED_PLATFORM`; `spwd`/`nis` stubs return `ERR_UNIX_REMOVED_MODULE`.


## Added constant tables (add-only)

Integer constants that were listed as missing names, added as data tables in the module (`$pub $module`, Linux values taken from a CPython 3.14 run on Linux, names as in the source module; names already defined elsewhere in the library tree were skipped).

| Table file | Source module | Constants added |
| :--- | :--- | :--- |
| `core/unix_services/fcntl_constants.vtra` | fcntl | 71 |
| `core/unix_services/termios_constants.vtra` | termios | 63 |

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `unix_services_container_passwd_encode` / `_decode` | `unix_services_passwd` version 1 | name (text), secret (text), uid (uint), gid (uint), gecos (text), home (text), shell (text) |
| `unix_services_container_group_encode` / `_decode` | `unix_services_group` version 1 | name (text), secret (text), gid (uint), members (text) |
| `unix_services_container_rlimit_encode` / `_decode` | `unix_services_rlimit` version 1 | resource (uint), soft (int), hard (int) |
| `unix_services_container_window_size_encode` / `_decode` | `unix_services_window_size` version 1 | rows (uint), cols (uint), xpixel (uint), ypixel (uint) |
