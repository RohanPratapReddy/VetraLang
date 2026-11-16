# security engine: status

Rigorous tests: written (tests/engines/security/rigorous_*: known answers, tables, seeded differential runs, mutation.sh); remaining gaps are the blocked rows below.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 2 const time | subset | primitives as arithmetic; the checker rules are a lookup over a use kind, not a compiler pass; no timing audit tool |
| 3 hardware acceleration | subset | dispatch decision only; no intrinsics, software fallback ciphers live in std crypto |
| 4 zeroization | subset | `sec_zero` writes and reads back; no guarantee against compiler elision, no mlock |
| 5 entropy | subset | policy checks only; no CSPRNG |
| 6 hardening, 7 enclaves | subset | TEE kind check and attestation freshness; no quote parsing or sealing |
| 12 SecurityEngineError | done | 9860..9875; 9879 used for not implemented (request a registry name) |
| typed part (level 8) | done | `EntropySource` and `CryptoBackend` traits (`NoEntropy`, `NoCrypto`), `sec_random_fill`, `sec_digest`, `sec_attest_result`, `sec_zero_result`, closure scan `sec_first_secret_error`, float64 `rb_level`; AES, SHA, mlock, TEE calls blocked. The test build turns off feature set four (its intrinsic names collide with `ct.vtra`) |
