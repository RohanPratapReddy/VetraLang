# VDK: COMPILING SYNC REGIONS

- **NOTE**: Status **DESIGN** (add-only; nothing is implemented). Language rules: [`../../conventions/sync-regions.md`](../../conventions/sync-regions.md). Lowering to bytecode: [`../vbf/36-sync-region-lowering.md`](../vbf/36-sync-region-lowering.md). Sibling design: [`22-bare-metal-bypass-compilation.md`](22-bare-metal-bypass-compilation.md).
- **NOTE (implementation, add-only, 2026-12-03)**: partly implemented in `vetra/vdk/tools/vetrac/compl/common/_sync.vtra` for hosted x86-64 at wait scope `task`: recognition shared with the bypass family, block and line forms (line form and functions declared inside a region are entered at their first statement), pairing, selectors with the nesting rules, gate and ceiling flags, manifest, report lines and the audit record. Generated: completion of `$async` calls at their statement (S-1), `$spawn:$join` with both `$errors` policies on every exit edge, `$spawn:$inline`, `$spawn:$detach`, `$select:$ordered`, `$order:$seqcst` and `$order:$fenced`. Kernel selectors are accepted: a program built by this compiler has no kernel that works in the background, so there is nothing further to wait for. Refused with `E1-2449`: held and stopped wait scopes, `$yield:$forbid`, `$poll:$spin`, budgets, `$depth:$dynamic`, `$chan:$handoff`, `$io:$durable`, `$device:$exit`, `$preempt:$defer`, `$cancel:$defer`, a region around `$yld`, a `$defer` or drop object inside a joining region, a spawn inside a spawned body of a joining region, a region no statement list enters, and every container output (section `SYNC` is not written yet). Differences: the report always says `effect=may_park` (no effect inference), the lints are not emitted, and a dependency file is one outside the directory of the main source file.
- **NOTE (present behaviour, hazard)**: the lexer of `vetra/vdk/tools/vetrac/compl` skips every `#` comment. A tagged file compiles today as ordinary asynchronous code with no message. Step 1 of Section 10 closes this.

## Table of Contents

1. [Pipeline](#1-pipeline)
2. [Front End](#2-front-end)
3. [Checker](#3-checker)
4. [Intermediate Representation](#4-intermediate-representation)
5. [Back Ends and Runtime Support](#5-back-ends-and-runtime-support)
6. [Optimization](#6-optimization)
7. [Build Flags, Manifest and Report](#7-build-flags-manifest-and-report)
8. [Formatter and Tooling](#8-formatter-and-tooling)
9. [Fit With the Present Compiler](#9-fit-with-the-present-compiler)
10. [Implementation Order](#10-implementation-order)

---

# 1. Pipeline

```text
 source ──> lexer (one comment classifier for BYPASS and SYNC) ──> parser (region nodes) ──> checker (selectors, effects, contexts)
        ──> gate (flags, ceiling, manifest, origin) ──> VIR (region marks, scopes, explicit waits) ──> verifier ──> optimizer ──> back end
                                                                                        └──> VBF writer (section SYNC) ──> DCVBF
```

The gate and the ceiling are evaluated before any code of a region is generated. A refused build produces no artifact.

# 2. Front End

| Step | Rule |
| :--- | :--- |
| lexer | comments stay trivia; for each `#` comment that starts a line the shared classifier runs (conventions 2.2). A match yields `SYNC_OPEN`, `SYNC_CLOSE` or `SYNC_LINE` with form, masks, wait scope, budget and the byte span of the line; a near miss yields `E1-2440` or `E1-2441` |
| cost | one test of the first non blank byte after `#` |
| statement structure | a tag is not a terminator or continuation: the previous statement must be complete, else `E1-2442` |
| parser | a tag is accepted only where a statement or declaration may start; block form builds a region node over the items of the **same** list; no scope is opened |
| line form | recorded on the module; every later declaration is a sync function |
| pairing | one stack per family and a combined order stack: a close that is not the innermost open region of either family is `E1-2445`; `}` or end of file with an open block region is `E1-2443` |
| selectors | resolved once to effective settings; implied raises (`$yield:$forbid`, `$poll:$spin`) applied here; timeout converted to nanoseconds |
| origin | each file is `root`, `dependency`, `translated`, `generated` or `evaluated`; the gate uses it |
| incremental builds | region tables, flags and ceiling are part of the module cache key; a line tag makes the whole file hash significant |

# 3. Checker

| Check | Rule | Error |
| :--- | :--- | :--- |
| types | **unchanged**: the checker types the program as if tags were comments (rule S-4); tags can only add diagnostics, never change a type or overload | |
| wait effect | per function a least fixed point over the call graph: `none` < `may_park` < `may_hold` < `may_stop`; unknown callees are `may_park`; recursion starts at `none`; exported in the interface with the module | |
| contexts | the table of conventions Section 11, using the effect of every operation inside the region | `E1-2455`, `E1-2456` |
| constructs | `$yield` under forbid, `$yld` under a held scope, rows of Section 14 | `E1-2457`, `E1-2460` |
| bypass overlap | conventions Section 13, after both mask sets are resolved | `E1-2458` |
| budgets | range, `$none` rules, finite budget for `$spin`, `$preempt:$defer`, `$cancel:$defer` | `E1-2462` |
| static deadlock hints | inline spawn whose child sends or receives on a rendezvous channel the parent uses later; process region using a channel or handle created outside it | lint `sync_may_deadlock` |

# 4. Intermediate Representation

| Element | Design |
| :--- | :--- |
| region id | every VIR instruction carries a `sync` id (`0` outside); the module holds a region table (masks, wait, budget, form, level, source span) |
| boundaries | `sync.enter r` and `sync.leave r` pseudo instructions; a `leave` is placed on **every** exit edge, including unwind edges |
| issued operations | after each asynchronous operation a statement issues, an explicit `async.await` of the handle (or `device.wait`, `durable.wait`) is inserted in the same block; the handle value is not consumed (it stays readable) |
| spawns | under `$join` spawns go through a region join scope (the `TaskScope` contract); `leave` carries `scope.join`. Under `$inline` an await follows the spawn |
| channels, select | `chan.send` followed by a receiver acknowledgement wait under `$handoff`; ordered select marks the arm order |
| exit edges | `$ret` value, then join, then device and durability waits, then fence, scope release, mode restore, deferred cancellation, then the existing scope exit sequence (conventions E-3) |
| verifier | enter and leave balance on all paths; no edge enters a region except at its `enter`; on every path from an issued operation to a `leave` there is its completion wait or a join that covers it, except for `$detach` |

# 5. Back Ends and Runtime Support

| Need | Runtime support used (all `$std::runtime` entry points; Ring-0 internals stay unnamed) | Today |
| :--- | :--- | :--- |
| task wait | `handle_await`, routine park and wake | executor of `priority/__pipeline__` (kernels now under `vetra/vdk/tools/vetrac/kernels`); `compl` prelude routines |
| join scope | `TaskScope` | library design |
| held worker | carrier replacement: hand the run queue to a standby carrier (`carrier_park_spare` and the `sysmon` handoff of the routines library) | kernel functions exist; no region entry point |
| process stop | supervision quiesce and drain, then resume | kernel functions exist; no region entry point |
| priority inheritance | `prio_boost`, `prio_restore` | exists in the executor |
| deadlock search | `pipe_deadlock_scan` style wait-for cycle search | exists for waitlist tasks; channel and lock edges to be added |
| watchdog | executor watchdog and heartbeat | exists; per region budget to be added |
| budget and cancellation | `Deadline`, `CancelToken` | library design |
| device wait | queue fence of the device back end | per back end |

| Target | Code generation |
| :--- | :--- |
| x86-64 | fences: acquire and release are compiler barriers, `$seqcst` store is `xchg`, system fence `mfence`; spin uses `pause` |
| AArch64 | `ldar`, `stlr`, `dmb ish`, system `dsb sy`; spin uses `yield`, or `wfe` with a bounded deadline |
| RISC-V 64 | `fence` with the required predecessor and successor sets; spin uses `pause` where present |
| Wasm64 | stack switching for `$task`; `memory.atomic.wait64` for `$worker` on blocking capable threads; refusals of conventions Section 14 |
| PTX | wait on copy events; `fence.acq_rel` or `fence.sc` per `$order`; no implicit `bar.sync` |
| ROCm, Xe, SPIR-V, Metal | the corresponding event wait and scoped memory barrier; no implicit work group barrier |
| native to VBF to native | `--from-vbf` applies section `SYNC` again under the same flags and ceiling |

# 6. Optimization

| Pass | Rule |
| :--- | :--- |
| motion | no operation moves across a completion wait in either direction if it could observe or affect the waited operation; nothing moves across `sync.enter` or `sync.leave` that has effects |
| automatic parallelization, fusion, speculation, lookahead | not introduced **across** statements of a region; inside one statement unchanged; fusion under `$device:$exit` allowed when the chain order is kept |
| synchronous completion | **allowed and recommended**: when a callee provably never suspends, it is called directly and no routine, handle or wait is materialized; the observable result is the same |
| inlining | allowed; region marks and boundaries travel with the code |
| wait elimination | a wait on an already settled handle may be removed |
| dead code | joins, waits and fences are effects and are never removed because a value is unused |
| PGO, tier up, deoptimization | a deoptimization inside a region transfers the region state (scope, budget, mode) or is not placed there |
| determinism | same input, flags and ceiling give the same bytes |

# 7. Build Flags, Manifest and Report

Flags and defaults: conventions Section 15.2. `.vtramk` rules of the **root** package may pass them; a dependency's rules cannot.

Manifest `sync.vcf` (VCF table, one row per file):

| Column | Meaning |
| :--- | :--- |
| `path` | package relative path; a dependency file is written `package@version:path` |
| `sha256` | hash of the file bytes |
| `origin` | `dependency`, `translated`, `generated` (root files need no row) |
| `forms` | `block`, `line` or both |
| `kernel_mask`, `axis_mask` | ceiling of the selectors (hex) |
| `max_wait` | `task`, `worker`, `process` (never above the build ceiling) |
| `reason` | free text, required |
| `expires` | date or empty |

Report line (stable, one per region, printed by every build that meets a tag):

```text
sync src/reload.vtra:7..12 form=block kernels=0x3fffffff axes=0x0000000000000000 wait=task timeout=none effect=may_park target=build gate=honor
```

Diagnostic example:

```text
error E1-2454 ERR_SYNCR_WAIT_CEILING: src/log.vtra:1: sync region (line, lines 1..42) needs wait=worker, ceiling is task
note: enable with --sync-max-wait=worker
```

The audit record `*.sync-report.vcf` holds path, source hash, manifest hash, region rows, effects, gate, ceiling, target and `core_hash`. A debug build also prints one run report line per timeout, deadlock, stall or quarantine.

# 8. Formatter and Tooling

| Tool | Obligation |
| :--- | :--- |
| `vetra fmt` | a tag line is a **statement of its own** (add-only to [`21-vetra-fmt-formatter-specification.md`](21-vetra-fmt-formatter-specification.md) Section 9): never joined, split, reflowed or moved relative to the statements; indented at the depth of its position; text from `#` kept byte for byte (trailing blanks removed as F-2); import sorting never crosses a tag; unpaired or malformed tags refuse the file with no output; the token stream with tags as tokens is unchanged |
| linter | lints of conventions Section 16; no automatic fix adds, removes or moves a tag |
| IDE, refactoring | regions highlighted; moving code across a boundary asks; hovering shows the wait effect |
| debugger | shows region frames, remaining budget, held worker or stopped process; a breakpoint inside a held or process region suspends the budget |
| profiler | accounts waiting time per region |
| documentation generator | marks functions with effect `may_hold` or `may_stop` |
| converters, translators | foreign comments that are candidates of **either** family are rewritten to `# foreign-comment: ` plus the text; emitting a Vetra tag needs an explicit option and gives origin `translated`. A foreign `synchronized` block is **not** turned into a sync tag (it means mutual exclusion; map it to a lock) |
| merge tools, package publish | a conflict containing a tag is never auto resolved; the registrar lists packages with tags |
| REPL, `$eval`, VNDI, runtime compiled strings | tags are never honoured (`E1-2451`) |

# 9. Fit With the Present Compiler

Read from `vetra/vdk/tools/vetrac/compl` (`bytecode/routine.vtra`, `bytecode/select.vtra`, `prelude.vtra`) on 2026-12-03; the files were not changed.

| Present behaviour | Consequence for regions |
| :--- | :--- |
| tasks are cooperative coroutines on **one** thread; a launched task runs at once until it first waits, and a task that never waits yields a settled handle | S-1 at wait scope `task` is `await_value` after the launch without consuming the handle (needs a non consuming wait beside `take`) |
| `$await` in `main` drives the scheduler (`task_wait`, `task_step`) | same path serves regions |
| `$yield`, `$select` (random pick), `$chan`, cancellation flag, timers exist | `$select:$ordered` is a pick rule; `$handoff` is the rendezvous path for bounded channels |
| panic `deadlock: every routine is blocked` | covers the single thread case; the region report needs the park sites |
| no join scope, no worker threads, no carrier replacement, no process quiesce | `$join` needs a per region list; `$worker` and `$process` are refused with `E1-2449` until the runtime exists; `compl` must never accept them and run them as `task` |
| generators are coroutines | the exit and re-entry rule around `$yld` is a rewrite of the yield site |

# 10. Implementation Order

| Step | Content |
| :-: | :--- |
| 1 | shared classifier in the lexer; every sync candidate is rejected with `E1-2449` (`SY-070`) |
| 2 | grammar, pairing, selectors, `report` and `check` gates, report lines, manifest |
| 3 | hosted wait scope `task`, kernel selector `$exec`, lexical completion, join scope, exit edges, differential tests |
| 4 | channels, select, generators, budgets, cancellation, error policy, deadlock report |
| 5 | VBF section 23, feature bit 21, check 21, loader ceiling; DCVBF recovery |
| 6 | effects and context limits; `$worker` with carrier replacement; `$dynamic`; remaining kernel selectors as their engines exist |
| 7 | `$process`, ring0 limits, devices and images, each only after real tests |

A selector whose behaviour is not yet built is rejected with `E1-2449`; it is never accepted and ignored.
