# dcvbf_manifest: status against docs/platform/dcvbf/2, 5 and 17 (and contract section 6.1)

The documents were consulted through the prototype oracle and the format contract with its errata; they were not re-read line by line. A conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| section kinds 48 to 59, optional flag, DCV feature bit 12, flag HAS_DEBUG, ordering, hashes of an attached module | done (`dcv_rebuild`; the demo_sum file is reproduced byte for byte) |
| `dcvbf_extra_hash` (seal tag 0017 field) | done (formula of contract 6.4); not exercised by a test and not compared with a seal manifest |
| manifest section `DCVM` (entries, `pt_sha256`, `plain_core_hash`, `recovery_features`, `inner_comp`, `section_count`) | blocked: belongs to the encryption layer; the prototype writes the sections in the clear without a manifest. A reader refuses a module that carries `DCVM` or `DCVW` with `ERR_DCV_UNSUPPORTED_FEATURE` |
| wrap section `DCVW` and key commitments | blocked (see `crypto/GAPS.md`) |
| `RRES` residue section (kind 57) | blocked: not written, not read |
| versioning rules (17): unknown `recovery_features` bits, unknown major | blocked until `DCVM` exists |
| rigorous tests (every container rule of a DCVBF file with a mutated byte, section order permutations, kinds 60 to 63) | open, a separate pass writes them |

Done in `dcvbf_logic::manifest_rules`: DCVM head and kind acceptance, version and feature rules (17); the byte layout and the encryption layer stay blocked.

Update: `RRES` (kind 57) is written (inode writer, staged entries) and read; kind 64 `RLNK` is final (see inode_links/GAPS.md).
