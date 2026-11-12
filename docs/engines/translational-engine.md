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

---

# 13. INLINE POLYGLOT CODE BLOCKS INSIDE `.vtra` FILES (`$lang_block` / `$inline_lang`)

Vetra `.vtra` source files natively support **first-class inline foreign language blocks** (`$lang_block` / `$inline_lang`), enabling developers to write, type-check, compile/JIT, and execute **14+ languages** directly inside `.vtra` files without external glue files or string-escaped `$run` literals.

## 1. Syntax, Variable Capture (`$capture`, `$out`), & Borrow Safety
```vetra
$fn: process_signal_and_weights(mut &Arr[float32:1024] buf, const &string model_path) -> float64 {
    $var: float64 norm_val <- 0.0;

    # 1. Inline Rust block with zero-copy mutable borrow of Vetra array `buf`
    $lang_block: ($lang <- "rust", $mode <- jit_compile, $opt <- 3, $capture <- [mut &buf], $out <- [norm_val]) {
        let sum_sq: f64 = buf.iter().map(|&x| (x as f64) * (x as f64)).sum();
        norm_val = sum_sq.sqrt();
        for x in buf.iter_mut() { *x /= norm_val as f32; }
    }

    # 2. Inline Python block sharing `buf` via zero-copy DLPack + loading .safetensors
    $var: float64 loss <- 0.0;
    $lang_block: ($lang <- "python", $mode <- vm_bridge, $gil <- release, $capture <- [&buf, &model_path], $out <- [loss]) {
        import torch
        from safetensors.torch import load_file
        weights = load_file(model_path)
        t = torch.from_dlpack(buf)
        loss = float((t @ weights["proj.weight"].T).pow(2).mean().item())
    }

    return loss;
}
```
- **Borrow-Checker Integration**: Captured Vetra variables inside `$capture` obey Vetra's `$borrow_checker` (`&x` shared read-only, `mut &x` exclusive mutable borrow, `$move x` ownership transfer). Concurrent `$lang_block`s cannot alias `mut &x` (`E0382`).
- **Inline `$pl` / `$ppl` Stage Embedding**: Any `$lang_block` can sit directly inside a `$pl` or differentiable `$ppl` stage, governed by `$tc` QoS (`p0`/`p1`/`p2`) and `$vmem` tier pinning.

## 2. 14-Language Inline & Translation Matrix

| `$lang` | Backend / Compiler | Modes Supported | Zero-Copy `$vmem` / `DLPack` | Sandbox / Isolation |
| :--- | :--- | :--- | :--- | :--- |
| **`"python"`** | AST Transpiler + CPython 3.12+ / PEP 684 Subinterpreters | `native_transpile`, `vm_bridge` | `DLPack` + `Py_buffer` | `StoreSandboxPolicy` + `PEP 684` |
| **`"c"`** | Clang/LLVM-IR + `libffi` | `native_transpile`, `jit_compile`, `ffi_direct` | Direct `$vmem` ptr | `W^X` + `MPK`/`MTE` slab guard |
| **`"cpp"`** | Clang++ C++20/23 + LLVM LTO | `jit_compile`, `ffi_direct` | Direct `$vmem` ptr + `std::span` | `W^X` + CFI unwind bridge |
| **`"rust"`** | `rustc` LLVM Bitcode LTO | `native_transpile`, `jit_compile` | `&[T]` / `&mut [T]` zero-copy | Safe borrow bridge (`E0382`) |
| **`"go"`** | Go AST -> `$routine`/`$chan` + `cgo` | `native_transpile`, `ffi_direct` | Slice header pin (`$vmem`) | `$routine` stack isolation |
| **`"zig"`** | Zig comptime + LLVM-IR | `native_transpile`, `jit_compile` | `[]T` zero-copy slice | `W^X` + bounds-checked slice |
| **`"cuda"`** | `nvcc`/NVPTX + CUDA Driver | `jit_compile` | `$tier1_vram` device ptr + `DLPack` | GPU context/stream isolation |
| **`"triton"`** | Triton MLIR -> PTX/AMDGPU | `jit_compile` | `$tier1_vram` tile tensor | Warp-predicated `@lane_predicated` |
| **`"asm"`** | Native `x86_64` / `aarch64` assembler | `jit_compile` | Register / `$vmem` operand binding | Privilege / `W^X` audit |
| **`"js"` / `"ts"`** | V8 / QuickJS + TypeScript strip | `vm_bridge`, `sandbox_wasm` | `ArrayBuffer` / `SharedArrayBuffer` | Isolate heap + Wasm sandbox |
| **`"julia"`** | `libjulia` LLVM JIT | `vm_bridge`, `jit_compile` | `UnsafeArray` / `DLPack` | Sub-runtime task lock |
| **`"r"`** | `libR` + ALTREP zero-copy vector | `vm_bridge` | `ALTREP` `$vmem` backing | `R` sandboxed eval env |
| **`"sql"`** | [`database-engine.md`](database-engine.md) + SQLite/DuckDB | `native_transpile`, `vm_bridge` | Arrow / `$df` zero-copy | Read-only / authorizer ACL |
| **`"wasm"`** | Wasmtime / Cranelift AOT | `sandbox_wasm`, `jit_compile` | Linear memory `$vmem` view | Capability-gated enclave |

---

# 14. BIDIRECTIONAL & FOREIGN-TO-FOREIGN CROSS-LANGUAGE CONVERSION (`$std::translate`)

The Translational Engine routes all supported languages through Vetra's unified **VIR (Vetra Intermediate Representation)** hub:

$$\text{Source}(\text{Lang A}) \longrightarrow \text{PolyglotAST} \longrightarrow \text{VIR (SSA + } \$vmem \text{ Tiers)} \longrightarrow \text{TargetEmitter} \longrightarrow \text{Source}(\text{Lang B}) \;/\; \text{Binary}$$

## 1. Three Cross-Conversion Pathways
1. **Foreign $\rightarrow$ Pure Vetra (`.vtra`)**: Converts Python, C, C++20, Rust, Go, Zig, CUDA, JS/TS, Julia, or R modules into idiomatic `.vtra` (automatically lowering Python `__xxx__` dunders to `$` hooks or `$_`/`_$` anti-dunder rules, synthesizing `$stmac` `$struct: $state_*` machines, and lowering Go/Rust/CUDA concurrency to `$routine`/`$chan`/`$pl`).
2. **Pure Vetra (`.vtra`) $\rightarrow$ Foreign**: Emits C23/C++20 `.h`/`.cpp`, standalone Rust crate (`Cargo.toml` + `src/lib.rs`), Python C-extension `.whl` + `.pyi` type stubs, Go `cgo` package, CUDA `.cu`/PTX, or `.wasm` + TypeScript `.d.ts` bindings.
3. **Foreign $\rightarrow$ Foreign (via VIR)**: Cross-converts e.g. `Python -> Rust`, `Python -> C++/CUDA`, `C -> Rust`, `Go -> Rust`, or `CUDA -> SPIR-V` with automated differential equivalence testing.

```vetra
$enum: TranslateTargetLang : uint16 {
    Vetra = 0, C23 = 1, Cpp20 = 2, Rust = 3, Go = 4, Zig = 5,
    PythonExt = 6, Cuda = 7, Triton = 8, TypeScriptWasm = 9, LlvmBitcode = 10
}

$struct: CrossConvertOptions {
    $var: src_lang: string;
    $var: dst_lang: TranslateTargetLang;
    $var: opt_level: uint8 <- 3u;
    $var: emit_type_stubs: bool <- true;         # e.g. .pyi, .d.ts, .h
    $var: preserve_vmem_tiers: bool <- true;
    $var: verify_equivalence: bool <- true;      # Differential fuzz/test pass across VIR
}

$fn: translate_source(str code, const &CrossConvertOptions opts) -> Result[string, TranslateError];
$fn: transpile_file(str src_path, str out_dir, const &CrossConvertOptions opts) -> Result[Vec[string], TranslateError];
$fn: verify_translation_equivalence(str src_code, str dst_code, str src_lang, str dst_lang) -> Result[bool, TranslateError];
```

---

# 15. FULL STORE INTEROPERABILITY & CROSS-LANGUAGE STORE BRIDGING

Inline `$lang_block`s and cross-converted modules share direct, zero-copy `$vmem` access and bidirectional conversion across **all Vetra-native and external stores**:

| Store Family | Formats | Cross-Language Bridge & Security Behavior | Spec Reference |
| :--- | :--- | :--- | :--- |
| **Vetra Model, Pipeline, Graph & FSM** | `.vts`, `.vtm`, `.vml`, `.vtg`, `.vckpt`, `.vtd`, `.vpl`, `.vgr`/`.vtr`, `.vsm` | Foreign blocks (`python`, `rust`, `cpp`, `cuda`) read `.vts`/`.vtm`/`.vgr` zero-copy via `DLPack` / `$vmem` `mmap`; Python `nn.Module` / `sklearn` objects created in `$lang_block` export directly to `.vts`/`.vtm`/`.vml` without pickle. | [`std-model-format-and-serialization-library.md`](../std/ml-dl/std-model-format-and-serialization-library.md) (`$std::model`) |
| **Vetra Object, Marshal & Zero-Copy Arena** | `.vobj`, `.vmar`, `.vzbuf` + `VBW`/CBOR/MsgPack/BSON/Protobuf | Foreign structs/objects cross into `.vobj` via closed `TypeRegistry`; `.vzbuf` arenas expose `RelPtr` views directly to C/C++/Rust/Zig; `.vmar` caches compiled `$lang_block` VIR/bytecode. | [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) (`$std::serialize` / `$std::marshal`) |
| **External ML/DL, Schema & Sci Stores** | `.pt`/`.pth`, `.safetensors`, `.joblib`, `.pkl`/`.dill`/`.pyc`, `.gguf`, `.onnx`, `.keras`/`.tflite`, `.proto`/`.pb`/`.fbs`/`.capnp`/`.avro`, `.mat`/`.rds`/`.sst` | `.pt`/`.pkl`/`.joblib` always pass through `StoreSandboxPolicy` (`weights_only` + `SafeGlobals`, `ERR_EXT_003`); `.safetensors`/`.gguf`/`.fbs` map zero-copy into `$vmem`; one-call `convert_to_vetra()` / `export_from_vetra()`. | [`std-file-external-store-formats-library.md`](../std/file/std-file-external-store-formats-library.md) (`$std:$file:stores`) |

---

# 16. END-TO-END MULTI-LANGUAGE + STORE `.vtra` EXAMPLE & ERROR CODES (`ERR_TRN_001`–`ERR_TRN_024`)

```vetra
$import: { $std::translate; $std::model; $std::serialize; $std:$file:stores; }

$fn: polyglot_pipeline(str pt_path, str proto_bytes_path) -> Result[void, TranslateError] {
    # 1. Sandboxed import of external .pt weights -> Vetra zero-copy .vts
    $std:$file:stores::convert_to_vetra(pt_path, "work/weights.vts")?;
    $var: weights = $std::model::mmap_vts("work/weights.vts", vmem_tier: $vmem.$tier1_vram);

    # 2. Inline C++20 block decoding Protobuf telemetry into a Vetra .vzbuf arena
    $var: arena_path = "work/telemetry.vzbuf";
    $lang_block: ($lang <- "cpp", $mode <- jit_compile, $opt <- 3, $capture <- [&proto_bytes_path, &arena_path]) {
        // C++20 reads .pb record and writes 64-byte aligned .vzbuf directly in $vmem
        vetra::stores::pb_to_vzbuf(proto_bytes_path, arena_path);
    }

    # 3. Inline Python + CUDA transform + save Vetra .vobj snapshot & cross-convert to Rust
    $lang_block: ($lang <- "python", $mode <- vm_bridge, $gil <- release, $capture <- [&weights]) {
        import torch
        # Operate directly on $tier1_vram weights via DLPack without copying
        summary = {"layer_count": len(weights), "status": "verified"}
    }
    $std::serialize::save_vobj(weights.metadata(), "work/run_meta.vobj")?;
    $std::translate::transpile_file("src/kernel.py", "out_rust/", CrossConvertOptions{
        src_lang: "python", dst_lang: TranslateTargetLang::Rust
    })?;
    return Ok(void);
}
```

| Error Code | Condition |
| :--- | :--- |
| `ERR_TRN_001` | Unsupported `$lang` identifier or missing foreign toolchain (`clang`, `rustc`, `nvcc`, `python3`) |
| `ERR_TRN_003` | Inline `$lang_block` syntax or type-checking error during AST introspection |
| `ERR_TRN_005` | Borrow-checker violation across `$capture` / `$out` boundary (`mut &` aliasing, `E0382`) |
| `ERR_TRN_008` | `DLPack` / `$vmem` device or stride mismatch across language boundary |
| `ERR_TRN_011` | Foreign runtime exception (`PyErr`, `std::exception`, Rust `Err`) bridged to Vetra `catch` |
| `ERR_TRN_014` | Security sandbox violation in `$lang_block` (`W^X`, Wasm enclave escape, or `ERR_EXT_003`) |
| `ERR_TRN_018` | Cross-language conversion failure: unrepresentable construct for `dst_lang` |
| `ERR_TRN_021` | `verify_translation_equivalence` differential output mismatch across VIR |
| `ERR_TRN_024` | Translation cache `.cache/$translate/` SHA-256 or `.vmar` integrity mismatch |

```vetra
$export: {
    TranslateTargetLang, CrossConvertOptions,
    translate_source, transpile_file, verify_translation_equivalence,
    $state_trans_idle, $state_trans_cache_probing, $state_trans_ast_introspecting,
    $state_trans_llvm_jit_lowering, $state_trans_dlpack_marshaling, $state_trans_bound_ready
}
```





---

# 11. HYPER-ASYNC POLYGLOT FFI WITH MINIMAL SYNC GATES, RING-0 `__pipeline__`, PREDICTIVE MARSHALING & FOREIGN SIGSEGV FALLBACK

The Vetra Translational Engine bridges foreign languages (C, C++, Rust, Python, CUDA) under the **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important Vetra-internal and backend-necessary boundary tasks—C-ABI/FFI borrow & `PinGuard` fences, `$gil` acquire/release state gates, and foreign `SIGSEGV`/trap signal interception—execute synchronously so foreign runtimes never corrupt `$vmem` or race GIL ownership. **Everything else**—polyglot AST/IR translation, `.cache/$translate/` binary persistence, `$spec_predict` marshaling, and non-blocking foreign calls—executes **asynchronously via `$intr` / `$intr_cycle` interrupts and non-blocking `$async` / `$handle[T]` calls**.

## 1. Zero-Wait Asynchronous Polyglot Invocations
- **Non-Blocking Foreign Dispatches**: Calls across C/C++, Rust, and Python bindings execute asynchronously via lightweight fiber trampolines without stalling the Vetra execution scheduler.
- **Immediate Async Result Handles**: Foreign function calls return asynchronous future handles immediately, allowing parallel Vetra execution to proceed unhindered.

## 2. Ring-0 `__pipeline__` Foreign Call Waitlist Coordination
- Under massive concurrent FFI requests or multi-agent Python model invocations, foreign calls awaiting runtime handles or GIL locks are held in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor boundary, distinct from foreign thread runtimes and distinct from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as prerequisite argument conversions finish.

## 3. Asynchronous Multi-Step Lookahead Marshaling Staging (`$spec_predict`)
- Anticipates foreign language call sequences $K$ steps in advance:
  - **ABI Layout Pre-Arming**: Pre-converts Vetra data structures into C-ABI, Rust repr(C), or DLPack tensor formats inside verified-free physical `$vmem` slabs.
  - **Zero-Loss Near-Miss Locality Retention**: If a foreign function returns an unexpected type variant or takes an alternate branch, the pre-staged memory buffers and marshaled descriptors are retained and reused by adjacent foreign calls with zero re-allocation waste.

## 4. Self-Sustaining Async FFI Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter tracks foreign memory lock contention and external runtime thread pool occupancies.
- Meters foreign call invocations dynamically using non-blocking token buckets, preventing thread pool deadlocks.

## 5. Catastrophic Foreign SIGSEGV Interception & Synchronous Sandboxed Fallback
- If a foreign C/Rust/Python library triggers a segmentation fault (`SIGSEGV`), memory access violation, or foreign panic:
  1. The Translational Engine intercepts the signal before host process crash via its hardware signal handler.
  2. Degrades the faulted call context to a **deterministic synchronous sandboxed fallback mode**: isolates the foreign frame in an out-of-process synchronous worker or Wasm sandbox.
  3. Replays the failed call in lock-step to extract diagnostic traces, returns a structured `ERR_TRN_011` exception to Vetra, and safely resumes normal asynchronous execution.

## 6. Formal Asynchronous Translational State Machine (`$stmac`)

```vetra
// Explicit Structs for Each Translational State Machine Phase (E4001 compliance)
$struct: $state_atrn_idle {
    $field: timestamp: u64
}

$struct: $state_atrn_waitlisted {
    $field: ffi_call_id: u64,
    $field: priority_tier: u8,
    $field: waitlist_depth: u32
}

$struct: $state_atrn_lookahead_marshaled {
    $field: ffi_call_id: u64,
    $field: prestaged_abi_bytes: u64
}

$struct: $state_atrn_rate_throttled {
    $field: foreign_lock_contention: f32,
    $field: tokens_remaining: u32
}

$struct: $state_atrn_async_executing {
    $field: ffi_call_id: u64,
    $field: target_lang_id: u8
}

$struct: $state_atrn_near_miss_reused {
    $field: ffi_call_id: u64,
    $field: reused_descriptor_bytes: u64
}

$struct: $state_atrn_catastrophic_sigsegv_fault {
    $field: ffi_call_id: u64,
    $field: signal_code: u32
}

$struct: $state_atrn_sync_sandbox_fallback {
    $field: ffi_call_id: u64,
    $field: lock_step_active: bool
}

$stmac: AsyncTranslationalEngineFSM {
    $states: [
        $state_atrn_idle,
        $state_atrn_waitlisted,
        $state_atrn_lookahead_marshaled,
        $state_atrn_rate_throttled,
        $state_atrn_async_executing,
        $state_atrn_near_miss_reused,
        $state_atrn_catastrophic_sigsegv_fault,
        $state_atrn_sync_sandbox_fallback
    ]

    $transition: ($state_atrn_idle -> $state_atrn_waitlisted) on "ffi_surge"
    $transition: ($state_atrn_waitlisted -> $state_atrn_lookahead_marshaled) on "lookahead_marshal"
    $transition: ($state_atrn_lookahead_marshaled -> $state_atrn_rate_throttled) on "foreign_lock_busy"
    $transition: ($state_atrn_lookahead_marshaled -> $state_atrn_async_executing) on "tokens_available"
    $transition: ($state_atrn_rate_throttled -> $state_atrn_async_executing) on "lock_freed"
    $transition: ($state_atrn_async_executing -> $state_atrn_near_miss_reused) on "return_type_diverged"
    $transition: ($state_atrn_near_miss_reused -> $state_atrn_async_executing) on "adjacent_abi_reused"
    $transition: ($state_atrn_async_executing -> $state_atrn_catastrophic_sigsegv_fault) on "foreign_sigsegv_trip"
    $transition: ($state_atrn_catastrophic_sigsegv_fault -> $state_atrn_sync_sandbox_fallback) on "engage_sync_sandbox"
    $transition: ($state_atrn_sync_sandbox_fallback -> $state_atrn_idle) on "sandboxed_execution_repaired"
}
```

## 7. Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Translational Operation | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| FFI/ABI boundary `$vmem` `PinGuard` & borrow fence | **Sync Gate (Vetra-Internal)** | `PinGuard[T]` + `$borrow_checker` | Locks physical PFN and enforces exclusive/shared borrow rules across C/Rust/CUDA ABI |
| Python `$gil` acquire / release / isolate state gate | **Sync Gate (Backend-Necessary)** | CPython GIL atomic gate | Prevents borrowed `PyObject` access while `$gil: release` is active (compile + runtime check) |
| Foreign `SIGSEGV` / trap interception & sandbox switch | **Sync Gate (Backend-Necessary)** | Top-half `$intr` signal handler | Captures foreign memory faults before process crash and switches to sandboxed fallback |
| Polyglot AST/IR transpilation & LLVM-IR JIT | **Async Call (`$async`, `$handle[T]`)** | Compiler worker pool | Translates C/C++/Rust/Python/CUDA modules concurrently without blocking caller |
| Foreign C/Rust/Python/CUDA call execution & DLPack DMA | **Async Call & Interrupt** | `$async` + `$intr_cycle` | Dispatches foreign calls on standby/offload threads and wakes Vetra fibers via `$intr_cycle` |
| `.cache/$translate/` persistence & `$spec_predict` staging | **Async Background** | `$nano_routine` + NVMe IRQ | Writes compiled `.so`/IR caches and pre-stages ABI buffers asynchronously |

### Pure-Vetra Sync-Gate + Async-FFI Callout Example

```vetra
$fn:"ffi_cblas_gemm_hyper_async"($ref Slice[float32] a, $ref Slice[float32] b, $mut_ref Buffer[float32] out) -> Result[$handle[void], TranslateError] {
    // 1. Minimal Internal Sync Gate: pin $vmem buffer & verify ABI alignment
    PinGuard[float32] pin_out <- vmem_pin[float32](&out)?;
    __ffi_verify_c_abi_fence_sync__(a.ptr(), b.ptr(), pin_out.ptr())?;

    // 2. Everything else runs asynchronously via $async + $intr_cycle completion
    $handle: "h_ffi" <- $async $fn:"async_ffi_trampoline"($ref Slice[float32] x, $ref Slice[float32] y, PinGuard[float32] p) -> void {
        u64 call_id = __ffi_submit_openblas_async__(x.ptr(), y.ptr(), p.ptr());
        $intr_cycle.await_ffi_completion(call_id);
    }(a, b, pin_out);

    ret Ok("h_ffi");
}
```

### Failure & Stability Invariants
- **Zero Unpinned Foreign Pointers**: No foreign C/CUDA pointer may outlive its synchronous `PinGuard[T]` scope.
- **Fault Containment**: Foreign `SIGSEGV` traps synchronously into `$state_atrn_sync_sandbox_fallback`, isolating the faulted library and returning `ERR_TRN_011` without crashing the Vetra host.

---

# 17. REFERENCE SUPPLEMENT: FFI/POLYGLOT CONTRACTS, ABI SAFETY, EDGE CASES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 1. Cross-Language FFI & Polyglot Interop Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`$translate` / `$lang_block`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| C ABI callout | native | `extern "C"` | `ctypes` / `cffi` | `extern "C" fn` | Panama FFM (`Linker`) | `ffi_direct` + `jit_compile` (`$lang_block`) |
| Embedded Python | `Py_Initialize` | `pybind11` | native | `PyO3` | GraalPy / JEP | `vm_bridge` + `$gil: release / acquire / isolate` |
| Zero-copy tensors | DLPack C struct | DLPack | `__dlpack__` / Buffer | `dlpack` / `pyo3` | FFM `MemorySegment` | Native DLPack + `$vmem` unified pointer sharing |
| Exception marshaling | `errno` | `catch (...)` | `PyErr_*` | `catch_unwind` | JNI `ExceptionCheck` | `ERR_TRN_011` mapped into Vetra `try`/`catch`/`Result` |
| Sandboxed foreign calls | `seccomp` / Wasm | Wasm / RLBox | subprocess | Wasmtime | SecurityManager (deprecated) | `StoreSandboxPolicy` + out-of-process/Wasm fallback |

## 2. Translational Engine API Reference & Contracts

| Symbol | Signature (Proposed) | Complexity | Thread-Safety | Memory Ownership |
| :--- | :--- | :---: | :--- | :--- |
| `translate_source` | `$fn:"translate_source"(str code, $ref CrossConvertOptions opts) -> Result[str, TranslateError]` | `O(AST)` | Pure stateless | Returns owned Vetra/target source string |
| `transpile_file` | `$fn:"transpile_file"(str src_path, str out_dir, $ref CrossConvertOptions opts) -> Result[Vec[str], TranslateError]` | `O(AST)` | File-level parallel | Writes to `out_dir`; returns emitted paths |
| `verify_translation_equivalence` | `$fn:"verify_translation_equivalence"(str src, str dst, str src_lang, str dst_lang) -> Result[bool, TranslateError]` | `O(cases * VIR)` | Isolated worker per run | No persistent state; cleans temp `.vmar` |
| `dlpack_borrow_vmem` | `$fn:"dlpack_borrow_vmem"[T]($ref Tensor[T] t) -> Result[$own DLManagedTensor, TranslateError]` | `O(1)` | Pins `__addr_ref_table__` | Foreign consumer borrows `$vmem` until `deleter` fires |

## 3. ABI Safety, Failure Modes & Edge Cases

1. **Foreign `SIGSEGV` / `SIGABRT`**: Caught by the Translational Engine signal trampoline (`AsyncTranslationalEngineFSM` -> `$state_atrn_sync_sandbox_fallback`); isolates the faulted foreign library in a Wasm/subprocess sandbox and returns `ERR_TRN_011` instead of crashing the Vetra host.
2. **Python GIL deadlock**: Calling back into Vetra from a Python thread that still holds the GIL while Vetra awaits a Python worker raises `TranslateError::GilDeadlockAvoided`; always use `$gil: release` on blocking/parallel blocks.
3. **Struct padding / endianness mismatch**: Foreign `struct`s with `#pragma pack(1)` or non-native endianness are lowered with explicit byte-offset loads (`ERR_TRN_008` if stride is unaligned for SIMD).
4. **C++ name mangling & templates**: `ffi_direct` requires `extern "C"` or explicit Itanium/MSVC symbol signatures; `jit_compile` (`$lang <- "cpp"`) instantiates C++ templates directly from AST.
5. **Stale `.cache/$translate/` artifact**: SHA-256 mismatch (`ERR_TRN_024`) invalidates the cached `bridge.so`/`.vmar` and triggers a clean recompile.

## 4. Pure-Vetra Worked Example: Safe FFI Callout With Borrowed `$vmem` Slice

```vetra
$struct: $state_ffi_ready {
    $var: uint64 call_id;
}

$struct: $state_ffi_completed {
    $var: uint64 call_id;
    $var: uint32 checksum;
}

$stmac: ($name <- "ffi_callout_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ffi_ready;
    $transition: ($from <- &$state_ffi_ready, $to <- &$state_ffi_completed, $guard <- (ret_ok == true)) {
        $current_state <- &$state_ffi_completed;
    }
}

$fn:"run_native_crc32"($ref Buffer[uint8] data) -> Result[uint32, TranslateError] {
    uint32 crc = 0;
    $lang_block: ($lang <- "c", $mode <- ffi_direct, $capture <- [&data, &crc]) {
        crc = vetra_c_crc32(data.ptr, data.len);
    }
    ret Ok(crc);
}
```

## 5. Performance, Platform & Test Guidance

- **Performance notes**: Prefer `native_transpile` or `jit_compile` over `vm_bridge` for hot inner loops to eliminate CPython/V8 marshaling; reuse `.cache/$translate/` across builds.
- **Platform notes**: Linux emits ELF `.so` bridges; Windows emits PE/COFF `.dll`; macOS emits Mach-O `.dylib`; CUDA `DLPack` sharing requires unified virtual addressing (UVA) or NVLink P2P.
- **Test & benchmark guidance**: Always run `verify_translation_equivalence` differential tests on transpiled kernels; benchmark FFI call overhead (`< 5 ns` for `ffi_direct`) with `$bench`; test `SIGSEGV` isolation with fault-injection `$test`s.

## 6. Cross-Links
[`compilation-engine.md`](compilation-engine.md) · [`memory-safety.md`](memory-safety.md) · [`tensor-engine.md`](tensor-engine.md) · [`../conventions/imports-and-exports.md`](../conventions/imports-and-exports.md)

