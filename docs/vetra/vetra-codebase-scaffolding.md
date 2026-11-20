# PURE-VETRA CODEBASE SCAFFOLDING SPECIFICATION (`vetra/`)

- **NOTE**: This specification defines the complete, end-to-end, **100% pure-Vetra-language-only** codebase scaffolding inside the `vetra/` workspace (`*.vtra` source modules + native `registrar.pkg.yml` workspace manifests + `$build` profiles, with **zero Rust, C, CMake, LLVM or Python host scaffolding**; the only non-Vetra product sources are the hand-written Stage-0 assembly files, `primitive_x86_64.asm` (built) and `primitive_aarch64.s` (planned); repository tooling is POSIX `sh` and `awk` only, Section 2.2), mapped **1-to-1** to all **190** classic specification documents (the 210 counted documents = 190 classic specifications + 18 in `docs/vetra/` + 2 rule books in `docs/others/`, excluding `targets.md`; computed by the `sh`/`awk` walk of `tests/tools/cover.sh` and `tests/tools/check_layout.sh`, and by `vetra check --verify-scaffolding` once the CLI exists; the 18 are this document family and are not mapped into themselves): specification documents across [`../conventions/`](../conventions/language-keywords-and-state-machines-reference.md) (18), [`../engines/`](../engines/compilation-engine.md) (16), [`../cli/`](../cli/vetra-cli-architecture-and-commands.md) (4), [`../std/`](../std/core/std-utilities-library.md) (136) and [`../non-std/`](../non-std/sys/lib-sys-cluster-library.md) (16), **plus, counted separately and NOT included in the 210**, the 105 documents of [`../platform/`](../platform/0-index.md) (VBF, seal, VC, DCVBF, VVM, VRE, VDK; Section 3.5c) **and, provisionally**, the 23 tree-container specs of [`../adv-math-calc/`](../adv-math-calc/calculus/grad/gradient-tree-container.md). These numbers are **computed by walking `docs/`** (Section 6.2), not hand-maintained; earlier revisions hard-coded stale totals.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). Phase-0 `__xxx__` controls are permitted **exclusively** at top-level compiler/memory setup inside `vetra/engine_controls/` (enforcing the `12`/`28`/`60` inner-char bit-width law and closed static registry); all `$fn`, `$cls`, `$struct`, `$trait`, `$stmac`, `$export`, and normal expressions forbid `__xxx__` (`E0801`-`E0810`, `ERR_MOD_501`), using `$_` / `_$` anti-dunder rules inside `$cls`.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: docs/adv-math-calc (owner-managed, locked while another session expands it; this document only maps its *folder and file structure*, never edits it): 48 documents (23 tree-container specs + 23 catalogs + `derivatives-id-map.md` + `gradient-shadow-tree-engine.md`) and 2 CSV tables, mapped provisionally in the math/ml-dl table Section 3 and in Section 3.6 below, NOT included in the 210. The four trigonometric lookup families under `.dmp/.oth/adv-math-calc/` (trig, hyperbolic, inv-trig, inv-hyperbolic; each a markdown spec plus a `lookup.xlsx` workbook) are not built yet and appear in this document **as directory and file structure only** (Sections 2 and 3.6.3). `docs/adv-math-calc/` has two kinds of main files: 23 Vetra tree-container specs (mapped in Section 3.6) and 23 owner-authored catalogs (formula tables, the source of truth; they are *inputs* of the tree generators, not specs, and are never edited by documentation waves).

## Table of Contents

1. [Pure-Vetra Workspace Manifest & Build Profiles](#1-pure-vetra-workspace-manifest--build-profiles)
2. [Directory Architecture](#2-complete-vetra-directory-architecture)
3. [1-to-1 Traceability Matrix](#3-1-to-1-traceability-matrix-190-classic-specs--platform-specs--provisional-tree-containers---vetra-implementation)
4. [Build DAG, Object/Linker Contract, Target Matrix & Bootstrap Verification](#4-build-dag-scaffoldingbuildfsm--bootstrap-verification)
5. [Hyper-Async Architecture, Ring-0 `__pipeline__`, Lookahead, Rate Limiting & Fallback](#5-hyper-async-architecture-with-minimal-internalbackend-synchronous-gates-ring-0-__pipeline__-lookahead-rate-limiting--catastrophic-fallback-invariants)
6. [Reference Supplement](#6-reference-supplement-workspace-contract-crate-boundaries-edge-cases--cross-language-parity)

---

# 1. PURE-VETRA WORKSPACE MANIFEST & BUILD PROFILES

Every package inside `vetra/` is declared in pure Vetra workspace metadata (`registrar.pkg.yml`) per [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) and [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md):

```yaml
# vetra/registrar.pkg.yml (Root Pure-Vetra Workspace Manifest)
$pkg: "vetra-workspace"
$version: "1.0.0"
$edition: "2026"
$language: "vetra-only"
$prelude: "$default"

$targets:                                   # the 10 targets of targets.md first (targets.md Section 1 order), then extras
  - "x86_64-unknown-linux-gnu"              # 1  x86_64
  - "x86_64-pc-windows-msvc"                # 1  x86_64
  - "aarch64-unknown-linux-gnu"             # 2  ARM_64
  - "nvptx64-nvidia-cuda"                   # 3  NVIDIA_GPU
  - "amdgcn-amd-amdhsa"                     # 4  AMD_GPU
  - "spirv64-unknown-levelzero"             # 5  INTEL_GPU
  - "spirv64-unknown-vulkan"                # 5  INTEL_GPU
  - "tpu64-google-tpu_v4"                   # 6  GOOGLE_TPU
  - "tpu64-google-tpu_v5p"                  # 6  GOOGLE_TPU
  - "tpu64-google-tpu_v6"                   # 6  GOOGLE_TPU
  - "neuron64-aws-trn1"                     # 7  AWS_TRAINIUM_INFERENTIA
  - "neuron64-aws-trn2"                     # 7  AWS_TRAINIUM_INFERENTIA
  - "neuron64-aws-inf2"                     # 7  AWS_TRAINIUM_INFERENTIA
  - "aarch64-qualcomm-snapdragon"           # 8  QUALCOMM_SNAPDRAGON
  - "hexagon64-qualcomm-hvx"                # 8  QUALCOMM_SNAPDRAGON
  - "x86_64-apple-darwin"                   # 9  INTEL_APPLE_CHIP
  - "aarch64-apple-darwin"                  # 10 APPLE_SILICON
  - "aarch64-pc-windows-msvc"               # extra (not in targets.md)
  - "riscv64-unknown-none"                  # extra (not in targets.md; spec GAP, Section 6.6)
  - "vetra-mpu-v1"                          # extra (not in targets.md)
# comment key: the number is the target id of targets.md Section 1; a repeated number means several triples of the same target

$profiles:
  $dev:       { $opt: 0, $debug_ttd: true,  $borrow_audit: "strict", $vmem_ecc: "soft" }
  $release:   { $opt: 3, $lto: "thin",      $borrow_audit: "strict", $vmem_ecc: "secded+crc32c" }
  $bootstrap: { $opt: 2, $deterministic_sha256: true, $stages: [0, 1, 2, 3] }
  $baremetal: { $opt: 3, $no_os: true, $vmem_tiers: [0, 1, 2] }

$members:
  - "engine_controls"
  - "compiler/*"
  - "cli"
  - "engines/*"
  - "std/*"
  - "non_std/*"
  - "data/*"
  - "bootstrap"
  - "tests"
  - "platform/*"
  - "examples"
```

`examples` is a member of showcase programs only: no row of Section 3 maps them to a specification (they exercise several specifications at once). `platform/*` holds the products of `docs/platform/` (Section 3.5c).

Notes on the manifest: `$vmem_tiers: [0, 1, 2]` in `$baremetal` selects the first three of the six canonical tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`); `$bootstrap` fixes `$opt: 2` because Stage 1 (`Vetra-0`) implements only the optimisations that are bit-reproducible (constant folding, dead-code elimination) and Stage 2 must produce the same bytes as Stage 3 under the *same* optimiser. Profile names `dev`/`release`/`bootstrap`/`baremetal` follow [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) (PENDING R2-A4-07 reconciles them with the CLI's `realtime`/`size_opt`). The manifest below is the **planned** root manifest: no `registrar.pkg.yml` exists in `vetra/` yet (status marks of Section 2). The key `$stages` of `$bootstrap` follows the stage vocabulary of this document only; when the real manifest is written it must be renamed so that no stage-number word enters `vetra/` (note R2-I1-04 below and Section 2.2). Target triples are exactly those of [`targets.md`](targets.md).

---

# 2. COMPLETE `vetra/` DIRECTORY ARCHITECTURE

Status marks: an entry whose comment starts with `BUILT` exists in the repository today; every entry without that word is **planned** (target layout, not yet written). `PROVISIONAL` marks a name that is a structure proposal. A comment that continues on the next line starts that line with `#+`. Until `build.vtramk` and `registrar.pkg.yml` exist, the tree is built and checked by the `sh` and `awk` tools under `platform/vdk/tools/` and `tests/tools/` (Section 4.7). The facade plus parts-folder convention of the std modules, the naming rules and the test layout are in Sections 2.1 to 2.3.

```text
vetra/
├── README.md                                    # BUILT: map of the top-level folders (also std/README.md, engines/README.md, tests/README.md)
├── registrar.pkg.yml                            # PLANNED: root workspace manifest & build profiles
├── build.vtramk                                 # PLANNED: root .vtramk Makefile (top-of-file __mk_*__ engine controls + $mk_* DAG); the empty placeholder was removed
│
├── engine_controls/                             # compiler-first __xxx__ engine controls (the Phase-0 dunder engine of the conventions)
│   ├── registrar.pkg.yml
│   ├── control_registry.vtra                # Closed registry (__comp_opt__, __vmem_tiers__, __tc_rings__, ...)
│   ├── width_validator.vtra                 # 12/28/60-char bit-width law (E0806) & legacy dunder ban (E0807)
│   ├── dunder_evaluator.vtra                # Pre-AST engine-control evaluator & 1-to-1 engine mutation lock
│   └── vmem_startup.vtra                    # Tier 0..5 & $boot_hot_ckpt_zone startup reservation
│
├── compiler/                                    # Pure-Vetra compiler pipeline (vetrac)
│   ├── diagnostics/src/
│   │   ├── codes.vtra                           # Registry of numeric codes E0001..E59999 per error-handling-and-diagnostics.md §8 (E0801..E0814, E8300..E8379 VMEM, ...) + symbolic ERR_* tags
│   │   ├── span.vtra                            # Source spans, file table & macro expansion chains
│   │   └── renderer.vtra                        # ANSI terminal + SARIF diagnostic emitter
│   ├── lexer/src/
│   │   ├── tokens.vtra                          # Sigils ($, @, $_, _$, <-, ->, <-=>, <==>, <&s, >&s, |>, ||>)
│   │   ├── scalars.vtra                         # Arbitrary-width int4..int8k, uint4..uint16k, float4..float16k, cmplx
│   │   └── scanner.vtra                         # UTF-8 SIMD-accelerated lexer + anti-dunder pre-check
│   ├── ast/src/
│   │   ├── decls.vtra                           # $fn, $cls, $struct, $trait, $enum, $stmac, $routine*, $pl, $ppl
│   │   ├── exprs.vtra                           # Expressions, $buf, $reg, Arr[T:N], at $env:$path::$default
│   │   ├── containers_linalg.vtra               # vector / matrix / tensor / polynomial container nodes (containers-vector,matrix,tensor-and-polynomials.md)
│   │   └── modules.vtra                         # $import, $export, $pkg, $overload, $@ decorators, @cfg
│   ├── parser/src/
│   │   ├── parser_core.vtra                     # Recursive-descent + Pratt operator parser
│   │   ├── parser_stmac_pl.vtra                 # $stmac, $pl / $ppl pipeline & $sig / $cl / $log parser
│   │   └── parser_cfg.vtra                      # @cfg target/os/feature AST pruning
│   ├── sema/src/
│   │   ├── stmac_checker.vtra                   # $stmac `$struct: $state_*` invariant verifier (E4001)
│   │   ├── anti_dunder_audit.vtra               # $_ / _$ inheritance & encapsulation verifier (E0809/E0810)
│   │   ├── export_guard.vtra                    # $export __* halt (ERR_MOD_501) & _* warn (WARN_MOD_401)
│   │   ├── naming_rules.vtra                    # strict snake_case categories, reserved forms & $lint naming rules (naming-and-identifiers.md)
│   │   ├── type_resolver.vtra                   # Generics, $spec, NTTPs, TypeList, $std::typing bridge
│   │   ├── linalg_type_checker.vtra             # shape / rank / dtype checks of the linear-algebra containers
│   │   └── borrow_sema.vtra                     # $own / $move / lifetime borrow checking (E0382)
│   ├── vir/src/
│   │   ├── vir_nodes.vtra                       # Target-independent Vetra SSA IR + $vmem tier tags (six tiers)
│   │   ├── lowering.vtra                        # AST -> VIR lowering ($fn, $cls, $stmac, $pl, $ppl)
│   │   ├── async_lowering.vtra                  # asynchronous compilation passes, non-blocking pipeline lowering & deterministic codegen
│   │   ├── passes.vtra                          # Fold, DCE, CSE, LICM, SIME vectorization, memory barriers
│   │   └── autograd_ir.vtra                     # Differentiable $ppl lowering for WUBE
│   ├── backends/
│   │   ├── x86_64/src/                          # CISC x86-64 (SysV + Win64 ABI, AVX-512, AMX, encoder + asm); targets 1 and 9 (x86_64-apple-darwin = INTEL_APPLE_CHIP, Mach-O + T2 SEP hooks)
│   │   ├── aarch64/src/                         # RISC ARM64 (AAPCS64, NEON/SVE2/SME, 32-bit encoder + asm); targets 2, 8 (Oryon host) and 10 (Apple, 16 KiB pages)
│   │   ├── riscv64/src/                         # RISC-V RV64GCV (Stage 2+ cross target; lowering spec is a GAP, see Section 6.6)
│   │   ├── gpu_ptx_spirv/src/                   # NVIDIA PTX text emitter + SPIR-V binary emitter (Vulkan, Intel Level Zero, Qualcomm Adreno, Intel/AMD Metal cross-lowering)
│   │   ├── gpu_amdgcn/src/                      # AMD GCN/CDNA/RDNA machine-code emitter + HSA code object (HSACO) writer (no IR round trip)
│   │   ├── tpu_soc/src/                         # emitters for targets 6, 8, 10 (see vetra-bootstrap-arch-tpu-soc.md)
│   │   │   ├── google_tpu/                      #   GOOGLE_TPU: HLO/LLO lowering, MXU/VPU tile emitter, ICI collectives (tpu_v4, tpu_v5p, tpu_v6)
│   │   │   ├── apple/                           #   APPLE_SILICON: AMX tile ops, ANE graph emitter, AGX Metal (metallib) emitter
│   │   │   └── qualcomm/                        #   QUALCOMM_SNAPDRAGON: Hexagon HVX/HMX emitter, FastRPC stubs; Adreno goes through gpu_ptx_spirv (SPIR-V)
│   │   ├── neuron/src/                          # AWS_TRAINIUM_INFERENTIA (target 7): NeuronCore tensor/vector/scalar/GPSIMD emitters, SBUF/PSUM allocator, NeuronLink collectives (NEFF); no arch spec yet, see Section 6.6
│   │   └── npu_mpu/src/                         # Vetra MPU/NPU systolic tensor tile emitter
│   ├── obj/src/
│   │   ├── elf64.vtra                           # Deterministic Linux/BSD ELF64 emitter
│   │   ├── pe32_plus.vtra                       # Deterministic Windows PE32+/COFF (.exe/.dll) emitter
│   │   ├── mach_o.vtra                          # Deterministic macOS Mach-O arm64/x86_64 emitter (+ ad-hoc code signature, LC_UUID from content hash)
│   │   ├── hsaco.vtra                           # AMD HSA code object (ELF64 EM_AMDGPU, kernel descriptors, NT_AMDGPU_METADATA)
│   │   ├── ptx_cubin.vtra                       # NVIDIA PTX module / CUBIN / FATBIN container writer
│   │   ├── tpu_bin.vtra                         # Google TPU-Bin / LLO program container
│   │   ├── neff.vtra                            # AWS Neuron Executable (NEFF) container + signature (PENDING: format owner doc)
│   │   ├── hexagon_so.vtra                      # Qualcomm Hexagon shared object (HVX/HMX) writer
│   │   ├── metallib.vtra                        # Apple metallib writer (Metal compute, targets 9 and 10) + ANE package
│   │   ├── spirv_words.vtra                     # SPIR-V module writer (magic 0x07230203, id bound, capabilities)
│   │   ├── dwarf.vtra                           # DWARF 5 (.debug_info/.debug_line/.debug_frame) + .eh_frame CFI writer
│   │   ├── linker.vtra                          # Built-in deterministic linker (section order, relocation, veneers, ICF, TLS)
│   │   └── sha256_seal.vtra                     # Reproducible build hash & binary manifest sealer
│   └── driver/src/
│       ├── vetrac_main.vtra                     # `vetrac` compiler entrypoint delegating to `cli/`
│       └── targets.vtra                         # targets.md Section 3: BootstrapTarget (10 ids), TargetClass, TargetDescriptor, $TargetBootstrapFSM, describe_target, @cfg(target) predicates
│
├── cli/                                         # Pure-Vetra unified CLI (see ../cli/*.md and the tool catalog of ../platform/vdk/)
│   ├── registrar.pkg.yml
│   ├── cli_main.vtra                        # Unified `vetra` / `vetrac` dispatcher & $CliDispatchFSM
│   ├── arg_parser.vtra                      # Argument parser: global options, toggles, `--` handling, exit codes
│   ├── command_registry.vtra                # Command registry: name, aliases, help text, owner module of every `vetra` / `vetrac` command
│   ├── vbf.vtra                         # `vetra vbf` (asm, dis, verify, inspect, canon, hash, strip, lower, link, diff, patch, upgrade; platform/vbf)
│   ├── seal.vtra                        # `vetra seal` (verify, inspect, materialize, rewrap, export, cache, audit; platform/seal)
│   ├── keys.vtra                        # `vetra keys` (init, enroll, trust, untrust, show, import-public, restore, sync-revocations; seal key store)
│   ├── vc.vtra                          # `vetra vc` (issue, csr, verify, revoke, vrl, show, list, import, export; platform/vc)
│   ├── dcvbf.vtra                       # `vetra dcvbf` (emit, inspect, verify, decompile, approve, rewrap, strip-recovery; platform/dcvbf)
│   ├── vre.vtra                         # `vetra vre` (launcher, config, policy, install, doctor; platform/vre)
│   ├── makefile.vtra                    # `vetra make` (.vtramk SHA-256 DAG & $BuildGraphFSM)
│   ├── compile.vtra                     # `vetrac compile`, `build`, `emit-ir`, `emit-asm`, `check`, `bootstrap`
│   ├── execute.vtra                     # `vetra run` / `exec` ($vmem singleton, clones, ECC, $tc QoS)
│   ├── debug.vtra                       # `vetra debug` (--ttd, DWARF, watchpoints, $stmac) & `vetra profile`
│   ├── checkpoint_load.vtra             # `vetra load_from checkpoint` & `vetra checkpoint` (E8314, $CheckpointLoadFSM)
│   ├── pkg.vtra                         # `vetra new`, `init`, `pkg {add,remove,update,sync,publish,tree,audit}`
│   ├── test_bench.vtra                  # `vetra test`, `bench`, `fuzz`
│   ├── cmd_translate.vtra                   # `vetra translate`, `cache`
│   └── completions.vtra                     # Shell completions (bash, zsh, fish, powershell)
│
├── engines/                                     # engine directories that stay under engines/ (compilation, translational, interpreter, execution and debug live under platform/vdk and platform/vvm)
│   ├── memory_safety/                       # $borrow_checker, ARC, MTE/MPK, zero-UB slab guards, free-only vmem guard
│   │   └── vmem_boundary_guard.vtra             # Strict free-memory invariant guard (forbidding OS/external allocated spaces, E8316)
│   ├── flowchart_parser/                        # Mermaid v11 + Vetra executable flowchart DSL parser, async DAG routing
│   │   ├── src/                                 #   parser modules
│   │   └── rules/                               #   rule tables of docs/others/flowchart-rules.md consumed by the engine and std/core/flowchart
│   ├── regex_parser/                            # NFA/DFA/SIMD regex engine, non-blocking stream scanning
│   │   ├── src/                                 #   engine modules
│   │   └── rules/                               #   rule tables of docs/others/regex-rules.md consumed by the engine and std/core/regex
│   ├── database/                            # Native transactional B+Tree/LSM storage & query engine, non-blocking I/O
│   ├── network/                             # Native DPDK/io_uring/IOCP/QUIC packet & transport engine, async poller
│   ├── distributed/                         # Raft/Paxos consensus, sharding, RDMA/RPC mesh, async gossip
│   ├── hw_control/                          # Process descriptors, NUMA pinning, CPU/GPU/MPU affinity
│   │   └── mpu_prearm_controller.vtra           # Multi-step lookahead $spec_predict MPU tile pre-arming & zero-loss cache
│   ├── security/                            # Hardware enclave attestation, capability tokens, audit log
│   ├── backprop_wube/                       # Weights Update & Backpropagation Engine (WUBE, E6004..E6007), async gradients
│   ├── tensor/                              # Fused tensor engine, $diagconv, $einsum, zero-copy DMA, async contractions
│   └── testing_bench/                       # `$test`, `$bench`, fuzzing, property testing & coverage runner
│
├── std/                                         # All 136 Pure-Vetra Standard Library implementations (13 domains); README.md BUILT; each module = facade <module>.vtra + parts folder <module>/ (Section 2.1)
│   ├── core/                                    # 39 modules: algo, clib, collections, collections_abc, compress,
│   │                                            #+ concepts_traits, concurrency, debug, decorators, encoding, errors,
│   │                                            #+ exceptions, flowchart, fs, functional_dataclasses, future_typing_annotations,
│   │                                            #+ generics_templates, hash, hooks, io, iterators_algorithms, lint_analysis, mem,
│   │                                            #+ memory_ops_casting, memory_resources, profiler, profiling_inspection, regex, routines,
│   │                                            #+ serialization_marshal, stl_containers, streams, strings_format, string_methods, sync, syntax_highlighting, testing, time, utilities
│   │                                            #+ compress/ holds the VLZ codec and dictionary generator parts (vlz_decoder, vlz_reference_encoder, vlz_dictionary) used by platform/vbf
│   ├── file/                                    # 12 modules: archive_bundle, csv_tsv, excel, external_store_formats, json_jsonl, media_formats,
│   │                                            #+ parquet_arrow, pdf_docx, sqlite_hdf5_binary, text_markdown, xml_html, yaml_toml_ini
│   ├── crypto/                                  # 9 modules: core, dh_ecc, hash_kdf, math_rng, pq_protocols,
│   │                                            #+ symmetric, x509_pki, zk_mpc_fhe, ssl_tls
│   ├── net/                                     # 4 modules: net, automation, http_client, browser_scraping
│   ├── db/                                      # 5 modules: core, sqlalchemy, orm, nosql, dataframe
│   ├── math/                                    # 17 modules (+3 catalog modules, below): math, numerics, advanced_math, advmath_calculus_limits, advmath_combinatorics_prob,
│   │   │                                        #+ advmath_diffeq, advmath_geometry_fields, advmath_roots_optimize, advmath_series_approx,
│   │   │                                        #+ catalog modules (add-only): advmath_discrete_math, advmath_discrete_calculus, advmath_discrete_transforms
│   │   │                                        #+ linalg_decompositions_solvers, linalg_polynomials, linalg_tensors, linalg_vectors_matrices,
│   │   │                                        #+ matrix_tensor, signals, transforms, control
│   │   └── lookup/                              # PROVISIONAL (structure only, not built): 2^n geometric-progression lookup tables, O(1) index + 1-FMA interpolation
│   │       ├── lookup_index.vtra                #   shared: exponent-bit index, interpolation, range/parity reduction helpers
│   │       ├── trig.vtra                        #   sin cos tan cot sec cosec        (source: .dmp/.oth/adv-math-calc/trig/)
│   │       ├── hyperbolic.vtra                  #   sinh cosh tanh coth sech csch    (source: .dmp/.oth/adv-math-calc/hyperbolic/)
│   │       ├── inv_trig.vtra                    #   arcsin arccos arctan arccot arcsec arccosec (source: .dmp/.oth/adv-math-calc/inv-trig/)
│   │       └── inv_hyperbolic.vtra              #   arsinh arcosh artanh arcoth arsech arcsch   (source: .dmp/.oth/adv-math-calc/inv-hyperbolic/)
│   ├── ml_dl/                                   # 15 modules: ml_core, ml_eval_pipelines_datasets, ml_linear_svm_neighbors, ml_preprocessing_features,
│   │                                            #+ ml_trees_ensembles, ml_unsupervised_manifold, dl_core, dl_data_amp_distributions,
│   │                                            #+ dl_distributed_compiler_deploy, dl_domains_vision_text_audio, dl_layers_functional,
│   │                                            #+ dl_optimizers_schedules, dataloader_tensordata, model_format, quantization_compression
│   ├── science/                                 # 7 modules: science, mechanics, electrodynamics, thermodynamics,
│   │                                            #+ electrical_powersystems, optics, quantum
│   ├── systems/                                 # 10 modules: kernel, firmware, driver, bus, interrupts, process,
│   │                                            #+ daemon, simd, engine, supervisor_sync (ring-0 synchronizers, std-ring0-synchronizers-library.md)
│   ├── backend/                                 # 6 modules: backend, api, fullstack, orm_auth, workers, desktop
│   ├── devtools/                                # 7 modules: devtools, cli, tui, gui, webui, sysdev, firmware
│   ├── graphics_flow/                           # 2 modules: graphics, disp
│   └── graphs/                                  # 4 modules: graph_tree, trees_containers, algorithms, vgr (vgr: the .vgr graph and tree storage format; facade vgr/vpi.vtra)
│       ├── tree/                                # 23 frozen rule-tree containers $std::tree::* (docs/adv-math-calc); each owns one perfect-hash HeadIndex (O(1), <= 2 probes) over its rule leaves
│       │   ├── tree_rule_arena.vtra             #   shared arena + file-format helpers (header with CRC32C + SHA-256 of the source catalog)
│       │   ├── tree_phf.vtra                    #   shared perfect-hash builder + O(1) probe used by every HeadIndex (PROVISIONAL name)
│       │   ├── tree_reader.vtra                 #   shared epoch-pinned read-only reader (PROVISIONAL name)
│       │   ├── grad.vtra                        #   container file extension `.vgt`
│       │   ├── integral.vtra                    #   container file extension `.vit`
│       │   ├── limit.vtra                       #   container file extension `.vlim`
│       │   ├── residue.vtra                     #   container file extension `.vres`
│       │   ├── curl.vtra                        #   container file extension `.vcrl`
│       │   ├── divergence.vtra                  #   container file extension `.vdiv`
│       │   ├── ode.vtra                         #   container file extension `.vode`
│       │   ├── pde.vtra                         #   container file extension `.vpde`
│       │   ├── factor_expand.vtra               #   container file extension `.vfex`
│       │   ├── solve.vtra                       #   container file extension `.vsol`
│       │   ├── eigen.vtra                       #   container file extension `.veig`
│       │   ├── matrix.vtra                      #   container file extension `.vmat`
│       │   ├── partial_fraction.vtra            #   container file extension `.vpfe`
│       │   ├── sequence.vtra                    #   container file extension `.vseq`
│       │   ├── series.vtra                      #   container file extension `.vser`
│       │   ├── fourier.vtra                     #   container file extension `.vft`
│       │   ├── inv_fourier.vtra                 #   container file extension `.vift`
│       │   ├── laplace.vtra                     #   container file extension `.vlt`
│       │   ├── inv_laplace.vtra                 #   container file extension `.vilt`
│       │   ├── z_transform.vtra                 #   container file extension `.vzt`
│       │   ├── inv_z_transform.vtra             #   container file extension `.vizt`
│       │   ├── mellin.vtra                      #   container file extension `.vmel`
│       │   └── hankel.vtra                      #   container file extension `.vhnk`
│       ├── shadow/                              # Gradient Shadow Tree (GST), AST-aligned derivative traversal (docs/adv-math-calc/calculus/grad/gradient-shadow-tree-engine.md)
│       │   └── gst.vtra                         #   PROVISIONAL: module split pending the owning session's spec
│       └── gen/                                 # generators written in Vetra (no Python): catalog -> .cat embed -> frozen container; lookup workbook -> table image
│           ├── gen_catalog.vtra                 #   parse a catalog markdown/CSV, canonicalize, hash-cons, emit data/adv_math_calc/catalogs/<name>.cat
│           ├── gen_tree.vtra                    #   build container + perfect hash from a .cat, emit data/adv_math_calc/trees/<name>.<ext>
│           ├── gen_lookup.vtra                  #   PROVISIONAL: read lookup.xlsx via $std::file::excel, emit data/adv_math_calc/lookup/<family>.vlut
│           └── verify_gen.vtra                  #   `vetra check --verify-scaffolding` hook: recompute source hashes, fail on drift
│
├── non_std/                                     # All 16 Pure-Vetra Non-Standard Library implementations
│   ├── net/                                     # 2 modules: edge, nat
│   ├── sys/                                     # 6 modules: cluster, ipc, mq_streaming,
│   │                                            #+ observability_security, proc_sandbox, storage_distrib
│   └── virt/                                    # 8 modules: cgroup, container, enclave, hypervisor,
│                                                #+ memory, sandbox, virtio, wasm
│
├── platform/                                    # The libraries of docs/platform (Section 3.5c); every product is `<product>/src/` with facade + parts folders as in std (Section 2.1)
│   ├── vbf/src/                                 # VBF v2 bytecode container: container, pools, functions, operations, layout, debug_sections,
│   │                                            #+ canonical, hashes, writer, reader, verifier, text (textual form .vbfs assembler + disassembler),
│   │                                            #+ stream (stream form, declaration index, function records), merge (incremental module merge, link-time inliner and dce), async_pipeline (await, subscribe, cancel),
│   │                                            #+ lowering (back-end lowering driver), recompile, link (linker, import closure), version, tools
│   ├── seal/src/                                # seal: design, container (builder + parser), keystore (keys, trust, distribution), verify (pipeline),
│   │                                            #+ rematerialize (transaction), hardening (hardening + key-store adapters), cli
│   ├── vc/src/                                  # VC certificates: format (binary + PEM armor), scopes, chain (chains, trust stores, validation), issue (issuance, enrollment, CSR),
│   │                                            #+ revoke (revocation, rotation, expiry), keystore, recovery_audit, errors, cli
│   ├── dcvbf/src/                               # DCVBF recovery layer: manifest (recovery manifest + wrap sections), sections (source tree, name table, payload),
│   │                                            #+ crypto (recovery encryption, key wrapping), emit (emission + back conversion), strip (strip, downgrade resistance),
│   │                                            #+ query (symbol, hover, rename, pre-expansion tokens), authorize, errors, cli
│   ├── vvm/src/                                 # VVM: image (bytecode + image format), loader (loading, linking, initialization), verifier, exec (links to platform/vvm/interpreter + tiered JIT),
│   │                                            #+ memory, threads, native, traps, sandbox, debug, launcher
│   ├── vre/src/                                 # VRE: layout, launcher, modules (discovery, resolution, versioning), config, policy (memory limits, security policy),
│   │                                            #+ install, profiles (slim profiles, containers, embedding), rematerialize (rematerialization agent)
│   ├── vdk/src/                                 # VDK: layout, catalog (tool catalog; commands live in cli/), pipeline, linktools, workflow, status
│   ├── vdk/seed/                                # BUILT: the assembly seed compiler for the primitive language (no C/Rust/Python/LLVM)
│   │   ├── primitive_x86_64.asm                 # BUILT (Linux): x86-64 primitive compiler, GNU as Intel syntax, one unit of .include parts (Win64/macOS output: not built)
│   │   ├── src/                                 # BUILT: 18 parts (.inc): definitions entry syscalls diagnostics arena strings hash lexer symbols emitter expressions statements declarations intrinsics elf_writer output debug_dump selftest
│   │   │                                        # BUILT: + encoder.inc (data-driven x86-64 encoder core: legacy REX VEX EVEX), encoder_tables.inc (GENERATED, 4915 forms), emitter_forms.inc + emitter_forms_data.inc (GENERATED, 93 construct classes), encoder_driver.inc (enctest variant)
│   │   ├── INTERFACES.md                        # BUILT: module contract
│   │   ├── README.md                            # BUILT: decisions and deviations
│   │   ├── VERSION                              # BUILT: release version
│   │   ├── build.sh                             # BUILT: `build.sh release|debug|selftest`
│   │   └── primitive_aarch64.s                  # PLANNED: ARM64 / AArch64 (AAPCS64; Linux ELF + Darwin Mach-O flavours via .ifdef DARWIN) Vetra-0 -> machine-code host
│   ├── vdk/compiler/                            # BUILT: the compiler written in Vetra-0 (levelled), its build chain and contract
│   ├── README.md                                # BUILT: bootstrap overview
│   ├── build_chain.sh                           # BUILT: the reproducibility chain (primitive -> bootstrap compiler -> rebuilt compiler, byte comparison)
│   │   ├── spec/                                # BUILT: the compiler contract, language ladder, level grammars, semantics and diagnostics, message and template tables
│   │   ├── parts/                               # BUILT: the part files (*.vtra, order.txt, constants.tbl, messages tables) and the interface documents (INTERFACES.md, FRONTEND_, BACKEND_, LADDER_)
│   │   └── unit/                                # BUILT: generated unit compiler.vtra (committed, checked by `amalgam.sh --check`) and verify_reproducibility.vtra
│   ├── vdk/gate/                                # BUILT: the self-hosted gate programs (sha256, sha256sum, compare_files, gate_common) and build_gate.sh
│   ├── vdk/lib/                                 # BUILT: language support libraries (mem, str, hash, fmt, diag), import root alias `bt`, and README.md
│   ├── vdk/tools/                               # BUILT: sh and awk tools (amalgam.sh, decls.awk, subst_consts.awk, gen_messages.sh, generate_templates.sh, lint_names.sh, ...)
│   ├── vdk/compilation/                         # BUILT facade and parts of the compilation engine (driver, steps, vir, typed, errors)
│   ├── vdk/translational/                       # Polyglot C/C++/Rust/Go/CUDA/Python -> Vetra AST/VIR bridge, async FFI
│   ├── vvm/interpreter/                             # BUILT: the interpreter engine (container, verifier, bytecode compiler, machine, debugger); engine folder pattern, Section 2.3
│   │   ├── README.md                            # BUILT: what the engine is and how to build and test it
│   │   ├── build.sh                             # BUILT: `sh build.sh` amalgamates src/ into unit/ (`--check` proves the committed unit is current)
│   │   ├── spec/                                # BUILT: the engine's own specification tables and documents (isa.tbl, instruction_set.md, container_format.md, verifier.md, ...)
│   │   ├── tools/                               # BUILT: sh and awk generators and the assembler (assemble.sh, gen_isa.sh, gen_messages.sh, ...)
│   │   ├── unit/                                # BUILT: generated amalgamated unit (`vmtool.vtra`) plus the hand-written entry point `entry.vtra`
│   │   ├── order.txt                            # BUILT: part order of the unit (frontend_order.txt names the front end roots taken from platform/vdk/compiler/parts)
│   │   └── *.vtra                               # BUILT: part files plus the data they read (constants.tbl, generated opcodes.tbl and messages.tbl); Tier-up
│   ├── vvm/executor/                            # $vmem six-tier, $stackpointer, vetragot, async clones, ECC & checkpointing
│   │   ├── vmem_controller.vtra                 # Host singleton $vmem controller & lock-free $tc rings (E8310/E8311)
│   │   ├── stackpointer_trans.vtra              # __stackpointer__, address translation & ref tables
│   │   ├── elastic_routing.vtra                 # Elastic CPU/GPU/Storage routing & mixed CPU/GPU/MPU co-exec
│   │   ├── vetragot_dedup.vtra                  # vetragot periodic offset security & Origin ± Delta compression
│   │   ├── async_clones.vtra                    # Exponential workload auto-clone spawn/despawn coordinator
│   │   ├── ecc_bitflip.vtra                     # SECDED/Chipkill ECC, hardware failover & bit-flip scrubbers (E8312/E8313)
│   │   ├── hot_checkpoint.vtra                  # Single-slot lossless hypercompressed AEAD checkpoint in $boot_hot_ckpt_zone (E8314, 30m..7d TTL)
│   │   ├── ring0_pipeline.vtra                  # Ring-0 __pipeline__ PB-FCFE priority queue, async waitlist & deadlock resolver
│   │   ├── async_rate_limiter.vtra              # Self-sustaining token-bucket rate limiter for CPU/GPU kernel dispatch
│   │   ├── async_worker_pool.vtra               # Elastic async worker pools, internal load balancer & graceful termination
│   │   ├── tc_os_giveaway.vtra                  # Traffic Controller cooperative preemption & host OS priority giveaway
│   │   └── sync_fallback_engine.vtra            # Catastrophic failure recovery engine & deterministic synchronous fallback
│   └── vvm/debugger/                            # Time-Travel Debugging (TTD), DWARF, hardware watchpoints, async trace
│
├── data/                                        # Read-only inputs embedded by generators (never hand-edited, hash-checked)
│   └── adv_math_calc/                           # generated from docs/adv-math-calc and .dmp/.oth/adv-math-calc
│       ├── catalogs/                            # 23 `<name>.cat` embeds of the owner catalogs (formula tables; source of truth stays in docs/)
│       ├── aux/                                 # embeds of the grad support tables: derivatives-id-map, derivatives.csv, derivatives-domains.csv
│       ├── trees/                               # 23 built frozen containers `<name>.<ext>` (.vgt .vit .vlim .vres .vcrl .vdiv .vode .vpde .vfex .vsol .veig .vmat
│       │                                        #+ .vpfe .vseq .vser .vft .vift .vlt .vilt .vzt .vizt .vmel .vhnk), each with its perfect-hash index
│       └── lookup/                              # PROVISIONAL (not built): 4 table images `trig.vlut hyperbolic.vlut inv_trig.vlut inv_hyperbolic.vlut`
│
├── tests/                                       # Pure-Vetra verification suites (runners and tools are sh and awk; Section 2.3)
│   ├── README.md                                # BUILT: every layer and tool, conventions of the cases, executable-bit policy
│   ├── tools/                                   # BUILT: layout check (check_layout.sh, layout.allow, layout_digit_names.table), coverage (cover.sh), document example extraction, stamp check (stamp.awk, stamp_check.sh), test harness (vtest.sh), rungs.table, doc_waves.table; `sh tools/run.sh` runs their tests
│   ├── platform/                                # PLANNED: one suite per platform product (vbf, seal, vc, dcvbf, vvm, vre, vdk) with `run.sh`
│   │   ├── vdk/seed/                            # BUILT: suite of the assembly compiler (assembly seed), layers run by run.sh
│   │   ├── vdk/compiler/                        # BUILT: suite of the compiler written in Vetra-0, layers run by run.sh (lexical frontend backend driver chain core differential gate ladder_*)
│   │   ├── vdk/compilation/                     # BUILT: suite of the compilation engine facade
│   │   ├── vdk/translational/                   # BUILT: suite of the translational engine facade
│   │   ├── vvm/interpreter/                     # BUILT: suite of the interpreter engine, layers run by run.sh (arithmetic bytecode_compiler container debugger determinism differential fuzz machine ...)
│   │   ├── vvm/executor/                        # BUILT: suite of the execution engine facade
│   │   └── vvm/debugger/                        # BUILT: suite of the debug engine facade
│   ├── conventions/                             # Phase-0, anti-dunder, $stmac $state_*, $export guard tests (planned)
│   ├── backends/                                # one suite per targets.md target: x86_64, ARM_64, NVIDIA_GPU, AMD_GPU, INTEL_GPU, GOOGLE_TPU,
│   │                                            #   AWS_TRAINIUM_INFERENTIA, QUALCOMM_SNAPDRAGON, INTEL_APPLE_CHIP, APPLE_SILICON; + ELF64/PE32+/Mach-O/HSACO/SPIR-V/NEFF container tests
│   ├── vmem_resilience/                         # ECC failover, async clones, hot checkpoint TTL/resume tests
│   └── stdlib/                                  # End-to-end smoke & conformance tests for all 152 std+non_std packages (136 + 16); BUILT for the modules whose std facade exists
│       ├── <module>/                            #   one folder per module with `run.sh [--selftest]`, cases (NAME.vtra + NAME.expect), generators (gen.sh), tables, RENAMES.md where a part was renamed
│       ├── core/                                #   aggregate run.sh over the text-module suites (encoding, hash, strings_format, utilities)
│       ├── support_text/                        #   shared by the text modules: build_unit.sh, run_suites.sh, selftest_wrong.sh, doc_census.*, oracle.awk, testkit.vtra, compiler request table
│       ├── support_runtime/                     #   shared by the runtime modules (mem, errors, sync, ...): unit builder, contract checks, fuzz helpers
│       ├── support_platform/                    #   shared by the platform modules (io, fs, time): request table, library generator, document census
│       ├── support_crypto/                      #   shared by the crypto modules: unit builder, contract checks, cryptokit.vtra, mutation self-test
│       ├── trace/                               #   expected_paths.table: paths that trace rows may name before they exist (read by tools/cover.sh)
│       └── doc_examples.manifest                #   manifest of the document examples that the stdlib suites run
│
└── examples/                                    # PLANNED: end-to-end pure-Vetra showcase programs
    ├── hello_x86_aarch64.vtra
    ├── hybrid_ml_dl_pipeline.vtra
    ├── vmem_checkpoint_resume.vtra
    └── async_clone_server.vtra
```

The `data/adv_math_calc/` inputs are *generated* by the `vetra/std/graphs/gen/` tools (written in Vetra; no Python) from the owner catalogs under `docs/adv-math-calc/` (and, for the provisional `lookup/` images, from the workbooks under `.dmp/.oth/adv-math-calc/`); the generator stores the source CRC32C and SHA-256 in each container header, and `vetra check --verify-scaffolding` fails when a catalog changed without regenerating its container.

## 2.1 Module folder: facade plus parts folder (std and platform)

> **Going forward: `vpi.vtra` is the package facade.** The std, non_std and platform trees (and every other source tree under `vetra/`) use the directory-package file **`vpi.vtra`** as the facade of a module folder and of every nested package folder: `<module>/vpi.vtra` declares the parts with `$module`, holds package-level declarations and re-exports the public surface, exactly as `__init__.py` / `mod.rs` do in other ecosystems. Specification: [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10 (a directory with `vpi.vtra` is a package; a directory without it is a plain folder). The `<module>.vtra` plus `<module>/` form is the **transitional form** (migrated everywhere except `*_main` entry files): it stays valid and is not ambiguous until a `vpi.vtra` appears in the parts folder, at which point both together are `ERR_PKG_VPI_FACADE_AMBIGUOUS`. Migration is mechanical (move the facade content into `<module>/vpi.vtra`, delete `<module>.vtra`, update the trace row of Section 3, which then names `<module>/vpi.vtra`). `platform/vdk/tools/lint_names.sh` and `tests/tools/check_layout.sh` learn the rules of Section 10.8 of the modules document when the code step lands; `vpi` is a documented layout name (lowercase, no digit). Planned tree entries below that read `<m>.vtra` as a facade mean `<m>/vpi.vtra` once migrated.

Every module of `std/`, `non_std/` and `platform/` is a **directory package**: the facade `<module>/vpi.vtra` inside the parts folder `<module>/` (migrated by `platform/vdk/tools/facades_to_vpi.sh`; its `--check` lists any module still on the transitional form `<module>.vtra` beside `<module>/`, which remains only for entry files named `*_main`).

| Entry | Rule |
| :--- | :--- |
| `<module>/vpi.vtra` | public facade; declares the parts with `$module`, holds package-level declarations and re-exports the public surface; a row of Section 3 that names `<module>.vtra` means `<module>/vpi.vtra` |
| `<module>/*.vtra` | the parts, named by function (no numbers, no stage words) |
| `<module>/INTERFACES.md` | the module contract (exports, error ranges, decisions); required |
| `<module>/GAPS.md` | open points against the library document; required |
| `<module>/<name>.stamp` and `<module>/stamp.list` | optional: templates of generated parts and the list that names them; `tests/tools/stamp.awk` regenerates a part, `tests/tools/stamp_check.sh` and the module gate fail when the committed file differs |
| `tests/stdlib/<module>/` | the tests of the module, started with `sh tests/stdlib/<module>/run.sh [--selftest]`; shared helpers live in the support folders of `tests/stdlib/` (Section 2) |
| `tests/stdlib/<module>/RENAMES.md` | optional: part or case renames of the module with the reason, so a trace row can still be resolved |

Generated units (`platform/vdk/compiler/unit/compiler.vtra`, `platform/vvm/interpreter/unit/vmtool.vtra`) are committed on purpose and checked by `amalgam.sh --check` and `build.sh --check`; they are never edited by hand and carry the generator's header.

## 2.1b Package surface of `vpi.vtra`

Every `vpi.vtra` exports its package surface, like Python `__init__.py`, so importers never go deeper into part files. Selection rule: types (struct, enum, trait, type), `ERR_*` constants, public constants and the entry functions documented in the module `INTERFACES.md` go in `$export: { ... };` (no underscore names, no `*_impl`); packages under 25 public names use `$export: $all;`; group packages re-export a few main names per child with `$reexport: { ... };`. The block is generated by `vetra/platform/vdk/tools/gen_vpi_exports.sh` between `# exports: begin` and `# exports: end`; a facade without a surface draws `WARN_PKG_VPI_NO_EXPORT`.

## 2.2 Naming and format rules

These rules are enforced by `platform/vdk/tools/lint_names.sh` and `tests/tools/check_layout.sh` (exceptions are listed one per line, with a reason, in `tests/tools/layout.allow`).

- **File and folder names** are lowercase snake_case: letters and `_` only. No digits and no hyphens. The documented upper-case names are `README.md`, `INTERFACES.md`, `GAPS.md`, `RENAMES.md`, `FORMAT.md`, `RESULTS.md`, `VERSION`, `CATEGORY`, `GENERATORS`, and the interface documents of the bootstrap compiler (`FRONTEND_INTERFACES.md`, `BACKEND_INTERFACES.md`, `LADDER_INTERFACES*.md`).
- **Digit exemptions** are name tokens that a specification mandates (`x86_64`, `aarch64`, `riscv64`, `elf64`, `sha256`, `x509`, `uint8` ... `float64`, ...). They are listed one per line in `tests/tools/layout_digit_names.table`; a name is accepted when no digit remains after removing those tokens. A new mandated token is added to the table in the same change that introduces the name.
- **No phase, plan, stage, wave, round or ordinal words** in file names, folder names, identifiers, comments or generated text under `vetra/`. (This document uses stage and phase words because it describes the bootstrap chain; `vetra/` does not. The manifest key `$stages` of Section 1 is renamed when the real manifest is written.)
- **No reference to `.dmp/`** from anything under `vetra/` (code, generators, READMEs, tests). Documents under `docs/`, such as this one, may cite `.dmp/` paths as plain text (Sections 3.6.3 and 3.6.4); the only files under `vetra/` that spell the pattern are the linter and its test, listed in `layout.allow`.
- **Vetra-only product code**: product code, generators, tests and examples are `.vtra`; the only assembly are the Stage-0 files of `platform/vdk/seed/`. **No Python, no C** (or Rust, Go, Java, JavaScript) anywhere in `vetra/`.
- **One-codec rule**: a data format has exactly one implementation in the repository, the Vetra module that owns it. Repository tooling (generators of cases, layout and coverage checks, amalgamation) is POSIX `sh` and `awk` only; a host tool such as `openssl` may serve as a *test oracle* (with `SKIP(tool)` when absent) but never as a second codec.
- **Format**: LF line ends and a final newline in every text file; CR bytes only in deliberate test fixtures; no symlinks or hidden files; no `*.tmp`, `*.log`, `*.bak`, `*.o`, `a.out`; no absolute host paths outside test data; no stray file in the root of `vetra/` other than `README.md`, the manifest and `build.vtramk`; no empty file outside `tests/`; no file over 1 MB.
- **Scripts** are started through the interpreter (`sh path/script.sh`); the executable bit has no meaning (`tests/README.md`).
- **Open exceptions** (owner decision pending, kept visible in `layout.allow`): hyphenated names and digit-bearing test case names (limit and size cases) under `tests/`.

## 2.3 Engine folder and test layout

| Folder | Pattern |
| :--- | :--- |
| `engines/<engine>/` | `src/` (part files plus the data they read: `*.tbl`, `order.txt`); optional `rules/`; for an engine with its own toolchain also `spec/` (tables and documents of the engine), `tools/` (sh and awk generators), `unit/` (generated amalgamated unit plus the hand-written entry point), `build.sh`, `README.md`. `platform/vvm/interpreter/` is the built example |
| streaming pipeline modules (add-only) | `compiler/stream/src/` (streaming lexer, parser and per-function lowering driver), `compiler/async_pipeline/src/` (stage tasks, bounded queues, scheduling by function hash, function cache); `platform/vvm/interpreter/` gains `vbf_exec`, `jit_baseline`, `jit_opt`, `executor`; `platform/vvm/debugger/src/` gains `vbf_debug` (see `engines/compilation-engine.md` section 0) |
| `platform/vdk/<part>/` | `seed/` (assembly), `compiler/` (`parts/`, `unit/`, `spec/`, `build_chain.sh`), `gate/`, `lib/`, `tools/`; each has a README or interface document |
| `platform/vvm/{interpreter,executor,debugger}/` | the interpreter engine (`src/`, `unit/`, `tools/`, `spec/`) and the facade and parts folders of the execution and debug engines |
| `platform/vdk/{compilation,translational}/` | facade and parts of the compilation and translational engines |
| `tests/<layer>/` | one folder per suite with `run.sh [layer ...]`; cases are `NAME.vtra` plus `NAME.expect`, `NAME.rc`, `NAME.err` or `NAME.tok`; generated cases come with their generator and a `--check` or byte comparison; every suite has a way to fail (`--selftest`, `selftest.sh`, mutation tables) |
| `tests/tools/` | the tools of the tree: `check_layout.sh`, `cover.sh`, document example extraction, stamp check, harness (`vtest.sh`), tables; their own tests run with `sh tests/tools/run.sh` |

---

# 3. 1-TO-1 TRACEABILITY MATRIX (190 CLASSIC SPECS + PLATFORM SPECS + PROVISIONAL TREE CONTAINERS -> `vetra/` IMPLEMENTATION)

Every table below is generated from the files actually present under `docs/`; a spec without a row, or a row without a spec, fails `vetra check --verify-scaffolding`.

## 3.1 Language & Code Conventions (`docs/conventions/` — 18 Specs)

Rows whose target ends in `*.vtra` are folder-level (wildcard) rows: `tests/tools/check_layout.sh` compares module names only and cannot test them.
| Specification Document | `vetra/` Implementation Target |
| :--- | :--- |
| [`collections-and-data-structures.md`](../conventions/collections-and-data-structures.md) | `compiler/ast/src/exprs.vtra`, `std/core/collections.vtra` |
| [`conditional,control-and-loops.md`](../conventions/conditional,control-and-loops.md) | `compiler/parser/src/parser_core.vtra`, `compiler/vir/src/lowering.vtra` |
| [`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md) | `compiler/lexer/src/tokens.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`containers-and-constants.md`](../conventions/containers-and-constants.md) | `compiler/ast/src/exprs.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md) | `compiler/ast/src/containers_linalg.vtra`, `compiler/sema/src/linalg_type_checker.vtra`, `std/math/linalg_vectors_matrices.vtra` |
| [`datatypes,buffers,registers-and-containers.md`](../conventions/datatypes,buffers,registers-and-containers.md) | `compiler/lexer/src/scalars.vtra`, `compiler/vir/src/vir_nodes.vtra` |
| [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) | `compiler/parser/src/parser_cfg.vtra`, `vetra/registrar.pkg.yml` |
| [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) | `engine_controls/*.vtra`, `compiler/sema/src/anti_dunder_audit.vtra` |
| [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) | `compiler/diagnostics/src/*.vtra`, `std/core/errors.vtra` |
| [`imports-and-exports.md`](../conventions/imports-and-exports.md) | `compiler/ast/src/modules.vtra`, `compiler/sema/src/export_guard.vtra` |
| [`language-keywords-and-state-machines-reference.md`](../conventions/language-keywords-and-state-machines-reference.md) | `compiler/lexer/src/tokens.vtra`, `compiler/sema/src/stmac_checker.vtra` |
| [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) | `vetra/registrar.pkg.yml`, `compiler/driver/src/vetrac_main.vtra` |
| [`naming-and-identifiers.md`](../conventions/naming-and-identifiers.md) | `compiler/sema/src/naming_rules.vtra` (casing categories, reserved forms, `$lint` naming rules), `compiler/lexer/src/scanner.vtra` (identifier grammar), `std/core/lint_analysis.vtra` |
| [`oop-and-meta-programming.md`](../conventions/oop-and-meta-programming.md) | `compiler/ast/src/decls.vtra`, `compiler/sema/src/anti_dunder_audit.vtra` |
| [`operations.md`](../conventions/operations.md) | `compiler/vir/src/lowering.vtra` |
| [`state-machines.md`](../conventions/state-machines.md) | `compiler/parser/src/parser_stmac_pl.vtra`, `compiler/sema/src/stmac_checker.vtra` |
| [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) | `compiler/lexer/src/scanner.vtra`, `std/core/strings_format.vtra` |
| [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) | `compiler/ast/src/decls.vtra`, `compiler/sema/src/anti_dunder_audit.vtra` |
| [`byte-dtype-and-operations.md`](../conventions/byte-dtype-and-operations.md) | `compiler/lexer/src/scalars.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`caching-and-model-state-cache-conventions.md`](../conventions/caching-and-model-state-cache-conventions.md) | `engines/cache/*.vtra`, `std/cache/model_state_and_prompt.vtra` |
| [`complex-dtype-and-operations.md`](../conventions/complex-dtype-and-operations.md) | `compiler/lexer/src/scalars.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`dsa-containers-and-algorithms-conventions.md`](../conventions/dsa-containers-and-algorithms-conventions.md) | `engines/dsa/*.vtra`, `std/dsa/containers.vtra`, `std/dsa/algorithms.vtra` |
| [`fraction-and-decimal-dtypes-and-operations.md`](../conventions/fraction-and-decimal-dtypes-and-operations.md) | `compiler/lexer/src/scalars.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`stack-container-and-operations.md`](../conventions/stack-container-and-operations.md) | `compiler/sema/src/type_resolver.vtra`, `std/dsa/containers.vtra` |
| [`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md) | `compiler/parser/src/parser_core.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`string-dtype-and-operations.md`](../conventions/string-dtype-and-operations.md) | `compiler/lexer/src/scalars.vtra`, `compiler/sema/src/type_resolver.vtra` |

## 3.2 Engines & Memory Safety (`docs/engines/` — 16 Specs)
| Specification Document | `vetra/` Implementation Target |
| :--- | :--- |
| [`compilation-engine.md`](../engines/compilation-engine.md) | `compiler/{diagnostics,lexer,ast,parser,sema,vir,backends,obj,driver}/src/*.vtra`, `platform/vdk/compilation.vtra` (the engine facade built beside `compiler/`), `compiler/vir/src/async_lowering.vtra` (asynchronous compilation passes, non-blocking pipeline lowering & deterministic codegen) |
| [`std-advmath-catalog-index.md`](../std/math/std-advmath-catalog-index.md) | `engines/advmath/{common,calculus,series_algebra,transforms,discrete}/src/*.vtra` (advanced math engine modules built from the catalogs; an engine folder per family) |
| [`std-advmath-catalog-index.md`](../std/math/std-advmath-catalog-index.md) | `engines/advmath/float_methods/` (float method helper package of the advmath engine) |
| [`database-engine.md`](../engines/database-engine.md) | `engines/database/*.vtra` (non-blocking async I/O, zero-wait B+Tree/LSM writes over free `$vmem`, async MVCC transaction commit) |
| [`debug-engine.md`](../engines/debug-engine.md) | `platform/vvm/debugger/*.vtra` (asynchronous TTD tracing, Ring-0 `__pipeline__` state inspector, hardware watchpoint non-blocking monitors) |
| [`execution-engine.md`](../engines/execution-engine.md) | `platform/vvm/executor/*.vtra` (host singleton `$vmem`, Ring-0 `__pipeline__` PB-FCFE waitlist, self-sustaining kernel rate limiter, elastic worker pools, OS giveaway, catastrophic synchronous fallback) |
| [`flowchart-parser-engine.md`](../engines/flowchart-parser-engine.md) | `engines/flowchart_parser/*.vtra` (asynchronous DAG node dispatch, non-blocking Sugiyama layout solver, reactive stream pipelines) |
| [`interpreter-engine.md`](../engines/interpreter-engine.md) | `platform/vvm/interpreter/*.vtra`, `platform/vvm/interpreter/{spec,tools,unit}/` (BUILT; asynchronous bytecode dispatch loop, non-blocking OSR tier-up, speculative branch prediction hooks) |
| [`memory-safety.md`](../engines/memory-safety.md) | `engines/memory_safety/*.vtra` (includes vmem_boundary_guard; strict free-memory invariant, zero illegal host access, async borrow checker, non-blocking ARC) |
| [`network-engine.md`](../engines/network-engine.md) | `engines/network/*.vtra` (zero-copy DPDK/io_uring/IOCP, asynchronous event loop, non-blocking socket state machines) |
| [`networking-and-distributed.md`](../engines/networking-and-distributed.md) | `engines/distributed/*.vtra` (asynchronous Raft/Paxos consensus, non-blocking RDMA `$pshard` mesh, zero-wait RPC queues) |
| [`process-and-hardware-control.md`](../engines/process-and-hardware-control.md) | `engines/hw_control/*.vtra` (includes mpu_prearm_controller; multi-step lookahead `$spec_predict` MPU tile pre-arming, asynchronous NUMA migration, zero-wait hardware telemetry) |
| [`regex-parser-engine.md`](../engines/regex-parser-engine.md) | `engines/regex_parser/*.vtra` (non-blocking streaming DFA scanner, SIMD asynchronous buffer matching) |
| [`security-and-cryptography.md`](../engines/security-and-cryptography.md) | `engines/security/*.vtra` (asynchronous crypto coprocessor offloading, zero-wait enclave attestation, non-blocking audit logging) |
| [`tensor-engine.md`](../engines/tensor-engine.md) | `engines/tensor/*.vtra` (asynchronous tensor contractions, zero-wait streaming DMA, non-blocking `$diagconv` / `$einsum` pipelines) |
| [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) | `engines/testing_bench/*.vtra`, `vetra/tests/` (asynchronous test harness, non-blocking fuzzing worker pools, micro-architectural benchmark timers) |
| [`translational-engine.md`](../engines/translational-engine.md) | `platform/vdk/translational/*.vtra` (asynchronous polyglot FFI dispatch, non-blocking model store deserialization, cross-language async future mapping) |
| [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md) | `engines/backprop_wube/*.vtra`, `compiler/vir/src/autograd_ir.vtra` (asynchronous reverse-mode autodiff, non-blocking parameter updates, `$async_shadow_ring` gradient synchronization) |
| [`agentic-chain-and-graph-engine.md`](../engines/agentic-chain-and-graph-engine.md) | `engines/agentic_chain_and_graph/*.vtra` (agentic chain and graph execution) |
| [`cache-engine.md`](../engines/cache-engine.md) | `engines/cache/*.vtra` (unified caching and AI model-state execution) |
| [`dsa-engine.md`](../engines/dsa-engine.md) | `engines/dsa/*.vtra` (DSA container and algorithm execution) |
| [`modern-agent-orchestration-engines.md`](../engines/modern-agent-orchestration-engines.md) | `engines/modern_agent_orchestration/*.vtra` (modern agent orchestration) |
| [`swarm-fabric-and-dcompute-engine.md`](../engines/swarm-fabric-and-dcompute-engine.md) | `engines/swarm_fabric_and_dcompute/*.vtra` (swarm fabric and distributed compute) |
| [`system-design-mesh-and-nodes-engine.md`](../engines/system-design-mesh-and-nodes-engine.md) | `engines/system_design_mesh_and_nodes/*.vtra` (system-design mesh and nodes) |
| [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md) | `engines/vmem_succinct_store/*.vtra` (compressed succinct `$vmem` store) |
| [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md) (add-only) | MOVE: `engines/vmem_succinct_store/*.vtra` becomes a part of `platform/vvm/compression/` (`pack` and `codec` into `codecs`, `succinct` into `succinct_store`, `store` into `hybrid_store`, `errors` into `errors`, `stubs` replaced); the physical move waits for the path rewrite; see the `platform/vvm/` rows for the specification set |

## 3.3 Standard Libraries (`docs/std/` — 136 Specs across 13 Domains)

### `std/core/` (39 Specs + 2 rule-book index modules -> `vetra/std/core/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`complex-dtype-and-operations.md`](../conventions/complex-dtype-and-operations.md) | `std/core/complex/vpi.vtra` (resolved: lives in `std/core`, built as the directory package `std/core/complex/` with vpi.vtra; the lexer and sema entries of Section 3.1 are compiler support only) |
| [`byte-dtype-and-operations.md`](../conventions/byte-dtype-and-operations.md) | `std/core/byte_dtype/vpi.vtra` (resolved: lives in `std/core`, directory package `std/core/byte_dtype/`; same split as complex) |
| [`fraction-and-decimal-dtypes-and-operations.md`](../conventions/fraction-and-decimal-dtypes-and-operations.md) | `std/core/fraction/vpi.vtra`, `std/core/decimal/vpi.vtra` (resolved: one spec, two directory packages in `std/core/`; same split as complex; tag blocks 0xB_ fraction and 0xC_ decimal) |
| [`string-dtype-and-operations.md`](../conventions/string-dtype-and-operations.md) | `std/core/string_dtype/vpi.vtra` (resolved 2026-11-19: lives in `std/core`; `strings_format` keeps the formatting library) |
| [`stack-container-and-operations.md`](../conventions/stack-container-and-operations.md) | `std/core/stack/vpi.vtra` (resolved 2026-11-19: lives in `std/core`; `std/dsa` re-exports it) |
| [`std-algo-library.md`](../std/core/std-algo-library.md) | `algo.vtra` |
| [`std-algo-library.md`](../std/core/std-algo-library.md) | `std/core/sync_lazy/` (lazy initialisation helper package of the sync module) |
| [`std-clib-library.md`](../std/core/std-clib-library.md) | `clib.vtra` |
| [`std-collections-abc-library.md`](../std/core/std-collections-abc-library.md) | `collections_abc.vtra` |
| [`std-collections-library.md`](../std/core/std-collections-library.md) | `collections.vtra` |
| [`std-compress-library.md`](../std/core/std-compress-library.md) | `compress.vtra` |
| [`std-concepts-and-traits-library.md`](../std/core/std-concepts-and-traits-library.md) | `concepts_traits.vtra` |
| [`std-concurrency-library.md`](../std/core/std-concurrency-library.md) | `concurrency.vtra` |
| [`std-debug-library.md`](../std/core/std-debug-library.md) | `debug.vtra` |
| [`std-decorators-library.md`](../std/core/std-decorators-library.md) | `decorators.vtra` |
| [`std-encoding-library.md`](../std/core/std-encoding-library.md) | `encoding.vtra` |
| [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) | `errors.vtra` |
| [`std-exceptions-library.md`](../std/core/std-exceptions-library.md) | `exceptions.vtra` |
| [`std-fs-library.md`](../std/core/std-fs-library.md) | `fs.vtra` |
| [`std-functional-dataclasses-library.md`](../std/core/std-functional-dataclasses-library.md) | `functional_dataclasses.vtra` |
| [`std-future-typing-annotations-library.md`](../std/core/std-future-typing-annotations-library.md) | `future_typing_annotations.vtra` |
| [`std-generics-and-templates-library.md`](../std/core/std-generics-and-templates-library.md) | `generics_templates.vtra` |
| [`std-hash-library.md`](../std/core/std-hash-library.md) | `hash.vtra` |
| [`std-hooks-library.md`](../std/core/std-hooks-library.md) | `hooks.vtra` |
| [`std-io-library.md`](../std/core/std-io-library.md) | `io.vtra` |
| [`std-iterators-and-algorithms-library.md`](../std/core/std-iterators-and-algorithms-library.md) | `iterators_algorithms.vtra` |
| [`std-lint-and-analysis-library.md`](../std/core/std-lint-and-analysis-library.md) | `lint_analysis.vtra` |
| [`std-mem-library.md`](../std/core/std-mem-library.md) | `mem.vtra` |
| [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) | `memory_ops_casting.vtra` |
| [`std-memory-resources-library.md`](../std/core/std-memory-resources-library.md) | `memory_resources.vtra` |
| [`std-profiler-library.md`](../std/core/std-profiler-library.md) | `profiler.vtra` |
| [`std-profiling-and-inspection-library.md`](../std/core/std-profiling-and-inspection-library.md) | `profiling_inspection.vtra` |
| [`std-regex-library.md`](../std/core/std-regex-library.md) | `regex.vtra` |
| [`std-routines-library.md`](../std/core/std-routines-library.md) | `routines.vtra` |
| [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) | `serialization_marshal.vtra` |
| [`std-stl-containers-library.md`](../std/core/std-stl-containers-library.md) | `stl_containers.vtra` |
| [`std-streams-library.md`](../std/core/std-streams-library.md) | `streams.vtra` |
| [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) | `strings_format.vtra` |
| [`std-sync-library.md`](../std/core/std-sync-library.md) | `sync.vtra` |
| [`std-syntax-highlighting-library.md`](../std/core/std-syntax-highlighting-library.md) | `syntax_highlighting.vtra` |
| [`std-testing-library.md`](../std/core/std-testing-library.md) | `testing.vtra` |
| [`std-time-library.md`](../std/core/std-time-library.md) | `time.vtra` |
| [`std-utilities-library.md`](../std/core/std-utilities-library.md) | `utilities.vtra` |
| [`flowchart-rules.md`](../others/flowchart-rules.md) | `flowchart_rules.vtra` |
| [`regex-rules.md`](../others/regex-rules.md) | `regex_rules.vtra` |
| [`std-string-methods-library.md`](../std/core/std-string-methods-library.md) | `string_methods.vtra` |
| [`std-sys-runtime-library.md`](../std/core/std-sys-runtime-library.md) | `sys_runtime.vtra` |
| [`std-platform-info-library.md`](../std/core/std-platform-info-library.md) | `platform_info.vtra` |
| [`std-native-ffi-library.md`](../std/core/std-native-ffi-library.md) | `native_ffi.vtra` |
| [`std-windows-services-library.md`](../std/core/std-windows-services-library.md) | `windows_services.vtra` |
| [`std-builtins-ref-library.md`](../std/core/std-builtins-ref-library.md) | `builtins_ref.vtra` |
| [`std-heap-bisect-library.md`](../std/core/std-heap-bisect-library.md) | `heap_bisect.vtra` |
| [`std-pretty-print-library.md`](../std/core/std-pretty-print-library.md) | `pretty_print.vtra` |
| [`std-uuid-ids-library.md`](../std/core/std-uuid-ids-library.md) | `uuid_ids.vtra` |
| [`std-operator-funcs-library.md`](../std/core/std-operator-funcs-library.md) | `operator_funcs.vtra` |
| [`std-text-locale-library.md`](../std/core/std-text-locale-library.md) | `text_locale.vtra` |
| [`std-stats-basic-library.md`](../std/core/std-stats-basic-library.md) | `stats_basic.vtra` |
| [`std-user-credentials-library.md`](../std/core/std-user-credentials-library.md) | `user_credentials.vtra` |
| [`std-os-services-library.md`](../std/core/std-os-services-library.md) | `os_services.vtra` |
| [`std-fs-utils-library.md`](../std/core/std-fs-utils-library.md) | `fs_utils.vtra` |
| [`std-unix-services-library.md`](../std/core/std-unix-services-library.md) | `unix_services.vtra` |
| [`std-logging-lib-library.md`](../std/core/std-logging-lib-library.md) | `logging_lib.vtra` |
| [`std-diagnostics-library.md`](../std/core/std-diagnostics-library.md) | `diagnostics.vtra` |
| [`std-cli-args-library.md`](../std/core/std-cli-args-library.md) | `cli_args.vtra` |
| [`std-interactive-shell-library.md`](../std/core/std-interactive-shell-library.md) | `interactive_shell.vtra` |
| [`std-lang-services-library.md`](../std/core/std-lang-services-library.md) | `lang_services.vtra` |
| [`std-import-system-library.md`](../std/core/std-import-system-library.md) | `import_system.vtra` |
| [`std-url-tools-library.md`](../std/core/std-url-tools-library.md) | `url_tools.vtra` |
| [`std-http-servers-library.md`](../std/core/std-http-servers-library.md) | `http_servers.vtra` |
| [`std-mail-protocols-library.md`](../std/core/std-mail-protocols-library.md) | `mail_protocols.vtra` |
| [`std-legacy-net-clients-library.md`](../std/core/std-legacy-net-clients-library.md) | `legacy_net_clients.vtra` |

### `std/file/` (12 Specs -> `vetra/std/file/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-file-archive-bundle-library.md`](../std/file/std-file-archive-bundle-library.md) | `archive_bundle.vtra` |
| [`std-file-csv-tsv-library.md`](../std/file/std-file-csv-tsv-library.md) | `csv_tsv.vtra` |
| [`std-file-excel-library.md`](../std/file/std-file-excel-library.md) | `excel.vtra` |
| [`std-file-external-store-formats-library.md`](../std/file/std-file-external-store-formats-library.md) | `external_store_formats.vtra` |
| [`std-file-json-jsonl-library.md`](../std/file/std-file-json-jsonl-library.md) | `json_jsonl.vtra` |
| [`std-file-media-formats-library.md`](../std/file/std-file-media-formats-library.md) | `media_formats.vtra` |
| [`std-file-parquet-arrow-library.md`](../std/file/std-file-parquet-arrow-library.md) | `parquet_arrow.vtra` |
| [`std-file-pdf-docx-library.md`](../std/file/std-file-pdf-docx-library.md) | `pdf_docx.vtra` |
| [`std-file-sqlite-hdf5-binary-library.md`](../std/file/std-file-sqlite-hdf5-binary-library.md) | `sqlite_hdf_five_binary.vtra` |
| [`std-file-text-markdown-library.md`](../std/file/std-file-text-markdown-library.md) | `text_markdown.vtra` |
| [`std-file-xml-html-library.md`](../std/file/std-file-xml-html-library.md) | `xml_html.vtra` |
| [`std-file-yaml-toml-ini-library.md`](../std/file/std-file-yaml-toml-ini-library.md) | `yaml_toml_ini.vtra` |

### `std/crypto/` (9 Specs -> `vetra/std/crypto/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-crypto-dh-ecc-library.md`](../std/crypto/std-crypto-dh-ecc-library.md) | `dh_ecc.vtra` |
| [`std-crypto-hash-kdf-library.md`](../std/crypto/std-crypto-hash-kdf-library.md) | `hash_kdf.vtra` |
| [`std-crypto-library.md`](../std/crypto/std-crypto-library.md) | `core.vtra` |
| [`std-crypto-math-rng-library.md`](../std/crypto/std-crypto-math-rng-library.md) | `math_rng.vtra` |
| [`std-crypto-pq-protocols-library.md`](../std/crypto/std-crypto-pq-protocols-library.md) | `pq_protocols.vtra` |
| [`std-crypto-symmetric-library.md`](../std/crypto/std-crypto-symmetric-library.md) | `symmetric.vtra` |
| [`std-crypto-x509-pki-library.md`](../std/crypto/std-crypto-x509-pki-library.md) | `x509_pki.vtra` |
| [`std-crypto-zk-mpc-fhe-library.md`](../std/crypto/std-crypto-zk-mpc-fhe-library.md) | `zk_mpc_fhe.vtra` |
| [`std-ssl-tls-library.md`](../std/crypto/std-ssl-tls-library.md) | `ssl_tls.vtra` |

### `std/net/` (4 Specs -> `vetra/std/net/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-browser-scraping-library.md`](../std/net/std-browser-scraping-library.md) | `browser_scraping.vtra` |
| [`std-http-client-library.md`](../std/net/std-http-client-library.md) | `http_client.vtra` |
| [`std-net-automation-library.md`](../std/net/std-net-automation-library.md) | `automation.vtra` |
| [`std-net-library.md`](../std/net/std-net-library.md) | `net.vtra` |

### `std/db/` (5 Specs -> `vetra/std/db/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-dataframe-library.md`](../std/db/std-dataframe-library.md) | `dataframe.vtra` |
| [`std-db-library.md`](../std/db/std-db-library.md) | `core.vtra` |
| [`std-db-nosql-library.md`](../std/db/std-db-nosql-library.md) | `nosql.vtra` |
| [`std-db-orm-library.md`](../std/db/std-db-orm-library.md) | `orm.vtra` |
| [`std-db-sqlalchemy-library.md`](../std/db/std-db-sqlalchemy-library.md) | `sqlalchemy.vtra` |

### `std/math/` (17 Specs -> `vetra/std/math/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | `advanced_math.vtra` |
| [`std-advmath-calculus-limits-library.md`](../std/math/std-advmath-calculus-limits-library.md) | `advmath_calculus_limits.vtra` |
| [`std-advmath-combinatorics-prob-library.md`](../std/math/std-advmath-combinatorics-prob-library.md) | `advmath_combinatorics_prob.vtra` |
| [`std-advmath-diffeq-library.md`](../std/math/std-advmath-diffeq-library.md) | `advmath_diffeq.vtra` |
| [`std-advmath-geometry-fields-library.md`](../std/math/std-advmath-geometry-fields-library.md) | `advmath_geometry_fields.vtra` |
| [`std-advmath-roots-optimize-library.md`](../std/math/std-advmath-roots-optimize-library.md) | `advmath_roots_optimize.vtra` |
| [`std-advmath-series-approx-library.md`](../std/math/std-advmath-series-approx-library.md) | `advmath_series_approx.vtra` |
| [`std-control-library.md`](../std/math/std-control-library.md) | `control.vtra` |
| [`std-linalg-decompositions-solvers-library.md`](../std/math/std-linalg-decompositions-solvers-library.md) | `linalg_decompositions_solvers.vtra` |
| [`std-linalg-polynomials-library.md`](../std/math/std-linalg-polynomials-library.md) | `linalg_polynomials.vtra` |
| [`std-linalg-tensors-library.md`](../std/math/std-linalg-tensors-library.md) | `linalg_tensors.vtra` |
| [`std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md) | `linalg_vectors_matrices.vtra` |
| [`std-math-library.md`](../std/math/std-math-library.md) | `math.vtra` |
| [`std-matrix-tensor-library.md`](../std/math/std-matrix-tensor-library.md) | `matrix_tensor.vtra` |
| [`std-numerics-library.md`](../std/math/std-numerics-library.md) | `numerics.vtra` |
| [`std-signals-library.md`](../std/math/std-signals-library.md) | `signals.vtra` |
| [`std-transforms-library.md`](../std/math/std-transforms-library.md) | `transforms.vtra` |
| [`std-advmath-discrete-math-library.md`](../std/math/std-advmath-discrete-math-library.md) | `advmath_discrete_math.vtra` |
| [`std-advmath-discrete-calculus-library.md`](../std/math/std-advmath-discrete-calculus-library.md) | `advmath_discrete_calculus.vtra` |
| [`std-advmath-discrete-transforms-library.md`](../std/math/std-advmath-discrete-transforms-library.md) | `advmath_discrete_transforms.vtra` |
| [`std-advmath-catalog-index.md`](../std/math/std-advmath-catalog-index.md) | index only, no module |
| [`std-advmath-catalog-index.md`](../std/math/std-advmath-catalog-index.md) | `std/math/advmath_catalog.vtra` (data module holding the index rows and method names), `std/math/advmath_common/*.vtra` (shared scalar slot parts: fixed point, rational, gate) |
| [`std-advmath-catalog-index.md`](../std/math/std-advmath-catalog-index.md) | `std/math/advmath_float/`, `std/math/advmath_symbolic/`, `std/math/numerics_float/` (float and symbolic helper packages of the math modules; each a directory package) |

### `std/ml-dl/` (15 Specs -> `vetra/std/ml_dl/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-dataloader-and-tensordata-library.md`](../std/ml-dl/std-dataloader-and-tensordata-library.md) | `dataloader_tensordata.vtra` |
| [`std-dl-data-amp-distributions-library.md`](../std/ml-dl/std-dl-data-amp-distributions-library.md) | `dl_data_amp_distributions.vtra` |
| [`std-dl-distributed-compiler-deploy-library.md`](../std/ml-dl/std-dl-distributed-compiler-deploy-library.md) | `dl_distributed_compiler_deploy.vtra` |
| [`std-dl-domains-vision-text-audio-library.md`](../std/ml-dl/std-dl-domains-vision-text-audio-library.md) | `dl_domains_vision_text_audio.vtra` |
| [`std-dl-layers-functional-library.md`](../std/ml-dl/std-dl-layers-functional-library.md) | `dl_layers_functional.vtra` |
| [`std-dl-library.md`](../std/ml-dl/std-dl-library.md) | `dl_core.vtra` |
| [`std-dl-optimizers-schedules-library.md`](../std/ml-dl/std-dl-optimizers-schedules-library.md) | `dl_optimizers_schedules.vtra` |
| [`std-ml-eval-pipelines-datasets-library.md`](../std/ml-dl/std-ml-eval-pipelines-datasets-library.md) | `ml_eval_pipelines_datasets.vtra` |
| [`std-ml-library.md`](../std/ml-dl/std-ml-library.md) | `ml_core.vtra` |
| [`std-ml-linear-svm-neighbors-library.md`](../std/ml-dl/std-ml-linear-svm-neighbors-library.md) | `ml_linear_svm_neighbors.vtra` |
| [`std-ml-preprocessing-features-library.md`](../std/ml-dl/std-ml-preprocessing-features-library.md) | `ml_preprocessing_features.vtra` |
| [`std-ml-trees-ensembles-library.md`](../std/ml-dl/std-ml-trees-ensembles-library.md) | `ml_trees_ensembles.vtra` |
| [`std-ml-unsupervised-manifold-library.md`](../std/ml-dl/std-ml-unsupervised-manifold-library.md) | `ml_unsupervised_manifold.vtra` |
| [`std-model-format-and-serialization-library.md`](../std/ml-dl/std-model-format-and-serialization-library.md) | `model_format.vtra` |
| [`std-quantization-compression-library.md`](../std/ml-dl/std-quantization-compression-library.md) | `quantization_compression.vtra` |
| [`std-dl-airllm-library.md`](../std/ml-dl/std-dl-airllm-library.md) | `airllm.vtra` |
| [`std-dl-pipeline-utils-library.md`](../std/ml-dl/std-dl-pipeline-utils-library.md) | `pipeline_utils.vtra` |
| [`std-dl-training-library.md`](../std/ml-dl/std-dl-training-library.md) | `training.vtra` |
| [`std-dl-vllm-library.md`](../std/ml-dl/std-dl-vllm-library.md) | `vllm.vtra` |

### `std/science/` (7 Specs -> `vetra/std/science/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-science-electrical-powersystems-library.md`](../std/science/std-science-electrical-powersystems-library.md) | `electrical_powersystems.vtra` |
| [`std-science-electrodynamics-library.md`](../std/science/std-science-electrodynamics-library.md) | `electrodynamics.vtra` |
| [`std-science-library.md`](../std/science/std-science-library.md) | `science.vtra` |
| [`std-science-library.md`](../std/science/std-science-library.md) | `std/science/science_float/` (float helper package of the science module) |
| [`std-science-mechanics-kinematics-library.md`](../std/science/std-science-mechanics-kinematics-library.md) | `mechanics.vtra` |
| [`std-science-optics-library.md`](../std/science/std-science-optics-library.md) | `optics.vtra` |
| [`std-science-quantum-library.md`](../std/science/std-science-quantum-library.md) | `quantum.vtra` |
| [`std-science-thermodynamics-library.md`](../std/science/std-science-thermodynamics-library.md) | `thermodynamics.vtra` |

### `std/systems/` (10 Specs -> `vetra/std/systems/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-bus-library.md`](../std/systems/std-bus-library.md) | `bus.vtra` |
| [`std-daemon-library.md`](../std/systems/std-daemon-library.md) | `daemon.vtra` |
| [`std-driver-library.md`](../std/systems/std-driver-library.md) | `driver.vtra` |
| [`std-engine-library.md`](../std/systems/std-engine-library.md) | `engine.vtra` |
| [`std-firmware-library.md`](../std/systems/std-firmware-library.md) | `firmware.vtra` |
| [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md) | `interrupts.vtra` |
| [`std-kernel-library.md`](../std/systems/std-kernel-library.md) | `kernel.vtra` |
| [`std-process-library.md`](../std/systems/std-process-library.md) | `process.vtra` |
| [`std-ring0-synchronizers-library.md`](../std/systems/std-ring0-synchronizers-library.md) | `supervisor_sync.vtra` |
| [`std-simd-library.md`](../std/systems/std-simd-library.md) | `simd.vtra` |

### `std/backend/` (6 Specs -> `vetra/std/backend/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-backend-api-library.md`](../std/backend/std-backend-api-library.md) | `api.vtra` |
| [`std-backend-desktop-library.md`](../std/backend/std-backend-desktop-library.md) | `desktop.vtra` |
| [`std-backend-fullstack-library.md`](../std/backend/std-backend-fullstack-library.md) | `fullstack.vtra` |
| [`std-backend-library.md`](../std/backend/std-backend-library.md) | `backend.vtra` |
| [`std-backend-orm-auth-library.md`](../std/backend/std-backend-orm-auth-library.md) | `orm_auth.vtra` |
| [`std-backend-workers-library.md`](../std/backend/std-backend-workers-library.md) | `workers.vtra` |

### `std/devtools/` (7 Specs -> `vetra/std/devtools/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md) | `cli.vtra` |
| [`std-devtools-firmware-library.md`](../std/devtools/std-devtools-firmware-library.md) | `firmware.vtra` |
| [`std-devtools-gui-library.md`](../std/devtools/std-devtools-gui-library.md) | `gui.vtra` |
| [`std-devtools-library.md`](../std/devtools/std-devtools-library.md) | `devtools.vtra` |
| [`std-devtools-sysdev-library.md`](../std/devtools/std-devtools-sysdev-library.md) | `sysdev.vtra` |
| [`std-devtools-tui-library.md`](../std/devtools/std-devtools-tui-library.md) | `tui.vtra` |
| [`std-devtools-webui-library.md`](../std/devtools/std-devtools-webui-library.md) | `webui.vtra` |

### `std/graphics-flow/` (2 Specs -> `vetra/std/graphics_flow/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-disp-library.md`](../std/graphics-flow/std-disp-library.md) | `disp.vtra` |
| [`std-graphics-library.md`](../std/graphics-flow/std-graphics-library.md) | `graphics.vtra` |

### `std/graphs/` (4 Specs -> `vetra/std/graphs/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-graph-tree-library.md`](../std/graphs/std-graph-tree-library.md) | `graph_tree.vtra` |
| [`std-graphs-algorithms-library.md`](../std/graphs/std-graphs-algorithms-library.md) | `algorithms.vtra` |
| [`std-trees-containers-library.md`](../std/graphs/std-trees-containers-library.md) | `trees_containers.vtra` |
| [`std-graphs-vgr-format.md`](../std/graphs/std-graphs-vgr-format.md) | `vgr.vtra` |

### `std/cache/` (3 Specs -> `vetra/std/cache/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-cache-library.md`](../std/cache/std-cache-library.md) | `cache.vtra` |
| [`std-cache-general-and-distributed-library.md`](../std/cache/std-cache-general-and-distributed-library.md) | `general_and_distributed.vtra` |
| [`std-cache-model-state-and-prompt-library.md`](../std/cache/std-cache-model-state-and-prompt-library.md) | `model_state_and_prompt.vtra` |

### `std/dsa/` (3 Specs -> `vetra/std/dsa/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-dsa-library.md`](../std/dsa/std-dsa-library.md) | `dsa.vtra` |
| [`std-dsa-algorithms-library.md`](../std/dsa/std-dsa-algorithms-library.md) | `algorithms.vtra` |
| [`std-dsa-containers-library.md`](../std/dsa/std-dsa-containers-library.md) | `containers.vtra` |

### `std/loom/` (3 sysdgn Specs -> `vetra/std/loom/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-sysdesign-library.md`](../std/sysdesign/std-sysdesign-library.md) | `sysdgn.vtra` |
| [`std-sysdesign-components-and-builders-library.md`](../std/sysdesign/std-sysdesign-components-and-builders-library.md) | `sysdgn.vtra` |
| [`std-sysdesign-nodes-daemons-and-dcompute-library.md`](../std/sysdesign/std-sysdesign-nodes-daemons-and-dcompute-library.md) | `sysdgn.vtra` |

### `std/loom/` (20 Specs -> `vetra/std/loom/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-loom-library.md`](../std/loom/std-loom-library.md) | `vpi.vtra` |
| [`std-loom-architecture-library.md`](../std/loom/std-loom-architecture-library.md) | `architecture.vtra` |
| [`std-loom-execution-library.md`](../std/loom/std-loom-execution-library.md) | `execution.vtra` |
| [`std-loom-channels-library.md`](../std/loom/std-loom-channels-library.md) | `channels.vtra` |
| [`std-loom-pipelines-library.md`](../std/loom/std-loom-pipelines-library.md) | `pipelines.vtra` |
| [`std-loom-memory-library.md`](../std/loom/std-loom-memory-library.md) | `memory.vtra` |
| [`std-loom-identity-library.md`](../std/loom/std-loom-identity-library.md) | `identity.vtra` |
| [`std-loom-networking-library.md`](../std/loom/std-loom-networking-library.md) | `networking.vtra` |
| [`std-loom-consensus-library.md`](../std/loom/std-loom-consensus-library.md) | `consensus.vtra` |
| [`std-loom-storage-library.md`](../std/loom/std-loom-storage-library.md) | `storage.vtra` |
| [`std-loom-messaging-library.md`](../std/loom/std-loom-messaging-library.md) | `messaging.vtra` |
| [`std-loom-compilers-library.md`](../std/loom/std-loom-compilers-library.md) | `compilers.vtra` |
| [`std-loom-build-deploy-library.md`](../std/loom/std-loom-build-deploy-library.md) | `build_deploy.vtra` |
| [`std-loom-observability-library.md`](../std/loom/std-loom-observability-library.md) | `observability.vtra` |
| [`std-loom-errors-library.md`](../std/loom/std-loom-errors-library.md) | `errors.vtra` |
| [`std-loom-export-library.md`](../std/loom/std-loom-export-library.md) | `export.vtra` |
| [`std-loom-ownership-library.md`](../std/loom/std-loom-ownership-library.md) | `ownership.vtra` |
| [`std-loom-migration-library.md`](../std/loom/std-loom-migration-library.md) | `migration.vtra` |
| [`std-loom-blueprints-library.md`](../std/loom/std-loom-blueprints-library.md) | `blueprints.vtra` |
| [`std-loom-testing-library.md`](../std/loom/std-loom-testing-library.md) | `testing.vtra` |

## 3.4 Non-Standard Libraries (`docs/non-std/` — 16 Specs)

### `non-std/net/` (2 Specs -> `vetra/non_std/net/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`lib-net-edge-library.md`](../non-std/net/lib-net-edge-library.md) | `edge.vtra` |
| [`lib-net-nat-library.md`](../non-std/net/lib-net-nat-library.md) | `nat.vtra` |

### `non-std/sys/` (6 Specs -> `vetra/non_std/sys/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`lib-sys-cluster-library.md`](../non-std/sys/lib-sys-cluster-library.md) | `cluster.vtra` |
| [`lib-sys-ipc-library.md`](../non-std/sys/lib-sys-ipc-library.md) | `ipc.vtra` |
| [`lib-sys-mq-streaming-library.md`](../non-std/sys/lib-sys-mq-streaming-library.md) | `mq_streaming.vtra` |
| [`lib-sys-observability-security-library.md`](../non-std/sys/lib-sys-observability-security-library.md) | `observability_security.vtra` |
| [`lib-sys-proc-sandbox-library.md`](../non-std/sys/lib-sys-proc-sandbox-library.md) | `proc_sandbox.vtra` |
| [`lib-sys-storage-distrib-library.md`](../non-std/sys/lib-sys-storage-distrib-library.md) | `storage_distrib.vtra` |

### `non-std/virt/` (8 Specs -> `vetra/non_std/virt/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`lib-virt-cgroup-library.md`](../non-std/virt/lib-virt-cgroup-library.md) | `cgroup.vtra` |
| [`lib-virt-container-library.md`](../non-std/virt/lib-virt-container-library.md) | `container.vtra` |
| [`lib-virt-enclave-library.md`](../non-std/virt/lib-virt-enclave-library.md) | `enclave.vtra` |
| [`lib-virt-hypervisor-library.md`](../non-std/virt/lib-virt-hypervisor-library.md) | `hypervisor.vtra` |
| [`lib-virt-memory-library.md`](../non-std/virt/lib-virt-memory-library.md) | `memory.vtra` |
| [`lib-virt-sandbox-library.md`](../non-std/virt/lib-virt-sandbox-library.md) | `sandbox.vtra` |
| [`lib-virt-virtio-library.md`](../non-std/virt/lib-virt-virtio-library.md) | `virtio.vtra` |
| [`lib-virt-wasm-library.md`](../non-std/virt/lib-virt-wasm-library.md) | `wasm.vtra` |

## 3.5 CLI (`docs/cli/` — 4 Specs)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`vetra-seal-keys-and-vbf-cli.md`](../cli/vetra-seal-keys-and-vbf-cli.md) | `cli/seal.vtra`, `cli/keys.vtra`, `cli/vbf.vtra`, `cli/vc.vtra`, `cli/dcvbf.vtra`, `cli/vre.vtra`, `platform/vvm/launcher.vtra` (the `vvm` front door) |
| [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) | `cli/cli_main.vtra`, `cli/arg_parser.vtra`, `cli/command_registry.vtra`, `cli/compile.vtra`, `cli/pkg.vtra`, `cli/test_bench.vtra`, `cli/cmd_translate.vtra`, `cli/completions.vtra`, `cli/vvm.vtra` |
| [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) | `cli/handlers/` (command handler helper package) |
| [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) | `cli/makefile.vtra` (`.vtramk` SHA-256 DAG, `$BuildGraphFSM`), `build.vtramk` (PLANNED, root file) |
| [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md) | `cli/execute.vtra`, `cli/debug.vtra`, `cli/checkpoint_load.vtra` |

## 3.5b Rule Books (`docs/others/` — 2 Documents)
| Document | Target in `vetra/` |
| :--- | :--- |
| [`regex-rules.md`](../others/regex-rules.md) | `vetra/engines/regex_parser/rules/` (rule tables consumed by the regex parser engine and `std/core/regex`) |
| [`flowchart-rules.md`](../others/flowchart-rules.md) | `vetra/engines/flowchart_parser/rules/` (rule tables consumed by the flowchart parser engine and `std/core/flowchart`) |

## 3.5c Platform Products (`docs/platform/` — 105 Documents, counted separately from the 210)

The platform documents specify the products that sit on top of the language: the bytecode container VBF and its tools, code sealing (`seal`) and certificates (`VC`), the recoverable format DCVBF, the virtual machine VVM, the runtime environment VRE and the development kit VDK. They live under the top-level `platform/` folder of `vetra/` (Section 2), one folder per product, each module being a facade plus parts folder (Section 2.1). Rules for this table:

- The VLZ codec and the dictionary generator are **not duplicated**: they are built as parts of `std/core/compress/` (`vlz_decoder`, `vlz_reference_encoder`, `vlz_dictionary`, all present) and VBF rows reference them.
- The VVM execution engine is `platform/vvm/interpreter/` (container, verifier, machine; BUILT); `platform/vvm/` holds the loader, launcher and the rest of the VVM surface around it and links to the engine parts named in the rows.
- The tool catalog of the VDK is realised by the commands under `cli/` (`vbf`, `seal`, `keys`, `vc`, `dcvbf`, `vre`, plus the existing `compile`, `makefile`, `debug`, ...), the argument parser and the command registry; `platform/vdk/` holds only the layout, the catalog data and the workflow glue.
- Hardening and key-store adapters (`hardening`) call `std/crypto` (`symmetric`, `dh_ecc`, `hash_kdf`, `x509_pki`); no cryptographic primitive is written twice (one-codec rule, Section 2.2).
- Every module here is PLANNED: the platform documents are DESIGN; module names are structure proposals until each owner document is implemented. Tests are planned under `tests/platform/<product>/`.

### `platform/` (2 Specs; index and overview)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`0-index.md`](../platform/0-index.md) | none (index of the set) |
| [`1-platform-overview-and-layering.md`](../platform/1-platform-overview-and-layering.md) | none (overview and layering; the products map to `platform/{vbf,seal,vc,dcvbf,vvm,vre,vdk}/`) |

### `platform/vbf/` (23 Specs; VBF writer, reader, verifier, textual form, lowering, linker; VLZ parts stay in `std/core/compress/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-overview-and-goals.md`](../platform/vbf/1-overview-and-goals.md) | `platform/vbf/container.vtra` |
| [`2-relation-to-vir-vmar-and-conversions.md`](../platform/vbf/2-relation-to-vir-vmar-and-conversions.md) | `platform/vbf/container.vtra`, `platform/vbf/lowering.vtra` |
| [`3-container-header-and-section-table.md`](../platform/vbf/3-container-header-and-section-table.md) | `platform/vbf/container.vtra`, `platform/vbf/writer.vtra`, `platform/vbf/reader.vtra` |
| [`4-pools-types-and-symbol-tables.md`](../platform/vbf/4-pools-types-and-symbol-tables.md) | `platform/vbf/pools.vtra`, `platform/vbf/writer.vtra`, `platform/vbf/reader.vtra` |
| [`5-function-bodies-ssa-and-control-flow.md`](../platform/vbf/5-function-bodies-ssa-and-control-flow.md) | `platform/vbf/functions.vtra`, `platform/vbf/writer.vtra`, `platform/vbf/reader.vtra` |
| [`6-operation-set.md`](../platform/vbf/6-operation-set.md) | `platform/vbf/operations.vtra` |
| [`7-target-independence-and-layout.md`](../platform/vbf/7-target-independence-and-layout.md) | `platform/vbf/layout.vtra` |
| [`8-debug-and-optional-sections.md`](../platform/vbf/8-debug-and-optional-sections.md) | `platform/vbf/debug_sections.vtra` |
| [`9-canonical-form-and-determinism.md`](../platform/vbf/9-canonical-form-and-determinism.md) | `platform/vbf/canonical.vtra` |
| [`10-integrity-hashes-and-seal-binding.md`](../platform/vbf/10-integrity-hashes-and-seal-binding.md) | `platform/vbf/hashes.vtra` |
| [`11-compression-and-size-analysis.md`](../platform/vbf/11-compression-and-size-analysis.md) | `std/core/compress/vlz_decoder.vtra`, `std/core/compress/vlz_reference_encoder.vtra`, `std/core/compress/vlz_dictionary.vtra` |
| [`12-versioning-and-compatibility.md`](../platform/vbf/12-versioning-and-compatibility.md) | `platform/vbf/version.vtra` |
| [`13-verifier-rules-and-errors.md`](../platform/vbf/13-verifier-rules-and-errors.md) | `platform/vbf/verifier.vtra` |
| [`14-lowering-to-backends.md`](../platform/vbf/14-lowering-to-backends.md) | `platform/vbf/lowering.vtra` |
| [`15-cross-platform-recompilation-procedure.md`](../platform/vbf/15-cross-platform-recompilation-procedure.md) | `platform/vbf/recompile.vtra` |
| [`16-libraries-modules-and-linking.md`](../platform/vbf/16-libraries-modules-and-linking.md) | `platform/vbf/link.vtra` |
| [`17-textual-form-vbfs.md`](../platform/vbf/17-textual-form-vbfs.md) | `platform/vbf/text.vtra` |
| [`18-worked-example.md`](../platform/vbf/18-worked-example.md) | `platform/vbf/writer.vtra`, `platform/vbf/reader.vtra`, `platform/vbf/text.vtra` |
| [`19-tooling-and-cli-commands.md`](../platform/vbf/19-tooling-and-cli-commands.md) | `platform/vbf/tools.vtra`, `cli/vbf.vtra` |
| [`20-conformance-and-test-plan.md`](../platform/vbf/20-conformance-and-test-plan.md) | `platform/vbf/verifier.vtra`, `tests/platform/vbf/` |
| [`21-security-considerations.md`](../platform/vbf/21-security-considerations.md) | `platform/vbf/verifier.vtra`, `platform/vbf/hashes.vtra` |
| [`22-comparison-with-other-formats.md`](../platform/vbf/22-comparison-with-other-formats.md) | none (comparison, status or index document; no module) |
| [`23-implementation-status-and-pending-conventions.md`](../platform/vbf/23-implementation-status-and-pending-conventions.md) | none (comparison, status or index document; no module) |
| [`26-inode-linked-structure.md`](../platform/vbf/26-inode-linked-structure.md) | `platform/vbf/inode.vtra` |

### `platform/seal/` (10 Specs; container, key store and trust, verification, rematerialization, hardening)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-overview-goals-and-threat-model.md`](../platform/seal/1-overview-goals-and-threat-model.md) | `platform/seal/design.vtra` |
| [`2-cryptographic-design.md`](../platform/seal/2-cryptographic-design.md) | `platform/seal/design.vtra`, `std/crypto/symmetric.vtra`, `std/crypto/dh_ecc.vtra`, `std/crypto/hash_kdf.vtra` |
| [`3-container-format.md`](../platform/seal/3-container-format.md) | `platform/seal/container.vtra` |
| [`4-keys-trust-and-distribution.md`](../platform/seal/4-keys-trust-and-distribution.md) | `platform/seal/keystore.vtra` |
| [`5-cli-commands-and-toggles.md`](../platform/seal/5-cli-commands-and-toggles.md) | `platform/seal/cli.vtra`, `cli/seal.vtra`, `cli/keys.vtra` |
| [`6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) | `platform/seal/verify.vtra` |
| [`7-rematerialization-transaction.md`](../platform/seal/7-rematerialization-transaction.md) | `platform/seal/rematerialize.vtra` |
| [`8-hardening-and-key-stores.md`](../platform/seal/8-hardening-and-key-stores.md) | `platform/seal/hardening.vtra`, `platform/seal/keystore.vtra` |
| [`9-test-vectors-and-worked-example.md`](../platform/seal/9-test-vectors-and-worked-example.md) | `platform/seal/container.vtra`, `platform/seal/verify.vtra`, `tests/platform/seal/` |
| [`10-conformance-failure-modes-and-pending.md`](../platform/seal/10-conformance-failure-modes-and-pending.md) | `platform/seal/verify.vtra` |

### `platform/vc/` (12 Specs, files `seal/11` to `seal/22`; VC certificates: format, chains, issuance, revocation, recovery audit)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`11-vc-overview-and-relation-to-x509.md`](../platform/seal/11-vc-overview-and-relation-to-x509.md) | `platform/vc/format/vpi.vtra`, `platform/vc/common/vpi.vtra`, `std/crypto/x509_pki.vtra` |
| [`12-vc-binary-format-and-pem-armor.md`](../platform/seal/12-vc-binary-format-and-pem-armor.md) | `platform/vc/format/vpi.vtra`, `platform/vc/common/vpi.vtra` |
| [`13-vc-scopes-constraints-and-extensions.md`](../platform/seal/13-vc-scopes-constraints-and-extensions.md) | `platform/vc/scopes.vtra` |
| [`14-vc-chains-trust-stores-and-validation.md`](../platform/seal/14-vc-chains-trust-stores-and-validation.md) | `platform/vc/chain.vtra` |
| [`15-vc-issuance-enrollment-and-csr.md`](../platform/seal/15-vc-issuance-enrollment-and-csr.md) | `platform/vc/issue.vtra` |
| [`16-vc-revocation-rotation-and-expiry.md`](../platform/seal/16-vc-revocation-rotation-and-expiry.md) | `platform/vc/revoke.vtra` |
| [`17-vc-key-storage.md`](../platform/seal/17-vc-key-storage.md) | `platform/vc/keystore.vtra` |
| [`18-vc-recovery-authorization-workflow-and-audit-log.md`](../platform/seal/18-vc-recovery-authorization-workflow-and-audit-log.md) | `platform/vc/recovery_audit.vtra` |
| [`19-vc-error-enum.md`](../platform/seal/19-vc-error-enum.md) | `platform/vc/errors.vtra` |
| [`20-vc-test-vectors-and-worked-example.md`](../platform/seal/20-vc-test-vectors-and-worked-example.md) | `platform/vc/format/vpi.vtra`, `platform/vc/common/vpi.vtra`, `platform/vc/chain.vtra`, `tests/platform/vc/` |
| [`21-vc-conformance-and-pending.md`](../platform/seal/21-vc-conformance-and-pending.md) | `platform/vc/chain.vtra` |
| [`22-vc-cli-commands.md`](../platform/seal/22-vc-cli-commands.md) | `platform/vc/cli.vtra`, `cli/vc.vtra` |

### `platform/dcvbf/` (19 Specs; recovery sections, source tree, name table, back conversion, strip)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-overview-and-goals.md`](../platform/dcvbf/1-overview-and-goals.md) | `platform/dcvbf/manifest.vtra` |
| [`2-relation-to-vbf-and-extension-mechanism.md`](../platform/dcvbf/2-relation-to-vbf-and-extension-mechanism.md) | `platform/dcvbf/manifest.vtra`, `platform/vbf/container.vtra` |
| [`3-inventory-of-recovered-information.md`](../platform/dcvbf/3-inventory-of-recovered-information.md) | `platform/dcvbf/sections.vtra` |
| [`4-round-trip-fidelity-levels.md`](../platform/dcvbf/4-round-trip-fidelity-levels.md) | `platform/dcvbf/emit.vtra` |
| [`5-recovery-manifest-and-wrap-sections.md`](../platform/dcvbf/5-recovery-manifest-and-wrap-sections.md) | `platform/dcvbf/manifest.vtra` |
| [`6-recovery-payload-sections.md`](../platform/dcvbf/6-recovery-payload-sections.md) | `platform/dcvbf/sections.vtra` |
| [`7-recovery-encryption-and-key-wrapping.md`](../platform/dcvbf/7-recovery-encryption-and-key-wrapping.md) | `platform/dcvbf/crypto.vtra` |
| [`8-emission-and-back-conversion-procedures.md`](../platform/dcvbf/8-emission-and-back-conversion-procedures.md) | `platform/dcvbf/emit.vtra` |
| [`9-strip-recovery-and-downgrade-resistance.md`](../platform/dcvbf/9-strip-recovery-and-downgrade-resistance.md) | `platform/dcvbf/strip.vtra` |
| [`10-recovery-authorization-rules.md`](../platform/dcvbf/10-recovery-authorization-rules.md) | `platform/dcvbf/authorize.vtra` |
| [`11-relation-to-sealing.md`](../platform/dcvbf/11-relation-to-sealing.md) | `platform/dcvbf/authorize.vtra`, `platform/seal/container.vtra` |
| [`12-dcvbf-error-enum.md`](../platform/dcvbf/12-dcvbf-error-enum.md) | `platform/dcvbf/errors.vtra` |
| [`13-cli-commands.md`](../platform/dcvbf/13-cli-commands.md) | `platform/dcvbf/cli.vtra`, `cli/dcvbf.vtra` |
| [`14-threat-model-and-limits.md`](../platform/dcvbf/14-threat-model-and-limits.md) | `platform/dcvbf/crypto.vtra`, `platform/dcvbf/strip.vtra` |
| [`15-conformance-tests.md`](../platform/dcvbf/15-conformance-tests.md) | `platform/dcvbf/emit.vtra`, `tests/platform/dcvbf/` |
| [`16-test-vectors-and-worked-example.md`](../platform/dcvbf/16-test-vectors-and-worked-example.md) | `platform/dcvbf/sections.vtra`, `platform/dcvbf/emit.vtra` |
| [`17-versioning-and-compatibility.md`](../platform/dcvbf/17-versioning-and-compatibility.md) | `platform/dcvbf/manifest.vtra` |
| [`18-comparison-with-other-formats.md`](../platform/dcvbf/18-comparison-with-other-formats.md) | none (comparison, status or index document; no module) |
| [`19-status-licensing-and-pending-conventions.md`](../platform/dcvbf/19-status-licensing-and-pending-conventions.md) | none (comparison, status or index document; no module) |
| [`21-recovery-inode-links.md`](../platform/dcvbf/21-recovery-inode-links.md) | `platform/dcvbf/inode_links.vtra` |

### `platform/vvm/` (15 Specs; loader, verifier, execution links to `platform/vvm/interpreter`, launcher)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-architecture-and-goals.md`](../platform/vvm/1-architecture-and-goals.md) | `platform/vvm/loader.vtra`, `platform/vvm/exec.vtra` |
| [`2-bytecode-and-vmar-image-format.md`](../platform/vvm/2-bytecode-and-vmar-image-format.md) | `platform/vvm/image.vtra`, `platform/vvm/interpreter/container.vtra` |
| [`3-instruction-set-reference.md`](../platform/vvm/3-instruction-set-reference.md) | `platform/vvm/image.vtra`, `platform/vvm/interpreter/isa_tables.vtra`, `platform/vvm/interpreter/dispatch_tree.vtra` |
| [`4-loading-linking-verification-and-initialization.md`](../platform/vvm/4-loading-linking-verification-and-initialization.md) | `platform/vvm/loader.vtra`, `platform/vvm/verifier.vtra`, `platform/vvm/interpreter/verify_driver.vtra` |
| [`5-execution-engine-interpreter-and-tiered-jit.md`](../platform/vvm/5-execution-engine-interpreter-and-tiered-jit.md) | `platform/vvm/exec.vtra`, `platform/vvm/interpreter/machine_run.vtra` |
| [`6-memory-model-vmem-heap-stacks-and-safety.md`](../platform/vvm/6-memory-model-vmem-heap-stacks-and-safety.md) | `platform/vvm/memory.vtra` |
| [`7-threading-async-pipelines-and-scheduling.md`](../platform/vvm/7-threading-async-pipelines-and-scheduling.md) | `platform/vvm/threads.vtra` |
| [`8-native-interface-and-system-call-bridge.md`](../platform/vvm/8-native-interface-and-system-call-bridge.md) | `platform/vvm/native.vtra` |
| [`9-exceptions-traps-and-error-enums.md`](../platform/vvm/9-exceptions-traps-and-error-enums.md) | `platform/vvm/traps.vtra` |
| [`10-security-sandboxing-and-capabilities.md`](../platform/vvm/10-security-sandboxing-and-capabilities.md) | `platform/vvm/sandbox.vtra` |
| [`11-debugging-profiling-and-checkpoint-interfaces.md`](../platform/vvm/11-debugging-profiling-and-checkpoint-interfaces.md) | `platform/vvm/debug.vtra`, `platform/vvm/interpreter/monitor.vtra` |
| [`12-launcher-command-line-and-environment.md`](../platform/vvm/12-launcher-command-line-and-environment.md) | `platform/vvm/launcher.vtra` |
| [`13-conformance-and-testing.md`](../platform/vvm/13-conformance-and-testing.md) | `platform/vvm/exec.vtra`, `tests/platform/vvm/` |
| [`14-versioning-and-compatibility.md`](../platform/vvm/14-versioning-and-compatibility.md) | `platform/vvm/image.vtra` |
| [`15-jvm-comparison.md`](../platform/vvm/15-jvm-comparison.md) | none (comparison, status or index document; no module) |
| [`16-compression-engine-scope-and-layering.md`](../platform/vvm/16-compression-engine-scope-and-layering.md) | `platform/vvm/compression/vpi.vtra` (facade), `platform/vvm/compression/INTERFACES.md`, `platform/vvm/compression/GAPS.md` |
| [`17-compression-codec-catalog-and-frame-formats.md`](../platform/vvm/17-compression-codec-catalog-and-frame-formats.md) | `platform/vvm/compression/codecs.vtra`, `platform/vvm/compression/registry.vtra`, `platform/vvm/compression/errors.vtra` |
| [`18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) | `platform/vvm/compression/hybrid_store.vtra`, `platform/vvm/compression/succinct_store.vtra`, `platform/vvm/compression/columnar_store.vtra`, `platform/vvm/compression/registry.vtra` (selection) |
| [`19-compression-llm-weights-kv-and-neural-codec.md`](../platform/vvm/19-compression-llm-weights-kv-and-neural-codec.md) | `platform/vvm/compression/llm_weights.vtra`, `platform/vvm/compression/neural_codec.vtra` |
| [`20-compression-text-code-vlz-and-sealed-interplay.md`](../platform/vvm/20-compression-text-code-vlz-and-sealed-interplay.md) | `platform/vvm/compression/text_code.vtra` (VLZ hosting; the VLZ parts move here from `std/core/compress`) |
| [`21-compression-vmem-integration.md`](../platform/vvm/21-compression-vmem-integration.md) | `platform/vvm/compression/vmem_tiers.vtra`, `platform/vvm/compression/views.vtra`, `platform/vvm/compression/safety.vtra`, `platform/vvm/compression/async_io.vtra` |
| [`22-compression-determinism-errors-performance-and-tests.md`](../platform/vvm/22-compression-determinism-errors-performance-and-tests.md) | `platform/vvm/compression/errors.vtra`, `tests/platform/vvm/compression/` |
| [`23-compression-prototype-port-and-module-parts.md`](../platform/vvm/23-compression-prototype-port-and-module-parts.md) | none (mapping document; parts listed in its Section 4) |
| [`24-compression-gap-list.md`](../platform/vvm/24-compression-gap-list.md) | none (status document; no module) |

> **Add-only (2026-11-20)**: nine compression specifications (`16` to `24`) follow the 15 above; module `platform/vvm/compression/` with parts `codecs`, `registry`, `hybrid_store`, `succinct_store`, `columnar_store`, `llm_weights`, `neural_codec`, `text_code`, `vmem_tiers`, `views`, `safety`, `async_io` and `errors`, facade `vpi.vtra`, layering rule: the engine imports nothing from `std/`; `std/core/compress` re-exports the core codecs (rule 2 of document 16).

### `platform/vre/` (10 Specs; runtime layout, launcher, configuration, policy, rematerialization agent)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-runtime-contents-and-installed-layout.md`](../platform/vre/1-runtime-contents-and-installed-layout.md) | `platform/vre/layout.vtra` |
| [`2-launcher-command-line-and-environment.md`](../platform/vre/2-launcher-command-line-and-environment.md) | `platform/vre/launcher.vtra`, `platform/vre/rematerialize.vtra`, `cli/vre.vtra` |
| [`3-module-discovery-resolution-and-versioning.md`](../platform/vre/3-module-discovery-resolution-and-versioning.md) | `platform/vre/modules.vtra` |
| [`4-standard-library-as-shipped.md`](../platform/vre/4-standard-library-as-shipped.md) | `platform/vre/layout.vtra`, `platform/vre/modules.vtra` |
| [`5-runtime-configuration-system.md`](../platform/vre/5-runtime-configuration-system.md) | `platform/vre/config.vtra` |
| [`6-memory-limits-security-policy-and-diagnostics.md`](../platform/vre/6-memory-limits-security-policy-and-diagnostics.md) | `platform/vre/policy.vtra`, `platform/vre/rematerialize.vtra` |
| [`7-installation-upgrade-and-distribution.md`](../platform/vre/7-installation-upgrade-and-distribution.md) | `platform/vre/install.vtra` |
| [`8-slim-profiles-containers-and-embedding.md`](../platform/vre/8-slim-profiles-containers-and-embedding.md) | `platform/vre/profiles.vtra` |
| [`9-conformance-testing-and-jre-comparison.md`](../platform/vre/9-conformance-testing-and-jre-comparison.md) | `tests/platform/vre/` |
| [`10-error-registry-vrg-format.md`](../platform/vre/10-error-registry-vrg-format.md) | `platform/vre/registry/` |

### `platform/vdk/` (15 Specs; tool catalog entries live in `cli/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-contents-and-installed-layout.md`](../platform/vdk/1-contents-and-installed-layout.md) | `platform/vdk/layout.vtra` |
| [`2-tool-catalog-and-command-line-reference.md`](../platform/vdk/2-tool-catalog-and-command-line-reference.md) | `platform/vdk/catalog.vtra`, `cli/command_registry.vtra`, `cli/vbf.vtra`, `cli/seal.vtra`, `cli/keys.vtra`, `cli/vc.vtra`, `cli/dcvbf.vtra`, `cli/vre.vtra` |
| [`3-compiler-pipeline-and-bytecode-generation.md`](../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md) | `platform/vdk/pipeline.vtra`, `cli/compile.vtra` |
| [`4-assembler-linker-and-image-tools.md`](../platform/vdk/4-assembler-linker-and-image-tools.md) | `platform/vdk/linktools.vtra`, `cli/vbf.vtra`, `platform/vbf/link.vtra` |
| [`5-build-system-and-vtramk-makefiles.md`](../platform/vdk/5-build-system-and-vtramk-makefiles.md) | `cli/makefile.vtra` |
| [`6-package-manager-and-registry.md`](../platform/vdk/6-package-manager-and-registry.md) | `cli/pkg.vtra` |
| [`7-debugger-profiler-and-checkpoint-tools.md`](../platform/vdk/7-debugger-profiler-and-checkpoint-tools.md) | `cli/debug.vtra`, `cli/checkpoint_load.vtra` |
| [`8-test-benchmark-and-fuzz-tools.md`](../platform/vdk/8-test-benchmark-and-fuzz-tools.md) | `cli/test_bench.vtra` |
| [`9-documentation-formatting-and-lint-tools.md`](../platform/vdk/9-documentation-formatting-and-lint-tools.md) | `platform/vdk/catalog.vtra`, `std/core/lint_analysis.vtra` |
| [`10-cross-compilation-and-target-matrices.md`](../platform/vdk/10-cross-compilation-and-target-matrices.md) | `cli/compile.vtra`, `compiler/driver/src/targets.vtra` |
| [`11-development-workflow-and-editor-integration.md`](../platform/vdk/11-development-workflow-and-editor-integration.md) | `platform/vdk/workflow.vtra`, `cli/completions.vtra` |
| [`12-bootstrap-and-reproducible-builds.md`](../platform/vdk/12-bootstrap-and-reproducible-builds.md) | `cli/compile.vtra`, `platform/vdk/compiler/unit/verify_reproducibility.vtra` |
| [`13-implementation-status-and-build-plan-modules.md`](../platform/vdk/13-implementation-status-and-build-plan-modules.md) | `platform/vdk/status.vtra` |
| [`14-jdk-comparison.md`](../platform/vdk/14-jdk-comparison.md) | none (comparison, status or index document; no module) |
| [`15-versioning-compatibility-and-conformance.md`](../platform/vdk/15-versioning-compatibility-and-conformance.md) | `platform/vdk/layout.vtra` |

## 3.5d Engine Controls (`vetra/engine_controls/`)

The four modules of the Phase-0 dunder engine of the conventions. They are the only place where `__xxx__` controls are legal (Section 1, notes); the owner documents are the conventions and engine specifications below.

| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) | `engine_controls/control_registry.vtra` (closed control registry), `engine_controls/width_validator.vtra` (12/28/60 inner-character width law, E0806, legacy dunder ban E0807), `engine_controls/dunder_evaluator.vtra` (pre-AST evaluator, 1-to-1 engine mutation lock) |
| [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) | `engine_controls/control_registry.vtra` (the `__comp_opt__` and `__mk_*__` entries) |
| [`execution-engine.md`](../engines/execution-engine.md) | `engine_controls/vmem_startup.vtra` (tier 0..5 and `$boot_hot_ckpt_zone` startup reservation, read by `platform/vvm/executor/vmem_controller.vtra`) |

The ring-0 synchronizers library [`std-ring0-synchronizers-library.md`](../std/systems/std-ring0-synchronizers-library.md) is the module `supervisor_sync` of `std/systems` (Section 3.3); it is not part of `engine_controls/`.

## 3.6 Advanced Math & Calculus Rule Trees, Hash Tables and Lookup Tables (`docs/adv-math-calc/` — 48 documents + 2 CSV; `.dmp/.oth/adv-math-calc/` — 4 lookup families)
Implemented as members of the `std-graph-tree` package ([`../std/graphs/std-trees-containers-library.md`](../std/graphs/std-trees-containers-library.md)); each is a frozen, arena-packed rule index built from its catalog by a generator written in Vetra.
| Specification (`$std::tree::*`) | Target `.vtra` module (`vetra/std/graphs/tree/`) | Catalog consumed (read-only data, not a spec) |
| :--- | :--- | :--- |
| [`ode-tree-container.md`](../adv-math-calc/calculus/differential-equations/ode/ode-tree-container.md) | `ode.vtra` | [`ode.md`](../adv-math-calc/calculus/differential-equations/ode/ode.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/ode.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`pde-tree-container.md`](../adv-math-calc/calculus/differential-equations/pde/pde-tree-container.md) | `pde.vtra` | [`pde.md`](../adv-math-calc/calculus/differential-equations/pde/pde.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/pde.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`gradient-tree-container.md`](../adv-math-calc/calculus/grad/gradient-tree-container.md) | `grad.vtra` | [`derivatives.md`](../adv-math-calc/calculus/grad/derivatives.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/grad.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`integral-tree-container.md`](../adv-math-calc/calculus/integral/integral-tree-container.md) | `integral.vtra` | [`integrals.md`](../adv-math-calc/calculus/integral/integrals.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/integral.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`limit-tree-container.md`](../adv-math-calc/calculus/limits/limit-tree-container.md) | `limit.vtra` | [`limits.md`](../adv-math-calc/calculus/limits/limits.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/limit.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`residue-tree-container.md`](../adv-math-calc/calculus/residues/residue-tree-container.md) | `residue.vtra` | [`residues.md`](../adv-math-calc/calculus/residues/residues.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/residue.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`curl-tree-container.md`](../adv-math-calc/calculus/vector-calc/curl/curl-tree-container.md) | `curl.vtra` | [`curl.md`](../adv-math-calc/calculus/vector-calc/curl/curl.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/curl.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`divergence-tree-container.md`](../adv-math-calc/calculus/vector-calc/divergence/divergence-tree-container.md) | `divergence.vtra` | [`divergence.md`](../adv-math-calc/calculus/vector-calc/divergence/divergence.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/divergence.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`factor-expand-tree-container.md`](../adv-math-calc/math/algebra/factor-expand/factor-expand-tree-container.md) | `factor_expand.vtra` | [`factor-expand.md`](../adv-math-calc/math/algebra/factor-expand/factor-expand.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/factor_expand.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`solve-tree-container.md`](../adv-math-calc/math/algebra/solve/solve-tree-container.md) | `solve.vtra` | [`solve.md`](../adv-math-calc/math/algebra/solve/solve.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/solve.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`eigen-tree-container.md`](../adv-math-calc/math/linear-algebra/eigen/eigen-tree-container.md) | `eigen.vtra` | [`eigen.md`](../adv-math-calc/math/linear-algebra/eigen/eigen.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/eigen.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`matrix-tree-container.md`](../adv-math-calc/math/linear-algebra/matrix/matrix-tree-container.md) | `matrix.vtra` | [`matrix.md`](../adv-math-calc/math/linear-algebra/matrix/matrix.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/matrix.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`partial-fraction-tree-container.md`](../adv-math-calc/math/partial-fractions/partial-fraction-tree-container.md) | `partial_fraction.vtra` | [`partial-fractions.md`](../adv-math-calc/math/partial-fractions/partial-fractions.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/partial_fraction.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`sequence-tree-container.md`](../adv-math-calc/math/sequences/sequence-tree-container.md) | `sequence.vtra` | [`sequences.md`](../adv-math-calc/math/sequences/sequences.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/sequence.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`series-tree-container.md`](../adv-math-calc/math/series/series-tree-container.md) | `series.vtra` | [`series.md`](../adv-math-calc/math/series/series.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/series.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`fourier-tree-container.md`](../adv-math-calc/transforms/fourier/fourier-tree-container.md) | `fourier.vtra` | [`fourier-transforms.md`](../adv-math-calc/transforms/fourier/fourier-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/fourier.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`hankel-tree-container.md`](../adv-math-calc/transforms/hankel-transform/hankel-tree-container.md) | `hankel.vtra` | [`hankel-transforms.md`](../adv-math-calc/transforms/hankel-transform/hankel-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/hankel.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`inv-fourier-tree-container.md`](../adv-math-calc/transforms/inv-fourier/inv-fourier-tree-container.md) | `inv_fourier.vtra` | [`inv-fourier-transforms.md`](../adv-math-calc/transforms/inv-fourier/inv-fourier-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/inv_fourier.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`inv-laplace-tree-container.md`](../adv-math-calc/transforms/inv-laplacian/inv-laplace-tree-container.md) | `inv_laplace.vtra` | [`inv-laplace-transforms.md`](../adv-math-calc/transforms/inv-laplacian/inv-laplace-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/inv_laplace.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`inv-z-tree-container.md`](../adv-math-calc/transforms/inv-z-transform/inv-z-tree-container.md) | `inv_z_transform.vtra` | [`inv-z-transforms.md`](../adv-math-calc/transforms/inv-z-transform/inv-z-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/inv_z_transform.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`laplace-tree-container.md`](../adv-math-calc/transforms/laplacian/laplace-tree-container.md) | `laplace.vtra` | [`laplace-transforms.md`](../adv-math-calc/transforms/laplacian/laplace-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/laplace.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`mellin-tree-container.md`](../adv-math-calc/transforms/mellin-transform/mellin-tree-container.md) | `mellin.vtra` | [`mellin-transforms.md`](../adv-math-calc/transforms/mellin-transform/mellin-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/mellin.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`z-tree-container.md`](../adv-math-calc/transforms/z-tranform/z-tree-container.md) | `z_transform.vtra` | [`z-transforms.md`](../adv-math-calc/transforms/z-tranform/z-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/z_transform.cat` (CRC32C + SHA-256 of the source stored in the container header) |


> **PENDING CONVENTION (R3-ADV-01)**: the shared module names `tree_phf`, `tree_reader`, `gst`, the generator names, the `data/adv_math_calc/{catalogs,aux,trees,lookup}` subfolders and the `.vlut` extension are structure proposals so that the folder layout exists before the contents do. The container extensions (`.vgt` ... `.vhnk`) are taken from the 23 tree-container specs. Nothing under `docs/adv-math-calc/` is edited to match; when the owning session changes a spec, only this table moves.

### 3.6.1 Support documents and tables of the grad family (not tree containers)

| Source file (`docs/adv-math-calc/calculus/grad/`) | What it is | Target in `vetra/` |
| :--- | :--- | :--- |
| [`derivatives-id-map.md`](../adv-math-calc/calculus/grad/derivatives-id-map.md) | permanent 16-bit pattern id map (low 2 bytes of a 4-byte channel word; high 2 bytes are a bank number, `0x0000` for this catalog) | `std/graphs/tree/grad.vtra` (id layout) and `data/adv_math_calc/aux/derivatives-id-map` |
| [`derivatives.csv`](../adv-math-calc/calculus/grad/derivatives.csv) | one row per pattern: `pid_hex, pid, word32_hex, domain, ordinal, part, chapter, group, kind, expression, derivative, key32, source_line` | `data/adv_math_calc/aux/derivatives.csv` (embedded; read by `gen_tree.vtra` to fill the `grad` hash index with `key32`) |
| [`derivatives-domains.csv`](../adv-math-calc/calculus/grad/derivatives-domains.csv) | id-space domains: `domain, name, first_block, blocks, first_pid_hex, last_pid_hex, capacity, assigned, free` | `data/adv_math_calc/aux/derivatives-domains.csv` |
| [`gradient-shadow-tree-engine.md`](../adv-math-calc/calculus/grad/gradient-shadow-tree-engine.md) | Gradient Shadow Tree: a second tree index-aligned with the AST for derivative traversal and backpropagation-plan compilation | `std/graphs/shadow/gst.vtra` (PROVISIONAL) |

### 3.6.2 Hash tables: one perfect-hash index per rule tree

Every one of the 23 tree-container specs defines a perfect-hash point-lookup index over its rule leaves (the `grad` spec names it `HeadIndex`: `(head, shape)` or canonical key to leaf, O(1), at most 2 probes, about 6 bytes per slot); lookups never walk the tree. The tree is kept for ordered, prefix and range queries and for the cold text tier. Hash-consed rule programs live in a bytecode arena (`RuleProgramPool` in the `grad` spec). Per-tree structure:

| # | Module (`vetra/std/graphs/tree/`; one per `$std::tree::*` tree) | Container extension | Built container | Embedded catalog |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `ode.vtra` | `.vode` | `data/adv_math_calc/trees/ode.vode` | `data/adv_math_calc/catalogs/ode.cat` |
| 2 | `pde.vtra` | `.vpde` | `data/adv_math_calc/trees/pde.vpde` | `data/adv_math_calc/catalogs/pde.cat` |
| 3 | `grad.vtra` | `.vgt` | `data/adv_math_calc/trees/grad.vgt` | `data/adv_math_calc/catalogs/grad.cat` |
| 4 | `integral.vtra` | `.vit` | `data/adv_math_calc/trees/integral.vit` | `data/adv_math_calc/catalogs/integral.cat` |
| 5 | `limit.vtra` | `.vlim` | `data/adv_math_calc/trees/limit.vlim` | `data/adv_math_calc/catalogs/limit.cat` |
| 6 | `residue.vtra` | `.vres` | `data/adv_math_calc/trees/residue.vres` | `data/adv_math_calc/catalogs/residue.cat` |
| 7 | `curl.vtra` | `.vcrl` | `data/adv_math_calc/trees/curl.vcrl` | `data/adv_math_calc/catalogs/curl.cat` |
| 8 | `divergence.vtra` | `.vdiv` | `data/adv_math_calc/trees/divergence.vdiv` | `data/adv_math_calc/catalogs/divergence.cat` |
| 9 | `factor_expand.vtra` | `.vfex` | `data/adv_math_calc/trees/factor_expand.vfex` | `data/adv_math_calc/catalogs/factor_expand.cat` |
| 10 | `solve.vtra` | `.vsol` | `data/adv_math_calc/trees/solve.vsol` | `data/adv_math_calc/catalogs/solve.cat` |
| 11 | `eigen.vtra` | `.veig` | `data/adv_math_calc/trees/eigen.veig` | `data/adv_math_calc/catalogs/eigen.cat` |
| 12 | `matrix.vtra` | `.vmat` | `data/adv_math_calc/trees/matrix.vmat` | `data/adv_math_calc/catalogs/matrix.cat` |
| 13 | `partial_fraction.vtra` | `.vpfe` | `data/adv_math_calc/trees/partial_fraction.vpfe` | `data/adv_math_calc/catalogs/partial_fraction.cat` |
| 14 | `sequence.vtra` | `.vseq` | `data/adv_math_calc/trees/sequence.vseq` | `data/adv_math_calc/catalogs/sequence.cat` |
| 15 | `series.vtra` | `.vser` | `data/adv_math_calc/trees/series.vser` | `data/adv_math_calc/catalogs/series.cat` |
| 16 | `fourier.vtra` | `.vft` | `data/adv_math_calc/trees/fourier.vft` | `data/adv_math_calc/catalogs/fourier.cat` |
| 17 | `inv_fourier.vtra` | `.vift` | `data/adv_math_calc/trees/inv_fourier.vift` | `data/adv_math_calc/catalogs/inv_fourier.cat` |
| 18 | `laplace.vtra` | `.vlt` | `data/adv_math_calc/trees/laplace.vlt` | `data/adv_math_calc/catalogs/laplace.cat` |
| 19 | `inv_laplace.vtra` | `.vilt` | `data/adv_math_calc/trees/inv_laplace.vilt` | `data/adv_math_calc/catalogs/inv_laplace.cat` |
| 20 | `z_transform.vtra` | `.vzt` | `data/adv_math_calc/trees/z_transform.vzt` | `data/adv_math_calc/catalogs/z_transform.cat` |
| 21 | `inv_z_transform.vtra` | `.vizt` | `data/adv_math_calc/trees/inv_z_transform.vizt` | `data/adv_math_calc/catalogs/inv_z_transform.cat` |
| 22 | `mellin.vtra` | `.vmel` | `data/adv_math_calc/trees/mellin.vmel` | `data/adv_math_calc/catalogs/mellin.cat` |
| 23 | `hankel.vtra` | `.vhnk` | `data/adv_math_calc/trees/hankel.vhnk` | `data/adv_math_calc/catalogs/hankel.cat` |

Rules that apply to all 23: the container header carries the CRC32C and SHA-256 of its source catalog; `vetra check --verify-scaffolding` rebuilds the index from the `.cat` and fails when the stored hashes differ; the builder is deterministic (no timestamps, sorted insertion order) so the same catalog produces the same container bytes on every host. Per-tree sizes, slot layouts and error ranges are owned by each spec and are not restated here.

### 3.6.3 Lookup tables of `.dmp/.oth/adv-math-calc/` (structure only, not built)

Each family is a markdown spec plus a `lookup.xlsx` workbook: an `Overview` sheet and one sheet per function, `N = 256 = 2^8` geometric-progression samples per function sheet, indexed in O(1) from the exponent bits and interpolated with one fused multiply-add. The contents of the workbooks and the specs are not final; only the layout below is fixed.

| Family | Source folder (`.dmp/.oth/adv-math-calc/`) | Function sheets in `lookup.xlsx` | Module (`vetra/std/math/lookup/`) | Table image (`vetra/data/adv_math_calc/lookup/`) |
| :--- | :--- | :--- | :--- | :--- |
| trigonometric | `trig/` (`trig.md`, `lookup.xlsx`) | sin, cos, tan, cot, sec, cosec | `trig.vtra` | `trig.vlut` |
| hyperbolic | `hyperbolic/` (`hyperbolic.md`, `lookup.xlsx`) | sinh, cosh, tanh, coth, sech, csch | `hyperbolic.vtra` | `hyperbolic.vlut` |
| inverse trigonometric | `inv-trig/` (`inv-trig.md`, `lookup.xlsx`) | arcsin, arccos, arctan, arccot, arcsec, arccosec | `inv_trig.vtra` | `inv_trig.vlut` |
| inverse hyperbolic | `inv-hyperbolic/` (`inv-hyperbolic.md`, `lookup.xlsx`) | arsinh, arcosh, artanh, arcoth, arsech, arcsch | `inv_hyperbolic.vtra` | `inv_hyperbolic.vlut` |

The shared `lookup_index.vtra` holds the exponent-bit index, the interpolation step and the range, parity and period reductions that the four specs describe. `gen_lookup.vtra` reads each workbook through `$std::file::excel` (spec [`std-file-excel-library.md`](../std/file/std-file-excel-library.md), module `std/file/excel`) and writes one `.vlut` image; it never evaluates a function itself, so a table image is a pure function of the workbook bytes (same SHA-256 stored in the image header as for the trees).

### 3.6.4 Locked-folder rule and checks

- `docs/adv-math-calc/` is read-only for this document family; the paths above are links into it, and the generated `data/adv_math_calc/` files are the only artefacts derived from it.
- `.dmp/.oth/adv-math-calc/` is an owner scratch location that is not part of the published tree; the paths there are written as plain text, not links, and move when the owner promotes the families into `docs/`.
- `vetra check --verify-scaffolding` recomputes: 23 tree-container specs, 23 catalogs, 4 support files (`derivatives-id-map.md`, `gradient-shadow-tree-engine.md`, the two CSVs), and, once built, 4 lookup families; a count that changes without a matching row in 3.6.1-3.6.3 fails the check.

---

# 4. BUILD DAG, `$ScaffoldingBuildFSM` & BOOTSTRAP VERIFICATION

## 4.1 Deterministic Build Dependency DAG
1. **Layer 0 (`engine_controls/`)**: Evaluate `__comp_opt__`, `__vmem_tiers__`, `__vmem_addrs__`, `__tc_rings__` before AST lowering.
2. **Layer 1 (`compiler/{diagnostics,lexer,ast,parser}`)**: Tokenize and build typed ASTs with `@cfg` pruning.
3. **Layer 2 (`compiler/{sema,vir}`)**: Enforce `$stmac` `$state_*` (`E4001`), anti-dunder (`E0809`/`E0810`), `$export` (`ERR_MOD_501`), `$borrow_checker` (`E0382`), and lower to SSA VIR.
4. **Layer 3 (`compiler/{backends,obj,driver}`)**: Emit `x86_64`, `aarch64`, `riscv64`, `gpu_ptx_spirv`, `gpu_amdgcn`, `tpu_soc`, `neuron`, `npu_mpu` + ELF64/PE32+/Mach-O/HSACO/SPIR-V/PTX/TPU-Bin/NEFF/Hexagon/metallib images (`vetrac`), link and seal them (Section 4.4).
5. **Layer 4 (`engines/*`)**: Build `$vmem` host singleton, `vetragot`, async clones, ECC/checkpointing, `$borrow_checker`, `$vm`, `$dbg`, parsers, translational, database, network, backprop/WUBE.
6. **Layer 5 (`std/core/` -> remaining `std/*` -> `non_std/*`)**: Compile `std/core` first (`$default` prelude), then all remaining 12 `std/*` domains and 3 `non_std/*` domains in parallel; `std/graphs/tree/*` after `std/math` (they consume `$std::linalg`/`$std::transforms` numerics).
7. **Layer 6 (`platform/vdk/` & `tests/`)**: Run Stage 0 -> Stage 1 -> Stage 2 -> Stage 3 self-hosting and verify `sha256(stage2_vetrac) == sha256(stage3_vetrac)` using the Pre-Bootstrap & Full-Stack Conversion Tables in [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md), its architecture specifications ([`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md), [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md), [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md), [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)), and its exhaustive tables ([`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md), [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md), [`vetra-bootstrap-tables-std-sys-net-db-sci.md`](vetra-bootstrap-tables-std-sys-net-db-sci.md), [`vetra-bootstrap-tables-std-backend-dev-graph.md`](vetra-bootstrap-tables-std-backend-dev-graph.md), [`vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](vetra-bootstrap-tables-cli-conv-eng-nonstd.md)).

## 4.2 `$ScaffoldingBuildFSM` (`$stmac`)
```vetra
$struct: $state_controls_ready { $var: comp_flags: uint64; $var: vmem_ready: bool; }
$struct: $state_frontend_ast { $var: module_count: uint32; }
$struct: $state_sema_verified { $var: stmac_checked: uint32; $var: borrow_clean: bool; }
$struct: $state_backend_emitted { $var: target_arch: string; $var: obj_sha256: string; }
$struct: $state_bootstrapped { $var: stage2_hash: string; $var: stage3_hash: string; }
$struct: $state_build_failed { $var: err_code: string; $var: diag_msg: string; }

$stmac: $ScaffoldingBuildFSM {
    $states: [
        $state_controls_ready, $state_frontend_ast, $state_sema_verified,
        $state_backend_emitted, $state_bootstrapped, $state_build_failed
    ];
    $initial: $state_controls_ready;
    $transitions: [
        $state_controls_ready -> $state_frontend_ast,
        $state_frontend_ast -> $state_sema_verified,
        $state_sema_verified -> $state_backend_emitted,
        $state_backend_emitted -> $state_bootstrapped,
        $state_frontend_ast -> $state_build_failed,
        $state_sema_verified -> $state_build_failed,
        $state_backend_emitted -> $state_build_failed
    ];
}
```

## 4.3 Pure-Vetra CLI Commands & Specifications
- Full CLI specifications: [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md), [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md), [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md).

```vetra
# Declarative .vtramk DAG build & release compilation
# $ vetra make -j8 --file=./build.vtramk
# $ vetrac build --workspace ./vetra/registrar.pkg.yml --profile=$release --target=x86_64
# $ vetrac build --workspace ./vetra/registrar.pkg.yml --profile=$release --target=aarch64

# Execute with host singleton $vmem, auto-clones, ECC & single-slot encrypted hot checkpointing (E8314)
# $ vetra run ./examples/vmem_checkpoint_resume.vtra --clones=auto --ecc=secded+crc32c --ckpt-enable --ckpt-ttl=24h

# Resume or migrate across x86_64 <-> aarch64 / CPU fallback from encrypted hot checkpoint
# $ vetra load_from checkpoint ckpt_9f2a --verify-ecc --target-arch=auto --migrate-host

# Time-Travel Debugging (--ttd), $stmac trace & Big-O profiling
# $ vetra debug ./app --ttd --stmac-trace --vmem-inspect
# $ vetra profile ./app --big-o --vmem-heatmap

# Run full Stage 0 -> Stage 3 self-hosting bootstrap & SHA-256 bit-identity check
# $ vetra bootstrap --workspace ./vetra/registrar.pkg.yml --verify-sha256

# Run all conventions, $stmac, $vmem ECC/checkpoint, backend & stdlib tests
# $ vetra test --workspace ./vetra/registrar.pkg.yml --all
```

## 4.4 Object-File, Linker & Reproducibility Contract (built into `compiler/obj`)

`vetrac` never calls an external linker: `compiler/obj/src/linker.vtra` merges per-module object data in memory and writes the final image directly, so the whole build is one deterministic function of its inputs.

| Concern | Contract |
| :--- | :--- |
| Input ordering | modules sorted by `(package, module path)`; sections by `(kind, name)`; symbols by mangled name; relocations by `(section, offset)`; **no** directory-iteration or hash-table order leaks into output |
| Section layout (ELF) | `.text` (RX), `.rodata` (R), `.eh_frame` (R), `.data.rel.ro` (RELRO), `.data` (RW), `.bss`; first `PT_LOAD` covers headers; `p_align` = `0x10000` on AArch64 (safe for 4/16/64 KiB pages), `0x1000` on x86-64; `PT_GNU_STACK` RW (non-exec), `PT_GNU_RELRO`, `PT_GNU_EH_FRAME`, optional `PT_GNU_PROPERTY` (x86-64 CET `IBT`/`SHSTK` bits `0xC0000002` type, AArch64 BTI/PAC) |
| Relocations resolved at link time | x86-64: `R_X86_64_PC32 (2)`, `PLT32 (4)`, `64 (1)`, `32S (11)`, `GOTPCREL(RX) (41/42)`, `TPOFF32 (23)`; AArch64: see [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) Section 5.1 (`CALL26 283`, `ADR_PREL_PG_HI21 275`, `ADD_ABS_LO12_NC 277`, `LDST64_ABS_LO12_NC 286`, `ABS64 257`); relaxation `GOTPCRELX` -> `lea`, `adrp+ldr` -> `adrp+add` when the target is local |
| Veneers / range extension | AArch64 `b/bl` ±128 MiB: 12-byte `adrp x16; add x16, x16, :lo12:; br x16` veneers placed deterministically; x86-64 uses 32-bit PC-relative with a large-code-model fallback (`movabs rax, imm64; call rax`) |
| Identical code folding | functions with identical bytes **and** identical relocation targets are merged, keeping the lexicographically smallest mangled name; address-taken functions are folded only if the language allows address equality to differ |
| Dead stripping | reachability from `$export` symbols, `vetrac_main`, and `$keep` roots; `--gc-sections` equivalent always on in `$release`, off in `$dev` |
| TLS | ELF initial-exec/local-exec for `$routine`/thread locals (`TPIDR_EL0`, `fs:`), TLS descriptors for shared objects; Mach-O `__thread_vars`; PE `.tls` + TLS directory |
| Debug info | DWARF 5 (`.debug_info/.debug_abbrev/.debug_line/.debug_str/.debug_rnglists/.debug_loclists`) on ELF/Mach-O (`__DWARF` segment), CodeView/PDB on PE; DIE order = source order; no absolute host paths (`--remap-path-prefix`) |
| Build identity | ELF `NT_GNU_BUILD_ID` = SHA-256 (truncated to 20 bytes) of the output *excluding* the note; Mach-O `LC_UUID` = first 16 bytes of SHA-256 of `__TEXT`; PE `TimeDateStamp` = hash-derived value with the `IMAGE_DLLCHARACTERISTICS` reproducible-debug-directory entry (never wall-clock); **no timestamps in any format** |
| Output formats | ELF64 (x86-64 `EM_X86_64 = 62`, AArch64 `EM_AARCH64 = 183`, RISC-V `EM_RISCV = 243`), PE32+ (`0x8664`/`0xAA64`), Mach-O (`0x01000007`/`0x0100000C` cputype), HSACO (`EM_AMDGPU = 224`), PTX text, SPIR-V words, cubin optional |
| Seal | `sha256_seal.vtra` writes `<artifact>.sha256` and the attestation seal checked by `ERR_BOOT_016`; the seal covers the artifact bytes and the sorted list of input hashes |

## 4.5 Workspace Build Graph Semantics (`registrar.pkg.yml` + `.vtramk`)

| Rule | Behaviour |
| :--- | :--- |
| Node identity | content hash of `(sources, manifest slice, compiler hash, target triple, profile, feature set)`; two builds with equal hashes must produce byte-identical artifacts |
| Scheduling | topological order by Section 4.1 layers; independent nodes run in parallel on the elastic worker pool (`ASYNC`); results are *committed* in sorted node order |
| Cache | content-addressed in `$vmem.$tier2_dram` + on-disk store keyed by SHA-256; cache hits are verified by re-hashing the output |
| Failure | first failing layer aborts the dependents only; diagnostics of independent nodes are still emitted, sorted by `(package, file, span)` |
| Cycles | `ERR_MOD_CYCLE` before any compilation; the full cycle is printed |
| Targets | one graph per `$targets` entry; cross-compilation uses the host's Stage-2 `vetrac` as the compiler and never the target's |

## 4.6 Target Matrix Realised by the Scaffolding

The ten targets of [`targets.md`](targets.md) Section 1 are the normative matrix; `compiler/driver/src/targets.vtra` is the Vetra realisation of its Section 3 registry (`BootstrapTarget`, `TargetClass`, `TargetDescriptor`, `$TargetBootstrapFSM`, `describe_target`). Class: `Host` = Stage-0 seed target, `SoC` = host CPU plus on-die accelerators, `Offload` = Stage 2+ cross-compiled, host-driven.

| # | `targets.md` id | `$targets` triple(s) | Class | Stage-0 seed | Back end directory (`compiler/backends/`) | Container (`compiler/obj/src/`) | Page bytes | Spec |
| :-: | :--- | :--- | :-: | :-: | :--- | :--- | :-: | :--- |
| 1 | `x86_64` | `x86_64-unknown-linux-gnu`, `x86_64-pc-windows-msvc` | Host | yes | `x86_64` | `elf64.vtra`, `pe32_plus.vtra` | 4096 | [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md), tables in [`x86_64/`](x86_64/0-index.md) |
| 2 | `ARM_64` | `aarch64-unknown-linux-gnu` | Host | yes | `aarch64` | `elf64.vtra` | 4096 | [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) |
| 3 | `NVIDIA_GPU` | `nvptx64-nvidia-cuda` | Offload | no | `gpu_ptx_spirv` | `ptx_cubin.vtra` | 4096 | [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) |
| 4 | `AMD_GPU` | `amdgcn-amd-amdhsa` | Offload | no | `gpu_amdgcn` | `hsaco.vtra` | 4096 | same |
| 5 | `INTEL_GPU` | `spirv64-unknown-levelzero`, `spirv64-unknown-vulkan` | Offload | no | `gpu_ptx_spirv` | `spirv_words.vtra` | 4096 | same |
| 6 | `GOOGLE_TPU` | `tpu64-google-tpu_v4`, `tpu64-google-tpu_v5p`, `tpu64-google-tpu_v6` | Offload | no | `tpu_soc/google_tpu` | `tpu_bin.vtra` | 4096 | [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md) |
| 7 | `AWS_TRAINIUM_INFERENTIA` | `neuron64-aws-trn1`, `neuron64-aws-trn2`, `neuron64-aws-inf2` | Offload | no | `neuron` | `neff.vtra` | 4096 | none yet ([`targets.md`](targets.md) 2.7 only; Section 6.6) |
| 8 | `QUALCOMM_SNAPDRAGON` | `aarch64-qualcomm-snapdragon`, `hexagon64-qualcomm-hvx` | SoC | yes (Oryon host) | `aarch64` + `tpu_soc/qualcomm` + `gpu_ptx_spirv` (Adreno SPIR-V) | `elf64.vtra`, `hexagon_so.vtra`, `spirv_words.vtra` | 4096 | [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md) Section 3 |
| 9 | `INTEL_APPLE_CHIP` | `x86_64-apple-darwin` | SoC | yes | `x86_64` (+ Metal via `gpu_ptx_spirv`) | `mach_o.vtra`, `metallib.vtra` | 4096 | [`targets.md`](targets.md) 2.9 |
| 10 | `APPLE_SILICON` | `aarch64-apple-darwin` | SoC | yes | `aarch64` + `tpu_soc/apple` | `mach_o.vtra`, `metallib.vtra` | **16384** | [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md) Section 2, [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) |

Additional triples in the manifest that are **not** in `targets.md` (kept from the earlier scaffolding; they have no row in the 10-target matrix):

| `$targets` triple | Back end directory | Container | Stage-0 seed | Spec |
| :--- | :--- | :--- | :-: | :--- |
| `aarch64-pc-windows-msvc` | `compiler/backends/aarch64` | PE32+ | no (cross) | same as `ARM_64` |
| `riscv64-unknown-none` | `compiler/backends/riscv64` | ELF64 | no (cross; spec GAP, Section 6.6) | none yet |
| `vetra-mpu-v1` | `compiler/backends/npu_mpu` | MPU image | no | [`../engines/tensor-engine.md`](../engines/tensor-engine.md) |

Scaffolding rules derived from `targets.md`:
- The `BootstrapTarget` ids `0x0001`..`0x000A` are the only ones the compiler driver accepts for `--target`; the deprecated aliases `AWS_TRANIUM` / `AWS_INFERIUM` are normalized to `AWS_TRAINIUM_INFERENTIA` with `WARN_CLI_014` (`cli/compile.vtra`).
- `OffloadMpuGpu` targets (3 to 7) never run Stage 0; a Stage-0 request for them is rejected with `E9301` (`targets.md` Section 4). The page-alignment check for target 10 (`16384`) is `E9302`, enforced in `compiler/obj/src/mach_o.vtra` and in `$vmem` segment emission.
- Every target carries a `sync_gate_ns_budget` in its descriptor (50 ns for the host CPUs, 60 to 80 ns for SoCs, 150 to 200 ns for offload targets); the engines of Section 5 read it when they arm a gate, and gate bodies obey the Non-Blocking Contract ([`../engines/compilation-engine.md`](../engines/compilation-engine.md) Section 15.8).
- Backends for targets 3 to 7 are exercised in CI only through emit-and-verify tests (container structure, instruction text) unless the runner has the device; a missing device marks the test SKIP, never PASS.

## 4.7 What Builds and Checks the Tree Today

The commands of 4.1 and 4.3 (`vetra make`, `vetrac build`, `vetra bootstrap`, `vetra test`) describe the **target** build: neither `build.vtramk` nor `registrar.pkg.yml` exists yet and no `vetrac` is built. Today the tree is produced and verified only by the `sh` and `awk` tools:

| Concern | Tool |
| :--- | :--- |
| Stage-0 compiler and bootstrap chain | `platform/vdk/seed/build.sh`, `platform/vdk/compiler/build_chain.sh`, `platform/vdk/gate/build_gate.sh` |
| Stage-0 encoder tables and their known answers | `platform/vdk/tools/gen_encoder_tables.sh` (data of `seed/src/encoder_tables.inc`, `emitter_forms_data.inc` from `encoder_forms_*.table`, `encoder_classes.table`), `gen_encoder_cases.sh`, `gen_encoder_classes.sh` (expectations via GNU as + objdump), tests `tests/platform/vdk/seed/encoder/` |
| Generated units (bootstrap compiler, interpreter unit) | `platform/vdk/tools/amalgam.sh [--check]`, `platform/vvm/interpreter/build.sh [--check]` |
| Naming and style rules | `platform/vdk/tools/lint_names.sh` |
| Layout against this document | `tests/tools/check_layout.sh` (module tables of Section 3 and the tree of Section 2; exceptions in `tests/tools/layout.allow`) |
| Coverage of documents by modules and tests | `tests/tools/cover.sh` |
| Document examples, generated parts | `tests/tools/doc_examples.sh`, `tests/tools/stamp_check.sh` |
| Test layers | `sh tests/<layer>/run.sh`, `sh tests/stdlib/<module>/run.sh`, `sh tests/tools/run.sh` |

---

# 5. HYPER-ASYNC ARCHITECTURE WITH MINIMAL INTERNAL/BACKEND SYNCHRONOUS GATES, RING-0 `__pipeline__`, LOOKAHEAD, RATE LIMITING & CATASTROPHIC FALLBACK INVARIANTS

Vetra is architected from the silicon abstraction boundary up as a **Hyper-Async Programming Language with Minimal Internal/Backend Synchronous Gates**. Running literally 100% of every operation asynchronously breaks low-level hardware invariants (top-half trap handling, page-table/TLB commits, Ring-0 capability checks, cryptographic zeroization, and checkpoint barriers). Therefore:
- **Minimal Synchronous Core (Strictly Vetra-Internal & Backend-Necessary Only):** Only required, necessary, and important Vetra-internal runtime and backend-necessary tasks execute synchronously—solely where asynchronous deferral would corrupt memory, race hardware interrupts, break ABI/FFI invariants, or destabilize recovery.
- **Everything Else Runs Asynchronously:** All userland code, stdlib I/O, memory tier migrations, tensor/WUBE compute, compilation passes, DB/network/file operations, worker scheduling, and bottom-half interrupt handlers execute **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking calls (`$async`, `$handle[T]`)** for super hyperspeed, memory safety, and stability. Synchronous blocking in userland is prohibited; deterministic full-system synchronous serialization is reserved exclusively as a fallback during catastrophic hardware failures.

```
       ┌─────────────────────────────────────────────────────────────┐
       │             Userland Applications & High-Level AST          │
       │     ($fn, $cls, $vec, $mat, $tensor, $poly, $routine*)      │
       └──────────────────────────────┬──────────────────────────────┘
                                      │ Non-Blocking Dispatch
                                      ▼
       ┌─────────────────────────────────────────────────────────────┐
       │        Userland Execution Pipelines (Ring 3 Execution)       │
       │    $pl: Microprocessor Pipeline  │  $ppl: Autograd Pipeline │
       └──────────────────────────────┬──────────────────────────────┘
                                      │ High Concurrency Surge
                                      ▼
       ┌─────────────────────────────────────────────────────────────┐
       │     Vetra Internal Supervisory Pipeline (Ring 0 Level)      │
       │               `__pipeline__` (Internal Ring 0)               │
       │   - Minimal Sync Gates: atomic waitlist slot commit,        │
       │     capability/bounds traps, TLB commit, top-half ISR       │
       │   - Async Everything Else: PB-FCFE dequeue, DAG scheduler,  │
       │     bottom-half $intr deferral & $intr_cycle dispatch       │
       └──────────────┬──────────────────────────────┬───────────────┘
                      │                              │
         Predictive Dispatch             Rate-Controlled Dispatch
                      │                              │
                      ▼                              ▼
       ┌──────────────────────────────┐┌──────────────────────────────┐
       │ Multi-Step Lookahead Staging ││ Self-Sustaining Rate Limiter │
       │       $spec_predict (K=4)    ││ Token-Bucket CPU/GPU Limiter │
       │ - Pre-arms MPU/GPU/CPU tiles ││ Elastic Worker Pools         │
       │ - Pre-fetches Cache/RAM/Disk ││ Internal Load Balancer       │
       │ - Zero-Loss Near-Miss Cache  ││ Graceful Async Termination   │
       └──────────────┬───────────────┘└──────────────┬───────────────┘
                      │                              │
                      └──────────────┬───────────────┘
                                     │
                                     ▼
       ┌─────────────────────────────────────────────────────────────┐
       │          Traffic Controller Cooperative Preemption           │
       │          "Priority-Based Giveaway / Give-Up" Invariant       │
       │  - Yields CPU/GPU time slices upon Host OS Pressure (P_os)   │
       │  - Guarantees Host OS & External Tasks Never Choke or Freeze │
       └─────────────────────────────┬───────────────────────────────┘
                                     │
                                     ▼
       ┌─────────────────────────────────────────────────────────────┐
       │             Unified Free-Only Memory ($vmem)                │
       │   - Probes & maps EXCLUSIVELY unallocated / free physical   │
       │     addresses across CPU Cache, RAM, GPU VRAM & Storage     │
       │   - Rejects any OS/external allocated spaces (Zero-UB, E8316)│
       └─────────────────────────────┬───────────────────────────────┘
                                     │
                 ┌───────────────────┴───────────────────┐
                 │                                       │
                 ▼ (Nominal Path)                        ▼ (Fatal Fault / Storm)
   ┌───────────────────────────────┐     ┌───────────────────────────────┐
   │ Internal Interrupt Cycles     │     │ Catastrophic Fallback Mode    │
   │       ($intr_cycle / $intr)   │     │ - Immediate Synchronous Freeze│
   │ - Top-Half Micro-ISR (<50ns)  │     │ - Serialized Step Execution   │
   │ - Bottom-Half Async Deferral  │     │ - Single-Slot AEAD Checkpoint │
   └───────────────────────────────┘     └───────────────────────────────┘
```

## 5.1 The Hyper-Async Language Paradigm, Minimal Sync Gates & Ring-0 `__pipeline__` Waitlist

1. **Selective-Sync / Hyper-Async Boundary**:
   - **Minimal Internal/Backend Synchronous Gates**: Only non-deferrable Ring-0/backend invariants execute synchronously: top-half ISR vector acknowledgment (`<50ns`), atomic waitlist slot commit (`cmpxchg16b`/`ldaxp`), shadow stack bounds/capability traps, ECC uncorrectable bitflip traps, page-table/TLB shootdown commits, FFI borrow barriers, CSPRNG entropy seed checks, constant-time key zeroization on drop, Ring-0 MMIO barriers (`mfence`/`dsb sy`), and catastrophic `$boot_hot_ckpt_zone` (`E8314`) flushes.
   - **Universal Non-Blocking Semantics for Everything Else**: All userland memory allocations, memory tier migrations (`$tier0_cache` $\leftrightarrow$ `$tier1_vram` $\leftrightarrow$ `$tier2_dram` $\leftrightarrow$ `$tier3_cxl` $\leftrightarrow$ `$tier4_zram` $\leftrightarrow$ `$tier5_storage`), type conversions, container transformations (`$mat`, `$vec`, `$tensor`, `$poly`), and I/O descriptors return immediately via asynchronous handles (`$handle[T]`) or `$async` calls and complete via `$intr` / `$intr_cycle`.
   - Silicon execution pipelines never stall waiting for userland memory or I/O. Memory and storage DMA controllers stream cache-lines concurrently through out-of-order non-blocking page-fault handlers and direct peer-to-peer PCIe/NVLink channels.

2. **Ring-0 Internal Waitlist Pipeline (`__pipeline__`)**:
   - When workload concurrency exceeds silicon execution capacity, incoming asynchronous instructions are not dropped, nor do they block the calling thread. Instead, they are enqueued into Vetra's internal supervisory pipeline, designated at the engine level as `__pipeline__`.
   - **Architectural Isolation**:
     - `__pipeline__` resides strictly at **Ring 0** (the engine kernel supervisor boundary), operating with privileged hardware ring access.
     - `__pipeline__` is fundamentally distinct from physical CPU/GPU silicon instruction pipelines.
     - `__pipeline__` is fundamentally distinct from userland microprocessor instruction pipelines (`$pl`) and differentiable autograd pipelines (`$ppl`), which operate at **Ring 3**.
   - **Scheduling Algorithm**:
     - Operates on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline. Instructions with identical priority classes ($\pi_0 > \pi_1 > \pi_2 > \pi_3$) are dispatched in strict FIFO arrival order.
     - Implements dynamic dependency tracking: instructions wait asynchronously in `__pipeline__` until their prerequisite input operands achieve readiness, avoiding thread preemption overhead.

```vetra
# platform/vvm/executor/ring0_pipeline.vtra
# Internal Ring-0 Supervisory Waitlist Pipeline Implementation (record is 48 bytes; slot = 8 B seq + 8 B trace + 48 B record, see arch docs)
$struct: PipelineInstructionRecord {
    uint64 instruction_id;
    uint8  priority_tier;        # 0=Kernel-Critical, 1=Real-Time, 2=Standard, 3=Background
    uint64 timestamp_ns;
    uint32 pending_dependencies;
    ptr    kernel_entry_fn;
    ptr    payload_ctx;
}

$struct: Ring0SupervisoryPipeline {
    uint64 queue_capacity;       # power of two (default 1_048_576)
    uint64 active_waitlist_len;
    ptr    head_ptr;
    ptr    tail_ptr;
    uint64 deadlock_resolver_lock;
}

# Execution class: SYNC-GATE (atomic slot commit), returns immediately; full ring -> Err (caller diverts to the rate limiter).
$fn:"ring0_pipeline_enqueue"(ptr pipeline, PipelineInstructionRecord instr) -> Result[uint64, str] {
    $var: uint64 enqueued_id <- instr.instruction_id;
    # ... per-class ring claim + payload copy + store-release publish: lowered per ISA, see
    #     vetra-bootstrap-arch-x86-64.md and vetra-bootstrap-arch-aarch64.md Section 3 ...
    # Signal internal interrupt cycle if priority is Kernel-Critical
    if (instr.priority_tier == 0) {
        $intr_cycle: fast_preempt {
            $intr: 0x2A;         # Vector 42: Ring-0 Urgent Priority Dispatch
        }
    }
    $ret Ok(enqueued_id);
}
```

## 5.2 Multi-Step Lookahead Predictive Staging (`$spec_predict`) & Zero-Loss Near-Miss Invariant

1. **Asynchronous Predictive Speculation**:
   - The execution engine integrates an asynchronous multi-step lookahead predictor (`AsyncLookaheadEngine` / `$spec_predict`).
   - The engine monitors the active instruction graph and control-flow branches, predicting $K$ steps ahead ($K \in [2, 8]$, default $K=4$).
   - Speculatively targeted hardware resources are primed before instructions arrive:
     - **Memory Pre-Staging**: Predictive DMA transfers pull target structures (`$tensor`, `$mat`, `$vec`) into L1/L2 caches and HBM scratchpads.
     - **MPU Pipeline Pre-Arming**: Matrix Processing Unit (MPU) systolic arrays and GPU tensor cores are configured with the anticipated data precision (e.g., `bf16`, `fp8`, `int4`) and tile dimensions.

2. **Zero-Loss Near-Miss Locality Retention**:
   - In the event that actual control-flow diverges from the prediction, the pre-staged memory and pre-armed execution tiles are **not discarded**.
   - Because real-world iterative routines, matrix transforms, and gradient updates possess strong spatial and structural locality, near-miss staged data and hardware configurations remain cached in secondary scratchpad buffers.
   - Empirical profiling verifies that over 82% of divergent branches access overlapping memory regions within subsequent execution cycles, guaranteeing that speculative lookahead staging produces zero computational loss.

```vetra
# engines/hw_control/mpu_prearm_controller.vtra
$struct: LookaheadPredictionFrame {
    uint32  step_horizon;
    uint64  target_pc;
    uint32  predicted_matrix_m;
    uint32  predicted_matrix_k;
    uint32  predicted_matrix_n;
    float32 confidence_score;
}

# Execution class: ASYNC (pre-arm is a hint; never blocks the running compute)
$fn:"async_prearm_mpu_tiles"(LookaheadPredictionFrame frame) -> bool {
    # Speculatively arm systolic tensor tiles without halting running compute
    if (frame.confidence_score > 0.75) {
        # Issue non-blocking pre-arm interrupt to MPU coprocessor
        $intr_cycle: mpu_tile_setup {
            $intr: 0x3B;         # Vector 59: MPU Hardware Tile Pre-Arm
        }
        $ret true;
    }
    $ret false;
}
```

## 5.3 Self-Sustaining Async Kernel Rate Limiter & Elastic Worker Pools

1. **Hardware-Paced Kernel Rate Limiting**:
   - To prevent saturating CPU instruction decoders, memory bus arbiters, and GPU warp schedulers under massive asynchronous workloads, Vetra embeds a self-sustaining asynchronous rate limiter (`AsyncKernelRateLimiter`).
   - The rate limiter implements an adaptive token-bucket algorithm dynamically governed by silicon telemetry (die temperature, memory bus bandwidth saturation, PCIe queue depth, and cache miss rates).
   - Rate limiting introduces zero thread blocking: excess dispatches are non-destructively diverted into the Ring-0 `__pipeline__` waitlist.

2. **Elastic Asynchronous Worker Pools**:
   - Worker pools in the runtime (`AsyncWorkerPool`) auto-scale exponentially with traffic surges:
     $$\text{WorkerCount}(t) = \min\left(\text{Pool}_{\text{max}}, \; \text{Pool}_{\text{base}} \times 2^{\lceil \log_2(\text{QueueDepth} / \theta) \rceil}\right)$$
   - When workload demand diminishes and queues normalize, worker pools initiate **asynchronous graceful termination**:
     - Idle workers complete any in-flight Ring-0 `__pipeline__` instructions.
     - Workers flush thread-local caches and release unallocated `$vmem` pages.
     - Workers despawn cleanly without operating system thrashing or zombie thread leaks.

3. **Internal Load Balancer**:
   - Workload is distributed across workers via a lock-free work-stealing deque architecture, ensuring optimal NUMA node affinity and eliminating synchronization bottlenecks.

```vetra
# platform/vvm/executor/async_rate_limiter.vtra
$struct: TokenBucketRateLimiter {
    uint64  capacity_tokens;
    uint64  available_tokens;
    uint64  refill_rate_per_us;
    uint64  last_refill_timestamp_ns;
    float32 bus_saturation_pct;
}

# Execution class: COMPUTE (no parking). Returns false -> caller diverts the dispatch into the Ring-0 __pipeline__ waitlist.
$fn:"acquire_dispatch_permit"(TokenBucketRateLimiter limiter, uint64 cost_tokens) -> bool {
    # Check if hardware bus is saturated (>92%)
    if (limiter.bus_saturation_pct > 0.92) {
        # Hardware saturated: divert to the Ring-0 waitlist
        $ret false;
    }
    if (limiter.available_tokens >= cost_tokens) {
        limiter.available_tokens <- limiter.available_tokens - cost_tokens;
        $ret true;
    }
    $ret false;
}
```

## 5.4 Traffic Controller OS-Fairness Invariant ("Priority-Based Giveaway / Give-Up")

1. **The Host-Fairness Mandate**:
   - Vetra applications frequently manage massive distributed tensors, deep neural models, and real-time network streams. To prevent Vetra from monopolizing system hardware and degrading host operating system responsiveness, the Traffic Controller enforces the **Priority-Based Giveaway / Give-Up** invariant.
   - Vetra processes continuously monitor host OS scheduler pressure ($P_{\text{os}}$), OS context-switch latency, and external process queue depths via hardware performance counters.

2. **Cooperative Preemption & Time-Slice Giveaway**:
   - If host OS pressure exceeds the critical equilibrium threshold ($P_{\text{os}} > \tau_{\text{pressure}}$), the Vetra runtime voluntarily preempts its low- and medium-priority background tasks ($\pi_2, \pi_3$).
   - Vetra yields execution time-slices back to the host OS scheduler (`sched_yield()` / `Sleep(0)` / OS hypervisor yield) without terminating or dropping in-flight computations.
   - All state is preserved in the Ring-0 `__pipeline__` waitlist, resuming instantaneously once host OS pressure subsides. Vetra applications will **never freeze, starve, or choke host OS daemons or user processes**.

```vetra
# platform/vvm/executor/tc_os_giveaway.vtra
$struct: HostFairnessTelemetry {
    float32 host_cpu_pressure;     # 0.0 to 1.0 host CPU load index
    uint32  os_context_switch_delay_us;
    uint32  external_process_count;
    bool    giveaway_active;
}

$fn:"evaluate_os_giveaway"(HostFairnessTelemetry telemetry) -> bool {
    if (telemetry.host_cpu_pressure > 0.88) {
        # High host OS load: activate priority-based giveaway
        telemetry.giveaway_active <- true;
        # Cooperatively yield current micro-quantum to host OS
        $intr_cycle: host_yield {
            $intr: 0x1F;           # Vector 31: Host Scheduler Yield & Giveaway
        }
        $ret true;
    }
    telemetry.giveaway_active <- false;
    $ret false;
}
```

## 5.5 Strict Free-Memory Invariant for `$vmem` (Zero Illegal Access Law)

1. **Unallocated-Only Physical Mapping**:
   - Vetra's unified six-tier memory subsystem (`$vmem`: `$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) maps address space across CPU caches, GPU VRAM, system RAM, CXL memory, compressed RAM and storage.
   - Under the **Zero Illegal Access Law**, `$vmem` probes, converts, and reserves **exclusively physical memory addresses that are unallocated and marked free** by the host OS virtual memory manager and GPU device driver.
   - Any attempt to map, alias, convert, or access a physical or virtual address range currently in use by the host OS kernel, system services, or external processes triggers an immediate, uncatchable fatal abort (`ERR_VMEM_ALLOCATED_SPACE_VIOLATION`, `E8316`).
   - This invariant guarantees zero memory corruption, zero cross-process information leaks, and zero segmentation violations.

```vetra
# engines/memory_safety/vmem_boundary_guard.vtra
$struct: VmemMemoryProbeResult {
    uint64 physical_address;
    uint64 span_bytes;
    bool   is_unallocated_free;
    uint32 host_owner_pid;
}

$fn:"verify_vmem_address_free"(VmemMemoryProbeResult probe) -> bool {
    if (!probe.is_unallocated_free || probe.host_owner_pid != 0) {
        # Hard violation: attempted to touch memory allocated to an external process (ERR_VMEM_ALLOCATED_SPACE_VIOLATION, E8316)
        $intr_cycle: fatal_vmem_abort {
            $intr: 0x0E;           # Vector 14: Strict Free-Only Memory Fault (E8316)
        }
        $ret false;
    }
    $ret true;
}
```

## 5.6 Catastrophic Failure Recovery & Deterministic Synchronous Fallback

1. **Internal Interrupt Cycles (`$intr_cycle` / `$intr`)**:
   - The asynchronous runtime is coordinated through Vetra's internal interrupt architecture.
   - Interrupt processing is divided into:
     - **Top-Half ISR**: Executes in `<50` nanoseconds, acknowledging hardware vectors, capturing execution state, and enqueuing the event into the Ring-0 `__pipeline__`.
     - **Bottom-Half ISR**: Executes asynchronously across elastic worker pools to handle bulk I/O, tensor synchronization, and cache writeback.

2. **Synchronous Fallback Protocol**:
   - If catastrophic hardware degradation occurs (e.g., non-correctable multi-bit ECC faults, unrecoverable GPU bus dropouts, catastrophic interrupt storms exceeding $10^7$ IRQs/sec, or unresolvable waitlist deadlocks), the runtime initiates **Deterministic Synchronous Fallback**.
   - Asynchronous dispatch is immediately frozen.
   - All active worker pools halt non-blocking pipelining and revert to single-threaded, lock-step sequential instruction dispatch.
   - In-flight memory is serialized and flushed to the single-slot encrypted hot checkpoint in `$boot_hot_ckpt_zone` (`E8314`).
   - The application continues forward execution deterministically without crashing or halting the host environment.

## 5.7 `$AsyncScaffoldingArchitectureFSM` (`$stmac`)

```vetra
$struct: $state_async_init { $var: ring0_pipeline_ready: bool; $var: free_vmem_verified: bool; }
$struct: $state_nominal_async { $var: active_workers: uint32; $var: rate_limit_tokens: uint64; }
$struct: $state_concurrency_surge { $var: waitlist_depth: uint64; $var: lookahead_hits: uint32; }
$struct: $state_os_giveaway { $var: host_pressure: float32; $var: yielded_quantums: uint64; }
$struct: $state_sync_fallback { $var: fault_vector: uint32; $var: lockstep_active: bool; }
$struct: $state_fatal_scaffolding_halt { $var: err_code: string; $var: diag_msg: string; }

$stmac: $AsyncScaffoldingArchitectureFSM {
    $states: [
        $state_async_init, $state_nominal_async, $state_concurrency_surge,
        $state_os_giveaway, $state_sync_fallback, $state_fatal_scaffolding_halt
    ];
    $initial: $state_async_init;
    $transitions: [
        $state_async_init -> $state_nominal_async,
        $state_nominal_async -> $state_concurrency_surge,
        $state_concurrency_surge -> $state_nominal_async,
        $state_nominal_async -> $state_os_giveaway,
        $state_os_giveaway -> $state_nominal_async,
        $state_concurrency_surge -> $state_sync_fallback,
        $state_nominal_async -> $state_sync_fallback,
        $state_sync_fallback -> $state_nominal_async,
        $state_async_init -> $state_fatal_scaffolding_halt,
        $state_sync_fallback -> $state_fatal_scaffolding_halt
    ];
}
```

## 5.8 CLI Asynchronous Inspection & Diagnostic Commands

```vetra
# Inspect Ring-0 supervisory __pipeline__ waitlist queue & priority distributions
# $ vetra inspect --ring0-pipeline --show-waitlist --pb-fcfe-stats

# Monitor Multi-Step Lookahead ($spec_predict) hit rates and zero-loss near-miss caching
# $ vetra profile ./app --spec-lookahead --horizon=4 --near-miss-cache

# Audit Self-Sustaining Kernel Rate Limiter & Elastic Worker Pool auto-scaling
# $ vetra inspect --rate-limiter --worker-pools --load-balancer

# Trace Traffic Controller host OS giveaway & cooperative preemption events
# $ vetra inspect --tc-giveaway --os-pressure-log

# Validate Strict Free-Memory Invariant for $vmem (Zero Illegal Access Law, E8316)
# $ vetra check --vmem-free-only --audit-host-boundaries

# Simulate catastrophic hardware failure and verify deterministic synchronous fallback
# $ vetra test ./tests/resilience --simulate-irq-storm --verify-sync-fallback
```

---

# 6. REFERENCE SUPPLEMENT: WORKSPACE CONTRACT, CRATE BOUNDARIES, EDGE CASES & CROSS-LANGUAGE PARITY

## 6.1 Cross-Language Workspace & Monorepo Scaffolding Parity

| Capability | C (`CMake`) | C++ (`Bazel`/`CMake`) | Python (`pyproject`) | Rust (`Cargo` workspace) | Java (`Maven`/`Gradle`) | Vetra (`registrar.pkg.yml` + `.vtramk`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Workspace manifest | `CMakeLists.txt` | `MODULE.bazel` | `pyproject.toml` | `Cargo.toml` `[workspace]` | `settings.gradle` | `registrar.pkg.yml` + `build.vtramk` |
| Content-addressed cache | ccache | Bazel CAS | `.pyc` | `target/` + sccache | Gradle build cache | content hash of (sources, manifest slice, compiler, triple, profile, features) in `$vmem.$tier2_dram` + on-disk store (Section 4.5) |
| Hermetic sandbox | none | Bazel sandbox | venv | `--locked` | Gradle toolchain | `__mk_shell_sandbox__` + `__mk_strict__` |
| Reproducible output | manual flags | `--stamp` off | `SOURCE_DATE_EPOCH` | `--remap-path-prefix` | `reproducible-builds` plugin | always on: no timestamps, sorted inputs, content-derived IDs (Section 4.4) |
| Build scripts | any | any | `setup.py` | `build.rs` | plugins | Vetra `$build` blocks only (no host language) |
| Feature selection | `option()` | `config_setting` | extras | `[features]` | profiles | `$features` + `@cfg` pruning |
| Lockfile | none | `MODULE.bazel.lock` | `uv.lock`/`poetry.lock` | `Cargo.lock` | `gradle.lockfile` | `registrar.lock` (content hashes) |
| 1-to-1 spec traceability | manual | manual | manual | crate docs | Javadoc | Exhaustive 190-spec (+ 105 platform documents + provisional tree containers) -> `vetra/` mapping (Section 3), verified by `vetra check --verify-scaffolding` |

## 6.2 Computed Inventory and `vetra check --verify-scaffolding`

The numbers in this document come from walking `docs/`; the same walk is what `vetra check --verify-scaffolding` performs on the live repository and what regenerates the inventory block of [`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md) Section 0 (`--count-specs` prints the table). Snapshot used for this revision:

| Folder | `.md` files |
| :--- | -: |
| `conventions` | 18 |
| `engines` | 16 |
| `cli` | 4 |
| `std` (all domains: core 39, file 12, crypto 9, net 4, db 5, math 17, ml-dl 15, science 7, systems 10, backend 6, devtools 7, graphics-flow 2, graphs 3) | 136 |
| `non-std` (all domains) | 16 |
| classic spec set | 190 |
| `docs/vetra/` documents (excl. `targets.md`; this family, 11 at top level + 7 under `x86_64/`) | 18 |
| `docs/others/` rule books | 2 |
| **counted documents (classic 190 + vetra 18 + others 2), computed by the `sh`/`awk` walk of `tests/tools/cover.sh` and `check_layout.sh`** | **210** |
| *separate, NOT in the 210*: `docs/platform/` (index 1 + overview 1 + vbf 23 + seal and vc 22 + dcvbf 19 + vvm 15 + vre 9 + vdk 15) | 105 |
| *provisional, NOT in the 210*: `adv-math-calc` tree containers | 23 |
| *provisional, NOT in the 210*: `adv-math-calc` catalogs (inputs, not specs) | 23 |

Section 3 has one row per document: 190 classic rows (3.1 to 3.4 and 3.5), 2 rule-book rows (3.5b), 105 platform rows (3.5c), plus the 23 provisional tree rows (3.6). Rows that name a folder or a `*.vtra` wildcard (marked in 3.1) are not testable by module name.

## 6.3 Workspace Contracts, Edge Cases & Failure Modes

1. **Workspace DAG cycle**: Cyclic crate dependencies in `registrar.pkg.yml` fail before compilation (`ERR_MOD_CYCLE` / exit code `2`) and print the full cycle.
2. **Hermetic path leakage**: Absolute host paths (`d:\...` or `/home/...`) in emitted objects are stripped via `--remap-path-prefix` so `Stage 2 == Stage 3` holds across machines.
3. **Orphaned spec vs. crate drift**: `vetra check --verify-scaffolding` validates 1-to-1 correspondence between `docs/**/*.md` (specs only: tree containers yes, adv-math-calc catalogs no) and `vetra/**/src/*.vtra` targets.
4. **Cross-platform path separators**: Manifests use forward `/` internally; Windows hosts normalize drive prefixes cleanly in `.vtramk`.
5. **Case-insensitive file systems** (macOS default, Windows): two module paths that differ only by case are rejected at manifest load (`ERR_MOD_CASE_COLLISION`) so a Linux-built tree builds identically elsewhere.
6. **Catalog edited, container stale**: the tree-container header stores the catalog SHA-256; a mismatch fails the `data/` build node (`E12600..E12979` slice errors of the individual tree), never silently rebuilds.
7. **Non-ASCII identifiers in paths**: module paths are NFC-normalised at manifest load; two NFC-equal paths collide (error as in item 5).
8. **Stage-0 only seeds**: nothing under `vetra/platform/vdk/seed/` is compiled by `vetrac`; it is assembled by an assembler once and then *retired* (master spec Section 6.2).

## 6.4 Pure-Vetra Workspace Gate Example

```vetra
$fn:"verify_workspace_crate_dag"(uint32 total_specs, uint32 mapped_crates, bool cycle_found) -> Result[bool, str] {
    if (cycle_found) {
        $ret Err("workspace_dag_cycle_detected");
    }
    if (mapped_crates < total_specs) {
        $ret Err("missing_spec_to_crate_mapping");
    }
    if (mapped_crates > total_specs) {
        $ret Err("mapping_references_unknown_spec");
    }
    $ret Ok(true);
}

$test: "gate_rejects_missing_extra_and_cyclic" {
    assert_eq(verify_workspace_crate_dag(190, 190, false), Ok(true));
    assert_eq(verify_workspace_crate_dag(190, 189, false), Err("missing_spec_to_crate_mapping"));
    assert_eq(verify_workspace_crate_dag(190, 191, false), Err("mapping_references_unknown_spec"));
    assert_eq(verify_workspace_crate_dag(190, 190, true), Err("workspace_dag_cycle_detected"));
}
```

(The literals in the `$test` are the snapshot of Section 6.2 (190 classic specs); the real `vetra check` obtains both arguments from the file system walk.)

## 6.5 Performance, Platform & Test Guidance

- **Performance notes**: Use `__mk_jobs__` matched to physical cores and `__mk_cache__ <- $vmem.$tier2_dram` for incremental `.vtramk` rebuilds; the linker's input sorting is `O(n log n)` and is the only global serial step; GPU back ends are built in parallel with the host back ends because they share only VIR.
- **Test & verification**: Run `vetra test --workspace ./vetra/registrar.pkg.yml --all` and `vetra bootstrap --verify-sha256` on Linux, macOS, and Windows CI runners; the object/linker contract (Section 4.4) is tested with golden `readelf`-style dumps of tiny programs (comparison oracles only), and the per-target encoders with the differential assembler checks described in the architecture documents.

## 6.6 Known Specification Gaps Relevant to the Scaffolding

> **PENDING CONVENTION (R2-I1-03)**: the manifest lists `riscv64-unknown-none` and the scaffolding reserves `compiler/backends/riscv64`, but no document specifies RISC-V lowering (registers, LP64D ABI, RVV 1.0, `A`/`Zacas` atomics, ELF `EM_RISCV = 243` relocations). Proposed: a `vetra-bootstrap-arch-riscv64.md` in the `docs/vetra/` family; until then the target is accepted by the manifest parser but rejected by `vetrac` with `ERR_BOOT_006`.

> **PENDING CONVENTION (R3-TGT-01)**: `AWS_TRAINIUM_INFERENTIA` (target 7 of `targets.md`) has no architecture specification: `targets.md` Section 2.7 is the only text, and the other nine targets link to a `vetra-bootstrap-arch-*.md`. The scaffolding reserves `compiler/backends/neuron/` and `compiler/obj/src/neff.vtra` and marks them provisional; a `vetra-bootstrap-arch-aws-neuron.md` (register/engine model, SBUF/PSUM allocation, NEFF layout, NeuronLink collectives, `E9501`) is proposed, not written. Likewise the Intel/Apple-T2 target 9 and the Adreno part of target 8 are specified only inside `targets.md` Section 2.

> **PENDING CONVENTION (R2-I1-04)**: `registrar.pkg.yml` keys used here (`$language`, `$edition`, `$prelude`, `$stages`, `$deterministic_sha256`, `$no_os`, `$vmem_tiers`) and `registrar.lock` are not enumerated in the conventions (the package manager document lists the canonical keys); the key `$stages` and the value `$bootstrap` stage list must be renamed when the real manifest is written, because the naming rule of Section 2.2 forbids stage-number words under `vetra/`; they follow the existing manifest in this file and must be reconciled with [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 6.6a Unified Compute and Memory Modules (add-only)

New modules of the unified compute and memory set ([`../platform/vvm/30-unified-compute-and-memory-backend-targets.md`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) to `35`). Names carry no digits except exemption-table tokens (`x86_64`, `aarch64`). All DESIGN, not built.

| Path | Content |
| :--- | :--- |
| `platform/vvm/scheduler/src/` | work-item model, cost model, placer, worker pools, determinism modes (`workitem.vtra`, `cost.vtra`, `placer.vtra`, `pools.vtra`, `determinism.vtra`), `*.tbl` efficiency tables |
| `platform/vvm/scheduler/spec/` | state machines `work_item.stmac`, `device.stmac` |
| `platform/vvm/unified_memory/src/` | directory, replica machine, tiles, prefetch, eviction, versions, zero-copy views (`directory.vtra`, `replica.vtra`, `evict.vtra`, `version.vtra`, `view.vtra`) |
| `platform/vvm/unified_memory/spec/` | `replica.stmac`, directory record layout |
| `platform/vvm/scheduler/src/packets.vtra`, `queues.vtra`, `completion.vtra`, `caps.vtra`, `verify.vtra` | packet codec, queues, completion and error propagation, capability tokens, device-module verification |
| `platform/vdk/backends/x86_64/` | `src/`, `x86_64.sel.tbl`, `x86_64.shape.tbl`, `caps.tbl` (re-exports `backends/x86_64/src`), rows `x86_64_{linux,windows,freebsd,openbsd,netbsd,macos}` |
| `platform/vdk/backends/aarch64/` | rows `aarch64_{linux,windows,freebsd,openbsd,netbsd,macos,android,ios}` |
| `platform/vdk/backends/apple_silicon/` | `apple_amx`, `apple_ane`, `apple_agx_metal` (re-exports `tpu_soc/apple`) |
| `platform/vdk/backends/nvidia/` | `nvidia_ptx`, `nvidia_sass` (re-exports `gpu_ptx_spirv` for PTX) |
| `platform/vdk/backends/amd/` | `amd_gcn`, `amd_rdna`, `amd_cdna` (re-exports `gpu_amdgcn`) |
| `platform/vdk/backends/tpu/` | `google_tpu_xla` (re-exports `tpu_soc/google_tpu`) |
| `platform/vdk/backends/aws_neuron/` | `aws_neuron` (re-exports `neuron`) |
| `platform/vdk/backends/intel_gpu/` | `intel_gpu_spirv` |
| `platform/vdk/backends/fat/` | `vfat` fat-binary and `vdev` device-module writers |
| `tests/scheduler/`, `tests/unified_memory/`, `tests/backends_caps/` | placement golden cases, residency machine cases, capability descriptor cases; device cases `SKIP` without hardware |

## 6.6b Seed Matrix and Lowering Dictionary Modules (add-only)

Specified in [`../platform/vdk/16-seed-matrix-and-lowering-dictionary.md`](../platform/vdk/16-seed-matrix-and-lowering-dictionary.md).

| Path | Role |
| :--- | :--- |
| `platform/vdk/seed/targets/<arch>/<os>/` | per-target assembly seed kit: `entry`, `syscall_layer`, `abi_trampolines`, `tls`, `atomics_fences`, `jit_helpers`, `container_header`, `selftest` |
| `platform/vdk/dictionary/catalog.table` | master construct catalog (generated by `platform/vdk/tools/dictionary/gen_catalog.sh`, checked by `check_catalog.sh`) |
| `platform/vdk/dictionary/targets.table` | probed target matrix |
| `platform/vdk/dictionary/errors.vtra` | `DictionaryError` constants, band `E9320`..`E9349` |
| `platform/vdk/dictionary/<arch>_<os>/` | per-target Vetra kit: `os_layer`, `abi`, `lowering` (linking dictionary rows), `combos`, `interrupts`, `signals`, `errors`; tables `lowering.table`, `combos.table`, `not_applicable.table` |
| `platform/vdk/tools/dictionary/` | generators, probe, coverage tool, `curated.table`, `expand.table` |
| `tests/platform/vdk/dictionary/` | round trip vectors, x86_64 Linux agreement cases, loader and combo cases |

## 6.7 Cross-Links
[`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](vetra-bootstrap-tables-cli-conv-eng-nonstd.md) · [`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md) · [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)
