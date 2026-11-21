# Language level 13: decisions for the owner

Same policy as `ladder_owner_decisions_n.md`.

| Id | Question | Default taken | Alternative / conflict | Where |
| :--- | :--- | :--- | :--- | :--- |
| `OO-01` | How floats reach the lower levels | one switch, the feature `stdprofile` (option `--profile std`), lowers the level floor of the level 6 guards; no second implementation | a separate lower level with copies of the float parts; floats on at every level by default | `levels` `lv_prof` |
| `OO-02` | Is the profile on by default at `--lang N` | no: it is opt-in, so levels 1 to 5 stay byte for byte as they were and still reject floats without it | on by default at every level | `levels` `LV_ALL_FEATURES` |
| `OO-03` | Spelling of the constants | `$inf` and `$nan`, lexer words like `$idx`, so no identifier is taken | plain names `inf` and `nan`; library constants only | `token_extensions` `xk_fconst` |
| `OO-04` | `$nan` bit pattern | quiet NaN, sign clear (`0x7FF8000000000000`); operations give the hardware default NaN with the sign set | the default NaN pattern for the constant too | `levels` constants `FL_BITS_NAN` |
| `OO-05` | Hexadecimal float form | C99 form with a required `p` exponent and the suffixes `f32` and `f64` after the exponent; lower case `0x` | optional exponent; upper case `0X` | `lexer_extensions` `xl_hex_shape` |
| `OO-06` | Subnormal hexadecimal literals | refused (`float.literal.range`) when written for float64 or with the `f32` suffix; a float32 context narrows an exact float64 value, subnormal results included | accept them | `lexer_extensions` `xl_hexfloat` |
| `OO-07` | Number of levels in this change set | one level per feature (13, 14, 15) with one shared opt-in profile | one level for all three | `language_ladder.md` 2 |
