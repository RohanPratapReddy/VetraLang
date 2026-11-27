# DCVBF: COMPARISON WITH SOURCE MAPS, PROGUARD MAPPINGS, .NET PDBS AND WASM NAME SECTIONS

- **NOTE**: Existing ecosystems already ship "what the compiler discarded" next to the shipped artifact. This file compares them with DCVBF on the properties that matter here: what is restored, how it is attached, who can use it, and whether the correspondence to the code is verifiable. Statements about other formats are from the public specifications as known to the author (JavaScript source map revision 3, R8/ProGuard `mapping.txt`, ECMA-335 plus the Portable PDB format, the WebAssembly `name` custom section); they were not re-fetched for this document and should be re-checked before quoting.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [The Table](#1-the-table)
2. [Reading the Table](#2-reading-the-table)
3. [What DCVBF Borrows and What It Does Not](#3-what-dcvbf-borrows-and-what-it-does-not)
4. [Cross-Links](#4-cross-links)

---

# 1. The Table

| Aspect | JavaScript source map (v3) | ProGuard / R8 `mapping.txt` | .NET Portable PDB | WASM `name` section (and DWARF) | **DCVBF** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| purpose | map generated code positions to original files, lines, names | map obfuscated class, method, field names (and line ranges) back to original | debug info for managed code: documents, sequence points, local scopes and variables, imports, custom data | names of module, functions, locals (and later items) for tooling; DWARF in custom sections for source-level debugging | exact source reconstruction plus verification against the code |
| restores names | yes (`names` array) | yes (obfuscated to original) | yes (locals, scopes) | yes (function and local names) | yes, **all** of them: plain VBF 2.0 holds no name, so `RNAM` (keyed by uid) and the text stream `RTX1` are the only source of names |
| restores positions | yes (VLQ `mappings`) | line number ranges only | yes (sequence points) | line tables in DWARF only | yes (`RMAP`, byte spans plus node ids) |
| restores source text | optional `sourcesContent` | no | optional embedded source (compressed) or Source Link URL | no (DWARF may reference files) | **yes**, as a tree plus trivia, literals, layout (`RAST`, `RTRV`, `RLIT`, `RSRC`) |
| restores comments and formatting | only if the embedded text has them | no | only with embedded text | no | yes, by level (canonical, byte-identical) |
| restores un-expanded macros, sugar, dead code | no | no | no | no | yes (`RAST`, `RRES`) |
| attachment | separate `.map` file or inline comment URL | separate text file kept by the developer | separate `.pdb` file or embedded in the assembly | custom section inside the module (strippable) | extra sections **inside** the same module (non-core, hashed) |
| strippable without changing the code identity | yes (the map is separate) | yes | yes | yes | yes, with a defined operation that changes the core hash by design (`DCV` bit) |
| confidentiality | none (file access suffices) | none by format; protected by not shipping the file | none by format | none | **AEAD under a key wrapped to certificate holders** |
| authorization | none | none (process: upload to a crash service) | none (symbol servers may require login) | none | **VC with scope, constraints, revocation, audit** |
| integrity binding to the code | none (the map may belong to another build) | build id conventions in tooling | PDB id and checksum matched by the debugger | none by format | **cryptographic**: AAD with `core_hash`, `plain_core_hash`, plaintext hashes, extra hash signed by the seal |
| verifiable correspondence | no | no | partly (document checksums) | no | **yes**: recompile and compare `plain_core_hash`; hashes of canonical and original text |
| exactness guarantee | none | none | none | none | **three stated levels**, each checked |
| size of the side data | the map is about the size of the generated code positions (not measured here) | a text file proportional to the number of renamed items (not measured here) | proportional to documents, points and locals (not measured here) | names are small, DWARF is often larger than the code (not measured here) | **MEASURED** for `convert.vtra`: 4299 bytes stored with inner VLZ for a 9468-byte source (about 45 percent; 12,566 bytes raw), before the 16-byte AEAD tag of each section; the tree (`RAST`) is 1600 of them |
| text compression | none by format | none | optional embedded-source compression | none | one codec, VLZ, with a frozen public dictionary; the recovery text of `convert.vtra` is 3397 bytes raw and 1473 bytes stored |
| unified framing & bulk storage | none | none | custom stream | LEB128 sections | aligned with Unified 64-Bit (8-Byte) Word Framing (`0x81`–`0x84`) and UVCF bulk storage (`domain 26 subtype 3`, `N = 64`, `compressed=1`/`encrypted=1`/`sealed=1` wrappers for `CNST`/`DATA`, `INOD`/`ELNK`, `RTX1`/`RTX2`) |
| mixes with obfuscation | yes (used with minifiers) | is the mapping of an obfuscator | n/a | n/a | n/a (names already erased by VBF; this is recovery, not obfuscation) |

# 2. Reading the Table

| Observation | Consequence for DCVBF |
| :--- | :--- |
| all four existing formats are **side data** about positions and names; none reconstructs source structure | DCVBF stores the source tree instead of trying to derive structure from the code |
| none is encrypted or authorized by format; secrecy is a distribution decision | DCVBF puts the gate in the data (key wrap) and not in a server or a file-sharing habit |
| correspondence between code and side data is by convention (ids, checksums) | DCVBF makes correspondence checkable by compiling the recovered source |
| the artifact normally ships **without** side data | the DCVBF writer and `strip-recovery` make "with" and "without" one format with a defined conversion |

# 3. What DCVBF Borrows and What It Does Not

| Borrowed | From |
| :--- | :--- |
| delta-coded positions (`start_delta`, `file_delta`) | source map `mappings`, VBF `DBGL` |
| a name table owned by an id, names stored once | WASM `name`, PDB tables (VBF's own `DBGN` section is retired in version 2: names exist only here, keyed by uid, in uid order, plain and compressed by LZ matching rather than front coding) |
| optional embedded source with a content hash | `sourcesContent`, Portable PDB embedded source, VBF `SRCH` |
| split between "needed for execution" and "needed for tooling" | all four, VBF core versus non-core |

| Not borrowed | Why |
| :--- | :--- |
| text mapping files | not canonical, not hashable as a unit by VBF rules |
| URL-based source retrieval (Source Link) | contacts the network and leaks which file is wanted; recovery must be offline-capable |
| inline unauthenticated side data | no integrity binding |
| position-only maps as the source of truth | cannot give exact source |

# 4. Cross-Links

[`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md) · [`../vbf/8-debug-and-optional-sections.md`](../vbf/8-debug-and-optional-sections.md) · [`../vbf/22-comparison-with-other-formats.md`](../vbf/22-comparison-with-other-formats.md) · [`../seal/11-vc-overview-and-relation-to-x509.md`](../seal/11-vc-overview-and-relation-to-x509.md)
