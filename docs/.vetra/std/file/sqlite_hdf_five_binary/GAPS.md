# sqlite_hdf_five_binary: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 safetensors, npy, npz | subset | header guards, overlap and bounds checks, npy data offset; dtype table partial, mmap and npz blocked |
| 3 sqlite3, dbm, h5py, struct, pickle | subset | SQLite header and varint, struct dtype sizes; dbm.dumb store and shelf (`dumb_dbm`, `shelve`); HDF5 object model (`hdf5/`); SQL engine and cursors, pickle of the shelve values blocked |
| 4 safetensors VRAM machine | blocked | needs GPU tiers |
| 5 SQLite pragmas, WAL | blocked | stubs |
| 6 HDF5 file format | subset | read and write, see the HDF5 section below |
| 7.5 variable-length integers | done | LEB128 with canonical rule, SQLite varint |
| 8 GPUDirect | subset | `bf_gds_load`: Required answers ERR_BIN_GDS_UNAVAILABLE (no cuFile on this runtime); Auto and Disabled read the range with ordinary reads into host memory. No device memory, no DMA |
| 9 errors | done | band E8720..E8739 constants |
| models (added) | subset | sqlite open, record cursor, wal, hdf5 superblock, npy load and save, safetensors table, tfrecord, struct pack and unpack; fixed capacity tables, status codes; rigorous corpora still to write |

| constant tables (sqlite_result_codes:sqlite3) | vars | built | data tables added by the constants pass |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `sqlite_hdf_five_binary_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Sqlite, hdf5, npy, safetensors, tfrecord image | byte run plus content hash address | Tier one, `bf_image_*` |
| Rows and datasets | struct and tensor | Remaining: the module has no row or dataset value type to map yet |

## HDF5 (`hdf5/`), `dumb_dbm`, `shelve`

Built and tested (`tests/vdk/vlib_run/hdf5_test.vtra`, `hdf5_old_test.vtra`, `dumb_dbm_test.vtra`):

- Jenkins lookup3 (`h5_lookup3`) with the published vectors; superblock 2 and object header 2 checksums are written and verified.
- Writer `bf_hdf5_encode`: superblock 2, object headers 2, groups as link messages, contiguous datasets of integer (1, 2, 4, 8 bytes, either byte order), float (2, 4, 8 bytes), fixed strings and opaque elements, scalar and N-d dataspaces.
- Reader `bf_hdf5_parse`: superblock 0 to 3, object headers 1 and 2 with continuation blocks, old style groups (symbol table, local heap, version 1 B-tree), new style groups with compact links, layouts 3 and 4 (compact, contiguous, chunked through the version 1 B-tree, single chunk, implicit index), filters deflate, shuffle and fletcher32 (the checksum is skipped, not verified), unwritten storage reads as zero.
- Model: `bf_hdf5_group_create` (mkdir -p), `bf_hdf5_dataset_write/read`, `bf_hdf5_kind`, `bf_hdf5_list`, `bf_hdf5_values_f64`, `bf_hdf5_pack_f64`. Paths are `/` separated; `..` is refused.
- `dumb_dbm` and `shelve`: Python `dbm.dumb` file layout (`.dir` index text, `.dat` with 512 byte aligned values, `.bak`), in place overwrite rule, `bf_shelve_open`, `shelf_put/get/has/delete/keys/sync`.

Not built:

- The files were never compared with libhdf5 or h5py (neither is on the build machine). `hdf5_old_test` reads a file made by a script written from the format document, so it checks the reader against that reading of the document; writer output was only read back by this reader. Treat interoperability as unverified.
- Reading: groups in dense storage (fractal heap and B-tree v2), chunk indexes fixed array, extensible array and B-tree v2 (layout version 4), data layout versions 1 and 2, virtual layout, szip, nbit, scale offset and third party filters, shared messages: answered with ERR_BIN_HDF5_FEATURE_UNSUPPORTED or ERR_BIN_HDF5_CORRUPT. Soft links, external links, attributes, fill values, committed datatypes, references, variable length data, compound, enum and array datatypes are not interpreted (compound, enum, array and other classes come back as opaque element bytes only when the layout is readable).
- Writing: no chunking or filters, no attributes, no maximum dimensions, no soft or external links, no compound, enum or variable length types; the whole file is built in memory (datasets up to 4 GiB).
- The files are whole images in memory; there is no partial read or in place update of an existing file.
- `shelve`: values are bytes. Python's shelve stores pickles; reading a foreign pickle goes through the restricted loader of the cache module and no pickle writer for arbitrary objects exists here. dbm formats other than dbm.dumb (gdbm, ndbm, Berkeley DB) are not read. Index lookup is linear.
- `bf_gds_load`: no GPUDirect, no device memory; the file is read whole and the range copied.
- The facade `sqlite_hdf_five_binary.vtra` cannot be built by the stage 2 compiler used for these tests (`key_value_file` pulls in the file system layer with host calls it does not know); the new parts were built and tested one by one.
