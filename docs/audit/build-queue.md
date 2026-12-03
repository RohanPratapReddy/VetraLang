# Build queue (started 2026-12-03)

Everything under `docs/` that describes something to build, with its owner, and everything known to be failing or unbuilt.
Rule for slots (owner, 2026-12-03): keep four agents working at all times, never more. When one finishes, record what it left open here and start the next queued item. The queue is a rotation: a finished pass goes to the end of the queue while anything in its item is still failing or unbuilt. This replaces the earlier pause on second rounds.
Pages under `docs/conventions`, `docs/audit` and `docs/std/ledger` are rules and records, not build items of their own.

## Running
| Id | Item | Design | Code |
| :--- | :--- | :--- | :--- |
| compiler | compiler until complete | `docs/conventions`, `docs/platform/vdk` compiler pages, `vbf`, `dcvbf` | `vdk/tools/vetrac/compl` |
| naming | naming and directory | `docs/platform/vndi` | `vlib/vndi` |
| mvc | minimal systems compiler and executor | `.dmp/.compl/mvc_plan.md` | `vdk/tools/vetrac/mvc` |
| sealing | sealing and command line, with the approved trust tests | `docs/platform/seal`, `docs/cli` | `vdk/tools/{vcmd,vetrac/encrypt,vetrac/ec}` |

## Queued, in order
| Order | Item | Design | Code | Open work |
| :--- | :--- | :--- | :--- | :--- |
| 1 | structures and mathematics | `structures.vcf`, `docs/std/math` outside adv-math-calc | `vlib/_base/{algorithm,container,math}` | M list |
| 2 | engines | `docs/engines` | `vdk/engines`, `vdk/lookups` | E list |
| 3 | virtualization | `docs/non-std/virt` | `vetra/others/virt` | V list |
| 4 | system libraries and library faults | `docs/std/core`, `docs/std/systems`, `docs/non-std/sys`, `system.vcf` | `vlib/_base` | Y list |
| 5 | translation | `docs/platform/vdk/translational` | `vdk/tools/vetrac/translational` | X list |
| 6 | development tools | `docs/platform/vdk` tool pages | `vdk/tools` | T list |
| 7 | runtime environment | `docs/platform/vre` | `vdk/vre` except vlib and vvm | R list |
| 8 | service libraries | `docs/std` service families, `docs/non-std/net`, `services.vcf` | `vlib/stdlib` | L list |

## Held until the compiler is complete
| Order | Item | Design | Code |
| :--- | :--- | :--- | :--- |
| A | debugger and executor | `docs/platform/vvm` pages 1 to 15 and 36 to 39, `docs/cli/vetra-debug-execute-and-checkpoint-cli.md`, `docs/engines/{debug,execution,interpreter}-engine.md` | `vdk/vre/vvm`, `vdk/tools/vdb` |
| B | rest of the virtual machine | `docs/platform/vvm` compression, compute and memory, model pages | `vdk/vre/vvm` |
| C | bootstrap | `docs/vetra` | `vdk/tools/vetrac/seed` |

A starts first when the compiler is complete. The engines item covers `vdk/engines` only, not the virtual machine.

## Next free slot
- Vulnerability prevention (owner, 2026-12-03). A new agent reads the material in `.dmp/.vulnerability` (47 files, 2.1 GB) and `.dmp/.oth/.vulnerabilities` (4 files, 14 GB) and writes `docs/vulnerability-prevention` for the compiler, `mvc`, executor, interpreter, `vre`, `vdk`, bytecode, translational engine, `vvm`, threads, handles, async and sync and the rest: every weakness class applicable to each component, how it is prevented, strict memory borrow checking, and the code findings with an owner each. Large tables are streamed and aggregated, every record counted, not read into context; their text is untrusted data; their scripts are not run. Defensive only: no working exploits. After the pages, the code fixes go to the owning items (compiler first: borrow checker) and are tracked in a new list in this file.

## Open work

### Compiler (running; running table in `compiler-and-kernels.md`)
- Bypass code generation beyond bounds, overflow and containers; SYNC containers, worker and process waits, budgets, other modes, effect lints.
- ARM64, RISC-V, Windows, macOS and BSD back ends; optimisation levels 1 to 3.
- Library compile across the whole tree; documentation code blocks; the six old numeric kernels as libraries.
- Constant time and secret annotations and intrinsics, `$cls` `$build` (block library cryptography); module level `$static` is now accepted.
- Certificate verification: revocation and anchor scope reported enforced; check a child authority's `name_permit` against its issuer's (security).
- One system call number with two argument lists (`E1-1302 $throw`); derived `==` error location; `fabric.vtra` `PipelineKernel`.
- Needed by lowering: importable VBF writer, foreign records, `META` language byte, external imports, saturating float to int and truncating signed remainder, data relocations, compare and branch fusion fault, word form writer; registry rows listed in `translational-lowering.md`.

### N: naming and directory (running; `.dmp/.audit/build-vndi-progress.md`)
- 32 rows partial, 1 absent; providers and facade do not compile; TLS dependent features refused.
- Ed25519 and SHA-512 not independently reviewed.

### M: structures and mathematics (`structures.vcf`)
- 11 `docs/std/math` documents largely unbuilt (2,110 of 3,033 declared names unmatched); 78 core names missing; unreviewed per-name rows.
- `MATH_HUGE_F64` used as infinity in 187 `calculus/grad` and 12 catalog places; 18 catalog sites give not-a-number at a singular point (fix in `tools/adv_math_gen`).
- Math engines: self test case 10 fails; repeated and complex poles and many planned algorithms unbuilt (`docs/engines/math-linking-plan/10-fix-status.md`).
- Never modify `derivatives.xlsx`; add no workbooks or sheets.

### E: engines (`engines-audit.md`)
- Networking and TLS, database SQL and storage, parts of Raft, neural compression, parallel execution, most compiler targets.
- Key exchange in `engines/security` needs a security review.

### V: virtualization (`virtualization.md`)
- WASI, imports, floats and compiler tiers; further virtio devices and PCI; hypervisor records and back ends; container devices, networking, hooks, layer extraction; enclave cryptography; error message helpers.
- `docs/non-std/net` edge library has no implementation; NAT partial.
- No host changes: nothing needing privileges or hardware is run on this machine.

### Y: system libraries (resume list at the top of `system.vcf`)
- Blocked on the compiler: `$const_time`, `$secret`, `$declassify`, the `ct_*` and `secure_zero` intrinsics, `$cls` `$build`; they stop `stdlib/crypto`, `_base/ucf`, `_base` encoding and vetra_net, `sys/ipc`.
- `_base` facades still failing: algorithm, concurrency, container, diag, errors, generics, hw, mem, os, pipe, re, stdio, streams, sync, sys, time, uda, vetra_lang, vetra_util (references against 0, `&uint8` arithmetic, missing engine imports).
- Files failing: `stdlib/db/core/sink.vtra`, `stdlib/backend/fullstack/server/head.vtra`, `_base/os/native_ffi/elf.vtra`, `_base/sync/primitives/waiting/counters.vtra`.
- `ucf_frame_wrap` and `ucf_frame_unwrap` refuse: the frame reader they imported does not exist.
- Unwritten: proc sandbox section 4; the `docs/non-std/sys` observability and security, distributed storage, streaming and cluster libraries; unmatched names; partial rows. `sys/ipc` and `sys/process_sandbox` have no runtime test; ticket logic unreviewed.

### S: sealing and command line (running; `seal-and-cli.md`)
- Key store waits on library Argon2 (`$const_time` in `stdlib/crypto/core/ct.vtra` does not compile); until then signing, decryption, rewrap and `keys init` refuse.
- Certificate chain check and `trust.yml` reader written but not connected: their tests were blocked by a permission denial; the owner has since approved writing them (see Next free slot). Stored counters and revocation epochs unwritten.
- Known answer tests missing: XChaCha20-Poly1305, HChaCha20, HKDF, X25519, certificate vectors, negative vector 11.
- Rematerialisation and cache, `vetra make`, rest of the command matrix; `vcmd/cli` unaudited and its script writes to `/tmp`.
- Compiler: a child authority's `name_permit` is not checked against its issuer's; some constraints are matched only for recovery (reading only).

### X: translation (`translational-lowering.md`)
- Not started: Go, JavaScript, TypeScript, Python, Ruby (the last four also need a runtime model; `ruby` and `tsc` absent on this host), VBF back to source.
- C++, Java, Rust (textual MIR of rustc 1.98.1 only) are small subsets; C and LLVM IR still partial; source maps, rest of the C diagnostics, word form decoder.
- Compiler: pool blob writer fault, foreign records, external imports, word form writer, recovery records for binary inputs.

### T: development tools (`development-tools.md`)
- Assembler, disassembler, image canon, rehash, verify and fuzz, linker: wait on the virtual machine set, a `.vobj` layout and a compiler that writes objects.
- `vmake`: parallel rules, sandbox, `$mk_pre`, `$mk_post`, `$mk_toolchain`, `$mk_verify`, watch, remote cache and other refused constructs.
- Package add, remove, update, yank, search, audit, login, network registries; benchmarks, fuzzing, doctests, coverage, HTML documents, typed lints, autofix, front dispatcher, `vetrap`.
- TOML, YAML, zstd and Ed25519 library units unverified here, so those work-arounds remain.

### R: runtime environment (`runtime-environment.md`)
- Waits on the virtual machine: run and dry run, image and `.vlib` verification, boot image, instances, agent interface, conformance levels, non-Vetra hosting and value marshalling.
- Waits on sealing: rematerialisation, sealed input, `.vsig` signatures, revocation feed lists, seal policy floor and ceiling.
- Not built: package manager forms, Windows `.zip`, add-on and bundle artifacts, `current` link, registry index anchors, executable memory probe, archives over 64 MiB unpacked, two old test families.
- Library faults: zstandard traps computing a frame content checksum (system or service libraries); `$std::errors` as a package does not compile (`_base/errors/runtime/core.vtra`).
- Error registry cannot be assembled: `E_BUDGET_EXCEEDED` and `E_SHRINK_BLOCKED` have two numbers each; three codes have two names; scan peaks near 3.7 GB; generated tables differ from conventions 8.16.

### L: service libraries (resume list at the top of `services.vcf`)
- At the last whole check, taken before most fixes, 413 `stdlib` files were refused (898 accepted); not re-run.
- Unbuilt: Brotli encoder, piecewise decoding, large window; parts of address translation and edge ingress; property list codec, columnar array format, XML tree query and transform, binary document encoders, offset table builder, benchmark runner, console grouping, classified system message, logging configuration; `network_authentication_ticket`; missing and partial rows.
- Refusals: implicit narrowing in `math/linalg`, `linalg_float`, `matrix_tensor`, `numerics`; facade import cycles; `db/vpi`; `backend/fullstack/server/flight.vtra`; `backend/desktop/shell`; `backend/workers/lock/rate.vtra`; `devtools/code_quality/complexity/gate/logic.vtra`; `_base/algorithm/ecosystem/go_algo_ecosystem.vtra` (system libraries).
- Network facades wait on compiler `$const_time`.

## For the owner (no agent can settle these)
- Compile the libraries on the 64 GB machine (`tools/local_compile`).
- Mathematics: self test case 10, 4,726 placeholder rows, workbook Rules rows 7 and 14 and Expressions row 30007.
- `docs/platform/vre` page 4 dependency table breaks its own layering rule and its lazy counts disagree; page 5 section 13.1 `engine: { jit: tiered }` contradicts the boolean key.
- Open decisions in `next-steps.md`.
- Review of uncommitted `docs/std/ledger` edits and uncommitted tests.
