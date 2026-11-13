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
| **`$std::io`**                          | Direct Input/Output              | Console I/O, Python `io` (`IOBase`/`BytesIO`/`StringIO`/`TextIOWrapper`), `mmap.MmapRegion`, `selectors.DefaultSelector`, `io_uring`/`IOCP` | `$vmem.$tier2_dram`           |
| **`$std::math`**                        | Advanced Mathematics             | Floating-point functions (`sin`, `cos`, `sqrt`), matrix linear algebra, FFT                                                                                                                         | `$vmem.$tier0_cache`          |
| **`$std::advmath`** (`pkg: std-advmath`)| **7-File** Higher Math & SciPy Pkg | Limits/L'Hôpital/Wynn, Forward/Reverse Auto-Diff (`scipy.differentiate`), `GK21`/`quad`/`qmc_quad`/`cubature`, Area/Volume & Vector Fields + `scipy.spatial` (`KDTree`/`Delaunay`/`Voronoi`/`ConvexHull`/`distance`/`Rotation`/`Slerp`), ODE/`BDF`/`Radau`/`solve_ivp`/`solve_bvp`/`PDE`/`SDE`, `BrentQ`/`Aberth` + `scipy.optimize` (`minimize`/`milp`/`curve_fit`) + `scipy.odr`, `Taylor`/`Maclaurin`/Faulhaber + `scipy.interpolate` + `scipy.special`, Permutations/`scipy.stats` (`rv_continuous`/`discrete`/`qmc`/tests) + `scipy.cluster` (`vq`/`hierarchy`) (`$default`) | `$tier0_cache` / `$tier1_vram` / `$pl` |
| **`$std::linalg`** (`pkg: std-linalg` / `$std::numpy` / `$std::torch`)  | **5-File** NumPy, PyTorch Tensor & Matrix Pkg | Full NumPy `NDArray`/`UFunc`/`ma`/`strings`/`memmap`/`random.Generator` (36 dists), PyTorch Tensor & Matrix engine (`TorchTensor`/`UntypedStorage`/`TypedStorage`/`TensorDevice`/`TensorDType`/`AcceleratorStream`/`TensorAutograd`/`vmap`, excluding `torch.nn`/`torch.optim`), Vectors (`dot`/`cross`/metric), Matrices (`expm`/`logm`/`sqrtm`/`funm`/`toeplitz`/`hadamard`) + `TorchMatrixOps` (`bmm`/`tensordot`/`einsum`) + `scipy.sparse` (7 formats) + `TorchSparseTensorOps` (COO/CSR/CSC/BSR/BSC) + `scipy.sparse.csgraph`, `scipy.linalg` + `interpolative` + `sparse.linalg` + batched `TorchLinAlg` (`cholesky`/`qr`/`lu`/`ldl`/`eig`/`svd`/`solve`/`lstsq`/`pinv`), Tensors (`einsum`/`t-Product`/`CP`/`HOSVD`/`TT` + `scipy.ndimage` + `TorchTensorOps`/`NestedTensor`/`MaskedTensor`/`NamedTensor`/`TensorQuantOps`), and full `numpy.polynomial` (`$default`) | `$tier0_cache` / `$tier1_vram` / AMX |
| **`$std::science`** (`pkg: std-science`)| **7-File** Physics, EE & Quantum Pkg | CODATA SI Units/`Quantity`, Kinematics (distance/speed/accel/**jerk**/force/momentum/kinetic+pot energy), Rotational (inertia tensor/torque/Euler/angular momentum), Electrodynamics (Coulomb/Lorentz/Biot–Savart/Maxwell `FDTD`), Thermodynamics (EOS/Enthalpy/Helmholtz/**Gibbs Free Energy $G$**/statmech), Machines/Power Systems/Switchgear (Transformers/IM/SM/Load Flow/Cassie–Mayr Arc/IDMT Relays), Optics (Lenses/Mirrors/`ABCD`/Fresnel/Fabry–Pérot), Quantum (`Uncertainty`/`TISE`/`TDSE`/Perturbation/`WKB`/`Dirac`/QED/Qubits) (`$default`) | `$tier0_cache` / `$tier1_vram` / `$stmac` |
| **`$std::devtools`** (`pkg: std-devtools`)| **7-File** Frontend & SysDev Pkg | Web UI/UX (Signals/VDOM/SSR/CSSOM/Tokens/WCAG/HMR), TUI (`termios`/ConPTY/Diff `CellBuffer`/Kitty/Widgets), CLI (`$@Cli`/Completions/`MultiProgress`/REPL), Firmware (LD/ELF/`SVD`/UF2/MCUboot/SWD/`RTT`/`WCET`), SysDev (`daemon`/`kernel`/`engine`/`driver` Inspectors/Fuzzers/QEMU/`VirtPCI`), GUI (Retained/IMGUI/Inspector/UIA/SSIM) (`$default`) | `$tier0_cache` / `$stmac` / PTY / Probe |
| **`$std::backend`** (`pkg: std-backend`)  | **6-File** Backend & Full-Stack Pkg | HTTP/1.1–3 + TLS/Middleware/`DiContainer`, Next.js/React App-Router + `RSC` Flight + `$@ServerAction` + `ISR`/`PPR`, FastAPI Extractors + OpenAPI 3.1/GraphQL/gRPC/WS, Django `$@Model` ORM/AST Migrations/Argon2/JWT/OIDC/RBAC+ABAC/`AdminSite`, `TaskQueue`/Workflows/Cron/`SingleflightCache`/BM25/`TestClient`/OTel, Desktop Webview IPC + Capability ACL/`KeychainVault`/AutoUpdater (`$default`) | `$tier0_cache` / `$stmac` / SQLite / QUIC |
| **`$std::transforms`**                  | Signal, System & Integral Xforms | Continuous Fourier Series & CTFT/ICTFT/DTFT, DFT/FFT/IDFT/IFFT/STFT/CZT/NTT, Continuous/Discrete Laplace & Talbot/Stehfest/Weeks Inv-Laplace, Complex Z & Inv-Z (ROC/Jury/Contour), DCT/MDCT/DST/FWHT/DWT/CWT/Hilbert/Radon (`$default`) | `$tier0_cache` / `$tier1_vram` |
| **`$std::signals`**                     | Signals, Filters, State-Space & ADC/DAC | Arbitrary-order Butterworth/Chebyshev/Elliptic/Bessel/Linkwitz-Riley LP/HP/BP/BS/SOS/SVF & Remez/CIC/SavGol FIR, Windows, Nyquist & Resampling, Linear/Circular/OLS/OLA/UPOLS/NUPOLS/Volterra Convolve, State-Space (CCF/OCF/Modal/LQR) & Non-Linear Localization (Taylor/LPV/Lie/EKF/UKF/DF) + `$stmac`, ADCs/DACs (`ENOB`/`SFDR`), Welch/Bode (`$default`) | `$tier0_cache` / `$pl` / `$std::bus` |
| **`$std::control`** (`pkg: std-control`) | **Control Systems** Package (`$std::control`) | Depends on `std-transforms`/`std-signals`/`std-linalg`/`std-advmath`: SISO/MIMO `TransferFunction`/`ZeroPoleGain`/`FRD`/`pade`/`lft`/`MasonGainEngine`, Laplace/$Z$ $\leftrightarrow$ State-Space (`CCF`/`OCF`/`Modal`/`Jordan`/`Gilbert`/`Balanced`/`Wolovich`/`dss`/`markov_to_ss`/`c2d`/`d2c`), `routh_hurwitz`/`jury`/`kharitonov`/`bode`/`nyquist`/`nichols`/`rlocus`/`allmargin`/`h2_norm`/`hinfinity_norm`/`rga`, 1-DOF/2-DOF Anti-Windup `PidController` & 8 `PidTuner` rules + `SmithPredictor`/`IMC`, State-Feedback (`acker`/`place_kn`/`lqr`/`dlqr`/`lqi`) & Observers (`Luenberger`/`ReducedOrder`/`DOB`/`ESO`/`KalmanFilterSS`/`lqg`/`lqg_ltr`), `balred`, `hinfsyn`/`mussv`, `MPC`/`NMPC`, `SMC`/`MRAC`/`CLF-CBF-QP`, `N4SID`/`ERA`/`SINDy` (`$default`) | `$tier0_cache` / `$pl` / `$stmac` |
| **`$std::ml`** (`pkg: std-ml` / `$std::sklearn`) | **6-File** Scikit-Learn ML Package | Core (`BaseEstimator`/`TransformerMixin`/`ClassifierMixin`/`RegressorMixin`/`ClusterMixin`/`MetaEstimatorMixin`/`OutlierMixin`/`MlEstimatorLifecycleStateMachine`), Preprocessing/Impute/Features (`StandardScaler`/`OneHotEncoder`/`ColumnTransformer`/`SimpleImputer`/`KNNImputer`/`IterativeImputer`/`TfidfVectorizer`/`SelectKBest`/`RFE`/`RFECV`), Linear/SVM/Neighbors/Bayes/GP (`LinearRegression`/`Ridge`/`Lasso`/`ElasticNet`/`LogisticRegression`/`SGDClassifier`/`SVC`/`SVR`/`KNeighborsClassifier`/`GaussianNB`/`LinearDiscriminantAnalysis`/`GaussianProcessRegressor`/`PLSRegression`), Trees/Ensembles/NN (`DecisionTreeClassifier`/`RandomForestClassifier`/`HistGradientBoostingClassifier`/`BaggingClassifier`/`VotingClassifier`/`StackingClassifier`/`IsolationForest`/`MLPClassifier`/`OneVsRestClassifier`), Unsupervised/Manifold (`KMeans`/`DBSCAN`/`HDBSCAN`/`OPTICS`/`AgglomerativeClustering`/`SpectralClustering`/`GaussianMixture`/`PCA`/`NMF`/`TruncatedSVD`/`FastICA`/`UMAP`-parity `TSNE`/`Isomap`/`LLE`), Pipelines/Eval/Datasets (`Pipeline`/`make_pipeline`/`GridSearchCV`/`RandomizedSearchCV`/`HalvingGridSearchCV`/`StratifiedKFold`/`TimeSeriesSplit`/`CalibratedClassifierCV`/all `sklearn.metrics` & `sklearn.datasets`) (`$default`) | `$tier0_cache` / `$pl` / `$stmac` |
| **`$std::dl`** (`pkg: std-dl` / `$std::torch::dl` / `$std::tf` / `$std::keras`) | **6-File** PyTorch & TensorFlow/Keras DL Pkg | Reuses `$std::linalg` matrix/tensor ops without duplication and executes via the native [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md) (`E6006` `GradientOverflowNanError`, `E6007` `SyntheticGradDivergenceError`, Phase-0 `__wube_*__` startup JIT & tiered `$vmem` offload); enforces the **9-member Parametric Container Family (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)** with strict gradient/updation exclusivity (`ERR_NON_PARAMETRIC_GRAD_CONTAINER`) & forced-`$static` capture inside `$ppl` (`ERR_PPL_NON_STATIC_CONTAINER`) so LLM/Transformer/MoE gradients never sever: Core (`Module`/`Sequential`/`ParamPipelineContainer`/`ModuleList`/`TfVariable`/`GradientTape`/`TfFunction`/`KerasModel`/`GradientFlowAuditor`/`ReversibleResidualBlock`/`SyntheticGradientCritic`/`FeedbackAlignmentBridge`/`ForwardForwardTrainer`/`DlTrainingLifecycleStateMachine`), Layers/Losses/Init (`Linear`/`Dense`/`Conv1d..3d`/`GroupedQueryAttention`/`MixtureOfExpertsLayer`/15 Padding/29 Activations/41 Losses/15 Initializers/`NNInit`/`NNUtils`), Optimizers/Schedules/Callbacks/Metrics (`SGD`/`AdamW`/`Muon`/`SAMOptimizer`/`SophiaG`/`AdaptiveGradClipper`/`OneCycleLR`/`AveragedModel`/Callbacks/`Metric`s), Data/AMP/Distributions (`DataLoader`/`TfDataset`/`AutocastGuard`/`GradScaler`/`ActivationCheckpoint`/`SelectiveCheckpointPlan`/37 Distributions/19 Bijectors), Distributed/Compile/Deploy (`DDP`/`FSDP`/`DTensor`/`PipelineStage`/`Schedule1F1B`/`ScheduleZBVZeroBubble`/`torch.compile`/`FxTracer`/`AoQuantization`/`TFLiteConverter`), Domain Ops & Trainer (`VisionOps`/`VisionBackbones`/`AudioDlTransforms`/`DecoderOnlyLLM`/`MoETransformerLM`/`HybridMoETransformerLM`/`DlTrainer`) + collision-free Hybrid ML+DL `$ppl` lanes (`ml::*`/`dl::*`/`bridge::*`, `E6004`/`E6005`) (`$default`) | `$tier1_vram` / `$tier0_cache` / `$ppl` / `$pl` |
| **`$std::data`** (`pkg: std-data` / `$std::tensordata` / `$std::torch::data` / `$std::tf::data`) | **Exhaustive DataLoader & TensorData Pkg** | Full PyTorch `torch.utils.data` (`Dataset`/`IterableDataset`/`TensorDataset`/`NamedTensorDataset`/`StackDataset`/`ConcatDataset`/`ChainDataset`/`Subset`/`random_split`/all Samplers/`DistributedDynamicBatchSampler`/`EpochResumeSampler`/`DataLoader`/`WorkerInfo`/`default_collate`/`packed_llm_sequence_collate`), `torchdata` `DataPipe` (`|>` streaming), TensorFlow `tf.data.Dataset` + `DatasetOptions`/`AUTOTUNE`, zero-copy `$vmem` `io_uring` `SQPOLL` + `Origin ± Delta` prefetching across `MemoryMappedTensorStore`/`TokenizedMemmapDataset`/`ParquetTensorDataset`/`ArrowIpcTensorDataset`/`SafetensorsShardDataset`/`Hdf5TensorDataset`/`LmdbKvDataset`/`WebDatasetTarStream`/`TfRecordShardStream`/`ImageFolderDataset`/`AudioClipDataset`/`TabularTensorDataset`, resumable single-slot hot checkpointing (`E8314`), and `E8401..E8408` (`$default`) | `$vmem` (`$tier1_vram` / `$tier2_dram` / `$tier5_storage`) |
| **`$std::model`** (`pkg: std-model` / `$std::model::io` / `$std::model::bridge`) | **Vetra Native Model, Pipeline, Graph & FSM Format Pkg** | Zero-copy, no-arbitrary-code-exec 64B/4KiB-aligned formats: `.vts` (Tensor Safe), `.vtm` (Trained Model), `.vml` (ML Artifact), `.vtg` (Traced Graph), `.vckpt` (Hypercompressed AEAD Checkpoint), `.vtd` (`Origin ± Delta` LoRA/PEFT), `.vpl` (`$pl`/`$ppl`/`$flowchart` pipeline archive), `.vgr`/`.vtr` (`$graph`/`$trees`), `.vsm` (`$stmac` FSM archive) + `transfer_artifact` & `ERR_MDL_001..024` (`$default`) | `$vmem` (`$tier1_vram` / `$tier2_dram` / `$tier5_storage`) |
| **`$std::quant`** (`pkg: std-quant` / `torchao` / `bnb` / `awq` / `gptq` / `exl2` / `gguf` / `peft` / `optimum` / `quanto` / `inc` / `modelopt` / `ort`) | **Quantization & Low-Bit Compression Pkg** | `torchao` (`INT8`/`INT4`/`FP8`/`UIntx`/2:4 sparsity), `bitsandbytes` (`LLM.int8`/`NF4`/`PagedAdamW8bit`), `AutoAWQ`, `AutoGPTQ`, `ExLlamaV2` (`EXL2` mixed `bpw`), `GGUF` k/i-quants + `imatrix`, `PEFT`/QLoRA (`.vtd`), `Optimum`/`Quanto`, `Intel Neural Compressor`, `NVIDIA ModelOpt` (`NVFP4`/`FP8`), `ONNX Runtime` QDQ, `SmoothQuant`/`SpinQuant`/KV-cache, `$QuantLifecycleFSM` & `ERR_QNT_001..024` (`$default`) | `$vmem` (`$tier1_vram` / `$tier0_cache` / MPU) |
| **`$std::serialize`** (`pkg: std-serialize` / `$std::marshal` / `$std::serialize::wire` / `$std::serialize::zerocopy` / `$std::serialize::bridge`) | **Vetra Object Serialization, Zero-Copy Arena & Code Marshal Pkg** | Zero-arbitrary-code-exec 64B/4KiB-aligned `.vobj` (object graphs + cyclic `ObjectId` + closed `TypeRegistry`), `.vmar` (deterministic bytecode/AST/const-pool marshal), `.vzbuf` (relocatable `RelPtr`/`RelSlice` `$vmem` arena), `Serialize`/`Deserialize`/`Marshal`/`ZeroCopyView` traits, `$@derive`/`$@ser`, wire codecs (`VBW`/CBOR/MsgPack/BSON/Protobuf/FlatBuf), `$ObjectSerializeFSM` & `ERR_SER_001..024` (`$default`) | `$vmem` (`$tier1_vram` / `$tier2_dram` / `$tier3_cxl`) |
| **`$std:$file:stores`** (`pkg: std-file-stores` / `$std:$file:stores::ml` / `schema` / `sci` / `convert`) | **External & Polyglot Store Formats Pkg** | Sandboxed zero-arbitrary-code-exec reader, `$vmem` mapper & bidirectional Vetra converter for `.pt`/`.pth`/`.ptl`, `.safetensors` (single + sharded `index.json`), `.joblib`, `.pkl`/`.dill`/`.pyc`, `.gguf`, `.onnx`, `.keras`/`.tflite`/`SavedModel`, `.pmml`/`.mlmodel`, `.proto`/`.pb`/`.pbtxt`, `.fbs`/`.capnp`, `.avro`/`.thrift`/`.ion`, `.mat`/`.rds`/`.sst`, `$ExternalStoreFSM` & `ERR_EXT_001..024` (`$default`) | `$vmem` (`$tier1_vram` / `$tier2_dram` / `$tier5_storage`) |
| **`$std::fs`**                          | File System & NVMe               | Python `pathlib.Path`/`PurePath`, `glob`/`fnmatch`, `shutil`, `tempfile` (`NamedTemporaryFile`), `FileLock`, direct NVMe I/O, atomic swaps                                                         | `$vmem.$tier5_storage`        |
| **`$std::net`**                         | Low-Level Sockets, `Twisted` & `Scapy` | Raw `socket`/`socketserver` TCP/UDP/Unix sockets & `getaddrinfo`, TLS 1.2/1.3 & QUIC (`TlsConnector`/`TlsAcceptor`), event-driven `Twisted` (`Deferred`/`Reactor`/`Protocol`/`Endpoint`), `Scapy` (`Ether`/`IP`/`TCP`/`UDP`/`DNS`/`ICMP`/`AsyncSniffer`/`sr`/`sniff`/PCAP), DPDK rings (`$default`) | `$vmem.$tier2_dram`           |
| **`$std::ssl`** (`std-ssl-tls`, `$std::openssl`, `$std::certifi`) | **Python `ssl` & `pyOpenSSL` Library** | Full Python `ssl` (`SSLContext`/`SSLSocket`/`SSLObject`/`MemoryBIO`/`SSLSession`/flags/`create_default_context`/`match_hostname`) + `pyOpenSSL` (`OpenSSL.SSL`, `OpenSSL.crypto`, `OpenSSL.rand` — SNI/ALPN/OCSP/DTLS/keylog/`export_keying_material`/`OpenSslX509*`/`PKCS12`/`PKCS7`) + `Certifi` (`$default` `#109`) | `$vmem.$tier2_dram` / `mlock` |
| **`$std::http`** (`std-http-client`, `requests`/`httpx`/`urllib3`/`curl_cffi`) | **HTTP Clients, Pooling & TLS Impersonation** | Sync `Requests` (`Session`/`HTTPAdapter`/`PreparedRequest`/Auth/Cookies), Async/HTTP/2 `HTTPX` (`HttpxClient`/`AsyncClient`/`MockTransport`/`ASGITransport`/`WSGITransport`), `urllib3` (`PoolManager`/`ProxyManager`/`Retry`), browser TLS/JA3/HTTP2 fingerprint spoofing `curl_cffi` (`CurlCffiSession`/`CurlCffiAsyncSession`/`CurlWebsocket`) (`$default` `#110`) | `$vmem.$tier2_dram` / `$vmem.$tier0_cache` |
| **`$std::browser`** (`std-browser-scraping`, `playwright`/`selenium`/`scrapy`/`crawlee`) | **Browser Automation & Web Crawling** | Headless `Playwright` (`Page`/`Locator`/`BrowserContext`/`Route`/`CDPSession`/`Tracing`), `Selenium` (`WebDriver`/`WebElement`/`ActionChains`/`WebDriverWait`), high-volume `Scrapy` (`Spider`/`LinkExtractor`/`ItemPipeline`/`CrawlerProcess`), `Crawlee` (`PlaywrightCrawler`/`BeautifulSoupCrawler`/`RequestQueue`/`CrawleeDataset`/`SessionPool`) (`$default` `#111`) | `$vmem.$tier2_dram` |
| **`$std::net::automation`** (`std-net-automation`, `paramiko`/`netmiko`/`napalm`) | **SSH2, SFTP & Multi-Vendor NetOps** | `Paramiko` (`SSHClient`/`SSHTransport`/`SFTPClient`/host keys/`SSHConfig`), `Netmiko` (`ConnectHandler`/`BaseConnection`/`SSHDetect`/`NetmikoFileTransfer`), `NAPALM` (`NetworkDriver`/`get_network_driver`/commit-rollback), `Nornir` (`NornirRunner`/`Inventory`), `ncclient` NETCONF, `Scrapli`, `TextFSM`, `IpNetwork` (`$default` `#112`) | `$vmem.$tier2_dram` / `mlock` |
| **`$std::sync`**                        | Concurrency Primitives           | Atomic variables, lock-free ring buffers, barriers, channels                                                                                                                                        | `$vmem.$tier0_cache`          |
| **`$std::time`**                        | High-Resolution Timing           | Hardware cycle timers (`RDTSC`), nanosecond timestamps, sleep routines                                                                                                                              | Register / Cache              |
| **`$std::simd`**                        | Explicit Vectorization           | 128/256/512-bit explicit vector types (`f32x16`, `i64x8`), shuffle masks                                                                                                                            | CPU/GPU Vector Regs           |
| **`$std::crypto`** (`pkg: std-crypto`) | **8-File** Cryptography & PKI Package | `$const_time`/`ConstantTime.bytes_eq`/`Zeroizing`/PyCA exceptions (`E7001..E7011`), `CtBigUint`/`F_p`/`NTT`/CSPRNGs/`Secrets`, `Hash`/`Hashlib`/`XOFHash`/`SHA2`/`SHA3`/`BLAKE2`/`BLAKE3`/`HMAC`/`CMAC`/`KMAC`/`HKDF`/`Argon2id`/`PBKDF2HMAC`/`KBKDF`/`HOTP`/`TOTP`, `Fernet`/`MultiFernet`/streaming `Cipher`/`Mode` (`CBC`/`CTR`/`GCM`/`XTS`)/AEADs/`PKCS7`/`KeyWrap`, `DH`/`ECDH`/`ECDSA` (18 curves)/`Ed25519`/`Ed448`/`X25519`/`X448`/`BLS12-381`/`BN254`/`MuSig2`/`FROST`, `RSA`/`DSA`/`ML-KEM`/`ML-DSA`/`FN-DSA`/`SLH-DSA`/Noise/`TLS 1.3`, full `X.509` Cert/CSR/CRL/`OCSP`/`PKCS12`/`PKCS7`/PEM-DER-SSH `serialization`/`PolicyBuilder` & `ServerVerifier`, `Groth16`/`PLONK`/`STARK`/`MPC`/`BFV`/`TFHE`/`CKKS` (`$default`) | `$tier1_secure_sram` / `mlock` |
| **`$std::routines`**                    | Multi-Scale Routines & Pipelines | `$routine`/`$micro_routine`/`$nano_routine`, `$chan`, `$select`, serial/parallel `$pl`/`$pipeline`, `$worker_pool`, `$tc`, `$@` decorators (`$default`)                                              | `$vmem.$tier0_cache` / Regs   |
| **`$std::flowchart`**                   | Executable Flowcharts & Graphs   | Mermaid v11 parity + collision-free DSL (`->>`, `=>>`, `-?[guard]->>`, `-!>`, `<<-`), inbuilt `$if`/`$for`/`$switch`/`$jump`/`$try`, passed-in objects/`$stmac`, RCU swap, `$ppl`/`$parampipeline` differentiable lowering (`$default` dep of `$pipeline`/`$pl`/`$ppl`) | `$tier0_cache` / `$ppl` / `$pl` |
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
| **`$std::future`, `$std::annotations`, `$std::typing`, `$std::types`** (`pkg: std-typing`) | **Language Feature Flags, Annotations & Typing Pkg** | `FutureFeature` (`annotations`/`deferred_annotations`/`division`/`generators`/etc.), `AnnotationFormat`/`ForwardRef`/`get_annotations`, `TypeVar`/`ParamSpec`/`TypeVarTuple`/`Generic`/`Protocol`/`TypedDict`/`NamedTuple`/`NewType`/`TypeAliasType`/`TypeGuard`/`TypeIs`/`override`/`overload`/`dataclass_transform`/`SimpleNamespace`/`MappingProxyType` (`$default`) | `$vmem.$tier2_dram` / `$comptime` |
| **`$std::collections`, `$std::collections::abc`** (`pkg: std-collections-abc`) | **High-Level Collections & ABC Traits Pkg** | `Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`, and all 26 `collections::abc` traits (`Container`, `Iterable`, `Iterator`, `Generator`, `Sequence`, `MutableSequence`, `Set`, `MutableSet`, `Mapping`, `MutableMapping`, `Awaitable`, `Coroutine`, `AsyncGenerator`, `Buffer`) backed by SwissTable & `$vmem` (`$default`) | `$vmem.$tier2_dram`           |
| **`$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref`, `$std::inspect`** (`pkg: std-functional-dataclasses`) | **Functional, Dataclasses & Introspection Pkg** | `@dataclass`/`field`/`asdict`/`replace`, `Enum`/`IntEnum`/`StrEnum`/`Flag`/`IntFlag`/`auto`/`@unique`, `partial`/`lru_cache`/`cache`/`singledispatch`/`wraps`/`reduce`/`total_ordering`, all 20+ `itertools` (`count`/`cycle`/`batched`/`chain`/`groupby`/`islice`/`tee`/`product`/`permutations`/`combinations`), `contextmanager`/`ExitStack`/`AsyncExitStack`/`suppress`, `ABC`/`@abstractmethod`, `copy`/`deepcopy`, `WeakRef`/`WeakKeyDictionary`/`WeakValueDictionary`/`finalize`, `Signature`/`Parameter`/`signature`/`getmembers` (`$default`) | `$vmem.$tier2_dram` / `$comptime` |
| **`$std::clib`**                        | C Standard Library Bridge        | C-compatibility headers `<cstdint>`..`<csignal>` with `$borrow_checker` FFI safety bounds (`$default`)                                                                                              | Stack / FFI Boundary          |
| **`$std:$file:csv`**                    | CSV / TSV / Fixed-Width Files    | Python `csv` (`DictReader`/`DictWriter`/`Sniffer`/`DialectRegistry`/`QUOTE_*`), RFC 4180, SIMD indexing, FWF, schema infer, formula guard (`$default`)                                               | Stream / `$vmem` mmap         |
| **`$std:$file:json`**                   | JSON / JSONL / JSON5 / GeoJSON   | Python `json` (`load`/`dump`/`JSONDecoder`/`JSONEncoder`), `ijson` SAX events, SIMD tape DOM, `.jsonl` tailer, RFC 6901/6902, Draft-2020-12 Schema (`$default`)                                     | Stream / `$vmem` mmap         |
| **`$std:$file:excel`**                  | Excel / ODS Spreadsheets         | `openpyxl` (`Workbook`/`Worksheet`/`Cell`/styles/charts/tables/filters), `xlsxwriter` streaming, `xlrd`/`.xlsb`/`.ods`, formula DAG (`$default`)                                                   | Stream / Heap                 |
| **`$std:$file:textdoc`**                | Plain Text, Logs & Markdown      | `fileinput`/`linecache`/`difflib` (`SequenceMatcher`/`Differ`/`HtmlDiff`/`unified_diff`), `chardet`, `LogTailer`, CommonMark+GFM AST (`$default`)                                                   | Stream / Heap                 |
| **`$std:$file:config`**                 | YAML, TOML, INI, Env & Props     | `PyYAML`/`ruamel.yaml` (`SafeLoader`/YAML 1.2/Billion-Laughs cap), `tomllib`/`tomli_w` CST round-trip, `configparser`, `dotenv` `$secret` (`$default`)                                               | Heap                          |
| **`$std:$file:markup`**                 | XML, HTML5, SVG, RSS & Plist     | `ElementTree`/`XMLPullParser`/`defusedxml` XXE lockout, `lxml` XPath/XSLT/XSD, `HTMLParser`/`BeautifulSoup4`/`Selectolax`/`Trafilatura`/CSS selectors, `plistlib`, XSS sanitizer (`$default`) | Stream / Heap                 |
| **`$std:$file:columnar`**               | Parquet, Arrow, Feather & ORC    | `pyarrow` (`RecordBatch`/`ArrowTable`/`ArrowSchema`/IPC/`feather`/`orc`/`DatasetScanner`), RowGroup/min-max/Bloom pruning, VRAM DMA (`$default`)                                                    | `$vmem` / `$tier1_vram`       |
| **`$std:$file:office`**                 | PDF, DOCX, PPTX & RTF            | `pypdf` (`PdfReader`/`PdfWriter`/`PageObject`/AcroForm/AES-256), `pdfplumber` BBox/`PdfRedactor`, `python-docx`, `python-pptx` (`$default`)                                                          | Stream / Heap                 |
| **`$std:$file:archive`**                | ZIP64, TAR, GZ, ZST & XZ         | Python `zipfile` (`ZipFile`/`ZipInfo`), `tarfile` (`TarFile`/`TarInfo`/PEP 706 filters), `shutil` archives, Zip-Slip canonicalizer, bomb ratio guard (`$default`)                                     | Stream                        |
| **`$std:$file:binaryfmt`**              | SQLite, `shelve`/`dbm`, NPY & HDF5 | Python `sqlite3` DB-API 2.0/WAL/`SqliteBlob`/`aggregate`/`window_function`, `dbm`/`shelve` (`Shelf`/`DbfilenameShelf`/`shelve_open`/`dbm_open`), `struct`, `pickle`/`RestrictedUnpickler`, `h5py`, `safetensors` & `.npy`/`.npz` -> VRAM (`$default`) | `$vmem` / `$tier1_vram`       |
| **`$std::db`** (`pkg: std-db`, `sqlalchemy`/`orm`/`nosql`) | **4-File Database, DB-API 2.0, ORM & NoSQL Package** | PEP 249 DB-API 2.0 SQL drivers (`Psycopg2/3`, `asyncpg`, `PyMySQL`, `mysqlclient`, `mysql-connector-python`, `python-oracledb`, `pyodbc`, `$std::sqlite`/`$std::shelve`), **SQLAlchemy 2.x** Core+ORM (`Engine`/`AsyncEngine`/`Table`/`select`/`DeclarativeBase`/`Session`/`AsyncSession`/`Alembic`), **Peewee / Tortoise / Pony / SQLObject** (+ expanded **Django ORM**), & **NoSQL/KV/Graph** (`PyMongo`/`MongoEngine`/`redis-py`/`cassandra-driver`/`neo4j`) (`$default` `#113`–`#116`) | `$vmem.$tier2_dram` / `$vmem.$tier0_cache` |
| **`$std:$file:media`**                  | Image, Audio & Video Formats     | `Pillow` (`ImageBuffer`/`ImageDraw`/filters/EXIF scrub), Python `wave` (`WaveFileCodec`), `soundfile`/`mutagen`, ISO-BMFF MP4/MKV demux (`$default`)                                                | Stream / `$vmem` mmap         |
| **`$std::dataframe`** (`$std::pandas`)  | Tabular DataFrame & Series Engine | Exhaustive Pandas-compatible `DataFrame`, `Series`, 8 `Index` classes, `Loc`/`Iloc`, `.str`/`.dt`/`.cat`/`.sparse`, `GroupBy`, `Rolling`/`Expanding`/`EWM`, `Resampler`, `DateOffset`, `Styler` (`$default`) | Columnar Heap / Arrow `$vmem` |

## 2. Standard Library Ingestion Example

```vetra
# Importing specific Standard Library modules & Tensor Engine operators
$import: $std::io;
$import: $std::math::matrix;
$import: $std::simd::f32x16;

$fn:"compute_eigenvalues"(matrix.Mat4x4 input) -> f32x16 {
    $var: Vec[float32] lams <- $eigval(input); # Uses Tensor Engine eigensolver
    $ret matrix.solve_eigen(input);
}

$fn:"tensor_algebra_pipeline"($mat<f32, 64, 64> A, $mat<f32, 64, 64> B, $vec<f32, 64> v) -> $mat<f32, 64, 64> {
    $var: C <- A @ B;                                        # Matrix multiplication
    $var: D <- $diagconv(v);                                 # Zero-memory virtual diagonal
    $var: R <- $einsum("ij,jk->ik", C, D);                   # Regex-parsed einsum contraction
    $var: p <- $poly<f32>[1.0, 0.0, -1.0];                   # x^2 - 1
    $var: R_poly <- p(R);                                    # Matrix polynomial evaluation P(R)
    $ret R_poly;
}
```

## 3. Core Standard Libraries (`std-*` / `$default`) vs. Non-Standard Package Libraries (`lib-*` / `$installed`)

- **Core Standard Libraries (`std-*-library.md`, `$std::*` / `$std:$file:*`, `$default` scope — 97 specs)**: Built directly into the compiler toolchain (`std-advanced-math`, `std-advmath-calculus-limits`, `std-advmath-combinatorics-prob`, `std-advmath-diffeq`, `std-advmath-geometry-fields`, `std-advmath-roots-optimize`, `std-advmath-series-approx`, `std-algo`, `std-backend`, `std-backend-api`, `std-backend-desktop`, `std-backend-fullstack`, `std-backend-orm-auth`, `std-backend-workers`, `std-bus`, `std-clib`, `std-collections`, `std-compress`, `std-concepts-and-traits`, `std-concurrency`, `std-crypto`, `std-crypto-dh-ecc`, `std-crypto-hash-kdf`, `std-crypto-math-rng`, `std-crypto-pq-protocols`, `std-crypto-symmetric`, `std-crypto-zk-mpc-fhe`, `std-daemon`, `std-dataframe`, `std-decorators`, `std-devtools`, `std-devtools-cli`, `std-devtools-firmware`, `std-devtools-gui`, `std-devtools-sysdev`, `std-devtools-tui`, `std-devtools-webui`, `std-disp`, `std-driver`, `std-encoding`, `std-engine`, `std-errors-and-exceptions`, `std-exceptions`, `std-file-archive-bundle`, `std-file-csv-tsv`, `std-file-excel`, `std-file-external-store-formats`, `std-file-json-jsonl`, `std-file-media-formats`, `std-file-parquet-arrow`, `std-file-pdf-docx`, `std-file-sqlite-hdf5-binary`, `std-file-text-markdown`, `std-file-xml-html`, `std-file-yaml-toml-ini`, `std-firmware`, `std-flowchart`, `std-fs`, `std-generics-and-templates`, `std-graphics`, `std-hash`, `std-io`, `std-iterators-and-algorithms`, `std-kernel`, `std-linalg-decompositions-solvers`, `std-linalg-polynomials`, `std-linalg-tensors`, `std-linalg-vectors-matrices`, `std-math`, `std-matrix-tensor`, `std-mem`, `std-memory-ops-and-casting`, `std-memory-resources`, `std-net`, `std-numerics`, `std-process`, `std-profiler`, `std-regex`, `std-routines`, `std-science`, `std-science-electrical-powersystems`, `std-science-electrodynamics`, `std-science-mechanics-kinematics`, `std-science-optics`, `std-science-quantum`, `std-science-thermodynamics`, `std-serialization-and-marshal`, `std-signals`, `std-simd`, `std-stl-containers`, `std-streams`, `std-strings-and-format`, `std-sync`, `std-time`, `std-transforms`, `std-utilities`).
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


---

# 6. SUPPLEMENTAL REFERENCE: MODULE RESOLUTION, MVS SEMANTICS & CROSS-LANGUAGE COMPARISON

## 1. Cross-Language Module & Package Comparison

| Feature | Vetra | C | C++ (C++20) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Manifest file | `registrar.pkg.yml` | None (`Makefile`/`meson`) | `CMakeLists.txt`/`vcpkg.json` | `pyproject.toml` | `Cargo.toml` | `pom.xml` / `build.gradle` |
| Lockfile | `pkg.lock` (SHA-256) | None | `conan.lock` | `uv.lock` / `poetry.lock` | `Cargo.lock` | `gradle.lockfile` |
| Resolution algorithm | Minimal Version Selection (MVS) | Manual | SAT / version ranges | Backtracking (`resolvelib`) | PubGrub / SemVer | Nearest-wins (Maven) / highest (Gradle) |
| Module declaration | `$pkg` / `$module` + `$export` / `$import` | `#include` text inclusion | `export module` / `import` | File/dir + `__init__.py` | `mod` / `use` / `pub` | `package` + `module-info.java` |
| Standard library prefix | `$std::*` (`$default`) | `<stdio.h>` | `std::*` | built-in stdlib | `std::*` / `core::*` | `java.*` |
| Monorepo support | `$workspace` | Subprojects | CMake subdirs | uv/pdm workspaces | `[workspace]` | Multi-module Maven/Gradle |

## 2. SemVer Constraints & MVS Resolution Rules
1. **Constraint Operators**:
   - `^X.Y.Z` (caret): compatible with `>= X.Y.Z, < (X+1).0.0` (or `< 0.(Y+1).0` when `X == 0`).
   - `~X.Y.Z` (tilde): patch-level updates `>= X.Y.Z, < X.(Y+1).0`.
   - `=X.Y.Z`: exact pin.
   - `path: "../..."`: local workspace/filesystem dependency (bypasses registry lookup; still recorded in `pkg.lock` with directory content hash).
2. **Additive Features**: Feature flags in `$features` MUST be strictly additive so unifying features requested by two dependents never disables functionality needed by either.
3. **Cyclic Dependencies**: Package-level dependency cycles in `registrar.pkg.yml` are rejected before compilation (`ERR_MOD_*`).
4. **Frozen Builds**: `vetra pkg sync --frozen-lockfile` fails with exit `3` if `pkg.lock` is missing or out of sync with `registrar.pkg.yml`.

### Filesystem-to-Module Tree Mapping & Scoped Visibility (`GAP-CONV-04`)

1. **Directory & File Resolution**:
   - Package entry points are `src/lib.vtra` (library) and `src/main.vtra` (binary).
   - A submodule `a::b` resolves to either `src/a/b.vtra` OR `src/a/b/mod.vtra` (never both simultaneously; having both `b.vtra` and `b/mod.vtra` is a fatal ambiguity error in `ERR_MOD_*`).
   - Parent modules declare child modules explicitly with `$module: b;` (or `$pub $module: b;`).
2. **Scoped Visibility Modifiers**:
   - **Unqualified / `_name`**: Private to the defining module file (and its inline child modules).
   - **`$pub`**: Public across package boundaries (exported when surfaced via `$export`).
   - **`$pub(pkg)`**: Package-private — visible to all modules within the same `registrar.pkg.yml` package, invisible to external consumers.
   - **`$pub(super)`**: Parent-scoped — visible only to the immediate parent module (`super`) and its sibling submodules.
   - **Visibility Leak Guard**: Attempting to re-export a `$pub(pkg)` or `$pub(super)` symbol through a public `$export: { ... }` block raises `ERR_MOD_501`.

```vetra
# File: src/net/mod.vtra
$pkg: my_service;
$module: codec;          # Resolves to src/net/codec.vtra or src/net/codec/mod.vtra

# File: src/net/codec.vtra
$pub(pkg) $fn: "decode_frame"(bytes: &[uint8]) -> Result[Frame, CodecError] {
    $return: parse_header(bytes);
}

$pub(super) $fn: "reset_decoder_ring"() -> void {
    # Callable only from src/net/mod.vtra and sibling src/net/* modules
}
```

### Dev-Dependencies & Build-Dependencies in `registrar.pkg.yml` (`GAP-CONV-05`)

`registrar.pkg.yml` separates normal runtime/library dependencies from test-only and host-build-only dependencies:

| Manifest Section | Scope & Target | Transitive to Consumers? | Linked into `vetra build`? |
| :--- | :--- | :--- | :--- |
| **`$dependencies`** | Library & binary runtime (`src/`) | Yes | Yes |
| **`$dev_dependencies`** | `$test`, `$bench`, `$fuzz`, `$kat` targets only | No (strictly local) | No (only `vetra test` / `vetra bench`) |
| **`$build_dependencies`** | `.vtramk` scripts & `$comptime` / `$@derive` host plugins | No | Host-only during Phase-0 / codegen |

- **Edge Cases**: Referencing a `$dev_dependencies` package from production `src/` code outside `$test`/`$bench` blocks fails module resolution (`ERR_MOD_*`). Under cross-compilation (`--target aarch64-unknown-linux`), `$build_dependencies` are always compiled for the **host** triple.

```yaml
$package:
  $name: "vetra_edge_router"
  $version: "0.4.0"

$dependencies:
  std_net: "^1.2.0"

$dev_dependencies:
  test_fixtures: "^0.3.1"
  criterion_bench: "~0.8.0"

$build_dependencies:
  protobuf_codegen: "=2.1.0"
```

### Canonical Engine Driver Module Paths (`ENG-API-SIG`)

Programmatic compiler, memory, runtime, debugger, and testing driver APIs are exposed through five canonical `$std::*` module paths (while Phase-0 `__xxx__` singletons remain strictly top-level declarative configuration):

| Canonical Module Path | Engine Domain | Representative Exported Surface |
| :--- | :--- | :--- |
| **`$std::compiler`** | Compiler & `$comptime` driver | Target ISA queries, diagnostic emission, JIT/AOT pass hooks |
| **`$std::vmem`** | Unified Virtual Memory (`$vmem`) | Tier telemetry, NUMA node pinning, slab/ECC/checkpoint queries |
| **`$std::runtime`** | Executor (`$tc`) & `$routine` scheduler | Worker pool metrics, cooperative yield, panic/unwind hooks |
| **`$std::debug`** | Debugger & Time-Travel (`__dbg_ttd__`) | Trace ring snapshots, reverse-step control, symbolication |
| **`$std::testing`** | Test & benchmark harness | `assert_eq`, `assert_ne`, `assert_true`, `assert_close`, `$fail` |

```vetra
$import: $std::vmem::{tier_stats, current_numa_node};
$import: $std::runtime::{active_routines, yield_now};
$import: $std::testing::{assert_eq, assert_close};
```

## 3. Edge Cases & Security Guarantees
- **Checksum Mismatch**: Any downloaded or cached crate whose SHA-256 differs from `pkg.lock` aborts the build immediately (`vetra pkg audit --strict-hashes`).
- **Pre-release Isolation**: Pre-release versions (`1.2.0-rc.1`) are never selected by `^1.0.0` unless explicitly opted into.
- **Dunder Export Ban**: Exporting any `__xxx__` Phase-0 dunder or `__xxx` internal symbol across a module boundary is a fatal error (`ERR_MOD_501`).

## 4. Performance, Platform & Testing Guidance
- **Performance**: MVS runs in $O(V + E)$ without backtracking; resolved packages are cached in `$vmem.$tier5_storage` and indexed by SHA-256.
- **Platform Targets**: Target-conditional dependencies use `@cfg(target_os = "linux")` / `@cfg(target_arch = "aarch64")` guards in `registrar.pkg.yml`.
- **Testing**: Test `pkg.lock` determinism across clean machines (`vetra pkg sync --frozen-lockfile`), diamond-dependency MVS selection, and feature-unification builds.

## 5. Cross-Links
- Module `$import` & `$export` syntax: [`imports-and-exports.md`](imports-and-exports.md)
- CLI package commands (`vetra pkg`): [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md)
- Build system (`.vtramk`): [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)
