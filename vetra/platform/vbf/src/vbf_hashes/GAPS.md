# vbf_hashes: status against docs/platform/vbf/10-integrity-hashes-and-seal-binding.md

The document was consulted through the prototype oracle (the demo_sum hashes are reproduced byte for byte: see tests/platform/vbf); a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| leaf, core and full hash | done |
| typehash and interface hash | done (tier width and entity kind byte as decided in the prototype errata) |
| seal binding (which hash a seal covers, module identity as an import key) | blocked: belongs to platform/seal |
| hashes over sections the library does not interpret | subset: the reader hashes any section it accepts opaquely |
| rigorous tests (known answer vectors for every leaf kind, order and flag sensitivity) | open |
