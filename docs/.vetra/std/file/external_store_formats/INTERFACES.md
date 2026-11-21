# external_store_formats module: interfaces and conventions

Facade `../external_store_formats.vtra`, parts `errors`, `core`, `models`, `stubs` in this folder. Import `$import: $sf::external_store_formats;` (compile with `--root sf=<vetra>/std/file`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `es_*`.

Functions (core): es_starts es_detect es_detect_check es_limit_check es_pickle_opcode_unsafe es_pickle_check es_gguf_aligned 

Models (part `models`, `$lang: 9`; generics, closures, float64 and enums in use): open, inspect, gguf, netcdf, safetensors, pickle screen with allowlist closure, protobuf walk, avro, msgpack, cbor, bson, flatbuffers, fits. Names of the document that took real signatures are no longer stubs.

Stubs (answer the not-implemented code, need OS, network, hardware or an engine): es_pytorch_load es_joblib_load es_onnx_read es_tflite_read es_keras_read es_pmml_read es_coreml_read es_capnp_verify es_thrift_read es_ion_read es_mat_read es_rdata_read es_rocksdb_sst_read es_lmdb_read es_convert_to_safetensors es_audit_model_drop 

Part `external_store_formats_container` (`$lang: 1`): `es_to_container`, `es_from_container`. Signatures are in the header of the part file.
