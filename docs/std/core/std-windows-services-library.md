# WINDOWS PLATFORM SERVICES LIBRARY ($std::windows_services)

- **NOTE**: Covers Python `winreg`, `msvcrt`, `winsound`, `_winapi` and `nt`. All names exist on every target so portable code compiles; off Windows every operation that needs the OS returns `ERR_WINSVC_NOT_WINDOWS` (stub), while the typed models, constants and pure helpers work everywhere (and are unit-testable on any host). `$xxx` conventions apply.
- **NOTE (execution classes)**: registry, file and device calls are `ASYNC` (`$handle[Result[...]]`) when they may block; console key reads (`getch` family) are `ASYNC` and park only the awaiting routine; `kbhit`, constants and models are `COMPUTE`.

---

## 1. Purpose and dependencies

Typed access to the Windows registry, CRT console/file-descriptor helpers, system sounds and the raw Win32 process/pipe/handle layer. Dependencies: [`std-native-ffi-library.md`](std-native-ffi-library.md) (handles, `wintypes`, `GetLastError`), [`std-io-library.md`](std-io-library.md), [`std-fs-library.md`](std-fs-library.md), [`std-process-library.md`](std-process-library.md).

Decision table:

| Module | Decision |
| :--- | :--- |
| `winreg` | typed model, real implementation on Windows, stub elsewhere; an in-memory `RegistryHive` fake (`MemoryRegistry`) for tests on every host |
| `msvcrt` | real on Windows, stub elsewhere; `getch` family also implemented over terminal raw mode on POSIX through `$std::unix_services` (`tty`) as portable fallback |
| `winsound` | real on Windows, stub elsewhere (`beep` falls back to terminal bell `\a` when `allow_bell_fallback` is set) |
| `_winapi` | real on Windows, stub elsewhere; documented because `subprocess`/`multiprocessing` build on it |
| `nt` | not a separate surface: on Windows `os` operations are those of [`os_services`](std-os-services-library.md); `nt`-only names listed in Section 6 |

## 2. `winreg`

### 2.1 Types

```vetra
$struct: RegKey {                                   # winreg.HKEYType (PyHKEY); owns the handle, closes on $drop
    $field: u64 handle;
    $fn:"close"() -> Result[$void, WinSvcError];
    $fn:"detach"() -> u64;                          # Detach(): returns handle, key no longer owned
    $fn:"is_open"() -> bool;                        # bool(); handle != 0
    $fn:"int"() -> u64;                             # int()
    # with-statement form: `$with` calls close on exit (__enter__/__exit__)
}
$enum: RegType : u32 { None = 0, Sz = 1, ExpandSz = 2, Binary = 3, Dword = 4, DwordBigEndian = 5, Link = 6, MultiSz = 7, ResourceList = 8, FullResourceDescriptor = 9, ResourceRequirementsList = 10, Qword = 11 }
$enum: RegValue { Str(str), ExpandStr(str), Bytes($arr[u8]), U32(u32), U64(u64), MultiStr($arr[str]), None }     # typed value, replaces (value, type) tuple
$struct: RegKeyInfo   { $field: u32 subkeys; $field: u32 values; $field: u64 last_write_ns_since_1601; }       # QueryInfoKey -> (n_subkeys, n_values, last_modified in 100 ns units)
$struct: RegValueEntry { $field: str name; $field: RegValue value; $field: RegType kind; }
```

### 2.2 Functions

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `CloseKey(hkey)` | `close_key(&mut RegKey k) -> Result[$void, WinSvcError]` | |
| `ConnectRegistry(computer_name, key)` | `connect_registry(Option[str] computer, PredefinedKey key) -> $handle[Result[RegKey, WinSvcError]]` | `ASYNC` (remote) |
| `CreateKey(key, sub_key)` | `create_key(&RegKey key, str sub_key) -> Result[RegKey, WinSvcError]` | |
| `CreateKeyEx(key, sub_key, reserved, access)` | `create_key_ex(&RegKey key, str sub_key, u32 access <- KEY_WRITE) -> Result[RegKey, WinSvcError]` | |
| `DeleteKey(key, sub_key)` / `DeleteKeyEx(key, sub_key, access, reserved)` | `delete_key(&RegKey, str) -> Result[$void, WinSvcError]` / `delete_key_ex(&RegKey, str, u32 access <- KEY_WOW64_64KEY) -> Result[$void, WinSvcError]` | |
| `DeleteValue(key, value)` | `delete_value(&RegKey, str name) -> Result[$void, WinSvcError]` | |
| `EnumKey(key, index)` | `enum_key(&RegKey, u32 index) -> Result[str, WinSvcError]` | `ERR_WINSVC_NO_MORE_ITEMS` ends enumeration; helper `subkeys(&RegKey) -> Result[$arr[str], WinSvcError]` |
| `EnumValue(key, index)` | `enum_value(&RegKey, u32 index) -> Result[RegValueEntry, WinSvcError]` | helper `values(&RegKey)` |
| `ExpandEnvironmentStrings(str)` | `expand_environment_strings(str s) -> Result[str, WinSvcError]` | pure-model version expands `%VAR%` from `$std::process` env on every host |
| `FlushKey(key)` | `flush_key(&RegKey) -> Result[$void, WinSvcError]` | |
| `LoadKey(key, sub_key, file_name)` | `load_key(&RegKey, str sub_key, str file) -> Result[$void, WinSvcError]` | needs `SeRestorePrivilege` (`ERR_WINSVC_PRIVILEGE`) |
| `OpenKey(key, sub_key, reserved, access)` / `OpenKeyEx` | `open_key(&RegKey key, str sub_key, u32 access <- KEY_READ) -> Result[RegKey, WinSvcError]` | `open_key_ex` alias |
| `QueryInfoKey(key)` | `query_info_key(&RegKey) -> Result[RegKeyInfo, WinSvcError]` | |
| `QueryValue(key, sub_key)` | `query_value(&RegKey, str sub_key) -> Result[str, WinSvcError]` | default value as string (legacy) |
| `QueryValueEx(key, value_name)` | `query_value_ex(&RegKey, str name) -> Result[RegValueEntry, WinSvcError]` | |
| `SaveKey(key, file_name)` | `save_key(&RegKey, str file) -> Result[$void, WinSvcError]` | |
| `SetValue(key, sub_key, type, value)` | `set_value(&RegKey, str sub_key, str value) -> Result[$void, WinSvcError]` | type fixed to `Sz` |
| `SetValueEx(key, value_name, reserved, type, value)` | `set_value_ex(&RegKey, str name, RegValue value) -> Result[$void, WinSvcError]` | type implied by the `RegValue` variant; `ERR_WINSVC_VALUE_TYPE_MISMATCH` for explicit `RegType` that conflicts (`set_value_typed(&RegKey, str, RegType, RegValue)`) |
| `DisableReflectionKey(key)` / `EnableReflectionKey(key)` / `QueryReflectionKey(key)` | `disable_reflection_key(&RegKey)` / `enable_reflection_key(&RegKey)` / `query_reflection_key(&RegKey) -> Result[bool, WinSvcError]` | 64-bit Windows only |
| `winreg.error` | `WinSvcError` | alias of `OSError`-class error |

### 2.3 Constants

`HKEY_CLASSES_ROOT HKEY_CURRENT_USER HKEY_LOCAL_MACHINE HKEY_USERS HKEY_PERFORMANCE_DATA HKEY_CURRENT_CONFIG HKEY_DYN_DATA` as `$enum: PredefinedKey : u64` (`0x80000000`...`0x80000006`); access: `KEY_ALL_ACCESS KEY_WRITE KEY_READ KEY_EXECUTE KEY_QUERY_VALUE KEY_SET_VALUE KEY_CREATE_SUB_KEY KEY_ENUMERATE_SUB_KEYS KEY_NOTIFY KEY_CREATE_LINK KEY_WOW64_64KEY KEY_WOW64_32KEY` (`u32`); types: `REG_BINARY REG_DWORD REG_DWORD_LITTLE_ENDIAN REG_DWORD_BIG_ENDIAN REG_EXPAND_SZ REG_LINK REG_MULTI_SZ REG_NONE REG_QWORD REG_QWORD_LITTLE_ENDIAN REG_RESOURCE_LIST REG_FULL_RESOURCE_DESCRIPTOR REG_RESOURCE_REQUIREMENTS_LIST REG_SZ`; options `REG_OPTION_*`, `REG_CREATED_NEW_KEY REG_OPENED_EXISTING_KEY REG_WHOLE_HIVE_VOLATILE REG_REFRESH_HIVE REG_NO_LAZY_FLUSH REG_NOTIFY_CHANGE_*`.

## 3. `msvcrt`

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `locking(fd, mode, nbytes)` | `locking(i32 fd, LockMode mode, i64 nbytes) -> Result[$void, WinSvcError]` | `LockMode`: `Unlock=0, Lock=1, NbLock=2, Rlck=3, NbRlck=4`; constants `LK_UNLCK LK_LOCK LK_NBLCK LK_RLCK LK_NBRLCK` |
| `setmode(fd, flags)` | `setmode(i32 fd, i32 flags) -> Result[i32, WinSvcError]` | `os.O_TEXT`/`os.O_BINARY` equivalents `O_TEXT O_BINARY` |
| `open_osfhandle(handle, flags)` | `open_osfhandle(u64 handle, i32 flags) -> Result[i32, WinSvcError]` | |
| `get_osfhandle(fd)` | `get_osfhandle(i32 fd) -> Result[u64, WinSvcError]` | |
| `kbhit()` | `kbhit() -> bool` | |
| `getch()` / `getwch()` | `getch() -> $handle[u8]` / `getwch() -> $handle[char]` | `ASYNC`; no echo |
| `getche()` / `getwche()` | `getche() -> $handle[u8]` / `getwche() -> $handle[char]` | echo |
| `putch(b)` / `putwch(c)` | `putch(u8) -> void` / `putwch(char) -> void` | |
| `ungetch(b)` / `ungetwch(c)` | `ungetch(u8) -> Result[$void, WinSvcError]` / `ungetwch(char) -> Result[$void, WinSvcError]` | one-slot pushback; `ERR_WINSVC_PUSHBACK_FULL` |
| `heapmin()` | `heapmin() -> Result[$void, WinSvcError]` | |
| `SetErrorMode(mode)` / `GetErrorMode()` | `set_error_mode(u32) -> u32` / `get_error_mode() -> u32` | constants `SEM_FAILCRITICALERRORS SEM_NOALIGNMENTFAULTEXCEPT SEM_NOGPFAULTERRORBOX SEM_NOOPENFILEERRORBOX` |
| `CRT_ASSEMBLY_VERSION` | `CRT_ASSEMBLY_VERSION` | `str` constant |
| `LIBRARIES_ASSEMBLY_NAME_PREFIX` / `CRT_ASSEMBLY_NAME` / `VC_ASSEMBLY_PUBLICKEYTOKEN` | same | `str` constants |

## 4. `winsound`

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `Beep(frequency, duration)` | `beep(u32 frequency, u32 duration_ms) -> $handle[Result[$void, WinSvcError]]` | 37..32767 Hz (`ERR_WINSVC_ARGUMENT_RANGE`) |
| `PlaySound(sound, flags)` | `play_sound(Option[SoundSource] sound, u32 flags) -> $handle[Result[$void, WinSvcError]]` | `SoundSource = File(str) | Alias(str) | Memory($arr[u8])`; `None` stops playback |
| `MessageBeep(type)` | `message_beep(u32 kind <- MB_OK) -> Result[$void, WinSvcError]` | |
| `SND_FILENAME SND_ALIAS SND_LOOP SND_MEMORY SND_PURGE SND_ASYNC SND_NODEFAULT SND_NOSTOP SND_NOWAIT SND_APPLICATION` | same | `u32` flags |
| `MB_ICONASTERISK MB_ICONEXCLAMATION MB_ICONHAND MB_ICONQUESTION MB_OK` | same | `u32` |

## 5. `_winapi` (stub + typed model)

| Group | Python names | Vetra names / signature |
| :--- | :--- | :--- |
| handles | `CloseHandle`, `DuplicateHandle`, `GetStdHandle`, `GetCurrentProcess`, `GetCurrentProcessId`? (via `os`), `OpenProcess` | `close_handle(u64) -> Result`, `duplicate_handle(u64 src_process, u64 handle, u64 target_process, u32 access, bool inherit, u32 options) -> Result[u64, WinSvcError]`, `get_std_handle(StdHandle) -> Result[u64, WinSvcError]`, `get_current_process() -> u64`, `open_process(u32 access, bool inherit, u32 pid) -> Result[u64, WinSvcError]` |
| processes | `CreateProcess`, `TerminateProcess`, `GetExitCodeProcess`, `ExitProcess`, `GetModuleFileName`, `GetVersion`, `GetACP`, `NeedCurrentDirectoryForExePath` | `create_process(Option[str] app, str cmdline, bool inherit, u32 flags, Option[$map[str,str]] env, Option[str] cwd, &StartupInfo si) -> Result[ProcessInfo, WinSvcError]`; `terminate_process(u64, u32) -> Result`; `exit_code(u64) -> Result[u32, WinSvcError]`; `exit_process(u32) -> !`; `module_file_name(u64 module) -> Result[str, WinSvcError]`; `get_version() -> u32`; `get_acp() -> u32`; `need_current_directory_for_exe_path(str) -> bool` |
| pipes/files | `CreatePipe`, `CreateNamedPipe`, `ConnectNamedPipe`, `PeekNamedPipe`, `SetNamedPipeHandleState`, `WaitNamedPipe`, `CreateFile`, `ReadFile`, `WriteFile`, `GetFileType` | `create_pipe(u32 size) -> Result[(u64, u64), WinSvcError]`; `create_named_pipe(str name, u32 open_mode, u32 pipe_mode, u32 max, u32 out_size, u32 in_size, u32 timeout) -> Result[u64, WinSvcError]`; `connect_named_pipe(u64, bool overlapped) -> Result[Option[Overlapped], WinSvcError]`; `peek_named_pipe(u64) -> Result[(u32, u32), WinSvcError]`; `read_file(u64, u32 size, bool overlapped) -> Result[(Value, u32), WinSvcError]`; `write_file(u64, $arr[u8], bool overlapped) -> Result[(Value, u32), WinSvcError]` etc. |
| waiting | `WaitForSingleObject`, `WaitForMultipleObjects`, `CreateEventW`, `SetEvent`, `ResetEvent`, `CreateMutex`? | `wait_for_single_object(u64, u32 ms) -> $handle[Result[WaitResult, WinSvcError]]`; `wait_for_multiple_objects($arr[u64], bool all, u32 ms) -> $handle[Result[WaitResult, WinSvcError]]` |
| other | `CreateJunction`, `LCMapStringEx`, `GetLongPathName`, `GetShortPathName`, `OpenFileMapping`, `MapViewOfFile`, `UnmapViewOfFile`, `VirtualQuerySize`, `CreateFileMapping`, `CopyFile2`, `BatchedWaitForMultipleObjects` | `create_junction(str src, str dst) -> Result`, `lc_map_string_ex(str locale, u32 flags, str src) -> Result[str, WinSvcError]`, `long_path_name(str)`, `short_path_name(str)`, `open_file_mapping(...)`, `map_view_of_file(...)`, `unmap_view_of_file(u64)`, `virtual_query_size(u64)`, `create_file_mapping(...)`, `copy_file2(str, str, u32)`, `batched_wait_for_multiple_objects($arr[u64], bool, u32)` |
| class | `Overlapped` | `$class: "Overlapped"`: field `event: u64`; `cancel() -> Result`, `get_result(bool wait) -> Result[(u32, u32), WinSvcError]`, `get_buffer() -> Option[$arr[u8]]` |
| constants | `STD_INPUT_HANDLE STD_OUTPUT_HANDLE STD_ERROR_HANDLE DUPLICATE_SAME_ACCESS DUPLICATE_CLOSE_SOURCE CREATE_NEW_CONSOLE CREATE_NEW_PROCESS_GROUP CREATE_NO_WINDOW DETACHED_PROCESS CREATE_DEFAULT_ERROR_MODE CREATE_BREAKAWAY_FROM_JOB STARTF_USESHOWWINDOW STARTF_USESTDHANDLES SW_HIDE INFINITE WAIT_OBJECT_0 WAIT_ABANDONED_0 WAIT_TIMEOUT ERROR_IO_PENDING ERROR_NETNAME_DELETED ERROR_NO_DATA ERROR_BROKEN_PIPE ERROR_MORE_DATA ERROR_OPERATION_ABORTED ERROR_SEM_TIMEOUT ERROR_PIPE_BUSY ERROR_PIPE_CONNECTED ERROR_ALREADY_EXISTS ERROR_ACCESS_DENIED ERROR_PRIVILEGE_NOT_HELD ERROR_INVALID_HANDLE ERROR_ALREADY_EXISTS ERROR_FILE_EXISTS FILE_FLAG_* PIPE_* NMPWAIT_WAIT_FOREVER PROCESS_ALL_ACCESS PROCESS_DUP_HANDLE GENERIC_READ GENERIC_WRITE OPEN_EXISTING OPEN_ALWAYS CREATE_NEW CREATE_ALWAYS NULL FILE_TYPE_* MEM_* PAGE_* SEC_* FILE_MAP_*` | `u32`/`u64` named constants of the same name |

Decision: `_winapi` is exposed only as `$std::windows_services::winapi` (private-by-convention); user code should use `process`, `io` and `fs`.

## 6. `nt`

On Windows `nt` is the implementation module of `os`. Decision: no duplicate surface. Every public `nt` name is bound to the [`os_services`](std-os-services-library.md) function of the same meaning (`stat`, `lstat`, `listdir`, `scandir`, `mkdir`, `rmdir`, `remove`, `unlink`, `rename`, `replace`, `getcwd`, `chdir`, `getpid`, `urandom`, `device_encoding`, `get_terminal_size`, `kill`, `system`, `symlink`, `readlink`, `link`, `chmod`, `utime`, `isatty`, `pipe`, `dup`, `dup2`, `open`, `close`, `read`, `write`, `lseek`, `fstat`, `ftruncate`, `fsync`, `truncate`, `umask`, `waitpid`, `startfile`, `add_dll_directory`, `cpu_count`, `putenv`, `unsetenv`, `terminal_size`, `uname`-less) and `nt`-only names below:

| Python (`nt`) | Vetra | Notes |
| :--- | :--- | :--- |
| `_getfullpathname(path)` / `_getfinalpathname(path)` / `_getvolumepathname(path)` / `_path_normpath` / `_path_isdir` / `_path_isfile` / `_path_islink` / `_path_isjunction` / `_path_exists` / `_path_splitroot` / `_path_isabs` | `full_path_name`, `final_path_name`, `volume_path_name`, `path_normpath`, `path_is_dir`, `path_is_file`, `path_is_link`, `path_is_junction`, `path_exists`, `path_split_root`, `path_is_abs` (all `str -> Result[...]` or `bool`) | used by `ntpath` in `os_services` |
| `_getdiskusage(path)` | `disk_usage(str path) -> Result[(u64, u64), WinSvcError]` | |
| `_getlogicaldrives()` / `_findfirstfile` / `_findnextfile` / `_findclose` | `logical_drives() -> u32` (bitmask) ; find helpers are folded into `os_services` scandir | |
| `_add_dll_directory` / `_remove_dll_directory` | `add_dll_directory(str) -> Result[DllDirectory, WinSvcError]` / `DllDirectory.close()` | |
| `_supports_virtual_terminal()` | `supports_virtual_terminal() -> bool` | |
| `_create_environ()` | `create_environ() -> $map[str, str]` | |
| `_isdevdrive(path)` / `_path_isdevdrive` | `is_dev_drive(str) -> Result[bool, WinSvcError]` | |
| `_exit` | `exit_now(i32) -> !` | |
| `stat_result` / `DirEntry` / `terminal_size` / `times_result` / `uname_result`-like records | typed records of `os_services` | not redefined |

## 7. Errors

Band `PENDING`, enum `WinSvcError`: `ERR_WINSVC_NOT_WINDOWS` (stub off Windows), `ERR_WINSVC_NO_MORE_ITEMS`, `ERR_WINSVC_KEY_NOT_FOUND`, `ERR_WINSVC_ACCESS_DENIED`, `ERR_WINSVC_PRIVILEGE`, `ERR_WINSVC_VALUE_TYPE_MISMATCH`, `ERR_WINSVC_VALUE_TOO_LARGE`, `ERR_WINSVC_ARGUMENT_RANGE`, `ERR_WINSVC_PUSHBACK_FULL`, `ERR_WINSVC_INVALID_HANDLE`, `ERR_WINSVC_TIMEOUT`, `ERR_WINSVC_IO_PENDING`, `ERR_WINSVC_OS` (carries the Win32 error code in the detail record, `win_error` mapping from `$std::native_ffi`).

## 8. Examples

```vetra
at $env:$path::$default <- "std.windows_services" get { "open_key", "query_value_ex", "HKEY_CURRENT_USER", "KEY_READ" }
$fn:"read_theme"(&RegKey root) -> Result[bool, WinSvcError] {
    $var: RegKey k <- open_key(root, "Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize", KEY_READ)?;
    $var: RegValueEntry e <- query_value_ex(&k, "AppsUseLightTheme")?;
    $match e.value { RegValue::U32(v) => $ret Ok(v == 1u), _ => $ret Err(WinSvcError::ERR_WINSVC_VALUE_TYPE_MISMATCH) }
}
```

```vetra
# portable test with the in-memory registry fake (runs on any host)
$var: MemoryRegistry r <- MemoryRegistry.new();
r.set_value_ex("HKCU\\Software\\App", "n", RegValue::U32(5u))?;
assert_eq(r.query_value_ex("HKCU\\Software\\App", "n")?.value, RegValue::U32(5u));
```

## 9. Test list

1. `RegValue`/`RegType` mapping for every type including `MultiSz` and `Qword`.
2. `MemoryRegistry` create/open/enum/delete/query-info, access flag checks.
3. `expand_environment_strings` with known and unknown variables.
4. Every stub returns `ERR_WINSVC_NOT_WINDOWS` off Windows; constants have the documented values.
5. `msvcrt` `ungetch` pushback of one value, second pushback error.
6. `locking` mode mapping; `setmode` flag constants.
7. `beep` range checks; `play_sound` flag combinations validated.
8. `_winapi` constants table equals the Win32 header values.
9. On Windows only: real registry round trip in a scratch key, named-pipe loopback, `Overlapped` result.
