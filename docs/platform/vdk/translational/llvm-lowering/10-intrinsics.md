# 10. Intrinsics

## 10.1 Scale and honesty statement

Counted from the headers of the pinned release: **506** target independent intrinsic names (`IntrinsicEnums.inc`; one name may be overloaded over many types) and **12,430** target specific names in the `Intrinsics<Target>.h` headers (1,713 of them x86). This set gives a **designed** disposition for each of the 506 by family. None is implemented. No intrinsic is considered supported before its own test exists.

Dispositions: **D** one VBF operation (shape and width conditions apply); **X** expansion into several VBF operations; **R** needs a closed runtime-support function; **Z** dropped, no effect on meaning; **C** consumed by another stage (coroutine split, debug records); **F** refused. In the other chapters' St letters these are A, E, R2, D, E and R.

| Disposition | Names | Share |
| :-: | --: | --: |
| D | 40 | 8% |
| X | 167 | 33% |
| R | 36 | 7% |
| Z | 24 | 5% |
| C | 28 | 6% |
| F | 211 | 42% |
| total | 506 | |

The large X count is mostly the 94 vector predicated forms; the large F count is constrained floating point (49), Objective-C (32) and assorted runtime features. The table was produced by a private classification script over the name list; it is a plan, not a test result.

## 10.2 Families

| Family | Disposition | Names | Examples (without `llvm.`) |
| :--- | :-: | --: | :--- |
| integer bit operations | D | 5 | `bitreverse`, `bswap`, `ctlz`, `ctpop`, ... |
| integer min, max, abs, compare, funnel shift, pointer mask | X | 10 | `abs`, `fshl`, `fshr`, `ptrmask`, ... |
| saturating add and subtract | D | 4 | `sadd.sat`, `ssub.sat`, `uadd.sat`, `usub.sat` |
| overflow-reporting and saturating shift arithmetic | X | 8 | `sadd.with.overflow`, `smul.with.overflow`, `sshl.sat`, `ssub.with.overflow`, ... |
| fixed-point multiply | X | 4 | `smul.fix`, `smul.fix.sat`, `umul.fix`, `umul.fix.sat` |
| fixed-point divide | F | 4 | `sdiv.fix`, `sdiv.fix.sat`, `udiv.fix`, `udiv.fix.sat` |
| float exact operations and saturating conversion | D | 5 | `fabs`, `fma`, `fptosi.sat`, `fptoui.sat`, ... |
| float helpers expanded (sign, minimum and maximum families, class test, half conversion, fmuladd, fence) | X | 13 | `arithmetic.fence`, `canonicalize`, `convert.from.fp16`, `convert.to.fp16`, ... |
| float rounding to integral | R | 11 | `ceil`, `floor`, `llrint`, `llround`, ... |
| float elementary functions | R | 23 | `acos`, `asin`, `atan`, `atan2`, ... |
| constrained floating point | F | 49 | `experimental.constrained.acos`, `experimental.constrained.asin`, `experimental.constrained.atan`, `experimental.constrained.atan2`, ... |
| floating environment and rounding mode | F | 9 | `fptrunc.round`, `get.fpenv`, `get.fpmode`, `get.rounding`, ... |
| block memory | D | 5 | `memcpy`, `memcpy.inline`, `memmove`, `memset`, ... |
| element-atomic and pattern block memory, relative load | X | 5 | `experimental.memset.pattern`, `load.relative`, `memcpy.element.unordered.atomic`, `memmove.element.unordered.atomic`, ... |
| traps and prefetch | D | 4 | `debugtrap`, `prefetch`, `trap`, `ubsantrap` |
| thread-local address | D | 1 | `threadlocal.address` |
| object size, constant query, sanitizer permission | X | 4 | `allow.runtime.check`, `allow.ubsan.check`, `is.constant`, `objectsize` |
| lifetime, invariant, assumption, expectation and annotation hints | Z | 24 | `annotation`, `assume`, `codeview.annotation`, `donothing`, ... |
| counters | R | 2 | `readcyclecounter`, `readsteadycounter` |
| stack, frame, register and code-pointer access | F | 17 | `addressofreturnaddress`, `adjust.trampoline`, `clear_cache`, `frameaddress`, ... |
| variadic argument access (until va operations exist) | F | 3 | `va_copy`, `va_end`, `va_start` |
| vector reductions with exact VBF byte | D | 11 | `vector.reduce.add`, `vector.reduce.and`, `vector.reduce.fadd`, `vector.reduce.fmul`, ... |
| vector reverse | D | 1 | `vector.reverse` |
| vector float min and max reductions, extract, insert, splice, interleave | X | 22 | `stepvector`, `vector.deinterleave2`, `vector.deinterleave3`, `vector.deinterleave4`, ... |
| masked load, store, gather, scatter | D | 4 | `masked.gather`, `masked.load`, `masked.scatter`, `masked.store` |
| compress and expand memory, matrix | X | 6 | `masked.compressstore`, `masked.expandload`, `matrix.column.major.load`, `matrix.column.major.store`, ... |
| vector-predicated operations | X | 94 | `experimental.vp.reverse`, `experimental.vp.splat`, `experimental.vp.splice`, `experimental.vp.strided.load`, ... |
| scalable-vector length and newer experimental vector operations | F | 12 | `experimental.cttz.elts`, `experimental.get.vector.length`, `experimental.vector.compress`, `experimental.vector.extract.last.active`, ... |
| coroutine intrinsics of the returned-continuation and async lowerings | F | 12 | `coro.async.context.alloc`, `coro.async.context.dealloc`, `coro.async.resume`, `coro.async.size.replace`, ... |
| coroutine intrinsics removed by the pinned split pipeline | C | 24 | `coro.align`, `coro.alloc`, `coro.alloca.alloc`, `coro.alloca.free`, ... |
| debug intrinsics (auto-upgraded to debug records) | C | 4 | `dbg.assign`, `dbg.declare`, `dbg.label`, `dbg.value` |
| exception type id | X | 1 | `eh.typeid.for` |
| other exception intrinsics (setjmp style, Windows asynchronous, frame access) | F | 17 | `eh.dwarf.cfa`, `eh.exceptioncode`, `eh.exceptionpointer`, `eh.recoverfp`, ... |
| garbage collection, statepoints, stack maps, patch points | F | 11 | `experimental.gc.get.pointer.base`, `experimental.gc.get.pointer.offset`, `experimental.gc.relocate`, `experimental.gc.result`, ... |
| deoptimisation, guards, convergence | F | 6 | `experimental.convergence.anchor`, `experimental.convergence.entry`, `experimental.convergence.loop`, `experimental.deoptimize`, ... |
| Objective-C reference counting | F | 32 | `objc.arc.annotation.bottomup.bbend`, `objc.arc.annotation.bottomup.bbstart`, `objc.arc.annotation.topdown.bbend`, `objc.arc.annotation.topdown.bbstart`, ... |
| pointer authentication, type tests, CFI | F | 11 | `icall.branch.funnel`, `ptrauth.auth`, `ptrauth.blend`, `ptrauth.resign`, ... |
| instrumentation (profiling, address sanitizers) | F | 13 | `asan.check.memaccess`, `hwasan.check.memaccess`, `hwasan.check.memaccess.fixedshadow`, `hwasan.check.memaccess.shortgranules`, ... |
| other target-shaped intrinsics (hardware loops, BPF relocation, preallocated, asm goto, Swift) | F | 15 | `call.preallocated.arg`, `call.preallocated.setup`, `call.preallocated.teardown`, `callbr.landingpad`, ... |

## 10.3 Direct mappings

| Intrinsic | VBF |
| :--- | :--- |
| `ctpop`, `ctlz`, `cttz`, `bswap`, `bitreverse` | `popcnt`, `clz`, `ctz`, `bswap`, `bitrev` |
| `sadd.sat`, `uadd.sat`, `ssub.sat`, `usub.sat` | `add.sat.s`, `add.sat.u`, `sub.sat.s`, `sub.sat.u`; vectors `vec.sadd_sat` and others |
| `fma`, `sqrt`, `fabs` | `fma`, `fsqrt`, `fabs`, `vec.fma`, `vec.sqrt`, `vec.abs` |
| `fptosi.sat`, `fptoui.sat` | `fptosi.sat`, `fptoui.sat`, `vec.fptosi`, `vec.fptoui` |
| `memcpy`, `memcpy.inline`, `memmove`, `memset`, `memset.inline` | `memcpy`, `memmove`, `memset` with `m` (volatile bit from the flag operand). LLVM `memcpy` allows equal source and destination; VBF `memcpy` forbids overlap, so `memmove` is used unless distinctness is proven |
| `trap`, `debugtrap`, `ubsantrap` | `trap 7` (`unreachable` reason); the check kind goes to recovery. `debugtrap` may continue in LLVM; trapping is chosen and reported |
| `prefetch` | `cache.prefetch`; locality 0 mapped to level 1, 1 to 3, 2 to 2, 3 to 1; instruction prefetch dropped |
| `threadlocal.address` | `gaddr` |
| `vector.reduce.add`, `mul`, `and`, `or`, `xor`, `smax`, `smin`, `umax`, `umin` | `vec.reduce` bytes 0, 1, 2, 3, 4, 6, 5, 7, 13 |
| `vector.reduce.fadd`, `fmul` | bytes 8, 10 then combined with the start value; `reassoc` permits byte 9 for `fadd` |
| `vector.reverse` | `vec.reverse` |
| `masked.load`, `store`, `gather`, `scatter` | `vec.maskedload`, `vec.maskedstore`, `vec.gather`, `vec.scatter`; gather and scatter need a common base and an index vector recovered from the pointer vector, else lane by lane |

## 10.4 Important expansions

| Intrinsic | Expansion |
| :--- | :--- |
| `smax`, `smin`, `umax`, `umin`, `abs`, `scmp`, `ucmp` | compare and `select`; `abs` uses `neg.wrap` |
| `fshl`, `fshr` | `rotl`, `rotr` when both inputs are equal; otherwise shifts and `or`, with the amount reduced modulo the width and the zero amount handled without an oversized shift |
| `sadd.with.overflow` and the other five | wrapping result plus the overflow bit (`add.carry.out` for unsigned add; sign comparison for signed; `mul.wide.*` for multiply), packed with `insert`. The VBF trapping forms are not usable |
| `maxnum`, `minnum` | if one operand is NaN return the other, else compare; signed zero choice as LLVM permits |
| `maximum`, `minimum`, `maximumnum`, `minimumnum` | explicit NaN and signed zero tests |
| `copysign`, `is.fpclass`, `fabs` on vectors | integer bit tests on the `bitcast` value |
| `ptrmask` | `gep.byte p, (ptrtoint(p) & mask) - ptrtoint(p)`, keeping the provenance of `p` |
| `objectsize` | the exact size when the allocation is visible, else the "unknown" constant selected by its flag |
| `is.constant` | `false` unless the operand is a literal constant in the input |
| `expect`, `ssa.copy`, `launder.invariant.group`, `strip.invariant.group`, annotations | the first operand |
| `vp.*` | the base operation under the mask, lanes at or beyond the explicit length untouched; memory forms touch no disabled lane |
| `matrix.*` | loops over the flattened vector |
| `memcpy.element.unordered.atomic` and relatives | a loop of relaxed atomic accesses of the element size |
| `smul.fix` family | `mul.wide`, shift, saturation test |

## 10.5 Runtime-support family

Rounding to integral and the elementary functions have no VBF operation (the registry has words such as `$floor`, `$ceil`, `$exp`, `$sin`, but the VBF operation set has no matching opcode). Each becomes a call to a closed `frt_llvm_<name>` import of namespace `0x46525421` (derived from LLV-P01), execution class COMPUTE. Elementary functions are not required by LLVM to be correctly rounded, so results may differ from the producer's libm; the runtime-support versions must be deterministic across targets. A vector call is split into lanes.

`readcyclecounter` and `readsteadycounter` are runtime calls that a determinism profile refuses.

## 10.6 Target intrinsics

All 12,430 are **refused at L1** (`ERR_LLVM_TARGET_INTRINSIC`): VBF has no target intrinsics ([`vbf/6`](../../../vbf/6-operation-set.md) Section 15). Two later routes:

1. **Idiom table**: a closed, per intrinsic list that rewrites a target intrinsic into portable operations with proven equal results (for example integer lane minima, widening dot products, byte shuffles with constant masks). Each row needs a differential test on real hardware.
2. **L3 sealed payload**: the whole function (not the single call) is compiled by a pinned compiler into object code and sealed in `FPAY` (chapter 11 Section 11.4). The module is then bound to that target.

## 10.7 Library calls that look like intrinsics

IR calls `@malloc`, `@printf`, `@memcmp` and others by name. These are **external symbols**, not intrinsics, and are resolved by the link environment (chapter 13). The lowering never assumes the C library meaning of a name just because it matches, even if the `alloc-family` or `builtin` attributes claim it.
