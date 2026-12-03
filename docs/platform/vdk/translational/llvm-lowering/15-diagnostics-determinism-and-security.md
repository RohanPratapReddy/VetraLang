# 15. Diagnostics, determinism and security

## 15.1 Error numbers

Existing `PolyglotError` members are used first: front end missing, version, hash, probe and capability (`E1-1000` to `E1-1004`), limit exceeded (`E1-1015`), forbidden construct (`E1-1019`), layout mismatch (`E1-1021`), exception shape (`E1-1022`), symbol conflict (`E1-1025`). Module verification is `E9467`, recovery is `DcvbfError`.

**Proposed** enum `LlvmLoweringError`, band `E1-2700..E1-2779` (LLV-P16; not registered). Neighbouring proposals seen on 2026-12-03 end at `E1-2579` (Rust); `E1-2400..E1-2479` are the bypass and sync designs. The 64-bit error word of `E1-n` is `0x00_000001_` followed by `n` in hexadecimal.

| Number | Name | Raised when | Chapter |
| :--- | :--- | :--- | :-: |
| `E1-2700` | `ERR_LLVM_INPUT_FORM_UNSUPPORTED` | object file, MIR, other non IR input | 1 |
| `E1-2701` | `ERR_LLVM_CONTAINER_INVALID` | bad wrapper or archive | 1 |
| `E1-2702` | `ERR_LLVM_VERSION_UNSUPPORTED` | producer major, epoch, missing identification, undeclared text version | 1 |
| `E1-2703` | `ERR_LLVM_PROVIDER_REJECTED` | `llvm-as`, `llvm-dis` or verifier failure | 1 |
| `E1-2704` | `ERR_LLVM_PROVIDER_RESOURCE` | provider crash, time or memory limit | 2 |
| `E1-2705` | `ERR_LLVM_UNKNOWN_CONSTRUCT` | text outside the reader grammar | 2 |
| `E1-2706` | `ERR_LLVM_IR_INVALID` | an `LLV-V` check fails | 2 |
| `E1-2707` | `ERR_LLVM_TARGET_UNSUPPORTED` | triple outside chapter 3 | 3 |
| `E1-2708` | `ERR_LLVM_TARGET_MISMATCH` | triple differs from the request or between modules | 3 |
| `E1-2709` | `ERR_LLVM_DATALAYOUT_MISMATCH` | unparsable or non pinned layout | 3 |
| `E1-2710` | `ERR_LLVM_TYPE_UNSUPPORTED` | `ppc_fp128`, huge integer, target type, tile type | 3 |
| `E1-2711` | `ERR_LLVM_CONSTANT_UNSUPPORTED` | `ptrauth` and other refused constants | 4 |
| `E1-2712` | `ERR_LLVM_GLOBAL_UNSUPPORTED` | section with meaning, partition, prefix data, unknown special global | 4 |
| `E1-2713` | `ERR_LLVM_LINKAGE_UNSUPPORTED` | unresolvable `ifunc` or linkage combination | 4 |
| `E1-2714` | `ERR_LLVM_SYMBOL_UNRESOLVED` | external symbol without a provider | 13 |
| `E1-2715` | `ERR_LLVM_LINK_ODR_MISMATCH` | differing `_odr` copies | 4 |
| `E1-2716` | `ERR_LLVM_LINK_COMDAT_MISMATCH` | comdat selection rule violated | 4 |
| `E1-2717` | `ERR_LLVM_INIT_NO_POINT` | constructors or address stores with no entry to run them | 4 |
| `E1-2718` | `ERR_LLVM_BLOCKADDRESS_ESCAPES` | label address used outside the accepted shapes | 6 |
| `E1-2719` | `ERR_LLVM_STACK_RESTORE_UNSUPPORTED` | stack save and restore inside a cycle | 5 |
| `E1-2720` | `ERR_LLVM_ATOMIC_UNSUPPORTED` | size or alignment | 7 |
| `E1-2721` | `ERR_LLVM_VOLATILE_ATOMIC_UNSUPPORTED` | volatile atomic access, unsplittable volatile access | 7 |
| `E1-2722` | `ERR_LLVM_SYNCSCOPE_UNSUPPORTED` | target specific scope | 7 |
| `E1-2723` | `ERR_LLVM_CALLCONV_UNSUPPORTED` | chapter 8 table | 8 |
| `E1-2724` | `ERR_LLVM_ABI_SHAPE_UNSUPPORTED` | `byval`, `sret`, aggregate or other shape that cannot be reproduced | 8 |
| `E1-2725` | `ERR_LLVM_CALL_TYPE_MISMATCH` | incompatible call site type | 8 |
| `E1-2726` | `ERR_LLVM_ATTRIBUTE_UNSUPPORTED` | refused or unknown attribute | 8 |
| `E1-2727` | `ERR_LLVM_BUNDLE_UNSUPPORTED` | refused operand bundle | 8 |
| `E1-2728` | `ERR_LLVM_HARDENING_NOT_PRESERVED` | policy requires hardening that would be lost | 8 |
| `E1-2729` | `ERR_LLVM_PERSONALITY_UNSUPPORTED` | personality outside chapter 9 | 9 |
| `E1-2730` | `ERR_LLVM_COROUTINE_UNSUPPORTED` | refused lowering style or residue after the split | 9 |
| `E1-2731` | `ERR_LLVM_INTRINSIC_UNKNOWN` | unknown `llvm.` name or wrong signature | 10 |
| `E1-2732` | `ERR_LLVM_INTRINSIC_UNSUPPORTED` | disposition F | 10 |
| `E1-2733` | `ERR_LLVM_TARGET_INTRINSIC` | target specific intrinsic | 10 |
| `E1-2734` | `ERR_LLVM_INLINE_ASM` | inline assembly or `callbr` | 11 |
| `E1-2735` | `ERR_LLVM_MODULE_ASM` | `module asm` | 11 |
| `E1-2736` | `ERR_LLVM_SCALABLE_VECTOR` | scalable vector without an exact `vscale` | 11 |
| `E1-2737` | `ERR_LLVM_ADDRESS_SPACE` | unsupported or non integral address space | 11 |
| `E1-2738` | `ERR_LLVM_FP_ENVIRONMENT` | constrained operations, `strictfp`, denormal modes | 6 |
| `E1-2739` | `ERR_LLVM_METADATA_UNSUPPORTED` | metadata or module flag that requests behaviour | 12 |
| `E1-2740` | `ERR_LLVM_MACHINE_IR` | machine IR | 12 |
| `E1-2741` | `ERR_LLVM_RECOVERY_LIMIT` | recovery requested and cannot be recorded | 14 |
| `E1-2742` | `ERR_LLVM_SEALED_NOT_ALLOWED` | only L3 could accept the input and the request does not allow it | 11 |

`E1-2743..E1-2779` are unused.

Examples (UNVERIFIED): `E1-2718` is `0x00_000001_00000A9E`; `E1-2721` is `0x00_000001_00000AA1`; `E1-2733` is `0x00_000001_00000AAD`; `E1-2736` is `0x00_000001_00000AB0`.

Language neutral causes keep their existing numbers even where a chapter names the LLVM specific one; the specific member is used only when it says more.

## 15.2 Diagnostic content

Error word, input file (logical name), symbol and block, instruction text (escaped, truncated), byte span in the canonical text, source position from debug locations when present, the LLVM construct, and one sentence saying what to change (for example the compiler flag that avoids it: `-fno-vectorize` for target intrinsics produced by vectorisation, `-fno-asynchronous-unwind-tables` where relevant). All refusals of one function are collected; at most 100 per module. Provider messages are attached as data.

## 15.3 Determinism

| Rule |
| :--- |
| the result is a function of input bytes, pins, target, flags and link environment |
| no dependence on use list order, predecessor order in the printed text, hash table iteration, paths, time or host |
| entity order: file order of definitions, then discovery order |
| legalisation choices are fixed by type, never by host processor features |
| value and metadata numbers of the input do not appear in the core |
| every translation is run twice in the conformance gate; a difference is `ERR_TRANSLATE_NONDETERMINISTIC` |
| runtime-support mathematical functions are deterministic; counters are excluded by the determinism profile |

## 15.4 Cache key

SHA-256 over: input bytes, input form, declared version, pins of every provider used, engine version, target triple, profile, request flags (`llvm_allow_upgrade`, `llvm_allow_sealed`, `llvm_strict_fp`, `llvm_keep_assumptions`), link environment, runtime-support table version.

## 15.5 Security summary

| Threat | Control |
| :--- | :--- |
| crafted input exploits a provider | sandboxed spawn, no network, resource limits; where no sandbox exists, `--untrusted` refuses (PGX-7) |
| provider replaced | hash pins (PGX-5) |
| IR forges pointers or calls | foreign domain, capabilities of the block, closed symbol resolution, no run time lookup by name |
| hidden behaviour through initializers | `llvm.global_ctors` run only in the init phase of an allowed module (PGX-11) |
| payload smuggling through assembly or sections | refused unless an explicit sealed request |
| deserialisation of foreign objects | none: IR is parsed, never executed during translation |
| translation of code that relied on undefined behaviour for a check | a check removed by the producer's optimiser stays removed. This path cannot restore it; it is stated in the build report |

An LLVM module that was optimised under assumptions of undefined behaviour is **not** made safe by translation. VBF guarantees defined behaviour of what is translated, not correctness of the producer.
