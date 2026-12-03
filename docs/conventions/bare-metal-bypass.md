# BARE METAL BYPASS: THE `# <BYPASS::...>` COMMENT (UNSAFE ESCAPE HATCH)

- **NOTE (status)**: **DESIGN** (add-only; nothing described here is implemented). **Warning for today**: the current compiler (`vetra/vdk/tools/vetrac/compl`) discards every `#` comment, so a tagged region compiles **as ordinary guarded code, silently**. Until requirement `BM-070` is met, a bypass tag has no effect and must not be relied on.
- **NOTE (implementation, add-only, 2026-12-03)**: partly implemented in `vetra/vdk/tools/vetrac/compl/common/_bypass.vtra`: recognition with fail-closed near misses (BM-001 to BM-003, BM-070), tags in strings and block comments inert (BM-004 without the lint), pairing and selectors with their words and masks (BM-010 to BM-012, BM-020, BM-021), the gates refuse, report, check and permit with level, manifest and hashes (BM-050 for hosted x86-64, BM-060, BM-061), a report line per region and an audit record for permit builds. Code generation: permit only for `$checks:$bounds` (inline array and slice checks) and `$checks:$overflow` in block regions inside function bodies; every other selector, the line form, bare functions, the shadow gate and every container output are refused. Section BARE and DCVBF recovery of bare modules are not implemented (no such container is produced; a reader refuses feature bit 20). Sync tags are refused (`E1-2449`). The 188 words are registry rows now.
- **NOTE (warning)**: use with caution. Inside a bare region Vetra gives no protection: a wrong address corrupts memory, a wrong instruction can hang or damage a machine, and no later check will report where it happened.
- **NOTE (owner syntax)**: the two comment forms are the owner's and are kept. Everything else (further selectors, gate, manifest, diagnostics, words) is a recommended default taken without asking; each is listed in Section 15.
- **NOTE (companions)**: compilation [`../platform/vdk/22-bare-metal-bypass-compilation.md`](../platform/vdk/22-bare-metal-bypass-compilation.md) · VBF lowering and the 64-bit assignment table [`../platform/vbf/35-bare-metal-bypass-lowering.md`](../platform/vbf/35-bare-metal-bypass-lowering.md) · DCVBF lowering and recovery [`../platform/dcvbf/27-bare-metal-bypass-recovery.md`](../platform/dcvbf/27-bare-metal-bypass-recovery.md).

## Table of Contents

1. [The Two Forms](#1-the-two-forms)
2. [Grammar and Recognition](#2-grammar-and-recognition)
3. [Scope, Nesting and Combination](#3-scope-nesting-and-combination)
4. [Selectors: All Modes](#4-selectors-all-modes)
5. [Kernel Selectors](#5-kernel-selectors)
6. [What Is Never Switched Off](#6-what-is-never-switched-off)
7. [What May Be Written Inside a Region](#7-what-may-be-written-inside-a-region)
8. [Guarded Callers and Data Crossing the Boundary](#8-guarded-callers-and-data-crossing-the-boundary)
9. [Memory and Concurrency Semantics](#9-memory-and-concurrency-semantics)
10. [Hosting Levels: What Physically Happens](#10-hosting-levels-what-physically-happens)
11. [Hazards and the Gate](#11-hazards-and-the-gate)
12. [Diagnostics](#12-diagnostics)
13. [Worked Examples](#13-worked-examples)
14. [Verification, Audit, Testing and Requirement Ledger](#14-verification-audit-testing-and-requirement-ledger)
15. [Defaults Taken and Open Questions](#15-defaults-taken-and-open-questions)
16. [Cross-Links](#16-cross-links)

---

## 1. The Two Forms

Block form (the owner's text):

```vetra
# <BYPASS::$kernels:$all>
...
# code directly here to run on bare memory of cpu or gpu... just like C without any $vmem and guardrails. Use with caution !!!
...
# </BYPASS::$kernels:$all>
```

Line form (the owner's text); it covers all succeeding code to the end:

```vetra
# <[BYPASS]::$kernels:$all> this will bypass all the succeeding code to end to run directly on memory, no guardrails. Use with caution !!!
```

A bypass tag is a **semantically active comment**, the only one in the language. It is an exception to the rule of [`constants,notations-and-operators.md`](constants,notations-and-operators.md) Section 9.1 that comments never reach the parser.

## 2. Grammar and Recognition

### 2.1 Grammar

```text
tag        = open | close | line ;
open       = HS "# <BYPASS::"    selectors ">" rest ;
close      = HS "# </BYPASS::"   selectors ">" rest ;
line       = HS "# <[BYPASS]::"  selectors ">" rest ;
selectors  = selector { "::" selector } ;
selector   = "$" axis ":" ( value | "[" value { "," [ " " ] value } "]" ) ;
value      = "$" identifier ;
axis       = "kernels" | "checks" | "borrow" | "addr" | "mem" | "order" | "intr"
           | "priv" | "sched" | "mm" | "errors" | "target" | "host" | "secret" ;
rest       = EOL | " " { any character } EOL ;      (* free prose, no meaning *)
HS         = { " " | TAB } ;
```

| Rule | Statement |
| :--- | :--- |
| G-1 | the tag is alone on its line: only spaces or tabs precede `#` |
| G-2 | exactly one space follows `#`; no space inside `< >` except one optional space after a list comma |
| G-3 | `BYPASS`, axes and values are case sensitive |
| G-4 | text after `>` must start with a space; it is prose, kept byte for byte, never interpreted |
| G-5 | at least one selector is required; there is no default selector |
| G-6 | a closing tag repeats the selector text of its opening tag **byte for byte** (between `::` and `>`) |
| G-7 | there is no closing tag for the line form; `# </[BYPASS]::...>` is `E1-2404` |

### 2.2 Recognition (fail closed)

A typing error must never turn a region silently guarded or silently unguarded. The lexer therefore classifies every `#` comment that stands outside string literals, doc strings and `/? ?/` comments:

1. Take the text after the `#` characters and the following blanks. If it does not start with `<`, it is an ordinary comment. Prose that merely mentions the word is harmless.
2. It is a **candidate** if the bracket word (the text after `<` up to `::`, `>` or the end of the line), with blanks, `/`, `[`, `]`, `_` and `-` removed and ASCII letters lowered, contains `bypass`, or differs from `bypass` by one edit (insert, delete, substitute, transpose), or if the bracket contains `$kernels`.
3. A candidate that does not match Section 2.1 exactly is `E1-2400`. This covers `#<BYPASS`, `## <BYPASS`, `# < BYPASS`, `<Bypass`, `<BYPAS`, a missing `::`, a missing `>`.
4. A bracket word with any non-ASCII byte, or any bidirectional or zero width control character anywhere in a file that has a candidate, is `E1-2401`.
5. A line of the tag shape **inside** a block comment, a string or a doc string is inert and reported by the lint `bare_tag_inert`. This is how a region is disabled on purpose.

## 3. Scope, Nesting and Combination

### 3.1 Extent

| Form | Covers | Where it may stand |
| :--- | :--- | :--- |
| block | the whole statements, declarations or member declarations between the two tags | between statements of one block, or between declarations of one module or class body; both tags in the **same** brace block |
| line | everything after the tag to the end of **this source file** | between module level declarations only (`E1-2402` inside any brace block, because the region would cross braces) |

A tag inside parentheses, brackets, a literal group or a statement that continues over lines is `E1-2402`. A tag as a trailing comment after code is `E1-2402`.

### 3.2 Functions, modules, imports, macros

| Situation | Rule |
| :--- | :--- |
| function declared inside a region | a **bare function**: its whole body is bare, with the effective selectors of the declaration point |
| region inside a function body | only the enclosed statements are bare; the rest of the body stays guarded |
| lambda, nested function, closure written inside a region | bare |
| generic function | bareness is that of the **template text**; instantiating a guarded generic from bare code gives guarded code; instantiating a bare generic from guarded code gives a bare instance and counts as a boundary call (Section 8) |
| macro or decorator | expanded statements take the bareness of the macro **definition** text; argument tokens keep the bareness of the place where they were written; an expansion can never create or remove a tag (tags are comments; tag text built by a macro or by `$comptime` is `E1-2415`) |
| inlining | allowed; the instructions keep their bareness wherever they are placed |
| `$import`, `$use` | nothing crosses: an imported module is not affected by the line form of the importer, and the importer is not affected by the imported file |
| re-export, `$pub` | a bare function keeps its mark in the interface; importers see it as bare |
| types, constants, globals declared in a region | their layout and type checking are unchanged; only code that accesses them from a region is affected |

### 3.3 Nesting and combination

| Rule | Statement | Else |
| :--- | :--- | :--- |
| N-1 | block regions nest; the effective selector set is the **union**; an inner region can add, never remove, bareness | |
| N-2 | closing tags close in reverse order of opening | `E1-2405` |
| N-3 | depth at most 8 | `E1-2408` |
| N-4 | block regions may stand after a line form tag; they add selectors | |
| N-5 | a second line form tag adds selectors; it is accepted with the lint `bare_line_form` | |
| N-6 | the same axis twice in one tag, or the same value twice in one list | `E1-2407` |
| N-7 | `$kernels:$all` or `$kernels:$none` inside a list with another value | `E1-2407` |
| N-8 | `$kernels:$none` alone with no other axis than `$target` or `$host` (a region that bypasses nothing) | `E1-2407` |
| N-9 | two different `$target` selectors in nested regions with an empty intersection | `E1-2413` |
| N-10 | `$host` in nested regions: the higher level wins | |
| N-11 | `$order:[$program, $relaxed]` | `E1-2407` |
| N-12 | an inner region that adds nothing is accepted with the lint `bare_nested_redundant` | |

## 4. Selectors: All Modes

A **mode** of a region is the product of its form (Section 1), the gate of the build (Section 11), its selectors, the build target and the hosting level. The complete catalogue of values follows; each has a 64-bit word ([VBF doc Section 7](../platform/vbf/35-bare-metal-bypass-lowering.md#7-64-bit-word-assignments)).

| Dimension | Values |
| :--- | :--- |
| form (4) | block open and close; line to end of file; bare function (declared in a region); boundary call (`$unsafe` call from guarded code) |
| gate (5) | `refuse` (default), `report`, `check`, `shadow`, `permit` |
| `$kernels` | `$all`, `$none`, and 30 single selectors (Section 5); lists allowed |
| `$checks` | `$all`, `$bounds`, `$div0`, `$overflow`, `$shift`, `$align`, `$null`, `$init`, `$type`, `$assert`, `$stack`, `$unreachable` |
| `$borrow` | `$all`, `$move`, `$alias`, `$lifetime`, `$send_sync` |
| `$addr` | `$all`, `$raw`, `$phys`, `$identity`, `$mmu_off`, `$guard`, `$wx`, `$pkey` |
| `$mem` | `$all`, `$dram`, `$reg`, `$mmio`, `$pio`, `$dma`, `$rodata`, `$gpu_global`, `$gpu_shared`, `$gpu_local`, `$gpu_const`, `$gpu_param`, `$gpu_sreg`, `$gds`, `$host_pinned`, `$tpu_sram` |
| `$order` | `$program` (default), `$relaxed`, `$fenced` |
| `$intr` | `$all`, `$mask`, `$handler` |
| `$priv` | `$all`, `$sysreg`, `$inst`, `$asm` |
| `$sched` | `$all`, `$preempt`, `$hazard` |
| `$mm` | `$all`, `$gc`, `$drop`, `$zeroize` |
| `$errors` | `$all`, `$unwind`, `$trap` |
| `$secret` | `$expose` |
| `$target` | `$build` (default), `$cpu`, `$gpu`, `$accel`, `$x86_64`, `$aarch64`, `$riscv64`, `$wasm64`, `$ptx`, `$rocm`, `$xe`, `$metal`, `$tpu`, `$npu`; lists allowed |
| `$host` | `$any` (default), `$hosted`, `$driver`, `$ring0`, `$image`, `$firmware`, `$device`, `$device_phys` |

### 4.1 Two kinds of selector

| Kind | Axes | Meaning |
| :--- | :--- | :--- |
| **protection removal** | `$kernels`, `$checks`, `$borrow`, `$addr:$guard/$wx/$pkey`, `$sched`, `$mm`, `$errors`, `$secret` | the compiler stops inserting or enforcing that protection |
| **capability grant** | `$addr:$raw/$phys/$identity/$mmu_off`, `$mem`, `$intr`, `$priv` | the compiler stops refusing the operation; whether the operation **works** depends on the target and the hosting level (Section 10). A grant never creates a privilege |

`$target` is a filter: if the build target is not included, the build fails (`E1-2413`). The region is never compiled guarded as a fallback and never silently dropped; use the ordinary target conditional directives around the whole region, tags included, to keep per target variants.

`$host` is a requirement: the build level (`--bypass-level`) must reach it (`E1-2412`). `$any` computes the level from the operations used.

### 4.2 What `$kernels:$all` means

`$kernels:$all` is the owner's full bypass. It selects **every** kernel and implies `$checks:$all`, `$borrow:$all`, `$addr:$all`, `$mem:$all`, `$intr:$all`, `$priv:$all`, `$sched:$all`, `$mm:$all` and `$errors:$all`. It does **not** imply `$order:$relaxed`, `$order:$fenced` (these are choices, not protections) or `$secret:$expose` (default taken, question `Q-05`). The implied capability grants remain bounded by the hosting level.

### 4.3 Check, borrow and management values

| Selector | Switched off | VBF effect |
| :--- | :--- | :--- |
| `$checks:$bounds` | index and slice bounds | no `bounds`, no `trap.if oob` |
| `$checks:$div0` | divisor zero test; the hardware behaviour applies (x86-64 faults, AArch64 and RISC-V return a value, GPUs return an unspecified value) | no `trap.if div0` |
| `$checks:$overflow` | checked arithmetic; the result is the hardware two's complement result | wrapping operations |
| `$checks:$shift` | shift count test; the hardware masking applies | no `trap.if shift_range` |
| `$checks:$align` | alignment checks; misaligned access does what the hardware does | memory flag align `0` |
| `$checks:$null` | null tests; address zero is an address | |
| `$checks:$init` | definite initialization of locals; an unread value is whatever the register or memory holds (frozen: one arbitrary but stable value per variable) | explicit `freeze` of an undefined slot |
| `$checks:$type` | union tag and checked cast tests | |
| `$checks:$assert` | assertions and contracts are not evaluated | |
| `$checks:$stack` | stack probes and the depth limit | |
| `$checks:$unreachable` | the trap behind unreachable code; control runs into whatever follows | |
| `$borrow:*` | move, aliasing, lifetime and `Send`/`Sync` rules for raw pointer **and** reference expressions written in the region | no `noalias`, no `dereferenceable` |
| `$mm:$gc` | collector barriers and root registration; a collected object must not be kept only by a raw pointer | |
| `$mm:$drop` | automatic drop at scope end; nothing is released | |
| `$mm:$zeroize` | automatic wiping of buffers that are not secret typed | |
| `$errors:$unwind` | no unwinding through the region; `$try` inside the region is `E1-2416` | |
| `$errors:$trap` | the compiler inserts no trap block at all | |
| `$sched:$preempt` | no safepoint, yield or fuel point | |
| `$sched:$hazard` | no interlock between pipeline stages; the programmer orders them | |

## 5. Kernel Selectors

Selecting a kernel means: code in the region runs **without that kernel's mediation**. The compiler emits no hook of that kernel, an explicit use of its services from the region is `E1-2416`, and the protections the kernel provides are gone for the accesses of the region. Selecting a kernel does not stop or unload it: it keeps running and can still be broken by the region.

| Selector | Folder or dunder (canonical `0x03` word) | Mediation removed inside the region | Also implies |
| :--- | :--- | :--- | :--- |
| `$comp` | `__comp__` bank 0 (`0x03000501_00000001`) | compiler dunder directed rewrites: automatic fusion, vectorization and parallelization, instrumentation | |
| `$exec` | `__exec__` bank 1 (`0x03020511_00000101`) | scheduling, stealing, safepoints, tasks | `$sched:$preempt` |
| `$tc` | `__tc__` bank 2 (`0x03020521_00000201`) | traffic rings, admission, rate limits | |
| `$hw` | `__hw__` bank 3 (`0x03030531_00000301`) | processing unit mapping; the region uses the unit it is running on | |
| `$vm` | `__vm__` bank 4 (`0x03020541_00000401`) | interpreter and tier-up: the region is compiled ahead of time only | |
| `$dbg` | `__dbg__` bank 5 (`0x03020551_00000501`) | time travel recording, watchpoint instrumentation; line tables stay | |
| `$vmem` | `kernels/vmem` bank 6 (`0x03020561_00000601`) | logical addressing, tiers, residency, pinning checks, the free-only boundary guard, fault translation | `$addr:$raw`, `$addr:$guard`, `$addr:$pkey`, `$mm:$gc` |
| `$autograd` | `__autograd__` bank 7 (`0x03000571_00000701`) | tape recording and gradient hooks; the region is not differentiable | |
| `$nete` | `__nete__` bank 8 (`0x03020581_00000801`) | network engine; device rings are driven by hand | |
| `$dbe` | `__dbe__` bank 9 (`0x03020591_00000901`) | buffer pool and database engine services | |
| `$mk` | `__mk__` bank A (`0x030005A1_00000A01`) | build graph reuse: the object is never taken from or put into a shared build cache; no effect on instructions | |
| `$agce` | `__agce__` bank B (`0x030225B1_00000B01`) | extended engine AGCE mediation | |
| `$cachee` | `__cachee__` bank C (`0x030225C1_00000C01`) | cache engine memoization and arenas | |
| `$dsae` | `__dsae__` bank D (`0x030225D1_00000D01`) | extended engine DSAE pools | |
| `$maoe` | `__maoe__` bank E (`0x030225E1_00000E01`) | extended engine MAOE orchestration | |
| `$mesh` | `__mesh__` bank F (`0x030205F1_00000F01`) | mesh and distributed compute mediation | |
| `$pipeline` | `__pipeline__` (`0x03010511_00000103`) | the Ring-0 waitlist: no ordering, no engine commit, no dependency tracking | `$sched:$hazard` |
| `$vctrl` | `__vctrl__` (`0x03010511_00000104`) | placement decisions and signatures; the programmer chooses device, queue and residency | |
| `$vetragot` | `__vetragot__` (`0x03010561_0000060B`) | offset table indirection, replicas, epochs | `$addr:$raw` |
| `$vmmu` | `__vmmu__` kernel folder (no registered dunder) | the software translation unit and its checks; the **hardware** MMU is not touched by this selector | `$addr:$raw` |
| `$exec_sched` | `__exec_sched__` (`0x03020511_00000101`) | scheduler queues only | |
| `$exec_steal` | `__exec_steal__` (`0x03020511_00000102`) | work stealing only: the region does not migrate | |
| `$stackpointer` | `__stackpointer__` (`0x03010561_00000608`) | managed stack bookkeeping | `$checks:$stack` |
| `$addr_trans_table` | `__addr_trans_table__` (`0x03012561_00000609`) | logical to physical table consultation | `$addr:$raw` |
| `$addr_ref_table` | `__addr_ref_table__` (`0x03012561_0000060A`) | reference counts and handles | |
| `$vmem_core` | `vmem/core.vtra` | controller, protection, fault model | |
| `$vmem_store` | `vmem/store.vtra` | compressed and succinct forms: bytes are read as stored | |
| `$vmem_resilience` | `vmem/resilience.vtra` | software error correction, parity, scrubbing | |
| `$vmem_engine` | `vmem/engine.vtra` | typed access API, promotion, advice | |
| `$vmem_bridge` | `vmem/bridge.vtra` | mirroring of operations into the Ring-0 kernels | |

Dunder mention rules are unchanged: a bypass tag does **not** make an engine dunder nameable (`E0801`..`E0808` stay).

## 6. What Is Never Switched Off

| Never off | Why |
| :--- | :--- |
| lexing, parsing, name resolution, visibility, **static type checking**, secret typing | a region is Vetra code, not text pasted into a back end; casts are explicit |
| tag pairing and recognition (Section 2) | the escape hatch itself must be exact |
| the gate, the manifest, the build report, the audit record | Section 11 |
| the VBF record (feature bit and section `BARE`) and the loader decision | a consumer must be able to refuse |
| VBF structural verification: types, SSA, control flow, tables | malformed bytes are refused |
| the `$privilege` declaration and the call lattice | a tag changes code generation, not the privilege of a module (`E_PRIV_CALL` stays) |
| engine dunder protection | Section 5 |
| deterministic compilation | same input, same bytes |
| everything below the program: CPU privilege rings, hardware MMU, IOMMU, MPU and PMP locks, GPU MMU, hypervisor, system management mode, secure world, microcode, device firmware, the operating system when one is present | **software cannot switch these off by writing a comment** |
| "no compiler undefined behaviour" | the compiler never assumes a bare access is valid and never deletes code on that assumption (Section 9) |

## 7. What May Be Written Inside a Region

| Construct | In a region with `$kernels:$all` |
| :--- | :--- |
| scalar, aggregate and vector arithmetic, `$if`, `$while`, `$for`, `$match` | allowed |
| `*const T`, `*mut T`, dereference, pointer arithmetic, `as` casts between integers and pointers | allowed without a further `$unsafe` (the region is stronger than `$unsafe`) |
| `$asm` | allowed with `$priv:$asm`, target specific; makes the module non-portable (`E1-2425` for portable VBF) |
| fences and atomics | allowed; they are the only ordering tools |
| calls to bare functions of the same or a wider selector set | allowed |
| calls to guarded functions | `E1-2417` (they rely on the kernels and invariants that are off) |
| calls to `$extern` foreign functions | allowed; the foreign ABI rules apply |
| allocation by `$vmem` containers, `$list`, `$dict`, strings that grow, `$async`, `$await`, `$yld`, channels, locks of the runtime, `$panic` with unwinding | `E1-2416` when the owning kernel is bypassed |
| `$secret` typed values | `E1-2419` unless `$secret:$expose` |
| `$try`, `$defer` | `E1-2416` under `$errors:$unwind` |

With narrower selectors, only what those selectors cover changes: for example a `$checks:$bounds` region is otherwise ordinary guarded Vetra, may allocate and may call guarded functions. A call to a guarded function from a region is allowed when no selected kernel or `$borrow`, `$addr`, `$mm`, `$errors` or `$sched` value is active.

## 8. Guarded Callers and Data Crossing the Boundary

| Crossing | Rule |
| :--- | :--- |
| guarded code calls a bare function | the call must stand inside `$unsafe { }`, else `E1-2417`; the function type carries the mark `bare`, so a function pointer keeps it |
| guarded safe reference or `$vmem` object used in a region with `$vmem` bypassed | the compiler translates and **pins** it in guarded code before the region and unpins it after; inside, it is a raw address valid only for that extent |
| raw address kept after the region | its type stays `*const T` or `*mut T`; guarded code needs `$unsafe` to use it, and the pin is gone |
| raw address stored into a safe reference, slice, `$vmem` handle or collection | `E1-2418` |
| value produced in the region and read after it | scalars and plain aggregates: allowed; the compiler treats them as **unvalidated** (it re-checks bounds, tags and UTF-8 of anything it later indexes or interprets) |
| owned object passed into a region | the guarded owner still drops it afterwards; the region must not free it unless it was passed by move into a bare function |
| control flow | no `$ret`, `$break`, `$continue`, `$jmp` into a region; leaving a block region early by `$ret`, `$break` or `$continue` is allowed and runs the guarded exit sequence (unpin) first |
| error values | a bare function returns plain values; it cannot throw |
| faults | a fault inside a region is not turned into a Vetra trap or error; Section 10 says what the platform does |
| invariants | after the region, guarded code assumes the invariants again. If the region broke them (overwrote a length, a tag, an allocator header, a page table), later guarded code may fail anywhere. The region's author is responsible; no tool can restore this |

## 9. Memory and Concurrency Semantics

| Topic | Rule |
| :--- | :--- |
| model | a raw load or store is **one machine access** of the written width to the written address in the current address space of the executing unit |
| default `$order:$program` | accesses of a region are not removed, merged, split (except where the width is not native), widened, invented or reordered **against each other** by the compiler (volatile rules) |
| `$order:$relaxed` | the compiler may optimize as for a C program without strict aliasing; use volatile and fences for devices |
| `$order:$fenced` | additionally a full hardware fence at entry and exit |
| region boundary | always a **compiler** barrier: no code moves into or out of a region. It is **not** a hardware barrier unless `$fenced` |
| hardware reordering | the memory model of the target applies unchanged (x86-64 TSO, weak ordering on AArch64 and RISC-V, the PTX, AMD and Xe scoped models on GPUs) |
| aliasing | any two raw pointers may alias; no type based aliasing |
| invalid access | the result is what the hardware and the operating system do. The compiler never assumes it cannot happen |
| data races | not detected; a race on a plain access gives machine defined values, possibly torn; use `$atomic` and `$fence` |
| atomics | ordinary orderings `relaxed`, `acquire`, `release`, `acqrel`, `seqcst`; misaligned atomics are the programmer's risk under `$checks:$align` |
| caches and DMA | coherence with devices is manual: clean, invalidate and fence by `$asm` or target primitives |
| interrupts and signals | still delivered unless masked at a level that can mask them; a handler may observe half finished state |
| threads | other threads, tasks and devices continue to run; a region is not a critical section |
| GPU | all lanes of a warp or wave execute the region; divergence, barriers and scopes are the programmer's duty; a barrier inside divergent flow can hang the device |

## 10. Hosting Levels: What Physically Happens

**A user process cannot leave its address space.** A bypass tag removes Vetra's protections; it cannot remove the processor's.

| Level | Name | Really removed | Still in force | Physical memory | Translation off | Needs |
| :-: | :--- | :--- | :--- | :-: | :-: | :--- |
| H0 | hosted user process | all language and runtime checks, `$vmem` mediation | hardware MMU, privilege ring, operating system, signals; bad access ends in `SIGSEGV`, `SIGBUS` or a Windows access violation | no | no | nothing |
| H1 | hosted with device grants | as H0, plus direct device access through mappings the operating system grants (VFIO, UIO, `/dev/mem` where permitted, port access rights, huge pages) | MMU (device registers are still mapped pages), IOMMU for DMA, operating system | only granted windows, through a mapping | no | administrator grant |
| H2 | supervisor (ring 0, EL1, S mode) in a kernel or Vetra kernel | privilege refusals of privileged instructions; page tables, interrupt masks, system registers writable | paging (mandatory in x86-64 long mode), hypervisor second stage translation, IOMMU, PMP, firmware modes | through identity or direct mappings; under a hypervisor it is guest physical | AArch64 and RISC-V can switch their own stage off; x86-64 cannot | kernel build, signing where enforced |
| H3 | bare metal image (`$baremetal`, own page tables) | no operating system at all; the image owns tables, vectors and devices | CPU architecture rules, firmware modes above the image, hypervisor if any | yes, identity mapped | per architecture, as H2 | image build, boot loader |
| H4 | firmware or machine mode | translation off | PMP locked entries (RISC-V), secure world and monitor, microcode, management processors | yes, direct | AArch64 `SCTLR_ELx.M=0` (data accesses become device type, unaligned access faults); RISC-V M mode; **not x86-64 code**: long mode requires paging and Vetra has no real or protected mode target | firmware image, boot chain control |
| D0 | GPU kernel loaded through the vendor driver | language checks inside the kernel; raw offsets into the state spaces | GPU MMU and context isolation, driver and firmware, watchdog | no | no | device build |
| D1 | physical GPU memory without the driver | **not possible** from Vetra: vendor signed firmware and the kernel mode driver own it | | | | refused (`E1-2414`) |

Per target:

| Target | H0 | H1 | H2 | H3 | H4 | Notes |
| :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| x86-64 Linux, FreeBSD | yes | yes | yes (kernel code) | yes | **impossible** | `cli`, `mov cr`, `wrmsr` fault in H0; port I/O needs a grant |
| x86-64 Windows | yes | only through a signed driver | signed driver | yes | impossible | |
| macOS (arm64, x86-64) | yes (writable and executable memory only through the platform's JIT mapping) | restricted by system protection | not available to third parties on current systems | platform dependent, not a Vetra target | no | |
| AArch64 | yes | yes | yes | yes | yes | |
| RISC-V 64 | yes | yes | yes | yes | yes | |
| Wasm64 | language checks only | **impossible** | impossible | impossible | impossible | linear memory bounds are enforced by the host; `$addr:$phys/$mmu_off`, `$mem:$mmio/$pio` are `E1-2414` |
| PTX (NVIDIA) | D0 only | | | | | `.global`, `.shared`, `.local`, `.const`, `.param`, special registers; the driver compiler and GPU MMU remain; out of range access faults the context or corrupts own memory |
| ROCm (CDNA, RDNA) | D0 only | | | | | global, flat, scratch, LDS, GDS; address spaces per process |
| Xe, SPIR-V | D0 only | | | | | Level Zero physical addressing modes give raw **virtual** device addresses; Vulkan environments validate more |
| Metal | D0, partial | | | | | only the shading language address spaces; no inline machine code |
| TPU | **no bare mode** (`E1-2414`) | | | | | programs reach the device through a compiler that exposes no raw memory interface here |
| closed neural engines (`$npu`) | **no bare mode** (`E1-2414`) | | | | | |

Host code that drives a GPU (queues, DMA, doorbells) is CPU code and follows the CPU rows; touching device registers needs H1 or higher.

## 11. Hazards and the Gate

### 11.1 Hazards

| Hazard | What goes wrong | Answer (normative default) |
| :--- | :--- | :--- |
| one line silently disables all protection | a single comment in a diff changes a whole file | refused unless the build enables it and lists the file with its hash |
| missing or mistyped closing tag | the rest of the file becomes bare, or nothing does | unclosed and mismatched tags are errors; there is no implicit close for the block form |
| the line form covers code added later | appended functions become bare without being reviewed | the manifest pins the file hash; every report lists the covered line range |
| typo in the opening tag | code silently guarded (programmer believes it is bare) or silently bare | candidates that do not match exactly are errors (Section 2.2) |
| older compiler ignores the comment | silently guarded; or, worse, a reader trusts a protection claim | `BM-070`; a build that needs bare code should assert it with `--bypass=permit`, which old compilers reject as an unknown flag |
| dependency adds a tag | supply chain removes protection in your process | tags in dependencies are never honoured unless the **root** manifest lists the exact file and hash |
| merge or rebase | tags separated from the code they covered; duplicated line form | pairing rules, hash pinning, `check` gate in review |
| translated foreign code | a comment in Python, Ruby and so on that looks like a tag | translators must rewrite every candidate comment to `# foreign-comment: ...` (which is not a candidate); translated files are never honoured unless listed with origin `translated` |
| generated, evaluated and runtime compiled text (`$eval`, VNDI, interpreter, REPL, JIT of strings, `$comptime` generated source) | attacker supplied text turns protections off | never honoured; a candidate there is `E1-2415` |
| formatter or tool moves comments | a region grows or shrinks | tools treat tags as statements (compilation doc Section 7) |
| confusable and bidirectional characters | the reviewer sees something else than the compiler | `E1-2401` |
| secrets | wiping and constant time lost around raw code | secrets need the separate `$secret:$expose` |
| corrupted invariants | failures far from the cause | Section 8; keep regions small, one function each, with a safe wrapper |

### 11.2 The gate

| Gate | Flag | Effect on a valid tag |
| :--- | :--- | :--- |
| refuse (**default**) | `--bypass=refuse` | error `E1-2409`; there is no silent guarded fallback |
| report | `--bypass=report` | lists all regions of all files, then fails |
| check | `--bypass=check` | full analysis of the regions against the manifest if given; emits nothing |
| shadow | `--bypass=shadow` | test builds: language checks that can still be made are kept, the artifact is marked, section `BARE` is written, loaders treat it as bare |
| permit | `--bypass=permit --bypass-level=L --bypass-manifest=F` | bare code is emitted for listed files only |

`permit` needs all three. No environment variable, configuration file of a user, `$compiler` directive, `@cfg`, dependency build script or source comment can set or raise them. The profiles `$hardened` and any strict constant time mode refuse (`E1-2421`). `release` and `$baremetal` accept `permit` like `dev`. The manifest format is in the compilation doc Section 6.

Every build that meets a tag prints one report line per region (file, first and last line, form, selectors, target, level, gate), writes an audit record, and for an emitted module sets the VBF feature bit `BARE` and section `BARE`. Loaders refuse such modules unless told to accept that exact module.

## 12. Diagnostics

Enum `BareError`, proposed slot `E1-2400`..`E1-2439` (namespace 1, **PENDING** registry rows). The 64-bit error word is `0x00000001_00000000 + number`, for example `E1-2400` = `0x00000001_00000960`; the full list with words is in the VBF doc Section 7.4.

| Code | Name | Raised when |
| :--- | :--- | :--- |
| `E1-2400` | `ERR_BARE_TAG_MALFORMED` | a comment looks like a bypass tag and does not match the grammar |
| `E1-2401` | `ERR_BARE_TAG_LOOKALIKE` | non-ASCII, confusable or bidirectional characters in or around a tag |
| `E1-2402` | `ERR_BARE_TAG_POSITION` | tag not alone on its line, inside a group, or line form not at module level |
| `E1-2403` | `ERR_BARE_TAG_UNCLOSED` | block form opened and not closed in the same block |
| `E1-2404` | `ERR_BARE_TAG_STRAY_CLOSE` | closing tag with nothing open, or a closing tag for a line form |
| `E1-2405` | `ERR_BARE_TAG_MISMATCH` | closing selector text differs, wrong order, or crossing a brace |
| `E1-2406` | `ERR_BARE_SELECTOR_UNKNOWN` | unknown axis or value |
| `E1-2407` | `ERR_BARE_SELECTOR_CONFLICT` | duplicate, redundant or contradictory selectors |
| `E1-2408` | `ERR_BARE_NEST_LIMIT` | more than 8 nested regions |
| `E1-2409` | `ERR_BARE_REFUSED` | a valid tag while the gate is refuse or report |
| `E1-2410` | `ERR_BARE_NOT_LISTED` | file not listed in the manifest |
| `E1-2411` | `ERR_BARE_MANIFEST_INVALID` | manifest malformed, hash mismatch, ceiling exceeded or expired |
| `E1-2412` | `ERR_BARE_LEVEL_EXCEEDED` | operation or $host selector above the build level |
| `E1-2413` | `ERR_BARE_TARGET_MISMATCH` | $target selector does not include the build target |
| `E1-2414` | `ERR_BARE_TARGET_UNSUPPORTED` | target has no bare mode |
| `E1-2415` | `ERR_BARE_UNTRUSTED_ORIGIN` | tag in a dependency, translated, generated, evaluated or macro produced text |
| `E1-2416` | `ERR_BARE_FORBIDDEN_CONSTRUCT` | construct that needs a bypassed kernel |
| `E1-2417` | `ERR_BARE_CALL_BOUNDARY` | call not allowed across the boundary |
| `E1-2418` | `ERR_BARE_VALUE_ESCAPE` | raw value used as a safe reference or $vmem object |
| `E1-2419` | `ERR_BARE_SECRET` | secret typed value enters without $secret:$expose |
| `E1-2420` | `ERR_BARE_PRIVILEGED_INSTRUCTION` | privileged instruction at a hosted level |
| `E1-2421` | `ERR_BARE_PROFILE` | profile forbids bypass |
| `E1-2422` | `ERR_BARE_VERIFY` | section BARE or feature bit 20 inconsistent |
| `E1-2423` | `ERR_BARE_LOAD_DENIED` | loader policy refuses the module |
| `E1-2424` | `ERR_BARE_RECOVERY_MISMATCH` | recovered tags differ from section BARE |
| `E1-2425` | `ERR_BARE_PORTABLE_ASM` | assembly block cannot be written into portable VBF |

Lints (warnings): `bare_tag_inert`, `bare_line_form` (every line form, and a repeated one), `bare_nested_redundant`, `bare_large_region` (more than 200 lines), `bare_public` (a `$pub` bare function), `bare_no_wrapper` (a bare function called from many guarded places).

## 13. Worked Examples

All are DESIGN examples; none compiles to bare code today. Their 64-bit words are listed in the VBF doc Section 8.

### 13.1 CPU, hosted (H0): a summing loop without checks

```vetra
$fn: sum_raw(*const int64 base, uint64 count) -> int64 {
    $var: int64 total <- 0;
    $var: uint64 i <- 0;
    # <BYPASS::$kernels:$all::$target:$x86_64::$host:$hosted>
    $while (i < count) {
        total <- total + *(base + i);
        i <- i + 1;
    }
    # </BYPASS::$kernels:$all::$target:$x86_64::$host:$hosted>
    $ret total;
}
```

What happens: no bounds, overflow or translation code in the loop; a wrong `count` reads other memory of the **same process** until a page fault ends it. Physical memory is not reachable. The local `total` leaves the region as a plain scalar.

### 13.2 Firmware image (H4, AArch64): line form

```vetra
$privilege: ring0;

# <[BYPASS]::$kernels:$all::$target:$aarch64::$host:$firmware> everything below runs with translation off
$const: uint64 uart_data <- 0x09000000;

$fn: uart_put(uint8 c) -> void {
    $var: *mut uint32 reg <- uart_data as *mut uint32;
    *reg <- c as uint32;
}
```

`0x09000000` is the PL011 data register of the QEMU `virt` machine, an example only. The tag does not switch the MMU off by itself: it requires an image whose start code runs this module with translation off. In a hosted build the same file fails with `E1-2412`.

### 13.3 GPU kernel (D0, PTX): clearing shared memory

```vetra
$fn: clear_shared(*mut uint32 cells, uint32 n) -> void {
    # <BYPASS::$kernels:$all::$target:$ptx::$host:$device>
    $var: uint32 i <- 0;
    $while (i < n) {
        *(cells + i) <- 0;
        i <- i + 1;
    }
    # </BYPASS::$kernels:$all::$target:$ptx::$host:$device>
}
```

`cells` is a pointer into the shared state space of the work group (the device entry and space annotations follow the GPU back end conventions, unchanged here). The store becomes a plain shared space store without bounds guard. The GPU MMU and the driver stay.

### 13.4 A narrow region (preferred style)

```vetra
$fn: dot(*const float32 a, *const float32 b, uint64 n) -> float32 {
    $var: float32 s <- 0.0;
    # <BYPASS::$checks:[$bounds, $overflow]>
    $var: uint64 i <- 0;
    $while (i < n) {
        $unsafe {
            s <- s + *(a + i) * *(b + i);
        }
        i <- i + 1;
    }
    # </BYPASS::$checks:[$bounds, $overflow]>
    $ret s;
}
```

Only two checks are off; `$unsafe` is still needed for raw pointers because no `$addr` or `$kernels` value that grants them is selected.

### 13.5 Rejected inputs

| Input | Diagnostic |
| :--- | :--- |
| `#<BYPASS::$kernels:$all>` | `E1-2400` |
| `# <BYPAS::$kernels:$all>` | `E1-2400` |
| `x <- 1; # <BYPASS::$kernels:$all>` | `E1-2402` |
| line form inside a function body | `E1-2402` |
| open with `$kernels:$all`, close with `$kernels:$vmem` | `E1-2405` |
| `# <BYPASS::$kernels:[$all, $vmem]>` | `E1-2407` |
| any valid tag without `--bypass=permit` | `E1-2409` |

## 14. Verification, Audit, Testing and Requirement Ledger

### 14.1 Verification and audit

| Layer | Obligation |
| :--- | :--- |
| front end | recognition, pairing, selector, boundary and gate rules; region table in VIR |
| VIR verifier | region marks on instructions are consistent; no motion across boundaries; no check removed outside a region |
| code audit | the emitted code outside regions is identical to a build of the same file with the tags disabled (differential test) |
| VBF verifier | check 20 (VBF doc Section 5) |
| loader | refuse by default; accept by exact `core_hash` |
| audit record | `*.bare-audit.vcf` next to the artifact: path, source hash, manifest hash, region rows, gate, level, target, `core_hash`; signed where the build signs |
| review | `--bypass=report` runs in continuous integration; a change of the report is a review item |

### 14.2 Test plan

| Suite | Content |
| :--- | :--- |
| recognition | every row of 13.5; one-edit mutations of both forms (all must be errors or ordinary comments, never accepted); tags in strings and block comments; confusables; bidirectional controls; CRLF, BOM, tabs |
| fuzz | random comment text: the classifier never accepts a text outside the grammar |
| pairing | nesting to depth 8 and 9; crossing braces; line form after block form |
| gate | each flag combination; unlisted file; wrong hash; dependency tag; translated tag; evaluated tag |
| code generation | differential outside-region equality; guard presence per selector; volatile order under `$program` |
| boundary | pin and unpin on every exit path; value revalidation |
| VBF | section round trip; feature bit; every refusal of check 20; old reader refuses |
| DCVBF | byte for byte comment recovery at fidelity 0, 1 and 2; mismatch refusal |
| hosted faults | wild access in a child process ends by signal, parent unaffected |
| images and devices | H3 and H4 under an emulator; D0 on real devices; **SKIP**, not pass, where unavailable |

### 14.3 Requirement ledger

All rows: status OPEN.

| Id | Requirement | Verified by |
| :--- | :--- | :--- |
| BM-001 | accept exactly the grammar of 2.1 | recognition |
| BM-002 | every non-matching candidate is an error | recognition, fuzz |
| BM-003 | confusable and bidirectional characters are errors | recognition |
| BM-004 | tags in strings and block comments are inert and linted | recognition |
| BM-010 | block form pairs byte for byte in one brace block | pairing |
| BM-011 | line form at module level only, to end of file | pairing |
| BM-012 | union nesting, depth 8, conflict rules N-1 to N-12 | pairing |
| BM-013 | scope rules of 3.2 (functions, generics, macros, imports) | code generation |
| BM-020 | every selector of Section 4 parsed, with its word | recognition |
| BM-021 | `$kernels:$all` implication set of 4.2 exactly | code generation |
| BM-022 | kernel selector effects and implications of Section 5 | code generation |
| BM-023 | the items of Section 6 are never affected | code generation, differential |
| BM-024 | forbidden constructs and call rules of Section 7 | boundary |
| BM-030 | boundary rules of Section 8, including pin, unpin and revalidation | boundary |
| BM-040 | ordering and no-UB-assumption rules of Section 9 | code generation |
| BM-050 | hosting level computed and enforced; impossible modes refused per target | gate |
| BM-060 | default gate refuses; permit needs flag, level and manifest | gate |
| BM-061 | dependencies, translated and evaluated text never honoured unless listed; evaluated text never | gate |
| BM-062 | report lines and audit record for every region | gate |
| BM-063 | `$hardened` refuses | gate |
| BM-070 | until bare code generation exists, the compiler rejects every candidate instead of ignoring it | recognition |
| BM-080 | VBF feature bit, section and verifier check 20; loaders fail closed | VBF |
| BM-081 | DCVBF recovers every tag comment byte for byte or refuses | DCVBF |
| BM-090 | formatter and tools keep tags attached to the same statements | formatter |
| BM-091 | translators neutralize foreign candidates | gate |

## 15. Defaults Taken and Open Questions

Each default is in force until the owner decides otherwise.

| Id | Question for the owner | Default taken |
| :--- | :--- | :--- |
| Q-01 | Should a bare tag work with no flag at all, as the comment alone suggests? | No: refused unless `--bypass=permit`, level and manifest |
| Q-02 | Does the line form's "to the end" mean end of file, of enclosing block, or of program? | end of the source file; module level only |
| Q-03 | May dependencies carry honoured tags? | only if the root manifest lists file and hash |
| Q-04 | Are further selector axes beyond `$kernels` wanted? | yes, as in Section 4 |
| Q-05 | Does `$kernels:$all` expose `$secret` values? | no; `$secret:$expose` is separate |
| Q-06 | May guarded code call a bare function without `$unsafe`? | no |
| Q-07 | May bare code call guarded code under full bypass? | no |
| Q-08 | Default ordering of bare accesses? | `$program` (volatile rules), not C optimization |
| Q-09 | Is a trailing or inline tag allowed? | no |
| Q-10 | Must the closing tag repeat the selectors exactly? | yes |
| Q-11 | May `$hardened` builds use bypass with extra approval? | no |
| Q-12 | Source types for physical, port, DMA and GPU space pointers, or only `*const T`/`*mut T`? | only the existing raw pointer types; the finer types exist as lowering words |
| Q-13 | Should x86-64 get a real or protected mode target to reach unpaged execution? | no |
| Q-14 | Accept the new VBF section kind `22`, feature bit `20`, word sub-domain `0x0004`, slot `E1-2400`? | assigned here, pending registry rows |
| Q-15 | May the VVM interpreter or JIT ever run bare modules? | no: ahead of time compiled code only |
| Q-16 | Should `$unsafe` code become expressible as a bare region and vice versa? | no: `$unsafe` keeps its meaning; bypass is strictly stronger |

## 16. Cross-Links

[`directives-and-build-profiles.md`](directives-and-build-profiles.md) · [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md) · [`imports-and-exports.md`](imports-and-exports.md) · [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) · [`../engines/memory-safety.md`](../engines/memory-safety.md) · [`../engines/execution-engine.md`](../engines/execution-engine.md) · [`../engines/process-and-hardware-control.md`](../engines/process-and-hardware-control.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md) · [`../engines/translational-engine.md`](../engines/translational-engine.md) · [`../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)

## ADDENDUM (add-only): CLASSIFIER SHARED WITH THE SYNC TAG (DESIGN)

Amends Section 2.2: a comment that matches the sync tag grammar exactly is **not** a bypass candidate, although its bracket contains `$kernels`. A near miss that contains `$kernels` stays an error. "Tag items" and "candidates" in the bypass recovery rules count bypass tags only. Combined use: [`sync-regions.md`](sync-regions.md) Sections 2.2 and 13.
