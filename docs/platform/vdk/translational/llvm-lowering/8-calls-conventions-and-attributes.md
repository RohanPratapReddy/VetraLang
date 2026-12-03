# 8. Calls, calling conventions and attributes

## 8.1 Call forms

| LLVM | VBF |
| :--- | :--- |
| direct call, matching function type | `call X L` |
| indirect call | `ptrcast` to `ptr<fn type>`, `call.ind v t L` with the call site type |
| direct call whose call site type differs from the definition | accepted as `call.ind` when both types have the same ABI classification, else R (`ERR_LLVM_CALL_TYPE_MISMATCH`) |
| `tail` | ordinary `call` (a permission, not a request) |
| `musttail` | `tailcall`, `tailcall.ind`; the `ret` that follows is folded into it. A callee result type that differs is R |
| `notail` | ordinary `call` |
| variadic call | the `fnvar` callee type; C ABI only |
| `noreturn` call | followed by `unreachable` |

VBF requires a target without guaranteed tail calls to refuse the module; this is correct for `musttail`.

## 8.2 Calling conventions

The convention is a property of the VBF entity: `ABI_C` or the Vetra convention ([`vbf/7`](../../../vbf/7-target-independence-and-layout.md) Section 3). A function is **closed** when it has local linkage, its address is not taken and every call site is in the set.

| LLVM convention (pinned `CallingConv.h`) | Closed function | Open or external |
| :--- | :--- | :--- |
| `ccc` | Vetra convention | `ABI_C` |
| `fastcc`, `coldcc`, `preserve_mostcc`, `preserve_allcc`, `preserve_nonecc`, `cxx_fast_tlscc`, `anyregcc` without patch points | Vetra convention | R |
| `tailcc`, `swifttailcc`, `ghccc`, `cc 11` (HiPE) | Vetra convention; calls marked `tail` or `musttail` become `tailcall` | R |
| `swiftcc` | Vetra convention if no `swifterror`, `swiftself`, `swiftasync` | R |
| `x86_64_sysvcc` on a SysV triple, `win64cc` on a Windows triple | as `ccc` | `ABI_C` |
| the other of those two on the same processor, `x86_regcallcc`, `x86_vectorcallcc`, `x86_stdcallcc`, `x86_fastcallcc`, `x86_thiscallcc`, `aarch64_vector_pcs`, `aarch64_sve_vector_pcs`, ARM64EC thunks, RISC-V vector conventions | Vetra convention if closed and free of scalable types | R |
| interrupt conventions (`x86_intrcc`, `avr_intrcc`, `m68k_intrcc`, `msp430_intrcc`), `cfguard_checkcc`, `graalcc`, AArch64 SME support conventions | R | R |
| GPU kernel and shader conventions (`ptx_kernel`, `ptx_device`, `amdgpu_*`, `spir_kernel`, `spir_func`) | R at L1 (chapter 11) | R |
| numbered `cc n` not listed | R | R |

## 8.3 The ABI problem

The IR of a C compiler has **already applied** the target ABI: small structs appear as register sized scalars, large ones as `byval` or `sret` pointers. A VBF back end applies the ABI again to the abstract signature. The lowering must make the second application place values exactly where the first one meant them.

| IR shape | Output on `ABI_C` entities |
| :--- | :--- |
| scalar and pointer parameters | unchanged |
| `signext`, `zeroext` on `i1`, `i8`, `i16` (and `i32` where the target ABI demands) | the parameter or result is widened to `i32` (`i64` where the ABI says) with explicit `sext` or `zext`; VBF integers have no signedness |
| `byval(T) align n` | a by-value parameter of the struct type `T` only if the ABI classification of `T` is "in memory" at that position; the callee gets a stack slot holding the copy. Otherwise R |
| `sret(T)` | the VBF function returns `T`; the callee builds it in a slot and returns the loaded value; callers store the result to their slot. Valid only if the target classifies `T` as returned in memory |
| first-class aggregate parameter or result (`{ i64, i64 }`, arrays) | **flattened into scalars** for parameters, because LLVM assigns the elements independently, which is not how a C ABI passes a struct; for results, accepted only when the element registers equal the C classification of the struct, else R |
| `inreg`, `byref`, `inalloca`, `preallocated`, `nest`, `swiftself`, `swifterror`, `swiftasync` | R on open functions (`inreg` is ignored on closed ones) |
| `i128`, `f80`, `fp128`, vector parameters | accepted when the pinned ABI table of the target marks the type as compatible; else R |

Every ABI row is verified by calling in both directions between a clang compiled object and the translated function (chapter 16). Closed functions need none of this.

## 8.4 Parameter and return attributes

| Attributes | Treatment |
| :--- | :--- |
| `zeroext`, `signext`, `byval`, `sret` | Section 8.3 |
| `align`, `nonnull`, `dereferenceable`, `dereferenceable_or_null`, `range`, `nofpclass`, `noundef`, `initializes` | chapter 6 Section 6.7: dropped |
| `noalias`, `captures`, `nofree`, `readnone`, `readonly`, `writeonly`, `writable`, `dead_on_unwind`, `dead_on_return` | dropped |
| `returned`, `allocptr`, `allocalign` | dropped |
| `immarg`, `elementtype` | checked by the reader; consumed |
| unknown attribute | R |

## 8.5 Function attributes

| Attributes | Treatment |
| :--- | :--- |
| `alwaysinline`, `noinline` | `INLINE_ALWAYS`, `INLINE_NEVER` |
| `cold`, `minsize`, `optsize` | `COLD` for `cold`; the others D |
| `noreturn` | `NORETURN` when the body has no `ret` (checked) |
| `memory(...)`, `nosync`, `nounwind`, `willreturn`, `speculatable` | `PURE` only if the lowered body itself passes the VBF effects check; never from the attribute alone |
| `nounwind` | calls to it use `call` instead of `invoke` only when the callee is translated and checked, otherwise the input's choice stands |
| `uwtable`, `frame-pointer`, `inlinehint`, `hot`, `norecurse`, `nofree`, `mustprogress`, `nomerge`, `noduplicate`, `jumptable`, `allockind`, `allocsize`, `alloc-family`, `builtin`, `nobuiltin`, `vscale_range` (see chapter 11) | D or noted |
| `target-cpu`, `target-features`, `tune-cpu` | recorded in `RFRC`; features beyond the target baseline are irrelevant after lowering to portable operations, but a function that needs them for **meaning** (target intrinsics) is already refused |
| `convergent` | R on CPU targets only when a convergence token is present, else D |
| `presplitcoroutine` | chapter 9 |
| `naked`, `strictfp`, `returns_twice`, `thunk` with `musttail` varargs | R |
| `safestack`, `shadowcallstack`, `ssp`, `sspreq`, `sspstrong`, `sanitize_*`, `speculative_load_hardening`, `nocf_check`, `hybrid_patchable`, `fn_ret_thunk_extern` | hardening requests: D with a warning; R under a policy that requires the input's hardening to be preserved (OQ-LLV-10) |
| `null_pointer_is_valid` | R: address 0 is a trap in the output |

## 8.6 Operand bundles

| Bundle | Treatment |
| :--- | :--- |
| `funclet` | consumed by funclet lowering |
| `llvm.assume` bundles (`align`, `nonnull`, `dereferenceable`, ...) | dropped with the assume |
| `deopt`, `gc-transition`, `gc-live`, `preallocated`, `cfguardtarget`, `ptrauth`, `kcfi`, `convergencectrl`, `clang.arc.attachedcall` | R (`kcfi` and `cfguardtarget` are CFI requests: same policy as hardening) |
| unknown bundle | R |
