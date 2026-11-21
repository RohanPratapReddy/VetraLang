# 42. Compression: the solid multi-stream archive

Status: built (add-only; documents 16 to 41 stay as they are). Source rows: `docs/engines/ledger/compress_sources.tsv`, package ARCHIVE (18 rows); plan `docs/engines/compress-sources-build-plan.md` (wave three). Code: `vetra/platform/vvm/compression/solid_archive` (sub-modules `header`, `tree`, `locality`, `streams`, `lifecycle`); interfaces and gaps under `docs/.vetra/platform/vvm/compression/solid_archive/`. A pure library over caller buffers (no file, network, thread or device call). It adds no error value: the band E8380..E8399 is used as is.

## 1. Goal and method

A toolchain or any file tree becomes one archive in which (a) the directory tree and the file table are stored apart from the bytes and are small, (b) files of one kind sit next to each other so that a predictor (neural or stock) sees related bytes in one run, (c) any single file is read by its leaf id by decoding only the blocks that cover it, (d) the archive can grow, shrink and be checked in place of being rebuilt from a directory walk. Method: the tree is a compact table; the files are cut into at most 16 macro streams; every stream is one byte string (boundary token, data, boundary token, data, ...) coded by `block_router` as one block set, so a block carries bytes of neighbouring files and a block that does not compress is stored raw by the router (no expansion).

Stage map of the pipeline of the source text (the Mermaid chart, rows cs:237 and cs:243), by what exists:

| Stage of the chart | In Vetra |
| :-- | :-- |
| OS bridge (directory walk, file open) | not built: callers pass buffers (manifest, paths, data); the host side is a `vdk` and driver matter |
| Classifier | built: `content_classify` through the router; the file modality (class 0..8) is kept in the file record and is the first sort key |
| Container unpack | built as a separate package (`container_unpack`), not wired into the archive (see GAPS) |
| Tokenizer | bytes only (the neural tokenizer is bytes; BPE mode is refused by the router) |
| Backbone, head, arithmetic coder | the existing predictor and token coder, reached through `neural_blocks` blocks of the router; the model class of the chart (KDA, MoE, Viterbi vocabulary, TTT) is the `neural_model_class` design (document 40), not this package |
| Archive (tree, streams, header) | this package |

## 2. Master header (96 bytes, little endian)

magic u32 `0x5A415356` @0, version u8 = 1 @4, flags u8 @5 (bit 0 = a neural model is declared, every other bit zero), tree_codec u8 @6 (0 stored, 1 routed block set), stream_count u8 @7 (1..16), num_dirs u32 @8 (1..4096, directory 0 is the root), num_files u32 @12 (0..4096, live and deleted records), tree_comp_len u32 @16, tree_orig_len u32 @20, stream_desc_off u32 @24, stream_data_off u32 @28, tree_crc u32 @32 (crc32c of the uncompressed tree), stream_data_len u32 @36, model_id[32] @40 (the predictor digest, zero without flag bit 0), total_orig u64 @72 (sum of all file sizes), generation u64 @80 (every change adds one), live_files u32 @88, header_crc u32 @92 (crc32c of bytes 0..92). The source header has 64 bytes and a 32 byte model hash; the sum of its fields does not fit 64 bytes with both checksums, so the header here has 96 bytes (documented difference, row cs:251). Layout of the file: header, tree (stored or routed set), descriptor table, stream sets back to back; the length of the file is exactly `stream_data_off + stream_data_len`.

Descriptor table (after the tree): per stream 32 bytes (offset u64 from the data start, stored_len u64, orig_len u64, crc32c u32 of the stream bytes, files u32) and a crc32c over the table. Offsets are contiguous from zero, lengths above zero, the sum of the stored lengths equals the data length.

## 3. Tree

Dir records of 16 bytes (parent, name_off, name_len, mode), file records of 40 bytes (file_id, parent_dir, stream_id, modality, filter, flags, mode, name_len, orig_size, stream_byte_off, crc32c, name_off), then the UTF-8 name pool (no separators). The layout is canonical: names follow in record order, directories first, no unused pool byte, parents before children, file id equals the record index. File flags: bits 0..1 kind (0 file, 1 symbolic link whose content is the target), bit 2 deleted. The `filter` byte is reserved zero: the router chooses a filter per block. Rules checked by the opener (`tree/check`): root record, parent order, names (strict UTF-8, 1..255 bytes, no slash, backslash, control byte, `.` or `..`), modes at most 4095, modality 0..8, sizes at most 2^30, stream below the stream count, no two live nodes with the same parent and name (a file and a directory included), live count and total size equal to the header. Limits: 4096 directories, 4096 files, 262144 name bytes (a bomb that claims more is rejected by header arithmetic before any allocation).

The tree is stored raw or as a `block_router` set (blocks of 1024 to 65000 bytes, neural or stock coder per block), whichever is smaller; the tree crc and the header crc cover it either way. Uncompressed tree first, compressed second (rows cs:249): the tree is small and its entropy is high in the names; payload streams are not forced raw (the source stores payload raw only because its payload coder is a separate model run; here the router decides per block and raw wins every tie).

## 4. Locality and streams

Key of a file: (modality, extension hash, directory depth, similarity hash, file id), compared in that order. Extension hash: FNV-1a over the lower cased text after the last dot. Similarity hash: 32 bit SimHash of the first 4096 bytes (every 4 byte shingle votes with its crc32c on each bit). The sort is a heap sort over the keys; the id makes the order total, so the result does not depend on the algorithm.

Assignment (greedy least loaded): the sorted list is cut into runs of equal (modality, extension hash); a run longer than `ceil(total / M)` bytes (M = streams offered, 1..16, default 4; a file takes 8 bytes of boundary token plus its size) is cut into pieces of at most that size, a single file is never cut; each piece goes to the stream with the smallest load so far, ties to the lowest index. Consequences (tested): the streams in use are a prefix 0..used; imbalance (max load minus min load among the used streams) is at most the largest piece; the same input gives the same bytes. Source rule cs:223 (size classes 1 to 16 streams, 16 equal chunks, 16 contiguous macro streams of 64 MB and more): the piece rule gives the first two behaviours for lists of files; the 64 MB macro stream (cutting one huge file into contiguous pieces) is not built because the file limit here is 2^30 bytes and a file is one piece.

Boundary token: 8 bytes, u32 `0x544E4246` and the u32 file id, in front of the data of each file. Extraction checks that the token at `stream_byte_off - 8` names the id; a record that points at another file is therefore refused even when the tree is resealed (tested with swapped positions). The predictor is not reset at a token; it resets at a block boundary because the blocks of `neural_blocks` are independent by design (limit of cs:238 and cs:250: no model state crosses a block).

## 5. Lifecycle

* Create: manifest (40 byte records: path, data, mode, kind 0 file / 1 directory / 2 link), paths buffer and data buffer in; missing parent directories are created (mode 0755, replaced by a later explicit entry). Hostile input is rejected before anything is written: traversal (`..`, absolute, empty parts, `.`), backslash, NUL and control bytes, invalid UTF-8, names above 255 bytes, paths above 4095, duplicate live names, a file as a directory component, a link target that is absolute, empty, invalid or climbs above the archive root (depth aware), a path through a link, bad modes and kinds, ranges outside the buffers, entry counts above the limits.
* Extract: open validates everything without decoding payloads (header, model, descriptors, tree, stream directories, stream tallies); `extract(id)` decodes only the covering blocks, checks the boundary token and the file crc, and re-checks a link target. `find(path)` resolves live names.
* Append: the old streams are copied unchanged (descriptors included), new files form new streams; the tree is rewritten (old records keep their ids); the stream count may not pass 16 (`ERR_CMP_QUOTA_EXCEEDED`: compact first). A name live in the old archive is a duplicate.
* Delete: a flag in the record; the bytes stay in their stream until compaction. Update: delete plus append of the same path, kind and mode with new content (new id).
* Compact: export the live entries (directories, then files in id order, explicit modes) and create again; a clean archive compacts to itself byte for byte (tested), a damaged one fails.
* Verify: open plus every stream decoded block by block, every file record (live or deleted) checked (boundary, crc32c, link policy) and the stream crc of the descriptor; returns the counts of intact and damaged files.
* Repair: salvage export (files whose blocks decode and verify are kept; the stream crc of the descriptor is not required) and create again; reports the number lost. A damaged header, descriptor table or tree is not repairable.

The old archive buffer is never written; every change writes a complete new archive with generation + 1 (create 1).

## 6. Model identity

Flag bit 0 and `model_id` are set when the neural coder is enabled or inherited from the old archive. Open refuses a missing or different predictor (`ERR_CMP_MODEL_MISMATCH`) before any decode; a set without the flag may not contain a neural block; a stock-only archive opens with any predictor state.

## 7. Rows

cs:074, 075, 090, 106, 214, 223, 237, 238, 243, 249, 250, 251, 252, 253, 254, 255, 303, 305; statuses and limits are in the ledger and in GAPS.
