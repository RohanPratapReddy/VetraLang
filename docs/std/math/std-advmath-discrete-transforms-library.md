# STANDARD DISCRETE TRANSFORMS CATALOG LIBRARY ($std::advmath::discrete_transforms)

- **NOTE**: host for `adv-math-calc/discrete/transformations/*` topics not in [`std-transforms-library.md`](std-transforms-library.md); module `advmath_discrete_transforms.vtra`; DFT/FFT/DCT/STFT/DTFT stay in transforms/signals (see its Catalog methods). `COMPUTE` (+ `_async` above `2^20` points); errors `TransformError` (PENDING numbers).

| method | inputs | outputs | errors | fallback | catalog dir |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ntt`, `intt`, `ntt_convolve` | `[u64]`, modulus | values | `NoRootOfUnity`, `LengthNotPow2` | CRT multi-prime | `ntt` |
| `wht`, `fwht_sequency`, `haar` | `[f64]` | spectrum | `LengthNotPow2` | O(n^2) matrix | `walsh-hadamard` |
| `dwt`, `idwt`, `swt`, `wavelet_packet` | signal, family | coeffs | `UnknownWavelet`, `BadLength` | periodised | `dwt` |
| `graph_fourier`, `graph_filter` | Laplacian, signal | spectrum | `NotSymmetric` | Chebyshev polynomial | `graph-signal` |
| `hilbert_discrete`, `radon_discrete`, `fbp` | signal/image | analytic/sinogram | `BadAngles` | regularised inverse | `hilbert-radon` |
| `qdht`, `fftlog`, `klt` | grid/data | transform | `GridMismatch` | direct quadrature | `hankel-mellin-kl` |
| `conv_linear`, `conv_cyclic`, `conv_overlap_add`, `karatsuba` | arrays | array | `ShapeMismatch` | direct O(n^2) | `convolution` |
| `discrete_laplace`, `timescale_laplace` | sequence, h | transform | `RocEmpty` | z-form via transforms | `discrete-laplace` |
