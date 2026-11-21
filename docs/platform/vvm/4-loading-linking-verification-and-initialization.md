# VVM LOADING, LINKING, VERIFICATION & INITIALIZATION

- **NOTE**: This file defines the lifecycle that turns bytes into a running program: **load** (parse the container), **verify** (the 13 checks), **link** (resolve functions, constants, globals, natives), **initialize** (arena, data image, globals, entry frame) and **start**. It is the analogue of the JVM's loading, linking (verification, preparation, resolution) and initialization phases. Normative sources: `docs/.vetra/platform/vvm/interpreter/spec/verifier.md`, `spec/verifier_messages.tbl`, `spec/machine.md`, and [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 20.
- **NOTE (status marks)**: **IMPLEMENTED** (integer profile, single module) / **DESIGN** (multi-module, caching, signatures, sessions) / **PLATFORM**.
- **NOTE**: image layout is in [`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md); opcodes in [`3-instruction-set-reference.md`](3-instruction-set-reference.md).

# 0. VBF-BASED TIERS (ASYNC, LAZY)

**Decision (default).** The VVM executes VBF function records: tier zero is the VBF interpreter (`vbf_exec`), tier one the baseline JIT (`jit_baseline`), tier two the optimizing JIT (`jit_opt`); loader maps the function index and decodes/verifies functions lazily on first call; the verifier runs per function (async task keyed by function hash) and a function is executable only after its verify task completes. Tiers, OSR, deopt and thresholds: [interpreter-engine](../../engines/interpreter-engine.md) section 0; executor and code cache: [execution-engine](../../engines/execution-engine.md) section 0. Launcher flags `--jit` and `--tierup` are unchanged in meaning and defaults but now act on VBF; add-only flags: `--jit-tier={zero,one,two,auto}` [`auto`], `--async-compile` [`on`], `--compile-threads` [cores minus one], `--eager-load` [`off`]. The whole run (load, verify, compile, tier-up, tasks) is async on the VVM scheduler.


## 0.1 Loader, verifier, interpreter and JIT hand-offs

```text
 Source/VBF ──> [Loader] ──> [VBF Verifier] ──> [Interpreter]   (always the first executor)
                  class-loader      │                 ▲
                  role              │ dashed          │ dashed
                                    ▼                 ┆
                                  [JIT] ┄┄┄┄┄┄┄┄┄┄┄┄┄┘
   verifier -> JIT (dashed): verified VBF, hot-candidate hints, profile data
   JIT -> interpreter (dashed): compiled code installed into the interpreter's function dispatch table,
        entered on the next call or by on-stack replacement; a guard failure deoptimizes back to the interpreter
   everything is async: compile queue, install, deopt notifications
```

The loader plays the class-loader role (read, header, policy, link, initialize; `vetra/platform/vvm/loader`); the verifier checks each function (`vetra/platform/vvm/verifier`); only a verified function is executable. After a function verifies, its record is published to the JIT through the async protocol of `platform/vbf/async_pipeline` (body: argc, nregs, instruction words); the JIT polls the pipe by uid (`vetra/platform/vvm/jit/handoff`): ready queues it, pending retries, poisoned or cancelled is refused with `ERR_JIT_POISONED` or `ERR_JIT_CANCELLED`. Module list, dispatch table and deopt: [doc 5](5-execution-engine-interpreter-and-tiered-jit.md) sections 0.1 to 0.7.

## Table of Contents

0. [VBF-BASED TIERS (ASYNC, LAZY)](#0-vbf-based-tiers-async-lazy)
1. [Phases at a Glance](#1-phases-at-a-glance)
2. [Loading](#2-loading)
3. [The Verifier: 13 Checks](#3-the-verifier-13-checks)
4. [Check Details](#4-check-details)
5. [The Kind Lattice and Typestate](#5-the-kind-lattice-and-typestate)
6. [Failure Reporting](#6-failure-reporting)
7. [Linking](#7-linking)
8. [Initialization](#8-initialization)
9. [Entry, Arguments and Exit](#9-entry-arguments-and-exit)
10. [Caching and Cost](#10-caching-and-cost)
11. [Multi-Module Loading and Class-Loader Analogue (Design)](#11-multi-module-loading-and-class-loader-analogue-design)
12. [Redefinition and Unloading (Design)](#12-redefinition-and-unloading-design)
13. [Fuzzing and Reject Corpus](#13-fuzzing-and-reject-corpus)
14. [Cross-Links](#14-cross-links)

---

# 1. Phases at a Glance

| Phase | Input | Output | Fails with | JVM analogue |
| :--- | :--- | :--- | :--- | :--- |
| Load | bytes | module object (structure parsed) | header failures | class loading |
| Verify | module | verified module | one of 13 checks | bytecode verification |
| Link | verified module, host table | resolved function table, constant pool, native table | native descriptor mismatch | preparation and resolution |
| Initialize | linked module | arena with DATA image, globals, entry frame | allocation failure | `<clinit>` and VM start |
| Run | entry frame | exit status or trap | trap | execution |

**Rule**: nothing unverified is ever loaded for execution. `vmtool run` verifies first; a rejection prints the payload line and exits with status 65.

---

# 2. Loading

## 2.1 What loading does

1. Read the file (a read failure is status 66 in the tool).
2. Parse the 128-byte header, then the section table.
3. Validate structure (Section 4.1) enough to index the sections safely.
4. Build in-memory views of each section (function table, constants, globals, `STRTAB`, per-function tables).

Loading never executes code and never trusts an offset before it has been range-checked.

## 2.2 Trust boundaries

| Source of bytes | Trust | Treatment |
| :--- | :--- | :--- |
| produced by the VDK compiler in the same session | verified once like any other | full verification (the verifier is cheap) |
| read from disk | untrusted | full verification |
| received over a network or from another tenant | untrusted | full verification; `SIGNED` additionally requires the signature chain (DESIGN) |
| produced by `$inptrexec` in a session | verified once per code object | cached by content hash (DESIGN) |

**Distributed computing**: an image received from another host arrives in the unified value container ([`../vbf/28-transport-over-the-value-container.md`](../vbf/28-transport-over-the-value-container.md)): sealed or encrypted frames, frame addresses, the VBF reader hashes and the verifier at the canonical level are checked by the transport receiver (`vdk_pipeline_receive`) before the loader sees the bytes; the loader then treats the image like one read from disk.

**Sealed input (design, code sealing set)**: when a sealing scope is on, bytes that arrive as a sealed container or as a `.vmar` with `SIGNED` pass the seal checks first: framing, suite, signature, trust, revocation and rollback (public checks, in process), then, for encrypted containers, wrap opening and decryption inside the seal agent. Only the verified, decrypted image is handed to the 13 checks below, which are unchanged. "Nothing unverified is ever loaded for execution" therefore gains a stage in front of the existing phases; it does not replace any. The verified-module cache of Section 10 keys on the **plaintext** content hash and is never persisted in clear for sealed code. See [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Sections 2 and 5.

---

# 3. The Verifier: 13 Checks

`vc_verify` runs 13 checks **in order** and stops at the first failure. Checks 1 to 6 run over all functions one after the other, 7 to 13 likewise: one check at a time over the whole module.

| # | Check | What is checked |
| :-: | :--- | :--- |
| 1 | `header` | magic, sizes, section table, alignment, bounds, `file_size`, `isa_rev`, flags, reserved bytes, required sections, CRC of each section, both digests, `SIGNED`, function table (ids, names, code ranges, alignment, order, flags, `nret`) |
| 2 | `profile` | `profile_mask` non-empty and within the built profiles; every opcode belongs to a profile in the mask |
| 3 | `opcode` | opcode defined and not internal-only; `ILLEGAL` only in padding; instruction fits the function; `WIDE` well formed; unused fields zero; selectors in range; padding words `NOP` or `ILLEGAL` |
| 4 | `regbounds` | every register operand below `nregs`; scratch register not written; call windows fit (`W + max(argc, nret) <= nregs`); requested results do not exceed the callee's; `RET` operands match `nret` |
| 5 | `branch` | jump targets inside the function and on instruction starts; back-edge targets are `OSR_ENTRY`; no fall-through off the end; call targets exist |
| 6 | `consts` | pool and globals structure; kinds against the profile mask; `DATA` ranges; NUL termination; native descriptors against the host table; indices of `LOAD_CONST`, `CALL_NATIVE`, `LOAD_GLOBAL` and caches |
| 7 | `typestate` | forward dataflow over basic blocks (Section 5) |
| 8 | `refmap` | the `REFMAP` records equal the bitmaps recomputed at every safepoint |
| 9 | `ownmove` | a register moved with `MOVE ..., 1` is not read before it is written again (may-be-moved set, union at joins) |
| 10 | `stack` | at most 255 registers without `WIDE`; `argc <= nregs`; call window plus callee frame within 65535; no call window overlapping an address-taken register |
| 11 | `exc` | table inside the section; at most 4096 entries; ranges within the function and on instruction starts; handlers outside their range; kinds `0..2`; sorted by start then end descending; properly nested; depth fields equal the nesting |
| 12 | `native` | every `CALL_NATIVE`'s capability class is granted by the session (`--caps`, default all) |
| 13 | `osr` | each `OSR_ENTRY` has exactly one record; header pc and loop id match; ids unique; live registers in range and with the kind the typestate has there |

The engine document lists nine rule groups (opcode validity, register bounds, branch targets, constant pool, type state, `$own`/`$move` discipline, stack depth, exception/defer tables, hash integrity); the implementation splits them into the 13 ordered checks above and adds `profile`, `refmap`, `native` and `osr`.

---

# 4. Check Details

## 4.1 Check 1: header

| Group | Failures reported (names from the message table) |
| :--- | :--- |
| size and magic | file shorter than the header; bad magic; `header_size` not 128 |
| section table | `section_count` above 16; table extends past the file; `file_size` mismatch; kind out of range; kinds not ascending; offset not aligned; section outside the file or overlapping |
| revision and flags | `isa_rev` newer than the verifier; `isa_rev` zero; reserved bytes not zero; undefined flag bits |
| required sections | `CODE` missing; `FUNCS` missing |
| integrity | section CRC mismatch; `code_sha256` mismatch; `content_sha256` mismatch; `SIGNED` set but no signature verifier |
| sizes | `CODE` size not a multiple of 4; `FUNCS` size not a multiple of 48; module has no functions |
| function table | entry not a function; function id differs from its position; name not a valid `STRTAB` entry; code range outside `CODE`; empty function; function longer than 1,048,576 words; start not 16-byte aligned; functions overlap or are out of order; undefined function flags; `nret` above 2 |

## 4.2 Check 2: profile

Empty mask, mask needing a profile this build lacks, opcode of a profile missing from the mask.

## 4.3 Check 3: opcode

| Failure | Meaning |
| :--- | :--- |
| reserved opcode / internal-only opcode | byte not in the table or a quickened form in a container |
| `ILLEGAL` inside a function body | allowed only in padding |
| truncated instruction | extends past the end of the function |
| `WIDE` problems | bad prefix word, `WIDE` followed by `WIDE`, `WIDE` before a non-widenable opcode, extension word with non-zero top byte, `WIDE` in a function without `USES_WIDE`, high byte set for a field that is not a register |
| unused field not zero | any field marked `-` or `X` |
| selector out of range | trap reason `1..11`; memory access kind `0..8`; `EXT_I64` kind `0..5`; `MOVE` flag `0` or `1` |
| `XCALL` | flags not zero; result count above 2 |
| padding | a code word outside every function that is not `NOP` or `ILLEGAL` |

## 4.4 Check 4: regbounds

Register out of bounds; scratch register used; call window does not fit the frame; call asks for more results than the callee returns; `RET` operands do not match the function result count.

## 4.5 Check 5: branch

Target outside the function; target not an instruction start (for example into a `WIDE` pair); back-edge target not an `OSR_ENTRY`; the last instruction falls off the end; call target is not a function.

## 4.6 Check 6: consts

| Group | Failures |
| :--- | :--- |
| pool | size not a multiple of 16; undefined kind; kind needs a profile the mask lacks; `DATA` range outside the section; string not NUL terminated; native id unknown; native `argc`, `nret` or capability class disagree with the host table; index out of range; constant kind does not match the consuming opcode |
| globals | size not a multiple of 32; undefined kind; initializer outside `DATA`; index out of range; name not a valid `STRTAB` entry |
| caches | inline-cache index out of range |

## 4.7 Check 7: typestate

Failures: read of a register that is not defined on every path; register holds different kinds on different paths; register kind does not match the opcode; `LEA_REG` without `ADDR_TAKEN_REGS`; more than 8192 blocks; budget `blocks * nregs > 8,388,608`.

## 4.8 Checks 8 to 13

| Check | Failures |
| :--- | :--- |
| `refmap` | index outside the section; function has safepoints but no record list; truncated list; count differs from the number of safepoints; record not at the safepoint pc; bitmap differs from the recomputed reference registers |
| `ownmove` | register used after `$move` |
| `stack` | frame needs more than 255 registers without `WIDE`; `argc` above `nregs`; window plus callee frame above 65535; window overlaps an address-taken register |
| `exc` | index outside the section; truncated table; too many entries; range outside the function; range or handler not at an instruction start; undefined entry kind; ranges not properly nested; depth does not match nesting; entries not sorted; handler inside its own range |
| `native` | native call needs a capability the session does not grant |
| `osr` | index outside the section; truncated; too many records; `OSR_ENTRY` without record; duplicate loop id; header pc is not an `OSR_ENTRY` with that loop id; live register out of bounds; live kind disagrees with the typestate |

---

# 5. The Kind Lattice and Typestate

## 5.1 Kinds and join

Kinds: `BOT` 0, `I64` 1, `F64` 2, `REF` 3, `HANDLE` 4, `UNIT` 5, `TOP` 6. Join rule: equal kinds stay; anything joined with `BOT` is `BOT`; two different kinds give `TOP`.

This **differs from the design text**, which orders `BOT` below the concrete kinds. With that order a register assigned on only one path would join to an integer and be readable, which is unsound. In the implementation `BOT` means "undefined on some path" and absorbs. The chain length per register is three, so the worklist terminates.

## 5.2 Transfer rules

| Event | Effect |
| :--- | :--- |
| function entry | `v0..argc-1` are `I64`, the rest `BOT`; address-taken registers (operands of `LEA_REG`) are pinned `I64` everywhere |
| read of a register | requires kind `I64` in this profile (other kinds are reachable only in other profiles) |
| call | `W..` becomes `BOT`, then `W..W+nret-1` become `I64` |
| unreachable code | decoded and bounds-checked but not type-checked; its recomputed reference bitmaps are zero |
| basic-block join | per-register join as above |

## 5.3 Reference bitmaps

At every safepoint the verifier recomputes a bitmap (one bit per register, set for kind `REF`, state *before* the instruction) and requires the `REFMAP` record to equal it. Precise roots at safepoints are what collectors, OSR and deoptimization rely on. In the integer profile all bitmaps are zero.

## 5.4 Deopt and OSR maps

The integer profile needs only the OSR map and the safepoint bitmap. The scope-descriptor encoding for compiled tiers (deopt ids, virtual objects, location kinds) is not needed by the interpreter and is left to the compiled tiers (DESIGN; see [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md)).

---

# 6. Failure Reporting

## 6.1 Payload format

One line:

```text
<check>: fn=<name or -> pc=<word index in the function> <text>[ <argument>]
```

`<check>` is one of `header profile opcode regbounds branch consts typestate refmap ownmove stack exc native osr`. The argument is appended as decimal (`d`), hexadecimal with `0x` (`x`) or not at all, according to the message row. The message texts are stable; 149 reject cases compare them exactly.

## 6.2 Mapping to the error registry

The verifier reports the registry value `ERR_INTERP_BYTECODE_VERIFY` (`E9467`, `InterpError`) with the payload above; no per-message code exists and none is invented. The CLI maps a rejection to status 65 in `vmtool`; the platform launcher maps it per [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md).

## 6.3 Example payloads (shape only)

| Situation | Payload shape |
| :--- | :--- |
| truncated file | `header: fn=- pc=0 the file is shorter than the 128-byte header` |
| register out of bounds | `regbounds: fn=<name> pc=<n> register out of bounds <v>` |
| branch into a `WIDE` pair | `branch: fn=<name> pc=<n> branch target is not an instruction start <target>` |

---

# 7. Linking

## 7.1 What linking resolves

| Item | Resolution |
| :--- | :--- |
| `CALL_DIRECT` target | function index into `FUNCS`; already range-checked by `branch` |
| Constants | pool index to value; strings to arena addresses inside the `DATA` image |
| Globals | table index to arena address (16-byte aligned, after `DATA`) |
| Natives | descriptor id to the host's native table entry; class, `argc`, `nret` compared |
| Inline caches | `ic_count` slots per function allocated (DESIGN) |

## 7.2 Eager versus lazy

The implemented machine links eagerly, because the module is closed. Design text for sessions allows lazy resolution of cross-module references on first use (analogue of lazy class resolution) with the same failure model: a failed resolution is an `InterpError`, never a crash.

## 7.3 Host table agreement

The host exposes a native table (id, capability class, `argc`, `nret`). Verification step `consts` compares every native constant to it; a module built for a host with more natives fails on a host with fewer. See [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md).

---

# 8. Initialization

## 8.1 Steps

| Step | Action |
| :-: | :--- |
| 1 | allocate the arena (default 128 MiB; `--arena-mb`; the header `arena_hint` is a hint) zero-filled, never executable |
| 2 | copy `DATA` to arena offset 0 and mark `[0, rodata)` read-only |
| 3 | lay out globals after `DATA`, 16-byte aligned; initialised globals copy from `DATA`, zero globals stay zero |
| 4 | place the heap (bump allocator behind the `mmap` native) after the globals |
| 5 | reserve the register stack at the top of the arena (default 32 MiB; `--stack-mb`) and create the control stack (`--max-frames`, default 1,000,000) |
| 6 | push the entry frame: `ret_pc = 0`; pass `(argc, argv)` in `v0`, `v1` when the entry takes them |
| 7 | set counters to zero; install the trace hook and step hook if requested |

## 8.2 Initialization order and static initializers

The integer profile has no separate "static initializer" phase: globals are data-initialized. A language-level `$static` with a non-constant initializer is lowered by the compiler into code that the entry function (or a module initializer function it calls first) runs; the VVM itself knows no `<clinit>` equivalent. Design for the object profile: a module may name an initializer function (PENDING CONVENTION R6-VVM-12) that the loader calls once, in dependency order, before the entry function.

## 8.3 Memory limits

| Limit | Default | Option | Failure |
| :--- | :--- | :--- | :--- |
| arena | 128 MiB | `--arena-mb` | initialization failure (status 67) |
| register stack | 32 MiB | `--stack-mb` | `stack_depth` trap at run time |
| frames | 1,000,000 | `--max-frames` | `stack_depth` trap |
| steps | unlimited | `--max-steps` | `fuel` trap |

---

# 9. Entry, Arguments and Exit

| Item | Rule |
| :--- | :--- |
| Entry function | `entry_fn_id` in the header |
| Arguments | `(argc, argv)` in `v0`, `v1` when the entry takes them; `argv[0]` is the container path (`--argv0` overrides it); the strings live in the arena |
| Exit status | low 8 bits of the entry's result; a void entry exits 0 |
| `exit` native | ends the program with the given code (capability class `exit`) |
| After a trap | status 1 and `vetra: runtime trap (<reason>)` on standard error; `--diag` adds `trap=<name> fn=<function> pc=<word> op=<MNEMONIC> step=<n>[ line=<n>]` |

---

# 10. Caching and Cost

| Item | Value | Status |
| :--- | :--- | :-: |
| verifier throughput (design target) | `50-100 MB/s`, below `10 ms` for a typical `1 MiB` module | DESIGN target |
| cache key | module content hash plus ISA revision | DESIGN |
| cache location | `$tier5_storage` verification cache | DESIGN |
| per-function verifier limits | 1,048,576 words, 8192 blocks, `8,388,608` block-register cells | IMPLEMENTED |

A cached verification result is valid only for the same `content_sha256`, the same `isa_rev` and the same verifier build; a verifier fix invalidates the cache.

**See also (VBF)**: the verifier of the portable VBF module reuses the structure of these checks (ordered, first failure wins, payload with check name, function and position) and the registry entry `ERR_INTERP_BYTECODE_VERIFY`; the mapping of each of the 13 checks is in [`../vbf/13-verifier-rules-and-errors.md`](../vbf/13-verifier-rules-and-errors.md) Section 4.5 (VBF 2.0 replaces the name check by the import identity check `ident`: imports are linked by the `core_hash` of the imported module and export ordinals, [`../vbf/16-libraries-modules-and-linking.md`](../vbf/16-libraries-modules-and-linking.md) Section 4, not by name). A `.vmar` produced by VM lowering is verified again by the checks here.

---

# 11. Multi-Module Loading and Class-Loader Analogue (Design)

The Java class-loader hierarchy (bootstrap, platform, application) has a Vetra counterpart only in design:

| Java | VVM design | Status |
| :--- | :--- | :-: |
| bootstrap loader (core classes) | VRE-provided standard modules, pre-verified | PENDING CONVENTION (R6-VVM-04) |
| application loader, class path | module path owned by the VRE | PENDING CONVENTION (R6-VVM-04) |
| delegation model | not defined; modules are resolved by name from the module path | PENDING CONVENTION (R6-VVM-04) |
| custom loaders | not provided: no user-visible loader objects; `Session::load_module` is the only dynamic entry | DESIGN |
| isolation of loaders | `task_namespace_id` tenants of `$vmem`; sessions share no bindings unless a channel connects them | DESIGN |

---

# 12. Redefinition and Unloading (Design)

Sessions (REPL) permit redefinition. The VVM rules, from the interpreter document:

| Redefinition | Behaviour |
| :--- | :--- |
| `$fn` with the same signature | body replaced; compiled callers reach it after the entry-cell swap; inlined copies invalidated |
| `$fn` with a different signature | new overload; callers unchanged |
| layout change of `$struct`, `$cls`, `$enum` | type epoch bumped; existing instances keep the old layout and are tagged `legacy` unless a migration function is registered |
| `$const` | cannot be redefined |

Running activations of the old definition continue with the old code until return; the code is retained until the sweeper proves no references. There is no class unloading in the Java sense: a module is released when its session closes.

---

# 13. Fuzzing and Reject Corpus

| Mechanism | Detail |
| :--- | :--- |
| `vmtool fuzz f seed count [steps]` | mutation fuzzing of the verifier; accepted mutants run for `steps` (default 2000) with files denied; prints counters |
| reject corpus | 149 cases in `tests/platform/vvm/interpreter/verifier/reject` compare the payload text exactly |
| deliberate corruption | `.corrupt crc KIND`, `.corrupt codesha`, `.corrupt contentsha` and `vmtool rehash` build integrity cases |
| design | `$fuzz: "bytecode_verifier"` over `.vmar` bytes in the testing engine |

An accepted mutant must never crash the host or escape the arena: that is the verifier soundness property, tested by running accepted mutants.

---

# 14. Cross-Links

[`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md) · [`3-instruction-set-reference.md`](3-instruction-set-reference.md) · [`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md) · [`13-conformance-and-testing.md`](13-conformance-and-testing.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md)
