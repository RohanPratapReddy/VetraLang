# sqlite_hdf_five_binary module: interfaces and conventions

Facade `../sqlite_hdf_five_binary.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sf::sqlite_hdf_five_binary;` (compile with `--root sf=<vetra>/std/file/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `bf_*`.

Functions (core): bf_starts bf_sqlite_header bf_sqlite_varint bf_npy_header bf_safetensors_header bf_tensor_overlap bf_tensor_bounds bf_dtype_size bf_tfrecord_frame 

Stubs (answer `ERR_BF_NOT_IMPLEMENTED`): bf_sqlite_connect sqlite_execute sqlite_cursor_fetch sqlite_backup sqlite_wal_checkpoint sqlite_create_function dbm_open shelve_open hdf5_open hdf5_dataset_read hdf5_dataset_write hdf5_group_create safetensors_open safetensors_save npy_load npy_save npz_load tfrecord_read tfrecord_write struct_pack struct_unpack pickle_loads_safe gds_load 
