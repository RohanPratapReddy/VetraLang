# END-TO-END MODULES, PACKAGE MANAGER & STANDARD LIBRARY SPECIFICATION

- **NOTE**: This specification defines the complete package management lifecycle, project manifest syntax, deterministic lockfiles, workspace monorepo management, dependency resolution algorithms, and Standard Library architecture (`$std::*`) of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Phase-0 engine-only `__xxx__` identifiers (`<=12`/`28`/`60` inner chars, zero function/class exceptions, non-exportable) and `$xxx` module metadata (`$name`, `$version`, `$file`, `$main`, `$all`) are governed by [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. PACKAGE MANIFEST & DEPENDENCY CONFIGURATION ($pkg / registrar.pkg.yml)

The package manager provides hermetic, reproducible, decentralized package distribution and build management.

## 1. Declarative Package Manifest (registrar.pkg.yml)

- The root of every project or library contains a declarative `registrar.pkg.yml` manifest:

```vetra
$pkg: {
    $name: "telemetry-matrix-core",
    $version: "1.4.0",
    $edition: "2026",
    $authors: ["Systems Architecture Group <core@registrar.org>"],
    $license: "Apache-2.0",

    # Target build binaries
    $targets: {
        $bin: "telemetry_daemon",
        $entry: "src/main.vtra"
    },

    # Dependencies with semantic version constraints
    $dependencies: {
        "crypto-core": (version: "^2.1.0", registry: "https://pkg.registrar.org"),
        "hardware-io": (version: "~1.0.4", features: ["nvme_direct", "dpdk"]),
        "math-simd":   (path: "../shared/math-simd") # local path dependency
    },

    # Optional feature flags
    $features: {
        "default": ["hardware-io/nvme_direct"],
        "gpu_accel": ["hardware-io/cuda", "math-simd/avx512"]
    }
}
```

---

# 2. DETERMINISTIC LOCKFILES & HERMETIC BUILDS (pkg.lock)

To prevent supply-chain attacks and guarantee 100% reproducible builds, the package manager generates a cryptographic `pkg.lock` file.

## 1. Lockfile Structure & Content Hashing

- Every resolved dependency is recorded with its exact resolved version and SHA-256 binary hash:

```vetra
$lock: {
    $package: "crypto-core",
    $version: "2.1.3",
    $source: "registry+https://pkg.registrar.org",
    $checksum: "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
    $dependencies: [
        "hardware-entropy: 1.0.1"
    ]
}
```

## 2. Minimal Version Selection (MVS) Algorithm

- Instead of greedy or NP-hard SAT-solving algorithms, the package manager utilizes **Minimal Version Selection (MVS)**:
  - If package $A$ requires `dep v1.2.0` and package $B$ requires `dep v1.3.1`, MVS selects the minimal version satisfying both constraints: `v1.3.1`.
  - Guarantees deterministic, reproducible dependency trees across development, CI/CD, and production hardware nodes.

---

# 3. WORKSPACE MONOREPO ARCHITECTURE

For enterprise and multi-component platforms, Vetra supports first-class **Workspaces**.

## 1. Workspace Manifest Configuration

- A workspace root coordinates multiple sub-packages, sharing a single unified lockfile and build output target directory:

```vetra
$workspace: {
    $members: [
        "core/runtime",
        "drivers/nvme",
        "drivers/network",
        "tools/debugger_daemon"
    ],
    $shared_settings: {
        $opt_level: aggressive,
        $vmem_policy: strict_safety
    }
}
```

---

# 4. STANDARD LIBRARY ARCHITECTURE ($std::\*)

Vetra provides a bare-metal, modular, zero-cost Standard Library structured under the `$std` namespace.

## 1. Modular Standard Library Layout

| Namespace                               | Module Name                      | Primary Responsibilities                                                                                                                                                                            | Memory Tier Binding           |
| :-------------------------------------- | :------------------------------- | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :---------------------------- |
| **`$std::io`**                          | Direct Input/Output              | Console I/O, file streams, non-blocking asynchronous byte buffers                                                                                                                                   | `$vmem.$tier2_dram`           |
| **`$std::math`**                        | Advanced Mathematics             | Floating-point functions (`sin`, `cos`, `sqrt`), matrix linear algebra, FFT                                                                                                                         | `$vmem.$tier0_cache`          |
| **`$std::advmath`** (`pkg: std-advmath`)| **7-File** Higher Math & Calculus Pkg | Limits/L'Hôpital/Wynn, Forward/Reverse Auto-Diff, `GK21`/Filon/VEGAS Integrals, Area/Volume & Vector Fields (`grad`/`div`/`curl`/Helmholtz–Hodge), ODE/`BDF`/Radau/BVP/PDE/SDE, `BrentQ`/`Aberth`/L-BFGS/`SLSQP`/`CMA-ES`, Taylor/Maclaurin/Faulhaber Summations (`AP`/`GP`/`HP`/$\sum k^p$)/Padé/`AAA`, Permutations/Combinations/Bayes/Distributions (`$default`) | `$tier0_cache` / `$tier1_vram` / `$pl` |
| **`$std::linalg`** (`pkg: std-linalg`)  | **5-File** Matrix, Tensor & Poly Pkg | Vectors (dot/cross/metric inner/outer/Gram–Schmidt), Matrix slicing/arith/`expm`/Kron, Gauss–Jordan `RREF`/Thomas/`GMRES`/`LU`/`Chol`/`QR`/`Schur`/`eig`/`SVD`/`pinv`/Jacobians/$SE(3)$, Arbitrary-Rank Tensors (`add`/`sub`/`mul`/`div`/`inv`/`einsum`/`t-Product`/`CP`/`HOSVD`/`TT`), Univariate/Multivariate Polynomials (Chebyshev/FFT `mul`/`divmod`/`xgcd`/`Groebner`) (`$default`) | `$tier0_cache` / `$tier1_vram` / AMX |
| **`$std::science`** (`pkg: std-science`)| **7-File** Physics, EE & Quantum Pkg | CODATA SI Units/`Quantity`, Kinematics (distance/speed/accel/**jerk**/force/momentum/kinetic+pot energy), Rotational (inertia tensor/torque/Euler/angular momentum), Electrodynamics (Coulomb/Lorentz/Biot–Savart/Maxwell `FDTD`), Thermodynamics (EOS/Enthalpy/Helmholtz/**Gibbs Free Energy $G$**/statmech), Machines/Power Systems/Switchgear (Transformers/IM/SM/Load Flow/Cassie–Mayr Arc/IDMT Relays), Optics (Lenses/Mirrors/`ABCD`/Fresnel/Fabry–Pérot), Quantum (`Uncertainty`/`TISE`/`TDSE`/Perturbation/`WKB`/`Dirac`/QED/Qubits) (`$default`) | `$tier0_cache` / `$tier1_vram` / `$stmac` |
| **`$std::devtools`** (`pkg: std-devtools`)| **7-File** Frontend & SysDev Pkg | Web UI/UX (Signals/VDOM/SSR/CSSOM/Tokens/WCAG/HMR), TUI (`termios`/ConPTY/Diff `CellBuffer`/Kitty/Widgets), CLI (`$@Cli`/Completions/`MultiProgress`/REPL), Firmware (LD/ELF/`SVD`/UF2/MCUboot/SWD/`RTT`/`WCET`), SysDev (`daemon`/`kernel`/`engine`/`driver` Inspectors/Fuzzers/QEMU/`VirtPCI`), GUI (Retained/IMGUI/Inspector/UIA/SSIM) (`$default`) | `$tier0_cache` / `$stmac` / PTY / Probe |
| **`$std::backend`** (`pkg: std-backend`)  | **6-File** Backend & Full-Stack Pkg | HTTP/1.1–3 + TLS/Middleware/`DiContainer`, Next.js/React App-Router + `RSC` Flight + `$@ServerAction` + `ISR`/`PPR`, FastAPI Extractors + OpenAPI 3.1/GraphQL/gRPC/WS, Django `$@Model` ORM/AST Migrations/Argon2/JWT/OIDC/RBAC+ABAC/`AdminSite`, `TaskQueue`/Workflows/Cron/`SingleflightCache`/BM25/`TestClient`/OTel, Desktop Webview IPC + Capability ACL/`KeychainVault`/AutoUpdater (`$default`) | `$tier0_cache` / `$stmac` / SQLite / QUIC |
| **`$std::transforms`**                  | Signal, System & Integral Xforms | Continuous Fourier Series & CTFT/ICTFT/DTFT, DFT/FFT/IDFT/IFFT/STFT/CZT/NTT, Continuous/Discrete Laplace & Talbot/Stehfest/Weeks Inv-Laplace, Complex Z & Inv-Z (ROC/Jury/Contour), DCT/MDCT/DST/FWHT/DWT/CWT/Hilbert/Radon (`$default`) | `$tier0_cache` / `$tier1_vram` |
| **`$std::signals`**                     | Signals, Filters, State-Space & ADC/DAC | Arbitrary-order Butterworth/Chebyshev/Elliptic/Bessel/Linkwitz-Riley LP/HP/BP/BS/SOS/SVF & Remez/CIC/SavGol FIR, Windows, Nyquist & Resampling, Linear/Circular/OLS/OLA/UPOLS/NUPOLS/Volterra Convolve, State-Space (CCF/OCF/Modal/LQR) & Non-Linear Localization (Taylor/LPV/Lie/EKF/UKF/DF) + `$stmac`, ADCs/DACs (`ENOB`/`SFDR`), Welch/Bode (`$default`) | `$tier0_cache` / `$pl` / `$std::bus` |
| **`$std::fs`**                          | File System & NVMe               | Kernel-bypass direct NVMe I/O, file metadata, atomic file swaps                                                                                                                                     | `$vmem.$tier5_storage`        |
| **`$std::net`**                         | Network Sockets                  | Low-level TCP, UDP, QUIC, DPDK packet rings, socket channels                                                                                                                                        | `$vmem.$tier2_dram`           |
| **`$std::sync`**                        | Concurrency Primitives           | Atomic variables, lock-free ring buffers, barriers, channels                                                                                                                                        | `$vmem.$tier0_cache`          |
| **`$std::time`**                        | High-Resolution Timing           | Hardware cycle timers (`RDTSC`), nanosecond timestamps, sleep routines                                                                                                                              | Register / Cache              |
| **`$std::simd`**                        | Explicit Vectorization           | 128/256/512-bit explicit vector types (`f32x16`, `i64x8`), shuffle masks                                                                                                                            | CPU/GPU Vector Regs           |
| **`$std::crypto`** (`pkg: std-crypto`) | **7-File** Cryptography Package  | `$const_time`/`Zeroizing`/`AES-NI`/`SHA-NI`, `CtBigUint`/`F_p`/`NTT`/NIST `CtrDrbg` CSPRNGs, `SHA2`/`SHA3`/`SHAKE`/`BLAKE3`/`Poseidon2`/`HKDF`/`Argon2id`/`Shamir`, `AES-GCM-SIV`/`XChaCha20`/`Ascon`/`XTS`/`FPE`, `FFDHE`/`X25519`/`HPKE`/`Ed25519`/`Ristretto255`/`BLS12-381`/`FROST`/`ECVRF`, `ML-KEM`/`ML-DSA`/`SLH-DSA`/X.509/Noise/Double-Ratchet, `Bulletproofs`/`KZG`/`STARK`/`MPC`/`CKKS` (`$default`) | `$tier1_secure_sram` / `mlock` |
| **`$std::routines`**                    | Multi-Scale Routines & Pipelines | `$routine`/`$micro_routine`/`$nano_routine`, `$chan`, `$select`, serial/parallel `$pl`/`$pipeline`, `$worker_pool`, `$tc`, `$@` decorators (`$default`)                                              | `$vmem.$tier0_cache` / Regs   |
| **`$std::flowchart`**                   | Executable Flowcharts & Graphs   | Mermaid v11 parity + collision-free DSL (`->>`, `=>>`, `-?[guard]->>`, `-!>`, `<<-`), inbuilt `$if`/`$for`/`$switch`/`$jump`/`$try`, passed-in objects/`$stmac`, RCU swap (`$default` dep of `$pipeline`/`$pl`) | `$tier0_cache` / `$pl` Graph  |
| **`$std::graphics`**                    | 2D/3D Graphics, Ray & Path Trace | Bézier/NURBS curves, Pineda/MSDF rasterization, Marching Squares/Cubes & Dual Contouring, SAH/MBVH ray tracing, GGX/Disney MIS/ReSTIR path tracing, SVGF, NVIDIA DLSS/OFA/Reflex & AMD FSR 3.1/4 WMMA/Anti-Lag 2 Variable Frame Gen, IK/DQS/Spring/XPBD anim (`$default`) | `$tier1_vram` / SIMD / `$pl`  |
| **`$std::decorators`**                  | Custom Decorator Builder         | Simple flat `$dec` blocks, 1-line `dec_from_*` builders (`fn`/`class`/`struct`/`stmac`/`pipeline`/`container`), combinators (`$default`)                                                            | Compile-time / `$tier0_cache` |
| **`$std::profiler`**                    | Code Profiling & Complexity      | CPU/GPU usage, RAM/VRAM tracking, sub-sampling Big-O estimator & extrapolation, leak/efficiency audit (`$default`)                                                                                  | `$tier0_cache` / PMU / GPU    |
| **`$std::stl`**                         | STL Containers & Adaptors        | Sequence, ordered/unordered associative, adaptors, `$bitset`, `$span` (`<vector>`..`<span>`, `$default`)                                                                                            | `$vmem.$tier0_cache` / Regs   |
| **`$std::iter`, `$std::algorithms`**    | Iterators, Algorithms & Exec     | Iterator tags/adaptors, sorting/searching/numeric/parallel execution policies (`<iterator>`, `<algorithm>`, `<numeric>`, `<execution>`, `$default`)                                                 | `$vmem.$tier0_cache` / Regs   |
| **`$std::strings`, `$std::format`**     | Strings, CharConv & Format       | SSO strings, non-owning string views, locale-free `$charconv`, `$format`, `$regex` bridge (`$default`)                                                                                              | `$vmem.$tier0_cache`          |
| **`$std::streams`**                     | I/O Streams & Print              | Formatted/unformatted streams, `$fstream`, `$sstream`, `$iomanip`, `$syncstream`, fast `$print` (`$default`)                                                                                        | OS Page Cache / Buffers       |
| **`$std::numerics`**                    | Numerics, Complex & PRNG         | `<cmath>` routines, `$complex`, `$random` engines/distributions, `$valarray`, `$ratio`, `$numbers` constants (`$default`)                                                                           | FPU / SIMD / Regs             |
| **`$std::concurrency`**                 | Threads, Sync & Atomics          | `$jthread`/`$thread`, `$mutex`/`$shared_mutex`, `$atomic`, `$future`/`$async`, `$semaphore`, `$latch`, `$barrier` (`$default`)                                                                      | Kernel Futex / Cache Coherent |
| **`$std::memory`**                      | Memory, Allocators & PMR         | `$unique_ptr`/`$shared_ptr`, placement `$new`, polymorphic `$memory_resource`, `$scoped_allocator` (`$default`)                                                                                     | `$vmem.$tier0_cache`          |
| **`$std::memops`, `$std::cast`**        | Memory Ops & Safety Casts        | Bulk/crypto wipe, `MaybeUninit`, `Layout`, strict provenance, `Pin`, `$vmem` DMA/MPK/MTE, checked/`Pod`/`bit_cast`/`$dyn_cast`/`$transmute` (`$default`)                                            | All `$vmem` Tiers / Regs      |
| **`$std::except`**                      | Exceptions & System Error        | `$exception` hierarchy, `$stdexcept`, `$error_code`/`$error_condition`, stack unwind (`$default`)                                                                                                   | Thread Unwind Table           |
| **`$std::errors`**                      | Errors, Exceptions & Handling    | Full algebraic `Result`/`Option`/`Expected`, error chains, backtraces, POSIX/`$vmem` errors, `$try`/`$catch`/`$finally`/`$defer`, `$unwind`, hardware traps, resilience, custom errors (`$default`) | `$tier0_cache` / Unwind ABI   |
| **`$std::util`**                        | Vocabulary, Chrono & Functional  | `$pair`, `$tuple`, `$optional`, `$variant`, `$any`, `$expected`, `$chrono`, `$function`/`$bind`, `$source_location` (`$default`)                                                                    | Stack / Registers             |
| **`$std::traits`, `$std::concepts`**    | Type Traits, RTTI & Concepts     | Compile-time `$type_traits`, `$type_info`/`$type_index`, `$concepts` constraints (`$default`)                                                                                                       | Compile-time / `.rodata`      |
| **`$std::generics`, `$std::templates`** | Generics & Templates             | Type/NTTP/lifetime/HKT/GAT params, `$spec`, `if $comptime`, variadics/folds, `$template`, CRTP, `dyn Trait`, `TypeList` (`$default`)                                                                | Compile-time / `.rodata`      |
| **`$std::clib`**                        | C Standard Library Bridge        | C-compatibility headers `<cstdint>`..`<csignal>` with `$borrow_checker` FFI safety bounds (`$default`)                                                                                              | Stack / FFI Boundary          |
| **`$std:$file:csv`**                    | CSV / TSV / Fixed-Width Files    | RFC 4180 dialect, SIMD indexing, streaming reader/writer, serde, formula-injection guard (`$default`)                                                                                               | Stream / `$vmem` mmap         |
| **`$std:$file:json`**                   | JSON / JSONL / JSON5 / GeoJSON   | SIMD tape DOM, checkpointed `.jsonl` tailer/appender, JSON Pointer/Patch, Schema Draft-2020-12 (`$default`)                                                                                         | Stream / `$vmem` mmap         |
| **`$std:$file:excel`**                  | Excel / ODS Spreadsheets         | `.xlsx`/`.xlsm`/`.xls`/`.xlsb`/`.ods` workbook, SST, constant-memory streaming, formula AST (`$default`)                                                                                            | Stream / Heap                 |
| **`$std:$file:textdoc`**                | Plain Text, Logs & Markdown      | Buffered/mmap `TextFile`, live `LogTailer`, CommonMark+GFM AST, frontmatter, diff patcher (`$default`)                                                                                              | Stream / Heap                 |
| **`$std:$file:config`**                 | YAML, TOML, INI, Env & Props     | Comment/span-preserving round-trip, YAML 1.2 multi-doc, Billion-Laughs cap, `$secret` `.env` (`$default`)                                                                                           | Heap                          |
| **`$std:$file:markup`**                 | XML, HTML5, SVG, RSS & Plist     | StAX `XmlPullReader`, WHATWG HTML5 parser, XXE lockout, XPath 2.0/CSS selectors, XSS sanitizer (`$default`)                                                                                         | Stream / Heap                 |
| **`$std:$file:columnar`**               | Parquet, Arrow, Feather & ORC    | Zero-copy `$vmem` mmap `RecordBatch`, RowGroup/min-max/Bloom pruning, Zstd/Snappy/LZ4, VRAM DMA (`$default`)                                                                                        | `$vmem` / `$tier1_vram`       |
| **`$std:$file:office`**                 | PDF, DOCX, PPTX & RTF            | PDF XRef/object/content streams, BBox tables, AES-256, DOCX runs/tracked changes, PPTX slides (`$default`)                                                                                          | Stream / Heap                 |
| **`$std:$file:archive`**                | ZIP64, TAR, GZ, ZST & XZ         | Streaming central-directory ZIP64 & PAX/ustar TAR, Zip-Slip canonicalizer, bomb ratio guard (`$default`)                                                                                            | Stream                        |
| **`$std:$file:binaryfmt`**              | SQLite, Safetensors, NPY & HDF5  | Zero-copy `$vmem` mmap `.safetensors`/`.npy`/`.npz` -> DRAM/VRAM, SQLite3 B-tree/WAL, HDF5 (`$default`)                                                                                             | `$vmem` / `$tier1_vram`       |
| **`$std:$file:media`**                  | Image, Audio & Video Formats     | PNG/JPEG/WebP/AVIF/GIF/TIFF pixel buffers, EXIF scrub, WAV/FLAC/MP3 audio, ISO-BMFF MP4 (`$default`)                                                                                                | Stream / `$vmem` mmap         |

## 2. Standard Library Ingestion Example

```vetra
# Importing specific Standard Library modules
$import: $std::io;
$import: $std::math::matrix;
$import: $std::simd::f32x16;

$fn:"compute_eigenvalues"(matrix.Mat4x4 input) -> f32x16 {
    ret matrix.solve_eigen(input);
}
```

## 3. Core Standard Libraries (`std-*` / `$default`) vs. Non-Standard Package Libraries (`lib-*` / `$installed`)

- **Core Standard Libraries (`std-*-library.md`, `$std::*` / `$std:$file:*`, `$default` scope — 93 specs)**: Built directly into the compiler toolchain (`std-advanced-math`, `std-advmath-calculus-limits`, `std-advmath-combinatorics-prob`, `std-advmath-diffeq`, `std-advmath-geometry-fields`, `std-advmath-roots-optimize`, `std-advmath-series-approx`, `std-algo`, `std-backend`, `std-backend-api`, `std-backend-desktop`, `std-backend-fullstack`, `std-backend-orm-auth`, `std-backend-workers`, `std-bus`, `std-clib`, `std-collections`, `std-compress`, `std-concepts-and-traits`, `std-concurrency`, `std-crypto`, `std-crypto-dh-ecc`, `std-crypto-hash-kdf`, `std-crypto-math-rng`, `std-crypto-pq-protocols`, `std-crypto-symmetric`, `std-crypto-zk-mpc-fhe`, `std-daemon`, `std-decorators`, `std-devtools`, `std-devtools-cli`, `std-devtools-firmware`, `std-devtools-gui`, `std-devtools-sysdev`, `std-devtools-tui`, `std-devtools-webui`, `std-disp`, `std-driver`, `std-encoding`, `std-engine`, `std-errors-and-exceptions`, `std-exceptions`, `std-file-archive-bundle`, `std-file-csv-tsv`, `std-file-excel`, `std-file-json-jsonl`, `std-file-media-formats`, `std-file-parquet-arrow`, `std-file-pdf-docx`, `std-file-sqlite-hdf5-binary`, `std-file-text-markdown`, `std-file-xml-html`, `std-file-yaml-toml-ini`, `std-firmware`, `std-flowchart`, `std-fs`, `std-generics-and-templates`, `std-graphics`, `std-hash`, `std-io`, `std-iterators-and-algorithms`, `std-kernel`, `std-linalg-decompositions-solvers`, `std-linalg-polynomials`, `std-linalg-tensors`, `std-linalg-vectors-matrices`, `std-math`, `std-matrix-tensor`, `std-mem`, `std-memory-ops-and-casting`, `std-memory-resources`, `std-net`, `std-numerics`, `std-process`, `std-profiler`, `std-regex`, `std-routines`, `std-science`, `std-science-electrical-powersystems`, `std-science-electrodynamics`, `std-science-mechanics-kinematics`, `std-science-optics`, `std-science-quantum`, `std-science-thermodynamics`, `std-signals`, `std-simd`, `std-stl-containers`, `std-streams`, `std-strings-and-format`, `std-sync`, `std-time`, `std-transforms`, `std-utilities`).
- **Non-Standard Infrastructure & Domain Package Libraries (`lib-*-library.md`, `$lib::*`, `$installed` scope — 16 specs)**: Server-derived networking, distributed systems, and hardware/software virtualization packages distributed via `registrar.pkg.yml`:
  - **Networking & Distributed Design (`8` specs)**: `lib-net-edge`, `lib-net-nat`, `lib-sys-cluster`, `lib-sys-ipc`, `lib-sys-mq-streaming`, `lib-sys-observability-security`, `lib-sys-proc-sandbox`, `lib-sys-storage-distrib`.
  - **Hardware & Software Virtualization / Isolation (`8` specs)**: `lib-virt-cgroup`, `lib-virt-container`, `lib-virt-enclave`, `lib-virt-hypervisor`, `lib-virt-memory`, `lib-virt-sandbox`, `lib-virt-virtio`, `lib-virt-wasm`.

---

# 5. PACKAGE BUILD LIFECYCLE STATE MACHINE ($stmac)

The compilation and package assembly pipeline is governed by a state machine driver:

- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_unresolved {
    $id: 0;
    $name: "UNRESOLVED";
}

$struct: $state_resolved {
    $id: 1;
    $name: "RESOLVED";
}

$struct: $state_built {
    $id: 2;
    $name: "BUILT";
}

$struct: $state_checksum_verified {
    $id: 3;
    $name: "CHECKSUM_VERIFIED";
    $sha256_ok: bool;
}

$struct: $state_artifact_cached {
    $id: 4;
    $name: "ARTIFACT_CACHED";
    $cache_path: str;
}

$struct: $state_published {
    $id: 5;
    $name: "PUBLISHED";
    $registry_url: str;
}

# Package resolution state machine
$stmac: ($name <- "package_builder_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_unresolved;

    $transition: ($from <- &$state_unresolved, $to <- &$state_resolved, $guard <- (lockfile_verified == true)){
        $current_state <- &$state_resolved;
    }

    $transition: ($from <- &$state_resolved, $to <- &$state_checksum_verified, $guard <- (hash_matched == true)){
        $current_state <- &$state_checksum_verified;
    }

    $transition: ($from <- &$state_checksum_verified, $to <- &$state_built, $guard <- (compilation_success == true)){
        $current_state <- &$state_built;
    }

    $transition: ($from <- &$state_built, $to <- &$state_artifact_cached, $guard <- (cached_ok == true)){
        $current_state <- &$state_artifact_cached;
    }

    $transition: ($from <- &$state_artifact_cached, $to <- &$state_published, $guard <- (publish_signed == true)){
        $current_state <- &$state_published;
    }
}
```
