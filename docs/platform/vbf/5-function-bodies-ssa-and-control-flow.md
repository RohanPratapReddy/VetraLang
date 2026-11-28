# VBF FUNCTION BODIES: SSA, VALUE NUMBERING AND CONTROL FLOW

- **NOTE**: This file defines the `FLOW` section (the flow table, kind 10): why VBF bodies are SSA with block parameters, how values are numbered, how a body is laid out **without block headers**, how blocks, terminators and edges are encoded, how block parameters are **derived** from the first incoming edge, how exceptions are represented and which structural rules hold. The operations themselves are in [`6-operation-set.md`](6-operation-set.md). Status: **DESIGN** (version 2.0).
- **NOTE (basis)**: VIR properties (block parameters instead of phi nodes, infinite virtual registers, explicit terminators, `invoke` with an unwind edge) are those of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Sections 1.3 and 3.1; the VIR verifier rules of Section 3.6 are reused. The normative source of the v2 encoding is the format contract of round 4 (`.dmp/.oth/round4/vbf-v2-format-contract.md`, Section 3).
- **NOTE (labels)**: a number labelled MEASURED was produced by the prototype toolchain on the real `convert.vtra` module and replaces the earlier ESTIMATE of a private re-encoding (results file `.dmp/.oth/round4/v2/results.md`, [`18-worked-example.md`](18-worked-example.md) Section 8, [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md)); COMPUTED means produced by a private script that implements the contract.
- **NOTE (ids)**: entity ids (uids) are **assigned** by the canonical traversal of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) and [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md); a body never names anything: it refers to entities by uid, to values by distance and to blocks by layout index through edges.

## Table of Contents

1. [Body Model](#1-body-model)
2. [Why SSA With Block Parameters](#2-why-ssa-with-block-parameters)
3. [Comparison With Stack and Register Encodings](#3-comparison-with-stack-and-register-encodings)
4. [Value Numbering and Operand Encoding](#4-value-numbering-and-operand-encoding)
5. [The FLOW Section Layout](#5-the-flow-section-layout)
6. [Blocks, Terminators and Edges](#6-blocks-terminators-and-edges)
7. [Canonical Block Order](#7-canonical-block-order)
8. [Exceptions and Unwinding](#8-exceptions-and-unwinding)
9. [Structural Rules](#9-structural-rules)
10. [Instruction Encoding Grammar](#10-instruction-encoding-grammar)
11. [Unified 64-Bit Word Framing & Analytical DAG Pipeline](#11-unified-64-bit-word-framing--analytical-dag-pipeline)
12. [Cross-Links](#12-cross-links)

---

# 1. Body Model

A function body is a control-flow graph of basic blocks. Blocks are numbered by their position in the body (the **layout order**, which is canonical, Section 7). Block 0 is the entry. Every block ends with exactly one terminator and contains no terminator before its end. Values are defined exactly once (SSA) and merged only through **block parameters**, passed by the terminator of each predecessor. A body has **no block headers**: a block starts where the previous terminator ended, and everything a header used to state (parameter count, parameter types, instruction count, flags) is derived (Section 6).

| Element | Meaning |
| :--- | :--- |
| function parameter | value defined on entry; their types are the `fn` parameter types of the function's `ENTY` row |
| block parameter | value defined at block start; receives the argument its predecessors' terminators pass; **derived** from the first incoming edge, never stored |
| instruction result | value defined by an instruction whose result is not `void` and whose `dest_class` is `value` ([`6-operation-set.md`](6-operation-set.md) Section 1) |
| terminator | `ret`, `ret.void`, `ret.i`, `br`, `brif`, `brcmp.<pred>`, `brcmp.<pred>.i`, `switch`, `unreachable`, `tailcall`, `tailcall.ind`, `invoke`, `invoke.ind`, `resume`, `trap` |
| edge | a (terminator, target block, argument list) triple, encoded by Section 6 |
| effect instruction | an instruction that defines no value (`store*`, `bounds`, `trap.if`, fences, `buf.*`, ...); it does not advance the value number |

# 2. Why SSA With Block Parameters

| Reason | Detail |
| :--- | :--- |
| the compiler already is SSA | VIR is SSA with block parameters; the optimizer, verifier and every back end work on it, so VBF reading is deserialization, not reconstruction (G7) |
| no phi nodes | block parameters keep dominance-frontier bookkeeping out of the format and make phi elimination a parallel-copy insertion on edges |
| implicit result types | each operation's result type follows from its operation and operand types, so instructions store **no** result type except where it is not derivable (the general `iconst`, casts, `alloca`, `ptrcast`); the compact forms derive the type from the pointee or the operand |
| derived block parameters | the parameter count and types of a block are those of its first incoming edge, so the format stores no parameter list (v2 saves the block header: ESTIMATE 453 of 3002 bytes of the v1 `convert.vtra` body) |
| single verification model | dominance plus operand type equality replaces the dataflow typestate fixed point of a stack or register verifier ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 4) |
| deterministic | value numbers follow layout order; no register names, no stack depth reconstruction |
| optimization-friendly | a lowering that wants a target-dependent cleanup (strength reduction of resolved `layout.size`, instruction selection) works on SSA directly |

# 3. Comparison With Stack and Register Encodings

The choice was made on size, lowering cost and verification cost. The size column is an **analytic estimate** under stated assumptions, not a measurement; the design target for measured size is in [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md).

| Criterion | Stack machine (JVM, WebAssembly, CIL) | Register machine (`.vmar`, Dalvik) | SSA with block parameters (VBF) |
| :--- | :--- | :--- | :--- |
| operand encoding | implicit (stack) | explicit registers, fixed field widths | explicit, relative distance in `ULEB` (1 byte for distances below 128) |
| instructions per source operation | more: loads and stores of locals plus stack shuffles (`local.get`, `dup`, `pop`) | fewer | fewer than a stack machine; no moves except block arguments; compact and immediate forms fold constants and compares into their users |
| bytes per instruction (estimate) | about 1.3 to 2 (1 opcode byte plus local index or immediate, over more instructions) | 4 (fixed 32-bit word) or 8 to 12 with extension words | about 3.5 (ESTIMATE: 1408 bytes for 399 instructions in the re-encoded `convert.vtra` flow table; the v1 encoding measured 4.60 bytes for 652 instructions); the `demo_sum` flow table of [`18-worked-example.md`](18-worked-example.md) has 25 bytes for 7 instructions (COMPUTED) |
| bytes per source operation (estimate) | similar to VBF once the extra stack instructions are counted | larger than both | the baseline |
| register allocation baked in | no | **yes**, for a virtual register file of 255 or 65535 registers | no: virtual values only |
| lowering cost to SSA | needs stack-to-SSA reconstruction (abstract interpretation over the stack, O(n)) plus merging stack shapes at joins | needs liveness and SSA construction on registers; undoing a virtual allocation | **none** (already SSA) |
| verification | stack-shape dataflow to a fixed point, structured control only in WebAssembly | typestate dataflow over basic blocks (the VVM `typestate` check, budget `blocks * nregs <= 8,388,608`) | one forward pass over blocks in layout order plus dominator computation; no fixed point on types |
| target-independence | good | poor (frame size and register classes fixed) | good |
| structured control required | WebAssembly yes (cost: restructuring irreducible flow), JVM no | no | no: arbitrary CFG, irreducible allowed |

Conclusion: a stack encoding is somewhat smaller per instruction but moves the SSA construction cost into **every** lowering on every machine and needs a second verifier model; a register encoding bakes in a virtual allocation and is larger. SSA with relative operands keeps size within the same order as a stack encoding while making lowering the cheapest. Where bodies are large, the size gap is recovered by compression ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 4; VLZ on `FLOW` is 684 bytes against 1408 raw in the `convert.vtra` ESTIMATE).

# 4. Value Numbering and Operand Encoding

| Rule | Detail |
| :--- | :--- |
| numbering | per function: parameters take `0 .. p-1`; then, walking blocks in layout order, each block's parameters (derived, Section 6) take the next numbers, then each instruction **with a result** takes the next number in order |
| `cur` | the number the **next** defined value will receive; at the start of an instruction `cur` is the count of values defined so far |
| operand | encoded as `ULEB distance = cur - id`, where `id` is the operand's value number; distance 1 is the most recently defined value |
| validity | `1 <= distance <= cur`; a distance that would name a value defined later, or the instruction's own result, is rejected |
| value-free operations | the fused compare-and-branch (`brcmp*`), `bounds`, `trap.if`, `store*` and the other effect forms define no value, so they do **not** advance `cur` and shorten the numbering |
| layout order invariant | because layout order is **reverse postorder**, every definition that dominates a use appears before it; so every valid operand has `id < cur`; a use whose definition does not dominate it is a dominance failure even if `id < cur` ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 4.3) |
| edge arguments | the argument list of an edge uses the same distance encoding; arguments are evaluated before any parameter of the target is defined (parallel copy semantics) |
| block references | there is no block operand: a block is reached only through an **edge**, whose target is a signed offset from the next block (Section 6); the template letter `B` is removed |
| entity references | `call`, `tailcall`, `invoke`, `faddr`, `gaddr`, `async.spawn`, `routine.spawn` carry an **absolute `ULEB` uid** (template letter `X`); an imported entity is an entity too, so `call.imp` and `iaddr` no longer exist. A uid below 128 is one byte, and discovery numbering places the callees of a body close together; a relative form would not be smaller (ESTIMATE: 20 calls in `convert.vtra`, all targets below 22) |
| constant and type references | absolute index as `ULEB` (`cref C`, `t`) |

Relative distances make operands small because most operands are defined a few instructions earlier; absolute indices would grow with function size. Distances are insensitive to inserting code elsewhere in the function, which keeps diffs of canonical modules local ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) Section 6).

# 5. The FLOW Section Layout

`FLOW` (kind 10) holds **one body per local `FUNC` row of `ENTY`, in uid order, and nothing else**: there is no leading count (the count is the number of `FUNC` rows, check `V7.09`). The imported functions have no body. The section is parsed after `ENTY` because a body needs the type of every callee ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 9, finding F24).

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `body_size` | `ULEB` | byte length of the instruction bytes that follow; lets a reader skip a body, parallelize lowering and bound a parse |
| instructions | bytes | blocks back to back; a block is its instructions up to and including its terminator; the body ends after a terminator, exactly at `body_size` |

There is **no `nblocks`, no block header, no `ninsn`, no `bflags`, no `nparams` and no parameter types**. Block 0 starts at the first byte of the instructions; its parameters are the function parameters of its `fn` type. The block count is known when the last terminator ends the body; an edge target that names a block beyond the last block is a failure (`V10.03`).

What the v1 block header carried and where it went:

| v1 header item | v2 |
| :--- | :--- |
| `nblocks` | removed; derived by decoding |
| `ninsn` | removed; a block ends at its terminator |
| `nparams`, parameter types | derived from the first incoming edge (Section 6) |
| `bflags.PAD` | derived: a block is a landing pad iff it is the unwind target of an `invoke` |
| `bflags.COLD` | hint; moved to `PROF` (a per-block count of zero or an explicit cold list) |
| `bflags.LOOP_HEAD` | dropped: redundant with the CFG (a back edge goes to a block of equal or smaller layout index); `HINT_LOOP` is retired (finding F1) |

Size effect (MEASURED, `convert.vtra`): the block headers, the `nblocks` fields and the edge repacking together take the body from 3002 to 2366 bytes (-636); all compact forms together bring `FLOW` to 1408 bytes, 399 instructions, 129 blocks, including 22 `body_size` prefixes (25 bytes). The cumulative ablation is in [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md).

# 6. Blocks, Terminators and Edges

| Terminator | Operands | Successor edges |
| :--- | :--- | :--- |
| `ret` | the result value; always present (the no-value form is `ret.void`) | none |
| `ret.void` | none; the function result type is `void` | none |
| `ret.i` | the constant `s` as the result; the result type is an integer type of width at most 64 | none |
| `br` | edge | 1 |
| `brif` | condition (`i1`), then-edge, else-edge | 2 |
| `brcmp.<pred>`, `brcmp.<pred>.i` | two values, or a value and a constant `s`; then-edge, else-edge; fused `icmp` and `brif` | 2 |
| `switch` | selector, default edge, case list | 1 + number of cases |
| `unreachable` | none | none; reaching it is a defined trap (`unreachable`, reason 7) |
| `trap` | reason byte | none; raises the VVM trap reason of that number |
| `tailcall`, `tailcall.ind` | callee (`X` uid, or a pointer and type), arguments | none; callee signature must equal the caller's return type |
| `invoke`, `invoke.ind` | callee, arguments, normal edge, unwind edge | 2 |
| `resume` | exception value | none; continues unwinding |

`ret` always has an operand, so the length of an instruction no longer depends on the function type (finding F17). `brcmp` and `ret.i` define no value.

## 6.1 Edge encoding

An **edge** replaces the v1 form `block, nargs, arguments`. It is `ULEB(zz(d) << 1 | A)` where `d = target - (cur_block + 1)`, `cur_block` is the layout index of the block that holds the terminator, `target` is a layout index and `zz` is zigzag (`zz(d) = 2d` for `d >= 0`, `-2d - 1` for `d < 0`). Then, only when `A = 1`, `ULEB(nargs)`. Then the argument distances (Section 4).

| Case | `A` | `nargs` written | Arguments that follow |
| :--- | :-: | :-: | :--- |
| first edge to a target (decode order: layout order of the source block, operand order inside a terminator), no arguments | 0 | no | none |
| first edge to a target, `nargs >= 1` | 1 | yes | `nargs` distances |
| any later edge to the same target | 0 (required) | no | exactly the number of parameters the first edge defined |

Edge byte examples (COMPUTED):

| Edge | `d` | `zz(d)` | Bytes |
| :--- | :-: | :-: | :--- |
| block 2 to block 1 (back edge, not the first edge to block 1) | `1 - 3 = -2` | 3 | `06` |
| block 0 to block 1, first edge, 2 arguments | `0` | 0 | `01 02` and two distances |
| block 1 to block 3 (else edge, first edge, no arguments) | `3 - 2 = 1` | 2 | `04` |
| block 1 to block 2 (then edge, first edge, no arguments) | `0` | 0 | `00` |

## 6.2 Derived block parameters

The number of parameters of block `k > 0` is `nargs` of the **first edge** to it (0 when that edge had `A = 0`); the type of parameter `i` is the type of the `i`-th argument value of that edge. Every block except block 0 has an incoming edge from an earlier block (its depth-first parent, Section 7), so a decoder that reads blocks in layout order always knows `nparams` and the types when it reaches a block. Later edges must agree in count and type (`V10.03`, `V12.03`).

| Terminator | Parameters defined for the target |
| :--- | :--- |
| `br`, `brif`, `brcmp*`, `switch` | exactly the arguments of the first edge |
| `invoke`, `invoke.ind`, normal edge | one extra **leading** parameter for the call result when the callee result is not `void` (defined by the operation, not listed), then the explicit arguments |
| `invoke`, `invoke.ind`, unwind edge | exactly one parameter, the exception pointer |

## 6.3 Canonical parameter set and order (finding F11)

The canonical form is **minimal pruned SSA**: a block parameter exists iff two different values reach it along some path and it is used. A parameter whose incoming values are all equal (or equal to itself), and a dead parameter, are rejected (`V10.09`). The **order** of the parameters of a block is fixed by the first edge: its arguments are listed so that the key vector `(value number on the first edge, value number on the second edge, ...)` is strictly ascending, where an incoming value that is a parameter of the same block counts as infinity in the vector. Two parameters with equal key vectors would be congruent and must be merged by the writer; the check rejects equal key vectors (`V10.09`). Residual risk: congruence that needs partition refinement beyond equal vectors is not detected (**PENDING CONVENTION (R14-VBF2-03)**, default: equal key vectors only).

## 6.4 Structural rules of edges

Rules: block 0 is not the target of any edge (so entry has no predecessors); every block is reachable from block 0 and has an earlier first edge; a pad block (the unwind target of an `invoke`) is reached only by unwind edges; critical edges are allowed (a lowering that needs split edges splits them, as the VIR verifier allows); a `brcmp` whose two edges lead to the same block follows the first-edge rule for the second edge (`A = 0`).

# 7. Canonical Block Order

The layout order is the **reverse postorder (RPO)** of a depth-first search from block 0 that visits the successors of a terminator in **reverse operand order** (the last listed successor first). Unchanged by v2. Consequences:

1. The first successor of a terminator is laid out first when no other path forces otherwise, so the common fallthrough path is contiguous.
2. A dominating block always precedes the blocks it dominates (precondition for the operand rule of Section 4).
3. The order depends only on the CFG and the operand order of terminators, not on how the producer numbered its blocks; two producers with isomorphic CFGs write the same order.
4. Every block except block 0 has at least one predecessor that is earlier in layout order (its depth-first parent); the first-edge rule of Section 6.2 depends on this fact.

`switch` successors in operand order are: default, then cases in listed order; `invoke`: normal, then unwind; `brif` and `brcmp`: then, else. Cases of a `switch` are listed in ascending order of their `SLEB` case value (values unique).

Example: the loop of [`18-worked-example.md`](18-worked-example.md) ends its header block with `brcmp.slt %v3, %v0, bb2, bb3`; DFS visits `bb3` then `bb2`, so postorder is `bb3, bb2, bb1, bb0` and layout order is `bb0, bb1, bb2, bb3`.

# 8. Exceptions and Unwinding

| Concept | VBF form |
| :--- | :--- |
| a call that may unwind | terminator `invoke` or `invoke.ind` with an explicit unwind edge |
| a landing pad | a block that is the unwind target of an `invoke` (derived, no flag); it has exactly one parameter, the exception value, of a pointer type |
| cleanup code (drop elaboration) | ordinary blocks reached from the pad; drop calls are explicit `call` operations |
| rethrow | `resume value` |
| unwinding tables | **not stored**; each back end derives `.eh_frame`, SEH `.pdata`/`.xdata` or equivalent from the CFG and the `invoke` edges ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.1) |
| two-phase unwinding | a property of the run-time, not of the format |
| traps | `trap reason` and `trap.if` (VVM trap table), `unreachable`, `bounds`; hardware faults are not exceptions in VBF |
| panic and defer | lowered to calls and blocks before MIR; `$panic` aborts or unwinds according to the `panic` profile key (`$panic`), which is resolved before VBF is written |

Use of `invoke`, `invoke.ind`, `resume` or a landing pad requires feature `EH`. A module compiled with `panic=abort` contains no `EH`.

The VVM `EXC` table ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 7.2) is derived from the CFG by the VM lowering (nesting of try ranges is recovered from pad dominance); VBF itself stores no ranges.

# 9. Structural Rules

| Rule | Check |
| :--- | :--- |
| block 0 has no predecessors; its parameters are the function parameters | `cfg` |
| every block ends with exactly one terminator, none earlier; the body ends after a terminator at `body_size` | `cfg`, `encoding` |
| every edge target index is below the block count (known when the last block is decoded); argument counts and types agree with the first edge | `cfg` |
| every block except block 0 has an earlier incoming edge; the first edge defines the parameters | `cfg` (`V10.08`) |
| the `A` bit is 1 only on a first edge with `nargs >= 1`, and 0 on every other edge | `cfg` (`V10.10`) |
| canonical parameter set and order (minimal pruned SSA, key vectors) | `cfg` (canonical, `V10.09`) |
| every block is reachable from block 0 | `cfg` |
| layout order equals the canonical order of Section 7 | `cfg` (canonical, `V10.11`) |
| a pad block is reached only by unwind edges and has one pointer parameter | `eh` |
| `ret` and `ret.void` match the function's result type; `ret.i` needs an integer result of width at most 64; a `NORETURN` function has no `ret` | `cfg`, `typing` |
| operand distance valid and definition dominates use | `ssa` |
| every instruction's operand types satisfy the operation's typing rule (compact forms: pointer operand with a sized pointee) | `typing` |
| `switch` case values unique, ascending, representable in the selector width | `cfg` |
| `body_size` consistent; no trailing bytes; the number of bodies equals the number of local `FUNC` rows | `encoding`, `decl` |
| `alloca` only in the entry block, before any other instruction, in declaration order | `cfg`, canonical |
| value count, block count and instruction count within limits | `limits` |
| canonical forms: no dead pure instruction, compact and immediate forms where required, a fusable compare-and-branch is fused | canonical (`V2-01` to `V2-04`) |

Dominance is computed once per function with an `O(n * alpha(n))` algorithm; the check is linear in practice ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 4.3).

# 10. Instruction Encoding Grammar

```text
instruction  := opcode operands
opcode       := byte in the map of 6-operation-set.md Section 16 (0x00..0xFB, assigned bytes only)
              | 0xFE ULEB(extended opcode >= 0x100)        # reserved for later minors
              # byte 0xFF is invalid; 0xFC and 0xFD are reserved
operands     := fixed by the opcode's operand template (6-operation-set.md Section 2)
value        := ULEB distance
type         := ULEB type id
entity       := ULEB uid                                   # template letter X
edge         := ULEB(zz(target - (cur_block + 1)) << 1 | A) [ ULEB(nargs) when A = 1 ] value*nargs
```

Operand template letters are defined in [`6-operation-set.md`](6-operation-set.md) Section 2. An opcode byte that is unassigned in the reader's minor is rejected unless it is covered by a required feature the reader understands; new operations are always introduced together with a required feature bit or in the extended range, so an old reader refuses rather than misparses ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) Section 3).

Byte-level example (COMPUTED; the `FLOW` of `demo_sum`, 25 bytes, `body_size` 24): `18 | 1a 00 | 01 01 02 01 01 | ee 01 04 00 04 | 20 02 01 | c3 02 01 | 01 06 02 01 | 00 04`. The annotated decoding is in [`18-worked-example.md`](18-worked-example.md).

# 11. Unified 64-Bit Word Framing & Analytical DAG Pipeline

1. **64-Bit (8-Byte) Word Framing & `Domain 26` Bytecode Runs**: Alongside the compact byte-stream `FLOW` encoding of Section 10, unified VBF/DCVBF word streams frame each operation as `[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]` and are transported/stored in UVCF as `Domain 26` subtype `3: unified 64-bit VBF/DCVBF word (N = 64)` (`../../conventions/unified-value-container-format.md`).
2. **Fast-Ctrl & Interrupt Chaining in Control Flow**:
   - `0x01` (Signals, Syscalls, `SIGTERM` & Interrupts): 3B ~1–10 cycle Ring-0<->3 Fast-Ctrl for `__pipeline__`/`__vetragot__`/`__vctrl__` governing `n >> 10,000` serial/parallel async tasks + 4B bands/wave descriptors.
   - `0x80` (Custom User-Defined Interrupts): `Ring-3 <-> Ring-3` dispatch with mandatory `0x80 -> 0x01` dependency chaining for `Ring-0 <-> Ring-3` transitions.
3. **Analytical Signature Capture & AST-Free DAG Construction (`adv-math-calc`)**:
   - `$fn`/`$mtd`/`$lambda`, `$cls`/`$struct`, `$piecewise` (domain-partition predicates + per-piece sub-expressions), `$pl`/`$ppl` (differentiable pipelines + parametric vs static tags `E6001..E6005`), `$stmac`, and `$tensor`/`$poly`/`$vec`/`$mat` emit `0x84` container words keyed to `SEMH(43)` (`VBFsem1` `canonical_dataflow` `h7`/`h3`/`h1` + analytical signature: `D_32` domain/codomain, arity, purity, differentiability, piecewise breakpoints, algebraic properties).
   - Combined with `GRPH(8)` + `INOD(16)` + `ELNK(41)` + `GRAD(42)` stored as UVCF homogeneous segments, all 4 `adv-math-calc` domains build computation/rule DAGs directly from VBF/DCVBF without an AST.
4. **Reserved 4-Byte Scope Delimiters (`$start` / `$end`) & O(1) / O(log N) `VbfFastIndex`**:
   - Unified 64-bit VBF/DCVBF streams reserve the 4-byte payloads `0xFF 0xFF 0xFF 0xFE` (`0xFFFFFFFE`, `$start`) and `0xFF 0xFF 0xFF 0xFF` (`0xFFFFFFFF`, `$end`) under `MSB 0x20` exclusively for **bytecode-level framing of loops, conditionals, and `0x84` containers** (`<owner_word> $start ... [op/fn, dst_vars, src_vars] ... $end`). `$start` and `$end` are **forbidden in `.vtra` source code** (`E0814_RESERVED_BYTECODE_MARKER`).
   - All allocatable `payload_idx` values (entities, variables, fields, constants, control scopes) reside in `0x0000_0001..0xFFFF_FFFD`.
   - The 24-bit header of `$start`/`$end` encodes `[kind:2 | scope_idx:22]`, indexing a fixed-stride `VbfScopeEntry` directory (`VbfFastIndex`) for **O(1)** conditional skip (`end_word_pos + 1`), **O(1)** loop back-edge (`start_word_pos`), **O(1)** per-entity slice fetch (`entity_to_scope[uid - 1]`), and **O(log N)** binary-search PC-to-scope resolution.

# 12. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`6-operation-set.md`](6-operation-set.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`18-worked-example.md`](18-worked-example.md) · [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
