# platform_info: gaps

| Item | Status |
| :--- | :--- |
| platform string, system_alias, os-release parser, family codes | done |
| architecture over header bytes, libc_ver glibc scan | done (musl scan not built) |
| uname, machine, node, release, system, version | done: `platform_uname` and the field accessors over uname(2), cached, `platform_refresh` drops the cache; checked against `uname(1)` |
| processor, cpu_count | done: empty unless `deep` (the model line of `/proc/cpuinfo`); `platform_cpu_count` is the sched_getaffinity set, checked against `nproc` and `taskset` |
| runtime_version, runtime_compiler, runtime_build | done: version of sys_runtime, "vetra <version> [<platform tag>]", the hexversion as the build number; the build date is empty (the runtime image carries no build date) |
| runtime_branch, runtime_revision | not built: the runtime image carries no VCS metadata |
| mac_ver | done on the text of `SystemVersion.plist` (fixture tested); the live probe `platform_mac_ver_probe` answers `ERR_PLATFORM_UNSUPPORTED` off Darwin (host bound, no macOS host here) |
| android_ver | done on the text of `/system/build.prop` (release, api level, model; fixture tested); the live probe answers `ERR_PLATFORM_UNSUPPORTED` off Android (host bound) |
| win32_ver, win32_edition, win32_is_iot, ios_ver | empty records off their platform (the doc's rule); the Windows registry reads (`ProductName`, `EditionID`) and the Darwin sysctls for iOS are not built |
| java_ver | empty record by decision (no JVM, doc 3) |

Rigorous tests needed later: Mach-O and PE fixtures, 32 bit ELF, musl, os-release escapes, alias table rows.
