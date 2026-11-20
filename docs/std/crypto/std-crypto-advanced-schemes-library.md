# STANDARD POST-QUANTUM, PKI/X.509 & SECURE CHANNEL PROTOCOLS ($std::crypto::pq, pki, protocols)

- **NOTE**: This specification defines **`$std::crypto::pq`**, **`$std::crypto::pki`**, and **`$std::crypto::protocols`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Covers classical `RSA-OAEP` / `RSA-PSS` / `PKCS1v15` (with CRT fault verification and blinding) and legacy `DSA`; NIST **Post-Quantum Cryptography Standards** (`FIPS 203` **`MlKem`**, `FIPS 204` **`MlDsa`**, `FIPS 205` **`SlhDsa`**, draft `FIPS 206` **`FnDsa`**), hybrid/composite KEMs (**`X25519MlKem768`**, `SecP256r1MlKem768`, `SecP384r1MlKem1024`, **`XWing`**), HPKE with PQ KEMs, the **ASN.1 DER/PEM & X.509 v3** entry points, the **Noise Protocol Framework** (all 15 fundamental patterns, PSK modifiers), **Signal X3DH / PQXDH + Double Ratchet / SPQR**, the **TLS 1.3** handshake state machines and key schedule, and **`AgeFileVault`** encrypted files.
- **NOTE (execution model)**: Vetra is Hyper-Async. Classes used here: **`COMPUTE`** (pure local arithmetic on in-memory operands, never blocks: every keygen/encaps/decaps/sign/verify/handshake-message step), **`ASYNC`** (returns `$handle[T]` and completes through `$intr`/`$intr_cycle`: `*_async` batch forms fanned over the worker pool, far-tier payload streaming, key generation while the entropy pool is unseeded, network-bound TLS/Noise I/O) and **`SYNC-GATE`** (only constant-time zeroization of secret keys/seeds/chain keys and the capability/ECC trap on a locked-page violation). Nothing in this library is a blocking call.
- **NOTE (memory tiers)**: secret keys, seeds, ratchet chain keys and traffic secrets live in `Zeroizing[...]` on `$tier1_secure_sram` (alias of the secure region of `$tier1_vram`, see [`containers-and-constants.md`](../../conventions/containers-and-constants.md)) when present, otherwise `mlock`-ed `$tier2_dram`; they are never placed on `$tier3_cxl`, `$tier4_zram` or `$tier5_storage` (`ERR_CRYPTO_TIER_FORBIDDEN`, see [`std-crypto-library.md`](std-crypto-library.md)). Public keys, ciphertexts, signatures and signed messages are ordinary buffers and may live on any of the six tiers.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (receivers)**: methods carry no explicit receiver (R3-1); bodies reach the instance through `$cslf`.
- **NOTE (RSA/DSA/PyCA items)**: the PyCA-shaped `RSA*`/`DSA*`/padding surface in sections 9 and 10 keeps its own error types (`InvalidKey`, `InvalidSignature`, `InvalidTag`, `X509VerificationError`) defined in [`std-crypto-library.md`](std-crypto-library.md) and [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md); everything else here returns `PqProtoError` (section 16).

## Table of Contents

1. Scope, Standards Inventory & Security Categories
2. Execution Classes, Ownership, Thread-Safety & Complexity
3. ML-KEM (FIPS 203) - `MlKem`
4. ML-DSA (FIPS 204) - `MlDsa`
5. SLH-DSA (FIPS 205) - `SlhDsa`
6. FN-DSA (FALCON, draft FIPS 206) - `FnDsa`
7. Hybrid & Composite KEMs - `X25519MlKem768`, `SecP256r1MlKem768`, `SecP384r1MlKem1024`, `XWing`
8. HPKE with PQ/Hybrid KEMs (RFC 9180 extension) - `PqHpke`
9. RSA: Padding, Keys, CRT Fault Defence (`RsaPssOaep`, PyCA `rsa`/`padding`)
10. DSA (legacy, verification-first) (PyCA `dsa`)
11. ASN.1 DER/PEM & X.509 Entry Points (`$std::crypto::pki`)
12. Noise Protocol Framework - `NoiseHandshake`
13. Signal X3DH / PQXDH, Double Ratchet, SPQR - `DoubleRatchetSession`
14. TLS 1.3 Handshake FSMs, Key Schedule & PQ Hybrid Groups - `Tls13Session`
15. age File Encryption - `AgeFileVault`
16. Error Taxonomy (`PqProtoError`)
17. Edge Cases & Normative Behaviours
18. Security Notes (side channels, fault attacks, misuse resistance)
19. Known-Answer Vectors & Conformance Corpora
20. Tests & Benchmarks
21. Cross-Language Equivalence & Migration Map
22. Unified `$export` Manifest
23. Cross-References

---

# 1. SCOPE, STANDARDS INVENTORY & SECURITY CATEGORIES

| Primitive | Standard / spec | Vetra type | NIST category | Status in Vetra |
| :--- | :--- | :--- | :-: | :--- |
| ML-KEM-512 / 768 / 1024 | FIPS 203 (Aug 2024) | `MlKem` | 1 / 3 / 5 | normative |
| ML-DSA-44 / 65 / 87 | FIPS 204 (Aug 2024) | `MlDsa` | 2 / 3 / 5 | normative |
| SLH-DSA (12 parameter sets) | FIPS 205 (Aug 2024) | `SlhDsa` | 1 / 3 / 5 | normative |
| FN-DSA-512 / 1024 | draft FIPS 206 (Falcon) | `FnDsa` | 1 / 5 | normative sizes, draft algorithm text |
| X25519MLKEM768 | IETF TLS ecdhe-mlkem draft, TLS group `0x11EC` | `X25519MlKem768` | 3 (hybrid) | normative |
| SecP256r1MLKEM768 / SecP384r1MLKEM1024 | same draft, `0x11EB` / `0x11ED` | `SecP256r1MlKem768` / `SecP384r1MlKem1024` | 3 / 5 (hybrid) | normative |
| X-Wing (ML-KEM-768 + X25519) | CFRG draft-connolly-cfrg-xwing-kem | `XWing` | 3 (hybrid) | draft-tracking |
| HPKE | RFC 9180 | `PqHpke` (PQ KEMs), classical in [`std-crypto-dh-ecc`](std-crypto-primitives-library.md) | - | PQ codepoints PENDING (R2-B-01) |
| RSA PKCS#1 v2.2 (OAEP, PSS, v1.5) | RFC 8017, FIPS 186-5 | `RSAPrivateKey`, `PSS`, `OAEP`, `PKCS1v15` | - (classical) | normative; >= 2048 bit |
| DSA | FIPS 186-4 (verify-only in FIPS 186-5) | `DSAPrivateKey` | - (classical) | legacy |
| Noise | Noise revision 34 | `NoiseHandshake` | - | normative |
| X3DH / PQXDH / Double Ratchet / SPQR | Signal specifications | `DoubleRatchetSession` | - | normative |
| TLS 1.3 | RFC 8446 (+ RFC 8447 registries) | `Tls13Session` | - | normative |
| age v1 | C2SP age spec | `AgeFileVault` | - | normative |

Security categories (FIPS 203 Table 2): category 1 = at least as hard to break as AES-128 key search, 3 = AES-192, 5 = AES-256; ML-DSA category 2 means collision search on SHA-256. The default profile selects `MlKem768`, `MlDsa65`, `SlhDsa::Sha2_128s` (tiny keys, cheap verify) / `Sha2_128f` (fast sign), and the hybrid `X25519MlKem768`. Levels below category 3 are allowed but audited (section 17).

**Not provided** (no Vetra surface by design): CRYSTALS-Kyber round-3 / Dilithium round-3 (incompatible with the final FIPS encodings), liboqs experimental KEMs (BIKE, HQC, Classic McEliece, FrodoKEM, NTRU-Prime beyond the sntrup761 used by SSH in [`std-net-automation`](../net/std-net-library.md)), Rainbow/SIKE (broken), XMSS/LMS stateful hash signatures (state management belongs to a dedicated `$std::crypto::hbs` post-pass, see gap R2-B-03), the legacy `X25519Kyber768Draft00` TLS group `0x6399` (never offered; ignored if a peer selects it).

---

# 2. EXECUTION CLASSES, OWNERSHIP, THREAD-SAFETY & COMPLEXITY

| Operation family | Class | Notes |
| :--- | :--- | :--- |
| `MlKem::keygen/encapsulate/decapsulate`, `MlDsa::keygen/sign/verify`, `SlhDsa::*`, `FnDsa::*` | COMPUTE | `*_async` forms (ASYNC) exist for batches: `verify_batch_async` fans signatures over the worker pool |
| `keygen` when `OsCsprng` not yet seeded | ASYNC via `*_async` | waits for the pool instead of spinning; the sync form fails with `CryptoError` (`ERR_CRYPTO_NOT_SEEDED`) |
| secret key / seed / shared secret zeroization on `$drop` | SYNC-GATE | non-elidable `$secure_zero`, constant time |
| `decapsulate`, `sign` (secret-dependent paths) | COMPUTE + `[$const_time]` | no secret-dependent branch or index; rejection loops in ML-DSA/Falcon leak only the public iteration count (section 18) |
| `NoiseHandshake::*`, `DoubleRatchetSession::*` | COMPUTE | caller owns the transport; no I/O inside the library |
| `Tls13Session::connect_with_verifier`, `*_async` record I/O | ASYNC | socket I/O is an `$intr` completion; the FSM transition itself is COMPUTE |

| Type / Class | Ownership & Zeroization | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `MlKem` / `MlDsa` / `SlhDsa` / `FnDsa` | Stateless static ops; secret keys in `Zeroizing[$buf[u8]]` | `Send + Sync` | ML-KEM O(k^2 * n log n) polynomial products via NTT (n = 256); ML-DSA O(k*l*n log n) per attempt, expected 3.85-5.1 attempts; SLH-DSA O(h * 2^(h/d)) hashes per signature | AVX2/AVX-512/NEON NTT kernels chosen at runtime, portable code is the oracle |
| `RSAPrivateKey` / `DSAPrivateKey` | Locked CRT components (`p, q, dmp1, dmq1, iqmp`), zeroed on `$drop` | read-only operations for `sign`/`decrypt` (blinding per call) | RSA-2048 sign ~1.2 ms, verify ~0.04 ms (x86-64 reference core) | `sign` always re-verifies CRT output against `public_key()` |
| `NoiseHandshake` | Owns chaining key `ck`, hash `h`, ephemeral keys; zeroed on `into_transport()` | mutating operations | O(1) per handshake message | `into_transport` consumes handshake state |
| `DoubleRatchetSession` | Owns root key, chain keys, bounded skipped-key cache in locked memory | mutating operations | O(1) per message + O(skipped) | Evicts oldest skipped keys past `MAX_SKIP` |
| `Tls13Session` | Owns traffic keys + AEAD state; zeroed on `$drop` | mutating operations for record encrypt/decrypt | O(len) | Supports `key_update()` without re-handshake |

Memory behaviour: ML-KEM-768 keygen allocates one 2400-byte secret and one 1184-byte public buffer plus ~10 KiB of stack scratch (the `k x k` matrix is generated row by row from SHAKE128 and never materialised whole); ML-DSA-65 sign uses ~28 KiB of scratch for `y`, `w`, `z` and the hint vectors. Neither allocates in the `$no_alloc` profile when the caller supplies output buffers via the `*_into` forms.

---

# 3. ML-KEM (FIPS 203) - `MlKem`

## 3.1 Parameter Sets (FIPS 203 Tables 2 and 3)

Common: `q = 3329`, `n = 256`, root of unity `zeta = 17`, ring `Z_q[X]/(X^256 + 1)`, hash functions `H = SHA3-256`, `G = SHA3-512`, `J = SHAKE256(., 32)`, XOF = SHAKE128, PRF = SHAKE256.

| Level | `k` | `eta1` | `eta2` | `d_u` | `d_v` | `ek` (B) | `dk` (B) | `ct` (B) | `ss` (B) | Category |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| `MlKem512` | 2 | 3 | 2 | 10 | 4 | 800 | 1632 | 768 | 32 | 1 |
| `MlKem768` | 3 | 2 | 2 | 10 | 4 | 1184 | 2400 | 1088 | 32 | 3 |
| `MlKem1024` | 4 | 2 | 2 | 11 | 5 | 1568 | 3168 | 1568 | 32 | 5 |

Size formulas: `|ek| = 384k + 32`, `|dk| = 768k + 96`, `|ct| = 32(d_u*k + d_v)`. OIDs (NIST CSOR): `2.16.840.1.101.3.4.4.1` (512), `.4.4.2` (768), `.4.4.3` (1024).

## 3.2 Algorithm Structure (normative behaviour)

- `KeyGen` draws 32-byte seeds `d` and `z`. `(rho, sigma) = G(d || k)`; `A_hat` is sampled from `rho` with SHAKE128 (`SampleNTT`, rejection on 12-bit values `< q`); `s`, `e` from `sigma` via `SamplePolyCBD_eta1`; `t_hat = A_hat * s_hat + e_hat`. `ek = ByteEncode12(t_hat) || rho`; `dk = ByteEncode12(s_hat) || ek || H(ek) || z`.
- `Encaps(ek)` draws 32-byte `m`; `(K, r) = G(m || H(ek))`; `c = K-PKE.Encrypt(ek, m, r)`; returns `(K, c)`.
- `Decaps(dk, c)` decrypts `m'`, recomputes `(K', r') = G(m' || h)`, `c' = Encrypt(ek, m', r')`, and returns `K'` if `c == c'` else the implicit-rejection key `J(z || c)`; the comparison and the select are constant-time.
- **Input validation (FIPS 203 sections 7.2 and 7.3, mandatory)**: `encapsulate` runs the *modulus check* (`ByteEncode12(ByteDecode12(ek[0:384k])) == ek[0:384k]`, i.e. every 12-bit coefficient `< q`) and the length check; `decapsulate` checks `|c| == 32(d_u*k+d_v)`, `|dk| == 768k+96` and the *hash check* `H(dk[384k:768k+32]) == dk[768k+32:768k+64]`. Failures return `ERR_PQ_INVALID_PARAM_SIZE` / `ERR_PQ_EK_MODULUS_CHECK` / `ERR_PQ_DK_HASH_CHECK` *before* any secret-dependent work; ciphertext tampering is never an error (implicit rejection).
- Private-key storage form: the 64-byte seed `d || z` is the canonical form (the IETF LAMPS ML-KEM certificate profile uses it); `MlKem::dk_from_seed` re-expands it. The 2400-byte expanded form is accepted for interop (`dk_from_expanded`, hash-checked).

## 3.3 API

```vetra
$enum: MlKemLevel { MlKem512, MlKem768, MlKem1024 }

$struct: MlKemParams {
    u8 k; u8 eta1; u8 eta2; u8 du; u8 dv;
    u16 ek_len; u16 dk_len; u16 ct_len;
}

$class: "MlKem" {
    # NIST FIPS 203 Module-Lattice Key Encapsulation (IND-CCA2)
    $static $fn:"params"(MlKemLevel level) -> MlKemParams;                                              # COMPUTE, pure table
    $fn:"keygen"(MlKemLevel level, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8]]), PqProtoError];   # COMPUTE, (ek, dk-expanded)
    $fn:"keygen_seed"(MlKemLevel level, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8, 64]]), PqProtoError]; # COMPUTE, (ek, seed d||z)
    $fn:"keygen_internal"(MlKemLevel level, &$buf[u8, 32] d, &$buf[u8, 32] z) -> Result[($buf[u8], Zeroizing[$buf[u8]]), PqProtoError];   # COMPUTE, FIPS 203 ML-KEM.KeyGen_internal ($kat only)
    $fn:"dk_from_seed"(MlKemLevel level, &$buf[u8, 64] seed) -> ($buf[u8], Zeroizing[$buf[u8]]);                  # COMPUTE
    $fn:"dk_from_expanded"(MlKemLevel level, &$buf[u8] dk) -> Result[$buf[u8], PqProtoError];                    # COMPUTE, hash check, returns ek
    $fn:"check_ek"(MlKemLevel level, &$buf[u8] ek) -> Result[$void, PqProtoError];                               # COMPUTE, length + modulus check
    $fn:"encapsulate"(MlKemLevel level, &$buf[u8] ek, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8, 32]]), PqProtoError];
    $fn:"encaps_internal"(MlKemLevel level, &$buf[u8] ek, &$buf[u8, 32] m) -> Result[($buf[u8], Zeroizing[$buf[u8, 32]]), PqProtoError]; # COMPUTE, FIPS 203 Encaps_internal ($kat only)
    $fn:"decapsulate"[$const_time](MlKemLevel level, &$buf[u8] dk, &$buf[u8] ciphertext) -> Result[Zeroizing[$buf[u8, 32]], PqProtoError];
    $fn:"encapsulate_async"(MlKemLevel level, &$buf[u8] ek, &mut OsCsprng rng) -> $handle[Result[($buf[u8], Zeroizing[$buf[u8, 32]]), PqProtoError]]; # ASYNC (unseeded pool)
    $fn:"decapsulate_batch_async"(MlKemLevel level, &$buf[u8] dk, &$list[$buf[u8]] cts) -> $handle[Result[$list[Zeroizing[$buf[u8, 32]]], PqProtoError]]; # ASYNC, worker-pool fan-out, per-item constant time
}
```

`keygen_internal` / `encaps_internal` exist only so ACVP and Wycheproof vectors can inject `d`, `z`, `m`; they are gated behind the `$kat` feature and return `ERR_PQ_DETERMINISTIC_DISABLED` in `$release` builds.

## 3.4 Worked Example: KEM-DEM Session Key with Transcript Binding

```vetra
# Derive a 32-byte AEAD key bound to the transcript (ek, ct) from an ML-KEM-768 shared secret.
$fn:"pq_session_key"(&$buf[u8] peer_ek, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8, 32]]), PqProtoError] {
    $var: ($buf[u8] ct, Zeroizing[$buf[u8, 32]] ss) <-- MlKem::encapsulate(MlKemLevel::MlKem768, peer_ek, &mut rng)?;
    # never use the raw KEM output directly as a key (FIPS 203 section 3.3 requires a KDF for derived keys)
    $var: $buf[u8] info <- b"vetra-pq-session-v1";
    info.extend(&Sha3_256::digest(peer_ek));
    info.extend(&Sha3_256::digest(&ct));
    $var: Zeroizing[$buf[u8, 32]] key <- Hkdf::derive_sha256(ss.borrow(), b"", &info, 32u32)?;
    $ret (ct, key);
}
```

---

# 4. ML-DSA (FIPS 204) - `MlDsa`

## 4.1 Parameter Sets (FIPS 204 Table 1)

Common: `q = 8380417`, `n = 256`, `zeta = 1753`, `d = 13` (dropped bits of `t`), 32-byte `rho` and `K`, 64-byte `tr`.

| Level | `(k,l)` | `eta` | `tau` | `lambda` (bits) | `gamma1` | `gamma2` | `beta = tau*eta` | `omega` | `pk` (B) | `sk` (B) | `sig` (B) | Expected attempts | Category |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| `MlDsa44` | (4,4) | 2 | 39 | 128 | 2^17 | (q-1)/88 | 78 | 80 | 1312 | 2560 | 2420 | 4.25 | 2 |
| `MlDsa65` | (6,5) | 4 | 49 | 192 | 2^19 | (q-1)/32 | 196 | 55 | 1952 | 4032 | 3309 | 5.1 | 3 |
| `MlDsa87` | (8,7) | 2 | 60 | 256 | 2^19 | (q-1)/32 | 120 | 75 | 2592 | 4896 | 4627 | 3.85 | 5 |

OIDs: `2.16.840.1.101.3.4.3.17` (44), `.3.18` (65), `.3.19` (87). `|pk| = 32 + 320k`; `|sig| = lambda/4 + 32*l*(1 + log2 gamma1) + omega + k` (check for 44: `32 + 32*4*18 + 80 + 4 = 2420`).

## 4.2 Signing Modes

- **Pure ML-DSA** signs `M' = 0x00 || len(ctx) || ctx || M`. **HashML-DSA (pre-hash)** signs `M' = 0x01 || len(ctx) || ctx || OID(PH) || PH(M)` with `PH` one of SHA-256, SHA-512, SHAKE128 (32 B output) (`PreHash`); the two modes are domain-separated by the first byte, so a pure signature never verifies as a pre-hash signature or vice versa.
- **Hedged (default)**: `rnd` = 32 fresh random bytes mixed into the nonce derivation, protecting against fault and side-channel attacks on deterministic nonces. **Deterministic**: `rnd = 0^32`; selectable with `SignMode::Deterministic` (reproducible signatures for audit logs/KATs).
- **External mu**: `sign_mu` signs a caller-computed 64-byte `mu = H(tr || M')` so a hardware token/HSM never sees the message; `verify_mu` is the dual.
- `context` is at most 255 bytes (`ERR_PQ_CONTEXT_TOO_LONG`); the empty context is valid. The signing rejection loop is capped at `>= 814` iterations (FIPS 204 Appendix C, exceeding probability below 2^-128); exceeding the cap returns `ERR_PQ_SIGN_LOOP_EXHAUSTED`.
- `verify` returns `bool` and never errors for malformed *signatures* (wrong length or malformed hint encoding returns `false`); a wrong-length *public key* is a programming error reported by `verify_checked` as `ERR_PQ_INVALID_PARAM_SIZE`.

## 4.3 API

```vetra
$enum: MlDsaLevel { MlDsa44, MlDsa65, MlDsa87 }
$enum: SignMode  { Hedged, Deterministic }
$enum: PreHash   { Sha256, Sha512, Shake128 }

$struct: MlDsaItem { $buf[u8] pk; $buf[u8] msg; $buf[u8] context; $buf[u8] sig; }

$class: "MlDsa" {
    # NIST FIPS 204 Module-Lattice Digital Signature (hedged & deterministic)
    $fn:"keygen"(MlDsaLevel level, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8]]), PqProtoError];             # COMPUTE, (pk, sk-expanded)
    $fn:"keygen_seed"(MlDsaLevel level, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8, 32]]), PqProtoError];   # COMPUTE, seed xi is the canonical private form
    $fn:"keygen_internal"(MlDsaLevel level, &$buf[u8, 32] xi) -> Result[($buf[u8], Zeroizing[$buf[u8]]), PqProtoError];    # COMPUTE, $kat only
    $fn:"sk_from_seed"(MlDsaLevel level, &$buf[u8, 32] xi) -> ($buf[u8], Zeroizing[$buf[u8]]);                            # COMPUTE
    $fn:"sign"(MlDsaLevel level, &$buf[u8] sk, &$buf[u8] msg, &$buf[u8] context) -> Result[$buf[u8], PqProtoError];        # COMPUTE, hedged
    $fn:"sign_with"(MlDsaLevel level, &$buf[u8] sk, &$buf[u8] msg, &$buf[u8] context, SignMode mode, &mut OsCsprng rng) -> Result[$buf[u8], PqProtoError];
    $fn:"sign_prehash"(MlDsaLevel level, &$buf[u8] sk, &$buf[u8] msg_digest, PreHash ph, &$buf[u8] context, SignMode mode, &mut OsCsprng rng) -> Result[$buf[u8], PqProtoError];
    $fn:"sign_mu"(MlDsaLevel level, &$buf[u8] sk, &$buf[u8, 64] mu, SignMode mode, &mut OsCsprng rng) -> Result[$buf[u8], PqProtoError];
    $fn:"compute_mu"(&$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context) -> $buf[u8, 64];                                      # COMPUTE, mu = H(H(pk) || M')
    $fn:"verify"(MlDsaLevel level, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;                # COMPUTE
    $fn:"verify_checked"(MlDsaLevel level, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> Result[bool, PqProtoError];
    $fn:"verify_prehash"(MlDsaLevel level, &$buf[u8] pk, &$buf[u8] msg_digest, PreHash ph, &$buf[u8] context, &$buf[u8] sig) -> bool;
    $fn:"verify_mu"(MlDsaLevel level, &$buf[u8] pk, &$buf[u8, 64] mu, &$buf[u8] sig) -> bool;
    $fn:"verify_batch_async"(MlDsaLevel level, &$list[MlDsaItem] items) -> $handle[$list[bool]];                          # ASYNC, per-item verdicts, no short-circuit
}
```

## 4.4 Worked Example: Signed Release Manifest with Context Separation

```vetra
$fn:"sign_manifest"(&$buf[u8] sk, &$buf[u8] manifest) -> Result[$buf[u8], PqProtoError] {
    # distinct contexts keep a manifest signature from being replayed as e.g. a certificate-request signature
    $ret MlDsa::sign(MlDsaLevel::MlDsa65, sk, manifest, b"vetra/release-manifest/v1");
}

$fn:"verify_manifest"(&$buf[u8] pk, &$buf[u8] manifest, &$buf[u8] sig) -> bool {
    $ret MlDsa::verify(MlDsaLevel::MlDsa65, pk, manifest, b"vetra/release-manifest/v1", sig);
}
```

---

# 5. SLH-DSA (FIPS 205) - `SlhDsa`

## 5.1 Parameter Sets (FIPS 205 Table 2)

`n` = security parameter bytes, `h` = total hypertree height, `d` = layers, `h' = h/d`, `a` = FORS tree height, `k` = FORS trees, `w = 16` (`lg w = 4`), `m` = message digest bytes. `|pk| = 2n`, `|sk| = 4n`, `|sig| = (1 + k(a+1) + h + d*len) * n` with `len = 2n + 3`.

| Parameter set | `n` | `h` | `d` | `h'` | `a` | `k` | `m` | Category | `pk` (B) | `sk` (B) | `sig` (B) | OID last arc (`2.16.840.1.101.3.4.3.x`) |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| `Sha2_128s` / `Shake_128s` | 16 | 63 | 7 | 9 | 12 | 14 | 30 | 1 | 32 | 64 | 7856 | 20 / 26 |
| `Sha2_128f` / `Shake_128f` | 16 | 66 | 22 | 3 | 6 | 33 | 34 | 1 | 32 | 64 | 17088 | 21 / 27 |
| `Sha2_192s` / `Shake_192s` | 24 | 63 | 7 | 9 | 14 | 17 | 39 | 3 | 48 | 96 | 16224 | 22 / 28 |
| `Sha2_192f` / `Shake_192f` | 24 | 66 | 22 | 3 | 8 | 33 | 42 | 3 | 48 | 96 | 35664 | 23 / 29 |
| `Sha2_256s` / `Shake_256s` | 32 | 64 | 8 | 8 | 14 | 22 | 47 | 5 | 64 | 128 | 29792 | 24 / 30 |
| `Sha2_256f` / `Shake_256f` | 32 | 68 | 17 | 4 | 9 | 35 | 49 | 5 | 64 | 128 | 49856 | 25 / 31 |

Check (128s): `(1 + 14*13 + 63 + 7*35) * 16 = 491 * 16 = 7856`. `s` = small signature / slow sign, `f` = fast sign / large signature. At most `2^64` signatures per key are safe (the hypertree has `2^h` leaves, `h >= 63`), and SLH-DSA is *stateless*: there is no state-reuse hazard (contrast XMSS/LMS, not provided).

The SHA-2 family uses SHA-256 for category 1 and SHA-512 for the `H`, `T_l`, `PRF_msg` and `H_msg` functions in categories 3/5; SHAKE variants use SHAKE256 throughout. Addresses `ADRS` are 32 bytes (compressed to 22 bytes in the SHA-2 family).

## 5.2 API

```vetra
$enum: SlhDsaParam {
    Sha2_128s, Sha2_128f, Sha2_192s, Sha2_192f, Sha2_256s, Sha2_256f,
    Shake_128s, Shake_128f, Shake_192s, Shake_192f, Shake_256s, Shake_256f
}

$class: "SlhDsa" {
    # NIST FIPS 205 Stateless Hash-Based Signatures
    $static $fn:"sizes"(SlhDsaParam param) -> (usize, usize, usize);                                    # (pk_len, sk_len, sig_len), pure table
    $fn:"keygen"(SlhDsaParam param, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8]]), PqProtoError];   # COMPUTE; draws SK.seed, SK.prf, PK.seed
    $fn:"keygen_internal"(SlhDsaParam param, &$buf[u8] sk_seed, &$buf[u8] sk_prf, &$buf[u8] pk_seed) -> Result[($buf[u8], Zeroizing[$buf[u8]]), PqProtoError];   # $kat only
    $fn:"sign"(SlhDsaParam param, &$buf[u8] sk, &$buf[u8] msg) -> Result[$buf[u8], PqProtoError];          # COMPUTE, hedged, empty context
    $fn:"sign_ctx"(SlhDsaParam param, &$buf[u8] sk, &$buf[u8] msg, &$buf[u8] context, SignMode mode, &mut OsCsprng rng) -> Result[$buf[u8], PqProtoError];
    $fn:"sign_prehash"(SlhDsaParam param, &$buf[u8] sk, &$buf[u8] msg_digest, PreHash ph, &$buf[u8] context, SignMode mode, &mut OsCsprng rng) -> Result[$buf[u8], PqProtoError];
    $fn:"verify"(SlhDsaParam param, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] sig) -> bool;
    $fn:"verify_ctx"(SlhDsaParam param, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;
    $fn:"sign_async"(SlhDsaParam param, &$buf[u8] sk, &$buf[u8] msg_far, &$buf[u8] context) -> $handle[Result[$buf[u8], PqProtoError]];  # ASYNC: WOTS+/FORS subtrees fanned over workers
}
```

The two-argument `sign`/`verify` are the empty-context pure form. Context rules, pre-hash domain separation (`0x00`/`0x01` prefix) and the 255-byte limit are identical to ML-DSA (section 4.2). The `s` sets are roughly 20-100x slower to sign than the `f` sets but verify faster and carry 2-3x smaller signatures.

---

# 6. FN-DSA (FALCON, draft FIPS 206) - `FnDsa`

| Level | `n` | `q` | `pk` (B) | `sk` (B) | padded `sig` (B) | Category |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| `FnDsa512` | 512 | 12289 | 897 | 1281 | 666 | 1 |
| `FnDsa1024` | 1024 | 12289 | 1793 | 2305 | 1280 | 5 |

`|pk| = 1 + 14n/8` (the first byte is the header `0x00 + log2 n`). NTRU lattice + fast-Fourier sampling over a discrete Gaussian; signatures are compressed and, in the FN-DSA padded format, zero-padded to the fixed lengths above; the variable-length compressed format (`SigFormat::Compressed`) is at most the padded length. The reference sampler needs floating-point FFT; Vetra's `FnDsa` uses a **constant-time emulated floating-point** path by default (`FnDsaImpl::EmulatedFpr`) and refuses the native `f64` path on targets whose FPU is not known to be data-independent (reported through `CryptoError` `ERR_CRYPTO_BACKEND_UNAVAILABLE`, see section 18). Verification uses only integer arithmetic (NTT mod 12289) and is the recommended hot path.

The earlier bit-count form `FnDsa::keygen(u32 security_bits)` is replaced by the `FnDsaLevel` form below (512 and 1024 bits of ring dimension).

```vetra
$enum: FnDsaLevel { FnDsa512, FnDsa1024 }
$enum: SigFormat  { Padded, Compressed }
$enum: FnDsaImpl  { EmulatedFpr, NativeFpr }

$class: "FnDsa" {
    $static $fn:"keygen"(FnDsaLevel level, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8]]), PqProtoError];        # COMPUTE, NTRU solve ~ tens of ms
    $static $fn:"sign"[$const_time](FnDsaLevel level, &$buf[u8] sk, &$buf[u8] msg, &$buf[u8] context, SigFormat fmt, &mut OsCsprng rng) -> Result[$buf[u8], PqProtoError];   # COMPUTE
    $static $fn:"verify"(FnDsaLevel level, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;                 # COMPUTE
}
```

---

# 7. HYBRID & COMPOSITE KEMs

Hybrid KEMs remain secure if *either* component holds; all hybrids here concatenate **in the order mandated by their spec** and feed the concatenated secret to the protocol KDF.

| Name | TLS `NamedGroup` | Client share | Server share | Shared secret | Spec |
| :--- | :-: | :-: | :-: | :-: | :--- |
| `X25519MlKem768` | `0x11EC` | `ek_mlkem` (1184) `||` `x25519_pk` (32) = **1216 B** | `ct_mlkem` (1088) `||` `x25519_pk` (32) = **1120 B** | `ss_mlkem || ss_x25519` = **64 B** | IETF ecdhe-mlkem draft |
| `SecP256r1MlKem768` | `0x11EB` | point (65) `||` `ek_mlkem` (1184) = 1249 B | point (65) `||` `ct_mlkem` (1088) = 1153 B | `ss_ecdh (32) || ss_mlkem (32)` = 64 B | same draft (EC first) |
| `SecP384r1MlKem1024` | `0x11ED` | point (97) `||` `ek_mlkem` (1568) = 1665 B | point (97) `||` `ct_mlkem` (1568) = 1665 B | `ss_ecdh (48) || ss_mlkem (32)` = 80 B | same draft (EC first) |
| `X25519Kyber768Draft00` (legacy) | `0x6399` | X25519 first, Kyber round-3 | - | - | **not provided** |
| `XWing` | n/a (HPKE/age use) | `ek_mlkem` (1184) `||` `x25519_pk` (32) = 1216 B | `ct_mlkem` (1088) `||` `x25519_ct` (32) = 1120 B | `SHA3-256(ss_M || ss_X || ct_X || pk_X || label)` = 32 B | CFRG draft |

The **component order differs between the families**: in `X25519MLKEM768` the ML-KEM part comes first, in the `SecP*MLKEM*` groups the ECDH part comes first. The earlier text of this document placed `x25519_pk` first in `HybridPk`; that field order is a storage layout only and is retained in the struct, but the **wire encoding functions** (`encode_client_share`, `encode_server_share`) emit the order above.

X-Wing details: `label = 0x5C2E2F2F5E5C` (the six ASCII bytes `\.//^\`); the secret key is a 32-byte seed expanded with `SHAKE256(seed, 96)` into the 64-byte ML-KEM seed (`d || z`) and the 32-byte X25519 secret; the combiner hashes `ct_X` and `pk_X` in so that ML-KEM's IND-CCA security alone suffices for the combined key.

```vetra
$struct: HybridPk { $buf[u8, 32]: x25519_pk; $buf[u8, 1184]: mlkem768_ek; }
$struct: HybridSk { Zeroizing[$buf[u8, 32]] x25519_sk; Zeroizing[$buf[u8, 2400]] mlkem768_dk; }
$struct: HybridCt { $buf[u8, 32]: x25519_ephem; $buf[u8, 1088]: mlkem768_ct; }

$class: "X25519MlKem768" {
    $fn:"keygen"(&mut OsCsprng rng) -> Result[(HybridPk, Zeroizing[HybridSk]), PqProtoError];                          # COMPUTE
    $fn:"encapsulate"(&HybridPk pk, &mut OsCsprng rng) -> Result[(HybridCt, Zeroizing[$buf[u8, 64]]), PqProtoError];   # secret = ss_mlkem || ss_x25519 (64 B)
    $fn:"decapsulate"(&HybridSk sk, &HybridCt ct) -> Result[Zeroizing[$buf[u8, 64]], PqProtoError];                    # all-zero X25519 output -> ERR_PQ_SMALL_ORDER_POINT
    $fn:"encode_client_share"(&HybridPk pk) -> $buf[u8, 1216];                                                          # ml-kem ek first, then x25519
    $fn:"decode_client_share"(&$buf[u8] wire) -> Result[HybridPk, PqProtoError];                                       # length + ek modulus check
    $fn:"encode_server_share"(&HybridCt ct) -> $buf[u8, 1120];
    $fn:"decode_server_share"(&$buf[u8] wire) -> Result[HybridCt, PqProtoError];
}

$struct: HybridEcPk { $buf[u8]: ec_point; $buf[u8]: mlkem_ek; }
$struct: HybridEcSk { Zeroizing[$buf[u8]] ec_scalar; Zeroizing[$buf[u8]] mlkem_dk; }
$struct: HybridEcCt { $buf[u8]: ec_point; $buf[u8]: mlkem_ct; }

$class: "SecP256r1MlKem768" {
    $fn:"keygen"(&mut OsCsprng rng) -> Result[(HybridEcPk, Zeroizing[HybridEcSk]), PqProtoError];
    $fn:"encapsulate"(&HybridEcPk pk, &mut OsCsprng rng) -> Result[(HybridEcCt, Zeroizing[$buf[u8, 64]]), PqProtoError];
    $fn:"decapsulate"(&HybridEcSk sk, &HybridEcCt ct) -> Result[Zeroizing[$buf[u8, 64]], PqProtoError];
}

$class: "SecP384r1MlKem1024" {
    $fn:"keygen"(&mut OsCsprng rng) -> Result[(HybridEcPk, Zeroizing[HybridEcSk]), PqProtoError];
    $fn:"encapsulate"(&HybridEcPk pk, &mut OsCsprng rng) -> Result[(HybridEcCt, Zeroizing[$buf[u8, 80]]), PqProtoError];
    $fn:"decapsulate"(&HybridEcSk sk, &HybridEcCt ct) -> Result[Zeroizing[$buf[u8, 80]], PqProtoError];
}

$struct: XWingPk { $buf[u8, 1184]: mlkem_ek; $buf[u8, 32]: x25519_pk; }

$class: "XWing" {
    $static $fn:"label"() -> $buf[u8, 6];                                                                               # 5c2e2f2f5e5c
    $static $fn:"keygen"(&mut OsCsprng rng) -> Result[(XWingPk, Zeroizing[$buf[u8, 32]]), PqProtoError];               # sk is the 32-byte seed
    $static $fn:"derive"(&$buf[u8, 32] seed) -> (XWingPk, Zeroizing[$buf[u8, 96]]);                                    # expandDecapsulationKey (SHAKE256, 96 B)
    $static $fn:"encapsulate"(&XWingPk pk, &mut OsCsprng rng) -> Result[($buf[u8, 1120], Zeroizing[$buf[u8, 32]]), PqProtoError];
    $static $fn:"decapsulate"(&$buf[u8, 32] seed, &$buf[u8, 1120] ct) -> Result[Zeroizing[$buf[u8, 32]], PqProtoError];
}
```

Worked example (hybrid share round-trip, both parties in one process):

```vetra
$fn:"hybrid_roundtrip"(&mut OsCsprng rng) -> Result[bool, PqProtoError] {
    $var: (HybridPk pk, Zeroizing[HybridSk] sk) <-- X25519MlKem768::keygen(&mut rng)?;
    $var: $buf[u8, 1216] wire_c <- X25519MlKem768::encode_client_share(&pk);
    $var: HybridPk pk2 <- X25519MlKem768::decode_client_share(&wire_c)?;
    $var: (HybridCt ct, Zeroizing[$buf[u8, 64]] ss_s) <-- X25519MlKem768::encapsulate(&pk2, &mut rng)?;
    $var: Zeroizing[$buf[u8, 64]] ss_c <- X25519MlKem768::decapsulate(sk.borrow(), &ct)?;
    $ret constant_time_compare(ss_s.borrow(), ss_c.borrow());
}
```

---

# 8. HPKE WITH PQ/HYBRID KEMs (RFC 9180 extension) - `PqHpke`

Classical HPKE (`DHKEM(P-256/384/521, X25519, X448)`, three KDFs, AES-GCM/ChaCha20-Poly1305/ExportOnly, the four modes Base/PSK/Auth/AuthPSK, key schedule `LabeledExtract`/`LabeledExpand` with prefix `"HPKE-v1"`, nonce = `base_nonce XOR I2OSP(seq, Nn)`) is specified once in [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) section 1.5 (`HpkeContext`, `HpkeSuite`); this document adds only the wrapper that accepts a **KEM that is not a Diffie-Hellman function**. A PQ KEM is a plain `Encap/Decap` pair, so the `Auth`/`AuthPSK` modes (which need `AuthEncap`) are **not available** and return `ERR_PQ_HPKE_MODE_UNSUPPORTED`.

> **PENDING CONVENTION (R2-B-01)**: the HPKE KEM code points for ML-KEM / X-Wing (IETF HPKE-PQ drafts) were not final when this was written; `PqHpkeKem` uses symbolic variants with `$id` assigned by the registry post-pass. Proposed form logged in `gaps/R2B.md`.

```vetra
$enum: PqHpkeKem { MlKem512, MlKem768, MlKem1024, XWing, X25519MlKem768 }   # code points PENDING (R2-B-01)

$struct: PqHpkeSuite { PqHpkeKem kem; HpkeKdf kdf; HpkeAead aead; }

$class: "PqHpke" {
    $static $fn:"setup_sender"(&PqHpkeSuite suite, &$buf[u8] recipient_pk, &$buf[u8] info, Option[&$buf[u8]] psk, Option[&$buf[u8]] psk_id, &mut OsCsprng rng) -> Result[($buf[u8], PqHpkeContext), PqProtoError];    # (enc, ctx); Base or Psk mode only
    $static $fn:"setup_receiver"(&PqHpkeSuite suite, &$buf[u8] enc, &$buf[u8] recipient_sk, &$buf[u8] info, Option[&$buf[u8]] psk, Option[&$buf[u8]] psk_id) -> Result[PqHpkeContext, PqProtoError];
    $static $fn:"single_shot_seal"(&PqHpkeSuite suite, &$buf[u8] recipient_pk, &$buf[u8] info, &$buf[u8] aad, &$buf[u8] pt, &mut OsCsprng rng) -> Result[($buf[u8], $buf[u8]), PqProtoError];
    $static $fn:"single_shot_open"(&PqHpkeSuite suite, &$buf[u8] enc, &$buf[u8] recipient_sk, &$buf[u8] info, &$buf[u8] aad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], PqProtoError];
}

$class: "PqHpkeContext" {
    $fn:"seal"(&$buf[u8] aad, &$buf[u8] pt) -> Result[$buf[u8], PqProtoError];             # advances seq; ERR_PQ_HPKE_SEQ_OVERFLOW at 2^(8*Nn) - 1
    $fn:"open"(&$buf[u8] aad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], PqProtoError];   # ERR_PQ_HPKE_OPEN_FAILED on tag failure (sequence NOT advanced)
    $fn:"export"(&$buf[u8] exporter_context, usize len) -> Result[Zeroizing[$buf[u8]], PqProtoError];   # len <= 255 * Nh
}
```

Rules: `enc` is the KEM ciphertext; the `kem_context` for the key schedule is `enc || pkR`; the sequence counter width follows the AEAD nonce length `Nn` (12 for AES-GCM and ChaCha20-Poly1305); a failed `open` leaves the receiver's sequence number unchanged so an attacker cannot desynchronise the stream by injecting garbage.

---

# 9. RSA: PADDING, KEYS, CRT FAULT DEFENCE

## 9.1 Profile

- Minimum modulus 2048 bits (`ERR_PQ_RSA_KEY_TOO_SMALL` below, override `$unsafe_legacy`); public exponent must be odd and `>= 65537` (default `65537`; `e = 3` is rejected); generation follows FIPS 186-5 (probable primes `p, q` with `|p - q| > 2^(nlen/2 - 100)`, `d > 2^(nlen/2)`).
- **RSASSA-PSS** (preferred signatures): MGF1 with the same hash, salt length = hash length by default; `PSS::MAX_LENGTH` / `AUTO` / `DIGEST_LENGTH` sentinels as in PyCA.
- **RSAES-OAEP** (preferred encryption): MGF1 with the same hash, label optional; maximum plaintext `k - 2*hLen - 2` bytes (190 B for RSA-2048 + SHA-256).
- **PKCS#1 v1.5** signatures are supported for interop (TLS 1.2, legacy X.509); v1.5 *encryption* only with the implicit-rejection decryptor (`PKCS1v15::decrypt_implicit_reject`) which returns a deterministic pseudo-random plaintext on bad padding derived from the private key and ciphertext (Marvin-attack countermeasure); never use it in new protocols.
- Private operations run with **base blinding** (`r^e * c mod n`) and **exponent blinding** and re-verify the CRT result (`s^e == m mod n`) before release, defeating Bellcore/Lenstra fault attacks (`ERR_PQ_RSA_FAULT_DETECTED` is raised internally and the result is withheld).

## 9.2 Convenience Wrapper

```vetra
$class: "RsaPssOaep" {
    $fn:"sign_pss_sha256"(&$buf[u8] pkcs8_der, &$buf[u8] msg) -> Result[$buf[u8], PqProtoError]; # Verifies signature after CRT to prevent Bellcore faults
    $fn:"sign_pss_sha384"(&$buf[u8] pkcs8_der, &$buf[u8] msg) -> Result[$buf[u8], PqProtoError];
    $fn:"sign_pss_sha512"(&$buf[u8] pkcs8_der, &$buf[u8] msg) -> Result[$buf[u8], PqProtoError];
    $fn:"verify_pss_sha256"(&$buf[u8] spki_der, &$buf[u8] msg, &$buf[u8] sig) -> bool;
    $fn:"encrypt_oaep_sha256"(&$buf[u8] spki_der, &$buf[u8] plaintext, &$buf[u8] label) -> Result[$buf[u8], PqProtoError];
    $fn:"decrypt_oaep_sha256"[$const_time](&$buf[u8] pkcs8_der, &$buf[u8] ciphertext, &$buf[u8] label) -> Result[Zeroizing[$buf[u8]], PqProtoError];
}
```

## 9.3 PyCA-Compatible Padding, Numbers and Key Classes

> Exhaustive PyCA `cryptography.hazmat.primitives.asymmetric.{rsa, padding, types}` surface, layered atop [`$std::ssl`](std-crypto-secure-transport-library.md) and [`$std::openssl`](std-crypto-secure-transport-library.md). For complete X.509 certificates, CRLs, CSRs, OCSP, PKCS#12/PKCS#7 and RFC 5280 trust verification, see [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md).

```vetra
# ==========================================
# A. PyCA Asymmetric Padding & Key Unions (asymmetric.padding / types)
# ==========================================
$trait: AsymmetricPadding {
    $fn:"name"() -> str;
}

$cls: "PKCS1v15" $impl AsymmetricPadding {
    $static $method: "new"() -> PKCS1v15;
    $mtd:"name"() -> str { $ret "EMSA-PKCS1-v1_5"; }
}

$cls: "MGF1" {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> MGF1;
    $mtd:"algorithm"() -> &dyn HashAlgorithm;
}

$cls: "PSS" $impl AsymmetricPadding {
    usize MAX_LENGTH <- 0xffffffffusize;
    usize AUTO       <- 0xfffffffeusize;
    usize DIGEST_LENGTH <- 0xfffffffdusize;
    $static $method: "new"(&MGF1 mgf, usize salt_length) -> PSS;
    $mtd:"name"() -> str { $ret "EMSA-PSS"; }
    $mtd:"mgf"() -> &MGF1;
    $mtd:"salt_length"() -> usize;
}

$cls: "OAEP" $impl AsymmetricPadding {
    $static $method: "new"(&MGF1 mgf, &dyn HashAlgorithm algorithm, Option[Vec[u8]] label <- None) -> OAEP;
    $mtd:"name"() -> str { $ret "EME-OAEP"; }
    $mtd:"algorithm"() -> &dyn HashAlgorithm;
    $mtd:"label"() -> Option[Vec[u8]];
}

$fn:"calculate_max_pss_salt_length"(&RSAPublicKey key, &dyn HashAlgorithm hash_algorithm) -> usize;

$enum: PrivateKeyTypes { DHPrivateKey, ED25519PrivateKey, ED448PrivateKey, RSAPrivateKey, DSAPrivateKey, ECPrivateKey, X25519PrivateKey, X448PrivateKey }
$enum: PublicKeyTypes  { DHPublicKey, ED25519PublicKey, ED448PublicKey, RSAPublicKey, DSAPublicKey, ECPublicKey, X25519PublicKey, X448PublicKey }
```

```vetra
# ==========================================
# B. PyCA Complete RSA (asymmetric.rsa)
# ==========================================
$cls: "RSAPublicNumbers" {
    $static $method: "new"(Vec[u8] e, Vec[u8] n) -> Result[RSAPublicNumbers, InvalidKey];
    $mtd:"public_key"() -> RSAPublicKey;
}

$cls: "RSAPrivateNumbers" {
    $static $method: "new"(Vec[u8] p, Vec[u8] q, Vec[u8] d, Vec[u8] dmp1, Vec[u8] dmq1, Vec[u8] iqmp, &RSAPublicNumbers public_numbers) -> Result[RSAPrivateNumbers, InvalidKey];
    $mtd:"private_key"() -> RSAPrivateKey;
}

$cls: "RSAPublicKey" {
    $mtd:"key_size"() -> usize;
    $mtd:"encrypt"(&$buf[u8] plaintext, &dyn AsymmetricPadding padding) -> Result[Vec[u8], InvalidKey];
    $mtd:"verify"(&$buf[u8] signature, &$buf[u8] data, &dyn AsymmetricPadding padding, &dyn HashAlgorithm algorithm) -> Result[void, InvalidSignature];
    $mtd:"recover_data_from_signature"(&$buf[u8] signature, &dyn AsymmetricPadding padding, Option[&dyn HashAlgorithm] algorithm) -> Result[Vec[u8], InvalidSignature];
    $mtd:"public_numbers"() -> RSAPublicNumbers;
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
}

$cls: "RSAPrivateKey" {
    $mtd:"key_size"() -> usize;
    $mtd:"public_key"() -> RSAPublicKey;
    $mtd:"decrypt"[$const_time](&$buf[u8] ciphertext, &dyn AsymmetricPadding padding) -> Result[Vec[u8], InvalidKey];
    $mtd:"sign"[$const_time](&$buf[u8] data, &dyn AsymmetricPadding padding, &dyn HashAlgorithm algorithm) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_numbers"() -> RSAPrivateNumbers;
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
}

$fn:"rsa_generate_private_key"(u32 public_exponent <- 65537u32, u32 key_size <- 2048u32) -> Result[RSAPrivateKey, InvalidKey];
$fn:"rsa_crt_iqmp"(Vec[u8] p, Vec[u8] q) -> Vec[u8];
$fn:"rsa_crt_dmp1"(Vec[u8] private_exponent, Vec[u8] p) -> Vec[u8];
$fn:"rsa_crt_dmq1"(Vec[u8] private_exponent, Vec[u8] q) -> Vec[u8];
$fn:"rsa_recover_prime_factors"(Vec[u8] n, Vec[u8] e, Vec[u8] d) -> Result[(Vec[u8], Vec[u8]), InvalidKey];
$fn:"rsa_recover_private_exponent"(Vec[u8] e, Vec[u8] p, Vec[u8] q) -> Vec[u8];
```

## 9.4 Worked Example: RSA-OAEP Key Wrap and PSS Signature with Fault Check

```vetra
$fn:"rsa_wrap_and_sign"(&$buf[u8] spki_der, &$buf[u8] pkcs8_der, &$buf[u8] aes_key) -> Result[($buf[u8], $buf[u8]), PqProtoError] {
    # wrap a 32-byte AES key to the recipient, then sign the wrapped blob (encrypt-then-sign)
    $var: $buf[u8] wrapped <- RsaPssOaep::encrypt_oaep_sha256(spki_der, aes_key, b"vetra-keywrap-v1")?;
    $var: $buf[u8] sig <- RsaPssOaep::sign_pss_sha256(pkcs8_der, &wrapped)?;   # CRT result re-verified internally
    $ret (wrapped, sig);
}
```

---

# 10. DSA (LEGACY, VERIFICATION-FIRST)

FIPS 186-5 (Feb 2023) removed DSA signature *generation* and keeps only verification of legacy signatures; Vetra therefore marks `DSAPrivateKey::sign` and parameter generation `$unsafe_legacy` (default builds fail them with `InvalidKey`), while `DSAPublicKey::verify` stays always available for old certificates and archives. Approved sizes `(L, N)`: (1024,160) verify-only, (2048,224), (2048,256), (3072,256). The nonce `k` is derived deterministically (RFC 6979) mixed with fresh randomness so a weak RNG cannot leak `x`.

```vetra
# ==========================================
# C. PyCA Complete DSA (asymmetric.dsa)
# ==========================================
$cls: "DSAParameterNumbers" {
    $static $method: "new"(Vec[u8] p, Vec[u8] q, Vec[u8] g) -> DSAParameterNumbers;
    $mtd:"parameters"() -> DSAParameters;
}

$cls: "DSAPublicNumbers" {
    $static $method: "new"(Vec[u8] y, &DSAParameterNumbers parameter_numbers) -> DSAPublicNumbers;
    $mtd:"public_key"() -> DSAPublicKey;
}

$cls: "DSAPrivateNumbers" {
    $static $method: "new"(Vec[u8] x, &DSAPublicNumbers public_numbers) -> DSAPrivateNumbers;
    $mtd:"private_key"() -> DSAPrivateKey;
}

$cls: "DSAParameters" {
    $mtd:"generate_private_key"() -> DSAPrivateKey;
    $mtd:"parameter_numbers"() -> DSAParameterNumbers;
}

$cls: "DSAPublicKey" {
    $mtd:"key_size"() -> usize;
    $mtd:"parameters"() -> DSAParameters;
    $mtd:"public_numbers"() -> DSAPublicNumbers;
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"verify"(&$buf[u8] signature, &$buf[u8] data, &dyn HashAlgorithm algorithm) -> Result[void, InvalidSignature];
}

$cls: "DSAPrivateKey" {
    $mtd:"key_size"() -> usize;
    $mtd:"public_key"() -> DSAPublicKey;
    $mtd:"parameters"() -> DSAParameters;
    $mtd:"sign"[$const_time](&$buf[u8] data, &dyn HashAlgorithm algorithm) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_numbers"() -> DSAPrivateNumbers;
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
}

$fn:"dsa_generate_parameters"(u32 key_size) -> Result[DSAParameters, InvalidKey];
$fn:"dsa_generate_private_key"(u32 key_size) -> Result[DSAPrivateKey, InvalidKey];
```

---

# 11. ASN.1 DER/PEM & X.509 ENTRY POINTS (`$std::crypto::pki`)

The full ASN.1 codec, certificate/CRL/CSR/OCSP/CT/PKCS#7/#12 surfaces and RFC 5280 path validation live in [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md). This section defines only the thin one-shot helpers used by the protocol layers below. PQ keys in certificates follow the IETF LAMPS profiles: ML-KEM / ML-DSA / SLH-DSA `SubjectPublicKeyInfo` carry the raw FIPS public-key bytes under the OIDs listed in sections 3-5 (no parameters field); private keys are PKCS#8 `OneAsymmetricKey` carrying the seed, the expanded key, or both (`PqPrivateFormat`; `Seed` is the default).

```vetra
$struct: X509CertSpec {
    string common_name;
    $list[string] san_dns_names;
    $list[string] san_ip_addrs;
    bool is_ca;
    u32 validity_days;
}

$enum: PqPrivateFormat { Seed, Expanded, Both }

$class: "X509CertTool" {
    $fn:"create_self_signed_ed25519"(X509CertSpec spec) -> Result[(string, Zeroizing[string]), PqProtoError]; # (cert_pem, key_pem)
    $fn:"create_self_signed_mldsa"(X509CertSpec spec, MlDsaLevel level, PqPrivateFormat fmt, &mut OsCsprng rng) -> Result[(string, Zeroizing[string]), PqProtoError];
    $fn:"verify_chain"(string leaf_pem, $list[string] intermediates_pem, string trust_root_pem, string dns_hostname, u64 now_unix) -> Result[$void, PqProtoError];
    $fn:"verify_ocsp_staple"(&$buf[u8] ocsp_der, string issuer_pem, u64 now_unix) -> Result[$void, PqProtoError];
}
```

Errors from the deep PKI layer surface as `X509VerificationError` when the PKI library is called directly; the one-shot helpers above fold them into `ERR_PQ_PKI_FAILURE` (the original cause is attached to the diagnostic).

---

# 12. NOISE PROTOCOL FRAMEWORK - `NoiseHandshake`

## 12.1 Model (Noise revision 34)

A protocol name has the form `Noise_<PATTERN>[<modifiers>]_<DH>_<CIPHER>_<HASH>`, e.g. `Noise_XX_25519_ChaChaPoly_SHA256`. Initial state: `h = name` zero-padded to `HASHLEN` if `len(name) <= HASHLEN` (the example name is 31 bytes, so `h = name || 0x00`), otherwise `h = HASH(name)`; `ck = h`; `MixHash(prologue)`; then `MixHash` of the pre-message public keys. Message tokens: `e` (send ephemeral, `MixHash`), `s` (send static, encrypted once a key exists), `ee es se ss` (DH then `MixKey`), `psk` (`MixKeyAndHash`). `Split()` yields two `CipherState`s via `HKDF(ck, "", 2)`. Maximum Noise message: **65535 bytes**. Cipher nonce: ChaChaPoly = 32 zero bits `||` 64-bit **little-endian** counter; AESGCM = 32 zero bits `||` 64-bit **big-endian** counter; counter value `2^64 - 1` is reserved for `Rekey` (`ERR_PQ_NOISE_NONCE_EXHAUSTED` when `encrypt` reaches it).

Suites: DH {`25519`, `448`}, ciphers {`ChaChaPoly`, `AESGCM`}, hashes {`SHA256`, `SHA512`, `BLAKE2s`, `BLAKE2b`}. WireGuard is `Noise_IKpsk2_25519_ChaChaPoly_BLAKE2s` (the name is 36 bytes, longer than 32, so `h = BLAKE2s(name)`).

## 12.2 Fundamental Patterns (all 15)

| Pattern | Messages (token sequence) | Static-key knowledge | Identity hiding |
| :--- | :--- | :--- | :--- |
| `N` | `<- s ... -> e, es` | responder static known to initiator | initiator anonymous |
| `K` | `-> s <- s ... -> e, es, ss` | both known | - |
| `X` | `<- s ... -> e, es, s, ss` | responder known; initiator sent encrypted | initiator hidden from passive observer |
| `NN` | `-> e <- e, ee` | none (unauthenticated) | - |
| `NK` | `<- s ... -> e, es <- e, ee` | responder known | - |
| `NX` | `-> e <- e, ee, s, es` | responder sent encrypted | responder hidden from passive observer |
| `XN` | `-> e <- e, ee -> s, se` | none initially | initiator hidden |
| `XK` | `<- s ... -> e, es <- e, ee -> s, se` | responder known | initiator hidden |
| `XX` | `-> e <- e, ee, s, es -> s, se` | none | both hidden |
| `KN` | `-> s ... -> e <- e, ee, se` | initiator known to responder | - |
| `KK` | `-> s <- s ... -> e, es, ss <- e, ee, se` | both known | - |
| `KX` | `-> s ... -> e <- e, ee, se, s, es` | initiator known | responder hidden |
| `IN` | `-> e, s <- e, ee, se` | none | initiator static sent immediately |
| `IK` | `<- s ... -> e, es, s, ss <- e, ee, se` | responder known | initiator static sent in first message |
| `IX` | `-> e, s <- e, ee, se, s, es` | none | immediate |

`...` separates pre-messages from the handshake. Deferred variants (`NK1`, `X1N`, `XK1`, `XX1`, ...) and PSK modifiers (`psk0`..`pskN`, placement by message index) are expressed through `NoiseParams::modifiers`; each `psk` token consumes one 32-byte PSK.

## 12.3 API

```vetra
$enum: NoisePattern { XX_25519_ChaChaPoly_Sha256, IK_25519_ChaChaPoly_Sha256, NK_25519_AesGcm_Sha256 }   # presets
$enum: NoiseBase { N, K, X, NN, NK, NX, XN, XK, XX, KN, KK, KX, IN, IK, IX }
$enum: NoiseDh { X25519, X448 }
$enum: NoiseCipher { ChaChaPoly, AesGcm }
$enum: NoiseHash { Sha256, Sha512, Blake2s, Blake2b }

$struct: NoiseParams {
    NoiseBase base;
    $list[string] modifiers;     # e.g. ["psk0"], ["psk2"], ["fallback"]
    NoiseDh dh; NoiseCipher cipher; NoiseHash hash;
}

$class: "NoiseParamsOps" {
    $static $fn:"parse"(string name) -> Result[NoiseParams, PqProtoError];     # "Noise_XXpsk3_25519_ChaChaPoly_BLAKE2s"
    $static $fn:"from_preset"(NoisePattern p) -> NoiseParams;
    $static $fn:"name"(&NoiseParams p) -> string;
}

$class: "NoiseHandshake" {
    $static $fn:"initiator"(NoisePattern pattern, &$buf[u8] s_priv, &$buf[u8] rs_pub) -> NoiseHandshake;
    $static $fn:"responder"(NoisePattern pattern, &$buf[u8] s_priv) -> NoiseHandshake;
    $static $fn:"new"(&NoiseParams params, bool is_initiator, &$buf[u8] prologue, Option[&$buf[u8]] s_priv, Option[&$buf[u8]] e_priv, Option[&$buf[u8]] rs_pub, Option[&$buf[u8]] re_pub, $list[$buf[u8]] psks, &mut OsCsprng rng) -> Result[NoiseHandshake, PqProtoError];   # e_priv injection for $kat only
    $fn:"write_message"(&$buf[u8] payload) -> Result[$buf[u8], PqProtoError];
    $fn:"read_message"(&$buf[u8] msg) -> Result[$buf[u8], PqProtoError];
    $fn:"is_finished"() -> bool;
    $fn:"handshake_hash"() -> $buf[u8];                      # channel-binding value h
    $fn:"remote_static"() -> Option[$buf[u8]];
    $fn:"into_transport"() -> Result[(CipherState, CipherState), PqProtoError]; # (send_cs, recv_cs)
}

$class: "CipherState" {
    $fn:"encrypt_with_ad"(&$buf[u8] ad, &$buf[u8] pt) -> Result[$buf[u8], PqProtoError];
    $fn:"decrypt_with_ad"(&$buf[u8] ad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], PqProtoError];   # nonce advances only on success
    $fn:"rekey"() -> void;                               # k = ENCRYPT(k, 2^64-1, "", zeros(32))[0:32]
    $fn:"set_nonce"(u64 n) -> void;                    # out-of-order transports (datagrams)
    $fn:"nonce"() -> u64;
}
```

Worked example (XX handshake in-process; both sides are `COMPUTE`, the transport shuttles the three messages):

```vetra
$fn:"noise_xx_demo"(&$buf[u8] a_static, &$buf[u8] b_static) -> Result[bool, PqProtoError] {
    $var: NoiseHandshake a <- NoiseHandshake::initiator(NoisePattern::XX_25519_ChaChaPoly_Sha256, a_static, &b"");
    $var: NoiseHandshake b <- NoiseHandshake::responder(NoisePattern::XX_25519_ChaChaPoly_Sha256, b_static);
    $var: $buf[u8] m1 <- a.write_message(b"")?;          # -> e
    b.read_message(&m1)?;
    $var: $buf[u8] m2 <- b.write_message(b"")?;          # <- e, ee, s, es
    a.read_message(&m2)?;
    $var: $buf[u8] m3 <- a.write_message(b"")?;          # -> s, se
    b.read_message(&m3)?;
    $var: (CipherState a_send, CipherState a_recv) <-- a.into_transport()?;
    $var: (CipherState b_send, CipherState b_recv) <-- b.into_transport()?;
    $var: $buf[u8] ct <- a_send.encrypt_with_ad(b"", b"ping")?;
    $var: Zeroizing[$buf[u8]] pt <- b_recv.decrypt_with_ad(b"", &ct)?;
    $ret pt.borrow() == b"ping";
}
```

Rules: a DH output of all zeros (low-order peer key) aborts with `ERR_PQ_SMALL_ORDER_POINT`; after any failed `read_message` the handshake is poisoned (`ERR_PQ_NOISE_STATE` thereafter) because Noise states are not recoverable; `into_transport` before `is_finished()` returns `ERR_PQ_NOISE_STATE`; `handshake_hash` is the unique channel-binding value. Post-quantum Noise (hybrid `e`/`ee` tokens with ML-KEM encaps/decaps, "pqNoise") is research-stage and **not provided** (gap R2-B-04).

---

# 13. SIGNAL X3DH / PQXDH, DOUBLE RATCHET, SPQR - `DoubleRatchetSession`

## 13.1 X3DH and PQXDH

X3DH: Alice fetches Bob's identity key `IK_B`, signed prekey `SPK_B` (signature by `IK_B`, XEdDSA) and optionally one-time prekey `OPK_B`; she generates ephemeral `EK_A` and computes `DH1 = DH(IK_A, SPK_B)`, `DH2 = DH(EK_A, IK_B)`, `DH3 = DH(EK_A, SPK_B)`, optional `DH4 = DH(EK_A, OPK_B)`; `SK = HKDF(F || DH1 || DH2 || DH3 [|| DH4])` with `F = 0xFF * 32` (X25519), salt = 32 zero bytes, info = application string. Associated data `AD = Encode(IK_A) || Encode(IK_B)`. **PQXDH** adds a KEM: Bob publishes a signed last-resort/one-time KEM prekey; Alice encapsulates, appends the KEM secret `SS` to the HKDF input (`F || DH1 || DH2 || DH3 [|| DH4] || SS`) and sends the KEM ciphertext in her initial message. The deployed protocol uses a Kyber-1024-class KEM; Vetra's default is `MlKem1024` (`PqxdhConfig::kem_level`).

## 13.2 Double Ratchet

- `KDF_RK(rk, dh_out)`: HKDF-SHA-256, salt = `rk`, ikm = `dh_out`, 64-byte output split into the new root key and chain key. `KDF_CK(ck)`: message key = `HMAC-SHA-256(ck, 0x01)`, next chain key = `HMAC-SHA-256(ck, 0x02)`.
- Message keys expand with HKDF (zero salt, info = app string) to an AEAD key and nonce/IV; header = `(dh_pk, PN, N)`; the AEAD associated data is `session_ad || header`.
- Out-of-order tolerance: when `N - Nr > MAX_SKIP` the session returns `ERR_PQ_RATCHET_SKIP_EXCEEDED`; otherwise the skipped message keys are cached (bounded, oldest evicted). A message whose `(dh_pk, N)` was already consumed returns `ERR_PQ_RATCHET_REPLAY`. Decryption is **atomic**: state is committed only after the AEAD tag verifies (`ratchet_decrypt` works on a copy-on-write snapshot), so a forged message never advances a chain.

## 13.3 SPQR / PQ Ratchet States

The post-quantum extension (Sparse Post-Quantum Ratchet) periodically runs an ML-KEM encapsulation inside the ratchet and mixes the shared secret into the root key, giving post-quantum post-compromise security while a classical DH ratchet continues per message. Vetra models the epoch machinery with `$state_dr_pq_kem_rekey` (epoch counter + ratchet ciphertext) and the failure sink `$state_dr_tamper_rejected`.

```vetra
$struct: $state_dr_init          { $buf[u8, 32]: root_key; }
$struct: $state_dr_send_ratchet  { u32 msg_num_ns; $buf[u8, 32]: send_chain_key; }
$struct: $state_dr_recv_ratchet  { u32 msg_num_nr; $buf[u8, 32]: recv_chain_key; u32 skipped_keys_cached; }
$struct: $state_dr_dh_step       { $buf[u8, 32]: peer_ephemeral_pk; }

$struct: $state_dr_pq_kem_rekey {
    u32 pq_epoch;
    $buf[u8, 1088]: mlkem768_ratchet_ct;
}

$struct: $state_dr_tamper_rejected {
    u32 failed_message_num;
    string error_reason;
}

$stmac: ($name <- "double_ratchet_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_dr_init, $struct:$state_dr_send_ratchet,
        $struct:$state_dr_recv_ratchet, $struct:$state_dr_dh_step,
        $struct:$state_dr_pq_kem_rekey, $struct:$state_dr_tamper_rejected
    ];
    $init: $struct:$state_dr_init;
    $transition: (from: $state_dr_init,         to: $state_dr_send_ratchet, on: x3dh_completed);
    $transition: (from: $state_dr_send_ratchet, to: $state_dr_dh_step,      on: new_peer_dh_key);
    $transition: (from: $state_dr_dh_step,      to: $state_dr_recv_ratchet, on: kdf_rk_updated);
    $transition: (from: $state_dr_recv_ratchet, to: $state_dr_send_ratchet, on: local_reply);
    $transition: (from: $state_dr_recv_ratchet, to: $state_dr_pq_kem_rekey, on: pq_epoch_boundary);
    $transition: (from: $state_dr_pq_kem_rekey, to: $state_dr_send_ratchet, on: pq_secret_mixed);
    $transition: (from: $state_dr_recv_ratchet, to: $state_dr_tamper_rejected, on: aead_tag_failure);
    $transition: (from: $state_dr_tamper_rejected, to: $state_dr_recv_ratchet, on: state_rolled_back);
}

$struct: PqxdhConfig { MlKemLevel kem_level; u32 max_skip; u32 pq_epoch_messages; }

$class: "DoubleRatchetSession" {
    $static $fn:"init_alice_x3dh"(&$buf[u8, 32] shared_sk, &$buf[u8, 32] bob_ratchet_pk) -> DoubleRatchetSession;
    $static $fn:"init_bob_x3dh"(&$buf[u8, 32] shared_sk, &$buf[u8, 32] bob_ratchet_sk, &$buf[u8, 32] bob_ratchet_pk) -> DoubleRatchetSession;
    $static $fn:"x3dh_initiate"(&$buf[u8, 32] ik_a_sk, &$buf[u8, 32] ik_b_pk, &$buf[u8, 32] spk_b_pk, &$buf[u8] spk_b_sig, Option[&$buf[u8, 32]] opk_b_pk, &mut OsCsprng rng) -> Result[(Zeroizing[$buf[u8, 32]], $buf[u8, 32], $buf[u8, 64]), PqProtoError];   # (SK, EK_A pub, AD)
    $static $fn:"pqxdh_initiate"(&PqxdhConfig cfg, &$buf[u8, 32] ik_a_sk, &$buf[u8, 32] ik_b_pk, &$buf[u8, 32] spk_b_pk, &$buf[u8] spk_b_sig, Option[&$buf[u8, 32]] opk_b_pk, &$buf[u8] pqpk_b, &$buf[u8] pqpk_b_sig, &mut OsCsprng rng) -> Result[(Zeroizing[$buf[u8, 32]], $buf[u8], $buf[u8]), PqProtoError];   # (SK, initial-message blob incl. KEM ct, AD)
    $fn:"ratchet_encrypt"(&$buf[u8] plaintext, &$buf[u8] ad) -> Result[$buf[u8], PqProtoError];
    $fn:"ratchet_decrypt"(&$buf[u8] msg_wire, &$buf[u8] ad) -> Result[Zeroizing[$buf[u8]], PqProtoError];
    $fn:"skipped_key_count"() -> u32;
    $fn:"pq_epoch"() -> u32;
    $fn:"serialize"() -> Zeroizing[$buf[u8]];               # contains all chain keys; encrypting at rest is the caller's job
}
```

Worked example (two-party round trip after an agreed `SK`):

```vetra
$fn:"dr_roundtrip"(&$buf[u8, 32] sk, &$buf[u8, 32] bob_sk, &$buf[u8, 32] bob_pk) -> Result[bool, PqProtoError] {
    $var: DoubleRatchetSession alice <- DoubleRatchetSession::init_alice_x3dh(sk, bob_pk);
    $var: DoubleRatchetSession bob   <- DoubleRatchetSession::init_bob_x3dh(sk, bob_sk, bob_pk);
    $var: $buf[u8] w1 <- alice.ratchet_encrypt(b"hello", b"ad")?;
    $var: Zeroizing[$buf[u8]] p1 <- bob.ratchet_decrypt(&w1, b"ad")?;
    $var: $buf[u8] w2 <- bob.ratchet_encrypt(b"hi", b"ad")?;                 # triggers a DH ratchet step on both sides
    $var: Zeroizing[$buf[u8]] p2 <- alice.ratchet_decrypt(&w2, b"ad")?;
    $ret p1.borrow() == b"hello" && p2.borrow() == b"hi";
}
```

---

# 14. TLS 1.3 HANDSHAKE FSMs, KEY SCHEDULE & PQ HYBRID GROUPS - `Tls13Session`

The record/handshake engine ships in [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md); this module owns the **crypto-visible** state machines and the PQ hybrid group negotiation.

## 14.1 Key Schedule (RFC 8446 section 7.1)

`Early = Extract(0, PSK | 0)`; `Handshake = Extract(Derive-Secret(Early, "derived", ""), (EC)DHE)`; `Master = Extract(Derive-Secret(Handshake, "derived", ""), 0)`. `Derive-Secret(S, L, M) = HKDF-Expand-Label(S, L, Hash(M), Hash.length)`; `HKDF-Expand-Label` uses the label prefix `"tls13 "`. Labels: `"c hs traffic"`, `"s hs traffic"` (over ClientHello..ServerHello), `"c ap traffic"`, `"s ap traffic"`, `"exp master"` (over ClientHello..server Finished), `"res master"` (over ClientHello..client Finished), `"traffic upd"` for `key_update`; finished key = `HKDF-Expand-Label(base, "finished", "", Hash.length)`. With a hybrid group the "(EC)DHE" input is the concatenated hybrid secret from section 7 (64 B for `X25519MlKem768`).

Cipher suites: `TLS_AES_128_GCM_SHA256 = 0x1301`, `TLS_AES_256_GCM_SHA384 = 0x1302`, `TLS_CHACHA20_POLY1305_SHA256 = 0x1303`, `TLS_AES_128_CCM_SHA256 = 0x1304`, `TLS_AES_128_CCM_8_SHA256 = 0x1305` (CCM_8 disabled by default). Groups: `secp256r1 = 0x0017`, `secp384r1 = 0x0018`, `secp521r1 = 0x0019`, `x25519 = 0x001D`, `x448 = 0x001E`, plus the hybrids of section 7. Record limits: plaintext at most 2^14 bytes, ciphertext at most 2^14 + 256; AES-GCM key-use limit 2^24.5 full-size records before `key_update` (RFC 8446 section 5.5); per-record nonce = `static_iv XOR seq` (64-bit sequence number left-padded to the IV length).

PQ practicality: the hybrid ClientHello key share is 1216 B (`X25519MlKem768`), so the ClientHello exceeds a typical 1500-byte MTU once extensions are added: over TCP it spans two segments (middlebox ossification risk, mitigated by `PqHybridMode::Lazy`, which sends a classical share first and the hybrid share only after a `HelloRetryRequest`), and over QUIC it spans two Initial packets (RFC 9001 permits this).

## 14.2 Coarse Session FSM and Full RFC 8446 Client FSM

```vetra
$struct: $state_tls13_start             { $id: 10; $name: "TLS13_START"; }
$struct: $state_tls13_client_hello      { $id: 11; $name: "TLS13_CLIENT_HELLO_SENT"; }
$struct: $state_tls13_server_verified   { $id: 12; $name: "TLS13_SERVER_CERT_VERIFIED"; }
$struct: $state_tls13_connected         { $id: 13; $name: "TLS13_APPLICATION_TRAFFIC"; }
$struct: $state_tls13_closed            { $id: 14; $name: "TLS13_CLOSE_NOTIFY"; }

$stmac: ($name <- "crypto_tls13_fsm"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_tls13_start, $struct:$state_tls13_client_hello,
        $struct:$state_tls13_server_verified, $struct:$state_tls13_connected, $struct:$state_tls13_closed
    ];
    $init: $struct:$state_tls13_start;
    $transition: (from: $state_tls13_start,           to: $state_tls13_client_hello,    on: send_x25519_mlkem768_share);
    $transition: (from: $state_tls13_client_hello,    to: $state_tls13_server_verified, on: x509_server_verifier_ok);
    $transition: (from: $state_tls13_server_verified, to: $state_tls13_connected,       on: hkdf_derive_app_traffic_keys);
    $transition: (from: $state_tls13_connected,       to: $state_tls13_closed,          on: send_close_notify);
}

# RFC 8446 Appendix A.1 client states (the exact message-ordering FSM)
$struct: $state_t13c_wait_sh      { $id: 20; $name: "WAIT_SH"; }          # ServerHello or HelloRetryRequest
$struct: $state_t13c_wait_ee      { $id: 21; $name: "WAIT_EE"; }          # EncryptedExtensions
$struct: $state_t13c_wait_cert_cr { $id: 22; $name: "WAIT_CERT_CR"; }     # Certificate or CertificateRequest (or Finished for PSK)
$struct: $state_t13c_wait_cert    { $id: 23; $name: "WAIT_CERT"; }
$struct: $state_t13c_wait_cv      { $id: 24; $name: "WAIT_CV"; }          # CertificateVerify
$struct: $state_t13c_wait_fin     { $id: 25; $name: "WAIT_FINISHED"; }

$stmac: ($name <- "crypto_tls13_client_fsm"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_tls13_start, $struct:$state_t13c_wait_sh, $struct:$state_t13c_wait_ee,
        $struct:$state_t13c_wait_cert_cr, $struct:$state_t13c_wait_cert, $struct:$state_t13c_wait_cv,
        $struct:$state_t13c_wait_fin, $struct:$state_tls13_connected, $struct:$state_tls13_closed
    ];
    $init: $struct:$state_tls13_start;
    $transition: (from: $state_tls13_start,       to: $state_t13c_wait_sh,      on: client_hello_sent);
    $transition: (from: $state_t13c_wait_sh,      to: $state_t13c_wait_sh,      on: hello_retry_request);       # at most one HRR
    $transition: (from: $state_t13c_wait_sh,      to: $state_t13c_wait_ee,      on: server_hello_rcvd);
    $transition: (from: $state_t13c_wait_ee,      to: $state_t13c_wait_cert_cr, on: encrypted_extensions_rcvd);
    $transition: (from: $state_t13c_wait_cert_cr, to: $state_t13c_wait_cert,    on: certificate_request_rcvd);
    $transition: (from: $state_t13c_wait_cert_cr, to: $state_t13c_wait_cv,      on: certificate_rcvd);
    $transition: (from: $state_t13c_wait_cert,    to: $state_t13c_wait_cv,      on: certificate_rcvd);
    $transition: (from: $state_t13c_wait_cv,      to: $state_t13c_wait_fin,     on: certificate_verify_ok);
    $transition: (from: $state_t13c_wait_cert_cr, to: $state_t13c_wait_fin,     on: psk_resumption);
    $transition: (from: $state_t13c_wait_fin,     to: $state_tls13_connected,   on: server_finished_ok);
    $transition: (from: $state_tls13_connected,   to: $state_tls13_closed,      on: send_close_notify);
}
```

Any message outside the permitted order ends in an `unexpected_message` alert (10) and the session moves to `$state_tls13_closed`; a second `HelloRetryRequest`, a ServerHello selecting a group that was not offered, or a hybrid share that fails the ML-KEM modulus check yields `illegal_parameter` (47).

## 14.3 Session API

```vetra
$enum: PqHybridMode { Off, Eager, Lazy }     # Eager = hybrid share in the first ClientHello; Lazy = classical share first, hybrid after HRR

$cls: "Tls13Session" {
    $static $method: "connect_with_verifier"(&ServerVerifier verifier, str hostname, bool enable_pq_hybrid <- true) -> Result[Tls13Session, X509VerificationError];   # ASYNC internally
    $static $method: "connect_with_mode"(&ServerVerifier verifier, str hostname, PqHybridMode mode) -> $handle[Result[Tls13Session, X509VerificationError]];          # ASYNC
    $mtd:"encrypt_record"(&$buf[u8] plaintext) -> Vec[u8];
    $mtd:"decrypt_record"(&$buf[u8] ciphertext) -> Result[Vec[u8], InvalidTag];
    $mtd:"key_update"() -> void;
    $mtd:"negotiated_group"() -> u16;                       # e.g. 0x11EC
    $mtd:"exporter"(&$buf[u8] label, &$buf[u8] context, usize len) -> Zeroizing[$buf[u8]];   # RFC 8446 section 7.5 (RFC 5705)
}
```

---

# 15. AGE FILE ENCRYPTION - `AgeFileVault`

Format (C2SP age v1): header line `age-encryption.org/v1`, one stanza per recipient (`-> X25519 <b64 ephemeral share>` + wrapped 16-byte file key), `--- <b64 header MAC>`. X25519 stanza: shared secret from the ephemeral share and the recipient key; wrap key = `HKDF-SHA256(salt = share || recipient_pk, ikm = shared, info = "age-encryption.org/v1/X25519")`; the file key is wrapped with ChaCha20-Poly1305 under a zero nonce. Scrypt stanza: `-> scrypt <b64 salt16> <log2N>`, key = `scrypt(password, salt = "age-encryption.org/v1/scrypt" || salt16, N = 2^log2N, r = 8, p = 1)`; exactly one scrypt stanza and no other recipients; work factor capped by `max_work_factor` (default 22). Header MAC = `HMAC-SHA256(HKDF(file_key, salt = "", info = "header"), header-up-to-"---")`. Payload: 16-byte random nonce; payload key = `HKDF-SHA256(file_key, salt = nonce, info = "payload")`; **STREAM** with ChaCha20-Poly1305, 64 KiB plaintext chunks, 12-byte nonce = 11-byte big-endian counter plus a final-chunk flag byte (`0x01` on the last chunk). Recipients encode as bech32 `age1...`, identities as `AGE-SECRET-KEY-1...`. Post-quantum hybrid recipients (ML-KEM-768 + X25519 using an X-Wing-style combiner) are accepted through `recipient_x25519_or_pq_pks`; the exact stanza name and KDF labels of the hybrid recipient type are tracked as R2-B-02.

```vetra
$struct: AgeOptions { u32 max_work_factor; bool armor; }

$class: "AgeFileVault" {
    $static $fn:"encrypt_to_recipients"(&$list[string] recipient_x25519_or_pq_pks, &$buf[u8] pt) -> Result[$buf[u8], PqProtoError];
    $static $fn:"decrypt_with_identity"(&$buf[u8] identity_sk, &$buf[u8] ciphertext) -> Result[Zeroizing[$buf[u8]], PqProtoError];
    $static $fn:"encrypt_with_passphrase"(&$buf[u8] passphrase, u32 log2_n, &$buf[u8] pt) -> Result[$buf[u8], PqProtoError];
    $static $fn:"decrypt_with_passphrase"(&$buf[u8] passphrase, &AgeOptions opts, &$buf[u8] ciphertext) -> Result[Zeroizing[$buf[u8]], PqProtoError];
    $static $fn:"encrypt_stream_async"(&$list[string] recipients, &$buf[u8] src_far, &$buf[u8] dst_far) -> $handle[Result[u64, PqProtoError]];   # ASYNC, per-chunk
    $static $fn:"armor"(&$buf[u8] binary) -> string;             # PEM-like "-----BEGIN AGE ENCRYPTED FILE-----"
}
```

Rules: decryption tries each identity against each stanza and returns `ERR_PQ_AGE_NO_MATCHING_IDENTITY` if none unwraps; any header-MAC, chunk-tag or truncation failure (missing final-chunk flag) returns `ERR_PQ_AGE_PAYLOAD_INVALID` and releases no plaintext past the failing chunk (earlier verified chunks may already have been delivered in streaming mode, as in the reference tool); an empty payload still has one (empty) final chunk.

---

# 16. ERROR TAXONOMY (`PqProtoError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `PqProtoError` -> `@error_band("E7490..E7509")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start (absolute discriminants); band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is now fully allocated (20 of 20 codes); further variants require a band extension via the registry post-pass (gap R2-B-05). The first nine variants were previously spelled without the `ERR_PQ_` prefix (`InvalidParamSize`, ...); codes and meanings are unchanged, and the registry row in `error-handling-and-diagnostics.md` §8.12 (currently listing nine used codes) needs the controller's update to twenty.

```vetra
@error_band("E7490..E7509")
$enum: PqProtoError : u16 {
    ERR_PQ_INVALID_PARAM_SIZE          = 7490,   # ek/dk/ct/pk/sk/sig byte length mismatch for selected PQ level; also a wrong-order or legacy hybrid share
    ERR_PQ_CONTEXT_TOO_LONG            = 7491,   # ML-DSA / SLH-DSA context string > 255 bytes (FIPS 204/205 limit)
    ERR_PQ_IMPLICIT_REJECT             = 7492,   # ML-KEM ciphertext failed FO re-encryption check (diagnostic only: decapsulate returns the pseudorandom ss, never this error)
    ERR_PQ_RSA_KEY_TOO_SMALL           = 7493,   # RSA key_size < 2048 or public exponent < 65537 in default profile
    ERR_PQ_RSA_FAULT_DETECTED          = 7494,   # RSA-CRT verification caught fault injection (Bellcore defense)
    ERR_PQ_NOISE_STATE                 = 7495,   # write_message / read_message out of turn, post-handshake, or after a failed read (poisoned)
    ERR_PQ_RATCHET_SKIP_EXCEEDED       = 7496,   # Double Ratchet skipped-message-key gap > MAX_SKIP (default 1000)
    ERR_PQ_RATCHET_REPLAY              = 7497,   # Duplicate (dh_pk, msg_num) in Double Ratchet
    ERR_PQ_AGE_NO_MATCHING_IDENTITY    = 7498,   # None of the provided Age identities decrypted any stanza
    ERR_PQ_EK_MODULUS_CHECK            = 7499,   # ML-KEM encapsulation key failed the FIPS 203 modulus check (a coefficient >= q)
    ERR_PQ_DK_HASH_CHECK               = 7500,   # ML-KEM decapsulation key failed the embedded H(ek) hash check
    ERR_PQ_SMALL_ORDER_POINT           = 7501,   # X25519/Noise DH output all-zero (low-order peer key) in a hybrid or Noise step
    ERR_PQ_SIGN_LOOP_EXHAUSTED         = 7502,   # ML-DSA/Falcon rejection-sampling loop hit the cap (negligible probability)
    ERR_PQ_DETERMINISTIC_DISABLED      = 7503,   # *_internal / injected-randomness API used outside a $kat build
    ERR_PQ_HPKE_MODE_UNSUPPORTED       = 7504,   # Auth/AuthPSK requested with a PQ KEM (no AuthEncap)
    ERR_PQ_HPKE_SEQ_OVERFLOW           = 7505,   # HPKE/PqHpke sequence counter reached 2^(8*Nn) - 1
    ERR_PQ_HPKE_OPEN_FAILED            = 7506,   # HPKE AEAD open failed (tag mismatch); receiver sequence not advanced
    ERR_PQ_NOISE_NONCE_EXHAUSTED       = 7507,   # Noise CipherState nonce reached 2^64 - 1 (rekey required)
    ERR_PQ_AGE_PAYLOAD_INVALID         = 7508,   # age header MAC / chunk tag / truncation failure
    ERR_PQ_PKI_FAILURE                 = 7509    # folded X.509 / OCSP / chain error from a one-shot helper (cause attached)
}
```

---

# 17. EDGE CASES & NORMATIVE BEHAVIOURS

| Case | Required Behavior |
| :--- | :--- |
| `MlKem::decapsulate` with tampered `ciphertext` of correct length | Performs **implicit rejection** (FIPS 203 §7.3): returns pseudorandom `J(z ‖ ct)` in constant time; never leaks validity via timing or error |
| `MlKem::decapsulate` with wrong-length `ciphertext` or `dk` | `Err(ERR_PQ_INVALID_PARAM_SIZE)` before any secret-dependent work (lengths are public) |
| `MlKem::encapsulate` with `ek` whose coefficient >= 3329 | `Err(ERR_PQ_EK_MODULUS_CHECK)`; never encapsulates to a non-canonical key |
| `MlKem::dk_from_expanded` with corrupted embedded `H(ek)` | `Err(ERR_PQ_DK_HASH_CHECK)` (detects storage corruption and mix-and-match key attacks) |
| `MlDsa::sign` / `verify` with `context.len() > 255` | Returns `Err(ERR_PQ_CONTEXT_TOO_LONG)` / `false` before signing or verifying |
| `MlDsa::verify` of a pre-hash signature via pure `verify` (or the reverse) | `false` (domain byte `0x00` vs `0x01`) |
| `SlhDsa::verify` with a signature of the wrong length for the parameter set | `false`, no allocation proportional to the claimed length |
| Hybrid decapsulation where the X25519 output is all zeros | `Err(ERR_PQ_SMALL_ORDER_POINT)`; the ML-KEM part is still computed first so timing does not reveal which component failed |
| `RSAPrivateKey::decrypt` with PKCS#1 v1.5 (legacy) | Requires explicit opt-in; uses the implicit-rejection decryptor; OAEP is the default |
| `rsa_generate_private_key` with `key_size < 2048` | Rejected with `Err(InvalidKey)` / `ERR_PQ_RSA_KEY_TOO_SMALL` unless the `$unsafe_legacy` feature is enabled |
| `RSAPrivateKey::sign` when the CRT check fails | Result withheld, key marked `suspect`; subsequent signs use the non-CRT path |
| `NoiseHandshake::into_transport` called before handshake complete | Returns `Err(ERR_PQ_NOISE_STATE)` |
| `CipherState::decrypt_with_ad` tag failure | Nonce NOT advanced; caller may retry with another datagram order (`set_nonce`) |
| `DoubleRatchetSession::ratchet_decrypt` with out-of-order `msg_num` > `MAX_SKIP` | Returns `Err(ERR_PQ_RATCHET_SKIP_EXCEEDED)` to prevent DoS memory exhaustion |
| `Tls13Session` receives a second `HelloRetryRequest` | `illegal_parameter` alert, session closed |
| `AgeFileVault::decrypt_*` on a file lacking the final-chunk flag | `Err(ERR_PQ_AGE_PAYLOAD_INVALID)` (truncation attack) |
| Level below category 3 (`MlKem512`, `MlDsa44`) | Allowed (constrained devices) but logged via `$audit`; rejected when the `fips_only` / `require_cat3` policy is set |

---

# 18. SECURITY NOTES

- **Constant time**: `decapsulate`, ML-DSA `sign` (secret-dependent arithmetic), NTT, CBD sampling, RSA private ops and Noise/TLS AEAD are branch- and index-independent of secrets. ML-DSA/Falcon rejection loops leak the *number of attempts*, which FIPS 204 shows to be independent of the secret (public information). SLH-DSA is constant-time in the secret by construction (hash calls with public addresses).
- **KyberSlash class** (variable-time division in `Compress`/`Decompress`): the implementation uses fixed-point multiplication by magic constants instead of `/ q`; `$const_time` forbids `/` on secret-typed operands (see [`std-crypto-library.md`](std-crypto-library.md)) so a compiler cannot reintroduce a divide.
- **Fault attacks**: hedged ML-DSA (random `rnd`) is the default so deterministic fault differential analysis fails; RSA-CRT results are verified; ML-KEM re-encryption in `decapsulate` is itself a fault check.
- **Falcon**: sampling uses floating point, historically a timing/EM leakage source; `EmulatedFpr` avoids native FPU data dependence; do not enable `NativeFpr` on cores with variable-latency FP operations.
- **Key reuse across algorithms**: never share one X25519 key between Noise, TLS and X3DH; the library derives per-protocol keys.
- **Downgrade resistance**: `PqHybridMode::Lazy` and HRR never remove the hybrid group when the server advertised it; when policy `require_pq` is set, a TLS session whose negotiated group is not hybrid fails with a `handshake_failure` alert.
- **Harvest-now-decrypt-later**: confidentiality (KEM) migrates first (hybrid default); signatures (ML-DSA) matter for long-lived certificates and firmware images.
- **Zeroization**: ML-KEM `dk`, ML-DSA `sk`/`xi`, seeds `d||z`, intermediate `s`, `y`, `r`, Noise `ck`/`k`, ratchet chain keys are in `Zeroizing`; stack intermediates are cleared by `$secure_zero` (SYNC-GATE) on every exit path including error returns.
- **RSA**: PKCS#1 v1.5 decryption is vulnerable to Bleichenbacher/Marvin timing side channels; the implicit-rejection decryptor removes the distinguisher but OAEP remains the recommendation; RSA < 2048 bits and `e = 3` keys are rejected.

---

# 19. KNOWN-ANSWER VECTORS & CONFORMANCE CORPORA

Vectors small enough to state exactly (taken from the cited standards):

| Component | Input | Expected |
| :--- | :--- | :--- |
| SHA3-256 (`H` of ML-KEM) | `""` | `a7ffc6f8bf1ed76651c14756a061d662f580ff4de43b49fa82d80a4b80f8434a` |
| SHAKE256 (`J`, PRF), 32 B | `""` | `46b9dd2b0ba88d13233b3feb743eeb243fcd52ea62b81b82b50c27646ed5762f` |
| SHAKE128 (XOF), first 16 B | `""` | `7f9c2ba4e88f827d616045507605853e` |
| X25519 (RFC 7748 section 6.1) | Alice sk `77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a` | pk `8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a` |
| X25519 | Bob sk `5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb` | pk `de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f` |
| X25519 shared | Alice sk x Bob pk | `4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742` |
| HKDF-SHA256 (RFC 5869 A.1) | IKM `0x0b * 22`, salt `000102030405060708090a0b0c`, info `f0f1f2f3f4f5f6f7f8f9`, L = 42 | PRK `077709362c2e32df0ddc3f0dc47bba6390b6c73bb50f9c3122ec844ad7c2b3e5`; OKM `3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865` |
| Noise name padding | `Noise_XX_25519_ChaChaPoly_SHA256` (31 B) | initial `h = name || 0x00` (32 B) |

Structural KATs (derived from the parameter tables, asserted in `$test`): all sizes in sections 3-6; hybrid share lengths 1216/1120; X-Wing label `5c2e2f2f5e5c`.

Full-vector corpora to run as `$test` loops (byte strings too long to reproduce here): NIST ACVP-Server JSON for ML-KEM (`keyGen`, `encapDecap`), ML-DSA (`keyGen`, `sigGen`, `sigVer`) and SLH-DSA (all 12 sets); the `pq-crystals` and NIST PQC `KAT` repositories; Project Wycheproof `mlkem_*`, `mldsa_*`, `rsa_pss_*`, `rsa_oaep_*`, `x25519_*` sets (invalid-ciphertext, modulus-check and implicit-rejection groups); Noise `cacophony` and `snow` vector files; RFC 9180 appendix A (all modes); RFC 8448 (TLS 1.3 handshake traces); the age `CCTV/age` testkit; the published Signal X3DH/Double Ratchet traces.

---

# 20. TESTS & BENCHMARKS

```vetra
$test: "crypto_pq_mlkem_mldsa_smoke" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: ($buf[u8] ek, Zeroizing[$buf[u8]] dk) <-- MlKem::keygen(MlKemLevel::MlKem768, &mut rng)?;
    $var: ($buf[u8] ct, Zeroizing[$buf[u8, 32]] ss1) <-- MlKem::encapsulate(MlKemLevel::MlKem768, &ek, &mut rng)?;
    $var: Zeroizing[$buf[u8, 32]] ss2 <- MlKem::decapsulate(MlKemLevel::MlKem768, dk.borrow(), &ct)?;
    assert_true(constant_time_compare(ss1.borrow(), ss2.borrow()));
}

$test: "mlkem_sizes_and_implicit_rejection" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: MlKemParams p <- MlKem::params(MlKemLevel::MlKem768);
    assert_eq(p.ek_len, 1184u16); assert_eq(p.dk_len, 2400u16); assert_eq(p.ct_len, 1088u16);
    $var: ($buf[u8] ek, Zeroizing[$buf[u8]] dk) <-- MlKem::keygen(MlKemLevel::MlKem768, &mut rng)?;
    $var: ($buf[u8] ct, Zeroizing[$buf[u8, 32]] ss) <-- MlKem::encapsulate(MlKemLevel::MlKem768, &ek, &mut rng)?;
    $var: $buf[u8] bad <- ct.clone();
    bad[0] <- bad[0] ^ 0x01u8;
    $var: Zeroizing[$buf[u8, 32]] ss_bad <- MlKem::decapsulate(MlKemLevel::MlKem768, dk.borrow(), &bad)?;   # no error: implicit rejection
    assert_false(constant_time_compare(ss.borrow(), ss_bad.borrow()));
    assert_eq(MlKem::decapsulate(MlKemLevel::MlKem768, dk.borrow(), &ct[0..1087]).unwrap_err(), PqProtoError::ERR_PQ_INVALID_PARAM_SIZE);
}

$test: "mlkem_ek_modulus_check_rejects_noncanonical" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: ($buf[u8] ek, Zeroizing[$buf[u8]] dk) <-- MlKem::keygen(MlKemLevel::MlKem512, &mut rng)?;
    $var: $buf[u8] bad <- ek.clone();
    bad[0] <- 0xffu8; bad[1] <- 0x0fu8;                       # first 12-bit coefficient = 4095 >= 3329
    assert_eq(MlKem::check_ek(MlKemLevel::MlKem512, &bad).unwrap_err(), PqProtoError::ERR_PQ_EK_MODULUS_CHECK);
}

$test: "mldsa65_sign_verify_and_context_limit" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: ($buf[u8] pk, Zeroizing[$buf[u8]] sk) <-- MlDsa::keygen(MlDsaLevel::MlDsa65, &mut rng)?;
    $var: $buf[u8] sig <- MlDsa::sign(MlDsaLevel::MlDsa65, sk.borrow(), b"attestation", b"vetra-v1")?;
    assert_eq(sig.len(), 3309usize);
    assert_true(MlDsa::verify(MlDsaLevel::MlDsa65, &pk, b"attestation", b"vetra-v1", &sig));
    assert_false(MlDsa::verify(MlDsaLevel::MlDsa65, &pk, b"attestation", b"wrong-ctx", &sig));
    $var: $buf[u8] long_ctx <- $buf[u8]::zeros(256usize);
    assert_eq(MlDsa::sign(MlDsaLevel::MlDsa65, sk.borrow(), b"m", &long_ctx).unwrap_err(), PqProtoError::ERR_PQ_CONTEXT_TOO_LONG);
}

$test: "mldsa_deterministic_is_reproducible_hedged_is_not" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: ($buf[u8] pk, Zeroizing[$buf[u8]] sk) <-- MlDsa::keygen(MlDsaLevel::MlDsa44, &mut rng)?;
    $var: $buf[u8] d1 <- MlDsa::sign_with(MlDsaLevel::MlDsa44, sk.borrow(), b"m", b"", SignMode::Deterministic, &mut rng)?;
    $var: $buf[u8] d2 <- MlDsa::sign_with(MlDsaLevel::MlDsa44, sk.borrow(), b"m", b"", SignMode::Deterministic, &mut rng)?;
    $var: $buf[u8] h1 <- MlDsa::sign_with(MlDsaLevel::MlDsa44, sk.borrow(), b"m", b"", SignMode::Hedged, &mut rng)?;
    $var: $buf[u8] h2 <- MlDsa::sign_with(MlDsaLevel::MlDsa44, sk.borrow(), b"m", b"", SignMode::Hedged, &mut rng)?;
    assert_eq(d1, d2);
    assert_ne(h1, h2);
    assert_true(MlDsa::verify(MlDsaLevel::MlDsa44, &pk, b"m", b"", &h1));
}

$test: "slh_dsa_signature_sizes" {
    $var: (usize pk_len, usize sk_len, usize sig_len) <-- SlhDsa::sizes(SlhDsaParam::Sha2_128s);
    assert_eq(sig_len, 7856usize); assert_eq(pk_len, 32usize); assert_eq(sk_len, 64usize);
    assert_eq(SlhDsa::sizes(SlhDsaParam::Shake_256f).2, 49856usize);
    assert_eq(SlhDsa::sizes(SlhDsaParam::Sha2_192s).2, 16224usize);
}

$test: "hybrid_wire_lengths_and_order" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: (HybridPk pk, Zeroizing[HybridSk] sk) <-- X25519MlKem768::keygen(&mut rng)?;
    $var: $buf[u8, 1216] w <- X25519MlKem768::encode_client_share(&pk);
    assert_eq(w[0..1184], pk.mlkem768_ek[0..1184]);            # ML-KEM part first on the wire
    assert_eq(w[1184..1216], pk.x25519_pk[0..32]);
    $var: (HybridCt ct, Zeroizing[$buf[u8, 64]] ss) <-- X25519MlKem768::encapsulate(&pk, &mut rng)?;
    assert_eq(X25519MlKem768::encode_server_share(&ct).len(), 1120usize);
    assert_eq(ss.len(), 64usize);
}

$test: "noise_xx_roundtrip_and_early_transport" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: (Zeroizing[$buf[u8, 32]] a_sk, $buf[u8, 32] a_pk) <-- X25519::keygen(&mut rng);
    $var: (Zeroizing[$buf[u8, 32]] b_sk, $buf[u8, 32] b_pk) <-- X25519::keygen(&mut rng);
    assert_true(noise_xx_demo(a_sk.borrow(), b_sk.borrow())?);
    $var: NoiseHandshake early <- NoiseHandshake::initiator(NoisePattern::XX_25519_ChaChaPoly_Sha256, a_sk.borrow(), &b"");
    assert_eq(early.into_transport().unwrap_err(), PqProtoError::ERR_PQ_NOISE_STATE);
}

$test: "double_ratchet_out_of_order_and_replay" {
    $var: $buf[u8, 32] sk <- hex32("0101010101010101010101010101010101010101010101010101010101010101");
    $var: (Zeroizing[$buf[u8, 32]] bob_sk, $buf[u8, 32] bob_pk) <-- X25519::keygen(&mut OsCsprng {});
    $var: DoubleRatchetSession alice <- DoubleRatchetSession::init_alice_x3dh(&sk, &bob_pk);
    $var: DoubleRatchetSession bob   <- DoubleRatchetSession::init_bob_x3dh(&sk, bob_sk.borrow(), &bob_pk);
    $var: $buf[u8] m0 <- alice.ratchet_encrypt(b"0", b"")?;
    $var: $buf[u8] m1 <- alice.ratchet_encrypt(b"1", b"")?;
    bob.ratchet_decrypt(&m1, b"")?;                     # out of order: m1 first caches the key for m0
    assert_eq(bob.skipped_key_count(), 1u32);
    bob.ratchet_decrypt(&m0, b"")?;
    assert_eq(bob.ratchet_decrypt(&m0, b"").unwrap_err(), PqProtoError::ERR_PQ_RATCHET_REPLAY);
}

$test: "xwing_label_bytes" {
    assert_eq(XWing::label(), hex("5c2e2f2f5e5c"));       # ASCII "\.//^\"
}

$bench: "x25519_mlkem768_hybrid_encapsulate" {
    $var: (HybridPk pk, Zeroizing[HybridSk] sk) <-- X25519MlKem768::keygen(&mut OsCsprng {})?;
    $var: (HybridCt ct, Zeroizing[$buf[u8, 64]] ss) <-- X25519MlKem768::encapsulate(&pk, &mut OsCsprng {})?;
    $var: Zeroizing[$buf[u8, 64]] _ <- X25519MlKem768::decapsulate(sk.borrow(), &ct)?;
}

$bench: "mlkem768_decapsulate"(iterations: 100_000, warmup: 1_000) {
    $measure: [ "cycles_per_op", "ipc" ];
    black_box(MlKem::decapsulate(MlKemLevel::MlKem768, bench_dk.borrow(), &bench_ct));
}

$bench: "mldsa65_sign_verify"(iterations: 5_000, warmup: 100) {
    $measure: [ "cycles_per_op", "attempts_per_sign" ];
    $var: $buf[u8] s <- MlDsa::sign(MlDsaLevel::MlDsa65, bench_sk.borrow(), b"bench", b"")?;
    black_box(MlDsa::verify(MlDsaLevel::MlDsa65, &bench_pk, b"bench", b"", &s));
}
```

Platform notes: NTT butterflies use AVX2 (`vpmulhw`/`vpmullw` Montgomery reduction for q = 3329 and 32-bit lanes for q = 8380417), AVX-512 where available, ARMv8 NEON (`sqrdmulh`) and SVE2; Keccak-f[1600] uses the BMI/AVX-512 path or ARMv8.2 SHA3 (`EOR3/RAX1/XAR/BCAX`); SLH-DSA is hash-bound and the SHA-2 variants benefit from SHA-NI / ARMv8 SHA256/512 extensions. GPU/TPU paths are never used for secret-bearing input; `verify_batch_async` over public data may use `$tier1_vram` kernels. All backends must produce byte-identical output; the portable scalar code is the oracle.

---

# 21. CROSS-LANGUAGE EQUIVALENCE & MIGRATION MAP

| Concept | Vetra (`$std::crypto::pq`, `rsa`, `protocols`) | C (`OpenSSL 3.5` / `liboqs`) | C++ (`Botan 3`) | Python (`cryptography` / `liboqs`) | Rust (`ml-kem` / `rsa` / `snow`) | Java (`JDK 24` / `BouncyCastle`) | Go (`crypto/mlkem`, CIRCL) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| ML-KEM (FIPS 203) | `MlKem` | `EVP_PKEY_ML_KEM_768` / `OQS_KEM` | `ML_KEM` | `oqs.KeyEncapsulation` | `ml_kem::MlKem768` | `KEM.getInstance("ML-KEM")` | `mlkem.GenerateKey768`, CIRCL `kem/mlkem` |
| ML-DSA (FIPS 204) | `MlDsa` | `EVP_PKEY_ML_DSA_65` / `OQS_SIG` | `ML_DSA` | `oqs.Signature` | `ml_dsa::MlDsa65` | `Signature.getInstance("ML-DSA")` | CIRCL `sign/mldsa` |
| SLH-DSA (FIPS 205) | `SlhDsa` | `EVP_PKEY_SLH_DSA_SHA2_128S` | `SLH_DSA` | `oqs.Signature("SPHINCS+-...")` | `slh_dsa` | BC `SLHDSA` | CIRCL `sign/slhdsa` |
| FN-DSA (Falcon) | `FnDsa` | `OQS_SIG falcon-512` | - | `oqs` | `fn-dsa` | BC `Falcon` | CIRCL (experimental) |
| X25519MLKEM768 | `X25519MlKem768` | OpenSSL 3.5 group `X25519MLKEM768` | Botan TLS hybrid | `ssl` (OpenSSL-linked) | `rustls` `X25519MLKEM768` | JDK TLS named group | `crypto/tls` `X25519MLKEM768` |
| X-Wing | `XWing` | liboqs (draft) | - | - | `x-wing` crate | BC (draft) | CIRCL `kem/xwing` |
| HPKE | `PqHpke`, `HpkeContext` | OpenSSL `OSSL_HPKE_*` | Botan `HPKE` | `pyhpke` | `hpke-rs` | JDK `Cipher "HPKE"` | `crypto/hpke` / CIRCL `hpke` |
| RSA-PSS / OAEP | `RSAPrivateKey`, `PSS`, `OAEP` | `EVP_PKEY_RSA` | `RSA_PrivateKey` | `asymmetric.rsa` / `padding` | `rsa::RsaPrivateKey` | `Cipher` (`OAEP`) / `Signature` (`RSASSA-PSS`) | `crypto/rsa` |
| DSA | `DSAPrivateKey` | `EVP_PKEY_DSA` | `DSA_PrivateKey` | `asymmetric.dsa` | `dsa` crate | `KeyPairGenerator "DSA"` | `crypto/dsa` (deprecated) |
| Noise Protocol | `NoiseHandshake` | `noise-c` | `Noise` (3rd-party) | `noiseprotocol` | `snow::Builder` | `noise-java` | `flynn/noise` |
| Signal ratchet | `DoubleRatchetSession` | `libsignal` (FFI) | - | `python-axolotl` (legacy) | `libsignal-protocol` | `libsignal-protocol-java` | - |
| age encryption | `AgeFileVault` | `rage` (FFI) | N/A | `pyrage` | `age::Encryptor` | `age-java` | `filippo.io/age` |
| TLS 1.3 | `Tls13Session` | `SSL_CTX` TLS 1.3 | `Botan::TLS` | `ssl.SSLContext` | `rustls::ClientConnection` | `SSLEngine` TLSv1.3 | `crypto/tls` |

Migration notes: replace `Kyber512/768/1024` from pre-standard libraries (liboqs before the FIPS update, `pqcrypto`) with the FIPS 203 types, which are **not** wire-compatible (different hashing of `m`, and the final shared secret no longer hashes in `H(ct)`); replace `oqs.Signature("Dilithium3")` with `MlDsa::sign(MlDsa65)` (different `rho'` derivation and context framing); PKCS#1 v1.5 signatures become `PSS` for new data; `PyNaCl` sealed boxes map to `PqHpke` / `HpkeContext` or Noise `X`; `age` CLI recipients map 1:1 to `AgeFileVault`.

---

# 22. UNIFIED `$export` MANIFEST

```vetra
$export: {
    MlKemLevel, MlKemParams, MlDsaLevel, SignMode, PreHash, MlDsaItem, SlhDsaParam,
    MlKem, MlDsa, SlhDsa, FnDsaLevel, SigFormat, FnDsaImpl,
    HybridPk, HybridSk, HybridCt, HybridEcPk, HybridEcSk, HybridEcCt, XWingPk,
    X25519MlKem768, SecP256r1MlKem768, SecP384r1MlKem1024, XWing,
    PqHpkeKem, PqHpkeSuite, PqHpke, PqHpkeContext, RsaPssOaep,
    X509CertSpec, PqPrivateFormat, X509CertTool,
    NoisePattern, NoiseBase, NoiseDh, NoiseCipher, NoiseHash, NoiseParams, NoiseParamsOps, NoiseHandshake, CipherState,
    PqxdhConfig, DoubleRatchetSession, AgeOptions, AgeFileVault, double_ratchet_fsm,
    AsymmetricPadding, PKCS1v15, MGF1, PSS, OAEP, calculate_max_pss_salt_length,
    PrivateKeyTypes, PublicKeyTypes,
    RSAPublicNumbers, RSAPrivateNumbers, RSAPublicKey, RSAPrivateKey,
    rsa_generate_private_key, rsa_crt_iqmp, rsa_crt_dmp1, rsa_crt_dmq1,
    rsa_recover_prime_factors, rsa_recover_private_exponent,
    DSAParameterNumbers, DSAPublicNumbers, DSAPrivateNumbers, DSAParameters, DSAPublicKey, DSAPrivateKey,
    dsa_generate_parameters, dsa_generate_private_key,
    FnDsa, PqHybridMode, Tls13Session, crypto_tls13_fsm, crypto_tls13_client_fsm,
    $state_tls13_start, $state_tls13_client_hello, $state_tls13_server_verified,
    $state_tls13_connected, $state_tls13_closed,
    $state_t13c_wait_sh, $state_t13c_wait_ee, $state_t13c_wait_cert_cr,
    $state_t13c_wait_cert, $state_t13c_wait_cv, $state_t13c_wait_fin,
    $state_dr_init, $state_dr_send_ratchet, $state_dr_recv_ratchet,
    $state_dr_dh_step, $state_dr_pq_kem_rekey, $state_dr_tamper_rejected,
    PqProtoError
};
```

---

# 23. CROSS-REFERENCES

- [`std-crypto-library.md`](std-crypto-library.md) - umbrella package, `CryptoError`, `Zeroizing`, `OsCsprng`, `$const_time`.
- [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) - X25519/X448, ECDH/ECDSA, classical HPKE (`HpkeContext`, section 1.5).
- [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) - SHA-2/SHA-3/SHAKE, HKDF, scrypt.
- [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) - AES-GCM, ChaCha20-Poly1305 used by Noise/TLS/age.
- [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md) - full X.509/ASN.1; [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md) - record layer and TLS stack.
- [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) - NTT roots, DRBG; [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.

---

# 24. STANDARD ZERO-KNOWLEDGE PROOFS, MPC & HOMOMORPHIC ENCRYPTION ($std::crypto::zk, mpc, fhe)

- **NOTE**: This specification defines **`$std::crypto::zk`**, **`$std::crypto::mpc`**, and **`$std::crypto::fhe`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides **Pedersen Commitments** (scalar and vector), Merlin-style **`FiatShamirTranscript`**, **sigma protocols** (`SchnorrSigmaProof`, Chaum-Pedersen `DleqProof`, AND/OR composition), **`BulletproofRangeProof`** (single and aggregated $n$-bit range proofs without trusted setup, plus an R1CS prover), **`KzgCommitment`** (polynomial commitments over `BLS12-381`, EIP-4844 blob helpers), **`Groth16Verifier`/`Groth16Prover`**, **`PlonkCircuitBuilder`** (with lookups and custom gates), **`FriStarkProver`** (Reed-Solomon + FRI folding over Goldilocks); **Multi-Party Computation (`MPC`)** (`BaseObliviousTransfer`, `OtExtension` (IKNP/KOS), `YaoGarbledCircuit` with free-XOR and half-gates, `SecretSharing` (additive, Shamir, Feldman/Pedersen VSS), `BeaverTriple` arithmetic evaluation, `MpcThresholdSigner` (FROST-style two-round threshold Schnorr), distributed key generation, `PsiProtocol`); and **Homomorphic Encryption (`FHE`)** (`PaillierCipher` additive HE, `BfvContext`, `BgvContext`, `CkksContext`, `TfheBoolGate` / `TfheUint` programmable bootstrapping).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (execution model)**: Vetra is Hyper-Async. Every operation in this library that can take more than a few tens of microseconds (proving, verifying a non-trivial proof, key generation, homomorphic multiplication, bootstrapping, every MPC network round) is **`ASYNC`**: it returns a `$handle[Result[T, E]]`, runs its MSM/NTT kernels as `$routine`s (CPU SIMD or GPU `$pu`) and never parks the calling worker. Short, bounded, allocation-free CPU work (group addition, scalar arithmetic, ciphertext addition, encoding) is **`COMPUTE`** (runs on the caller, wait-free, never parks; the term is defined in [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md)). The only **`SYNC-GATE`** operations in this library are the constant-time zeroization of secret material (`$secure_zero`, run from `$drop` of `Zeroizing[T]`) and constant-time comparisons; both are minimal Vetra-internal gates and never block on I/O.
- **NOTE (syntax)**: associated functions use the `Type::name(...)` form, methods use `value.name(...)`; the receiver notation read-only operations / mutating operations of the pre-existing text is retained (the owner has not yet chosen a receiver notation; see the gap log R2-F1-01).

---

## 24.0 Sub-table of contents

25. Architecture, execution model, and common types
26. Error taxonomy (`ZkMpcFheError`, `ZkProofError`, `MpcError`, `FheError`)
27. Zero-knowledge (`$std::crypto::zk`): transcript, commitments, sigma protocols, Bulletproofs, KZG, PLONK, Groth16, STARK/FRI
28. Multi-party computation (`$std::crypto::mpc`): oblivious transfer, garbled circuits, secret sharing, Beaver triples, threshold signing, DKG, PSI
29. Homomorphic encryption (`$std::crypto::fhe`): Paillier, BFV/BGV, CKKS, TFHE
30. Prover pipelines, state machines and the `$export` manifest
31. Ownership, thread-safety, complexity, and normative edge cases
32. Security model and misuse resistance
33. Worked examples
34. Cross-language equivalence and migration map
35. Platform notes, tests and benchmarks

---

# 25. ARCHITECTURE, EXECUTION MODEL, AND COMMON TYPES

## 25.1 Module layout and memory tiers

| Sub-Namespace | Responsibility | Depends on | `$vmem` tier binding |
| :--- | :--- | :--- | :--- |
| **`$std::crypto::zk::transcript`** | `FiatShamirTranscript` (Merlin/Strobe-128 and SHAKE256 backends) | [`hash-kdf`](std-crypto-primitives-library.md) (`Shake256Xof`, `Blake3Hasher`) | `$tier0_cache` (sponge state, 200 B) |
| **`$std::crypto::zk::commit`** | `PedersenCommitment`, `VectorPedersen`, `KzgCommitment`, FRI Merkle commitments | [`dh-ecc`](std-crypto-primitives-library.md) (`Ristretto255`, `Bls12_381`), `MerkleTree` | SRS and generator tables in `$tier2_dram` (or `$tier1_vram` when a GPU `$pu` is present) |
| **`$std::crypto::zk::sigma`** | `SchnorrSigmaProof`, `DleqProof`, `OrProof`, `AndProof` | `Ristretto255` | `$tier0_cache` |
| **`$std::crypto::zk::range`** | `BulletproofRangeProof`, `BulletproofR1cs` | `Ristretto255`, MSM (Pippenger) | generator vectors `$tier2_dram`, MSM buckets `$tier0_cache` / `$tier1_vram` |
| **`$std::crypto::zk::snark`** | `Groth16Verifier`, `Groth16Prover`, `PlonkCircuitBuilder`, `R1csBuilder` | `Bls12_381` / `Bn254`, [`math-rng`](std-crypto-primitives-library.md) (`CtBigUint`, `PrimeField`, `NttPlan`) | proving key `$tier2_dram`, NTT/MSM scratch `$tier1_vram` |
| **`$std::crypto::zk::stark`** | `FriStarkProver`, `Air` trait, `AirTrace` | Goldilocks field, `Poseidon2Hash`, `Blake3Hasher`, `NttPlan` | LDE columns `$tier1_vram` / `$tier2_dram`, trace spill `$tier3_cxl` / `$tier5_storage` |
| **`$std::crypto::mpc::ot`** | `BaseObliviousTransfer`, `OtExtension` | `Ristretto255` / `X25519`, AES-NI/ARMv8-CE | `$tier0_cache` |
| **`$std::crypto::mpc::garble`** | `YaoGarbledCircuit`, `NetlistIr` | fixed-key AES (`Aes128`), `Blake3Hasher` | garbled tables streamed through `$tier2_dram` (~32 B per AND gate, half-gates) |
| **`$std::crypto::mpc::share`** | `SecretSharing`, `FeldmanVss`, `PedersenVss`, `BeaverTriple` | `ShamirSecretShare` (hash-kdf), `PrimeField` | secret shares in `Zeroizing[...]` (`$tier1_secure_sram`, an alias of canonical `$tier1_vram` per the alias table in [`containers-and-constants.md`](../../conventions/containers-and-constants.md), else mlocked `$tier2_dram`) |
| **`$std::crypto::mpc::sign`** | `MpcThresholdSigner`, `DkgSession`, FSM `mpc_threshold_sign_fsm` | FROST primitives of [`dh-ecc` Section 27](std-crypto-primitives-library.md) | nonces never leave `Zeroizing[...]` |
| **`$std::crypto::mpc::psi`** | `PsiProtocol` (ECDH-PSI, OPRF-based) | `Ristretto255`, `MerkleTree` | hash tables `$tier2_dram` |
| **`$std::crypto::fhe::paillier`** | `PaillierCipher` | `CtBigUint[LIMBS]`, safe-prime generation | `$tier2_dram` |
| **`$std::crypto::fhe::rlwe`** | `BfvContext`, `BgvContext`, `CkksContext`, `RlweKeyChain` | `NttPlan`, RNS base (`RnsBase`), `OsCsprng` / `ChaCha20Rng` | NTT plans `$tier0_cache`, ciphertexts `$tier2_dram`, key-switch keys `$tier1_vram` |
| **`$std::crypto::fhe::tfhe`** | `TfheBoolGate`, `TfheUint`, `TfheKeys`, `LookupTable` | `NttPlan` / FFT, `ChaCha20Rng` | bootstrapping key (~tens of MiB) pinned `$tier1_vram` / `$tier2_dram` |

- **Relation to `std-crypto-library.md`**: `Zeroizing[T]`, `SecretKey[BYTES]`, `HardwareCryptoCaps`, `constant_time_compare` are defined in [`std-crypto-library.md`](std-crypto-library.md); every secret in this library (witnesses, blinding factors, nonces, shares, secret keys) is held in `Zeroizing[...]` and is wiped by a `SYNC-GATE` `$secure_zero` on `$drop`.
- **Relation to `dh-ecc`**: single-signer FROST/MuSig2 primitives (`FrostSigner`) and group types are in [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md); this library adds the multi-party orchestration (DKG, round state machine, blame) around them.
- **No trusted dealer in defaults**: every default constructor is transparent (Bulletproofs, STARK) or takes an explicit `SrsHandle`; Groth16 `Groth16Setup::ceremony_contribute` is the only API that produces toxic waste and it is `$unsafe_legacy`-gated for single-party use (see 3.7).

## 25.2 Execution classes of this library

| Class | Meaning here | Examples |
| :--- | :--- | :--- |
| `COMPUTE` | bounded CPU work on the caller that never waits or parks (per-call cost documented; typically `< 100 us`, one-time cached table builds up to a few ms) | `PedersenCommitment::add_commitments`, `ProofBytes::len`, `CtBigUint` field ops, `eval_add` / `eval_sub` on RLWE ciphertexts (`O(N * L)` streaming adds), `SecretSharing::add_shares`, `FiatShamirTranscript::append_message` |
| `ASYNC` | returns `$handle[Result[T, E]]`; heavy MSM/NTT/pairing/bootstrapping work scheduled on the `$tc` traffic controller; cancellable through the `$handle` | all `prove_*`, all `verify_*` of Bulletproof/KZG/Plonk/Groth16/STARK proofs, `keygen`, `eval_mul_relinearize`, `bootstrap_refresh`, `TfheBoolGate::nand`, all MPC round functions, `PsiProtocol::run` |
| `SYNC-GATE` | minimal Vetra-internal gate that must not be preempted | `$secure_zero` of key material (constant-time zeroization on `$drop`), `constant_time_compare`, `__pipeline__` slot commit used by `$pl` stages |

- **Cancellation**: dropping or cancelling a `$handle` returned by a prover cancels the underlying `$routine`s at the next MSM/NTT chunk boundary (every `2^14` points or one NTT stage) and wipes all intermediate witnesses; the handle then completes with `Err(ERR_ZK_MPC_FHE_CANCELLED)`.
- **Deadlines**: every `ASYNC` function accepts an optional trailing `Option[Deadline] deadline <- Option::None` (see [`std-time-library.md`](../core/std-time-library.md) Section 31.4); expiry completes the handle with `Err(ERR_ZK_MPC_FHE_DEADLINE_EXCEEDED)`.
- **Determinism**: prove functions are deterministic given `(statement, witness, transcript, rng_seed)`; the `rng` parameter of hedged operations is an explicit `&mut OsCsprng` (default) or a seeded `ChaCha20Rng` for reproducible tests only. Verification is a pure function of its inputs and is always bit-for-bit reproducible across x86-64, ARM64 and GPU backends.

## 25.3 Common types

```vetra
# Curves/fields supported by this library. A curve that is not listed here is rejected at compile time (generic parameter) or with ERR_ZK_MPC_FHE_UNSUPPORTED_CURVE at run time.
$enum: ZkCurve : uint8 {
    Ristretto255 = 0,    # prime-order group over Curve25519: Pedersen, sigma, Bulletproofs, FROST-ristretto255
    Bls12_381    = 1,    # pairing-friendly: KZG, Groth16 (default), PLONK (default), BLS signatures
    Bn254        = 2,    # pairing-friendly: Groth16/PLONK interoperability with EVM precompiles (0x06-0x08)
    Secp256k1    = 3,    # sigma protocols over secp256k1 (Bitcoin-compatible DLEQ / FROST-secp256k1-tr)
    Pallas       = 4,    # reserved: IPA/Halo-style cycles of curves (not implemented in v1; returns UNSUPPORTED_CURVE)
    Goldilocks   = 5     # field only (p = 2^64 - 2^32 + 1): STARK/FRI base field
}

# Required security target; selecting a lower value than the library minimum is rejected unless $unsafe_legacy is enabled.
$enum: SecurityLevel : uint8 { Bits80Legacy = 0, Bits112 = 1, Bits128 = 2, Bits192 = 3, Bits256 = 4 }

# Wire-format proof container. `bytes` is canonical, versioned, and length-prefixed: [u8 version][u8 system_id][u16 curve_id][u32 payload_len][payload].
$struct: ProofBytes {
    $buf[u8] bytes;
    $fn:"system_id"() -> u8;
    $fn:"len"() -> usize;
    $fn:"from_wire"(&$buf[u8] raw) -> Result[ProofBytes, ZkMpcFheError];   # COMPUTE; validates header + length, never trusts payload_len beyond raw.len()
}

# Handle to a structured reference string / proving key resident in $vmem.
$struct: SrsHandle {
    u64 id;
    ZkCurve curve;
    u32 max_degree;           # largest committable polynomial degree (inclusive)
    u8 tier;                  # canonical $vmem tier index (1 = $tier1_vram, 2 = $tier2_dram)
    $buf[u8, 32] blake3_digest;    # integrity digest checked on every load
    $fn:"load"(string path, ZkCurve curve, Option[u32] min_degree <- Option::None) -> $handle[Result[SrsHandle, ZkProofError]];   # ASYNC: file read + subgroup checks (batched)
    $fn:"load_trusted_setup_eip4844"(string path) -> $handle[Result[SrsHandle, ZkProofError]];   # ASYNC: 4096 G1 Lagrange + 65 G2 monomial points
    $fn:"unload"() -> void;                                                          # COMPUTE: releases the $vmem region
}

# Execution knobs shared by every prover. All fields have defaults; none changes the produced proof (only where/how it is computed).
$struct: ProverConfig {
    Option[u32] num_workers <- Option::None;      # None = $tc decides; Some(n) = at most n $routines
    bool use_gpu <- true;                         # offload MSM/NTT to a GPU/NPU $pu when present
    u8 vmem_tier_hint <- 2;                       # preferred tier for large buffers (1 = $tier1_vram, 2 = $tier2_dram)
    bool zeroize_intermediates <- true;           # wipe witness-derived buffers when the handle completes or is cancelled
    Option[Deadline] deadline <- Option::None;
}
```

- All point/scalar byte strings are **canonical little-endian** encodings (Ristretto255: 32 B RFC 9496 encoding; BLS12-381: ZCash compressed `G1` 48 B / `G2` 96 B, scalars 32 B little-endian; BN254: 32 B / 64 B compressed). Decoders reject non-canonical encodings (value `>=` field or group order) with `ERR_ZK_MPC_FHE_MALFORMED_ENCODING` and off-curve or wrong-subgroup points with `ERR_ZK_MPC_FHE_INVALID_POINT`.

## 25.4 Scalar and group helpers

Thin, constant-time views over the group of the selected curve, used by the examples and by callers that must combine blinding factors or points by hand. They wrap the primitives of [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) (`Ristretto255`) and [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) (`CtBigUint`, `PrimeField`); all are `COMPUTE`.

```vetra
# Scalars modulo the prime order l of Ristretto255 (l = 2^252 + 27742317777372353535851937790883648493); 32-byte little-endian canonical form.
$class: "ScalarOps" {
    $fn:"from_u64"(u64 v) -> $buf[u8, 32];
    $fn:"add"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> $buf[u8, 32];
    $fn:"sub"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> $buf[u8, 32];
    $fn:"mul"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> $buf[u8, 32];
    $fn:"neg"(&$buf[u8, 32] a) -> $buf[u8, 32];
    $fn:"invert"(&$buf[u8, 32] a) -> Result[$buf[u8, 32], ZkMpcFheError];             # Fermat/divstep; zero -> ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW
    $fn:"from_wide_bytes"(&$buf[u8, 64] wide) -> $buf[u8, 32];                        # reduces 512 bits mod l (negligible bias)
    $fn:"random"(&mut OsCsprng rng) -> Zeroizing[$buf[u8, 32]];
}

$class: "RistrettoOps" {
    $fn:"generator_g"() -> $buf[u8, 32];                                              # the standard basepoint
    $fn:"mul"(&$buf[u8, 32] point, &$buf[u8, 32] scalar) -> Result[$buf[u8, 32], ZkMpcFheError];   # constant-time variable-base multiplication; non-canonical point -> ERR_ZK_MPC_FHE_INVALID_POINT
    $fn:"add"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> Result[$buf[u8, 32], ZkMpcFheError];
    $fn:"sub"(&$buf[u8, 32] a, &$buf[u8, 32] b) -> Result[$buf[u8, 32], ZkMpcFheError];
    $fn:"msm"(&$list[$buf[u8, 32]] points, &$list[$buf[u8, 32]] scalars) -> $handle[Result[$buf[u8, 32], ZkMpcFheError]];   # ASYNC: Pippenger (window c ~ log2(n) - 3), runs on GPU above ~2^12 points
}
```

> **PENDING CONVENTION (R2-F1-02)**: names of the scalar/group helper entry points (`ScalarOps::*`, `RistrettoOps::*`) must be reconciled with the owner of `std-crypto-primitives-library.md` (which currently only exposes `Ristretto255::scalar_mul_base`, `multiscalar_mul_pippenger`, `hash_from_uniform_bytes`); proposed form above.

---

# 26. ERROR TAXONOMY

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory `@error_band`. `ZkMpcFheError` keeps its registered band `E7510..E7529` (cross-cutting conditions shared by the three modules); three sibling enums hold the module-specific variants in slices claimed from the crypto block (`ZkProofError` `E7550..E7579`, `MpcError` `E7580..E7609`, `FheError` `E7610..E7639`; claims recorded in `band-claims.txt`). Variants are symbolic `ERR_<LIB>_*`, absolute discriminants equal the registry code. Band grammar and the registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The pre-existing short names (`InvalidProof`, `NoiseBudgetExhausted`, ...) are retained as the "legacy name" column below; the codes `E7510..E7517` did not change meaning.

```vetra
@error_band("E7510..E7529")
$enum: ZkMpcFheError : uint16 {
    ERR_ZK_MPC_FHE_INVALID_PROOF          = 7510,   # legacy InvalidProof: Schnorr/Bulletproof/KZG/Groth16/Plonk/STARK verification failed (generic verdict; see ZkProofError for the precise cause)
    ERR_ZK_MPC_FHE_INVALID_BIT_WIDTH      = 7511,   # legacy InvalidBitWidth: Bulletproof n_bits not in {8, 16, 32, 64}
    ERR_ZK_MPC_FHE_SRS_LOAD_FAILED        = 7512,   # legacy SrsLoadFailed: SRS file missing, corrupt, or degree too small
    ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW = 7513,   # legacy FieldElementOverflow: public input / scalar >= field modulus r (modular aliasing guard)
    ERR_ZK_MPC_FHE_NOISE_BUDGET_EXHAUSTED = 7514,   # legacy NoiseBudgetExhausted: BFV/BGV multiplicative depth exceeded before bootstrap/modswitch
    ERR_ZK_MPC_FHE_INVALID_POLY_PARAMS    = 7515,   # legacy InvalidPolyParams: poly_mod_degree_n not a power of two in [1024..65536]
    ERR_ZK_MPC_FHE_MPC_PROTOCOL_ABORT     = 7516,   # legacy MpcProtocolAbort: party equivocation, missing commitment, or blame check triggered
    ERR_ZK_MPC_FHE_NETLIST_PARSE_ERROR    = 7517,   # legacy NetlistParseError: netlist_ir syntax or cycle error
    ERR_ZK_MPC_FHE_INVALID_POINT          = 7518,   # point not on curve / not in the prime-order subgroup / identity where forbidden
    ERR_ZK_MPC_FHE_INVALID_KEY            = 7519,   # key of wrong type, size, curve or parameter set (replaces the former undeclared `InvalidKey`)
    ERR_ZK_MPC_FHE_CANCELLED              = 7520,   # $handle cancelled by the caller
    ERR_ZK_MPC_FHE_DEADLINE_EXCEEDED      = 7521,   # Deadline expired before completion
    ERR_ZK_MPC_FHE_UNSUPPORTED_CURVE      = 7522,   # curve/field not supported by the requested primitive
    ERR_ZK_MPC_FHE_INSECURE_PARAMETERS    = 7523,   # below the library security minimum (e.g. Paillier < 2048 bits) and $unsafe_legacy not enabled
    ERR_ZK_MPC_FHE_MALFORMED_ENCODING     = 7524,   # non-canonical / truncated / wrong-version wire encoding
    ERR_ZK_MPC_FHE_ENTROPY_UNAVAILABLE    = 7525,   # OsCsprng could not supply entropy (early boot, sandbox)
    ERR_ZK_MPC_FHE_SECRET_MEMORY_UNAVAILABLE = 7526 # mlock / secure tier not available under the fips_only profile
}
# 7527..7529 reserved for this umbrella enum.

@error_band("E7550..E7579")
$enum: ZkProofError : uint16 {
    ERR_ZK_PROOF_TRANSCRIPT_LABEL_MISMATCH = 7550,  # verifier transcript diverged from prover (different label/order)
    ERR_ZK_PROOF_BAD_LENGTH                = 7551,  # proof byte length does not match the system's layout
    ERR_ZK_PROOF_COMMITMENT_OPENING_FAILED = 7552,  # opening (value, blinding) does not match the commitment
    ERR_ZK_PROOF_RANGE_OUT_OF_BOUNDS       = 7553,  # prover: value >= 2^n_bits (range statement is false)
    ERR_ZK_PROOF_AGGREGATION_SIZE          = 7554,  # aggregated range proof: m not a power of two, or n*m exceeds generator capacity
    ERR_ZK_PROOF_GENERATORS_EXHAUSTED      = 7555,  # BulletproofGens capacity smaller than n*m
    ERR_ZK_PROOF_SRS_DEGREE_TOO_SMALL      = 7556,  # polynomial degree exceeds SrsHandle.max_degree
    ERR_ZK_PROOF_SRS_CHECKSUM_MISMATCH     = 7557,  # SrsHandle blake3_digest differs from the file/ceremony transcript
    ERR_ZK_PROOF_EVAL_POINT_IN_DOMAIN      = 7558,  # KZG blob evaluation point collides with a root of unity (use the barycentric branch)
    ERR_ZK_PROOF_CIRCUIT_UNSATISFIED       = 7559,  # witness does not satisfy the constraint system (prover refuses to emit a proof)
    ERR_ZK_PROOF_CIRCUIT_TOO_LARGE         = 7560,  # gate/constraint count exceeds 2^max_rows_pow2 or the SRS
    ERR_ZK_PROOF_WIRE_INDEX_INVALID        = 7561,  # wire index out of range / wire used before defined
    ERR_ZK_PROOF_PUBLIC_INPUT_COUNT        = 7562,  # number of public inputs differs from the verifying key
    ERR_ZK_PROOF_VERIFYING_KEY_MISMATCH    = 7563,  # vk digest does not match the circuit/proof header
    ERR_ZK_PROOF_PAIRING_CHECK_FAILED      = 7564,  # final pairing product != 1
    ERR_ZK_PROOF_BATCH_VERIFY_FAILED       = 7565,  # a batch of proofs failed; which member failed is unknown (call verify individually)
    ERR_ZK_PROOF_AIR_CONSTRAINT_VIOLATED   = 7566,  # AIR transition/boundary constraint not satisfied by the trace
    ERR_ZK_PROOF_FRI_LOW_DEGREE_TEST_FAILED = 7567, # a FRI query/fold check failed (codeword is far from low-degree)
    ERR_ZK_PROOF_FRI_PARAMS_INSECURE       = 7568,  # blowup/queries/grinding give fewer than the requested security bits
    ERR_ZK_PROOF_GRINDING_FAILED           = 7569,  # proof-of-work nonce does not satisfy the grinding target
    ERR_ZK_PROOF_TRACE_SHAPE               = 7570,  # trace length not a power of two, ragged columns, or too few rows
    ERR_ZK_PROOF_PROVER_RESOURCE_EXHAUSTED = 7571,  # $vmem tiers exhausted while building LDE/Merkle layers
    ERR_ZK_PROOF_UNSUPPORTED_SYSTEM        = 7572,  # proof system id not implemented (e.g. Marlin, Nova)
    ERR_ZK_PROOF_STATEMENT_MISMATCH        = 7573,  # sigma proof checked against a different statement (public key/labels)
    ERR_ZK_PROOF_OR_BRANCH_INVALID         = 7574   # OR-proof: no branch has a witness / challenge split invalid
}
# 7575..7579 reserved.

@error_band("E7580..E7609")
$enum: MpcError : uint16 {
    ERR_MPC_PARTY_COUNT_INVALID         = 7580,   # total_parties < 2 or > 65535
    ERR_MPC_THRESHOLD_INVALID           = 7581,   # threshold == 0 or threshold > total_parties (legacy: InvalidKey from MpcThresholdSigner::new)
    ERR_MPC_PARTY_ID_INVALID            = 7582,   # party id not in 1..=n, or duplicated
    ERR_MPC_DUPLICATE_MESSAGE           = 7583,   # second message from the same party in the same round
    ERR_MPC_MISSING_COMMITMENT          = 7584,   # round-2 message arrived without round-1 commitment
    ERR_MPC_COMMITMENT_MISMATCH         = 7585,   # opened value does not match the earlier commitment (equivocation)
    ERR_MPC_BLAME_DETECTED              = 7586,   # misbehaving party identified; see $state_mpc_aborted.misbehaving_party_id
    ERR_MPC_SESSION_ID_MISMATCH         = 7587,   # message bound to a different session (replay across sessions)
    ERR_MPC_ROUND_OUT_OF_ORDER          = 7588,   # message for a round the FSM is not in
    ERR_MPC_NONCE_REUSE                 = 7589,   # signing nonce pair already consumed (nonces are single-use)
    ERR_MPC_SHARE_VERIFICATION_FAILED   = 7590,   # Feldman/Pedersen VSS check of a share failed
    ERR_MPC_OT_CORRELATION_CHECK_FAILED = 7591,   # OT-extension consistency (KOS) check failed
    ERR_MPC_OT_BASE_FAILED              = 7592,   # base OT message invalid (not a group element) or aborted
    ERR_MPC_GARBLED_TABLE_INVALID       = 7593,   # garbled table length/format wrong for the netlist
    ERR_MPC_LABEL_DECODE_FAILED         = 7594,   # output wire label matches neither the 0-label nor the 1-label
    ERR_MPC_NETLIST_CYCLE               = 7595,   # combinational loop in the netlist
    ERR_MPC_NETLIST_UNSUPPORTED_GATE    = 7596,   # gate type not in {AND, XOR, XNOR, NOT, OR, NAND, NOR, MUX, CONST}
    ERR_MPC_BEAVER_TRIPLES_EXHAUSTED    = 7597,   # preprocessing pool empty (generate more triples)
    ERR_MPC_MAC_CHECK_FAILED            = 7598,   # SPDZ-style information-theoretic MAC check on opened values failed
    ERR_MPC_CHANNEL_CLOSED              = 7599,   # peer channel closed mid-protocol
    ERR_MPC_CHANNEL_TIMEOUT             = 7600,   # round message did not arrive within the round deadline
    ERR_MPC_SECURITY_MODEL_MISMATCH     = 7601,   # peers negotiated different SecurityModel values
    ERR_MPC_PSI_SET_TOO_LARGE           = 7602,   # input set exceeds the negotiated bound
    ERR_MPC_DKG_COMPLAINT_UPHELD        = 7603,   # a DKG complaint against a dealer was verified
    ERR_MPC_SIGNING_SET_INVALID         = 7604    # signer set smaller than threshold, or contains non-members
}
# 7605..7609 reserved.

@error_band("E7610..E7639")
$enum: FheError : uint16 {
    ERR_FHE_SCHEME_MISMATCH             = 7610,   # operand ciphertexts belong to different schemes (e.g. BFV with CKKS)
    ERR_FHE_PARAMS_INSECURE             = 7611,   # log2(q) exceeds the HE-standard bound for (N, security level)
    ERR_FHE_MODULUS_CHAIN_INVALID       = 7612,   # RNS primes not NTT-friendly (q = 1 mod 2N), not distinct, or wrong bit sizes
    ERR_FHE_CIPHERTEXT_PARAMS_MISMATCH  = 7613,   # operands encrypted under different contexts / levels without modswitch
    ERR_FHE_CIPHERTEXT_SIZE_INVALID     = 7614,   # size-3 ciphertext where size 2 is required (relinearize first)
    ERR_FHE_RELIN_KEY_MISSING           = 7615,
    ERR_FHE_GALOIS_KEY_MISSING          = 7616,   # rotation by k requested without the matching Galois key
    ERR_FHE_BOOTSTRAP_KEY_MISSING       = 7617,   # bootstrapping/server key not loaded
    ERR_FHE_LEVEL_EXHAUSTED             = 7618,   # CKKS: no modulus level left for rescale (bootstrap required)
    ERR_FHE_SCALE_MISMATCH              = 7619,   # CKKS add of ciphertexts whose scales differ by more than 2^-20 relative
    ERR_FHE_SCALE_OVERFLOW              = 7620,   # CKKS scale exceeds the remaining modulus
    ERR_FHE_SLOT_COUNT_EXCEEDED         = 7621,   # more values than N slots (BFV/BGV) or N/2 slots (CKKS)
    ERR_FHE_PLAINTEXT_OUT_OF_RANGE      = 7622,   # value outside [-t/2, t/2) or Paillier m >= n
    ERR_FHE_NOISE_TOO_LARGE             = 7623,   # decryption would be incorrect (invariant noise budget <= 0)
    ERR_FHE_DECRYPTION_FAILED           = 7624,   # Paillier: ciphertext not in Z*_{n^2}; or integrity tag failed
    ERR_FHE_CIPHERTEXT_NOT_IN_GROUP     = 7625,   # element outside the ciphertext space (non-canonical coefficient >= q)
    ERR_FHE_PRECISION_LOSS_EXCEEDED     = 7626,   # CKKS: estimated precision below the requested min_bits
    ERR_FHE_PBS_FAILED                  = 7627,   # programmable bootstrapping failure probability bound violated
    ERR_FHE_LUT_INVALID                 = 7628,   # lookup table size != 2^message_bits (or not negacyclic-compatible)
    ERR_FHE_KEY_SWITCH_FAILED           = 7629,
    ERR_FHE_CARRY_UNPROPAGATED          = 7630,   # TfheUint: operation requires carry propagation first
    ERR_FHE_PRIME_GENERATION_FAILED     = 7631,   # Paillier: could not find safe primes within the iteration budget
    ERR_FHE_MODULUS_TOO_SMALL           = 7632,   # Paillier modulus < 2048 bits (legacy rule) / BFV t too small for packing
    ERR_FHE_RNS_BASE_INVALID            = 7633,
    ERR_FHE_UNSUPPORTED_OP              = 7634    # operation unavailable for this scheme (e.g. comparison on CKKS without a polynomial approximation)
}
# 7635..7639 reserved.

# Conversions needed by `?` (FromError rules of error-handling-and-diagnostics.md 1.2): the umbrella converts into every module enum.
$impl: FromError[ZkMpcFheError] for ZkProofError { $fn:"from_err"(ZkMpcFheError e) -> ZkProofError; }   # maps the cross-cutting codes onto ERR_ZK_PROOF_* where a precise variant exists, else wraps as ZkProofError::ERR_ZK_PROOF_UNSUPPORTED_SYSTEM with the original code kept in the diagnostic cause chain
$impl: FromError[ZkMpcFheError] for MpcError     { $fn:"from_err"(ZkMpcFheError e) -> MpcError; }
$impl: FromError[ZkMpcFheError] for FheError     { $fn:"from_err"(ZkMpcFheError e) -> FheError; }
```

- **Mapping rule (normative)**: the *precise* modules return their own enum (`ZkProofError` for `prove*`/`verify*`, `MpcError` for round functions, `FheError` for `eval_*`); constructors, decoders and key generators, which can only fail for cross-cutting reasons, return `ZkMpcFheError`. A verifier returns `Ok(false)`-style verdicts **never**: a failed verification is always `Err(...)` (the verdict `Ok(())` means "valid"), so that the result cannot be ignored by accident (`Result` is `@must_use`, see the error doc Section 25.2).
- **Constant-time error reporting**: verification failures inside secret-dependent sections (`MpcThresholdSigner::combine_signature`, Paillier decrypt) return a *single* variant (`ERR_ZK_MPC_FHE_INVALID_PROOF` / `ERR_FHE_DECRYPTION_FAILED`) so the error code is not a decryption oracle; the detailed variants above are produced only by verifier-side (public data) checks.

---

# 27. ZERO-KNOWLEDGE (`$std::crypto::zk`)

## 27.1 `FiatShamirTranscript` (Merlin-compatible)

A transcript is an append-only, domain-separated, duplex sponge. Every non-interactive proof in this library derives *all* verifier challenges from a transcript that has absorbed the protocol label, the full public statement and every prover message in order (the "strong Fiat-Shamir" rule: omitting any public input is the classic "Frozen Heart" bug class and is made impossible by the typed `append_*` helpers below).

```vetra
$enum: TranscriptBackend : uint8 {
    MerlinStrobe128 = 0,   # Strobe-128/1600 (Keccak-f[1600]) exactly as in the Merlin crate: interoperable with dalek-based verifiers
    Shake256        = 1,   # cSHAKE256 with a Vetra customization string "Vetra.ZK.Transcript.v1": default for new protocols
    Blake3Xof       = 2    # BLAKE3 keyed XOF: fastest on x86-64 AVX-512 / ARM NEON; not Merlin-interoperable
}

$class: "FiatShamirTranscript" {
    # Merlin-compatible domain-separated transcript sponge (Strobe / SHAKE256)
    $fn:"new"(string domain_label) -> FiatShamirTranscript;                                            # COMPUTE; default backend Shake256
    $fn:"with_backend"(string domain_label, TranscriptBackend backend) -> FiatShamirTranscript;        # COMPUTE
    $fn:"append_message"(string label, &$buf[u8] data) -> $void;                            # COMPUTE; encodes label_len || label || data_len(LE32) || data
    $fn:"append_u64"(string label, u64 value) -> $void;                                     # COMPUTE; 8-byte little endian
    $fn:"append_point"(string label, ZkCurve curve, &$buf[u8] point) -> Result[$void, ZkMpcFheError];   # COMPUTE; validates canonical encoding, rejects the identity (ERR_ZK_MPC_FHE_INVALID_POINT)
    $fn:"append_scalar"(string label, ZkCurve curve, &$buf[u8, 32] scalar) -> Result[$void, ZkMpcFheError];   # COMPUTE; rejects scalar >= group order
    $fn:"challenge_bytes"(string label, &mut $buf[u8] dest) -> $void;                       # COMPUTE; any length (XOF)
    $fn:"challenge_scalar"(string label) -> $buf[u8, 32];                                   # COMPUTE; 64 bytes of XOF output reduced mod the group order (bias < 2^-250)
    $fn:"fork"(string branch_label) -> FiatShamirTranscript;                                    # COMPUTE; deep copy bound to a branch label (parallel sub-proofs)
    $fn:"witness_rng"(string label, &$buf[u8, 32] witness_secret, &mut OsCsprng rng) -> ChaCha20Rng;   # COMPUTE; Merlin "TranscriptRngBuilder": rekey with witness bytes + fresh entropy so a repeated transcript never repeats nonces
    $fn:"clone_state"() -> FiatShamirTranscript;                                                  # COMPUTE; identical to `fork` without a label (verifier replays)
}
```

- **Domain separation**: the prover and the verifier must construct the transcript with the same `domain_label` (e.g. `"Vetra.Bulletproofs.RangeProof.v1"`); a mismatch yields different challenges and the verifier reports `ERR_ZK_PROOF_TRANSCRIPT_LABEL_MISMATCH` only when the proof header (`ProofBytes.system_id`) disagrees with the verifier's label; otherwise the failure is the generic `ERR_ZK_MPC_FHE_INVALID_PROOF` (the verifier cannot distinguish a wrong label from a wrong witness).
- **Hedged nonces**: every prover that samples blinding factors takes them from `witness_rng(...)`, never from `OsCsprng` alone: a broken RNG then leaks nothing because the stream is also keyed by the witness (Merlin construction, equivalent to RFC 6979 hedging).
- **Complexity**: absorbing `n` bytes is one Keccak-f[1600] permutation per 136 B (SHAKE256 rate) ≈ 1.2-1.6 cycles/byte with AVX-512 / ARMv8.2-SHA3; `challenge_scalar` costs 1 permutation.
- **Execution class**: all methods `COMPUTE`; a transcript is mutating (single owner), `fork` gives independent copies that may be moved to other `$routine`s (`Send`).

## 27.2 Pedersen commitments (`PedersenCommitment`, `VectorPedersen`)

`C = v*G + r*H` over `Ristretto255` with `G` the standard basepoint and `H = hash_to_group("Vetra.Pedersen.H.v1", G)` derived by Elligator-squared (nothing-up-my-sleeve: the discrete log of `H` w.r.t. `G` is unknown). Commitments are **perfectly hiding** and **computationally binding** under discrete log.

```vetra
$struct: PedersenCommitment {
    $buf[u8, 32]: point_ristretto;

    # Computes C = v*G + r*H hiding value while preserving additive homomorphism C1 + C2 = Com(v1+v2, r1+r2)
    $fn:"commit_u64"(u64 value, &$buf[u8, 32] blinding_r) -> PedersenCommitment;                                  # COMPUTE (~45 us: two fixed-base muls via precomputed tables)
    $fn:"commit_scalar"(&$buf[u8, 32] value, &$buf[u8, 32] blinding_r) -> Result[PedersenCommitment, ZkMpcFheError]; # COMPUTE; rejects non-canonical scalars
    $fn:"commit_random_u64"(u64 value, &mut OsCsprng rng) -> (PedersenCommitment, Zeroizing[$buf[u8, 32]]);       # COMPUTE; samples the blinding factor
    $fn:"add_commitments"(&PedersenCommitment a, &PedersenCommitment b) -> PedersenCommitment;                     # COMPUTE; group addition
    $fn:"sub_commitments"(&PedersenCommitment a, &PedersenCommitment b) -> PedersenCommitment;                     # COMPUTE
    $fn:"scale"(&PedersenCommitment a, &$buf[u8, 32] k) -> PedersenCommitment;                                      # COMPUTE; Com(k*v, k*r)
    $fn:"add_public_value"(&PedersenCommitment a, u64 delta) -> PedersenCommitment;                                 # COMPUTE; Com(v + delta, r) (public additions leave the blinding unchanged)
    $fn:"verify_opening"(u64 value, &$buf[u8, 32] blinding_r) -> Result[$void, ZkProofError];               # COMPUTE; compares the recomputed point with constant_time_compare
    $fn:"generator_h"() -> $buf[u8, 32];                                                                            # COMPUTE: the second generator H (cached constant)
    $fn:"to_bytes"() -> $buf[u8, 32];
    $fn:"from_bytes"(&$buf[u8, 32] raw) -> Result[PedersenCommitment, ZkMpcFheError];                                # COMPUTE; canonical-Ristretto check
}

# Vector commitment: C = sum(v_i * G_i) + r*H over a public generator vector (used inside Bulletproofs IPA and for committed rows).
$struct: VectorPedersen {
    u32 length;
    $fn:"setup"(u32 length, string domain_label) -> VectorPedersen;                                                 # COMPUTE up to length 4096 (one hash_to_group per generator); larger tables are built once and cached in $tier2_dram
    $fn:"commit"(&$list[$buf[u8, 32]] values, &$buf[u8, 32] blinding_r) -> $handle[Result[$buf[u8, 32], ZkMpcFheError]];   # ASYNC: one Pippenger MSM of size length + 1
}
```

- **Homomorphism and balance proofs**: a confidential-amount transfer is valid iff `sum(C_in) - sum(C_out) - Com(fee, 0)` opens to `0` with some blinding `r_excess`, shown by a `SchnorrSigmaProof` with respect to base `H` (Section 27.3). Range proofs (Section 27.4) bound every output amount in `[0, 2^64)` so values cannot wrap around the group order.
- **Blinding-factor hygiene**: blinding factors are `Zeroizing[$buf[u8, 32]]`; reuse of one blinding factor for two commitments to different values reveals `v1 - v2` and is rejected by the compile-time linear-ownership rule (`commit_random_u64` hands out a fresh `Zeroizing` each call).

## 27.3 Sigma protocols: `SchnorrSigmaProof`, `DleqProof`, `OrProof`, `AndProof`

```vetra
$class: "SchnorrSigmaProof" {
    $fn:"prove_dlog"(string label, &$buf[u8, 32] witness_x, &$buf[u8, 32] public_y) -> Result[$buf[u8, 64], ZkProofError];   # COMPUTE: proof of knowledge of x with y = x*G (R || s, 64 B); ERR_ZK_PROOF_STATEMENT_MISMATCH if x*G != y
    $fn:"verify_dlog"(string label, &$buf[u8, 32] public_y, &$buf[u8, 64] proof) -> Result[$void, ZkProofError];                # COMPUTE: 1 double-base mul (Straus), ~110 us
    $fn:"prove_dlog_base"(string label, &$buf[u8, 32] witness_x, &$buf[u8, 32] base_b, &$buf[u8, 32] public_y) -> Result[$buf[u8, 64], ZkProofError];   # COMPUTE: y = x*B for an arbitrary base (e.g. B = H for Pedersen excess proofs)
    $fn:"verify_dlog_base"(string label, &$buf[u8, 32] base_b, &$buf[u8, 32] public_y, &$buf[u8, 64] proof) -> Result[$void, ZkProofError];
    $fn:"batch_verify_dlog"(&$list[$buf[u8, 32]] ys, &$list[$buf[u8, 64]] proofs, string label, &mut OsCsprng rng) -> $handle[Result[$void, ZkProofError]];   # ASYNC: random-linear-combination, one MSM of size 2n+1; failure is ERR_ZK_PROOF_BATCH_VERIFY_FAILED
}

# Chaum-Pedersen: proves log_G(A) == log_B(C) (same secret x with A = x*G and C = x*B) without revealing x. Used for VRF proofs, verifiable decryption and threshold-share validity.
$class: "DleqProof" {
    $fn:"prove"(string label, &$buf[u8, 32] witness_x, &$buf[u8, 32] base_b, &$buf[u8, 32] pub_a, &$buf[u8, 32] pub_c) -> Result[$buf[u8, 64], ZkProofError];   # COMPUTE (4 scalar muls): proof (c || s), 64 B, challenge c = H(label, G, B, A, C, k*G, k*B)
    $fn:"verify"(string label, &$buf[u8, 32] base_b, &$buf[u8, 32] pub_a, &$buf[u8, 32] pub_c, &$buf[u8, 64] proof) -> Result[$void, ZkProofError];   # COMPUTE
}

# Disjunction (CDS94): proves "I know x with y0 = x*G OR I know x with y1 = x*G" and hides which branch holds. Used for ring-style and plaintext-in-set proofs.
$class: "OrProof" {
    $fn:"prove"(string label, u8 known_branch, &$buf[u8, 32] witness_x, &$list[$buf[u8, 32]] public_ys, &mut OsCsprng rng) -> Result[$buf[u8], ZkProofError];   # COMPUTE for <= 8 branches else ASYNC variant `prove_async`; ERR_ZK_PROOF_OR_BRANCH_INVALID if known_branch >= len
    $fn:"verify"(string label, &$list[$buf[u8, 32]] public_ys, &$buf[u8] proof) -> Result[$void, ZkProofError];
}

# Conjunction: proves k independent discrete-log statements with one shared challenge (proof size k*32 + 32).
$class: "AndProof" {
    $fn:"prove"(string label, &$list[$buf[u8, 32]] witnesses, &$list[$buf[u8, 32]] public_ys) -> Result[$buf[u8], ZkProofError];
    $fn:"verify"(string label, &$list[$buf[u8, 32]] public_ys, &$buf[u8] proof) -> Result[$void, ZkProofError];
}
```

- **Schnorr NIZK equations**: prover picks `k` (hedged), sets `R = k*G`, `c = H(label, G, y, R)`, `s = k + c*x`; verifier checks `s*G == R + c*y`. The encoding `(R, s)` (64 B) admits batch verification; the alternative `(c, s)` encoding is not batch-verifiable and is not offered.
- **Soundness/zero-knowledge**: special soundness (two accepting transcripts with the same `R` extract `x`) and honest-verifier zero knowledge in the random-oracle model; the transcript binds `label` and the statement so proofs cannot be replayed across statements.
- **Execution class**: single-statement prove/verify are `COMPUTE` (`< 150 us`); batches and `OrProof` with more than 8 branches are `ASYNC`.

## 27.4 Bulletproofs: `BulletproofRangeProof`, `BulletproofGens`, `BulletproofR1cs`

```vetra
# Public generator vectors G_i, H_i (hash-to-group) shared by prover and verifier; cached in $tier2_dram.
$struct: BulletproofGens {
    u32 gens_capacity;     # n_bits per proof (power of two, <= 64)
    u32 party_capacity;    # max aggregated proofs m (power of two, <= 64)
    $fn:"new"(u32 gens_capacity, u32 party_capacity) -> Result[BulletproofGens, ZkProofError];   # COMPUTE up to 2^12 generators, cached globally by (capacity, label)
}

$class: "BulletproofRangeProof" {
    # Proves committed v in [0, 2^n_bits) via O(log n) Inner Product Argument without trusted setup
    $fn:"prove_u64"(u64 amount, &$buf[u8, 32] blinding, u8 n_bits, Option[Deadline] deadline <- Option::None) -> $handle[Result[(PedersenCommitment, BulletproofRangeProof), ZkProofError]];   # ASYNC: ~2.5-4 ms for n=64 (CPU, AVX-512 IFMA), ~1 ms on GPU MSM
    $fn:"verify"(&PedersenCommitment com, u8 n_bits) -> $handle[Result[$void, ZkProofError]];     # ASYNC: one MSM of size 2n + 2*log2(n) + 7 (~1 ms for n = 64)
    # Aggregated proof for m commitments: proof size grows only by 2 group elements per doubling of m
    $fn:"prove_aggregated"(&$list[u64] amounts, &$list[$buf[u8, 32]] blindings, u8 n_bits) -> $handle[Result[($list[PedersenCommitment], BulletproofRangeProof), ZkProofError]];   # ASYNC; m must be a power of two (pad with zero-value commitments)
    $fn:"verify_aggregated"(&$list[PedersenCommitment] coms, u8 n_bits) -> $handle[Result[$void, ZkProofError]];
    $fn:"batch_verify"(&$list[BulletproofRangeProof] proofs, &$list[PedersenCommitment] coms, u8 n_bits, &mut OsCsprng rng) -> $handle[Result[$void, ZkProofError]];   # ASYNC: one MSM across the batch (~35% cheaper per proof at batch size 64)
    $fn:"size_bytes"(u8 n_bits, u32 m) -> usize;                    # COMPUTE: (2*ceil(log2(n_bits*m)) + 9) * 32
    $fn:"to_bytes"() -> ProofBytes;                            # COMPUTE
    $fn:"from_bytes"(&$buf[u8] raw) -> Result[BulletproofRangeProof, ZkMpcFheError];   # COMPUTE: canonical-scalar and canonical-point checks
}

# Bulletproofs for arbitrary R1CS statements (arithmetic circuits): used for shuffles, set membership and confidential assets.
$class: "BulletproofR1cs" {
    $fn:"new_prover"(&BulletproofGens gens, &$list[PedersenCommitment] input_commitments_hint) -> BulletproofR1cs;   # COMPUTE
    $fn:"prove"(&R1csBuilder cs, &$list[$buf[u8, 32]] witness) -> $handle[Result[$buf[u8], ZkProofError]];   # ASYNC: O(n log n) with n = multiplication gates
    $fn:"verify"(&R1csBuilder cs, &BulletproofGens gens, &$list[PedersenCommitment] inputs, &$buf[u8] proof) -> $handle[Result[$void, ZkProofError]];   # ASYNC: O(n) single MSM
}
```

- **Proof size**: `(2*ceil(log2(n*m)) + 9) * 32` bytes: `n=64, m=1` -> `672 B`; `m=2` -> `736 B`; `m=16` (64-bit) -> `928 B`. The `(A, S, T1, T2)` points, the `2*log2(n*m)` `L_i`/`R_i` points, and the scalars `(tau_x, mu, t_hat, a, b)` form the layout.
- **Verification cost** is linear in `n*m` but a *single* multiscalar multiplication, so `batch_verify` amortizes across proofs; there is no pairing and no trusted setup (security: discrete log in `Ristretto255`, random-oracle model).
- **Invalid width**: `n_bits` not in `{8, 16, 32, 64}` -> `Err(ERR_ZK_MPC_FHE_INVALID_BIT_WIDTH)`; `amount >= 2^n_bits` -> `Err(ERR_ZK_PROOF_RANGE_OUT_OF_BOUNDS)` (the prover refuses rather than emit an unsound proof).
- **Zero-copy**: generators live in `$vmem.$tier2_dram` and are shared (`Arc`-style immutable) across all concurrent provers; per-proof buffers are stack/`$tier0_cache`.

## 27.5 `KzgCommitment` (Kate-Zaverucha-Goldberg over BLS12-381)

```vetra
$struct: KzgOpening { BlsG1Point proof; $buf[u8, 32] eval_y; }

$class: "KzgCommitment" {
    # Kate-Zaverucha-Goldberg polynomial commitment on BLS12-381
    $fn:"commit_poly"(SrsHandle srs, &$list[CtBigUint[4]] coeffs) -> $handle[Result[BlsG1Point, ZkProofError]];                         # ASYNC: MSM of size deg+1 over [tau^i]G1 (monomial basis)
    $fn:"open_at"(SrsHandle srs, &$list[CtBigUint[4]] coeffs, &CtBigUint[4] z_eval_pt) -> $handle[Result[(CtBigUint[4], BlsG1Point), ZkProofError]];   # ASYNC: Horner evaluation + synthetic division by (X - z) + MSM
    $fn:"verify_opening"(&BlsG1Point com, &CtBigUint[4] z, &CtBigUint[4] eval_y, &BlsG1Point pi, SrsHandle srs) -> $handle[Result[$void, ZkProofError]];   # ASYNC: 2 pairings: e(C - y*G1, G2) == e(pi, [tau]G2 - z*G2) (~1.2 ms single core)
    # Batch opening of several polynomials at one point and batch verification of independent openings (random linear combination, 2 pairings in total)
    $fn:"open_batch_same_point"(SrsHandle srs, &$list[$list[CtBigUint[4]]] polys, &CtBigUint[4] z, &CtBigUint[4] gamma) -> $handle[Result[($list[CtBigUint[4]], BlsG1Point), ZkProofError]];
    $fn:"verify_batch"(&$list[BlsG1Point] coms, &$list[CtBigUint[4]] zs, &$list[CtBigUint[4]] ys, &$list[BlsG1Point] pis, SrsHandle srs, &mut OsCsprng rng) -> $handle[Result[$void, ZkProofError]];
    # EIP-4844 blob helpers (4096 field elements of 32 bytes = 131072-byte blob; Lagrange-basis SRS, bit-reversed evaluation domain)
    $fn:"blob_to_commitment"(SrsHandle srs, &$buf[u8] blob) -> $handle[Result[BlsG1Point, ZkProofError]];           # ASYNC: MSM of size 4096 (~25 ms CPU, ~3 ms GPU)
    $fn:"compute_blob_proof"(SrsHandle srs, &$buf[u8] blob, &BlsG1Point commitment) -> $handle[Result[BlsG1Point, ZkProofError]];
    $fn:"verify_blob_proof"(SrsHandle srs, &$buf[u8] blob, &BlsG1Point commitment, &BlsG1Point proof) -> $handle[Result[$void, ZkProofError]];
    $fn:"compute_point_eval_proof"(SrsHandle srs, &$buf[u8] blob, &CtBigUint[4] z) -> $handle[Result[KzgOpening, ZkProofError]];   # barycentric evaluation when z is in the domain: ERR_ZK_PROOF_EVAL_POINT_IN_DOMAIN is returned only if the caller sets `forbid_domain_points`
}
```

- **Sizes**: commitment 48 B, opening proof 48 B, evaluation 32 B (compressed `G1`); SRS for degree `d` needs `d + 1` `G1` points (48 B each, `d = 4095` -> 192 KiB) and two `G2` points for verification.
- **Trusted setup**: `SrsHandle::load` verifies the BLAKE3 digest and performs batched subgroup checks (random-linear-combination, one pairing equation `e([tau^i]G1, G2) == e([tau^{i-1}]G1, [tau]G2)` for consecutive powers, sampled at 2^-128 soundness). A single honest contribution to the ceremony suffices for soundness (1-of-N); the library never produces an SRS itself in the default profile.
- **Zero-copy / tiers**: monomial SRS stays resident in `$tier2_dram` (shared read-only); when a GPU `$pu` exists the first `commit_poly` pins it in `$tier1_vram` and subsequent MSMs reuse it.
- **Errors**: degree above `max_degree` -> `ERR_ZK_PROOF_SRS_DEGREE_TOO_SMALL`; corrupt/short SRS file -> `ERR_ZK_MPC_FHE_SRS_LOAD_FAILED`; wrong digest -> `ERR_ZK_PROOF_SRS_CHECKSUM_MISMATCH`; scalar `>= r` -> `ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW`.

## 27.6 `PlonkCircuitBuilder`

PLONK constraint per row `i`: `qL_i*a_i + qR_i*b_i + qO_i*c_i + qM_i*a_i*b_i + qC_i = 0`, with wire permutation (copy constraints) over a multiplicative subgroup of size `n = 2^k`, KZG commitments, and an optional `PlookupGate` lookup argument.

```vetra
$enum: PlonkGateKind : uint8 { Add = 0, Mul = 1, Const = 2, Boolean = 3, Poseidon2Round = 4, EcAdd = 5, RangeLookup = 6, Custom = 7 }

$struct: PlonkProvingKey   { $buf[u8] bytes; u32 rows_pow2; $buf[u8, 32] vk_digest; }
$struct: PlonkVerifyingKey { $buf[u8] bytes; u32 rows_pow2; u32 num_public_inputs; $buf[u8, 32] digest; }

$class: "PlonkCircuitBuilder" {
    $fn:"new"(u32 max_rows_pow2) -> PlonkCircuitBuilder;                                           # COMPUTE; max rows 2^max_rows_pow2 (<= 2^28 on BLS12-381, bounded by the SRS)
    $fn:"add_mul_gate"(u32 wire_a, u32 wire_b, u32 wire_c) -> $void;                    # COMPUTE: c = a * b
    $fn:"add_add_gate"(u32 wire_a, u32 wire_b, u32 wire_c) -> $void;                    # COMPUTE: c = a + b
    $fn:"add_const_gate"(u32 wire, &CtBigUint[4] value) -> $void;                       # COMPUTE: wire == value
    $fn:"add_boolean_gate"(u32 wire) -> $void;                                          # COMPUTE: wire * (wire - 1) == 0
    $fn:"add_custom_gate"(&$list[CtBigUint[4]] selectors, &$list[u32] wires) -> Result[$void, ZkProofError];   # COMPUTE; selectors define qL, qR, qO, qM, qC (+ optional extra selectors for width-4 UltraPlonk rows)
    $fn:"add_lookup"(u32 wire, &$list[CtBigUint[4]] table) -> Result[$void, ZkProofError];   # COMPUTE: plookup argument (table padded to a power of two)
    $fn:"connect"(u32 wire_x, u32 wire_y) -> Result[$void, ZkProofError];               # COMPUTE: copy constraint x == y (wire permutation sigma)
    $fn:"constrain_public_input"(u32 row_idx) -> $void;
    $fn:"compile"(SrsHandle srs) -> $handle[Result[(PlonkProvingKey, PlonkVerifyingKey), ZkProofError]];   # ASYNC: preprocessing (selector + permutation polynomial commitments)
    $fn:"prove"(&$list[CtBigUint[4]] witness) -> $handle[Result[$buf[u8], ZkProofError]];   # ASYNC: dominated by ~9 MSMs of size n and ~30 NTTs of size 4n; refuses an unsatisfied witness (ERR_ZK_PROOF_CIRCUIT_UNSATISFIED)
    $fn:"verify"(&$buf[u8] vk_bytes, &$list[CtBigUint[4]] pub_inputs, &$buf[u8] proof_bytes) -> $handle[Result[$void, ZkProofError]];   # ASYNC: 2 pairings + ~16 G1 scalar multiplications (~2 ms)
    $fn:"num_rows"() -> u32;                                                                  # COMPUTE
    $fn:"estimate"(SrsHandle srs) -> PlonkCostEstimate;                                      # COMPUTE: gates, MSM sizes, peak $vmem bytes per tier
}

$struct: PlonkCostEstimate { u32 rows; u64 msm_points; u64 ntt_ops; u64 peak_tier2_bytes; u64 peak_tier1_bytes; }
```

- **Proof size**: 9 `G1` points + 6 field elements -> `9*48 + 6*32 = 624 B` on BLS12-381 compressed; independent of circuit size (verification `O(|public inputs|)` field operations + 2 pairings).
- **Public inputs** are field elements `< r`; an input `>= r` is `ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW` (prevents modular aliasing, where `x` and `x + r` would verify identically).
- **Universal SRS**: one SRS of degree `>= n + 5` serves every circuit up to `n` rows (no per-circuit ceremony); `ERR_ZK_PROOF_CIRCUIT_TOO_LARGE` when rows exceed `SrsHandle.max_degree - 5`.
- **Wire discipline**: a wire used as an operand before any gate defines it is `ERR_ZK_PROOF_WIRE_INDEX_INVALID` at `compile` time (never at prove time).

## 27.7 `Groth16Verifier`, `Groth16Prover`, `R1csBuilder`

```vetra
$struct: R1csTerm { u32 var; $buf[u8, 32] coeff; }          # coefficient little-endian < r; var 0 is the constant one

$class: "R1csBuilder" {
    $fn:"new"(ZkCurve curve) -> Result[R1csBuilder, ZkMpcFheError];                              # COMPUTE; Bls12_381 or Bn254
    $fn:"alloc_public"() -> u32;                                                        # COMPUTE
    $fn:"alloc_private"() -> u32;
    $fn:"add_constraint"(&$list[R1csTerm] a, &$list[R1csTerm] b, &$list[R1csTerm] c) -> Result[$void, ZkProofError];   # COMPUTE: <A,z> * <B,z> == <C,z>
    $fn:"num_constraints"() -> u32;
    $fn:"is_satisfied"(&$list[CtBigUint[4]] assignment) -> bool;                          # COMPUTE: debugging helper, O(nnz)
}

$struct: Groth16ProvingKey   { $buf[u8] bytes; u32 num_constraints; u32 num_public; }
$struct: Groth16VerifyingKey { $buf[u8] bytes; u32 num_public; $buf[u8, 32] digest; }

$class: "Groth16Setup" {
    # Circuit-specific setup: produces toxic waste (tau, alpha, beta, gamma, delta). Single-party use is $unsafe_legacy (test networks only); production setups are MPC ceremonies.
    $fn:"local_unsafe"(&R1csBuilder cs, &mut OsCsprng rng) -> $handle[Result[(Groth16ProvingKey, Groth16VerifyingKey), ZkProofError]];   # ASYNC; requires $unsafe_legacy
    $fn:"ceremony_contribute"(&Groth16ProvingKey prev, &mut OsCsprng rng) -> $handle[Result[(Groth16ProvingKey, $buf[u8]), ZkProofError]];   # ASYNC: phase-2 contribution; returns the new key and a contribution proof; toxic share is zeroized on return
    $fn:"ceremony_verify"(&Groth16ProvingKey prev, &Groth16ProvingKey next, &$buf[u8] contribution_proof) -> $handle[Result[$void, ZkProofError]];
}

$class: "Groth16Prover" {
    $fn:"prove"(&Groth16ProvingKey pk, &R1csBuilder cs, &$list[CtBigUint[4]] assignment, &mut OsCsprng rng, ProverConfig cfg <- ProverConfig {}) -> $handle[Result[ProofBytes, ZkProofError]];   # ASYNC: 3 MSMs over G1, 1 over G2, 7 NTTs of size n (~ n log n); rerandomized with fresh (r, s) so proofs of the same statement differ
}

$cls: "Groth16Verifier" {
    $static $method: "from_vk_bytes"(&$buf[u8] vk_bytes) -> Result[Groth16Verifier, ZkMpcFheError];                # COMPUTE: validates every vk element is in the prime-order subgroup
    $mtd:"verify"(&$buf[u8] proof_bytes, $list[$list[u8]] public_inputs) -> $handle[Result[$void, ZkProofError]];   # ASYNC: 3 Miller loops + 1 final exponentiation (e(alpha, beta) is precomputed in `prepare`) + MSM over |public_inputs| IC points
    $mtd:"verify_batch"($list[$buf[u8]] proofs, $list[$list[$list[u8]]] public_inputs, &mut OsCsprng rng) -> $handle[Result[$void, ZkProofError]];   # ASYNC: random linear combination, n+2 Miller loops, 1 final exponentiation
    $mtd:"prepare"() -> $void;                                                                              # COMPUTE: caches the prepared vk (e(alpha, beta), -gamma, -delta line functions)
    $mtd:"proof_len"() -> usize;                                                                               # COMPUTE: 192 (BLS12-381 compressed) / 128 (BN254 compressed) / 256 (BN254 uncompressed EVM encoding)
}
```

- **Verification equation**: `e(A, B) == e(alpha, beta) * e(sum_i pub_i * IC_i, gamma) * e(C, delta)`; `A, C` in `G1`, `B` in `G2`. Every proof element is checked for curve membership **and** prime-order subgroup before pairing; public inputs `>= r` are rejected (`ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW`).
- **Sizes**: proof `192 B` on BLS12-381 (48 + 96 + 48, compressed), `128 B` on BN254 compressed (`256 B` uncompressed as consumed by EVM precompiles `0x06`/`0x07`/`0x08`).
- **Malleability**: Groth16 proofs are re-randomizable; the proof bytes must never be used as a unique identifier or nullifier; bind uniqueness through a public input (nullifier) instead. (`verify` accepts any valid proof of the statement.)
- **Prover memory**: proving key `~ (4n + m) G1 + n G2` elements; for `n = 2^22` constraints on BLS12-381 about 0.4 GiB in `$tier2_dram` (spills `$tier3_cxl` first, `$tier5_storage` as last resort via `ProverConfig.vmem_tier_hint`).

## 27.8 `FriStarkProver` (transparent, post-quantum)

```vetra
# Goldilocks field p = 2^64 - 2^32 + 1 (2-adicity 32; multiplicative generator 7; quadratic extension x^2 - 7 for challenge soundness).
$struct: FriParams {
    u32 blowup_factor;          # rate rho = 1/blowup; power of two in [2, 64]; default 8
    u32 num_queries;            # default 28 for blowup 16
    u8 grinding_bits;           # proof-of-work bits (default 16)
    u8 folding_factor_log2;     # 1 (fold by 2) .. 4 (fold by 16)
    u32 final_poly_degree_log2; # FRI stops when the polynomial has degree < 2^this (default 5)
    HashAlg merkle_hash;        # Blake3_256 (default, fastest) or Poseidon2 (recursion-friendly)
    $fn:"conjectured_security_bits"() -> u32;   # COMPUTE: num_queries * log2(blowup) + grinding_bits
    $fn:"proven_security_bits"() -> u32;        # COMPUTE: Johnson-bound estimate: num_queries * log2(blowup) / 2 + grinding_bits (capped by the extension-field size)
}

# Algebraic Intermediate Representation: width columns, a transition constraint polynomial and boundary constraints.
$trait: Air {
    $fn:"trace_width"() -> u32;
    $fn:"constraint_degree"() -> u32;     # max total degree of the transition constraints (2..8)
    $fn:"evaluate_transition"(&$list[u64] current_row, &$list[u64] next_row, &mut $list[u64] out_residuals) -> $void;   # COMPUTE; all residuals must be 0
    $fn:"boundary_constraints"() -> $list[(u32, u64, u64)];   # (column, row, value)
}

$struct: AirTrace { $list[$list[u64]] columns; u32 rows_log2; }

$class: "FriStarkProver" {
    # Post-quantum transparent STARK prover via Reed-Solomon LDE & FRI folding over Goldilocks field
    $fn:"prove_air_trace"(u32 blowup_factor, &$list[$list[u64]] execution_trace) -> $handle[Result[$buf[u8], ZkProofError]];   # ASYNC: legacy convenience form (default FriParams, generic AIR from the trace shape)
    $fn:"prove"(&dyn Air air, &AirTrace trace, FriParams params, ProverConfig cfg <- ProverConfig {}) -> $handle[Result[ProofBytes, ZkProofError]];   # ASYNC: O(T * B * log(T * B)) with trace length T and blowup B; LDE columns held in $tier1_vram/$tier2_dram
    $fn:"verify_stark"(&$buf[u8] proof_bytes, &$list[u64] public_boundary) -> $handle[Result[$void, ZkProofError]];            # ASYNC: O(num_queries * log^2(T * B)) hashes (a few ms)
    $fn:"verify"(&dyn Air air, &ProofBytes proof, FriParams params, &$list[u64] public_boundary) -> $handle[Result[$void, ZkProofError]];
    $fn:"estimate"(&dyn Air air, u32 rows_log2, FriParams params) -> StarkCostEstimate;       # COMPUTE: proof bytes, peak bytes per $vmem tier, NTT size
}

$struct: StarkCostEstimate { u64 proof_bytes; u64 peak_tier1_bytes; u64 peak_tier2_bytes; u32 ntt_log_size; }
```

- **Trace constraints**: `rows` must be a power of two `>= 8` and every column the same length (`ERR_ZK_PROOF_TRACE_SHAPE`); a violated transition/boundary constraint makes the prover stop before the LDE (`ERR_ZK_PROOF_AIR_CONSTRAINT_VIOLATED` with the failing row in the diagnostic).
- **Parameter safety**: `FriParams` giving fewer than the requested `SecurityLevel` bits is `ERR_ZK_PROOF_FRI_PARAMS_INSECURE` (the check uses `proven_security_bits` under `fips_only`, `conjectured_security_bits` otherwise).
- **Proof size** (blowup 16, 28 queries, 2^20 rows, width 80): ~`120-180 KiB`; scales as `O(num_queries * log^2(T * B))` Merkle paths; recursion-friendly `Poseidon2` Merkle hashing trades proof size (+35%) for a cheaper in-circuit verifier.
- **Algorithm outline** (stage names match the `$pl` pipeline in Section 30): interpolate columns (inverse NTT, size `T`), coset-LDE to size `T * B` (forward NTT on a coset of generator `7`), commit by Merkle tree over rows (`merkle_hash`), derive the constraint-combination randomness from the transcript, compose the quotient polynomial, commit, DEEP-sample at an out-of-domain point, run FRI folding rounds (each round commits one layer and folds by `2^folding_factor_log2`), grind, open `num_queries` paths. Verification replays the transcript, checks the grinding PoW, Merkle paths, and each fold equation.

---

# 28. MULTI-PARTY COMPUTATION (`$std::crypto::mpc`)

All MPC rounds are network-bound and therefore `ASYNC`: a round function returns a `$handle[Result[T, MpcError]]` that completes when the required peer messages have arrived or the round deadline expires (`ERR_MPC_CHANNEL_TIMEOUT`). Local combination steps (adding shares, checking one commitment) are `COMPUTE`.

## 28.1 Sessions, channels and security models

```vetra
$enum: SecurityModel : uint8 {
    SemiHonest     = 0,   # honest-but-curious: parties follow the protocol; cheapest
    Malicious      = 1,   # arbitrary deviation with abort (security with abort); adds consistency checks / MACs / cut-and-choose
    IdentifiableAbort = 2 # malicious + the culprit is named (blame): ERR_MPC_BLAME_DETECTED carries the party id
}

$struct: SessionId {
    $buf[u8, 32] bytes;      # H(protocol label || participant list || nonce); bound into every message (ERR_MPC_SESSION_ID_MISMATCH on replay)
    $fn:"from_label"(string label, &$buf[u8, 16] nonce) -> SessionId;     # COMPUTE: BLAKE3-derive-key(label, nonce); every party must feed the same label and the coordinator-chosen nonce
}

$struct: MpcPartyConfig {
    u16 party_id;             # 1..=total_parties
    u16 total_parties;
    u16 threshold;            # t of n (threshold-protocols); 0 for protocols without a threshold
    SecurityModel model;
    u32 round_timeout_ms;     # default 30000
}

# Authenticated, confidential, ordered point-to-point channel between parties. Implementations: TLS 1.3 (std-crypto-secure-transport-library.md), QUIC streams, in-process loopback for tests.
$trait: MpcChannel {
    $fn:"send"(u16 to_party, &$buf[u8] msg) -> $handle[Result[$void, MpcError]];          # ASYNC
    $fn:"recv"(u16 from_party) -> $handle[Result[$buf[u8], MpcError]];                     # ASYNC
    $fn:"broadcast_consistent"(&$buf[u8] msg) -> $handle[Result[$list[$buf[u8]], MpcError]];   # ASYNC: echo-broadcast; all honest parties get the same vector or abort (needed by DKG / blame)
    $fn:"close"() -> $void;                                                                 # COMPUTE
}
```

## 28.2 Oblivious transfer: `BaseObliviousTransfer`, `OtExtension`

```vetra
$class: "BaseObliviousTransfer" {
    # 1-out-of-2 base OT: SimplestOT (Chou-Orlandi 2015) over Ristretto255. Used only for the 128 "seed" OTs that bootstrap OT extension.
    $fn:"sender_setup"(&mut OsCsprng rng) -> Result[(Zeroizing[$buf[u8, 32]], $buf[u8, 32]), MpcError];    # COMPUTE: a <- Z_q, A = a*G; returns (a, A)
    $fn:"receiver_choose"(bool choice_bit, &$buf[u8, 32] sender_msg, &mut OsCsprng rng) -> Result[($buf[u8, 32], Zeroizing[$buf[u8, 32]]), MpcError];   # COMPUTE: B = b*G + c*A; returns (B, key_c = H(b*A)); ERR_MPC_OT_BASE_FAILED if A is not a canonical Ristretto point
    $fn:"sender_keys"(&Zeroizing[$buf[u8, 32]] a, &$buf[u8, 32] sender_pub, &$buf[u8, 32] receiver_msg) -> Result[(Zeroizing[$buf[u8, 32]], Zeroizing[$buf[u8, 32]]), MpcError];   # COMPUTE: (k0, k1) = (H(a*B), H(a*(B - A)))
}

$enum: OtExtensionKind : uint8 { Iknp = 0, Kos15 = 1, SilentVole = 2 }   # Iknp: semi-honest; Kos15: malicious with a 128-bit correlation check; SilentVole: reserved (not implemented, UNSUPPORTED)

$class: "OtExtension" {
    # Turns kappa = 128 base OTs into millions of 1-out-of-2 string OTs using only AES-NI/ARMv8-CE and hashing (~10-20 M OT/s per core).
    $fn:"run_sender"(&mut dyn MpcChannel ch, u16 peer, OtExtensionKind kind, &$list[($buf[u8, 16], $buf[u8, 16])] messages) -> $handle[Result[$void, MpcError]];   # ASYNC: sender holds message pairs
    $fn:"run_receiver"(&mut dyn MpcChannel ch, u16 peer, OtExtensionKind kind, &$buf[u8] choice_bits) -> $handle[Result[$list[$buf[u8, 16]], MpcError]];          # ASYNC: receiver obtains one message per choice bit (bit-packed)
    $fn:"random_ot_sender"(&mut dyn MpcChannel ch, u16 peer, u32 count) -> $handle[Result[$list[($buf[u8, 16], $buf[u8, 16])], MpcError]];                        # ASYNC: correlated/random OT (feeds GMW AND gates and Beaver-triple generation)
    $fn:"random_ot_receiver"(&mut dyn MpcChannel ch, u16 peer, &$buf[u8] choice_bits) -> $handle[Result[$list[$buf[u8, 16]], MpcError]];
}
```

- **Cost model**: base OT: 2 scalar multiplications per party per OT (~0.2 ms); extension: per OT 1 AES-based hash on each side and `kappa/8 = 16` bytes of communication (IKNP) -> 1 M OTs ≈ 16 MB, ~100 ms on a LAN. `Kos15` adds a `kappa + s` (s = 40) bit check using GF(2^128) multiplication (`PCLMULQDQ` / `PMULL`); failure -> `ERR_MPC_OT_CORRELATION_CHECK_FAILED`.
- **Memory**: the bit-matrix transposition works on 128 x 128 bit blocks held in `$tier0_cache`; large OT batches are chunked at `2^20` OTs to bound `$tier2_dram`.

## 28.3 Yao garbled circuits (`YaoGarbledCircuit`, `NetlistIr`)

```vetra
$enum: GateKind : uint8 { And = 0, Xor = 1, Xnor = 2, Not = 3, Or = 4, Nand = 5, Nor = 6, Mux = 7, Const0 = 8, Const1 = 9 }

# Netlist in Bristol Fashion (SCALE-MAMBA) syntax:  "<num_gates> <num_wires>\n<num_input_values> <bits_each...>\n<num_output_values> <bits_each...>\n\n2 1 a b c XOR\n..."
$struct: NetlistIr {
    u32 num_gates;
    u32 num_wires;
    $list[u32] input_bits;        # bits per input value (party 0 first)
    $list[u32] output_bits;
    $list[(GateKind, u32, u32, u32)] gates;   # (kind, in_a, in_b, out); Not has in_b == in_a; Mux uses three inputs via a MUX expansion into AND/XOR
    $fn:"parse"(string bristol_text) -> Result[NetlistIr, MpcError];          # COMPUTE; ERR_ZK_MPC_FHE_NETLIST_PARSE_ERROR on syntax errors, ERR_MPC_NETLIST_CYCLE on a combinational loop, ERR_MPC_NETLIST_UNSUPPORTED_GATE for unknown kinds
    $fn:"and_count"() -> u64;                                            # COMPUTE: number of AND-type gates (the only gates that cost communication/ciphertexts)
}

$struct: GarbledCircuit {
    $buf[u8] tables;                 # 2 x 16 B ciphertexts per AND gate (half-gates); 0 B per XOR/NOT (free-XOR)
    $buf[u8] output_decoding;        # one permute bit per output wire (bit-packed)
    $buf[u8, 32] netlist_digest;     # H(netlist), checked on evaluate (ERR_MPC_GARBLED_TABLE_INVALID on mismatch)
}

$struct: GarblerSecrets { Zeroizing[$buf[u8, 16]] delta; $list[($buf[u8, 16], $buf[u8, 16])] input_labels; }   # global free-XOR offset delta (LSB = 1) and the (label0, label1) pairs of the garbler's inputs

$class: "YaoGarbledCircuit" {
    # Half-gates (Zahur-Rosulek-Evans 2015) + free-XOR (Kolesnikov-Schneider 2008) + point-and-permute + fixed-key AES hash (JustGarble / Guo et al. 2020 tweakable circular-correlation-robust hash)
    $fn:"garble"(&NetlistIr netlist, &mut OsCsprng rng) -> $handle[Result[(GarbledCircuit, GarblerSecrets), MpcError]];                 # ASYNC: ~15-25 ns per AND gate per core (AES-NI); parallel over topological levels
    $fn:"encode_inputs"(&GarblerSecrets secrets, u32 input_index, &$buf[u8] bits) -> Result[$list[$buf[u8, 16]], MpcError];            # COMPUTE: selects the label matching each of the garbler's own input bits
    $fn:"evaluate"(&GarbledCircuit gc, &NetlistIr netlist, $list[$buf[u8, 16]] active_labels) -> $handle[Result[$buf[u8], MpcError]];  # ASYNC: ~10-15 ns per AND gate; returns the decoded output bits, ERR_MPC_LABEL_DECODE_FAILED if an output label matches neither label
    $fn:"transfer_evaluator_inputs"(&mut dyn MpcChannel ch, u16 peer, &GarblerSecrets secrets, u32 input_index) -> $handle[Result[$void, MpcError]];   # ASYNC: one OT per evaluator input bit (OtExtension)
    $fn:"evaluator_obtain_labels"(&mut dyn MpcChannel ch, u16 peer, &$buf[u8] choice_bits) -> $handle[Result[$list[$buf[u8, 16]], MpcError]];     # ASYNC
    $fn:"run_two_party"(&mut dyn MpcChannel ch, u16 peer, &NetlistIr netlist, SecurityModel model, &$buf[u8] my_input_bits, bool i_am_garbler) -> $handle[Result[$buf[u8], MpcError]];   # ASYNC: end-to-end driver (garble, send tables, OT, evaluate, decode); Malicious = authenticated garbling / cut-and-choose depending on `model`
}
```

- **Sizes and speed**: a 128-bit-AES Bristol circuit has 6400 AND gates -> `6400 * 32 B = 200 KiB` of tables; one garble + evaluate pair takes < 0.3 ms single-core plus one OT-extension round for the evaluator's 128 key bits. AND gates dominate; XOR/NOT are free.
- **Security**: `SemiHonest` gives security against a passive garbler/evaluator; `Malicious` uses authenticated garbling (WRK17-style) for 2PC or cut-and-choose with `s = 40` statistical bits when `model == Malicious` and the circuit is small; `IdentifiableAbort` additionally names the cheater when a verifiable check fails.
- **Label hygiene**: `delta` and all label pairs are `Zeroizing` and never serialized; only active labels cross the channel; the output-decoding table is sent to the evaluator only after the evaluation commitment (to prevent selective-failure leakage of the garbler's inputs, the evaluator's inputs go through OT *before* tables are revealed).

## 28.4 Secret sharing and verifiable secret sharing

```vetra
# Additive sharing over Z_{2^64} (fast, wraps) or over a prime field Fr (needed for threshold crypto); Shamir for t-of-n.
$enum: ShareRing : uint8 { Z2k64 = 0, FrBls12_381 = 1, FrRistretto255 = 2, GF2_128 = 3 }

$struct: Share { u16 index; ShareRing ring; Zeroizing[$buf[u8, 32]] value; }

$class: "SecretSharing" {
    $fn:"additive_split"(ShareRing ring, &$buf[u8, 32] secret, u16 n, &mut OsCsprng rng) -> Result[$list[Share], MpcError];       # COMPUTE: n-1 random shares + 1 correction share
    $fn:"additive_reconstruct"(&$list[Share] shares) -> Result[Zeroizing[$buf[u8, 32]], MpcError];                                 # COMPUTE
    $fn:"shamir_split"(ShareRing ring, &$buf[u8, 32] secret, u16 threshold, u16 n, &mut OsCsprng rng) -> Result[$list[Share], MpcError];   # COMPUTE: polynomial of degree threshold-1 with f(0) = secret, shares f(1..n); ERR_MPC_THRESHOLD_INVALID if threshold == 0 or > n
    $fn:"shamir_reconstruct"(&$list[Share] shares) -> Result[Zeroizing[$buf[u8, 32]], MpcError];                                   # COMPUTE: Lagrange at 0 (O(k^2)); duplicates -> ERR_MPC_PARTY_ID_INVALID
    $fn:"lagrange_coefficient"(ShareRing ring, u16 i, &$list[u16] signer_set) -> Result[$buf[u8, 32], MpcError];                   # COMPUTE: lambda_i = prod_{j != i} j / (j - i); used by threshold signing
    $fn:"add_shares"(&Share a, &Share b) -> Result[Share, MpcError];                                                              # COMPUTE: local, linear
    $fn:"scale_share"(&Share a, &$buf[u8, 32] public_k) -> Share;                                                                  # COMPUTE
}

# Feldman VSS: commitments C_j = a_j * G to the coefficients allow each recipient to check its share; binding but only computationally hiding.
$struct: FeldmanCommitments { $list[$buf[u8, 32]] coeff_commitments; }

$class: "FeldmanVss" {
    $fn:"deal"(&$buf[u8, 32] secret, u16 threshold, u16 n, &mut OsCsprng rng) -> Result[($list[Share], FeldmanCommitments), MpcError];   # COMPUTE: n + threshold fixed-base muls
    $fn:"verify_share"(&Share share, &FeldmanCommitments comms) -> Result[$void, MpcError];                                       # COMPUTE: share*G == sum_j index^j * C_j (one MSM of size threshold); ERR_MPC_SHARE_VERIFICATION_FAILED
}

# Pedersen VSS: perfectly hiding (uses the Pedersen second generator H); the basis of FROST-DKG-style key generation without trusted dealer.
$class: "PedersenVss" {
    $fn:"deal"(&$buf[u8, 32] secret, u16 threshold, u16 n, &mut OsCsprng rng) -> Result[($list[(Share, Share)], $list[$buf[u8, 32]]), MpcError];   # COMPUTE: (share, blinding share) pairs + commitments
    $fn:"verify_share"(&Share share, &Share blinding_share, &$list[$buf[u8, 32]] commitments) -> Result[$void, MpcError];        # COMPUTE
}
```

- **Ring/size notes**: `Z2k64` additive shares add and multiply with plain `u64` wrap-around (used for integer ML inference with fixed-point truncation); Shamir and VSS need a field (`Fr`), because Lagrange interpolation divides.
- **Hygiene**: shares are `Zeroizing`; the same `index` may not appear twice in a reconstruction set; fewer than `threshold` shares reconstruct nothing (information-theoretically hiding: all secrets are equally likely).
- **Relation**: byte-oriented Shamir over GF(256) for key backup is `ShamirSecretShare` in [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md); this module's `shamir_*` works over the scalar fields of the curves used by the other primitives.

## 28.5 Beaver triples and SPDZ-style arithmetic MPC

```vetra
$struct: BeaverTriple { Share a; Share b; Share c; }   # c = a * b (shared); each party holds one share of each

$class: "BeaverPool" {
    $fn:"new"(ShareRing ring, MpcPartyConfig cfg) -> BeaverPool;                                                                   # COMPUTE
    $fn:"generate_ot"(&mut dyn MpcChannel ch, u32 count) -> $handle[Result[$void, MpcError]];                                # ASYNC: Gilboa multiplication from random OTs (2 parties), ~64 OTs per Z2k64 triple
    $fn:"generate_he"(&mut dyn MpcChannel ch, &BfvContext he, u32 count) -> $handle[Result[$void, MpcError]];               # ASYNC: BFV-based triples (n parties), SPDZ-style sacrifice check in Malicious mode
    $fn:"available"() -> u64;                                                                                                 # COMPUTE
    $fn:"take"() -> Result[BeaverTriple, MpcError];                                                                       # COMPUTE: ERR_MPC_BEAVER_TRIPLES_EXHAUSTED when empty
}

$class: "ArithmeticMpc" {
    $fn:"new"(MpcPartyConfig cfg, ShareRing ring) -> ArithmeticMpc;                                                                # COMPUTE
    $fn:"input"(&mut dyn MpcChannel ch, u16 owner, Option[$buf[u8, 32]] value) -> $handle[Result[Share, MpcError]];           # ASYNC: owner secret-shares its value, others receive their share
    $fn:"mul"(&mut dyn MpcChannel ch, &mut BeaverPool pool, &Share x, &Share y) -> $handle[Result[Share, MpcError]];        # ASYNC: one round: open d = x - a and e = y - b, z = c + d*b + e*a (+ d*e at party 1)
    $fn:"open"(&mut dyn MpcChannel ch, &Share x) -> $handle[Result[$buf[u8, 32], MpcError]];                                # ASYNC: broadcast shares and reconstruct; in Malicious mode followed by a batched MAC check (ERR_MPC_MAC_CHECK_FAILED)
    $fn:"open_checked"(&mut dyn MpcChannel ch, &$list[Share] xs) -> $handle[Result[$list[$buf[u8, 32]], MpcError]];        # ASYNC: SPDZ-style: reveals xs then verifies sum_i r_i * (mac_i - alpha * x_i) == 0 with one random combination
}
```

- **Multiplication identity**: with `d = x - a`, `e = y - b` opened publicly, `x*y = c + d*b + e*a + d*e`; local operations on shares are linear, so one round per multiplication layer. Circuit depth, not size, drives latency (depth 20 -> 20 round trips).
- **Malicious security**: `Malicious` adds an information-theoretic MAC `m(x) = alpha * x` per share (global key `alpha` secret-shared); checking one random linear combination of all opened values catches a deviation except with probability `2^-s` (default `s = 40`); the sacrifice step during triple generation discards `b` of every `b + 1` suspicious triples.

## 28.6 Threshold signing and distributed key generation

```vetra
# Single-use signing nonces are a linear (non-Copy) type: `round2_share` consumes them, so reuse is a compile-time error; the runtime check `ERR_MPC_NONCE_REUSE` covers deserialised copies.
$struct: SigningNonces      { Zeroizing[$buf[u8, 32]] hiding; Zeroizing[$buf[u8, 32]] binding; }
$struct: SigningCommitment  { u16 party_id; $buf[u8, 32] hiding_point; $buf[u8, 32] binding_point; }
$struct: SignatureShare     { u16 party_id; $buf[u8, 32] z_i; }
$struct: KeyPackage         { u16 party_id; Zeroizing[$buf[u8, 32]] secret_share; $buf[u8, 32] verifying_share; $buf[u8, 32] group_public_key; u16 threshold; u16 total; }

$enum: FrostCiphersuite : uint8 { Ristretto255Sha512 = 0, Ed25519Sha512 = 1, Secp256k1Sha256 = 2, P256Sha256 = 3, Ed448Shake256 = 4 }   # RFC 9591 ciphersuites; signatures verify with the ordinary Schnorr/EdDSA verifier of dh-ecc

$class: "MpcThresholdSigner" {
    $fn:"new"(u32 threshold, u32 total_parties, u32 party_id) -> Result[MpcThresholdSigner, MpcError];                             # COMPUTE: threshold == 0 or > total_parties -> ERR_MPC_THRESHOLD_INVALID; party_id not in 1..=total -> ERR_MPC_PARTY_ID_INVALID
    $fn:"with_key"(KeyPackage key, FrostCiphersuite suite) -> Result[MpcThresholdSigner, MpcError];                                 # COMPUTE
    $fn:"round1_commit"(&mut OsCsprng rng) -> Result[(SigningNonces, SigningCommitment), MpcError];                      # COMPUTE: samples (d_i, e_i) hedged by the key share; D_i = d_i*G, E_i = e_i*G (2 fixed-base muls, ~90 us); the legacy `msg` argument moved to round 2 (RFC 9591 binds the message only in round 2)
    $fn:"round2_share"(SigningNonces nonces, &$buf[u8] msg, &$list[SigningCommitment] commitments) -> Result[SignatureShare, MpcError];   # COMPUTE: rho_i = H1(i, msg, B); R = sum(D_j + rho_j*E_j); c = H2(R, Y, msg); z_i = d_i + e_i*rho_i + lambda_i*s_i*c; consumes the nonces; ERR_MPC_SIGNING_SET_INVALID if |commitments| < threshold
    $fn:"verify_share"(&SignatureShare share, &SigningCommitment commit, &$list[SigningCommitment] commitments, &$buf[u8] msg) -> Result[$void, MpcError];   # COMPUTE: z_i*G == D_i + rho_i*E_i + c*lambda_i*Y_i; failing share -> ERR_MPC_BLAME_DETECTED naming party_id
    $fn:"combine_signature"(&$list[SignatureShare] shares, &$list[SigningCommitment] commitments, &$buf[u8] msg) -> Result[$buf[u8, 64], MpcError];   # COMPUTE: z = sum z_i; signature (R, z); the output is verified before it is returned (one Schnorr verify, ~110 us); a bad share without a prior verify_share -> single generic ERR_ZK_MPC_FHE_INVALID_PROOF
    $fn:"verify_signature"(FrostCiphersuite suite, &$buf[u8, 32] group_public_key, &$buf[u8] msg, &$buf[u8, 64] sig) -> Result[$void, MpcError];   # COMPUTE: ordinary single-signer Schnorr/EdDSA verification of the aggregate signature (~110 us)
    $fn:"sign_session"(&mut dyn MpcChannel ch, &$buf[u8] msg, &$list[u16] signer_set) -> $handle[Result[$buf[u8, 64], MpcError]];   # ASYNC: runs the whole FSM `mpc_threshold_sign_fsm` (two network rounds + coordinator aggregation) and returns the signature
}

# Distributed key generation without a trusted dealer (FROST-DKG = Pedersen DKG with Schnorr proofs of knowledge of the constant terms).
$struct: DkgRound1Package { u16 sender; $list[$buf[u8, 32]] coeff_commitments; $buf[u8, 64] pok_signature; }
$struct: DkgRound2Package { u16 sender; u16 receiver; $buf[u8] encrypted_share; }   # share f_sender(receiver) encrypted to the receiver (HPKE / the channel's AEAD)

$class: "DkgSession" {
    $fn:"new"(MpcPartyConfig cfg, FrostCiphersuite suite, SessionId sid) -> Result[DkgSession, MpcError];                           # COMPUTE
    $fn:"round1"(&mut OsCsprng rng) -> Result[DkgRound1Package, MpcError];                                               # COMPUTE: random polynomial of degree t-1, commitments, PoK of the constant term
    $fn:"round2"(&$list[DkgRound1Package] all_round1) -> Result[$list[DkgRound2Package], MpcError];                      # COMPUTE: verifies every PoK; encrypts shares; mismatch -> ERR_MPC_COMMITMENT_MISMATCH / ERR_MPC_DKG_COMPLAINT_UPHELD
    $fn:"finalize"(&$list[DkgRound2Package] received) -> Result[KeyPackage, MpcError];                                   # COMPUTE: sums received shares, Feldman-verifies each; group key Y = sum of constant-term commitments
    $fn:"run"(&mut dyn MpcChannel ch) -> $handle[Result[KeyPackage, MpcError]];                                              # ASYNC: both rounds over `broadcast_consistent` + private sends
}

$struct: $state_mpc_keygen_r1   { u32 parties_joined; u32 threshold_t; }
$struct: $state_mpc_nonce_r2    { string session_id; u32 nonces_received; }
$struct: $state_mpc_partial_r3  { u32 shares_collected; u32 threshold_t; }
$struct: $state_mpc_sig_ready   { $buf[u8, 64]: final_signature; bool verified; }
$struct: $state_mpc_aborted     { u16 misbehaving_party_id; string reason; }

$stmac: ($name <- "mpc_threshold_sign_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_mpc_keygen_r1, $struct:$state_mpc_nonce_r2,
        $struct:$state_mpc_partial_r3, $struct:$state_mpc_sig_ready,
        $struct:$state_mpc_aborted
    ];
    $init: $struct:$state_mpc_keygen_r1;
    $transition: (from: $state_mpc_keygen_r1,  to: $state_mpc_nonce_r2,   on: keyshares_committed);
    $transition: (from: $state_mpc_nonce_r2,   to: $state_mpc_partial_r3, on: nonces_aggregated);
    $transition: (from: $state_mpc_partial_r3, to: $state_mpc_sig_ready,  on: threshold_met, if: $state_mpc_partial_r3.shares_collected >= $state_mpc_partial_r3.threshold_t);
    $transition: (from: *,                    to: $state_mpc_aborted,    on: blame_detected);
}
```

- **FSM correction**: the guard of the pre-existing machine compared `shares_collected` with the literal `2u`; it now compares with `threshold_t` carried by `$state_mpc_partial_r3` (a literal is correct only for 2-of-n). Any state may enter `$state_mpc_aborted` via `blame_detected` (wildcard `from: *`); the aborted state is terminal and zeroizes the party's nonces and shares.
- **Nonce safety**: nonce reuse across two messages reveals the secret share (`s_i = (z_i - z_i') / (c*lambda_i - c'*lambda_i)`-style extraction); therefore nonces are consumed by value, never serialized by default and are bound to `SessionId`.
- **Security model**: unforgeability under adaptive corruption of `< threshold` parties in the random-oracle model for FROST (two-round, one-message-at-a-time), robust-with-abort: a cheating signer is identified by `verify_share`; the coordinator may drop and retry with a different signer set. Concurrent signing sessions need the binding-factor (`rho`) construction used here (the 2-round FROST variant without it is vulnerable to ROS-style attacks).
- **Round latency**: 2 round trips + local `~200 us` of EC arithmetic per signer; signature size 64 B, indistinguishable from a single-signer signature (`Ed25519`/`secp256k1-tr`).

> **PENDING CONVENTION (R2-F1-04)**: trait objects (`&mut dyn MpcChannel`, `&dyn Air`) and the concurrent join of several `$handle`s through a tuple (`($handle[A] h1, $handle[B] h2) <-- (f(), g())`, used in Section 33.3) are used as in other std docs; the exact `dyn` spelling and a `$join`-style combinator are not defined in conventions (proposed: `$join(h1, h2, h3).await?` returning a tuple).

## 28.7 Private set intersection

```vetra
$enum: PsiVariant : uint8 { EcdhDh = 0, KkrtOprf = 1 }   # EcdhDh: semi-honest, O(n) group elements; KkrtOprf: batched OPRF over OT extension, fastest for large sets

$class: "PsiProtocol" {
    $fn:"run_sender"(&mut dyn MpcChannel ch, u16 peer, PsiVariant variant, &$list[$buf[u8]] items, SecurityModel model) -> $handle[Result[$void, MpcError]];    # ASYNC: sender learns nothing but |receiver set|
    $fn:"run_receiver"(&mut dyn MpcChannel ch, u16 peer, PsiVariant variant, &$list[$buf[u8]] items, SecurityModel model) -> $handle[Result[$list[$buf[u8]], MpcError]];   # ASYNC: receiver learns the intersection only
    $fn:"cardinality_only"(&mut dyn MpcChannel ch, u16 peer, &$list[$buf[u8]] items) -> $handle[Result[u64, MpcError]];                                       # ASYNC: PSI-cardinality (shuffled second round)
}
```

- **ECDH-PSI**: `A -> B: { H(x)^a }`, `B -> A: { H(x)^{ab} } (shuffled) and { H(y)^b }`; `A` computes `{ H(y)^{ba} }` and intersects: `32 * (|X| + 2|Y|)` bytes (`Ristretto255` hash-to-group), `O(n)` scalar multiplications (~35 us each). Sets above the negotiated bound are `ERR_MPC_PSI_SET_TOO_LARGE`.
- **KKRT**: cuckoo-hash the receiver set into `1.27 n` bins with 3 hash functions, run one OPRF evaluation per bin through `OtExtension`; ~`n * 100` bytes and sub-microsecond per element on a LAN.

---

# 29. HOMOMORPHIC ENCRYPTION (`$std::crypto::fhe`)

## 29.1 Scheme overview and selection

| Scheme | Plaintext space | Operations | Typical use | Class | Bootstrapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `PaillierCipher` | `Z_n` (integers mod n) | `+` (ciphertext product), multiplication by a plaintext constant | secure aggregation, e-voting tallies, PIR, threshold ECDSA | additively homomorphic (PHE) | n/a |
| `BfvContext` | `Z_t^N` (batched integers mod `t`) | `+`, `*`, rotations, plaintext ops | exact integer arithmetic, private set/database queries | leveled FHE (RLWE) | none (leveled); depth fixed by `log2(q)` |
| `BgvContext` | `Z_t^N` | same as BFV; modulus-switching noise management | exact arithmetic with deeper circuits per bit of `q` than BFV | leveled FHE (RLWE) | none |
| `CkksContext` | `C^(N/2)` approximated to ~20-50 bits | `+`, `*`, `rescale`, rotations, conjugation | encrypted ML inference, statistics (approximate arithmetic) | leveled / bootstrappable | `bootstrap_refresh` |
| `TfheBoolGate` / `TfheUint` | bits / 2-bit radix digits | arbitrary Boolean gates and lookup tables via programmable bootstrapping | arbitrary-depth exact logic, comparisons, branching | fully homomorphic (LWE/GLWE) | on every gate (~ms) |

- **Security parameters**: all RLWE contexts enforce the Homomorphic Encryption Standard bounds for classical 128-bit security with a ternary secret: maximum `log2(q)` for ring degree `N`:

| `N` (poly_mod_degree) | `1024` | `2048` | `4096` | `8192` | `16384` | `32768` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| max `log2(q)` (128-bit) | `27` | `54` | `109` | `218` | `438` | `881` |

A context whose `sum(coeff_modulus_bits)` exceeds the table row (for the requested `SecurityLevel`; 192/256-bit rows are stricter) is rejected with `ERR_FHE_PARAMS_INSECURE`; `N` not a power of two in `[1024, 65536]` is `ERR_ZK_MPC_FHE_INVALID_POLY_PARAMS`.
- **What FHE does not give**: confidentiality only against a passive adversary (`IND-CPA`). Ciphertexts are malleable by design; integrity must be added externally (see 8.3). CKKS additionally has `IND-CPA-D` weakness: *decrypted approximate results* leak noise that can reveal the secret key if shared with an adversary (Li-Micciancio 2021); use `decrypt_vec_f64_flooded` before publishing results.

## 29.2 `PaillierCipher` (additive HE)

Public key `n = p*q` (two safe or strong primes of `modulus_bits / 2` bits), `g = n + 1`; ciphertext `c = (1 + m*n) * r^n mod n^2` with fresh `r in Z*_n`. Properties: `E(m1) * E(m2) mod n^2 == E(m1 + m2 mod n)`, `E(m)^k mod n^2 == E(k*m mod n)`.

```vetra
$struct: PaillierPublicKey  { $buf[u8] n_bytes; u32 modulus_bits; $fn:"to_bytes"() -> $buf[u8]; $fn:"from_bytes"(&$buf[u8] raw) -> Result[PaillierPublicKey, ZkMpcFheError]; }
$struct: PaillierSecretKey  { Zeroizing[$buf[u8]] lambda_mu_crt; }     # (p, q, CRT precomputation); never serialised without an explicit seal (SecretKey::seal)
$struct: PaillierCiphertext { $buf[u8] bytes; }                        # exactly 2 * modulus_bits / 8 bytes, big-endian, < n^2

$class: "PaillierCipher" {
    # Partially Homomorphic: E(m1) * E(m2) mod n^2 == E(m1 + m2)
    $fn:"keygen"(u32 modulus_bits, &mut OsCsprng rng) -> $handle[Result[(PaillierPublicKey, Zeroizing[PaillierSecretKey]), FheError]];   # ASYNC: prime search ~0.2-1.2 s for 2048 bits on one core (parallel Miller-Rabin over $routine workers); modulus_bits < 2048 -> ERR_ZK_MPC_FHE_INSECURE_PARAMETERS unless $unsafe_legacy
    $fn:"encrypt"(&PaillierPublicKey pk, &CtBigUint[16] plaintext, &mut OsCsprng rng) -> $handle[Result[PaillierCiphertext, FheError]];   # ASYNC: one modexp r^n mod n^2 (~2.5 ms at 2048-bit n; pre-computable pool of r^n values via `precompute_randomness`); plaintext >= n -> ERR_FHE_PLAINTEXT_OUT_OF_RANGE
    $fn:"precompute_randomness"(&PaillierPublicKey pk, u32 count, &mut OsCsprng rng) -> $handle[Result[$list[$buf[u8]], FheError]];       # ASYNC: batch of r^n factors so that an online `encrypt_with_factor` costs one multiplication
    $fn:"encrypt_with_factor"(&PaillierPublicKey pk, &CtBigUint[16] plaintext, &$buf[u8] r_pow_n) -> Result[PaillierCiphertext, FheError];   # COMPUTE: (1 + m*n) * r^n mod n^2 (~6 us); the factor is single-use (reuse is the caller's responsibility and breaks semantic security)
    $fn:"add_ciphertexts"(&PaillierPublicKey pk, &PaillierCiphertext ct_a, &PaillierCiphertext ct_b) -> Result[PaillierCiphertext, FheError];   # COMPUTE: one modular multiplication mod n^2 (~6 us at 4096 bits via Montgomery CIOS)
    $fn:"add_plain"(&PaillierPublicKey pk, &PaillierCiphertext ct, &CtBigUint[16] k) -> Result[PaillierCiphertext, FheError];                  # COMPUTE: ct * (1 + k*n) mod n^2 (no fresh randomness: not re-randomized)
    $fn:"mul_plain"(&PaillierPublicKey pk, &PaillierCiphertext ct, &CtBigUint[16] k) -> $handle[Result[PaillierCiphertext, FheError]];       # ASYNC: ct^k mod n^2 (square-and-multiply; ~log2(k) modmuls)
    $fn:"rerandomize"(&PaillierPublicKey pk, &PaillierCiphertext ct, &mut OsCsprng rng) -> $handle[Result[PaillierCiphertext, FheError]];     # ASYNC: ct * r^n mod n^2 (unlinkability of re-published tallies)
    $fn:"decrypt"(&PaillierSecretKey sk, &PaillierCiphertext ct) -> $handle[Result[CtBigUint[16], FheError]];                              # ASYNC: CRT decryption (~4x faster than the textbook; ~1.4 ms for 2048-bit n); constant-time; ct not in Z*_{n^2} -> ERR_FHE_DECRYPTION_FAILED (single generic variant)
}

# Threshold Paillier (n-out-of-N decryption): shares of lambda are produced by a DkgSession-like dealer-less protocol; any t parties produce partial decryptions with a DLEQ validity proof.
$class: "PaillierThreshold" {
    $fn:"partial_decrypt"(&Zeroizing[$buf[u8]] key_share, &PaillierCiphertext ct, &PaillierPublicKey pk) -> $handle[Result[($buf[u8], $buf[u8, 64]), FheError]];   # ASYNC: (partial value, DLEQ-style proof of correct exponentiation)
    $fn:"combine_partials"(&PaillierPublicKey pk, &$list[(u16, $buf[u8])] partials, u16 threshold) -> $handle[Result[CtBigUint[16], FheError]];   # ASYNC
}
```

- **Sizes**: 2048-bit modulus -> public key 256 B, ciphertext 512 B (expansion 2x), 3072-bit -> 768 B ciphertext (128-bit security corresponds to 3072-bit `n`; 2048 is the library minimum and ~112-bit).
- **Signed values**: integers in `[-n/2, n/2)` use the standard two's-complement-like mapping `m mod n`; the caller must keep totals below `n/2` (wrap-around is silent, as in the underlying math; a `$test` for tally bounds is recommended).
- **CCA**: Paillier is malleable (anyone can add to a ciphertext); never use decryption results without an application-layer authentication of ciphertext provenance.

## 29.3 Shared RLWE types, parameter presets and keys

```vetra
$enum: RlweScheme : uint8 { Bfv = 0, Bgv = 1, Ckks = 2 }

$struct: RlweParams {
    RlweScheme scheme;
    u32 poly_mod_degree_n;               # power of two in [1024, 65536]; slots: N (BFV/BGV, as 2 x N/2 matrix) or N/2 (CKKS)
    $list[u8] coeff_modulus_bits;        # RNS primes q_i, each NTT-friendly (q_i = 1 mod 2N); CKKS: [special_last, scale_bits..., first]
    u64 plain_modulus;                   # BFV/BGV t (e.g. 65537 = 2^16 + 1; batching requires t = 1 mod 2N); 0 for CKKS
    u8 scale_bits;                       # CKKS scaling factor Delta = 2^scale_bits (typ. 40)
    SecurityLevel security;              # default Bits128
    $fn:"preset_bfv_4096"() -> RlweParams;           # N=4096, log q = 109 (36,36,37), t = 65537; depth ~ 2-3
    $fn:"preset_bfv_8192"() -> RlweParams;           # N=8192, log q = 218 (43,44,44,44,43), t = 65537; depth ~ 6-8
    $fn:"preset_ckks_16384"() -> RlweParams;         # N=16384, log q = 438 = 60 + 8 x 40 + 58, scale 2^40; depth 8
    $fn:"validate"() -> Result[$void, ZkMpcFheError];    # COMPUTE: HE-standard bound, NTT-friendliness, distinct primes
}

$struct: RlweCiphertext { RlweScheme scheme; u8 size; u8 level; f64 scale; $buf[u8] bytes; u64 params_digest; $fn:"serialized_len"() -> usize; }   # size 2 normally, 3 after an unrelinearized multiply
$struct: RlwePlaintext  { RlweScheme scheme; $buf[u8] bytes; f64 scale; }

$struct: RlweSecretKey   { Zeroizing[$buf[u8]] ternary_coeffs; u64 params_digest; }
$struct: RlwePublicKey   { $buf[u8] bytes_seeded; u64 params_digest; }        # `a` polynomial replaced by its 32-byte seed: halves the size
$struct: RlweRelinKeys   { $buf[u8] bytes; u8 decomposition_bits; }          # key-switch key for s^2 -> s, ~ (levels * dnum) * 2 polynomials; kept in $tier1_vram when a GPU is present
$struct: RlweGaloisKeys  { $buf[u8] bytes; $list[i32] steps; }               # one key-switch key per rotation step (power-of-two steps by default: log2(N/2) keys)

$class: "RlweKeyChain" {
    $fn:"generate"(&RlweParams params, &mut OsCsprng rng) -> $handle[Result[(RlweSecretKey, RlwePublicKey), FheError]];                  # ASYNC: ~10-60 ms (N = 8192..16384)
    $fn:"gen_relin_keys"(&RlweSecretKey sk, &mut OsCsprng rng) -> $handle[Result[RlweRelinKeys, FheError]];                              # ASYNC
    $fn:"gen_galois_keys"(&RlweSecretKey sk, &$list[i32] steps, &mut OsCsprng rng) -> $handle[Result[RlweGaloisKeys, FheError]];          # ASYNC: steps for rotations (and conjugation as step 0 for CKKS)
    $fn:"seal_secret"(&RlweSecretKey sk, &$buf[u8, 32] wrapping_key) -> $buf[u8];                                                          # COMPUTE: AEAD-wrap for storage
    $fn:"unseal_secret"(&$buf[u8] sealed, &$buf[u8, 32] wrapping_key) -> Result[RlweSecretKey, ZkMpcFheError];                             # COMPUTE
}
```

- **Serialization**: ciphertexts/keys use a versioned, `params_digest`-tagged wire format with seeded compression for fresh ciphertexts and `zstd` on `$tier5_storage` copies; decoders reject any coefficient `>= q_i` (`ERR_FHE_CIPHERTEXT_NOT_IN_GROUP`).
- **Ownership**: `RlweSecretKey` is `Zeroizing` and cannot be cloned or `Copy`; public/relin/Galois keys are immutable and shareable (`Send + Sync`) across `$routine`s.

## 29.4 `BfvContext` and `BgvContext` (exact integer arithmetic)

BFV scales the message by `floor(q/t)` and keeps noise in the least significant bits; BGV keeps the message in the low bits and manages noise by modulus switching after each multiplication. Both batch `N` integers modulo `t` into one ciphertext (CRT/SIMD slots, arranged as two rows of `N/2` for row and column rotations).

```vetra
$class: "BfvContext" {
    $fn:"new"(u32 poly_mod_degree, u64 plain_modulus) -> Result[BfvContext, ZkMpcFheError];                    # COMPUTE: builds NTT tables and the RNS base (cached by parameter digest; first call ~2-8 ms); chooses the HE-standard coefficient modulus for N
    $fn:"with_params"(RlweParams params) -> Result[BfvContext, ZkMpcFheError];                                 # COMPUTE: explicit modulus chain; ERR_FHE_PARAMS_INSECURE / ERR_FHE_MODULUS_CHAIN_INVALID
    $fn:"keygen"(&mut OsCsprng rng) -> $handle[Result[(RlweSecretKey, RlwePublicKey, RlweRelinKeys), FheError]];   # ASYNC
    $fn:"encode_i64"(&$list[i64] values) -> Result[RlwePlaintext, FheError];                           # COMPUTE: inverse NTT over Z_t (batching); ERR_FHE_SLOT_COUNT_EXCEEDED, ERR_FHE_PLAINTEXT_OUT_OF_RANGE for |v| >= t/2
    $fn:"decode_i64"(&RlwePlaintext pt) -> $list[i64];                                                  # COMPUTE
    $fn:"encrypt_i64"(&RlwePublicKey pk, &$list[i64] values, &mut OsCsprng rng) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: ~0.4 ms at N = 4096 (one NTT-domain public-key encryption)
    $fn:"decrypt_i64"(&RlweSecretKey sk, &RlweCiphertext ct) -> Result[$list[i64], FheError];           # COMPUTE for N <= 8192 (~0.1 ms; larger N use `decrypt_i64_async`); ERR_FHE_NOISE_TOO_LARGE if the noise budget is exhausted
    $fn:"decrypt_i64_async"(&RlweSecretKey sk, &RlweCiphertext ct) -> $handle[Result[$list[i64], FheError]];   # ASYNC: inverse NTT + CRT reconstruction offloaded to $tier1_vram for N >= 16384
    $fn:"add_ct"(&RlweCiphertext a, &RlweCiphertext b) -> Result[RlweCiphertext, FheError];             # COMPUTE: O(N*L) coefficient-wise add (L = RNS limbs), no noise growth beyond +1 bit
    $fn:"sub_ct"(&RlweCiphertext a, &RlweCiphertext b) -> Result[RlweCiphertext, FheError];             # COMPUTE
    $fn:"negate"(&RlweCiphertext a) -> RlweCiphertext;                                                  # COMPUTE
    $fn:"add_plain"(&RlweCiphertext a, &RlwePlaintext p) -> Result[RlweCiphertext, FheError];           # COMPUTE
    $fn:"mul_plain"(&RlweCiphertext a, &RlwePlaintext p) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC (~0.15 ms at N = 8192): NTT product; noise growth ~ log2(N * t) bits
    $fn:"mul_ct"(&RlweCiphertext a, &RlweCiphertext b) -> $handle[Result[RlweCiphertext, FheError]];     # ASYNC: tensor product with RNS base extension; result has size 3 (ERR_FHE_CIPHERTEXT_SIZE_INVALID if later used without relinearize)
    $fn:"relinearize"(&RlweRelinKeys rk, &RlweCiphertext a) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: key switch s^2 -> s, ~1-3 ms at N = 8192; ERR_FHE_RELIN_KEY_MISSING
    $fn:"mul_relin"(&RlweRelinKeys rk, &RlweCiphertext a, &RlweCiphertext b) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: fused multiply + relinearize
    $fn:"square"(&RlweRelinKeys rk, &RlweCiphertext a) -> $handle[Result[RlweCiphertext, FheError]];     # ASYNC
    $fn:"rotate_rows"(&RlweGaloisKeys gk, &RlweCiphertext a, i32 steps) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: Galois automorphism + key switch; ERR_FHE_GALOIS_KEY_MISSING
    $fn:"rotate_columns"(&RlweGaloisKeys gk, &RlweCiphertext a) -> $handle[Result[RlweCiphertext, FheError]];           # ASYNC: swaps the two rows of slots
    $fn:"sum_slots"(&RlweGaloisKeys gk, &RlweCiphertext a) -> $handle[Result[RlweCiphertext, FheError]];                # ASYNC: log2(N/2) rotate+add (all slots hold the total)
    $fn:"noise_budget_bits"(&RlweSecretKey sk, &RlweCiphertext ct) -> Result[i32, FheError];            # COMPUTE: needs the secret key; <= 0 means decryption would be wrong (ERR_ZK_MPC_FHE_NOISE_BUDGET_EXHAUSTED for BFV when an op would drive it below 0)
    $fn:"mod_switch_down"(&RlweCiphertext a) -> Result[RlweCiphertext, FheError];                       # COMPUTE: drops one RNS limb, shrinks the ciphertext; keeps the noise ratio
}

$class: "BgvContext" {
    # Same API surface as BfvContext (new / with_params / keygen / encode_i64 / encrypt_i64 / decrypt_i64 / add_ct / sub_ct / mul_ct / relinearize / rotate_rows / sum_slots / noise_budget_bits); differs in noise handling:
    $fn:"new"(u32 poly_mod_degree, u64 plain_modulus) -> Result[BgvContext, ZkMpcFheError];
    $fn:"mul_relin_modswitch"(&RlweRelinKeys rk, &RlweCiphertext a, &RlweCiphertext b) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: multiply, relinearize, then modulus-switch (the BGV rescale that keeps noise ~constant per level)
    $fn:"mod_switch_to_next"(&RlweCiphertext a) -> Result[RlweCiphertext, FheError];                    # COMPUTE
    $fn:"level"(&RlweCiphertext a) -> u8;                                                               # COMPUTE: remaining levels
}
```

- **Depth guidance** (BFV, `t = 65537`): `N=4096 (109-bit q)` supports ~2 multiplications without relinearization growth issues, `N=8192 (218-bit q)` ~6-8, `N=16384 (438-bit q)` ~16-20; BGV gets roughly 1.3-1.5x more levels at the same `q` because modulus switching resets the noise ratio.
- **Noise rules**: add/sub: noise `e_a + e_b`; multiply by plaintext: `e * N * t`-ish; ct-ct multiply: noise `~ t * N * (e_a + e_b)`; relinearize adds a bounded key-switch noise term; `noise_budget_bits` reports `log2(q / (2 t e))`.
- **Execution/memory**: `add_ct` etc. stream over RNS limbs without allocation beyond the result (`$tier2_dram`); `mul_*`, `relinearize`, rotations allocate 2-3 temporary polynomials in `$tier0_cache`-sized tiles and run NTTs in `$tier1_vram` when a GPU is present (10-30x faster at `N >= 16384`).

## 29.5 `CkksContext` (approximate arithmetic)

```vetra
$struct: CkksPrecision { f64 mean_bits; f64 min_bits; }       # estimated correct bits of the slots (log2(1 / error))

$class: "CkksContext" {
    # Approximate RLWE FHE for privacy-preserving ML tensor dot-products & inference
    $fn:"new"(u32 poly_mod_degree_n, u32 scale_bits) -> Result[CkksContext, ZkMpcFheError];                    # COMPUTE: default chain [60, scale_bits x depth, 60] for the largest depth within the HE-standard bound; ERR_ZK_MPC_FHE_INVALID_POLY_PARAMS / ERR_FHE_PARAMS_INSECURE
    $fn:"with_params"(RlweParams params) -> Result[CkksContext, ZkMpcFheError];
    $fn:"keygen"(&mut OsCsprng rng) -> $handle[Result[(RlweSecretKey, RlwePublicKey, RlweRelinKeys), FheError]];   # ASYNC
    $fn:"encode_vec_f64"(&$list[f64] plain_vec, u8 level, f64 scale) -> Result[RlwePlaintext, FheError];   # COMPUTE: canonical embedding (inverse FFT), N/2 slots; ERR_FHE_SLOT_COUNT_EXCEEDED
    $fn:"encrypt_vec_f64"(&$list[f64] plain_vec) -> $handle[Result[RlweCiphertext, FheError]];          # ASYNC: encrypts under the context's current public key (`encrypt_vec_f64_pk` takes an explicit key)
    $fn:"encrypt_vec_f64_pk"(&RlwePublicKey pk, &$list[f64] plain_vec, &mut OsCsprng rng) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC
    $fn:"decrypt_vec_f64"(&RlweSecretKey sk, &RlweCiphertext ct) -> Result[$list[f64], FheError];        # COMPUTE; DO NOT publish the result to an untrusted party; see decrypt_vec_f64_flooded
    $fn:"decrypt_vec_f64_flooded"(&RlweSecretKey sk, &RlweCiphertext ct, u8 flood_bits, &mut OsCsprng rng) -> Result[$list[f64], FheError];   # COMPUTE: adds Gaussian noise of 2^-flood_bits relative magnitude (IND-CPA-D mitigation); ERR_FHE_PRECISION_LOSS_EXCEEDED if flooding would drop below `min_bits`
    $fn:"eval_add"(&RlweCiphertext ct_a, &RlweCiphertext ct_b) -> Result[RlweCiphertext, FheError];     # COMPUTE: scales must match within 2^-20 relative, else ERR_FHE_SCALE_MISMATCH; levels are aligned automatically by modulus switching the higher one
    $fn:"eval_sub"(&RlweCiphertext ct_a, &RlweCiphertext ct_b) -> Result[RlweCiphertext, FheError];     # COMPUTE
    $fn:"eval_mul_plain"(&RlweCiphertext ct, &RlwePlaintext pt) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: scale becomes Delta^2; call `rescale`
    $fn:"eval_mul_relinearize"(&RlweCiphertext ct_a, &RlweCiphertext ct_b) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: tensor + relinearize (uses the context relin keys); result scale Delta_a * Delta_b; ERR_FHE_RELIN_KEY_MISSING / ERR_FHE_SCALE_OVERFLOW
    $fn:"rescale"(&RlweCiphertext ct) -> $handle[Result[RlweCiphertext, FheError]];                      # ASYNC: divides by the last RNS prime (~Delta), level -= 1; ERR_FHE_LEVEL_EXHAUSTED when no level remains
    $fn:"rotate"(&RlweGaloisKeys gk, &RlweCiphertext ct, i32 steps) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: cyclic slot rotation by `steps`
    $fn:"conjugate"(&RlweGaloisKeys gk, &RlweCiphertext ct) -> $handle[Result[RlweCiphertext, FheError]];         # ASYNC: complex conjugation of every slot
    $fn:"dot_product"(&RlweRelinKeys rk, &RlweGaloisKeys gk, &RlweCiphertext a, &RlweCiphertext b, u32 length) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: multiply, rescale, then log2(length) rotate+add (the inner product lands in every slot)
    $fn:"poly_eval"(&RlweRelinKeys rk, &RlweCiphertext ct, &$list[f64] coeffs) -> $handle[Result[RlweCiphertext, FheError]];   # ASYNC: Paterson-Stockmeyer, depth ceil(log2(deg + 1)); used for activation approximations (sigmoid, ReLU polynomial, GELU)
    $fn:"precision_bits"(&RlweSecretKey sk, &RlweCiphertext ct, &$list[f64] expected) -> CkksPrecision;  # COMPUTE: testing helper (needs the secret key)
    $fn:"bootstrap_refresh"(&RlweCiphertext ct) -> $handle[Result[RlweCiphertext, FheError]];            # ASYNC: homomorphic decryption (CoeffToSlot -> EvalMod -> SlotToCoeff); restores levels (needs the bootstrapping keys: ERR_FHE_BOOTSTRAP_KEY_MISSING); ~10-30 s single-core at N = 2^16, ~0.3-1 s on a GPU $pu
}
```

- **Scale management**: a fresh ciphertext has scale `Delta = 2^scale_bits`; multiplication gives `Delta^2`; `rescale` divides by the last prime to restore `~Delta` and drops one level. Without bootstrapping the multiplicative depth is the number of scale primes; with `[60, 40 x 8, 58]` (N = 16384, 438 bits) that is **8** levels.
- **Precision**: with `Delta = 2^40` a product of two slots keeps ~30-35 bits; error grows ~1 bit per rescale; `precision_bits` checks it in tests. Approximate equality rules: use `abs_error <= 2^-20` for `$test` assertions on depth-4 circuits.
- **Legacy rule**: the former text said `eval_mul_relinearize` past the depth budget "emits `$warn` and degrades precision"; this is replaced by a hard `Err(ERR_FHE_LEVEL_EXHAUSTED)` because silent precision loss is a correctness hazard; `bootstrap_refresh` is the only recovery path. (`BfvContext` returns `ERR_ZK_MPC_FHE_NOISE_BUDGET_EXHAUSTED`.)

```vetra
$struct: $state_fhe_bootstrapping_refresh {
    u32 remaining_multiplicative_depth;
    float64 ciphertext_noise_bits;
    bool modulus_switched;
}
```

## 29.6 `TfheBoolGate`, `TfheUint` and programmable bootstrapping

TFHE encrypts small messages as LWE samples; every gate is followed by a **programmable bootstrapping (PBS)** that resets the noise to a fixed level and simultaneously evaluates an arbitrary lookup table on the message, so circuits have unlimited depth and exact results. Typical parameters: LWE dimension `n ~ 630-750`, GLWE ring `N = 1024-2048` (`k = 1`), decomposition `(l, B_g) = (3, 2^7)`..`(1, 2^23)`, failure probability `<= 2^-64` (default) or `2^-128` (conservative).

```vetra
$struct: TfheClientKey { Zeroizing[$buf[u8]] lwe_secret; Zeroizing[$buf[u8]] glwe_secret; u64 params_digest; }
$struct: TfheServerKey { $buf[u8] bootstrapping_key; $buf[u8] keyswitching_key; u64 params_digest; }   # public: lets the server evaluate gates without learning plaintexts; tens of MiB, pinned in $tier2_dram (GPU: $tier1_vram)
$struct: TfheBit       { $buf[u8] lwe_ciphertext; }                 # one encrypted Boolean
$struct: LookupTable   { u8 message_bits; $list[u8] entries; $fn:"from_fn"(u8 message_bits, $fn(u8) -> u8 f) -> Result[LookupTable, FheError]; }   # COMPUTE; entries.len() == 2^message_bits else ERR_FHE_LUT_INVALID

$class: "TfheBoolGate" {
    $fn:"keygen"(&mut OsCsprng rng) -> $handle[Result[(TfheClientKey, TfheServerKey), FheError]];              # ASYNC: ~0.5-3 s (bootstrapping key generation); the server key is derived and can be distributed
    $fn:"encrypt_bit"(&TfheClientKey ck, bool b, &mut OsCsprng rng) -> TfheBit;                                  # COMPUTE: one LWE sample (~2 us)
    $fn:"decrypt_bit"(&TfheClientKey ck, &TfheBit c) -> Result[bool, FheError];                                  # COMPUTE (single mask & rounding; constant-time)
    $fn:"not"(&TfheBit a) -> TfheBit;                                                                            # COMPUTE: free (negation of the LWE sample, no bootstrap)
    $fn:"nand"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];         # ASYNC: one PBS (~5-25 ms CPU single core, ~1 ms on a GPU)
    $fn:"and"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];          # ASYNC
    $fn:"or"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];           # ASYNC
    $fn:"xor"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];          # ASYNC
    $fn:"xnor"(&TfheServerKey server_key, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];         # ASYNC
    $fn:"mux"(&TfheServerKey server_key, &TfheBit sel, &TfheBit a, &TfheBit b) -> $handle[Result[TfheBit, FheError]];   # ASYNC: 2 PBS (select = (sel AND a) OR (NOT sel AND b) with shared bootstrap)
    $fn:"apply_lut_batch"(&TfheServerKey server_key, &$list[TfheBit] inputs, &$list[(GateKind, u32, u32)] gates) -> $handle[Result[$list[TfheBit], FheError]];   # ASYNC: evaluates one topological level of independent gates as parallel PBS $routines (used by execute_tfhe_level_pipeline); gate operands index into `inputs`
    $fn:"apply_lut"(&TfheServerKey server_key, &TfheBit packed_message, &LookupTable lut) -> $handle[Result[TfheBit, FheError]];   # ASYNC: programmable bootstrap evaluating `lut` on a message_bits-wide encrypted value in the same PBS that cleans noise
}

# Encrypted unsigned integers in radix representation (2-bit message + 2-bit carry per LWE digit by default).
$enum: TfheUintWidth : uint8 { U8 = 8, U16 = 16, U32 = 32, U64 = 64, U128 = 128 }

$struct: TfheUint { TfheUintWidth width; $list[$buf[u8]] digits; bool carries_clean; }

$class: "TfheUintOps" {
    $fn:"encrypt"(&TfheClientKey ck, TfheUintWidth width, &$buf[u8] value_le, &mut OsCsprng rng) -> Result[TfheUint, FheError];                # COMPUTE (width/2 LWE samples)
    $fn:"decrypt"(&TfheClientKey ck, &TfheUint x) -> Result[$buf[u8], FheError];                                                               # COMPUTE
    $fn:"add"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];        # ASYNC: digit-wise add + carry propagation (width/2 PBS pairs; ~25 ms for U16 on one core)
    $fn:"sub"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];        # ASYNC
    $fn:"mul"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];        # ASYNC: schoolbook with LUT-based digit products, O((width/2)^2) PBS
    $fn:"lt"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheBit, FheError]];         # ASYNC: comparison; also `le`, `gt`, `ge`, `eq`, `ne` (eq: O(width/2) PBS)
    $fn:"if_then_else"(&TfheServerKey sk, &TfheBit cond, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];   # ASYNC: branch-free selection (both arms are always evaluated by the caller)
    $fn:"bitand"(&TfheServerKey sk, &TfheUint a, &TfheUint b) -> $handle[Result[TfheUint, FheError]];    # ASYNC; also `bitor`, `bitxor`, `shl`, `shr`, `rotate_left`
    $fn:"propagate_carries"(&TfheServerKey sk, &TfheUint x) -> $handle[Result[TfheUint, FheError]];      # ASYNC: required before decrypt when carries_clean == false (ERR_FHE_CARRY_UNPROPAGATED otherwise)
}
```

- **Noise/failure**: every PBS leaves a fixed output noise independent of the input; the per-PBS failure probability is a parameter-set property (`<= 2^-64` default). Circuits with `10^9` PBS at `2^-64` per PBS still fail with probability `< 2^-34`; use the `2^-128` set for long-running services.
- **Cost model**: `PBS ~ n * (k+1) * l * N log N` operations: ~`10 ms` (n = 630, N = 1024 single core, FFT-based, AVX-512), ~`1-2 ms` on a modern GPU `$pu`, and gates of different layers parallelize across `$routine`s through `$pl` (see Section 30.1). An 8-bit comparison costs ~4 PBS; an 8-bit addition ~8 PBS.
- **Client vs server**: only `TfheServerKey` ever leaves the client; it contains no secret and can be published to an untrusted evaluator. `ERR_FHE_BOOTSTRAP_KEY_MISSING` is returned when an evaluator is built without it.

---

# 30. PROVER PIPELINES, STATE MACHINES AND THE `$export` MANIFEST

## 30.1 `$pl` pipelines

```vetra
# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_fri_stark_prover_pipeline"(u32 blowup_factor, &$list[$list[u64]] trace) -> $handle[Result[$buf[u8], ZkProofError]] {
    $pl: (serial, SIME) {
        $stage: "low_degree_reed_solomon_extension" {
            # Coset NTT evaluation over Goldilocks field p = 2^64 - 2^32 + 1 (size T * blowup, generator 7 coset)
        }
        $stage: "merkle_commit_and_fri_fold_layers" {
            # Commit LDE evaluations to BLAKE3/Poseidon2 Merkle tree + Fiat-Shamir FRI folding
        }
    }
    $ret FriStarkProver::prove_air_trace(blowup_factor, trace);
}

# Gate-level parallelism for TFHE: independent gates of one topological level run as parallel PBS $routines; levels are separated by $latch barriers.
$fn: "execute_tfhe_level_pipeline"(&TfheServerKey sk, &$list[TfheBit] level_inputs, &$list[(GateKind, u32, u32)] level_gates) -> $handle[Result[$list[TfheBit], FheError]] {
    $pl: ($name <- "pl_tfhe_gate_level"; $threading <- MIME; $pipelining <- parallel; $issue_width <- 8) {
        $stage: "gather_operands"   { }   # copy operand LWE samples into a $tier0_cache-resident batch
        $stage: "batched_pbs"       { }   # one blind rotation per gate; the bootstrapping key stays pinned in $tier1_vram / $tier2_dram
        $stage: "key_switch_and_commit" { }   # key switch back to the small LWE key, publish results atomically (__pipeline__ slot commit, SYNC-GATE)
    }
    $ret TfheBoolGate::apply_lut_batch(sk, level_inputs, level_gates);
}
```

- `__pipeline__` slot commit at the end of each pipeline stage group is the only `SYNC-GATE` inside these pipelines; everything else is scheduled by `$tc`.
- The seed `$@Hod: "vmem_tier"(...)` decorator was replaced by a placement comment (R2-D5-02: the decorator is not defined by the conventions); the tier name is canonical `$tier1_vram`.

## 30.2 State machines (all states are individual `$struct: $state_*`)

The threshold-signing machine `mpc_threshold_sign_fsm` is defined with its five state structs in Section 28.6; the FHE bootstrapping bookkeeping state `$state_fhe_bootstrapping_refresh` in Section 29.5. A third machine tracks the lifecycle of a long-running prover job:

```vetra
$struct: $state_zk_job_queued    { u64 job_id; u64 enqueued_ns; }
$struct: $state_zk_job_loading   { u64 job_id; u64 bytes_loaded; }          # SRS / proving key / trace being mapped into $vmem
$struct: $state_zk_job_proving   { u64 job_id; u32 stage_index; u32 stage_count; }
$struct: $state_zk_job_done      { u64 job_id; u64 proof_bytes; }
$struct: $state_zk_job_failed    { u64 job_id; u16 error_code; }              # registry code of the terminal ZkProofError / ZkMpcFheError

$stmac: ($name <- "zk_prover_job_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_zk_job_queued, $struct:$state_zk_job_loading, $struct:$state_zk_job_proving,
        $struct:$state_zk_job_done, $struct:$state_zk_job_failed
    ];
    $init: $struct:$state_zk_job_queued;
    $transition: (from: $state_zk_job_queued,  to: $state_zk_job_loading, on: scheduled);
    $transition: (from: $state_zk_job_loading, to: $state_zk_job_proving, on: inputs_resident);
    $transition: (from: $state_zk_job_proving, to: $state_zk_job_proving, on: stage_completed, if: $state_zk_job_proving.stage_index + 1u < $state_zk_job_proving.stage_count);
    $transition: (from: $state_zk_job_proving, to: $state_zk_job_done,    on: final_stage_completed);
    $transition: (from: *,                     to: $state_zk_job_failed,  on: error_or_cancel);
}
```

## 30.3 Authoritative `$export` block

```vetra
$export: {
    # common
    ZkCurve, SecurityLevel, ProofBytes, SrsHandle, ProverConfig, ScalarOps, RistrettoOps,
    ZkMpcFheError, ZkProofError, MpcError, FheError,
    # zk
    TranscriptBackend, FiatShamirTranscript, PedersenCommitment, VectorPedersen,
    SchnorrSigmaProof, DleqProof, OrProof, AndProof,
    BulletproofGens, BulletproofRangeProof, BulletproofR1cs,
    KzgOpening, KzgCommitment,
    PlonkGateKind, PlonkProvingKey, PlonkVerifyingKey, PlonkCostEstimate, PlonkCircuitBuilder,
    R1csTerm, R1csBuilder, Groth16ProvingKey, Groth16VerifyingKey, Groth16Setup, Groth16Prover, Groth16Verifier,
    FriParams, Air, AirTrace, StarkCostEstimate, FriStarkProver,
    # mpc
    SecurityModel, SessionId, MpcPartyConfig, MpcChannel,
    BaseObliviousTransfer, OtExtensionKind, OtExtension,
    GateKind, NetlistIr, GarbledCircuit, GarblerSecrets, YaoGarbledCircuit,
    ShareRing, Share, SecretSharing, FeldmanCommitments, FeldmanVss, PedersenVss,
    BeaverTriple, BeaverPool, ArithmeticMpc,
    SigningNonces, SigningCommitment, SignatureShare, KeyPackage, FrostCiphersuite, MpcThresholdSigner,
    DkgRound1Package, DkgRound2Package, DkgSession, PsiVariant, PsiProtocol,
    # fhe
    PaillierPublicKey, PaillierSecretKey, PaillierCiphertext, PaillierCipher, PaillierThreshold,
    RlweScheme, RlweParams, RlweCiphertext, RlwePlaintext, RlweSecretKey, RlwePublicKey,
    RlweRelinKeys, RlweGaloisKeys, RlweKeyChain, BfvContext, BgvContext, CkksPrecision, CkksContext,
    TfheClientKey, TfheServerKey, TfheBit, LookupTable, TfheBoolGate, TfheUintWidth, TfheUint, TfheUintOps,
    # state machines and pipelines
    mpc_threshold_sign_fsm, zk_prover_job_fsm,
    $state_mpc_keygen_r1, $state_mpc_nonce_r2, $state_mpc_partial_r3,
    $state_mpc_sig_ready, $state_mpc_aborted, $state_fhe_bootstrapping_refresh,
    $state_zk_job_queued, $state_zk_job_loading, $state_zk_job_proving, $state_zk_job_done, $state_zk_job_failed,
    execute_fri_stark_prover_pipeline, execute_tfhe_level_pipeline
};
```

---

# 31. OWNERSHIP, THREAD-SAFETY, COMPLEXITY, AND NORMATIVE EDGE CASES

## 31.1 Ownership, tiers, thread-safety, complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Execution class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `FiatShamirTranscript` | Owns 200-byte Strobe/Keccak sponge (`$tier0_cache`) | mutating operations; `fork` yields independent copies (`Send`) | O(len) | `COMPUTE` | Deterministic; cloneable for forkable transcripts |
| `PedersenCommitment` | 32-byte value (Copy) | `Send + Sync` | commit O(1) fixed-base muls | `COMPUTE` | Homomorphic add/sub/scale |
| `Sigma*` proofs | stateless | `Send + Sync` | 1-4 scalar muls | `COMPUTE` (batch `ASYNC`) | Challenges from transcript |
| `BulletproofRangeProof` | Owns compressed curve points & IPA scalars; generators shared in `$tier2_dram` | `Send + Sync` | Prove O(n log n); Verify O(n) via single MSM | `ASYNC` | Proof size ~672 B for 64-bit range |
| `KzgCommitment` / `PlonkCircuitBuilder` | SRS cached in `$tier1_vram` or `$tier2_dram` (shared read-only) | `verify*` is read-only operations (`Send + Sync`) | KZG open O(d) MSM; verify O(1) (2 pairings) | `ASYNC` | Batch-verifies multiple openings |
| `Groth16Prover` / `Groth16Verifier` | Proving key `$tier2_dram`; prepared vk (`alpha, beta, gamma, delta`) per verifier | verifier `Send + Sync`; `prepare` takes mutating operations | prove O(n log n); verify O(\|pub_inputs\| + 3 Miller loops) | `ASYNC` | Constant proof size (192 B on BLS12-381, 128 B on BN254 compressed) |
| `FriStarkProver` | Uses `$tier1_vram` for LDE & Merkle layers, spills `$tier3_cxl` / `$tier5_storage` | `prove` parallelizes across `$routine` / GPU | O(T * B log(T * B)) | `ASYNC` | Post-quantum, transparent (no SRS) |
| `OtExtension` / `YaoGarbledCircuit` | Bit matrices `$tier0_cache`, tables streamed | `&mut dyn MpcChannel` per peer | O(n) AES calls | `ASYNC` | 32 B per AND gate (half-gates) |
| `SecretSharing` / `*Vss` / `BeaverPool` | Shares in `Zeroizing` | mutating operations for pools | Shamir split O(n*t), reconstruct O(k^2) | `COMPUTE` (pool generation `ASYNC`) | Triples are single-use |
| `MpcThresholdSigner` | `KeyPackage` in `Zeroizing`; nonces consumed by value | mutating operations per signer | ~2 fixed-base muls (round 1), ~1 mul + MSM (round 2) | `COMPUTE` steps, `sign_session` `ASYNC` | Nonce reuse impossible by construction |
| `PaillierCipher` | Keys `Zeroizing` (secret) / shared (public) | `Send + Sync` for ops; secret key `&` borrowed only | add 1 modmul; encrypt/decrypt 1 modexp | `COMPUTE` (add) / `ASYNC` | 2x ciphertext expansion |
| `BfvContext` / `BgvContext` / `CkksContext` | NTT plans `$tier0_cache`; ciphertexts `$tier2_dram`; relin/Galois keys `$tier1_vram` when GPU | read-only operations ops (`Send + Sync`); secret key `Zeroizing` | O(N log N) per homomorphic mul; O(N * L) per add | `COMPUTE` (add/sub/encode) / `ASYNC` (mul, rotate, bootstrap) | `bootstrap_refresh` resets level / noise |
| `TfheBoolGate` / `TfheUintOps` | Server key pinned `$tier1_vram`/`$tier2_dram` (tens of MiB) | stateless over `server_key`; `Send + Sync` | ~5-25 ms per PBS gate (CPU) | `ASYNC` | Exact arbitrary-depth boolean circuits |

## 31.2 Normative edge cases

| Case | Required Behavior |
| :--- | :--- |
| `BulletproofRangeProof::prove_u64` with `n_bits` not in `{8, 16, 32, 64}` | Returns `Err(ERR_ZK_MPC_FHE_INVALID_BIT_WIDTH)` |
| `BulletproofRangeProof::prove_u64` with `amount >= 2^n_bits` | Returns `Err(ERR_ZK_PROOF_RANGE_OUT_OF_BOUNDS)`; never emits a proof of a false statement |
| `Groth16Verifier::verify` / `PlonkCircuitBuilder::verify` with `public_input >= r` | Rejected as `Err(ERR_ZK_MPC_FHE_FIELD_ELEMENT_OVERFLOW)` (prevents modular aliasing) |
| Point not on the curve / not in the prime-order subgroup / non-canonical encoding | `Err(ERR_ZK_MPC_FHE_INVALID_POINT)` / `ERR_ZK_MPC_FHE_MALFORMED_ENCODING` before any arithmetic |
| `CkksContext::eval_mul_relinearize` / `rescale` past the level budget | `Err(ERR_FHE_LEVEL_EXHAUSTED)` (no silent precision loss); call `bootstrap_refresh` first. `BfvContext` returns `Err(ERR_ZK_MPC_FHE_NOISE_BUDGET_EXHAUSTED)` |
| `CkksContext::eval_add` with scales differing by more than `2^-20` | `Err(ERR_FHE_SCALE_MISMATCH)` |
| Using a size-3 ciphertext in `decrypt`/`rotate` without `relinearize` | `Err(ERR_FHE_CIPHERTEXT_SIZE_INVALID)` |
| `PaillierCipher::keygen` with `modulus_bits < 2048` | Rejected with `ERR_ZK_MPC_FHE_INSECURE_PARAMETERS` unless `$unsafe_legacy` is enabled |
| `PaillierCipher::encrypt` with plaintext `>= n` | `Err(ERR_FHE_PLAINTEXT_OUT_OF_RANGE)` |
| `MpcThresholdSigner::new` with `threshold > total_parties` or `threshold == 0` | Returns `Err(ERR_MPC_THRESHOLD_INVALID)` (legacy text: `InvalidKey`) |
| `round2_share` called twice with the same nonces | Compile error (nonces moved); runtime check `ERR_MPC_NONCE_REUSE` for deserialised copies |
| A peer sends two messages in one round | `ERR_MPC_DUPLICATE_MESSAGE`, round aborts to `$state_mpc_aborted` |
| `YaoGarbledCircuit::evaluate` output label equals neither label | `ERR_MPC_LABEL_DECODE_FAILED` (evaluator or garbler cheated) |
| A `$handle` is cancelled mid-proof | Handle completes with `ERR_ZK_MPC_FHE_CANCELLED`; all witness-derived buffers are wiped before the `$vmem` regions are released |
| Zero-knowledge proof verification takes longer than `deadline` | `ERR_ZK_MPC_FHE_DEADLINE_EXCEEDED`; the result is *not* a verdict and must be retried, never treated as accept |
| Secure-memory request under `fips_only` when `mlock` fails | `ERR_ZK_MPC_FHE_SECRET_MEMORY_UNAVAILABLE`; default profile falls back to unlocked `$tier2_dram` with `MADV_DONTDUMP` + `$secure_zero` and emits `$warn` |

---

# 32. SECURITY MODEL AND MISUSE RESISTANCE

## 32.1 Zero-knowledge

- **Soundness assumptions**: Pedersen/Schnorr/Bulletproofs: discrete log in `Ristretto255` (random-oracle model for Fiat-Shamir); KZG/PLONK/Groth16: knowledge-soundness in the algebraic group model under q-type assumptions with a trusted/universal SRS; STARK/FRI: collision-resistant hashing and the FRI proximity gap (transparent, conjecturally post-quantum). Every `SecurityLevel` check compares the configured parameters with these assumptions.
- **Frozen Heart**: all public inputs are appended to the transcript by typed helpers; the compiler lint `zk_transcript_missing_public_input` (error under `fips_only`) fires when a prover builds challenges from a transcript that did not absorb the statement.
- **Zero-knowledge vs. witness extractability**: provers hedge randomness with the witness (Section 27.1); a repeated transcript cannot repeat nonces; never reuse blinding factors.
- **Toxic waste**: `Groth16Setup::local_unsafe` returns keys but its randomness is erased with `$secure_zero` immediately; single-party use is only for tests. KZG/PLONK SRS must come from a multi-party ceremony (`SrsHandle::load` verifies the transcript digest).

## 32.2 MPC

- **Authenticated channels** (`MpcChannel`) are mandatory; protocols assume the adversary cannot inject or reorder messages between honest parties (TLS 1.3 / QUIC with mutual authentication).
- **Abort and blame**: `Malicious` and `IdentifiableAbort` models guarantee that either the output is correct or the protocol aborts (with a named culprit in `IdentifiableAbort`); `SemiHonest` protocols never use `Malicious` primitives and are labelled so in the session header (`ERR_MPC_SECURITY_MODEL_MISMATCH` on mismatch).
- **Selective failure**: garbled-circuit evaluator inputs go through OT before tables are revealed; PSI `cardinality_only` shuffles the second round to hide positions.
- **Side channels**: share arithmetic uses the `CtBigUint` constant-time kernels; `shamir_reconstruct` and `combine_signature` do not branch on secret values; error reporting is generic inside secret-dependent paths (Section 26).

## 32.3 FHE

- **Passive security only**: ciphertexts are malleable. For active integrity, wrap inputs in an authenticated envelope (`AEAD` over the serialized ciphertext + `params_digest`) or prove well-formedness (Bulletproofs of plaintext range, `OrProof`).
- **Circuit privacy**: the party that evaluates should not learn which operations the data owner can do; for a *server* learning nothing about its own model, flood noise before returning (`decrypt_vec_f64_flooded` on the client side, or noise-flooding in the evaluator for the BFV/BGV case).
- **Key hygiene**: secret keys are `Zeroizing`, sealable under a wrapping key (`RlweKeyChain::seal_secret`); relinearization/Galois keys are public but must be generated under the same secret key; mixing contexts is `ERR_FHE_CIPHERTEXT_PARAMS_MISMATCH` (digest check) instead of silent garbage.
- **Parameter hygiene**: reducing `N` or enlarging `q` outside the HE-standard table is rejected (`ERR_FHE_PARAMS_INSECURE`); use `RlweParams::validate` in CI for every parameter set shipped with an application.

---

# 33. WORKED EXAMPLES

## 33.1 Confidential transfer: Pedersen balance + Bulletproof range proofs

```vetra
$import: $std::crypto::zk;
$import: $std::crypto::rng;

$fn:"example_confidential_transfer"() -> Result[$void, ZkProofError] {
    $var: OsCsprng rng <- OsCsprng::new();

    # Alice spends one input of 100 into outputs of 60 (to Bob) and 35 (change), fee 5 (public)
    $var: (PedersenCommitment c_in, Zeroizing[$buf[u8, 32]] r_in) <-- PedersenCommitment::commit_random_u64(100u64, &mut rng);
    $var: (PedersenCommitment c_bob, Zeroizing[$buf[u8, 32]] r_bob) <-- PedersenCommitment::commit_random_u64(60u64, &mut rng);
    $var: (PedersenCommitment c_chg, Zeroizing[$buf[u8, 32]] r_chg) <-- PedersenCommitment::commit_random_u64(35u64, &mut rng);

    # 1. Range proofs (each output in [0, 2^64)) -- aggregated: one 736-byte proof for both outputs
    $var: ($list[PedersenCommitment] outs, BulletproofRangeProof rp) <-- BulletproofRangeProof::prove_aggregated(
        &[60u64, 35u64], &[*r_bob.borrow(), *r_chg.borrow()], 64u8).await?;
    rp.verify_aggregated(&outs, 64u8).await?;

    # 2. Balance: c_in - c_bob - c_chg - Com(fee, 0) must commit to 0 under blinding r_excess = r_in - r_bob - r_chg
    $var: PedersenCommitment excess <- PedersenCommitment::sub_commitments(
        &PedersenCommitment::sub_commitments(&PedersenCommitment::sub_commitments(&c_in, &c_bob), &c_chg),
        &PedersenCommitment::commit_u64(5u64, &[0u8; 32]));
    # excess = r_excess * H : prove knowledge of r_excess with a Schnorr proof on base H
    $var: $buf[u8, 32] r_excess <- ScalarOps::sub(&ScalarOps::sub(r_in.borrow(), r_bob.borrow()), r_chg.borrow());
    $var: $buf[u8, 64] bal_proof <- SchnorrSigmaProof::prove_dlog_base("transfer.balance.v1", &r_excess, &PedersenCommitment::generator_h(), &excess.to_bytes())?;
    SchnorrSigmaProof::verify_dlog_base("transfer.balance.v1", &PedersenCommitment::generator_h(), &excess.to_bytes(), &bal_proof)?;
    $ret Ok(());
}
```

## 33.2 KZG: commit, open and batch-verify a polynomial

```vetra
$fn:"example_kzg_open_and_verify"() -> Result[$void, ZkProofError] {
    $var: SrsHandle srs <- SrsHandle::load("srs/bls12_381_powers_of_tau_2^12.srs", ZkCurve::Bls12_381, Option::Some(1023u32)).await?;
    # p(X) = 3 + 5X + 7X^2 (coefficients little endian)
    $var: $list[CtBigUint[4]] coeffs <- [CtBigUint[4]::from_u64(3u64), CtBigUint[4]::from_u64(5u64), CtBigUint[4]::from_u64(7u64)];
    $var: BlsG1Point com <- KzgCommitment::commit_poly(srs, &coeffs).await?;
    $var: CtBigUint[4] z <- CtBigUint[4]::from_u64(10u64);
    $var: (CtBigUint[4] y, BlsG1Point pi) <-- KzgCommitment::open_at(srs, &coeffs, &z).await?;
    assert_eq(y, CtBigUint[4]::from_u64(753u64));            # 3 + 50 + 700
    KzgCommitment::verify_opening(&com, &z, &y, &pi, srs).await?;
    # a wrong evaluation must fail
    $var: CtBigUint[4] wrong <- CtBigUint[4]::from_u64(754u64);
    assert_true(KzgCommitment::verify_opening(&com, &z, &wrong, &pi, srs).await.is_err());
    $ret Ok(());
}
```

## 33.3 FROST 2-of-3 threshold signing (in-process loopback)

```vetra
$fn:"example_frost_two_of_three"(&mut dyn MpcChannel ch1, &mut dyn MpcChannel ch2, &mut dyn MpcChannel ch3) -> Result[$void, MpcError] {
    # Dealer-less key generation: every party runs the same DkgSession over its channel
    $var: SessionId sid <- SessionId::from_label("example-frost-2of3", &[0x01u8; 16]);
    $var: MpcPartyConfig c1 <- MpcPartyConfig { party_id: 1u16, total_parties: 3u16, threshold: 2u16, model: SecurityModel::IdentifiableAbort, round_timeout_ms: 5000u32 };
    $var: DkgSession d1 <- DkgSession::new(c1, FrostCiphersuite::Ristretto255Sha512, sid)?;
    $var: MpcPartyConfig c2 <- MpcPartyConfig { party_id: 2u16, total_parties: 3u16, threshold: 2u16, model: SecurityModel::IdentifiableAbort, round_timeout_ms: 5000u32 };
    $var: MpcPartyConfig c3 <- MpcPartyConfig { party_id: 3u16, total_parties: 3u16, threshold: 2u16, model: SecurityModel::IdentifiableAbort, round_timeout_ms: 5000u32 };
    $var: DkgSession d2 <- DkgSession::new(c2, FrostCiphersuite::Ristretto255Sha512, sid)?;
    $var: DkgSession d3 <- DkgSession::new(c3, FrostCiphersuite::Ristretto255Sha512, sid)?;
    $var: ($handle[Result[KeyPackage, MpcError]] h1, $handle[Result[KeyPackage, MpcError]] h2, $handle[Result[KeyPackage, MpcError]] h3) <-- (d1.run(ch1), d2.run(ch2), d3.run(ch3));
    $var: KeyPackage k1 <- h1.await?;
    $var: KeyPackage k2 <- h2.await?;
    $var: KeyPackage k3 <- h3.await?;
    assert_eq(k1.group_public_key, k2.group_public_key);
    assert_eq(k2.group_public_key, k3.group_public_key);

    # Parties 1 and 3 sign (any 2 of the 3 suffice); the coordinator is party 1
    $var: MpcThresholdSigner s1 <- MpcThresholdSigner::with_key(k1, FrostCiphersuite::Ristretto255Sha512)?;
    $var: MpcThresholdSigner s3 <- MpcThresholdSigner::with_key(k3, FrostCiphersuite::Ristretto255Sha512)?;
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (SigningNonces n1, SigningCommitment cm1) <-- s1.round1_commit(&mut rng)?;
    $var: (SigningNonces n3, SigningCommitment cm3) <-- s3.round1_commit(&mut rng)?;
    $var: $list[SigningCommitment] all_commits <- [cm1, cm3];
    $var: $buf[u8] msg <- b"pay 5 to carol";

    $var: SignatureShare z1 <- s1.round2_share(n1, &msg, &all_commits)?;     # n1 is moved: it cannot be reused
    $var: SignatureShare z3 <- s3.round2_share(n3, &msg, &all_commits)?;
    s1.verify_share(&z3, &cm3, &all_commits, &msg)?;                         # coordinator blames a bad share before aggregation
    $var: $buf[u8, 64] sig <- s1.combine_signature(&[z1, z3], &all_commits, &msg)?;
    MpcThresholdSigner::verify_signature(FrostCiphersuite::Ristretto255Sha512, &k1.group_public_key, &msg, &sig)?;    # verifies as an ordinary single-signer signature
    $ret Ok(());
}
```

## 33.4 CKKS encrypted dot product (inference-style)

```vetra
$fn:"example_ckks_encrypted_dot_product"() -> Result[$void, FheError] {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: CkksContext ctx <- CkksContext::with_params(RlweParams::preset_ckks_16384())?;
    $var: (RlweSecretKey sk, RlwePublicKey pk, RlweRelinKeys rk) <-- ctx.keygen(&mut rng).await?;
    $var: RlweGaloisKeys gk <- RlweKeyChain::gen_galois_keys(&sk, &[1i32, 2i32, 4i32, 8i32], &mut rng).await?;

    $var: $list[f64] x <- [0.5, -1.25, 2.0, 3.5, 0.0, 1.0, -0.75, 4.0];
    $var: $list[f64] w <- [1.0, 2.0, -1.0, 0.5, 9.0, 0.25, 4.0, -2.0];       # model weights kept by the server (plaintext)

    $var: RlweCiphertext ct_x <- ctx.encrypt_vec_f64_pk(&pk, &x, &mut rng).await?;
    $var: RlwePlaintext pt_w <- ctx.encode_vec_f64(&w, ct_x.level, ct_x.scale)?;
    $var: RlweCiphertext prod <- ctx.eval_mul_plain(&ct_x, &pt_w).await?;
    $var: RlweCiphertext prod_r <- ctx.rescale(&prod).await?;                # scale back to ~2^40, one level consumed

    # sum the 8 slots with log2(8) = 3 rotate+add steps
    $var: RlweCiphertext acc <- prod_r;
    for step from 0 to 3 {
        $var: RlweCiphertext rot <- ctx.rotate(&gk, &acc, (1i32 << step)).await?;
        acc <- ctx.eval_add(&acc, &rot)?;
    }

    # client side: flooded decryption protects the key if the plaintext result is forwarded
    $var: $list[f64] out <- ctx.decrypt_vec_f64_flooded(&sk, &acc, 25u8, &mut rng)?;
    # x . w = 0.5 - 2.5 - 2.0 + 1.75 + 0.0 + 0.25 - 3.0 - 8.0 = -13.0
    assert_close(out[0], -13.0, 1.0e-4, 1.0e-4);
    $ret Ok(());
}
```

## 33.5 TFHE: encrypted comparison with branch-free selection

```vetra
$fn:"example_tfhe_max_of_two_u16"() -> Result[$void, FheError] {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (TfheClientKey ck, TfheServerKey sk) <-- TfheBoolGate::keygen(&mut rng).await?;      # server key can be given to an untrusted evaluator

    $var: TfheUint a <- TfheUintOps::encrypt(&ck, TfheUintWidth::U16, &1234u16.to_le_bytes(), &mut rng)?;
    $var: TfheUint b <- TfheUintOps::encrypt(&ck, TfheUintWidth::U16, &4321u16.to_le_bytes(), &mut rng)?;

    # ---- everything below runs on the server, which only sees ciphertexts ----
    $var: TfheBit a_lt_b <- TfheUintOps::lt(&sk, &a, &b).await?;
    $var: TfheUint m <- TfheUintOps::if_then_else(&sk, &a_lt_b, &b, &a).await?;     # max(a, b)
    $var: TfheUint m_clean <- TfheUintOps::propagate_carries(&sk, &m).await?;

    $var: $buf[u8] plain <- TfheUintOps::decrypt(&ck, &m_clean)?;
    assert_eq(u16::from_le_bytes(plain), 4321u16);
    $ret Ok(());
}
```

## 33.6 Paillier: private vote tally with threshold decryption sketch

```vetra
$fn:"example_paillier_tally"() -> Result[$void, FheError] {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (PaillierPublicKey pk, Zeroizing[PaillierSecretKey] sk) <-- PaillierCipher::keygen(2048u32, &mut rng).await?;

    $var: $list[u64] ballots <- [1u64, 0u64, 1u64, 1u64, 0u64];                 # 1 = yes
    $var: PaillierCiphertext tally <- PaillierCipher::encrypt(&pk, &CtBigUint[16]::from_u64(0u64), &mut rng).await?;
    for b in ballots {
        $var: PaillierCiphertext ct <- PaillierCipher::encrypt(&pk, &CtBigUint[16]::from_u64(b), &mut rng).await?;
        tally <- PaillierCipher::add_ciphertexts(&pk, &tally, &ct)?;
    }
    # unlinkability of the published tally
    tally <- PaillierCipher::rerandomize(&pk, &tally, &mut rng).await?;
    $var: CtBigUint[16] total <- PaillierCipher::decrypt(sk.borrow(), &tally).await?;
    assert_eq(total, CtBigUint[16]::from_u64(3u64));
    $ret Ok(());
}
```

---

# 34. CROSS-LANGUAGE EQUIVALENCE AND MIGRATION MAP

| Concept | Vetra (`$std::crypto::zk`, `mpc`, `fhe`) | C / C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Transcript | `FiatShamirTranscript` | `merlin` via FFI, `libsodium` hashing | `merlin-transcripts` | `merlin::Transcript` | JNI wrappers |
| Pedersen / Bulletproofs | `PedersenCommitment`, `BulletproofRangeProof`, `BulletproofR1cs` | `secp256k1-zkp` (`rangeproof`, `bulletproofs`) | `zksk`, `pybulletproofs` | `bulletproofs` (dalek), `curve25519-dalek` | `bulletproofs-java` (JNI) |
| Sigma / DLEQ | `SchnorrSigmaProof`, `DleqProof`, `OrProof` | `libsecp256k1-zkp` (`schnorrsig`, `dleq`) | `zksk` | `sigma-rs`, `ark-crypto-primitives` | `Bouncy Castle` (`ECSchnorr`) |
| KZG | `KzgCommitment` (+ EIP-4844 helpers) | `c-kzg-4844`, `blst` | `py_ecc`, `ckzg` | `ark-poly-commit`, `rust-kzg`, `c-kzg` | `jc-kzg-4844` |
| Groth16 / PLONK | `Groth16Verifier/Prover`, `PlonkCircuitBuilder` | `libsnark`, `rapidsnark`, `gnark` (CGO) | `py_ecc`, `snarkjs` (JS) | `arkworks` (`ark-groth16`), `halo2`, `plonky2` | `hermez` / JNI |
| STARK / FRI | `FriStarkProver`, `Air` | `winterfell` (FFI), `stone-prover` | `starkware` (cairo-lang) | `winterfell`, `plonky3`, `risc0` | N/A |
| OT / garbling | `BaseObliviousTransfer`, `OtExtension`, `YaoGarbledCircuit` | `emp-toolkit`, `libOTe` | `mpyc` (secret sharing), `oblivious` | `swanky`, `scuttlebutt`, `fancy-garbling` | `FRESCO`, `JustGarble` (C) |
| Secret sharing / VSS | `SecretSharing`, `FeldmanVss`, `PedersenVss` | `libgfshare`, `sss` | `secretsharing`, `pycryptodome Shamir` | `vsss-rs`, `sharks` | `Tink` (Shamir ext.), `SecureShare` |
| Arithmetic MPC (Beaver/SPDZ) | `BeaverPool`, `ArithmeticMpc` | `MP-SPDZ`, `SCALE-MAMBA` | `mpyc`, `MP-SPDZ` driver | `swanky`, `mp-spdz-rs` | `FRESCO` |
| Threshold signatures | `MpcThresholdSigner`, `DkgSession` | `frost-secp256k1` bindings | `frost` (ZF) bindings | `frost-core`, `frost-ristretto255` | JNI wrappers |
| PSI | `PsiProtocol` | `libPSI`, `Microsoft APSI` | `openmined-psi` | `psi`, `apsi-rs` | `private-set-intersection` |
| Paillier | `PaillierCipher`, `PaillierThreshold` | `libhcs`, `GMP`-based | `python-paillier` (`phe`) | `paillier`, `kzen-paillier` | `javallier`, `jpaillier` |
| BFV / BGV / CKKS | `BfvContext`, `BgvContext`, `CkksContext` | `Microsoft SEAL`, `OpenFHE`, `HElib` | `TenSEAL`, `Pyfhel` | `fhe.rs`, `seal-rs`, `openfhe-rs` | `SEAL-Java`, `Lattigo` (Go) |
| TFHE | `TfheBoolGate`, `TfheUintOps`, `LookupTable` | `tfhe` (C API), `concrete-core` | `concrete-python`, `tfhe-rs` bindings | `tfhe-rs` (`FheUint8`, `ServerKey`) | `OpenFHE` (FHEW) |
| Not provided (R2-F1-05) | Marlin/Spartan/Nova folding schemes, Halo2 IPA over cycles of curves (`ZkCurve::Pallas` reserved), SPDZ2k, threshold FHE (multi-key CKKS), Paillier range proofs | - | - | - | - |

### Migration notes

| From | Typical call | Vetra |
| :--- | :--- | :--- |
| Rust `bulletproofs` | `RangeProof::prove_single(&bp_gens, &pc_gens, &mut transcript, v, &blinding, 64)` | `BulletproofRangeProof::prove_u64(v, &blinding, 64u8).await?` (transcript internal, label `Vetra.Bulletproofs.RangeProof.v1`) |
| Rust `merlin` | `transcript.append_message(b"dom-sep", b"...")` | `t.append_message("dom-sep", b"...")` (string labels) |
| `c-kzg-4844` | `blob_to_kzg_commitment(&c, &blob, &s)` | `KzgCommitment::blob_to_commitment(srs, &blob).await?` |
| SEAL | `evaluator.multiply_inplace(ct, ct2); evaluator.relinearize_inplace(ct, rk)` | `ctx.mul_relin(&rk, &ct, &ct2).await?` |
| SEAL CKKS | `evaluator.rescale_to_next_inplace(ct)` | `ctx.rescale(&ct).await?` |
| `tfhe-rs` | `let c = a.lt(&b); let m = c.if_then_else(&b, &a);` | `TfheUintOps::lt` then `if_then_else` (`ASYNC`, `$handle` awaited) |
| `python-paillier` | `public_key.encrypt(5)`; `a + b` | `PaillierCipher::encrypt(...)`, `add_ciphertexts(...)` |
| `libOTe` | `IknpOtExtSender::send(msgs, prng, chl)` | `OtExtension::run_sender(ch, peer, OtExtensionKind::Iknp, &msgs).await?` |

---

# 35. PLATFORM NOTES, TESTS AND BENCHMARKS

## 35.1 Platform and acceleration

- **GPU / SIMD acceleration**: `FriStarkProver`, `KzgCommitment`, `Groth16Prover`, `PlonkCircuitBuilder`, `BulletproofRangeProof` and every RLWE/TFHE op offload large NTTs and MSMs to `$tier1_vram` (`$@Hod: "vmem_tier"($tier1_vram)`) when a GPU/NPU `$pu` is present, falling back to AVX-512 IFMA (52-bit limb Montgomery, `vpmadd52luq`/`vpmadd52huq`) on x86-64 or NEON/SVE2 plus `umulh` on ARM64 on CPU. Results are bit-identical on every backend (verified by `$test`s below).
- **x86-64 specifics**: `MULX/ADX` dual-carry chains for 4/6-limb Montgomery multiplication, `VAES`/`AES-NI` for fixed-key garbling hashes, `PCLMULQDQ` for GF(2^128) in KOS/MACs, `SHA-NI` where the transcript backend uses SHA-2. **ARM64**: `ADCS/ADDS` chains, `FEAT_AES`/`FEAT_PMULL`, `FEAT_SHA3` (EOR3/RAX1/BCAX/XAR) for Keccak transcripts.
- **Constant time**: scalar and field operations on secrets use the `$const_time` kernels of [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md); data-dependent window tables in MSM are only used on *public* points/scalars (verification), never on witnesses.
- **Memory budgets** (planning numbers): Groth16 proving key `~0.4 GiB` at `2^22` constraints; PLONK/KZG SRS for `2^20` gates `~96 MiB` G1 (+ lookups); STARK trace `2^20 x 80` columns `~640 MiB` base plus `B`-times LDE (blowup 16 -> ~10 GiB, spill via `$tier3_cxl`); TFHE server key `~25-60 MiB`; CKKS Galois keys at `N = 16384` with 15 rotation steps `~1-2 GiB`.

## 35.2 Tests and benchmarks

```vetra
$test: "crypto_pedersen_and_schnorr_zk_smoke" {
    $var: $buf[u8, 32] r1 <- [0x11u8; 32];
    $var: $buf[u8, 32] r2 <- [0x22u8; 32];
    $var: PedersenCommitment c1 <- PedersenCommitment::commit_u64(100u64, &r1);
    $var: PedersenCommitment c2 <- PedersenCommitment::commit_u64(250u64, &r2);
    $var: PedersenCommitment c_sum <- PedersenCommitment::add_commitments(&c1, &c2);
    assert_eq(c_sum.point_ristretto.len(), 32u);
    # homomorphism: Com(100, r1) + Com(250, r2) opens to value 350 under r1 + r2
    $var: $buf[u8, 32] r_sum <- ScalarOps::add(&r1, &r2);
    c_sum.verify_opening(350u64, &r_sum)?;
}

$test: "dleq_roundtrip_and_tamper" {
    $var: $buf[u8, 32] x <- ScalarOps::from_u64(7u64);
    $var: $buf[u8, 32] b <- Ristretto255::hash_from_uniform_bytes(&[0xABu8; 64]);
    $var: $buf[u8, 32] a <- Ristretto255::scalar_mul_base(&x);
    $var: $buf[u8, 32] c <- RistrettoOps::mul(&b, &x)?;
    $var: $buf[u8, 64] p <- DleqProof::prove("t.dleq", &x, &b, &a, &c)?;
    DleqProof::verify("t.dleq", &b, &a, &c, &p)?;
    $var: $buf[u8, 64] bad <- p;
    bad[10] <- bad[10] ^ 0x01u8;
    assert_true(DleqProof::verify("t.dleq", &b, &a, &c, &bad).is_err());
}

$test: "bulletproof_64bit_rejects_out_of_range_and_bad_width" {
    $var: $buf[u8, 32] blind <- [0x33u8; 32];
    assert_eq(BulletproofRangeProof::prove_u64(5u64, &blind, 7u8).await.unwrap_err(), ZkMpcFheError::ERR_ZK_MPC_FHE_INVALID_BIT_WIDTH.into());
    assert_eq(BulletproofRangeProof::prove_u64(256u64, &blind, 8u8).await.unwrap_err(), ZkProofError::ERR_ZK_PROOF_RANGE_OUT_OF_BOUNDS);
    assert_eq(BulletproofRangeProof::size_bytes(64u8, 1u32), 672usize);
    assert_eq(BulletproofRangeProof::size_bytes(64u8, 2u32), 736usize);
}

$test: "shamir_vss_threshold_and_feldman_verify" {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: $buf[u8, 32] secret <- ScalarOps::from_u64(424242u64);
    $var: ($list[Share] shares, FeldmanCommitments comms) <-- FeldmanVss::deal(&secret, 3u16, 5u16, &mut rng)?;
    for s in &shares { FeldmanVss::verify_share(s, &comms)?; }
    $var: Zeroizing[$buf[u8, 32]] rec <- SecretSharing::shamir_reconstruct(&[shares[0].clone(), shares[2].clone(), shares[4].clone()])?;
    assert_eq(*rec.borrow(), secret);
    assert_true(SecretSharing::shamir_reconstruct(&[shares[0].clone(), shares[0].clone(), shares[1].clone()]).is_err());
}

$test: "groth16_and_bfv_roundtrip_smoke" {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: BfvContext bfv <- BfvContext::new(4096u, 65537u64)?;
    $var: (RlweSecretKey sk, RlwePublicKey pk, RlweRelinKeys rk) <-- bfv.keygen(&mut rng).await?;
    $var: RlweCiphertext ct_a <- bfv.encrypt_i64(&pk, &[10i64, 20i64], &mut rng).await?;
    $var: RlweCiphertext ct_b <- bfv.encrypt_i64(&pk, &[32i64, 22i64], &mut rng).await?;
    $var: RlweCiphertext ct_sum <- bfv.add_ct(&ct_a, &ct_b)?;
    $var: $list[i64] out <- bfv.decrypt_i64(&sk, &ct_sum)?;
    assert_eq(out[0], 42i64);
    assert_eq(out[1], 42i64);
    # multiplication needs relinearization before the next operation
    $var: RlweCiphertext prod <- bfv.mul_relin(&rk, &ct_a, &ct_b).await?;
    $var: $list[i64] pout <- bfv.decrypt_i64(&sk, &prod)?;
    assert_eq(pout[0], 320i64);
    assert_eq(pout[1], 440i64);
    assert_true(bfv.noise_budget_bits(&sk, &prod)? > 0i32);
}

$test: "garbled_and_gate_two_party" {
    $var: NetlistIr nl <- NetlistIr::parse("1 3\n2 1 1\n1 1\n\n2 1 0 1 2 AND\n")?;
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (GarbledCircuit gc, GarblerSecrets gs) <-- YaoGarbledCircuit::garble(&nl, &mut rng).await?;
    $var: $list[$buf[u8, 16]] alice <- YaoGarbledCircuit::encode_inputs(&gs, 0u32, &[1u8])?;
    $var: $list[$buf[u8, 16]] bob <- [gs.input_labels[1].1];                         # Bob's bit = 1 (label for 1; obtained through OT in a real run)
    $var: $buf[u8] out <- YaoGarbledCircuit::evaluate(&gc, &nl, [alice[0], bob[0]]).await?;
    assert_eq(out[0] & 1u8, 1u8);
}

$bench: "bulletproof_64bit_prove_and_verify" {
    $var: $buf[u8, 32] blind <- [0x33u8; 32];
    $var: (PedersenCommitment com, BulletproofRangeProof p) <-- BulletproofRangeProof::prove_u64(12345u64, &blind, 64u8).await?;
    p.verify(&com, 64u8).await?;
}

$bench: "tfhe_u16_lt_and_select" {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: (TfheClientKey ck, TfheServerKey sk) <-- TfheBoolGate::keygen(&mut rng).await?;
    $var: TfheUint a <- TfheUintOps::encrypt(&ck, TfheUintWidth::U16, &7u16.to_le_bytes(), &mut rng)?;
    $var: TfheUint b <- TfheUintOps::encrypt(&ck, TfheUintWidth::U16, &9u16.to_le_bytes(), &mut rng)?;
    $var: TfheBit lt <- TfheUintOps::lt(&sk, &a, &b).await?;
    $var: TfheUint m <- TfheUintOps::if_then_else(&sk, &lt, &b, &a).await?;
}

$bench: "ckks_mul_rescale_n16384" {
    $var: OsCsprng rng <- OsCsprng::new();
    $var: CkksContext ctx <- CkksContext::with_params(RlweParams::preset_ckks_16384())?;
    $var: (RlweSecretKey sk, RlwePublicKey pk, RlweRelinKeys rk) <-- ctx.keygen(&mut rng).await?;
    $var: RlweCiphertext a <- ctx.encrypt_vec_f64_pk(&pk, &[1.5, 2.5, 3.5], &mut rng).await?;
    $var: RlweCiphertext p <- ctx.eval_mul_relinearize(&a, &a).await?;
    $var: RlweCiphertext r <- ctx.rescale(&p).await?;
}
```

- **Determinism tests**: every `prove` has a golden-vector `$test` using a seeded `ChaCha20Rng` and a fixed transcript label; the golden proof bytes are identical across x86-64, ARM64 and the GPU backend.
- **Fuzzing**: `from_bytes`/`from_wire`/`parse` of every proof, key, ciphertext and netlist have `$fuzz` targets (structure-aware: valid header + mutated payload); a decoder must never panic and must return `ERR_ZK_MPC_FHE_MALFORMED_ENCODING` / `INVALID_POINT`.
- **Known-answer tests**: RFC 9591 FROST ciphersuite vectors, RFC 9496 Ristretto255, EIP-4844 `c-kzg` vectors, HE-standard parameter table, and NIST SP 800-38/FIPS 197 AES vectors for the garbling hash.
