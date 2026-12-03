# 5. Instruction mapping

`llvm/IR/Instruction.def` of the pinned release lists 67 opcodes; `UserOp1` and `UserOp2` are internal and cannot appear in a module. The 65 others are all below. VBF operation names are those of [`vbf/6`](../../../vbf/6-operation-set.md) and [`vbf/27`](../../../vbf/27-atomic-and-vector-operations.md). St: **A** direct, **E** expansion, **R** refused. Flag meaning is in chapter 6.

## 5.1 Terminators (11)

| Instruction | VBF | St | Notes |
| :--- | :--- | :-: | :--- |
| `ret` | `ret v`, `ret.void`, `ret.i` | A | |
| `br` | `br`, `brif`, `brcmp.*` | A | fusion with a single use `icmp` is mandatory in canonical form |
| `switch` | `switch v E u (s E)*` | A, E | cases sorted by signed value; a selector wider than 64 bits becomes a comparison chain |
| `indirectbr` | `switch` over label ids | E | chapter 6 Section 6.4 |
| `invoke` | `invoke`, `invoke.ind` | A, E | chapter 9 |
| `callbr` | | R | `asm goto`; the intrinsic forms of the pinned release are refused too |
| `resume` | `resume v` | E | the exception pointer field of the aggregate |
| `catchswitch` | dispatch blocks | E | chapter 9 |
| `catchret` | `br` | E | |
| `cleanupret` | `br` or `resume` | E | |
| `unreachable` | `unreachable` | A | traps with reason 7, a refinement of undefined behaviour |

## 5.2 Unary and binary (19)

| Instruction | VBF | St | Notes |
| :--- | :--- | :-: | :--- |
| `fneg` | `fneg`; vector `vec.neg` | A | exact sign flip |
| `add`, `sub`, `mul` | `add.wrap`, `sub.wrap`, `mul.wrap`, `.i` forms, `neg.wrap`; vector `vec.add` and others | A | `nsw`, `nuw` are **not** mapped to trapping forms |
| `fadd`, `fsub`, `fmul`, `fdiv` | same names with the `f` byte; vector `vec.add` to `vec.div` | A | scalar only carries `f`; vector forms are strict |
| `udiv`, `sdiv` | `udiv`, `sdiv` | A | zero divisor and `INT_MIN / -1` trap; both are immediate undefined behaviour in LLVM. `exact` dropped |
| `urem`, `srem` | `urem`, `srem` | A | same traps |
| `frem` | `frem` | A | `fmod` convention in both |
| `shl`, `lshr`, `ashr` | `shl.def`, `lshr.def`, `ashr.def` | A | an oversized count is poison in LLVM, a defined value in VBF |
| `and`, `or`, `xor` | `and`, `or`, `xor`, `not` for `xor x, -1` | A | `disjoint` dropped |

Vector integer division has no VBF vector form: it is scalarised (E). A lane that divides by zero traps, as LLVM makes the whole instruction undefined.

## 5.3 Memory (7)

| Instruction | VBF | St | Notes |
| :--- | :--- | :-: | :--- |
| `alloca` | `alloca t b`, `alloca.n t b n` | A, E | Section 5.8 |
| `load` | `load t v m` (or `load.n` when the pointer is already typed), `atomic.load` | A, E | chapter 7 |
| `store` | `store.n`, `store t`, `store.i`, `atomic.store` | A, E | |
| `getelementptr` | `gep.byte`, `gep.elem*`, `gep.field*`, `ptrcast` | E | Section 5.7 |
| `fence` | `fence o` | A | |
| `cmpxchg` | `atomic.cmpxchg`, `icmp.eq`, `insert` | E | |
| `atomicrmw` | `atomic.xchg`, `atomic.rmw.*`, or a `cmpxchg` loop | A, E | |

## 5.4 Conversions (13)

| Instruction | VBF | St | Notes |
| :--- | :--- | :-: | :--- |
| `trunc` | `trunc` | A | `nuw`, `nsw` dropped |
| `zext`, `sext` | `zext`, `sext` | A | `nneg` dropped |
| `fptoui`, `fptosi` | `fptoui.sat`, `fptosi.sat` | A | the trapping VBF forms are **wrong** here: LLVM gives poison out of range |
| `uitofp`, `sitofp` | `uitofp`, `sitofp` | A | |
| `fptrunc`, `fpext` | `fcvt` | A | round to nearest even |
| `ptrtoint` | `ptrtoint`, then `trunc` or `zext` | A, E | exposes the address |
| `inttoptr` | `zext` or `trunc` to `intptr`, `inttoptr` | A, E | |
| `bitcast` | `bitcast`, `vec.bitcast`, nothing for `ptr` to `ptr` | A, E | vector shapes outside the portable set go through a stack slot |
| `addrspacecast` | | R | chapter 11 |

## 5.5 Funclet pads (2)

| Instruction | VBF | St |
| :--- | :--- | :-: |
| `cleanuppad` | ordinary blocks reached through the dispatch | E |
| `catchpad` | class test and ordinary blocks | E |

## 5.6 Other (13)

| Instruction | VBF | St | Notes |
| :--- | :--- | :-: | :--- |
| `icmp` | `icmp.*` (10 predicates), `vec.eq` and others | A | pointers compare as unsigned addresses; `samesign` dropped |
| `fcmp` | `fcmp b`; vector `vec.feq` to `vec.fge` | A, E | the LLVM predicate numbers 0 to 15 equal the VBF predicate bytes of Section 6.1 of `vbf/6`. Vector forms exist only for the ordered compares and unordered not equal; the others are composed |
| `phi` | block parameters | E | chapter 6 |
| `select` | `select`, `vec.select` | A, E | scalar condition over vectors splats the condition; aggregate arms select per field if the back end cannot |
| `call` | `call`, `call.ind`, `tailcall`, `tailcall.ind`, or an intrinsic mapping | A, E | chapters 8 and 10 |
| `va_arg` | | R | no VBF operation; LLV-P24 |
| `extractelement`, `insertelement` | `vec.extract`, `vec.insert`, or `extract`, `insert` on scalarised vectors | A, E | a variable index goes through a stack slot with the index masked or clamped to range |
| `shufflevector` | `vec.shuffle`, `vec.splat`, lane by lane | A, E | a `poison` mask element selects lane 0 |
| `extractvalue`, `insertvalue` | `extract`, `insert`, chained for several indices | A | field indices remapped (chapter 3) |
| `landingpad` | pad block and clause dispatch | E | chapter 9 |
| `freeze` | no operation | E | the operand already is a concrete value (chapter 6) |

## 5.7 `getelementptr`

LLVM address arithmetic: the first index scales by the source element size; later indices walk arrays (scale) and structs (constant field offset). Indices are sign extended or truncated to the pointer index width; the arithmetic wraps. The flags `inbounds`, `nusw`, `nuw` and `inrange` only add poison, and are dropped. No `bounds` check is derived from them.

| Shape | VBF |
| :--- | :--- |
| `gep i8, p, x` | `gep.byte p, x'` where `x'` is `x` converted to `intptr` |
| `gep T, p, x` (one index) | `gep.elem t p x'` then `ptrcast ptr<i8>` |
| struct and array path | `gep.elem` for the first index, `gep.field` and `gep.elem` along the path, one final `ptrcast` |
| all constant indices | one `gep.byte p, c` with the offset computed from the data layout (canonical choice of this lowering: constant paths fold to bytes) |
| index wider than 64 bits | truncated to `intptr` first |
| vector of pointers or vector index | scalarised |

## 5.8 `alloca`

| Case | VBF |
| :--- | :--- |
| entry block, constant count | `alloca` or `alloca.n`, moved to the head of the entry block in original order ([`vbf/6`](../../../vbf/6-operation-set.md) Section 9) |
| other block or run time count | `alloca.n` at the original place |
| `llvm.stacksave`, `llvm.stackrestore` | **gap LLV-G02**: VBF frees stack slots only at function exit. Refused, except when both calls are outside every cycle, where dropping them only delays the release |
| dynamic `alloca` inside a cycle without save and restore | accepted (LLVM also accumulates) |
| `inalloca`, `swifterror` slots | R |
| contents | LLVM leaves them uninitialised (`undef`). VBF has no undefined value, and `vbf/6` does not state the contents of a fresh slot, so the lowering writes zero unless every read is preceded by a write on all paths (OQ-LLV-07) |
| tier byte | 2, as in the C and C++ set, so slot addresses have the common pointer type |
