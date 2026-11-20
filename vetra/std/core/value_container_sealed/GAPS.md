# Value container sealed module: status

| Section (unified-value-container-format.md) | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| 11.1 | seal (HMAC-SHA-256 trailer, derived key) | done | public key signature trailer not built |
| 11.2 | encryption wrapper (ChaCha20-Poly1305) | done | AES-GCM and the extended nonce variant not offered |
| 4.1.1 | compressed wrapper opening | specified | returns `ERR_VALUE_CONTAINER_UNSUPPORTED_TRANSFORM` |

Tests: `tests/stdlib/value_container_sealed` (seal and encryption against independently computed HMAC and ChaCha20-Poly1305, every bit flip refused).
