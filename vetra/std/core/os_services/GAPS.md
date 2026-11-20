# os_services: status of std-os-services-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants | subset | integer constants with Linux values; `MFD_HUGE_*` (digits in names) not defined; capability sets `supports_*` and `environ` not built |
| 3 environment and system info | blocked-by-rung | needs process and kernel access: all names are in `os_function_names`, `os_stub_status` returns ERR_OS_UNSUPPORTED_PLATFORM; `strerror` built for 15 common codes; `fsencode/fsdecode` pass bytes through; `umask` needs module state |
| 4 process operations | subset | wait status decoders and `waitstatus_to_exitcode` built; the rest stub |
| 5 file system operations | subset | `major minor makedev`, `StatResult.index` built; the rest stub (needs the fs module and the kernel) |
| 6 file descriptor operations | stub | |
| 7 path functions | subset | posix style only: isabs basename dirname split(ext/root) normpath join commonprefix commonpath(2 paths) relpath expandvars expanduser nturl2path pair; `abspath realpath` need cwd and kernel; nt style `PathStyle` for the others not built |
| 8 classes | subset | records only; `DirEntry ScandirIterator PopenStream WalkEntry WaitStatus` need classes and iterators |
| 9 error model | done | statuses 0 to 6 |
| 10 decisions | informative | |
| 12 tests | subset | smoke in `tests/stdlib/os_services/os_services_basic`; needed later: golden tables on both path styles, commonpath with many paths, url round trips with UNC, constants census |
| real system calls | subset (Linux x86_64) | `sys_linux`: files, mmap/munmap/mprotect, fork/exec/wait/kill, sockets, clock_gettime, signals (default or ignore), getrandom; other targets answer ERR_OS_UNSUPPORTED_PLATFORM; a user signal handler needs a restorer stub, not built; stat, getdents, chown, utime, statfs not wired |

| constant tables (errno_codes:errno os_flag_constants:os signal_constants:signal poll_constants:select mmap_constants:mmap) | vars | built | data tables added by the constants pass |

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters proc_exit, signal_record | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `os_services_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
