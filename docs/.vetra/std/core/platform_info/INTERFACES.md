# platform_info: interfaces

Facade `../platform_info.vtra`; import `$import: $sc::platform_info;` (`--root sc=<vetra>/std/core`; the part `probe` needs only `sys_runtime` and system calls, not the io module). Text goes to caller buffers (`&[uint8]`); functions return the length, or a negative status (`-1` short buffer; probe statuses are minus `ERR_PLATFORM_*`).

| Part | Exports |
| :--- | :--- |
| `text` | `OS_*` family codes, `platform_os_family`, `platform_string(system, release, machine, terse, out)`, `platform_system_alias` (result is system length shifted left 32 or release length), `platform_endianness`, `platform_runtime_implementation`, `platform_os_release_get`, `platform_os_release_pick`, `platform_put`, `platform_equal` |
| `binary` | `LINK_*`, `platform_architecture(header, &bits, &linkage)` (ELF, Mach-O, PE), `platform_bits_text`, `platform_linkage_text`, `platform_libc_glibc(bytes, &major, &minor)` |
| `probe` | host probes over uname(2), sched_getaffinity(2), /proc/cpuinfo, the runtime identity, the Darwin and Android version records and the empty off-platform records (see the header of probe.vtra) |
| `errors` | `ERR_PLATFORM_*` local values (band pending) |
