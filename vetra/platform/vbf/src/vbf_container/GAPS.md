# vbf_container: status against docs/platform/vbf/3-container-header-and-section-table.md

The document was consulted through the prototype that served as oracle and the format contract with its errata; it was not re-read line by line in this pass. A conformance pass against the document text is open.

| Part of the document | Status |
| :--- | :--- |
| header fields, magic, major, header size, flags, required features (V1.01 to V1.07) | done |
| section table (ascending kinds, flag bits, compression methods 0 and 2, raw size, empty sections: V1.06, V1.08, V1.10, V1.14) | done |
| decompression limit and ratio rules (V1.13) | done (raw size limit, ratio 1024, VLZ stream errors as V1.13) |
| compression method 1 (zstd) | blocked: refused with V1.10, feature ZSTD not supported |
| payload offset overlap and gap rules (V1.09) | done by construction (offsets are implicit) |
| optional and unknown sections | subset: unknown kinds without the OPTIONAL flag are refused (V1.08); optional kinds are carried only as opaque hashed bytes by the reader |
| capacity | 64 sections (format limit), 512 KiB of decompressed section text per file |
| rigorous tests (every V1 row with a mutated file, LEB128 boundary values, truncation at every offset) | open, a separate pass writes them |

Done in `vbf_logic::codec`: the `VbfCodec` trait, stored method, ratio rule; zstd answers Err(110) and stays blocked.
