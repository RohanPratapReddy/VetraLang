# VVM: VBF EXECUTOR, EXECUTION MODES AND TIERING

- **NOTE**: Status **DESIGN** (this file is the specification; the executor package `vetra/platform/vvm/vbf_interpreter` and the mode toggle are specified here before they are built; the status of each part is in Section 17). Owner decision (final): a **hybrid of two paths, selectable per program**. Path A is a real VBF executor: a VM path where VBF (source, front end, VBF) is run directly by an interpreter, with tiering (hot functions compiled by the existing lowering and used as the JIT). Path B is the existing native path: VBF, `vdk/lowering`, a native ELF, no VM at run time. The mode is chosen by a field of the format and can be overridden by the launcher, so that large applications go directly to native and later versions can drop the VM for them. The same VBF gives identical results in every mode.
- **NOTE (relation to other files)**: this file supersedes nothing; it adds to [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) (tiers, thresholds, W^X cache, deoptimization), [`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md) (image header), [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md) (flags), [`36-function-addresses-and-callable-transport.md`](36-function-addresses-and-callable-transport.md) (indirect calls) and [`../vdk/16-seed-matrix-and-lowering-dictionary.md`](../vdk/16-seed-matrix-and-lowering-dictionary.md) / [`../vdk/17-bootstrap-chain-state.md`](../vdk/17-bootstrap-chain-state.md) (the lowering and the chain). Operation semantics are those of [`../vbf/6-operation-set.md`](../vbf/6-operation-set.md), [`../vbf/27-atomic-and-vector-operations.md`](../vbf/27-atomic-and-vector-operations.md) and [`../vbf/29-float-math-number-theory-and-complex-operations.md`](../vbf/29-float-math-number-theory-and-complex-operations.md); this file adds none.
- **NOTE (error codes)**: lowering refusals keep `E9344`..`E9349`; verifier errors keep the VBF verifier codes; traps keep the registered trap codes of [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md). The only new codes are the launcher and policy refusals of Section 11, registered once in the registry namespace of the module `vvm/vbf_interpreter` (`ERR_VBFX_*`); no number is reserved by this text.
- **NOTE (numbers)**: every threshold in this file is a **default of a table** (Section 8), not a constant of code. Every performance figure is either a documented **target** (guidance) or a **measured** number tagged with the host and the date; a target is never reported as a measurement.

## Table of Contents

1. [The two paths and the four modes](#1-the-two-paths-and-the-four-modes)
2. [Where the mode lives: the format fields](#2-where-the-mode-lives-the-format-fields)
3. [Launcher flags and resolution order](#3-launcher-flags-and-resolution-order)
4. [The `auto` policy](#4-the-auto-policy)
5. [Decision table for large applications](#5-decision-table-for-large-applications)
6. [Equivalence rule](#6-equivalence-rule)
7. [What may differ](#7-what-may-differ)
8. [Policy and tier thresholds as data](#8-policy-and-tier-thresholds-as-data)
9. [Tier-up, tier-down and the calling-convention bridge](#9-tier-up-tier-down-and-the-calling-convention-bridge)
10. [Deoptimization and fallback when lowering refuses](#10-deoptimization-and-fallback-when-lowering-refuses)
11. [Refusals and diagnostics](#11-refusals-and-diagnostics)
12. [Streaming start](#12-streaming-start)
13. [Debugger hook interface](#13-debugger-hook-interface)
14. [Benchmark gate](#14-benchmark-gate)
15. [Compatibility and versioning](#15-compatibility-and-versioning)
16. [Worked examples](#16-worked-examples)
17. [Status and open points](#17-status-and-open-points)
18. [Cross-Links](#18-cross-links)

---

# 1. The two paths and the four modes

```text
 source ──> front end ──> VBF ──┬──> [Loader] ──> [Verifier] ──> [VBF executor: interpreter]  ──┐   path A
                                │                      │               ▲   ┆ hot function      │
                                │                      │ dashed        ┆   ▼                   │ same results
                                │                      └──────> [tier-up controller] ──> lowering ──> W^X cache
                                │                                                              │
                                └──> [vdk lowering, whole program, ahead of time] ──> native ELF ┴─> run directly   path B
```

| Mode | Path | What runs | VM at run time | Tiering |
| :--- | :-: | :--- | :-: | :--- |
| `interpret` | A | every function in the VBF interpreter | yes | none (the code cache is never created) |
| `tiered` | A | the interpreter first; hot functions compiled by the lowering and installed in the dispatch table | yes | counters, tier-up, fallback (Sections 9 and 10) |
| `native` | B | the whole program lowered ahead of time to one ELF and run directly | no | not applicable |
| `auto` | A or B | a policy resolves `auto` to one of the three modes before execution starts (Section 4) | as resolved | as resolved |

Rules:

1. `auto` is a request, never a run mode: the launcher resolves it exactly once, before the first instruction, and records the resolved mode (`--diag` prints `exec_mode=<resolved> requested=<requested> reason=<row>`).
2. A mode is a property of **one run** of one program. The same image can be run in different modes on different days with identical results (Section 6).
3. `native` is whole-program: there is no per-function native mixing. Mixed native and interpreted execution inside one process is the job of `tiered` only.
4. `interpret` and `tiered` need the VBF module (or an image that carries it); `native` needs the module and a target for which the lowering exists (today x86_64 Linux; aarch64 and riscv64 are encoded only and cannot run, so `native` on them is refused and `auto` never resolves to it there).

---

# 2. Where the mode lives: the format fields

The mode is carried by **two** places that carry the same meaning; the launcher reads whichever the program ships in. Both are optional; a program without either is mode `auto`. Existing images and modules stay valid and byte identical.

| Place | Field | Encoding | In content hash |
| :--- | :--- | :--- | :-: |
| VMAR header ([`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md) Section 2) | `exec_mode` at offset `100`, 1 byte (part of the reserved word at `100..103`); offset `101` `exec_profile` 1 byte (Section 4); offsets `102` and `103` stay reserved zero | `0` absent (equals `auto`), `1` `interpret`, `2` `tiered`, `3` `native`, `4` `auto` written explicitly; other values refused | yes (bytes `96..111` enter `content_sha256`), so the mode cannot be changed without invalidating a signed image |
| VBF module ([`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) Section 5) | optional non-core section kind **44** `XMOD`: payload `version (u8) = 1`, `mode (u8)` as above, `profile (u8)`, `reserved (u8) = 0`, then the optional hint rows below | **no**: not in `core_hash` (module identity does not change with the mode); in `full_hash` | no (core), yes (full) |

`XMOD` hint rows (optional, repeatable, keyed by function uid): `hot` (the function is declared hot from the start: tier-up candidate at call one), `cold` (never compiled; remains interpreted in `tiered`), `no_native` (the function must stay interpreted; makes the program ineligible for `native`, Section 4 row 2). Hotness hints complement the `PROF` section; where both exist `XMOD` wins for the three tags above and `PROF` supplies the numeric profile.

Rules:

1. **Absent equals `auto`.** Neither field present, or `exec_mode = 0`, or `XMOD` absent: `auto`.
2. When a VMAR image embeds a VBF module that also has `XMOD`, the VMAR header field wins (the image is the deployable unit); a disagreement is not an error, it is reported by `--diag`.
3. The field is **a request of the producer**, resolved against launcher flags and the policy (Section 3); it never widens capabilities and never skips verification.
4. A loader of the earlier VMAR revision rejects a non-zero reserved byte (its documented fail-closed rule); therefore a producer writes a non-zero `exec_mode` only on request (`vbf_pack --exec-mode=`) and the image revision is advanced as in Section 15. A VBF reader of revision 2.3 skips the unknown optional kind 44 by the existing minor-version rule.
5. The producer chooses the mode **per program**; the toolchain flag is `--exec-mode=<mode>` of `vetra build` and `vbf_pack` (set the field) and does not change the code generated.

---

# 3. Launcher flags and resolution order

Style as [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md) Section 5; all PLATFORM status.

| Option | Default | Meaning |
| :--- | :--- | :--- |
| `--exec-mode=interpret\|tiered\|native\|auto` | the format field, else `auto` | overrides the mode of the image or module; both `--exec-mode=V` and `--exec-mode V` forms |
| `--native-cache=DIR` | `$VETRA_CACHE_DIR/native` | where ahead-of-time ELF files are kept (keyed by `core_hash`, target id, lowering version); `native` builds when the key is missing |
| `--native-build=on\|off` | `on` | `off`: `native` runs only a cached or shipped ELF and refuses (Section 11) when none exists |
| `--exec-policy=PATH` | built-in table | replaces the policy table of Section 8 (trusted launchers only) |
| `--exec-fallback=on\|off` | `on` | `on`: an explicitly requested `native` that the lowering refuses at build time (E9345) is run as `tiered` and the fallback is reported; `off`: refusal with the lowering error and exit 2 |

Existing flags keep their meaning. Interplay:

| Flag | `interpret` | `tiered` | `native` |
| :--- | :--- | :--- | :--- |
| `--jit`, `--jit-tier`, `--tierup`, `--osr`, `--async-compile`, `--compile-threads` | `--jit` is forced `off` | honoured | ignored |
| `--max-steps`, `--trace`, `--counters`, `--poison`, `--replay-steps` | honoured | honoured and force the interpreter for the functions concerned (doc 5 Section 0.4) | refused, `--exec-mode=native` with one of them is `ERR_VBFX_NATIVE_NO_DEBUG` (exit 2); under `auto` such a flag resolves the mode to `tiered` or `interpret` |
| `--arena-mb`, `--stack-mb`, `--max-frames`, `--caps` | honoured | honoured | arena and stack become the process limits of the ELF; `--caps` is enforced by the generated system-call bindings; `--max-frames` maps to the stack limit |
| `--mode=ast\|bytecode\|baseline\|tiered` | compatibility spelling: `--mode=bytecode` equals `--exec-mode=interpret`, `--mode=tiered` equals `--exec-mode=tiered`; `--exec-mode` wins when both are given | | |

Resolution order (extends doc 12 Section 11): explicit `--exec-mode`, then `VVM_EXEC_MODE`, then the image header field, then the VBF `XMOD` section, then `auto` (the policy). Environment `VVM_EXEC_MODE` and `VVM_EXEC_POLICY` are honoured by trusted launchers only (as `VVM_OPTS`) and never relax a mode fixed by the embedder.

---

# 4. The `auto` policy

`auto` is a pure function of a **fact record** and a **table**; it has no side effects and no run-time feedback (so the same input always resolves to the same mode). Implemented in one Vetra module with tables (`vbf_interpreter/policy`), tested as a table of vectors.

Facts: `code_bytes` (sum of function body sizes), `function_count`, `op_family_mask` (which operation families occur: float math, number theory, complex, vector, atomics, domain ops), `native_blockers` (count of operations the lowering refuses for the target, from the lowering's op table; Section 10), `hot_hints` (count of `hot` rows), `declared_profile` (`exec_profile` byte: `0` unspecified, `1` `startup` (short-lived tool: favour start-up latency), `2` `throughput` (long-running: favour steady state), `3` `interactive` (REPL, debugger-likely)), `target_native` (the target can run lowered code), `debug_flags` (any flag of the second row of the interplay table), `cache_hit` (a native ELF for this key exists).

Rows are evaluated in order; the first match decides.

| # | Condition | Resolved mode | Reason tag |
| :-: | :--- | :-: | :--- |
| 1 | `debug_flags` set, or `declared_profile = interactive` | `interpret` | `debug` |
| 2 | `target_native` is false, or `native_blockers > 0`, or a `no_native` hint exists | `tiered` if the target can run lowered code for at least one function, else `interpret` | `no_native` |
| 3 | `cache_hit` and `code_bytes >= small_code_bytes` | `native` | `cached` |
| 4 | `code_bytes >= large_code_bytes` or `function_count >= large_function_count` | `native` | `large` |
| 5 | `declared_profile = throughput` and `code_bytes >= small_code_bytes` | `native` | `profile` |
| 6 | `declared_profile = startup` and `code_bytes < large_code_bytes` | `interpret` | `startup` |
| 7 | `code_bytes < small_code_bytes` and `function_count < small_function_count` and `hot_hints = 0` | `interpret` | `small` |
| 8 | otherwise | `tiered` | `default` |

Defaults (the table, Section 8): `small_code_bytes` 16384, `small_function_count` 64, `large_code_bytes` 1048576, `large_function_count` 2000. `native` produced by rows 3 to 5 is a **resolved** mode: if the ahead-of-time build then fails (E9345 or any lowering error) the launcher runs `tiered` regardless of `--exec-fallback` (the user did not ask for `native`) and reports `fallback=tiered reason=lowering <code>`. `--exec-fallback` governs only an **explicit** `native` request.

---

# 5. Decision table for large applications

Large applications go **directly to native** by default; the VM path is not paid for. The thresholds are configurable (Section 8) and can be set per organisation by `--exec-policy`.

| Application shape | Default mode | Why | Future |
| :--- | :--- | :--- | :--- |
| a tool of a few functions, run once | `interpret` | start-up latency: no compile, no cache | stays |
| a service or tool of tens to hundreds of functions, mixed hot and cold | `tiered` | hot loops compiled on demand, the rest never compiled | stays |
| `code_bytes >= large_code_bytes` or `function_count >= large_function_count` | `native` | whole-program ahead-of-time code, no interpreter, no profile warm-up; one build amortised by the native cache | later versions drop the VM for these programs: the launcher then runs the cached ELF without loading the executor |
| declared `throughput` and not small | `native` | steady-state speed | same |
| anything the lowering cannot lower for the target | `tiered` or `interpret` | correctness first (Section 10) | shrinks as the lowering grows |
| debugging, stepping, tracing, `--max-steps` | `interpret` | native has no stepping (Section 7) | stays |

Dropping the VM for large programs is a **launcher** change only: the format field is already `native` or absent, so no image needs rewriting.

---

# 6. Equivalence rule

For one verified VBF module, one set of program arguments, one environment and one set of input bytes, **every mode** (`interpret`, `tiered`, `native`, and `tiered` at any threshold including 1 and infinity) produces:

| Observable | Rule |
| :--- | :--- |
| standard output bytes | identical |
| standard error bytes | identical, including the text of trap messages |
| exit status | identical (low eight bits of the entry result; a trap gives the trap status of doc 12 Section 12) |
| traps | the same trap at the same operation: integer division by zero, signed overflow where the operation traps, shift range, bounds, alignment, null, `unreachable`, stack depth, registered error code and message |
| the order of side effects | identical: loads, stores, host calls and traps occur in program order; a trap stops the run before later side effects |
| floating point | IEEE-754 results bit identical for the operations the VBF defines as exact (`+ - * / sqrt`, casts, comparisons, `fma` when defined fused); for the extension math functions the **accuracy class** of the operation (docs/platform/vbf/29) is the contract: an implementation may differ in the last bits only inside the documented class and only where the document states the class; a program compared across modes must use one implementation per operation in all modes (the interpreter and the lowering call the same kernel, or the lowering refuses the operation and the function stays interpreted, Section 10) |
| memory | the same guest layout rules (alignment, endianness, data section read-only) |
| non-determinism | clocks, process identifiers and random bytes may differ run to run in every mode as in any one mode; they do not differ **between** modes beyond that |

The rule is enforced by the conformance corpus of Section 14 (mode matrix) and by two derived checks: a `tiered` run with the tier-up threshold at 1 (everything compiled that can be) and a run with the threshold at infinity (nothing compiled) must both equal `interpret`.

A function that behaves differently in two modes is a **defect of the mode that disagrees with the VBF operation specification** (the interpreter is not the reference: the operation text is). The independent oracle (the bootstrap compiler used by the lowering tests) breaks ties for programs the oracle compiles.

---

# 7. What may differ

| Item | Differs how |
| :--- | :--- |
| speed and latency | by design: start-up latency, warm-up curve, steady state (Section 14) |
| memory footprint | the executor, the value arrays and the code cache cost memory that `native` does not |
| debug capability | `native` has **no stepping, no breakpoints, no trace, no step budget, no counters, no checkpoint of interpreter state**; `interpret` has all; `tiered` has them for interpreted functions and forces a function to the interpreter when a breakpoint or step is requested (doc 5 Section 0.6) |
| `--max-steps` | counted per interpreted operation; compiled functions in `tiered` do not consume fuel (so a fuel-limited run stays `interpret`, Section 3) |
| diagnostics | `--diag` fields `fn=`, `pc=`, `step=` exist only where the interpreter ran; a trap from native code reports the function name and the VBF operation index mapped from the machine-code address when the ELF carries the map, else only the trap message |
| stack depth limit | the guest stack limit is the same number in `interpret` and `tiered` (frames of the value array, `--max-frames`); in `native` the limit is the process stack size mapped from `--stack-mb`; exceeding it is the trap `stack_depth` in all modes (the generated entry installs the same guard) |
| addresses | pointer **values** (not their use) may differ between modes; programs that print an address are not conforming |
| function addresses | `faddr` values are meaningful in one process only (doc 36 Section 1) and differ per mode |

---

# 8. Policy and tier thresholds as data

All numbers live in one table file read by the policy module and by the tier-up controller: `vetra/platform/vvm/launcher/exec_policy.tbl` (key, value, unit, comment; one row per line). A launcher with `--exec-policy=PATH` reads another file of the same shape; a missing or malformed key falls back to the built-in default and is reported by `--diag`.

| Key | Default | Meaning |
| :--- | :-: | :--- |
| `small_code_bytes` | 16384 | below this a module is small (rows 3, 5, 7) |
| `small_function_count` | 64 | below this a module is small (row 7) |
| `large_code_bytes` | 1048576 | at or above this a module is large (rows 4, 6) |
| `large_function_count` | 2000 | at or above this a module is large (row 4) |
| `tier_call_threshold` | 200 | calls before a function is a tier-up candidate (`tiered`) |
| `tier_loop_threshold` | 2000 | loop back edges before a function is a candidate (counted per function, entry-driven: Section 9) |
| `tier_hot_hint_threshold` | 1 | calls for a `hot` hinted function |
| `tier_queue_max` | 256 | bounded compile queue length |
| `tier_code_cache_bytes` | 8388608 | executable cache bound (the `--code-cache-mb` flag, when given, overrides) |
| `tier_fail_limit` | 1 | refusals of one function before it is pinned to the interpreter (Section 10) |
| `tier_deopt_limit` | 3 | deoptimizations of one function before it is pinned (doc 5 Section 0.5, storm rule) |
| `native_build_timeout_seconds` | 600 | ahead-of-time build limit before the `tiered` fallback |

The existing flags `--tierup=T1:T2` and `--jit-tier` keep their documented spelling; for the VBF executor `T1` overrides `tier_call_threshold` and `T2` overrides `tier_loop_threshold`. The older defaults of doc 5 (10, 1000, 10000) belong to the earlier JIT model; the executor defaults are the table's.

---

# 9. Tier-up, tier-down and the calling-convention bridge

**Counters.** Per function: `calls` and `back_edges` (counted at a branch to a block that dominates the branch, i.e. a loop header edge, precomputed at decode). Counters cost one increment and one compare against the function's next threshold, kept in the function's decoded record; with no tiering (`interpret`) the counters are not compiled into the dispatch (a separate decoded form).

**Tier-up controller** (mode `tiered` only):

1. A function becomes a **candidate** when `calls >= tier_call_threshold`, or `back_edges >= tier_loop_threshold` at its next entry, or it carries a `hot` hint and `calls >= tier_hot_hint_threshold`. A `cold` hinted function is never a candidate.
2. The candidate is queued (bounded, hottest first, duplicates dropped). The compile worker (synchronous in the deterministic mode, a worker in the async mode) calls the lowering on **that function and its direct callees' stubs** (Section 9.1), producing x86-64 machine code.
3. Install uses the existing jit package: code is written into a read-write mapping, then `mprotect` to read-execute; write plus execute is refused by `jit_wx_check`; the dispatch cell is published entry first, kind last.
4. The next **call** of the function reads the cell and enters machine code. A loop already running in the interpreter is **not** replaced mid-loop (no OSR in this version): a function entered once and looping forever stays interpreted until it returns. Loop-heavy single-call programs therefore tier up only through callees; this is listed as the main limitation (Section 17).

**Native to interpreter transitions happen only at function entry.** Compiled code never hands a running activation to the interpreter. A call from compiled code to a function whose cell is the interpreter stub enters the interpreter through the **entry bridge**; a guard failure (none exists in the first version: compiled code speculates on nothing) would have to be raised at entry too.

## 9.1 The calling-convention bridge

| Direction | Mechanism |
| :--- | :--- |
| interpreter to native | the interpreter reads the callee's cell, loads the arguments from its value array into a **marshalling record** (one 64-bit slot per argument; aggregates by pointer into guest memory exactly as the native ABI helpers of the lowering take them), calls the **entry thunk** of the compiled function (a lowered stub with the lowering's calling convention: arguments in registers and stack per the target ABI, result in the result register or the aggregate pointer), and stores the result into the destination value slot; traps raised inside native code return through a **trap exit** that records the code and unwinds to the interpreter loop |
| native to interpreter | the lowering emits, for each function that is not compiled and is called from compiled code, a **bridge stub** that stores the arguments into a marshalling record and calls the interpreter's re-entry point `vbfx_enter(function_id, record)`; the result comes back in the same record |
| native to native | direct call, unchanged |
| indirect calls (`call.ind`) | the function address is a guest function index (doc 36); the interpreter resolves the cell; compiled code resolves through the dispatch table (an indirect call through the cell); a value that is not a function address is the trap `bad_function_address` in all modes |
| host calls | both paths reach the same system-call bridge through the native interface (doc 8): the interpreter calls the bridge functions, compiled code calls the same entry points; arguments are checked identically |

The guest memory is **one arena** shared by both executors (compiled code addresses it with the same base register convention as the AOT lowering); there is no copy at the boundary.

---

# 10. Deoptimization and fallback when lowering refuses

The lowering refuses operations it cannot lower with the registered error E9345 (`operation not lowered: <mnemonic>`, other E9344..E9349 for unsupported types or targets); the current list is in `docs/.vetra/platform/vdk/lowering/GAPS.md`: `mul.wide` of 64 bit operands, `tailcall`, `invoke`, `resume`, `iconst.wide`, `layout.*`, `target.query`, `assume.range`, domain operations, the checked float forms, and the float math, number theory and complex extension operations.

| Situation | Behaviour |
| :--- | :--- |
| `tiered`, a candidate function contains such an operation | the controller records the refusal (`tier_fail_limit` reached: the function is **pinned to the interpreter**, never queued again), the cell stays the interpreter stub, execution is **unaffected**; one event `tier_refused fn=<id> code=E9345 op=<mnemonic>` is available to `--diag` and `--counters` |
| `native`, explicit, the whole program contains a refused operation | the ahead-of-time build fails with the lowering error; `--exec-fallback=on` runs `tiered` and reports; `off` exits 2 with the error text |
| `auto` | the policy never resolves to `native` when `native_blockers > 0` (Section 4 row 2); `native_blockers` comes from scanning the module with the lowering's operation table (the same table the lowering uses) |
| compiled code needs a feature the interpreter provides (the stack-depth guard, the `--caps` check) | the lowering links the same checks; no deoptimization is needed |

There is **no speculative optimization** in this version, so no guard failure and no state rebuild: a function is either interpreted or compiled from its verified VBF, with the same semantics. The doc 5 deoptimization reasons `GUARD_ARG` and `STORM` are for the later optimizing tier; `DEBUGGER` and `INVALIDATED` apply: when a debugger attaches, the cells of the affected functions are switched to the interpreter stub (tier-down) and running compiled activations finish with the old code (doc 5 Section 16 rule 7).

**Tier-down** happens on: debugger attach for the function, `INVALIDATED` (cache eviction or a version change), and `tier_deopt_limit`. A tier-down never changes results.

---

# 11. Refusals and diagnostics

| Situation | Result |
| :--- | :--- |
| unknown `--exec-mode` value or format field value | `ERR_VBFX_BAD_MODE`, exit 2 (flag) or load refusal (field) |
| `native` with a debug flag | `ERR_VBFX_NATIVE_NO_DEBUG`, exit 2 |
| `native` with `--native-build=off` and no cached ELF | `ERR_VBFX_NO_NATIVE_IMAGE`, exit 66 |
| `native` on a target without a lowering that can run | `ERR_VBFX_NATIVE_TARGET`, exit 2 (under `auto` never raised) |
| lowering refusal of an explicit `native`, `--exec-fallback=off` | the lowering code (E9345 ...), exit 2 |
| a malformed `exec_policy.tbl` key | not an error: default used, reported by `--diag` |
| verification failure | the verifier code (all modes verify before execution; there is no mode that skips it) |

`--diag` prints one line `exec_mode=<resolved> requested=<mode> reason=<tag> source=<flag|env|header|section|policy>` and, at exit, per-mode facts (`tiered`: functions compiled, refused, installed bytes).

---

# 12. Streaming start

The executor begins when the **closure of the entry function** (the entry function and everything it can call directly, transitively; indirect-call targets are loaded on first use) is verified, not when the module is complete: the async pipeline by function of [`../vbf/25-streaming-merge-and-async-pipeline.md`](../vbf/25-streaming-merge-and-async-pipeline.md) delivers function records; a call to a function whose record is not yet verified waits on its verify task (doc 5 Section 0.1). A verification failure of a function that has not run yet surfaces at its first call as the verifier error and stops the run with that status (the same status as verifying before running, with the output already produced by earlier code: this is the one place where **streaming start** differs observably from verify-then-run, and it is why the launcher default (the launcher default; `--stream` opts into streaming start) verifies the whole module first). Modes `native` verifies the whole module before lowering. Equivalence (Section 6) is stated for verified modules.

---

# 13. Debugger hook interface

The interpreter exposes **hooks that cost nothing when none is attached**. The mechanism: the decoded function has two instruction loops selected once per run (not per instruction): the plain loop and the hooked loop (a generated copy that calls the hook table before each instruction, around each call and return, and at each trap). With no debugger attached only the plain loop exists in the dispatch path; attaching switches the **next function entry** to the hooked decoded form (tier-down for compiled functions, Section 10). Hook points (the contract for the debugger agent):

| Hook | When | Arguments |
| :--- | :--- | :--- |
| `on_instruction` | before each instruction | function id, block, instruction index, the frame's value array view |
| `on_call` / `on_return` | around each call (direct, indirect, host) | callee id or host name, argument values, result |
| `on_trap` | when a trap is raised, before unwinding | trap code, function id, instruction index |
| `on_load_store` | before a memory operation (watchpoints) | address, size, direction |
| `on_tier_event` | tier-up, refusal, install, tier-down | function id, event |

Hooks may request: continue, step, pause, abort. The debugger design itself is not part of this file.

---

# 14. Benchmark gate

A small suite of programs is run in **all modes**; ratios are recorded; the gate script (`tests/platform/vvm/vbf_interpreter/bench_gate.sh`, POSIX sh) prints the table.

| Program class | Name in the suite | What it stresses |
| :--- | :--- | :--- |
| loop-heavy | `bench_loop_sum`, `bench_loop_nested` | dispatch cost per instruction, integer arithmetic |
| call-heavy | `bench_call_fib`, `bench_call_chain` | call overhead, frame setup, tier-up of a callee |
| float math | `bench_float_poly`, `bench_float_math` | float arithmetic and the extension math functions |
| container and string | `bench_container_fill`, `bench_string_scan` | memory operations, bounds checks, gep |
| callable | `bench_callable_dispatch` | `faddr`, `call.ind` |

Method: pinned core when available, the median of at least 15 runs of the **whole process** (start-up included) and of a second measure with a larger problem size (steady state), the difference giving start-up cost; the deterministic mode counts executed VBF operations. Output: per program and mode the median wall time, the ratio to `native` (`mode_time / native_time`) and to `interpret`.

**Targets (guidance, not measured):** `interpret` within 30x to 120x of `native` on loop-heavy code (the earlier Vetra-0 machine measured 33x to 118x, doc 5 Section 18); `tiered` steady state within 2x of `native` once the hot functions are installed and within 1.2x of `interpret` at start-up; `native` start-up equal to the lowered program's. **Measured numbers** are written to `docs/.vetra/tests/platform/vvm/vbf_interpreter/RESULTS.md` by the gate with host, date and sample count; a target is met only when the table says so. Thresholds in CI have 2x slack and use the instruction-count mode.

---

# 15. Compatibility and versioning

| Item | Rule |
| :--- | :--- |
| VMAR image | the image format revision advances from the current one by one **minor** step recorded by the reserved word becoming defined (`exec_mode`, `exec_profile`); `isa_rev` stays `1` (no instruction changes); a loader that predates the field rejects a non-zero value (documented, fail closed); a loader that knows the field accepts any older image |
| VBF module | revision **2.4** minor, additive: optional kind 44 `XMOD`; a module without it is byte identical to one of 2.3; `core_hash` unchanged by `XMOD` |
| launcher | new flags add-only; the defaults of existing flags unchanged |
| policy table | key additions are minor; a removed key falls back to its default |
| modes | a future mode gets a new value of the byte; an unknown value is refused (never treated as `auto`) |

---

# 16. Worked examples

| Case | Facts | Result |
| :--- | :--- | :--- |
| a 3-function tool, no field | code 3 KiB, no hints | row 7: `interpret` (`reason=small`) |
| a 400-function server, field absent | code 180 KiB | row 8: `tiered` (`reason=default`) |
| a 5000-function application, field absent | row 4 | `native` (`reason=large`); the first run builds the ELF into the cache, later runs execute it directly |
| the same application, `--exec-mode=interpret` | flag wins | interpreted, for example to step in the debugger |
| a 200-function program using `fexp` | `native_blockers` 4 | row 2: `tiered`; functions without the refused operations tier up, the rest stay interpreted |
| a program with `exec_mode = 3` in the image header on aarch64 | explicit native, no runnable lowering | `ERR_VBFX_NATIVE_TARGET`, exit 2 |

---

# 17. Status and open points

| Part | Status |
| :--- | :--- |
| this specification | written (this file) |
| `vbf_interpreter` package (interpreter of all core and extension operations) | **not built** |
| tier-up controller and the calling-convention bridge | **not built** (the jit package, the dispatch table and the W^X cache exist; they work from the earlier record form, not from VBF) |
| format fields (`exec_mode`, `XMOD`) and the launcher flag | **not built** |
| `auto` policy module and `exec_policy.tbl` | **not built** |
| native path | **exists** as `vdk_pipeline_build.sh` and the `chain` package; lacks the launcher wiring and the cache |
| conformance corpus of at least 100 programs in all modes, mutation checks, benchmark gate | **not built** |

## 17.1 Status after the first build (add-only)

Package `vetra/platform/vvm/vbf_interpreter` (files `INTERFACES.md` and `GAPS.md` hold the detail). Tests: `vetra/tests/platform/vvm/vbf_interpreter/run.sh` (424 checks in the last full run, all green: 64 mode and policy vectors, 65 vector fixtures against an independent C scalar oracle, 52 number theory fixtures, 43 float math fixtures against libm, the mode matrix over 362 programs, launcher rules, 6 of 6 mutants caught).

| Part | Status |
| :--- | :--- |
| executor over verified VBF (core operations, atomics and fences, vector family B0 to B9 and 100 to 157, number theory 1B8 to 1C4, host calls as system calls with mmap tracking) | **built** |
| float math 160 to 1B7 | **57 of 70** built; kernels are the binary64 series of `std/math/numerics_float`, classes C1 and C2 not met (tests at 1e-9); 13 special functions refused at decode |
| complex 1D0 to 1E8 | **not built** (refused at decode) |
| tier-up controller (counters, candidates, queue, probe of the lowering refusals, cells, events, pinning, hints) | **built**; the install step and the calling-convention bridge are **not built**: the cell of an accepted function is simulated and the function keeps running in the interpreter (no indirect call in the bootstrap language; the signal handler entry route is in `GAPS.md`) |
| format fields (VMAR header `exec_mode`, `exec_profile`; VBF `XMOD` kind 44 read by `vbf_read`), launcher flags and environment, `exec_policy.tbl`, `auto` policy, resolution order, refusals | **built** (`image/header.vtra`, `launcher/options.vtra`, `vbf_interpreter/policy.vtra`); producer side `vbf_pack --exec-mode=` open |
| `native` mode path | **built** as `launcher/vbfx.sh`: ahead of time lowering into a cache keyed by the core hash, direct run, `--native-build=off`, `--exec-fallback` |
| conformance corpus, mode matrix, mutation checks, benchmark gate | **built** (`run.sh`, `bench_gate.sh`) |
| streaming start, OSR, debugger hooks (documented only), `--max-steps` counting | not built |

Mode matrix result: every program of `corpus.list` (280, from the ladder corpora including callables, packs, payload types, floats and raw system calls) and of the lowering `programs.list` (82) gives the same standard output, standard error and status in `interpret`, `tiered` with thresholds one and infinity, `auto`, and (every fourth program) `native` through the launcher, as the reference (the bootstrap compiler, else the native lowering). A sweep of all 7104 ladder cases: of about 4100 programs the front end accepts and a reference runs, all but about 60 equal the interpreter; the differences are programs with undefined behaviour (an entry function with parameters, wild addresses, process ids as the exit code), results that depend on the layout of globals, and a few front end differences where the interpreter equals the native lowering.

Measured on `Linux x86_64` (2026-11-21, nine samples, the whole process, median; `bench_gate.sh`, table in `docs/.vetra/tests/platform/vvm/vbf_interpreter/RESULTS.md`): `interpret` is 15 to 16 times the time of `native` on loop-heavy, container and string programs and 12 to 13 times on call-heavy and callable programs at the large size (3 to 4.5 times at the small size, start-up included); the start-up cost of the interpreter is about 5 ms more than a native process for a few functions. `tiered` is within 10 percent of `interpret` (the controller costs about one percent; there is no compiled code yet, so no speed up). These are measurements; the targets of Section 14 (`interpret` 30x to 120x, `tiered` within 2x of native) are not claimed: `interpret` is faster than the old target and `tiered` does not reach its target until the install step exists.

Open points: (1) no OSR, so a single long-running loop in a once-called function never tiers up (a later version lowers the loop as a separate function, or adds OSR entry at back edges through the existing `osr` part); (2) the extension math functions are not lowered, so `tiered` and `native` cannot run them compiled; they stay interpreted until the lowering gains the kernels (Section 10); (3) the exact byte of `exec_profile` values may grow; (4) a debugger-aware `native` build with a trap map is deferred.

## 17.2 Status after the second build (add-only)

| Part | Status |
| :--- | :--- |
| tier-up install and calling-convention bridge | **built** (`vbf_interpreter/native.vtra`): in process lowering of the module, W^X mapping, indirect call through a trampoline, closure rule, tier down at the call site; proof by the marker fixture (machine stack against arena) and by `native_calls`; `fib(30)` runs about six times faster than `interpret` including the 65 ms install cost; no OSR |
| step budget, debugger hooks | **built**, doc 38; unattached overhead 0 to 2 percent |
| `vbf_pack --exec-mode=` | **built** for the VMAR header (`launcher/vbf_pack.vtra`); XMOD attach for VBF modules open |
| float module split | **built**: `vbf_interpreter_float`; core driver without it |
| operation table extension (saturating, overflow, carry, wide, rotate, `gep.byte`, `memcpy` family, `switch`), complex operations, special functions with accuracy classes, streaming start | **not built** |

---

# 18. Cross-Links

[`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md) · [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md) · [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) · [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) · [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md) · [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md) · [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md) · [`13-conformance-and-testing.md`](13-conformance-and-testing.md) · [`36-function-addresses-and-callable-transport.md`](36-function-addresses-and-callable-transport.md) · [`../vdk/16-seed-matrix-and-lowering-dictionary.md`](../vdk/16-seed-matrix-and-lowering-dictionary.md) · [`../vdk/17-bootstrap-chain-state.md`](../vdk/17-bootstrap-chain-state.md)
