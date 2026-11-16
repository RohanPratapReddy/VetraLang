# seal_container: gaps against docs/platform/seal/3

| Section | State |
| :--- | :--- |
| 1, 2 layout and fixed header | done (the worked example header is reproduced byte for byte) |
| 3 metadata block and lengths | done in `seal_frame` (V1) |
| 4 manifest, tags 0001 .. 0011 | done for the tags the sealer writes: 0001 .. 000d, 000f, 0010, 0011; scanned and accepted but not interpreted: 000e, 0012 .. 0015 |
| 4.1 target entries | subset: one target written; the verifier checks only the byte range |
| 4.2 section entries | subset: one section written; the verifier handles up to 64 |
| 4.3 portable facts (0011) | done: fields written from the payload header and the spec |
| 4.4 source recovery (0017) | blocked: DCVBF (`payload_kind` 3) not built; tag 0017 is accepted by the scanner, never written |
| 5 signature records | subset: one publisher record written; notary, organization and endorsement roles (cosignature message) are ignored by the verifier; attached VC bytes (`cert_len`) are not written |
| 6 key wrap records | subset: one recipient; several recipients and rewrap need the wrap table editor |
| 6.1 recovery wrap records | header field `rwrap_count` is parsed and bounds checked; the 128 byte records are not built or read (DCVBF) |
| 7 section table, segment framing | done for one section; fat containers, cleartext and external sections, lazy and grant flags are not built |
| 8 hosts (.vmar SIG, PE, ELF, Mach-O, detached) | not built; the container is the whole buffer |
| 9 trailer | done |
| 10 hash coverage | done by construction |

Rigorous tests still to write: every header and table bound (one case per violated rule), non canonical manifests (unordered, duplicate, unknown critical tag, overrun), multi section and multi segment containers, padding bytes non zero, 1 MiB metadata limit.
