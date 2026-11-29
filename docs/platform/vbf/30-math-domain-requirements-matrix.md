# VBF: MATH DOMAIN REQUIREMENTS MATRIX

- **NOTE**: Status **SPECIFIED, not built in this tree** for the rows marked `built` and `added` (the implementation they name is not present); `deferred` rows state the reason. Survey of `docs/adv-math-calc` (139 markdown documents in the folders `calculus`, `discrete`, `math`, `transforms`; data files were read by header and sample only). Companion of [`29-float-math-number-theory-and-complex-operations.md`](29-float-math-number-theory-and-complex-operations.md).
- **NOTE (method)**: each domain was classified by what its documents need from the byte format: value types, primitive operations, special functions, structured iteration, transform kernels, and derivative or adjoint rules. Status vocabulary: `built` existed before, `added` added by this revision, `template` documented composition of existing operations (no new opcode), `rule` a row of the derivative rule table, `deferred` not done, with the reason.

## Table of Contents

1. [Value Types](#1-value-types)
2. [Domain Matrix](#2-domain-matrix)
3. [Primitive and Special Function Coverage](#3-primitive-and-special-function-coverage)
4. [Structured Iteration](#4-structured-iteration)
5. [Transform Kernels](#5-transform-kernels)
6. [Counts and Deferred List](#6-counts-and-deferred-list)

---

# 1. Value Types

| Type | Needed by | Status |
| :--- | :--- | :--- |
| `f32`, `f64` | all analysis, transforms, series | built |
| `f16`, `bf16` | learning (gradient engine) | built (typing accepts them; no lowering) |
| complex `f32` / `f64` | Fourier, Laplace, Z, Mellin, Hankel, residues, DFT family, eigenvalues | added: the vector `vec(f, 2)` (lane 0 real, lane 1 imaginary) with 25 operations; no new type tag, no change of the type table |
| integers 1 to 64 bits | combinatorics, number theory, coding, NTT, graph | built |
| modular residues and finite-field elements (`Z_m`, `GF(p)`, `GF(2^n)`) | number theory, NTT, coding and cryptography | added: operations with the modulus as operand (`addmod submod mulmod modexp modinv`), `clmul` and `clmulh` for `GF(2^n)`; the value is the unsigned residue |
| exact rationals, decimals | exact sums, continued fractions, symbolic results | deferred: library level pair of integers over `gcd` (template in Section 4 of document 29); a primitive would need a canonical form rule per type, which is a separate design |
| integers wider than 64 bits | RSA sized number theory, big combinatorial counts | deferred: the typing of `iN` above 64 exists for storage only; multi-limb arithmetic is library level over `umulhi` and `addc` |
| vectors, tensors | linear algebra, transforms, convolution | built (document 27 vector types and 40 operations; tensors are library containers over vectors, stored in **UVCF** `Domain 6` / `Domain 0` with 8-byte header factoring `[Count:32 \| Value:32]` + `K*N`, optional `compressed=1` `1024×` cap) |
| polynomials | partial fractions, functional approximation, coding | template: coefficient arrays (UVCF bulk runs), Horner with `fma` |
| graphs, sets, relations, automata | discrete structures | out of scope of the byte format (data structures of the standard library) |

# 2. Domain Matrix

| Domain (folder) | Needs from VBF | Status |
| :--- | :--- | :--- |
| calculus/grad (derivatives, GST, autograd, gradient tree) | transcendental and special functions as primitives; derivative rules per operation; function to derivative link; unified forms | added: operations of document 29 Section 3, rule table (Section 7), `GRAD`, `canonical_dataflow`, `SEMH`; deferred: lowering and kernels |
| calculus/integral | quadrature kernels (sums of function values), special function antiderivatives (erf, Si, Ci, Ei, Fresnel, elliptic, incomplete gamma and beta) | added: the special function operations with rules; quadrature is `loop.sum` |
| calculus/limits | sequence limits, series truncation tests | template: `loop.limit` rule row; numeric rule |
| calculus/residues | complex arithmetic, `log`, `pow`, `sqrt` with branch cuts, contour sums | added: complex operations (Wirtinger rules) |
| calculus/differential-equations (ODE) | stepper kernels (Runge-Kutta, multistep) over vectors; Jacobian-vector products | template: vector operations and `fma`; rule rows for adjoint recurrences (`loop.recurrence`) |
| calculus/vector-calc (grad, div, curl) | stencil kernels over arrays, elementwise vector operations | built (vector operations); rules for lane moves added |
| discrete/math/number-theory | gcd, extended gcd, lcm, modular exponentiation and inverse, integer square root, CRT, primality helpers | added: `gcd lcm egcd_x egcd_y modexp modinv isqrt`; CRT and Miller-Rabin are templates over `mulmod` and `modexp` |
| discrete/math/coding-crypto | `GF(2^n)` products, bit reversal, population counts, CRC | added: `clmul clmulh bitrev`; `vec.popcnt` built; Reed-Solomon is a template over `clmul` |
| discrete/math/combinatorics, discrete-probability, graph-theory, sets, logic, automata, optimization, geometry, boolean algebra, algebraic structures, linear algebra, complexity | integer counting (binomials, factorials mod m), bit operations, no float primitives beyond the above | built (integers, `popcnt`, shifts); counting identities are library code over `mulmod`; the structures themselves are outside the byte format |
| discrete/math/recurrences-genfuncs | linear recurrences, sequence evaluation, generating function coefficients | template: `loop.recurrence`; exact rational coefficients deferred |
| discrete/calculus (differences, sums, q-calculus, time scales, asymptotics, vector calculus, partial difference equations) | finite differences, summation loops, `q`-numbers | template: `loop.sum`, `loop.scan`; rules for `cumsum`; the discrete derivative is a linear operator (rows `cumsum`, `correlate`) |
| discrete/transformations: dft, fft, fft2d-nd | complex multiply add, twiddle factors, butterflies, bit reversal permutations | added: complex operations and `bitrev`; template in Section 5 of this document |
| discrete/transformations: dtft, discrete-laplace, hankel-mellin-kl, time-frequency | complex exponentials, sums over windows, Bessel kernels | added: `cexp`, `fbessel_j`; rules rows `dtft`, `hankel`, `mellin`, `laplace` |
| discrete/transformations: walsh-hadamard | add and subtract butterflies, sign patterns | template: Section 5; rule row `wht` (self-inverse up to the scale) |
| discrete/transformations: dwt | filter bank (two-tap to twelve-tap), downsampling, upsampling | template: `vec.fma` with `vec.shuffle`; rule rows `dwt idwt` (orthogonality conditions) |
| discrete/transformations: ntt | `Z_m` butterflies with primitive roots, bit reversal | added: `mulmod addmod submod bitrev`; template in Section 4 of document 29 |
| discrete/transformations: real-trig (DCT, DST, Hartley) | real kernels with `cos` and `sin` | built plus added: `fsin fcos`; rule rows follow the DFT row (orthogonal in the normalized forms) |
| discrete/transformations: convolution | direct sums, FFT based products, overlap-add | template: `vec.fma`; rule rows `convolve correlate` |
| discrete/transformations: hilbert-radon, graph-signal | kernels with `cot`, interpolation, graph Fourier basis (matrix products) | rule rows `hilbert radon`; the eigenbasis is a linear algebra library function: deferred |
| math/series, sequences | sums of terms, ratio and root tests, summation by parts, acceleration | template: `loop.sum`, `loop.limit`; special values (`zeta`, `polylog`, `hurwitz_zeta`) added |
| math/partial-fractions | polynomial division, residue extraction, root finding | template and rule row `loop.partial_fraction` (documented rule only); the algebra is symbolic and outside the byte format |
| math/functional-approx | Chebyshev, Pade, minimax, rational approximants, interpolation | template: Horner and Clenshaw over `fma`; rule row `loop.approximation` |
| math/algebra (solve, factor-expand) | root finding (Newton needs derivatives), polynomial evaluation | template: `fma`; derivative function links (`GRAD`) serve Newton |
| math/linear-algebra (matrix, eigen) | matrix products, decompositions, eigenvalues | deferred: tensor library over vectors; derivative rules of decompositions (adjoint of LU, QR, eigen) are rules of the engine's catalog, not VBF operations |
| transforms: fourier, inv-fourier | kernel `exp(-i w t)`, sampling, closed forms with erf, Si, Ci | added: complex and special operations; rule rows `fourier ifourier` |
| transforms: laplacian, inv-laplacian | kernel `exp(-s t)`, closed forms with Bessel and incomplete gamma | added: operations; rule rows `laplace ilaplace` |
| transforms: z-transform, inv-z-transform | power series in `z`, contour sums | added: complex operations; rule rows `ztrans iztrans` |
| transforms: mellin, hankel | kernels `t^(s-1)`, `J_nu(k r)`, closed forms with gamma and beta | added: `fpow fgamma fbeta fbessel_j`; rule rows `mellin imellin hankel ihankel` |

# 3. Primitive and Special Function Coverage

| Function family | Operations | Rule |
| :--- | :--- | :--- |
| exp, log, powers | `fexp fexp2 fexpm1 flog flog1p flog2 flog10 fpow fsqrt fcbrt` | exact |
| trigonometric and inverse | `fsin fcos ftan fasin facos fatan fatan2` | exact |
| hyperbolic and inverse | `fsinh fcosh ftanh fasinh facosh fatanh` | exact |
| error and gamma | `ferf ferfc ferfinv flgamma fgamma fdigamma` | exact except `fdigamma` (numeric: needs trigamma) |
| Bessel | `fbessel_j0 j1 y0 y1 i0 i1 k0 k1`, real order `fbessel_j fbessel_y` | exact (order argument numeric) |
| integrals and Airy | `fei fe1 fsi fci ffresnel_s ffresnel_c fairy_ai fairy_bi` | exact except Airy (numeric) |
| elliptic, Lambert | `fellip_k fellip_e flambertw` | exact |
| zeta and polylogarithm | `fzeta fhurwitz fpolylog` | numeric for the order or shape arguments, exact for the other |
| beta and incomplete | `fbeta flbeta fgammainc fgammaincc fbetainc` | exact in the variable, numeric in the shapes |
| activation | `flogistic fsoftplus fsinc` | exact |
| rounding and sign | `ffloor fceil fround ftrunc fsign fabs fmin fmax fcopysign frem fremainder` | zero or piecewise with a named convention |
| not added | `jn` as an integer order separate operation (covered by the real order `fbessel_j`), `fpolygamma`, `fgamma` of complex arguments, `ferf` of complex arguments, `fjacobi_*`, `fhypergeometric`, `fagm`: deferred, no document of the folder needs them as a primitive (hypergeometric and elliptic families appear as series in the series documents) |

# 4. Structured Iteration

Loops are block cycles (document 5); the loop carried values are header block parameters. The rule rows `loop.sum`, `loop.product`, `loop.scan`, `loop.recurrence`, `loop.limit` (document 29 Section 7.2) give the reverse rule and the checkpoint policy hooks (`store_all`, `recompute_all`, `binomial(k)`) as data. `canonical_dataflow` treats general loops as outside its legacy single-block subset (functions with several blocks have no legacy semantic hash); under the **Unified 64-Bit (8-Byte) Word Framing** (`0x23` Math/Science/Automata/Engines, `0x21` `D_32` Dtypes, `0x24` Fixed Constants `0x0000–0x00CF`, `Domain 26` subtype `3` `N=64` in UVCF), **Analytical Signature Capture & Direct DAG Construction** generalizes `SEMH`/`GRAD`/`VFIDX` beyond pure functions to `$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, `$stmac`, and `$tensor`/`$poly` across all 4 `adv-math-calc` domains (`calculus/` gradients/integrals/limits/residues/ODE/PDE, `transforms/` Fourier/Laplace/Z/Mellin/Wavelet/NTT, `discrete/` difference eqs/sums/boolean/logic/proofs/sets/graphs, `math/` series/polys/linalg/optimization).

# 5. Transform Kernels

Butterfly and twiddle helpers are documented templates over the operations above, not opcodes:

| Kernel | Template |
| :--- | :--- |
| radix-2 FFT butterfly | `t = cmul(w, b)`, `lo = cadd(a, t)`, `hi = csub(a, t)`; twiddle `w = cexp(cmake(0, -2*pi*k/N))`, tabulated for fixed `N` |
| inverse FFT | conjugate input and output (`cconj`), scale by `1/N` |
| bit reversal permutation | index `bitrev` (shifted right by `64 - log2 N`), then `vec.shuffle` for a constant size |
| Walsh-Hadamard butterfly | `lo = fadd(a, b)`, `hi = fsub(a, b)` per stage (or `vec.add`, `vec.sub` on halves via `vec.shuffle`) |
| one level DWT (orthogonal) | `s = sum h[k] x[2n+k]`, `d = sum g[k] x[2n+k]` with `g[k] = (-1)^k h[L-1-k]`; per tap `fma`; downsampling by `vec.shuffle` |
| NTT butterfly | see Section 4 of document 29 |
| convolution | direct: `vec.fma` over shifted slices; fast: forward transform, `cmul`, inverse transform |

Rule rows (document 29 Section 7, family `transform`): the adjoint of the unnormalized DFT is the conjugate transpose, equal to `N` times the inverse; the inverse of the Walsh-Hadamard transform is itself divided by `N`; an orthogonal wavelet transform has its inverse as adjoint (perfect reconstruction); the adjoint of a convolution with `b` is the correlation with `b`; the kernel derivatives of the Fourier, Laplace, Z, Mellin and Hankel transforms are in the notes of the rows.

# 6. Counts and Deferred List

Added by this revision: 0 new type tags (complex as `vec(f, 2)`); 108 new operations in `160` to `1E8`: float math 70 (unary 54: 34 elementary and logistic, 20 special; binary 15; ternary 1), number theory 13, complex 25; 177 derivative rule rows; 1 link pass (`canonical_dataflow`) with the semantic hash; 2 optional sections (`GRAD` 42, `SEMH` 43); 2 DCVBF record kinds (`RALT` 65, `RDER` 66); 1 reader (`module_hex`).

Deferred, with the reason:

| Item | Reason |
| :--- | :--- |
| exact rational, decimal and wide integer types | each needs a canonical form rule and a hash rule per type; library level over `gcd` and `umulhi` until designed |
| Montgomery and Barrett as operations | templates over `umulhi`, `mul.wrap`, `select` are short; a primitive would not change the format semantics |
| machine lowering and kernels for all new operations | out of scope by the owner's order; refused with E9345 |
| loop normal form, `canonical_dataflow` on branches | needs a loop and branch canonical form (induction variables, predicated merges) |
| numeric folding of literal arithmetic | the library has no float bit reinterpretation; exact points are folded by bit pattern |
| `fdigamma`, Airy, zeta derivative in closed form | the derivative is not an operation of this set: numeric rule rows |
| integer and complex calls in the front end | the converter has no complex type and no integer call mapping; the operations are reachable through listings |
| passes calling the `GRAD` and `SEMH` maintenance | the module model has no optional section storage |
| derivative rules of matrix decompositions, eigen and graph signal bases | engine catalog rules over tensor operations, not VBF operations |
| tensors as a VBF type | containers over vectors; a tensor type is a separate design |
