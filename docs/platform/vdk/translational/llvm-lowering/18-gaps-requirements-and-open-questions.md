# 18. Gaps, requirements and open questions

## 18.1 Gaps in VBF or DCVBF found by this design

| Id | Gap | Effect here | Possible change (proposal) |
| :--- | :--- | :--- | :--- |
| LLV-G01 | `DATA` relocations cannot target a `GLOBAL` entity | initialization function | relocation target kind "entity" (LLV-P28) |
| LLV-G02 | no stack save and restore | refusal in loops | `stack.mark`, `stack.release` (LLV-P29) |
| LLV-G03 | atomic operations have no memory byte | volatile atomics refused | a flags byte on atomics, or a statement that they are never merged or duplicated (LLV-P27) |
| LLV-G04 | scalable vectors are a type without a usable operation set | refusal | `vscale` query, predicated memory operations (LLV-P26) |
| LLV-G05 | `DBGS` layout pending | no variables in debug output | |
| LLV-G06 | vector shapes limited to 8 to 64 bytes and six lane types; no vector integer division, vector float flags or most unordered vector compares | expansion, size and speed loss | |
| LLV-G07 | recovery text limit of 4 MiB per block; no binary text | large modules and bitcode bytes unrecoverable | a binary recovery segment, a module sized block |
| LLV-G08 | no variadic definition operations | refusal | `va.*` (LLV-P24, shared with the C and C++ proposal) |
| LLV-G09 | no rounding to integral or elementary function operations | runtime-support calls | operations for the exact roundings |
| LLV-G10 | no signedness or extension on `ABI_C` signatures | explicit widening, some shapes refused | extension flags per parameter |
| LLV-G11 | contents of a fresh `alloca` not stated | zeroing writes | state it in `vbf/6` |
| LLV-G12 | no constrained floating point, no environment | refusal | R8-VBF-14 |
| LLV-G13 | `exc.class` and the other polyglot operations are pending as opcodes | catching refused until confirmed | |

## 18.2 What cannot be translated (summary)

Inline and module assembly (except trivial barriers), all target intrinsics at L1, constrained floating point, most garbage collection and statepoint features, Objective-C and Swift runtime IR, returned-continuation and asynchronous coroutines, `setjmp` style and asynchronous exceptions, non zero address spaces and GPU triples (first phase), non integral pointers, scalable vectors without exact `vscale`, big-endian and 32 bit targets (first phase), machine IR.

How much real world IR that excludes has **not been measured**. Optimised code for x86-64 commonly contains target intrinsics from builtins and C library headers contain inline assembly; the acceptance rate must be reported from the corpus of chapter 16 before any claim.

## 18.3 Proposals

| Id | Proposal |
| :--- | :--- |
| LLV-P01 | `lang_id` 33 `llvm_ir` (free range `33..63`) |
| LLV-P02 to P05 | `tool_id` 52 `llvm_dis`, 53 `llvm_as`, 54 `llvm_opt`, 55 `llvm_link` |
| LLV-P06 | reader limits of chapter 2 |
| LLV-P10 | mirrored operation words `0x20` / `0x01200000..0x012001F4` |
| LLV-P11 to P13 | record heads `0x01203kkk`, `0x012031tt`, `0x01202000..0x01202004` |
| LLV-P14 | native namespace `0x46525421`, table `frt_llvm_*` |
| LLV-P15 | `RFRC` items `0x2120..0x2128` |
| LLV-P16 | `LlvmLoweringError` `E1-2700..E1-2779` |
| LLV-P24, P25 | `va.*` words `0x01200200..0x01200203`, signal fence `0x01200205` |
| LLV-P26 to P29 | VBF revisions of Section 18.1 |

All are pending. None was written to a registry. Words await one shared cross language scheme.

## 18.4 Requirement ledger

| Id | Requirement | Chapter |
| :--- | :--- | :-: |
| LLV-R01 | no poison producing construct becomes a trap or an erroneous assertion | 6 |
| LLV-R02 | every accepted construct has defined behaviour in the output | 5, 6 |
| LLV-R03 | unknown constructs are refused, never skipped | 1, 2 |
| LLV-R04 | the lowering reads only pinned printer output | 1 |
| LLV-R05 | no input string reaches a command line or a path | 2 |
| LLV-R06 | no symbol is resolved at run time by name | 13 |
| LLV-R07 | no silent switch to this path from a direct language path, and none from L1 to L3 | 11, 13 |
| LLV-R08 | output is deterministic and canonical | 15 |
| LLV-R09 | no module is written after any error | 1 |
| LLV-R10 | support is claimed per construct only after its tests pass | 16 |
| LLV-T01 | repeat the word and error number collision check before allocation | 14 |

## 18.5 Decisions taken by default (owner may veto)

| Id | Decision |
| :--- | :--- |
| LLV-D01 to D05 | see the index |
| LLV-D06 | one pinned LLVM major; older producers from 17, below only on request |
| LLV-D07 | facts guarded by `noundef` are still dropped unless requested |
| LLV-D08 | fast math is granted only when `reassoc`, `arcp` and `contract` are all present; otherwise at most contraction |
| LLV-D09 | cleanup without matching clause and without `cleanup` flag passes the exception on |
| LLV-D10 | coroutine splitting by the pinned provider is the only transformation pass |
| LLV-D11 | merge of modules is done in Vetra; `llvm-link` only on request |
| LLV-D12 | GPU triples refused at L1 in the first phase |

## 18.6 Open questions

| Id | Question | Default |
| :--- | :--- | :--- |
| OQ-LLV-01 | Is `llvm-dis` text acceptable as the long term input, or must Vetra read bitcode itself? | text first |
| OQ-LLV-02 | Allocate `lang_id` 33 and `tool_id` 52 to 55, given that other pending sets draw from the same ranges? | proposed |
| OQ-LLV-03 | One shared word sub-domain for the VBF operation mirror, replacing `0x0120` and the sibling sub-domains? | recommended |
| OQ-LLV-04 | Accept error band `E1-2700..E1-2779`? | proposed |
| OQ-LLV-05 | Which `ARCH` values and order of work for 32 bit targets and wasm32 IR? | refused |
| OQ-LLV-06 | Does `@align(N)` raise the alignment of a packed VBF struct? | assume it does not |
| OQ-LLV-07 | What does a fresh `alloca` contain in VBF? | zero it explicitly |
| OQ-LLV-08 | Should VBF's race rule tolerate speculative plain loads as LLVM does? | document the difference |
| OQ-LLV-09 | May VBF atomics be declared never merged or duplicated, so volatile atomics can be accepted? | refuse |
| OQ-LLV-10 | Is loss of producer hardening (stack protector, CFI, branch protection) a warning or an error by default? | warning; error under a hardening policy |
| OQ-LLV-11 | Is a GPU path through LLVM IR wanted at all beside the engine's device routes? | later |
| OQ-LLV-12 | Should an L3 sealed route for single functions with assembly exist? | only on explicit request |
| OQ-LLV-13 | Who owns determinism and accuracy of the `frt_llvm_fp_*` functions, and should they reuse the Vetra mathematical kernels? | reuse where semantics match |
| OQ-LLV-14 | Raise the recovery block limit for IR, or accept no recovery for large modules? | accept |
| OQ-LLV-15 | Which LLVM major is pinned first, and how many majors back are accepted? | 21; back to 17 |
