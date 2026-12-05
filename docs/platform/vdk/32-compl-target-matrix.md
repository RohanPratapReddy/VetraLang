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

| Target | `compl --target` name | `compl` back end | seeds v0.0.0, v0.0.1, v0.0.2 |
| :--- | :--- | :--- | :--- |
| x86-64 Linux | `x86_64-linux` | **run** | **run** |
| x86-64 Windows | `x86_64-windows` (refused: not built) | not written | not written |
| x86-64 macOS | `x86_64-macos` (refused) | not written | not written |
| x86-64 FreeBSD | `x86_64-freebsd` (refused) | not written | not written |
| x86-64 NetBSD, OpenBSD | no name yet (refused as unknown) | not written | not written |
| ARM64 Linux | `aarch64-linux` (refused) | not written | not written |
| ARM64 Windows, macOS (Apple Silicon), FreeBSD | `aarch64-windows`, `aarch64-macos`, `aarch64-freebsd` (refused) | not written | not written |
| ARM64 NetBSD, OpenBSD, Android, iOS | no name yet | not written | not written |
| RISC-V 64 Linux | `riscv64-linux` (refused) | not written | not written |
| vector extensions: x86-64 (beyond what `compl` emits today), NEON/SVE, RVV | none | not written | not written |
| AMD GPU, NVIDIA GPU | none | not written for host programs; the kernel and translation trees have their own state | not written |

The seed folders hold tracked sources only for `x86_64/LINUX`. The x86-64 Linux first stage contains parts named for ARM and RISC-V emitters;
what they cover has not been examined and nothing is claimed for them.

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
