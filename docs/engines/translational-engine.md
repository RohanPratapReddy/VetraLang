# TRANSLATIONAL ENGINE & POLYGLOT COMPILATION SPECIFICATION

- **NOTE**: This specification defines the architecture, compilation pipelines, foreign function interface (FFI), zero-copy tensor sharing protocols, type-marshaling rules, and execution models for Vetra's built-in **Translational Engine** (`$translate: true`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. CORE ARCHITECTURE & THE TRANSLATIONAL ENGINE

## 1. Architectural Philosophy & Zero-Boilerplate Interop
- In modern heterogeneous software systems, high-performance computing requires tapping into existing foreign ecosystems (e.g. PyTorch and NumPy for AI, OpenBLAS and LAPACK for linear algebra, OpenCV for image processing, Rust crates for safe concurrency, and CUDA for GPU acceleration).
- Traditional cross-language bridges rely on fragile, high-overhead intermediate glue: manual C-wrappers, SWIG interface files, PyBind11 bindings, or manually maintained `extern "C"` declarations.
- The **Translational Engine** eliminates this friction. By specifying `$translate: true` inside import declarations, the Vetra runtime automatically:
  1. Inspects, parses, or dynamically introspects the target foreign module.
  2. Synthesizes low-level ABI bindings or transpiles the source code into native representations.
  3. Marshals data types, pointers, and tensors between the foreign and native memory spaces.
  4. Wraps foreign functions, classes, and structs into native descriptors (`$fn`, `$cls`, `$struct`, `$arr`, `$buf`).

## 2. The $translate Flag & First-Time Compilation Overhead
- The `$translate` property explicitly governs whether the translation compiler is engaged:
  - `$translate: true` (default for foreign imports): Activates the translational compilation pipeline.
  - `$translate: false`: Bypasses translation. Used strictly for Vetra-to-Vetra imports where foreign bridging is unnecessary.
- **First-Time Overhead**: During the initial execution of an import with `$translate: true`, a one-time compilation/transpilation step occurs. Depending on the target language, this involves header parsing, Clang/LLVM JIT compilation, or CPython AST inspection.
- Once compiled, the resulting binary objects, symbols, and type-marshaling trampolines are serialized into native cache artifacts. Subsequent program runs load the cached artifacts directly, achieving near-zero-latency native execution speed.

## 3. Persistent Binary & IR Caching Architecture (.cache/$translate/)
- All translation artifacts are cached deterministically under `.cache/$translate/{hash}/`.
- The cache key hash is computed from:
  $$\text{Hash} = \text{SHA-256}(\text{Source Code/Headers} + \text{Compiler Flags} + \text{Target Arch} + \text{Language Version})$$
- Cache artifacts include:
  - Compiled shared objects (`.so` / `.dll` / `.dylib`).
  - Optimized LLVM bitcode files (`.bc`).
  - Native symbol mapping tables (`symbols.map`).
  - Type layout descriptors for structs and classes.

```vetra
# Cache structure on disk:
# .cache/$translate/
#   └── a1f89c02d4b.../
#       ├── bridge.so
#       ├── bridge.bc
#       └── symbols.map
```

---

# 2. IMPORT SYNTAX & TRANSLATION DESCRIPTORS ($lang:$properties)

## 1. Full-Form Translation Property Descriptor
- When fine-grained control over the translation backend, compiler optimization, or threading is required, the full-form descriptor syntax is used:

```vetra
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import torch; import torchvision.models as models";
    $translate: true;
    $mode: jit_compile;              # native_transpile, jit_compile, ffi_direct, vm_bridge
    $cache: true;                    # enable persistent disk caching
    $opt: 3;                         # optimization level (0, 1, 2, 3, fast)
    $gil: release;                   # release Python GIL for multithreaded native execution
    $link: ["-lcuda", "-lcudart"];   # link external libraries
    $include_dirs: ["/usr/local/cuda/include"];
} <- "torch_vision" get "models.resnet50" alias ResNet50
```

## 2. Compact Inline / Object-Literal Syntax
- For rapid prototyping and standard library imports, a compact object literal syntax is supported:

```vetra
# 1. Importing Python PyTorch sigmoid activation
at $env:$path = {$language: "python"; $run: "import torch"; $translate: true} get "torch.sigmoid" alias sigmoid;

# 2. Importing C standard library math function
at $env:$path = {$language: "c"; $run: "#include <math.h>"; $translate: true} get "cos" alias c_cos;

# 3. Importing Rust fast matrix multiplication
at $env:$path = {$language: "rust"; $run: "use fast_matrix::gemm;"; $translate: true} get "gemm" alias rust_gemm;

# 4. Importing CUDA custom kernel
at $env:$path = {$language: "cuda"; $run: "void vector_add(...); /* CUDA kernel */"; $translate: true} get "vector_add" alias cu_vec_add;
```

## 3. Whole-Library Translation & Alias Scoping (get .)
- The `get .` operator imports and translates all exported symbols of the foreign module simultaneously under a single namespace alias:

```vetra
# Translate all symbols from Python's scipy.signal module
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import scipy.signal";
    $translate: true;
} get . alias py_signal;

# Accessing internal translated functions via dot notation
filtered_signal = py_signal.medfilt(raw_data, kernel_size <- 5);
```

## 4. Path & Dynamic Library Resolution Rules
- The runtime searches for foreign packages and headers in the following order:
  1. `$env:$path` explicitly declared directory path.
  2. System environment variables (`PYTHONPATH`, `LD_LIBRARY_PATH`, `PATH`, `LIBRARY_PATH`).
  3. System package managers (Active Python virtual environment, Conda, Cargo target directories, System library paths `/usr/lib`, `C:\Program Files`).

---

# 3. TRANSLATION MODES & COMPILATION BACKENDS

The Translational Engine provides 4 execution and compilation modes configured via `$mode`:

## 1. Mode A: native_transpile (Source-to-Source AST Transpilation)
- **Mechanism**: The engine parses the foreign source code into an intermediate AST, performs type-inference and semantic validation, and directly synthesizes native `$fn`, `$struct`, and `$cls` code.
- **Ideal For**: Pure algorithmic functions, math kernels, and data structures in Python, C, or Zig.
- **Advantage**: Zero foreign runtime dependency after translation. The generated code runs natively on the native virtual machine / compiler.

```vetra
# Python source directly transpiled into native instructions
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "def fast_poly(x): return 3*(x**2) + 2*x + 1";
    $translate: true;
    $mode: native_transpile;
} get "fast_poly" alias poly_eval;

# Executed as a native Vetra function with zero CPython overhead
float64 y = poly_eval(5.0);
```

## 2. Mode B: jit_compile (LLVM-IR JIT & Link-Time Optimization)
- **Mechanism**: Foreign source code (C, C++, Rust, Zig, CUDA, Fortran) is compiled on-the-fly via LLVM Clang or Rustc into LLVM Bitcode (`.bc`). The bitcode is cross-optimized with the caller's native code using Link-Time Optimization (LTO) and JIT-compiled into native vectorized machine instructions.
- **Ideal For**: High-performance compute kernels, AVX-512/NEON vectorized code, and custom CUDA kernels.
- **Advantage**: Peak hardware execution efficiency matching hand-tuned C/Assembly.

```vetra
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "
        void fast_scale(float* data, int n, float scale) {
            #pragma omp simd
            for (int i = 0; i < n; i++) data[i] *= scale;
        }
    ";
    $translate: true;
    $mode: jit_compile;
    $opt: 3;
} get "fast_scale" alias c_scale;
```

## 3. Mode C: ffi_direct (Direct C-ABI Dynamic Library Linking)
- **Mechanism**: Loads precompiled shared libraries (`.so`, `.dll`, `.dylib`) directly into memory via dynamic symbol resolution (`dlopen`/`dlsym` or `LoadLibrary`/`GetProcAddress`).
- **Ideal For**: Standard system libraries, proprietary precompiled binaries, vendor SDKs.
- **Advantage**: Instantaneous import with zero compilation overhead.

```vetra
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "#include <zlib.h>";
    $translate: true;
    $mode: ffi_direct;
    $link: ["-lz"];
} <- "libz" get "crc32" alias zlib_crc32;
```

## 4. Mode D: vm_bridge (Embedded Runtimes: CPython, V8, LuaJIT)
- **Mechanism**: Embeds the external language runtime directly inside the process (e.g. `libpython3.so`, Node/V8, or LuaJIT). Objects remain managed by the foreign runtime's garbage collector.
- **Ideal For**: Complex dynamic libraries (PyTorch with autograd, HuggingFace Transformers, Pandas dataframes) requiring full foreign runtime capabilities.

```vetra
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import transformers; model = transformers.AutoModel.from_pretrained('bert-base-uncased')";
    $translate: true;
    $mode: vm_bridge;
} get "model" alias bert_model;
```

---

# 4. CROSS-LANGUAGE TYPE MARSHALING & CONVERSION MATRIX

## 1. Scalar Numeric & Boolean Type Mapping
The Translational Engine enforces strict, deterministic bi-directional type conversions:

| Foreign Language Type | Vetra Equivalent | Conversion Cost |
| :--- | :--- | :--- |
| C `int8_t`, `int16_t`, `int32_t`, `int64_t` | `int8`, `int16`, `int32`, `int64` | **Zero** (Direct Register Pass) |
| C `uint8_t`, `uint16_t`, `uint32_t`, `uint64_t` | `uint8`, `uint16`, `uint32`, `uint64` | **Zero** (Direct Register Pass) |
| C `float`, `double`, `long double` | `float32`, `float64`, `float128` | **Zero** (IEEE 754 Floating-Point Register) |
| Python `int` | `int64` (or `int1k` for arbitrary precision) | Micro-cost (Unboxing from `PyLongObject`) |
| Python `float` | `float64` | Micro-cost (Unboxing from `PyFloatObject`) |
| Python `bool` / C `bool` / Rust `bool` | `bool` | **Zero** (Bit-exact match) |
| Rust `i8` .. `i128`, `u8` .. `u128` | `int8` .. `int128`, `uint8` .. `uint128` | **Zero** (Direct Register Pass) |
| Rust `f32`, `f64` | `float32`, `float64` | **Zero** (Direct Register Pass) |

## 2. Strings, Characters & Encodings
- C `const char*`, `char*`: Converted to native `str` via null-terminated pointer wrapping or copied into safe native memory.
- Python `str` / Rust `&str` / `String`: Zero-copy view into underlying UTF-8 byte buffers.
- C `wchar_t` / `char16_t` / `char32_t`: Mapped directly to native `char16` / `char32`.

## 3. Composite Structs, Classes & Memory Layouts
- C `struct`: Mapped to native `$struct`. The translational engine matches exact field byte offsets, padding, and packing attributes (including `#pragma pack`).
- C++ `class` / Python `class`: Mapped to native `$cls` with member methods translated to native `$mtd` functions. Foreign legacy dunder hooks (`__init__`, `__del__`, `__repr__`, `__str__`, `__call__`, `__len__`) automatically lower to native **`$`** hooks (`$init`, `$drop`, `$repr`, `$str`, `$call`, `$len`), while Python `__private` name-mangled members lower to anti-dunder Vetra class forms (`$_private` / `private_$` / `$_private_$`)—never emitting `__xxx__` inside translated `$cls` or `$fn` bodies (see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) and [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md#L319-L321)).

```vetra
# Foreign C Struct:
# struct SensorPacket { uint32_t id; float temperature; double timestamp; };

# Translates automatically to native struct:
$struct: $name <- "SensorPacket"{
    uint32 id;
    float32 temperature;
    float64 timestamp;
}
```

---

# 5. ZERO-COPY MEMORY & TENSOR INTEROPERABILITY

## 1. DLPack Protocol & Unified Memory Sharing
- The Translational Engine implements the open standard **DLPack** protocol (`DLManagedTensor`).
- Tensors passed between PyTorch, TensorFlow, CuPy, JAX, and native `Arr[dtype:shape]` or `$buf` containers share the **exact same memory buffer** with zero memory copying.

```vetra
# Ingestion of PyTorch GPU tensor into native pipeline
at $env:$path = {$language: "python"; $run: "import torch"; $translate: true} get "torch.randn" alias py_randn;

# Allocates tensor directly in GPU VRAM
torch_tensor = py_randn([1024, 1024], device <- "cuda");

# Native array wraps foreign tensor memory directly via DLPack (Zero-Copy)
Arr[float32:1024, 1024] native_view <-=> torch_tensor;

# Modifying elements in native array modifies underlying PyTorch GPU tensor
native_view[0, 0] = 99.5;
```

## 2. NumPy ndarray & Apache Arrow Columnar Interop
- Contiguous C-order (`C_CONTIGUOUS`) and Fortran-order (`F_CONTIGUOUS`) NumPy arrays map directly to native multi-dimensional arrays (`Arr[dtype:dim1, dim2]`).
- Strided memory access patterns are retained through native array strides.
- Apache Arrow RecordBatches are accessible directly via native `$buf` and `$table` structures.

## 3. GPU VRAM Direct Pointer Sharing (CUDA Unified Memory)
- GPU memory pointers allocated via `cudaMalloc` or `cudaMallocManaged` are passed directly into native memory unit descriptors (`$mem: $vram`).
- Hardware coherence operations (`cohere(...)`) synchronize dirty cache lines between host CPU and foreign GPU contexts without driver round-trips.

---

# 6. CONCURRENCY, THREADING & GIL MANAGEMENT

## 1. Python Global Interpreter Lock ($gil: release / acquire / isolate)
- When invoking Python modules inside high-scale, multi-core native pipelines (`$pl: $threading <- MIME` or `SIME`), the Python Global Interpreter Lock (GIL) poses a major serialization bottleneck.
- The translational engine provides explicit GIL control:
  - `$gil: release` (Default for C/C++/Rust and compiled JIT functions): Releases the GIL immediately before executing foreign computational code, allowing multiple CPU threads and execution handles (`"h0"`, `"h1"`, `"h2"`) to run in parallel.
  - `$gil: acquire`: Forces GIL acquisition across the boundary for thread-unsafe Python operations.
  - `$gil: isolate`: Spawns sub-interpreters (PEP 684) with independent GILs per execution handle.

```vetra
# Multithreaded execution without GIL contention
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import numpy as np; def compute_fft(chunk): return np.fft.fft(chunk)";
    $translate: true;
    $gil: release;                   # Release GIL during FFT execution
} get "compute_fft" alias fast_fft;

# Executed across 8 parallel handles concurrently
$bulk: ($name <- "parallel_fft_cluster"; $model <- MIME){
    $pu: {$type: "cpu"; $cores: 8; $handles: ["h0", "h1", "h2", "h3", "h4", "h5", "h6", "h7"];};

    $handle: "h0" <- $async $fn:"worker"(data_chunk){
        res = fast_fft(data_chunk);  # Runs fully parallel without GIL lock
        ack "h0";
    };
}
```

---

# 7. EXCEPTION PROPAGATION & ERROR MARSHALING

## 1. Mapping Foreign Exceptions to Native try / catch / except / error
- Errors arising inside foreign code are intercepted at the ABI boundary and marshaled into native structured exceptions:

```vetra
try {
    # Foreign function call that may throw
    result = foreign_matrix_inv(singular_matrix);
} except ("LinAlgError"){
    log("Foreign linear algebra singular matrix exception intercepted natively!");
    result = fallback_pseudo_inverse(singular_matrix);
} except ("ValueError"){
    log("Value error intercepted!");
} catch (err){
    log("Generic foreign runtime fault: " + err);
}
```

## 2. Foreign Error Handling Specifics
- **Python**: Intercepts `PyErr_Occurred()`, extracts exception type name (e.g. `ZeroDivisionError`), message string, and traceback, formatting it into a native exception payload.
- **C++**: Catches `std::exception` references, extracting `.what()`.
- **Rust**: Functions returning `Result<T, E>` are unwrapped automatically: returns `T` on `Ok(T)`, or raises native `error E` on `Err(E)`.
- **Hardware Faults**: C/C++ segmentation faults (`SIGSEGV`) or bus errors (`SIGBUS`) are trapped by the engine and converted into native software interrupts (`intr(0x0E)`), preventing whole-process crashes.

---

# 8. LANGUAGE-SPECIFIC TRANSLATION WORKFLOWS & CONCRETE EXAMPLES

## 1. Python Workflow: PyTorch Neural Network & HuggingFace Transformer

```vetra
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "
        import torch
        import torch.nn as nn

        # Functional neural network module
        weights = torch.randn(128, 10)
        def model(x):
            return torch.softmax(x @ weights, dim=-1)
    ";
    $translate: true;
    $mode: vm_bridge;
    $gil: release;
} get "model" alias neural_net;

# Running inference from native code
Arr[float32:128] input_vector <- [0.5, 0.2, ...];
predictions = neural_net(input_vector);
```

## 2. C / C++ Workflow: High-Performance OpenBLAS Matrix Multiplication

```vetra
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "
        #include <cblas.h>
        void matmul(const float* A, const float* B, float* C, int N) {
            cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans,
                        N, N, N, 1.0f, A, N, B, N, 0.0f, C, N);
        }
    ";
    $translate: true;
    $mode: jit_compile;
    $link: ["-lopenblas"];
    $opt: 3;
} get "matmul" alias blas_sgemm;

Arr[float32:512, 512] mat_a;
Arr[float32:512, 512] mat_b;
Arr[float32:512, 512] mat_c;

blas_sgemm(&mat_a, &mat_b, &mat_c, 512);
```

## 3. Rust Workflow: Memory-Safe Cryptographic Hashing

```vetra
at $env:$path::$lang:$properties{
    $lang: "rust";
    $run: "
        use sha2::{Sha256, Digest};
        pub fn hash_payload(data: &[u8]) -> [u8; 32] {
            let mut hasher = Sha256::new();
            hasher.update(data);
            hasher.finalize().into()
        }
    ";
    $translate: true;
    $mode: jit_compile;
    $opt: 3;
} get "hash_payload" alias rust_sha256;

Arr[uint8:64] raw_bytes;
Arr[uint8:32] digest = rust_sha256(raw_bytes);
```

## 4. CUDA Workflow: Direct GPU Vector Addition Kernel

```vetra
at $env:$path::$lang:$properties{
    $lang: "cuda";
    $run: "
        extern \"C\" void saxpy /* CUDA kernel */(int n, float a, float *x, float *y) {
            int i = blockIdx.x * blockDim.x + threadIdx.x;
            if (i < n) y[i] = a * x[i] + y[i];
        }
    ";
    $translate: true;
    $mode: jit_compile;
} get "saxpy" alias cu_saxpy;

# Direct GPU dispatch with grid and block dimensions
cu_saxpy<<<grid: 256, block: 256>>>(1024, 2.5, &gpu_x, &gpu_y);
```

---

# 9. BIDIRECTIONAL EXPORTING (NATIVE MODULES TO EXTERNAL LANGUAGES)

- The Translational Engine supports bidirectional compilation: Vetra functions, structs, and pipelines can be exported for consumption by external languages:

## 1. Compiling Native $fn & $struct to C-Shared Libraries (.so / .dll)
```vetra
$export: {
    $target: "c_shared_lib";
    $output: "libnative_dsp.so";
    $symbols: [filter_audio, SensorDataStruct];
}
```

## 2. Generating Python C-Extension Wheels
```vetra
$export: {
    $target: "python_extension";
    $module_name: "native_fast_math";
    $output: "native_fast_math-1.0-cp311-cp311-linux_x86_64.whl";
    $symbols: [matrix_multiply, fast_fourier_transform];
}
```

---

# 10. CLI & TOOLCHAIN INTEGRATION

## 1. Ahead-of-Time (AOT) Pre-compilation
- To eliminate any runtime first-import overhead in production environments:
```vetra
# CLI command compiling all foreign translations ahead-of-time
# $ vetra compile --translate-all --opt=3 ./src/main.vtra
```

## 2. Cache Inspection & Maintenance
- Cache management primitives:
```vetra
# Inspecting translation cache
# $ vetra cache --list-translate

# Cleaning stale translation artifacts
# $ vetra cache --clean-translate
```

## 3. Runtime Translation Telemetry
- Diagnostic properties can be enabled inside `$properties` for performance profiling:
```vetra
$properties: {
    $lang: "python";
    $run: "import torch";
    $translate: true;
    $profile: true;                  # outputs translation and ABI hop latency to logs
}
```

---

# MULTI-LANGUAGE CONCURRENCY & PIPELINE TRANSLATION BRIDGE (GO, RUST, C++20, CUDA)

When `$translate: true` ingests existing concurrent systems code from **Go (`$lang: "go"`)**, **Rust (`$lang: "rust"`)**, **C++20 (`$lang: "cpp"`)**, or **CUDA**, the Translational Engine lowers foreign task/channel constructs directly into native multi-scale routines, pipelined `$pl` stages, and `$tc`-governed `$worker_pool` primitives:

| Source Language Construct | Translated Native Target Construct | Lowering Optimization Notes |
| :--- | :--- | :--- |
| **Go `go fn()`** | `~> $routine:"fn"()` or `~> $micro_routine:"fn"()` | Automatically demoted to `$micro_routine` (`128-512 B`) if stack depth is statically bounded! |
| **Go `make(chan T, N)`** | `$chan[T, cap: N]` | Mapped to lock-free Vyukov ring in `$vmem`; zero-cap maps to synchronous rendezvous channel. |
| **Go `select { case ... }`** | `$select { case ... }` | Lowered to fair randomized poll + worker yield without OS thread blocking. |
| **Go `sync.WaitGroup`** | `RoutineWaitGroup` | Atomic counter + `$routine`/`$micro_routine` park list. |
| **Rust `tokio::spawn` / `rayon::par_iter`** | `$micro_routine` + `$par_for` + `$deque[work_steal]` | Preserves `Send`/`Sync` borrow proofs directly in native `$borrow_checker`. |
| **C++20 `co_await` / OpenMP `#pragma omp`** | `$micro_routine` + `@pipeline(mode = parallel)` | Transforms heap coroutines into arena-pinned `$tny-ptr` slabs; loops lower to `$worker_pool`. |
| **CUDA Threadblocks / Warps** | `$pico_routine` / `$warp_routine` (`SIME` `$pl`) | Preserves warp-mask predication (`@lane_predicated`) & shared memory latches. |

### Go-to-Native Bulk Worker Translation Example (`$translate: true`):
```vetra
# Source Go Pattern: worker pool consuming jobs chan -> results chan
# Translated Native Output:
$chan[Job, cap: 4096] jobs_ch;
$chan[Result, cap: 4096] results_ch;

$worker_pool: "translated_go_workers" { $hyperthreads: 8; $threads: 8; }

$fn:"launch_translated_pool"(u32 num_workers) {
    $var: RoutineWaitGroup wg <- RoutineWaitGroup::new();
    for ($var: u32 w <- 0; w < num_workers; w++) {
        wg.add(1);
        ~> $micro_routine:"worker_task"(jobs_ch, results_ch, &wg);
    }
    ~> $routine:"await_and_close"(&wg, results_ch);
}
```

---

# 12. FORMAL POLYGLOT TRANSLATION LIFECYCLE STATE MACHINE (`$stmac`)

- **Strict Invariant**: Every state inside **`polyglot_translation_engine_fsm`** MUST be declared as an individual **`$struct: $state_*`**.

```vetra
$struct: $state_trans_idle {
    $id: 0;
    $name: "TRANS_IDLE";
    $source_lang: str;
}

$struct: $state_trans_cache_probing {
    $id: 1;
    $name: "TRANS_CACHE_PROBING";
    $sha256_key: str;
}

$struct: $state_trans_ast_introspecting {
    $id: 2;
    $name: "TRANS_AST_INTROSPECTING";
    $symbols_discovered: uint32;
}

$struct: $state_trans_llvm_jit_lowering {
    $id: 3;
    $name: "TRANS_LLVM_JIT_LOWERING";
    $opt_level: uint8;
}

$struct: $state_trans_dlpack_marshaling {
    $id: 4;
    $name: "TRANS_DLPACK_MARSHALING";
    $zero_copy_active: bool;
}

$struct: $state_trans_bound_ready {
    $id: 5;
    $name: "TRANS_BOUND_READY";
    $abi_trampoline_addr: uint64;
}

$stmac: ($name <- "polyglot_translation_engine_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_trans_idle;

    $transition: ($from <- &$state_trans_idle, $to <- &$state_trans_cache_probing, $guard <- (translate_enabled == true)) {
        $current_state <- &$state_trans_cache_probing;
    }
    $transition: ($from <- &$state_trans_cache_probing, $to <- &$state_trans_bound_ready, $guard <- (cache_hit == true)) {
        $current_state <- &$state_trans_bound_ready;
    }
    $transition: ($from <- &$state_trans_cache_probing, $to <- &$state_trans_ast_introspecting, $guard <- (cache_miss == true)) {
        $current_state <- &$state_trans_ast_introspecting;
    }
    $transition: ($from <- &$state_trans_ast_introspecting, $to <- &$state_trans_llvm_jit_lowering, $guard <- (ast_valid == true)) {
        $current_state <- &$state_trans_llvm_jit_lowering;
    }
    $transition: ($from <- &$state_trans_llvm_jit_lowering, $to <- &$state_trans_dlpack_marshaling, $guard <- (bitcode_linked == true)) {
        $current_state <- &$state_trans_dlpack_marshaling;
    }
    $transition: ($from <- &$state_trans_dlpack_marshaling, $to <- &$state_trans_bound_ready, $guard <- (trampoline_sealed == true)) {
        $current_state <- &$state_trans_bound_ready;
    }
}
```

---

# PYTHON `__future__`, `annotationlib`, `typing`, `collections` & COMPANION STDLIB LOWERING

When `$translate: true` ingests Python source modules using **`__future__`**, **`annotationlib`**, **`typing`**, **`types`**, **`collections`**, **`collections.abc`**, **`dataclasses`**, **`enum`**, **`functools`**, **`itertools`**, **`contextlib`**, **`abc`**, **`copy`**, **`weakref`**, or **`inspect`**, the Translational Engine lowers them deterministically to Vetra's native Python-parity standard libraries without emitting any forbidden `__xxx__` tokens in Vetra IR/source:

| Python Source Construct | Translated Vetra Target | Lowering Notes |
| :--- | :--- | :--- |
| `from __future__ import annotations` / `division` / etc. | `$std::future::enable_future_feature(...)` | Maps `__future__` flags cleanly to `$std::future` (`std-future-typing-annotations-library.md`); never emits `__future__` in Vetra code |
| `annotationlib` (`Format`, `get_annotations`, `ForwardRef`) | `$std::annotations::*` | Deferred `$annotate` thunks lower to `$AnnotationEvalFSM` in `$vmem.$tier2_dram` |
| `typing` (`TypeVar`, `ParamSpec`, `Protocol`, `TypedDict`, `TypeAliasType`, `type X[T] = ...`) | `$std::typing::*` & `$std::types::*` | Compile-time generic parameters + `@runtime_checkable` `$trait` dispatch |
| `collections` & `collections.abc` (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `deque`, ABCs) | `$std::collections::*` & `$std::collections::abc::*` | Backed by `$std::collections` SwissTable/Deque (`std-collections-abc-library.md`) & `$vmem`; ABC dunders lower to `$trait` methods (`iter()`, `next()`, `len()`, `get_item()`) |
| `dataclasses`, `enum`, `functools`, `itertools`, `contextlib`, `abc`, `copy`, `weakref`, `inspect` | `$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref`, `$std::inspect` | `@dataclass` synthesizes `$init`/`$repr`/`$eq`/`post_init`; `with`/`async with` lowers to `$with` + `$ExitStackFSM`; `@lru_cache` uses `$vmem` O(1) LRU (`std-functional-dataclasses-library.md`) |


