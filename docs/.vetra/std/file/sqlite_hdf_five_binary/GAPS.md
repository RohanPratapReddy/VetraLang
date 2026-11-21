# sqlite_hdf_five_binary: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 safetensors, npy, npz | subset | header guards, overlap and bounds checks, npy data offset; dtype table partial, mmap and npz blocked |
| 3 sqlite3, dbm, h5py, struct, pickle | subset | SQLite header and varint, struct dtype sizes; engine, cursors, HDF5 object model, pickle blocked |
| 4 safetensors VRAM machine | blocked | needs GPU tiers |
| 5 SQLite pragmas, WAL | blocked | stubs |
| 6 HDF5 file format | subset | signature only |
| 7.5 variable-length integers | done | LEB128 with canonical rule, SQLite varint |
| 8 GPUDirect | blocked | stub |
| 9 errors | done | band E8720..E8739 constants |
| models (added) | subset | sqlite open, record cursor, wal, hdf5 superblock, npy load and save, safetensors table, tfrecord, struct pack and unpack; fixed capacity tables, status codes; rigorous corpora still to write |

| constant tables (sqlite_result_codes:sqlite3) | vars | built | data tables added by the constants pass |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `sqlite_hdf_five_binary_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Sqlite, hdf5, npy, safetensors, tfrecord image | byte run plus content hash address | Tier one, `bf_image_*` |
| Rows and datasets | struct and tensor | Remaining: the module has no row or dataset value type to map yet |
