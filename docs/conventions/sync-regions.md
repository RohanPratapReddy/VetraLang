# SYNC REGIONS: THE `# <SYNC::...>` COMMENT (SYNCHRONOUS EXECUTION OF PART OF A SOURCE FILE)

- **NOTE (status)**: **DESIGN** (add-only; nothing described here is implemented). **Warning for today**: the current compiler (`vetra/vdk/tools/vetrac/compl`) discards every `#` comment, so a tagged region compiles **as ordinary asynchronous code, silently**. Until requirement `SY-070` is met a sync tag has no effect. Code whose correctness depends on the order the tag promises must not be run before then.
- **NOTE (implementation, add-only, 2026-12-03)**: partly implemented in `vetra/vdk/tools/vetrac/compl/common/_sync.vtra` for hosted x86-64 at wait scope `task`: recognition shared with the bypass family, block and line forms (line form and functions declared inside a region are entered at their first statement), pairing, selectors with the nesting rules, gate and ceiling flags, manifest, report lines and the audit record. Generated: completion of `$async` calls at their statement (S-1), `$spawn:$join` with both `$errors` policies on every exit edge, `$spawn:$inline`, `$spawn:$detach`, `$select:$ordered`, `$order:$seqcst` and `$order:$fenced`. Kernel selectors are accepted: a program built by this compiler has no kernel that works in the background, so there is nothing further to wait for. Refused with `E1-2449`: held and stopped wait scopes, `$yield:$forbid`, `$poll:$spin`, budgets, `$depth:$dynamic`, `$chan:$handoff`, `$io:$durable`, `$device:$exit`, `$preempt:$defer`, `$cancel:$defer`, a region around `$yld`, a `$defer` or drop object inside a joining region, a spawn inside a spawned body of a joining region, a region no statement list enters, and every container output (section `SYNC` is not written yet). Differences: the report always says `effect=may_park` (no effect inference), the lints are not emitted, and a dependency file is one outside the directory of the main source file.
- **NOTE (what it is not)**: unlike the [bypass tag](bare-metal-bypass.md), a sync region removes **no** memory guardrail, no check, no kernel mediation, no admission control and no privilege rule. It only adds waiting and ordering. It can still hang a program: Sections 8 to 11.
- **NOTE (owner syntax)**: the owner asked for "a sync tag just like the bypass tag to write part of code to work synchronously instead of async". The block and line forms mirror the bypass forms. Everything else (further selectors, gate, limits, diagnostics, words) is a recommended default taken without asking; each is listed in Section 18.
- **NOTE (companions)**: compilation [`../platform/vdk/23-sync-region-compilation.md`](../platform/vdk/23-sync-region-compilation.md) · VBF lowering and the 64-bit assignment table [`../platform/vbf/36-sync-region-lowering.md`](../platform/vbf/36-sync-region-lowering.md) · DCVBF lowering and recovery [`../platform/dcvbf/28-sync-region-recovery.md`](../platform/dcvbf/28-sync-region-recovery.md).
- **NOTE (kernel paths)**: on the owner's instruction the kernel sources were moved from `vetra/vdk/kernels` to `vetra/vdk/tools/vetrac/kernels`; this set names the new location. Paths below it (`priority/__pipeline__`, `vmem`) are unchanged relative to the kernel root.

## Table of Contents

1. [The Two Forms](#1-the-two-forms)
2. [Grammar and Recognition](#2-grammar-and-recognition)
3. [Scope, Nesting and Combination](#3-scope-nesting-and-combination)
4. [What Synchronous Means](#4-what-synchronous-means)
5. [Selectors: All Modes](#5-selectors-all-modes)
6. [Kernel Selectors](#6-kernel-selectors)
7. [Constructs Inside a Region](#7-constructs-inside-a-region)
8. [What Blocks](#8-what-blocks)
9. [Starvation, Deadlock, Priority Inversion and Watchdogs](#9-starvation-deadlock-priority-inversion-and-watchdogs)
10. [Timeouts, Cancellation, Errors and Cleanup](#10-timeouts-cancellation-errors-and-cleanup)
11. [Contexts With Limits: Interrupts, Gates and Ring0](#11-contexts-with-limits-interrupts-gates-and-ring0)
12. [Calls Across the Boundary and Function Colouring](#12-calls-across-the-boundary-and-function-colouring)
13. [Interaction With the Bypass Tag](#13-interaction-with-the-bypass-tag)
14. [Hosting Levels and Targets](#14-hosting-levels-and-targets)
15. [Safety Defaults and the Gate](#15-safety-defaults-and-the-gate)
16. [Diagnostics](#16-diagnostics)
17. [Worked Examples](#17-worked-examples)
18. [Defaults Taken and Open Questions](#18-defaults-taken-and-open-questions)
19. [Verification, Testing and Requirement Ledger](#19-verification-testing-and-requirement-ledger)
20. [Reconciliation and Cross-Links](#20-reconciliation-and-cross-links)

---

## 1. The Two Forms

Block form:

```vetra
# <SYNC::$kernels:$all>
...
# code here works synchronously: each asynchronous operation is complete before the next statement
...
# </SYNC::$kernels:$all>
```

Line form; it covers all succeeding code to the end of the source file:

```vetra
# <[SYNC]::$kernels:$all>
```

A sync tag is a **semantically active comment**. The bypass tag was the first; there are now exactly two families, `BYPASS` and `SYNC`. Both are exceptions to [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 9.1. The tag introduces no keyword and no operator: the existing operator word `$sync` (`<->`), the `$async`, `$await`, `$spawn`, `~>`, `$select`, `$chan`, `$yield` and `$yld` forms and the `dis-en intr` critical section keep their meaning.

## 2. Grammar and Recognition

### 2.1 Grammar

```text
tag        = open | close | line ;
open       = HS "# <SYNC::"    selectors ">" rest ;
close      = HS "# </SYNC::"   selectors ">" rest ;
line       = HS "# <[SYNC]::"  selectors ">" rest ;
selectors  = selector { "::" selector } ;
selector   = "$" axis ":" ( value | "[" value { "," [ " " ] value } "]" )
           | "$timeout:" duration ;
value      = "$" identifier ;
duration   = nonzero_digit { digit } ( "ns" | "us" | "ms" | "s" ) ;   (* magnitude 1 to 4095 *)
axis       = "kernels" | "wait" | "yield" | "poll" | "depth" | "spawn" | "chan"
           | "select" | "order" | "io" | "device" | "preempt" | "cancel"
           | "errors" | "timeout" | "target" | "host" ;
rest       = EOL | " " { any character } EOL ;      (* free prose, no meaning *)
HS         = { " " | TAB } ;
```

| Rule | Statement |
| :--- | :--- |
| G-1 | the tag is alone on its line: only spaces or tabs precede `#` |
| G-2 | exactly one space follows `#`; no space inside `< >` except one optional space after a list comma |
| G-3 | `SYNC`, axes, values and units are case sensitive |
| G-4 | text after `>` must start with a space; it is prose, kept byte for byte, never interpreted |
| G-5 | at least one selector is required |
| G-6 | a closing tag repeats the selector text of its opening tag **byte for byte** |
| G-7 | there is no closing tag for the line form; `# </[SYNC]::...>` is `E1-2444` |
| G-8 | lists are allowed only for `$kernels`, `$order` and `$target` |

### 2.2 Recognition (fail closed, shared with the bypass family)

One classifier serves both families. It looks at every `#` comment that stands outside string literals, doc strings and `/? ?/` comments:

1. If the comment matches the bypass grammar exactly, it is a bypass tag; if it matches the grammar of 2.1 exactly, it is a sync tag.
2. Otherwise take the text after the `#` characters and blanks. If it does not start with `<`, it is an ordinary comment.
3. Normalize the **bracket word** (text after `<` up to `::`, `>` or end of line): remove blanks, `/`, `[`, `]`, `_`, `-`; lower ASCII letters. The comment is a **sync candidate** if the normalized word equals `sync`, or if it contains `sync` or is one edit from it **and** the bracket text contains `::$`. So `# <async>` in prose is not a candidate, while `# <ASYNC::$kernels:$all>`, `# <SYNK::$kernels:$all>`, `#<SYNC>`, `## <SYNC::...>` and `# <Sync::...>` are.
4. A sync candidate that did not match in step 1 is `E1-2440`. A comment that is a candidate of both families and matches neither is reported under the family whose normalized word is nearer, sync on a tie.
5. A bracket word with a non-ASCII byte, or any bidirectional or zero width control character anywhere in a file that has a candidate, is `E1-2441`.
6. A line of tag shape **inside** a block comment, string or doc string is inert and reported by the lint `sync_tag_inert`. This is how a region is disabled on purpose.

**Amendment to the bypass rules (add-only, recorded there too):** rule 2 of [`bare-metal-bypass.md`](bare-metal-bypass.md) Section 2.2 makes any bracket containing `$kernels` a bypass candidate. A comment that matches the sync grammar exactly is not a bypass candidate. A near miss that contains `$kernels` stays an error.

## 3. Scope, Nesting and Combination

### 3.1 Extent

| Form | Covers | Where it may stand |
| :--- | :--- | :--- |
| block | whole statements, declarations or member declarations between the two tags | between statements of one block, or between declarations of one module or class body; both tags in the **same** brace block |
| line | everything after the tag to the end of **this source file** | between module level declarations only |

A tag inside parentheses, brackets, a literal group or a continued statement, or as a trailing comment, is `E1-2442`. Like a bypass region, a sync region opens **no** new name scope: a variable declared inside is visible after it.

### 3.2 Functions, modules, imports, macros

| Situation | Rule |
| :--- | :--- |
| function declared inside a region (or after a line tag) | a **sync function**: its body is one region, entered at call and left at every return |
| region inside a function body | only the enclosed statements |
| lambda, closure, spawned block written inside a region | its body text is in the region, so it is synchronous inside itself; **how it is started** follows `$spawn` |
| `$async $fn` declared inside a region | keeps its signature and still returns `$handle[T]`; only its body is synchronous |
| generic function | synchrony belongs to the **template text**, not to the place of instantiation |
| macro, decorator | expanded statements take the settings of the definition text; argument tokens those of the place written; tag text built by a macro or `$comptime` is `E1-2451` |
| `$import`, `$use` | nothing crosses; the line form ends with its file |
| static initializer in a region | runs as a region at its lazy first access |

### 3.3 Nesting and combination

Single valued axes have a **strength order**; nesting can only strengthen.

| Axis | Weaker to stronger |
| :--- | :--- |
| `$wait` | `$task`, `$worker`, `$process` |
| `$yield` | `$allow`, `$forbid` |
| `$depth` | `$lexical`, `$dynamic` |
| `$spawn` | `$detach`, `$join`, `$inline` |
| `$chan` | `$wait`, `$handoff` |
| `$select` | `$fair`, `$ordered` |
| `$io` | `$complete`, `$durable` |
| `$device` | `$exit`, `$each` |
| `$preempt` | `$allow`, `$defer` |
| `$cancel` | `$deliver`, `$defer` |
| `$order` | `$program` is the base; `$seqcst` and `$fenced` are independent additions |
| `$timeout` | the smaller budget wins |
| `$poll`, `$errors` | unordered: each region may choose for itself |

| Rule | Statement | Else |
| :--- | :--- | :--- |
| N-1 | block regions nest; kernel and order sets are the union; other axes take the effective value of the enclosing region unless the inner tag names a value | |
| N-2 | an inner tag that names a value weaker than the effective outer value | `E1-2447` |
| N-3 | closing tags close in reverse order of opening | `E1-2445` |
| N-4 | depth at most 8 (bypass depth is counted separately) | `E1-2448` |
| N-5 | block regions may stand after a line tag; a second line tag adds to the first (lint `sync_line_form`) | |
| N-6 | the same axis twice in one tag, the same value twice in a list, two values for a single valued axis | `E1-2447` |
| N-7 | `$kernels:$all` or `$kernels:$none` together with another kernel value | `E1-2447` |
| N-8 | `$order:$program` together with another `$order` value | `E1-2447` |
| N-9 | `$yield:$forbid` or `$poll:$spin` together with an explicit `$wait:$task` | `E1-2447` |
| N-10 | nested `$target` selectors with an empty intersection | `E1-2459` |
| N-11 | `$host` in nested regions: both must hold (the higher level) | |
| N-12 | an inner region that changes nothing is accepted with the lint `sync_nested_redundant` | |

## 4. What Synchronous Means

| Rule | Statement |
| :--- | :--- |
| S-1 | **completion before continuation**: every asynchronous operation that a statement of the region itself issues (a call of an `$async` function, a `$std` input or output call, a channel operation, a `$vmem` migration or free, a device launch or copy, a state machine `trigger`, a pipeline submission) is **complete** before the next statement of the region begins |
| S-2 | **explicit concurrency** (`$spawn`, `~>`, `$async name = e`, a routine or scope spawn) follows `$spawn`: by default the children run concurrently with the region and with each other, and are joined before it exits |
| S-3 | **nothing outlives the exit**: at every exit edge (end, `$ret`, `$break`, `$continue`, thrown error, panic, cancellation) nothing the region started is outstanding, except under `$spawn:$detach` |
| S-4 | **types and names never change**: a call of an `$async` function still has type `$handle[T]`; its handle is already settled, `$await` on it returns at once, and the existing first use coercion to `T` applies. A program that type checks with the tags type checks without them |
| S-5 | **nothing is removed**: checks, borrow rules, kernel mediation, the traffic controller, rate limiters, capability checks and the engine's `SYNC-GATE`s stay as they are |
| S-6 | completion is a happens-before edge (axiom 6 of [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md) Section 15): effects of a completed operation are visible to the next statement |
| S-7 | a region is **not** a critical section, not a transaction and not atomic: other routines run concurrently unless a selector says otherwise, and nothing is rolled back on failure |
| S-8 | work issued **before** the entry is not waited for. Write `$await` for it |

**Execution class.** The Hyper-Async documents keep a closed list of engine `SYNC-GATE`s and state that no operator introduces a hidden synchronous wait. A sync region changes neither: its waits are requested in the source, listed in every build report, lowered to the ordinary `ASYNC` operations followed by explicit completion waits, and it adds no gate to the list.

## 5. Selectors: All Modes

A **mode** of a region is the product of its form, its selectors, the build gate and ceiling, the target and the hosting level. Each value has a 64-bit word ([VBF doc Section 7](../platform/vbf/36-sync-region-lowering.md#7-64-bit-word-assignments)). The first value listed is the default.

| Axis | Values | Meaning |
| :--- | :--- | :--- |
| form (3) | block, line, sync function | Section 3 |
| gate (4) | `honor`, `report`, `check`, `refuse` | Section 15 |
| `$kernels` | `$none` (when the axis is absent), `$all`, 30 single selectors | which kernels finish their own work inside the region (Section 6) |
| `$wait` | `$task`, `$worker`, `$process` | what is blocked while waiting (Section 8) |
| `$yield` | `$allow`, `$forbid` | `$forbid` is **no yield**: from entry to exit no unrelated routine runs on this worker; it raises `$wait` to at least `$worker`; a written `$yield;` is `E1-2457` |
| `$poll` | `$park`, `$spin` | how a held worker waits; `$spin` requires `$wait` of at least `$worker` (raises it when `$wait` is not named) and a finite budget |
| `$depth` | `$lexical`, `$dynamic` | whether the completion rules S-1 to S-3 also cover callees running on the same routine |
| `$spawn` | `$join`, `$inline`, `$detach` | fate of explicitly spawned routines |
| `$chan` | `$wait`, `$handoff` | `$handoff`: a send completes only after a receiver has taken the value, also on a bounded channel |
| `$select` | `$fair`, `$ordered` | among several ready arms: random as today, or the first in source order |
| `$order` | `$program`, `$seqcst`, `$fenced` | `$seqcst`: atomics and fences written in the region use sequentially consistent order; `$fenced`: system acquire fence at entry and release fence at exit |
| `$io` | `$complete`, `$durable` | `$durable`: each storage write of the region is followed by the strict durability fence |
| `$device` | `$each`, `$exit` | wait per device command, or submit in program order and wait at exit (and before the first host read of a result) |
| `$preempt` | `$allow`, `$defer` | `$defer`: no timer preemption of the routine inside the region; needs a finite budget and a ceiling of at least `worker` |
| `$cancel` | `$deliver`, `$defer` | `$defer`: cancellation is held until the exit; needs a finite budget |
| `$errors` | `$fail_fast`, `$collect_all` | the `ScopePolicy` values of [`std-routines-library.md`](../std/core/std-routines-library.md) Section 11 applied to the region's children |
| `$timeout` | `$default`, `$none`, a duration | budget of one activation (Section 10) |
| `$target` | `$build`, `$cpu`, `$gpu`, `$accel`, `$x86_64`, `$aarch64`, `$riscv64`, `$wasm64`, `$ptx`, `$rocm`, `$xe`, `$metal`, `$tpu`, `$npu` | filter: a build whose target set contains none of the listed values is `E1-2459`; there is no silent asynchronous fallback |
| `$host` | `$any`, `$hosted`, `$driver`, `$ring0`, `$image`, `$firmware`, `$device` | requirement on the hosting level (Section 14) |

`$kernels:$all` selects every kernel selector. It implies **no** other value: it does not hold a worker, forbid yields or stop the process. Those are separate, explicit choices.

## 6. Kernel Selectors

Selecting a kernel means: work that this kernel would perform in the background **on behalf of the region's statements** is completed before the next statement. The kernel keeps mediating; nothing is switched off. A selector never makes a dunder nameable (`E0801`..`E0808` stay). Kernel sources: `vetra/vdk/tools/vetrac/kernels`.

| Selector | Synchronous behaviour inside the region |
| :--- | :--- |
| `$comp` | no automatic parallelization or speculative evaluation introduced across statements of the region |
| `$exec` | routines made runnable by the region are accounted to its join scope; scheduling itself is unchanged |
| `$tc` | a spawn or launch refused admission waits inside the region (backpressure) instead of being diverted for later; limits are not bypassed |
| `$hw` | processing unit binding changes requested by the region take effect before the next statement |
| `$vm` | tier-up and deoptimization requested by region code complete before that code continues; no effect on ahead of time code |
| `$dbg` | recording and watchpoint events of the region are appended before the next statement |
| `$vmem` | migrations, prefetches, write back, compaction steps and frees issued by the region complete before the next statement; no multi step lookahead staging for region accesses |
| `$autograd` | tape records are appended eagerly; no deferred shadow ring entry stays pending |
| `$nete` | a send completes when the device or kernel completion arrives |
| `$dbe` | a commit is visible to later statements when the statement ends (durable only with `$io:$durable`) |
| `$mk` | no effect on run time (lint `sync_no_effect` when named alone) |
| `$agce` | steps of the agentic chain and graph engine issued by the region finish in program order |
| `$cachee` | writes go through before the next statement; no deferred invalidation |
| `$dsae` | pool and reclamation work caused by region operations completes inline where bounded |
| `$maoe` | orchestration requests complete before the next statement |
| `$mesh` | remote calls complete (reply received) before the next statement; the budget applies |
| `$pipeline` | each work item of the region depends on its predecessor and its completion is awaited; the Ring-0 waitlist and its `O(1)` slot gate are used unchanged |
| `$vctrl` | a placement decision is applied before the launch it concerns; no speculative pre-placement for the region |
| `$vetragot` | an offset table update is complete when every replica that must see it has acknowledged |
| `$vmmu` | relocations and translation shootdowns caused by the region complete before the next statement |
| `$exec_sched` | the region's runnable children are queued before the spawning statement ends |
| `$exec_steal` | children of the region are not stolen by other workers (they run where spawned) |
| `$stackpointer` | stack growth and release are complete at the statement that causes them (already true; accepted) |
| `$addr_trans_table` | table commits are complete before the next statement |
| `$addr_ref_table` | reference count updates and epoch retirement caused by the region are not deferred past the exit |
| `$vmem_core` | as `$vmem`, limited to controller and protection operations |
| `$vmem_store` | compression and expansion run inline in the statement that needs them |
| `$vmem_resilience` | verification of data the region reads or writes (checksum, parity) finishes before the statement ends |
| `$vmem_engine` | typed access, promotion and advice calls complete inline |
| `$vmem_bridge` | mirroring of the region's operations into the Ring-0 kernels is acknowledged before the next statement |

A kernel that is not selected behaves as it does today. A selector that costs unbounded work (for example epoch retirement while another routine stays inside the epoch) is bounded by the budget; on expiry the work is left deferred and reported, never forced.

## 7. Constructs Inside a Region

| Construct | Behaviour |
| :--- | :--- |
| `$await h`, `await h`, `ack` | allowed; settled handles return at once; a handle from outside the region is waited for under the region's wait scope and budget |
| `$async` function call | S-1: complete at the end of the statement; its error stays in the handle until consumed |
| `$spawn`, `~>`, `$async name = e`, scope spawn | `$join`: concurrent, joined at exit. `$inline`: runs on the current worker to completion before the next statement; the handle is settled; if it parks, the spawner waits. `$detach`: unchanged, lint `sync_detach` |
| dropped, never consumed handle with `Err` or panic | under `$join` the exit raises it according to `$errors` |
| `$chan` send, receive | complete under the wait scope; closed channel results unchanged |
| `$select` | with `$default` it stays non-blocking; without it waits; `$timeout(d)` arms work as today and are bounded by the region budget |
| `$par_for`, `SIME`/`MIME` dispatch | complete before the next statement; with `$spawn:$inline` iterations run in index order on one worker |
| `$pl`, `$ppl`, `\|>`, `\|\|>` | a submission drains before the next statement |
| `$stmac` `trigger`, `clock` | `trigger` is delivered and runs to completion before the next statement; `clock` is already synchronous |
| generators (`$yld`) | allowed only under `$wait:$task` and `$yield:$allow`. Before `$yld` the region performs its exit sequence; on resume it is entered again with a fresh activation (the remaining budget carries over). Otherwise `E1-2457` |
| `$yield` | allowed under `$yield:$allow`; `E1-2457` under `$forbid` |
| `sleep`, timers | wait under the wait scope |
| routine aware locks (`Mutex`, `Guarded`) | may be held across waits under `$wait:$task`; under held scopes the owner inherits the waiter's priority; Section 9 |
| spin, ticket and MCS locks, `dis-en intr` | the existing rules stay: no potentially waiting operation inside (`E_CRITICAL_SECTION_SUSPEND`) |
| atomics, `$fence` | unchanged unless `$order:$seqcst` |
| input and output | completion is the completion of the handle (kernel or device accepted the data); durability only with `$io:$durable` |
| device queues | `$each`: each launch, copy or migration is followed by its completion fence, which has release and acquire meaning at system scope. `$exit`: commands of the region form one ordered chain; the compiler inserts a wait before the first host access to a written buffer and at exit |
| blocking foreign call | under `$wait:$task` it runs on the blocking pool and the routine parks; under held scopes it runs on the carrier. A foreign call cannot be cancelled (Section 10) |
| `$defer`, `$drop` | a `$defer` registered by a region statement still runs at the end of the enclosing **brace** scope (which may be after the region); its body is region text and runs synchronously. The same holds for the drop of values declared inside |

## 8. What Blocks

| `$wait` | Calling routine | Its worker (carrier thread) | Other routines, same process | Other processes, host |
| :--- | :--- | :--- | :--- | :--- |
| `$task` (default) | parked until completion | free: runs other routines. In `$main` outside any routine the wait drives the scheduler | run | unaffected |
| `$worker` | waiting, never migrates | **held**: runs no other routine; sleeps (`$park`) or spins (`$spin`); its run queue is handed to a spare carrier | run on other carriers | unaffected |
| `$process` | waiting or running | held | **quiesced** at safepoints, except the region's own descendants, engine gates, interrupt top halves and the completion work the region needs | unaffected: Vetra never stops the host (traffic controller fairness) |

| Rule | Statement |
| :--- | :--- |
| W-1 | wait scope, yield, poll, preempt, cancel and budget have **dynamic extent**: they hold while a callee runs. Completion rules S-1 to S-3 are **lexical** unless `$depth:$dynamic` |
| W-2 | entering a held scope needs a spare carrier within `max_os_threads`; at least one carrier is never held. Without one the entry raises `E1-2469`; it never waits silently |
| W-3 | one process region at a time; a second entrant parks as an ordinary routine before quiescing anything. Quiescing uses the existing supervision quiesce and drain, bounded by the budget |
| W-4 | quiesced routines are resumed on every exit edge, including panic |
| W-5 | a routine that cannot reach a safepoint (long foreign call) is reported; if the budget expires before quiescence completes, the region does not start and raises `E1-2466` |

## 9. Starvation, Deadlock, Priority Inversion and Watchdogs

| Hazard | Cause | Rule |
| :--- | :--- | :--- |
| starvation of other routines | held or stopped workers | ceiling `task` by default; carrier replacement (W-2); budgets; `$preempt:$defer` limited by budget |
| starvation of the region | its children queue behind unrelated work | children inherit the priority lane of the waiting routine; `$p2` aging unchanged |
| self wait, recursive lock | region waits for itself | detected immediately: `E1-2467` |
| inline child needs its parent | `$spawn:$inline` child blocks on a channel only the parent serves | found by the cycle search; lint `sync_may_deadlock` where visible statically |
| waiting on a quiesced routine | `$process` region receives from, joins or locks against a stopped routine | detected immediately: `E1-2468` |
| carrier exhaustion | every carrier held, awaited work cannot run | refused at entry (W-2) |
| wait-for cycle among routines | locks, channels, joins | the runtime wait-for graph (cycle search as `pipe_deadlock_scan` in `priority/__pipeline__`, and `ERR_RTN_DEADLOCK_DETECTED` of the routines library) runs when a held wait exceeds 10 ms and, in debug and test builds, whenever the scheduler goes idle. The victim is the youngest region in the cycle; it fails with `E1-2467` and a report of every park site |
| all routines blocked | as today | the existing single thread panic `deadlock: every routine is blocked` stays |
| priority inversion | a high lane waits on a low lane owner | every awaited routine and lock owner is boosted to the waiter's lane for the duration of the wait (priority inheritance, restored after); the existing rule that `$p0` never waits on a `$p2` owned mutex without a deadline stays |
| region ignores its budget | foreign call, runaway loop | watchdog: a region past budget plus a grace of 100 ms is reported `E1-2470`. A `$process` region is then **failed first** and only afterwards are the other routines resumed, so it never continues while believing the process is stopped |

Nothing in this list proves absence of deadlock: external events (a peer that never answers, a device that never signals) are bounded only by budgets.

## 10. Timeouts, Cancellation, Errors and Cleanup

| Wait scope | `$timeout:$default` | `$none` | Maximum |
| :--- | :--- | :--- | :--- |
| `$task` | no budget of its own; inherits the enclosing `Deadline` | allowed | 4095 s |
| `$worker` | 1 s | `E1-2462` | 4095 s |
| `$process` | 100 ms | `E1-2462` | 1 s |
| ring0 thread context | 10 ms | `E1-2456` | 10 ms |
| ring0 bottom half | 1 ms | `E1-2456` | 1 ms |

| Rule | Statement |
| :--- | :--- |
| T-1 | the budget is measured on the monotonic clock from entry; the effective deadline is the minimum of it and every inherited `Deadline` |
| T-2 | expiry cancels the region's children, runs the exit sequence with a cleanup budget of 100 ms (ring0: 1 ms) and raises `E1-2466` at the point of expiry as a catchable error. Completed statements stay done |
| T-3 | `$cancel:$deliver`: cancellation is observed at waits and loop back edges, as today. `$defer`: it is delivered immediately after the exit; the budget still applies |
| T-4 | a device command or input/output request whose completion cannot be confirmed after cancellation keeps its buffers **owned by the runtime**: they are quarantined until completion or device reset, never freed or reused early; `E1-2471` |
| E-1 | an error or panic in a region statement starts the exit sequence: `$fail_fast` cancels the children, `$collect_all` waits for them; then device and durability waits; then the **original** error continues, later ones attached to it |
| E-2 | `$fail_fast`: the first failed child cancels its siblings and the region raises that error; `$collect_all`: all finish and the first by spawn order is raised |
| E-3 | exit order: evaluate a `$ret` value; join children; device and durability waits; `$fenced` fence; resume or release held scope; restore preemption and routine mode; deliver deferred cancellation; then the ordinary scope end (defers and drops of the enclosing brace scope) |
| E-4 | dropping a non detached `$handle` keeps its existing meaning (request cancellation and wait), bounded by the budget |

## 11. Contexts With Limits: Interrupts, Gates and Ring0

Interrupts and signals are **not** masked by a sync region. Top halves always run. Under held scopes, routine level handlers that would run on the held worker run on another worker. Masking stays the job of `dis-en intr`.

| Context | Allowed |
| :--- | :--- |
| `$main`, `$fn`, `$mtd`, `$routine` | every selector within the build ceiling |
| `$micro_routine` | `$wait:$task` and `$worker`; the tag is the declaration of the wait that the micro routine rules require |
| `$nano_routine`, `$pico_routine`, `@tc_priority(p0)`, `@noyield` function | only a region that cannot wait (every operation provably completes inline); else `E1-2455` |
| interrupt top half (`$intr $noexcept`), hosted signal handler, inside an engine `SYNC-GATE` | no region at all that can wait; `E1-2455` |
| `dis-en intr`, spin lock held | only a region that cannot wait; `E_CRITICAL_SECTION_SUSPEND` stays the error |
| `$privilege: ring0` thread context | `$task` and `$worker`; finite budget up to 10 ms; `$spin` spins at most 50 us then parks; `$process` is `E1-2456` (stop of everything belongs to the supervisor's lock step fallback, not to a comment); `$spawn:$detach` into user routines refused |
| ring0 bottom half | `$task` only, budget up to 1 ms |
| Ring-0 `__pipeline__` gate code | refused: a gate stays `O(1)`, non allocating, and never waits |

Ring0 waits keep the kernel rule of the executor: every wait is a bounded park with a deadline and a fallback.

## 12. Calls Across the Boundary and Function Colouring

**A sync region adds no function colour.** Signature, type, mangled name and calling convention are unchanged; no `async` or `sync` marker is required on any caller.

| Crossing | Rule |
| :--- | :--- |
| region calls an `$async` function | complete at the end of the statement (S-1) |
| region calls an ordinary function | runs normally. Its waits happen under the caller's wait scope and budget (W-1). Its own spawns follow its own text unless `$depth:$dynamic` |
| `$depth:$dynamic` | a per routine mode word, tested where the runtime launches work, makes callee launches complete and callee spawns join the region scope; no code is cloned. It does not cross into bare functions, foreign code, other routines or other processes |
| outside code calls a sync function | an ordinary call; it may wait. Calling it needs no keyword |
| outside code calls an `$async` function declared in a region | gets a `$handle[T]` and ordinary concurrency |
| function pointer, trait method | the wait effect is not part of the type; an unknown callee counts as "may park" |
| plain (non `$async`) function that waits | allowed, as `$await` already is: in a routine it parks the routine; in `$main` it drives the scheduler |

The compiler infers a **wait effect** per function (`none`, `may_park`, `may_hold`, `may_stop`), stores it in the module interface and checks it against the contexts of Section 11. It never changes which programs type check outside those contexts.

## 13. Interaction With the Bypass Tag

| Situation | Rule |
| :--- | :--- |
| nesting | a sync region may stand inside a bypass region and the reverse. Block regions of the two families must nest properly; crossing (`open A, open B, close A, close B`) is `E1-2445` |
| line forms | both line forms may stand in one file; block regions of either family may follow |
| the same **single** kernel named in both effective sets (for example both name `$vmem`) | `E1-2458`: the author asked to remove and to complete the same mediation |
| overlap where either side is `$kernels:$all` | bypass wins for the mediation: for that kernel the sync selector is void, listed in the report with lint `sync_voided_by_bypass` |
| region that bypasses `$exec` or `$sched:$preempt` (therefore `$kernels:$all`) | runtime waits are already forbidden there (`E1-2416`). A sync region there governs only raw ordering and device completion by explicit primitives; `$wait`, `$spawn`, `$chan`, `$select`, `$preempt` named explicitly are `E1-2458` |
| `$order` | bypass `$order:$relaxed` with sync `$order:$seqcst` is `E1-2458`; sync `$fenced` still places its boundary fences |
| narrow bypass (`$checks`, `$borrow`, ...) | independent; both apply |
| calls | the bypass call rules are unchanged: a bare function called from a sync region still needs `$unsafe`; bare code calling a sync function is a call to guarded code |
| gates, manifests, sections | independent; neither tag satisfies, widens or authorizes the other |
| `$target`, `$host` | both filters apply |

## 14. Hosting Levels and Targets

| Level | `$task` | `$worker` | `$process` | Notes |
| :-: | :--- | :--- | :--- | :--- |
| H0 hosted user process | yes | OS thread sleeps or spins; the operating system may still preempt it | quiesces Vetra routines of this process only; foreign threads are not stopped | |
| H1 hosted with device grants | yes | as H0 | as H0; devices keep running | |
| H2 ring0 | yes | limits of Section 11 | refused | |
| H3 bare metal image | yes | the worker is a core; `$park` is a wait for interrupt | other cores quiesced by inter processor interrupt, ceiling flag required | |
| H4 firmware | only where the image has a scheduler; otherwise every wait is a bounded poll | single core: as `$poll:$spin` with a budget | refused (`E1-2461`) | |
| D0 device kernel | the lane waits for its own asynchronous copies | refused | refused | |

| Target | Support | Refused |
| :--- | :--- | :--- |
| x86-64, AArch64, RISC-V 64 on Linux, FreeBSD, macOS, Windows | all; parking through the platform primitive behind `park`/`unpark` | `$preempt:$defer` where asynchronous preemption does not exist is accepted and has no further effect |
| Wasm64 | `$task` (needs the runtime's stack switching); `$worker` only on a thread that may block (`Atomics.wait`) | browser main thread `$worker`; `$process` without shared memory threads (`E1-2460`) |
| PTX, ROCm, Xe, SPIR-V, Metal device code | `$device`, `$order`; no routines, no channels. Entry and exit add **no** work group barrier (a barrier in divergent flow can hang the device): write barriers explicitly | `$wait:$worker/$process`, `$spawn`, `$chan`, `$select`, `$preempt:$defer` (`E1-2460`) |
| host code driving a device | CPU rules; `$device` governs completion | |
| TPU, closed neural engines | host side only: submission and completion wait | device side regions (`E1-2460`) |
| VVM interpreter and JIT | must implement the semantics (a sync module is guarded code) or refuse the module; they may never ignore section `SYNC` | |

## 15. Safety Defaults and the Gate

### 15.1 Normative safety defaults

| Id | Default | Question |
| :--- | :--- | :--- |
| SD-1 | a sync region removes no memory guardrail, check or mediation | Q-04 |
| SD-2 | unmatched, malformed and lookalike tags are hard errors | Q-10 |
| SD-3 | until synchrony is generated, the compiler **rejects** every sync candidate (`E1-2449`) instead of discarding it | |
| SD-4 | tags in dependencies and translated files are honoured only when the **root** manifest lists file and hash; unlisted ones are errors, because silently ignoring them would run asynchronous code the author believed ordered. Evaluated, generated and macro produced text is never honoured | Q-14 |
| SD-5 | no build flag is needed for the root package up to wait scope `task`; `$worker`, `$process`, `$poll:$spin` and `$preempt:$defer` need `--sync-max-wait` | Q-03, Q-08 |
| SD-6 | blocking in ring0 and interrupt contexts is limited as in Section 11 | Q-11 |
| SD-7 | every region is reported at build time | |

### 15.2 Gate

| Flag | Values | Default | Effect |
| :--- | :--- | :--- | :--- |
| `--sync=` | `honor`, `report`, `check`, `refuse` | `honor` | `report`: list and fail (`E1-2450`); `check`: full analysis, emit nothing; `refuse`: any tag is an error |
| `--sync-max-wait=` | `task`, `worker`, `process` | `task` | ceiling (`E1-2454`) |
| `--sync-manifest=` | path of `sync.vcf` in the root package | none | needed for dependency and translated files |
| `--sync-report=` | path | next to the artifact | audit record `*.sync-report.vcf` |

`$hardened` builds honour `$task` and `$worker` with `$park`, and refuse `$process` and `$spin`. No directive, `@cfg`, environment variable or dependency build script sets these flags. An older compiler rejects `--sync=honor` as an unknown flag, so a build that **depends** on synchrony should pass it explicitly.

## 16. Diagnostics

Enum `SyncRegionError` (distinct from `SyncError` of [`std-sync-library.md`](../std/core/std-sync-library.md), whose names start `ERR_SYNC_`), proposed slot `E1-2440`..`E1-2479` (namespace 1, **PENDING** registry rows), word `0x00000001_00000000 + number`; words in [VBF doc Section 7.4](../platform/vbf/36-sync-region-lowering.md#74-error-words-enum-syncregionerror). `E1-2472`..`E1-2479` are reserved and never raised. Existing codes keep their meaning where they apply (`E_CRITICAL_SECTION_SUSPEND`, `ERR_EXEC_CANCELLED`, `ERR_RTN_CHANNEL_CLOSED_SEND`).

| Code | Name | Phase | Raised when |
| :--- | :--- | :--- | :--- |
| `E1-2440` | `ERR_SYNCR_TAG_MALFORMED` | build | a comment looks like a sync tag and does not match the grammar |
| `E1-2441` | `ERR_SYNCR_TAG_LOOKALIKE` | build | non-ASCII, confusable or bidirectional characters in or around a tag |
| `E1-2442` | `ERR_SYNCR_TAG_POSITION` | build | tag not alone on its line, inside a group, or line form not at module level |
| `E1-2443` | `ERR_SYNCR_TAG_UNCLOSED` | build | block form opened and not closed in the same block |
| `E1-2444` | `ERR_SYNCR_TAG_STRAY_CLOSE` | build | closing tag with nothing open, or a closing tag for a line form |
| `E1-2445` | `ERR_SYNCR_TAG_MISMATCH` | build | closing selector text differs, wrong order, or crossing a brace or a bypass region |
| `E1-2446` | `ERR_SYNCR_SELECTOR_UNKNOWN` | build | unknown axis, value or duration |
| `E1-2447` | `ERR_SYNCR_SELECTOR_CONFLICT` | build | duplicate or contradictory selectors, or an inner region that weakens an outer one |
| `E1-2448` | `ERR_SYNCR_NEST_LIMIT` | build | more than 8 nested regions |
| `E1-2449` | `ERR_SYNCR_NOT_IMPLEMENTED` | build | this compiler cannot generate the synchrony the tag asks for |
| `E1-2450` | `ERR_SYNCR_REFUSED` | build | a valid tag while the gate is refuse or report |
| `E1-2451` | `ERR_SYNCR_UNTRUSTED_ORIGIN` | build | tag in translated, generated, evaluated or macro produced text |
| `E1-2452` | `ERR_SYNCR_NOT_LISTED` | build | tag in a dependency file that the root manifest does not list |
| `E1-2453` | `ERR_SYNCR_MANIFEST_INVALID` | build | manifest malformed, hash mismatch, ceiling exceeded or expired |
| `E1-2454` | `ERR_SYNCR_WAIT_CEILING` | build | wait scope or hold above --sync-max-wait |
| `E1-2455` | `ERR_SYNCR_CONTEXT_FORBIDDEN` | build | a region that may wait in a context that may not wait |
| `E1-2456` | `ERR_SYNCR_RING0_LIMIT` | build | unbounded or over-long wait in ring0 or interrupt code |
| `E1-2457` | `ERR_SYNCR_FORBIDDEN_CONSTRUCT` | build | construct not allowed under the effective selectors |
| `E1-2458` | `ERR_SYNCR_BYPASS_CONFLICT` | build | sync and bypass selectors that contradict each other |
| `E1-2459` | `ERR_SYNCR_TARGET_MISMATCH` | build | $target selector does not include the build target |
| `E1-2460` | `ERR_SYNCR_TARGET_UNSUPPORTED` | build | the target cannot provide the requested synchrony |
| `E1-2461` | `ERR_SYNCR_LEVEL_UNSUPPORTED` | build | the hosting level cannot provide the requested synchrony |
| `E1-2462` | `ERR_SYNCR_TIMEOUT_INVALID` | build | budget out of range, or $none where a finite budget is required |
| `E1-2463` | `ERR_SYNCR_VERIFY` | build, load | section SYNC or feature bit 21 inconsistent |
| `E1-2464` | `ERR_SYNCR_LOAD_DENIED` | load | loader ceiling below the module wait scope |
| `E1-2465` | `ERR_SYNCR_RECOVERY_MISMATCH` | recovery | recovered tags differ from section SYNC |
| `E1-2466` | `ERR_SYNCR_TIMEOUT` | run | the budget of a region expired |
| `E1-2467` | `ERR_SYNCR_DEADLOCK` | run | a wait-for cycle that includes a region |
| `E1-2468` | `ERR_SYNCR_FROZEN_DEPENDENCY` | run | a process region waits on a routine it has quiesced |
| `E1-2469` | `ERR_SYNCR_NO_CARRIER` | run | no spare carrier is available to hold a worker |
| `E1-2470` | `ERR_SYNCR_STALLED` | run | the watchdog found a region that neither completes nor honours cancellation |
| `E1-2471` | `ERR_SYNCR_UNCONFIRMED` | run | device or input/output completion could not be confirmed; buffers quarantined |

Lints (warnings): `sync_tag_inert`, `sync_line_form`, `sync_nested_redundant`, `sync_no_effect`, `sync_voided_by_bypass`, `sync_detach`, `sync_may_deadlock`, `sync_large_region` (more than 200 lines), `sync_process_wait` (every `$process` region), `sync_wait_in_loop` (a held region entered inside a loop).

## 17. Worked Examples

All are DESIGN examples; none is synchronous today. Their 64-bit words are in the [VBF doc Section 8](../platform/vbf/36-sync-region-lowering.md#8-worked-examples).

### 17.1 The owner's form: two dependent calls and two spawned ones

```vetra
$async $fn:"read_cfg"(uint64 id) -> uint64 { $ret id * 2; }
$async $fn:"apply_cfg"(uint64 cfg) -> void { }

$fn:"reload"(uint64 id) -> uint64 {
    $var: uint64 cfg <- 0;
    # <SYNC::$kernels:$all>
    cfg <- $await read_cfg(id);
    apply_cfg(cfg);                      # complete here, although nothing awaits it
    ~> $routine:"read_cfg"(cfg + 1);     # concurrent child
    ~> $routine:"read_cfg"(cfg + 2);     # concurrent child
    # </SYNC::$kernels:$all>             # both children have finished
    $ret cfg;
}
```

`reload` keeps its plain signature. Without the tags `apply_cfg(cfg)` and the two children might still be running at `$ret`.

### 17.2 Device work with one wait at the end

```vetra
$fn:"step"(&Tensor a, &mut Tensor b) -> void {
    # <SYNC::$kernels:[$pipeline, $vctrl, $vmem]::$device:$exit::$target:$gpu>
    launch_scale(a, b);
    launch_bias(b);
    # </SYNC::$kernels:[$pipeline, $vctrl, $vmem]::$device:$exit::$target:$gpu>
}
```

The two launches are chained and waited for once. The example belongs to a build whose target set includes a GPU.

### 17.3 Line form with a held worker

```vetra
# <[SYNC]::$kernels:$all::$wait:$worker::$timeout:250ms> every function below runs without giving up its worker
$fn:"drain_log"($chan[uint64] rx) -> uint64 {
    $var: uint64 total <- 0;
    $for (v in rx) { total <- total + v; }
    $ret total;
}
```

Needs `--sync-max-wait=worker`, else `E1-2454`. If the producer is quiet for 250 ms the call raises `E1-2466`.

### 17.4 Deadlock found at run time

```vetra
$fn:"stuck"() -> void {
    $var: $chan[uint64, cap: 0] ch <- $chan::new(0);
    # <SYNC::$spawn:$inline>
    ~> $routine:"produce"(ch);       # runs inline and parks on the rendezvous send
    $var: uint64 v <- ch;            # never reached: E1-2467
    # </SYNC::$spawn:$inline>
}
```

With the default `$spawn:$join` the same code works.

### 17.5 Together with the bypass tag

```vetra
# <BYPASS::$checks:[$bounds]>
# <SYNC::$kernels:[$vmem]::$order:$fenced>
publish(buf);
# </SYNC::$kernels:[$vmem]::$order:$fenced>
# </BYPASS::$checks:[$bounds]>
```

Bounds checks are off (by bypass, with its gate); the `$vmem` work of `publish` completes inside, between two system fences.

### 17.6 Rejected inputs

| Input | Diagnostic |
| :--- | :--- |
| `#<SYNC::$kernels:$all>` | `E1-2440` |
| `# <ASYNC::$kernels:$all>` | `E1-2440` |
| `x <- 1; # <SYNC::$kernels:$all>` | `E1-2442` |
| line form inside a function body | `E1-2442` |
| open without close | `E1-2443` |
| `# <SYNC::$wait:$task::$yield:$forbid>` | `E1-2447` |
| `# <SYNC::$timeout:0ms>` | `E1-2440` |
| `$wait:$worker` without the ceiling flag | `E1-2454` |
| waiting region inside a `$nano_routine` | `E1-2455` |
| `# <SYNC::$timeout:5000ms>` | `E1-2462` |
| any valid tag in a compiler that cannot generate it (`SY-070`) | `E1-2449` |

## 18. Defaults Taken and Open Questions

Each default is in force until the owner decides otherwise.

| Id | Question for the owner | Default taken |
| :--- | :--- | :--- |
| Q-01 | "Synchronously": should the default block the calling routine, the thread or the process? | the calling routine (`$wait:$task`); thread and process are explicit |
| Q-02 | Does the line form's "to the end" mean end of file? | yes, module level only, as for bypass |
| Q-03 | Is a build flag needed at all? | no up to `task`; ceiling flag for more |
| Q-04 | Should a sync region also remove any guardrail? | never |
| Q-05 | Do completion rules reach into callees? | no (`$lexical`); `$depth:$dynamic` opts in |
| Q-06 | Are spawned routines run concurrently and joined, or run inline one by one? | joined at exit; `$inline` opts in |
| Q-07 | Should `$await` become implicit and calls yield `T` instead of `$handle[T]`? | no: types never change |
| Q-08 | May `$process` exist at all? | yes, behind the ceiling flag and loader policy, at most 1 s |
| Q-09 | Default budgets? | none at `task`; 1 s worker; 100 ms process; ring0 10 ms, bottom half 1 ms |
| Q-10 | Should a lookalike be a warning instead? | hard error |
| Q-11 | May ring0 code hold a worker? | yes, bounded; never stop the process; never wait in gates or top halves |
| Q-12 | Default child failure policy? | `$fail_fast` |
| Q-13 | Same single kernel in a sync and a bypass set: error or bypass wins? | error; with `$all` bypass wins and is reported |
| Q-14 | Dependency tags without a manifest row: error or ignored? | error |
| Q-15 | May blocks of the two families cross? | no |
| Q-16 | May an inner region weaken an outer one? | no |
| Q-17 | Is `$kernels` mandatory? | no: absent means `$kernels:$none` (language level synchrony still applies) |
| Q-18 | Accept section kind `23`, feature bit `21`, revision `7`, word sub-domain `0x0005`, slot `E1-2440`, verifier check `21`? | assigned here, pending registry rows |
| Q-19 | Accept the amendment to bypass recognition (an exact sync tag is not a bypass candidate)? | yes; without it the owner's form `# <SYNC::$kernels:$all>` would be `E1-2400` |

## 19. Verification, Testing and Requirement Ledger

### 19.1 Test plan

| Suite | Content |
| :--- | :--- |
| recognition | rows of 17.6; one edit mutations of both forms and both families; prose such as `# <async>`; tags in strings; confusables; CRLF, BOM, tabs |
| pairing and nesting | depth 8 and 9; strength order for every axis; crossing braces and bypass regions |
| semantics | for each row of Sections 6 and 7: an observer records that the operation finished before the next statement, with an injected delay |
| differential | a program without data races gives the same result with and without tags; types are identical |
| exit paths | every exit edge joins, fences and resumes; fault injection at each |
| blocking | worker and process regions: progress of other routines, carrier replacement, quiescence, resume after panic |
| deadlock and watchdog | each hazard of Section 9 with a bounded test; no test may hang: every case runs under an outer process timeout |
| contexts | each row of Section 11 |
| seeds | `$test_concurrent` with fixed seeds, repeated under many seeds |
| VBF, DCVBF | ledgers of the companion documents |
| devices, images | real devices and emulators; **SKIP**, not pass, where unavailable |

### 19.2 Requirement ledger

All rows: status OPEN.

| Id | Requirement | Verified by |
| :--- | :--- | :--- |
| SY-001 | accept exactly the grammar of 2.1 | recognition |
| SY-002 | every non matching candidate is an error; prose is not a candidate; shared classifier with bypass | recognition, fuzz |
| SY-010 | block pairing and line form extent | pairing |
| SY-011 | nesting, strength order and rules N-1 to N-12 | pairing |
| SY-012 | scope rules of 3.2 | semantics |
| SY-020 | rules S-1 to S-8 | semantics, differential |
| SY-021 | every selector value of Section 5 with its word | recognition |
| SY-022 | kernel selector behaviour of Section 6 | semantics |
| SY-023 | construct table of Section 7 | semantics |
| SY-030 | wait scopes and W-1 to W-5 | blocking |
| SY-040 | hazards, detection, victim choice, watchdog | deadlock |
| SY-050 | budgets, cancellation, errors, exit order, quarantine | exit paths |
| SY-060 | context limits including ring0 | contexts |
| SY-070 | until synchrony is generated, every sync candidate is rejected (`E1-2449`) | recognition |
| SY-071 | gate, ceiling, manifest, origin rules, report and audit record | gate |
| SY-080 | wait effect inferred, exported and checked; no colour added | semantics |
| SY-090 | interaction table of Section 13 | pairing, semantics |
| SY-100 | level and target table of Section 14; refusals | targets |
| SY-110 | VBF section 23, feature bit 21, check 21, loader policy | VBF |
| SY-111 | DCVBF recovers every tag comment byte for byte or refuses | DCVBF |
| SY-120 | formatter and tools keep tags attached; translators neutralize foreign candidates | formatter |

## 20. Reconciliation and Cross-Links

| Existing form or rule | Relation |
| :--- | :--- |
| `$async`, `$await`, `ack`, `$spawn`, `~>`, `$select`, `$chan`, `$yield`, `$yld` | unchanged; the region constrains **when** they complete |
| `$sync` operator word `<->` and "`$sync` types or wrappers" for shared data | unrelated to the tag; no new meaning |
| `clock` (synchronous step) and `trigger` | unchanged; Section 7 |
| engine `SYNC-GATE` closed list | unchanged; Section 4 |
| `dis-en intr`, `@noyield`, `E_CRITICAL_SECTION_SUSPEND` | unchanged; they forbid waiting, a sync region requests waiting |
| `$state_*_sync` fallback states, lock step fallback of the execution engine Section 16.8 | the engine's own recovery mode; `$wait:$process` reuses its quiesce machinery but is not it |
| `TaskScope`, `ScopePolicy`, `Deadline`, `CancelToken` | reused for join, error policy, budget and cancellation |
| `$std` "nothing in this library exposes a blocking wait" | still true of the libraries; blocking comes only from the tag, within its ceiling |

[`constants,notations-and-operators.md`](constants,notations-and-operators.md) · [`conditional,control-and-loops.md`](conditional,control-and-loops.md) · [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) · [`directives-and-build-profiles.md`](directives-and-build-profiles.md) · [`bare-metal-bypass.md`](bare-metal-bypass.md) · [`../engines/execution-engine.md`](../engines/execution-engine.md) · [`../engines/network-engine.md`](../engines/network-engine.md) · [`../engines/process-and-hardware-control.md`](../engines/process-and-hardware-control.md) · [`../std/core/std-routines-library.md`](../std/core/std-routines-library.md) · [`../std/core/std-concurrency-library.md`](../std/core/std-concurrency-library.md)
