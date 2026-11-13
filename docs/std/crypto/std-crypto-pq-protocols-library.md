# STANDARD POST-QUANTUM, PKI/X.509 & SECURE CHANNEL PROTOCOLS ($std::crypto::pq, pki, protocols)

- **NOTE**: This specification defines **`$std::crypto::pq`**, **`$std::crypto::pki`**, and **`$std::crypto::protocols`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Covers classical `RSA-OAEP` / `RSA-PSS` / `PKCS1v15` (with CRT fault verification and blinding) and legacy `DSA`; NIST **Post-Quantum Cryptography Standards** (`FIPS 203` **`MlKem`**, `FIPS 204` **`MlDsa`**, `FIPS 205` **`SlhDsa`**, draft `FIPS 206` **`FnDsa`**), hybrid/composite KEMs (**`X25519MlKem768`**, `SecP256r1MlKem768`, `SecP384r1MlKem1024`, **`XWing`**), HPKE with PQ KEMs, the **ASN.1 DER/PEM & X.509 v3** entry points, the **Noise Protocol Framework** (all 15 fundamental patterns, PSK modifiers), **Signal X3DH / PQXDH + Double Ratchet / SPQR**, the **TLS 1.3** handshake state machines and key schedule, and **`AgeFileVault`** encrypted files.
- **NOTE (execution model)**: Vetra is Hyper-Async. Classes used here: **`COMPUTE`** (pure local arithmetic on in-memory operands, never blocks: every keygen/encaps/decaps/sign/verify/handshake-message step), **`ASYNC`** (returns `$handle[T]` and completes through `$intr`/`$intr_cycle`: `*_async` batch forms fanned over the worker pool, far-tier payload streaming, key generation while the entropy pool is unseeded, network-bound TLS/Noise I/O) and **`SYNC-GATE`** (only constant-time zeroization of secret keys/seeds/chain keys and the capability/ECC trap on a locked-page violation). Nothing in this library is a blocking call.
- **NOTE (memory tiers)**: secret keys, seeds, ratchet chain keys and traffic secrets live in `Zeroizing[...]` on `$tier1_secure_sram` (alias of the secure region of `$tier1_vram`, see [`containers-and-constants.md`](../../conventions/containers-and-constants.md)) when present, otherwise `mlock`-ed `$tier2_dram`; they are never placed on `$tier3_cxl`, `$tier4_zram` or `$tier5_storage` (`ERR_CRYPTO_TIER_FORBIDDEN`, see [`std-crypto-library.md`](std-crypto-library.md)). Public keys, ciphertexts, signatures and signed messages are ordinary buffers and may live on any of the six tiers.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (receivers)**: method receivers follow the dominant form of this package (`&self`, `&mut self`, `&mut $self`); the owner has not chosen a final notation (R2-A5-02).
- **NOTE (RSA/DSA/PyCA items)**: the PyCA-shaped `RSA*`/`DSA*`/padding surface in sections 9 and 10 keeps its own error types (`InvalidKey`, `InvalidSignature`, `InvalidTag`, `X509VerificationError`) defined in [`std-crypto-library.md`](std-crypto-library.md) and [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md); everything else here returns `PqProtoError` (section 16).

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
| HPKE | RFC 9180 | `PqHpke` (PQ KEMs), classical in [`std-crypto-dh-ecc`](std-crypto-dh-ecc-library.md) | - | PQ codepoints PENDING (R2-B-01) |
| RSA PKCS#1 v2.2 (OAEP, PSS, v1.5) | RFC 8017, FIPS 186-5 | `RSAPrivateKey`, `PSS`, `OAEP`, `PKCS1v15` | - (classical) | normative; >= 2048 bit |
| DSA | FIPS 186-4 (verify-only in FIPS 186-5) | `DSAPrivateKey` | - (classical) | legacy |
| Noise | Noise revision 34 | `NoiseHandshake` | - | normative |
| X3DH / PQXDH / Double Ratchet / SPQR | Signal specifications | `DoubleRatchetSession` | - | normative |
| TLS 1.3 | RFC 8446 (+ RFC 8447 registries) | `Tls13Session` | - | normative |
| age v1 | C2SP age spec | `AgeFileVault` | - | normative |

Security categories (FIPS 203 Table 2): category 1 = at least as hard to break as AES-128 key search, 3 = AES-192, 5 = AES-256; ML-DSA category 2 means collision search on SHA-256. The default profile selects `MlKem768`, `MlDsa65`, `SlhDsa::Sha2_128s` (tiny keys, cheap verify) / `Sha2_128f` (fast sign), and the hybrid `X25519MlKem768`. Levels below category 3 are allowed but audited (section 17).

**Not provided** (no Vetra surface by design): CRYSTALS-Kyber round-3 / Dilithium round-3 (incompatible with the final FIPS encodings), liboqs experimental KEMs (BIKE, HQC, Classic McEliece, FrodoKEM, NTRU-Prime beyond the sntrup761 used by SSH in [`std-net-automation`](../net/std-net-automation-library.md)), Rainbow/SIKE (broken), XMSS/LMS stateful hash signatures (state management belongs to a dedicated `$std::crypto::hbs` post-pass, see gap R2-B-03), the legacy `X25519Kyber768Draft00` TLS group `0x6399` (never offered; ignored if a peer selects it).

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
| `RSAPrivateKey` / `DSAPrivateKey` | Locked CRT components (`p, q, dmp1, dmq1, iqmp`), zeroed on `$drop` | `&self` for `sign`/`decrypt` (blinding per call) | RSA-2048 sign ~1.2 ms, verify ~0.04 ms (x86-64 reference core) | `sign` always re-verifies CRT output against `public_key()` |
| `NoiseHandshake` | Owns chaining key `ck`, hash `h`, ephemeral keys; zeroed on `into_transport()` | `&mut self` | O(1) per handshake message | `into_transport` consumes handshake state |
| `DoubleRatchetSession` | Owns root key, chain keys, bounded skipped-key cache in locked memory | `&mut self` | O(1) per message + O(skipped) | Evicts oldest skipped keys past `MAX_SKIP` |
| `Tls13Session` | Owns traffic keys + AEAD state; zeroed on `$drop` | `&mut self` for record encrypt/decrypt | O(len) | Supports `key_update()` without re-handshake |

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
    $fn:"decapsulate_batch_async"(MlKemLevel level, &$buf[u8] dk, &$list<$buf[u8]> cts) -> $handle[Result[$list<Zeroizing[$buf[u8, 32]]>, PqProtoError]]; # ASYNC, worker-pool fan-out, per-item constant time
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
    $fn:"verify_batch_async"(MlDsaLevel level, &$list<MlDsaItem> items) -> $handle[$list<bool>];                          # ASYNC, per-item verdicts, no short-circuit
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

Classical HPKE (`DHKEM(P-256/384/521, X25519, X448)`, three KDFs, AES-GCM/ChaCha20-Poly1305/ExportOnly, the four modes Base/PSK/Auth/AuthPSK, key schedule `LabeledExtract`/`LabeledExpand` with prefix `"HPKE-v1"`, nonce = `base_nonce XOR I2OSP(seq, Nn)`) is specified once in [`std-crypto-dh-ecc-library.md`](std-crypto-dh-ecc-library.md) section 1.5 (`HpkeContext`, `HpkeSuite`); this document adds only the wrapper that accepts a **KEM that is not a Diffie-Hellman function**. A PQ KEM is a plain `Encap/Decap` pair, so the `Auth`/`AuthPSK` modes (which need `AuthEncap`) are **not available** and return `ERR_PQ_HPKE_MODE_UNSUPPORTED`.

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
    $fn:"seal"(&mut self, &$buf[u8] aad, &$buf[u8] pt) -> Result[$buf[u8], PqProtoError];             # advances seq; ERR_PQ_HPKE_SEQ_OVERFLOW at 2^(8*Nn) - 1
    $fn:"open"(&mut self, &$buf[u8] aad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], PqProtoError];   # ERR_PQ_HPKE_OPEN_FAILED on tag failure (sequence NOT advanced)
    $fn:"export"(&self, &$buf[u8] exporter_context, usize len) -> Result[Zeroizing[$buf[u8]], PqProtoError];   # len <= 255 * Nh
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

> Exhaustive PyCA `cryptography.hazmat.primitives.asymmetric.{rsa, padding, types}` surface, layered atop [`$std::ssl`](std-ssl-tls-library.md) and [`$std::openssl`](std-ssl-tls-library.md). For complete X.509 certificates, CRLs, CSRs, OCSP, PKCS#12/PKCS#7 and RFC 5280 trust verification, see [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md).

```vetra
# ==========================================
# A. PyCA Asymmetric Padding & Key Unions (asymmetric.padding / types)
# ==========================================
$trait: AsymmetricPadding {
    $fn:"name"(&self) -> str;
}

$cls: "PKCS1v15" $impl AsymmetricPadding {
    $static $method: "new"() -> PKCS1v15;
    $mtd:"name"() -> str { $ret "EMSA-PKCS1-v1_5"; }
}

$cls: "MGF1" {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> MGF1;
    $mtd:"algorithm"(&self) -> &dyn HashAlgorithm;
}

$cls: "PSS" $impl AsymmetricPadding {
    usize MAX_LENGTH <- 0xffffffffusize;
    usize AUTO       <- 0xfffffffeusize;
    usize DIGEST_LENGTH <- 0xfffffffdusize;
    $static $method: "new"(&MGF1 mgf, usize salt_length) -> PSS;
    $mtd:"name"() -> str { $ret "EMSA-PSS"; }
    $mtd:"mgf"(&self) -> &MGF1;
    $mtd:"salt_length"(&self) -> usize;
}

$cls: "OAEP" $impl AsymmetricPadding {
    $static $method: "new"(&MGF1 mgf, &dyn HashAlgorithm algorithm, Option[Vec[u8]] label <- None) -> OAEP;
    $mtd:"name"() -> str { $ret "EME-OAEP"; }
    $mtd:"algorithm"(&self) -> &dyn HashAlgorithm;
    $mtd:"label"(&self) -> Option[Vec[u8]];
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
    $mtd:"public_key"(&self) -> RSAPublicKey;
}

$cls: "RSAPrivateNumbers" {
    $static $method: "new"(Vec[u8] p, Vec[u8] q, Vec[u8] d, Vec[u8] dmp1, Vec[u8] dmq1, Vec[u8] iqmp, &RSAPublicNumbers public_numbers) -> Result[RSAPrivateNumbers, InvalidKey];
    $mtd:"private_key"(&self) -> RSAPrivateKey;
}

$cls: "RSAPublicKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"encrypt"(&self, &$buf[u8] plaintext, &dyn AsymmetricPadding padding) -> Result[Vec[u8], InvalidKey];
    $mtd:"verify"(&self, &$buf[u8] signature, &$buf[u8] data, &dyn AsymmetricPadding padding, &dyn HashAlgorithm algorithm) -> Result[void, InvalidSignature];
    $mtd:"recover_data_from_signature"(&self, &$buf[u8] signature, &dyn AsymmetricPadding padding, Option[&dyn HashAlgorithm] algorithm) -> Result[Vec[u8], InvalidSignature];
    $mtd:"public_numbers"(&self) -> RSAPublicNumbers;
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec[u8];
}

$cls: "RSAPrivateKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"public_key"(&self) -> RSAPublicKey;
    $mtd:"decrypt"[$const_time](&self, &$buf[u8] ciphertext, &dyn AsymmetricPadding padding) -> Result[Vec[u8], InvalidKey];
    $mtd:"sign"[$const_time](&self, &$buf[u8] data, &dyn AsymmetricPadding padding, &dyn HashAlgorithm algorithm) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_numbers"(&self) -> RSAPrivateNumbers;
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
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
    $mtd:"parameters"(&self) -> DSAParameters;
}

$cls: "DSAPublicNumbers" {
    $static $method: "new"(Vec[u8] y, &DSAParameterNumbers parameter_numbers) -> DSAPublicNumbers;
    $mtd:"public_key"(&self) -> DSAPublicKey;
}

$cls: "DSAPrivateNumbers" {
    $static $method: "new"(Vec[u8] x, &DSAPublicNumbers public_numbers) -> DSAPrivateNumbers;
    $mtd:"private_key"(&self) -> DSAPrivateKey;
}

$cls: "DSAParameters" {
    $mtd:"generate_private_key"(&self) -> DSAPrivateKey;
    $mtd:"parameter_numbers"(&self) -> DSAParameterNumbers;
}

$cls: "DSAPublicKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"parameters"(&self) -> DSAParameters;
    $mtd:"public_numbers"(&self) -> DSAPublicNumbers;
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"verify"(&self, &$buf[u8] signature, &$buf[u8] data, &dyn HashAlgorithm algorithm) -> Result[void, InvalidSignature];
}

$cls: "DSAPrivateKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"public_key"(&self) -> DSAPublicKey;
    $mtd:"parameters"(&self) -> DSAParameters;
    $mtd:"sign"[$const_time](&self, &$buf[u8] data, &dyn HashAlgorithm algorithm) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_numbers"(&self) -> DSAPrivateNumbers;
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
}

$fn:"dsa_generate_parameters"(u32 key_size) -> Result[DSAParameters, InvalidKey];
$fn:"dsa_generate_private_key"(u32 key_size) -> Result[DSAPrivateKey, InvalidKey];
```

---

# 11. ASN.1 DER/PEM & X.509 ENTRY POINTS (`$std::crypto::pki`)

The full ASN.1 codec, certificate/CRL/CSR/OCSP/CT/PKCS#7/#12 surfaces and RFC 5280 path validation live in [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md). This section defines only the thin one-shot helpers used by the protocol layers below. PQ keys in certificates follow the IETF LAMPS profiles: ML-KEM / ML-DSA / SLH-DSA `SubjectPublicKeyInfo` carry the raw FIPS public-key bytes under the OIDs listed in sections 3-5 (no parameters field); private keys are PKCS#8 `OneAsymmetricKey` carrying the seed, the expanded key, or both (`PqPrivateFormat`; `Seed` is the default).

```vetra
$struct: X509CertSpec {
    string common_name;
    $list<string> san_dns_names;
    $list<string> san_ip_addrs;
    bool is_ca;
    u32 validity_days;
}

$enum: PqPrivateFormat { Seed, Expanded, Both }

$class: "X509CertTool" {
    $fn:"create_self_signed_ed25519"(X509CertSpec spec) -> Result[(string, Zeroizing[string]), PqProtoError]; # (cert_pem, key_pem)
    $fn:"create_self_signed_mldsa"(X509CertSpec spec, MlDsaLevel level, PqPrivateFormat fmt, &mut OsCsprng rng) -> Result[(string, Zeroizing[string]), PqProtoError];
    $fn:"verify_chain"(string leaf_pem, $list<string> intermediates_pem, string trust_root_pem, string dns_hostname, u64 now_unix) -> Result[$void, PqProtoError];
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
    $list<string> modifiers;     # e.g. ["psk0"], ["psk2"], ["fallback"]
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
    $static $fn:"new"(&NoiseParams params, bool is_initiator, &$buf[u8] prologue, Option[&$buf[u8]] s_priv, Option[&$buf[u8]] e_priv, Option[&$buf[u8]] rs_pub, Option[&$buf[u8]] re_pub, $list<$buf[u8]> psks, &mut OsCsprng rng) -> Result[NoiseHandshake, PqProtoError];   # e_priv injection for $kat only
    $fn:"write_message"(&mut $self, &$buf[u8] payload) -> Result[$buf[u8], PqProtoError];
    $fn:"read_message"(&mut $self, &$buf[u8] msg) -> Result[$buf[u8], PqProtoError];
    $fn:"is_finished"(&self) -> bool;
    $fn:"handshake_hash"(&self) -> $buf[u8];                      # channel-binding value h
    $fn:"remote_static"(&self) -> Option[$buf[u8]];
    $fn:"into_transport"($self) -> Result[(CipherState, CipherState), PqProtoError]; # (send_cs, recv_cs)
}

$class: "CipherState" {
    $fn:"encrypt_with_ad"(&mut self, &$buf[u8] ad, &$buf[u8] pt) -> Result[$buf[u8], PqProtoError];
    $fn:"decrypt_with_ad"(&mut self, &$buf[u8] ad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], PqProtoError];   # nonce advances only on success
    $fn:"rekey"(&mut self) -> void;                               # k = ENCRYPT(k, 2^64-1, "", zeros(32))[0:32]
    $fn:"set_nonce"(&mut self, u64 n) -> void;                    # out-of-order transports (datagrams)
    $fn:"nonce"(&self) -> u64;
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
    $fn:"ratchet_encrypt"(&mut $self, &$buf[u8] plaintext, &$buf[u8] ad) -> Result[$buf[u8], PqProtoError];
    $fn:"ratchet_decrypt"(&mut $self, &$buf[u8] msg_wire, &$buf[u8] ad) -> Result[Zeroizing[$buf[u8]], PqProtoError];
    $fn:"skipped_key_count"(&self) -> u32;
    $fn:"pq_epoch"(&self) -> u32;
    $fn:"serialize"(&self) -> Zeroizing[$buf[u8]];               # contains all chain keys; encrypting at rest is the caller's job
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

The record/handshake engine ships in [`std-ssl-tls-library.md`](std-ssl-tls-library.md); this module owns the **crypto-visible** state machines and the PQ hybrid group negotiation.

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
    $mtd:"encrypt_record"(&mut self, &$buf[u8] plaintext) -> Vec[u8];
    $mtd:"decrypt_record"(&mut self, &$buf[u8] ciphertext) -> Result[Vec[u8], InvalidTag];
    $mtd:"key_update"(&mut self) -> void;
    $mtd:"negotiated_group"(&self) -> u16;                       # e.g. 0x11EC
    $mtd:"exporter"(&self, &$buf[u8] label, &$buf[u8] context, usize len) -> Zeroizing[$buf[u8]];   # RFC 8446 section 7.5 (RFC 5705)
}
```

---

# 15. AGE FILE ENCRYPTION - `AgeFileVault`

Format (C2SP age v1): header line `age-encryption.org/v1`, one stanza per recipient (`-> X25519 <b64 ephemeral share>` + wrapped 16-byte file key), `--- <b64 header MAC>`. X25519 stanza: shared secret from the ephemeral share and the recipient key; wrap key = `HKDF-SHA256(salt = share || recipient_pk, ikm = shared, info = "age-encryption.org/v1/X25519")`; the file key is wrapped with ChaCha20-Poly1305 under a zero nonce. Scrypt stanza: `-> scrypt <b64 salt16> <log2N>`, key = `scrypt(password, salt = "age-encryption.org/v1/scrypt" || salt16, N = 2^log2N, r = 8, p = 1)`; exactly one scrypt stanza and no other recipients; work factor capped by `max_work_factor` (default 22). Header MAC = `HMAC-SHA256(HKDF(file_key, salt = "", info = "header"), header-up-to-"---")`. Payload: 16-byte random nonce; payload key = `HKDF-SHA256(file_key, salt = nonce, info = "payload")`; **STREAM** with ChaCha20-Poly1305, 64 KiB plaintext chunks, 12-byte nonce = 11-byte big-endian counter plus a final-chunk flag byte (`0x01` on the last chunk). Recipients encode as bech32 `age1...`, identities as `AGE-SECRET-KEY-1...`. Post-quantum hybrid recipients (ML-KEM-768 + X25519 using an X-Wing-style combiner) are accepted through `recipient_x25519_or_pq_pks`; the exact stanza name and KDF labels of the hybrid recipient type are tracked as R2-B-02.

```vetra
$struct: AgeOptions { u32 max_work_factor; bool armor; }

$class: "AgeFileVault" {
    $static $fn:"encrypt_to_recipients"(&$list<string> recipient_x25519_or_pq_pks, &$buf[u8] pt) -> Result[$buf[u8], PqProtoError];
    $static $fn:"decrypt_with_identity"(&$buf[u8] identity_sk, &$buf[u8] ciphertext) -> Result[Zeroizing[$buf[u8]], PqProtoError];
    $static $fn:"encrypt_with_passphrase"(&$buf[u8] passphrase, u32 log2_n, &$buf[u8] pt) -> Result[$buf[u8], PqProtoError];
    $static $fn:"decrypt_with_passphrase"(&$buf[u8] passphrase, &AgeOptions opts, &$buf[u8] ciphertext) -> Result[Zeroizing[$buf[u8]], PqProtoError];
    $static $fn:"encrypt_stream_async"(&$list<string> recipients, &$buf[u8] src_far, &$buf[u8] dst_far) -> $handle[Result[u64, PqProtoError]];   # ASYNC, per-chunk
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
- [`std-crypto-dh-ecc-library.md`](std-crypto-dh-ecc-library.md) - X25519/X448, ECDH/ECDSA, classical HPKE (`HpkeContext`, section 1.5).
- [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md) - SHA-2/SHA-3/SHAKE, HKDF, scrypt.
- [`std-crypto-symmetric-library.md`](std-crypto-symmetric-library.md) - AES-GCM, ChaCha20-Poly1305 used by Noise/TLS/age.
- [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md) - full X.509/ASN.1; [`std-ssl-tls-library.md`](std-ssl-tls-library.md) - record layer and TLS stack.
- [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md) - NTT roots, DRBG; [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.
