# 7. Memory model, atomics, aliasing and volatile

## 7.1 Models compared

| Topic | LLVM | VBF | Rule |
| :--- | :--- | :--- | :--- |
| non-atomic race | a racing read yields `undef`; optimisers may introduce speculative reads | a data race on non-atomic accesses is a program error | plain accesses stay plain. A speculative read introduced by the producer is harmless on the supported processors but is outside the VBF text rule (OQ-LLV-08) |
| out of bounds, use after free | undefined | checked by the memory engine to the extent it exists | foreign domain, chapter 2 |
| pointer provenance | based on allocation; `inttoptr` has exposed semantics | handle held by the runtime, `inttoptr` unchecked | `ptrtoint` exposes; `inttoptr` only inside the foreign `$unsafe` domain |
| object lifetime | `llvm.lifetime.*` | slot lives until return | markers dropped |

## 7.2 Plain loads and stores

| LLVM | VBF |
| :--- | :--- |
| `align n` equal to the natural alignment of the type, no flags, VBF pointee equals access type | `load.n`, `store.n` |
| otherwise | `load t v m`, `store v v m`; `m` bits 0 to 3 = `log2 n`, or 15 for natural; alignments above `2^14` are written as 14 (a weaker claim is safe) |
| `volatile` | `m` bit 4 |
| `!nontemporal` | `m` bit 5 |
| `!invariant.load`, `!invariant.group`, `!noalias`, `!alias.scope`, `!tbaa` | dropped |
| aggregate load or store | aggregate `load`, `store` (legal in VBF) |
| vector with portable shape | one access; other shapes by lanes (a `<N x i1>` is bit packed: it is read as an integer of N bits and split) |

An access of alignment 1 is always legal. The lowering never writes an alignment larger than the input states.

## 7.3 Alias information

| Source | Treatment |
| :--- | :--- |
| `!tbaa`, `!tbaa.struct` | dropped. The output has no type based aliasing (as the C and C++ set) |
| `!alias.scope`, `!noalias`, `llvm.experimental.noalias.scope.decl` | dropped. The VBF `m` bit 7 `noalias` claims the address aliases **no other pointer** accessed in the function, which is much stronger than a scoped claim: it is never set |
| `noalias`, `captures`, `readonly`, `writeonly` parameters | dropped |
| `!llvm.access.group`, parallel loop metadata | dropped |

Dropping alias facts is always sound.

## 7.4 Orderings

| LLVM ordering | VBF order byte |
| :--- | :-: |
| not atomic | plain access |
| `unordered` | 0 `relaxed` (stronger) |
| `monotonic` | 0 `relaxed` |
| `acquire` | 1 |
| `release` | 2 |
| `acq_rel` | 3 |
| `seq_cst` | 4 |

| `syncscope` | Treatment |
| :--- | :--- |
| none (system) | as written |
| `"singlethread"` | the thread fence or atomic of the same order (stronger). A future signal fence word would restore the weaker form (LLV-P25) |
| any target scope (`"workgroup"`, `"agent"`, `"device"`, ...) | R on CPU targets |

## 7.5 Atomic instructions

| LLVM | VBF |
| :--- | :--- |
| `load atomic`, `store atomic`, integer or pointer, 8 to 128 bits, aligned | `atomic.load`, `atomic.store`. VBF atomic operations take the access width from the pointee ([`vbf/27`](../../../vbf/27-atomic-and-vector-operations.md) Section 1), so the `ptr<i8>` operand is first `ptrcast` to `ptr<iN>`; the same holds for `cmpxchg` and `atomicrmw` |
| the same on a float or vector type | the integer atomic of the size on a `ptrcast` pointer, plus `bitcast` |
| under-aligned or other size | R (misaligned atomics are **R8-VBF-12**) |
| `fence` | `fence o` |
| `cmpxchg` | `atomic.cmpxchg p, e, d, s', f`; result `old`; success bit `icmp.eq old, e`; the pair is built with `insert` when it is used as a whole |
| `cmpxchg weak` | the strong operation (never fails spuriously: a refinement) |
| `atomicrmw xchg, add, sub, and, nand, or, xor, max, min, umax, umin` | `atomic.xchg`, `atomic.rmw.add`, `sub`, `and`, `nand`, `or`, `xor`, `smax`, `smin`, `umax`, `umin` |
| `atomicrmw fadd, fsub, fmax, fmin, fmaximum, fminimum, uinc_wrap, udec_wrap, usub_cond, usub_sat` | compare and exchange loop |

OBSERVED: all 21 operation names above assemble with the pinned release.

**Failure order.** LLVM permits a failure order stronger than the success order (for example `release acquire`, OBSERVED to verify); VBF refuses it (`V12.05`). The lowering raises the success order to the join: `release` with failure `acquire` becomes `acqrel`; `relaxed` with `acquire` becomes `acquire`; failure `seq_cst` makes success `seq_cst`. Raising an order is always sound.

**Loop form** for `atomicrmw op p, v ord`:

```text
 before:  %i = atomic.load p relaxed            br loop(%i)
 loop(%old):
          %new = op(%old, v)
          %seen = atomic.cmpxchg p %old %new ord fail(ord)
          brif icmp.eq(%seen, %old), done, loop(%seen)
 done:    result is %old
```

`fail(ord)`: `seqcst` to `seqcst`, `acqrel` and `acquire` to `acquire`, `release` and `relaxed` to `relaxed`. Float comparisons in the loop compare bit patterns. `fmax` and `fmin` follow the `maxnum` and `minnum` rules, `fmaximum` and `fminimum` the IEEE 754-2019 rules, each composed as in chapter 10.

## 7.6 Volatile

| Case | Treatment |
| :--- | :--- |
| volatile load, store, `memcpy`, `memset`, `memmove` | `m` bit 4; order among volatile accesses is preserved; width is preserved: a volatile access is never split. A volatile access that would need legalisation (odd width, unsupported vector) is refused |
| volatile atomic, volatile `cmpxchg` or `atomicrmw` | **gap LLV-G03**: VBF atomic operations have no memory byte. Refused (`ERR_LLVM_VOLATILE_ATOMIC_UNSUPPORTED`); OQ-LLV-09 asks to state that VBF atomics are never merged or duplicated, which would allow them |
| volatile `atomicrmw` lowered to a loop | refused (a loop may access the cell more than once) |
| device memory ordering | the producer's fences only; nothing is added |
