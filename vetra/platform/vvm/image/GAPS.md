# vvm_image: open points against the library documents

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 2 header layout, magic, sizes, flags, reserved | subset: header only; section table, CRC and digests are the engine verifier's `header` check |
| 2 sections, multi-module manifest (R6-VVM-04) | blocked: engine container (reader/writer) is not importable from this layer; module path undefined |
| 3 instruction set reference | blocked: stays in platform/vvm/interpreter (`isa.tbl`); no module here; rigorous test: table agreement check against the engine table |
| 14 sections 2, 3 isa_rev and profile rules | done: newer isa_rev, zero, profile mask empty or unbuilt |
| 14 section 5 image format evolution | done: flags, header size, section count, reserved |
| 14 section 2.2 product version string, semver rules | open: `vvm version` text not produced |
| 14 deprecation, conformance levels (R6-VVM-05) | open |

| pointer | pure logic of this layer is in `runtime/options` (Result and closure forms) |
