# Language level 13: the std profile for floats (features `F13.01` stdprofile, `F13.02` floatconst)

Source: `docs/std/language-feature-requests.md` (step 2, floats at all levels), `docs/conventions/datatypes,buffers,registers-and-containers.md` (floating point), `level_six_floats.md` (the implementation this level reuses). This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and features: `--lang 13` or `$lang: 13;`; `--feat F13.01,F13.02` (names `stdprofile floatconst`, bits 60 and 61). The option `--profile std` adds `stdprofile` to whatever feature set is selected. `stdprofile` is the only feature that is not on by default: `--lang N` and a bare pragma select every feature except it.

## 1. F13.01 stdprofile: floats at every level (gating, not a second implementation)

Floats exist once, at level 6 (`level_six_floats.md`: `F6.01` floats, `F6.02` floatconv, `F6.03` floatmath). The std library is written at the lowest levels, so level 13 does not re-implement anything: it lowers the floor of the guards.

| Rule | Statement |
| :--- | :--- |
| `prof.floor` | The guard of every hook of level 6 is `lv_on_six(id)`: level at least 6 and feature `id` on. With `stdprofile` on, the level floor of that guard is 1 instead of 6: the same lexer, parser, type and code paths run, so the semantics are those of `level_six_floats.md` rule by rule (`flt.type`, `flt.value`, `flt.literal`, `flt.operators`, `flt.nan`, `flt.store`, `flt.fold`, casts, `sqrt` and `fabs`): IEEE 754 binary32 and binary64, round to nearest even, no traps, saturating float to integer casts with NaN to zero. The guard `lv_on_seven(id)` (generics, level 15) is lowered the same way. |
| `prof.select` | `--profile std` (the only value; any other or a missing value is a usage error, exit 2), or the feature `F13.01` in a `--feat` list. The level is still selected by `--lang` or the pragma; with level 0 (no pragma, no `--lang`) nothing changes, because level 0 is the primitive language and never changes. |
| `prof.default` | Without the profile a program of levels 1 to 5 sees `float32` and `float64` as unsupported types and `1.5` as an error exactly as before; levels 6 and above need no profile. `stdprofile` is not part of the default feature mask, which keeps every earlier level byte for byte as it was. |
| `prof.features` | The profile removes only the level floor. The other features that a float program uses (`casts` for `as`, `aggregates` for float fields, `slices`, `buffers`) are still the features of their own level and stay on or off by the usual `--lang` and `--feat` rules. `floatconv` and `floatmath` act only together with `floats`, as before. |
| `prof.noop` | A program that does not use a construct the profile opens compiles to the same bytes with and without `--profile std` (the layer proves it over the corpus of levels 1 to 12: `unchanged_profile.sh`). |

The same switch is what levels 14 and 15 use (`level_fourteen_string_values.md`, `level_fifteen_low_generics.md`): one profile, three features.

## 2. F13.02 floatconst: hexadecimal literals, `$inf` and `$nan`

Available at level 13 and above, and at every level with `stdprofile`; needs `floats` on.

| Rule | Statement |
| :--- | :--- |
| `fconst.hex` | `0x` hexadecimal digits, an optional `.` followed by at least one hexadecimal digit, `p` or `P`, an optional sign and decimal digits (the binary exponent, required), then an optional `f32` or `f64` suffix: `0x1.8p1` is 3.0, `0x10p-4` is 1.0, `0x1p-2f32`. The value is the mantissa times two to the exponent, computed exactly. No digit separators; the prefix is the lower case `0x`. `0x1.8` without the exponent keeps the meaning of the level below (the integer `0x1` and a field access). |
| `fconst.precision` | The significant bits must fit 53: hexadecimal digits beyond them are accepted when they are zero (`0x1.0000000000000000p0`) and are `float.literal.range` when they are not. The value must be a normal float64 (binary exponent from -1022 to 1023 after normalization): outside it, `float.literal.range`. With the suffix `f32` the exponent must lie in -126 .. 127, else `float.literal.range`. Subnormal literals are written by context (below). |
| `fconst.type` | The literal is a flexible literal like the decimal one (`flt.literal`): without a suffix it takes the float kind of the other operand or of the store target; `$var: x <- 0x1p0;` is float64. When a flexible literal becomes float32 its exact float64 value is rounded to float32 at compile time to nearest even (overflow gives infinity, below the smallest normal float32 it is subnormal or zero): `0x1.000001p0` as float32 is 1.0 (a tie), `0x1p-149` the smallest subnormal. |
| `fconst.inf` | `$inf` is positive infinity, a flexible literal (`-$inf` is negative infinity through the unary minus). |
| `fconst.nan` | `$nan` is the quiet NaN with a clear sign (float64 bit pattern `0x7FF8000000000000`, float32 `0x7FC00000`), a flexible literal. NaN produced by an operation (`$inf - $inf`, `0.0 / 0.0`) is the hardware default NaN with the sign set (`flt.nan`); every comparison with a NaN is false except `!=`. Tests that distinguish a NaN use `x != x`. |
| `fconst.suffix` | `$inf` and `$nan` take no suffix (`$inf32` is the unknown keyword); `$inf as float32` converts as every flexible literal does. |
| `fconst.fold` | No folding (`flt.fold`): `$inf - $inf` is computed at run time. |

Implementation: token `TK_FLOATBITS` (189) whose value is the exact float64 bit pattern (sign clear, 63 bits); the node `ND_FLOAT` with the exponent word `FL_RAW` (100) and the bit pattern as mantissa word; the code generator loads the pattern as a 64 bit immediate, or its float32 narrowing (`fw_narrow_bits`, integer arithmetic) for a float32 node. The lexer hooks are `xl_hexfloat` (called first by `lx_number`) and `xk_fconst` (called by `lx_dollar` after the other $-words).

## 3. Diagnostics

Tag `ERR_BOOT_001`; no new rows: `float.literal.range` and `float.literal.malformed` (rows of `ladder_messages_h.table`) cover the hexadecimal forms; an `$inf` or `$nan` outside a float context is the type mismatch; a feature that is off gives the diagnostic of the level below (`malformed integer literal`, `unknown $-keyword`).

## 4. Code

One new literal sequence (`mov rax, imm64`, the same instruction as an integer constant); everything else is the code of level 6. Byte identity of the earlier levels: a program that uses no construct of this level is compiled to the same bytes at `--lang 13` as at its own level and with and without `--profile std` (`unchanged_thirteen.sh`, `unchanged_profile.sh` and the fixed point of `build_chain.sh`).

## 5. Not built (follow-up)

Subnormal and unnormalized hexadecimal literals written directly (`0x1p-1074` is rejected; use `0x1p-1022` and a multiplication, or a float32 context for single subnormals); `float` and `double` aliases; `inf` and `nan` as plain names (they are `$inf` and `$nan` so that no identifier is taken); a negative-sign `$nan` and payload NaNs (`$nan` carries no payload; bit-level construction is the library's `from_bits`); constant folding; `fma`, `floor`, `ceil`, `round`, `trunc`, `copysign`, `isnan`, `isinf` as intrinsics (library code over `x != x` and comparisons with `$inf`); `/=`; `float16`; x87 `float80`; XMM calling convention for foreign code. `float64` arguments and results still travel in general registers (`flt.value`).
