# 9. Exception handling and coroutines

## 9.1 What VBF offers

`invoke` and `invoke.ind` with a normal and an unwind edge; a pad block (the unwind target) with exactly one parameter, the exception pointer; `resume v`; and, with feature `POLY`, `exc.class v` which returns a closed class id of a foreign exception object ([`vbf/32`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) Section 8; pending confirmation as an opcode). Unwind tables are derived by the back end; a personality function is not stored. Feature `EH`.

## 9.2 Personalities

| Personality | Style | St |
| :--- | :--- | :-: |
| `__gxx_personality_v0`, `__gxx_personality_seh0` | `landingpad`, C++ | E |
| `rust_eh_personality` | `landingpad` or funclets; cleanup only in ordinary Rust code | E for cleanup pads; catching pads map to the panic rules of the Rust path |
| `__CxxFrameHandler3`, `__CxxFrameHandler4` | funclets | E |
| `__C_specific_handler`, `_except_handler3` (structured exceptions with filters, hardware faults) | funclets, asynchronous | R |
| Objective-C, Ada, D, SjLj, WebAssembly and unknown personalities | | R |

A translated throw and catch interoperate only inside the translated unit and the Vetra runtime. No unwind crosses a block boundary (translational-engine Section 23.1 rule 3).

## 9.3 `invoke`

| Part | Rule |
| :--- | :--- |
| normal edge | a dedicated block whose leading parameter is the call result, followed by a branch to the original destination with its other `phi` values |
| unwind edge | a dedicated pad block per `invoke` when the destination has `phi` nodes: it receives the exception pointer and branches to the shared dispatch block with the pointer and the `phi` values |
| callee proven unable to unwind | `call` |

## 9.4 `landingpad`

LLVM yields `{ ptr, i32 }`: the object and a selector chosen by the personality from the clause list. VBF yields the pointer only. The lowering builds the selector.

| Element | Lowering |
| :--- | :--- |
| `catch ptr @T` | `k = exc.class(obj)`; test `k` against the set of class ids that `@T` catches (itself and its derived classes, computed at translation from the type information constants of the unit) |
| `catch ptr null` | matches everything |
| `filter [..]` | matches when the class is **not** in the list; the selector is negative |
| clause order | tests in written order; the first match fixes the selector |
| no match, `cleanup` present | selector 0 |
| no match, no `cleanup` | `resume obj`: LLVM would not have entered the frame, so the pad must pass the exception on unchanged |
| `llvm.eh.typeid.for(@T)` | the constant selector assigned to `@T` in this function |
| `extractvalue` of the pair | the pointer or the selector value |
| `resume { ptr, i32 }` | `resume` of field 0 |
| `@__cxa_throw`, `__cxa_begin_catch`, `__cxa_end_catch`, `__cxa_rethrow`, `__cxa_allocate_exception` | closed runtime-support functions `frt_llvm_*`, mirroring the C++ set |

A type information object whose hierarchy cannot be read from the unit makes the catch refused (`ERR_TRANSLATE_LOWERING_EH_UNSUPPORTED`). Without `POLY` operations the whole of Section 9.4 except cleanup-only pads is refused.

## 9.5 Funclets

OBSERVED shape for `x86_64-pc-windows-msvc`: `catchswitch within none [label %4] unwind label %12`, `catchpad within %3 [ptr @"??_R0H@8", i32 0, ptr %1]`, `catchret from %5 to label %7`, nested `cleanuppad within %13 []`, calls carrying `[ "funclet"(token %10) ]`.

| LLVM | Lowering |
| :--- | :--- |
| funclet colouring | blocks reachable from two funclets are cloned per colour first |
| `catchswitch` | a pad block that tests the `catchpad` handlers in order with `exc.class`; if none matches it continues at the `unwind` destination (the parent dispatch with the same exception) or `resume`s when it is `unwind to caller` |
| `catchpad` arguments | type descriptor, adjectives (by value or by reference), catch object slot. A runtime-support call initialises the slot; unknown adjective bits are refused |
| `catchret` | end of catch (runtime-support call), `br` |
| `cleanuppad` | plain blocks entered with the exception value |
| `cleanupret ... unwind to caller` | `resume` |
| `cleanupret ... unwind label %x` | `br` to the dispatch of `%x` with the exception value |
| calls inside a funclet | the bundle is dropped; the unwind destination of an `invoke` there already states the target |
| call inside a funclet that may unwind without `invoke` | undefined unless `nounwind`; lowered as `call` |
| `__std_terminate` | `trap` |
| tokens | disappear |

## 9.6 `setjmp`, `longjmp` and asynchronous exceptions

`llvm.eh.sjlj.*`, functions marked `returns_twice`, and calls that the link environment resolves to `setjmp` or `longjmp` are refused (`ERR_TRANSLATE_LOWERING_FORBIDDEN`). `llvm.seh.*` and `/EHa` markers are refused.

## 9.7 Coroutines

Two states of LLVM coroutine IR exist: **pre-split** (`presplitcoroutine`, `llvm.coro.*`) and **post-split** (ordinary functions). Only post-split code is lowered.

OBSERVED with a three line C++20 coroutine at `-O1 -Xclang -disable-llvm-passes` (2 occurrences of `presplitcoroutine`): `opt -passes='coro-early,cgscc(coro-split),coro-cleanup'` exits 0 and leaves no `llvm.coro.` call; compiled normally at `-O1` the same source yields `@_Z1gv`, `@_Z1gv.resume` and `@_Z1gv.destroy`.

| Case | Rule |
| :--- | :--- |
| input already split | ordinary lowering: the frame is memory, resume and destroy are function pointers in it, resumption is `call.ind` (or `tailcall.ind` for `musttail`) |
| pre-split, switched-resume lowering (C++) | the fixed provider pipeline above, recorded in the pins; then verify again |
| returned-continuation and asynchronous lowerings (Swift, MLIR users) | R |
| split output that still has a `llvm.coro.*` call | R |
| mapping to `async.spawn`, `async.await` or `stmac` | **not done**: after the split the intent is gone. A source level path (C++ or Rust set) maps coroutines to Vetra constructs; this one keeps them as plain functions |

Running a pass changes the function set; recovery text (chapter 14) stores the **input** module, and `RFNM` marks split functions with their origin.
