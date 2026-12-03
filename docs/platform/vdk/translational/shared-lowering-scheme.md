# Shared scheme of the language lowering sets

**Status:** PENDING. Nothing here has a registry row. The lowering program under [`vetrac/translational/_from`](../../../../vetra/vdk/tools/vetrac/translational/_from) uses these values; the same rows are in [`_from/scheme/allocation.vcf`](../../../../vetra/vdk/tools/vetrac/translational/_from/scheme/allocation.vcf). What is implemented and what is not is in [`docs/audit/translational-lowering.md`](../../../audit/translational-lowering.md).

The sets `c-and-cpp`, `go`, `java`, `javascript-and-typescript`, `llvm`, `python`, `ruby` and `rust` proposed sub-domains, language ids, operand layouts and error ranges separately. This page is the one reconciled allocation. Where it differs from a set, this page wins.

## 1. Words

Every VBF word is 64 bits: `[classifier 63:56 | header 55:32 | payload or index 31:0]`. The byte form (the container) stays the authority; the word form is derived from a container that the verifier accepted.

| Classifier | Use |
| :--- | :--- |
| `0x00` | error words |
| `0x03` | metadata and continuation words of operations (as in the C and C++ set) |
| `0x04` | translation unit word |
| `0x20` | operation heads, raw operand words, scope delimiters |
| `0x21` | scalar dtype words |
| `0x24` | memory words |
| `0x81`, `0x83`, `0x84` | identity, section and entity words |
| `0x25` | **never emitted.** The reserved reading wins over the keyword registry of `vbf/6` |

## 2. Sub-domains of classifier 0x20

The registry uses sub-domains `0x0000` to `0x0005`. One shared sub-domain `0x0100` serves every language:

| Payload | Meaning |
| :--- | :--- |
| `0x0100_0000..0x0100_01FF` | VBF opcodes that have no registry word of exactly their meaning (mirrored: low half is the opcode) |
| `0x0100_0200..0x0100_02FF` | reserved for extensions of the operation set |
| `0x0100_2000..0x0100_20FF` | DCVBF record heads: `2000 RFBL`, `2001 RFMP`, `2002 RFNM`, `2003 RFRC`, `2004 DBGL` |
| `0x0100_3000..0x0100_30FF` | section heads `30kk` |
| `0x0100_3100..0x0100_31FF` | type rows `31tt` |

`0x0100 + lang_id` stays free for constructs of one language that are not VBF operations: C `0x0101`, C++ `0x0102`, Java `0x0104`, Rust `0x0105`, Go `0x0106`, JavaScript `0x0107`, TypeScript `0x0108`, Python `0x010C`, Ruby `0x010E`, LLVM IR `0x0121`. The LLVM set's `0x0120` is retired.

## 3. Instructions

* An instruction is a head word and its operand words, in the order of the operand template of `vbf/6` (the layout of [`c-and-cpp-lowering/9`](c-and-cpp-lowering/9-vbf-and-dcvbf-emission-and-source-maps.md)). The Java form (value numbers plus one, labelled blocks) and the JavaScript and Python form (dtype payloads as type fields) are not used.
* Header `0x030000` on a head with operands and on every raw operand word, `0x020000` on the last word of classifier `0x20`.
* Value numbers are absolute (parameters first, then block parameters and results in order). Block numbers are the block index. An edge is: target block, argument count, arguments.
* Signed immediates: zigzag, groups of 30 bits, low group first, bit 31 set when another group follows. Raw floating constants: the bits, in the same unsigned groups.
* Scalar types are `0x21` words: bool `0x21_000000_30000000`, `i8` `..40000800`, `i16` `..40001000`, `i32` `..40002000`, `i64` `..40004000`, unsigned `..5000xxxx`, `f32` `..60002000`, `f64` `..60004000`. Aggregate and function types are `0x84` words; pointer rows are raw row indices.
* A registry word is used only where its meaning is exactly that of the VBF operation, always with a dtype word as first operand: `add.wrap` `0x74`, `sub.wrap` `0x75`, `mul.wrap` `0x76`, `udiv`/`sdiv` `0x04` (the dtype selects), `urem` `0x05`; `bnot` `0x00010000`, `bxor` `01`, `band` `02`, `bor` `03`, `shl` `04`, `shr` `05`; `icmp` `ne` `0x00010010`, `lt` `11`, `gt` `12`, `eq` `13`, `le` `14`, `ge` `15`. Control without dtype: `ret` `0x0001004D`, `br` `0x00010049`, `brif` `0x00010042`, `switch` `0x00010026`, `call` `0x0001009B`. Everything else, floating operations and conversions included, is mirrored under `0x0100`. The signed remainder with floored sign (`0x3D`) and the truncating one are never mapped to `urem`.
* A function is: its entity word, a scope start, the instructions, a scope end. Scope delimiters are `0x20` words with kind 3 in bits 55:54, the scope index in 53:32 and payload `0xFFFFFFFE` (start) or `0xFFFFFFFF` (end).

## 4. Unit and entity words

Unit word, classifier `0x04`, header fields: `DIR` 00, `FMT` 00 (VBF) or 01 (DCVBF), `MODE` 00 (native transpile), `FID` 11 (pinned provider) in bits 49:48, `LANG` in 47:42, `STAGE` 00 (lower), `ARCH` 1 (x86-64) in 39:36; payload `TOOL` in 31:16. Example, LLVM IR with `llvm-dis` (tool 52): `0x04_038410_00340000`.

Function entity word, classifier `0x84`: header with kind 3, composition 10 (pure foreign), visibility, language, flags; payload `[module slot 1 : entity uid]` (uid in 20 bits). Example, local LLVM function 1: `0x84_388408_00100001`.

## 5. Language ids

The `lang_id` table of `docs/platform/vbf/32` section 2.1: c 1, cpp 2, csharp 3, java 4, rust 5, go 6, javascript 7, typescript 8, python 12, ruby 14. **llvm_ir = 33 is pending** (a reserved id). The router `translational/core.vtra` uses the same numbers; its earlier 0-based list is gone.

## 6. Diagnostics

An error word is `0x00_000001_nnnnnnnn` with `n` the number inside `E1`.

| Band | Owner |
| :--- | :--- |
| `E1-1000..1039` | existing `PolyglotError` |
| `1040..1059` | C and C++ |
| `1060..1079` | Java |
| `1600..1659` / `1660..1699` | JavaScript / TypeScript |
| `1700..1759` | Go |
| `1800..1859` | Ruby |
| `2200..2279` | Python |
| `2400..2479` | bypass and sync (existing) |
| `2500..2579` | Rust |
| **`2600..2699`** | **new: shared `TranslationLoweringError`** |
| `2700..2779` | LLVM IR |

Shared members (`ERR_TRL_*`): 2600 `INPUT_UNREADABLE`, 2601 `INPUT_TOO_LARGE`, 2602 `INPUT_ENCODING`, 2603 `NESTING_LIMIT`, 2604 `COUNT_LIMIT`, 2605 `SYNTAX`, 2606 `LANGUAGE_NOT_LOWERED`, 2607 `CONSTRUCT_UNSUPPORTED`, 2608 `CORE_NOT_WRITABLE`, 2609 `VERIFY_FAILED`, 2610 `OUTPUT_WRITE`, 2611 `RECOVERY_FAILED`, 2612 `WORD_FORM_UNSUPPORTED`, 2613 `TARGET_UNSUPPORTED`, 2614 `INPUT_INVALID`, 2615 `USAGE`, 2616 `LOWERING_PROGRAM_REQUIRED` (router library).

A language set uses its own member where it has one (the LLVM front end reports `ERR_LLVM_*` for LLVM constructs) and the shared member otherwise.

## 7. Input form of each language

| Language | Input of the front end | Provider (runs outside the front end) |
| :--- | :--- | :--- |
| LLVM IR | canonical text as printed by the pinned `llvm-dis` | `llvm-as`, `opt -passes=verify`, `llvm-dis` ([`provide_module.sh`](../../../../vetra/vdk/tools/vetrac/translational/_from/llvm_ir/provide_module.sh)) |
| C, C++ | source and the JSON tree of the pinned `clang -fsyntax-only -Xclang -ast-dump=json` | pinned clang ([`provide_tree.sh`](../../../../vetra/vdk/tools/vetrac/translational/_from/c_tree/provide_tree.sh)) |
| Rust | MIR | pinned rustc |
| Java | class files | pinned javac |
| Go | source, read by a Vetra reader and checker | `go` toolchain as judge only |
| JavaScript, TypeScript | source, read by a Vetra reader | none |
| Python | provider output | pinned CPython |
| Ruby | source, read by a Vetra reader | none |

No front end runs foreign code, build scripts or macros.

## 8. Registry rows needed (none added)

1. `llvm_ir` = 33 in the `lang_id` table.
2. Sub-domain `0x0100`: the mirrored opcodes of `vbf/6`, the record heads, section heads and type rows of Section 2; sub-domain `0x0121` reserved for LLVM IR.
3. The reserved reading of classifier `0x25` recorded against `vbf/6`.
4. Error enum `TranslationLoweringError` (`E1-2600..2699`, Section 6) and the language enums of the bands.
5. Provider tool ids of the unit word (clang 1, rustc 4, javac 6, llvm-dis 52).

Recorded as add-only pending rows: item 1 and the tool ids of item 5 in [`../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../vbf/32-polyglot-sections-and-foreign-lowering.md) Sections 2.1 and 2.2; the slot of item 4 in [`../../../conventions/error-handling-and-diagnostics.md`](../../../conventions/error-handling-and-diagnostics.md). Items 2 and 3 (sub-domain `0x0100` with `0x0121` reserved for LLVM IR; classifier `0x25` never emitted) are stated on this page and have no registry words yet.

## 9. Compiler changes needed

1. An importable writer (or a driver option that runs a front end): today the lowering program is built by concatenating the compiler sources and renaming its entry function.
2. Writing the foreign records `PGLM`, `FTYP`, `FRIT`, `RFBL`, `RFMP`, `RFNM`, `RFRC`; recovery today records the exact input bytes as an ordinary source module.
3. The language byte of `META` (the writer records Vetra, 6).
4. External imports other than system calls (needed for every call into a C library).
5. Saturating floating-to-integer conversion and a truncating signed remainder in the intermediate form (both are expanded by the front end).
6. Relocations in the data image (addresses stored in global variables).
7. A canonical-form pass that fuses compare and branch after SSA conversion removes records between them (the front end orders its records to avoid it).
8. Optionally, a writer of the word form, including section words.
