# security engine: status

Rigorous tests still to write: every table against its document section, every state machine transition pair, boundary values of each check, hostile inputs.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 2 const time | subset | primitives as arithmetic; the checker rules are a lookup over a use kind, not a compiler pass; no timing audit tool |
| 3 hardware acceleration | subset | dispatch decision only; no intrinsics, software fallback ciphers live in std crypto |
| 4 zeroization | subset | `sec_zero` writes and reads back; no guarantee against compiler elision, no mlock |
| 5 entropy | subset | policy checks only; no CSPRNG |
| 6 hardening, 7 enclaves | subset | TEE kind check and attestation freshness; no quote parsing or sealing |
| 12 SecurityEngineError | done | 9860..9875; 9879 used for not implemented (request a registry name) |
