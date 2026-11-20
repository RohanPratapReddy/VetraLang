# archive_bundle module: interfaces and conventions

Facade `../archive_bundle.vtra`, parts `common`, `tar`, `zip`. Import `$import: $sf::archive_bundle;` (compile with `--root sf=<vetra>/std/file --root sc=<vetra>/std/core`). Archives are byte buffers: readers walk them in place and copy only the entry name into a caller buffer; entry data is located by `ArcEntry.data_off` and `csize`. Deflate and CRC-32 come from `$sc::compress` by import (the writer needs a `CompDeflate` workspace, 330 KiB, declare it `$static:`).

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, ArchiveError]` | status `int64` (0, 1 for the end of an iteration, else the band number 8740 .. 8759) | payload enums and generics |
| `ArchiveReader` iterator | `arc_tar_next`, `arc_zip_next` with an `ArcEntry` out record | iterators and classes |
| `ExtractPolicy` | arguments `max_entries`, `max_total`, `max_ratio`; paths are always checked by `arc_path_check`; links are rejected unless `TarReader.allow_links` | policy records |

Functions: `arc_path_check`, `arc_tar_open/next`, `arc_tar_writer/add/finish`, `arc_zip_open/next/extract`, `arc_zip_writer/add/finish`, `arc_le16/le32`, `arc_put_le16/le32`. Writers produce deterministic output (fixed zip time, caller given tar time). Nothing touches the file system: extraction to disk is the caller's job after `arc_path_check`.

Part `detect` added (`$lang: 9`): `ArcResult[T]`, `arc_detect`, `arc_zip_visit` closure fold, name and overlap checks.

Part `archive_bundle_container` (`$lang: 1`): `arc_to_container`, `arc_from_container`, `arc_entries_to_container`, `arc_entries_from_container`. Signatures are in the header of the part file.
