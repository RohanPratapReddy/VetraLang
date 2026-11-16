# FILE-SYSTEM UTILITIES STANDARD LIBRARY SPECIFICATION ($std::fs::utils)

- **NOTE**: Scope is the public variables/constants, functions and classes (with methods and attributes) of `stat`, `filecmp`, `fileinput`, `linecache`. Behaviour reference, idiomatic Vetra result.
- **NOTE (execution classes)**: mode-bit constants and predicates are `COMPUTE` (pure); anything that opens or reads files (`cmp`, `cmpfiles`, `dircmp` listing/compare, `FileInput` reads, `linecache` fills) is `ASYNC` and returns `$handle[Result[T, FsUtilsError]]`.
- **NOTE (float gate)**: no float is required; `stat` time fields are integer nanoseconds (see [`std-os-services-library.md`](std-os-services-library.md) `StatResult`).

## Table of contents

1. Purpose, dependencies, layout
2. `stat`: constants, predicates, `filemode`
3. `filecmp`: functions and `DirCmp`
4. `fileinput`: functions and `FileInput`
5. `linecache`: variables and functions
6. Error model
7. Decisions
8. Examples
9. Test list

---

# 1. PURPOSE, DEPENDENCIES, LAYOUT

| Sub-namespace | Python | Depends on |
| :--- | :--- | :--- |
| `$std::fs::utils::stat` | `stat` | none (pure) |
| `$std::fs::utils::cmp` | `filecmp` | `$std::fs` (read, `read_dir`), `$std::os` (`StatResult`) |
| `$std::fs::utils::input` | `fileinput` | `$std::fs`, `$std::io` (`BufRead`, `TextIOWrapper`), `$std::compress` (hooks) |
| `$std::fs::utils::lines` | `linecache` | `$std::fs`, `$std::io` |

Dependencies: [`std-fs-library.md`](std-fs-library.md), [`std-os-services-library.md`](std-os-services-library.md), [`std-io-library.md`](std-io-library.md), [`std-compress-library.md`](std-compress-library.md) (`hook_compressed`).

---

# 2. `stat` (`$std::fs::utils::stat`)

## 2.1 Constants

```vetra
# index constants of the 10-tuple view (StatResult::index)
ST_MODE ST_INO ST_DEV ST_NLINK ST_UID ST_GID ST_SIZE ST_ATIME ST_MTIME ST_CTIME          # u32 0..9
# file type bits
S_IFMT S_IFDIR S_IFCHR S_IFBLK S_IFREG S_IFIFO S_IFLNK S_IFSOCK S_IFDOOR S_IFPORT S_IFWHT   # u32; absent types are 0
# permission bits
S_ISUID S_ISGID S_ISVTX S_ENFMT
S_IRWXU S_IRUSR S_IWUSR S_IXUSR   S_IRWXG S_IRGRP S_IWGRP S_IXGRP   S_IRWXO S_IROTH S_IWOTH S_IXOTH   S_IREAD S_IWRITE S_IEXEC
# BSD/macOS flags
UF_SETTABLE UF_NODUMP UF_IMMUTABLE UF_APPEND UF_OPAQUE UF_NOUNLINK UF_COMPRESSED UF_TRACKED UF_DATAVAULT UF_HIDDEN
SF_SETTABLE SF_ARCHIVED SF_IMMUTABLE SF_APPEND SF_RESTRICTED SF_NOUNLINK SF_SNAPSHOT SF_FIRMLINK SF_DATALESS
# Windows attributes and reparse tags
FILE_ATTRIBUTE_ARCHIVE FILE_ATTRIBUTE_COMPRESSED FILE_ATTRIBUTE_DEVICE FILE_ATTRIBUTE_DIRECTORY FILE_ATTRIBUTE_ENCRYPTED FILE_ATTRIBUTE_HIDDEN
FILE_ATTRIBUTE_INTEGRITY_STREAM FILE_ATTRIBUTE_NORMAL FILE_ATTRIBUTE_NOT_CONTENT_INDEXED FILE_ATTRIBUTE_NO_SCRUB_DATA FILE_ATTRIBUTE_OFFLINE
FILE_ATTRIBUTE_READONLY FILE_ATTRIBUTE_REPARSE_POINT FILE_ATTRIBUTE_SPARSE_FILE FILE_ATTRIBUTE_SYSTEM FILE_ATTRIBUTE_TEMPORARY FILE_ATTRIBUTE_VIRTUAL
IO_REPARSE_TAG_SYMLINK IO_REPARSE_TAG_MOUNT_POINT IO_REPARSE_TAG_APPEXECLINK
```

Values follow the POSIX/Windows headers (`S_IFDIR = 0o040000`, `S_IFREG = 0o100000`, ...). Constants the target OS does not define are `0`.

## 2.2 Functions (all `COMPUTE`)

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `S_IMODE` | `s_imode` | `(u32 mode) -> u32` | permission bits only (`mode & 0o7777`) |
| `S_IFMT` (function) | `s_ifmt` | `(u32 mode) -> u32` | type bits (`mode & S_IFMT`); the constant keeps `S_IFMT` |
| `S_ISDIR S_ISCHR S_ISBLK S_ISREG S_ISFIFO S_ISLNK S_ISSOCK S_ISDOOR S_ISPORT S_ISWHT` | `s_isdir s_ischr s_isblk s_isreg s_isfifo s_islnk s_issock s_isdoor s_isport s_iswht` | `(u32 mode) -> bool` | door/port/whiteout always false where the OS has none |
| `filemode` | `filemode` | `(u32 mode) -> str` | `"-rwxr-xr-x"`, `"drwx------"`, setuid/sticky as `s`/`S`/`t`/`T` |

Convenience methods on `StatResult` (owned by os_services): `is_dir() is_file() is_symlink() imode() filemode()` call the functions above.

---

# 3. `filecmp` (`$std::fs::utils::cmp`)

```vetra
$const: $list[str] DEFAULT_IGNORES;       # ["RCS","CVS","tags",".git",".hg",".bzr","_darcs","__pycache__"]
$const: u64 BUFSIZE <- 8192;

$fn:"cmp"(str a, str b, bool shallow <- true) -> $handle[Result[bool, FsUtilsError]];            # ASYNC: shallow = (type, size, mtime_ns) signature equal => equal; else byte compare
$fn:"cmpfiles"(str a, str b, &$list[str] common, bool shallow <- true) -> $handle[Result[CmpFilesResult, FsUtilsError]];
$fn:"clear_cache"() -> void;               # COMPUTE: drops the (a, b, signatures) -> bool memo (bounded, 100 entries)
$struct: CmpFilesResult { $list[str] match; $list[str] mismatch; $list[str] errors; }
```

```vetra
$class: "DirCmp" {                          # filecmp.dircmp
    $field: str left;  $field: str right;  $field: $list[str] hide;  $field: $list[str] ignore;          # defaults: hide = [".", ".."], ignore = DEFAULT_IGNORES
    $fn:"new"(str a, str b, Option[$list[str]] ignore <- $none, Option[$list[str]] hide <- $none) -> DirCmp;       # COMPUTE, lazy
    # lazy attributes, each ASYNC on first use then cached; all `-> $handle[Result[T, FsUtilsError]]`
    $fn:"left_list"() -> $list[str];  $fn:"right_list"() -> $list[str];  $fn:"common"() -> $list[str];  $fn:"left_only"() -> $list[str];  $fn:"right_only"() -> $list[str];
    $fn:"common_dirs"() -> $list[str];  $fn:"common_files"() -> $list[str];  $fn:"common_funny"() -> $list[str];
    $fn:"same_files"() -> $list[str];  $fn:"diff_files"() -> $list[str];  $fn:"funny_files"() -> $list[str];
    $fn:"subdirs"() -> $map[str, DirCmp];
    # reports (write to a Writer; default stdout)
    $fn:"report"(Option[&mut Writer] out <- $none) -> $handle[Result[$void, FsUtilsError]];
    $fn:"report_partial_closure"(Option[&mut Writer] out <- $none) -> $handle[Result[$void, FsUtilsError]];     # this level + immediate subdirs
    $fn:"report_full_closure"(Option[&mut Writer] out <- $none) -> $handle[Result[$void, FsUtilsError]];        # recursive
}
```

- `common_funny` / `funny_files`: entries whose type differs between sides or that cannot be `stat`ed. The report text lines are byte-for-byte the reference format (`diff <a> <b>`, `Only in <dir> : [...]`, `Identical files : [...]`, `Differing files : [...]`, `Trouble with common files : [...]`, `Common subdirectories : [...]`, `Common funny cases : [...]`).
- Internal lazily built attribute tables of the reference are not exported.

---

# 4. `fileinput` (`$std::fs::utils::input`)

```vetra
$fn:"input"(Option[$list[str]] files <- $none, bool inplace <- false, str backup <- "", str mode <- "r", Option[OpenHook] openhook <- $none, Option[str] encoding <- $none, Option[str] errors <- $none) -> Result[$void, FsUtilsError];     # sets the process-global FileInput
$fn:"close"() -> $handle[Result[$void, FsUtilsError]];
$fn:"nextfile"() -> $handle[Result[$void, FsUtilsError]];
$fn:"filename"() -> Result[Option[str], FsUtilsError];     # ERR_FSU_NO_ACTIVE_INPUT when not active
$fn:"lineno"() -> Result[u64, FsUtilsError];               # cumulative
$fn:"filelineno"() -> Result[u64, FsUtilsError];           # within current file
$fn:"fileno"() -> Result[i32, FsUtilsError];               # -1 when no file open
$fn:"isfirstline"() -> Result[bool, FsUtilsError];
$fn:"isstdin"() -> Result[bool, FsUtilsError];
$fn:"hook_compressed"(str filename, str mode, Option[str] encoding <- $none, Option[str] errors <- $none) -> $handle[Result[$dyn BufRead, FsUtilsError]];    # by extension: .gz .bz2 .xz .zst via std-compress
$fn:"hook_encoded"(str encoding, str errors <- "strict") -> OpenHook;      # returns a hook closure
$typedef: OpenHook <- Fn[(str, str) -> $handle[Result[$dyn BufRead, FsUtilsError]]];
```

```vetra
$class: "FileInput" {                      # FileInput(files, inplace, backup, mode, openhook, encoding, errors); `files` empty or ["-"] = stdin
    $fn:"new"(Option[$list[str]] files <- $none, bool inplace <- false, str backup <- "", str mode <- "r", Option[OpenHook] openhook <- $none, Option[str] encoding <- $none, Option[str] errors <- $none) -> Result[FileInput, FsUtilsError];
    $fn:"readline"() -> $handle[Result[Option[str], FsUtilsError]];            # $none = exhausted
    $fn:"lines"() -> $iter[Result[str, FsUtilsError]];                         # __iter__/__next__
    $fn:"next"() -> $handle[Result[Option[str], FsUtilsError]];
    $fn:"close"() -> $handle[Result[$void, FsUtilsError]];                     # context-managed ($defer close)
    $fn:"nextfile"() -> $handle[Result[$void, FsUtilsError]];
    $fn:"filename"() -> Option[str];  $fn:"lineno"() -> u64;  $fn:"filelineno"() -> u64;  $fn:"fileno"() -> i32;  $fn:"isfirstline"() -> bool;  $fn:"isstdin"() -> bool;
}
```

- `inplace = true`: each file is renamed to `<name><backup>` (or a hidden temp when `backup` is empty, deleted at close); standard output is redirected to a new file of the original name for the loop body; restored on `close`/`nextfile`/error. `mode` other than `"r"` or `"rb"` returns `ERR_FSU_INVALID_ARGUMENT`. Inplace with stdin: `ERR_FSU_INPLACE_STDIN`.
- Python 3.10+ `encoding`/`errors` are keyword-only; they cannot be combined with `openhook` (`ERR_FSU_INVALID_ARGUMENT`).

---

# 5. `linecache` (`$std::fs::utils::lines`)

```vetra
$var: $map[str, LineCacheEntry] cache;      # module-level, process-wide, guarded by a `$std::sync` RwLock
$struct: LineCacheEntry { u64 size; Option[u64] mtime_ns; $list[str] lines; str fullname; Option[LazyLoader] lazy; }

$fn:"getline"(str filename, u64 lineno, Option[ModuleGlobals] module_globals <- $none) -> $handle[str];                    # "" for out of range (1-based)
$fn:"getlines"(str filename, Option[ModuleGlobals] module_globals <- $none) -> $handle[Result[$list[str], FsUtilsError]];  # [] on missing/undecodable per reference; the Result form exposes the cause
$fn:"clearcache"() -> void;                 # COMPUTE
$fn:"checkcache"(Option[str] filename <- $none) -> $handle[$void];                    # drop entries whose size or mtime changed
$fn:"updatecache"(str filename, Option[ModuleGlobals] module_globals <- $none) -> $handle[Result[$list[str], FsUtilsError]];
$fn:"lazycache"(str filename, ModuleGlobals module_globals) -> bool;                  # COMPUTE: registers a loader without I/O; true when added
$struct: ModuleGlobals { Option[str] name; Option[str] file; Option[$dyn SourceLoader] loader; }      # replaces the reference's `module_globals` dict: only __name__, __file__, __loader__ are read
```

Source decoding follows the source-encoding rule (UTF-8, or `# coding:` cookie if present, `tokenize.open` semantics from the lang-services library).

---

# 6. ERROR MODEL

`FsUtilsError` wraps `FsError` / `IoError` for I/O causes; library-specific codes:

```vetra
@error_band("E?????..E?????")   # PENDING: band not yet assigned in the registry
$enum: FsUtilsErrorKind : u16 {
    ERR_FSU_OK                = PENDING,
    ERR_FSU_INVALID_ARGUMENT  = PENDING,   # bad mode, openhook+encoding, empty cmp operand
    ERR_FSU_NO_ACTIVE_INPUT   = PENDING,   # fileinput.filename() etc. with no active input (RuntimeError)
    ERR_FSU_INPLACE_STDIN     = PENDING,   # inplace requested with stdin
    ERR_FSU_ALREADY_ACTIVE    = PENDING,   # fileinput.input() while a global input is active
    ERR_FSU_DECODE            = PENDING,   # linecache source not decodable
}
```

# 7. DECISIONS

| Item | Decision |
| :--- | :--- |
| `stat.S_IFDOOR/S_IFPORT/S_IFWHT` and their predicates | built; constants `0` and predicates false off Solaris/BSD |
| `stat` Windows `FILE_ATTRIBUTE_*`, `IO_REPARSE_TAG_*` | built everywhere (pure constants) |
| `S_ENFMT`, `S_IREAD/S_IWRITE/S_IEXEC` | built (legacy aliases) |
| `filecmp.dircmp` internal lazy method table | not exported |
| `filecmp.cmp` signature memo | built, bounded, shared with `clear_cache` |
| `fileinput` global `input()` state | built (single process-global instance; second `input()` while active is `ERR_FSU_ALREADY_ACTIVE`) |
| `fileinput` `openhook` closure type | needs closures; until closures land, `hook_compressed`/`hook_encoded` are provided as named hook constants and `OpenHook` stubbed (`ERR_FSU_INVALID_ARGUMENT` for user closures) |
| `linecache.cache` as plain dict | exposed read-only view; mutation only through the functions |
| `spwd`/`nis` (not this doc) | see [`std-unix-services-library.md`](std-unix-services-library.md) |

# 8. EXAMPLES

```vetra
$var: str m <- filemode(0o100755u32)                        # "-rwxr-xr-x"
$var: bool same <- cmp("a.bin", "b.bin", false).await().unwrap()
$var: DirCmp d <- DirCmp::new("old", "new")
d.report_full_closure().await().unwrap()
$var: str line <- getline("main.vtra", 10u).await()
```

# 9. TEST LIST

- `stat`: every predicate against hand-built modes for each type bit; `filemode` golden table including `s S t T`; constant values spot-checked against the host headers.
- `filecmp`: `cmp` shallow vs deep (same size/mtime different bytes), `cmpfiles` three buckets, `DirCmp` attributes on a fixture tree, report text golden, `clear_cache` effect.
- `fileinput`: multi-file lineno/filelineno/isfirstline, stdin `-`, `nextfile`, inplace with and without backup, `hook_compressed` for gz and bz2, error when inactive.
- `linecache`: `getline` bounds, `checkcache` after rewriting a file, `lazycache` loader invoked on first `getlines`, `clearcache`.
