# advanced_math module: interfaces and conventions

Facade `../advanced_math.vtra`, parts `members`, `surface` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`adv_surface_name(i)`, `adv_surface_kind(i)`) | the real types |

Built: the member table of the umbrella package. Prefix of the functions: `adv_`. Gated entries answer `ADV_E_GATE`.

## calculus_limits (parts `calculus_limits_*`)

Facade `../advmath_calculus_limits.vtra`, parts `dual`, `surface` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`calc_surface_name(i)`, `calc_surface_kind(i)`) | the real types |

Built: dual number differentiation, finite differences, trapezoid and Simpson on samples, polynomial limits. Prefix of the functions: `calc_`. Gated entries answer `ADV_E_GATE`.

## catalog (parts `catalog_*`)

Facade `vpi.vtra` (directory package), parts `rows` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`acat_surface_name(i)`, `acat_surface_kind(i)`) | the real types |

Built: rows, topics, hosts, status and method names of the coverage index. Prefix of the functions: `acat_`. Gated entries answer `ADV_E_GATE`.

## combinatorics_prob (parts `combinatorics_prob_*`)

Facade `../advmath_combinatorics_prob.vtra`, parts `counting`, `surface` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`comb_surface_name(i)`, `comb_surface_kind(i)`) | the real types |

Built: Stirling, Bell, Catalan, derangements, partitions, multinomial, ranking and unranking, rational binomial and hypergeometric probabilities. Prefix of the functions: `comb_`. Gated entries answer `ADV_E_GATE_COMBINATORICS`.

## diffeq (parts `diffeq_*`)

Facade `../advmath_diffeq.vtra`, parts `rk`, `surface` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`deq_surface_name(i)`, `deq_surface_kind(i)`) | the real types |

Built: rational Butcher tableaus (five methods), explicit RK on linear systems, exact linear recurrences. Prefix of the functions: `deq_`. Gated entries answer `ADV_E_GATE_DIFFEQ`.

## discrete_calculus (parts `discrete_calculus_*`)

Facade `../advmath_discrete_calculus.vtra`, parts `exact`, `methods` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`dcalc_surface_name(i)`, `dcalc_surface_kind(i)`) | the real types |

Built: differences, sums from differences, exact finite difference weights, q-calculus, lattice heat step, Jury alias. Prefix of the functions: `dcalc_`. Gated entries answer `ADV_E_GATE`.

## discrete_math (parts `discrete_math_*`)

Facade `../advmath_discrete_math.vtra`, parts `theory`, `methods` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`dmath_surface_name(i)`, `dmath_surface_kind(i)`) | the real types |

Built: CRT, phi, Moebius, Jacobi, factorisation, Walsh and ANF, closure, DFA, master theorem, GF(256), Reed-Solomon parity, Hamming. Prefix of the functions: `dmath_`. Gated entries answer `ADV_E_GATE`.

## discrete_transforms (parts `discrete_transforms_*`)

Facade `../advmath_discrete_transforms.vtra`, parts `integer`, `methods` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`dtr_surface_name(i)`, `dtr_surface_kind(i)`) | the real types |

Built: NTT and convolution, Walsh-Hadamard, integer Haar, linear and cyclic convolution, Karatsuba. Prefix of the functions: `dtr_`. Gated entries answer `ADV_E_GATE`.

## geometry_fields (parts `geometry_fields_*`)

Facade `../advmath_geometry_fields.vtra`, parts `integer`, `surface` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`geo_surface_name(i)`, `geo_surface_kind(i)`) | the real types |

Built: exact planar predicates, polygon area, point in polygon, hull, segments, Pick, Q32.32 quaternions. Prefix of the functions: `geo_`. Gated entries answer `ADV_E_GATE`.

## roots_optimize (parts `roots_optimize_*`)

Facade `../advmath_roots_optimize.vtra`, parts `solve`, `surface` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`root_surface_name(i)`, `root_surface_kind(i)`) | the real types |

Built: bisection, Newton, secant, rational roots, golden section, integer ternary search. Prefix of the functions: `root_`. Gated entries answer `ADV_E_GATE_ROOTS`.

## series_approx (parts `series_approx_*`)

Facade `../advmath_series_approx.vtra`, parts `exact`, `surface` in this folder. Import `$import: $sm::advanced_math::base;` (compile with `--root sm=<vetra>/std/math`; the common slot parts `../advmath_common` are imported by relative path). Document: `docs/std/math/std-advanced-math-library.md`. Language level 1c; no floating point.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]` | status `int64` (0 or a registered code of `advanced_math_common/gate`), value in an out parameter | `Result` |
| scalar `float64` / `T` generic slot | Q32.32 fixed point in an `int64` (`advanced_math_common/fixed`) or an exact rational `Rat` (`advanced_math_common/rational`) or plain `int64` | floats (G2f), generics |
| `Vec[T]`, `Mat[T]`, `Poly[T]` | caller owned `&[int64]` slices, row major, explicit dimensions | generics, allocation |
| exported types and classes | names kept as data in `surface` (`ser_surface_name(i)`, `ser_surface_kind(i)`) | the real types |

Built: Bernoulli, Taylor tables, power sums, Lagrange and Newton interpolation, continued fractions, Chebyshev nodes, Aitken. Prefix of the functions: `ser_`. Gated entries answer `ADV_E_GATE`.
