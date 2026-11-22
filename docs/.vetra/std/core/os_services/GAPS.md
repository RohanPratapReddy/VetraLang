# os_services: status of std-os-services-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants | subset | integer constants with Linux values; `MFD_HUGE_*` (digits in names) not defined; capability sets `supports_*` and `environ` not built |
| 3 environment and system info | done (Linux x86_64) | uname (os_sys_uname), ids, umask, loadavg, uptime, cpu_count, times, sysconf/pathconf/confstr for the listed names, getlogin_uid, urandom/getrandom; getenv/putenv/unsetenv are the clib c_getenv family; `strerror` covers 15 codes (the clib errno table has the full glibc list); `fsencode/fsdecode` pass bytes through (the encoding is UTF-8 bytes on this target) |
| 4 process operations | done (Linux x86_64) | fork exec spawn system wait waitid kill killpg nice sched_yield abort getpgid setpgid getsid unshare setns pidfd_open; `popen` needs the PopenStream class |
| 5 file system operations | done (Linux x86_64) | stat lstat fstat access chown utime(ns) truncate mkfifo mknod rmdir makedirs removedirs renames listdir/scandir through getdents + os_dirent_next, statvfs, chdir getcwd chroot, xattr, sendfile copy_file_range fallocate; `walk fwalk` need generators; `chflags` BSD only |
| 6 file descriptor operations | done (Linux x86_64) | dup dup2 dup3 inheritable and blocking flags, lockf (fcntl record locks), tcgetpgrp tcsetpgrp, memfd eventfd timerfd, isatty |
| 7 path functions | subset | posix style: isabs basename dirname split(ext/root) normpath join commonprefix commonpath(2 paths) relpath expandvars expanduser nturl2path pair; exists lexists isfile isdir islink getsize getmtime samefile ismount realpath (through /proc/self/fd, path must exist); `abspath` = getcwd + join + normpath by the caller; nt style `PathStyle` not built |
| 8 classes | subset | records only; `DirEntry ScandirIterator PopenStream WalkEntry WaitStatus` need classes and iterators |
| 9 error model | done | statuses 0 to 6 |
| 10 decisions | informative | |
| 12 tests | subset | smoke in `tests/stdlib/os_services/os_services_basic`; needed later: golden tables on both path styles, commonpath with many paths, url round trips with UNC, constants census |
| real system calls | done (Linux x86_64) | sys_linux, sys_files, sys_info, sys_paths; other targets answer ERR_OS_UNSUPPORTED_PLATFORM through os_sys_gate (a target needs its own number table); a user signal handler needs a restorer stub, not built (sigaction offers default and ignore); availability list: os_function_status, unavailable: walk fwalk popen add_dll_directory startfile chflags plock |

| constant tables (errno_codes:errno os_flag_constants:os signal_constants:signal poll_constants:select mmap_constants:mmap) | vars | built | data tables added by the constants pass |

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters proc_exit, signal_record | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `os_services_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |

## Struct size and layout audit of the system call wrappers (2026-11-22)

Found by a stack smashing report: `os_sys_sigaction` passed the caller's `&uint64` as the old action record, but the kernel writes the whole 32 byte record (handler, flags, restorer, 8 byte mask) there, so three words past the caller's variable were overwritten. Fixed: the previous action is read into a local four word record and only its handler word is stored in `old`. The test `guard_canary` in `tests/stdlib/core/os_services` runs every wrapper that hands a caller buffer or out word to the kernel inside sentinel words and asserts they stay untouched; with the old code it fails (`sigaction_old_word`), with the fix it passes (24 checks).

Audit result of every wrapper that passes a pointer (kernel record size against buffer):

| Wrapper | Kernel record | Buffer | Result |
| :--- | :--- | :--- | :--- |
| `os_sys_sigaction` | rt_sigaction 32 bytes | was 8 (caller word) | BUG, fixed (local 32 byte record) |
| `os_sys_sigmask` | sigset 8 bytes | caller word 8 | ok |
| `os_sys_clock_gettime`, `os_sys_sleep_ns`, `os_sys_utime_ns` | timespec 16 bytes, 2 x 16 | local `Arr[uint64:2]`, `Arr[uint64:4]` | ok |
| `os_sys_wait` | 4 byte status | caller `&int64` 8 | ok (the upper half is not written; callers initialise) |
| `os_sys_pipe`, `os_sys_socketpair` | two int32 = 8 bytes | caller slice, length unchecked | hardened: a slice shorter than 8 answers -22 before the call (tests `pipe_short_refused`, `socketpair_short_refused`) |
| `os_sys_stat/lstat/fstat` | struct stat 144 bytes | local 144 | ok |
| `os_sys_statvfs` | struct statfs 120 bytes | local 120 | ok |
| `os_sys_uname` | 6 x 65 = 390 bytes | slice, length checked 390 | ok |
| `os_sys_getloadavg`, `os_sys_uptime_s` | struct sysinfo 112 bytes | local 14 words = 112 | ok |
| `os_sys_cpu_count` | affinity mask 128 bytes requested | local 16 words = 128 | ok |
| `os_sys_times` | struct tms 32 bytes | local 4 words | ok |
| `os_sys_waitid` | siginfo 128 bytes | local 128 | ok |
| `os_sys_getdents`, `os_sys_read`, `os_sys_readlink`, `os_sys_getcwd`, `os_sys_getrandom`, `os_sys_getxattr` | length passed with the pointer | caller slice | ok (canary tests for read, readlink, getcwd, getrandom, getdents) |
| `os_sys_tcgetpgrp/tcsetpgrp` | int 4 bytes | local 8 | ok |
| `os_sys_getrlimit`, `os_sys_prlimit`, `os_sys_setrlimit`, `os_sys_getrusage`, `os_sys_ioctl_ptr`, `os_sys_poll`, `os_sys_bind/connect`, `os_sys_exec` | raw pointer taken from the caller (`ptr`) | the caller owns the size | by contract; the in-tree callers were checked: `resource_getrusage` 18 words = 144 bytes, `Rlimit` two int64, termios 36 bytes in 64 byte buffers, winsize 8, pty number 4 in 8 |

The wrappers of `std/core` outside `os_services` were read the same way: `fs/system_calls` (stat 144 and statfs 120 length checked, names in 4096 byte buffers), `io/stream`, `io/mapping`, `io/console`, `io/terminal` (termios 36 checked), `time/clock` and `sched`, `concurrency/threads` (prctl name 16 in a 32 byte buffer, name length checked at 15, affinity 128), `sync/base/futex`, `platform_info/probe` (uname into a 390 byte buffer, affinity 128), `user_credentials/getpass`, `logging_lib/config`, `native_ffi`: no mismatch found. `unix_services`: `termios` 64 byte scratch for the 36 byte record, `resource` 18 words, `pty` 8 byte cell for the 4 byte pty number, `syslog` 112 byte sockaddr for the 110 byte record: ok.
