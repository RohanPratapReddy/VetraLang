# OPERATING-SYSTEM SERVICES STANDARD LIBRARY SPECIFICATION ($std::os)

- **NOTE**: Scope is the public variables/constants, functions and classes (with methods and attributes) of the reference modules `os`, `os.path`, `posixpath`, `ntpath`, `genericpath`, `posix`, `nturl2path`. Behaviour is the reference; the result is idiomatic Vetra (snake_case, `$import`/`$export`, `Result` returns, `$handle[...]` for waiting calls).
- **NOTE (layering)**: this library is a thin, named facade. File content and metadata work is owned by [`std-fs-library.md`](std-fs-library.md), process creation and credentials by [`std-process-library.md`](../systems/std-process-library.md), descriptors and streams by [`std-io-library.md`](std-io-library.md). Where a function already exists there, the table below gives only the Python-name alias and a pointer; the signature is not duplicated.
- **NOTE (execution classes)**: one non-blocking syscall or pure string work is `COMPUTE` (column `X` = `C`); anything that can wait (child wait, blocking fd read/write, `sleep`-like, directory walk, file copy) is `ASYNC` (`X` = `A`, returns `$handle[Result[T, OsError]]`). No `SYNC-GATE` is added.
- **NOTE (float gate)**: floating-point results (`getloadavg`, `stat_result` float times, `times`) are provided in integer form (nanoseconds, hundredths) and the `f64` forms are marked `[float gate]`: they compile only when the float gate is open.

## Table of contents

1. Architecture, dependencies and sub-namespaces
2. Constants and variables
3. Environment and system information
4. Process operations
5. File-system operations
6. File-descriptor operations
7. Path functions (`os.path`, `posixpath`, `ntpath`, `genericpath`, `nturl2path`)
8. Classes
9. Error model
10. Decisions (out of scope / platform only / stub)
11. Examples
12. Test list

---

# 1. ARCHITECTURE, DEPENDENCIES AND SUB-NAMESPACES

| Sub-namespace | Python source | Backing library |
| :--- | :--- | :--- |
| `$std::os` | `os`, `posix` | `$std::fs`, `$std::process`, `$std::io` |
| `$std::os::path` | `os.path`, `posixpath`, `ntpath`, `genericpath` | `$std::fs::path` (`PathBuf`, `PathStyle`) |
| `$std::os::urlpath` | `nturl2path` | `PathBuf::as_uri` / `from_uri` |

Dependencies: [`std-fs-library.md`](std-fs-library.md) Sections 3-7 (metadata, dir, copy, links), [`std-io-library.md`](std-io-library.md) (fd streams, pipes), [`std-process-library.md`](../systems/std-process-library.md) (spawn, signals, identity, rlimit), [`std-errors-library.md`](std-errors-library.md) (`Errc`).

**Path module selection.** `posixpath` and `ntpath` are the same function set taking a trailing `PathStyle style <- native()` argument (`PathStyle::Posix` / `PathStyle::Windows`); `os.path` is the binding with `style = native()`. `genericpath` functions are the style-independent subset (those with no `style` parameter below). Functions are therefore documented once.

---

# 2. CONSTANTS AND VARIABLES

```vetra invalid
# os / posix: separators and path variables (os.path mirrors them)
$const: str curdir <- ".";   $const: str pardir <- "..";   $const: str extsep <- ".";
$const: str sep;  $const: Option[str] altsep;  $const: str pathsep;  $const: str defpath;  $const: str linesep;  $const: str devnull;
$const: str name;                                  # "posix" | "nt"
$const: bool supports_unicode_filenames;           # os.path
$const: Option[str] ALLOW_MISSING;                 # sentinel for realpath strict mode (use RealpathMode::AllowMissing)
$var:   Environ environ;      $var: EnvironBytes environb;      # live process environment (Section 3)
$const: bool supports_bytes_environ;               # os.supports_bytes_environ: true on posix
$var:   $set[str] supports_dir_fd, supports_effective_ids, supports_fd, supports_follow_symlinks;   # capability sets by function name

# open flags
O_RDONLY O_WRONLY O_RDWR O_APPEND O_CREAT O_EXCL O_TRUNC O_NONBLOCK O_NDELAY O_SYNC O_DSYNC O_RSYNC O_NOCTTY O_CLOEXEC
O_DIRECTORY O_NOFOLLOW O_DIRECT O_NOATIME O_PATH O_TMPFILE O_LARGEFILE O_ASYNC O_NOINHERIT O_SHORT_LIVED O_TEMPORARY
O_RANDOM O_SEQUENTIAL O_TEXT O_BINARY O_EVTONLY O_FSYNC O_SYMLINK O_NOFOLLOW_ANY          # i32 each; absent flags are 0 on a platform that lacks them
# seek / access / lock
SEEK_SET SEEK_CUR SEEK_END SEEK_DATA SEEK_HOLE   F_OK R_OK W_OK X_OK   F_LOCK F_TLOCK F_ULOCK F_TEST
# wait / exit / spawn
WNOHANG WCONTINUED WUNTRACED WEXITED WSTOPPED WNOWAIT   P_NOWAIT P_NOWAITO P_WAIT P_DETACH P_OVERLAY P_PID P_PGID P_ALL P_PIDFD
CLD_EXITED CLD_KILLED CLD_DUMPED CLD_TRAPPED CLD_STOPPED CLD_CONTINUED
POSIX_SPAWN_OPEN POSIX_SPAWN_CLOSE POSIX_SPAWN_DUP2   EX_OK EX_USAGE EX_DATAERR EX_NOINPUT EX_NOUSER EX_NOHOST EX_UNAVAILABLE EX_SOFTWARE EX_OSERR EX_OSFILE EX_CANTCREAT EX_IOERR EX_TEMPFAIL EX_PROTOCOL EX_NOPERM EX_CONFIG EX_NOTFOUND
# scheduler / priority / misc
SCHED_OTHER SCHED_BATCH SCHED_IDLE SCHED_SPORADIC SCHED_FIFO SCHED_RR SCHED_RESET_ON_FORK   PRIO_PROCESS PRIO_PGRP PRIO_USER PRIO_DARWIN_THREAD PRIO_DARWIN_PROCESS PRIO_DARWIN_BG PRIO_DARWIN_NONUI
RTLD_LAZY RTLD_NOW RTLD_GLOBAL RTLD_LOCAL RTLD_NODELETE RTLD_NOLOAD RTLD_DEEPBIND   NGROUPS_MAX TMP_MAX
POSIX_FADV_NORMAL POSIX_FADV_SEQUENTIAL POSIX_FADV_RANDOM POSIX_FADV_NOREUSE POSIX_FADV_WILLNEED POSIX_FADV_DONTNEED
XATTR_CREATE XATTR_REPLACE XATTR_SIZE_MAX   GRND_NONBLOCK GRND_RANDOM   RWF_HIPRI RWF_NOWAIT RWF_SYNC RWF_DSYNC RWF_APPEND
SF_NODISKIO SF_MNOWAIT SF_SYNC SF_NOCACHE   EFD_CLOEXEC EFD_NONBLOCK EFD_SEMAPHORE   SPLICE_F_MOVE SPLICE_F_NONBLOCK SPLICE_F_MORE
MFD_CLOEXEC MFD_ALLOW_SEALING MFD_HUGETLB MFD_HUGE_SHIFT MFD_HUGE_MASK MFD_HUGE_64KB MFD_HUGE_512KB MFD_HUGE_1MB MFD_HUGE_2MB MFD_HUGE_8MB MFD_HUGE_16MB MFD_HUGE_32MB MFD_HUGE_256MB MFD_HUGE_512MB MFD_HUGE_1GB MFD_HUGE_2GB MFD_HUGE_16GB
PIDFD_NONBLOCK   TFD_NONBLOCK TFD_CLOEXEC TFD_TIMER_ABSTIME TFD_TIMER_CANCEL_ON_SET
EFD_* SPLICE_* MFD_* POSIX_* are plain `i32`/`u32` `$const`s, `UPPER_SNAKE` is kept (Python-parity constants, `$const` convention).
```

- **Decision**: constants that the target OS lacks are defined as `0` for flag masks and are absent from `supports_*` sets; enumerated identifiers containing digits (`MFD_HUGE_64KB`, ...) are the Python-parity exemption token form (`UPPER_SNAKE` size suffixes), the rest of the library never introduces digits.
- `os.path` constants (`sep altsep pathsep curdir pardir extsep defpath devnull`) and `genericpath` have no constants of their own.

---

# 3. ENVIRONMENT AND SYSTEM INFORMATION

```vetra invalid
$class: "Environ" {                      # os.environ (MutableMapping[str,str]); live, not a snapshot
    $fn:"get"(str key) -> Option[str];   $fn:"set"(str key, str value) -> Result[$void, OsError];   $fn:"remove"(str key) -> Result[$void, OsError];
    $fn:"contains"(str key) -> bool;     $fn:"len"() -> u64;    $fn:"keys"() -> $list[str];   $fn:"values"() -> $list[str];   $fn:"items"() -> $list[(str, str)];
    $fn:"copy"() -> $map[str, str];      $fn:"setdefault"(str key, str value) -> str;   $fn:"pop"(str key) -> Option[str];   $fn:"update"(&$map[str, str] other) -> Result[$void, OsError];   $fn:"clear"() -> void;
}
$class: "EnvironBytes" { same surface with $buf[u8] keys and values }          # os.environb
```

| Python | Vetra | Signature | X | Notes |
| :--- | :--- | :--- | :-: | :--- |
| `getenv` | `getenv` | `(str key, Option[str] default <- $none) -> Option[str]` | C | |
| `getenvb` | `getenvb` | `(&$buf[u8] key, Option[$buf[u8]] default <- $none) -> Option[$buf[u8]]` | C | |
| `putenv` | `putenv` | `(str key, str value) -> Result[$void, OsError]` | C | `ERR_OS_INVALID_ARGUMENT` on `=` in key or NUL |
| `unsetenv` | `unsetenv` | `(str key) -> Result[$void, OsError]` | C | |
| `get_exec_path` | `get_exec_path` | `(Option[&Environ] env <- $none) -> $list[str]` | C | PATH split with `pathsep`, empty entry = `.` |
| `fsencode` | `fsencode` | `(str s) -> $buf[u8]` | C | filesystem encoding = UTF-8, surrogate-escape for invalid |
| `fsdecode` | `fsdecode` | `(&$buf[u8] b) -> str` | C | |
| `fspath` | `fspath` | `(PathLike p) -> Result[str, OsError]` | C | `ERR_OS_NOT_PATHLIKE` |
| `get_terminal_size` | `get_terminal_size` | `(i32 fd <- 1) -> Result[TerminalSize, OsError]` | C | class `TerminalSize { columns, lines }` (alias of io `TerminalSize`) |
| `cpu_count` | `cpu_count` | `() -> Option[u32]` | C | |
| `process_cpu_count` | `process_cpu_count` | `() -> Option[u32]` | C | honours affinity mask |
| `getloadavg` | `getloadavg` | `() -> Result[(u32, u32, u32), OsError]` | C | hundredths; `[float gate]` form `getloadavg_f64() -> (f64,f64,f64)` |
| `uname` | `uname` | `() -> UnameResult` | C | fields `sysname nodename release version machine` |
| `confstr` / `confstr_names` | `confstr`, `confstr_names` | `(str name) -> Result[str, OsError]`; `$map[str, i32]` | C | |
| `sysconf` / `sysconf_names` | `sysconf`, `sysconf_names` | `(str name) -> Result[i64, OsError]`; `$map[str, i32]` | C | |
| `pathconf` / `fpathconf` / `pathconf_names` | `pathconf`, `fpathconf`, `pathconf_names` | `(str path, str name) -> Result[i64, OsError]`; `(i32 fd, str name)` | C | |
| `ctermid` | `ctermid` | `() -> str` | C | |
| `getlogin` | `getlogin` | `() -> Result[str, OsError]` | C | |
| `urandom` | `urandom` | `(u64 size) -> Result[$buf[u8], OsError]` | C | CSPRNG, see hash/secure libs |
| `getrandom` | `getrandom` | `(u64 size, i32 flags <- 0) -> Result[$buf[u8], OsError]` | C | `GRND_*` |
| `times` | `times` | `() -> Result[TimesResult, OsError]` | C | `TimesResult` fields in ticks (u64); `[float gate]` f64 form |
| `getpid getppid getuid geteuid getgid getegid getgroups getresuid getresgid getpgid getpgrp getsid getpriority` | same | see process Section 8 | C | alias to `$std::process::info` |
| `setuid seteuid setgid setegid setgroups setresuid setresgid setreuid setregid setpgid setpgrp setsid setpriority initgroups getgrouplist` | same | `Result[$void, OsError]`; `getgrouplist(str user, u32 gid) -> Result[$list[u32], OsError]` | C | alias to process info/credentials |
| `umask` | `umask` | `(u32 mask) -> u32` | C | returns previous |
| `strerror` | `strerror` | `(i32 code) -> str` | C | |
| `login_tty` | `login_tty` | `(i32 fd) -> Result[$void, OsError]` | C | |
| `ttyname` / `isatty` | `ttyname`, `isatty` | `(i32 fd) -> Result[str, OsError]`; `(i32 fd) -> bool` | C | |
| `openpty` / `forkpty` | `openpty`, `forkpty` | see [`std-unix-services-library.md`](std-unix-services-library.md) (`pty`) | C | `forkpty` returns `(pid, master fd)` |

---

# 4. PROCESS OPERATIONS

| Python | Vetra | Signature | X | Notes |
| :--- | :--- | :--- | :-: | :--- |
| `abort` | `abort` | `() -> !` | C | SIGABRT |
| `_exit` | `exit_now` | `(i32 code) -> !` | C | no `$defer`, no flush |
| `kill` / `killpg` | `kill`, `killpg` | `(u32 pid, i32 sig) -> Result[$void, OsError]` | C | alias to process signals |
| `fork` | `fork` | `() -> Result[u32, OsError]` | C | Vetra: allowed only before runtime threads start (`ERR_OS_FORK_UNSAFE`); prefer `spawn` |
| `register_at_fork` | `register_at_fork` | `(Option[Fn[() -> $void]] before, Option[..] after_in_parent, Option[..] after_in_child) -> void` | C | |
| `execl execle execlp execlpe execv execve execvp execvpe` | `exec`, `exec_env`, `exec_path`, `exec_path_env` | `(str path, &$list[str] argv, Option[&$map[str,str]] env <- $none) -> Result[!, OsError]` | C | one function per search/env variant; the `l` forms are `argv` varargs sugar |
| `spawnl spawnle spawnlp spawnlpe spawnv spawnve spawnvp spawnvpe` | `spawn_mode`, `spawn_mode_env`, `spawn_mode_path`, `spawn_mode_path_env` | `(i32 mode, str path, &$list[str] argv, Option[&..] env) -> $handle[Result[i32, OsError]]` | A | `mode` is `P_WAIT` (status), `P_NOWAIT` (pid), `P_DETACH`, `P_OVERLAY` (= exec) |
| `posix_spawn` / `posix_spawnp` | `posix_spawn`, `posix_spawnp` | `(str path, &$list[str] argv, &$map[str,str] env, PosixSpawnOpts opts) -> Result[u32, OsError]` | C | `PosixSpawnOpts { file_actions, setpgroup, resetids, setsid, setsigmask, setsigdef, scheduler }` |
| `system` | `system` | `(str command) -> $handle[Result[i32, OsError]]` | A | CLI-edge only; library code uses `Command` |
| `popen` / `_wrap_close` | `popen` | `(str cmd, str mode <- "r", i32 buffering <- -1) -> Result[PopenStream, OsError]` | C | `PopenStream` = text stream + `close() -> $handle[Result[i32, OsError]]` |
| `wait` / `waitpid` / `waitid` / `wait3` / `wait4` | `wait_any`, `waitpid`, `waitid`, `wait_any_rusage`, `waitpid_rusage` | `(u32 pid, i32 options <- 0) -> $handle[Result[(u32, WaitStatus), OsError]]`; `waitid(i32 idtype, u64 id, i32 options) -> $handle[Result[Option[WaitidResult], OsError]]` | A | |
| `WCOREDUMP WIFCONTINUED WIFSTOPPED WIFSIGNALED WIFEXITED WEXITSTATUS WSTOPSIG WTERMSIG` | same (lowercase) | `(WaitStatus s) -> bool|i32` | C | methods on `WaitStatus` |
| `waitstatus_to_exitcode` | `waitstatus_to_exitcode` | `(i32 status) -> Result[i32, OsError]` | C | |
| `nice` | `nice` | `(i32 inc) -> Result[i32, OsError]` | C | |
| `sched_yield` `sched_get_priority_min` `sched_get_priority_max` `sched_setscheduler` `sched_getscheduler` `sched_setparam` `sched_getparam` `sched_rr_get_interval` `sched_setaffinity` `sched_getaffinity` | same | alias to process affinity (`CpuMask`); `SchedParam { sched_priority }`; `sched_rr_get_interval -> Result[u64 ns, OsError]` | C | float seconds form `[float gate]` |
| `pidfd_open` | `pidfd_open` | `(u32 pid, i32 flags <- 0) -> Result[i32, OsError]` | C | Linux |
| `timerfd_create timerfd_settime timerfd_settime_ns timerfd_gettime timerfd_gettime_ns` | `timerfd_create`, `timerfd_settime_ns`, `timerfd_gettime_ns` | ns forms primary; float forms `[float gate]` | C | Linux |
| `eventfd eventfd_read eventfd_write` | same | `(u32 init, i32 flags <- 0) -> Result[i32, OsError]`; `eventfd_read(i32 fd) -> Result[u64, OsError]` | C | |
| `memfd_create` | `memfd_create` | `(str name, u32 flags <- MFD_CLOEXEC) -> Result[i32, OsError]` | C | |
| `chroot` `chdir` `fchdir` `getcwd` `getcwdb` | same | alias to fs `set_current_dir`/`current_dir`; `getcwdb -> $buf[u8]` | C | |
| `add_dll_directory` | `add_dll_directory` | `(str path) -> Result[DllDirectoryCookie, OsError]` | C | Windows; `DllDirectoryCookie.close()`; other OS: `ERR_OS_UNSUPPORTED_PLATFORM` |
| `startfile` | `startfile` | `(str path, str operation <- "open") -> Result[$void, OsError]` | C | Windows ShellExecute; macOS/Linux: `open`/`xdg-open` best-effort via process |
| `unshare setns` | `unshare`, `setns` | `(i32 flags) -> Result[$void, OsError]`; `(i32 fd, i32 nstype <- 0)` | C | `CLONE_*` consts; Linux; privileged |
| `plock` `lockf` | `plock`, `lockf` | `(i32 op)`; `(i32 fd, i32 cmd, u64 length) -> Result[$void, OsError]` | C | |

---

# 5. FILE-SYSTEM OPERATIONS

All signatures return `$handle[Result[T, OsError]]` (ASYNC, directory/file touching) unless `X = C`. `dir_fd` and `follow_symlinks` become `Option[i32] dir_fd <- $none`, `bool follow_symlinks <- true` trailing parameters; an unsupported combination returns `ERR_OS_UNSUPPORTED_PLATFORM`.

| Python | Vetra | Signature | X | Backed by fs |
| :--- | :--- | :--- | :-: | :--- |
| `access` | `access` | `(str path, i32 mode, Option[i32] dir_fd, bool effective_ids <- false, bool follow_symlinks <- true) -> bool` | A | `meta::allows` |
| `chmod` `fchmod` `lchmod` | same | `(str path, u32 mode, ...) -> Result[$void, OsError]` | A | `meta` |
| `chown` `fchown` `lchown` | same | `(str path, i32 uid, i32 gid, ...)` (`-1` = unchanged) | A | `ops::chown` |
| `chflags` `lchflags` | same | `(str path, u32 flags, bool follow_symlinks <- true)` | A | BSD/macOS |
| `link` | `link` | `(str src, str dst, Option[i32] src_dir_fd, Option[i32] dst_dir_fd, bool follow_symlinks <- true)` | A | `hard_link` |
| `listdir` | `listdir` | `(str path <- ".") -> $handle[Result[$list[str], OsError]]` | A | `read_dir` |
| `scandir` | `scandir` | `(str path <- ".") -> $handle[Result[ScandirIterator, OsError]]` | A | `read_dir`; class `DirEntry` Section 8 |
| `lstat` `stat` `fstat` | same | `(str path, Option[i32] dir_fd, bool follow_symlinks <- true) -> Result[StatResult, OsError]` | A | `meta` |
| `mkdir` `makedirs` | same | `(str path, u32 mode <- 0o777, bool exist_ok <- false)`; `makedirs` recursive | A | `create_dir_all` |
| `mkfifo` `mknod` `major` `minor` `makedev` | same | `mkfifo(str path, u32 mode <- 0o666)`; `mknod(str path, u32 mode, u64 device)`; `major(u64 dev) -> u32`, `minor`, `makedev(u32, u32) -> u64` | A/C | |
| `readlink` | `readlink` | `(str path) -> Result[str, OsError]` | A | `read_link` |
| `remove` `unlink` | same | `(str path)` | A | `remove_file` |
| `removedirs` | `removedirs` | `(str path) -> Result[$void, OsError]` | A | remove leaf then empty parents until error |
| `rmdir` | `rmdir` | `(str path)` | A | |
| `rename` `renames` `replace` | same | `(str src, str dst)`; `renames` creates/prunes intermediate dirs | A | `rename` |
| `symlink` | `symlink` | `(str src, str dst, bool target_is_directory <- false)` | A | |
| `truncate` `ftruncate` | same | `(str path, u64 length)` | A | |
| `sync` `fsync` `fdatasync` | same | `()`; `(i32 fd)` | A | |
| `utime` | `utime` | `(str path, Option[(u64, u64)] times_ns <- $none, bool follow_symlinks <- true)` | A | ns form; `[float gate]` second-float form |
| `walk` | `walk` | `(str top, bool topdown <- true, bool follow_symlinks <- false) -> $iter[WalkEntry]` | A | `WalkEntry { dirpath, dirnames, filenames }`; fs `Walker` |
| `fwalk` | `fwalk` | `(str top, bool topdown, bool follow_symlinks, Option[i32] dir_fd) -> $iter[FwalkEntry]` | A | adds `dirfd` |
| `statvfs` `fstatvfs` | same | `(str path) -> Result[StatvfsResult, OsError]` | A | `fs_info` |
| `getxattr setxattr removexattr listxattr` | same | `(str path, str attr) -> Result[$buf[u8], OsError]` ... | A | `meta` xattrs |
| `posix_fallocate posix_fadvise` | same | `(i32 fd, u64 offset, u64 length[, i32 advice])` | A | |
| `copy_file_range` `sendfile` `splice` | same | `(i32 src, i32 dst, u64 count, Option[u64] off_src, Option[u64] off_dst) -> Result[u64, OsError]` | A | io `copy` |
| `lockf` | see Section 4 | | | |
| `chdir fchdir` | see Section 4 | | | |
| `path-related: stat_float_times` (removed) | OOS | | | removed upstream |
| `get_blocking` `set_blocking` | same | `(i32 fd)`; `(i32 fd, bool blocking)` | C | |
| `get_inheritable` `set_inheritable` `get_handle_inheritable` `set_handle_inheritable` | same | `(i32 fd) -> Result[bool, OsError]` | C | handle forms Windows |

---

# 6. FILE-DESCRIPTOR OPERATIONS

| Python | Vetra | Signature | X | Notes |
| :--- | :--- | :--- | :-: | :--- |
| `open` | `open_fd` | `(str path, i32 flags, u32 mode <- 0o777, Option[i32] dir_fd) -> $handle[Result[i32, OsError]]` | A | named `open_fd` (the `open` name belongs to `$std::io::open`) |
| `close` `closerange` | same | `(i32 fd) -> Result[$void, OsError]`; `(i32 lo, i32 hi) -> void` | C | |
| `dup` `dup2` | `dup`, `dup_to` | `(i32 fd) -> Result[i32, OsError]`; `(i32 fd, i32 fd_new, bool inheritable <- true)` | C | |
| `fdopen` | `fdopen` | `(i32 fd, str mode <- "r", i32 buffering <- -1, Option[str] encoding) -> Result[TextIOWrapper, OsError]` | C | builds io stream over fd |
| `fileno` | see `FileIO.fileno` | | | |
| `lseek` | `lseek` | `(i32 fd, i64 pos, i32 how) -> Result[u64, OsError]` | C | |
| `read` `readv` `pread` `preadv` | same | `(i32 fd, u64 n) -> $handle[Result[$buf[u8], OsError]]` | A | |
| `write` `writev` `pwrite` `pwritev` | same | `(i32 fd, &$buf[u8] data) -> $handle[Result[u64, OsError]]` | A | |
| `pipe` `pipe2` | `pipe`, `pipe_flags` | `() -> Result[(i32, i32), OsError]`; `(i32 flags)` | C | |
| `fstat` `fsync` ... | see Section 5 | | | |
| `isatty` `ttyname` `openpty` | see Section 3 | | | |
| `tcgetpgrp` `tcsetpgrp` | same | `(i32 fd) -> Result[u32, OsError]`; `(i32 fd, u32 pgid)` | C | |
| `device_encoding` | `device_encoding` | `(i32 fd) -> Option[str]` | C | |
| `sendfile` etc. | see Section 5 | | | |
| `posix` extras | `posix.fspath`, `posix.scandir`, ... | identical to the `os` row | | `posix` is an alias namespace of the same functions with `bytes`-first spelling (Section 10) |

---

# 7. PATH FUNCTIONS (`$std::os::path`)

`style` is the trailing `PathStyle style <- native()`; arguments are `str` (a `$buf[u8]` overload exists for each pure-string function, suffix-free overload resolution).

| Python | Vetra | Signature | X | Notes |
| :--- | :--- | :--- | :-: | :--- |
| `abspath` | `abspath` | `(str p) -> str` | C | `join(cwd, p)` then `normpath` |
| `basename` / `dirname` | `basename`, `dirname` | `(str p) -> str` | C | |
| `commonpath` | `commonpath` | `(&$list[str] paths) -> Result[str, OsError]` | C | `ERR_OS_INVALID_ARGUMENT` on mixed abs/rel or empty |
| `commonprefix` | `commonprefix` | `(&$list[str] s) -> str` | C | char-wise, not component-wise |
| `exists` `lexists` | same | `(str p) -> $handle[bool]` | A | |
| `isfile isdir islink ismount isjunction isdevdrive isreserved` | same | `(str p) -> $handle[bool]`; `isabs`, `isreserved` COMPUTE | A/C | `isjunction`/`isdevdrive`/`isreserved` Windows semantics; false on Posix |
| `isabs` | `isabs` | `(str p) -> bool` | C | |
| `join` | `join` | `(str a, &$list[str] rest) -> str` | C | absolute segment resets |
| `normcase` / `normpath` | same | `(str p) -> str` | C | Windows: lowercase + `/` to `\` |
| `realpath` | `realpath` | `(str p, bool strict <- false) -> $handle[Result[str, OsError]]` | A | `strict = RealpathMode::AllowMissing` for `ALLOW_MISSING` |
| `relpath` | `relpath` | `(str p, Option[str] start <- $none) -> Result[str, OsError]` | C | Windows: different drives = error |
| `samefile` `sameopenfile` `samestat` | same | `(str a, str b) -> $handle[Result[bool, OsError]]`; `(i32 fa, i32 fb)`; `(&StatResult, &StatResult) -> bool` | A/C | |
| `split` | `split` | `(str p) -> (str, str)` | C | |
| `splitdrive` | `splitdrive` | `(str p) -> (str, str)` | C | Posix: `("", p)` |
| `splitext` | `splitext` | `(str p) -> (str, str)` | C | leading dots ignored |
| `splitroot` | `splitroot` | `(str p) -> (str, str, str)` | C | drive, root, tail |
| `expanduser` `expandvars` | same | `(str p) -> str` | C | env via `Environ`; `$name`, `${name}`, Windows `%name%` |
| `getsize` | `getsize` | `(str p) -> $handle[Result[u64, OsError]]` | A | |
| `getatime getmtime getctime` | same | `-> $handle[Result[u64 ns, OsError]]` | A | `_ns` result; `[float gate]` `getmtime_f64` |
| `getatime_ns ...` | `getatime_ns`, `getmtime_ns`, `getctime_ns` | alias of the ns forms | A | |
| `genericpath._unicode_isdir` etc. | | private, not exported | | |
| `nturl2path.url2pathname` | `urlpath::url2pathname` | `(str url_path) -> Result[str, OsError]` | C | `///C:/x` -> `C:\x`; `ERR_OS_INVALID_ARGUMENT` on bad drive |
| `nturl2path.pathname2url` | `urlpath::pathname2url` | `(str p) -> Result[str, OsError]` | C | percent-encoded |
| `PathLike` / `os.fspath` | `PathLike` trait | `$trait: PathLike { $fn:"fspath"() -> str; }` | C | implemented by `PathBuf`, `DirEntry`, `str` |

---

# 8. CLASSES

```vetra
$struct: StatResult {      # os.stat_result: all field names kept
    u32 st_mode; u64 st_ino; u64 st_dev; u64 st_nlink; u32 st_uid; u32 st_gid; u64 st_size;
    u64 st_atime_ns; u64 st_mtime_ns; u64 st_ctime_ns;                # integer ns primary
    u64 st_atime; u64 st_mtime; u64 st_ctime;                         # whole seconds; f64 forms behind float gate (st_atime_f64 ...)
    u64 st_blocks; u64 st_blksize; u64 st_rdev; u32 st_flags; u32 st_gen; u64 st_birthtime_ns;
    u32 st_file_attributes; u32 st_reparse_tag; u64 st_fstype;
    $fn:"index"(u32 i) -> u64;     # the 10-tuple view (mode ino dev nlink uid gid size atime mtime ctime)
}
$struct: StatvfsResult { u64 f_bsize; u64 f_frsize; u64 f_blocks; u64 f_bfree; u64 f_bavail; u64 f_files; u64 f_ffree; u64 f_favail; u64 f_flag; u64 f_namemax; u64 f_fsid; }
$struct: UnameResult { str sysname; str nodename; str release; str version; str machine; }
$struct: TerminalSize { u32 columns; u32 lines; }
$struct: TimesResult { u64 user; u64 system; u64 children_user; u64 children_system; u64 elapsed; }   # ticks
$struct: SchedParam { i32 sched_priority; }
$struct: WaitidResult { u32 si_pid; u32 si_uid; i32 si_signo; i32 si_status; i32 si_code; }
$class:  "WaitStatus" { $fn:"exited"() -> bool; $fn:"exit_status"() -> i32; $fn:"signaled"() -> bool; $fn:"term_signal"() -> i32; $fn:"stopped"() -> bool; $fn:"stop_signal"() -> i32; $fn:"continued"() -> bool; $fn:"core_dumped"() -> bool; }
$class:  "DirEntry" {      # os.DirEntry; implements PathLike
    $field: str name; $field: str path;
    $fn:"inode"() -> u64;  $fn:"is_dir"(bool follow_symlinks <- true) -> $handle[Result[bool, OsError]];  $fn:"is_file"(bool follow_symlinks <- true) -> $handle[Result[bool, OsError]];
    $fn:"is_symlink"() -> $handle[Result[bool, OsError]];  $fn:"is_junction"() -> $handle[Result[bool, OsError]];  $fn:"stat"(bool follow_symlinks <- true) -> $handle[Result[StatResult, OsError]];  $fn:"fspath"() -> str;
}
$class:  "ScandirIterator" { $fn:"next"() -> Result[Option[DirEntry], OsError]; $fn:"close"() -> void; }     # context-managed ($defer close)
$class:  "PopenStream" { $fn:"close"() -> $handle[Result[i32, OsError]]; $fn:"readline"() -> $handle[Result[str, OsError]]; $fn:"write"(str s) -> $handle[Result[u64, OsError]]; }
$class:  "WalkEntry" { $field: str dirpath; $field: $list[str] dirnames; $field: $list[str] filenames; }
$struct: PosixSpawnOpts { Option[$list[SpawnFileAction]] file_actions; Option[u32] setpgroup; bool resetids; bool setsid; Option[$set[i32]] setsigmask; Option[$set[i32]] setsigdef; Option[(i32, SchedParam)] scheduler; }
$enum:   SpawnFileAction : u8 { Open = 0, Close = 1, Dup2 = 2 }
```

---

# 9. ERROR MODEL

`OsError` wraps `Errc` (`E13000 + errno`, [`std-errors-library.md`](std-errors-library.md) Section 20.1) plus the filename(s) and a cause tag; Python `OSError` subclasses map to `Errc` predicates (`is_not_found()`, `is_exists()`, `is_permission()`, `is_would_block()`, ...). Python `os.error`, `posix.error` = `OsError`. Only conditions with no `Errc` get a library code:

```vetra
@error_band("E?????..E?????")   # PENDING: band not yet assigned in the registry
$enum: OsErrorKind : u16 {
    ERR_OS_OK                    = PENDING,
    ERR_OS_INVALID_ARGUMENT      = PENDING,   # `=` in env key, NUL in path, bad `mode`
    ERR_OS_NOT_PATHLIKE          = PENDING,   # fspath on a non-path value
    ERR_OS_UNSUPPORTED_PLATFORM  = PENDING,   # function/flag absent on this OS (replaces AttributeError / NotImplementedError)
    ERR_OS_FORK_UNSAFE           = PENDING,   # fork with live runtime threads
    ERR_OS_ENV_LOCKED            = PENDING,   # environ mutation while a spawn is capturing the block
    ERR_OS_PATH_MIXED_STYLE      = PENDING,   # commonpath/relpath across drives or abs+rel
}
```

---

# 10. DECISIONS (OUT OF SCOPE / PLATFORM ONLY / STUB)

| Item | Decision |
| :--- | :--- |
| `posix` module | alias namespace `$std::os::posix` re-exporting `$std::os` (no `str`/`bytes` duplication beyond `environb`); `posix.error` = `OsError`; Windows build: functions present, return `ERR_OS_UNSUPPORTED_PLATFORM` |
| `os.getcwdb`, `getenvb`, `environb`, `fsencode/fsdecode` | built (UTF-8 + surrogate-escape rule) |
| `os.startfile`, `add_dll_directory`, `P_DETACH`, `O_BINARY` family | Windows-native; non-Windows stub with `ERR_OS_UNSUPPORTED_PLATFORM` |
| `os.chflags`, `lchflags`, `lchmod`, `PRIO_DARWIN_*` | BSD/macOS native; Linux stub |
| `os.unshare`, `setns`, `pidfd_open`, `eventfd`, `timerfd`, `memfd_create`, `splice` | Linux native; others stub |
| `os.stat_float_times`, `os.spawn*` `P_*`-only legacy quirks | stat_float_times removed upstream: out of scope; spawn kept via `spawn_mode*` |
| `os.fork` | built but restricted (fork-safety rule); recommended replacement `$std::process::Command` |
| `os.environ` mutation visibility to children | applies to the next `spawn`/`exec`; concurrent mutation guarded (`ERR_OS_ENV_LOCKED`) |
| float-valued APIs | integer ns primary; `f64` forms behind the float gate |

---

# 11. EXAMPLES

```vetra eol
$var: Result[$list[str], OsError] names <- listdir("/etc").await()
$var: str p <- join("/usr", ["local", "bin"])            # "/usr/local/bin"
$var: (str, str) se <- splitext("a/b.tar.gz")            # ("a/b.tar", ".gz")
$var: str home <- expanduser("~/x")
$var: Result[StatResult, OsError] st <- stat("/etc/hosts").await()
```

# 12. TEST LIST

- Path functions: golden tables for `join normpath split splitext splitdrive splitroot commonpath commonprefix relpath normcase expandvars expanduser` on both `PathStyle` values.
- `environ`: set/get/remove/contains/len; `putenv` rejects `=` and NUL; child sees the change.
- `stat/lstat/scandir/walk/listdir/mkdir/makedirs/removedirs/renames` on a temp tree; `DirEntry` cached type matches `stat`.
- fd: `open_fd/read/write/lseek/dup/dup_to/pipe`; `set_blocking/get_blocking`; `set_inheritable`.
- Process: `posix_spawn`, `waitpid` + `WaitStatus`, `waitstatus_to_exitcode`, `exec` error path (`Errc::NoSuchFileOrDirectory`).
- Platform stubs return `ERR_OS_UNSUPPORTED_PLATFORM` with the exact name; every constant in Section 2 resolves (0 when absent).
- `nturl2path` round trip with drive letters and UNC.


## Real system calls (Linux x86_64)

`os_services/sys_linux.vtra` implements through `$sys_call` real Linux x86_64 calls: files (open, close, read, write, lseek, unlink, mkdir, rename, symlink, link, readlink, chmod, fsync, flock, pipe), memory (mmap, munmap, mprotect), processes (getpid, getppid, fork, execve, wait4, exit_group, kill), sockets (socket, bind, listen, connect, accept, sendto, recvfrom, shutdown, socketpair), time (`clock_gettime`, nanosleep), signals (rt_sigaction with default or ignore, rt_sigprocmask, raise) and `getrandom`. Results are a count or handle, or the negated errno. Every other target answers `ERR_OS_UNSUPPORTED_PLATFORM` through `os_sys_gate`. `fs` uses them for `fs_symlink`, `fs_hard_link`, `fs_read_link`, `fs_set_permissions`, `fs_sync_all` and `fs_lock`.


## Added constant tables (add-only)

Integer constants that were listed as missing names, added as data tables in the module (`$pub $module`, Linux values taken from a CPython 3.14 run on Linux, names as in the source module; names already defined elsewhere in the library tree were skipped).

| Table file | Source module | Constants added |
| :--- | :--- | :--- |
| `core/os_services/errno_codes.vtra` | errno | 131 |
| `core/os_services/os_flag_constants.vtra` | os | 43 |
| `core/os_services/signal_constants.vtra` | signal | 45 |
| `core/os_services/poll_constants.vtra` | select | 29 |
| `core/os_services/mmap_constants.vtra` | mmap | 35 |

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `os_services_container_proc_exit_encode` / `_decode` | record `proc_exit` | schema text `proc_exit`, version 1, then the fields in parameter order |
| `os_services_container_signal_record_encode` / `_decode` | record `signal_record` | schema text `signal_record`, version 1, then the fields in parameter order |
