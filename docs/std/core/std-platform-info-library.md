# HOST & RUNTIME IDENTIFICATION LIBRARY ($std::platform_info)

- **NOTE**: Covers every public function, class and constant of Python `platform`, re-expressed with typed records instead of tuples. `$xxx` conventions apply.
- **NOTE (execution classes)**: all queries are `COMPUTE` after a first-use probe; probes that read files or run foreign calls (`/etc/os-release`, `uname`, registry, `sw_vers`) are `ASYNC` internally but cached, so the public accessors are `COMPUTE` returning cached values; `refresh()` re-probes (`ASYNC`).

---

## 1. Purpose and dependencies

Names and versions of the machine, operating system, libc and Vetra runtime. Dependencies: [`std-sys-runtime-library.md`](std-sys-runtime-library.md) (version, platform tag), [`std-fs-library.md`](std-fs-library.md) and [`std-io-library.md`](std-io-library.md) (probe files), [`std-clib-library.md`](std-clib-library.md) (`utsname`, `confstr`).

## 2. Types

```vetra
$struct: Uname {                       # platform.uname_result; also indexable by position in a $arr[str] view
    $field: str system;  $field: str node;  $field: str release;
    $field: str version; $field: str machine; $field: str processor;
    $fn:"as_array"() -> $arr[str];      # [system, node, release, version, machine, processor]
    $fn:"eq"(&Uname other) -> bool;
}
$struct: ArchInfo   { $field: str bits;       $field: str linkage; }                                   # architecture() -> ("64bit", "ELF")
$struct: LibcInfo   { $field: str lib;        $field: str version; }                                   # libc_ver()
$struct: MacVer     { $field: str release;    $field: (str, str, str) version_info; $field: str machine; }
$struct: WinVer     { $field: str release;    $field: str version; $field: str csd; $field: str ptype; }
$struct: JavaVer    { $field: str release;    $field: str vendor; $field: (str, str, str) vm_info; $field: (str, str, str) os_info; }
$struct: AndroidVer { $field: str release;    $field: u32 api_level; $field: str manufacturer; $field: str model; $field: str device; $field: bool is_emulator; }
$struct: IosVer     { $field: str system;     $field: str release; $field: str model; $field: bool is_simulator; }
$struct: PyBuild    { $field: str build_number; $field: str build_date; }                              # python_build()
```

## 3. Python-to-Vetra mapping

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `architecture(executable, bits, linkage)` | `architecture(Option[str] executable <- None, str bits <- "", str linkage <- "") -> ArchInfo` | probes the binary header (ELF, Mach-O, PE) when a path is given; default is the running binary |
| `machine()` | `machine() -> str` | `x86_64`, `aarch64`, `riscv64`, `AMD64`; empty if unknown |
| `node()` | `node() -> str` | network host name |
| `platform(aliased, terse)` | `platform(bool aliased <- false, bool terse <- false) -> str` | `"<system>-<release>-<machine>-..."` |
| `processor()` | `processor() -> str` | may be empty (Linux) |
| `python_build()` | `runtime_build() -> PyBuild` | Python name kept as alias `python_build` |
| `python_compiler()` | `runtime_compiler() -> str` | compiler id of the runtime image |
| `python_branch()` / `python_revision()` | `runtime_branch() -> str` / `runtime_revision() -> str` | VCS branch/commit of the runtime build |
| `python_implementation()` | `runtime_implementation() -> str` | `"vetra"` |
| `python_version()` | `runtime_version() -> str` | `"major.minor.micro"` |
| `python_version_tuple()` | `runtime_version_tuple() -> (str, str, str)` | |
| `release()` | `release() -> str` | kernel release |
| `system()` | `system() -> str` | `Linux`, `Darwin`, `Windows`, `FreeBSD`, ... |
| `system_alias(system, release, version)` | `system_alias(str system, str release, str version) -> (str, str, str)` | maps `SunOS 5.x` to `Solaris 2.x`, `Darwin` to `macOS` |
| `version()` | `version() -> str` | kernel build string |
| `uname()` | `uname() -> Uname` | cached; fields fall back to empty string |
| `uname_result` | `Uname` | fields `system node release version machine processor`; `processor` lazy |
| `libc_ver(executable, lib, version, chunksize)` | `libc_ver(Option[str] executable <- None, str lib <- "", str version <- "", u32 chunksize <- 16384) -> LibcInfo` | scans binary for `GLIBC_x.y` / `libc.so.x` |
| `mac_ver(release, versioninfo, machine)` | `mac_ver() -> MacVer` | empty fields off macOS |
| `win32_ver(release, version, csd, ptype)` | `win32_ver() -> WinVer` | empty fields off Windows |
| `win32_edition()` | `win32_edition() -> str` | `"Professional"`, `"Core"`, ... or empty |
| `win32_is_iot()` | `win32_is_iot() -> bool` | |
| `java_ver(...)` | out of scope | decision: no JVM; returns `JavaVer` with empty fields for source compatibility |
| `android_ver(...)` | `android_ver() -> AndroidVer` | empty fields off Android |
| `ios_ver(...)` | `ios_ver() -> IosVer` | empty fields off iOS |
| `freedesktop_os_release()` | `os_release() -> Result[$map[str, str], PlatformError]` | parses `/etc/os-release` then `/usr/lib/os-release`; `ERR_PLATFORM_OS_RELEASE_MISSING` |
| `invalidate_caches()` | `refresh() -> $handle[$void]` | drops cached probes |
| `DEV_NULL` / `_platform_cache` / `_syscmd_file` / `_node` / `_parse_release_file` | out of scope | removed or private |
| `python -m platform` front end | excluded | CLI part |

Additional typed helpers (Vetra-native, add-only): `os_family() -> OsFamily` (`$enum: OsFamily : u8 { Linux, Darwin, Windows, Bsd, Android, Ios, Wasi, Other }`), `cpu_count() -> u32` (alias of `available_parallelism`), `endianness() -> str`.

## 4. Platform notes

| Target | `system` | `release` source | `processor` |
| :--- | :--- | :--- | :--- |
| Linux | `Linux` | `uname.release` | empty (or `/proc/cpuinfo` model name when asked via `processor(deep <- true)`) |
| macOS | `Darwin` | `uname.release` | `arm` / `i386` |
| Windows | `Windows` | registry/`RtlGetVersion` (`10`, `11`, `2022Server`) | `CPU_ARCH` string |
| BSD | `FreeBSD` etc. | `uname.release` | `uname -p` |

## 5. Errors

Band `PENDING`, enum `PlatformError`: `ERR_PLATFORM_OS_RELEASE_MISSING`, `ERR_PLATFORM_PROBE_FAILED` (foreign probe returned an error), `ERR_PLATFORM_BINARY_UNREADABLE` (`architecture`/`libc_ver` target not readable), `ERR_PLATFORM_UNSUPPORTED` (query has no meaning on this target; usually not raised because empty fields are returned instead).

## 6. Example

```vetra
at $env:$path::$default <- "std.platform_info" get { "uname", "os_release" }
$var: Uname u <- uname();
$println("{} {} {}", u.system, u.release, u.machine);
$match os_release() { Ok(m) => $println(m.get("PRETTY_NAME")), Err(e) => $println("no os-release") }
```

## 7. Test list

1. `uname` fields non-empty (except `processor`) and equal to a direct `uname(2)` call on POSIX.
2. `platform(terse <- true)` is a prefix of the aliased form.
3. `system_alias` table: `SunOS`, `Darwin`, `Windows` rows.
4. `architecture` on ELF64, ELF32, Mach-O and PE fixtures.
5. `libc_ver` on a glibc and a musl fixture.
6. `os_release` parser: quoted values, comments, missing file fallback order.
7. Off-platform accessors (`mac_ver`, `win32_ver`) return empty records, not errors.
8. `refresh` re-reads changed `/etc/os-release` fixture.
