# vbf_version: status against docs/platform/vbf/12

| Part of the document | Status |
| :--- | :--- |
| generic `Option` and `Result` enums shared by the VBF and DCVBF libraries (`result`) | done |
| major, minor and required feature acceptance (sections 2 and 3; `vbf_version_accept`) | done |
| unknown content: section kinds, vendor range, retired kind 33 (section 4; `vbf_version_section`), reserved opcode bytes (3.2) | done |
| rules for unknown tags in TYPS/CNST/ENTY rows, comp values, reserved flag bits | subset: enforced by the pool and container decoders, not by this module |
| migration tool from major one (section 7) | none by design |
| rigorous tests (every row of sections 2 to 4) | open |
