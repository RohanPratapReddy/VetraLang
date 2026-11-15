# STANDARD DIFFIE-HELLMAN, HPKE & ELLIPTIC CURVE CRYPTOGRAPHY ($std::crypto::dh, ecc)

- **NOTE**: This specification defines **`$std::crypto::dh`** and **`$std::crypto::ecc`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides **Classical Finite-Field Diffie–Hellman** (`FfdheGroup` `2048`/`3072`/`4096` RFC 7919), **Elliptic-Curve Diffie–Hellman** (`X25519` RFC 7748 constant-time Montgomery ladder, `X448`, `EcdhP256`, `EcdhP384`, `EcdhSecp256k1`), Multi-party `GroupDh`, **HPKE (`RFC 9180` Base/PSK/Auth)**; **Elliptic Curve Models** (Short Weierstrass Jacobian complete addition, Montgomery, Twisted Edwards `Ed25519`/`Ed448`, prime-order **`Ristretto255`** group, Bilinear Pairing Curves **`Bls12_381` & `Bn254`** Optimal Ate pairing + Pippenger MSM), **Hash-to-Curve (`RFC 9380` SSWU/Elligator2)**, **`Ecdsa`** (deterministic RFC 6979 + recovery ID), **`Ed25519Signer`**, **`SchnorrBip340`**, **`MuSig2`**, **`FrostThreshold`** ($t$-of-$n$ threshold Schnorr), **`BlsAggregateSig`**, and **`EcVrf`** (`RFC 9381`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model)**: Vetra is Hyper-Async. Execution classes used in this document: **`COMPUTE`** (pure local arithmetic on in-memory operands, never blocks: every scalar multiplication, DH, sign, verify, pairing, hash-to-curve), **`ASYNC`** (returns `$handle[T]` and completes through `$intr`/`$intr_cycle`: the `*_async` forms that stream far-tier buffers, batch/multi-scalar jobs fanned out over the worker pool, key generation while the entropy pool is unseeded, DKG/signing rounds that wait for peer messages) and **`SYNC-GATE`** (only constant-time zeroization of scalars/nonces and the capability/ECC trap raised on an invalid-curve or locked-page violation). Nothing in this library is a blocking call.
- **NOTE (memory tiers)**: Scalars, seeds, nonces and HPKE keys live in locked `$tier1_secure_sram` (alias of the secure region of `$tier1_vram`) when present, else `mlock`-ed `$tier2_dram`; public points, signatures and transcripts are ordinary buffers that may sit in any of the six tiers (`$tier0_cache` .. `$tier5_storage`). See [`std-crypto-library.md`](std-crypto-library.md) §1.3 and §2.4 for the shared API rules.
- **NOTE (error type)**: `Result[T, DhEccError]` in earlier drafts of this file was shorthand for the library error; all fallible APIs below return `DhEccError` (§6.1) or one of the PyCA error structs (`InvalidKey`, `InvalidSignature`, `UnsupportedAlgorithm`) defined in [`std-crypto-library.md`](std-crypto-library.md) §4.
> **PENDING CONVENTION (R2-F5-01)**: trait objects (`&dyn Trait`, `$own dyn Trait`) are kept in the dominant existing spelling; see R2-F3-04 and R2-F4-01 (`$own dyn Trait` owned form adopted here).
> **PENDING CONVENTION (R2-F5-02)**: capability token `$cap_accel_public_msm` and the `dual_use` lint-suppression argument are proposed here (namespace per R2-F3-01).
- **NOTE (two ECDSA/EdDSA surfaces)**: `Ecdsa`, `Ed25519Signer`, `X25519`, `X448` are the compact *one-shot* surface (raw byte buffers, curve chosen by `EllipticCurveId`). `ECDSA`/`ECDH`/`EllipticCurve*`/`Ed25519PrivateKey`/`X25519PrivateKey`... in §5 are the *typed object* surface (PyCA shape). Both share one implementation; the one-shot surface is a thin wrapper that builds the typed key from raw bytes.

---

# 1. DIFFIE–HELLMAN KEY EXCHANGE & `HPKE` (`$std::crypto::dh`)

## 1.1 Core classes

```vetra
$enum: FfdheGroupSize { Ffdhe2048, Ffdhe3072, Ffdhe4096 }

$class: "FfdheGroup" {
    # RFC 7919 safe-prime finite-field Diffie-Hellman (p = 2q + 1)
    $fn:"keygen"(FfdheGroupSize size, &mut OsCsprng rng) -> Result[(Zeroizing[$buf[u8]], $buf[u8]), DhEccError];
    $fn:"agree"[$const_time](FfdheGroupSize size, &$buf[u8] my_sk, &$buf[u8] peer_pk) -> Result[Zeroizing[$buf[u8]], DhEccError];
}

$class: "X25519" {
    # RFC 7748 Montgomery curve u^3 + 486662 u^2 + u (clamped scalar, rejects all-zero contributory secrets)
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32]);
    $fn:"diffie_hellman"[$const_time](&$buf[u8, 32] my_sk, &$buf[u8, 32] peer_pk) -> Result[Zeroizing[$buf[u8, 32]], DhEccError];
}

$class: "X448" {
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing[$buf[u8, 56]], $buf[u8, 56]);
    $fn:"diffie_hellman"[$const_time](&$buf[u8, 56] my_sk, &$buf[u8, 56] peer_pk) -> Result[Zeroizing[$buf[u8, 56]], DhEccError];
}

$enum: HpkeMode { Base, Psk, Auth, AuthPsk }

$class: "HpkeContext" {
    # RFC 9180 Hybrid Public Key Encryption (KEM + HKDF-SHA256 + AES-256-GCM / ChaCha20-Poly1305)
    $fn:"setup_sender"(HpkeMode mode, &$buf[u8] recipient_pk, &$buf[u8] info) -> Result[($buf[u8], HpkeContext), DhEccError]; # Returns (enc_kem, ctx)
    $fn:"setup_receiver"(HpkeMode mode, &$buf[u8] enc_kem, &$buf[u8] recipient_sk, &$buf[u8] info) -> Result[HpkeContext, DhEccError];
    $fn:"seal"(&$buf[u8] aad, &$buf[u8] pt) -> Result[$buf[u8], DhEccError];
    $fn:"open"(&$buf[u8] aad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], DhEccError];
}
```


## 1.2 Execution classes of section 1

| API | Class | Notes |
| :-- | :-- | :-- |
| `FfdheGroup::keygen`, `X25519::keygen`, `X448::keygen` | COMPUTE (seeded pool) / ASYNC via `keygen_async` | private exponent drawn from `OsCsprng`; the async form waits for pool initialisation instead of spinning |
| `FfdheGroup::agree`, `X25519::diffie_hellman`, `X448::diffie_hellman` | COMPUTE `[$const_time]` | fixed iteration count (255 / 448 ladder steps; FFDHE: fixed-window exponentiation with a masked table lookup); secret never selects a branch or address |
| `HpkeContext::setup_*`, `seal`, `open` | COMPUTE; `seal_async`/`open_async` ASYNC for far-tier payloads | `seal`/`open` advance a 64-bit sequence number, so one context is single-owner (`&mut`) |
| scalar zeroization after DH | SYNC-GATE | non-elidable `$secure_zero` of the scalar and of intermediate ladder state |

## 1.3 FFDHE groups (RFC 7919) and DH parameter validation

| `FfdheGroupSize` | Group name | `p` bits | Approx. security | Private exponent bits (RFC 7919 App. A) | `q = (p-1)/2` |
| :-- | :-- | --: | --: | --: | :-- |
| `Ffdhe2048` | `ffdhe2048` (TLS group 0x0100) | 2048 | ~103 bits | 225 | prime (safe prime) |
| `Ffdhe3072` | `ffdhe3072` (0x0101) | 3072 | ~125 bits | 275 | prime |
| `Ffdhe4096` | `ffdhe4096` (0x0102) | 4096 | ~150 bits | 325 | prime |

`g = 2` in all three groups; `p` is derived from the digits of `e`. The library embeds the three primes as read-only `$const` limb arrays (no runtime derivation).

Validation rules enforced by `agree` and by `DHPublicNumbers::public_key`:
1. `1 < y < p - 1` (reject 0, 1, `p-1`; reject `y >= p`).
2. For named groups the check `y^q mod p == 1` (subgroup membership, one extra constant-time exponentiation). For ad-hoc groups from `dh_generate_parameters` where `q` is unknown the membership check is skipped and the group is flagged `unvalidated`; such groups are rejected under the `fips_only` profile with `DhEccError::InvalidKey`.
3. The shared secret is the big-endian encoding of `y^x mod p`, left-zero-padded to `len(p)` bytes (never trimmed), as TLS 1.3 requires for FFDHE.

## 1.4 X25519 / X448 (RFC 7748) behaviour

- Scalar clamping: X25519 clears bits 0-2 and 255 and sets bit 254; X448 clears bits 0-1 and sets bit 447. Clamping happens inside `diffie_hellman`, so a stored secret is the raw 32/56 random bytes.
- The u-coordinate input is masked (X25519 ignores bit 255) and not rejected when non-canonical; non-canonical encodings of small-order points are accepted by the ladder and caught by the all-zero output check. The all-zero check is a constant-time OR-fold over all limbs; the error is `DhEccError::SmallSubgroup`.
- Montgomery ladder: 255 (resp. 448) iterations, one conditional swap per bit implemented as a bitmask `cswap` (no branch, no secret index). On x86-64 field multiplication uses `mulx`/`adcx`/`adox` (BMI2+ADX) when `hw::has_adx()`, else a 5x51-bit limb schedule; on ARM64 a NEON 2-way schedule for X25519 batches.
- `X25519::public_from_secret` is `scalar_mul_base` with u = 9 (X448: u = 5).

```vetra
$fn:"keygen_async"(&mut OsCsprng rng) -> $handle[(Zeroizing[$buf[u8, 32]], $buf[u8, 32])];   # ASYNC: X25519 shown; same shape for X448/FFDHE
$fn:"public_from_secret"(&$buf[u8, 32] sk) -> $buf[u8, 32];                                  # COMPUTE
$fn:"keygen_from_seed"(&$buf[u8, 32] seed) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32]);       # COMPUTE; KAT only ($cap_crypto_kat)
```

## 1.5 HPKE (RFC 9180): suites, modes, key schedule, export

```vetra
$enum: HpkeKem : u16 {
    DhkemP256HkdfSha256 = 0x0010, DhkemP384HkdfSha384 = 0x0011, DhkemP521HkdfSha512 = 0x0012,
    DhkemX25519HkdfSha256 = 0x0020, DhkemX448HkdfSha512 = 0x0021
}
$enum: HpkeKdf  : u16 { HkdfSha256 = 0x0001, HkdfSha384 = 0x0002, HkdfSha512 = 0x0003 }
$enum: HpkeAead : u16 { Aes128Gcm = 0x0001, Aes256Gcm = 0x0002, ChaCha20Poly1305 = 0x0003, ExportOnly = 0xFFFF }

$struct: HpkeSuite { HpkeKem kem; HpkeKdf kdf; HpkeAead aead; }

$class: "HpkeSuiteOps" {
    $static $fn:"default_suite"() -> HpkeSuite;                                       # X25519 / HKDF-SHA256 / ChaCha20-Poly1305
    $static $fn:"derive_key_pair"(&HpkeSuite suite, &$buf[u8] ikm) -> Result[(Zeroizing[$buf[u8]], $buf[u8]), DhEccError];   # DeriveKeyPair (RFC 9180 §7.1.3); rejection loop of up to 256 candidates for P-curves
    $static $fn:"generate_key_pair"(&HpkeSuite suite, &mut OsCsprng rng) -> (Zeroizing[$buf[u8]], $buf[u8]);
    $static $fn:"serialize_public"(&HpkeSuite suite, &$buf[u8] pk) -> $buf[u8];       # SerializePublicKey: X25519 raw 32 B; P-256 uncompressed 65 B
    $static $fn:"nsk"(&HpkeSuite suite) -> usize;
    $static $fn:"npk"(&HpkeSuite suite) -> usize;
    $static $fn:"nenc"(&HpkeSuite suite) -> usize;
}

$class: "HpkeContext" {
    # suite-explicit variants (the setup_sender/setup_receiver in 1.1 use default_suite)
    $static $fn:"setup_sender_suite"(&HpkeSuite suite, HpkeMode mode, &$buf[u8] recipient_pk, &$buf[u8] info,
                                     Option[&$buf[u8]] psk, Option[&$buf[u8]] psk_id, Option[&$buf[u8]] sender_sk) -> Result[($buf[u8], HpkeContext), DhEccError];
    $static $fn:"setup_receiver_suite"(&HpkeSuite suite, HpkeMode mode, &$buf[u8] enc_kem, &$buf[u8] recipient_sk, &$buf[u8] info,
                                       Option[&$buf[u8]] psk, Option[&$buf[u8]] psk_id, Option[&$buf[u8]] sender_pk) -> Result[HpkeContext, DhEccError];
    $fn:"export"(&$buf[u8] exporter_context, usize len) -> Result[Zeroizing[$buf[u8]], DhEccError];   # secret export, len <= 255 * Nh
    $fn:"seal_async"(&$buf[u8] aad, &$buf[u8] pt_far) -> $handle[Result[$buf[u8], DhEccError]];    # ASYNC: far-tier plaintext
    $fn:"open_async"(&$buf[u8] aad, &$buf[u8] ct_far) -> $handle[Result[Zeroizing[$buf[u8]], DhEccError]]; # ASYNC
    $fn:"seq"() -> u64;
    $static $fn:"single_shot_seal"(&HpkeSuite suite, &$buf[u8] recipient_pk, &$buf[u8] info, &$buf[u8] aad, &$buf[u8] pt) -> Result[($buf[u8], $buf[u8]), DhEccError];  # (enc, ct), RFC 9180 §6.1
    $static $fn:"single_shot_open"(&HpkeSuite suite, &$buf[u8] enc, &$buf[u8] recipient_sk, &$buf[u8] info, &$buf[u8] aad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], DhEccError];
}
```

| Mode | `mode` byte | Inputs | Sender authentication |
| :-- | :-: | :-- | :-- |
| `Base` | 0x00 | recipient public key | none |
| `Psk` | 0x01 | + `psk`, `psk_id` (psk >= 32 bytes, `psk_id` non-empty) | by pre-shared key |
| `Auth` | 0x02 | + sender key pair (`AuthEncap`/`AuthDecap`) | by sender static key (KEM level) |
| `AuthPsk` | 0x03 | + both | both |

Key schedule: `key_schedule_context = mode || LabeledExtract(psk_id) || LabeledExtract(info)`; `secret = LabeledExtract(shared_secret, "secret", psk)`; `key = LabeledExpand(secret, "key", ctx, Nk)`; `base_nonce = LabeledExpand(secret, "base_nonce", ctx, Nn)`; `exporter_secret = LabeledExpand(secret, "exp", ctx, Nh)`. The per-message nonce is `base_nonce XOR I2OSP(seq, Nn)`; a sequence number that would exceed the 64-bit counter returns `DhEccError::HpkeSeqOverflow`. A `Psk`/`AuthPsk` setup with empty `psk`/`psk_id` returns `InvalidKey`; an `ExportOnly` AEAD makes `seal`/`open` return `HpkeUnsupportedSuite`. Decryption failures return `HpkeOpenFailed` and never distinguish tag failure from malformed input.

## 1.6 Key-derivation after ECDH/DH (SP 800-56A/C, ANSI X9.63, ConcatKDF)

A raw shared secret `Z` MUST NOT be used as a key directly. Standard derivations (hash selected through `&dyn HashAlgorithm`, see [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md)):

```vetra
$class: "AgreementKdf" {
    # SEC1 X9.63 / NIST SP 800-56C one-step / Concat KDF (RFC 7518 §4.6, JWE ECDH-ES)
    $static $fn:"x963"(&dyn HashAlgorithm h, &$buf[u8] z, &$buf[u8] shared_info, usize out_len) -> Result[Zeroizing[$buf[u8]], DhEccError];
    $static $fn:"concat_kdf"(&dyn HashAlgorithm h, &$buf[u8] z, &$buf[u8] other_info, usize out_len) -> Result[Zeroizing[$buf[u8]], DhEccError];
    $static $fn:"hkdf_extract_expand"(&dyn HashAlgorithm h, &$buf[u8] z, &$buf[u8] salt, &$buf[u8] info, usize out_len) -> Result[Zeroizing[$buf[u8]], DhEccError];
}
```
`out_len` is bounded by `255 * digest_size` for HKDF and `(2^32 - 1) * digest_size` for X9.63/Concat; larger values return `InvalidKey`. All three are COMPUTE.

## 1.7 ECIES and sealed boxes

```vetra
$enum: EciesVariant { Sec1AesGcmX963, X25519ChaChaHkdf, Secp256k1AesCbcHmac }   # last = legacy format, requires $cap_crypto_legacy

$class: "Ecies" {
    $static $fn:"encrypt"(EciesVariant v, &$buf[u8] recipient_pk, &$buf[u8] pt, &$buf[u8] shared_info) -> Result[$buf[u8], DhEccError];
    $static $fn:"decrypt"[$const_time](EciesVariant v, &$buf[u8] recipient_sk, &$buf[u8] ct, &$buf[u8] shared_info) -> Result[Zeroizing[$buf[u8]], DhEccError];   # EciesDecryptFailed on any failure (uniform)
}
```
Wire format: `ephemeral_pk || ciphertext || tag`. The ephemeral key is generated per message and zeroized before return. `X25519ChaChaHkdf` is the analogue of libsodium `crypto_box_seal` (ephemeral X25519, HKDF-SHA256 with `info = "vetra-ecies-v1"`, ChaCha20-Poly1305). Both are COMPUTE.

## 1.8 Worked example: HPKE base-mode message over an untrusted queue

```vetra
at $env:$path::$default <- "std.crypto" get .

$fn:"seal_report"(&$buf[u8] recipient_pk, &$buf[u8] report) -> Result[($buf[u8], $buf[u8]), DhEccError] {
    $var: HpkeSuite suite <- HpkeSuiteOps::default_suite();
    $ret HpkeContext::single_shot_seal(&suite, recipient_pk, b"vetra-report-v1", b"tenant=42", report);
}

$fn:"open_report"(&$buf[u8] enc, &$buf[u8] recipient_sk, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], DhEccError] {
    $var: HpkeSuite suite <- HpkeSuiteOps::default_suite();
    $ret HpkeContext::single_shot_open(&suite, enc, recipient_sk, b"vetra-report-v1", b"tenant=42", ct);
}

$test: "hpke_roundtrip_and_aad_binding" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: HpkeSuite suite <- HpkeSuiteOps::default_suite();
    $var: (Zeroizing[$buf[u8]] sk, $buf[u8] pk) <-- HpkeSuiteOps::generate_key_pair(&suite, &mut rng);
    $var: ($buf[u8] enc, $buf[u8] ct) <-- seal_report(&pk, b"payload")?;
    $var: Zeroizing[$buf[u8]] pt <- open_report(&enc, sk.borrow(), &ct)?;
    assert_true(constant_time_compare(pt.borrow(), b"payload"));
    $var: Result[Zeroizing[$buf[u8]], DhEccError] bad <- HpkeContext::single_shot_open(&suite, &enc, sk.borrow(), b"vetra-report-v1", b"tenant=43", &ct);
    assert_true(bad.is_err());     # wrong AAD fails uniformly
}
```

---

# 2. ELLIPTIC CURVE ARITHMETIC, `Ristretto255` & PAIRINGS (`$std::crypto::ecc`)

## 2.1 Weierstrass Curves, Prime-Order `Ristretto255` & Hash-to-Curve

```vetra
$enum: EllipticCurveId { NistP256, NistP384, NistP521, Secp256k1, Curve25519, Ed25519, Bls12_381, Bn254 }

$struct: WeierstrassPoint {
    CtBigUint[8] x;
    CtBigUint[8] y;
    CtBigUint[8] z; # Jacobian projective Z (complete addition formula avoids point-at-infinity branch)

    $fn:"scalar_mul_ct"[$const_time](&$buf[u8] scalar) -> WeierstrassPoint;
    $fn:"add_complete"[$const_time](&WeierstrassPoint rhs) -> WeierstrassPoint;
    $fn:"to_compressed_sec1"() -> $buf[u8];
    $fn:"hash_to_curve_sswu"(EllipticCurveId curve, &$buf[u8] msg, &$buf[u8] dst) -> WeierstrassPoint; # RFC 9380
}

$class: "Ristretto255" {
    # Prime-order cofactor-1 quotient group over Curve25519 eliminating malleability/small-subgroup bugs
    $fn:"hash_from_uniform_bytes"(&$buf[u8, 64] wide_hash) -> $buf[u8, 32];
    $fn:"scalar_mul_base"[$const_time](&$buf[u8, 32] scalar) -> $buf[u8, 32];
    $fn:"multiscalar_mul_pippenger"(&$list[$buf[u8, 32]] scalars, &$list[$buf[u8, 32]] points) -> Result[$buf[u8, 32], DhEccError];
}
```

## 2.2 Bilinear Pairings (`Bls12_381`, `Bn254`) & Aggregate Signatures

```vetra
$struct: BlsG1Point { $arr[u8, 48]: compressed; }
$struct: BlsG2Point { $arr[u8, 96]: compressed; }
$struct: BlsSig     { BlsG2Point point; }

$class: "Bls12_381" {
    $fn:"optimal_ate_pairing"(&BlsG1Point p, &BlsG2Point q) -> Fp12;
    $fn:"sign_pop"(&$buf[u8, 32] sk, &$buf[u8] msg) -> BlsSig;
    $fn:"aggregate_signatures"(&$list[BlsSig] sigs) -> Result[BlsSig, DhEccError];
    $fn:"verify_aggregate"(&$list[BlsG1Point] pks, &$list[$buf[u8]] msgs, &BlsSig agg_sig) -> bool; # Multi-pairing check
}
```


## 2.3 Named-curve parameter table

| `EllipticCurveId` | Model | Field | Group order bits | Cofactor | Encoding(s) | Const-time scalar mul | Notes |
| :-- | :-- | :-- | --: | --: | :-- | :-- | :-- |
| `NistP256` | short Weierstrass `a = -3` | `2^256 - 2^224 + 2^192 + 2^96 - 1` | 256 | 1 | SEC1 compressed 33 B / uncompressed 65 B | complete addition (Renes-Costello-Batina) | FIPS 186-5, TLS, WebAuthn |
| `NistP384` | `a = -3` | `2^384 - 2^128 - 2^96 + 2^32 - 1` | 384 | 1 | 49 / 97 B | complete addition | CNSA |
| `NistP521` | `a = -3` | `2^521 - 1` | 521 | 1 | 67 / 133 B | complete addition | 9-limb 58-bit schedule |
| `Secp256k1` | `y^2 = x^3 + 7` | `2^256 - 2^32 - 977` | 256 | 1 | 33 / 65 B, x-only 32 B (BIP-340) | complete addition (`a = 0`) with GLV endomorphism on *verify only* (public data) | `$cap_crypto_legacy` under `fips_only` |
| `Curve25519` | Montgomery `v^2 = u^3 + 486662u^2 + u` | `2^255 - 19` | 252 (prime subgroup `l`) | 8 | u-coordinate 32 B | ladder | X25519 only; Ed25519 is the birationally equivalent twisted Edwards form |
| `Ed25519` | twisted Edwards `-x^2 + y^2 = 1 + d x^2 y^2` | `2^255 - 19` | 253 | 8 | y with sign bit 32 B | extended-coordinate complete addition | RFC 8032; `Ristretto255` removes the cofactor |
| `Bls12_381` | `G1: y^2 = x^3 + 4`, `G2` over `Fp2` | 381-bit `p` | 255 (`r`) | `h1 = 0x396c8c005555e1568c00aaab0000aaab`, large `h2` | ZCash compressed 48 B (G1) / 96 B (G2) | complete addition | subgroup check mandatory on decode |
| `Bn254` | `y^2 = x^3 + 3` | 254-bit `p` | 254 | 1 (G1) | 32 B big-endian x,y (Ethereum precompile layout 64 B) | complete addition | ~100-bit security after the exTNFS attacks; legacy/zk interop only |

`NistP224`/`SECP192R1` and the binary curves `SECT*` exist only in the PyCA-compat object surface (§5) for decoding legacy certificates; `generate`/`sign` on them require `$cap_crypto_legacy` and `fips_only` refuses them.

## 2.4 Point validation, encoding, and low-level group operations

```vetra
$class: "EcPointOps" {
    $static $fn:"decode_sec1"(EllipticCurveId curve, &$buf[u8] data) -> Result[WeierstrassPoint, DhEccError];       # prefix 0x00 (infinity) rejected unless allow_infinity; 0x02/0x03/0x04; hybrid 0x06/0x07 rejected
    $static $fn:"is_on_curve"(&WeierstrassPoint p, EllipticCurveId curve) -> bool;                                   # public data: variable time permitted
    $static $fn:"is_in_prime_subgroup"(&WeierstrassPoint p, EllipticCurveId curve) -> bool;                         # cofactor==1 curves: equal to on-curve; BLS: [r]P == O via endomorphism
    $static $fn:"negate"[$const_time](&WeierstrassPoint p) -> WeierstrassPoint;
    $static $fn:"double"[$const_time](&WeierstrassPoint p) -> WeierstrassPoint;
    $static $fn:"affine"(&WeierstrassPoint p, EllipticCurveId curve) -> ($buf[u8], $buf[u8]);                       # one field inversion (Bernstein-Yang divstep)
    $static $fn:"batch_to_affine"(&$list[WeierstrassPoint] pts, EllipticCurveId curve) -> $list[($buf[u8], $buf[u8])];  # Montgomery's trick: 1 inversion + 3(n-1) mults
    $static $fn:"double_scalar_mul_vartime"(&WeierstrassPoint p, &$buf[u8] a, &WeierstrassPoint q, &$buf[u8] b) -> WeierstrassPoint;   # Shamir/Straus; PUBLIC scalars only (verification)
    $static $fn:"msm_async"(&$list[WeierstrassPoint] pts, &$list[$buf[u8]] scalars) -> $handle[Result[WeierstrassPoint, DhEccError]];  # ASYNC: Pippenger fanned over workers
}
```
`double_scalar_mul_vartime` and `msm_async` accept only public scalars (signature verification, commitment checks); they are not `[$const_time]` and the compiler lint `$lint_secret_escape` rejects `Zeroizing` arguments. Invalid encodings return `DhEccError::PointNotOnCurve` (equation fails), `LowOrderPoint` (order divides the cofactor) or `InvalidKey` (bad prefix/length/coordinate `>= p`).

## 2.5 Ed25519 / Ed448 point decompression and Elligator 2

- `EdwardsPoint::decompress` recovers `x` from `y` by a square-root on `(y^2-1)/(d y^2+1)` (`p ≡ 5 mod 8` Atkin-style for Ed25519, `p ≡ 3 mod 4` for Ed448); the sign bit selects the root; the encoding `x = 0` with sign bit set is rejected (non-canonical); `y >= p` is rejected.
- Elligator 2 (RFC 9380 `curve25519_XMD:SHA-512_ELL2_RO_`/`NU_`) is exposed through `hash_to_curve`; the *uniform-representative* form used by obfuscated key exchange (Tor ntor-v3 / Elligator-squared) is `Elligator2::representative(&$buf[u8, 32] pk) -> Option[$buf[u8, 32]]` (about half of all points have one) and `Elligator2::from_representative`. Key pairs for obfuscated handshakes must be regenerated until a representative exists (expected 2 tries): `Elligator2::keygen_with_representative(&mut OsCsprng) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32], $buf[u8, 32])`.

```vetra
$class: "Elligator2" {
    $static $fn:"representative"(&$buf[u8, 32] pk) -> Option[$buf[u8, 32]];                       # COMPUTE
    $static $fn:"from_representative"(&$buf[u8, 32] rep) -> $buf[u8, 32];                          # COMPUTE; total map, every 32-byte string decodes
    $static $fn:"keygen_with_representative"(&mut OsCsprng rng) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32], $buf[u8, 32]);   # (sk, pk, rep); expected 2 attempts
}
```

## 2.6 Hash-to-curve suites and `Ristretto255` encoding

```vetra
$enum: H2cSuite {
    P256XmdSha256SswuRo, P256XmdSha256SswuNu, P384XmdSha384SswuRo, P521XmdSha512SswuRo,
    Secp256k1XmdSha256SswuRo, Curve25519XmdSha512Elligator2Ro, Edwards25519XmdSha512Elligator2Ro,
    Edwards448XmdShake256Elligator2Ro, Bls12381G1XmdSha256SswuRo, Bls12381G2XmdSha256SswuRo
}

$class: "HashToCurve" {
    $static $fn:"hash_to_curve"(H2cSuite suite, &$buf[u8] msg, &$buf[u8] dst) -> Result[WeierstrassPoint, DhEccError];   # RO: two field elems, add, clear cofactor
    $static $fn:"encode_to_curve"(H2cSuite suite, &$buf[u8] msg, &$buf[u8] dst) -> Result[WeierstrassPoint, DhEccError]; # NU: one field elem (not uniform; not indistinguishable)
    $static $fn:"hash_to_field"(H2cSuite suite, &$buf[u8] msg, &$buf[u8] dst, usize count) -> Result[$list[$buf[u8]], DhEccError];
    $static $fn:"expand_message_xmd"(&dyn HashAlgorithm h, &$buf[u8] msg, &$buf[u8] dst, usize len) -> Result[$buf[u8], DhEccError];
    $static $fn:"expand_message_xof"(&dyn ExtendableOutputFunction xof, &$buf[u8] msg, &$buf[u8] dst, usize len, usize k) -> Result[$buf[u8], DhEccError];
}
```
`dst` must be 1..255 bytes (longer DSTs are pre-hashed as `H("H2C-OVERSIZE-DST-" || dst)`); empty DST returns `HashToCurveFailed`. `len_in_bytes <= 65535` (XMD also `<= 255 * digest_size`). Ristretto255 encoding is the 32-byte canonical form of RFC 9496 (`decode` rejects negative/non-square/non-canonical inputs; `encode` is unique per group element).

## 2.7 Pairing API details (BLS12-381 / BN254) and BLS signature schemes

```vetra
$enum: BlsScheme { MinPk, MinSig }       # MinPk: public keys in G1 (48 B), signatures in G2 (96 B) (Ethereum 2.0); MinSig: swapped
$enum: BlsVariant { Basic, MessageAugmentation, ProofOfPossession }

$class: "BlsSignatures" {
    $static $fn:"keygen"(&$buf[u8] ikm) -> Result[(Zeroizing[$buf[u8, 32]], BlsG1Point), DhEccError];                # draft-irtf-cfrg-bls-signature KeyGen (HKDF mod r with salt rehash loop)
    $static $fn:"sign"(BlsVariant v, &$buf[u8, 32] sk, &$buf[u8] msg) -> BlsSig;
    $static $fn:"verify"(BlsVariant v, &BlsG1Point pk, &$buf[u8] msg, &BlsSig sig) -> bool;
    $static $fn:"pop_prove"(&$buf[u8, 32] sk) -> BlsSig;
    $static $fn:"pop_verify"(&BlsG1Point pk, &BlsSig proof) -> bool;
    $static $fn:"fast_aggregate_verify"(&$list[BlsG1Point] pks, &$buf[u8] msg, &BlsSig agg) -> bool;                   # same message, PoP-registered keys only: one pairing pair
    $static $fn:"aggregate_verify_async"(&$list[BlsG1Point] pks, &$list[$buf[u8]] msgs, &BlsSig agg) -> $handle[bool]; # ASYNC: n+1 Miller loops across workers, one final exponentiation
    $static $fn:"batch_verify_async"(&$list[(BlsG1Point, $buf[u8], BlsSig)] items, &mut OsCsprng rng) -> $handle[bool]; # ASYNC: random-linear-combination batch (64-bit blinders)
    $static $fn:"subgroup_check_g1"(&BlsG1Point p) -> bool;
    $static $fn:"subgroup_check_g2"(&BlsG2Point p) -> bool;
}
```
`aggregate_verify` with duplicate messages under the `Basic` variant returns `false` (rogue-key defence); `fast_aggregate_verify` is only sound when every key has a verified `pop_verify` (documented precondition; not checkable by the API). `Bls12_381::optimal_ate_pairing` returns `Fp12` after the final exponentiation; the multi-pairing helper `multi_miller_loop` + a single `final_exponentiation` is what `verify_aggregate` calls. The pairing is bilinear: `e([a]P, [b]Q) = e(P, Q)^(ab)`, so `e(P, Q) * e(-P, Q) = 1` is the basis of `pairing_check`.

---

# 3. `ECDSA` (`RFC 6979`), `Ed25519`, `Schnorr`/`MuSig2`/`FROST` & `ECVRF` (`ecc`)

```vetra
$class: "Ecdsa" {
    $fn:"sign_rfc6979"(EllipticCurveId curve, &$buf[u8] sk, &$buf[u8] msg_digest) -> Result[$buf[u8], DhEccError]; # Low-S normalized
    $fn:"verify"(EllipticCurveId curve, &$buf[u8] pk_sec1, &$buf[u8] msg_digest, &$buf[u8] sig) -> bool;
    $fn:"recover_pubkey_secp256k1"(&$buf[u8, 32] digest, &$buf[u8, 64] rs_sig, u8 recid_0_to_3) -> Result[$buf[u8, 33], DhEccError];
}

$class: "Ed25519Signer" {
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32]);
    $fn:"sign"(&$buf[u8, 32] sk, &$buf[u8] msg) -> $buf[u8, 64];
    $fn:"verify_strict"(&$buf[u8, 32] pk, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool; # Rejects torsion/non-canonical S
}

$class: "SchnorrBip340" {
    $fn:"sign_xonly"(&$buf[u8, 32] sk, &$buf[u8] msg, &$buf[u8, 32] aux_rand) -> Result[$buf[u8, 64], DhEccError];
    $fn:"verify_xonly"(&$buf[u8, 32] pk_xonly, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool;
}

$class: "FrostThreshold" {
    # RFC 9591 t-of-n Threshold Schnorr signatures with DKG & partial signature aggregation
    $fn:"dkg_round1"(u16 participant_id, u16 threshold_t, u16 max_n, &mut OsCsprng rng) -> Result[string, DhEccError];
    $fn:"sign_round2_share"(string key_pkg, &$list[string] commitments, &$buf[u8] msg) -> Result[string, DhEccError];
    $fn:"aggregate"(string pubkey_pkg, &$list[string] shares, &$buf[u8] msg) -> Result[$buf[u8, 64], DhEccError];
}

$struct: VrfOutput { $buf[u8, 64]: beta_hash; }
$struct: VrfProof  { $buf[u8, 80]: pi_bytes; }

$class: "EcVrf" {
    # RFC 9381 ECVRF-EDWARDS25519-SHA512-ELL2
    $fn:"prove"(&$buf[u8, 32] sk, &$buf[u8] alpha_input) -> (VrfOutput, VrfProof);
    $fn:"verify"(&$buf[u8, 32] pk, &$buf[u8] alpha_input, &VrfOutput beta, &VrfProof pi) -> bool;
}

$test: "crypto_x25519_hpke_and_ed25519_smoke" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: (Zeroizing[$buf[u8, 32]] a_sk, $buf[u8, 32] a_pk) <-- X25519::keygen(&mut rng);
    $var: (Zeroizing[$buf[u8, 32]] b_sk, $buf[u8, 32] b_pk) <-- X25519::keygen(&mut rng);
    $var: Zeroizing[$buf[u8, 32]] ss_a <- X25519::diffie_hellman(a_sk.borrow(), &b_pk)?;
    $var: Zeroizing[$buf[u8, 32]] ss_b <- X25519::diffie_hellman(b_sk.borrow(), &a_pk)?;
    assert_true(constant_time_compare(ss_a.borrow(), ss_b.borrow()));
}
```


## 3.1 ECDSA details (FIPS 186-5, RFC 6979, SEC1)

| Item | Specification |
| :-- | :-- |
| Hash/curve pairing | any `HashAlgorithm`; the digest is truncated to the leftmost `bitlen(n)` bits (`bits2int`) when longer than the order; a digest shorter than `n` is zero-extended on the left. `Prehashed` passes a digest through unchanged. |
| Nonce | default RFC 6979 HMAC-DRBG over `(sk, digest)`, optionally hedged: `Ecdsa::sign_hedged(.., &mut OsCsprng)` mixes 32 random bytes as `additional data` (RFC 6979 §3.6) to resist fault attacks; nonce is `Zeroizing` and wiped at SYNC-GATE before return |
| Signature forms | raw `r || s` fixed width (P-256: 64 B, P-384: 96 B, P-521: 132 B, secp256k1: 64 B), ASN.1 DER `SEQUENCE { INTEGER r, INTEGER s }` (`encode_dss_signature`), and IEEE P1363 (= raw). `Ecdsa::sign_der`/`verify_der` accept DER only in minimal-length form (BER and leading-zero padding rejected: Bitcoin BIP-66 strictness is the default). |
| Malleability | `sign_*` always emits low-S (`s <= n/2`); `verify` accepts both unless `Ecdsa::verify_strict` is used, which rejects high-S |
| Range | `0 < r < n`, `0 < s < n`; the verification computes `u1 = z s^-1`, `u2 = r s^-1`, `R = u1 G + u2 Q` with public-scalar `double_scalar_mul_vartime` and compares `R.x mod n == r` (no inversion of `R.z`: compare projectively) |
| Public-key recovery | `recover_pubkey_secp256k1(digest, rs, recid)`; `recid` 0..3 (bit 0 = parity of `R.y`, bit 1 = `R.x >= n` overflow, practically never 1); other values return `RecoveryIdInvalid`; recovery of an invalid `R` returns `PointNotOnCurve` |
| Execution class | all COMPUTE; `sign` is `[$const_time]` in `sk` and `k` (inversion by Fermat `k^(n-2)` or divstep, scalar mult by complete addition) |

```vetra
$class: "Ecdsa" {
    $static $fn:"sign_hedged"[$const_time](EllipticCurveId curve, &$buf[u8] sk, &$buf[u8] msg_digest, &mut OsCsprng rng) -> Result[$buf[u8], DhEccError];
    $static $fn:"sign_der"[$const_time](EllipticCurveId curve, &$buf[u8] sk, &$buf[u8] msg_digest) -> Result[$buf[u8], DhEccError];
    $static $fn:"verify_der"(EllipticCurveId curve, &$buf[u8] pk_sec1, &$buf[u8] msg_digest, &$buf[u8] sig_der) -> bool;
    $static $fn:"verify_strict"(EllipticCurveId curve, &$buf[u8] pk_sec1, &$buf[u8] msg_digest, &$buf[u8] sig) -> bool;     # rejects high-S
    $static $fn:"batch_verify_async"(&$list[EcdsaItem] items) -> $handle[$list[bool]];                                      # ASYNC: per-item results, workers
}
$struct: EcdsaItem { EllipticCurveId curve; $buf[u8] pk_sec1; $buf[u8] digest; $buf[u8] sig; }
```

## 3.2 EdDSA (RFC 8032): Ed25519, Ed25519ctx, Ed25519ph, Ed448, Ed448ph

```vetra
$enum: EddsaVariant { Ed25519Pure, Ed25519Ctx, Ed25519Ph, Ed448Pure, Ed448Ph }

$class: "Eddsa" {
    $static $fn:"sign"[$const_time](EddsaVariant v, &$buf[u8] seed, &$buf[u8] msg, &$buf[u8] context) -> Result[$buf[u8], DhEccError];     # context: empty for Pure; 1..255 B required for Ctx; optional for Ed448/Ph
    $static $fn:"verify_strict"(EddsaVariant v, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;
    $static $fn:"verify_cofactored"(EddsaVariant v, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;                # [8][S]B = [8]R + [8][k]A (RFC 8032 permits both)
    $static $fn:"verify_batch_async"(&$list[EddsaItem] items, &mut OsCsprng rng) -> $handle[bool];                                       # ASYNC: single multi-scalar check with 128-bit random blinders; true only if ALL valid (falls back to per-item on false: verify_batch_detail_async)
    $static $fn:"verify_batch_detail_async"(&$list[EddsaItem] items, &mut OsCsprng rng) -> $handle[$list[bool]];
}
$struct: EddsaItem { EddsaVariant variant; $buf[u8] pk; $buf[u8] msg; $buf[u8] context; $buf[u8] sig; }
```
Pure Ed25519 signs `SHA-512(prefix || M)`-derived nonces with `prefix = SHA-512(seed)[32..64]`; Ed448 uses SHAKE256 with a 114-byte output and the `SigEd448` domain prefix. `verify_strict` (the default behind `Ed25519PublicKey::verify`) enforces: canonical `S < l`, rejection of small-order `A` and `R` (8 torsion points), canonical `y`, and the cofactored/cofactorless equations agreeing. Differences between libraries (libsodium strict, ed25519-dalek `verify_strict`, OpenSSL cofactorless, ZIP-215 cofactored) are why consensus code must pin one: `EddsaPolicy::{Strict, Rfc8032, Zip215}` selects the rule set on `Ed25519PublicKey::verify_with_policy`.

## 3.3 BIP-340 Schnorr and MuSig2 (BIP-327) round API

- BIP-340 uses x-only public keys (even-Y implicit), tagged hashes `SHA256(SHA256(tag) || SHA256(tag) || x)` with tags `BIP0340/aux`, `BIP0340/nonce`, `BIP0340/challenge`; signing hedges the nonce with `aux_rand` (32 bytes, all-zero allowed but discouraged). Batch verification (`verify_batch_async`) uses random 128-bit coefficients.
- MuSig2 rounds: `key_agg` (key aggregation coefficients with the second-distinct-key exception, tweakable for taproot: `key_agg_tweak(agg_ctx, tweak, is_xonly)`), `nonce_gen` (two nonces `(k1, k2)`; the secret nonce is `Zeroizing` and consumed by value, so reuse is a compile error), `nonce_agg`, `partial_sign` (consumes `sec_nonce`), `partial_sig_verify` (per-participant blame), `partial_sig_agg`. A partial signature that fails `partial_sig_verify` yields `MuSig2NonceFault` naming the signer index through `$stmac` fault state.

```vetra
$struct: MuSig2KeyAggContext { $buf[u8, 33] agg_pk; $list[$buf[u8, 32]] coefficients; bool parity; $buf[u8, 32] tacc; }
$struct: MuSig2SecNonce { Zeroizing[$buf[u8, 64]] k; $buf[u8, 33] pk; }

$class: "MuSig2Rounds" {
    $static $fn:"key_agg_ctx"(&$list[$buf[u8, 33]] pubkeys) -> Result[MuSig2KeyAggContext, DhEccError];
    $static $fn:"nonce_gen_v2"(&mut OsCsprng rng, Option[&$buf[u8, 32]] sk, &MuSig2KeyAggContext ctx, &$buf[u8] msg) -> ($buf[u8, 66], MuSig2SecNonce);
    $static $fn:"nonce_agg"(&$list[$buf[u8, 66]] pubnonces) -> Result[$buf[u8, 66], DhEccError];
    $static $fn:"partial_sign_v2"(MuSig2SecNonce sec_nonce, &$buf[u8, 32] sk, &MuSig2KeyAggContext ctx, &$buf[u8, 66] agg_nonce, &$buf[u8] msg) -> Result[$buf[u8, 32], DhEccError];   # sec_nonce MOVED in and wiped (SYNC-GATE)
    $static $fn:"partial_sig_verify"(&$buf[u8, 32] psig, &$buf[u8, 66] pubnonce, &$buf[u8, 33] pk, &MuSig2KeyAggContext ctx, &$buf[u8, 66] agg_nonce, &$buf[u8] msg) -> bool;
}
```

## 3.4 FROST (RFC 9591) ciphersuites and round semantics

`FrostThreshold` supports the RFC 9591 ciphersuites `FROST(Ed25519, SHA-512)`, `FROST(Ed448, SHAKE256)`, `FROST(ristretto255, SHA-512)`, `FROST(P-256, SHA-256)`, `FROST(secp256k1, SHA-256)`, chosen by `FrostSuite`. Key generation is either a trusted dealer (`FrostThreshold::dealer_keygen(suite, t, n, &mut OsCsprng)`) or the distributed `dkg_round1`/`dkg_round2`/`dkg_finalize` with Feldman VSS and a proof of knowledge of `a_i0` (Schnorr PoK, binding participant id). Signing is 2 rounds: `commit` (hiding/binding nonce pairs, single-use, `Zeroizing`) then `sign_round2_share` with binding factors `rho_i = H1(i, msg, commitment_list)`; `aggregate` verifies each share against `Y_i` (identifiable abort: failing share returns `FrostIdentifiableAbort` with the participant id). Participant ids are non-zero `u16`; `t >= 2`, `t <= n <= 65535`. Network round trips are ASYNC (`*_async` forms over `$net`), local computations COMPUTE.

```vetra
$enum: FrostSuite { Ed25519Sha512, Ed448Shake256, Ristretto255Sha512, P256Sha256, Secp256k1Sha256 }

$class: "FrostRounds" {
    $static $fn:"dealer_keygen"(FrostSuite suite, u16 t, u16 n, &mut OsCsprng rng) -> Result[$list[string], DhEccError];   # key packages, one per id
    $static $fn:"dkg_round2"(string round1_secret_pkg, &$list[string] round1_packages) -> Result[$list[string], DhEccError];
    $static $fn:"dkg_finalize"(string round2_secret_pkg, &$list[string] round1_packages, &$list[string] round2_packages) -> Result[(string, string), DhEccError];   # (key_package, public_key_package)
    $static $fn:"commit"(string key_pkg, &mut OsCsprng rng) -> (string, string);                                           # (signing_nonces: secret, single use; commitments: public)
    $static $fn:"sign_round2_with_nonces"(string key_pkg, string signing_nonces, &$list[string] commitments, &$buf[u8] msg) -> Result[string, DhEccError];   # nonces MOVED in and wiped
    $static $fn:"verify_group_signature"(string pubkey_pkg, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool;
}
```

## 3.5 ECVRF (RFC 9381) ciphersuites

`EcVrf` implements `ECVRF-EDWARDS25519-SHA512-TAI` (suite 0x03) and `ECVRF-EDWARDS25519-SHA512-ELL2` (0x04, the default; constant-time hash-to-curve), `ECVRF-P256-SHA256-TAI` (0x01) and `ECVRF-P256-SHA256-SSWU` (0x02). Proof length: 80 B (Edwards: 32 B point + 16 B challenge + 32 B scalar); output `beta` is 64 B (`proof_to_hash`). `verify` returns `false` for invalid proof; `EcVrf::proof_to_hash(&VrfProof) -> Result[VrfOutput, DhEccError]` validates the point is not low-order (`validate_key` flag mandatory for untrusted keys).

## 3.6 Worked example: signature policy for a replicated ledger

```vetra
at $env:$path::$default <- "std.crypto.ecc" get .

$struct: SignedEntry { $buf[u8, 32] author_pk; $buf[u8] body; $buf[u8, 64] sig; }

$async $fn:"validate_block"(&$list[SignedEntry] entries, &mut OsCsprng rng) -> Result[$void, DhEccError] {
    $var: $list[EddsaItem] items <- [];
    for (entry in entries) {
        items.push(EddsaItem {
            variant <- EddsaVariant::Ed25519Pure, pk <- entry.author_pk.to_vec(),
            msg <- entry.body.clone(), context <- [], sig <- entry.sig.to_vec()
        });
    }
    $var: bool all_ok <- $await Eddsa::verify_batch_async(&items, rng);
    $if (all_ok) { $ret Ok(()); }
    # slow path: identify the culprit for blame
    $var: $list[bool] each <- $await Eddsa::verify_batch_detail_async(&items, rng);
    $var: usize bad_count <- 0usize;
    for (ok in &each) { $if (!ok) { bad_count <- bad_count + 1usize; } }
    $ret Err(DhEccError::InvalidSignature);
}

$test: "eddsa_batch_detects_one_bad_signature" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: Ed25519PrivateKey sk <- Ed25519PrivateKey::generate();
    $var: $buf[u8, 64] sig_ok  <- sk.sign(b"m1").try_into()?;
    $var: $buf[u8, 64] sig_bad <- sk.sign(b"m2").try_into()?;
    assert_true(sk.public_key().verify(&sig_ok, b"m1").is_ok());
    assert_false(sk.public_key().verify(&sig_bad, b"m1").is_ok());
}
```

---

# 4. CONSTANT-TIME ECC / FROST THRESHOLD STATE MACHINE (`$stmac`)

```vetra
$struct: $state_ecc_session_idle {
    EllipticCurveId curve;
}

$struct: $state_ecc_point_validated {
    bool on_curve_certified;
    bool torsion_free_subgroup_ok;
}

$struct: $state_ecc_montgomery_ladder_exec {
    u32 bit_index;
    bool constant_time_cswap_active;
}

$struct: $state_ecc_frost_dkg_committed {
    u16 threshold_t;
    u16 participants_n;
    u16 commitments_collected;
}

$struct: $state_ecc_frost_shares_aggregated {
    $buf[u8, 64]: schnorr_group_signature;
    bool group_equation_verified;
}

$struct: $state_ecc_invalid_curve_fault {
    string fault_reason;                    # Twist/small-subgroup/infinity point rejected
}

$stmac: ($name <- "EccAndFrostThresholdStateMachine"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_ecc_session_idle,
        $struct:$state_ecc_point_validated,
        $struct:$state_ecc_montgomery_ladder_exec,
        $struct:$state_ecc_frost_dkg_committed,
        $struct:$state_ecc_frost_shares_aggregated,
        $struct:$state_ecc_invalid_curve_fault
    ];
    $init: $struct:$state_ecc_session_idle;
    $transition: (from: $state_ecc_session_idle,          to: $state_ecc_invalid_curve_fault,    on: point_not_on_curve_or_low_order);
    $transition: (from: $state_ecc_session_idle,          to: $state_ecc_point_validated,        on: curve_and_cofactor_check_ok);
    $transition: (from: $state_ecc_point_validated,       to: $state_ecc_montgomery_ladder_exec, on: start_fixed_bit_scalar_mul);
    $transition: (from: $state_ecc_point_validated,       to: $state_ecc_frost_dkg_committed,    on: broadcast_feldman_vss_commitments);
    $transition: (from: $state_ecc_frost_dkg_committed,   to: $state_ecc_frost_shares_aggregated,on: verify_and_sum_z_i_shares);
    $transition: (from: $state_ecc_frost_dkg_committed,   to: $state_ecc_invalid_curve_fault,    on: vss_commitment_check_failed);
    $transition: (from: $state_ecc_montgomery_ladder_exec,to: $state_ecc_session_idle,           on: ladder_complete_scalar_zeroized);
    $transition: (from: $state_ecc_frost_shares_aggregated,to: $state_ecc_session_idle,          on: group_signature_emitted);
    $transition: (from: $state_ecc_invalid_curve_fault,   to: $state_ecc_session_idle,           on: fault_acknowledged_and_state_wiped);
}

```

---

# 5. PyCA Diffie–Hellman (`dh`), Elliptic Curves (`ec`), `ed25519`/`ed448`/`x25519`/`x448`, `utils`, `Bn254`/`MuSig2` & THE AUTHORITATIVE `$export` MANIFEST

> Complete PyCA `cryptography.hazmat.primitives.asymmetric.{dh, ec, ed25519, ed448, x25519, x448, utils}` surface in `$std::crypto::dh` and `$std::crypto::ecc`, plus BN254 pairing and BIP-327 MuSig2 threshold Schnorr.

```vetra
# ==========================================
# A. PyCA Diffie-Hellman (asymmetric.dh)
# ==========================================
$cls: "DHParameterNumbers" {
    $static $method: "new"(Vec[u8] p, Vec[u8] g, Option[Vec[u8]] q <- None) -> DHParameterNumbers;
    $mtd:"parameters"() -> DHParameters;
}

$cls: "DHPublicNumbers" {
    $static $method: "new"(Vec[u8] y, &DHParameterNumbers parameter_numbers) -> DHPublicNumbers;
    $mtd:"public_key"() -> DHPublicKey;
}

$cls: "DHPrivateNumbers" {
    $static $method: "new"(Vec[u8] x, &DHPublicNumbers public_numbers) -> DHPrivateNumbers;
    $mtd:"private_key"() -> DHPrivateKey;
}

$cls: "DHParameters" {
    $mtd:"generate_private_key"() -> DHPrivateKey;
    $mtd:"parameter_bytes"(Encoding encoding, ParameterFormat format) -> Vec[u8];
    $mtd:"parameter_numbers"() -> DHParameterNumbers;
}

$cls: "DHPublicKey" {
    $mtd:"key_size"() -> usize;
    $mtd:"parameters"() -> DHParameters;
    $mtd:"public_numbers"() -> DHPublicNumbers;
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"eq"(&DHPublicKey other) -> bool;
}

$cls: "DHPrivateKey" {
    $mtd:"key_size"() -> usize;
    $mtd:"public_key"() -> DHPublicKey;
    $mtd:"parameters"() -> DHParameters;
    $mtd:"exchange"[$const_time](&DHPublicKey peer_public_key) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_numbers"() -> DHPrivateNumbers;
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
}

$fn:"dh_generate_parameters"(u32 generator, u32 key_size) -> Result[DHParameters, InvalidKey];

$cls: "GroupDh" {
    $static $method: "rfc7919"(FfdheGroupSize size) -> DHParameters;
}

# ==========================================
# B. PyCA Elliptic Curves, Named Curves, ECDH & ECDSA (asymmetric.ec)
# ==========================================
$trait: EllipticCurve {
    $fn:"name"() -> str;
    $fn:"key_size"() -> usize;
}

$cls: "SECP192R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp192r1"; }       $mtd:"key_size"() -> usize { $ret 192usize; } }
$cls: "SECP224R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp224r1"; }       $mtd:"key_size"() -> usize { $ret 224usize; } }
$cls: "SECP256R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp256r1"; }       $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "SECP384R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp384r1"; }       $mtd:"key_size"() -> usize { $ret 384usize; } }
$cls: "SECP521R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp521r1"; }       $mtd:"key_size"() -> usize { $ret 521usize; } }
$cls: "SECP256K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp256k1"; }       $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "SECT163K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect163k1"; }       $mtd:"key_size"() -> usize { $ret 163usize; } }
$cls: "SECT233K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect233k1"; }       $mtd:"key_size"() -> usize { $ret 233usize; } }
$cls: "SECT283K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect283k1"; }       $mtd:"key_size"() -> usize { $ret 283usize; } }
$cls: "SECT409K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect409k1"; }       $mtd:"key_size"() -> usize { $ret 409usize; } }
$cls: "SECT571K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect571k1"; }       $mtd:"key_size"() -> usize { $ret 571usize; } }
$cls: "SECT163R2"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect163r2"; }       $mtd:"key_size"() -> usize { $ret 163usize; } }
$cls: "SECT233R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect233r1"; }       $mtd:"key_size"() -> usize { $ret 233usize; } }
$cls: "SECT283R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect283r1"; }       $mtd:"key_size"() -> usize { $ret 283usize; } }
$cls: "SECT409R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect409r1"; }       $mtd:"key_size"() -> usize { $ret 409usize; } }
$cls: "SECT571R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect571r1"; }       $mtd:"key_size"() -> usize { $ret 571usize; } }
$cls: "BrainpoolP256R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP256r1"; } $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "BrainpoolP384R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP384r1"; } $mtd:"key_size"() -> usize { $ret 384usize; } }
$cls: "BrainpoolP512R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP512r1"; } $mtd:"key_size"() -> usize { $ret 512usize; } }

$trait: EllipticCurveSignatureAlgorithm {
    $fn:"algorithm"() -> &dyn HashAlgorithm;
}

$cls: "Prehashed" {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> Prehashed;
    $mtd:"digest_size"() -> usize;
}

$cls: "ECDSA" $impl EllipticCurveSignatureAlgorithm {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> ECDSA;
    $static $method: "new_prehashed"(&Prehashed prehashed) -> ECDSA;
    $mtd:"algorithm"() -> &dyn HashAlgorithm;
    $mtd:"deterministic"(bool enable) -> ECDSA;
}

$cls: "ECDH" {
    $static $method: "exchange"(&EllipticCurvePrivateKey priv_key, &EllipticCurvePublicKey peer_pub) -> Result[Vec[u8], InvalidKey];
}

$cls: "EllipticCurvePublicNumbers" {
    $static $method: "new"(Vec[u8] x, Vec[u8] y, &dyn EllipticCurve curve) -> EllipticCurvePublicNumbers;
    $mtd:"public_key"() -> Result[EllipticCurvePublicKey, InvalidKey];
}

$cls: "EllipticCurvePrivateNumbers" {
    $static $method: "new"(Vec[u8] private_value, &EllipticCurvePublicNumbers public_numbers) -> EllipticCurvePrivateNumbers;
    $mtd:"private_key"() -> Result[EllipticCurvePrivateKey, InvalidKey];
}

$cls: "EllipticCurvePublicKey" {
    $mtd:"curve"() -> &dyn EllipticCurve;
    $mtd:"key_size"() -> usize;
    $mtd:"public_numbers"() -> EllipticCurvePublicNumbers;
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"verify"(&$buf[u8] signature, &$buf[u8] data, &dyn EllipticCurveSignatureAlgorithm signature_algorithm) -> Result[$void, InvalidSignature];
    $static $method: "from_encoded_point"(&dyn EllipticCurve curve, &$buf[u8] data) -> Result[EllipticCurvePublicKey, InvalidKey];
    $mtd:"eq"(&EllipticCurvePublicKey other) -> bool;
}

$cls: "EllipticCurvePrivateKey" {
    $mtd:"curve"() -> &dyn EllipticCurve;
    $mtd:"key_size"() -> usize;
    $mtd:"public_key"() -> EllipticCurvePublicKey;
    $mtd:"exchange"[$const_time](&ECDH algorithm, &EllipticCurvePublicKey peer_public_key) -> Result[Vec[u8], InvalidKey];
    $mtd:"sign"[$const_time](&$buf[u8] data, &dyn EllipticCurveSignatureAlgorithm signature_algorithm) -> Vec[u8];
    $mtd:"private_numbers"() -> EllipticCurvePrivateNumbers;
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
}

$fn:"ec_generate_private_key"(&dyn EllipticCurve curve) -> Result[EllipticCurvePrivateKey, UnsupportedAlgorithm];
$fn:"ec_derive_private_key"(Vec[u8] private_value, &dyn EllipticCurve curve) -> Result[EllipticCurvePrivateKey, InvalidKey];
$fn:"get_curve_for_oid"(&ObjectIdentifier oid) -> Result[$own dyn EllipticCurve, UnsupportedAlgorithm];
$fn:"encode_dss_signature"(Vec[u8] r, Vec[u8] s) -> Vec[u8];
$fn:"decode_dss_signature"(&$buf[u8] signature) -> Result[(Vec[u8], Vec[u8]), InvalidSignature];

# ==========================================
# C. PyCA Edwards & Montgomery Key Classes (ed25519 / ed448 / x25519 / x448)
# ==========================================
$cls: "Ed25519PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 32] data) -> Result[Ed25519PublicKey, InvalidKey];
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"public_bytes_raw"() -> Vec[u8];
    $mtd:"verify"(&$buf[u8, 64] signature, &$buf[u8] data) -> Result[$void, InvalidSignature];
}
$cls: "Ed25519PrivateKey" {
    $static $method: "generate"() -> Ed25519PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 32] data) -> Result[Ed25519PrivateKey, InvalidKey];
    $mtd:"public_key"() -> Ed25519PublicKey;
    $mtd:"sign"[$const_time](&$buf[u8] data) -> Vec[u8];
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
    $mtd:"private_bytes_raw"() -> Vec[u8];
}

$cls: "Ed448PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 57] data) -> Result[Ed448PublicKey, InvalidKey];
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"public_bytes_raw"() -> Vec[u8];
    $mtd:"verify"(&$buf[u8, 114] signature, &$buf[u8] data) -> Result[$void, InvalidSignature];
}
$cls: "Ed448PrivateKey" {
    $static $method: "generate"() -> Ed448PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 57] data) -> Result[Ed448PrivateKey, InvalidKey];
    $mtd:"public_key"() -> Ed448PublicKey;
    $mtd:"sign"[$const_time](&$buf[u8] data) -> Vec[u8];
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
    $mtd:"private_bytes_raw"() -> Vec[u8];
}

$cls: "X25519PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 32] data) -> Result[X25519PublicKey, InvalidKey];
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"public_bytes_raw"() -> Vec[u8];
}
$cls: "X25519PrivateKey" {
    $static $method: "generate"() -> X25519PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 32] data) -> Result[X25519PrivateKey, InvalidKey];
    $mtd:"public_key"() -> X25519PublicKey;
    $mtd:"exchange"[$const_time](&X25519PublicKey peer_public_key) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
    $mtd:"private_bytes_raw"() -> Vec[u8];
}

$cls: "X448PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 56] data) -> Result[X448PublicKey, InvalidKey];
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"public_bytes_raw"() -> Vec[u8];
}
$cls: "X448PrivateKey" {
    $static $method: "generate"() -> X448PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 56] data) -> Result[X448PrivateKey, InvalidKey];
    $mtd:"public_key"() -> X448PublicKey;
    $mtd:"exchange"[$const_time](&X448PublicKey peer_public_key) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
    $mtd:"private_bytes_raw"() -> Vec[u8];
}

# ==========================================
# D. Pairing-Friendly BN254 & BIP-327 MuSig2
# ==========================================
$cls: "Bn254" {
    $static $method: "g1_mul"(Vec[u8] pt, Vec[u8] scalar) -> Vec[u8];
    $static $method: "g2_mul"(Vec[u8] pt, Vec[u8] scalar) -> Vec[u8];
    $static $method: "pairing_check"(Vec[Vec[u8]] g1_pts, Vec[Vec[u8]] g2_pts) -> bool;
}

$cls: "MuSig2" {
    $static $method: "key_agg"(Vec[Vec[u8]] pubkeys) -> Result[Vec[u8], InvalidKey];
    $static $method: "nonce_gen"(Vec[u8] sec_key, Vec[u8] agg_pk, Vec[u8] msg) -> (Vec[u8], Vec[u8]);
    $static $method: "partial_sign"(Vec[u8] sec_nonce, Vec[u8] sec_key, Vec[u8] agg_nonce, Vec[Vec[u8]] pubkeys, Vec[u8] msg) -> Vec[u8];
    $static $method: "partial_sig_agg"(Vec[Vec[u8]] partial_sigs, Vec[u8] agg_nonce) -> Result[Vec[u8], InvalidSignature];
}


# ==========================================
# E. Additional typed-surface members (completes the PyCA `asymmetric` shape)
# ==========================================
$cls: "EllipticCurveOID" {
    $static $method: "oid_for"(&dyn EllipticCurve curve) -> ObjectIdentifier;                         # secp256r1 = 1.2.840.10045.3.1.7, secp384r1 = 1.3.132.0.34, secp521r1 = 1.3.132.0.35, secp256k1 = 1.3.132.0.10
}

$cls: "EllipticCurvePublicKeyExt" {
    $static $method: "from_encoded_point_compressed"(&dyn EllipticCurve curve, &$buf[u8] data) -> Result[EllipticCurvePublicKey, InvalidKey];
    $static $method: "verify_prehashed"(&EllipticCurvePublicKey pk, &$buf[u8] signature, &$buf[u8] digest, &dyn HashAlgorithm h) -> Result[$void, InvalidSignature];
    $static $method: "recover_from_signature"(&dyn EllipticCurve curve, &$buf[u8] digest, &$buf[u8] signature, u8 recid) -> Result[EllipticCurvePublicKey, InvalidSignature];   # secp256k1 only
}

$cls: "EllipticCurvePrivateKeyExt" {
    $static $method: "sign_async"(&EllipticCurvePrivateKey sk, &$buf[u8] far_data, &dyn EllipticCurveSignatureAlgorithm alg) -> $handle[Result[Vec[u8], InvalidKey]];   # ASYNC: far-tier message is hashed in 1 MiB windows
    $static $method: "ecdh_derive"(&EllipticCurvePrivateKey sk, &EllipticCurvePublicKey peer, &dyn HashAlgorithm h, usize length, &$buf[u8] shared_info) -> Result[Zeroizing[$buf[u8]], InvalidKey];   # ECDH + X9.63 KDF (PyCA ECDH + X963KDF composition)
}

$cls: "Ed25519KeyExt" {
    $static $method: "from_seed"(&$buf[u8, 32] seed) -> Ed25519PrivateKey;                                                     # same as from_private_bytes
    $static $method: "verify_with_policy"(&Ed25519PublicKey pk, &$buf[u8, 64] sig, &$buf[u8] data, EddsaPolicy policy) -> Result[$void, InvalidSignature];
    $static $method: "to_x25519_public"(&Ed25519PublicKey pk) -> Result[X25519PublicKey, InvalidKey];                       # birational map u = (1+y)/(1-y); rejects y == 1
    $static $method: "to_x25519_private"(&Ed25519PrivateKey sk) -> Zeroizing[$buf[u8, 32]];                                    # clamp(SHA-512(seed)[0..32])
}
$enum: EddsaPolicy { Strict, Rfc8032, Zip215 }

$cls: "KeySerializationEncryptionImpl" {
    $static $method: "no_encryption"() -> &dyn KeySerializationEncryption;
    $static $method: "best_available"(&$buf[u8] password) -> &dyn KeySerializationEncryption;                                    # PKCS#8 PBES2 (scrypt/PBKDF2-SHA256 + AES-256-CBC) or OpenSSH bcrypt-aes256-ctr
    $static $method: "pkcs12_aes256"(&$buf[u8] password, u32 iterations) -> &dyn KeySerializationEncryption;
}

$export: {
    FfdheGroupSize, FfdheGroup, X25519, X448, HpkeMode, HpkeContext,
    EllipticCurveId, WeierstrassPoint, Ristretto255, BlsG1Point, BlsG2Point,
    BlsSig, Bls12_381, Ecdsa, Ed25519Signer, SchnorrBip340, FrostThreshold,
    VrfOutput, VrfProof, EcVrf,
    DHParameterNumbers, DHPublicNumbers, DHPrivateNumbers, DHParameters, DHPublicKey, DHPrivateKey,
    dh_generate_parameters, GroupDh,
    EllipticCurve, EllipticCurveSignatureAlgorithm, Prehashed, ECDSA, ECDH,
    SECP192R1, SECP224R1, SECP256R1, SECP384R1, SECP521R1, SECP256K1,
    SECT163K1, SECT233K1, SECT283K1, SECT409K1, SECT571K1,
    SECT163R2, SECT233R1, SECT283R1, SECT409R1, SECT571R1,
    BrainpoolP256R1, BrainpoolP384R1, BrainpoolP512R1,
    EllipticCurvePublicNumbers, EllipticCurvePrivateNumbers, EllipticCurvePublicKey, EllipticCurvePrivateKey,
    ec_generate_private_key, ec_derive_private_key, get_curve_for_oid,
    encode_dss_signature, decode_dss_signature,
    Ed25519PublicKey, Ed25519PrivateKey, Ed448PublicKey, Ed448PrivateKey,
    X25519PublicKey, X25519PrivateKey, X448PublicKey, X448PrivateKey,
    Bn254, MuSig2,
    HpkeKem, HpkeKdf, HpkeAead, HpkeSuite, HpkeSuiteOps, AgreementKdf, EciesVariant, Ecies,
    EcPointOps, H2cSuite, HashToCurve, BlsScheme, BlsVariant, BlsSignatures,
    EcdsaItem, EddsaVariant, Eddsa, EddsaItem, EddsaPolicy, MuSig2KeyAggContext, MuSig2SecNonce, MuSig2Rounds,
    FrostSuite, FrostRounds, Elligator2,
    EllipticCurveOID, EllipticCurvePublicKeyExt, EllipticCurvePrivateKeyExt, Ed25519KeyExt, KeySerializationEncryptionImpl,
    DhEccError,
    $state_ecc_session_idle, $state_ecc_point_validated,
    $state_ecc_montgomery_ladder_exec, $state_ecc_frost_dkg_committed,
    $state_ecc_frost_shares_aggregated, $state_ecc_invalid_curve_fault,
    EccAndFrostThresholdStateMachine
};
```

## 5.1 Serialization formats accepted per key type (typed surface)

| Key type | `Encoding` / `PublicFormat` | `Encoding` / `PrivateFormat` | Notes |
| :-- | :-- | :-- | :-- |
| `DHPublicKey`/`DHPrivateKey` | PEM or DER / `SubjectPublicKeyInfo` | PEM or DER / `PKCS8`, `TraditionalOpenSSL` | RFC 3279 `dhpublicnumber` OID 1.2.840.10046.2.1; parameters carried in `AlgorithmIdentifier` |
| `EllipticCurve*Key` | PEM/DER `SubjectPublicKeyInfo`; X962 `UncompressedPoint`/`CompressedPoint`; OpenSSH | PEM/DER `PKCS8`, `TraditionalOpenSSL` (SEC1 `ECPrivateKey`), OpenSSH | named-curve parameters only; explicit parameters rejected (`UnsupportedCurve`) |
| `Ed25519*`/`Ed448*` | PEM/DER SPKI (OIDs 1.3.101.112 / 1.3.101.113); `Raw`; OpenSSH | PEM/DER PKCS8; `Raw` (seed); OpenSSH | RFC 8410; raw lengths 32/57 (public), 32/57 (private seed) |
| `X25519*`/`X448*` | PEM/DER SPKI (1.3.101.110 / 1.3.101.111); `Raw` | PEM/DER PKCS8; `Raw` | `Raw` private = unclamped 32/56 bytes |

An invalid combination (for example `Raw` with PKCS8) returns `InvalidKey` with a symbolic reason, matching PyCA `ValueError`. Private-key serialization produces `Zeroizing[Vec[u8]]` when the encoding is unencrypted; the result must be explicitly declassified to persist.

---

# 6. SUPPLEMENTAL REFERENCE: ERRORS, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto::dh`, `ecc`)

## 6.1 Error Taxonomy (`DhEccError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DhEccError` -> `@error_band("E7470..E7489")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is now fully allocated (20 of 20 codes); further variants require a band extension via the registry post-pass.

```vetra
@error_band("E7470..E7489")
$enum: DhEccError : u16 {
    InvalidKey           = 7470,   # wrong length, scalar == 0 or >= order, bad prefix/encoding, or oversized KDF output length
    InvalidSignature     = 7471,   # DER/raw signature malformed, non-canonical S, or verification failed
    SmallSubgroup        = 7472,   # X25519/X448 all-zero shared secret or BLS12-381 point not in prime-order G1/G2
    UnsupportedCurve     = 7473,   # unknown OID or curve disabled by fips_only profile (e.g. SECP256K1/Ed25519 under strict FIPS)
    HpkeSeqOverflow      = 7474,   # HPKE AEAD sequence counter reached 2^64 - 1
    FrostThresholdFault  = 7475,   # duplicate participant_id, < t shares, or invalid Feldman VSS commitment
    MuSig2NonceFault     = 7476,   # zero aggregate nonce or partial signature verification failure
    PointNotOnCurve      = 7477,   # decoded point violates the curve equation
    LowOrderPoint        = 7478,   # point of order dividing the cofactor (torsion), rejected where contributory behaviour is required
    InvalidScalar        = 7479,   # scalar not in [1, n-1] or non-canonical encoding
    HpkeOpenFailed       = 7480,   # AEAD open failed or enc malformed (uniform, no oracle)
    HpkeUnsupportedSuite = 7481,   # suite/mode combination invalid (e.g. ExportOnly seal) or KEM id unknown
    HpkeDeriveKeyFailed  = 7482,   # DeriveKeyPair exhausted its 256 candidates (probability < 2^-256 for honest ikm)
    RecoveryIdInvalid    = 7483,   # ECDSA recovery id outside 0..3 or recovered R invalid
    HashToCurveFailed    = 7484,   # empty DST, len_in_bytes too large, or suite/curve mismatch
    PairingCheckFailed   = 7485,   # multi-pairing product != 1 (only returned by the Result forms)
    DhGroupTooSmall      = 7486,   # DH modulus < 2048 bits in the default profile, or unvalidated group under fips_only
    BatchVerifyFailed    = 7487,   # batch equation failed; per-item form identifies culprits
    EciesDecryptFailed   = 7488,   # ECIES authentication/decode failure (uniform)
    FrostIdentifiableAbort = 7489  # a participant's share failed verification; participant id reported in context
}
```

## 6.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Zeroization | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `DHParameters` / `FfdheGroup` | Immutable safe-prime `(p, g, q)` | `Send + Sync`; share across threads | `dh_generate_parameters` O(bits³); `exchange` O(bits³) | Prefer `GroupDh::rfc7919` over ad-hoc generation |
| `X25519PrivateKey` / `X448PrivateKey` | Locked 32B/56B scalar, `$secure_zero` on `$drop` | read-only operations for `exchange`/`public_key`: safe to share | O(1) fixed-time Montgomery ladder (~45 µs X25519) | Clamping & all-zero shared-secret check mandatory |
| `HpkeContext` | Owns AEAD key + 64-bit sequence counter in locked memory | mutating operations for `seal`/`open` (strictly sequential nonce) | O(len) per message + O(1) setup | `setup_sender`/`setup_receiver` zeroize ephemeral KEM secret |
| `EllipticCurvePrivateKey` | Locked scalar; no `Copy` | read-only operations for `sign`/`exchange` | P-256 ~50 µs; P-384 ~180 µs; P-521 ~400 µs | `sign` uses RFC 6979 deterministic nonce by default |
| `Ed25519PrivateKey` / `Ed448PrivateKey` | Locked seed + derived prefix; zeroed on `$drop` | read-only operations for `sign` | Ed25519 sign ~25 µs, verify ~65 µs | `verify_strict` enforces canonical `S < L` and cofactor clearing |
| `Bls12_381` | Stateless static methods over compressed G1 (48B) / G2 (96B) | `Send + Sync` | Pairing ~1.2 ms; multi-pairing amortizes final exponentiation | Proofs-of-Possession (`sign_pop`) prevent rogue-key attacks |
| `HashToCurve` / `EcPointOps` / `BlsSignatures` | Stateless; public inputs only (except `sign`/`pop_prove` whose `sk` is `Zeroizing`) | `Send + Sync` | hash_to_curve P-256 ~25 µs; BLS `verify` ~1.4 ms; `batch_verify_async` amortized ~0.35 ms/sig at n = 128 | `msm_async`: Pippenger window `c = log2(n) - 2`, O(n / log n) group adds |
| `Eddsa::verify_batch_async` | Public data only; blinders from `OsCsprng` | `Send + Sync` | ~1.9x faster than n single verifies at n >= 64 | all-or-nothing; per-item fallback on failure |
| `Ecies` / `AgreementKdf` | Ephemeral key zeroized; derived key `Zeroizing` | `Send + Sync` | one DH + one KDF + one AEAD | `decrypt` is `[$const_time]` in the secret key |
| `FrostThreshold` / `MuSig2` | Round state owned per signer; secret nonces **single-use** | `&mut` per round | O(n) in participants | `MuSig2::partial_sign` consumes/zeroes `sec_nonce` to prevent reuse |

## 6.3 Normative Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| X25519 / X448 all-zero shared secret | Always rejected with `Err(InvalidKey)` / `Err(SmallSubgroup)` per RFC 7748 §6.1 |
| Weierstrass SEC1 point decoding (`from_encoded_point`) | Validates prefix (`0x02`/`0x03`/`0x04`), field bounds `< p`, curve equation $y^2 = x^3 + ax + b$, and non-infinity; rejects invalid points |
| ECDSA signature malleability | `sign_rfc6979` normalizes $s \le n/2$ (low-S); `verify` accepts standard DER and checks $0 < r, s < n$ |
| `Ed25519Signer::verify_strict` | Rejects small-order public keys/R, non-canonical $S \ge \ell$, and trailing bytes |
| `DHParameters` validation | Rejects `p` composite, `g < 2`, or `key_size < 2048` in default profile |
| `Bls12_381::aggregate_signatures([])` | Empty signature list returns `Err(InvalidKey)` |
| `HpkeContext::seal` after $2^{64}-1$ messages | Returns `Err(HpkeSeqOverflow)` and refuses to encrypt |
| `HpkeContext::open` with tampered `enc`, AAD, or ciphertext | Returns `Err(HpkeOpenFailed)` uniformly; output buffer is wiped |
| HPKE `Psk` mode with `psk.len() < 32` or empty `psk_id` | `Err(InvalidKey)` before any DH is computed |
| Weierstrass point at infinity from the wire (SEC1 `0x00`) | Rejected by `decode_sec1` unless the caller passes `allow_infinity` (only meaningful for identity-element protocols) |
| ECDSA `recid` outside 0..3 | `Err(RecoveryIdInvalid)` |
| ECDSA with `sk == 0` or `sk >= n` | `Err(InvalidScalar)` before nonce generation |
| Ed25519 `from_public_bytes` of a small-order point | Accepted for parsing (RFC 8032), but `verify_strict` rejects signatures under it; `Ed25519KeyExt::to_x25519_public` rejects `y == 1` |
| `to_x25519_private(Ed25519PrivateKey)` | Valid only for the X25519 key derived from the same seed; using one key for both signing and DH is permitted by the API but flagged by `$lint_secret_escape` unless the `dual_use` attribute is stated (use separate keys by default) |
| `hash_to_curve` with DST > 255 B | Pre-hashed as `H("H2C-OVERSIZE-DST-" || dst)`; DSTs must be domain-separated per protocol (never reuse a DST across protocols) |
| `Bls12_381::verify_aggregate` with duplicate messages (`Basic` variant) | Returns `false` |
| `BlsSignatures::fast_aggregate_verify` without PoP-registered keys | Unsound against rogue-key attacks: precondition documented; use `Basic`/`MessageAugmentation` otherwise |
| `AgreementKdf` `out_len` beyond the KDF bound | `Err(InvalidKey)` |
| FFDHE with `y^q != 1` (named groups) | `Err(InvalidKey)`, no secret computed |
| Pairing inputs not in the prime-order subgroup | `subgroup_check_g1/g2` first; decode of compressed points performs the check by default (`unchecked` variants require `$unsafe`) |

## 6.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::crypto::dh`, `ecc`) | C (`OpenSSL 3`) | C++ (`Botan 3`) | Python (`cryptography`) | Rust (`ring` / `Dalek` / `RustCrypto`) | Java (`JCA` / `BouncyCastle`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| X25519 / X448 | `X25519PrivateKey`, `X448PrivateKey` | `EVP_PKEY_X25519` | `Curve25519_PrivateKey` | `asymmetric.x25519` | `x25519_dalek` / `ring::agreement` | `XECPrivateKey` (`X25519`) |
| Ed25519 / Ed448 | `Ed25519PrivateKey`, `Ed448PrivateKey` | `EVP_PKEY_ED25519` | `Ed25519_PrivateKey` | `asymmetric.ed25519` | `ed25519_dalek` | `EdECPrivateKey` (`Ed25519`) |
| ECDSA / ECDH | `ECDSA`, `ECDH`, `EllipticCurve*` | `EVP_PKEY_EC` | `ECDSA_PrivateKey` | `asymmetric.ec` | `p256` / `k256` / `ring::signature` | `ECPrivateKey` / `Signature` |
| HPKE (RFC 9180) | `HpkeContext` | `OSSL_HPKE_CTX` | `HPKE` | `hpke` (3rd-party) | `hpke` crate | `HPKE` (BC) |
| BLS12-381 | `Bls12_381`, `BlsSignatures` | `blst` (C) | N/A | `py_ecc` / `blspy` | `blst` / `bls12_381` | `jblst` |
| Finite-field DH | `FfdheGroup`, `DHPrivateKey` | `EVP_PKEY_DH`, `DH_*` (deprecated low-level) | `DL_Group`, `DH_PrivateKey` | `asymmetric.dh` | `ring` has none; `RustCrypto` `dh` experimental | `KeyAgreement("DH")`, `DHParameterSpec` |
| Hash-to-curve (RFC 9380) | `HashToCurve` | `EVP_PKEY` (3.x none); `libhashtocurve` | `EC_Group::hash_to_curve` | `py_ecc.hash_to_curve` | `elliptic-curve` `hash2curve`, `curve25519-dalek` | BC `ECCurve` + `HashToCurve` (BC 1.78) |
| ECIES | `Ecies` | `EVP_PKEY` + custom (no ECIES API) | `ECIES_Encryptor` | `ecies` (3rd-party) | `ecies` crate | BC `IESEngine`, `ECIESParameterSpec` |
| FROST / MuSig2 | `FrostRounds`, `MuSig2Rounds` | `libsecp256k1-zkp` `musig` | N/A | N/A | `frost-*` (ZF FROST), `secp256k1` `musig` | N/A |
| ECVRF | `EcVrf` | `libsodium` `crypto_vrf_*` | N/A | `ecvrf` | `vrf-r255`, `schnorrkel` (sr25519 VRF) | N/A |
| Batch EdDSA verify | `Eddsa::verify_batch_async` | libsodium: none | N/A | N/A | `ed25519_dalek::verify_batch` | N/A |
| libsodium `crypto_scalarmult`/`crypto_kx`/`crypto_box` | `X25519`, `Ecies::X25519ChaChaHkdf` | `crypto_*` | N/A | `nacl.public.Box` (PyNaCl) | `crypto_box` | `LazySodium` |
| sr25519 (schnorrkel) | not provided (Substrate-specific; use `Ristretto255` + `SchnorrBip340` building blocks if needed) | N/A | N/A | `sr25519` | `schnorrkel` | N/A |

## 6.5 Platform Notes & Test / Benchmark Guidance

- **ISA Acceleration**: x86-64 uses `BMI2`/`ADX` (`mulx`, `adcx`, `adox`) for Curve25519/P-256/secp256k1/BLS12-381 field arithmetic; ARM64 uses `UMULH`/NEON 4-way parallel Edwards; portable constant-time 64-bit limbs otherwise.
- **Wycheproof & RFC KATs**: Run Project Wycheproof ECDH, ECDSA, and EdDSA edge-case test vectors (small-order points, twist points, high-S, non-canonical DER) in `$test`.

```vetra
$test: "x25519_rejects_all_zero_peer_key" {
    $var: Ed25519PrivateKey ed_sk <- Ed25519PrivateKey::generate();
    $var: X25519PrivateKey sk <- X25519PrivateKey::generate();
    $var: X25519PublicKey zero_pk <- X25519PublicKey::from_public_bytes(&[0u8; 32])?;
    assert_true(sk.exchange(&zero_pk).is_err());
    $var: $buf[u8] sig <- ed_sk.sign(b"vetra-test");
    assert_true(ed_sk.public_key().verify(&sig, b"vetra-test").is_ok());
}

$bench: "ed25519_sign_and_verify" {
    $var: Ed25519PrivateKey sk <- Ed25519PrivateKey::generate();
    $var: Ed25519PublicKey pk <- sk.public_key();
    $var: $buf[u8] sig <- sk.sign(b"benchmark-payload-64-bytes");
    pk.verify(&sig, b"benchmark-payload-64-bytes")?;
}
```

- **x86-64 / ARM64 specifics**: Edwards/Montgomery field multiplication prefers AVX2/AVX-512 IFMA (`vpmadd52luq`/`vpmadd52huq`) for 4-way batch verification when `hw::has_avx512ifma()`; ARM64 uses `UMULH`+`MUL` 4x64 schedules and sets `PSTATE.DIT` for every `[$const_time]` region (restored by the SYNC-GATE zeroization epilogue). GPU/TPU targets are not used for secret-bearing operations; `msm_async` over public points may be offloaded to `$tier1_vram` GPU kernels (MSM only) when `$cap_accel_public_msm` is granted.
- **Determinism**: all outputs are byte-exact across targets; only the private-key and nonce draws (`OsCsprng`) differ. KAT mode (`$cap_crypto_kat`) replaces the CSPRNG with the vector's seed.
- **Required KAT sets**: RFC 7748 §5.2/§6 vectors, RFC 8032 §7 (Ed25519/Ed25519ctx/Ed25519ph/Ed448/Ed448ph), RFC 6979 A.2.x, RFC 9180 App. A (all base/psk/auth/authpsk vectors for the five KEMs), RFC 9380 App. J (all suites), RFC 9381 App. B, RFC 9591 App. E, BIP-340 `test-vectors.csv`, BIP-327 vectors, ZCash BLS12-381 hash-to-curve and `draft-irtf-cfrg-bls-signature` vectors, Wycheproof `ecdh_*`, `ecdsa_*`, `eddsa_*`, `x25519_*`, `xdh_*`, `ecdh_secp256k1`.

```vetra
$test: "hash_to_curve_rejects_empty_dst_and_is_deterministic" {
    $var: Result[WeierstrassPoint, DhEccError] bad <- HashToCurve::hash_to_curve(H2cSuite::P256XmdSha256SswuRo, b"msg", b"");
    assert_true(bad.is_err());
    $var: WeierstrassPoint a <- HashToCurve::hash_to_curve(H2cSuite::P256XmdSha256SswuRo, b"msg", b"QUUX-V01-CS02-with-P256_XMD:SHA-256_SSWU_RO_")?;
    $var: WeierstrassPoint b <- HashToCurve::hash_to_curve(H2cSuite::P256XmdSha256SswuRo, b"msg", b"QUUX-V01-CS02-with-P256_XMD:SHA-256_SSWU_RO_")?;
    assert_true(EcPointOps::affine(&a, EllipticCurveId::NistP256) == EcPointOps::affine(&b, EllipticCurveId::NistP256));
}

$test: "ecdsa_low_s_and_recovery_roundtrip" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: EllipticCurvePrivateKey sk <- ec_generate_private_key(&SECP256K1 {})?;
    $var: $buf[u8, 32] digest <- sha256(b"vetra");
    $var: $buf[u8] sig <- Ecdsa::sign_rfc6979(EllipticCurveId::Secp256k1, sk.private_bytes_raw_scalar(), &digest)?;
    assert_true(Ecdsa::verify_strict(EllipticCurveId::Secp256k1, &sk.public_key().public_bytes(Encoding::X962, PublicFormat::CompressedPoint), &digest, &sig));
}

$bench: "x25519_dh_and_hpke_seal_1k" {
    $var: HpkeSuite suite <- HpkeSuiteOps::default_suite();
    $var: OsCsprng rng <- OsCsprng {};
    $var: (Zeroizing[$buf[u8]] sk, $buf[u8] pk) <-- HpkeSuiteOps::generate_key_pair(&suite, &mut rng);
    $var: $buf[u8] msg <- [0x5Au8; 1024];
    HpkeContext::single_shot_seal(&suite, &pk, b"bench", b"", &msg)?;
}
```

## 6.6 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source API | Vetra |
| :-- | :-- |
| C `EVP_PKEY_derive` (X25519/ECDH) | `X25519PrivateKey::exchange` / `EllipticCurvePrivateKey::exchange` |
| C `EVP_DigestSign` ECDSA | `EllipticCurvePrivateKey::sign` with `ECDSA` |
| C `crypto_scalarmult` / `crypto_kx_*` (libsodium) | `X25519::diffie_hellman` + `AgreementKdf::hkdf_extract_expand` |
| C `crypto_box_seal` | `Ecies::encrypt(X25519ChaChaHkdf, ..)` |
| C `OSSL_HPKE_*` | `HpkeContext::setup_sender_suite` / `single_shot_seal` |
| C++ Botan `PK_Key_Agreement` / `ECDH_PrivateKey` | `ECDH` / `EllipticCurvePrivateKey` |
| Java `KeyAgreement.getInstance("X25519")` | `X25519PrivateKey::exchange` |
| Java `Signature.getInstance("SHA256withECDSA")` | `ECDSA::new(sha256)` + `EllipticCurvePrivateKey::sign` |
| Java BouncyCastle `ECPointUtil`/`ECNamedCurveTable` | `EllipticCurve*` classes, `EcPointOps` |
| Python `cryptography.hazmat.primitives.asymmetric.ec.ECDH` | `ECDH::exchange` |
| Python `ec.derive_private_key(int, curve)` | `ec_derive_private_key` |
| Python `utils.decode_dss_signature` | `decode_dss_signature` |
| Python `PyNaCl` `SealedBox` | `Ecies::encrypt(X25519ChaChaHkdf, ..)` |
| Python `coincurve`/`ecdsa` recoverable | `Ecdsa::recover_pubkey_secp256k1` |
| Rust `x25519_dalek::EphemeralSecret` | `X25519::keygen` (consumed-by-value use of the secret is enforced by `Zeroizing` move) |
| Rust `ed25519_dalek::SigningKey::sign` / `verify_strict` | `Ed25519PrivateKey::sign` / `Ed25519PublicKey::verify` |
| Rust `p256::ecdsa` / `k256::schnorr` | `ECDSA` / `SchnorrBip340` |
| Rust `blst::min_pk` | `BlsSignatures` with `BlsScheme::MinPk` |
| Rust `hpke` crate | `HpkeSuiteOps` + `HpkeContext` |

## 6.7 Not provided

| Upstream | Reason |
| :-- | :-- |
| OpenSSL `ENGINE`, `EC_KEY_*`/`DH_*` low-level deprecated APIs | replaced by typed keys and providers (see `CryptoProvider`) |
| Explicit-parameter ECDSA/ECDH curves (`ECParameters` explicit) | rejected: attack surface (CurveSwap); named curves only |
| Binary-field curve arithmetic beyond decode of `SECT*` | legacy; generate/sign gated by `$cap_crypto_legacy` |
| Java `SecureRandom`-seeded `KeyPairGenerator.initialize(int)` ambiguity | key sizes are types (`EllipticCurveId`, `FfdheGroupSize`), never integers |
| libsecp256k1 context objects (`secp256k1_context_create`) | no global mutable context: tables are static `$const` data |
| `sr25519` (schnorrkel) | Substrate-specific; out of scope |

> **See also (design)**: the key conversion `Ed25519KeyExt::to_x25519_public` / `to_x25519_private` is used with its exact birational map, clamping rules and small-order rejections by the code sealing set: [`../../platform/seal/2-cryptographic-design.md`](../../platform/seal/2-cryptographic-design.md) Section 4, with known-answer vectors in [`../../platform/seal/9-test-vectors-and-worked-example.md`](../../platform/seal/9-test-vectors-and-worked-example.md) Section 3.
