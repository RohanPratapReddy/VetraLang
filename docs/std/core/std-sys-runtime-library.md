# INTERPRETER-RUNTIME INTROSPECTION & CONFIGURATION LIBRARY ($std::sys_runtime)

- **NOTE**: Covers the public variables, functions and classes of Python `sys`, `sysconfig`, `site`, `__main__` and `gc`, re-expressed for a compiled, ownership-based language. All conventions follow the **`$xxx`** standard; dunder forms are converted (`__main__` -> `$main`).
- **NOTE (execution classes)**: every accessor is `COMPUTE` (read of an immutable or atomically-updated process record) unless marked `ASYNC` (touches the filesystem or waits) or `SYNC-GATE` (changes process-global state).
- **NOTE (float gate)**: `float_info`, `float_repr_style` and `hash_info.hash_bits` are table-only until the float gate lands; their fields are defined here with integer representations and the `f64` fields are marked `[float gate]`.

---

## 1. Purpose, layout and dependencies

`$std::sys_runtime` exposes what the running Vetra program is (version, build, flags, limits, paths, hooks) and how it is configured. Vetra has no bytecode interpreter, no GIL and no tracing collector, so many Python names map to build-time constants, to registered subsystems, or to documented no-ops (Section 9).

| Sub-namespace | Python source | Role |
| :--- | :--- | :--- |
| `$std::sys_runtime::sys` | `sys` | version/limits/flags records, argv, streams, hooks, audit |
| `$std::sys_runtime::config` | `sysconfig` | build configuration variables, install schemes and paths |
| `$std::sys_runtime::site` | `site` | search-path assembly, user base, package directories |
| `$std::sys_runtime::main` | `__main__` | entry-module record and the entry guard |
| `$std::sys_runtime::gc` | `gc` | memory-reclamation control over `$std::memory_resources` |

Dependencies: [`std-hooks-library.md`](std-hooks-library.md) (exit/exception hooks), [`std-memory-resources-library.md`](std-memory-resources-library.md) (arenas, stats), [`std-io-library.md`](std-io-library.md) (`stdin`/`stdout`/`stderr`), [`std-fs-library.md`](std-fs-library.md) (paths), [`std-concurrency-library.md`](std-concurrency-library.md) (switch interval, thread info), [`std-exceptions-library.md`](std-exceptions-library.md).

## 2. Types

```vetra
$struct: VersionInfo   { $field: u16 major; $field: u16 minor; $field: u16 micro; $field: ReleaseLevel releaselevel; $field: u16 serial; }   # sys.version_info
$enum:   ReleaseLevel : u8 { Alpha = 0, Beta = 1, Candidate = 2, Final = 3 }
$struct: ImplementationInfo { $field: str name; $field: str cache_tag; $field: VersionInfo version; $field: u64 hexversion; $field: u16 abi_tag_major; }   # sys.implementation
$struct: IntInfo   { $field: u8 bits_per_digit; $field: u8 sizeof_digit; $field: i64 default_max_str_digits; $field: i64 str_digits_check_threshold; }   # sys.int_info
$struct: HashInfo  { $field: u8 width; $field: u64 modulus; $field: i64 inf; $field: i64 nan; $field: i64 imag; $field: str algorithm; $field: u8 hash_bits; $field: u8 seed_bits; $field: u8 cutoff; }   # sys.hash_info
$struct: FloatInfo { $field: f64 max; $field: i32 max_exp; $field: i32 max_10_exp; $field: f64 min; $field: i32 min_exp; $field: i32 min_10_exp; $field: i32 dig; $field: i32 mant_dig; $field: f64 epsilon; $field: i32 radix; $field: i32 rounds; }   # [float gate]
$struct: ThreadInfo { $field: str name; $field: Option[str] lock; $field: Option[str] version; }   # sys.thread_info: name = "pthread" | "nt" | "pthread-stubs" | "solaris"; lock = "semaphore" | "mutex+cond"
$struct: RuntimeFlags { $field: i8 debug; $field: i8 inspect; $field: i8 interactive; $field: i8 optimize; $field: i8 dont_write_bytecode; $field: i8 no_user_site; $field: i8 no_site; $field: i8 ignore_environment; $field: i8 verbose; $field: i8 bytes_warning; $field: i8 quiet; $field: i8 hash_randomization; $field: i8 isolated; $field: i8 dev_mode; $field: i8 utf8_mode; $field: i8 warn_default_encoding; $field: i8 safe_path; $field: i8 int_max_str_digits; $field: i8 gil; }   # sys.flags
$struct: UnraisableHookArgs { $field: *void exc_type; $field: Option[*void] exc_value; $field: Option[*void] exc_traceback; $field: Option[str] err_msg; $field: Option[*void] object; }
$struct: WindowsVersion { $field: u32 major; $field: u32 minor; $field: u32 build; $field: u32 platform; $field: str service_pack; $field: u16 service_pack_major; $field: u16 service_pack_minor; $field: u16 suite_mask; $field: u8 product_type; $field: (u32,u32,u32) platform_version; }
$struct: AsyncGenHooks { $field: Option[$fn] firstiter; $field: Option[$fn] finalizer; }
$struct: GcStats  { $field: u64 collections; $field: u64 collected; $field: u64 uncollectable; }
$struct: PathConfig { $field: str prefix; $field: str exec_prefix; $field: str base_prefix; $field: str base_exec_prefix; $field: str platlibdir; $field: str executable; $field: Option[str] pycache_prefix; }
```

## 3. `sys` mapping: variables

| Python | Vetra | Type | Notes |
| :--- | :--- | :--- | :--- |
| `abiflags` | `abi_flags` | `str` | POSIX build flag letters; empty on Windows |
| `api_version` | `api_version` | `u32` | native-extension ABI version of `$extern` boundary |
| `argv` | `argv` | `$arr[str]` | alias of `$std::process::args()` (copy); `argv[0]` is program path |
| `orig_argv` | `orig_argv` | `$arr[str]` | arguments before the runtime stripped its own options |
| `base_exec_prefix` / `base_prefix` / `exec_prefix` / `prefix` | `base_exec_prefix` ... | `str` | from `PathConfig`; differ from base inside a venv-like environment |
| `platlibdir` | `platlibdir` | `str` | `lib` or `lib64` |
| `builtin_module_names` | `builtin_module_names` | `$arr[str]` | modules linked into the runtime image (all `$std` core facades) |
| `stdlib_module_names` | `stdlib_module_names` | `$set[str]` | frozen set of every `$std` module name |
| `byteorder` | `byteorder` | `str` | `"little"` or `"big"`, build constant |
| `copyright` | `copyright` | `str` | runtime copyright text |
| `dont_write_bytecode` | `dont_write_artifacts` | `bool` | controls writing of cached `.vtra` build artifacts; Python name kept as alias |
| `executable` | `executable` | `str` | absolute path of the running binary (empty if unknown) |
| `flags` | `flags` | `RuntimeFlags` | read-only |
| `float_info` | `float_info` | `FloatInfo` | [float gate] |
| `float_repr_style` | `float_repr_style` | `str` | always `"short"` |
| `hash_info` | `hash_info` | `HashInfo` | from `$std::hash` default seed hasher |
| `hexversion` | `hexversion` | `u64` | `0xMMmmuuLS` packed like CPython |
| `implementation` | `implementation` | `ImplementationInfo` | `name = "vetra"` |
| `int_info` | `int_info` | `IntInfo` | digit size of the bigint |
| `maxsize` | `maxsize` | `i64` | `i64::MAX` on 64-bit targets, `i32::MAX` on 32-bit |
| `maxunicode` | `maxunicode` | `u32` | `0x10FFFF` |
| `meta_path` / `path_hooks` / `path_importer_cache` | owned by `$std::import_system` | | not duplicated; accessor functions `import_finders()` etc. are declared there |
| `modules` | `modules` | `$map[str, ModuleRef]` | read-only view of the loaded-module table of the import system |
| `path` | `search_path` | `$arr[str]` | module search path; `path` alias kept; mutated only through `search_path_insert`/`search_path_remove` (`SYNC-GATE`) |
| `platform` | `platform` | `str` | `"linux"`, `"darwin"`, `"win32"`, `"freebsd"`, `"android"`, `"ios"`, `"emscripten"` |
| `pycache_prefix` | `artifact_cache_prefix` | `Option[str]` | |
| `stdin` / `stdout` / `stderr` | `stdin()` / `stdout()` / `stderr()` | `Stream` handles | replaceable with `set_stdin/set_stdout/set_stderr` (`SYNC-GATE`) |
| `__stdin__` / `__stdout__` / `__stderr__` | `original_stdin()` / `original_stdout()` / `original_stderr()` | `Stream` | process handles at startup |
| `thread_info` | `thread_info` | `ThreadInfo` | |
| `version` | `version` | `str` | `"<major>.<minor>.<micro> (<build>) [<compiler>]"` |
| `version_info` | `version_info` | `VersionInfo` | compares with `cmp_version(a, b) -> i8` |
| `warnoptions` | `warn_options` | `$arr[str]` | consumed by diagnostics `warnings` filter setup |
| `_xoptions` | `x_options` | `$map[str, str]` | `-X` options |
| `ps1` / `ps2` | `prompt_primary` / `prompt_secondary` | `str` | owned by `$std::interactive_shell`; defined here only as keys |
| `tracebacklimit` | `traceback_limit` | `Option[i64]` | consumed by `$std::diagnostics` |
| `last_exc` / `last_type` / `last_value` / `last_traceback` | `last_exception()` | `Option[Error]` | last uncaught error in an interactive session; type/value/traceback are fields of the returned record |
| `monitoring` | `$std::profiling_inspection` | | decision: event monitoring is owned by profiling; not duplicated |

## 4. `sys` mapping: functions

| Python | Vetra signature | Class | Notes |
| :--- | :--- | :--- | :--- |
| `addaudithook(hook)` | `add_audit_hook($fn(str event, $arr[Value] args) -> void hook) -> Result[$void, SysRtError]` | `SYNC-GATE` | hooks cannot be removed; `ERR_SYSRT_AUDIT_HOOK_REJECTED` if a prior hook vetoes |
| `audit(event, *args)` | `audit(str event, $arr[Value] args) -> Result[$void, SysRtError]` | `COMPUTE` | runs hooks in registration order; a hook error aborts the audited action |
| `breakpointhook()` | `breakpoint_hook() -> void` | `COMPUTE` | calls the debug library entry (`$std::debug::break_here`), honoring the env override |
| `call_tracing(func, args)` | `call_tracing($fn(Args) -> R f, Args a) -> R` | `COMPUTE` | runs `f` with tracing enabled |
| `_clear_type_cache()` / `_clear_internal_caches()` | `clear_type_cache() -> void` | `SYNC-GATE` | clears interned-type lookup caches |
| `exception()` | `current_exception() -> Option[Error]` | `COMPUTE` | error being handled in the current `$catch` |
| `exc_info()` | `exc_info() -> (Option[ErrKind], Option[Error], Option[Traceback])` | `COMPUTE` | |
| `excepthook(type, value, tb)` | `except_hook(Error e) -> void` | `COMPUTE` | default prints diagnostic and traceback to `stderr`; replaced via `set_except_hook` |
| `__excepthook__` / `__displayhook__` / `__breakpointhook__` / `__unraisablehook__` | `default_except_hook` / `default_display_hook` / `default_breakpoint_hook` / `default_unraisable_hook` | | originals, always restorable |
| `displayhook(value)` | `display_hook(Value v) -> void` | `COMPUTE` | interactive shell result printer |
| `exit(arg=None)` | `exit(Value code <- 0) -> !` | `COMPUTE` | raises `$exit` unwinding; runs hooks; `str` code printed to `stderr` with status 1 |
| `getallocatedblocks()` | `allocated_blocks() -> u64` | `COMPUTE` | live allocation count from `$std::memory_resources` |
| `getdefaultencoding()` | `default_encoding() -> str` | `COMPUTE` | always `"utf-8"` |
| `getdlopenflags()` / `setdlopenflags(n)` | `dlopen_flags() -> i32` / `set_dlopen_flags(i32) -> void` | `COMPUTE`/`SYNC-GATE` | POSIX only; `RTLD_*` from `$std::native_ffi` |
| `getfilesystemencoding()` / `getfilesystemencodeerrors()` | `fs_encoding() -> str` / `fs_encode_errors() -> str` | `COMPUTE` | `"utf-8"` / `"surrogateescape"` (POSIX) or `"strict"` (Windows) |
| `getprofile()` / `setprofile(f)` | `get_profile() -> Option[$fn]` / `set_profile(Option[$fn]) -> void` | `COMPUTE`/`SYNC-GATE` | per-thread; backed by `$std::profiler` hook point |
| `gettrace()` / `settrace(f)` | `get_trace() -> Option[$fn]` / `set_trace(Option[$fn]) -> void` | same | backed by `$std::debug` trace hook |
| `getrecursionlimit()` / `setrecursionlimit(n)` | `recursion_limit() -> i64` / `set_recursion_limit(i64 n) -> Result[$void, SysRtError]` | `COMPUTE`/`SYNC-GATE` | `ERR_SYSRT_RECURSION_LIMIT_INVALID` if `n < 1` or below current depth; exceeding the limit is a stack-overflow panic |
| `getrefcount(obj)` | `ref_count(*void obj) -> u64` | `COMPUTE` | defined for `$rc`/`$arc` handles; owned values return `1` |
| `getsizeof(obj, default)` | `size_of_value(*void obj, Option[u64] default <- None) -> Result[u64, SysRtError]` | `COMPUTE` | shallow size; `ERR_SYSRT_SIZE_UNAVAILABLE` without default |
| `getswitchinterval()` / `setswitchinterval(s)` | `switch_interval() -> Duration` / `set_switch_interval(Duration) -> Result[$void, SysRtError]` | | scheduler quantum of `$std::routines`; `ERR_SYSRT_SWITCH_INTERVAL_INVALID` if zero |
| `getwindowsversion()` | `windows_version() -> Result[WindowsVersion, SysRtError]` | `COMPUTE` | `ERR_SYSRT_PLATFORM_ONLY` off Windows |
| `get_asyncgen_hooks()` / `set_asyncgen_hooks(first, final)` | `asyncgen_hooks() -> AsyncGenHooks` / `set_asyncgen_hooks(AsyncGenHooks) -> void` | | per-thread |
| `get_coroutine_origin_tracking_depth()` / `set_...(depth)` | `coroutine_origin_depth() -> u32` / `set_coroutine_origin_depth(u32) -> void` | | |
| `get_int_max_str_digits()` / `set_int_max_str_digits(n)` | `int_max_str_digits() -> i64` / `set_int_max_str_digits(i64) -> Result[$void, SysRtError]` | | `0` disables; values 1..639 rejected (`ERR_SYSRT_INT_DIGITS_INVALID`) |
| `intern(s)` | `intern(str s) -> str` | `COMPUTE` | returns the canonical interned copy |
| `is_finalizing()` | `is_finalizing() -> bool` | `COMPUTE` | true while exit hooks and drops run |
| `unraisablehook(args)` | `unraisable_hook(UnraisableHookArgs a) -> void` | | errors in `$drop`, callbacks |
| `_getframe(depth)` | `call_frame(u32 depth <- 0) -> Result[FrameInfo, SysRtError]` | `COMPUTE` | `FrameInfo` from `$std::profiling_inspection`; `ERR_SYSRT_FRAME_DEPTH` if too deep |
| `_current_frames()` / `_current_exceptions()` | `all_thread_frames() -> $map[ThreadId, FrameInfo]` | `COMPUTE` | |
| `activate_stack_trampoline` / `deactivate_stack_trampoline` / `is_stack_trampoline_active` | out of scope | | decision: CPython perf-map integration; Vetra emits perf maps through `$std::profiler` |
| `_is_gil_enabled()` | `gil_enabled() -> bool` | `COMPUTE` | always `false` |
| `getunicodeinternedsize()` | `interned_count() -> u64` | `COMPUTE` | |
| `is_remote_debug_enabled` / `remote_exec` | out of scope | | decision: attach-debugging belongs to `$std::debug` agent |
| `_debugmallocstats` / `_stats_*` | out of scope | | decision: interpreter-internal diagnostics |
| `exit` constants `SIGINT` handling | see `std-process-library.md` | | |

`except_hook`, `display_hook`, `unraisable_hook`, `breakpoint_hook` have setters `set_except_hook(Option[$fn(Error) -> void])` etc. (`SYNC-GATE`, `None` restores the default).

## 5. `sysconfig` mapping

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `get_config_var(name)` | `config_var(str name) -> Option[ConfigValue]` | `ConfigValue = Int(i64) | Text(str)`; table fixed at build |
| `get_config_vars(*args)` | `config_vars($arr[str] names <- []) -> $map[str, ConfigValue]` | empty list = every variable |
| `get_scheme_names()` | `scheme_names() -> $arr[str]` | `posix_prefix posix_home posix_user nt nt_user vetra_venv` |
| `get_default_scheme()` / `get_preferred_scheme(key)` | `default_scheme() -> str` / `preferred_scheme(str key) -> Result[str, SysRtError]` | `key` in `prefix home user` (`ERR_SYSRT_SCHEME_UNKNOWN`) |
| `get_path_names()` | `path_names() -> $arr[str]` | `stdlib platstdlib purelib platlib include platinclude scripts data` |
| `get_path(name, scheme, vars, expand)` | `config_path(str name, Option[str] scheme <- None, Option[$map[str,str]] vars <- None, bool expand <- true) -> Result[str, SysRtError]` | `ERR_SYSRT_PATH_NAME_UNKNOWN` |
| `get_paths(scheme, vars, expand)` | `config_paths(Option[str] scheme <- None, Option[$map[str,str]] vars <- None, bool expand <- true) -> Result[$map[str,str], SysRtError]` | |
| `get_python_version()` | `short_version() -> str` | `"<major>.<minor>"` |
| `get_platform()` | `platform_tag() -> str` | e.g. `linux-x86_64`, `win-amd64`, `macosx-14.0-arm64` |
| `is_python_build()` | `is_source_build() -> bool` | |
| `parse_config_h(fp, vars)` | `parse_config_header(&Stream fp, Option[$map[str, ConfigValue]] vars <- None) -> $handle[Result[$map[str, ConfigValue], SysRtError]]` | `ASYNC`; `#define NAME VALUE` / `#undef` lines |
| `get_config_h_filename()` | `config_header_path() -> Result[str, SysRtError]` | `ERR_SYSRT_CONFIG_FILE_MISSING` |
| `get_makefile_filename()` | `build_manifest_path() -> Result[str, SysRtError]` | build manifest path (workspace `registrar.pkg.yml`) |
| `_get_preferred_schemes` / `_main` / `_PREFIX` / `_BASE_PREFIX` / `_EXEC_PREFIX` | out of scope | private; command-line `python -m sysconfig` front end excluded |

Standard variable keys provided: `VERSION`, `ABIFLAGS`, `SOABI`, `EXT_SUFFIX`, `SHLIB_SUFFIX`, `LIBDIR`, `BINDIR`, `INCLUDEPY`, `prefix`, `exec_prefix`, `base`, `platbase`, `installed_base`, `py_version`, `py_version_short`, `abiflags`, `userbase`, `srcdir`, `CC`, `CFLAGS`, `LDFLAGS`, `MULTIARCH`, `HOST_GNU_TYPE`, `Py_GIL_DISABLED` (`= 1`), `WITH_DOC_STRINGS`.

## 6. `site` mapping

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `PREFIXES` | `prefixes` | `$arr[str]` |
| `ENABLE_USER_SITE` | `user_site_enabled` | `Option[bool]`; `None` = disabled for security reasons |
| `USER_SITE` / `USER_BASE` | `user_site` / `user_base` | `Option[str]` |
| `main()` | `site_main() -> $handle[Result[$void, SysRtError]]` | `ASYNC`; idempotent |
| `getsitepackages(prefixes)` | `site_packages(Option[$arr[str]] prefixes <- None) -> $arr[str]` | |
| `getuserbase()` / `getusersitepackages()` | `get_user_base() -> str` / `get_user_site() -> str` | |
| `addsitedir(sitedir, known_paths)` | `add_site_dir(str dir, Option[$set[str]] known <- None) -> $handle[Result[$set[str], SysRtError]]` | `ASYNC`; processes `*.pth` files (`ERR_SYSRT_PTH_LINE_INVALID` reported as warning, not abort) |
| `addsitepackages(known_paths, prefixes)` | `add_site_packages_all(Option[$set[str]] known <- None, Option[$arr[str]] prefixes <- None) -> $handle[$set[str]]` | `ASYNC` |
| `addusersitepackages(known_paths)` | `add_user_site_packages(Option[$set[str]] known <- None) -> $handle[$set[str]]` | `ASYNC` |
| `check_enableusersite()` | `check_user_site() -> Option[bool]` | `None` when uid != euid or gid != egid |
| `abs_paths()` / `removeduppaths()` / `makepath(*paths)` | `absolutize_search_path() -> void` / `dedupe_search_path() -> $set[str]` / `make_path($arr[str] parts) -> (str, str)` | |
| `venv(known_paths)` | `activate_environment(Option[$set[str]] known <- None) -> $handle[$set[str]]` | reads `vetra-env.cfg` next to the executable (owned by `$std::import_system`) |
| `execsitecustomize()` / `execusercustomize()` | `run_site_customize() -> $handle[$void]` / `run_user_customize() -> $handle[$void]` | decision: run only a signed `site_customize` package when sealing is on |
| `setcopyright` / `sethelper` / `enablerlcompleter` / `register_readline` | `$std::interactive_shell` | decision: owned by the shell library |
| `_script` / `_get_path` / `_getuserbase` | out of scope | private, command-line front end |

## 7. `__main__` mapping

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `__main__` module | `main_module() -> Option[ModuleRef]` | entry module record (name `"$main"`) |
| `if __name__ == "__main__":` | `$if $is_entry_module { ... }` | compile-time/boot-time guard; `module_name() == "$main"` is the runtime form |
| `__main__.py` in a directory/package | entry file of a `.vtra` package named `main.vtra` | run through the import system run helpers |
| `__main__.__file__` | `main_module().path` | |
| `__main__.__spec__` | `main_module().spec` | `None` when run by path |

## 8. `gc` mapping

Decision: Vetra reclaims by ownership, regions and `$rc`/`$arc` handles; there is no tracing collector. `gc` is a thin facade over `$std::memory_resources` so migrated code runs: generation counts are `1`, `collect` reclaims unreachable `$rc` cycles through the cycle breaker when the `cycle_collector` build option is on, otherwise returns `0`.

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `enable()` / `disable()` / `isenabled()` | `gc_enable` / `gc_disable` / `gc_is_enabled` | `() -> void` / `() -> void` / `() -> bool` | toggles the cycle breaker |
| `collect(generation=2)` | `gc_collect(u8 generation <- 2) -> Result[u64, SysRtError]` | `ERR_SYSRT_GC_GENERATION_INVALID` for > 2; returns freed object count |
| `set_debug(flags)` / `get_debug()` | `gc_set_debug(u32) -> void` / `gc_get_debug() -> u32` | |
| `get_objects(generation)` | `gc_objects(Option[u8] generation <- None) -> $arr[*void]` | only tracked `$rc` graph nodes |
| `get_stats()` | `gc_stats() -> $arr[GcStats]` | three entries |
| `set_threshold(t0, t1, t2)` / `get_threshold()` | `gc_set_threshold(u32, Option[u32], Option[u32]) -> void` / `gc_threshold() -> (u32, u32, u32)` | |
| `get_count()` | `gc_count() -> (u32, u32, u32)` | |
| `get_referrers(*objs)` / `get_referents(*objs)` | `gc_referrers($arr[*void]) -> $arr[*void]` / `gc_referents($arr[*void]) -> $arr[*void]` | debug builds only; `ERR_SYSRT_GC_DEBUG_ONLY` otherwise |
| `is_tracked(obj)` / `is_finalized(obj)` | `gc_is_tracked(*void) -> bool` / `gc_is_finalized(*void) -> bool` | |
| `freeze()` / `unfreeze()` / `get_freeze_count()` | `gc_freeze() -> void` / `gc_unfreeze() -> void` / `gc_freeze_count() -> u64` | |
| `garbage` | `gc_garbage` | `$arr[*void]`, always empty unless `DEBUG_SAVEALL` |
| `callbacks` | `gc_callbacks` | `$arr[$fn(str event, GcInfo) -> void]` |
| `DEBUG_STATS` / `DEBUG_COLLECTABLE` / `DEBUG_UNCOLLECTABLE` / `DEBUG_SAVEALL` / `DEBUG_LEAK` | same names | `u32` bit masks `1, 2, 4, 32, 38` |

## 9. Decisions (out of scope or platform-only)

| Item | Decision |
| :--- | :--- |
| Bytecode, frame objects, code-object introspection | `$std::lang_services` / `$std::profiling_inspection` |
| `sys.monitoring`, remote debugging, stack trampoline | owned by profiling/debug libraries; not duplicated |
| `getwindowsversion`, `winver`, `dllhandle` | present on all targets, `ERR_SYSRT_PLATFORM_ONLY` off Windows |
| `setdlopenflags` | POSIX only, `ERR_SYSRT_PLATFORM_ONLY` on Windows |
| Free-threading toggles (`_is_gil_enabled`) | constant `false` |
| `python -m sysconfig` / `python -m site` front ends | excluded (CLI parts out of scope) |

## 10. Errors

Band `PENDING` (request to registry; numbers unassigned). Enum `SysRtError`.

| Name | Meaning |
| :--- | :--- |
| `ERR_SYSRT_PLATFORM_ONLY` | API exists only on another platform |
| `ERR_SYSRT_RECURSION_LIMIT_INVALID` | limit below 1 or below current depth |
| `ERR_SYSRT_SWITCH_INTERVAL_INVALID` | zero or negative interval |
| `ERR_SYSRT_INT_DIGITS_INVALID` | digit limit in 1..639 or negative |
| `ERR_SYSRT_SIZE_UNAVAILABLE` | size query without default for unsized value |
| `ERR_SYSRT_FRAME_DEPTH` | requested frame deeper than the stack |
| `ERR_SYSRT_AUDIT_HOOK_REJECTED` | audit hook vetoed adding another hook or the audited event |
| `ERR_SYSRT_SCHEME_UNKNOWN` / `ERR_SYSRT_PATH_NAME_UNKNOWN` | unknown scheme or path key |
| `ERR_SYSRT_CONFIG_FILE_MISSING` | config header or manifest not found |
| `ERR_SYSRT_PTH_LINE_INVALID` | malformed `.pth` line (warning-class) |
| `ERR_SYSRT_GC_GENERATION_INVALID` / `ERR_SYSRT_GC_DEBUG_ONLY` | gc misuse or debug-only call |

## 11. Examples

```vetra
at $env:$path::$default <- "std.sys_runtime" get { "version_info", "recursion_limit", "set_recursion_limit", "config_path" }

$fn:"report"() -> Result[$void, SysRtError] {
    $var: VersionInfo v <- version_info();
    $println("vetra {}.{}.{}", v.major, v.minor, v.micro);
    set_recursion_limit(5000)?;
    $var: str lib <- config_path("stdlib", None, None, true)?;
    $println(lib);
    $ret Ok(());
}
```

```vetra
$fn:"on_boom"(Error e) -> void { $println("fatal: {}", e.message()); }
set_except_hook(Some(on_boom));
add_audit_hook($fn(str ev, $arr[Value] args) -> void { $if ev == "open" { $println("open audited"); } })?;
```

## 12. Test list

1. `version_info` fields match `version` text and `hexversion`; `cmp_version` ordering.
2. `maxsize`, `byteorder`, `maxunicode` constants per target.
3. `set_recursion_limit` accepted/rejected; deep recursion at limit panics cleanly.
4. Audit hooks fire in order; veto aborts the audited action.
5. Except/unraisable/display hook set and default restore.
6. `exit` code mapping (`0`, int, `str`) and hook execution order.
7. `int_max_str_digits` boundary values 0, 639, 640.
8. `config_vars` table keys present; `config_path` for every scheme and path name; unknown names error.
9. `parse_config_header` on `#define`/`#undef` samples.
10. `site_packages`, `.pth` processing (valid, comment, `import` line, bad line), user-site disabled when ids differ.
11. `gc_*` toggles, counts, freeze counters, error cases.
12. Platform-only calls return `ERR_SYSRT_PLATFORM_ONLY` on the wrong target.
