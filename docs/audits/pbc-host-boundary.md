# pbc as the only host boundary: design and state (2026-12-17)

## Rule (owner)
Nothing outside pbc names an operating system, a system call number, a driver or a loader. compl, mvc, the executor, the jit interpreter, the kernels, vlib and the tools ask for a **host operation** by a portable name; pbc lowers it for the target (operating system x processor) or refuses it by name. The executor runs code asynchronously; interrupts and signals are resolved by the kernels, which ask pbc for the low-level action. Hard-coding grows in pbc only, and so does the attack surface; the rest has none.

## State today
- pbc already translates the Linux x86-64 system call numbers a program writes (`$sys_call(n, ...)`) per target (`compile/machine/os/*.vtra`: windows, windows_arm64, macos, freebsd, netbsd, openbsd, bsd_arm64, android_pie). The numbers are therefore the interface today, and the translation tables are incomplete.
- Outside pbc there are about 1170 `$sys_call(` uses in about 170 files (vlib 654 in 90 files, tools 363 in 64, vvm 128 in 8, compl 9, mvc 3; counted with grep on 2026-12-17). Each is a place that breaks the rule.
- The thread library (`vlib/_base/concurrency/execution/threads.vtra`) uses an assembly `clone` and `futex` (number 202): it cannot be translated number by number, which is why every `$par_for` program fails to build for aarch64/riscv64 Linux, macOS, the BSDs and aarch64 Windows (see `gpu-par-for-handoff.md`, section 9).

## The surface to build
A new VIR operation class **host** (one class byte value, free in the 64-bit VBF/DCVBF class space; the operation number is the second byte), each with a fixed signature, an error vocabulary and a per-target lowering in pbc:

| Group | Operations | Lowering examples |
|---|---|---|
| memory | map, unmap, protect, map_shared (create/open/size/map), page_size | mmap / VirtualAlloc, CreateFileMapping / mach_vm / shm |
| files | open, read, write, seek, close, stat, rename, remove, mkdir, list | open... / CreateFileW... |
| time | clock_ns, sleep_ns, wall_time | clock_gettime / QueryPerformanceCounter |
| threads | thread_spawn(entry, arg, stack), thread_join(handle, timeout), thread_id, yield, cpu_count, set_affinity, set_priority, set_name | clone+futex / pthread (libSystem) / CreateThread |
| waiting | word_wait(addr, expected, timeout), word_wake(addr, n) | futex / ulock_wait / WaitOnAddress / umtx / __thrsleep |
| processes | spawn(path, args, env, inherited handles), wait, kill, self_path, env_get, exit | fork+exec / posix_spawn / CreateProcess |
| loader | library_open, library_symbol, library_close (name list per target: libcuda.so.1, nvcuda.dll ...) | dlopen / LoadLibrary |
| signals and interrupts | handler_set, handler_clear, deliver | sigaction / SetUnhandledExceptionFilter / mach exceptions |
| random, console | random_bytes, write_console | getrandom / BCryptGenRandom |

Rules for the surface: a target without an operation answers a diagnostic that names the target and the operation (never a silent wrong lowering); the lowering is the only code that knows numbers, structures and library names; the container carries operations by name and signature, so a VBF can be moved between hosts and re-lowered (this is how the sealed re-materialization works already).

## Migration plan
1. (done) Make the existing translations safe: pbc crashed on x86_64-windows and x86_64-openbsd for every program (state slots of those back ends were inside the table of trap-stub addresses, trap kinds 7-9 overwrote them; FreeBSD's slot too). Slots moved to 160-184 of a 256-byte table in all back ends. Test: `tests/vdk/tools/pbc/host_targets.sh`.
2. Add the host class and the operations of `memory`, `files`, `time`, `waiting`, `threads`, `loader` to the reader, VIR, and the Linux x86-64 / aarch64 / riscv64 lowerings first (the numbers exist), then macOS, BSDs, Windows.
3. Give vlib one portable layer on top (`vlib/_base/os/host`), rewrite threads.vtra, the sync primitives, hw/gpu and par on it, then move the 654 calls of vlib file by file; compl/mvc/vvm/tools after.
4. A guard test: `grep` of `$sys_call(` / `$sys_` outside `vetra/vdk/tools/vetrac/pbc` must find nothing (allow-list shrinking to empty); run in the suites.
5. Kernels: interrupts and signals reach the kernels as host events; the kernels answer with host operations; the executor and the jit never lower anything themselves.

Open decisions for the owner: (a) the operation set above, (b) whether the portable names are language builtins (`$host_*`) or library functions that the reader recognises, (c) the order of targets after Linux.

## CI on other systems and processors (working since 2026-12-17)
`.github/workflows/targets.yml` writes the programs of `tests/vetrac/targets/*.vtra` once on Linux (compl and pbc bootstrapped from the seed with `.dmp/.scripts/vdk/tools/vcmd/build_compl.sh`, which is tracked now), then runs them on real hosts that receive only the programs: Linux x86-64, Linux ARM64 (native runner), Linux ARM64 / RISC-V 64 under qemu-user, Windows x86-64, macOS (Apple silicon and Intel), FreeBSD, NetBSD and OpenBSD x86-64 (virtual machines on the runner). Start it with `git push origin staging:refs/heads/ci/targets/all` (a plain push; groups `linux`, `windows`, `bsd`, `macos`, `seeds`, `linker`, `full` are `ci/targets/<group>`). MCU and other chip families have no runner: add a qemu-based job per family when emulators are chosen (qemu-system for Cortex-M, RISC-V 32, Xtensa, AVR via simavr, MSP430 via mspdebug/simulator).
Per-program files beside `NAME.vtra`: `NAME.rc` (wanted status), `NAME.out` (wanted output), `NAME.pending` (targets that cannot build it yet: shown as warnings; remove the target from the list when its lowering lands; every host-operation step must shrink these lists).
First full run: 8 of 8 programs pass on Windows, OpenBSD, FreeBSD, NetBSD, macOS and Linux ARM64 (exit_status included: those back ends crashed before the slot fix). Second full run (2026-12-17): 10 of 10 programs pass everywhere, `par_loop` and `gpu_loop` included, with no pending list. Off x86-64 Linux `par_range` runs the loop on the calling thread (same result, one piece) because pbc lowers no thread operation there; `par_gpu_run` answers "no driver" where the image has no loader (RISC-V, Windows, the BSDs, Android) and loads the driver through the loader on x86-64 and AArch64 Linux and macOS. Linux and Android read the environment from `/proc/self/environ` with the portable file calls, so those images stay static (qemu-user and the Android image have no loader on the runner). The remaining step for threads is the host operations in the plan above: spawn, join, word wait and wake, cpu count, lowered per target.
Known red jobs (older than this work): the seed chains on ARM64 and RISC-V 64: the scripts under `.dmp/.scripts/vdk/tools/vetrac/seed/*/{aarch64,riscv64}/LINUX/build.sh` still use the dotted folder names and a quoting error, so they cannot find `assemble.sh`.


## Host operations built (2026-12-17, commit 2810a3c48, CI run 50112971291)

Encoding: host operations are system call operations whose number lies in the band starting at 16384 (`HOST_*` in `pbc/shared/container/vir.vtra`), the same way the exception swap already used a number pbc resolves. No container change was needed; a separate class byte stays possible later. compl names them only as `$host_thread_start`, `$host_thread_exit`, `$host_wait`, `$host_wake`, `$host_cpu_mask`, `$host_thread_id`, `$host_yield` (`compl/bytecode/foreign.vtra`, `host_operation`). Lowerings: `x_host` (x86-64), `a_host` (AArch64), `rv_host` (RISC-V 64), each Linux only; every other target is refused by operation name (`host_refuse`, `shared/target_facts/targets.vtra`).

Semantics worth knowing: wait and wake use one flavour (shared, not private), because the end of a thread wakes the waiters of its id word in the shared flavour; the thread library and `sync` futex layer moved onto them. A new thread starts with the caller's registers, so the entry and its argument reach it in registers the kernel keeps; the new stack top must be 16 byte aligned.

Verified: `thread_join` and `par_loop` pass on x86-64, ARM64 (native and qemu), RISC-V 64 (qemu) and the Android image. Not done: macOS, Windows and the BSDs (`thread_join.pending`; `$par_for` runs on the calling thread there), thread naming, affinity and priority and sleeping still use raw system calls in `threads.vtra` (Linux numbers that the two Linux back ends translate), the remaining ~1170 raw `$sys_call(` outside pbc, and the guard test.
