# `mvc` targets: what exists, what each check does there, what is missing

Owner order of 2026-12-05: `mvc`, with its development checks, testing framework, dead code detection and `nano-debug`, for x86-64, ARM64, RISC-V,
microcontrollers and further targets. Companion of [27-mvc-development-checks.md](27-mvc-development-checks.md).

Labels, used strictly: **run** (built and executed in a test), **bytes** (built and checked only as assembly, objects or encodings; nothing executed),
**none** (not built). No emulator, cross debugger or board exists on the development host, and none is installed or flashed.

## 1. Targets

| Target | Code generation | Evidence | User library |
| :--- | :--- | :--- | :--- |
| x86-64 | built | **run** on this host | yes |
| AArch64 | built (`back/arm64/`) | **bytes**: assembles with `clang`; the job `cross` of `testing.yml` would run 15 programs and 3 comparisons under a user mode emulator, and has never run | none |
| RISC-V RV64IMAC, RV64GC | built (`back/riscv64/`) | **bytes**, the same job, never run | none |
| ARM Cortex-M: ARMv6-M, ARMv7-M, ARMv7E-M, ARMv8-M Baseline and Mainline (Thumb, Thumb-2) | none | | none |
| RISC-V RV32 (I, M, A, C subsets) | none | | none |
| AVR, Xtensa, others | none | | none |

## 2. Checks per target, today

| Check | x86-64 | AArch64, RV64 | 32 bit targets |
| :--- | :--- | :--- | :--- |
| development default, refusal of disabling switches | **run** | the command line is the same program; no test of its own for these targets | none |
| syntax and type errors | **run** | front end shared; target refusals have cases for both | none |
| logic and dead code warnings | **run** | produced by the shared front and middle end; no test of its own for these targets | none |
| bounds, overflow, shift, divide, conversion traps | **run**, with line and advice | **bytes**: with line and advice in development user programs, the reason only elsewhere | none |
| null and wild access report, stack budget, time budget | **run** (user programs) | **bytes** (user programs): the same runtime, with the Linux system call numbers, signal layout and register places of the target; never executed | none |
| memory budget, leaks | **run** (user programs with the user library) | none: there is no user library; `--budget-memory` is refused (`no_budget`) | none |
| `--exercised` | **run** | **bytes** | none |
| testing framework | **run** | builds for the target and starts through a program the user names; that logic is **run** with a stand in on x86-64, never with a program of these targets | none |
| `nano-debug` findings (source patterns) | **run** | produced by the shared front end (`--static`); no test of its own for these targets | none |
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
| AVR, Xtensa | AVR has no fault exceptions: guards and entry checks only. Xtensa: its exception causes | the hook | to be settled from the manuals when built |

Development stays the default and these checks stay mandatory there; only `--build=production` removes them. What a small target cannot hold must be
named by the build, never silently dropped. Every statement of this section about processor behaviour is to be checked against the architecture manuals
when the part is built; none is implemented.

## 4. 32 bit targets and the dtype rules

Pointers, `usize` and `isize` become 32 bits wide; sized names keep their size. 64 bit integers need register pairs and, for division (and for any
division on ARMv6-M, or RISC-V without M), helper routines that are part of the compiler's library. 64 bit atomics do not exist on most of these
cores and are to be refused by name. Layout, calling conventions (AAPCS32, RISC-V `ilp32`) and literal range checks all depend on the pointer width,
which the shared middle end today takes to be 64 bits: that assumption is the first work item, ahead of any back end.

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

Step 2: built. `mvc_testing --target=NAME --run-with=PROGRAM` is run in `mvc/run/testing_framework.vtra` with a stand in written in `mvc`; no emulator
or board has been used. The processor budget then counts what the emulator spends as the system sees it.

Steps 3 to 5: not built. No 32 bit, AVR or Xtensa target name is accepted. Step 3 is more than a type size: `usize` and `isize` are today aliases of
the 64 bit integers, the middle end computes addresses and lengths as 64 bit values in 8 byte frame slots, and the back ends assume it.
