# os_services: interfaces and conventions

Facade `../os_services.vtra`; import `$import: $sc::os_services;`. Parts: `consts`, `errors`, `path`, `proc`, `sys_linux`, `sys_files`, `sys_info`, `sys_paths` (host calls; results are a count or handle >= 0 or the negated Linux errno).

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `str` path in and out | `&[uint8]` in, caller `&[uint8]` out; result is the length, -1 when out is too small, other negatives are `-ERR_OS_*` | owned strings |
| `Result[T, OsError]` | `int64` status; `ERR_OS_*` values 0 to 6 are local (band pending) | payload enums, generics |
| `str` constants (`sep`, `pathsep`, ...) | functions `os_sep()` ... (`$const` accepts only integers and bool) | string constants |
| `environ` lookups | an environment block of `NAME=value` lines passed in | process access |
| u32/i32 types | `int64` / `uint64` | narrow ABI |

Functions: path `os_isabs basename_start dirname_len splitext_at splitroot_len normpath join commonprefix commonpath relpath expandvars expanduser normcase fsencode fsdecode path_next pathname2url url2pathname`; proc `os_wifexited wexitstatus wifsignaled wtermsig wifstopped wstopsig wifcontinued wcoredump waitstatus_to_exitcode major minor makedev tuple_index`; errors `os_stub_status os_function_names os_strerror`; records `StatResult StatvfsResult UnameResult TerminalSize TimesResult SchedParam WaitidResult`. Constants of Section 2 keep their names with Linux values.

## Container adapters

Part `container` (`os_services_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: proc_exit, signal_record. First two children: schema name (text) and version (uint 1).
