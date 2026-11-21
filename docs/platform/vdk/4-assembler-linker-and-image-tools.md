# VDK: ASSEMBLER, DISASSEMBLER, LINKER, OBJECT TOOLS & IMAGE FORMATS

- **NOTE**: This file covers the VDK tools that work on the *artifacts* of a build rather than on source: the `.vasm` assembler and the disassembler, the image tools (`canon`, `rehash`, digests, `verify`, `fuzz`), the object and library formats of the compiler, the linker (`vlink`) and the object writers of the native back ends, the debug-information writers, the checkpoint, trace and core file formats the tools produce, and the native-tool equivalents (`as`, `ld`, `objdump`, `readelf`, `strip`) the documents map to Vetra components.
- **NOTE (ownership)**: the `.vmar` container, its sections, the instruction words and the `.vasm` syntax are owned by the VVM set ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Sections 2 to 11) and are **not restated** here; this file says which VDK tool produces, reads or edits them. The native container details are owned by the compilation engine document Section 9 and the architecture documents of `docs/vetra/` (read-only here).
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/` and tested; **DOCUMENTED** = specified in `docs/`, not built; **PLATFORM** = defined by this set; **PENDING CONVENTION (R6-VDK-nn)** = see [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9.
- **NOTE (rules)**: assembly appears only in the architecture documents of `docs/vetra/`; the `.vasm` text form is described in tables.

## Table of Contents

1. [Tool Overview](#1-tool-overview)
2. [The `.vasm` Assembler](#2-the-vasm-assembler)
3. [The Disassembler](#3-the-disassembler)
4. [Image Tools: `canon`, `rehash`, Digests, `verify`, `fuzz`](#4-image-tools-canon-rehash-digests-verify-fuzz)
5. [File Formats Catalog](#5-file-formats-catalog)
6. [Object Files and Libraries](#6-object-files-and-libraries)
7. [The Linker `vlink`](#7-the-linker-vlink)
8. [Native Containers and Their Writers](#8-native-containers-and-their-writers)
9. [Debug Information Writers](#9-debug-information-writers)
10. [Sealing, Build Identity and Attestation](#10-sealing-build-identity-and-attestation)
11. [Inspection Tools (Readelf and Objdump Class)](#11-inspection-tools-readelf-and-objdump-class)
12. [Multi-Module Packaging and the Application Image](#12-multi-module-packaging-and-the-application-image)
13. [Tool Equivalents Table](#13-tool-equivalents-table)
14. [Testing These Tools](#14-testing-these-tools)
15. [Pending Conventions](#15-pending-conventions)
16. [Cross-Links](#16-cross-links)

---

# 1. Tool Overview

| Tool | Input to output | Producer or owner | Status |
| :--- | :--- | :--- | :-: |
| assembler | `.vasm` text to `.vmar` | `vetra/platform/vvm/interpreter/tools/assemble.sh` (awk plus `sha256sum`) | IMPLEMENTED |
| image writer (library) | in-memory module to `.vmar` | `src/container.vtra` (reader, writer, seal) | IMPLEMENTED |
| disassembler | `.vmar` to a listing in the `.vasm` form | `vmtool dis`, `src/disasm.vtra` | IMPLEMENTED |
| `canon` | `.vmar` to canonical `.vmar` | `vmtool canon` | IMPLEMENTED |
| `rehash` | edited `.vmar` to checksummed `.vmar` | `vmtool rehash` | IMPLEMENTED |
| digests | file to SHA-256 or CRC-32C | `vmtool sha256`, `vmtool crc32c`; `sha256sum` gate program | IMPLEMENTED |
| `verify` | `.vmar` to `ok` or a payload line | `vmtool verify` | IMPLEMENTED |
| `fuzz` | `.vmar` to verifier fuzz counters | `vmtool fuzz` | IMPLEMENTED |
| object writer | machine IR to `.vobj` | `compiler/obj` | DOCUMENTED |
| `vlink` | `.vobj` units to an executable or library | `compiler/obj/src/linker.vtra` | DOCUMENTED |
| native container writers | ELF64, PE32+, Mach-O, HSACO, PTX or cubin, SPIR-V, TPU-Bin, NEFF, Hexagon, metallib | `compiler/obj/src/*.vtra` | DOCUMENTED |
| debug-info writer | DWARF 5, CodeView/PDB | `compiler/obj/src/dwarf.vtra` | DOCUMENTED |
| build sealer | artifact to `<artifact>.sha256` and an attestation seal | `compiler/obj/src/sha256_seal.vtra`; `vetra bootstrap --attest` | DOCUMENTED |
| VBF reader, writer, verifier, lowering driver | `.vbf` and `.vbfs` to verified VIR to objects or `.vmar` | design of [`../vbf/`](../vbf/1-overview-and-goals.md); tools `vetra vbf ...` | DESIGN |
| code sealer, key tools | build output to a sealed container; keys, certificates | design of [`../seal/`](../seal/1-overview-goals-and-threat-model.md); `vetra seal`, `keys`, `vc` (not the attestation seal above) | DESIGN |
| recovery tools | DCVBF emission, certificate-gated decompilation | design of [`../dcvbf/`](../dcvbf/1-overview-and-goals.md); `vetra dcvbf ...` | DESIGN |

The interpreter engine's native image toolbox is `vmtool`; the VVM launcher defines the platform names `vvm verify|dis|canon|rehash|sha256|crc32c|fuzz` ([`../vvm/12-launcher-command-line-and-environment.md`](../vvm/12-launcher-command-line-and-environment.md) Section 9) and states that "the text assembler `.vasm` to `.vmar` is a development tool and belongs to the VDK". Whether the VDK exposes the image tools as `vetra` subcommands is **PENDING CONVENTION (R6-VDK-07)**.

---

# 2. The `.vasm` Assembler

## 2.1 Invocation

```text
sh tools/assemble.sh in.vasm out.vmar
```

Implementation: awk (`assemble.awk`, `expand.awk`) plus `sha256sum` for the two image digests, so the digests "come from an oracle independent of the Vetra code". The tables the assembler uses (mnemonics, opcode numbers) are generated from the single instruction table `isa.tbl` by `tools/gen_isa.sh`.

## 2.2 Language summary

The syntax and directive tables are the VVM set's (`2-bytecode-and-vmar-image-format.md` Section 11). In summary, as implemented:

| Element | Rule |
| :--- | :--- |
| comments, includes | `#` to end of line; `.include "file"` is expanded first |
| mnemonics | those of `isa.tbl`; `.W` suffix selects the WIDE form |
| operands | registers `vN`; labels `Name:` or absolute word indexes; `->` before a branch target is optional |
| module header | `.module "name" [isa N] [profile P0,P1\|mask=N]`, `.flags`, `.entry`, `.arena`, `.padding illegal` |
| data | `.global`, `.const` (`i64 u64 f64 f32 str bin native raw`) |
| functions | `.fn id\|auto "name" nregs N argc N nret N [flags ...]` ... `.end`, with attribute overrides |
| tables | `.exc`, `.osrmap`/`.osr`, `.refmap`/`.ref`, `.line`, `.word`, `.section`, `.header`, `.corrupt` |
| generated unless overridden | one all-zero `REFMAP` record per safepoint, one `OSRMAP` record per `OSR_ENTRY`, `USES_WIDE` and `ADDR_TAKEN_REGS` flags from the code, `META` always |

The attribute overrides and the `.corrupt` directive exist so that a test author can build **reject cases**: images that the verifier must refuse with a given payload line. They are test facilities, not production features.

## 2.3 Two independent writers

The image writer exists twice: in Vetra (`src/container.vtra`) and in awk (`tools/assemble.awk`). The test layer `container` of `tests/platform/vvm/interpreter` requires both to produce byte-identical files. This is the platform's pattern for "one table per fact, two implementations": an independent oracle guards against a shared misconception.

## 2.4 What the assembler does not do

| Not provided | Reason |
| :--- | :--- |
| macros beyond `.include` | the text form is a tool format; macro assembly belongs to a front end |
| relocatable output and linking of several `.vasm` files | one module per image; multi-module packaging is R6-VVM-04 |
| assembly for native targets | native assembly texts are produced by `vetrac emit-asm` and are not assembled by the VDK; the native back ends emit machine code directly (no assembler stage; compare Section 13 on `as`) |

---

# 3. The Disassembler

`vmtool dis f` prints a listing of a `.vmar` image in the `.vasm` form; it is "the inverse of the `.vasm` assembler" (VVM launcher file). The debugger monitor's `disasm [N]` command lists from the next instruction.

| Property | Statement |
| :--- | :--- |
| round trip | assembling a listing of an image and listing again is stable; the two `canon` and `rehash` tools complete the loop (Section 4) |
| inputs | any verified or unverified image the reader accepts; a malformed container is reported by the reader, not listed |
| debug columns | `LINES` rows are shown when `HAS_DEBUG` is set |
| native code | there is no native disassembler in the VDK; the documents map `objdump -d` to "Stage-1 decoder in the debug engine", for verification only (Section 11) |

---

# 4. Image Tools: `canon`, `rehash`, Digests, `verify`, `fuzz`

| Tool | Behaviour | Use |
| :--- | :--- | :--- |
| `vmtool canon in out` | the reader then the writer: a canonical container comes out byte identical, a non-canonical one is normalized | compare images by bytes; prove writer determinism |
| `vmtool rehash in out` | recomputes `crc32c` per section, `code_sha256` and `content_sha256` of an edited image | test authors who patch an image by hand |
| `vmtool sha256 f`, `crc32c f` | digests for known-answer tests | oracle checks |
| `vmtool verify [--caps LIST] f` | prints `ok` (exit 0) or the payload line (exit 65); `LIST` is a comma list of `none all fs mem exit` | CI check that a build output verifies |
| `vmtool fuzz f seed count [steps]` | mutation fuzzing of the verifier; accepted mutants run for `steps` (default 2000) with files denied; prints counters | verifier hardening |
| `vmtool run --poison FN:PC` | writes `ILLEGAL` after verification | the only way to reach the illegal trap in tests |

Integrity rules of the image (VVM set Section 8): `crc32c` per section (reflected polynomial `0x82F63B78`), `code_sha256` over the `CODE` payload, `content_sha256` over header bytes `0..15`, header bytes `96..111`, then every section except `SIG` in table order. The `SIG` section and the `SIGNED` flag are rejected by the implemented build; signing is R6-VVM-06. A signing tool for the VDK (the producer of `SIG`) is therefore not specified; see Section 15.

## 4.1 Exit statuses

`vmtool` exits `0`; `65` verifier rejection; `66` unreadable file; `67` cannot load; the guest status `0..255` for `run`; `1` after a trap. The unification with the `vetra` exit table is R6-VVM-09 (VVM set).

---

# 5. File Formats Catalog

Every file format a VDK tool produces or consumes, with owner and status.

| Extension or name | Content | Producer | Consumer | Owner document | Status |
| :--- | :--- | :--- | :--- | :--- | :-: |
| `.vtra` | Vetra source | author | compiler | conventions | |
| `.vtramk`, `build.vtramk` | build file | author | `vetra make` | makefile doc | DOCUMENTED (root file exists, empty) |
| `registrar.pkg.yml` | package or workspace manifest | author, `vetra pkg` | all package and build tools | modules doc | DOCUMENTED |
| `pkg.lock` | deterministic lock file | `vetra pkg` | `vetra build` | modules doc Section 2.6 | DOCUMENTED |
| `.vpkg` | package archive (tar plus zstd, deterministic) | `vetra pkg publish` | registry | modules doc Section 7 | DOCUMENTED |
| `.vir` | textual VIR | `vetrac emit-ir` | tools | compilation engine 3.7 | DOCUMENTED |
| `.virb` | binary VIR (LEB128, content-hashed) | compiler | cache, LTO | same | DOCUMENTED |
| `.vobj` | relocatable object container | `vetrac compile --emit=obj` | linker | makefile doc 3.3.1 | DOCUMENTED |
| `.vlib` | Vetra library: metadata plus objects, for `$import` | `--emit=lib` | compiler | makefile doc 3.3.1 | DOCUMENTED; conflict with the VRE sense (R6-VDK-05) |
| `.vdep` | import-closure record | `--emit=deps` | build driver | makefile doc 2.11 | DOCUMENTED |
| `.vprof` | profile counters (PGO, coverage) and profiler reports | `--pgo-gen`, `--coverage`, `vetra profile -o` | `--pgo-use`, tools | compilation engine, debug CLI | DOCUMENTED |
| `.vdag`, `.vjrn` | build DAG snapshot, append-only rule journal | `vetra make` | `vetra make` | makefile doc 2.10 | DOCUMENTED |
| `.vdyn` | dynamic dependency file | rules | build driver | makefile doc 2.11 | DOCUMENTED (proposal) |
| `.vttd` | time-travel debugging recording | `vetra debug --record-to` | `--replay` | debug CLI doc 2.1 | DOCUMENTED |
| `.vcore` | core file written on abort | runtime (`vetra run --core-on-abort`) | `vetra debug --core` | debug CLI doc 2.5 | DOCUMENTED |
| `.vckpt` | checkpoint bundle for transport | `vetra checkpoint export` | `import` | debug CLI doc 5.5 | DOCUMENTED |
| `.vdbg` | debugger command script | author | `vetra debug --init` | debug CLI doc 2.1 | DOCUMENTED |
| `.proof` | proof certificate | `$verify` | cache | testing doc 4.3 | DOCUMENTED |
| `.vmar` | VVM image | bytecode generator, assembler | VVM | VVM set | IMPLEMENTED |
| `.vasm` | text form of an image | disassembler, author | assembler | VVM set Section 11 | IMPLEMENTED |
| `.vbf` | VBF module: canonical, target-independent bytecode (a DCVBF module is also valid as `.vbf`; conventional `.dcvbf` is pending R10-DCV-07) | `vetrac emit-vbf`, `--emit=vbf`, `vetra vbf asm\|link\|strip` | `vetra vbf lower\|verify`, the VRE rematerialization | [`../vbf/3-container-header-and-section-table.md`](../vbf/3-container-header-and-section-table.md) | DESIGN |
| `.vbfs` | text form of a VBF module | `vetra vbf dis`, author | `vetra vbf asm` | [`../vbf/17-textual-form-vbfs.md`](../vbf/17-textual-form-vbfs.md) | DESIGN |
| `.vseal` (and sealed native wrappers, sealed `.vmar`) | sealed container: signed manifest, encrypted sections, metadata block at the top | `vetra seal`, `vetra build` with a seal scope | `vetra run`, `vre run`, `vetra seal verify`, `vre rematerialize` | [`../seal/3-container-format.md`](../seal/3-container-format.md) | DESIGN |
| `.vsig` | detached signature container (sign-only) | `vetra seal --seal-mode=sign` on libraries loaded by foreign loaders | the Vetra side before `dlopen` or `LoadLibrary` | [`../seal/3-container-format.md`](../seal/3-container-format.md) Section 8 | DESIGN |
| `.vkey`, `.vc` | public key bundle (a self-issued VC) and Vetra Certificate; `.vcsr` request, `.vrl` revocation list | `vetra keys export-public`, `vetra vc issue\|csr\|vrl` | `vetra keys trust`, `vetra vc verify\|import` | [`../seal/12-vc-binary-format-and-pem-armor.md`](../seal/12-vc-binary-format-and-pem-armor.md) | DESIGN; extensions PENDING (R10-DCV-07) |
| `.sha256` | digest of an artifact | sealer | verifiers | scaffolding 4.4 | DOCUMENTED |
| `.seal` | attestation seal | `vetra bootstrap --attest` | `ERR_BOOT_016` check | bootstrap doc | DOCUMENTED |
| ELF64, PE32+, Mach-O | native executables and libraries | linker | the OS | compilation engine 9.1 | ELF64 level 0 to 1b IMPLEMENTED |
| `.dwo`, `.dwp`, PDB | split debug information | linker | debugger | debug CLI doc | DOCUMENTED |

Naming rule for tools: the extensions above are the only ones tools may create; `vetra clean` removes build outputs by directory, never by extension.

---

# 6. Object Files and Libraries

## 6.1 The relocatable object `.vobj`

`vetrac compile --emit=obj` writes the Vetra relocatable object container (`vetra_obj`, `.vobj`). The documents do not define its byte layout; they define its role (input of the linker, output unit of a codegen unit) and its determinism (sorted symbols, relocations by `(section, offset)`). The byte layout is **PENDING**: it belongs with `compiler/obj` and is not part of this set.

## 6.2 Libraries

| Library kind | Flag | Content | Link role |
| :--- | :--- | :--- | :--- |
| Vetra library | `--emit=lib` (`.vlib`) | metadata (the `$export` surface, types, signatures) plus objects | `$import` and `--extern name=path` |
| static library | `--emit=staticlib` (`.a`, `.lib`) | objects for a foreign link | `-l name:static` |
| shared library | `--emit=so\|dll\|dylib\|cdylib` | "shared object with C ABI exports only" | OS loader |
| extension wheel | `--emit=wheel` | Python-loadable extension | `pip` |

`vetrac print native-static-libs` lists the extra `-l` inputs a `staticlib` needs. The conflict between this `.vlib` (metadata plus objects) and the VRE set's `.vlib` (a set of `.vmar` modules with an export table and manifest, owned by R6-VRE-03) is **R6-VDK-05**; the two senses coexist as "compile-time library" and "run-time library" until the conventions fix one container.

## 6.3 Import closure `.vdep`

`vetrac compile <unit.vtra> --emit=deps -o build/<unit>.vdep` writes one record per resolved module plus the standard-library package hash; the build system merges it into the rule's input set (no `gcc -MMD`, no header stubs). Foreign sources contribute their own depfile through `$mk_depfile`.

---

# 7. The Linker `vlink`

## 7.1 Contract

The scaffolding states: "`vetrac` never calls an external linker: `compiler/obj/src/linker.vtra` merges per-module object data in memory and writes the final image directly, so the whole build is one deterministic function of its inputs." The compilation engine document names the same component `vlink`, "the default linker driver ... (`-C linker=vlink`; `ld.lld`, `ld`, `link.exe` selectable)" and the conventions select a linker by triple ("`ld.lld` for ELF, `link.exe`/`lld-link` for PE, `ld64.lld` for Mach-O, overridable with `-C linker=...`"). The two statements differ on whether external linkers are ever used: **PENDING CONVENTION (R6-VDK-08)**. This set follows the scaffolding for the reproducible release path (built-in linker only) and treats the others as opt-in alternatives outside the determinism guarantee.

## 7.2 Responsibilities

| # | Responsibility | Rule |
| :-: | :--- | :--- |
| 1 | symbol resolution | strong, weak and COMDAT rules; archive member pull-in in command-line order; duplicate detection across `$export` surfaces (`ERR_COMP_LINK_DUPLICATE_SYMBOL`, `E9225`); undefined symbols (`ERR_COMP_LINK_UNDEFINED_SYMBOL`, `E9224`) |
| 2 | section layout | stable key `(output section, alignment descending, input order)`; never arrival order |
| 3 | section garbage collection | `--gc-sections` equivalent: reachability from `$export` symbols, the entry, `$keep` and `@used` roots; always on in `$release`, off in `$dev` |
| 4 | identical code folding | `--icf=safe`: merge functions with identical bytes **and** identical relocation targets, keeping the lexicographically smallest mangled name; address identity of functions is unspecified |
| 5 | relocation processing | range checks; veneers and thunks (AArch64 `b`/`bl` +-128 MiB: 12-byte `adrp x16; add; br x16` veneers placed deterministically; x86-64 `rel32` +-2 GiB with a large-code-model fallback); relaxations (`GOTPCRELX` to `lea`, TLS GD to IE to LE); out of range with no veneer: `ERR_COMP_RELOC_OVERFLOW` (`E9226`) |
| 6 | PLT and GOT synthesis | lazy or `BIND_NOW` binding (`-z now` default in `$hardened`) |
| 7 | hardening notes | `RELRO`, `PIE`, non-executable stack, CET `IBT`/`SHSTK` and AArch64 BTI/PAC property notes merged with AND semantics across inputs |
| 8 | deterministic output | output order, symbol-table order and padding depend only on inputs; build id is a SHA-256 of the content (`--build-id=sha256`) |
| 9 | map file | `--print-map` |
| 10 | stripping | `vlink --strip` (documents mention it as the `strip`/`objcopy` equivalent) |

## 7.3 Input and output ordering (scaffolding Section 4.4)

| Concern | Contract |
| :--- | :--- |
| input ordering | modules by `(package, module path)`; sections by `(kind, name)`; symbols by mangled name; relocations by `(section, offset)`; no directory-iteration or hash-table order leaks into output |
| ELF section layout | `.text` (RX), `.rodata` (R), `.eh_frame` (R), `.data.rel.ro` (RELRO), `.data` (RW), `.bss`; the first `PT_LOAD` covers headers; `p_align` is `0x10000` on AArch64 and `0x1000` on x86-64; `PT_GNU_STACK` RW, `PT_GNU_RELRO`, `PT_GNU_EH_FRAME`, optional `PT_GNU_PROPERTY` |
| x86-64 relocations | `R_X86_64_PC32 (2)`, `PLT32 (4)`, `64 (1)`, `32S (11)`, `GOTPCREL(RX) (41/42)`, `TPOFF32 (23)` |
| AArch64 relocations | `CALL26 283`, `ADR_PREL_PG_HI21 275`, `ADD_ABS_LO12_NC 277`, `LDST64_ABS_LO12_NC 286`, `ABS64 257` (arm architecture document Section 5.1) |
| TLS | ELF initial-exec and local-exec for `$routine` and thread locals (`TPIDR_EL0`, `fs:`), TLS descriptors for shared objects; Mach-O `__thread_vars`; PE `.tls` |

## 7.4 Pipeline shape

Linking is an `ASYNC` pipeline of five sub-stages (11a to 11e of the compilation engine document, Section 15.9.3): ingest objects (11a, per object), resolve and lay out (11b to 11d, per sorted chunk, with 11c compute-sliced), and one O(1) atomic publish of the output (11e), the only synchronous gate of the linker. Relocation application and section writes are parallel over sorted chunks that complete through dependency counters.

## 7.5 Command line

```text
vetrac link <UNIT.vobj...> [-o out] [--emit=bin|elf64|pe32+|macho|so|dll|dylib]
            [-C linker=vlink|ld.lld|ld|link.exe] [-C link-arg=...] [-C strip=none|debuginfo|symbols]
            [--sysroot <dir>] [-L <dir>] [-l <name[:kind]>] [--lto=off|thin|full] [--remap-path-prefix FROM=TO]
```

Flags are the makefile document's (Sections 3.2 and 3.3); `ERR_CLI_SYSROOT_INVALID` (`E9247`) and `ERR_CLI_OUTPUT_PATH_INVALID` (`E9241`) are the driver diagnostics.

## 7.6 Status

DOCUMENTED, not built. The implemented compilers need no linker: the primitive and bootstrap compilers emit a complete static ELF64 in one pass ("layout is fixed by construction", bootstrap document Section 16.6); the VM images have no link step (one module, one file).

---

# 8. Native Containers and Their Writers

| Container | Target | Writer (scaffolding) | Notes |
| :--- | :--- | :--- | :--- |
| ELF64 | Linux, Android, BSD; `EM_X86_64 = 62`, `EM_AARCH64 = 183`, `EM_RISCV = 243` | `elf64.vtra` | `.text`, `.rodata`, `.data`, `.bss`, `.symtab`, `.eh_frame`, `.init_array`/`.fini_array`, TLS, `.note.gnu.property`; deterministic |
| PE32+ / COFF | Windows x86-64 (`0x8664`) and ARM64 (`0xAA64`) | `pe32_plus.vtra` | `.pdata`/`.xdata`, `.idata`, `.reloc`, resources, security cookie, CFG metadata |
| Mach-O | macOS x86-64 (`0x01000007`), arm64 (`0x0100000C`) | `mach_o.vtra` | load commands, chained fixups, `__unwind_info`, ad-hoc code signature mandatory on Apple Silicon, `LC_UUID` from the content hash; 16 KiB page alignment for Apple Silicon (`E9302`) |
| HSACO | AMD GPU (`EM_AMDGPU = 224`) | `hsaco.vtra` | kernel descriptors, `NT_AMDGPU_METADATA` |
| PTX, cubin, fatbin | NVIDIA GPU | `ptx_cubin.vtra` | PTX text emitted by the back end; cubin optional |
| SPIR-V | Intel GPU, Vulkan, Adreno | `spirv_words.vtra` | magic `0x07230203`, id bound, capabilities |
| TPU-Bin | Google TPU | `tpu_bin.vtra` | LLO program container |
| NEFF | AWS Trainium and Inferentia | `neff.vtra` | PENDING: format owner document missing |
| Hexagon `.so` | Qualcomm Hexagon HVX and HMX | `hexagon_so.vtra` | |
| metallib, ANE package | Apple GPU and ANE | `metallib.vtra` | |
| wasm | `wasm32-wasip2` | not in the scaffolding | named by the compilation engine as an "other container" |
| flat image | `$baremetal` | with a linker script | stub in the `baremetal` template |

Every writer must satisfy the reproducibility contract: no timestamps in any format; ELF `NT_GNU_BUILD_ID` = SHA-256 (truncated to 20 bytes) of the output excluding the note; Mach-O `LC_UUID` = first 16 bytes of SHA-256 of `__TEXT`; PE `TimeDateStamp` derived from the hash with the reproducible-debug-directory entry.

Seed level (implemented): the primitive and bootstrap compilers write exactly one container, a static Linux ELF64 with a 176-byte header (program headers included), a 93-byte runtime prelude, and a second `PT_LOAD` for `.bss` that is always present; Windows PE32+ and macOS Mach-O seed output are "planned for later, not implemented" (primitive README). The layout is specified in `docs/.vetra/platform/vdk/compiler/spec/primitive_code_layout.md`.

---

# 9. Debug Information Writers

| Format | Targets | Content | Rule |
| :--- | :--- | :--- | :--- |
| DWARF 5 | ELF, Mach-O (`__DWARF` segment) | `.debug_info`, `.debug_abbrev`, `.debug_line`, `.debug_str`, `.debug_line_str`, `.debug_rnglists`, `.debug_loclists`, `.debug_aranges`, `.debug_names`, `.debug_frame`; `.eh_frame` CFI | DIE order equals source order; no absolute host paths (`--remap-path-prefix`) |
| CodeView and PDB | PE | | |
| split debug info | all | `.dwo`, `.dwp`, `.pdb` next to the binary when `$strip: debuginfo` is combined with `$debuginfo: 2` | matched by build id; `vetra debug --symbols <dir>` |
| VM line tables | `.vmar` | `LINES` with header flag `HAS_DEBUG`; `DBGSCOPE`, `SRC` opaque today | `--no-debug` leaves them out |

Debug levels: `-C debuginfo=0|line-tables-only|2`. Location lists track values across register moves and spills; `dbg.value` intrinsics survive optimization best-effort.

---

# 10. Sealing, Build Identity and Attestation

| Item | Rule |
| :--- | :--- |
| per-artifact digest | `sha256_seal.vtra` writes `<artifact>.sha256` |
| seal | an attestation seal covering the artifact bytes and the sorted list of input hashes, checked by `ERR_BOOT_016` (missing or corrupted Stage-2 or Stage-3 seal) |
| bootstrap check | `vetra bootstrap --verify-sha256` compares `sha256(stage2_vetrac)` with `sha256(stage3_vetrac)`; mismatch is `ERR_BOOT_012` (`E9242` `ERR_CLI_BOOTSTRAP_STAGE_MISMATCH`), exit `7`; `--cross-arch` adds the x86-64 versus AArch64 parity (`ERR_BOOT_014`) |
| implemented analogue | the gate programs `sha256sum`, `compare_files` and `verify_reproducibility` (built by the primitive compiler only) compare the three generations of the bootstrap compiler byte for byte; exit `7` on a mismatch |
| image sealing | `vmtool rehash` recomputes `crc32c`, `code_sha256`, `content_sha256` (not a signature) |
| image signing | designed by the seal set (the `.vmar` `SIG` section, [`../seal/3-container-format.md`](../seal/3-container-format.md) Section 8.1; resolves the design of R6-VVM-06) and executed by `vetra seal` and `vetra keys` (file 2 Section 3.5); not yet accepted by the implemented VVM, which rejects `SIGNED`; the VDK side for toolchain releases is R6-VDK-14 |
| code sealing (not the attestation seal) | `vetra seal` after linking: sign or seal a build output for another installation, OS or CPU; the portable payload is a VBF (or DCVBF) module; default off; the name `seal` of the image-checksum subcommand was renamed `rehash` for this reason |

---

# 11. Inspection Tools (Readelf and Objdump Class)

The bootstrap document Section 16.6 maps GNU tools as follows; all of them are **verification observers** in the lineage, "their output never feeds back".

| GNU tool | Vetra component | Status |
| :--- | :--- | :--- |
| `objdump -d`, `ndisasm` | the decoder of the debug engine (`disassemble` in `vetra debug`, DAP `disassemble`) | DOCUMENTED |
| `readelf -h -l -S -r -d` | "`vetra inspect`-class tooling in devtools" (`std-devtools-sysdev-library.md`) | DOCUMENTED as a class; no `vetra inspect` command in the CLI documents (gap) |
| `strip`, `objcopy` | `vlink --strip`, `-C strip=` | DOCUMENTED |
| `nm`, `size` | not mentioned | gap |
| `sha256sum` | `$std::hash::sha256` and the gate program | IMPLEMENTED (gate) |
| `vmtool dis`, `canon`, `rehash` | VM image equivalents | IMPLEMENTED |

The repository's own test suites use `objdump`, `readelf`, `strace`, `setarch`, GNU `as`/`ld`, and `sha256sum` only as *observers and oracles* (for example the byte-template tables are checked by assembling each row with GNU `as` and decoding it with `objdump`); no lineage byte comes from them.

---

# 12. Multi-Module Packaging and the Application Image

| Need | Java analogue | Status |
| :--- | :--- | :-: |
| group several `.vmar` with a manifest | `jar` | **PENDING** (R6-VVM-04, R6-VDK-16): no tool |
| a tool that builds a trimmed runtime plus application | `jlink`, `jpackage` | **PENDING** (R6-VRE `vre-trim` proposal, R6-VDK-16): the CLI documents list "JVM `jlink/jpackage`" as not provided |
| a package archive of sources | Maven artifact, `sdist` | DOCUMENTED: `.vpkg` by `vetra pkg publish` (deterministic tar plus zstd, sorted entries, mtime `0`, uid and gid `0`, fixed zstd level) |
| native deployment | native image | DOCUMENTED: `--emit=bin`, no runtime needed |

The package manager defines source-level packages; mapping a package to one or more `.vmar` files is "a VRE and VDK concern" (VVM set Section 12).

---

# 13. Tool Equivalents Table

| JDK or system tool | VDK tool | Notes |
| :--- | :--- | :--- |
| `javac` output `.class` | `.vmar` from the bytecode generator | one module per image |
| `javap -c` | `vmtool dis` | for bytecode; `vetrac emit-asm` for native text |
| `jar` | none yet | R6-VDK-16 |
| `jlink`, `jpackage` | none yet | R6-VDK-16 |
| `jarsigner` | `vetra seal`, `vetra seal verify` | design (R7-SEAL-02); signing for sharing, with encryption that `jarsigner` lacks; toolchain-release signing stays R6-VDK-14 |
| `keytool` | `vetra keys`, `vetra vc` | design (R7-SEAL-02, R10-DCV-13) |
| `jlink --strip-debug` | `vetra vbf strip` | design (R8-VBF-26) |
| `javap` for portable bytecode | `vetra vbf dis` (`.vbfs`), `vetra vbf inspect` | design |
| `as` | not used: back ends emit machine code; `.vasm` assembler is for VM images | |
| `ld` | `vlink` | |
| `ar` | `--emit=staticlib` | |
| `strip`, `objcopy` | `vlink --strip`, `-C strip=` | |
| `readelf`, `objdump` | verification observers, devtools inspection | |
| `jcmd`, `jinfo` | `vetra env`, `vetrac print` | facts |
| `javap -verbose` | `vmtool dis` plus `vetra debug` `info` commands | |

---

# 14. Testing These Tools

| Tool | Test layer | Location |
| :--- | :--- | :--- |
| assembler and writer | `container` (both writers byte equal), `tables` (generated tables equal their sources) | `vetra/tests/platform/vvm/interpreter` |
| disassembler | `tests/platform/vdk/seed/disasm` for native code listings; interpreter listing tests | |
| `canon`, `rehash` | `container` (canonical file is a fixed point; sealed edited file verifies) | |
| `verify` and `fuzz` | `verifier` (149 reject cases by the VVM set), `fuzz` | |
| digests | known-answer tests with `sha256sum` and a CRC-32C oracle | |
| linker, writers | none yet | `tests/backends` planned per target |
| sealing (attestation) | `tests/platform/vdk/compiler/gate`, `chain` | |
| VBF reader, writer, verifier; seal container parser; VC parser | fuzz and reject corpora, known-answer vectors, positive and negative tests | design: [`../vbf/20-conformance-and-test-plan.md`](../vbf/20-conformance-and-test-plan.md), [`../seal/10-conformance-failure-modes-and-pending.md`](../seal/10-conformance-failure-modes-and-pending.md) Section 4, [`../seal/21-vc-conformance-and-pending.md`](../seal/21-vc-conformance-and-pending.md), [`../dcvbf/15-conformance-tests.md`](../dcvbf/15-conformance-tests.md); fuzz targets are listed in file 8 Section 8.1 |

The interpreter suite protocol (`tests/platform/vvm/interpreter/FORMAT.md`, `run.sh [layer...]`) is described in the VVM set's conformance file ([`../vvm/13-conformance-and-testing.md`](../vvm/13-conformance-and-testing.md) Section 4).

---

# 15. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-05 | `.vlib` container sense |
| R6-VDK-07 | exposing the image tools and the assembler as `vetra` subcommands |
| R6-VDK-08 | linker selection and `vlink` versus external linkers |
| R6-VDK-14 | signing tool for images and toolchain releases (the sealing, key and certificate tools themselves are owned by `R7-SEAL-02`, `R8-VBF-26`, `R10-DCV-13`; no new `R6-VDK` id) |
| R6-VDK-16 | `jar`/`jlink`-class packaging tool |

Inherited: R6-VVM-04, R6-VVM-06, R6-VRE-03.

---

# 16. Cross-Links

[`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) · [`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) · [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../vvm/12-launcher-command-line-and-environment.md`](../vvm/12-launcher-command-line-and-environment.md) · [`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) · [`../../vetra/vetra-asm-self-hosting-bootstrap.md`](../../vetra/vetra-asm-self-hosting-bootstrap.md) · [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md)
