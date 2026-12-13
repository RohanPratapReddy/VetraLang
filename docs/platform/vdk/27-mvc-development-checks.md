# `mvc` development checks, testing framework and `nano-debug`

> **Changed.** `mvc` writes the VBF container only. The options and verbs for assembly, objects, linking and running (`-S`, `-c`, `--link`, `run`, `--as`, `--ld`, `--clang`, `--pic`, `--format`, `--entry`, `-T`, `--gc-sections`, `--code-model`, `--startup-out`, `--script-out`, object arguments) are refused with `error[moved_to_pbc]`; `vtra_lower` (pbc) makes assembly, objects, images and programs from the container. See `docs/cli/compl-pbc-split.md`. What this page says about those commands describes the behaviour before the change.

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
| use of a null or near null address (below 4096) | detected | run, user programs on x86-64 | firmware development builds trap plain accesses below `--null-below` (32), volatile ones excepted (written, untested; page 29); kernel code is not checked |
| other invalid memory access | detected when the hardware faults | run, user programs on x86-64 | a wild pointer into mapped memory corrupts silently; use after release is not found |
| stack overflow, runaway recursion | detected by a stack byte budget, held by the system's stack limit | run, user programs on x86-64 | the budget watches the first thread; another thread that overflows dies by the plain signal |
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
| stack budget | 7 MiB by default, `--budget-stack=BYTES` (64 KiB to 1 GiB): set as the soft stack limit of the process (inherited by programs it starts), never above the hard limit |
| time budget | 60 seconds of processor time by default, `--budget-seconds=N` (1 to 86400); an interval timer, which a forked child does not inherit; a program that uses the same timer replaces it |
| memory budget | 1 GiB of live heap by default, `--budget-memory=BYTES` (64 KiB to 1 TiB): an allocation past it is reported with its line and answers null, like any failed allocation |
| leak report | at return from `main`: blocks and bytes not released, by allocation line (up to 63 lines kept apart); the exit status is unchanged |

With `--gc-sections` no line table is kept (it would hold every function in the image): trap reports keep their line, fault reports have none.
The runtime is plain mvc source in the compiler's library (`library/development/`), added by the compiler; its names start with `mvc_development`.

AArch64 and RISC-V 64 development user programs carry the same runtime for the trap and fault reports, the stack and time budgets and `--exercised`;
it has been built and assembled only, never linked or executed. Memory budget and leak report need the user library and exist on x86-64 alone. A budget
for a build without the runtime is refused (`no_budget`). Details: [28-mvc-target-matrix.md](28-mvc-target-matrix.md).

## 4. Testing framework (separate from the compiler)

A program of its own (`vetra/vdk/tools/mvc_testing/main.vtra`) that builds each test file with `mvc` in the development build, runs it in a process
group of its own under limits (wall time, processor time, address space, written bytes) and compares the outcome with comment lines at the start of the file.

```
mvc build vetra/vdk/tools/mvc_testing/main.vtra -o mvc_testing
mvc_testing [options] <mvc> <test file or folder> ...
```

| Option | Meaning |
| :--- | :--- |
| `--target=NAME` | build the tests for this target; refused without `--run-with` unless it is `x86_64` |
| `--run-with=PROGRAM` | start every built test as `PROGRAM [words] test [arguments]` (an emulator or loader the user names, by path). The address space limit is then left out, which an emulator needs |
| `--run-word=WORD`, `--build-word=WORD` | a further word for that program, or for every build (repeatable) |

| Line | Meaning |
| :--- | :--- |
| `# status: N` | exit status wanted (0, or 101 with a fault) |
| `# fault: TEXT` | a trap, fault or budget report holding the text is expected |
| `# diagnostic: TEXT`, `# warning: TEXT` | the build must fail, or warn, with the text |
| `# stdout: TEXT`, `# stderr: TEXT` | output wanted |
| `# seconds: N`, `# processor: N`, `# memory: BYTES` | wall time (20), processor budget (10), live heap budget |
| `# leaks: allowed` | unreleased blocks do not fail the test (they do otherwise) |
| `# flags:`, `# arguments:` | further words for the build and for the program |

Tests are user profile programs; kernel, firmware and driver logic is tested by calling it from one over imitated hardware. A test may start programs
of its own; what it leaves in its process group is ended with it, and a program that leaves the group is not contained. The limits are not a sandbox:
run only code you would run anyway.

### Dead code

Owner addition of 2026-12-05. Two kinds of statement, never mixed; every report line says which it is. Nothing is ever deleted or rewritten by a tool.
On by default in development (compile warnings; the framework repeats them and adds what the runs saw); off only in production.
Only the files of the program are reported, not the library.

| Finding | Said as | What it rests on | Not claimed |
| :--- | :--- | :--- | :--- |
| the statement after `$ret`, `$break`, `$continue`, `$sys_exit`, a loop without exit, or a branching every way of which leaves | proven (`unreachable_code`) | the form of the block; the first such statement of a block is named | code made unreachable by values at run time |
| an `$if` or `$while` condition that is constant in this build | proven (`constant_condition`) | compile time evaluation of constant expressions only | conditions that are always true for reasons of data; another build may differ. `$while (true)` is the loop idiom and is not named |
| a loop with no `$break`, `$ret` or `$sys_exit` inside | proven (`endless_loop`: control leaves only if a call, signal or fault ends the program) | the form of the loop | whether other loops end |
| a function that calls itself before any branch, return or other call | proven (`endless_recursion`) | the straight line start of the function | other recursion, and recursion through several functions |
| a local variable never read | proven (`unused_variable`) | no mention in the function other than plain assignment to it; any other mention, also in strings and assembly, counts as a read | a single store overwritten before it is read; elements and members |
| a function nothing names (also when only such functions name it), a variable named nowhere | proven (`unused_declaration`) | only in a program linked from this unit alone, without `-T` and other objects; never said of the entry, `$pub`, exported or attributed items (weak, interrupt, ABI, section) | in objects and images it is said as `unused_in_unit` (not proven dead). Functions that name each other, and variables only written, are not found |
| a type or struct member named nowhere else; an import none of whose names the file writes | unused by name, not proven dead (`unused_by_name`, `unused_import`) | the source text; members starting with `_` are left out | memory is also reached through layout: byte copies, raw pointers, hardware and imitated registers, other languages. A member shared in name with a used one is not found |
| a function no test ran | not exercised (observed, not proven dead) | a byte set on entry, in programs built with `--exercised`, gathered by the testing framework | branches inside a function; runs that end before the return of `main` give no record, and the framework counts them |

Stores through pointers, volatile and imitated register accesses are never reported as dead. A build writes its first 100 warnings and the number
of the rest.

## 5. `nano-debug`

```
mvc nano-debug [--static] [options] file.vtra [-- arguments ...]
```

A verb of the compiler, in the development build only (`--build=production` is refused: `nano_production`). It writes the findings of Section 5.1 for
the files of the program (never the compiler's library) in every profile and target, then, for a user program for x86-64 with `main`, builds it with
hooks, runs it in a scratch folder under the budgets of Section 3 and writes the report of Section 5.2. The exit status is the program's; 0 when
nothing is run (`--static`, other profiles and targets, with a line saying so). Findings do not change the status. Kernel, firmware and driver logic
is watched by calling it from a user program over imitated hardware.

### 5.1 Findings

Each line says `pattern` (a form of the source that is known to go wrong) or `heuristic` (it only looks suspicious), where, and what to change. Both can
be wrong. The rules are syntactic and per function unless said; none being found says nothing about the program.

| Name | Kind | Found when | Missed, or wrongly reported |
| :--- | :--- | :--- | :--- |
| `nano_unbounded_wait` | pattern, denial of service | a loop whose exit depends on a volatile, atomic or port read and that steps no variable named in its exit conditions | other sources of waiting (system calls, flags in plain memory); a stepped variable that limits nothing passes |
| `nano_outside_bound` | pattern, denial of service | `$while (x < read(...))` or `<=` with a volatile, port or `load_*` read as the limit | a limit read into a variable first |
| `nano_recursion` | pattern, denial of service | a direct call that reaches the calling function again, through any number of functions of the program | calls through function pointers; recursion bounded by design is reported too |
| `nano_large_frame` | pattern, denial of service | locals and temporaries of one function above 2048 bytes (firmware, kernel) or 65536 (user) | the sum over a call chain |
| `nano_interrupt_loop`, `nano_interrupt_wait` | pattern, denial of service | an `@interrupt` function reaching a loop that is not `$while` below a constant, or an unbounded wait | calls through pointers; handlers installed by other means |
| `nano_unchecked_result` | pattern, vulnerability | the result of a call whose name holds `allocate`, or of `$sys_mmap`, used and never named in a condition or comparison | allocators with other names; any test of the name counts |
| `nano_unchecked_value` | pattern, vulnerability | a local from a volatile, port or `load_*` read that indexes, bounds a slice, forms an address of a read or write, or is handed to a call named `copy`, `fill` or `allocate`, and is never tested | values passed through other variables, structures or parameters; a wrong test counts as a test |
| `nano_unchecked_offset` | pattern, vulnerability | `store_*` or `write_volatile` at `base + parameter` with the parameter never tested | other forms of the address; checks made by the caller are not seen |
| `nano_double_read` | pattern, vulnerability | a value read from outside, tested, and read again later in the source from the same expression | a read through another expression; a deliberate second read of a status register is reported |
| `nano_hidden_trigger` | heuristic | a branch whose condition uses a clock or time call, equality with an unusual constant (65536 or more, not a mask), or equality with a count the function steps, and that reaches a call that removes, wipes, erases, reboots, halts, signals, executes or renames (by name or system call number), also through functions of the program | any other disguise: arithmetic on the value, tables, indirect calls, destruction by plain writes. Honest code with such names is reported |

### 5.2 Report of a run

Written on the error output when the program returns from `main`, ends itself, traps, faults or runs out of a budget; once, by the first process
(a forked child writes none).

| Part | Content and limits |
| :--- | :--- |
| run | time stamp counter ticks and nanoseconds from the start to the report |
| functions | for the functions of the program (not of the library, whose time counts to the caller): calls, ticks of their own, ticks with what they called, longest single call; the 40 with most time of their own. Includes the cost of the hooks. Time is measured on the first thread only; calls of other threads are counted |
| still running | the innermost frames when the end came inside functions |
| system calls | by place, library places included: times, failures, last number, last result. Calls made in assembly (thread start, the signal return) are not seen |
| shared data | atomic and volatile operations by place and how often |
| heap | allocations, releases and most live bytes of the user library allocator |
| events | the last 48: enter, leave, system call, result, shared data operation. With several threads the order is approximate |

It does not detect data races or deadlocks, does not follow memory accesses other than atomic and volatile ones, and measures nothing about any target.
Volatile access stays refused in the user profile, so register code runs hosted only through an imitated register interface.

## 6. Struct and function forms

`$struct` and `$fn` create; `@struct: "Name"` and `@fn:` modify (`docs/conventions/struct,classes-and-functions.md` Sections 2 and 3). A change
stands between the declarations of a module; changes are applied in the order modules are read, after all are read and before types are laid out, and
hold for the whole program, also for what stands before them. Member types and parameter lists use the usual `mvc` syntax (`i32 x;`, `Arr[u8:100] x;`).

| Form | `mvc` |
| :--- | :--- |
| `$struct: $name <- "S" {...}`, `$fn: $name <- "f"(...)` | build, as `$struct: S {...}` and `$fn: f(...)` do |
| `@struct: "S".add{ type member; }` | new members at the end |
| `@struct: "S".chg{ m.$dtype:set(type); m.$qty <- n; }` | a member's type; the count of an array member |
| `@struct: "S".rm{ m; }` | members removed |
| `@struct: "S" { $vars: (type:member, ...); }` | all members replaced |
| `@fn: $name <- "f" { @args: (...) @body: {...} }` | new body, and parameters if `@args` is written; the result type stays |
| `$fslf` | the value of the function as it was, called with the new parameters that carry the names of its own (all of them have to remain) |
| `$overload <- "x.y.z"`, `$override:$name <- "x.y.z"` | the base stays; the version `"S.x.y.z"` or `"f.x.y.z"` takes the change, made from the base the first time |
| `"S.x.y.z"` as a type; `"f.x.y.z"(...)`, `$fn: "f.x.y.z"(...)` | use of a version |

`$fslf` is written once, in the first statement of the new body, so the old function runs once. A version of a struct that points to its own kind keeps
pointing to the base. Refused by name, never ignored: namespaces, classes, resource structs, generic forms, changes inside a function body, changes of
a `$extern` function or of the compiler's library (a version of a library item is allowed, of the development runtime not), other member aspects,
parts or other arguments of `$fslf` (`bad_change`, `unsupported_construct`, `bad_name`, `bad_version`). Removing all members is refused. Instantiation
forms of Section 2.3 of the conventions are not part of this work.

## State

Targets other than x86-64: [28-mvc-target-matrix.md](28-mvc-target-matrix.md).
Verified 2026-12-05 at `b0ef42e7f` on x86-64: the test step of `testing.yml` restricted to the `mvc` and boot tests, 461 passed, 0 failed, 27 helper
files, 10 not run; the bootstrap from the assembly seed and from the published `compl` reaches the same bytes.

| Item | State |
| :--- | :--- |
| development and production builds, refusal of disabling switches | built (`mvc/refuse/cases.txt`) |
| trap and fault reports with lines (x86-64 user programs) | built (`mvc/run/development_*.vtra`) |
| null and wild access reports, stack and time budget | built |
| memory budget and leak report | built |
| compile time warnings for endless forms | built (`mvc/run/development_findings.vtra`) |
| testing framework | built (`mvc/run/testing_framework.vtra`) |
| dead code detection | built as the table of Section 4 states |
| `nano-debug`: findings (any profile) and the report of a hosted x86-64 run | built as Section 5 states (`mvc/run/nano_debug.vtra`) |
| struct and function forms | built as Section 6 states (`mvc/run/struct_function_forms.vtra`, `mvc/refuse/cases.txt` names `change_*`, `fself_*`) |
| development checks on RV32 and Cortex-M firmware and kernels (trap reports, stack limit, fault entry) | built, checked as bytes only; Section 6 of page 28 |
| firmware null pointer test; exercised record and time and memory budgets of firmware and kernel programs | written, untested; Section 5 of [page 29](29-mvc-chips.md) |
| `$async` functions and tasks beside synchronous code; the development checks stay on in them and do **not** catch asynchronous misuse | written, untested; faults not caught: Section 1 of [page 30](30-mvc-async.md) |
