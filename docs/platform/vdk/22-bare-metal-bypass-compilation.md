# VDK: COMPILING BARE METAL BYPASS REGIONS

- **NOTE**: Status **DESIGN** (add-only; nothing is implemented). Language rules: [`../../conventions/bare-metal-bypass.md`](../../conventions/bare-metal-bypass.md). Lowering to bytecode: [`../vbf/35-bare-metal-bypass-lowering.md`](../vbf/35-bare-metal-bypass-lowering.md).
- **NOTE (implementation, add-only, 2026-12-03)**: partly implemented in `vetra/vdk/tools/vetrac/compl/common/_bypass.vtra`: recognition with fail-closed near misses (BM-001 to BM-003, BM-070), tags in strings and block comments inert (BM-004 without the lint), pairing and selectors with their words and masks (BM-010 to BM-012, BM-020, BM-021), the gates refuse, report, check and permit with level, manifest and hashes (BM-050 for hosted x86-64, BM-060, BM-061), a report line per region and an audit record for permit builds. Code generation: permit only for `$checks:$bounds` (inline array and slice checks) and `$checks:$overflow` in block regions inside function bodies; every other selector, the line form, bare functions, the shadow gate and every container output are refused. Section BARE and DCVBF recovery of bare modules are not implemented (no such container is produced; a reader refuses feature bit 20). Sync tags are refused (`E1-2449`). The 188 words are registry rows now.
- **NOTE (present behaviour, hazard)**: the lexer of `vetra/vdk/tools/vetrac/compl` skips every `#` comment. A tagged file compiles today with all guards and no message. Step 1 of Section 9 closes this.

## Table of Contents

1. [Pipeline](#1-pipeline)
2. [Front End](#2-front-end)
3. [Intermediate Representation](#3-intermediate-representation)
4. [Back Ends](#4-back-ends)
5. [Optimization](#5-optimization)
6. [Build Flags and the Manifest](#6-build-flags-and-the-manifest)
7. [Formatter and Tooling](#7-formatter-and-tooling)
8. [Diagnostics and Reports](#8-diagnostics-and-reports)
9. [Implementation Order](#9-implementation-order)

---

# 1. Pipeline

```text
 source ──> lexer (classify comments) ──> parser (region statements) ──> checker (selectors, boundary, level)
        ──> gate (flags, manifest, origin) ──> VIR (region marks) ──> verifier ──> optimizer ──> back end
                                                                   └──> VBF writer (section BARE) ──> DCVBF
```

The gate is evaluated **before** any code of a region is generated. A refused build produces no artifact.

# 2. Front End

| Step | Rule |
| :--- | :--- |
| lexer | keeps comments as trivia as today, and for each `#` comment that starts a line runs the classifier (conventions 2.2). A match yields a token `BARE_OPEN`, `BARE_CLOSE` or `BARE_LINE` with form, selector masks, the byte span of the whole line; a near miss yields `E1-2400` or `E1-2401` |
| cost | one test of the first non-blank byte after `#`; ordinary comments stay on the fast path |
| ASI | the tag token is not a statement terminator or continuation: a statement must already be complete at the tag, else `E1-2402` |
| parser | a tag is accepted only where a statement or a declaration may start; block form builds a region node holding the enclosed items of the **same** list; no new scope is opened (a variable declared inside is visible after, as without the tags) |
| line form | recorded on the module; every later declaration is inside |
| pairing | a stack per brace block; at `}` or end of file a non-empty block stack is `E1-2403`, a close that does not match the top is `E1-2405` |
| selectors | resolved to `kernel_mask` and `axis_mask` (VBF doc Section 3), implications of conventions 4.2 and 5 applied once, here |
| `$privilege` | unchanged; the checker does not relax the lattice inside regions |
| origin | the driver marks each file `root`, `dependency`, `translated`, `generated` or `evaluated`; the gate uses it |
| incremental and parallel builds | region tables are part of the module's cache key; the line form means a one line edit can change every later function: the cache key includes the whole file hash and the gate |

# 3. Intermediate Representation

| Element | Design |
| :--- | :--- |
| region id | every VIR instruction carries a `bare` id (`0` guarded); the module holds a region table (masks, form, target, level, source span) |
| check insertion | the checks are **not generated** for instructions of a region that selects them; they are never generated and then deleted |
| memory | raw accesses are `load` and `store` with the volatile flag under `$order:$program`; no `noalias`, `dereferenceable`, range or non-null facts attach to any value derived from them |
| boundary | `bare.enter` and `bare.leave` pseudo instructions act as compiler barriers (and become fences under `$fenced`); guarded translate, pin and unpin code is generated outside them on every exit edge |
| verifier | enter and leave balance on all paths; no edge jumps into the middle of a region; every raw operation lies in a region that grants it or in `$unsafe` |
| trust of results | a value defined inside a region and used outside is marked unvalidated; range analysis starts from the full type range |

# 4. Back Ends

| Target | Code generation inside a region | Refused |
| :--- | :--- | :--- |
| x86-64 | plain `mov` accesses; no guard sequences; red zone off for `$ring0` and above; `$asm` through the existing block form; privileged mnemonics accepted only at level H2 or higher (`E1-2420`), port mnemonics at H1 or higher | `$addr:$mmu_off` with level H4 (`E1-2414`) |
| AArch64 | `ldr`/`str`, device accesses with the required barriers written by the programmer; at H4 only aligned accesses and no unaligned vector loads | |
| RISC-V 64 | `ld`/`sd`; `fence` explicit; CSR access at H2 or higher | |
| Wasm64 | only check removal; host bounds stay | physical, MMIO, port, DMA, privilege selectors |
| PTX | `ld`/`st` with the state space of the pointer; no bounds or null guards; no `__pipeline__` completion hooks | privilege, interrupt, port, physical |
| ROCm | global, flat, scratch, LDS, GDS instructions; same rules | as PTX |
| Xe, SPIR-V | physical storage buffer or USM pointers where the environment allows | as PTX, and logical addressing environments refuse `$addr:$raw` |
| Metal | address space qualified pointers; check removal only | `$asm` and all of the above |
| TPU, closed neural engines | none | every region (`E1-2414`) |
| native image `$baremetal` | sections, entry, vectors and linker script as for the profile; no operating system layer of `$std` | |
| native to VBF to native | lowering `--from-vbf` requires the same gate flags again; the section alone never authorizes | |

Hosted native executables that contain regions carry a build note section `.vetra.bare` with the module `core_hash` and masks, and the image string `VETRA-BYPASS` for inspection tools.

# 5. Optimization

| Pass | Rule |
| :--- | :--- |
| motion (LICM, scheduling, CSE, GVN) | nothing crosses `bare.enter`/`bare.leave`; inside, `$program` order forbids merging or moving memory accesses; pure register arithmetic may be optimized |
| inlining | allowed; the callee's region marks and barriers come along |
| vectorization, fusion, parallelization | off for `$comp`; otherwise only on register values, not on volatile accesses |
| dead code elimination | never removes a raw access under `$program`; never removes code because an access "must" fault |
| check elimination in guarded code | may not use facts learned inside a region |
| PGO, tier-up, deoptimization | no deoptimization point inside a region; the VM tiers do not execute regions |
| determinism | unchanged: the same input and flags give the same bytes |

# 6. Build Flags and the Manifest

| Flag | Values | Default |
| :--- | :--- | :--- |
| `--bypass=` | `refuse`, `report`, `check`, `shadow`, `permit` | `refuse` |
| `--bypass-level=` | `hosted`, `driver`, `ring0`, `image`, `firmware`, `device` (the ceiling; `device` applies to device units only) | none |
| `--bypass-manifest=` | path of a `bypass.vcf` file inside the root package | none |
| `--bypass-report=` | output path of the audit record | next to the artifact |

`.vtramk` rules of the **root** package may pass these flags; they are visible in the build plan. A dependency's rules cannot.

Manifest `bypass.vcf` (VCF table, one row per file):

| Column | Meaning |
| :--- | :--- |
| `path` | package relative path; a dependency file is written `package@version:path` |
| `sha256` | hash of the file bytes |
| `origin` | `root`, `dependency`, `translated`, `generated` |
| `forms` | `block`, `line` or both |
| `kernel_mask`, `axis_mask` | ceiling of the selectors (hex) |
| `level` | highest hosting level |
| `targets` | list of target selectors |
| `reason` | free text, required |
| `expires` | date or empty |

A region passes when its file hash matches, its masks are subsets, its form, level and target are allowed and the row is not expired; else `E1-2410` or `E1-2411`. `report` mode prints ready rows to copy, so adding a permission is always an explicit edit of this file.

# 7. Formatter and Tooling

| Tool | Obligation |
| :--- | :--- |
| `vetra fmt` | treats a tag line as a **statement of its own** (add-only to [`21-vetra-fmt-formatter-specification.md`](21-vetra-fmt-formatter-specification.md) Section 9): never joined, split, reflowed or moved relative to the statements; indented at the depth of its position; text from `#` kept byte for byte (trailing blanks removed as F-2); a blank line is never removed **between** a closing tag and the following statement in a way that re-attaches it; import sorting never moves an import across a tag; a file with an unpaired or malformed tag is refused with no output |
| `vetra fmt` check | the token stream with tags as tokens is equal before and after |
| linter | lints of conventions Section 12; no automatic fix may add, remove or move a tag |
| refactoring and IDE | moving code across a tag boundary asks for confirmation; regions are highlighted; the line form shades the rest of the file |
| doc generator | marks bare functions in the generated pages |
| debugger | shows "bare" frames; watchpoints and time travel are unavailable under `$dbg` |
| converters and translators | rewrite foreign candidate comments to `# foreign-comment: ` plus the original text; emitting Vetra tags requires an explicit option and the output is origin `translated` |
| merge tools | a conflict region containing a tag is never auto resolved |
| package publish | the registrar lists packages that contain tags; publishing shows the report |

# 8. Diagnostics and Reports

Messages name the form, the file, the line and the first covered and last covered line. Example:

```text
error E1-2409 ERR_BARE_REFUSED: src/fast_sum.vtra:4: bypass region (block, lines 4..9, $kernels:$all) while --bypass=refuse
note: enable with --bypass=permit --bypass-level=hosted --bypass-manifest=bypass.vcf
```

Report line (stable, one per region):

```text
bare src/fast_sum.vtra:4..9 form=block kernels=0x3fffffff axes=0x003ffc7fff7ff7ff target=x86_64 level=hosted gate=permit
```

# 9. Implementation Order

| Step | Content |
| :-: | :--- |
| 1 | classifier in the lexer; every candidate is rejected (`BM-070`) |
| 2 | grammar, pairing, selectors, report and check gates, manifest |
| 3 | check removal selectors (`$checks`) on hosted x86-64 with differential tests |
| 4 | raw addressing, kernel selectors, boundary pinning |
| 5 | VBF section, verifier check 20, loader refusal; DCVBF recovery |
| 6 | images, other CPU targets, devices, each only after real tests |
