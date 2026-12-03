# 7. UNSAFE CODE, ASSEMBLY, FFI, ABI AND CONSTANT EVALUATION

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 7.1 `unsafe` and undefined behaviour

| Topic | Rule |
| :--- | :--- |
| policy | VBF has no undefined behaviour. Each Rust construct whose misuse is undefined gets a defined VBF operation. A program **with** undefined behaviour gets some defined behaviour, possibly different from what native `rustc` does. Translation does not detect it and is not a checker such as an interpreter of MIR |
| gate | a block containing `unsafe` needs `$unsafe` at the Vetra call site and isolation class 1 or more (engine 23.2.3); E1-2533 |
| unsafety inside the sysroot and vendored crates | accepted under the unit's pin and policy; recorded |
| `unsafe fn`, `unsafe impl`, `unsafe extern`, `unsafe` attributes | compile time; `RFRC` item `0x25` marks regions |
| recovery | the region marks and text |

# 7.2 Raw pointers and memory

| Rust | VBF |
| :--- | :--- |
| `*const T`, `*mut T` | `ptr<T,2>`; fat forms as in 3.2 |
| `add`, `sub`, `offset`, `wrapping_offset` | `gep.elem` or `gep.byte`; out of bounds is not undefined here, an access outside the arena traps `oob` |
| `offset_from` | `ptrtoint` difference divided by the element size |
| `read`, `write`, `read_unaligned`, `write_unaligned`, `copy`, `copy_nonoverlapping`, `write_bytes` | `load`, `store` with the alignment nibble, `memmove`, `memcpy`, `memset` |
| address and integer casts, strict and exposed provenance APIs | `ptrtoint`, `inttoptr`. VBF has no provenance; pointer authentication or tagged 256-bit pointer lowerings may reject a forged pointer at run time (RSG-06) |
| null or dangling access | trap from the memory system where it detects it; not guaranteed |
| `transmute` | `bitcast` for equal-width scalars and vectors, `ptrcast` between pointers, otherwise `memcpy` through a slot |
| `MaybeUninit` | storage; cleared (4.1) |
| `union` field access | `load` or `store` through a `ptrcast` at offset 0 or at the field offset of the facts |
| invalid values (`bool` 2, bad `char`, bad discriminant) | no check inside the block; checked at every boundary entry |
| `extern type`, custom DSTs | unstable: refused |

# 7.3 Inline assembly and target intrinsics

VBF has **no portable assembly operation** (also stated for bypass regions, [`../../../vbf/35-bare-metal-bypass-lowering.md`](../../../vbf/35-bare-metal-bypass-lowering.md)).

| Construct | Rule |
| :--- | :--- |
| `asm!` in portable output | refused (E1-2530) |
| `global_asm!`, naked functions | refused |
| sealed route (RSD-08) | the function is compiled by the pinned `rustc` to an object, stored as an `FPAY` row (kind 0), entered through an `ABI_C` import; level L0, isolation class 1 or more, one target only, needs `$unsafe` and a policy flag. Nothing inside is verified |
| empty `asm!` used as an optimisation barrier (`black_box` style) | `black_box` is lowered to a plain value use; hand-written barrier assembly is still assembly and refused |
| `core::arch` intrinsics with a one-to-one portable form | VBF vector operations |
| other intrinsics, CPUID, ports, system registers | E1-2532, or the sealed route |
| `#[target_feature]`, `is_x86_feature_detected!` | features above the target baseline are refused (E1-2531); detection returns false for them |
| `core::simd` (portable SIMD) | unstable |
| compiler intrinsics used by the sysroot (`core::intrinsics`) | closed table from intrinsic to VBF operation or runtime row; unknown is E1-2532 |

# 7.4 FFI and ABI

| Topic | Rule |
| :--- | :--- |
| Rust ABI | unstable; never visible across the boundary. Inside a module, calls use the Vetra convention and the Rust signature types |
| `extern "C"`, `"system"`, target C ABIs named by engine 4.6 | entity flag `ABI_C`; aggregate classification by the Vetra back end, cross-checked against the `FnAbi` facts |
| `extern "C-unwind"` and other unwinding ABIs, `"rust-call"` outside closures | refused (E1-2534, E1-2535) |
| imports (`unsafe extern` blocks, `#[link]`, `#[link_name]`) | closed static import list from the pin set; variadic imports use `fnvar` |
| exports (`#[unsafe(no_mangle)]`, `#[export_name]`, `pub extern`) | `EXPT` rows; symbol collisions are `ERR_TRANSLATE_LINK_SYMBOL_CONFLICT` |
| `#[link_section]`, constructor sections, `#[used]` tricks, weak linkage | refused (E1-2541) |
| `repr(C)`, `repr(transparent)`, `repr(u8)`, `repr(align)`, `repr(packed)` | layout from facts, `FTYP fstruct` `layout_src` 1 or 2, `fenum` |
| callbacks into Vetra | `extern "C" fn` pointers; closures as `(fn, ctx)` |
| strings | `&str` is class V; `CString` is a copy; incoming bytes are checked for UTF-8 before they become `str` |
| ownership across | `Box<T>`, `Arc<T>`, `Vec<T>`, `String` are class H or C (engine 26.5.5); never layout-shared |
| `bool`, `char`, enums | range checked on entry |
| dynamic loading | only static names (PGX-3) |

# 7.5 Constants, statics and constant evaluation

| Topic | Rule |
| :--- | :--- |
| who evaluates | the pinned `rustc` only. The lowering never re-evaluates a `const fn`, so the two cannot disagree |
| scalar constants | inline `iconst`, `fconst` |
| aggregate constants and constant allocations | `DATA` blobs with relocations to other blobs and functions; the allocation graph of the facts is copied byte for byte |
| provenance in constants | every pointer-sized relocation of the facts becomes a `RELOC`; a pointer fragment that is not a whole relocation is refused (E1-2538) |
| padding and uninitialised constant bytes | written as zero |
| promoted temporaries, inline `const`, associated consts, const generics | already constants of the instance |
| `static` | a global entity; interior mutable or `static mut` goes to writable data |
| address identity of equal constants | unspecified in Rust; blobs are deduplicated by content |
| constant panics, `const` assertions | compile errors of `rustc` |
| evaluation limits | bounded by sandbox time and memory (RS-SEC-10) |
| recovery | `const fn` bodies and the expression text come only from block text |
