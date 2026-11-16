# advmath common: interfaces

Import `$import: $am::common::src::common;` (roots `am`, `sm`). Functions return an int64 status (0 or a registered code); values go through out slices.

| Name | Meaning |
| :--- | :--- |
| `ae_code(base, kind)` | engine error id = block base + kind (0 no result, 1 domain or divergent, 2 stamp, 3 budget, 4 argument, 5 text cap, 6 region cap, 7 deadline) |
| `ae_variant_status(variant, band)` | 0, or the gate status for a float variant or a gated band, or the argument status; variants 0 auto, 1 exact, 2 fixed Q32.32, 3 float; bands 0 exact, 1 fixed, 2 gated |
| `ae_need(have, want_in, out_len, want_out)` | length validation |
| `ae_poly_eval(c, off, n, x, &out)` | checked Horner evaluation |

Engine dispatch shape (every engine): `<p>_method_count()`, `<p>_method_name(m)`, `<p>_method_band(m)`, `<p>_method_find(name)`, `<p>_dispatch(method, variant, args, na, out, &nout)`; prefixes `cal`, `sal`, `trn`, `dis`.
