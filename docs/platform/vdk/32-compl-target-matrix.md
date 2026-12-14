# `compl` and the seeds: target matrix

Owner, 2026-12-05: "and also build seeds v0.0.0, v0.0.1, v0.0.2 and compl on these architectures as well x86_64 (Windows, MacOS, Linux, NetBSD,
OpenBSD, FreeBSD), ARM64 (Windows, MacOS, Linux, NetBSD, OpenBSD, FreeBSD, Android, IOS), RISC-V, SIMD AND VECTOR INSTRUCTIONS (x86_64, ARM64,
RISC-V, AMD-GPU, NVIDIA-GPU), Apple Silicon ... so on as well no testing and bootstrapping yet those tests and fixing and bootstrapping will be
done later just code first !!!"

`mvc` has its own matrix ([`28-mvc-target-matrix.md`](28-mvc-target-matrix.md)). The seed kit and lowering dictionary are in
[`16-seed-matrix-and-lowering-dictionary.md`](16-seed-matrix-and-lowering-dictionary.md).

Labels, used strictly: **run** (built and executed in a test), **bytes** (checked only as assembly or object bytes), **written** (source exists,
never built or run), **not written**. No emulator, cross toolchain run, device or foreign system is used on the development host, and none is
installed.

## 1. State on 2026-12-05

**First runs on GitHub runners** (`.github/workflows/targets.yml`, started by the coordinator; the rows and sections below that say a target
or a seed was never run were written before them, and this block holds over them for exactly what it lists):

| What | Result |
| :--- | :--- |
| the three programs of `tests/vetrac/targets`, compiler of 79c03f72b | passed: `x86_64-linux`, `aarch64-linux` (native runner and qemu), the `aarch64-android` image on an ARM64 Linux runner (not on Android), `riscv64-linux` (qemu), `x86_64-windows`, `x86_64-freebsd`, `x86_64-netbsd` |
| the same on `x86_64-openbsd`, OpenBSD 8.0 | **failed**, all three: `execve` answers "Invalid argument". Likely cause, read in `exec_elf.c`: the kernel refuses a loadable segment of size zero, which the data segment of a program without globals was; the segment now keeps 16 bytes |
| the same after that change (run 47550328152) | the images start; `arithmetic_calls` and `list_memory` **passed**; `text_output` **failed**: the expected status, nothing on standard output. It is the one program that writes. Cause, read in `exec_subr.c` (`vmcmd_map_pagedvn`) and `uvm_map.c` of the OpenBSD tree: where the processor cannot make code execute only, `copyin` refuses to read from an immutable executable segment of the program, whatever its read flag says, and `compl` placed text in the code segment. The constants now have a read only segment of their own, without execute permission (both processors; headers read with `llvm-readobj`; written, not run) |
| ARM64 seed chains v0.0.0, v0.0.1, v0.0.2 | reached their fixpoints on a native ARM64 runner (run 47546891525) |
| RISC-V 64 seed chains v0.0.0, v0.0.1, v0.0.2 | passed under qemu-user with cross `as` and `ld` on an x86-64 runner (same run); emulated only, not on hardware |

Three small programs say nothing about the rest of a target's calls.

| Target | `compl --target` name | `compl` back end | seeds v0.0.0, v0.0.1, v0.0.2 |
| :--- | :--- | :--- | :--- |
| x86-64 Linux | `x86_64-linux` | **run** | **run** |
| x86-64 Windows | `x86_64-windows` | **bytes** (section 13) | v0.0.1, v0.0.2 **bytes** (section 22; cross-emitted and PE32+ headers/imports/disassembly read on Linux, nothing run on Windows); v0.0.0 not written here |
| x86-64 macOS | `x86_64-macos` | **bytes** (section 14) | v0.0.1, v0.0.2 **bytes** (section 23; cross-emitted and Mach-O headers/binds/SHA-256 signatures/disassembly verified on Linux, nothing run on macOS); v0.0.0 not written |
| x86-64 FreeBSD | `x86_64-freebsd` | **bytes** (section 8) | **bytes** (section 20; assembled and headers/notes/disassembly read on Linux, nothing run on BSD) |
| x86-64 NetBSD | `x86_64-netbsd` | **bytes** (section 9) | **bytes** (section 20; assembled and headers/notes/disassembly read on Linux, nothing run on BSD) |
| x86-64 OpenBSD | `x86_64-openbsd` | **bytes** (section 10) | **bytes** (section 20; assembled and headers/notes/disassembly read on Linux, nothing run on BSD) |
| ARM64 Linux | `aarch64-linux` | **bytes** (section 5) | v0.0.0 **written**: the assembler seed assembles, nothing of it has run (section 6); v0.0.1, v0.0.2 **bytes** (section 6a), nothing run |
| ARM64 macOS (Apple Silicon) | `aarch64-macos` | **bytes** (section 14) | v0.0.1, v0.0.2 **bytes** (section 23; cross-emitted and Mach-O headers/binds/SHA-256 signatures/disassembly verified on Linux, nothing run on macOS); v0.0.0 not written |
| ARM64 Windows | `aarch64-windows` | **bytes** (section 15) | not written |
| ARM64 FreeBSD, NetBSD, OpenBSD | `aarch64-freebsd`, `aarch64-netbsd`, `aarch64-openbsd` | **bytes** (section 11) | **bytes** (section 21; assembled and headers/notes/pin-tables/disassembly read on Linux, nothing run on BSD) |
| ARM64 Android | `aarch64-android` | **bytes** (section 12) | not written |
| ARM64 iOS, device and simulator | `aarch64-ios`, `aarch64-ios-simulator` | **bytes** (section 16) | not written |
| RISC-V 64 Linux | `riscv64-linux` | **bytes** (section 7) | v0.0.0 **written**: the assembler seed assembles, nothing of it has run (section 6c); v0.0.1, v0.0.2 **bytes** (section 6b), nothing run |
| vector extensions: x86-64 (beyond what `compl` emits today), NEON/SVE, RVV | `riscv64-linux` (RVV 1.0) | RVV 1.0 **bytes** (section 7); x86-64 AVX/SVE not written | not written |
| NVIDIA GPU (PTX 7.8 / `sm_70`) | `nvptx64` (`nvptx64-nvidia-cuda`) | **written** (section 18; PTX text inspected, never run on a GPU) | not written |
| AMD GPU (GCN5 / `gfx900` AMDHSA ELF64) | `amdgcn` (`amdgcn-amd-amdhsa`) | **bytes** (section 19; ELF64 HSACO inspected with `llvm-readelf-21` and disassembled with `llvm-objdump-21 -d --mcpu=gfx900`, never run on a GPU) | not written |

Besides `x86_64/LINUX`, the seed folders hold tracked sources for `aarch64/LINUX` (sections 6 and 6a). The x86-64 Linux first stage holds the
emitters that its `--target=aarch64` and `--target=riscv64` use; the ARM64 seeds are built through the first of them.

## 2. What a new target needs

| Piece | Today | Needed per instruction set | Needed per system |
| :--- | :--- | :--- | :--- |
| back end from the intermediate code | one file, `machinecode/x86_64_linux.vtra`, and the dynamic linking of foreign symbols | encoder, instruction selection, frame layout, calls, atomics, traps with their reports | entry, exit, trap delivery |
| calls into the system | Linux x86-64 numbers, in the prelude and the libraries | the trap instruction | the numbers, or the system's library where numbers are not a stable interface (Windows, macOS, iOS, OpenBSD) |
| routines (task switching), threads | written for x86-64 Linux | the switch code | thread and wait calls |
| program image | ELF, static or with the dynamic loader | relocation kinds | PE/COFF, Mach-O, notes the BSDs require, signing where a system refuses unsigned images |
| foreign calls (`$extern`) | System V x86-64 | the C calling convention | the system's variant |
| seeds | assembler seed and two stages for x86-64 Linux | an assembler seed per instruction set | image format and entry of the seed |
| driver | refuses every other target by name | selection of the back end | default output form |

## 3. Order of writing

| Step | Target | Why here |
| :--- | :--- | :--- |
| 1 | ARM64 Linux | same image format and system call model as the built target; the new instruction set is the only unknown |
| 2 | RISC-V 64 Linux | as step 1 |
| 3 | x86-64 FreeBSD, NetBSD, OpenBSD | same instruction set; image notes and system interface differ |
| 4 | ARM64 FreeBSD, NetBSD, OpenBSD, Android | combines steps 1 and 3 |
| 5 | Windows x86-64, then ARM64 | new image format and system interface |
| 6 | macOS (x86-64, Apple Silicon), then iOS | new image format; signing and the system library |
| 7 | vector extensions of the three instruction sets | after the scalar back ends |
| 8 | AMD and NVIDIA GPU | instruction encodings and the GPU constructs that exist; a separate execution model |

Until a target's source is written its name stays refused. A target that is written moves to **written**, never further without a run.

## 4. Needed from the owner

| Need | For |
| :--- | :--- |
| a machine, runner or emulator job per target | anything beyond **written** |
| Apple developer identity and signing on a Mac | macOS and iOS images that will start |
| Android device or runner image and its toolkit terms | Android |
| vendor manuals that are not freely published, if any turn out to be required | GPU encodings |

## 5. ARM64 Linux as written

`machinecode/aarch64_linux.vtra`. No program it produced has been executed. What has been done: the encoder was read against the published
A64 encodings; the programs of `tests/vetrac/compl/lang` (without the refusal cases) were compiled with `--target=aarch64-linux` — 261 wrote
an image, 7 were refused by name (layout under kernel rules, two system calls without translation, one foreign symbol) — and their code
parts were decoded by the disassembler present on the host (`llvm-objdump-21`) without an unknown word. This is the **bytes** level: it says
the words are instructions, not that they compute the right results. The two short forms of `mmap` were added afterwards.

| Piece | Written |
| :--- | :--- |
| instructions | Armv8.0-A: integer, checked arithmetic with the x86-64 trap kinds and exit codes, division and shift rules, floats, conversions, loads and stores, copies, the 16-byte packed operations (NEON) |
| calls | between compiled functions: eight arguments in registers, the rest on the stack; not the platform's foreign calling convention |
| atomics | exclusive load and store loops, 32, 64 and 128 bits; counter of the generic timer |
| exceptions | handler records with stack pointer, frame pointer and landing address |
| system calls | the x86-64 numbers of the intermediate code translated; `open` flags, calls that exist only in their directory-relative form, `fork`, `clone`, `time` rewritten |
| image | static ELF, 64 KiB segment alignment |
| `@cfg` | `target_arch = "aarch64"`, `target_feature = "neon"` |

Added later, bytes only (a probe decoded by `llvm-objdump-21`), never run: `stat`, `fstat`, `lstat` and `newfstatat` give the program the
x86-64 layout (the fields of the generic `asm-generic/stat.h` layout are moved after the call); `epoll_create` is `epoll_create1(0)`;
`epoll_ctl` passes a 16-byte copy of the 12-byte event; `epoll_wait` is `epoll_pwait` without a mask into at most 64 events below the
stack pointer, packed into the buffer of the program (a bad buffer faults instead of returning `EFAULT`).

Added on 2026-12-05, **written, never run, and no word of it decoded**: `epoll_pwait` with a mask (as `epoll_wait`, the program's mask and its
size passed on, at most 64 events), and the packed operations numbered 256 and up other than the memory forms: lane read and write,
reductions, select, zip, the 16-byte operations and the byte mask over wider blocks (lanes one at a time in integer registers, no branch on
lane values, results built below the stack pointer).

`rt_sigaction`, **bytes** (a probe compiled and decoded, never run): the action is passed in a copy without `SA_RESTORER`, since the return
code a program names is x86-64 code; a handler with `SA_SIGINFO`, whose context has another layout here, stops the program at an undefined
instruction when it is installed. Gather, scatter and masked loads and stores are not refused: the full compiler lowers them lane by lane before
this back end (seen on 2026-12-05: `lang/simd_memory.vtra` compiles for `aarch64-linux`, with the compiler before this change too).

Foreign symbols (`$extern`), **bytes** (a probe compiled, its pieces decoded, the dynamic section and relocations read with the host's
tools; never run): the image names the loader `/lib/ld-linux-aarch64.so.1` and `libc.so.6`, `libm.so.6`, each symbol has an
`R_AARCH64_GLOB_DAT` relocation on a word of the record, loadable segments of the dynamic part are aligned to 64 KiB, and the C streams are
flushed before the process ends. For each symbol a piece of code moves the compiler's argument registers to the procedure call standard
(integers in `x0`.., floating values in `d0`.., narrow signed integers extended) and calls through that word. Limits as on x86-64 (at most
six scalar parameters, variadic arguments integers or pointers); a variadic function with a floating fixed parameter is refused. A 32-bit
float result is passed back with the whole register, as on x86-64.

Refused by name on this target: `$asm` blocks that are meant for it or name no target (compl assembles x86-64 instructions only; a block
with `$target <- "x86_64"` is left out of an ARM64 build), system calls that have no translation, sync regions that carry a target list.

Not examined: libraries, engines and kernels of the tree under this target; memory ordering of the library's lock-free code, which was written
for x86-64; thread creation. A `compl` that runs on ARM64 still targets x86-64 unless `--target=aarch64-linux` is given.

## 6. ARM64 Linux seed v0.0.0 as written

`vetra/vdk/tools/vetrac/seed/v_0_0_0/aarch64/LINUX/`. **Written, never run.** The assembler seed (`seed.s` with `lexer.inc`, `tables.inc`,
`decl.inc`, `stmt.inc`, `expr.inc`) follows the x86-64 seed function by function, in A64: the same language, a single pass that emits code,
a static ELF image. It was assembled on the x86-64 host with `llvm-mc-21` without errors or undefined symbols, and the instruction words it
emits were decoded one by one with the same tool. It has not been linked or executed.

| Piece | State |
| :--- | :--- |
| `seed.s` and parts | **written**; assembles |
| first stage | no copy: `build.sh` joins the x86-64 parts, which already hold the first stage's ARM64 emitter, and names `--target=aarch64` on every call |
| `build.sh` | **written**: seed, smoke program, first stage built by the seed and then by itself to a fixpoint, bytecode replay, one refusal; stops on any host that is not ARM64 Linux |
| differences from the x86-64 seed | a call with more than six arguments or parameters is refused (the x86-64 seed emits wrong code for it); tables have bounds checks; the output's segment is aligned to 64 KiB; a division by zero stops at `brk` |
| v0.0.1, v0.0.2 | **bytes** (section 6a) |

## 6a. ARM64 Linux seeds v0.0.1 and v0.0.2 as written

`seed/v_0_0_1/aarch64/LINUX/` and `seed/v_0_0_2/aarch64/LINUX/`. **No ARM64 program of either has been executed.** Neither folder holds a copy
of a front end: `assemble.sh` joins the one source from the x86-64 stage and the ARM64 parts, and `build.sh` (which stops on any host that is
not ARM64 Linux) runs the chain from the assembler seed to the fixpoint.

| Stage | How it is made |
| :--- | :--- |
| v0.0.1 | all parts of the x86-64 stage except its ELF writer and command line, the ARM64 word bodies of the first stage, `parts/a64.vtra` (instruction sequences) and `parts/a64_backend.vtra` (the operation stream replayed into A64). The front end still writes x86-64 bytes while it parses; they are discarded and the program is built from the stream alone |
| v0.0.2 | the front end, the word table's names and counts and the VBF writer and reader cut from the x86-64 source, the first stage's word bodies, `a64.vtra` and `parts/backend.vtra` |

On the x86-64 host both sources compile with the earlier stages; built there as x86-64 programs that write ARM64, each wrote images for its
smoke program and for its own source, `llvm-objdump-21` decodes their code without unknown words, and replaying the stream file gives the same
bytes. This is the **bytes** level and says nothing about what the code computes. Differences from the x86-64 stages: a zero divisor and the
signed quotient that does not fit stop at `brk`; in v0.0.2 a push into a full list, a pop from an empty one and an index outside the list's
page stop at `brk` (the x86-64 stage does not check); `--cpu` is not read; the loadable segment is aligned to 64 KiB.

## 6b. RISC-V 64 Linux seeds v0.0.1 and v0.0.2 as written

`seed/v_0_0_1/riscv64/LINUX/` and `seed/v_0_0_2/riscv64/LINUX/`, made and checked as section 6a describes for ARM64 (RV64I with M and A, no
compressed forms, ELF machine 243): both compile with the earlier stages, their cross builds on x86-64 wrote RISC-V images for the smoke
programs and their own sources, `llvm-objdump-21` decodes the code without unknown words, and stream replay gives the same bytes. **No RISC-V
program of either has been executed.** A zero divisor and the signed quotient that does not fit stop at `ebreak`. The two `build.sh` chains
start from the assembler seed of section 6c, or from a first stage given as their argument.

## 6c. RISC-V 64 Linux seed v0.0.0 as written

`seed/v_0_0_0/riscv64/LINUX/` (2026-12-05). **Written, never linked, never run.** `seed.s` with `lexer.inc`, `tables.inc`, `decl.inc`,
`stmt.inc` and `expr.inc` follows the ARM64 seed function by function in RV64I with M, without compressed forms. It was assembled with
`llvm-mc-21` without errors or undefined symbols, and the instruction words it emits were decoded with `llvm-objdump-21`; the host has no
RISC-V linker. Differences from the ARM64 seed: a call is `auipc` and `jalr`; a jump inside a function is one `jal` and is refused beyond one
megabyte; a condition is a `bnez` over such a jump; rotations are made of the base shifts; a constant that does not fit 32 bits is built byte
by byte; a field beyond byte 2040 of a structure is refused. `build.sh` assembles it with `as -march=rv64im -mno-relax` and links with
`ld --no-relax` (the global pointer is not set), builds the first stage with it and takes that to a fixpoint with `--target=riscv64`; it
stops on any other host.

## 7. RISC-V 64 Linux as written

`machinecode/riscv64_linux.vtra`. No program it produced has been executed. Encodings follow the unprivileged instruction set manual (RV64I
with M, A, F and D; no compressed forms). Of the 268 sources of `tests/vetrac/compl/lang` without the refusal cases, 257 wrote an image for
`--target=riscv64-linux` and the host's `llvm-mc-21` decoded the code part of each without an unknown word; 11 were refused (layout under
kernel rules, two 128-bit atomics, two uses of a system call without translation, one foreign symbol, one missing import, one routine
refused by the borrow rules). This is the **bytes** level. The x86-64 Linux output of the compiler with this back end was compared on
2026-12-05 over all 475 language test sources with that of the compiler built before it (4ab53dd01): 274 images identical, 201 refusals with
identical text, no difference.

| Piece | Written |
| :--- | :--- |
| instructions | integer, checked arithmetic with the x86-64 trap kinds and exit codes, division, shift and rotation rules, floats, comparisons, saturating and trapping conversions, square root, loads and stores, copies, packed vector operations (RVV 1.0, VLA strip-mining) |
| calls | between compiled functions: eight arguments in registers, the rest on the stack; not the platform's foreign calling convention |
| atomics | 32 and 64 bits: loads and stores between fences, `amoadd`, `amoswap`, compare and swap with the reserved pair; `rdtime`, `pause` |
| system calls | `asm-generic/unistd.h` numbers; calls that exist only in their directory-relative form, `renameat2`, `fork`, `clone`, `time` rewritten; `stat` results moved to the x86-64 layout |
| image | static ELF, machine 243, header flags for the double floating calling convention |
| `@cfg` | `target_arch = "riscv64"`; no `target_feature` is true |
| refused by name | foreign symbols, `$asm` blocks meant for the target or naming none, unknown packed opcodes, 128-bit atomics, `rt_sigaction`, epoll calls, other system calls without translation, sync regions with a target list |
| seeds | sections 6b and 6c |

Added on 2026-12-05, **bytes** (untested; never executed on hardware or emulator): **RVV 1.0** vector code generation for `VO_SIMD` and `VO_SIMDMASK` (`rv_gen_simd` in `machinecode/riscv64_linux.vtra`, with RVV lowering dispatch in `bytecode/dcvbf.vtra` gated on `target_rv`). Emits VLA strip-mining loops (`vsetvli`/`vsetivli`, `vle*.v`, `vse*.v`, `vadd.vv`, `vsub.vv`, `vand.vv`, `vor.vv`, `vxor.vv`, `vmul.vv`, `vmseq.vv`, `vmerge.vim`, `vmslt.vx`, `vmv.x.s`, `vred*.vs`, `vmsne.vi`, `vmerge.vvm`, `vsse*.v`, `vluxei*.v`, `vsoxei*.v`, `vsll.vi`) across 16–256 byte blocks (and 16–64 byte `movemask`), covering binary ops, `movemask`, lane read/write, reductions, select, zip, gather/scatter, and masked load/store. Every instruction encoding was checked with `llvm-mc-21 --assemble --show-encoding --triple=riscv64 --mattr=+v`, and all seven SIMD/vector tests (`simd_ops`, `simd_wide`, `simd_lanes`, `simd_blocks`, `simd_big`, `simd_memory`, `vectors`) compiled for `--target=riscv64-linux` and disassembled cleanly with `llvm-objdump-21 -d --mattr=+m,+a,+f,+d,+v` (zero `<unknown>` or `.word` instructions in code). `x86_64-linux` and `aarch64-linux` outputs for `simd_ops`, `simd_lanes`, and `simd_memory` remained byte-identical.

Not examined: as for ARM64 (section 5); unaligned accesses, which a system may emulate slowly or refuse.

## 8. FreeBSD x86-64 as written

`machinecode/freebsd.vtra`, over the x86-64 back end. **No program it produced has been executed.** Numbers, flags, errors and the state a
program starts in were taken from the headers and `exec_machdep.c` of release 14.1 of the FreeBSD source tree. Of the 268 sources of
`tests/vetrac/compl/lang` without the refusal cases, 258 write an image for `--target=x86_64-freebsd`; 10 are refused (layout under kernel
rules, three uses of a system call without translation, one assembled block that enters the kernel, one foreign symbol, one routine refused by
the borrow rules; the first count, 259, was taken before assembled blocks were checked). Parts of two images were
read with the host's `llvm-objdump-21` (header, entry, the error stub and its table, translated `mmap` calls).

| Piece | Written |
| :--- | :--- |
| image | static ELF with the system byte 9; no notes |
| entry | argument count and vector from the address in `rdi`, stack aligned |
| calls into the system | read, write, open, openat, close, lseek, mmap, mprotect, munmap, pread, pwrite, access, pipe, pipe2, sched_yield, dup, dup2, nanosleep, process and user identifiers, thread identifier (`thr_self`), exit, fsync, fdatasync, ftruncate, chdir, rename, mkdir, rmdir, unlink, readlink, chmod, fchmod, umask, clock_gettime (real time and monotonic), getrandom, socket, bind, listen, accept, connect, shutdown, fork, execve, wait4, kill |
| values | open and map flags translated at run time, an unknown flag or clock gives the invalid argument error; `socket` translates `AF_INET6` (10 -> 28) and refuses `SOCK_NONBLOCK`/`SOCK_CLOEXEC` and unknown domains/types (`-EINVAL`); `wait4` translates `WCONTINUED` (8 -> 4); `kill` translates Linux signals 0..31 to 4.4BSD signal numbers; errors returned as negative Linux numbers |
| `@cfg` | `target_os = "freebsd"`, `target_arch = "x86_64"` |
| refused by name | every other system call (stat family, directory entries, remaining socket calls, signal handlers, events, thread creation), foreign symbols, `$asm` blocks containing a system call instruction |
| not written | ARM64 FreeBSD, seeds, threads and routines that need thread creation, the dynamic image |

Added on 2026-12-06, **bytes** (untested: never executed on FreeBSD): `socket` (97), `connect` (98), `accept` (30), `shutdown` (134), `bind` (104), `listen` (106), `fork` (2), `execve` (59), `wait4` (7), and `kill` (37). Verified ELF headers and disassembly with `llvm-readelf-21` and `llvm-objdump-21`.

## 9. NetBSD x86-64 as written

`machinecode/netbsd.vtra`, as section 8 with the values of the netbsd-10 branch of the NetBSD source tree. **No program it produced has been
executed.** 258 of the 268 test sources write an image for `--target=x86_64-netbsd`, with the same ten refusals as FreeBSD; one image was read
with the host's tools (`readelf` shows the identity note, `llvm-objdump-21` a translated `mmap`).

| Piece | Written |
| :--- | :--- |
| image | static ELF with the identity note (version 10.0) |
| entry | argument count and vector from the record of argument strings whose address is in `rbx` |
| calls into the system | as FreeBSD, with `pipe2`; `getrandom` and the thread identifier (`_lwp_self`) are calls; the unused word before a file offset, and the offset of `mmap` as a seventh argument on the stack; `socket` (`__socket30`, 394, `AF_INET6` 10 -> 24), `connect` (98), `accept` (30), `shutdown` (134), `bind` (104), `listen` (106), `fork` (2, zeroing `rax` when `rdx != 0` in the child), `execve` (59), `wait4` (`__wait450`, 449, `WCONTINUED` 8 -> 0x10), `kill` (37) (added 2026-12-06, **bytes**, untested: never executed on NetBSD) |
| values | open and map flags translated at run time ("fixed without replacing" is refused), errors returned as negative Linux numbers |
| `@cfg` | `target_os = "netbsd"` |
| refused by name, not written | as FreeBSD; ARM64 NetBSD |

## 10. OpenBSD x86-64 as written

`machinecode/openbsd.vtra`, as section 8 with the values of the main branch of the OpenBSD source tree on 2026-12-05. **No program it
produced has been executed.** 258 of the 268 test sources write an image for `--target=x86_64-openbsd`, with the same ten refusals as FreeBSD.
In one image the identity note and the program headers were read with `readelf`, and all 60 system call instructions found by
`llvm-objdump-21` are covered by the pin table.

| Piece | Written |
| :--- | :--- |
| image | static ELF with the identity note, the table of system call places and numbers (`PT_OPENBSD_SYSCALLS`; a number used in several places is listed twice) and `PT_OPENBSD_NOBTCFI`, because `compl` writes no landing instructions for indirect branches; code, constants (read only, not executable, a segment of their own) and globals in three loadable segments |
| entry | as Linux, the stack aligned |
| calls into the system | as NetBSD without the unused offset words; `getrandom` is `getentropy` of at most 256 bytes; `fdatasync` is `fsync`; `socket` (97, `AF_INET6` 10 -> 24), `connect` (98), `accept` (30), `shutdown` (134), `bind` (104), `listen` (106), `fork` (2), `execve` (59), `wait4` (11, `WCONTINUED` 8 -> 8), `kill` (122) — all entered into `PT_OPENBSD_SYSCALLS` (added 2026-12-06, **bytes**, untested: never executed on OpenBSD; pin table coverage verified with `llvm-readelf-21` and `llvm-objdump-21`) |
| values | open and map flags translated at run time (direct input and output and "fixed without replacing" are refused; a stack mapping is marked as one), errors returned as negative Linux numbers |
| `@cfg` | `target_os = "openbsd"` |
| refused by name, not written | as FreeBSD; ARM64 OpenBSD |

OpenBSD changes these interfaces between releases without keeping the old ones; the table above holds for the sources named, not for a given
release.

The x86-64 Linux output of the compiler with the three BSD targets was compared over all 475 language test sources with that of 34d8d0525:
274 images identical, 201 refusals with identical text, no difference.

## 11. FreeBSD, NetBSD and OpenBSD on ARM64 as written

`machinecode/bsd_arm64.vtra` over the ARM64 back end, with the numbers, values and refusals of sections 8 to 10 and the ARM64 sources of the
same trees for the way into the kernel. **No program it produced has been executed.** 259 of the 268 test sources write an image for each of
the three targets (an assembled block meant for x86-64 is left out of an ARM64 build, so one more compiles than on x86-64). One image of each
was read with the host's `llvm-objdump-21` and `readelf` (entry, call instructions; for OpenBSD the error stub, a translated `mmap`, and all
60 call instructions covered by the pin table).

| System | Entry | Into the kernel |
| :--- | :--- | :--- |
| FreeBSD | argument count and vector at the address in `x0` | number in `x8`, `svc #0` |
| NetBSD | record of argument strings at the address in `x2` | `svc` with the number in the instruction |
| OpenBSD | as Linux | number in `x8`, `svc #0` followed by `dsb nsh` and `isb`; the instruction is in the pin table |

A failed call sets the carry flag on all three; the positive number is turned into the negative Linux one. Images are static, as on x86-64.
Added on 2026-12-06, **bytes** (untested: never executed on ARM64 BSD): `socket`, `connect`, `accept`, `shutdown`, `bind`, `listen`, `fork` (with NetBSD `x1 != 0` child return zeroing), `execve`, `wait4`, and `kill` across `aarch64-freebsd`, `aarch64-netbsd`, and `aarch64-openbsd` (with full `PT_OPENBSD_SYSCALLS` pin table coverage verified via `llvm-readelf-21` and `llvm-objdump-21`).
The ARM64 Linux output of the compiler with these targets is identical to that of the one before them over the 268 sources (260 images, 8
refusals on both sides).

## 12. Android on ARM64 as written

`--target=aarch64-android`. **Never run on a device.** An Android system runs the Linux kernel, so the static image and the system calls are
those of `aarch64-linux`: one sample compiled for both targets gave identical bytes. What differs: `target_os = "android"` in `@cfg`, and
foreign symbols are refused, because Android's dynamic loader takes position independent programs only and `compl` writes none. Not written:
position independent output, the loader path and libraries of the system, application packages. Packaging and installing an application needs
the Android toolkit and a signing key, which are the owner's to provide; which system calls a device's policy allows an application was not
examined.

The x86-64 Linux output of the compiler with the targets of sections 8 to 12 was compared over all 475 language test sources with that of
34d8d0525: 274 images identical, 201 refusals with identical text, no difference.

Not written after this: Windows (x86-64, ARM64), macOS on both processors, iOS, the vector extensions, the GPU targets, a RISC-V assembler
seed (written since, section 6c), and seeds for the BSDs of sections 8 to 11. Android needs no seed sources of its own: the image and the
calls into the kernel are those of ARM64 Linux, so the seeds of sections 6 and 6a are the ones; assembling and linking them for a device,
and a scratch folder named in `TMPDIR`, are for whoever has the Android toolkit. Nothing of this has run on Android.

Written since that list: Windows (sections 13 and 15), macOS (section 14), iOS (section 16).

Foreign symbols, written since (`machinecode/android_pie.vtra`, **bytes**): a program that has them is written as a position independent
executable for `/system/bin/linker64` with `libc.so` and `libm.so`, a relative relocation for every stored address, the constants in a
segment of their own that the loader writes and then makes read only, and the program header entry and section headers the loader asks for
(read in the sources of Android's loader). A program without foreign symbols stays the static image. One probe with four foreign functions
was compiled and its headers, dynamic section and relocations read with `llvm-readelf-21`; it has not been loaded by any loader. This holds
over the sentences above that say foreign symbols are refused and no position independent output is written.

## 13. Windows x86-64 as written

`machinecode/windows.vtra`, over the x86-64 back end (2026-12-05). **No program it produced has been executed, and no Windows system has loaded
an image.** Constants were taken from the mingw-w64 headers. What has been read with the host's `llvm-objdump-21`: the headers, the data
directories and the import tables of one image, its entry code and the calls of one routine into the import address table.

| Piece | Written |
| :--- | :--- |
| image | PE32+, console subsystem, fixed base `0x400000`, relocations stripped, no unwind tables; one page of headers, then code, import tables and constants (never writable), then globals (never executable) |
| calls into the system | no kernel calls: routines over `kernel32.dll` and `bcrypt.dll` for the calls with the x86-64 Linux numbers of read, write, open, openat (current directory), close, lseek, ftruncate (preserves file pointer), fsync, fdatasync, unlink, rename (`MOVEFILE_REPLACE_EXISTING`), mkdir (mode ignored), rmdir, chdir, getcwd, access (checks existence and read-only bit on non-directories for `W_OK`), dup (`DuplicateHandle` via `GetCurrentProcess`, returns handle + 3), mmap (anonymous private), munmap (decommit; addresses are not reused), mprotect, sched_yield, getpid, gettid, exit, exit_group, getrandom, clock_gettime (real time, monotonic), time, nanosleep |
| values | descriptors 0 to 2 are the standard handles, others the handle plus 3; open flags other than access mode, create, exclusive, truncate, large file and close on execution are refused; permission bits of a created file are not applied; paths are read in the code page of the process; Win32 `GetLastError()` codes translated to negative Linux errno values |
| entry | the arguments cut from the command line by the C run time's quoting rules; no environment |
| `@cfg` | `target_os = "windows"`, `target_arch = "x86_64"` |
| refused by name | every other system call, foreign symbols, `$asm` blocks that enter a kernel |
| not written, not examined | other file flags, directory listing, stat/file info, sockets, events, threads and processes, seeds; calls made from the stack of a generator or routine (the system knows the bounds of the first stack only); signing |

Added on 2026-12-05, **bytes** (untested: never executed on Windows): `lseek` (`SetFilePointerEx`), `ftruncate` (`SetFilePointerEx` + `SetEndOfFile`, restoring original pointer), `fsync`/`fdatasync` (`FlushFileBuffers`), `unlink` (`DeleteFileA`), `rename` (`MoveFileExA` with `MOVEFILE_REPLACE_EXISTING = 1`), `mkdir` (`CreateDirectoryA`), `rmdir` (`RemoveDirectoryA`), `chdir` (`SetCurrentDirectoryA`), `getcwd` (`GetCurrentDirectoryA`, returning length including NUL or `-ERANGE`), `access` (`GetFileAttributesA`), `time` (`GetSystemTimeAsFileTime`), and `dup` (`DuplicateHandle` via `GetCurrentProcess`). Verified PE32+ headers, all 30 `KERNEL32.dll` + 1 `bcrypt.dll` imports, IAT slots, and disassembly with `llvm-readobj-21` and `llvm-objdump-21` (zero unknown instructions; unsupported syscalls still refused by name; `x86_64-linux` and `aarch64-linux` outputs remain byte-identical).

## 14. macOS on x86-64 and Apple Silicon as written

`machinecode/macos.vtra`, over the x86-64 and the ARM64 back ends (2026-12-05). **No program it produced has been executed, and no Mac has
loaded an image.** Layouts and values were read from Apple's published sources (loader and signature headers, the kernel's loader, `dyld`).
Read on the development host with `llvm-otool-21`, `llvm-readobj-21` and `llvm-objdump-21`: headers, load commands, the bind table, the
entry, the trap stubs and the system routines of the images of both processors. A script in scratch recomputed the page hashes of the code
signatures.

| Piece | Written |
| :--- | :--- |
| image | position independent Mach-O executable at `0x100000000`, segments of 16384 bytes: text (headers, code), constants and the table of imports (read only after the loader's work), globals, link information; stored addresses are listed for the loader; minimum system 11.0 |
| signature | ad hoc code signature computed by `compl`: SHA-256 of every 4096 bytes, no identity, no key, no Apple account. It lets the system load the image and proves nothing about its origin |
| calls into the system | no kernel calls: routines over `libSystem` for read, write, pread, pwrite, readv, writev, open, openat (current directory), close, lseek, dup, dup2, pipe, fsync, fdatasync, ftruncate, chdir, getcwd, mkdir, rmdir, unlink, rename, readlink, access, chmod, fchmod, umask, mmap, munmap, mprotect, sched_yield, getpid, getppid, the user and group numbers, gettid, exit, exit_group, getrandom (at most 256 bytes a call), clock_gettime (real time, monotonic), time, nanosleep, socket, bind, listen, accept, connect, sendto, recvfrom, shutdown, setsockopt, getsockopt, getsockname, getpeername, fork, execve, wait4, kill |
| values | error numbers, open flags, mapping flags, socket domains/options/message flags (`AF_INET6` 10 -> 30, `SOL_SOCKET` 1 -> `0xffff`, `SO_REUSEADDR` 2 -> 4, `SO_KEEPALIVE` 9 -> 8, `SO_RCVBUF` 8 -> `0x1002`, `SO_SNDBUF` 7 -> `0x1001`, `SO_ERROR` 4 -> `0x1007`, `MSG_DONTWAIT` `0x40` -> `0x80`, `MSG_WAITALL` `0x100` -> `0x40`), `wait4` options (`WCONTINUED` 8 -> `0x10`), and `kill` signals (0..31 -> 4.4BSD/Darwin) translated to and from the Linux values; `SOCK_NONBLOCK`/`SOCK_CLOEXEC` and any unknown domain, level, option, signal, or flag refuse the call (`-EINVAL`) |
| foreign symbols | bound from `libSystem` at start; on Apple Silicon a variadic function is refused |
| `@cfg` | `target_os = "macos"` |
| refused by name | every other system call, `$asm` blocks that enter a kernel |
| not written, not examined | file information, directory entries, signal handlers, events, thread creation, seeds, iOS; Apple executable-page rules for coroutine stack switches (see section 17) |

Added on 2026-12-06, **bytes** (untested: never executed on macOS): `socket`, `bind`, `listen`, `accept`, `connect`, `sendto`, `recvfrom`, `shutdown`, `setsockopt`, `getsockopt`, `getsockname`, `getpeername`, `fork`, `execve`, `wait4`, `kill`, and `umask` over `libSystem` for both `x86_64-macos` and `aarch64-macos` (and shared by `aarch64-ios` / `aarch64-ios-simulator`). Verified Mach-O bind tables, ad-hoc SHA-256 code signature page hashes, and disassembly (zero unknown code instructions) with `llvm-objdump-21` and `llvm-readobj-21`; unsupported syscalls remain refused by name, and `x86_64-linux` / `aarch64-linux` outputs remain byte-identical.

## 15. Windows on ARM64 as written

`machinecode/windows_arm64.vtra` over the ARM64 back end, with the image writer of `machinecode/windows.vtra` (2026-12-05). **No program it
produced has been executed, and no Windows system has loaded an image.** Read on the development host with `llvm-readobj-21` and
`llvm-objdump-21`: headers, sections, imports, base relocations, the entry code and the start of the first routine of images of the programs
of `tests/vetrac/targets`.

| Piece | Written |
| :--- | :--- |
| image | PE32+ for ARM64, console subsystem, preferred base `0x140000000`, movable (dynamic base, high entropy), a `.reloc` section that lists every stored address, no unwind tables, subsystem version 6.2 |
| calls into the system | the calls, values, limits and refusals of section 13 (including `lseek`, `ftruncate`, `fsync`, `fdatasync`, `unlink`, `rename`, `mkdir`, `rmdir`, `chdir`, `getcwd`, `access`, `time`, `dup`, added 2026-12-05, **bytes**, untested: never executed on Windows), as ARM64 routines over `kernel32.dll` and `bcrypt.dll`; every routine was assembled with `llvm-mc-21`, copied in as instruction words, and verified with `llvm-readobj-21` and `llvm-objdump-21` |
| entry | the arguments cut from the command line by the same rules; no environment |
| `@cfg` | `target_os = "windows"`, `target_arch = "aarch64"` |
| refused by name | every other system call, foreign symbols, `$asm` blocks |
| not written, not examined | as section 13; instruction cache flush for coroutine stack switches (see section 17); seeds |

## 16. iOS as written

The image of section 14 for Apple Silicon with the platform and oldest version of iOS 14.0: `aarch64-ios` (platform 2) and
`aarch64-ios-simulator` (platform 7), `@cfg` `target_os = "ios"`. Read: the build version command and the signature hashes of the images of
the programs of `tests/vetrac/targets`. **Nothing has run, in a simulator or on a device.** A device that has not been changed starts only
programs signed through Apple's certificates and a provisioning profile; the ad hoc signature `compl` writes does not satisfy it, and no such
signing is written. The simulator on a Mac is where these images could first be tried. No application bundle is written.

## 17. Coroutines on ARM64 and RISC-V 64 as written

`prelude.vtra` (2026-12-05): `coro_map` and `coro_new` are gated by `@cfg(target_arch = "x86_64")`, `@cfg(target_arch = "aarch64")`, and
`@cfg(target_arch = "riscv64")`. Each non-x86-64 mapping reserves 65536 bytes of code, 65536 bytes of guard page, and 262144 bytes of stack,
with the `switch(save, load)` and initial trampoline machine code assembled with `llvm-mc` and copied as bytes:

- **ARM64 (`aarch64`)**: 176-byte saved frame preserving `x19..x30` and `d8..d15`; trampoline calls `entry(env, frame)` then `leave(frame)` and traps with `brk #0`.
- **RISC-V 64 (`riscv64`)**: 208-byte saved frame preserving `ra`, `s0..s11`, and `fs0..fs11`; trampoline calls `entry(env, frame)` then `leave(frame)` and traps with `ebreak`.

**Untested.** `compl` builds from the seed to its byte fixpoint; `tests/vetrac/compl/lang/routines.vtra` compiles for `x86_64-linux`,
`aarch64-linux`, `riscv64-linux`, `aarch64-macos`, and `aarch64-windows` with the matching target switch bytes present, and all four switch and
trampoline byte sequences disassemble cleanly with `llvm-mc-21`. Not examined: instruction cache flushing on Windows ARM64, and Apple's rules
for pages made executable at run time on macOS/iOS.

## 18. NVIDIA PTX (`nvptx64`) as written

`machinecode/nvptx64.vtra` (2026-12-05). **Written, never assembled by `ptxas`, never run on a GPU.** Emits NVIDIA PTX ISA 7.8 text targeting
`sm_70` with `.address_size 64` for `--target=nvptx64` (alias `--target=nvptx64-nvidia-cuda`).

| Piece | Written |
| :--- | :--- |
| module header & data | `.version 7.8`, `.target sm_70`, `.address_size 64`; `.const` constant pool (`__vetra_rodata`), `.visible .global` data (`__vetra_globals`), and `.visible .global .align 8 .u64 __vetra_entry_ret` when the entry returns a scalar |
| functions & ABI | entry function (`main` or `--entry=<name>`) emitted as `.visible .entry` (no return parameter); reachable device helpers emitted as `.visible .func` with `.param .b64` arguments/returns, forward declarations, `call.uni` for direct calls, and `.callprototype` + `call` for indirect calls |
| frame & memory | per-function `.local .align 8 .b8 __local_depot[N]` converted to a generic 64-bit pointer via `cvta.local.u64` for `VO_LEASLOT`; generic 8/16/32/64-bit loads and stores (`ld.s8/u8/s16/u16/s32/u32/u64`, `st.u8/u16/u32/u64`) |
| instructions | 64-bit integer arithmetic (`add.s64`, `sub.s64`, `mul.lo`/`mul.hi`, `div`/`rem` with checked overflow and div-by-zero `trap;`), bitwise (`and`/`or`/`xor`/`not`), shifts/rotates (`.u32` shift counts), `float32`/`float64` arithmetic (`add`/`sub`/`mul`/`div.rn`/`sqrt.rn`/`abs`/`neg`), all 14 IEEE 754 `setp` predicates, saturating and trapping `cvt` conversions, `memcopy`/`memzero` loops |
| atomics | 32- and 64-bit `ld.acquire.gpu`, `st.release.gpu`, `atom.add`, `atom.exch`, `atom.cas`, `membar.gl`, `%globaltimer`, `nanosleep.u32` |
| `@cfg` | `target_arch = "nvptx64"`, `target_os = "cuda"` and `target_os = "none"`, `target_pointer_width = "64"`, `target_endian = "little"`; no `target_feature` is true |
| refused by name | host system calls (`$sys_*`), foreign host symbols (`$extern`), `$asm` blocks, host packed SIMD (`VO_SIMD`/`VO_SIMDMASK`), host exception unwinding (`VO_LAND`/`VO_JUMPREC`), 128-bit atomics, sync regions with target lists |

Verified on 2026-12-05 (untested on hardware): `compl` builds from seed to its byte-identical fixpoint; compute probes (arithmetic, loops,
branches, helper calls, globals, pointers, `float64`, `@cfg(target_arch = "nvptx64")` / `@cfg(target_os = "cuda")`, `--entry=vec_add`, and
64-bit atomics) compile cleanly to valid PTX 7.8 text; host `$sys_write` is refused cleanly by name (`E11302`); and `x86_64-linux` and
`aarch64-linux` outputs remain byte-identical to the compiler built before this change.

## 19. AMD GPU (`amdgcn`, `gfx900` AMDHSA ELF64) as written

`machinecode/amdgcn.vtra` (2026-12-06). **Untested: never run on a GPU.** Emits AMD GCN5 / Vega (`gfx900`) AMDHSA ELF64 HSACO shared objects
for `--target=amdgcn` (alias `--target=amdgcn-amd-amdhsa`).

| Piece | Written |
| :--- | :--- |
| ELF64 HSACO container | `ET_DYN` (3), `EM_AMDGPU` (224), `EI_OSABI = 64` (`ELFOSABI_AMDGPU_HSA`), `EI_ABIVERSION = 2`, `e_flags = 0x2c` (`gfx900`); three `PT_LOAD` segments (`.text` RX, `.rodata`/`.dynsym`/`.dynstr` R, `.data` RW); `.symtab`, `.strtab`, `.shstrtab`; 64-byte AMDHSA kernel descriptor `<entry>.kd` in `.rodata` (`STT_OBJECT`, size 64) with `kernel_code_entry_byte_offset`, `compute_pgm_rsrc1 = 0x00ac0183`, `compute_pgm_rsrc2 = 0x0000008c`, and `kernel_code_properties = 0x0009` |
| functions & ABI | entry kernel (`main` or `--entry=<name>`, 256-byte aligned in `.text`) reads kernel arguments from AMDHSA kernarg pointer `s[4:5]` via `s_load_dwordx2` + `s_waitcnt lgkmcnt(0)` and terminates with `s_endpgm`; reachable device helpers use SGPR pair arguments (`s[8:9]..s[20:21]` + stack overflow), PC-relative `s_getpc_b64` + `s_add_u32`/`s_addc_u32` addressing, `s_swappc_b64 s[30:31], s[16:17]` calls, and `s_setpc_b64 s[30:31]` returns |
| frame & memory | private scratch stack/frame pointer (`s[26:27]`/`s[28:29]`) initialized from the 48-bit base of `s[0:1]`; flat 8/16/32/64-bit loads and stores (`flat_load_sbyte/ubyte/sshort/ushort/dword/dwordx2`, `flat_store_byte/short/dword/dwordx2`) with `s_waitcnt vmcnt(0) lgkmcnt(0)` |
| instructions | 64-bit scalar integer arithmetic (`s_add_u32`/`s_addc_u32`, `s_sub_u32`/`s_subb_u32`, `s_mul_i32`/`s_mul_hi_u32`, software 64-bit division/remainder with divide-by-zero `s_trap 2`), bitwise (`s_and/or/xor/not_b64`), shifts/rotates (`s_lshl/lshr/ashr`), 64-bit comparisons (`s_cmp_*`, `s_cselect_b64`), branches (`s_branch`, `s_cbranch_scc0/scc1`), `float32`/`float64` vector arithmetic (`v_add/sub/mul/rcp/sqrt_f32`, `v_add/mul/rcp/sqrt_f64`), all 14 IEEE 754 `v_cmp_*` predicates, `v_cvt_*` conversions, `memcopy`/`memzero` loops |
| atomics | 32- and 64-bit `flat_atomic_add`/`_x2`, `flat_atomic_swap`/`_x2`, `flat_atomic_cmpswap`/`_x2`, `buffer_wbinvl1_vol` fences, `s_memtime`, `s_sleep 1` |
| `@cfg` | `target_arch = "amdgcn"` (and `"amdgpu"`), `target_os = "amdhsa"` and `target_os = "none"`, `target_pointer_width = "64"`, `target_endian = "little"`; no `target_feature` is true |
| refused by name | host system calls (`$sys_*`), foreign host symbols (`$extern`), `$asm` blocks, host packed SIMD (`VO_SIMD`/`VO_SIMDMASK`), host exception unwinding (`VO_LAND`/`VO_JUMPREC`), 128-bit atomics, sync regions with target lists |

Verified on 2026-12-06 (untested on hardware): `compl` builds from seed to its byte-identical fixpoint; all instruction encodings were verified
with `llvm-mc-21 --triple=amdgcn-amd-amdhsa --mcpu=gfx900 --show-encoding`; five compute probes (integer arithmetic/loops/branches, helper calls,
globals/flat pointers with `--entry=vec_add`, `float64`, and `@cfg(target_arch = "amdgcn")` / `@cfg(target_os = "amdhsa")`) compile to valid
ELF64 HSACO images verified with `llvm-readelf-21 -h -S -s` and disassembled with `llvm-objdump-21 -d --mcpu=gfx900` (3,748 instructions total,
0 unknown/invalid instructions); host `$sys_write` is refused cleanly by name (`E11302`); and `x86_64-linux` and `aarch64-linux` outputs remain
byte-identical to the compiler built before this change.

## 20. x86-64 FreeBSD, NetBSD, and OpenBSD seed chains (`v0.0.0`, `v0.0.1`, `v0.0.2`) as written

`vetra/vdk/tools/vetrac/seed/v_0_0_{0,1,2}/x86_64/{FREEBSD,NETBSD,OPENBSD}/` (2026-12-06). **Bytes only — untested: assembled and headers/notes/disassembly read on Linux; nothing run on BSD.**

| OS | Directories | Image & Notes | Entry & Syscalls |
| :--- | :--- | :--- | :--- |
| FreeBSD | `seed/v_0_0_{0,1,2}/x86_64/FREEBSD/` | static ELF64 with `EI_OSABI = 9` (`ELFOSABI_FREEBSD`), `PT_NOTE` (`"FreeBSD\0"`, `NT_FREEBSD_ABI_TAG`, version `1400000`), `e_entry = 0x4000C8` | `argc`/`argv` from `rdi`, 16-byte aligned stack; FreeBSD syscalls `exit(1)`, `read(3)`, `write(4)`, `open(5)` (with inline Linux->BSD open-flag translation), `close(6)`, `fchmod(124)`, `mmap(477)` (`MAP_PRIVATE\|MAP_ANON = 0x1002`), carry-flag check (`jnc +3; neg rax`) |
| NetBSD | `seed/v_0_0_{0,1,2}/x86_64/NETBSD/` | static ELF64 with `PT_NOTE` (`"NetBSD\0"`, version `1000000000`), `e_entry = 0x4000C8` | `argc`/`argv` from `struct ps_strings` in `rbx`, 16-byte aligned stack; NetBSD syscalls `exit(1)`, `read(3)`, `write(4)`, `open(5)` (with Linux->BSD open-flag translation), `close(6)`, `fchmod(124)`, `mmap(197)` (7th arg offset on stack via `sub rsp, 16; mov [rsp+8], r9` and `lea rsp, [rsp+16]` preserving CF), carry-flag check (`jnc +3; neg rax`) |
| OpenBSD | `seed/v_0_0_{0,1,2}/x86_64/OPENBSD/` | static ELF64 with `PT_NOTE` (`"OpenBSD\0"`), `PT_OPENBSD_NOBTCFI`, `PT_OPENBSD_SYSCALLS` pin table, `PT_GNU_STACK`, separate page-aligned `PF_R` (non-executable, >= 16 bytes) `.rodata` `PT_LOAD` segment, `e_entry = 0x4001A8` | `argc`/`argv` from `rsp`, 16-byte aligned stack; OpenBSD syscalls `exit(1)`, `read(3)`, `write(4)`, `open(5)` (with Linux->BSD open-flag translation), `close(6)`, `fchmod(124)`, `mmap(49)` (`0x1002`), carry-flag check (`jnc +3; neg rax`); every emitted `syscall` instruction is recorded in `PT_OPENBSD_SYSCALLS` (up to 2 entries per syscall number) |

Static verification on Linux (2026-12-06; no BSD binary executed):
- `v0.0.0` `seed.s` for FreeBSD, NetBSD, and OpenBSD assembled with `as --64` and linked with `ld` with zero errors; headers, identity notes, `.openbsd.syscalls`, and disassembly verified with `llvm-readelf-21 -h -l -n -S` and `llvm-objdump-21 -d` (0 bad/unknown instructions).
- `v0.0.0` `stage1.vtra`, `v0.0.1` (`assemble.sh`), and `v0.0.2` `vetrac2.vtra` for all three BSDs compiled cleanly with the Linux host seed stages into cross-compilers; each emitted BSD ELF64 images for its smoke program and its own source with byte-identical direct / bytecode / VBF / DCVBF round-trips, verified with `llvm-readelf-21` and `objdump` (including 100% `PT_OPENBSD_SYSCALLS` pin-table coverage across all 30/28/35 `syscall` sites in OpenBSD `stage1`/`vetrac1`/`vetrac2` and 1/2/2 sites in `smoke0`/`smoke1`/`smoke2`).
- Existing `x86_64/LINUX` seeds were untouched and `build_compl.sh` reached its byte-identical fixpoint.

## 23. macOS (`x86_64` and `aarch64` / Apple Silicon) seed stages (`v0.0.1`, `v0.0.2`) as written

`vetra/vdk/tools/vetrac/seed/v_0_0_{1,2}/{x86_64,aarch64}/MACOS/` (2026-12-06). **Bytes only — untested: cross-emitted on Linux and Mach-O headers, load commands, bind tables, ad-hoc SHA-256 code-signature page hashes, and disassembly verified with `llvm-objdump-21` and Python `hashlib.sha256`; nothing run on macOS.**

| Piece | Written |
| :--- | :--- |
| directories & assembly | `seed/v_0_0_1/x86_64/MACOS/` (`parts/macos_os.vtra`, `parts/shared_emit.vtra`, `assemble.sh`, `build.sh`), `seed/v_0_0_2/x86_64/MACOS/` (`parts/macos_os.vtra`, `assemble.sh`, `vetrac2.vtra`, `build.sh`), `seed/v_0_0_1/aarch64/MACOS/` (`parts/macos_os.vtra`, `assemble.sh`, `build.sh`), and `seed/v_0_0_2/aarch64/MACOS/` (`parts/macos_os.vtra`, `assemble.sh`, `vetrac2.vtra`, `build.sh`); each joins the shared front end / A64 emitter with macOS OS/Mach-O PIE overrides |
| Mach-O 64-bit PIE image | `MH_MAGIC_64` (`0xFEEDFACF`), `CPU_TYPE_X86_64` (`0x01000007`) / `CPU_TYPE_ARM64` (`0x0100000C`), `MH_EXECUTE`, `MH_NOUNDEFS \| MH_DYLDLINK \| MH_TWOLEVEL \| MH_PIE` (`0x200085`), base `0x100000000`, 16384-byte segment alignment, 13 load commands (`__PAGEZERO`, `__TEXT/__text`, `__DATA_CONST/__const`+`__got`, `__LINKEDIT`, `LC_DYLD_INFO_ONLY`, `LC_SYMTAB`, `LC_DYSYMTAB`, `LC_LOAD_DYLINKER` `/usr/lib/dyld`, `LC_UUID`, `LC_BUILD_VERSION` macOS 11.0, `LC_MAIN`, `LC_LOAD_DYLIB` `/usr/lib/libSystem.B.dylib`, `LC_CODE_SIGNATURE`) |
| PIE addressing & ad-hoc signature | `x86_64` uses RIP-relative `lea rax, [rip + disp32]` for string literals and function pointers and `call qword ptr [rip + disp32]` for GOT slots; `aarch64` uses PC-relative `adrp`/`add` for string literals and function pointers and `adrp`/`add`/`ldr`/`blr x16` for GOT slots; pure-Vetra FIPS 180-4 SHA-256 computes `LC_UUID` and the `LC_CODE_SIGNATURE` SuperBlob + CodeDirectory (`0x20400`, flags `0x20002`, 4096-byte page hashes) |
| `libSystem` bindings & Darwin ABI | 7 bound symbols in `__DATA_CONST,__got`: `_open`, `_read`, `_write`, `_close`, `_fchmod`, `_mmap`, `_exit`; `LC_MAIN` receives `(argc, argv)` directly; `rt_open` translates Linux `O_CREAT`/`O_TRUNC`/`O_EXCL`/`O_APPEND` to Darwin `0x0200`/`0x0400`/`0x0800`/`0x0008` (and on Apple Silicon passes variadic `mode` on the stack via `sub sp, sp, #16; str x2, [sp]`); `rt_mmap` passes `MAP_PRIVATE \| MAP_ANON = 0x1002`; 32-bit `int` returns (`_open`, `_close`, `_fchmod`) are sign-extended to 64-bit |

Static verification on Linux (2026-12-06; no macOS binary executed):
- All 4 stages (`x86_64` and `aarch64` × `v0.0.1` and `v0.0.2`) compiled cleanly with the Linux host seed toolchain into cross-compilers; all 8 emitted Mach-O PIE executables (`smoke1`, `vetrac1`, `smoke2`, `vetrac2` for both architectures) passed byte-identical VBF (`--emit-vbf`/`--from-vbf`) and DCVBF (`--emit-dcvbf`/`--from-vbf`) round-trips.
- Inspected all 8 Mach-O binaries with `llvm-objdump-21 --macho --private-headers --bind -d` and a Python `hashlib.sha256` verifier: valid `CPU_TYPE_X86_64`/`CPU_TYPE_ARM64` + `MH_PIE` headers, `LC_MAIN`, `LC_LOAD_DYLIB` `/usr/lib/libSystem.B.dylib`, all 7 bound `libSystem` symbols in `__DATA_CONST,__got`, 100% matching 4096-byte SHA-256 code-signature page hashes (13/61/13/57 pages on `x86_64`; 13/77/13/57 pages on `aarch64`), and 0 unknown/invalid instructions across 218,031 total disassembled instructions (`smoke1_x86_64`: 254, `vetrac1_x86_64`: 55,283, `smoke2_x86_64`: 244, `vetrac2_x86_64`: 49,675, `smoke1_aarch64`: 272, `vetrac1_aarch64`: 64,310, `smoke2_aarch64`: 283, `vetrac2_aarch64`: 47,710).
- Existing `LINUX/`, `FREEBSD/`, `NETBSD/`, `OPENBSD/`, `WINDOWS/`, and `v0.0.0/` seeds were untouched and `build_compl.sh` reached its byte-identical fixpoint.

## 21. ARM64 (`aarch64`) FreeBSD, NetBSD, and OpenBSD seed chains (`v0.0.0`, `v0.0.1`, `v0.0.2`) as written

`vetra/vdk/tools/vetrac/seed/v_0_0_{0,1,2}/aarch64/{FREEBSD,NETBSD,OPENBSD}/` (2026-12-06). **Bytes only — untested: assembled and headers/notes/pin-tables/disassembly verified on Linux; nothing run on BSD.**

| OS | Directories | Image & Notes | Entry & Syscalls |
| :--- | :--- | :--- | :--- |
| FreeBSD | `seed/v_0_0_{0,1,2}/aarch64/FREEBSD/` | static ELF64 (`EM_AARCH64`, `EI_OSABI = 9`, 64 KiB `PT_LOAD` alignment), `PT_NOTE` (`"FreeBSD\0"`, `NT_FREEBSD_ABI_TAG`, version `1400000`), `e_entry = 0x4000C8` | `argc`/`argv` from `x0` (`add x1, x0, #8; ldr x0, [x0]`); FreeBSD syscalls in `x8` + `svc #0`: `exit(1)`, `read(3)`, `write(4)`, `open(5)` (with inline Linux->BSD open-flag translation on `x1`), `close(6)`, `fchmod(124)`, `mmap(477)` (`MAP_PRIVATE\|MAP_ANON = 0x1002`), carry-flag check (`b.cc #8; neg x0, x0`) |
| NetBSD | `seed/v_0_0_{0,1,2}/aarch64/NETBSD/` | static ELF64 (`EM_AARCH64`, 64 KiB `PT_LOAD` alignment), `PT_NOTE` (`"NetBSD\0"`, version `1000000000`), `e_entry = 0x4000C8` | `argc`/`argv` from `struct ps_strings` in `x2` (`ldr x1, [x2]; ldr w0, [x2, #8]`); NetBSD syscalls encoded in `svc #sysno`: `exit(1)`, `read(3)`, `write(4)`, `open(5)` (with inline Linux->BSD open-flag translation on `x1`), `close(6)`, `fchmod(124)`, `mmap(197)` (`0x1002`, 7th arg offset `0` in `x6`), carry-flag check (`b.cc #8; neg x0, x0`) |
| OpenBSD | `seed/v_0_0_{0,1,2}/aarch64/OPENBSD/` | static ELF64 (`EM_AARCH64`, 64 KiB `PT_LOAD` alignment), `PT_NOTE` (`"OpenBSD\0"`), `PT_OPENBSD_NOBTCFI`, `PT_OPENBSD_SYSCALLS` pin table, `PT_GNU_STACK`, separate 64 KiB-aligned `PF_R` (non-executable, >= 16 bytes) `.rodata` `PT_LOAD` segment, `e_entry = 0x4001A8` | `argc`/`argv` from `sp` (`ldr x0, [sp]; add x1, sp, #8`); OpenBSD syscalls in `x8` + `svc #0; dsb nsh; isb`: `exit(1)`, `read(3)`, `write(4)`, `open(5)` (with inline Linux->BSD open-flag translation on `x1`), `close(6)`, `fchmod(124)`, `mmap(49)` (`0x1002`), carry-flag check (`b.cc #8; neg x0, x0`); every emitted `svc #0` is recorded in `PT_OPENBSD_SYSCALLS` (up to 2 entries per syscall number) |

Static verification on Linux (2026-12-06; no BSD or ARM64 binary executed):
- `v0.0.0` `seed.s` for FreeBSD, NetBSD, and OpenBSD assembled with `clang --target=aarch64-none-elf -c` with zero errors; identity notes, `.openbsd.syscalls` relocations (11 entries), and disassembly verified with `llvm-readelf-21` and `llvm-objdump-21 -d` (0 `<unknown>` instructions).
- `v0.0.0` `stage1.vtra`, `v0.0.1` (`assemble.sh`), and `v0.0.2` `vetrac2.vtra` for all three BSDs compiled cleanly with the Linux host seed stages into cross-compilers; all 18 emitted ARM64 BSD ELF64 images (`smoke0`/`stage1`/`smoke1`/`vetrac1`/`smoke2`/`vetrac2` across FreeBSD, NetBSD, OpenBSD) passed byte-identical bytecode / VBF / DCVBF round-trips and were verified with `llvm-readelf-21` and `llvm-mc-21 --disassemble --triple=aarch64-none-elf` (0 unknown/invalid instructions; 100% `PT_OPENBSD_SYSCALLS` pin-table coverage and `dsb nsh; isb` barrier pairs across all 1/28/2/26/2/33 `svc #0` sites in OpenBSD `smoke0`/`stage1`/`smoke1`/`vetrac1`/`smoke2`/`vetrac2`).
- Existing `LINUX/` and `x86_64/` seeds were untouched and `build_compl.sh` reached its byte-identical fixpoint.

## 22. x86-64 Windows seed stages (`v0.0.1`, `v0.0.2`) as written

`vetra/vdk/tools/vetrac/seed/v_0_0_{1,2}/x86_64/WINDOWS/` (2026-12-06). **Bytes only — untested: cross-emitted on Linux and PE32+ headers, imports, IAT slots, and disassembly verified with `llvm-readobj-21` and `llvm-objdump-21`; nothing run on Windows.**

| Piece | Written |
| :--- | :--- |
| directories & assembly | `seed/v_0_0_1/x86_64/WINDOWS/` (`parts/win_os.vtra`, `parts/shared_emit.vtra`, `assemble.sh`, `build.sh`) and `seed/v_0_0_2/x86_64/WINDOWS/` (`parts/win_os.vtra`, `assemble.sh`, `vetrac2.vtra`, `build.sh`); both join the shared `x86_64/LINUX` front end with Windows OS/PE32+ overrides |
| PE32+ image | fixed-base (`0x400000`, `IMAGE_FILE_MACHINE_AMD64`, `Magic = 0x20B`, console subsystem 3, `NX_COMPAT`, 8 MiB stack reserve), 4096-byte headers, two 4096-byte-aligned sections: `.text` (`0x60000020`, pure x86-64 code) and `.rdata` (`0x40000040`, 512-byte `KERNEL32.dll` import directory / ILT / IAT / Hint-Name table followed by string constants) |
| imports (`KERNEL32.dll`) | 8 IAT slots: `GetCommandLineA`, `GetStdHandle`, `CreateFileA`, `ReadFile`, `WriteFile`, `CloseHandle`, `VirtualAlloc`, `ExitProcess` |
| entry & Win64 thunks | `_start` (`AddressOfEntryPoint = 0x1257`) parses the command line from `GetCommandLineA` into `VirtualAlloc`-backed `(argc, argv)` using MSVC CRT quoting rules, calls `main(argc, argv)`, and exits via `ExitProcess`; shared Win64 helper routines (`rt_open`, `rt_read`, `rt_write`, `rt_close`, `rt_mmap`, `rt_exit`) preserve System V registers, align `rsp` to 16 bytes with 32-byte Win64 shadow space, map descriptors `0..2` via `GetStdHandle` and files as `handle + 3`, translate Linux `open` flags to `CreateFileA`, allocate memory via `VirtualAlloc`, and treat `$sys_fchmod` as a no-op returning `0` |

Static verification on Linux (2026-12-06; no Windows binary executed):
- `v0.0.1` (`assemble.sh`) and `v0.0.2` (`vetrac2.vtra`) compiled cleanly with the Linux host seed stages into cross-compilers; all four emitted PE32+ images (`smoke1.exe`, `vetrac1.exe`, `smoke2.exe`, `vetrac2.exe`) passed byte-identical VBF (`--emit-vbf`/`--from-vbf`) and DCVBF (`--emit-dcvbf`/`--from-vbf`) round-trips.
- Inspected all four `.exe` images with `llvm-readobj-21 --file-headers --sections --coff-imports` and `llvm-objdump-21 -d`: valid PE32+ headers, `IMAGE_FILE_MACHINE_AMD64`, all 8 `KERNEL32.dll` imports and IAT call targets resolved cleanly, and 0 unknown/invalid instructions across `smoke1.exe` (503 insns), `vetrac1.exe` (52,262 insns), `smoke2.exe` (493 insns), and `vetrac2.exe` (46,659 insns).
- Existing `x86_64/LINUX` seeds were untouched and `build_compl.sh` reached its byte-identical fixpoint.

## 23. macOS (`x86_64` and `aarch64` / Apple Silicon) seed stages (`v0.0.1`, `v0.0.2`) as written

`vetra/vdk/tools/vetrac/seed/v_0_0_{1,2}/{x86_64,aarch64}/MACOS/` (2026-12-06). **Bytes only — untested: cross-emitted on Linux and Mach-O headers, load commands, bind tables, ad-hoc SHA-256 code-signature page hashes, and disassembly verified with `llvm-objdump-21` and Python `hashlib.sha256`; nothing run on macOS.**

| Piece | Written |
| :--- | :--- |
| directories & assembly | `seed/v_0_0_1/x86_64/MACOS/` (`parts/macos_os.vtra`, `parts/shared_emit.vtra`, `assemble.sh`, `build.sh`), `seed/v_0_0_2/x86_64/MACOS/` (`parts/macos_os.vtra`, `assemble.sh`, `vetrac2.vtra`, `build.sh`), `seed/v_0_0_1/aarch64/MACOS/` (`parts/macos_os.vtra`, `assemble.sh`, `build.sh`), and `seed/v_0_0_2/aarch64/MACOS/` (`parts/macos_os.vtra`, `assemble.sh`, `vetrac2.vtra`, `build.sh`); each joins the shared front end / A64 emitter with macOS OS/Mach-O PIE overrides |
| Mach-O 64-bit PIE image | `MH_MAGIC_64` (`0xFEEDFACF`), `CPU_TYPE_X86_64` (`0x01000007`) / `CPU_TYPE_ARM64` (`0x0100000C`), `MH_EXECUTE`, `MH_NOUNDEFS \| MH_DYLDLINK \| MH_TWOLEVEL \| MH_PIE` (`0x200085`), base `0x100000000`, 16384-byte segment alignment, 13 load commands (`__PAGEZERO`, `__TEXT/__text`, `__DATA_CONST/__const`+`__got`, `__LINKEDIT`, `LC_DYLD_INFO_ONLY`, `LC_SYMTAB`, `LC_DYSYMTAB`, `LC_LOAD_DYLINKER` `/usr/lib/dyld`, `LC_UUID`, `LC_BUILD_VERSION` macOS 11.0, `LC_MAIN`, `LC_LOAD_DYLIB` `/usr/lib/libSystem.B.dylib`, `LC_CODE_SIGNATURE`) |
| PIE addressing & ad-hoc signature | `x86_64` uses RIP-relative `lea rax, [rip + disp32]` for string literals and function pointers and `call qword ptr [rip + disp32]` for GOT slots; `aarch64` uses PC-relative `adrp`/`add` for string literals and function pointers and `adrp`/`add`/`ldr`/`blr x16` for GOT slots; pure-Vetra FIPS 180-4 SHA-256 computes `LC_UUID` and the `LC_CODE_SIGNATURE` SuperBlob + CodeDirectory (`0x20400`, flags `0x20002`, 4096-byte page hashes) |
| `libSystem` bindings & Darwin ABI | 7 bound symbols in `__DATA_CONST,__got`: `_open`, `_read`, `_write`, `_close`, `_fchmod`, `_mmap`, `_exit`; `LC_MAIN` receives `(argc, argv)` directly; `rt_open` translates Linux `O_CREAT`/`O_TRUNC`/`O_EXCL`/`O_APPEND` to Darwin `0x0200`/`0x0400`/`0x0800`/`0x0008` (and on Apple Silicon passes variadic `mode` on the stack via `sub sp, sp, #16; str x2, [sp]`); `rt_mmap` passes `MAP_PRIVATE \| MAP_ANON = 0x1002`; 32-bit `int` returns (`_open`, `_close`, `_fchmod`) are sign-extended to 64-bit |

Static verification on Linux (2026-12-06; no macOS binary executed):
- All 4 stages (`x86_64` and `aarch64` × `v0.0.1` and `v0.0.2`) compiled cleanly with the Linux host seed toolchain into cross-compilers; all 8 emitted Mach-O PIE executables (`smoke1`, `vetrac1`, `smoke2`, `vetrac2` for both architectures) passed byte-identical VBF (`--emit-vbf`/`--from-vbf`) and DCVBF (`--emit-dcvbf`/`--from-vbf`) round-trips.
- Inspected all 8 Mach-O binaries with `llvm-objdump-21 --macho --private-headers --bind -d` and a Python `hashlib.sha256` verifier: valid `CPU_TYPE_X86_64`/`CPU_TYPE_ARM64` + `MH_PIE` headers, `LC_MAIN`, `LC_LOAD_DYLIB` `/usr/lib/libSystem.B.dylib`, all 7 bound `libSystem` symbols in `__DATA_CONST,__got`, 100% matching 4096-byte SHA-256 code-signature page hashes (13/61/13/57 pages on `x86_64`; 13/77/13/57 pages on `aarch64`), and 0 unknown/invalid instructions across 218,031 total disassembled instructions (`smoke1_x86_64`: 254, `vetrac1_x86_64`: 55,283, `smoke2_x86_64`: 244, `vetrac2_x86_64`: 49,675, `smoke1_aarch64`: 272, `vetrac1_aarch64`: 64,310, `smoke2_aarch64`: 283, `vetrac2_aarch64`: 47,710).
- Existing `LINUX/`, `FREEBSD/`, `NETBSD/`, `OPENBSD/`, `WINDOWS/`, and `v0.0.0/` seeds were untouched and `build_compl.sh` reached its byte-identical fixpoint.
