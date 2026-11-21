# archive_bundle: status of the document sections

Rigorous tests still to write: tar corpus from GNU tar and bsdtar (ustar, prefix names, pax, GNU long names, sparse, hard and symbolic links), zip corpus from Info-ZIP and Python (data descriptors, zip64, extra fields, encrypted, other methods), checksum and header corruption table, zip slip and path table (absolute, drive, `..`, backslash, NUL), bomb cases (ratio, total, entry count), overlap and quine bombs, writer round trips against `tar`, `unzip`, `tarfile`, `zipfile` on generated trees.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.2 format auto-detection | done | `arc_detect` over nine magic forms (`detect`) |
| 5.1 zip structures | subset | end record, central directory, local headers; stored and deflate; CRC-32 and size checks; no zip64, no data descriptor reading beyond the central directory sizes, no extra fields interpreted |
| 5.3 encryption | subset | encrypted entries are rejected (8747); no decryption |
| 5.4 overlap and quine bombs | subset | `arc_overlap_check` over entry ranges (8750); size, ratio and count limits |
| 6.1 tar | subset | ustar with prefix, files and directories; reading checks the checksum; pax, GNU long names, sparse, links on write blocked; links on read are rejected |
| 6.2 cpio, ar, 7z, 6.3 other formats | blocked | not built |
| gzip, zstd, xz wrappers, chunking (FastCDC), bundles | blocked | codecs exist in `compress`, composition not built |
| name rules | subset | `arc_path_check`: absolute, drive letter, `..`, control bytes, length; Windows reserved names, trailing dot or space, streams (8756) in `arc_name_check_windows` |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `arc_to_container` / `arc_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "archive_bundle_image", version one, kind "archive_file_image" | text, uint |
| Tar entry list (name, kind, size, mode, mtime, data) | struct record; text, uint scalars, byte run, content hash address (arc_entries_to_container) |

Remaining: zip entry list, entry extraction streams, links and uid or gid; zip images use tier one.
