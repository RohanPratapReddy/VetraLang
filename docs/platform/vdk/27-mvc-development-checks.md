# `mvc` development checks, testing framework and `nano-debug`

Owner order of 2026-12-04 and 2026-12-05 (`docs/audit/build-queue.md`, section "`mvc` development checks, `nano-debug` and testing framework").
Defensive only. Kernel, firmware and driver code is checked in hosted programs over imitated hardware; nothing here boots or runs privileged code.

State words: **built** (has a test), **planned**. The state table is at the end; read it before relying on a check.

## 1. Two builds

| Build | Switch | Rule |
| :--- | :--- | :--- |
| development | the default, `--build=development` | every check on. A switch that removes a check (`--checks=off`, `--bypass=permit`, `--seed-dialect`) is refused: `check_disabled_in_development`. Budgets can be changed, never removed |
| production | only by `--build=production` | the switches above are accepted; the run time instrumentation of Section 3 is left out; the build prints one line naming what is off |

The build is a different axis from the profile (`--profile=firmware|kernel|user`), which says what kind of program is made.

## 2. What can be proven, detected, or not detected

**Proven** means: no program the compiler accepts has the fault, within the stated rule. **Detected** means: found when it happens in a run, or when it
has a form the compiler recognises; an absence of reports proves nothing. 

| Fault | Class | Where and how | Limits |
| :--- | :--- | :--- | :--- |
| syntax and type errors, unknown names, constant index out of range | proven | compile, every profile | |
| borrow rules on references | proven within the borrow check | compile | raw pointers and `$unsafe` are outside it |
| index and slice bounds | detected | run, every profile | arrays and slices only; arithmetic on raw pointers is not bounded |
| overflow, bad shift, division by zero, bad float conversion | detected | run, every profile | removed by bypass tags and `--checks=off` (production only) |
| use of a null or near null address (below 4096) | detected | run, user programs on x86-64 | firmware and kernel code may own address 0: not checked there |
| other invalid memory access | detected when the hardware faults | run, user programs on x86-64 | a wild pointer into mapped memory corrupts silently; use after release is not found |
| stack overflow, runaway recursion | detected by a stack byte budget at function entry; the guard page otherwise | run, user programs on x86-64 | the budget watches the first thread; another thread that overflows dies by the plain signal; hand written assembly is not watched |
| endless loop, excessive processor time | detected by a processor time budget; some endless forms warned at compile time | run and compile | whether a loop ends cannot be decided; a program that sleeps or waits uses no processor time: wall time limits belong to the test framework |
| excessive heap use | detected for the user library allocator | run | memory mapped by the program itself is not counted |
| leaks | detected at exit for the user library allocator | run | blocks still reachable at exit count too; a direct exit call skips the report; other resources are not tracked |
| data races, deadlocks, wrong results | not detected by these checks | | `nano-debug` shows interactions; it does not prove their absence |
| logic bombs and hidden triggers | not decidable; suspicious forms only (heuristics) | `nano-debug` | both false alarms and misses are certain to exist |
| vulnerability and denial of service patterns | named patterns only | `nano-debug` | a clean report is not a security statement |
| timing | measured on this host | `nano-debug` | says nothing about target hardware |
| hardware behaviour of kernel, firmware and driver code | not checked | imitated registers and calls only | an imitation is as true as its author made it |

## 3. Development run time (user programs, x86-64)

Placed in the program by the compiler; no library call and no allocation; not in objects of firmware or kernel profiles, not in programs that define their
own `_start`.

| Part | Behaviour |
| :--- | :--- |
| trap report | the reason, the source line, the lines that called, and what to change; exit status 101 |
| fault report | handlers on their own signal stack for bad access, bad instruction and arithmetic signals: reason, line, callers, advice; exit status 101. A program that installs its own handler replaces it |
| stack budget | 7 MiB by default, `--budget-stack=BYTES` (64 KiB to 1 GiB; the limit of the system still applies) |
| time budget | 60 seconds of processor time by default, `--budget-seconds=N` (1 to 86400); an interval timer, which a forked child does not inherit; a program that uses the same timer replaces it |
| memory budget | 1 GiB of live heap by default, `--budget-memory=BYTES` (64 KiB to 1 TiB): an allocation past it is reported with its line and answers null, like any failed allocation |
| leak report | at return from `main`: blocks and bytes not released, by allocation line (up to 63 lines kept apart); the exit status is unchanged |

ARM64 and RISC-V 64 development builds keep the checks of the generated code and the printed reason; the parts of the table above are not built for them.

## 4. Testing framework (separate from the compiler)

A program of its own that builds each test with `mvc`, runs it under limits of its own (processor time, wall time, address space) and compares the outcome
with what the test file declares: exit status, expected diagnostic, expected fault, output text, time and memory limits.

### Dead code

Owner addition of 2026-12-05. Two kinds of statement, never mixed; every report line says which it is. Nothing is ever deleted or rewritten by a tool.
On by default in development (compile warnings; the framework repeats them and adds what the runs saw); off only in production.
Only the files of the program are reported, not the library.

| Finding | Said as | What it rests on | Not claimed |
| :--- | :--- | :--- | :--- |
| statements after `$ret`, `$break`, `$continue` or an endless loop without exit | proven | the form of the block | code made unreachable by values at run time |
| a condition that is a constant in this build, and the branch it removes | proven | compile time evaluation of constant expressions only | conditions that are always true for reasons of data; another build may differ |
| a local variable never read (its stores are never read) | proven | no read, address never taken, not volatile | a single store overwritten before it is read |
| a function or variable nothing reaches from the entry | proven | only in a program linked from this unit alone, without `-T`; roots: entry, exported and `pub` items, interrupt and ABI marked functions, every name used as a value, names occurring in assembly text, initialisers of reached variables | in objects (`-c`), linker script images or programs with other objects it is said as **unused in this unit**: another object may use it |
| a struct, member or import never named | unused by name (not proven dead) | the source text | memory is also reached through layout: byte copies, raw pointers, hardware and imitated registers, other languages. A member of such a struct is not dead because it is not named |
| code no test executed | not exercised (observed, not proven dead) | counters in a coverage build, over the tests that ran | anything about untested inputs |

Volatile and imitated register accesses are never reported as dead stores.

## 5. `nano-debug`

A tool beside the compiler for firmware, kernel and driver code run hosted: timing by function, allocation record, trace of calls, system operations and
shared data operations, findings for named vulnerability and denial of service patterns, and heuristic findings for hidden trigger paths (behaviour that
depends on a date, a count or a magic value and leads to destructive calls). Findings name file and line and say how sure they are.

## 6. Struct and function forms

`$struct` and `$fn` create; `@struct: "Name".add|chg|rm` and `@fn:` modify (`docs/conventions/struct,classes-and-functions.md` Sections 2 and 3),
applied at compile time before types are laid out.

## State

| Item | State |
| :--- | :--- |
| development and production builds, refusal of disabling switches | built (`mvc/refuse/cases.txt`) |
| trap and fault reports with lines | planned |
| null check, stack and time budget | planned |
| memory budget and leak report | planned |
| compile time warnings for endless forms | planned |
| testing framework | planned |
| dead code detection | planned |
| `nano-debug` | planned |
| struct and function forms | planned |
