# VBF FUNCTION BODIES: SSA, VALUE NUMBERING AND CONTROL FLOW

- **NOTE**: This file defines the `BODY` section: why VBF bodies are SSA with block parameters, how values are numbered, how a body is laid out, how blocks, terminators and block arguments are encoded, how exceptions are represented and which structural rules hold. The operations themselves are in [`6-operation-set.md`](6-operation-set.md). Status: **DESIGN**.
- **NOTE (basis)**: VIR properties (block parameters instead of phi nodes, infinite virtual registers, explicit terminators, `invoke` with an unwind edge) are those of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Sections 1.3 and 3.1; the VIR verifier rules of Section 3.6 are reused.

## Table of Contents

1. [Body Model](#1-body-model)
2. [Why SSA With Block Parameters](#2-why-ssa-with-block-parameters)
3. [Comparison With Stack and Register Encodings](#3-comparison-with-stack-and-register-encodings)
4. [Value Numbering and Operand Encoding](#4-value-numbering-and-operand-encoding)
5. [The BODY Section Layout](#5-the-body-section-layout)
6. [Blocks, Terminators and Edges](#6-blocks-terminators-and-edges)
7. [Canonical Block Order](#7-canonical-block-order)
8. [Exceptions and Unwinding](#8-exceptions-and-unwinding)
9. [Structural Rules](#9-structural-rules)
10. [Instruction Encoding Grammar](#10-instruction-encoding-grammar)
11. [Cross-Links](#11-cross-links)

---

# 1. Body Model

A function body is a control-flow graph of basic blocks. Blocks are numbered by their position in the body (the **layout order**, which is canonical, Section 7). Block 0 is the entry. Every block ends with exactly one terminator and contains no terminator before its end. Values are defined exactly once (SSA) and merged only through **block parameters**, passed by the terminator of each predecessor.

| Element | Meaning |
| :--- | :--- |
| function parameter | value defined on entry; their types are the `fn` parameter types of the function's `FUNC` entry |
| block parameter | value defined at block start; receives the argument its predecessor's terminator passes |
| instruction result | value defined by an instruction that has a result type other than `void` |
| terminator | `ret`, `br`, `brif`, `switch`, `unreachable`, `tailcall`, `tailcall.ind`, `invoke`, `invoke.ind`, `resume`, `trap` |
| edge | a (terminator, target block, argument list) triple |

# 2. Why SSA With Block Parameters

| Reason | Detail |
| :--- | :--- |
| the compiler already is SSA | VIR is SSA with block parameters; the optimizer, verifier and every back end work on it, so VBF reading is deserialization, not reconstruction (G7) |
| no phi nodes | block parameters keep dominance-frontier bookkeeping out of the format and make phi elimination a parallel-copy insertion on edges |
| implicit result types | each operation's result type follows from its operation and operand types, so instructions store **no** result type except where it is not derivable (`iconst`, casts, `load`, `alloca`) |
| single verification model | dominance plus operand type equality replaces the dataflow typestate fixed point of a stack or register verifier ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 4) |
| deterministic | value numbers follow layout order; no register names, no stack depth reconstruction |
| optimization-friendly | a lowering that wants a target-dependent cleanup (strength reduction of resolved `layout.size`, instruction selection) works on SSA directly |

# 3. Comparison With Stack and Register Encodings

The choice was made on size, lowering cost and verification cost. The size column is an **analytic estimate** under stated assumptions, not a measurement; the design target for measured size is in [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md).

| Criterion | Stack machine (JVM, WebAssembly, CIL) | Register machine (`.vmar`, Dalvik) | SSA with block parameters (VBF) |
| :--- | :--- | :--- | :--- |
| operand encoding | implicit (stack) | explicit registers, fixed field widths | explicit, relative distance in `ULEB` (1 byte for distances below 128) |
| instructions per source operation | more: loads and stores of locals plus stack shuffles (`local.get`, `dup`, `pop`) | fewer | fewer than a stack machine; no moves except block arguments |
| bytes per instruction (estimate) | about 1.3 to 2 (1 opcode byte plus local index or immediate, over more instructions) | 4 (fixed 32-bit word) or 8 to 12 with extension words | about 3 to 4 (1 opcode byte plus 1 to 2 operand bytes, plus type or flag bytes where needed); the example in [`18-worked-example.md`](18-worked-example.md) has 33 bytes for 9 instructions |
| bytes per source operation (estimate) | similar to VBF once the extra stack instructions are counted | larger than both | the baseline |
| register allocation baked in | no | **yes**, for a virtual register file of 255 or 65535 registers | no: virtual values only |
| lowering cost to SSA | needs stack-to-SSA reconstruction (abstract interpretation over the stack, O(n)) plus merging stack shapes at joins | needs liveness and SSA construction on registers; undoing a virtual allocation | **none** (already SSA) |
| verification | stack-shape dataflow to a fixed point, structured control only in WebAssembly | typestate dataflow over basic blocks (the VVM `typestate` check, budget `blocks * nregs <= 8,388,608`) | one forward pass over blocks in layout order plus dominator computation; no fixed point on types |
| target-independence | good | poor (frame size and register classes fixed) | good |
| structured control required | WebAssembly yes (cost: restructuring irreducible flow), JVM no | no | no: arbitrary CFG, irreducible allowed |

Conclusion: a stack encoding is somewhat smaller per instruction but moves the SSA construction cost into **every** lowering on every machine and needs a second verifier model; a register encoding bakes in a virtual allocation and is larger. SSA with relative operands keeps size within the same order as a stack encoding while making lowering the cheapest. Where bodies are large, the size gap is recovered by compression ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 4).

# 4. Value Numbering and Operand Encoding

| Rule | Detail |
| :--- | :--- |
| numbering | per function: parameters take `0 .. p-1`; then, walking blocks in layout order, each block's parameters take the next numbers, then each instruction with a result takes the next number in order |
| `cur` | the number the **next** defined value will receive; at the start of an instruction `cur` is the count of values defined so far |
| operand | encoded as `ULEB distance = cur - id`, where `id` is the operand's value number; distance 1 is the most recently defined value |
| validity | `1 <= distance <= cur`; a distance that would name a value defined later, or the instruction's own result, is rejected |
| layout order invariant | because layout order is **reverse postorder**, every definition that dominates a use appears before it; so every valid operand has `id < cur`; a use whose definition does not dominate it is a dominance failure even if `id < cur` ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 4.3) |
| edge arguments | the argument list of a terminator uses the same distance encoding; arguments are evaluated before any parameter of the target is defined (parallel copy semantics) |
| block references | absolute block index as `ULEB` (forward references are normal) |
| function, global, import, constant, type references | absolute index as `ULEB` |

Relative distances make operands small because most operands are defined a few instructions earlier; absolute indices would grow with function size. Distances are insensitive to inserting code elsewhere in the function, which keeps diffs of canonical modules local ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) Section 6).

# 5. The BODY Section Layout

Payload: `count` (`ULEB`, the number of non-variant-set `FUNC` entries), then `count` function bodies in `FUNC` order, skipping `VARIANT_SET` entries.

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `body_size` | `ULEB` | byte length of the rest of the body; lets a reader skip a body, parallelize lowering and bound a parse |
| `nblocks` | `ULEB` | at least 1 |
| blocks | `nblocks` block records | Section 6 |

A block record:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `bflags` | `u8` | bit 0 `PAD` (landing pad), bit 1 `COLD`, bit 2 `LOOP_HEAD` (hint, redundant with the CFG), bits 3 to 7 zero |
| `nparams` | `ULEB` | number of block parameters; **block 0 has 0** (its parameters are the function parameters) |
| param types | `nparams` `ULEB` type ids | |
| `ninsn` | `ULEB` | number of instructions including the terminator; at least 1 |
| instructions | `ninsn` instruction records | Section 10 |

The sum of the instruction records plus the headers must equal `body_size`; trailing bytes are rejected (`encoding` check).

# 6. Blocks, Terminators and Edges

| Terminator | Operands | Successor edges |
| :--- | :--- | :--- |
| `ret` | the result value unless the function type returns `void` | none |
| `br` | target, edge arguments | 1 |
| `brif` | condition (`i1`), then-target and arguments, else-target and arguments | 2 |
| `switch` | selector, default edge, case list | 1 + number of cases |
| `unreachable` | none | none; reaching it is a defined trap (`unreachable`, reason 7) |
| `trap` | reason byte | none; raises the VVM trap reason of that number |
| `tailcall`, `tailcall.ind` | callee, arguments | none; callee signature must equal the caller's return type |
| `invoke`, `invoke.ind` | callee, arguments, normal edge, unwind edge | 2 |
| `resume` | exception value | none; continues unwinding |

An **edge** is `block index (ULEB)`, `argument count (ULEB)`, arguments (distances). The argument count equals the target's `nparams` and each argument's type equals the corresponding parameter type.

Rules: block 0 is not the target of any edge (so entry has no predecessors); every block is reachable from block 0; a `PAD` block is the unwind target of at least one `invoke` and of no other kind of edge; critical edges are allowed (a lowering that needs split edges splits them, as the VIR verifier allows).

# 7. Canonical Block Order

The layout order is the **reverse postorder (RPO)** of a depth-first search from block 0 that visits the successors of a terminator in **reverse operand order** (the last listed successor first). Consequences:

1. The first successor of a terminator is laid out first when no other path forces otherwise, so the common fallthrough path is contiguous.
2. A dominating block always precedes the blocks it dominates (precondition for the operand rule of Section 4).
3. The order depends only on the CFG and the operand order of terminators, not on how the producer numbered its blocks; two producers with isomorphic CFGs write the same order.

`switch` successors in operand order are: default, then cases in listed order; `invoke`: normal, then unwind; `brif`: then, else. Cases of a `switch` are listed in ascending order of their `SLEB` case value (values unique).

Example: the loop of [`18-worked-example.md`](18-worked-example.md) has terminators `brif v4, bb2, bb3`; DFS visits `bb3` then `bb2`, so postorder is `bb3, bb2, bb1, bb0` and layout order is `bb0, bb1, bb2, bb3`.

# 8. Exceptions and Unwinding

| Concept | VBF form |
| :--- | :--- |
| a call that may unwind | terminator `invoke` or `invoke.ind` with an explicit unwind edge |
| a landing pad | a block with `bflags.PAD`; it has exactly one parameter, the exception value, of a pointer type |
| cleanup code (drop elaboration) | ordinary blocks reached from the pad; drop calls are explicit `call` operations |
| rethrow | `resume value` |
| unwinding tables | **not stored**; each back end derives `.eh_frame`, SEH `.pdata`/`.xdata` or equivalent from the CFG and the `invoke` edges ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.1) |
| two-phase unwinding | a property of the run-time, not of the format |
| traps | `trap reason` (VVM trap table), `unreachable`; hardware faults are not exceptions in VBF |
| panic and defer | lowered to calls and blocks before MIR; `$panic` aborts or unwinds according to the `panic` profile key (`$panic`), which is resolved before VBF is written |

Use of `invoke`, `invoke.ind`, `resume` or a `PAD` block requires feature `EH`. A module compiled with `panic=abort` contains no `EH`.

The VVM `EXC` table ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 7.2) is derived from the CFG by the VM lowering (nesting of try ranges is recovered from pad dominance); VBF itself stores no ranges.

# 9. Structural Rules

| Rule | Check |
| :--- | :--- |
| block 0 has no parameters and no predecessors | `cfg` |
| every block ends with exactly one terminator, none earlier | `cfg` |
| every edge target index is below `nblocks`; argument counts and types match | `cfg` |
| every block is reachable from block 0 | `cfg` |
| layout order equals the canonical order of Section 7 | `cfg` (canonical) |
| a `PAD` block is reached only by unwind edges, has one pointer parameter | `eh` |
| `ret` operand count and type match the function's result type; a `NORETURN` function has no `ret` | `cfg`, `typing` |
| operand distance valid and definition dominates use | `ssa` |
| every instruction's operand types satisfy the operation's typing rule | `typing` |
| `switch` case values unique, ascending, representable in the selector width | `cfg` |
| `body_size` consistent; no trailing bytes | `encoding` |
| value count and block count within limits | `limits` |

Dominance is computed once per function with an `O(n * alpha(n))` algorithm; the check is linear in practice ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 4.3).

# 10. Instruction Encoding Grammar

```text
instruction  := opcode operands
opcode       := byte 0x00..0xFD
              | 0xFE ULEB(extended opcode >= 0x100)        # reserved for later minors
              # byte 0xFF is invalid
operands     := fixed by the opcode's operand template (6-operation-set.md Section 2)
value        := ULEB distance
type         := ULEB type id
block        := ULEB block index
edge         := block ULEB(nargs) value*nargs
```

Operand template letters are defined in [`6-operation-set.md`](6-operation-set.md) Section 2. An opcode byte that is unassigned in the reader's minor is rejected unless it is covered by a required feature the reader understands; new operations are always introduced together with a required feature bit or in the extended range, so an old reader refuses rather than misparses ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) Section 3).

# 11. Cross-Links

[`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`6-operation-set.md`](6-operation-set.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`18-worked-example.md`](18-worked-example.md) · [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
