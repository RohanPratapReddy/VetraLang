# 3. Types, layout, ABI and numeric semantics

## 3.1 One explicit target

C and C++ fix many things per target: widths, `char` signedness, `wchar_t`, alignment, bit-field order, `long double`. The provider has already folded them into constants (`sizeof`, enum values, template arguments, `#if`). Therefore a translated module is **specialised**: `META.ptr_width` is non-zero, `META` endian is `0` or `1`, and feature `SPEC` is set. A target-erased C module is not claimed in this design; a later mode may prove that no folded constant depends on the target (OQ-CCL-07).

| Item | LP64 (x86-64, AArch64 Linux) | LLP64 (Windows x64) | AArch64 Apple |
| :--- | :--- | :--- | :--- |
| `long` | i64 | i32 | i64 |
| pointer | 64 | 64 | 64 |
| `char` | signed on x86-64, unsigned on AArch64 Linux | signed | signed |
| `wchar_t` | i32 | i16 | i32 |
| `long double` | f80 (x86-64), f128 (AArch64) | f64 | f64 |

ILP32 targets are extended and need a pointer width of 32.

## 3.2 Type mapping

| C / C++ type | `TYPS` row |
| :--- | :--- |
| integer of N bits, enumeration, `_BitInt(N)` | `01` int(N) |
| floating | `02` float(kind: 0 f16, 1 bf16, 2 f32, 3 f64, 4 f80, 5 f128) |
| object pointer, reference | `03` ptr(pointee, tier 2) |
| function pointer | `ptr` to `0B` fn, or `0C` fnvar |
| array | `06` array(elem, count) |
| struct, class | `07` struct(layout `1` C or `2` packed, with `0x80` `NOMINAL`) |
| union | `0D` union(align, members) |
| `void` | `09` |
| `[[noreturn]]` result | `0A` never |
| pointer-sized integer (`size_t`, `uintptr_t`) | the target's `int` width in a specialised module (not `intptr`, because the provider has already fixed the width) |
| vector types | `04` vec (chapter 7) |
| opaque handle owned by a runtime | `08` handle |

Foreign identity (class, enum closedness, slices, strings) is additionally described by `FTYP` rows when the type crosses a block boundary: `fstruct`, `fclass`, `fenum`, `funion`, `farray_f`, `fslice`, `fstr`, `foption`, `fresult`, `fclosure`, `fdyn`, `fhandle`, `fcomplex`, `fcollection`.

In the 64-bit word form a scalar type is its `D_32` word under `0x21` (for example `int` `0x21_000000_40002000`, `double` `0x21_000000_60004000`), a struct, union, array or function type is a `0x84` row word, and pointer and vector rows are referenced by row index (chapter 9.4 and 9.6). `TYPS` itself has no signedness; the dtype word of an operation carries it.

## 3.3 Layout

Rule: **the lowering computes layout from `TYPS`, and it MUST equal the provider's layout.** For every record the translation compares size, alignment and every member offset against the record layout dump; a difference is `ERR_TRANSLATE_LAYOUT_MISMATCH` and nothing is written.

| Case | Lowering |
| :--- | :--- |
| ordinary struct | layout `C`; fields in declaration order |
| `packed`, `#pragma pack(n)` | layout `packed` for pack 1; for other values, layout `packed` with explicit `array(i8, k)` padding fields |
| over-alignment | `align` field of the row |
| explicit tail or interior padding that `C` layout would not produce | explicit `i8` array fields |
| union | `union` row with the dump's alignment; the first named member gives the zero initialiser |
| empty class (C++ size 1), empty base optimisation, `[[no_unique_address]]` | explicit padding or omitted field, following the dump offsets |
| base subobjects | leading fields of the base struct type, or flattened fields when tail padding of the base is reused |

**Bit-fields.** VBF has no bit-field type. Each storage unit actually occupied becomes an integer field; adjacent bit-fields sharing bytes share one field. Read: load unit, `lshr.i` by the field's bit offset, mask (omitted when the field reaches the top bit), then `sext`/`trunc` for signed fields. Write: load, clear, insert the truncated and shifted value, store. A unit that straddles the natural access width uses `frt_c_bitfield_access`. Adjacent bit-fields form one **memory location** in the C memory model, so a non-atomic read-modify-write of the unit is conforming; a zero-width bit-field ends the unit. `volatile` bit-fields use exactly the access width the target ABI prescribes, or are refused.

**Padding and representation.** `memcpy`, `memcmp` and `unsigned char` access observe padding; padding is zero for objects the translation initialised.

## 3.4 Calling conventions

Inside a translated module calls use VBF signatures; the back end chooses registers. The C ABI matters only at `ABI_C` boundaries (imports, exports to foreign callers, callbacks).

| ABI | Aggregate arguments | Aggregate results |
| :--- | :--- | :--- |
| System V AMD64 | up to 16 bytes classified per eightbyte (`INTEGER`, `SSE`, `X87`, `MEMORY`); `MEMORY` on the stack | `rax:rdx`, `xmm0:xmm1`, `st0`, or hidden pointer |
| Win64 | sizes 1, 2, 4, 8 by value, others by reference to a caller copy; 32-byte shadow space | `rax`, `xmm0`, or hidden pointer |
| AAPCS64 | homogeneous floating aggregates in SIMD registers; up to 16 bytes in register pairs; larger by reference | `x0:x1`, `v0` to `v3`, or `x8` indirect |
| Apple arm64 | AAPCS64 with variadic arguments on the stack and caller extension of narrow values | as AAPCS64 |

Additional C++ rule (Itanium): a class with a non-trivial copy or move constructor or destructor is passed and returned **indirectly**. The classification is a property of the source class that VBF types do not carry, so the lowering makes it explicit: such a parameter is a pointer in the VBF signature, and such a result is a leading result pointer.

**Current state**: the compiler's foreign-call path accepts at most six integer or pointer arguments on x86-64 and rejects floating variadic arguments; it does not use `ABI_C` entities. Full classification is required work (translational-engine Section 4.6 and its differential test).

## 3.5 Integer semantics

| Situation | C / C++ | Translated behaviour |
| :--- | :--- | :--- |
| unsigned overflow | wraps | `.wrap` |
| signed overflow | undefined | `$dev` trap; `$release` wrap; selectable trap |
| conversion to a narrower or signed type | implementation-defined before C23/C++20 | `trunc` (modular), the target compilers' choice |
| division by zero | undefined | trap `div0` |
| `INT_MIN / -1`, `INT_MIN % -1` | undefined | trap `overflow` |
| shift count negative or too large | undefined | `$dev` trap `shift_range`; `$release` the `.def` result |
| left shift of negative values | undefined before C++20 | bits shifted, modular |
| right shift of negative values | implementation-defined before C++20 | arithmetic |

## 3.6 Floating semantics

| Item | Rule |
| :--- | :--- |
| format | IEEE 754 binary formats; x87 extended where the ABI requires it |
| evaluation | each operation rounds to its own type (`FLT_EVAL_METHOD` 0); a target or flag that demands another method is refused |
| rounding | round to nearest, ties to even; other modes refused (no environment operations, limit CCL-L4) |
| exceptions and flags | not observable; `<fenv.h>` functions that read or change state are refused |
| contraction | **off** by default (flag byte 0). `-ffp-contract=on` or the pragma sets `contract` on the operations of one source expression |
| fast-math | `-ffast-math` and parts of it set only the `fast` flag, and only when the request says so; `-ffinite-math-only` never creates assumptions |
| fused multiply-add | `fma` for the `fma` functions |
| float to integer out of range, NaN | undefined in C; `fptosi`/`fptoui` trap |
| comparisons with NaN | `==` is `oeq`, `!=` is `une`, relational are ordered |
| signalling NaN | payload bits preserved by moves; behaviour on arithmetic is that of the target |
| `errno` from math | the translated program calls the same library contract (chapter 8); `math_errhandling` is reported as the target library defines it |
| library accuracy | transcendental results may differ between libraries; the conformance plan compares them with a stated tolerance, never bit for bit across libraries |
