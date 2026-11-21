# Fs module: interfaces and conventions

Facade `../fs.vtra`, parts in this folder. Import `$import: $stdlib::fs;` (compile with `--root stdlib=<vetra>/std/core`). Every part also imports on its own. Language level 1c. The only operating system access is the six intrinsics (`$sys_open`, `$sys_read`, `$sys_write`, `$sys_close`, `$sys_mmap`, `$sys_exit`) reached through the `io` module; the fs module adds the proc file system (`/proc/self/environ`) and `/dev/urandom` as ordinary files.

## Spelling of the document surface

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, FsError]` | `int64` status: count or 0, or the negated errno (`IO_E_*` of the io module); `FS_E_INVALID_PATH_ENCODING` (`0 - 1002`) and `IO_E_UNEXPECTED_EOF` have no errno; `FsError_kind_of(status)` gives the registered `FsErrorKind` code | payload enums and generics |
| `PathBuf`, `Path`, `PurePath` | a path is a `str`; every function takes the style as `uint64` (`PATH_POSIX` 0, `PATH_WINDOWS` 1, the `PathStyle` enum) and writes into caller storage `(&[uint8] out, &uint64 n)` | owned strings, classes |
| `$list[Component]`, `parts()`, `components()` | `Path_components(p, style, &[PathComp] out, &uint64 count)` with offsets into `p` | lists |
| `Option[T]` results | `bool` (found) and a `&str` view out parameter | `Option` |
| `File` | `IoFile` of the io module; `File_open(&IoFile, path, mode)` with the mode strings of 12.1 | classes |
| `$handle[...]` ASYNC results | synchronous calls returning the status | async rung (G8) |
| the OS layer | `FsBackend` (capability bits and function pointers); `FsBackend_native` is the intrinsic backend | a raw system call intrinsic: the native backend then fills the slots |
| `DirEntry`, `read_dir` lists | entry records in caller storage: a `FileType` byte, the name, a NUL (`fs_dirent_next` iterates) | lists |

## Backends and what each answers

| Operation | native backend (six intrinsics) | any backend with the capability |
| :--- | :--- | :--- |
| metadata | `stat` by probing: exists, directory or file (no size, mode or times) | full `FsStat` |
| mkdir, rmdir, unlink, rename | `IO_E_NOSYS` | the slot |
| directory listing | `IO_E_NOSYS` | the slot (`fs_parse_dirents64` decodes the bytes of `getdents64`) |
| atomic write | `IO_E_NOSYS` before anything is created | temp file, write, rename |
| create/open/read/write/copy/append files | works | works |
| temporary files | `fs_mkstemp` works (O_EXCL, mode 0600); `fs_mkdtemp` needs mkdir | |

`fs_stat_decode` decodes the 144 byte x86-64 `struct stat` and `fs_parse_dirents64` the `linux_dirent64` stream; both are checked against `stat` and `find` output by `diff_host.sh`.

## Rules visible to callers

* Paths follow section 5.2: POSIX separator `/`; Windows accepts `\` and `/` and emits `\`; absolute on Windows needs a prefix and a root; verbatim paths are never normalised; Windows comparisons ignore ASCII case. `Path_join` with an empty segment adds a trailing separator (as Rust and Python); `Path_parent` is lexical and returns the empty string for a single component and nothing for a root or prefix.
* `Path_normalize` drops the trailing separator and returns `.` for an empty relative result; a leading `//` on POSIX collapses to `/` (the platform defined meaning of two slashes is not modelled).
* `Path_lexically_relative` normalises both operands first and answers an empty result (`*n == 0`) when none exists.
* `fs_remove_dir_all` refuses `""`, `/`, `.`, `..` and paths that normalise to them; it never follows links.
* `fs_atomic_write` cannot `fsync` (no intrinsic): `fsync_file` and `fsync_dir` are accepted and ignored; the temp file is created `O_CREAT|O_EXCL|O_NOFOLLOW` with mode 0600 and the rename is the only publication step.

## Utilities

Parts `stat`, `cmp`, `input`, `lines`, `utility_errors` of this module (import `$import: $sc::fs;`). Modes are `uint64`; statuses are `int64` (0 success, negative = minus an `ERR_FS_UTILITY_*` value).

| Part | Exports |
| :--- | :--- |
| `stat` | all `ST_*`, `S_*`, `UF_*`, `SF_*`, `FILE_ATTRIBUTE_*`, `IO_REPARSE_TAG_*` constants; `s_imode`, `s_ifmt`, `s_is*`, `filemode(mode, out)` |
| `cmp` | `cmp_names_*` (newline separated name lists), `cmp_default_ignored`, `cmp_membership`, `cmp_bytes`, `cmp_signature_equal`, `cmp_shallow_decision`, `cmp_memo_get/put`, `cmp_clear_cache`; stubs `cmp_files`, `cmp_cmpfiles`, `cmp_dircmp_report` |
| `input` | fileinput state machine `inp_input/close/nextfile/line_read/get_lineno/get_filelineno/fileno/isfirstline/isstdin`; stub hooks |
| `lines` | linecache over in-memory text: `lines_span/count/getline`, cache bookkeeping `lines_cache_*`, `lines_clearcache`; stubs `lines_updatecache`, `lines_lazycache` |
| `utility_errors` | `ERR_FS_UTILITY_*` local values (band pending) |

Octal literals are not accepted by the bootstrap compiler, so mode constants are written in hex.
