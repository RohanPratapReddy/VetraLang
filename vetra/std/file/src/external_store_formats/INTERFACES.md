# external_store_formats module: interfaces and conventions

Facade `../external_store_formats.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sf::external_store_formats;` (compile with `--root sf=<vetra>/std/file/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `es_*`.

Functions (core): es_starts es_detect es_detect_check es_limit_check es_pickle_opcode_unsafe es_pickle_check es_gguf_aligned 

Stubs (answer `ERR_ES_NOT_IMPLEMENTED`): es_open inspect pytorch_load safetensors_load joblib_load pickle_load_safe gguf_read onnx_read tflite_read keras_read pmml_read coreml_read protobuf_decode flatbuffers_verify capnp_verify avro_read avro_write thrift_read ion_read bson_read cbor_read msgpack_read mat_read rdata_read netcdf_read fits_read rocksdb_sst_read lmdb_read convert_to_safetensors audit_model_drop 
