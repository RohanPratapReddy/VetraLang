# 6. SSA, control flow, poison, undef and freeze

## 6.1 `phi` to block parameters

VBF has block parameters with a strict canonical form ([`vbf/5`](../../../vbf/5-function-bodies-ssa-and-control-flow.md) Sections 6 and 7).

| Step | Rule |
| :-: | :--- |
| 1 | delete blocks unreachable from the entry (LLVM allows them, VBF does not) and the `phi` entries that came from them |
| 2 | split an edge where a block needs its own parameter list: unwind edges into blocks with `phi` (chapter 9), the normal edge of an `invoke` whose destination has other predecessors, edges that need materialised constant expressions in a predecessor with several successors |
| 3 | each remaining `phi` becomes a parameter; each predecessor terminator passes the incoming value; a `switch` with several cases to one block passes the same list on each |
| 4 | reduce to minimal pruned SSA: remove parameters whose incoming values are all equal or the parameter itself, and unused parameters; repeat to a fixed point |
| 5 | order blocks in the canonical reverse postorder |
| 6 | order the parameters of each block by the key vector of rule `V10.09` (values of the incoming edges, first edge first) |
| 7 | number values |

Incoming arguments are a parallel copy, as `phi` nodes are. Edge order never matters for meaning. Predecessor order in the input (the `preds` comments, use lists) is not consulted.

## 6.2 Dominance and irreducible flow

VBF accepts arbitrary, also irreducible, control flow. No restructuring happens. Natural loop hints in `!llvm.loop` are dropped.

## 6.3 `switch`

Cases are re-sorted by signed value, duplicates cannot occur. Branch weights (`!prof`) go to the optional profile section or are dropped.

## 6.4 `indirectbr` and `blockaddress`

Each address-taken block of a function gets a label id `1..n` in file order. `blockaddress(@f, %l)` becomes that integer converted to a pointer value; `indirectbr p, [labels]` becomes `switch` on `ptrtoint p` over the listed labels with a default that traps (`unreachable`).

Accepted only when the lowering can see every use of the address: it flows into `indirectbr` of the same function, directly or through `phi`, `select`, and constant tables read by that function. Pointer arithmetic on label addresses (relative jump tables built from differences), comparison with other pointers, or escape to another function is refused (`ERR_LLVM_BLOCKADDRESS_ESCAPES`).

## 6.5 The poison problem

LLVM separates **immediate undefined behaviour** (division by zero, access through a poison pointer, branching on poison) from **deferred** undefined behaviour (`poison`, `undef`). Optimisers rely on the difference. OBSERVED, `opt -passes=simplifycfg` 21.1.8:

```llvm
; before: the add runs only when %c is true
entry: br i1 %c, label %t, label %f
t:     %x = add nsw i32 %a, 2147483647
       br label %f
f:     %r = phi i32 [ %x, %t ], [ 0, %entry ]

; after: the add runs always and keeps nsw
%x = add nsw i32 %a, 2147483647
%spec.select = select i1 %c, i32 %x, i32 0
```

If `add nsw` were lowered to the trapping `add.ovf.s`, the optimised program would trap for `%c = false` and a positive `%a`, although it is correct. Therefore:

> **Rule LLV-R01.** No LLVM operation, flag, attribute or metadata whose violation yields `poison` is lowered to a trap, to a VBF assertion, or to anything whose violation is erroneous behaviour. It is lowered to a total operation, and the flag is dropped.

This differs on purpose from the C and C++ source path, where `$dev` traps signed overflow: that path sees the source program, this one sees an already transformed program. A checked profile cannot recover source overflow semantics from `nsw`.

## 6.6 Refinement choices

| LLVM | Output | Why it is a refinement |
| :--- | :--- | :--- |
| `undef` operand | zero of the type | any value is allowed at each use |
| `poison` constant | zero of the type | any behaviour that poison would cause is covered |
| result of a poison producing operation | the value of the total VBF operation | a concrete value refines poison |
| `freeze x` | `x` | `x` is concrete and every use sees the same SSA value |
| immediate undefined behaviour: zero divisor, signed division overflow, `unreachable`, write to `constant` | trap | any behaviour is allowed |
| branch or `switch` on a (former) poison value | takes the edge of the concrete value | same |
| access through an invalid pointer | memory check of the engine; never silently outside the foreign domain | same |
| store of `undef` or `poison` | stores zero (or may be omitted only if the value is `undef`; the lowering always stores) | same |

Refinement is one way: a translated module may behave more definitely than the IR, never differently where the IR is defined.

## 6.7 Flags

| Flag or fact | Instructions | Treatment |
| :--- | :--- | :--- |
| `nsw`, `nuw` | `add`, `sub`, `mul`, `shl`, `trunc`, `getelementptr` (`nuw`) | dropped; wrapping forms |
| `exact` | `udiv`, `sdiv`, `lshr`, `ashr` | dropped |
| `disjoint` | `or` | dropped |
| `nneg` | `zext`, `uitofp` | dropped |
| `samesign` | `icmp` | dropped |
| `inbounds`, `nusw`, `inrange` | `getelementptr` | dropped |
| zero-is-poison and `INT_MIN`-is-poison immediates | `ctlz`, `cttz`, `abs` | ignored; the VBF result is defined |
| `!range`, `!nonnull`, `!align`, `range()`, `nonnull`, `align` attributes **without** `noundef` | loads, calls, parameters | dropped (a violation is poison) |
| the same **with** `!noundef` or `noundef` | | a violation is immediate undefined behaviour, so `assume.range`, or the `nonnull` bit of the memory byte, may be set; default is still to drop (option `llvm_keep_assumptions`) |
| `llvm.assume` | | dropped; a checking build may emit `trap.if` on the negated condition, because a false assumption is immediate undefined behaviour |

Optimisation quality lost by dropping facts is accepted. A fact may later travel in a non-core hint section.

## 6.8 Fast math flags

VBF scalar floating operations carry the byte `f`: bit 0 `contract`, bit 1 `fast` (reassociation and reciprocals, implies `contract`). In word form this set therefore uses the mirrored heads, which carry `f` as an operand (chapter 14).

| LLVM flags | `f` |
| :--- | :--- |
| none | 0 |
| `contract` | `contract` |
| `reassoc` and `arcp` and `contract` together (including the `fast` shorthand) | `fast` |
| `reassoc` or `arcp` alone | 0 or `contract`: VBF cannot grant one without the other |
| `nnan`, `ninf`, `nsz`, `afn` | dropped |
| flags on `fneg`, `fcmp`, `select`, `phi`, calls, vector operations | dropped (no `f` byte there); a vector reduction with `reassoc` may use the `fadd.fast` reduction byte |

A strict option (`llvm_strict_fp`) writes `f = 0` everywhere, which makes results reproducible across targets. `llvm.fmuladd` is lowered as two rounded operations under that option and as `fma` otherwise only when the module's flags permit contraction; the default is two operations.

## 6.9 Floating point environment

LLVM's default environment (round to nearest even, no traps, exceptions not observed) matches VBF. Constrained intrinsics, `strictfp`, `llvm.set.rounding` and the environment intrinsics are refused (**R8-VBF-14**). The function attributes `denormal-fp-math` with a non IEEE mode are refused; flush to zero cannot be requested. NaN payload and sign of arithmetic results are not specified by LLVM; the output carries whatever the VBF operation defines. Values moved by `bitcast`, `load`, `store` and `fneg` keep all bits.
