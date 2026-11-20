# VETRA COMPLEX NUMBER DTYPE (`$cmplx($_dtype)`) & OPERATIONS SPECIFICATION

- **Source Conventions & References:** [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md), [`struct,classes-and-functions.md`](struct,classes-and-functions.md), [`vetra-dtypes.md`](../../.dmp/.fmt/vetra-dtypes.md), [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md)
- **Reference Implementation Mirror:** [`complex_.py`](/root/projects/sentinel-agentic-platforms/sentinel/backend/src/modules/models/deep_learning/activations/Complex/complex_.py) (`Complex`, `ComplexLinear`, `_unravel_index`, and module-level `__all__` wrappers)
- **NOTE (purpose):** This convention defines Vetra's native parameterized complex type `$struct: $cmplx($_dtype)` and catalogs **every** lifecycle, storage, algebraic, trigonometric, hyperbolic, special-function, linear-algebra, polynomial, spectral/signal, neural-activation, indexing, reduction, and layer operation from `complex_.py`.

---

## 1. Canonical `$struct: $cmplx($_dtype)` Definition & Memory Layout

### 1.1 Parameterized Struct Definition

```vetra
$struct: $cmplx($_dtype) {
    $_dtype real;
    $_dtype imag;
}
```

### 1.2 Allowed `$_dtype` Base Types, DCVBF Encoding & Width Caps

| Family | Allowed `$_dtype` Variants | DCVBF 1-Byte Tag (`vetra-dtypes.md`) | Notes |
| :--- | :--- | :--- | :--- |
| **Signed Integer Complex** | `int4`–`int8k` (`int8`, `int16`, `int32`, `int64`, ...) | `0xA8`–`0xAB` (`cmplx-int8/16/32/64`) | `cmplx-<int*>` |
| **Unsigned Integer Complex** | `uint4`–`uint16k` (`uint8`, `uint16`, `uint32`, `uint64`, ...) | `0xAC`–`0xAF` (`cmplx-uint8/16/32/64`) | `cmplx-<uint*>` |
| **Floating-Point Complex** | `float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`–`float16k` (`float32`, `float64`, `float128`, ...) | `0xA0`–`0xA7` (`cmplx-float8`..`cmplx-float1k`) | Default numeric scalar `float32` (`cmplx-float32`) |

- **Parametric Training Container Rules (`$param` family):** Inside `$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, and `$ppl`:
  - Element precision is fixed at the declared width (no elastic stretching), while `$vmem` compression (quantization, codebook LUTs, sparsity bitmasks) must remain supported.
  - Default maximum component width is **32 bits** (`cmplx-float32`, `cmplx-int32`, `cmplx-uint32`); **64 bits** (`cmplx-*64`) is allowed **only** via the top-of-file Phase-0 environment configuration; widths **`> 64` bits are forbidden**.
- **Imaginary Literals:** Vetra natively supports both `i` and `j` imaginary suffixes (e.g., `c'3+4j'`, `3.0 + 4.0i`).

### 1.3 Scalar AoS vs. `$vmem` Stacked / SoA Representation (`Complex`)

- **Scalar Struct (`AoS`):** A scalar `$cmplx($_dtype)` stores contiguous `{ $_dtype real; $_dtype imag; }` (e.g., `8 B` for `cmplx-float32`, `16 B` for `cmplx-float64`).
- **Tensor / Stacked Format (`Complex` Model):** Mirrors multi-dimensional complex tensors by storing real and imaginary halves stacked along an explicit axis `dim` (size `2` at `dim`) with `arrangement`:
  - `'split'` (default): First half / slice `0` is `real`, slice `1` is `imag` (or split along `split_dim`).
  - `'alt'`: Even indices (`0, 2, 4, ...`) form `real`; odd indices (`1, 3, 5, ...`) form `imag`.
  - **Odd-Dimension Folding:** Real inputs folded along `split_dim` of odd length are zero-padded by `1` element before splitting (`F.pad`). Scalar / out-of-bounds `dim` appends `imag = 0` at the end.
  - **Dictionary Wrapping:** Nested map/dict inputs populate `data_store[str(k)]` recursively as `Complex` entries.
  - **`$vmem` SoA Synergy:** Homogeneous arrays split into separate compressed `real[]` and `imag[]` streams (see [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md) §5), eliminating AoS padding and letting sparse imaginary parts collapse cleanly.

### 1.4 `$impl: $cmplx` Inherent Method Block & `$cls: $cmplx` Class Composition

Per [`struct,classes-and-functions.md`](struct,classes-and-functions.md) (Sections 2.5 & 4) and [`oop-and-meta-programming.md`](oop-and-meta-programming.md) (`R3-1`), all methods documented in Sections 2–12 are grouped inside an inherent `$impl: $cmplx` block and composed with `$struct: $cmplx($_dtype)` into the `$cls: $cmplx` class:

1. **Data Layout (`$struct`):**
   ```vetra
   $struct: $cmplx($_dtype) {
       $_dtype real;
       $_dtype imag;
   }
   ```
2. **Inherent Methods, Factories & Operators (`$impl`):**
   ```vetra
   $impl: $cmplx {
       # Receiver rule (R3-1): no explicit `self` parameter; instance is `$cslf`.
       # Mutating / in-place `*_` methods return `-> &$cslf`; value methods return `-> $cmplx($_dtype)`.
       # Python internal helpers map to Vetra anti-dunder visibility:
       #   _real -> real_$, _imag -> imag_$, _wrap -> wrap_$, _is_stacked -> is_stacked_$

       $mtd: mag() -> $_dtype         { $ret sqrt($cslf.real * $cslf.real + $cslf.imag * $cslf.imag); }
       $mtd: phi() -> $_dtype         { $ret atan2($cslf.imag, $cslf.real); }
       $mtd: conj() -> $cmplx($_dtype){ $ret $cmplx($cslf.real, -$cslf.imag); }
       $mtd: conj_() -> &$cslf        { $cslf.imag <- -$cslf.imag; $ret $cslf; }

       $static $fn: "zeros"(*sizes, dim <- -1, dtype <- float32, device <- $null) { ... }
       $operator: "+"(other) -> $cmplx($_dtype) { ... }
       $operator: "@"(other) -> $cmplx($_dtype) { ... }
       # ... all methods in Sections 2–12
   }
   ```
3. **Class Composition (`$cls`):**
   ```vetra
   $cls: $cmplx(*args, **kwargs) {
       $struct: $cmplx($_dtype);
       $impl:   $cmplx;
   }

   # Canonical named declaration with explicit constructor & neural layer companion:
   $cls: $name <- "cmplx" {
       $struct: $cmplx($_dtype);
       $impl:   $cmplx;
       $mtd: $init(*args, **kwargs) { ... }
   }

   $cls: $name <- "ComplexLinear" {
       $mtd: $init(in_features, out_features, bias <- true, dim <- -1, *args, **kwargs) { ... }
       $mtd: $fw(x: $cmplx) { $ret x.linear($cslf.w_$, $cslf.b_$); }
   }
   ```

---

## 2. Core Lifecycle, Autograd, Device & Storage Metadata Methods

### 2.1 Initialization, Lifecycle & Tensor Protocol

| Method / Helper | Signature / Arguments | Semantics |
| :--- | :--- | :--- |
| `__init__` | `(data, dim=None, dtype=float32, device=None, arrangement='split', is_stacked_flag=False, *args, **kwargs)` | Initializes complex tensor from scalar, sequence, map/dict, real/complex tensor, or `Complex` instance; normalizes `dim` and sets `_is_stacked = True`. |
| `__initialize__` | `(data)` | Dispatches `None`, `dict` (`data_store`), scalars/lists/tuples/sets/complex/tensors/array-like, or existing `Complex` into `__process_tensor__`. |
| `__process_tensor__` | `(tensor)` | Resolves positive `dim` (auto-detecting size-`2` axes when `dim=None`); stacks `[real, imag]` for native complex inputs or splits/pads real inputs according to `arrangement` (`'split'` vs. `'alt'`). |
| `_wrap` | `(tensor, dim=None)` | Wraps a stacked `[real, imag]` tensor back into a `Complex` instance preserving `dim`, `dtype`, `device`, `arrangement`, and `**kwargs`. |
| `_unravel_index` | `(linear_idx: int, shape: Tuple[int, ...])` | Converts a linear flat offset into multi-dimensional coordinate indices. |
| `__repr__` / `__str__` | `()` | Returns formatted descriptor: `Complex(shape=..., dtype=..., device=..., arrangement=...)`. |
| `clone` | `()` | Deep copy of underlying tensor and complex metadata (`is_stacked_flag=True`). |
| `detach` / `detach_` | `()` | Returns detached copy (`detach`) or detaches in-place (`detach_`) from the autograd graph. |
| `copy_` | `(sentinel, non_blocking=False)` | Copies data in-place from `sentinel` (`Complex` or tensor) into `self`, supporting asynchronous `non_blocking` transfer. |
| `__getstate__` / `__setstate__` | `()` / `(state)` | Serialization and deserialization state hooks for pickling/checkpointing. |
| `__torch_function__` | `(cls, func, types, args=(), kwargs=None)` | Dynamically intercepts `torch.*` namespace calls and dispatches them to matching `Complex` methods. |

### 2.2 Autograd & Gradients

| Method / Property | Signature / Semantics |
| :--- | :--- |
| `requires_grad` *(property + setter)* | Gets or mutates gradient-tracking flag on underlying stacked storage. |
| `requires_grad_` | `(requires_grad=True) -> self` — sets gradient tracking in-place. |
| `grad_fn` *(property)* | Returns the backward `GradFn` node attached in the autograd computation graph. |
| `is_leaf` *(property)* | Returns `True` if tensor is a leaf parameter/tensor in the autograd graph. |
| `backward` | `(gradient=None, retain_graph=None, create_graph=False)` — runs reverse-mode backpropagation through underlying tensor (accepts `Complex` or real `gradient` seed). |
| `retain_grad` | `()` — retains `.grad` on non-leaf intermediate complex tensors. |
| `grad` *(property)* | Returns accumulated gradients wrapped as a `Complex` instance (or `None`). |
| `register_hook` | `(hook)` — attaches a backward gradient hook callback to underlying tensor storage. |

### 2.3 Device, Memory & Storage

| Method / Property | Signature / Semantics |
| :--- | :--- |
| `to` / `cpu` / `cuda` | `to(*args, **kwargs)`, `cpu()`, `cuda(device=None)` — moves underlying tensor (and `data_store` dict entries) across CPU (`$tier2_dram`) and GPU (`$tier1_vram`) devices. |
| `get_device` | Returns ordinal integer ID of GPU device storing the tensor. |
| `is_cuda` / `is_cpu` *(properties)* | Boolean predicates indicating GPU vs. CPU residency. |
| `is_sparse` *(property)* | Returns `True` if sparse storage is used (`False` for dense stacked `Complex`). |
| `is_complex` / `is_floating_point` / `is_signed` | Return `True` for complex representation compatibility. |
| `is_conj` / `resolve_conj` | `is_conj()` queries conjugate view flag; `resolve_conj()` materializes/returns `self`. |
| `is_nonzero` | Returns `True` if single-element scalar complex value is non-zero (`mag != 0`). |
| `is_same_size` | `(other)` — checks identical logical complex shape with `other`. |
| `is_contiguous` / `contiguous` | Checks memory contiguity (`is_contiguous()`) or returns contiguous copy (`contiguous()`). |
| `share_memory_` / `is_shared` | Moves underlying storage into IPC shared memory (`share_memory_()`) or queries status (`is_shared()`). |
| `pin_memory` / `is_pinned` | Locks host pages (`PageLockedBuffer` in `$tier2_dram`) for fast async DMA to GPU, or checks pin status. |
| `layout` *(property)* / `storage` / `storage_offset` / `data_ptr` / `stride` | Low-level memory layout, underlying storage object, offset, raw data pointer, and per-dimension `stride(dim=None)`. |
| `as_strided` / `set_` / `resize_` / `resize_as_` | `as_strided(size, stride, storage_offset=None)`, `set_(source)`, `resize_(size)`, `resize_as_(other)` — view re-striding, storage aliasing, and in-place resizing. |

### 2.4 Shape, Size & Type Casting

| Method / Property | Signature / Semantics |
| :--- | :--- |
| `shape` / `shape_` / `ndim` / `ndim_` / `ndimension` | Logical complex shape (omitting stacked complex `dim` of size `2`) and logical dimension count. |
| `size` / `numel` / `nelement` / `element_size` | `size(dim=None)` logical dimension extent; `numel()` / `nelement()` total complex elements; `element_size()` byte size of one complex element (`2 * scalar_bytes`). |
| `type_as` | `(tensor)` — casts component dtype/device to match `tensor`. |
| `bfloat16` / `half` / `float` / `double` | Casts underlying component precision to `bf16`, `float16`, `float32`, or `float64` (preserving `Complex` wrapper). |
| `bool` / `long` / `int` | Element-wise cast: `bool()` checks `mag() != 0`; `long()` / `int()` cast `mag()` to `int64` / `int32`. |
| `__int__` / `__float__` / `__complex__` / `__bool__` | Python scalar conversions: `__int__`/`__float__` use scalar magnitude; `__complex__` returns `(real + imag*1j)`; `__bool__` requires `numel == 1` (`mag != 0`, raises on multi-element tensors). |
| `item` / `tolist` / `numpy` / `__array__` | Scalar Python `complex` extraction (`item()`), nested Python list conversion (`tolist()`), and NumPy `ndarray` interop (`numpy()`, `__array__(dtype=None)`). |
| `view_as_real` / `view_as_complex` | `view_as_real()` returns real tensor with trailing `2` axis `(..., 2)`; static `view_as_complex(real_tensor, dim=-1)` wraps `(..., 2)` real storage into `Complex`. |

---

## 3. Component Accessors, Polar Coordinates & Fundamental Unary Operations

### 3.1 Component Accessors (`real` / `imag`)

| Member | Kind | Semantics |
| :--- | :--- | :--- |
| `_real()` / `_imag()` | Internal accessors | Unbinds underlying tensor along `self.dim`, returning slice `0` (`real`) or `1` (`imag`). |
| `real` *(property + setter)* | Get / in-place mutate | Reads real component tensor or copies/fills into slice `0` in-place. |
| `imag` *(property + setter)* | Get / in-place mutate | Reads imaginary component tensor or copies/fills into slice `1` in-place. |
| `real_part` / `imag_part` | Property aliases | Compatibility aliases returning `self.real` / `self.imag`. |

### 3.2 Polar Representation, Magnitude, Phase & Direction

| Operation | Formula / Semantics |
| :--- | :--- |
| `mag` / `magnitude` / `abs` / `absolute` / `__abs__` | Euclidean modulus: $\|z\| = \sqrt{a^2 + b^2}$ (`l2_magnitude`: $\|z\|^2 = a^2 + b^2$). |
| `phi` / `phase` / `angle` | Principal argument: $\arg(z) = \operatorname{atan2}(b, a) \in (-\pi, \pi]$. |
| `to_polar` / `from_polar` | `to_polar()` returns `(mag(), phi())`; classmethod `from_polar(mag, phi, dim=-1)` builds $r\cos\phi + i\,r\sin\phi$. |
| `unit` / `normalize` / `sign` / `sign_` / `sgn` | Unit phasor on complex unit circle: $\operatorname{sgn}(z) = \frac{z}{\|z\|}$ (`normalize(inplace=False)` wraps `unit()`, `sign_()` mutates in-place). |
| `unit_conj` | Normalized conjugate: $\frac{\bar{z}}{\|z\|}$. |
| `phase_shift(Phi)` | Multiplies `z` by unit phase rotation $\cos(\Phi) + i\sin(\Phi)$. |
| `unwrap(dim=-1)` | Unwraps phase discontinuities across `dim` beyond $\pm\pi$ (`torch.unwrap` with manual `diff_mod` + `cumsum` fallback). |
| `deg2rad` / `rad2deg` | Scales phase angle between degrees and radians while preserving magnitude (`from_polar(mag, converted_phi)`). |
| `copysign(other)` | Combines magnitude $|z_{\text{self}}|$ with phase $\phi(z_{\text{other}})$ via `from_polar`. |

### 3.3 Conjugation, Transposition, Reciprocal & Negation

| Operation | Semantics |
| :--- | :--- |
| `conj(inplace=False, out=None)` / `conj_()` / `conjugate()` | Complex conjugate $\bar{z} = a - bi$ (`conj_()` is in-place). |
| `T` / `mT` *(properties)* | Transpose (`transpose(-1, -2)` for `T`, `transpose(-2, -1)` for matrix transpose `mT`; `t()` for 2D transpose `(0, 1)`). |
| `H` / `mH` / `hermitian()` / `adjoint()` | Conjugate (Hermitian) transpose: $\overline{A}^T$ (`mT` followed by `conj()`). |
| `inv()` / `reciprocal(inplace=False)` / `reciprocal_()` | Element-wise multiplicative inverse: $z^{-1} = \frac{a - bi}{a^2 + b^2}$. |
| `negation(inplace=False)` / `__neg__()` / `__pos__()` | Unary negation ($-z = -a - bi$) and unary plus (`+z`). |

---

## 4. Factory Constructors, Random Samplers, Weight Initializers & Collation

### 4.1 Factory Constructors

| Factory Method | Signature / Semantics |
| :--- | :--- |
| `zeros` / `ones` / `empty` / `full` | `(*sizes, dim=-1, dtype=float32, device=None)` (with `fill_value` for `full`) — creates `0+0i`, `1+0i`, uninitialized, or constant-filled `Complex` tensors. |
| `zeros_like` / `ones_like` / `empty_like` / `full_like` | Clones metadata/shape from `other` (`empty_like` / `full_like` accept optional `dtype`, `device` overrides). |
| `new_zeros` / `new_ones` / `new_empty` / `new_full` / `new_tensor` | Instance constructors inheriting `self`'s `dtype`/`device` (`new_tensor(data, dtype=None, device=None, requires_grad=False)`). |
| `eye(n, m=None, dim=-1, dtype=float32, device=None)` | 2D complex identity/diagonal-ones matrix ($1 + 0i$ on diagonal). |
| `arange(start, end=None, step=1, ...)` | 1D evenly spaced complex sequence along real axis (`imag = 0`). |
| `linspace(start, end, steps, dim=-1)` | Linearly interpolates real and imaginary components independently from complex `start` to complex `end`. |
| `logspace(start, end, steps, base=10.0, dim=-1)` | Logarithmic grid $b^{x + iy} = e^{(\ln b)x} (\cos((\ln b)y) + i\sin((\ln b)y))$. |
| `from_numpy(ndarray, dim=-1)` / `from_polar(mag, phi, dim=-1)` | Constructs `Complex` from NumPy array or polar `(mag, phi)` tensors. |
| `meshgrid(*tensors, indexing='ij')` | Produces coordinate grids over `Complex` / tensor inputs. |
| `vander(N=None)` | Generates Vandermonde matrix `[z^(N-1), ..., z^0]` along columns. |
| `collate(batch)` *(staticmethod)* | PyTorch DataLoader collate helper stacking batch elements into a single `Complex` tensor. |

### 4.2 Random Generators & In-Place Samplers

| Method | Signature / Distribution Semantics |
| :--- | :--- |
| `rand` / `rand_like` / `randn` / `randn_like` | Independent `Uniform(0, 1)` (`rand*`) or `Normal(0, 1)` (`randn*`) for both `real` and `imag`. |
| `zero_()` / `fill_(value)` / `fill_diagonal_(fill_value, wrap=False)` | In-place zero fill, scalar/complex fill, and main-diagonal fill. |
| `uniform_(from_val=0, to_val=1)` / `normal_(mean=0, std=1)` | In-place uniform and normal sampling applied across stacked real/imag storage. |
| `bernoulli` / `bernoulli_(p=0.5)` | Static `bernoulli(p, size=None)` and in-place `bernoulli_(p)` binary sampling. |
| `exponential` / `exponential_(lambd, size)` | Static & in-place exponential distribution sampling on real/imag parts. |
| `geometric` / `geometric_(p, size)` | Static & in-place geometric distribution sampling. |
| `log_normal` / `log_normal_(mean, std, size)` | Static & in-place log-normal distribution sampling. |
| `multinomial(input, num_samples, replacement=False)` *(staticmethod)* | Samples indices proportional to tensor magnitudes `mag()`. |
| `random_(from_=0, to=None)` / `cauchy_(median=0.0, sigma=1.0)` | In-place discrete uniform and continuous Cauchy sampling. |

### 4.3 Complex Deep Learning Weight Initializers

| Initializer | Mathematical Formulation |
| :--- | :--- |
| `xavier_uniform_(tensor, gain=1.0)` | Samples `real`, `imag` $\sim \mathcal{U}(-b, b)$ with $b = \text{gain}\sqrt{\frac{3}{\text{fan\_in} + \text{fan\_out}}}$ so $\operatorname{Var}(Z) = \frac{2\cdot\text{gain}^2}{\text{fan\_in}+\text{fan\_out}}$ (with $\sigma_{\text{part}}$ tuned cleanly per half). |
| `xavier_normal_(tensor, gain=1.0)` | Samples `real`, `imag` $\sim \mathcal{N}(0, \sigma_{\text{part}}^2)$ where $\sigma_{\text{part}} = \frac{\text{gain}}{\sqrt{2(\text{fan\_in} + \text{fan\_out})}}$. |
| `kaiming_uniform_(tensor, a=0, mode='fan_in', nonlinearity='leaky_relu')` | Complex He uniform init with gain $g$ and bound $\sqrt{3}\,g / \sqrt{\text{fan}}$. |
| `kaiming_normal_(tensor, a=0, mode='fan_in', nonlinearity='leaky_relu')` | Complex He normal init with component std $g / \sqrt{2\,\text{fan}}$. |
| `orthogonal_(tensor, gain=1.0)` | Draws complex Gaussian matrix, runs `qr`, and copies semi-unitary matrix $Q \cdot \text{gain}$ (`Q^H Q = I` or `Q Q^H = I`). |

---

## 5. Arithmetic, Multi-Mode Multiplication/Division & Operator Overloads

### 5.1 Addition, Subtraction & Basic Arithmetic Operators

| Method / Operator | Semantics |
| :--- | :--- |
| `add(other, inplace=False, out=None)` | Component-wise `(a + c) + (b + d)i`. Overloads: `__add__`, `__radd__`, `__iadd__`. |
| `subtract(other, inplace=False, out=None)` / `sub(other, alpha=1)` / `sub_(other, alpha=1)` | Component-wise `(a - alpha*c) + (b - alpha*d)i`. Overloads: `__sub__`, `__rsub__`, `__isub__`. |
| `fmod(divisor)` / `remainder(divisor)` | Element-wise C `fmod` / floored `remainder` on real and imaginary components independently. |
| `addcmul(t1, t2, value=1.0)` / `addcmul_` | Complex FMA: $\text{self} + \text{value} \cdot (t_1 \odot t_2)$. |
| `addcdiv(t1, t2, value=1.0)` / `addcdiv_` | Fused add-divide: $\text{self} + \text{value} \cdot (t_1 / t_2)$. |
| `lerp(end, weight)` / `lerp_` | Linear interpolation: $\text{self} + \text{weight} \cdot (\text{end} - \text{self})$. |

### 5.2 Multi-Mode `multiply(other, inplace=False, out=None, mul_type=...)`

Aliases: `mul(other)`, `mul_(other)`, `__mul__`, `__rmul__`, `__imul__`. Computes $(A_r + i A_i) \star (B_r + i B_i) = (A_r \star B_r - A_i \star B_i) + i(A_r \star B_i + A_i \star B_r)$ across **9 supported `mul_type` modes**:

| `mul_type` | Underlying Operation | Shape Constraint |
| :--- | :--- | :--- |
| `'hadamard'` / `'element_wise'` *(default)* | Element-wise product with broadcasting | Shapes equal or broadcastable |
| `'dot'` | 1D complex dot product (unconjugated bilinear $a \cdot b$) | Both inputs 1D, equal length |
| `'matmul'` | Standard / batched matrix multiply `@` | Rank $\ge 1$, inner dims match |
| `'inner'` / `'frobenius'` | Global Frobenius sum $\sum (A \odot B)$ | Identical shapes |
| `'outer'` | Tensor outer product (`tensordot(..., dims=0)`) | Any shapes |
| `'kron'` / `'kronecker'` | Kronecker product (`torch.kron`) | Warns on rank mismatch |
| `'khatri_rao'` / `'kr'` | Column-wise Khatri-Rao product (`"ik,jk->ijk"` reshaped `(-1, cols)`) | Both 2D with equal column count |
| `'mode_n'` | Tensor–matrix mode-$n$ contraction (`mode=<int>`, `dims=([mode],[1])`) | Second input 2D matching `shape[mode]` |
| `'einsum'` | Custom Einstein contraction (`mul_format=<str>`) | Valid `einsum` subscript |

### 5.3 Multi-Mode `divide(other, inplace=False, out=None, div_type=...)`

Aliases: `div(other)`, `div_(other)`, `true_divide(other)`, `__truediv__`, `__rtruediv__`, `__itruediv__`. Supports **4 `div_type` modes**:

| `div_type` | Semantics / Formula |
| :--- | :--- |
| `'element_wise'` / `'hadamard'` *(default)* | Element-wise complex division $z_1 / z_2$ with broadcast validation |
| `'matrix'` / `'inv'` | Right matrix inversion multiply: $A B^{-1}$ (`matmul(A, inv(B))`) |
| `'solve_right'` | Linear solve without explicit inverse: `solve(B^T, A^T)^T` |
| `'pinv'` | Moore-Penrose pseudoinverse multiply: `matmul(A, pinv(B))` |

---

## 6. Powers, Roots, Exponentials, Logarithms & Special Functions

### 6.1 Powers, Roots & Floating-Point Primitives

| Method | Formula / Semantics |
| :--- | :--- |
| `sqrt(inplace=False, out=None)` / `sqrt_()` | Principal square root in polar form: $\sqrt{\|z\|}\,e^{i\,\phi/2}$. |
| `rsqrt(inplace=False, out=None)` / `rsqrt_()` | Reciprocal square root: $1 / \sqrt{z}$ (`sqrt().reciprocal()`). |
| `square()` / `square_()` | Complex square: $z^2$ (`pow(2)`). |
| `pow(exponent)` / `__pow__` / `__rpow__` / `__ipow__` | Complex power: $z^w = \exp(w \cdot \log(z))$ (with reverse scalar/tensor `other ** self` via `__rpow__`). |
| `root(n: int, k: int = 0, inplace=False)` | $k$-th branch of the $n$-th complex root: $\|z\|^{1/n} e^{i(\phi + 2\pi k)/n}$. |
| `hypot(other)` | Element-wise modulus hypotenuse: $\sqrt{\|z_1\|^2 + \|z_2\|^2}$. |
| `ldexp(other)` | Element-wise scale by power of 2: $z \cdot 2^{\text{other}}$ (`other` real or complex). |
| `frexp()` | Decomposes `mag()` into `(mantissa_fraction, exponent)` via `torch.frexp`. |
| `nextafter(other)` | Next representable floating value on `real` and `imag` towards `other`. |

### 6.2 Exponentials & Logarithms

| Method | Formula / Semantics |
| :--- | :--- |
| `exp(inplace=False, out=None)` / `exp_()` | Complex exponential: $e^{a+bi} = e^a(\cos b + i\sin b)$. |
| `exp2(inplace=False, out=None)` | Base-2 exponential: $2^z = e^{z \ln 2}$. |
| `exp10(inplace=False, out=None)` | Base-10 exponential: $10^z = e^{z \ln 10}$. |
| `exp_n(n=e, inplace=False, out=None)` | Arbitrary-base exponential: $n^z = e^{z \ln n}$. |
| `expm1(inplace=False)` | Shifted exponential: $e^z - 1$ (`exp().subtract(1)`). |
| `iexp()` | Pure imaginary exponential: $e^{iz} = \cos z + i\sin z$ (`e^{-b}(\cos a + i\sin a)`). |
| `log(inplace=False, out=None)` / `log_()` | Principal complex natural log: $\ln z = \ln\|z\| + i\arg(z)$. |
| `log2(inplace=False)` / `log10(inplace=False)` / `logn(n, inplace=False)` | Base-2, base-10, and base-$n$ complex logarithms: $\ln(z) / \ln(n)$. |
| `log1p(inplace=False)` | $\ln(1 + z)$. |
| `xlogy(other)` | $z \cdot \ln(\text{other})$ element-wise. |
| `logsumexp(dim, keepdim=False)` / `logcumsumexp(dim)` | $\log\sum e^z$ and cumulative $\log\operatorname{cumsum} e^z$ along `dim`. |
| `logaddexp(other)` / `logaddexp2(other)` | $\ln(e^x + e^y)$ and $\log_2(2^x + 2^y)$. |
| `logit(eps=None)` | Complex inverse sigmoid / log-odds: $\ln\frac{z}{1 - z}$ (with optional clamp `eps`). |

### 6.3 Special Mathematical Functions

| Method | Semantics |
| :--- | :--- |
| `erf()` / `erf_()` / `erfc()` / `erfc_()` | Complex Gauss error function $\operatorname{erf}(z)$ and complementary error function $\operatorname{erfc}(z)$ via `torch.special`. |
| `gamma()` / `lgamma()` | Complex Gamma $\Gamma(z)$ (with `exp(gammaln(z))` fallback) and log-Gamma $\ln\Gamma(z)$. |
| `digamma()` / `polygamma(n)` | Logarithmic derivative $\psi(z)$ and $n$-th derivative $\psi^{(n)}(z)$ applied across components. |
| `i0()` | Modified Bessel function of order 0 $I_0(\|z\|)$ applied to magnitude. |
| `sinc(inplace=False)` / `sinc_()` | Normalized complex sinc: $\frac{\sin(\pi z)}{\pi z}$. |
| `heaviside(values)` | Complex step function applied to magnitude (`real > 0`, taking `values` when `|z| == 0`). |

---

## 7. Trigonometric, Reciprocal Trig, Hyperbolic & Inverse Functions

All functions operate analytically over $\mathbb{C}$, accepting `inplace=False` and `out=None` (with standalone `*_` in-place variants for core families):

| Family | Methods (Analytic Complex Definitions) | In-Place Variants |
| :--- | :--- | :--- |
| **Circular Trig** | `sin`, `cos`, `tan` ($\frac{\sin z}{\cos z}$), `cot` ($\frac{1}{\tan z}$), `sec` ($\frac{1}{\cos z}$), `cosec` ($\frac{1}{\sin z}$) | `sin_`, `cos_`, `tan_` |
| **Inverse Circular Trig** | `arcsin` / `asin` ($-i\ln(iz + \sqrt{1-z^2})$), `arccos` / `acos` ($-i\ln(z + i\sqrt{z^2-1})$), `arctan` / `atan` ($\frac{i}{2}\ln\frac{1-iz}{1+iz}$), `arcsec` ($\arccos(1/z)$), `arccosec` ($\arcsin(1/z)$), `arccot` ($\arctan(1/z)$) | `asin_`, `acos_`, `atan_` |
| **Hyperbolic** | `sinh` ($\sinh a \cos b + i\cosh a \sin b$), `cosh` ($\cosh a \cos b + i\sinh a \sin b$), `tanh` ($\frac{\sinh z}{\cosh z}$), `coth` ($\frac{1}{\tanh z}$), `sech` ($\frac{1}{\cosh z}$), `cosech` ($\frac{1}{\sinh z}$) | `sinh_`, `cosh_`, `tanh_` |
| **Inverse Hyperbolic** | `arcsinh` / `asinh` ($\ln(z + \sqrt{z^2+1})$), `arccosh` / `acosh` ($\ln(z + \sqrt{z^2-1})$), `arctanh` / `atanh` ($\frac{1}{2}\ln\frac{1+z}{1-z}$), `arccoth` ($\operatorname{arctanh}(1/z)$), `arcsech` ($\operatorname{arccosh}(1/z)$), `arccosech` ($\operatorname{arcsinh}(1/z)$) | `asinh_`, `acosh_`, `atanh_` |

---

## 8. Linear Algebra, Decompositions, Solvers & Tensor Contractions

### 8.1 Products, Bilinear/Hermitian Geometry & Contractions

| Method | Semantics |
| :--- | :--- |
| `matmul(other, out=None)` / `__matmul__` | Complex matrix multiplication `@`. |
| `mm` / `bmm` / `mv` | 2D matrix–matrix, 3D batched matrix–matrix, and matrix–vector multiply aliases with `out=` support. |
| `addmm` / `addmm_` / `baddbmm` / `baddbmm_` / `addbmm` / `addmv` / `addmv_` / `addr` / `addr_` | $\beta \cdot \text{self} + \alpha \cdot (M_1 M_2)$ (and batched, reduced-batch, mat-vec, outer-vec forms, plus in-place `*_`). |
| `chain_matmul(*matrices)` *(staticmethod)* | Optimal-parenthesization chained complex matrix multiply. |
| `dot(other)` / `vdot(other)` / `inner(other)` | `dot` / `inner` compute unconjugated $\sum a_k b_k$; `vdot` computes Hermitian inner product $\sum \bar{a}_k b_k$. |
| `outer(other)` / `ger(other)` / `kron(other)` / `cross(other, dim=-1)` | Vector outer product (`outer` / alias `ger`), Kronecker product (`kron`), and 3D complex cross product (`cross`). |
| `tensordot(other, dims=2)` / `einsum(equation, *tensors)` | Generalized $N$-axis contraction (`tensordot`) and classmethod multi-operand `einsum`. |
| `cosine_similarity(other, dim=-1, eps=1e-8)` / `proj(other)` | Hermitian cosine similarity $\operatorname{Re}\!\left(\frac{A \cdot B^H}{\|A\|\|B\|}\right)$ and orthogonal complex projection $\frac{\langle \text{self}, \text{other}\rangle}{\langle \text{other}, \text{other}\rangle}\text{other}$. |

### 8.2 Matrix Norms, Spectral Properties & Functions

| Method | Semantics |
| :--- | :--- |
| `det` / `logdet` / `slogdet` | Determinant, $\log(\det A)$, and `(sign, logabsdet)`. |
| `trace` | Sum of diagonal complex elements (or slice traces along last two dims). |
| `norm(ord=None, dim=None, keepdim=False)` / `nuclear_norm(dim=None, keepdim=False)` | Matrix/vector norms and trace (nuclear) norm $\sum \sigma_i$. |
| `cond(p=None)` / `matrix_rank(atol=None, rtol=None, hermitian=False)` | Condition number in norm $p$ and numerical SVD rank. |
| `is_hermitian(atol=1e-5, rtol=1e-8)` / `is_unitary(atol=1e-5, rtol=1e-8)` | Boolean checks for $A \approx A^H$ and $A^H A \approx I$. |
| `matrix_exp` / `matrix_power(n: int)` / `matrix_inv` / `pinv(rcond=1e-15, hermitian=False)` | Complex matrix exponential $e^A$, integer power $A^n$, exact inverse $A^{-1}$, and Moore-Penrose pseudoinverse $A^+$. |

### 8.3 Matrix Decompositions & Linear Solvers

| Method | Signature / Factorization or Solve Semantics |
| :--- | :--- |
| `qr(mode='reduced')` | Returns orthogonal/unitary $Q$ and upper-triangular $R$ (`A = Q R`). |
| `lu(pivot=True)` / `lu_factor(pivot=True)` / `lu_solve(LU_data, LU_pivots)` | LU decomposition (`P, L, U` or compact `LU_data, pivots`) and direct LU system solver. |
| `cholesky()` / `cholesky_solve(b, upper=False)` / `cholesky_inverse(upper=False)` | Hermitian positive-definite Cholesky factor $L$ ($A = L L^H$), solve, and inverse. |
| `ldl_factor(hermitian=True, upper=False)` / `ldl_solve(LD, pivots, b, ...)` | $LDL^H$ / symmetric $LDL^T$ factorization and linear system solver. |
| `eig()` / `eigvals()` / `eigh(UPLO='L')` / `eigvalsh(UPLO='L')` | Full general/Hermitian eigendecomposition `(eigenvalues, eigenvectors)` and eigenvalues-only queries. |
| `svd(full_matrices=True)` / `svdvals()` | Complex Singular Value Decomposition `U, S, Vh` and singular values `S`. |
| `polar_decomposition()` | Computes unitary-Hermitian polar factors $(U, P)$ such that $A = U P$ via SVD (`U_svd @ Vh`, `Vh^H @ diag(S) @ Vh`). |
| `schur(output_complex=True)` | Complex Schur decomposition `(T, Z)` ($A = Z T Z^H$ with upper-triangular $T$ and unitary $Z$). |
| `solve(B)` / `lstsq(B, rcond=None)` / `triangular_solve(B, upper=True, transpose=False, unitriangular=False)` | Exact linear solver $AX=B$, least-squares `(solution, residuals, rank, singular_values)`, and triangular system solver. |

---

## 9. Polynomial Calculus, Numerical Differences & Signal Processing

| Category | Methods & Semantics |
| :--- | :--- |
| **Polynomials** | `polyval(coeffs)` (Horner's rule evaluation), `polyfit(x, y, deg)` (static NumPy complex fit), `polyfit_instance(y, deg)` (Vandermonde least-squares fit on `self`), `polyder(m=1)` ($m$-th derivative), `polyint(m=1, k=0)` ($m$-th indefinite integral with constant `k`), `roots()` (companion matrix eigenvalues). |
| **Numerical Calculus** | `diff(n=1, dim=-1, prepend=None, append=None)` ($n$-th finite difference), `gradient(spacing=1, dim=None, edge_order=1)` (central differences), `trapezoid(x=None, dim=-1)`, `cumulative_trapezoid(x=None, dim=-1)`. |
| **FFT & STFT Transforms** | `fft`, `ifft`, `fft2`, `ifft2`, `fftn`, `ifftn`, `irfft`, `irfft2`, `irfftn`, `hfft`, `fftshift`, `ifftshift`, `stft` (complex STFT via real/imag linearity: `(stft(re)_r - stft(im)_i) + i(stft(re)_i + stft(im)_r)`), `istft`. |
| **Signal Conditioning & Windows** | `hilbert(n=None, dim=-1)` (analytic signal via frequency-domain Hilbert multiplier), `resample(orig_freq, new_freq)` (Fourier/polyphase complex signal resampling); static windows: `bartlett`, `hamming`, `hann`, `blackman_window`, `kaiser_window`. |

---

## 10. Deep Learning Activations, Pooling, Normalization, Convolutions & Layers

### 10.1 Complex Neural Network Activations

| Category | Methods & Formula / Rule |
| :--- | :--- |
| **Phase/Modulus-Aware Activations** | `modReLU(bias=0.0)` ($\operatorname{ReLU}(\|z\| + b)\frac{z}{\|z\|+\epsilon}$), `zReLU` (passes $z$ only when $a \ge 0 \land b \ge 0$), `complex_softmax(dim=-1)` ($\frac{e^{z_k}}{\sum_j e^{z_j}}$), `softsign` ($\frac{z}{1+\|z\|}$), `tanhshrink` ($z - \tanh z$), `log_sigmoid` ($\ln\frac{1}{1+e^{-z}}$). |
| **Magnitude-Driven Activations** | `softmax(dim=-1)`, `log_softmax(dim=None)`, `softplus(beta=1, threshold=20)`, `gelu(approximate='none')`. |
| **Split Real/Imag Activations** | `relu`, `relu_`, `cReLU`, `leaky_relu(negative_slope=0.01)`, `relu6`, `elu(alpha=1.0)`, `selu`, `silu` ($z\odot\sigma(z)$), `mish` ($z\odot\tanh(\operatorname{softplus}(z))$), `sigmoid`, `sigmoid_`, `hardtanh`, `hardsigmoid`, `hardswish`, `softshrink(lambd=0.5)`, `hardshrink(lambd=0.5)`, `glu(dim=-1)` (splits along `dim` with sigmoidal gating). |

### 10.2 Convolutions, Pooling, Normalization & Regularization

| Category | Methods & Semantics |
| :--- | :--- |
| **Convolutions** | `conv1d`, `conv2d`, `conv3d` `(weight, bias=None, stride=1, padding=0, dilation=1, groups=1)` — executes full complex convolution `(W_r*X_r - W_i*X_i) + i(W_r*X_i + W_i*X_r)` natively. |
| **Pooling & Spatial/Resizing** | `max_pool2d`, `adaptive_max_pool2d` (magnitude-based selection preserving complex value at argmax), `avg_pool2d`, `adaptive_avg_pool2d` (real/imag averaged independently), `interpolate`, `upsample`, `pixel_shuffle`, `pixel_unshuffle`, `unfold`, `fold`. |
| **Normalization & Whitening** | `whiten(dim=None, eps=1e-5)` ($2\times 2$ covariance whitening $\Sigma^{-1/2}(z-\mu)$), `layer_norm`, `group_norm`, `batch_norm`, `instance_norm`, `local_response_norm`, `renorm` / `renorm_`. |
| **Regularization & Linear Layer** | `dropout(p=0.5, training=True, inplace=False)`, `dropout2d(...)` (zeros both `real` & `imag` jointly per dropped element/channel); `linear(weight, bias=None)` ($y = x W^T + b$) backing `ComplexLinear(in_features, out_features, bias=True, dim=-1, device='cpu', dtype=float32, arrangement='split', is_stacked_flag=False)` (`__init__` + `forward`). |

---

## 11. Reductions, Statistics, Sorting, Comparisons, Masking & Rounding

| Category | Methods & Semantics |
| :--- | :--- |
| **Reductions & Cumulative Ops** | `sum`, `nansum`, `mean`, `nanmean`, `prod` (`log(prod)` via polar magnitude product & phase sum or native complex prod), `var(dim=None, correction=1)`, `std`, `cov(correction=1)`, `corrcoef()`, `cumsum(dim)`, `cumprod(dim)`, `cummax(dim)` (by `mag`), `cummin(dim)` (by `mag`), `all`, `any`, `count_nonzero`, `dist(other, p=2)`, `pdist(p=2)`, `cdist(other, p=2.0)`. |
| **Order Stats, Search & Histograms** | `max` / `amax`, `min` / `amin`, `aminmax`, `argmax`, `argmin`, `argsort`, `sort`, `msort`, `topk`, `kthvalue`, `median`, `nanmedian`, `quantile`, `nanquantile`, `mode`, `histogram`, `unique`, `unique_consecutive`, `searchsorted`, `bucketize` (magnitude-ordered where total order is required). |
| **Extrema, Clamping & Rounding** | `maximum`, `minimum`, `fmax`, `fmin` (magnitude-ordered), `clamp` / `clamp_` / `clip` / `clamp_min` / `clamp_max` (clamps magnitude/components), `round(decimals=0)`, `floor`, `ceil`, `trunc`, `fix`, `frac`, `nan_to_num`, `nan_to_num_`. |
| **Comparisons & Predicates** | `eq` (`__eq__`), `neq` / `not_equal` (`__ne__`), `equal`, `allclose`, `isclose`, `less` (`__lt__`), `less_equal` (`__le__`), `greater` (`__gt__`), `greater_equal` (`__ge__`) *(magnitude ordering for `<`, `<=`, `>`, `>=`)*, `isnan`, `isinf`, `isposinf`, `isneginf`, `isfinite`, `isreal(tol=1e-7)`, `signbit`, `__contains__`. |
| **Bitwise & Logical Masks** | `logical_not`, `bitwise_not` / `bitwise_not_` (`__invert__`), `bitwise_and` / `bitwise_and_` (`__and__`), `bitwise_or` / `bitwise_or_` (`__or__`), `bitwise_xor` / `bitwise_xor_` (`__xor__`). |

---

## 12. Indexing, Slicing, Stacking, Splitting, Scatter/Gather & Mapping

| Category | Methods & Semantics |
| :--- | :--- |
| **Indexing, Iteration & Nonzero** | `__getitem__`, `__setitem__`, `__iter__`, `__len__`, `__reversed__`, `index_select`, `take`, `take_along_dim`, `narrow`, `narrow_copy`, `select`, `nonzero`, `argwhere`, `flatnonzero`. |
| **Reshaping, Views & Geometry** | `view`, `view_as`, `reshape`, `reshape_as`, `permute`, `transpose`, `movedim`, `moveaxis`, `swapaxes`, `swapdims`, `rot90`, `flip`, `roll`, `pad`, `expand`, `expand_as`, `repeat`, `repeat_interleave`, `tile`, `broadcast_to`, `squeeze`, `squeeze_`, `unsqueeze`, `unsqueeze_`, `flatten`, `unflatten`, `ravel`, `atleast_1d`, `atleast_2d`, `atleast_3d`, `diag`, `diagflat`, `diag_embed`, `diagonal`, `triu`, `triu_`, `tril`, `tril_`. |
| **Concatenation & Splitting** | `cat`, `stack`, `hstack`, `vstack`, `dstack`, `column_stack`, `row_stack`, `split`, `tensor_split`, `chunk`, `unbind`, `hsplit`, `vsplit`, `dsplit`. |
| **Conditional & Scatter/Gather** | `where`, `where_`, `masked_fill`, `masked_fill_`, `masked_select`, `masked_scatter_`, `gather`, `scatter`, `scatter_`, `scatter_add`, `scatter_add_`, `scatter_reduce`, `scatter_reduce_`, `index_add`, `index_add_`, `index_copy`, `index_copy_`, `index_fill`, `index_fill_`, `index_put`, `index_put_`, `index_reduce_`, `put_`, `diagonal_scatter`, `select_scatter`, `slice_scatter`. |
| **Element-Wise Callables** | `apply_(callable)` and `map_(tensor, callable)` — applies arbitrary scalar/tensor transform element-wise in-place. |

---

## 13. Top-Level Module Functions (`__all__` Global Wrappers)

All module-level convenience functions in `complex_.py` wrap real/complex/tensor inputs as `Complex` if needed and delegate to the corresponding method above:

| Group | Exported Global Functions (`__all__`) |
| :--- | :--- |
| **Core & Arithmetic** | `mag`, `phi`, `unit`, `inv`, `add`, `subtract`, `multiply`, `divide` |
| **Exponentials & Logs** | `exp`, `iexp`, `exp2`, `exp10`, `exp_n`, `log`, `frexp`, `nextafter`, `xlogy` |
| **Trig & Reciprocal Trig** | `sin`, `cos`, `tan`, `cot`, `sec`, `cosec` |
| **Hyperbolic & Reciprocal** | `sinh`, `cosh`, `tanh`, `coth`, `sech`, `cosech` |
| **Polynomials & Tensor Utilities** | `polyval`, `polyder`, `polyint`, `nonzero`, `index_put`, `repeat_interleave`, `broadcast_to` |
| **Classes** | `Complex`, `ComplexLinear` |



---

## Compressed `$vmem` Complex Arrays (add-only, 2026-11-20)

A `cmplx-T` array is stored as the `soa_split` container (`layout_kind` complex): `re` and `im` are independent frames, each selected by the base dtype row; a real-only signal makes `im` a `zero` frame, a sparse imaginary part a `sparse_bitmask`; conjugation is a sign flip applied at decode; component widths in parametric containers stay fixed ([`../platform/vvm/17-compression-codec-catalog-and-frame-formats.md`](../platform/vvm/17-compression-codec-catalog-and-frame-formats.md) Section 7.2, [`../platform/vvm/18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) Section 6).
