# `mvc` targets: what exists, what each check does there, what is missing

Owner order of 2026-12-05: `mvc`, with its development checks, testing framework, dead code detection and `nano-debug`, for x86-64, ARM64, RISC-V,
microcontrollers and further targets. Companion of [27-mvc-development-checks.md](27-mvc-development-checks.md).

Labels, used strictly: **run** (built and executed in a test), **bytes** (built and checked only as assembly, objects or encodings; nothing executed),
**none** (not built). No emulator, cross debugger or board exists on the development host, and none is installed or flashed.

## 1. Targets

| Target | Code generation | Evidence | User library |
| :--- | :--- | :--- | :--- |
| x86-64 | built | **run** on this host | yes |
| AArch64 | built (`back/arm64/`) | **bytes** on this host: assembles with `clang`; the job `cross` of `testing.yml` runs programs and comparisons under a user mode emulator on a runner (reported passing in run 47493280338) | none |
| RISC-V RV64IMAC, RV64GC | built (`back/riscv64/`) | **bytes** on this host, the same job and run | none |
| ARM Cortex-M: ARMv6-M, ARMv7-M, ARMv7E-M, ARMv8-M Baseline and Mainline (`--target=armv6m`, `armv7m`, `armv7em`, `armv8m-base`, `armv8m-main`; `back/thumb/`) | built, firmware and kernel profiles; integer code, no FPU, DSP or TrustZone instructions | **bytes**: assembles with `clang` (`run/narrow_targets`); never linked or executed | none |
| ARM Cortex-A and Cortex-R, 32 bit: ARMv7-A, ARMv7-R, Thumb code (`--target=armv7a`, `armv7r`; the Cortex-M back end) | written 2026-12-05, firmware and kernel profiles; no hardware divide instructions, no `@interrupt`, no chip descriptions or start up code; `runtime_fault_entry` for an exception table of the program reports the exception mode's link register. Entry from an ARM state vector table is the program's | **syntax**: the core and parts sources assembled with `clang`; nothing linked or run | none |
| ARM instruction set code: ARMv4T, ARMv5TE, ARMv6K, ARMv7-A, ARMv7-R (`--target=armv4t`, `armv5te`, `armv6k`, `armv7a-arm`, `armv7r-arm`) | written 2026-12-05, firmware and kernel profiles; Section 10 | **syntax**: toolkit and parts sources assembled with `clang`; nothing linked or run | none |
| RISC-V RV32IMAC, `ilp32` (`--target=riscv32`; `back/riscv32/`) | built, firmware and kernel profiles | **bytes**, the same test | none |
| RV32 without M or A, RV32E | built, selected by a chip description ([29-mvc-chips.md](29-mvc-chips.md)) | images linked once; the routines that replace missing instructions never run | none |
| RV32 with floating registers, `ilp32f` and `ilp32d` (`--rv32-float=single` or `double` with `--target=riscv32`; `riscv.isa` of a chip) | written 2026-12-05. `mvc` writes no floating arithmetic here: objects carry the convention and link with hard float code; `@interrupt` functions also keep `f0` to `f7`, `f10` to `f17`, `f28` to `f31` and `fcsr`; `library/kernel` switches `fs0` to `fs11`; chip start up code enables the unit (`mstatus.FS`), without a chip the program does. `fs` registers changed by `$asm` are restored by the block. Predicates `target_feature = "riscv-f"`, `"riscv-d"` | **syntax**: a probe assembled with `clang`; nothing linked or run | none |
| 32 bit x86, 80486 and later (`--target=i386` or `x86`; `back/x86/`) | written 2026-12-05, firmware and kernel profiles; integer code, flat memory | **syntax**: test parts and the toolkit facades assembled with the host `as`, parts of the disassembly read; nothing linked or run. Section 9 | none |
| WebAssembly `wasm32` with bulk memory and atomics (`--target=wasm32`; `back/wasm/`) | built, firmware and kernel profiles, relocatable objects | **bytes**: assembles with `clang` (`run/wasm_target`); never linked (no WebAssembly linker here) or executed | none |
| Xtensa, Core Architecture with the Windowed Register Option, little-endian (`--target=xtensa`; `back/xtensa/`) | built, firmware and kernel profiles, relocatable objects | **bytes**: assembles with `clang` (`run/xtensa_target`); never linked or executed | none |
| AVR: AVRe, AVRe+, AVRxm, AVRxt with a 16 bit program counter and `CALL`, `JMP` (`--target=avr`, assembled as `avr5`; `back/avr/`) | built, firmware and kernel profiles, relocatable objects | **bytes**: assembles with `clang` (`run/avr_target`); never linked or executed | none |
| AVR without `CALL` and `JMP` (ATtiny85) and the ATmega2560, selected by a chip description; Xtensa with the CALL0 convention (ESP8266) | built for the AVR parts (images linked once); CALL0 **written, untested** | page 29 | none |
| MSP430, small model, 16 bit addresses (`--target=msp430`; `back/msp430/`) | written 2026-12-05, firmware and kernel profiles; Section 11 | **syntax**: a part and the toolkit core assembled with `clang`; nothing linked or run | none |
| MIPS32 release 2, little endian: PIC32 (`--target=mipsel`; `back/mips/`) | written 2026-12-05, firmware and kernel profiles; Section 12 | **syntax**: a part, the shared narrow parts and the toolkit core assembled with `clang`; nothing linked or run | none |
| LoongArch64, LA64 base instructions (`--target=loongarch64`; `back/loongarch64/`) | written 2026-12-05, firmware and kernel profiles; Section 13 | **syntax**: a part, the shared narrow parts and the toolkit facades assembled with `clang`; nothing linked or run | none |
| Hexagon, scalar integer code (`--target=hexagon`; `back/hexagon/`) | written 2026-12-05, firmware and kernel profiles; Section 14 | **syntax**: a part, the shared narrow parts and toolkit facades assembled with `clang`; nothing linked or run | none |
| PowerPC, 32 bit, big endian (`--target=powerpc`; `back/powerpc/`) | written 2026-12-05, firmware and kernel profiles; Section 16 | **syntax**: a part, shared narrow parts, the library and toolkit facades assembled with `clang`; nothing linked or run | none |
| SPARC Version 8, 32 bit, big endian (`--target=sparc`; `back/sparc/`) | written 2026-12-05, firmware and kernel profiles; Section 17 | **syntax**: a part, a shared narrow part, the core and toolkit facades assembled with `clang`; nothing linked or run | none |
| 8051 (`--target=8051`; `back/mcs51/`), mvc's own assembler and linker | written 2026-12-05, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 8 | **linked**: probes built into images by mvc itself, some bytes read; no independent assembler or simulator, nothing run | none |
| STM8 (`--target=stm8`; `back/stm8/`), mvc's own assembler and linker | written 2026-12-05, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 9 | **linked**: probes built into images by mvc itself, vector table and startup bytes read against PM0044; no independent assembler or simulator, nothing run | none |
| PIC10 baseline 12-bit (`--target=pic10`; `back/pic10/`), mvc's own assembler and linker | written 2026-12-06, firmware and kernel profiles, 8/16-bit values; static call-graph checks (no `@interrupt`, no recursion, no indirect calls, depth <= 2 total); [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 15 | **linked**: probes built into images by mvc itself for `pic10f200` and `pic10f202`, ELF32 little-endian `EM_MCHP_PIC` (204) header, all 33 opcodes, reset/startup (`FSR` mask `andlw 0x1f`), `.runtime.data_init`, and `CALL main` bytes read against Microchip DS40001239F; no independent assembler or simulator, nothing run | none |
| PIC16 mid-range 14-bit (`--target=pic16`; `back/pic16/`), mvc's own assembler and linker | written 2026-12-06, firmware and kernel profiles; static call-graph checks (no recursion, no indirect calls, depth <= 6, disjoint main/IRQ); [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 14 | **linked**: probes built into images by mvc itself, ELF32 little-endian `EM_MCHP_PIC` (204) header, reset (`0x0000`) and IRQ (`0x0004`) vectors, startup sequence, and `.data` bytes read against Microchip DS39582C; no independent assembler or simulator, nothing run | none |
| PIC18 (`--target=pic18`; `back/pic18/`), mvc's own assembler and linker | written 2026-12-05, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 10 | **linked**: probes built into images by mvc itself, ELF32 little-endian `EM_MCHP_PIC` header, vector table, and startup bytes read against DS40001412G; no independent assembler or simulator, nothing run | none |
| PIC24 / dsPIC (`--target=pic24`; `back/pic24/`), mvc's own assembler and linker | written 2026-12-05, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 11 | **linked**: probes built into images by mvc itself, ELF32 little-endian `EM_DSPIC30F` (118) header, reset/IVT vectors, and startup bytes read against DS70000157G; no independent assembler or simulator, nothing run | none |
| TI C2000 / TMS320C28x (`--target=c2000`; `back/c2000/`), mvc's own assembler and linker | written 2026-12-06, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 12 | **linked**: probes built into images by mvc itself, ELF32 little-endian `EM_TI_C2000` (141) header, CPU vector table, startup sequence (`C28OBJ`/`C28ADDR`/`C28MAP`), `LCR main`, and `.data` bytes read against TI SPRU430F; no independent assembler or simulator, nothing run | none |
| SuperH / SH-4 (`--target=sh4`, alias `--target=superh`; `back/sh4/`), mvc's own assembler and linker | written 2026-12-06, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 13 | **linked**: probes built into images by mvc itself, ELF32 little-endian `EM_SH` (42) header, reset/`VBR` exception/interrupt vector stubs (`+0x000`/`+0x100`/`+0x400`/`+0x600`), startup sequence, literal pools, `RTE`, and `.data` bytes read against Renesas SH-4 Software Manual Rev. 6.00; no independent assembler or simulator, nothing run | none |
| Renesas RX / RXv1–RXv2 (`--target=rx`; `back/rx/`), mvc's own assembler and linker | written 2026-12-06, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 16 | **linked**: probes built into images by mvc itself for `rx62n` and generic `rx`, ELF32 little-endian `EM_RX` (173) header, Fixed Vector Table (`0xFFFFFFD0..0xFFFFFFFF`, reset at `0xFFFFFFFC`), Relocatable Vector Table (`INTB`), startup sequence, `bsr.a main`, `pushm`/`popm`/`rte`, and `.data` bytes read against Renesas R01US0032EJ0120 Rev. 1.20 and R01UH0033EJ0130 Rev. 1.30; no independent assembler or simulator, nothing run | none |
| Infineon TriCore / TC1.6.x AURIX (`--target=tricore`; `back/tricore/`), mvc's own assembler and linker | written 2026-12-06, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 17 | **linked**: probes built into images by mvc itself for `tc275` and generic `tricore`, ELF32 little-endian `EM_TRICORE` (44) header, reset entry (`0x80000000`), CSA free-list init (`FCX`/`LCX`/`PCXI`), `BTV` `.traps` (256-byte aligned), `BIV` `.vectors` (8192-byte aligned), `call main`, `svlcx`/`rslcx`/`rfe`, `disable d13`/`restore d13`, and `.data` bytes read against Infineon TriCore TC1.6.2 Architecture Manual Vol. 2 V1.2.2; no independent assembler or simulator, nothing run | none |
| Synopsys ARC / ARCv2 HS & EM (`--target=arc`, alias `--target=arcv2`; `back/arc/`), mvc's own assembler and linker | written 2026-12-06, firmware and kernel profiles; [34-mvc-assembler-and-objects.md](34-mvc-assembler-and-objects.md), Section 18 | **linked**: probes built into images by mvc itself for `arc_hsdk` and generic `arc`, ELF32 little-endian `EM_ARC_COMPACT2` (195) header, 1024-byte-aligned `.vectors` (`INT_VECTOR_BASE` aux `0x25`), middle-endian 32-bit instructions and `limm` words, `sr r0, [0x25]`, `bl main`, `rtie`, `clri r12`/`seti r12`, and `.data` bytes read against Synopsys ARCv2 ISA PRM Ver. 6359-004, ARCv2 ABI Ver. 4092-006, and HSDK User Guide Ver. 5793-002; no independent assembler or simulator, nothing run | none |
| AVR, original instruction set (`--target=avr2`) and XMEGA chips | written 2026-12-05; [29-mvc-chips.md](29-mvc-chips.md), Section 11 | **syntax**: probes assembled with `clang`; nothing linked or run | none |
| AVR, reduced core (`--target=avrrc`; `back/avr/reduced.vtra`) | written 2026-12-05, firmware and kernel profiles, values to 32 bits; [29-mvc-chips.md](29-mvc-chips.md), Section 11 | **syntax**: a part and a start up text assembled with `clang`; nothing linked or run | none |
| the AVR core without data memory (refused: `--target=avr1`); 32 bit LoongArch (refused: `loongarch32`); Xtensa big-endian; the large model of MSP430X (refused: `msp430x`); big endian and 64 bit MIPS (refused: `mips`, `mips64`, `mips64el`); every other processor (enhanced mid-range PIC16, and others) | none; `--target` refuses an unknown name (`unsupported_target`) | **run** (the refusals made before 2026-12-05) | none |

## 2. Checks per target, today

| Check | x86-64 | AArch64, RV64 | 32 bit targets |
| :--- | :--- | :--- | :--- |
| development default, refusal of disabling switches | **run** | the command line is the same program; no test of its own for these targets | the same program; the refusals of the targets are cases (`narrow_*`) |
| syntax and type errors | **run** | front end shared; target refusals have cases for both | front end shared, with 32 bit `usize`; target refusals have cases |
| logic and dead code warnings | **run** | produced by the shared front and middle end; no test of its own for these targets | the same, no test of its own |
| bounds, overflow, shift, divide, conversion traps | **run**, with line and advice | **bytes**: with line and advice in development user programs, the reason only elsewhere | **bytes**: development hands kind, file and line to a hook (Section 6); production is an undefined instruction |
| null and wild access report, stack budget, time budget | **run** (user programs) | **bytes** (user programs): the same runtime, with the Linux system call numbers, signal layout and register places of the target; never executed | **bytes**: a stack limit test at every function entry and a fault entry the program installs; null test and time budget in firmware **written, untested** (page 29, Section 5) |
| memory budget, leaks | **run** (user programs with the user library) | the user library and the heap part of the runtime for these targets: **written, untested** (Section 5) | memory budget over the program's allocator **written, untested**; no leak report |
| `--exercised` | **run** | **bytes** | firmware and kernels through a hook of the program: **written, untested** |
| testing framework | **run** | builds for the target and starts through a program the user names; that logic is **run** with a stand in on x86-64, never with a program of these targets | none: it builds user programs, which these targets refuse |
| `nano-debug` findings (source patterns) | **run** | produced by the shared front end (`--static`); no test of its own for these targets | produced with `--static`, no test of its own |
| `nano-debug` run report | **run** (user programs) | none | none |

## 3. How checks are to report where there is no operating system

| Target kind | Detection | Report | Limit to state |
| :--- | :--- | :--- | :--- |
| any target, logic under test | the program's logic built as a hosted x86-64 test over imitated registers and calls | the host runtime and the testing framework | shows nothing about the target's own code generation, timing or hardware |
| traps of generated code | the same guards as on the host | a hook the program supplies (`kind`, file and line number) that writes to its own debug channel; without a hook an undefined instruction | a hook that itself fails reports nothing |
| Cortex-M faults | HardFault, and where the core has them UsageFault, BusFault and MemManage handlers | the hook, with the stacked program counter; a line table or the address for an off target lookup | ARMv6-M has HardFault only |
| RISC-V faults | the machine mode trap handler (`mcause`, `mepc`, `mtval`) | the hook | `mtval` may read zero on some parts |
| stack | where the core has a stack limit register or memory protection, that; otherwise a check at function entry against a limit the build is given | the hook | an entry check misses assembly and interrupt frames unless they are counted into the limit |
| time | a hardware timer or watchdog the program owns | the hook | `mvc` cannot take a timer by itself |
| memory | no heap is assumed; budgets apply only to an allocator that reports to the runtime | the hook | static and stack use are known at build time only in part (recursion, indirect calls) |
| AVR, Xtensa | guards and entry checks; no fault report is built for either | the hook | Xtensa exceptions depend on options a processor is configured with; AVR has no fault exception in the instruction set manual |

Development stays the default and these checks stay mandatory there; only `--build=production` removes them. What a small target cannot hold must be
named by the build, never silently dropped. What is implemented of this section is in Section 6; the rest is design. For AVR and Xtensa the encodings
and conventions follow the documents named in Section 8; nothing here or there has been confirmed on a processor.

## 4. Targets with narrow pointers and the dtype rules

On AVR pointers, function addresses, `usize` and `isize` are 16 bits wide and no type is larger than 32767 bytes; Section 8 has the rest. The
following is about the targets with 32 bit pointers (RV32, Cortex-M, `wasm32`, Xtensa). Pointers, function addresses, `usize` and `isize` are 32 bits wide; sized names keep their size; a slice is two words of 32 bits. Every temporary
still takes 8 bytes of the frame and holds its value extended to 64 bits, so generated code is large and uses much stack for a microcontroller.
64 bit arithmetic is written inline over two registers; 64 bit division, on ARMv6-M all division, the 64 bit product on cores without a long
multiplication and the overflow test of a 64 bit product are functions of `library/core/wide.vtra`, of which only those a program reaches are
written into its object. A 64 bit offset into an object is narrowed with a bounds trap when bounds checks are on.

Refused by name on these targets: the user profile, `--seed-dialect`, `-g`, `--stack-probe`, `--pic` on Cortex-M, floating point, system calls,
volatile accesses of 64 bits and, except on `wasm32`, atomic accesses of 64 bits (`access_too_wide`), `$asm` inputs and outputs wider than 32 bits (`assembly_too_wide`), more than four
`$asm` inputs or a clobber of `r7` to `r11` on Cortex-M, `atomic_fetch_add` and `atomic_compare_exchange` on ARMv6-M (unless
`--armv6m-masked-atomics`, Section 18), local objects aligned to more
than 8 bytes. Local objects of 8 bytes or more start on 8 bytes (16 on the 64 bit targets). There is no linker for these targets on this host:
`-c` and `-S` work, a linked image needs `--ld=PATH` and has never been made. An access that is not aligned faults on ARMv6-M and may trap
elsewhere; `mvc` does not test for it.

## 5. Order of work

| Step | Work | Verification possible on this host |
| :--- | :--- | :--- |
| 1 | AArch64 and RV64: trap reports with line and advice; the runtime (signals, line table, budgets) for Linux user programs; add its tests to the job `cross` | **bytes** only; **run** only when the job has run |
| 2 | AArch64 and RV64: the testing framework starts programs through a command the user names (an emulator on the runner) | framework logic **run** with a stand in command |
| 3 | pointer width made a property of the target in the shared compiler | x86-64 and 64 bit outputs must stay byte identical |
| 4 | RV32, then ARMv7-M, ARMv6-M, ARMv8-M: encodings, calling conventions, helpers, hooks of Section 3 | byte level tests against the published instruction formats, assembled output compared with `clang` |
| 5 | AVR, Xtensa, as far as their documents allow | **bytes** |

## State

Step 1: written and **bytes** only. Development user programs for AArch64 and RV64 carry the runtime; objects of the `development_*`, trap and layout
tests assemble with `clang` and leave no symbol undefined. No linker for these targets is on this host, so no program for them has been linked or
executed. The job `cross` now names the tests `development_caller_line`, `_null`, `_null_call`, `_null_line`, `_time`, `_wild` and
`struct_function_forms`; it has not run, so the signal and register layouts the runtime assumes are unconfirmed. `development_stack` is left out of it:
under a user mode emulator the program's stack is not sized by the limit the runtime sets, so the stack budget report is not expected there.

Budgets given for a build that carries no runtime (no `main`, kernel or firmware profile) are refused (`no_budget`) instead of being ignored.

Later (**written, untested**; the review of 2026-12-05 found that the compiler still left `library/user` out on both targets and that their
development entries did not start the heap part, fixed both, and compiled and assembled `development_leak`, `development_memory` and
three other tests of the library for both, nothing linked or run): the user library for Linux AArch64 and RV64. Call numbers and the folder flag are in
`library/user/numbers.vtra` (compared with `asm-generic/unistd.h`); where a call differs in form (remove, rename, fork, readiness, signal record,
thread start in assembly) there is a function for each target. With it the memory budget and the leak report are admitted on both targets. The job
`cross` names `development_leak` and `development_memory`; it has not run. The signal record, the folder flag of AArch64 and the thread start have
not been confirmed on a system of these targets.

Step 2: built. `mvc_testing --target=NAME --run-with=PROGRAM` is run in `mvc/run/testing_framework.vtra` with a stand in written in `mvc`; no emulator
or board has been used. The processor budget then counts what the emulator spends as the system sees it.

Step 3: built. The `-S` output and diagnostics of the test sources for the three 64 bit targets were byte identical before and after (649
compilations with the one library; the one difference is the longer list of `target_arch` values in the `unknown_cfg` message).

Step 4: written and **bytes** only, as Section 1 says. What was compared with `clang`: the places of the arguments of two functions of
`run/parts/narrow_words.vtra`, one for `ilp32` and one for AAPCS32, read by eye. The helper functions are **run** on x86-64 against the
processor's own 64 bit results (`run/wide_arithmetic`); that tests their source, not the code the 32 bit back ends make of it. No instruction
sequence of either back end has ever been executed, and no object has been linked, so errors that an assembler accepts are possible.

Step 5: built and **bytes** only, from documents the owner provided (Section 8). No instruction sequence has been executed.

## 6. Bare metal development run time (targets with narrow pointers)

Differences from the table below: on `wasm32` the report ends in `unreachable`, the stack of local variables is tested against `runtime_stack_limit` and
there is no fault entry; on Xtensa the report does not mask interrupts, ends in `ILL`, and there is no fault entry; on AVR the report masks
interrupts and stays in a loop, there is no fault entry, and a trap of a production build is `CLI` and a jump to itself.

Mandatory in a development build, left out only by `--build=production` (where a trap is `unimp` or `udf` with its kind). The build prints one line
naming what is not carried. The null pointer test, the record of exercised functions and the time and memory budgets over the program's own timer
and allocator are described in [29-mvc-chips.md](29-mvc-chips.md), Section 5 (written, untested). Asynchronous functions are available on every
target and in every profile (written, untested): [30-mvc-async.md](30-mvc-async.md).

| Part | Behaviour |
| :--- | :--- |
| report | every trap of generated code calls a stub of its line; the stubs end in the weak `runtime_bare_report`, which masks interrupts, calls `runtime_trap_report(uint32 kind, *char8 file, uint32 line)` once and then executes an undefined instruction |
| hook | the program defines `runtime_trap_report` and writes to its own debug channel (serial port, trace unit, memory); the default returns at once |
| kinds | 1 bounds, 2 overflow, 3 divide, 4 shift, 5 undefined, 6 conversion, 7 stack limit, 8 fault |
| stack | every function entry tests the frame and its outgoing arguments against `__runtime_stack_limit`; past it the stack pointer is set to `__runtime_stack_top` and kind 7 is reported. Both symbols come from the program's linker script; without them the link fails |
| faults | the weak `runtime_fault_entry` is for the program to install (vector table entries on Cortex-M; `mtvec` or `stvec` on RISC-V, which needs it aligned to 4); it reports kind 8, no file, and the address of the faulting instruction as the line |
| memory | the report needs `.bss` zeroed (the flag that stops a report from reporting itself) |

Limits: some stack is written before the test, and the limit needs that margin: on RISC-V the 64 bytes of registers an interrupt handler saves; on
Cortex-M the 24 bytes every function pushes on entry and the 32 bytes the processor stacks for an exception; `$asm` and naked functions are not tested; there is one limit, so a program with several stacks (tasks) must
keep them above it or build its own test; a second stack pointer limit register (ARMv8-M) and memory protection are not used.

## 7. Platforms

| Platform | State |
| :--- | :--- |
| bare metal firmware and kernels | x86-64: images linked and inspected, never booted; every other target: **bytes** (objects) |
| UEFI | x86-64 only (`--format=efi`): linked and inspected, never started |
| Linux user programs | x86-64 **run**; AArch64 and RV64 **bytes** without the user library; their user library **written, untested** |
| FreeBSD (`--os=freebsd`; x86-64, AArch64, RV64) | user programs with direct system calls: static programs on x86-64, on the other two with `--ld`. **bytes** |
| NetBSD (`--os=netbsd`) | x86-64: static programs with direct calls; AArch64: objects over the C library, linked there. `getrandom` and `mmap` are refused. **bytes** |
| OpenBSD (`--os=openbsd`) | objects over the C library, linked there. **bytes** |
| macOS, Apple Silicon included (`--os=macos`) | Mach-O objects over the system library, linked there. Arguments on the stack of a narrow type, `-g`, `@weak`, `@used` and sections are refused. **bytes** |
| Windows (`--os=windows`) | x86-64: PE programs linked with the MinGW linker and `kernel32` where the host has them; AArch64: COFF objects. No unwind tables or data imports from libraries. Development programs report faults (below). **bytes** |
| real time operating systems | no code generation of their own: firmware profile objects use the C convention through `$extern`. Bindings for CMSIS-RTOS2 and the FreeRTOS kernel with adapters for asynchronous tasks (page 29, Section 10): **bytes**, never linked with a system. One stack limit for all tasks |
| WebAssembly | Section 1; objects only. **bytes** |

In development, programs of the other systems carry the traps of generated code with their line, and the build names what is missing: stack, time
and memory budgets, leak report and the `nano-debug` run.

Signal fault reports on macOS and the BSD systems (written 2026-12-05, objects assembled, never run on any of these systems; records, flags and
numbers from `freebsd/freebsd-src` release 14.2.0, `apple-oss-distributions/xnu`, `openbsd/src`, `NetBSD/src`):

| System | Installed by | Report |
| :--- | :--- | :--- |
| FreeBSD (x86-64, AArch64, RV64) | the entry mvc writes | null, wild, stack exhausted, calls through null, illegal instructions and arithmetic faults, with the line and the callers |
| macOS (AArch64, x86-64) | a constructor (`__mod_init_func`) of the program that holds `main` | the same; the runtime declares `sigaction` and `sigaltstack`, so a program's own declarations must agree. `arm64e` is not covered |
| OpenBSD (x86-64, AArch64, RV64) | a constructor (`.init_array`) | with the line and the callers, from `struct sigcontext` of each processor; no signal stack, so a used up stack ends the program silently |
| NetBSD, AArch64 | a constructor (`.init_array`) | with the line and the callers; signal stack set |
| NetBSD, x86-64 with direct calls | the entry mvc writes, by `__sigaction_sigtramp` (340, version 2) and `__sigaltstack14` (281) | the same as FreeBSD; the way back the kernel asks for is a function that ends the program, since the handler never returns |

A handler the program installs for one of these signals replaces the report.

Windows fault reports (written 2026-12-05, a program linked here, never started): the entry mvc writes installs a filter with
`SetUnhandledExceptionFilter` and asks `SetThreadStackGuarantee` for 64 KiB on the first thread. Access violations are reported as null (below
64 KiB) or invalid accesses with the line, calls through null with the calling line, stack exhaustion, invalid instructions and arithmetic faults
by name, with the callers from the frame pointers. Record places and status codes: `winnt.h` as the MinGW headers of this host state them,
x86-64 and ARM64. A filter set by the program, or by a library, replaces it; AArch64 objects linked elsewhere get it only through the entry
mvc writes.

The toolkit (`vetra/vdk/vre/vlib/mvc`) on the 32 bit targets: `communication`, `core`, `drivers`, `filesystem`, `formats`, `handover`, `memory`,
`network`, `operations`, `services`, `verify`, `arch/arm64` and `arch/riscv64` were accepted when compiled facade by facade for `riscv32` and
`armv7m` (compiling shows nothing about behaviour with 32 bit sizes); `arch/x86_64` and `firmware` (Microsoft x64 convention of UEFI) are x86 only.
`hardware` and `kernel` have 32 bit forms: a register bus on memory mapped registers refuses accesses of 64 bits there, and the deferred work queue
counts in words of the pointer's width (`every_module_builds` compiles both). On MSP430 the memory mapped bus takes accesses of one and two
bytes inside the 64 KiB of addresses, and the deferred queue holds at most 0x4000 pieces (written 2026-12-05, compiled only). Device barriers
on SPARC, Xtensa, AVR and MSP430 are `mvc`'s own full fence (the module's header says what that rests on); WebAssembly has none. `library/kernel`
of the compiler switches stacks on x86-64, RV32 and Cortex-M (the last two never run); its spinlock, and so the facade, needs fetch and add and
compare and swap on words of 32 bits and is refused by name on SPARC V8, Xtensa, ARMv4T, ARMv5TE, ARMv6-M, AVR and MSP430. Paging, privilege and
fault pieces stay x86-64 only. The toolkit is not offered for AVR.

## 8. AVR and Xtensa

Sources, read as reference only and not part of the repository: Microchip, AVR Instruction Set Manual (DS40002198); the GCC wiki page on the
avr-gcc ABI; Cadence, Xtensa Instruction Set Architecture Summary (RI-2021.8), sections 4.2, 6.1, 10.1 and chapter 8.

| Subject | AVR | Xtensa |
| :--- | :--- | :--- |
| calls | arguments in `r25` down to `r8` in even registers; more are refused (the stack layout of arguments is not stated byte by byte in the ABI page); results in `r18` to `r25` | `call8`, six argument words, 64 bit values in even pairs; the rest on the stack |
| frames | `Y`; every function saves `r2` to `r17` and `Y` (18 bytes, before the stack test); at most 32000 bytes | `ENTRY` and `RETW`; at most 32752 bytes; 32 bytes of save areas |
| arithmetic | byte by byte; products by a routine of the output, quotients from `library/core/wide.vtra`; no `MUL` | products by a routine of the output, quotients from the core library: multiply and divide instructions are options |
| volatile, atomics | volatile one byte only; atomics of one and two bytes with `SREG` saved and `CLI` | volatile up to 32 bits; atomic loads and stores; exchange and fetch and add refused (the conditional store is an option) |
| interrupts | `@interrupt` refused (vector numbers belong to a device) | `@interrupt` refused (vectors and levels depend on the configuration) |
| layout | `mvc`'s own natural alignment; agreement with avr-gcc structures is not established | packed layouts with unaligned members are refused |
| core library | without `registers`, `ring`, `timer` | without `interrupts` |
| the program supplies | `__SREG__`, `__SP_L__`, `__SP_H__`, start up code (copies `.rodata` and `.data` to the data space, clears `.bss`, sets the stack, keeps `r1` zero), linker script, `__runtime_stack_limit`, `__runtime_stack_top` | window overflow and underflow handlers, a linker script that places literals, start up code, the two stack symbols |

Constant data of AVR lies in the data space (no use of program memory for data). The last row is what a build without a chip leaves to the program;
with `--chip` `mvc` writes the start up code, vector table and linker script, and Xtensa may be built for CALL0: [29-mvc-chips.md](29-mvc-chips.md).

## 9. 32 bit x86 (written 2026-12-05, syntax compiled only)

| Subject | 32 bit x86 |
| :--- | :--- |
| processors | 80486 and later: generated code is assembled under `.arch i486` without the floating point unit; `$asm` blocks may use anything the assembler knows |
| calls | System V i386: every argument on the stack (4 or 8 bytes), results in `eax` and `edx`, `ebx`, `esi`, `edi` and `ebp` kept by the called function, stack on 16 at a call |
| layout | 64 bit integers in structures on a multiple of 4, as that convention has them; agreement with a C compiler is not tested |
| `$asm` | `$target <- "x86"` (`i386`), Intel syntax; inputs in `eax`, `ecx`, `edx`, `ebx`, `esi`, `edi`, output from `eax` |
| interrupts | `@interrupt` functions save the eight general registers and end in `IRETL`; `(frame, uint32 code)` for vectors with an error code. Segment registers are not reloaded |
| atomics | one, two and four bytes (`LOCK CMPXCHG`, `LOCK XADD`, `XCHG`); 64 bit atomics and volatile accesses are refused |
| development run time | as Section 6; `runtime_fault_entry` for vectors without an error code, `runtime_fault_entry_code` for those with; both take it that the privilege level did not change |
| images | `-c` and `-S` use the host `as --32`; a link uses `ld -m elf_i386` (or `--ld`) with the program's script. With `--chip=pc-multiboot` mvc writes a Multiboot header, start up code and script (page 29, Section 4.1) |
| memory | one flat model; `ds` and `es` name the same memory (copies use string instructions) |
| refused by name | the user profile, `--pic`, `-g`, `--stack-probe`, floating point, system calls |
| core library | `ports`, `timer` (two word ticks) and the kernel spinlock have 32 bit x86 forms; `interrupts` (the table of x86_64), paging, privilege, faults and context switching do not |

## 10. ARM instruction set code (written 2026-12-05, syntax compiled only)

| Subject | ARM instruction set (A32) code |
| :--- | :--- |
| targets | `armv4t` (ARM7TDMI, ARM9TDMI), `armv5te` (ARM9E, XScale), `armv6k` (ARM11), `armv7a-arm`, `armv7r-arm`. ARMv4 without BX (StrongARM) has no target; ARMv6 parts without the K additions (ARM1136 before r1) take `armv5te` |
| back end | the Thumb selection in unified syntax, assembled with `.arm`; calls follow the AAPCS, integers only |
| older cores | `armv4t` and `armv5te`: narrow values are extended by shifts, atomic reads and writes carry no barrier (one core), `atomic_fetch_add` and `atomic_compare_exchange` are refused; `armv4t` calls through addresses with `MOV LR, PC; BX` |
| `armv6k` | exclusive access of one, two and four bytes; the barrier is the CP15 operation (it needs `r5`) |
| divide | software on every one of these targets |
| `$asm` | `$target <- "arm"` or `"thumb"` selects blocks for both instruction sets; `@cfg(target_feature = "thumb-mode")` tells them apart |
| interrupts | `@interrupt` is refused: exception entry is a `@naked` function with `$asm`; `runtime_fault_entry` for the program's vector table masks IRQ and FIQ |
| library | context switching has a form without BLX; `panic_stand` masks through the status register and loops without WFI; the RP2040 second core start exists only in Thumb code; the spinlock needs `armv6k` or later |
| absent | mixing with Thumb objects (untested), hosted programs. Chip descriptions and start up code: `bcm2835`, `sam9x60`, `sama5d27` (page 29, Section 4.1) |

## 11. MSP430 (written 2026-12-05, syntax compiled only)

Sources, read as reference only and not part of the repository: Texas Instruments, MSP430x2xx Family User's Guide (SLAU144K) and MSP430 Embedded
Application Binary Interface (SLAA534A). The places of arguments of one C probe were also compared with what `clang` makes of it.

| Subject | MSP430 |
| :--- | :--- |
| processors | the 16 bit CPU with code and data in the small model (16 bit addresses), which MSP430X parts run below 64 KiB. `--target=msp430x` (the large model, 20 bit addresses) is refused |
| calls | `r12` to `r15` carry the first arguments: 16 bits one register, 32 bits two (or `r15` and a word of the stack), 64 bits all four or the stack, after which later arguments may still take them. `r4` to `r10` are kept by the called function, results in `r12` to `r15`. On the stack every word of an argument takes 2 bytes, bytes included, as GCC and Clang place them; the TI document packs bytes, so TI's own compiler is not expected to agree there |
| frames | `r4` is the frame pointer; every function saves `r4` to `r10` (14 bytes, before the stack test); at most 32000 bytes |
| arithmetic | word by word; products by a routine of the output, quotients and checked 64 bit products from `library/core/wide.vtra`. The hardware multiplier, a peripheral of some devices, is not used |
| memory | loads and stores that are not volatile move byte by byte, so packed and odd addresses are safe. Volatile and atomic accesses of two bytes are one word access; a development build traps an odd address (kind 5), as the processor would silently reach the byte before it |
| atomics | one and two bytes, made indivisible by clearing GIE with the status register saved; a non maskable interrupt is not held off |
| interrupts | `@interrupt` functions save `r4` to `r15` and end in `RETI`; the one parameter, if written, is the address of the saved status register, the program counter behind it. The vector table is the program's |
| `$asm` | `$target <- "msp430"`; at most four inputs in `r12` to `r15`, output from `r12`; 16 bits at most; `r0` to `r4` cannot be clobbered |
| development run time | as Section 6; no fault entry (the processor resets on its faults); a trap of a production build clears GIE and stays at one place. Without a chip description the program supplies `__runtime_stack_limit`, `__runtime_stack_top`, start up code and the linker script; the limit needs room for the 14 bytes a function saves and the 10 more of a handler |
| images | `-c` and `-S` use `clang` (whose MSP430 target it marks experimental); a link needs `--ld` and the program's script, and has never been made |
| refused by name | the user profile, `--pic`, `-g`, `--stack-probe`, floating point, system calls, volatile and atomic accesses of 32 and 64 bits, `$asm` values wider than 16 bits |
| library | the core facade without `registers`, `ring`, `timer`; no `library/kernel`; chip descriptions and a device library: page 29, Sections 4.1 and 13; the toolkit core facade compiles, the rest of the toolkit was not tried |
| unconfirmed | no instruction sequence has been executed; agreement of structure layouts with another compiler is not tested |

## 12. MIPS32 release 2, little endian (written 2026-12-05, syntax compiled only)

Sources, read as reference only and not part of the repository: Microchip, PIC32 Family Reference Manual, Section 2 (DS61113E) and MPLAB XC32
C/C++ Compiler User's Guide (DS50001686J). The XC32 guide gives the register uses and the four argument registers with room for them on the
stack; the finer rules of the O32 convention (a 64 bit value in an even and odd pair) are as `clang` and GCC place arguments.

| Subject | MIPS32 |
| :--- | :--- |
| processors | MIPS32 release 2, little endian, MIPS32 encoding: the cores of PIC32MX and, outside microMIPS, PIC32MZ. Big endian, 64 bit, MIPS16e and microMIPS code are not built |
| calls | O32: `$a0` to `$a3`, a 64 bit value in an even and odd pair or on the stack, 16 bytes below the stack arguments of every call; `$v0`, `$v1` return; `$s0` to `$s7` and `$gp` are never changed; `$fp` is the frame pointer; no use of `$gp` relative data. Calls and jumps use `JAL` and `J`, which stay inside one 256 MiB region: a program with code in two regions does not link |
| arithmetic | multiply and divide instructions; 64 bit quotients and checked 64 bit products from `library/core/wide.vtra`. A signed divisor of -1 does not reach the divide instruction |
| memory | accesses that are not volatile may lie at any address (`LWL`, `LWR`, `SWL`, `SWR`, bytes), so packed layouts work; a volatile access is one instruction and faults at a wrong alignment |
| atomics | one, two and four bytes by `LL` and `SC` (the narrow ones on the word around them), ordering by `SYNC`; a development build traps a two byte atomic at an odd address |
| interrupts | `@interrupt` functions save every register a call may change, `LO` and `HI`, and end in `ERET`. They do not enable interrupts again, do not switch shadow register sets or stacks and do not save DSP or floating point registers; the one parameter is the address of the saved registers. Vectors are the program's |
| `$asm` | `$target <- "mips"`; at most four inputs in `$a0` to `$a3`, output from `$v0`; the assembler fills branch delay slots unless the block says `.set noreorder`; the preserved registers, `$sp`, `$k0`, `$k1` and `$zero` cannot be clobbered |
| development run time | as Section 6; `runtime_fault_entry` for the exception vector passes `EPC`. Without a chip description the program supplies `__runtime_stack_limit`, `__runtime_stack_top`, start up code and the linker script |
| images | `-c` and `-S` use `clang` (`mipsel`, no ABI calls, soft float); a link needs `--ld` and the program's script, and has never been made |
| refused by name | the user profile, `--pic`, `-g`, `--stack-probe`, floating point, system calls, volatile and atomic accesses of 64 bits |
| library | the core facade; no `library/kernel`; PIC32MX chip descriptions and a device library: page 29, Sections 4.1 and 13; the toolkit core facade compiles, the rest of the toolkit was not tried |
| unconfirmed | no instruction sequence has been executed; PIC32 errata were not read; agreement with another compiler is not tested |

## 13. LoongArch64 (written 2026-12-05, syntax compiled only)

Sources, read as reference only and not part of the repository: Loongson, LoongArch Reference Manual, Volume 1 (v1.10) and the Procedure Call
Standard for the LoongArch Architecture (version 20251210), from Loongson's own repositories `LoongArch-Documentation` and `la-abi-specs`.

| Subject | LoongArch64 |
| :--- | :--- |
| processors | the LA64 base integer instructions. LA32 (`loongarch32`) is refused; no floating point, LSX, LASX, binary translation or virtualization instructions are written |
| calls | LP64S: `$a0` to `$a7`, further arguments in words of 8 bytes on the stack, stack on 16; result in `$a0`; every 32 bit value, unsigned ones included, sign extended |
| frames | `$fp` is the frame pointer; no static register is changed |
| memory | loads and stores are single instructions at any address. Whether an access that is not aligned works or faults depends on the core, and `mvc` does not test for it |
| atomics | one, two, four and eight bytes by `LL` and `SC` loops (the narrow ones on the word around them) between `DBAR 0`; a development build traps a two byte read and write atomic at an odd address |
| interrupts | `@interrupt` functions save `$ra`, `$a0` to `$a7` and `$t0` to `$t8` on the current stack and end in `ERTN`; the one parameter is the address of those registers. Exception entry registers, vectors and nesting are the program's |
| `$asm` | `$target <- "loongarch64"`; at most six inputs in `$a0` to `$a5`, output from `$a0`; the static registers, `$sp`, `$tp`, `$r21` and `$zero` cannot be clobbered |
| development run time | as Section 6; the report clears `CRMD.IE`; `runtime_fault_entry` for an exception entry of the program passes the low 32 bits of `ERA` as the line |
| images | `-c` and `-S` use `clang` (`lp64s`, soft float, no relaxation); a link needs `--ld` and the program's script, and has never been made |
| refused by name | the user profile, `--pic`, `-g`, `--stack-probe`, floating point, system calls |
| library | the core facade and the toolkit facades compile; `library/kernel` has the spinlock only; one description in the reset state, `loongarch64-reset` (page 29, Section 4.1) |
| unconfirmed | no instruction sequence has been executed; agreement with another compiler is not tested; processor errata were not read |

## 14. Hexagon (written 2026-12-05, syntax compiled only)

Sources, read as reference only and not part of the repository: Qualcomm, Hexagon Application Binary Interface User Guide (80-N2040-23) and
Hexagon V68 Programmer's Reference Manual (80-N2040-46), from `docs.qualcomm.com`.

| Subject | Hexagon |
| :--- | :--- |
| processors | scalar integer instructions as the V68 assembler accepts them (`-mv68`); one instruction in each packet; no floating point, HVX or coprocessor instructions, no hardware loops |
| calls | `R0` to `R5`; a 64 bit value in an even and odd pair, on the stack (aligned to 8) when none is left; result in `R0` or `R1:0`; stack on 8; `R16` to `R27` are never changed |
| frames | `allocframe` and `deallocframe`; `R30` is the frame pointer |
| arithmetic | no divide instruction: every integer division is a function of the core library |
| memory | an access that is not aligned faults, so loads and stores that are not volatile move bytes; a volatile access is one instruction. No volatile or atomic access of 8 bytes |
| atomics | one, two and four bytes by `memw_locked` loops (the narrow ones on the word around them) between `barrier`; a development build traps a two byte read and write atomic at an odd address |
| interrupts | `@interrupt` is refused: events enter through vectors and system registers of the privileged level; a `@naked` function of `$asm` is the program's way |
| `$asm` | `$target <- "hexagon"`; at most six inputs in `R0` to `R5`, output from `R0`; `R16` to `R27`, `R29` to `R31` and `gp` cannot be clobbered |
| development run time | as Section 6, without masking interrupts in the report and without `runtime_fault_entry`; a trap ends in `trap0(#0)`, whose effect is the vector the system installs |
| images | `-c` and `-S` use `clang`; a link needs `--ld` and the program's script, and has never been made |
| refused by name | the user profile, `--pic`, `-g`, `--stack-probe`, `@interrupt`, floating point, system calls |
| library | the core facade and the toolkit facades compile; `library/kernel` has the spinlock only; no chip descriptions or start up code |
| unconfirmed | no instruction sequence has been executed; agreement with another compiler is not tested; which DSP of a product runs foreign code, and processor errata, were not read |

## 15. Byte order (written 2026-12-05, no big endian output run)

| Subject | Behaviour |
| :--- | :--- |
| `@cfg(target_endian = "little")`, `"big"` | the byte order of numbers in the memory of the build target |
| static data | numbers of initial values are laid out in the byte order of the target |
| `library/core/timer` | where the tick counter is two words, they lie in the byte order of the target |
| toolkit, `drivers/virtio_queue` and the completion poll of `drivers/nvm_express_ring` | the rings are little endian and moved as they are: not present in a big endian build |
| toolkit, `hardware/mmio` | registers are moved in the byte order of the processor; a device of the other order is the program's to swap |

## 16. PowerPC, 32 bit (written 2026-12-05, syntax compiled only)

Sources, read as reference only and not part of the repository, all from `nxp.com`: PowerPC e500 Application Binary Interface User's Guide
(E500ABIUG, revision 1.0), PowerPC Embedded Application Binary Interface (PPCEABI, version 1.0) and the AltiVec Technology Programming Interface
Manual (section 3.4). The base System V PowerPC Processor Supplement, which those documents amend or follow, was not found on a site of its
owners or makers and was **not read**: it is wanted from the owner. The integer calling sequence here is the one the e500 guide states in full and
names compatible with the embedded ABI; the places of the arguments of one C probe were also compared with what `clang` makes of it.

| Subject | PowerPC |
| :--- | :--- |
| processors | 32 bit, big endian, the integer instructions every such core has (`-mcpu=ppc`); no floating point, SPE, AltiVec, VLE or cache instructions. 64 bit and little endian PowerPC are refused (`powerpc64`, `powerpc64le`, `powerpcle`) |
| calls | `r3` to `r10`; a 64 bit value in the pairs `r3:r4`, `r5:r6`, `r7:r8` or `r9:r10`, high word first, else on the stack aligned to 8 from 8(`r1`), after which no later argument takes a register; results in `r3` or `r3:r4`; `r14` to `r31` kept by the called function; `r2` and `r13` are never used |
| frames | one `stwu` for the whole frame with its back chain, the largest block of stack arguments included; stack on 16 (the e500 guide; the embedded ABI asks 8); `r31` is the frame pointer; nothing is kept below the stack pointer |
| arithmetic | multiply and divide instructions; 64 bit quotients and checked 64 bit products from `library/core/wide.vtra`. A signed divisor of -1 does not reach the divide instruction |
| memory | accesses that are not volatile move byte by byte, most significant first, so packed layouts work on every core; a volatile access is one instruction (64 bit volatile accesses are refused) |
| atomics | one, two and four bytes by `lwarx` and `stwcx.` (the narrow ones on the word around them), ordering by `sync`; a development build traps a two byte read and write atomic at an odd address |
| interrupts | `@interrupt` functions save `r0`, `r3` to `r12`, `LR`, `CTR`, `XER` and `CR` on the current stack and end in `rfi`: for external and other non critical interrupts. `SRR0` and `SRR1` are not saved, so they do not nest; critical, debug and machine check interrupts return by other instructions and are the program's (`@naked`). Vectors are the program's |
| `$asm` | `$target <- "powerpc"`, registers written `%r3`; at most six inputs in `r3` to `r8`, output from `r3`; `r1`, `r2`, `r13` to `r31`, `cr2` to `cr4` and `cr` cannot be clobbered |
| development run time | as Section 6; the report clears `MSR[EE]`; `runtime_fault_entry` for a vector of the program passes `SRR0` |
| images | `-c` and `-S` use `clang`; a link needs `--ld` and the program's script, and has never been made |
| refused by name | the user profile, `--pic`, `-g`, `--stack-probe`, floating point, system calls, volatile and atomic accesses of 64 bits |
| library | the core facade and the toolkit facades compile (little endian device rings are not present, Section 15); `library/kernel` has the spinlock only; chip description `mpc860` and a device library: page 29, Sections 4.1 and 13 |
| unconfirmed | no instruction sequence has been executed; big endian output has never run; agreement with another compiler is not tested; processor errata were not read |

## 17. SPARC Version 8, 32 bit (written 2026-12-05, syntax compiled only)

Sources, read as reference only and not part of the repository, both from `sparc.org` (SPARC International): The SPARC Architecture Manual,
Version 8, and the System V Application Binary Interface, SPARC Processor Supplement, third edition. The supplement defines no 64 bit integer
type: mvc passes one as the supplement passes a double precision value in the integer registers, two argument words with the high one first and
no alignment of the pair, which is also what `clang` does with one C probe.

| Subject | SPARC |
| :--- | :--- |
| processors | 32 bit, big endian, Version 8 with its multiply and divide instructions (`-mcpu=v8`); no floating point or coprocessor instructions. Version 7, Version 9 and little endian data are refused (`sparcv7`, `sparcv9`, `sparc64`, `sparcel`) |
| calls | register windows: every function opens one with `save` and leaves with `ret` and `restore`; six argument words in `%o0` to `%o5` (the callee's `%i0` to `%i5`), the rest on the stack from 92(`%sp`); results in `%i0` or `%i0:%i1`; `%g2` to `%g7`, which the convention reserves, are never used |
| window traps | the program's trap table handles window overflow and underflow: mvc emits no trap table and no handlers |
| frames | one `save` for the whole frame: window save area, structure result word, six argument words, further stack arguments, locals; stack on 8; `%fp` is the frame pointer |
| arithmetic | `umul`, `smul`, `udiv`, `sdiv` and the `%y` register; 64 bit quotients and checked 64 bit products from `library/core/wide.vtra`. A signed divisor of -1 does not reach the divide instruction |
| memory | accesses that are not volatile move byte by byte, most significant first, so packed layouts never take an alignment trap; a volatile access is one instruction (64 bit volatile accesses are refused) |
| atomics | loads and stores of one, two and four bytes; ordering by `stbar` and, as the full barrier, `stbar` with an `ldstub` into the frame. Version 8 has no compare and swap: `atomic_fetch_add` and `atomic_compare_exchange` are refused |
| interrupts | `@interrupt` is refused: a trap enters a register window that may be the invalid one. Entries are the program's trap table in assembly |
| `$asm` | `$target <- "sparc"`; at most six inputs in `%o0` to `%o5`, output from `%o0`; `%g2` to `%g7`, `%o6`, `%fp` and `%i0` to `%i7` cannot be clobbered; the delay slots are the program's |
| development run time | as Section 6; the report raises `PSR[PIL]` to 15, which does not mask level 15. There is no `runtime_fault_entry`. Everything in it needs the supervisor state |
| images | `-c` and `-S` use `clang`; a link needs `--ld` and the program's script, and has never been made |
| refused by name | the user profile, `--pic`, `@interrupt`, `-g`, `--stack-probe`, floating point, system calls, volatile and atomic accesses of 64 bits, the two read and write atomics |
| library | the core facade and the toolkit facades compile; the `library/kernel` facade does not, its locks needing compare and swap; chip description `gr712rc` and a device library: page 29, Sections 4.1 and 13 |
| unconfirmed | no instruction sequence has been executed; window handling with a real trap table is untried; agreement with another compiler is not tested; processor errata (those of LEON parts among them) were not read |

## 18. ARMv6-M: atomic read and write by masking interrupts (decided and written 2026-12-05, assembled only)

ARMv6-M has no exclusive access, so `atomic_fetch_add` and `atomic_compare_exchange` are refused there. **Only when the program asks** with
`--armv6m-masked-atomics` (never a default, implied by no other word) are they built, for accesses of one, two and four bytes:

```text
mrs r3, primask      ; the mask found
cpsid i
mrs r5, primask      ; traps unless the mask is seen to be set
...                  ; load, add or compare, store
msr primask, r3
```

with the data memory barriers the exclusive form has.

| Limit | Meaning |
| :--- | :--- |
| one processor | a second core is not stopped: **not atomic across two cores** (the RP2040 has two), nor against a bus master that writes the location |
| exceptions not masked | PRIMASK holds back exceptions of configurable priority only (RP2040 data sheet, Section 2.4, `PRIMASK`): not NMI and not HardFault. Their handlers must not touch such a location |
| privileged code only | Arm's core headers (`cmsis_gcc.h`, `__disable_irq`) say the instruction is executed in privileged modes only. Unprivileged code would otherwise go on unmasked without a word, so the sequence reads PRIMASK back and traps, in development and production builds |
| time | interrupts are held for the few instructions of the sequence; nothing bounds how often |

Refused when it can be seen (`masked_atomics`): any target but `armv6m`; a profile without atomics (`--profile=kernel` is needed); an `$asm` block of
the program that writes `CONTROL` (it can leave privileged execution; the value written is not examined); the libraries `core/pico_second`,
`core/cores` and `core/crosslocks`, which are for several cores. Not seen: a second core started by other code, an operating system that runs the
program unprivileged, assembly of other objects, use from NMI or HardFault, and `core/rcu`, `core/many`, `core/queuelocks` or `kernel/spinlock` when
the program uses them across cores. The build prints `note[masked_atomics]` with these limits. Nothing was executed.
