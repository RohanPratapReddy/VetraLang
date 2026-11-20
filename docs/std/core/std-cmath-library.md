# COMPLEX MATH FUNCTIONS LIBRARY ($std::cmath over $std::complex)

- **NOTE**: Covers Python `cmath` (public constants, functions only). The code already exists as the `complex` module (`vetra/std/core/scalar_dtypes`, `docs/conventions/complex-dtype-and-operations.md`); this document is the name map and the list of what is missing. No new module is created (a duplicate would violate the no-duplication rule).
- **NOTE**: Reference: CPython `Modules/cmathmodule.c` (C99 Annex G special-value tables, `c_sqrt`, `c_log`, `c_asinh` with the Hull et al. algorithms, `special_type` classification).

## 1. Purpose and internals
Elementary functions of one complex argument with branch cuts and signed zeros as in C99 Annex G. Each function has a table of special values (infinities, NaNs, signed zeros) applied before the general formula; errors: `ValueError` for domain (for example `log(0)`), `OverflowError` for range.

## 2. Python-to-Vetra mapping
| Python | Vetra (module `complex`) | Status |
| :--- | :--- | :--- |
| `pi`, `e`, `tau`, `inf`, `nan`, `infj`, `nanj` | float constants of the math module; `infj` and `nanj` are `cx_make(0, inf)`, `cx_make(0, nan)` | built via `cx_make` |
| `phase(z)` | `cx_to_polar` (second result) | built |
| `polar(z)` | `cx_to_polar` | built |
| `rect(r, phi)` | `cx_from_polar` | built |
| `exp log log10 sqrt` | `cx_exp cx_log cx_log10 cx_sqrt` | built; `log(z, base)` two-argument form is `cx_log(z) / cx_log(base)` |
| `sin cos tan asin acos atan` | `cx_sin cx_cos cx_tan cx_asin cx_acos cx_atan` | built |
| `sinh cosh tanh asinh acosh atanh` | `cx_sinh cx_cosh cx_tanh cx_asinh cx_acosh cx_atanh` | built |
| `isfinite isinf isnan` | `cx_isfinite cx_isinf cx_isnan` | built |
| `isclose(a, b, rel_tol, abs_tol)` | `cx_isclose` | built |
## 3. Errors
`ERR_CMPLX_DOMAIN` (ValueError), `ERR_CMPLX_OVERFLOW` (OverflowError) in the existing band. Accuracy about 1e-12 (series kernel) per the module GAPS; the C99 Annex G special-value tables are a listed accuracy gap.
## 4. Design in Vetra code format
```vetra
$import: $sc::complex;
$var: Cmplx z <- cx_make(1.0, 2.0);
$var: Cmplx r <- cx_sqrt(z);          # cmath.sqrt(1+2j)
```
## 5. Edge cases
Signed zero branch cuts, `sqrt(-0.0-0j)`, `log(0)` domain error, `atanh(1)` domain error, infinities per Annex G. Platform: pure float64 arithmetic, no libm dependence beyond the kernel.
## 6. Test plan
Reuse the complex module tests; later add the Annex G special-value grid against CPython.
