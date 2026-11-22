# solid_archive: gaps

Second gap closure round, built: the extractor command line (`tool/vsa.sh`, see TOOL.md: create, list, verify, repair, delete, append, extract), the context mixing coder with model continuity across the blocks of a run (route 4 of block_router, docs/platform/vvm/44), the measured size gate (`cmp_archive_gate.sh`): archive 205843 against 243552 (`tar | zstd -19`) and 238348 (`tar | xz -9e`) on docs/platform/vvm, 106458 against 123456 and 120200 on vetra/platform/vvm/compression/base; verify and extract round trip with `diff -r` on both. Arena backed extraction lives in `tier_binding/hooks/archive`.

NOT built and still open:
* MinHash is not wired into the locality key (the key still uses the 32 bit SimHash of the first 4096 bytes; `locality/minhash.vtra` builds the signature only). No MIME table.
* `neural_blocks` continued mode and `neural_seek` are not used by the archive (the continuity is the context mixing run: up to 16 blocks, 65000 bytes each; no model snapshot, so a block is decoded from the start of its run, with a continuation cache for sequential reads).
* `container_unpack` is not wired into create or extract (and its nested, predictor, chain, object stream and xref parts are not built either).
* Directory walk: only through the tar tool (`vsa.sh create DIR`); no in-VM walk with the fs module. File open and writing are tar's.
* No parallel stream decode (lanes are the host's job); extraction of a context mixing stream is serial.
* No 64 MB macro streams: a file is never cut (file limit 2^30 bytes, archive limit 4 GiB, 4096 files, 4096 directories, 16 streams); the tool reads at most 64 MiB of payload.
* Directories cannot be deleted or renamed (delete works on files and links; `vsa.sh delete` refuses a directory). Compaction recreates directories from the live tree.
* Repair cannot rebuild a damaged header, descriptor table or tree (no redundant trailer copy is stored); it salvages files only. No in place append: every change writes a complete new archive.
* Size classes (cs:223) not built. Case folding collisions are not rejected; Windows reserved names are not special. Link targets are checked as text, not resolved.
* Context mixing coder: speed about 70 KB per second per direction (12 s per direction for 830 KB), not tuned; the neural coder still needs a trained predictor (tests use the small formula predictor); the stock zstd coder of the router is weaker than the host zstd (329550 bytes on the docs corpus with 4 streams).
* The header differs from the source (96 bytes, own magic; cs:251) and the file record fields differ in order and width (cs:252); the VTR1 family layouts (cs:303) are not reproduced.
