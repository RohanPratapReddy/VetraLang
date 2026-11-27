# VBF COMPARED WITH WEBASSEMBLY, JVM CLASS FILES, LLVM BITCODE, .NET CIL AND SPIR-V

- **NOTE**: This file compares VBF with five established portable code formats on the properties that drove its design. The statements about the other formats are from general knowledge of those formats (published specifications), simplified; they are not measurements and not a substitute for their specifications. Statements about VBF are **DESIGN**. For the JVM mapping of the VVM itself see [`../vvm/15-jvm-comparison.md`](../vvm/15-jvm-comparison.md).

## Table of Contents

1. [Purpose of the Comparison](#1-purpose-of-the-comparison)
2. [Comparison Table](#2-comparison-table)
3. [Reading the Table](#3-reading-the-table)
4. [Lessons Taken and Rejected](#4-lessons-taken-and-rejected)
5. [Cross-Links](#5-cross-links)

---

# 1. Purpose of the Comparison

VBF is closest in role to LLVM bitcode (a compiler IR serialized and lowered per target) and SPIR-V (an SSA IR with ids, shipped to a driver that lowers it), and closest in intended distribution to WebAssembly, JVM class files and CIL (portable code verified by a consumer). It differs from all of them in being a **profile of its own compiler's IR**, in having **no execution engine of its own**, and in being designed to be **sealed**.

# 2. Comparison Table

| Property | VBF | WebAssembly | JVM class file | LLVM bitcode | .NET CIL (PE/ECMA-335) | SPIR-V |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| primary role | portable payload lowered to native code on the target; library and cross-compile exchange | portable code run in a sandboxed VM or compiled AOT | portable code run by the JVM | compiler IR serialization | portable code run by the CLR (JIT or AOT) | shader and kernel IR consumed by a driver |
| execution model | none (lowered); `.vmar` is a separate lowering target | stack machine VM, structured control flow | stack machine VM, JIT tiers | not executed (IR) | stack machine VM, JIT or AOT | consumed by driver compilers |
| code model | **SSA with block parameters** derived from the first incoming edge (no block headers), relative operands, compact and immediate forms (fused compare-and-branch, `load.n`, `store.i`, `bounds`) | stack machine | stack machine with typed locals | SSA with phi nodes | stack machine | SSA with phi and ids |
| control flow | arbitrary CFG, irreducible allowed | structured (blocks, loops, `br`), no irreducible | arbitrary jumps with stack maps | arbitrary CFG | arbitrary branches | structured (merge and continue constructs) required for Vulkan |
| type system | explicit table: integers of any width up to 16384 bits, floats, tiered pointers, vectors, structs with abstract layout | four value types plus references (and extension types) | classes, descriptors, primitive types | rich typed IR (opaque pointers in recent versions) | rich metadata types | scalar, vector, matrix, image types, pointers with storage classes |
| target independence | layout, pointer width, ABI erased or parameterized; variants for target conditionals | mostly 32/64-bit linear memory (memory64), little-endian fixed | fully abstract objects | partly (target triple and data layout inside the module) | abstract objects (platform invoke is target specific) | fixed addressing model per module |
| memory model | `$vmem` tiered typed pointers; atomics with C++-style orders | linear memory, atomics (threads proposal) | managed heap, JMM | typed memory, C++ atomics | managed heap, CLR memory model | storage classes, memory semantics bits |
| undefined behaviour | none: every operation defined or traps | none (traps) | none (exceptions) | yes (undef, poison) | mostly none | some (undefined values) |
| verification | linear; ordered checks reusing the VVM check families; hash-first | linear, type-based validation (well known, fast) | stack-map verification with a type-checking verifier | module verifier (not a security boundary) | peverify-style metadata and IL verification | validator |
| integrity | leaf, core and full SHA-256 in the header; the core hash covers the import closure (the hashes of the imported modules); signature by the seal manifest | none in format (signing external) | JAR signing outside the class file | optional module hash in the bitcode wrapper | strong-name and Authenticode outside the IL | none in format |
| canonical byte form | **defined**: one encoding per logical module | not canonical (producers may differ; LEB128 padding allowed by the spec in some places) | not canonical | not canonical | not canonical | not canonical |
| integer encoding | canonical LEB128 (v2.0 compact) and Unified 64-Bit Word Framing (`[Classifier:8 \| Header:24 \| Payload:32]`, single 64-bit load decoding) with UVCF 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N`, `Domain 26` subtype `3` `N=64`) | LEB128 (padding allowed in places) | fixed-width big-endian with tables | VBR of 6-bit chunks in a bitstream | compressed integers in metadata, fixed-width IL | 32-bit words |
| names | **none**: entities are numbered by uids assigned from the code and its imports, imports are identified by the imported module's `core_hash`; names exist only in the DCVBF recovery sections, keyed by uid | UTF-8 import and export names (custom name section optional) | UTF-8 constant pool names for everything | strings in a string table (symbol names kept) | UTF-8 heaps; all member names kept | optional debug names, decorations |
| debug information | separate, strippable, non-core, hash-independent, no names (line tables and scopes keyed by function uid) | custom sections (name section, DWARF in custom sections) | `LineNumberTable` and attributes in the class | metadata and `dbg` records | PDB separate, metadata | `OpLine` and debug instruction sets |
| versioning | major and minor, required and optional features, optional sections skippable | version 1 plus feature proposals | major and minor class-file version | bitcode version and identification block | metadata version and framework versioning | version word, capabilities and extensions |
| compression | per-section option: zstd or **VLZ** (an LZMA-style codec with a normative greedy reference encoder, so stored bytes are reproducible), plus UVCF `compressed=1` (`[codec:16][raw_length:64][frame]`, `1024×` cap); hash on raw content | none (relies on transport compression) | none (JAR deflate) | none (bitstream is dense) | none (transport) | none |
| module granularity | one module per file | one module | one class per file (archive: JAR) | one module | assembly of modules | one module |
| size characteristic | designed smaller than source; fixed overhead 96-byte header plus a variable section table of about 3 to 4 bytes per section (MEASURED by the prototype toolchain: `convert.vtra` 3649 bytes in the v1 design, 1725 bytes in v2, 1127 bytes with `FLOW` compressed by VLZ; the `demo_sum` example is 156 bytes, COMPUTED) | compact binary, small | verbose constant pool; compact code | dense bitstream | metadata heavy | fixed-width words, larger |
| lowering cost | lowest for the compiler that owns the IR (already SSA); target resolved at lowering | needs validation then compile; fast single-pass compilers exist | needs stack-to-SSA | direct | needs stack-to-SSA | driver-dependent |
| intended confidentiality | none; sealed by the seal layer | none | none | none | obfuscators external | none |
| design status here | DESIGN | standard, widely implemented | standard, widely implemented | de facto standard, version-coupled to LLVM | standard | standard |

# 3. Reading the Table

| Observation | Consequence for VBF |
| :--- | :--- |
| LLVM bitcode is the nearest relative but is coupled to one compiler version, not canonical, retains undefined behaviour and carries target data layout | VBF is versioned independently of the compiler build, canonical, UB-free and target-erased |
| WebAssembly proves that a compact, fast-to-validate portable form is practical, but its structured control flow and fixed-width linear memory would cost the Vetra compiler a restructuring and a memory-model translation | VBF keeps the CFG and tiered pointers |
| JVM and CIL carry a type-rich metadata model and run on a managed VM; Vetra's model is ownership and explicit memory with no universal collector | VBF has no object model; structs and layouts only |
| SPIR-V's ids and SSA resemble VBF's values, but SPIR-V needs structured control flow for its targets and fixes the addressing model per module | the SPIR-V back end of VBF must structurize ([`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 3) |
| none of the five defines a canonical form with a hash identity bound to a signature | VBF defines one because the seal binds `core_hash` |
| none is designed to be encrypted next to machine code | VBF is plaintext structure; the seal encrypts it |
| every one of the five keeps symbol names in the file (export names, constant pool, string table, metadata heaps) | VBF identifies imports by the imported module's hash and numbers entities by assigned uids; the size and identity effects were MEASURED by the prototype toolchain on `convert.vtra` and `demo_sum` ([`18-worked-example.md`](18-worked-example.md)) |

# 4. Lessons Taken and Rejected

| Lesson | Decision |
| :--- | :--- |
| LEB128 integers are compact (WebAssembly, DWARF) | adopted, with canonical minimal form |
| a custom name section keeps names out of the core (WebAssembly) | adopted and **taken further**: no name exists anywhere in plain VBF (no export or import names, no debug names); names live only in the DCVBF recovery sections keyed by uid, so a plain module reveals nothing about the source vocabulary |
| fused compare-and-branch and immediate operands (register and JIT-oriented IRs, WebAssembly proposals for superinstructions) | adopted: `brcmp`, the `.i` arithmetic family, `store.i`, `ret.i`; the canonical form says exactly when each must be used |
| no block headers; block parameters inferred from the first branch (compact SSA encodings) | adopted: block parameters are derived from the first incoming edge |
| an own compression codec with a normative reference encoder (none of the five; bitstream formats compress internally) | adopted: VLZ as a section compression method, fixed greedy reference encoder, so a sealed build is reproducible without a pinned library |
| feature negotiation by bits (WebAssembly proposals, SPIR-V capabilities) | adopted: required and optional feature bits |
| structured control flow eases validation and compilation (WebAssembly) | rejected: Vetra's CFG is arbitrary and the compiler has no restructuring pass; the cost is dominance computation in the verifier |
| a stack-map verifier (JVM) | rejected: SSA typing needs no stack maps |
| phi nodes (LLVM, SPIR-V) | rejected in favour of block parameters, as in VIR |
| undefined behaviour and poison (LLVM) | rejected: defined results or traps |
| module identity from external signing only (JVM, CIL) | refined: hashes inside, signature outside |
| a stable, line-oriented text form (WebAssembly text, LLVM IR text, SPIR-V disassembly) | adopted as `.vbfs` (including `0xCC_HHHHHH_PPPPPPPP` 64-bit word notation and `uvcf(...)` bulk literals) |
| fixed-width word framing (SPIR-V 32-bit words) | evolved into Unified 64-Bit (8-Byte) Word Framing (`[Classifier:8 \| Header:24 \| Payload:32]`: `0x00` 56-bit `err.vrg`, `0x01` Fast-Ctrl, `0x20–0x24` 5 consolidated system domains, `0x80–0xFF` user/dynamic/DCVBF) paired with UVCF 8-byte header factoring (`Domain 26` subtype `3`, `N=64`) for bulk arrays |
| pointer-size-dependent IR (LLVM data layout string) | rejected: abstract layout, specialization only as an explicit escape |

# 5. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`../vvm/15-jvm-comparison.md`](../vvm/15-jvm-comparison.md)
