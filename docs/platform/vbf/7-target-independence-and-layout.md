# VBF TARGET INDEPENDENCE: WHAT IS ERASED, PARAMETERIZED OR SPECIALIZED

- **NOTE**: A VBF module must lower on a machine the producer never saw. This file states, property by property, what the format **erases** (does not mention), what it **parameterizes** (states symbolically and lowering resolves) and the single escape hatch, **specialization**, for programs that cannot stay erased. It defines abstract struct layout, target-conditional variants (`TREQ`) and the target query operation. Status: **DESIGN**.
- **NOTE (sources)**: the target list is [`../../vetra/targets.md`](../../vetra/targets.md) Section 1 (read-only); layout rules are in [`../../conventions/struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) and [`../../conventions/datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md); `@cfg` predicates in [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) Section 10; the VDK view in [`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 10.

## Table of Contents

1. [Erased, Parameterized or Specialized](#1-erased-parameterized-or-specialized)
2. [Pointer Size and Integer Types](#2-pointer-size-and-integer-types)
3. [ABI and Calling Convention](#3-abi-and-calling-convention)
4. [Struct Layout](#4-struct-layout)
5. [Vector Widths and Loop Hints](#5-vector-widths-and-loop-hints)
6. [Target Conditionals: TREQ and Variants](#6-target-conditionals-treq-and-variants)
7. [System Calls, Natives and Target Intrinsics](#7-system-calls-natives-and-target-intrinsics)
8. [Specialization](#8-specialization)
9. [Target Queries](#9-target-queries)
10. [What the Producer Must Do](#10-what-the-producer-must-do)
11. [Cross-Links](#11-cross-links)

---

# 1. Erased, Parameterized or Specialized

| Property | Treatment | Where resolved |
| :--- | :--- | :--- |
| pointer width | **erased** (`ptr` has no size); `intptr` is the pointer-sized integer | lowering (target triple) |
| endianness | **erased**; no operation exposes byte order except `bitcast` of vectors and multi-byte reads of data blobs (Section 8) | lowering |
| scalar sizes and alignments | fixed by the language (`i32` is 4 bytes); only pointers, `intptr`, `int128`/`f128` alignment and wide-integer alignment vary | lowering |
| struct size, field offsets, padding | **parameterized**: kind and alignment stored, `layout.size/align/offset` operations | lowering |
| array element stride | **parameterized**: `gep.elem` multiplies by `sizeof(elem)` | lowering |
| calling convention and ABI classification | **erased**: calls state callee and arguments only; `ABI_C` marks a C boundary | lowering (SysV AMD64, Win64, AAPCS64, ...) |
| stack frame layout, red zone, alignment | **erased** | lowering |
| system calls, OS services | **erased**: only imports and natives | lowering, linking |
| target intrinsics | **erased**: portable operations only (Section 7) | instruction selection |
| vector register width, SIMD ISA | **erased**: portable `vec` and `svec`, legalized | lowering |
| atomic width and lock-freedom | **parameterized**: operations on widths up to 128 | lowering |
| memory ordering mapping (TSO, weak) | **parameterized**: orders are abstract | lowering |
| `$vmem` tier mapping | **parameterized**: tier tags 0 to 5 | lowering ([`../../vetra/targets.md`](../../vetra/targets.md) Section 2) |
| page size, cache line size | **parameterized**: `target.query` | lowering |
| exception tables | **erased**: derived from the CFG | back end |
| object and executable container | **erased**: ELF, PE/COFF, Mach-O, other chosen by the target | link |
| optional hardware features (AVX-512, SVE2, AMX) | **parameterized** through variants and portable operations | lowering |
| debug format (DWARF, CodeView) | **erased**: neutral debug sections | back end |

# 2. Pointer Size and Integer Types

| Rule | Detail |
| :--- | :--- |
| `ptr<T, tier>` | width not stated; the size of a pointer is the target's addressing mode (the language's `compact_64`, `medium_128`, `extended_256` modes of `__vmem_addrs__` are lowering decisions, [`../../conventions/struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) scalar-size table) |
| `intptr` | the integer type with the width of a pointer; used for sizes, indices and offsets |
| `ptrtoint`, `inttoptr` | between `ptr` and `intptr` only |
| fixed widths | `i8` to `i128` and wider are exactly that wide on every target |
| indexing | `gep.elem` takes an `intptr` index; a 32-bit source index is `sext` or `zext` to `intptr` by the producer |
| pointer comparison | `icmp` of pointers compares addresses as unsigned `intptr` |
| `usize`-like constants | never folded by the producer; they are `layout.size`/`target.query` results |

# 3. ABI and Calling Convention

A call names the callee's declaration; the back end classifies the abstract signature:

| Aspect | Rule |
| :--- | :--- |
| scalar arguments | passed per the target ABI by their type (integer class, float class, pointer class) |
| aggregates | classified by the **resolved** layout of the struct type (by value in registers or by hidden reference) |
| results | `fn` has one result; an aggregate result is a struct type, returned per ABI (registers or hidden pointer) |
| C boundary | `ABI_C` on a `FUNC` or `IMPT` entry selects the target's C ABI (`@repr(C)` structs, variadics only with `fnvar`) |
| Vetra convention | any convention the back end chooses; it must be identical for all calls within one lowered module set (the lowering is closed over a link unit) |
| tail calls | `tailcall` requires the back end to guarantee a jump; a target that cannot refuses the module (`ERR_COMP_UNSUPPORTED_TARGET`) |
| varargs | only through `fnvar` |

Per-target ABIs are those of the architecture documents: System V AMD64 and Win64 ([`../../vetra/vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md)), AAPCS64 ([`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md)), accelerator conventions ([`../../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](../../vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md), [`../../vetra/vetra-bootstrap-arch-tpu-soc.md`](../../vetra/vetra-bootstrap-arch-tpu-soc.md)).

# 4. Struct Layout

**Stored:** the struct's `layout` kind, explicit `align`, field type list in declaration order, and an optional name (RTTI only) ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 4.1). **Not stored:** size, alignment (unless explicit), field offsets, padding, bit-field positions.

Resolution at lowering for a target `X` (`size_of`, `align_of`, `offset_of` are `$comptime` queries in the language, resolved at lowering by `layout.*`):

| Step | Rule |
| :-: | :--- |
| 1 | scalar sizes and alignments: `1, 2, 4, 8` bytes for 8, 16, 32, 64 bit integers and floats; `int128`/`float128` 16 bytes, alignment 16; wide `intN` is `N/8` bytes aligned to `min(N/8, 64)`; pointers and `intptr` by `X`'s pointer width; sub-byte types occupy one byte as scalars (conventions) |
| 2 | order the fields: kind `0` auto: stable sort by descending alignment, ties by declaration order (**PENDING CONVENTION (R8-VBF-07)**); kinds `1`, `2`, `3`: declaration order |
| 3 | place each field at the next offset aligned to its alignment (kind `2` caps alignment at 1) |
| 4 | struct alignment is the maximum field alignment, raised by explicit `align`; size is rounded up to the struct alignment |
| 5 | unions (tag `0D`): all fields at offset 0; size is the largest field size rounded to the largest alignment |
| 6 | `@repr(C)` follows the C layout rules of `X`'s ABI (SysV AMD64, Win64, AAPCS64) |

Because the same VBF module may be lowered for two targets with different pointer widths, the sizes and offsets of a struct containing pointers differ between them; the producer therefore never writes a layout-dependent *constant*; it writes `layout.*` operations. Source constants that depend on layout in a way a type needs (an array length equal to `$sizeof(T)`) force specialization (Section 8).

Layout of enums and `Option`/`Result` niches is resolved by the front end into explicit structs and tags **before** VBF; niche choice depends only on the type, not on the target (the conventions define it with pointer niches that hold on every target), so the same lowering result follows from the same module ([`../../conventions/containers-and-constants.md`](../../conventions/containers-and-constants.md) layout and niches paragraph).

# 5. Vector Widths and Loop Hints

Auto-vectorization chooses a width for a specific ISA, so it belongs after lowering. A VBF producer therefore (1) does **not** run the SIME auto-vectorizer of the compilation engine's target-independent stage for VBF output (Section 4.2 of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) is target-parameterized by `--mcpu` and is a consumer-side pass); (2) leaves loops scalar; (3) may attach the loop hint through the `LOOP_HEAD` block flag and the optional `HINT_LOOP` feature; (4) keeps vectors that the **program** wrote (`vec` types of a stated width) because those are semantics, not an optimization.

Legalization: a `vec` of a width the target lacks is split into supported pieces or scalarized; a lane count that is not a power of two is padded and masked; `svec` uses the target's scalable extension (SVE2, RVV) or a fixed width chosen by the target and recorded in the object; an operation without a vector form is scalarized lane by lane with identical results ([`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 4).

# 6. Target Conditionals: TREQ and Variants

The source form is `@cfg(target_arch = "...")`, `@cfg(target_os = "...")`, `@cfg(target_env = ...)`, `@cfg(target_vendor = ...)`, `@cfg(target_endian = ...)`, `@cfg(target_pointer_width = ...)` and `target_feature` ([`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) Section 10). The conventions have no `$target` conditional spelling; VBF stores the semantic equivalent. Predicates that do **not** depend on the target (`profile`, `feature`, `layer`) are resolved by the front end and never reach VBF.

A function or global that differs by target is a **variant set**: a `FUNC` or `GLOB` entry flagged `VARIANT_SET` with no body or initializer, plus an entry in `TREQ` listing alternatives. All references (`call`, `faddr`, `gaddr`, `EXPT`) name the set; lowering replaces each reference by the first alternative whose predicate holds for the target and drops every other alternative from the output.

## 6.1 `TREQ` payload

| Part | Encoding |
| :--- | :--- |
| predicate count | `ULEB` |
| predicates | each a prefix-encoded tree, Section 6.2 |
| variant set count | `ULEB` |
| variant sets | `kind u8` (0 function, 1 global), `set` `ULEB` (index of the `VARIANT_SET` entry), `nalt` `ULEB`, then `nalt` pairs (`pred` `ULEB` index, `impl` `ULEB` index of a normal `FUNC` or `GLOB` entry) |
| requirement count | `ULEB` |
| requirements | `ULEB` predicate indices; the module can be lowered only for targets satisfying **all** of them |

## 6.2 Predicate tree

| Tag | Name | Fields |
| :-: | :--- | :--- |
| `00` | `true` | none |
| `01` | `key_name` | `key` `u8`, value `ULEB` name index |
| `02` | `key_num` | `key` `u8`, value `ULEB` |
| `03` | `feature` | name index of the feature (for example `avx512f`, `sve2`) |
| `04` | `all` | `n` `ULEB`, `n` predicate trees |
| `05` | `any` | `n` `ULEB`, `n` predicate trees |
| `06` | `not` | one predicate tree |

Keys: `0` `target_arch`, `1` `target_os`, `2` `target_env`, `3` `target_vendor`, `4` `target_endian` (value `little` or `big`), `5` `target_pointer_width` (numeric, bits; `key_num`). A predicate string whose value is not a legal name (for example a numeric pointer width) is therefore stored with `key_num`; arch names such as `x86_64` and `aarch64` are legal names.

| Rule | Check |
| :--- | :--- |
| the set entry has no body (`FUNC`) or no initializer (`GLOB`); every `impl` has exactly the set's type and is not itself a set | `target` |
| alternatives are tried in listed order; the producer lists the most specific first and ends with a `true` alternative when a default exists | `target` |
| a lowering for which **no** alternative of a referenced set matches fails with `ERR_COMP_UNSUPPORTED_TARGET` (`E9223`) | lowering |
| predicate indices in range, trees well formed, depth at most 16 | `target` |
| variant sets sorted by `(kind, set)`; predicates in first-use order | `target` (canonical) |
| feature `TCOND` declared when `TREQ` has any set or requirement | `features` |

Statement-level `@cfg` inside a function is **outlined** by the producer: the differing statements become a small function, and that function is a variant set; this keeps all target conditionals at function granularity. Block-level conditionals are **PENDING CONVENTION (R8-VBF-04)**.

# 7. System Calls, Natives and Target Intrinsics

| Concern | VBF form | Resolved at |
| :--- | :--- | :--- |
| operating-system services (files, sockets, processes, time) | calls of standard-library functions (`call.imp` of `$std::*` symbols) or natives (`IMPT` kind 2) with a capability class | link: the VRE binds the symbol to the installed standard library, which was lowered for the host; natives bind to the host table |
| raw system calls | none: there is no operation | |
| inline machine instructions | none | |
| target intrinsics in source (`$asm`-like, vendor intrinsics) | allowed only inside a variant alternative for a specific predicate | the alternative is a function that either calls a native or contains portable operations |
| foreign (`$lang`) code | an import with `ABI_C`, or a data blob compiled separately; translational-engine output enters as VIR before VBF | link |

The VRE must therefore ship a standard library lowered for the local machine ([`../vre/4-standard-library-as-shipped.md`](../vre/4-standard-library-as-shipped.md)); a VBF module that imports `$std::io` never contains the library body.

# 8. Specialization

A module may record a target assumption when the program cannot stay erased:

| `META` field | Value | Meaning |
| :--- | :--- | :--- |
| `ptr_width` | non-zero | the module assumes pointers of that many bits |
| `endian` | `0` or `1` (`2` means not specialized) | the module assumes little (`0`) or big (`1`) endian byte order |

Reasons that force it: (1) a type whose structure depends on a target value (an array length computed from `$sizeof(T)` or from `target_pointer_width`); (2) a data blob read with multi-byte loads; (3) a `bitcast` of a vector to an integer of a different lane grouping on which byte order matters; (4) user `@repr(C)` types with explicit layout assertions. The producer sets the minimal assumption. How the front end exposes target-dependent `$comptime` values (so that the emitter can tell a target-dependent type from a target-independent one) is **PENDING CONVENTION (R8-VBF-03)**: until it is defined, the emitter must conservatively treat any `$comptime` value derived from `$sizeof`, `$alignof` or `target_*` that reaches a type as a forced specialization. The lowering **refuses** a target that violates an assumption (`ERR_COMP_UNSUPPORTED_TARGET`); it never "adapts". Feature `SPEC` marks such modules, and a sealing policy may refuse them for cross-platform rematerialization when the target class differs ([`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 4). A producer can also emit one module per target class (64-bit little-endian, 32-bit little-endian, 64-bit big-endian) and let the container carry the matching one; the format itself ships a single module.

# 9. Target Queries

Operation `97` `target.query` has the template `b` and the result type `intptr`; it is folded to a constant at lowering. This is how `cache_line_bytes()` of the VDK document (64 on x86-64 and Linux AArch64, 128 on Apple Silicon) and similar values stay erased.

| Byte | Query | Value |
| :-: | :--- | :--- |
| 0 | `pointer_width_bits` | 16, 32, 64, 128 or 256 |
| 1 | `cache_line_bytes` | bytes |
| 2 | `page_size_bytes` | bytes (4096, 16384 on Apple Silicon) |
| 3 | `endian` | 0 little, 1 big |
| 4 | `max_lock_free_atomic_bits` | bits |
| 5 | `vector_register_bits` | bits of the widest fixed vector register, 0 if none |
| 6 | `sve_vscale_min` | minimum scalable vector multiple, 0 if none |

A query byte not defined in the reader's minor is rejected. A module whose control flow branches on `endian` or `pointer_width_bits` is not specialized (both arms are lowered and the dead arm is folded away by the target-dependent cleanup of the consumer); if the dead arm does not verify on the target (it would use an unsupported feature) the lowering still accepts the module because dead-arm folding runs before feature checking of the lowered form.

# 10. What the Producer Must Do

| Producer obligation | Reason |
| :--- | :--- |
| write `layout.*` and `target.query`, never folded target-dependent constants | G4 |
| leave auto-vectorization and register decisions to the consumer | Section 5 |
| outline statement-level `@cfg` into function variants | Section 6 |
| resolve profile, feature and layer predicates itself | not target data |
| set the minimal specialization (`META.ptr_width`, `META.endian`) | Section 8 |
| keep ABI details out of types and calls | Section 3 |
| not embed a path, host name, time or CPU feature probe (`--mcpu=native` is forbidden under `--deterministic`, [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 10.2) | determinism |

# 11. Cross-Links

[`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`6-operation-set.md`](6-operation-set.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) · [`../../vetra/targets.md`](../../vetra/targets.md) · [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md)
