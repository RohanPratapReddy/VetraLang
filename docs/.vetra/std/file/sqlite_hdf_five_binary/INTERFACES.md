# sqlite_hdf_five_binary module: interfaces and conventions

Facade `../sqlite_hdf_five_binary.vtra`, parts `errors`, `core`, `models`, `hdf5`, `dumb_dbm`, `shelve`, `stubs` (stubs removed: the five entries it held are real now) in this folder. Import `$import: $sf::sqlite_hdf_five_binary;` (compile with `--root sf=<vetra>/std/file`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `bf_*`.

Functions (core): bf_starts bf_sqlite_header bf_sqlite_varint bf_npy_header bf_safetensors_header bf_tensor_overlap bf_tensor_bounds bf_dtype_size bf_tfrecord_frame 

Models (part `models`, `$lang: 9`; generics, closures, float64 and enums in use): sqlite open, record cursor, wal, hdf5 superblock, npy load and save, safetensors table, tfrecord, struct pack and unpack. Names of the document that took real signatures are no longer stubs.

Stubs (answer the not-implemented code, need OS, network, hardware or an engine): bf_sqlite_execute bf_sqlite_backup bf_sqlite_create_function bf_dbm_open bf_safetensors_save bf_npz_load bf_pickle_loads_safe 

Value container (part `sqlite_hdf_five_binary_container`): bf_image_to_container bf_image_from_container
