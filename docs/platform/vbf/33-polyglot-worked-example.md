# VBF: POLYGLOT WORKED EXAMPLE (A C BLOCK AND A PYTHON BLOCK, VBF TEXT FORM, REVERSE EMISSION TO JAVASCRIPT)

- **NOTE**: Status **DESIGN**. The example follows one fused unit through the pipeline of [`../../engines/translational-engine.md`](../../engines/translational-engine.md) Part 22: front ends, VBF text form (grammar of [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md)), the new sections of [`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md) with their bytes, the DCVBF records ([`../dcvbf/25-polyglot-recovery-worked-example.md`](../dcvbf/25-polyglot-recovery-worked-example.md)), and the reverse emission to JavaScript ([`34-emission-tables-and-structured-control-flow.md`](34-emission-tables-and-structured-control-flow.md)). Hashes and bytes of Section 4 are **COMPUTED** by a private script from the exact block texts below; the instruction bytes of `FLOW` and the full module hashes are not computed here (open item, Section 8). The JavaScript of Section 6 was run with `node v24.21.0` on the dev host and printed `61`.

## Table of Contents

1. [The Fused Unit](#1-the-fused-unit)
2. [Per-Block Front Ends](#2-per-block-front-ends)
3. [The Linked Module in `.vbfs`](#3-the-linked-module-in-vbfs)
4. [The New Sections, Byte by Byte](#4-the-new-sections-byte-by-byte)
5. [Execution Modes](#5-execution-modes)
6. [Reverse Emission to JavaScript](#6-reverse-emission-to-javascript)
7. [Expected Results](#7-expected-results)
8. [Open Items](#8-open-items)
9. [Unified 64-Bit Word Framing and UVCF Mapping](#9-unified-64-bit-word-framing-and-uvcf-mapping)
10. [Cross-Links](#10-cross-links)

---

# 1. The Fused Unit

```vetra
$lang_block: ($lang <- "c", $kind <- decl, $name <- "c_sums", $mode <- native_transpile, $export <- [sum_sq]) {
    int sum_sq(int n) {
        int s = 0;
        for (int i = 1; i <= n; i++) { s += i * i; }
        return s;
    }
}

$lang_block: ($lang <- "python", $kind <- decl, $name <- "py_affine", $mode <- native_transpile, $export <- [twice_plus_one]) {
    def twice_plus_one(x: int) -> int:
        return x * 2 + 1
}

$fn:"fused_main"(int32 n) -> int64 {
    $var: int64 base <- c_sums.sum_sq(n);
    $ret py_affine.twice_plus_one(base);
}

$export: { $fn: { fused_main } }
```

Reading: two declaration blocks in the unit scope export one function each; `fused_main` calls both through the fusion namespace (`<block name>.<symbol>`). The widening `int32` to `int64` at the call `twice_plus_one(base)` is the marshaling of section 4.1 (C `int` to Vetra `int32`, Vetra `int64` to Python `int` annotated `int` that the block property `$int_width` defaults to 64). `fused_main(4)` is `1 + 4 + 9 + 16 = 30`, then `30 * 2 + 1 = 61`.

# 2. Per-Block Front Ends

| Block | Provider (host example) | Output |
| :-: | :--- | :--- |
| 0 `c_sums` | `clang` 21.1.8 (`["clang", "--version"]` matches `clang version 21.*`), dialect c17 | one function, lowered at level L1 (typed core), signed overflow made explicit (`$dev` profile traps) |
| 1 `py_affine` | `python3` 3.14.4 (`ast` module for parsing; no execution), dialect 314 | one function, annotated `int` lowered to `i64` with checked arithmetic (section 3.1 numerics), level L1 |
| Vetra | `vetrac` | `fused_main`, calls to the two block functions are plain `call` (both are VBF entities after linking; no `frt.*` operation is needed) |

# 3. The Linked Module in `.vbfs`

Uids follow the canonical numbering (root first: `@e0` is the exported `fused_main`, then the block functions in block order).

```text
vbf 2.4
flags library
features poly
module version 0.0.0 profile dev opt 1 ptr-width erased endian erased lang 0

type %t0 = i32
type %t1 = i64
type %t2 = fn(%t0) -> %t1
type %t3 = fn(%t0) -> %t0
type %t4 = fn(%t1) -> %t1

entity @e0 : fn %t2
entity @e1 : fn %t3
entity @e2 : fn %t4
export @e0

fn @e0 {
bb0(%v0: %t0):
  (@e1, [%v0]) -> %v1 : call
  (%t1, %v1) -> %v2 : sext
  (@e2, [%v2]) -> %v3 : call
  (%v3) -> ctl : ret
}

fn @e1 {
bb0(%v0: %t0):
  (#0) -> %v1 : iconst.32
  (#1) -> %v2 : iconst.32
  (bb1(%v1, %v2)) -> ctl : br
bb1(%v3: %t0, %v4: %t0):
  (%v4, %v0, bb2(), bb3()) -> ctl : brcmp.sle
bb2():
  (%v4, %v4) -> %v5 : mul.ovf.s
  (%v3, %v5) -> %v6 : add.ovf.s
  (%v4, #1) -> %v7 : add.i
  (bb1(%v6, %v7)) -> ctl : br
bb3():
  (%v3) -> ctl : ret
}

fn @e2 {
bb0(%v0: %t1):
  (#2) -> %v1 : iconst.64
  (%v0, %v1) -> %v2 : mul.ovf.s
  (#1) -> %v3 : iconst.64
  (%v2, %v3) -> %v4 : add.ovf.s
  (%v4) -> ctl : ret
}
```

The header line `features poly` is the new feature word (`POLY`, bit 18); the polyglot manifest, the type descriptors and the block table are not printed in the text of the functions: the disassembler prints them as the declarations below (the `.vbfs` grammar gains the add-only declarations `polyglot`, `ftype`, `frit`, `fpay`, listed in [`34-emission-tables-and-structured-control-flow.md`](34-emission-tables-and-structured-control-flow.md) Section 9):

```text
polyglot version 1 flags 0
  lang 1 dialect 2   pin compiler clang version 21.1.8 hash-policy 2 sha256 89de05502b264b9959ba5499c56e2573b285f27b36b61edee21cbe92c1419e19
  lang 12 dialect 314 pin front-end python3 version 3.14.4 hash-policy 1
  block 0 lang 1 kind decl mode native_transpile level 1 isolation in_domain flags has_export uids @e1 .. @e1 text 5c40fd2a7166f26bc8f2754fe7fcee09171a919f6fd1e404718a22fae2d753b2
  block 1 lang 12 kind decl mode native_transpile level 1 isolation in_domain flags has_export uids @e2 .. @e2 text a3eb9bef0d42f3b1e1517724da77f2cb25e56dda09776d41ab7de69ad42a107d
ftype %t0 = scalar lang 1 marshal zero_copy repr plain
ftype %t1 = scalar lang 12 marshal copy repr plain
```

Note that `%t0` is an `i32` for the C `int` (class Z) and `%t1` the `i64` of the Python `int` (class C: the Python value is boxed, so the boundary copies); the Vetra side sees plain `i32` and `i64`.

# 4. The New Sections, Byte by Byte

`PGLM` (kind 17), 174 bytes (COMPUTED). Fields in order:

| Bytes (hex) | Field | Value |
| :--- | :--- | :--- |
| `01` | `version` | 1 |
| `00` | `flags` | none (no payload, no runtime import) |
| `02` | `nlangs` | 2 |
| `01` | `lang_id` | C |
| `02 00` | `dialect` | 2 (c17) |
| `01` | `npins` | 1 |
| `01 01 02` | role, tool, policy | compiler, `clang` (tool 1), exact version and exact hash |
| `15 01 08` | version | 21.1.8 |
| `89de05502b264b9959ba5499c56e2573b285f27b36b61edee21cbe92c1419e19` | `sha256` | SHA-256 of the string `clang 21.1.8 image` (a stand-in for the executable image hash of this example) |
| `0c` | `lang_id` | python (12) |
| `3a 01` | `dialect` | 314 |
| `01` | `npins` | 1 |
| `00 09 01` | role, tool, policy | front end, `python3` (tool 9), version range only |
| `03 0e 04` | version | 3.14.4 |
| 32 bytes `00` | `sha256` | zero (policy 1) |
| `02` | `nblocks` | 2 |
| `01 00 00 01 00` | block 0 `lang_id`, `kind`, `mode`, `level`, `isolation` | C, decl, `native_transpile`, L1, `in_domain` |
| `01 00` | `flags` | `HAS_EXPORT` |
| `01 01` | `first_uid`, `nent` | `@e1`, one entity |
| `5c40fd2a7166f26bc8f2754fe7fcee09171a919f6fd1e404718a22fae2d753b2` | `text_sha256` | the C block text of Section 1 (LF normalised, no trailing LF) |
| `00 00` | `payload_first`, `payload_count` | none |
| `0c 00 00 01 00` | block 1 head | python, decl, `native_transpile`, L1, `in_domain` |
| `01 00` | `flags` | `HAS_EXPORT` |
| `02 01` | `first_uid`, `nent` | `@e2`, one entity |
| `a3eb9bef0d42f3b1e1517724da77f2cb25e56dda09776d41ab7de69ad42a107d` | `text_sha256` | the Python block text of Section 1 |
| `00 00` | payload range | none |

`FTYP` (kind 18), 15 bytes: `02` (two rows); `00 01 01 00 00 00 00` (type delta 0 = `%t0`, `fscalar`, lang 1, marshal Z, flags 0, repr 0); `00 01 0c 02 00 00 00` (type delta 0 after the minus-one rule = `%t1`, `fscalar`, lang 12, marshal C, flags 0, repr 0).

`FRIT` (kind 19), `FPAY` (kind 20): absent (no runtime-support import, no sealed payload: every construct of both blocks is level L1). The required feature word is `0x00040000` (bit 18) plus whatever the core uses (none else here).

Check 19 outcome: V19.01 to V19.36 pass (blocks disjoint and ascending `@e1`, `@e2` inside the local entities; no `FRIT`, no `EMHT`).

# 5. Execution Modes

| Request | What runs | Notes |
| :--- | :--- | :--- |
| `--exec-mode=interpret` | all three functions in the VBF interpreter | no foreign toolchain at run time; the pins are verified at load only if the block is a `vm_bridge` block (none here) |
| `--exec-mode=tiered` | interpreter first, `@e1` (the loop) compiled when hot | same results (equivalence rule of [`../vvm/37-vbf-executor-execution-modes-and-tiering.md`](../vvm/37-vbf-executor-execution-modes-and-tiering.md) Section 6) |
| `--exec-mode=native` | whole program lowered ahead of time to one ELF | `fused_main(4)` returns 61 |
| `--pivot=direct` (profile) | refused: both blocks are `native_transpile`, which always uses the VBF pivot (`ERR_TRANSLATE_PIPELINE_MODE_CONFLICT`) | a `jit_compile` C block could use the direct path |

# 6. Reverse Emission to JavaScript

Emission profile `readable` (translational engine Section 25.6), target `js` (a goto-free target: structured control flow is recovered from the block graph by the algorithm of [`34-emission-tables-and-structured-control-flow.md`](34-emission-tables-and-structured-control-flow.md) Section 4). `bb1` is a loop header with the back edge from `bb2`, so the loop is recovered as `while`; the `brcmp.sle` becomes the loop condition; `i32` arithmetic uses the lowering shims that keep the trap semantics (`mul.ovf.s`, `add.ovf.s`), `i64` uses `BigInt`.

```javascript
"use strict";
function vt_trap_overflow() { throw new RangeError("vbf trap: overflow"); }
function vt_add_ovf_s32(a, b) { const r = a + b; if (r > 2147483647 || r < -2147483648) vt_trap_overflow(); return r; }
function vt_mul_ovf_s32(a, b) { const r = a * b; if (r > 2147483647 || r < -2147483648) vt_trap_overflow(); return r; }
function vt_add_ovf_s64(a, b) { const r = a + b; if (r > 9223372036854775807n || r < -9223372036854775808n) vt_trap_overflow(); return r; }
function vt_mul_ovf_s64(a, b) { const r = a * b; if (r > 9223372036854775807n || r < -9223372036854775808n) vt_trap_overflow(); return r; }
function sum_sq(n) {
  let s = 0;
  let i = 1;
  while (i <= n) {
    s = vt_add_ovf_s32(s, vt_mul_ovf_s32(i, i));
    i = (i + 1) | 0;
  }
  return s;
}
function twice_plus_one(x) {
  return vt_add_ovf_s64(vt_mul_ovf_s64(x, 2n), 1n);
}
function fused_main(n) {
  return twice_plus_one(BigInt(sum_sq(n)));
}
console.log(fused_main(4).toString());
```

Names `sum_sq`, `twice_plus_one`, `fused_main` come from the DCVBF name table (`RNAM`); without recovery records the emitter would use `fn_1`, `fn_2`, `fn_0` style names of the table in Section 5.3 of the emission file. The shims are the **lowering shims** of the `js` target (the first five functions); they are emitted once in a prelude, never inlined into callers. Residual constructs: none (every operation has a JavaScript expression or a shim). Round trip: this is a semantic emission (level `behavioral`, translational engine Section 25.9); running it gives the same result as the VBF.

# 7. Expected Results

| Test id | Input | Result |
| :--- | :--- | :--- |
| `poly_example_vbf_interpret` | `fused_main(4)` interpreted | `61` |
| `poly_example_vbf_native` | same, native mode | `61` |
| `poly_example_js_emitted` | the JavaScript above run with `node` | prints `61` (run on the dev host) |
| `poly_example_overflow_trap` | `fused_main(2000)` (`sum_sq` exceeds `2^31 - 1` at `n = 1861`) | trap `overflow` (2) in the VBF; `RangeError: vbf trap: overflow` in the emitted JavaScript |
| `poly_example_sections_decode` | decode `PGLM` and `FTYP` of Section 4 and re-encode | identical bytes |

# 8. Open Items

The complete byte image (`META`, `TYPS`, `ENTY`, `EXPT`, `FLOW`, header hashes) of the linked module and a recomputation of the hashes with a real writer are not in this file (the writer for the new sections does not exist); they are added when the implementation backlog item "polyglot section writer" lands (translational engine Part 30).

# 9. Unified 64-Bit Word Framing and UVCF Mapping

When the linked polyglot module above is encoded in the **Unified 64-Bit (8-Byte) Word Framing** (`operational-bytecodes-v14.xlsx` `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12: `[Byte 7 Classifier:8 | Bytes 6..4 Header:24 | Bytes 3..0 Payload/IDs:32]`):

- **Core execution (`@e0` `fused_main`, `@e1` `sum_sq`, `@e2` `twice_plus_one`)**: Instructions (`call`, `sext`, `brcmp.sle`, `mul.ovf.s`, `add.ovf.s`, `add.i`, `ret`) map to Consolidated System Domain `0x20` (Core/ALU/Control/Containers), `i32`/`i64` types to `0x21` (`D_32` Dtypes), and small constants (`#0`, `#1`, `#2`) to `0x24` (Fixed Constants `0x0000–0x00CF`).
- **Translational & Foreign Boundaries**: `PGLM`/`FTYP` marshaling and cross-language lowering metadata map to classifier `0x04` (Translational Engine), dynamic foreign imports/FFI/JIT bridges (when `FRIT`/`FPAY` are present) to `0x82–0x85` (`0x82` Dynamic Packages, `0x83` Dynamic Imports, `0x84` Dynamic Modules & Containers, `0x85` Dynamic Workspace/3rd-Party/FFI/JIT), and overflow traps (`overflow` (2)) to the `0x00` 56-bit `err.vrg` Error Band (`[0x00:8 | ns:24 | local:32]`).
- **UVCF bulk storage**: `FLOW`, `PGLM`, and `CNST`/`DATA` payloads use **UVCF** ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) 8-byte header factoring (`[Count:32 | Value:32]` + `K*N`), with 64-bit instruction runs stored as `Domain 26` subtype `3` (`N=64`) and optional `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap).

# 10. Cross-Links

[`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md) · [`34-emission-tables-and-structured-control-flow.md`](34-emission-tables-and-structured-control-flow.md) · [`18-worked-example.md`](18-worked-example.md) · [`../dcvbf/25-polyglot-recovery-worked-example.md`](../dcvbf/25-polyglot-recovery-worked-example.md) · [`../../engines/translational-engine.md`](../../engines/translational-engine.md)
