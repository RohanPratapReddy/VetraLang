# model_format module: interfaces and conventions

Facade `../model_format.vtra`, parts `core` and `tensor`. Import `$import: $sm::model_format;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 8870..8889). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

mdl_crc32c, mdl_magic_id, mdl_header_write, mdl_header_read, mdl_compress_of, mdl_aead_of, mdl_ecc_of, mdl_sharded_of, mdl_save replaced by real functions (level six, float64).

Float part `tensor` (language level 6): float tensor payloads (f32 f16 bf16 f64 fp8), mdl_save and mdl_load with payload crc (imports dl_core).
