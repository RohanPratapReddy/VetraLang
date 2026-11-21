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
