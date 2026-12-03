# 13. Limits, proposals, requirements and open questions

## 13.1 What the current compiler and VBF cannot yet express

| Id | Limit | Effect |
| :--- | :--- | :--- |
| CCL-L1 | no C or C++ front end; no polyglot section, foreign recovery record or `frt.*` operation in the compiler; no word-form writer or verifier for instructions | nothing of this set runs |
| CCL-L2 | no `va_start`/`va_arg` operations | variadic definitions need the pack convention (L2) |
| CCL-L3 | no inline assembly, target intrinsics or indirect branch; no re-entry for `setjmp` | refused |
| CCL-L4 | no floating environment (rounding modes, flags; pending R8-VBF-14) | `<fenv.h>` refused |
| CCL-L5 | no constant-time or secret property for foreign code (pending R8-VBF-15) | no guarantee |
| CCL-L6 | no signal fence | recorded only |
| CCL-L7 | atomics only for integers and pointers to 128 bits; no wait or notify; no scope operand yet | support code |
| CCL-L8 | vector types limited in the VBF text (8 to 64 bytes); no bit-field, slice, decimal or double-double type; `_BitInt` at most 16384; data alignment at most 4096 | lowered or refused |
| CCL-L9 | no data relocation to a mutable global | initialisation code needed |
| CCL-L10 | no static initialisation section or order (module initialiser convention R6-VVM-12) | libraries with dynamic initialisers refused |
| CCL-L11 | plain VBF holds no symbol names; imports are `core_hash` plus ordinal or closed native namespaces | external C symbols are named by the link environment only; foreign vtables and RTTI cannot be referenced from data |
| CCL-L12 | `fclass` has one base | multiple and virtual inheritance not describable at a boundary |
| CCL-L13 | `DBGS` layout pending | no local variable debug information |
| CCL-L14 | one `RFBL` text of at most 4 MiB per block; headers known only through the include list | large units split into blocks |
| CCL-L15 | exception dispatch only through closed class ids; no throw or allocation entry in the `frt_cpp` table | CCL-P01 required for any C++ `throw` |
| CCL-L16 | `noalias` is stronger than `restrict` | not set |
| CCL-L17 | no registry word for load, store, address arithmetic, allocation, atomics, invoke, resume | word form depends on proposals CCL-P40 to P43 |
| CCL-L18 | compiler foreign calls: six integer or pointer arguments, x86-64 only | full ABI classification missing |

## 13.2 Proposals (nothing here is allocated)

| Id | Proposal |
| :--- | :--- |
| CCL-P01 | `frt_cpp` runtime functions: exception allocate, raise, free, begin and end handler, rethrow, current pointer. `rt_id` values assigned at allocation in namespace `0x46525402`; word form `0x83` with `KIND` 6, `SEC` 1 (dynamic payload) |
| CCL-P03 | computed `goto` rewrite or `br.ind` (CCL-P45) |
| CCL-P05 | atomic wait and notify (CCL-P47) |
| CCL-P09 | function-type check on foreign or reinterpreted function pointers |
| CCL-P12 | initialisation-order section or module initialiser convention |
| CCL-P15 | virtual bases: layout, VTT, construction vtables; multi-base `fclass` |
| CCL-P16 | restricted `setjmp` rewrite |
| CCL-P20 | `#embed` as declared input |
| CCL-P21 | dialect codes for C89, C99 and for the C++ standards |
| CCL-P30 to P33 | error variants `E1-1040` to `E1-1043` (chapter 10) |
| CCL-P40 to P49 | 64-bit words in `0x20` sub-domains `0x0101` and `0x0102`, and `0x81` section values 8 to 10 (chapter 9.12) |

## 13.3 Requirement ledger

| Id | Requirement | Verified by |
| :--- | :--- | :--- |
| CCL-R01 | every word is 64 bits with classifier and header in the upper 32 bits and index or payload in the lower 32; only classifiers of chapter 9.2 are emitted | word verifier |
| CCL-R02 | existing registry ids and classifiers are used wherever their semantics match; every other word is a listed proposal | review, collision check |
| CCL-R03 | no reserved payload is produced | word verifier |
| CCL-R04 | word form and byte form describe identical functions | transcoding test |
| CCL-R05 | no source behaviour yields undefined behaviour in the output: defined, trap or refusal | differential and negative tests |
| CCL-R06 | layout equals the provider's or the translation fails | probes |
| CCL-R07 | the provider is pinned; absence fails; no fallback | presence tests |
| CCL-R08 | facts are consumed one declaration at a time with bounded memory | memory ceiling test on the large C++ fixture |
| CCL-R09 | translation is byte-deterministic | double build, two hosts |
| CCL-R10 | refused constructs fail with the listed error word and a source location | negative tests |
| CCL-R11 | no unwind crosses a block boundary | verifier V19.20, trace tests |
| CCL-R12 | destructors run exactly once on every exit path | trace tests |
| CCL-R13 | no type-based alias assumption; `volatile` accesses preserved | listing tests |
| CCL-R14 | new opcodes, kinds, `rt_id`s and errors appear only after allocation | review |
| CCL-R15 | every trapping, calling or unwinding instruction has a source-map row in a recoverable or debug build | record verifier |
| CCL-R16 | a plain module contains no names, paths, comments or timestamps | inspection test |
| CCL-R17 | library mapping is generated from the ledger and uses only rows with passing tests | generator test |

## 13.4 Decisions taken by default

| Id | Decision |
| :--- | :--- |
| CCL-D01 | front end: pinned clang provider read through its dumps; lowering written in Vetra; own parser later |
| CCL-D02 | gcc is the differential oracle in the first phase |
| CCL-D03 | 64-bit word form is normative lowering output; byte form by transcoding |
| CCL-D04 | modules are specialised to one explicit target |
| CCL-D05 | all C and C++ object pointers are tier 2, including stack slots |
| CCL-D06 | uninitialised storage is zero; no type-based aliasing; left-to-right evaluation within the standard's sequencing |
| CCL-D07 | `$dev` traps on signed overflow and bad shifts, `$release` wraps; floating contraction off |
| CCL-D08 | `setjmp`, computed `goto`, assembly below L3, virtual bases, `<fenv.h>` refused |
| CCL-D09 | C++ exceptions at level L2; Itanium ABI; Microsoft C++ ABI refused for now |
| CCL-D10 | translation of a closed set of units into one module |
| CCL-D11 | proposed words live in classifier `0x20`, sub-domain `0x0101` (C) and `0x0102` (C++) |

## 13.5 Inconsistencies in existing documents

| Where | Conflict | Default |
| :--- | :--- | :--- |
| translational-engine 23.5 and 26.2.1 | C++ exceptions and dispatch L1 against L2 | L2 |
| 23.2.1 and 26.1.1 | `goto` into another scope refused; irreducible `goto` legal | refuse only jumps past a VLA or a cleanup |
| provider table of Section 24 and 26.1.2 | minimum clang 17 and gcc 12 against 18.1 and 13.1 | stricter |
| 23.2.1 and `vbf/6` (finding F21) | pointers tier 2; untiered pointers and stack slots tier 0 | tier 2 for all, `alloca` with tier 2 |
| 23.2.1 and 26.1.1 | assembly refused; assembly at L3 | both: refused below L3 |
| `PolyglotError` count | "39 variants" against 40 rows | rows |
| word formats | records D1 to D12 of chapter 9.13 | as stated there |

## 13.6 Open questions for the owner

| Id | Question | Default in force |
| :--- | :--- | :--- |
| OQ-CCL-01 | Is reading the unstable clang JSON dump acceptable, or should an own C parser come first, or a small non-Vetra shim be allowed? | JSON dump, pinned |
| OQ-CCL-02 | Must gcc also be a full second front end? | oracle only |
| OQ-CCL-03 | Is the word form to become the stored container encoding (with hashes over words), or stay a lowering and transport form? | lowering form; hashes over byte sections |
| OQ-CCL-04 | Allocate one shared sub-domain under `0x20` for the VBF operations that have no registry word, used by every language, and one operand word rule (record D12)? | per-language sub-domains `0x0101`, `0x0102`; sharing recommended |
| OQ-CCL-05 | Is `0x25` a keyword registry or free? | never emitted |
| OQ-CCL-06 | Tier 2 for C stack slots, or tier 0 with explicit casts? | tier 2 |
| OQ-CCL-07 | Should a target-erased translation mode exist? | no |
| OQ-CCL-08 | May `$release` wrap on signed overflow, or must translated code always trap? | wrap, selectable |
| OQ-CCL-09 | Is the Microsoft C++ ABI required? | not yet |
| OQ-CCL-10 | Synthetic `fclass` rows for thrown scalars, or a new `FTYP` kind? | synthetic rows |
| OQ-CCL-11 | Allow the restricted `setjmp` rewrite? | no |
| OQ-CCL-12 | May library sources (libstdc++, libc++) be translated and shipped, given their licences? | translate headers; bridge compiled parts |
| OQ-CCL-13 | Allocate `0x81` section values 8, 9, 10 for `RFMP`, `RFRC`, `RFNM`? | yes, proposed |
| OQ-CCL-14 | Should pointer and vector type rows get an `0x84` container kind? | positional operand word |
| OQ-CCL-15 | Confirm the split of the free `PolyglotError` numbers: `E1-1040..E1-1059` for C and C++ (the Java set takes `E1-1060..E1-1079` and states this split) | as stated |

Owner questions already open in `.queued.md` Section 5 (language block spelling, polyglot kinds and operations 1F0 to 1F4, error band, release pins) are not repeated here; this set assumes the documented values.
