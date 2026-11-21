# dcvbf_crypto: status against docs/platform/dcvbf/7 and 14

STUB: recovery encryption belongs to the seal layer and is not built.

| Part of the document | Status |
| :--- | :--- |
| tier 1 and tier 2 encryption of the recovery sections, AEAD, nonces, segments | blocked |
| key hierarchy, wrap sections `DCVW`, key commitments, rewrap | blocked |
| inner compression bookkeeping of `DCVM` (`inner_comp`, `enc_len`, `pt_sha256`) | blocked (the text streams are already VLZ inside the section payload, see `dcvbf_sections`) |
| threat model checks (document 14) | blocked |

Done in `dcvbf_logic::cipher`: the `DcvCipher` trait, segment loop, nonce, segment count and constant time commitment check; the AEAD itself, key hierarchy and wraps stay blocked.
