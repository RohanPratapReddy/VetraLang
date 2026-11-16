# platform_info: gaps

| Item | Status |
| :--- | :--- |
| platform string, system_alias, os-release parser, family codes | done |
| architecture over header bytes, libc_ver glibc scan | done (musl scan not built) |
| uname, machine, node, release, system, version, processor, cpu_count | blocked: uname and file probes, string records; stubs return `ERR_PLATFORM_PROBE_FAILED` |
| runtime_build, runtime_compiler, runtime_version, runtime_branch/revision | blocked: sys_runtime link; stubs |
| mac_ver, win32_ver, win32_edition, win32_is_iot, java_ver, android_ver, ios_ver | done as empty results |
| refresh, caching | blocked: no probe cache without the probes |

Rigorous tests needed later: Mach-O and PE fixtures, 32 bit ELF, musl, os-release escapes, alias table rows.
