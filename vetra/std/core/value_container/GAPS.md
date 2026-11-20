# Value container module: status of every part of the specification

Status words: `done` (built and tested), `subset` (part built, the rest named), `specified` (in the document, not built), `blocked-by-rung` (needs a language feature the bootstrap compiler lacks).

| Section (unified-value-container-format.md) | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| 3.1 to 3.4 | fixed part, `run_meta`, mode, count, padding, end marker | done | all three layouts; vectors computed by an independent bit level model |
| 4.1 | scalar subtypes 0 to 10 | done | fraction `W` above 64 and decimal `N` above 4097 return `ERR_VALUE_CONTAINER_UNSUPPORTED_WIDTH` (value rules need arbitrary precision); the header rules accept them |
| 4.1.1 | compressed wrapper | specified | header and flag accepted; opening returns `ERR_VALUE_CONTAINER_UNSUPPORTED_TRANSFORM`; codecs not wired |
| 4.2 | complex | done | components checked as floats; no value rule for int and uint parts |
| 4.3 | text | done | utf8, utf16, utf32, cstr, bstr, ascii seven; normalization is out of scope by design |
| 4.4 | pixel, video, audio | subset | header rules (subtype, `N`, flags) built; `planar` accepted for domains 3 and 4 without a check that `K` is a multiple of the channel count |
| 4.5 | extension domains | subset | exact `N` per subtype built; payload semantics belong to each domain owner |
| 5 | dtype cross reference | done (document) | gap G1: no bfloat16 tag; decimal block `0xC_` open in the dtype conventions |
| 6.1 | struct (sequential, indexed, map, variant) | done | records of one struct segment each verified; bodies above `2^24 - 1` bits do not exist by design |
| 6.4 | tensor dense and strided | done | sparse subtypes not defined |
| 6.5 | address | done | resolution of relative addresses only; content and store references are verified structurally |
| 6.6 | chunk chains | done | encoder and verifier; tensors are never chunked |
| 7.2 | fast path for `B <= 64` | subset | the reference reads `K` through the bit reader (a byte loop); a single wide load is a later optimization |
| 8 | canonical rules R1 to R16 | done | enforced by the decoder; 87 rejection cases in the tests |
| 9 | limits, check order, errors | done | three limit classes; the checks of Section 9 in that order |
| 11.1 | seal | done (module `value_container_sealed`) | HMAC-SHA-256 trailer; a public key signature trailer is not built |
| 11.2 | encryption wrapper | done (module `value_container_sealed`) | ChaCha20-Poly1305; AES-GCM and the extended nonce variant are not offered |
| 15 | wiring into storage, transfer and std modules | specified | later work; this module is the codec only |
| 17 | `transcode` between layouts | specified | decode then encode does it today |

## Test coverage (targeted, `tests/stdlib/value_container`)

Bit exact vectors (scalar subtypes, packed and mapped layouts, text, struct, tensor, address, chunks), 87 rejection cases, hostile lengths and nesting bombs, every single bit flip of nine valid values in all layouts (no trap, accepted flips re-encode identically), seal and encryption against independently computed HMAC and ChaCha20-Poly1305 with every bit flip refused. Rigorous differential and fuzz tests, and performance measurement, are for the final pass.

Record helpers (`record`, `record_helpers`): done; tests `record` and `record_roundtrip`. Open: sorted-key map builder, strided tensor writer. The dimension hint is canonical only in a tensor and its element segment (0 elsewhere, `ERR_VALUE_CONTAINER_BAD_RUN_META`).
