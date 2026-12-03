# 3. Modules, target triples, data layout and types

## 3.1 Module constructs

| LLVM module construct | St | Handling |
| :--- | :-: | :--- |
| module identifier, `source_filename` | D | recovery text only |
| `target triple` | A | mandatory; must equal the request's target after normalisation. A module without a triple is refused |
| `target datalayout` | A | mandatory; Section 3.3 |
| identified and literal struct types, opaque types | A, E | Section 3.5; an opaque type may appear only behind `ptr` or in an external declaration that is never accessed |
| global variables, functions, declarations, aliases, ifuncs, comdats | | chapter 4 |
| attribute groups | A | expanded at each use (chapter 8) |
| `module asm` | R | chapter 11 |
| named metadata, module flags | | chapter 12 |
| summary index (ThinLTO) | D | chapter 13 |
| use-list order directives | D | the lowering never depends on use list order |

## 3.2 Targets

| Triple family | `ARCH` | `ptr_width`, endian | St (first phase) |
| :--- | :-: | :--- | :-: |
| `x86_64-*-linux-gnu` and `musl`, `x86_64-pc-windows-msvc`, `x86_64-apple-macos*` | 1 | 64, little | A |
| `aarch64-*-linux-*`, `arm64-apple-*`, `aarch64-pc-windows-msvc` | 2 | 64, little | A |
| `riscv64-*-linux-*` | 3 | 64, little | A |
| 32 bit little-endian (`i386`, `armv7`, `riscv32`, `wasm32`) | | 32 | R now; the design carries over with `ptr_width` 32 and needs `ARCH` values (OQ-LLV-05) |
| big-endian (`powerpc64`, `s390x`, `sparc64`) | | | R now: vector bit casts and wide loads need the endian rules of [`vbf/6`](../../../vbf/6-operation-set.md) Section 8 |
| GPU (`nvptx64`, `amdgcn`, `spirv`) | | | R at L1; chapter 11 |
| `bpf`, everything else | | | R |

The vendor and environment parts select the C ABI (SysV AMD64, Win64, AAPCS64 and the Apple variant, RISC-V LP64D). A triple that differs only in OS version is normalised; anything else different between two linked modules is `ERR_LLVM_TARGET_MISMATCH`.

## 3.3 Data layout

OBSERVED data layout strings of clang 21.1.8:

| Triple | Data layout |
| :--- | :--- |
| `x86_64-linux-gnu` | `e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128` |
| `aarch64-linux-gnu` | `e-m:e-p270:32:32-p271:32:32-p272:64:64-i8:8:32-i16:16:32-i64:64-i128:128-n32:64-S128-Fn32` |
| `x86_64-pc-windows-msvc` | `e-m:w-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128` |
| `riscv64-linux-gnu` | `e-m:e-p:64:64-i64:64-i128:128-n32:64-S128` |
| `wasm32-wasi` | `e-m:e-p:32:32-p10:8:8-p20:8:8-i64:64-i128:128-n32:64-S128-ni:1:10:20` |
| `nvptx64-nvidia-cuda` | `e-p6:32:32-i64:64-i128:128-v16:16-v32:32-n16:32:64` |
| `amdgcn-amd-amdhsa` | `e-p:64:64-p1:64:64-p2:32:32-...-S32-A5-G1-ni:7:8:9` |

| Specification | Use |
| :--- | :--- |
| `e`, `E` | endianness; `META` endian under `SPEC` |
| `p[n]:size:abi[:pref[:idx]]` | pointer size and index width per address space; space 0 defines `ptr_width`; a differing index width in space 0 is refused |
| `i`, `f`, `v`, `a` alignments | the layout computation of Section 3.6 |
| `n` native widths, `S` stack alignment | hints; `S` bounds `alloca` alignment without dynamic realignment |
| `m:` mangling | symbol prefix rules for the link environment |
| `P`, `A`, `G` | program, alloca and global address space; non-zero only on targets refused in this phase |
| `ni:` non-integral pointer spaces | any use of such a space is refused |
| `Fi`, `Fn` | function pointer alignment; D |

Rules: the string must parse completely; it must equal the pinned expected layout of the normalised triple for the pinned LLVM major (a table kept with the pins). A module with a hand edited layout is refused (`ERR_LLVM_DATALAYOUT_MISMATCH`): the VBF back end applies its own ABI for the triple and cannot honour a private layout.

## 3.4 Specialisation

LLVM IR is not target neutral: sizes appear as constants (`alloca [24 x i8]`, `memcpy` lengths, byte offsets in `getelementptr i8`), struct arguments are already coerced to registers, `byval` and `sret` are placed. Therefore every module sets feature `SPEC`, `META.ptr_width` and the endian field ([`vbf/7`](../../../vbf/7-target-independence-and-layout.md) Section 8). A sealed rematerialisation on another target class is refused. This is a property of the input, not a limit of the lowering.

## 3.5 Types

| LLVM type | VBF type | St | Notes |
| :--- | :--- | :-: | :--- |
| `void` | `void` | A | |
| `i1` | `int` 1 | A | one byte in memory |
| `iN`, N up to 16384 | `int` N (feature `WIDEINT` above 128) | A | no signedness; operations carry it |
| `iN`, N above 16384 | | R | LLVM allows up to `2^23 - 1` |
| `half`, `bfloat` | `f16`, `bf16` | A | |
| `float`, `double` | `f32`, `f64` | A | |
| `x86_fp80` | `f80` (`FLOATX`) | A | x86 targets only |
| `fp128` | `f128` (`FLOATX`) | A | |
| `ppc_fp128` | | R | no VBF kind |
| `ptr` | `ptr<i8, tier 2>` | A | LLV-D04. `ptr` types need feature `VMEM` as in the C and C++ set |
| `ptr addrspace(n)`, n not 0 | | R | chapter 11 |
| `[N x T]` | `array` | A | `[0 x T]` as a trailing member is a flexible array: lowered as offset only |
| `{...}`, `<{...}>`, named struct | `struct` | E | Section 3.6; names go to `RFNM` |
| `<N x T>` fixed vector | `vec` or `array` | A, E | chapter 11 |
| `<vscale x N x T>` | `svec` | R | chapter 11 |
| function type | `fn`, `fnvar` | A | one result; a struct result stays a struct |
| `label` | | | blocks are not values; `blockaddress` in chapter 6 |
| `token` | | E | consumed by funclet and coroutine handling; no value in the output |
| `metadata` | | D | only as intrinsic operand |
| `x86_amx` | | R | tile types |
| target extension types `target("...")` | | R | `spirv.*`, `aarch64.svcount`, `riscv.vector.tuple` and others |
| `x86_mmx` | | | no longer exists in the pinned release; old bitcode upgrades to `<1 x i64>` |

## 3.6 Struct layout

The lowering computes every offset, size and alignment from the data layout, then picks the first form that reproduces them exactly:

| Form | Condition |
| :--- | :--- |
| `struct` with `layout` 1 (`@repr(C)`) | the VBF C layout rules of the target give the same offsets and size (proved by a layout check that compares both computations) |
| `struct` with `layout` 2 (packed) and explicit `[k x i8]` padding fields, plus the explicit alignment | otherwise |
| refusal | the target cannot express the alignment |

Whether `@align(N)` on a packed struct raises its alignment is not stated by [`vbf/4`](../../../vbf/4-pools-types-and-symbol-tables.md) Section 4.1; until it is, an over-aligned padded struct places the alignment on each `alloca`, global and access instead (OQ-LLV-06).

LLVM field indices map to VBF field indices through a per type table (padding fields shift them). Named structs are structurally merged unless `NOMINAL` is needed for recovery; the merge never changes layout. Recursive types exist only through `ptr`, which is `ptr<i8>`, so no type cycle arises.

## 3.7 Integers whose width is not 8, 16, 32, 64 or 128

| Place | Rule |
| :--- | :--- |
| values and arithmetic | `iN` operations directly |
| memory | `load iN` reads the store size (N rounded up to bytes) through an integer of that width and truncates; `store` zero extends. Store sizes that are not 1, 2, 4, 8 or 16 bytes are split into little-endian pieces. High padding bits read from foreign memory are discarded (LLVM leaves that case undefined or poison) |
| arrays and fields | the element stride is the allocation size from the data layout; the element type in VBF is the integer of the allocation size |
| calls on a C boundary | widened by `signext` or `zeroext` (chapter 8) |
