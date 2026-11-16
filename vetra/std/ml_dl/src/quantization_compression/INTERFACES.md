# quantization_compression module: interfaces and conventions

Facade `../quantization_compression.vtra`, parts `core` and `floats`. Import `$import: $sm::quantization_compression;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 9640..9659). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

qnt_abs, qnt_max_abs, qnt_scale_q16, qnt_quantize, qnt_dequantize, qnt_quantize_row, qnt_pack_int4, qnt_unpack_int4, qnt_nf4_quantize replaced by real functions (level six, float64).

Float part `floats` (language level 6): asymmetric and per channel affine codes, observers, fp8 fp4 nf4 code books (imports dl_core).
