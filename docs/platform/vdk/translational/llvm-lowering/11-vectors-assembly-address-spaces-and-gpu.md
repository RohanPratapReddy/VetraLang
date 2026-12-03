# 11. Vectors, assembly, address spaces and GPU targets

## 11.1 Fixed vectors

VBF vectors are portable only for lanes `i8`, `i16`, `i32`, `i64`, `f32`, `f64`, a lane count that is a power of two of at least 2, and 8 to 64 bytes total ([`vbf/27`](../../../vbf/27-atomic-and-vector-operations.md) Section 2). LLVM vectors are far wider. Legalisation is deterministic and independent of the target's registers:

| LLVM vector | Output |
| :--- | :--- |
| portable shape | `vec` |
| longer than 64 bytes, lane count a power of two | split into the largest portable pieces; the value is a tuple of pieces |
| shorter than 8 bytes, or lane count not a power of two (`<3 x float>`) | scalarised into lanes |
| lanes of `ptr`, `half`, `bfloat`, `x86_fp80`, `fp128`, odd integers | scalarised |
| `<N x i1>` produced by a compare | the mask vector of the compare's operand shape (all ones or zero lanes); `select`, `and`, `or`, `xor` keep it as a mask; `zext` gives `vec.and` with one, `sext` is the mask itself |
| `<N x i1>` stored, bit cast or used otherwise | packed to or from an `iN` integer with lane 0 in the least significant bit (little-endian targets); `vec.movemask` where the shape matches |
| vector in a call boundary | only portable shapes on closed functions; on open functions chapter 8 |
| vector in memory | LLVM layout (lanes packed, size rounded up); legalised accesses reproduce exactly those bytes and no more |

Lane arithmetic in VBF wraps; shifts of at least the lane width are defined: both refine poison. Operations VBF lacks on vectors (integer division and remainder, `frem`, unordered compares other than `fne`, vector `ctlz`, `cttz`, `bswap`, `fshl`) are expanded per lane.

## 11.2 Scalable vectors

`<vscale x N x T>` maps by type to `svec(T, N)` (feature `SVEC`). OBSERVED: the pinned verifier accepts such functions.

| Case | St |
| :--- | :-: |
| function has `vscale_range(k,k)` (exact), and the target pin agrees | A, by treating the type as the fixed vector of `N*k` lanes, then Section 11.1; `llvm.vscale` becomes the constant `k` |
| anything else | R (`ERR_LLVM_SCALABLE_VECTOR`) |

**Gap LLV-G04.** VBF has no operation that yields `vscale` (`target.query` 6 gives only a minimum), [`vbf/27`](../../../vbf/27-atomic-and-vector-operations.md) types its vector operations for `vec` only although `vbf/6` Section 1 says lane-wise operations accept `svec`, and there are no scalable loads with governing predicates, no stack slots of scalable size and no `stepvector`. Length agnostic SVE and RVV code, including aggregates such as `svcount` and register tuples, therefore cannot be expressed. A VBF revision is required first (LLV-P26).

## 11.3 Inline assembly

OBSERVED: `call i32 asm "bswap $0", "=r,0,~{dirflag}"(i32 %x)` and a `callbr ... asm` both pass the verifier.

| Construct | St | Reason |
| :--- | :-: | :--- |
| inline `asm` with instructions | R (`ERR_LLVM_INLINE_ASM`) | no VBF operation; text is never assembled from translation input at L1 |
| empty template with only a memory clobber (compiler barrier) | A | `fence seqcst`, stronger than needed |
| empty template that ties inputs to outputs (value barrier) | A | identity; not honoured as an optimisation barrier, reported |
| `callbr` | R | |
| `module asm` | R | defines symbols outside the module's tables |
| a recognised idiom table (exact template and constraint strings mapped to portable operations) | later, closed list | each row needs a test against the real instruction |

## 11.4 Sealed residue (L3)

A function that needs assembly or target intrinsics may, on explicit request (`llvm_allow_sealed`), be extracted with the definitions it references, compiled by the pinned compiler to object code for the exact target and stored as `FPAY` kind 0, with a `FRIT` run entry and a call by `pay.run`. Conditions: the function takes and returns only types of chapter 8 Section 8.3; it shares no `internal` global with translated code; the block level becomes 3; the tool and hash are pinned. Without the request the translation refuses. Provider rows for the compiler are those of the engine; none is added here.

## 11.5 Address spaces

| Target | LLVM address space | Meaning | Treatment |
| :--- | :--- | :--- | :--- |
| all CPU targets | 0 | generic | `ptr<i8, tier 2>` |
| x86 | 270, 271, 272 | 32 bit signed, 32 bit unsigned, 64 bit pointers (Microsoft mixed pointers) | R |
| x86 | 256, 257, 258 | segment relative (`gs`, `fs`, `ss`) | R |
| wasm | 1, 10, 20 | globals and reference types (non integral) | R |
| NVPTX | 0 generic, 1 global, 3 shared, 4 constant, 5 local | | GPU path, Section 11.6 |
| AMDGPU | 0 flat, 1 global, 2 region, 3 local, 4 constant, 5 private, 6 constant 32 bit, 7 to 9 buffer pointers | 7 to 9 are non integral | GPU path; 2 and 7 to 9 R |
| SPIR | 0 private, 1 global, 2 constant, 3 local, 4 generic | | GPU path |
| any non integral space (`ni:` in the data layout) | | | R |

VBF tier tags 0 to 5 are **memory tiers**, not address spaces. An address space is never encoded as a tier.

## 11.6 GPU targets

The translational engine already defines device code: pointers `ptr<T, tier 1>` with an `FTYP` `fdevptr` row naming the space (`generic`, `global`, `shared`, `local`, `constant`, `param`), a kernel marker with a `GPUM` row, and closed `dev_*` intrinsics (Parts 31 to 39). LLVM IR for a GPU triple fits that model only partly.

| Step | Content | Status |
| :--- | :--- | :--- |
| first phase | GPU triples are refused at L1. A GPU module may be compiled by the pinned tool into a sealed device payload (`FPAY` kinds 8 to 15 of the GPU addendum) | designed |
| second phase | NVVM and AMDGPU modules: address spaces to `fdevptr`; `ptx_kernel`, `amdgpu_kernel`, `spir_kernel` to kernel entities with `GPUM`; thread index, barrier and fence intrinsics to `dev_*` through a closed table; pointer width per space from the data layout (shared and private pointers are 32 bit on AMDGPU: they stay opaque device pointers) | open (OQ-LLV-11) |
| never | graphics shader stages, image and sampler intrinsics, buffer resource pointers, convergence tokens | refused |

Other routes into GPU code (CUDA, HIP, OpenCL C, SPIR-V, PTX readers) are the engine's own and are preferred.
