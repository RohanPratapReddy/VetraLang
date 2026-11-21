# seal_hardening: gaps against docs/platform/seal/8

| Section | State |
| :--- | :--- |
| key store kinds and the adapter interface | subset: kinds named, only memory available |
| TPM, keychain, DPAPI, secret service, file store adapters | blocked: operating system and hardware access; stubs answer `ERR_SEAL_KEYSTORE_UNAVAILABLE` |
| process protections (mlock, no core dump, no ptrace, guard pages) | blocked: stub answers `ERR_SEAL_STAGING_UNPROTECTED` |
| wiping | done through `secure_zero_u8` of std/crypto |
| agent service, IPC, audit log | not built |

Rigorous tests still to write: one case per adapter answer, wipe of every secret buffer after use.
