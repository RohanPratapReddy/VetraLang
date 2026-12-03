# 3. TYPES, LAYOUT AND VALUES

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). VBF types are those of [`../../../vbf/4-pools-types-and-symbol-tables.md`](../../../vbf/4-pools-types-and-symbol-tables.md) Section 4; `FTYP` kinds are those of [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md).

# 3.1 Primitive types

| Rust | `TYPS` | `0x21` payload | `FTYP` | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `bool` | `int 1` | `0x30000000` | `fscalar` | one byte in memory, 0 or 1; checked on entry at a boundary |
| `u8`, `u16`, `u32`, `u64`, `u128` | `int w` | `0x50000800`, `0x50001000`, `0x50002000`, `0x50004000`, `0x50008000` | `fscalar` | signedness lives in operations |
| `i8` .. `i128` | `int w` | `0x40000800` .. `0x40008000` | `fscalar` | |
| `usize`, `isize` | `intptr` | the dtype of the target width | `fscalar` | MIR facts fix the width; see 3.7 |
| `f32`, `f64` | `float 2`, `float 3` | `0x60002000`, `0x60004000` | `fscalar` | strict header |
| `f16`, `f128` | `float 0`, `float 5` (`FLOATX` for 128) | `0x60001000`, `0x60008000` | | unstable on the pinned stable toolchain: refused |
| `char` | `int 32` | `0x50002000` | `fscalar` | scalar value range (no surrogates, at most `0x10FFFF`) checked on entry |
| `()` | `void` as a result; no slot as a value | `0x00000000` | | |
| `!` | `never` | `0x10000000` | | a function returning `!` has no `ret` |

# 3.2 Composite types

| Rust | VBF form | `FTYP` |
| :--- | :--- | :--- |
| `struct`, tuple, tuple struct | `struct` with fields in **offset order**, explicit `[i8; n]` padding rows, explicit alignment, `NOMINAL` (3.3) | `fstruct`, `layout_src` 0 |
| unit struct, `PhantomData`, other zero-size types | no storage; a reference is a non-null aligned constant (`iconst.ptr` then `inttoptr`) | |
| `[T; N]` | `array` | |
| `[T]` (unsized) | no sized row; seen only behind a pointer | |
| `&[T]`, `&mut [T]`, `*const [T]` | `struct { ptr<T,2>, intptr }` | `fslice`, contiguous |
| `str`, `&str` | `struct { ptr<i8,2>, intptr }` | `fstr`, utf8 |
| `&T`, `&mut T`, `*const T`, `*mut T`, `NonNull<T>`, `Box<T>` (thin) | `ptr<T,2>` | |
| `dyn Trait` pointers | `struct { ptr data, ptr vtable }` | `fdyn` |
| `fn` item | zero-size; calls are direct | |
| `fn` pointer | `ptr` to a `fn` type row, tier 2 | |
| closure | `struct` of captures (file 5) | `fclosure` at a boundary |
| `enum` without data | the discriminant integer | `fenum`, closed |
| `enum` with data | storage struct (3.4) | `foption`, `fresult` where they apply |
| `union` | `union` for `repr(C)`; otherwise storage struct | `funion`, raw |
| `repr(simd)` vectors from `core::arch` | `vec` when 8 to 64 bytes and an element type VBF allows | |

# 3.3 Layout rule (RSD-04)

`repr(Rust)` layout is chosen by `rustc` and is not stable across versions. The lowering therefore never lets VBF recompute it:

1. read size, alignment, field offsets and variants from the facts;
2. emit the fields sorted by offset, inserting `[i8; n]` rows for gaps and tail, so that the `@repr(C)` rule (layout byte 1) reproduces every offset; use layout 2 (packed) with explicit padding for `repr(packed)`;
3. set `align` to the `rustc` alignment when it differs from the natural one;
4. check the resulting offsets with `layout.offset` and `layout.size` folding in the writer; a difference is `ERR_TRANSLATE_LOWERING_LAYOUT_MISMATCH`.

The source order of fields is recorded in `RFNM`. Two structurally equal Rust types stay distinct through `NOMINAL` only where recovery or `TypeId` needs it.

# 3.4 Enums

| Layout from facts | Representation | Read of the discriminant |
| :--- | :--- | :--- |
| single variant | the variant fields as a struct | constant |
| direct tag | storage struct (an array of the largest alignment unit plus explicit tail bytes) | load the tag at its offset (`gep.byte`, `ptrcast`, `load`), then `zext` or `sext` to the discriminant type |
| niche (one field of one variant also encodes the others) | the untagged variant's layout | `d = tag - niche_start`; if `d <u count` the variant is `first + d`, else the untagged variant |
| uninhabited | no storage | reaching it is `unreachable` |

Writing: `SetDiscriminant` becomes a tag store, or nothing for the untagged variant. Variant fields are accessed by byte offset and `ptrcast`; VBF allows the access type to differ from the pointee. `Option<&T>`, `Option<Box<T>>`, `Option<NonZeroU32>` follow the niche rule and carry `FTYP foption` with `niche` 1 (null) or 2 (reserved pattern). VBF reserves niche value 2 in the row table; a niche that is neither is described only by the code, so such a type is refused **at a boundary** (engine 26.5.5).

# 3.5 Dynamically sized types

A pointer to a DST is `(data, metadata)`: length for slices and `str`, vtable for trait objects. A struct with an unsized tail is a pointer plus metadata; the tail offset is the fixed prefix rounded up to the tail alignment, which for a `dyn` tail is read from the vtable at run time. Unsized locals and unsized function parameters are unstable and refused.

# 3.6 Numeric semantics

| MIR operation | VBF | Note |
| :--- | :--- | :--- |
| `Add`, `Sub`, `Mul` (wrapping meaning) | `add.wrap`, `sub.wrap`, `mul.wrap` | |
| checked pair (`AddWithOverflow` and so on) followed by `Assert` | under abort: `add.ovf.s`/`.u` directly (trap `overflow` 2). Under unwind: wrap, compute the overflow bit, `brif` to a panic block | VBF has no operation that returns the overflow bit as a value (RSG-02). Bit formulas: signed add `((a^r)&(b^r))<0`; signed sub `((a^b)&(a^r))<0`; unsigned add `r<a`; unsigned sub `a<b`; multiply: `mulhi.u != 0`, or `mulhi.s != r ashr (w-1)` |
| `Div`, `Rem` | `sdiv`, `udiv`, `srem`, `urem` (truncating) | MIR already asserts zero divisor and `MIN / -1`; under unwind those asserts become panic blocks |
| `Shl`, `Shr` | amount `and (w-1)`, then `shl.def`, `lshr.def`, `ashr.def` | the debug-build amount check is a MIR `Assert` |
| unchecked arithmetic (`unchecked_add`, exact division) | the wrapping or ordinary form | Rust undefined behaviour becomes a defined result |
| `wrapping_*`, `saturating_*`, `overflowing_*`, `checked_*` | `.wrap`, `.sat`, the formulas above | |
| float `+ - * /`, `%` | `fadd`..`fdiv`, `frem`, strict | no contraction or reassociation; `fmuladd` is lowered as two operations |
| float comparison | `fcmp` ordered; `!=` unordered | |
| `as` float to integer | `fptosi.sat`, `fptoui.sat` (NaN gives 0) | matches Rust `as` |
| `as` integer to integer | `trunc`, `zext`, `sext` | |
| `as` integer to float, float width | `sitofp`, `uitofp`, `fcvt` | |
| `count_ones`, `leading_zeros`, `trailing_zeros`, `swap_bytes`, `reverse_bits`, rotates | `popcnt`, `clz`, `ctz`, `bswap`, `bitrev`, `rotl`, `rotr` | |
| `u128`/`i128` | `int 128` with the same operations | alignment from the facts |
| NaN payloads | whatever the target produces | not compared in tests |

# 3.7 Target dependence

MIR already depends on the target (`cfg`, `usize`, layouts, constants, `target_feature`). A lowered Rust module is valid for **one target layout class**: `META` records pointer width and endianness, the `0x04` unit word records the architecture, and loading it for another class is E1-2522. A portable module needs one translation per class (variant sets with `TREQ` are possible later, RSQ-11).
