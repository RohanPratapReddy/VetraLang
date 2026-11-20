# vbf_link: status against docs/platform/vbf/16

| Part of the document | Status |
| :--- | :--- |
| link set by `core_hash`, deduplication of equal hashes, import resolution inside the set (steps 1, 3, 4) | done (`resolve`) |
| closed world check (4.3), initialization order dependencies first, cycle refusal | done |
| iteration over the imports that stay import rows (closure visitor) | done |
| type, constant and data pool union, variant set merge, exports and `META` choice (steps 2, 5, 6) | blocked: needs a canonical in memory pool merge |
| link time cleanup and renumbering (steps 7, 8) | blocked: the canonicalizer (see vbf_canonical GAPS) |
| rigorous tests | open |
