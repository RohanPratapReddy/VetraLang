# ADVANCED MATHEMATICS STANDARD LIBRARY SPECIFICATION ($std::math)

- **NOTE**: This specification defines the complete architecture, elementary mathematical routines, matrix linear algebra (BLAS Levels 1-3), Fast Fourier Transform (FFT), and hardware acceleration bindings for `$std::math` (serving as the mathematical foundation for [`$std::graphics`](std-graphics-library.md) vectors, quaternions, curves, ray tracing, and physics animations, and paired with the 7-file [`$std::advmath`](std-advanced-math-library.md) package for limits, Auto-Diff/integration, area/volume mensuration, scalar/vector fields, ODE/PDE/SDE solvers, root finding, optimization, Taylor/Maclaurin series & summations, combinatorics & probability, the 5-file [`$std::linalg`](std-matrix-tensor-library.md) package for vector/matrix/tensor operations, Gauss–Jordan, eigenvalues, SVD, Moore–Penrose pseudoinverse & polynomials, [`$std::transforms`](std-transforms-library.md) for spectral/integral transforms, and [`$std::signals`](std-signals-library.md) for filters, sampling, convolutions, state-space localization, ADCs/DACs, and spectral analyzers).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::math` targets high-throughput mathematical computing bound directly to the CPU cache and vector register file.

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::math::scalar`** | IEEE 754-2019 floating-point operations (`sin`, `cos`, `sqrt`, `pow`, `log`) | Registers & L1 Cache |
| **`$std::math::matrix`** | Matrix operations, GEMM, LU, QR, Cholesky, SVD, eigenvalues | `$vmem.$tier0_cache` |
| **`$std::math::fft`** | Fast Fourier Transform (1D, 2D), Radix-2/4 butterfly, spectral windows | `$vmem.$tier0_cache` |
| **`$std::math::geometry`** | 3D Transformations, Quaternions, Euler angles, vector projections | Registers / L1 Cache |

---

# 2. ELEMENTARY SCALAR FUNCTIONS ($std::math::scalar)

Optimized transcendental and algebraic functions with hardware FMA acceleration:

```vetra
$const: f64 PI <- 3.14159265358979323846;
$const: f64 E  <- 2.71828182845904523536;

$fn:"sin"(f64 x) -> f64;
$fn:"cos"(f64 x) -> f64;
$fn:"tan"(f64 x) -> f64;
$fn:"sqrt"(f64 x) -> f64;
$fn:"rsqrt"(f64 x) -> f64;      # Fast inverse square root with Newton-Raphson refinement
$fn:"exp"(f64 x) -> f64;
$fn:"log"(f64 x) -> f64;
$fn:"log2"(f64 x) -> f64;
$fn:"pow"(f64 base, f64 exp) -> f64;
$fn:"atan2"(f64 y, f64 x) -> f64;
```

---

# 3. MATRIX LINEAR ALGEBRA & BLAS INTEGRATION ($std::math::matrix)

Provides dense matrix representations with SIMD-aligned stride padding and hardware GEMM acceleration:

```vetra
$struct: Mat4x4 {
    $arr[f32, [4, 4]]: data;

    $fn:"identity"() -> Mat4x4 {
        ret Mat4x4(data: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0, 0.0],
            [0.0, 0.0, 0.0, 1.0]
        ]);
    }

    $fn:"multiply"(&Mat4x4 other) -> Mat4x4;
    $fn:"transpose"() -> Mat4x4;
    $fn:"inverse"() -> Result<Mat4x4, string>;
    $fn:"determinant"() -> f32;
}

$fn:"gemm"(
    bool transA, bool transB,
    f64 alpha, &$arr[f64, [any, any]] A,
    &$arr[f64, [any, any]] B,
    f64 beta, &mut $arr[f64, [any, any]] C
) -> void;
```

---

# 4. FAST FOURIER TRANSFORM (FFT) ENGINE ($std::math::fft)

High-performance spectral analysis routines operating in `$vmem.$tier0_cache`:

```vetra
$struct: Complex64 {
    f64 re;
    f64 im;
}

$enum: WindowFunction {
    Rectangular,
    Hann,
    Hamming,
    BlackmanHarris
}

$fn:"fft_1d"(&mut $arr[Complex64, [any]] signal, WindowFunction window) -> void;
$fn:"ifft_1d"(&mut $arr[Complex64, [any]] spectrum) -> void;
```

---

# 5. STATE MACHINE LIFECYCLE MODEL ($stmac)

The multi-stage FFT computation pipeline is governed by `fft_pipeline_fsm`:
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_fft_configured {
    $id: 0;
    $name: "FFT_CONFIGURED";
}

$struct: $state_fft_windowed {
    $id: 1;
    $name: "FFT_WINDOW_APPLIED";
}

$struct: $state_fft_butterfly_exec {
    $id: 2;
    $name: "FFT_BUTTERFLY_EXECUTING";
}

$struct: $state_fft_normalized {
    $id: 3;
    $name: "FFT_NORMALIZED";
}

$struct: $state_fft_complete {
    $id: 4;
    $name: "FFT_CALCULATION_COMPLETE";
}

# State machine declaration
$stmac: ($name <- "fft_pipeline_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fft_configured;

    $transition: ($from <- &$state_fft_configured, $to <- &$state_fft_windowed, $guard <- (window_applied == true)) {
        $current_state <- &$state_fft_windowed;
    }

    $transition: ($from <- &$state_fft_windowed, $to <- &$state_fft_butterfly_exec, $guard <- (butterfly_started == true)) {
        $current_state <- &$state_fft_butterfly_exec;
    }

    $transition: ($from <- &$state_fft_butterfly_exec, $to <- &$state_fft_normalized, $guard <- (radix_passes_done == true)) {
        $current_state <- &$state_fft_normalized;
    }

    $transition: ($from <- &$state_fft_normalized, $to <- &$state_fft_complete, $guard <- (output_verified == true)) {
        $current_state <- &$state_fft_complete;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { PI, E },
    $enum: { WindowFunction },
    $fn: { sin, cos, tan, sqrt, rsqrt, exp, log, log2, pow, atan2, gemm, fft_1d, ifft_1d },
    $struct: { Mat4x4, Complex64, $state_fft_configured, $state_fft_windowed, $state_fft_butterfly_exec, $state_fft_normalized, $state_fft_complete },
    $stmac: { fft_pipeline_fsm }
}
```
