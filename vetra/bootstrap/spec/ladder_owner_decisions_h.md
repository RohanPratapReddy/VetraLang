# Language level 6: decisions for the owner

Same policy as `ladder_owner_decisions_g.md`: every row names a default that is already implemented; changing a default is a one-line edit in the named place.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| OH-01 | Which level number | 6, features `F6.01` .. `F6.03` (bits 44 to 46); the placeholder row "6 and above" of `language_ladder.md` becomes "7 and above" | none | `language_ladder.md` 2 |
| OH-02 | Where a float value lives | in `rax` as its bit pattern (float32 zero extended), the existing calling convention and memory forms carry it; SSE2 registers only inside one construct | System V `xmm` passing (needed when floats cross to foreign code; a back end register allocation change of the full compiler) | `level_six_floats.md` 1 `flt.value` |
| OH-03 | Type names | `float32` and `float64` only (the documents' spelling) | also `float` and `double` (the documents list them as aliases; they would be reserved words for every program of level 6) | `float_types` `fl_builtin` |
| OH-04 | Float literal range | a mantissa below 2^53 and a decimal exponent within -22 .. 22, so that one hardware multiplication or division gives the correctly rounded value; otherwise an error | arbitrary precision conversion in the compiler (the full compiler), which is not possible without a big integer library at this rung | `level_six_floats.md` 1 `flt.literal` |
| OH-05 | Literal without suffix | the flexible type `flit` that takes the type of the other operand or of the target, float64 by default | always float64 with an explicit `as float32` or suffix | `float_types` `fl_retag` |
| OH-06 | Integer and float operands | no implicit conversion (the documents say so for constants; `a / b` of integers giving a float is not built) | `int / int` giving float64 as `operations.md` proposes | `float_types` `fl_binary` |
| OH-07 | `//` and `%` over floats | rejected (`float.operator`): the floor needs `roundsd` (SSE4.1) or a software sequence | build a software floor | `float_types` |
| OH-08 | Float to integer cast | saturating, NaN to zero (the documents), implemented with a repair of `cvttsd2si` and `cmov` clamps | wrapping | `level_six_floats.md` 2 |
| OH-09 | Intrinsic names | `sqrt` and `fabs` (feature `F6.03`); `fma` not built: the baseline x86-64 has no fused multiply-add and the documents name it `mul_add` of `$std::math` | build `fma` behind a CPU feature test | `float_types` `fl_math_name` |
| OH-10 | NaN bit pattern | whatever the hardware produces (default NaN `0xFFF8000000000000`), no canonicalisation | canonical quiet NaN | `level_six_floats.md` 1 `flt.nan` |
