# bit_fields: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `btest ibset ibclr ibits mvbits ishft ishftc shifta shiftl shiftr dshiftl dshiftr merge_bits maskl maskr poppar popcnt leadz trailz iall iany iparity` (Fortran) | functions | built | `bf_` prefix |
| `bit_size`, `iand ior ieor not` (Fortran) | functions | built as parameter and operators | no wrapper |
| C++ `<bit>`, Rust, Java, Go, Python bit functions | functions | built elsewhere | `memory_ops_casting` and byte dtype, see doc 2.5 |
| Go `Add64 Sub64 Mul64 Div64 Mul32 Div32 Rem64` | functions | stub | wide integer rung; `hash_mul128` covers `Mul64` |
| Fortran `transfer`, `out_of_range`, `selected_int_kind` | functions | out-of-scope | type system features, see `memory_ops_casting` casts |
| generic `T` forms | functions | stub | generics rung |
