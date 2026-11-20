# vbf_version: status against docs/platform/vbf/12

| Part of the document | Status |
| :--- | :--- |
| generic `Option` and `Result` enums shared by the VBF and DCVBF libraries (`result`) | done |
| major, minor and required feature acceptance (sections 2 and 3; `vbf_version_accept`) | done |
| unknown content: section kinds, vendor range, retired kind 33 (section 4; `vbf_version_section`), reserved opcode bytes (3.2) | done |
| rules for unknown tags in TYPS/CNST/ENTY rows, comp values, reserved flag bits | subset: enforced by the pool and container decoders, not by this module |
| migration tool from major one (section 7) | none by design |
| rigorous tests (every row of sections 2 to 4) | open |
| revision 2.1 and 2.2 (reader minor 2, required bits 0 to 17, kinds 13 to 16, 31, 36, 37, 39 to 41, 60 to 64) | done in rules; the writer emits minor 0 by default and minor 1 only through vbf_write_rev |
