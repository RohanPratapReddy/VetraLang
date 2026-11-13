# CRYPTOGRAPHIC PRIMITIVES, INTRINSICS & SECURE VAULT PACKAGE ($std::crypto / pkg: std-crypto)

- **NOTE**: This specification defines the **`std-crypto` (`$std::crypto`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.crypto" get .` or `$import: $std::crypto;`).
- **NOTE**: **`std-crypto`** is structured as a modular **8-file Standard Library Package Collection** providing complete end-to-end parity with Python's **`cryptography` (PyCA)** and stdlib **`secrets`/`hashlib`/`hmac`** alongside constant-time hardware-accelerated (`AES-NI`, `VAES`, `SHA-NI`, `CLMUL`, `RDSEED`) cryptography, number-theoretic math & NIST CSPRNGs, SHA-2/SHA-3/XOF/BLAKE3/Poseidon hashes, KDFs & `HOTP`/`TOTP`, Fernet & AEAD/block/padding/keywrap modes, Diffie–Hellman / HPKE & Elliptic Curve Cryptography (all 18 named curves + Pairing & FROST), RSA/DSA & Post-Quantum (`ML-KEM`, `ML-DSA`, `SLH-DSA`, `FN-DSA`), full X.509 v3 PKI / OCSP / CT / Serialization (`PEM`/`DER`/`OpenSSH`/`PKCS12`/`PKCS7`), Noise/Double-Ratchet channels, and Zero-Knowledge Proofs/MPC/FHE.
- **NOTE**: Preserves full backward compatibility with core primitives (`Aes256GcmContext`, `ChaCha20Poly1305Context`, `Sha256Hasher`, `constant_time_compare`, `secure_random_bytes`, `crypto_cipher_session_fsm`) and exposes complete PyCA `cryptography.exceptions` (`UnsupportedAlgorithm`, `InvalidTag`, `InvalidSignature`, `InvalidToken`, `InvalidUnwrap`, `AlreadyFinalized`, `AlreadyUpdated`, `NotYetFinalized`, `InvalidKey`, `X509VerificationError`, `InternalError`) mapped cleanly to `$std::errors` (`E7001..E7011`). For socket TLS/DTLS, Python `ssl`, and `pyOpenSSL` wrappers built on `$std::crypto::x509`, see [`std-ssl-tls-library.md`](std-ssl-tls-library.md) (`$std::ssl`, `$std::openssl`, `$std::net::tls`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+-------------------------------------------------------------------------------------------------------------+
|  std-crypto Package ($default Scope -> Vault/Intrinsics + 7 Specialized Cryptographic Specs = 8 Files)      |
|                                                                                                             |
|  [std-crypto-library.md]                      Umbrella $pkg: "std-crypto", HardwareCryptoCaps, Zeroizing<T>,|
|   │                                           PyCA exceptions, ConstantTime, Fernet, crypto_cipher_session  |
|   ├── std-crypto-math-rng-library.md          ::math & ::rng (CtBigUint, F_p, NTT, DRBGs, Secrets)          |
|   ├── std-crypto-hash-kdf-library.md          ::hash/::mac/::kdf/::twofactor (PyCA Hash/XOF, HMAC/CMAC, TOTP)|
|   ├── std-crypto-symmetric-library.md         ::cipher/::fernet (Cipher/Modes/AEADs, Padding, KeyWrap, FPE) |
|   ├── std-crypto-dh-ecc-library.md            ::dh & ::ecc (DH/ECDH/Curves/Ed25519/448/X25519/448/BLS/FROST)|
|   ├── std-crypto-pq-protocols-library.md      ::pq/::rsa/::dsa/::protocols (RSA/DSA/Padding, ML-KEM/DSA,TLS)|
|   ├── std-crypto-x509-pki-library.md          ::x509/::pki/::serialization (PEM/DER/SSH/PKCS12/PKCS7/OCSP)  |
|   └── std-crypto-zk-mpc-fhe-library.md        ::zk/::mpc/::fhe (Bulletproofs/KZG/Groth16/STARK, OT, BFV/TFHE)|
+-------------------------------------------------------------------------------------------------------------+
```

## 1. Package File Collection Layout (`std-crypto`)

| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-crypto-library.md`](std-crypto-library.md) | Umbrella (`$std::crypto`), `hw`, `secure_mem`, `exceptions` | `$pkg: "std-crypto"`, `HardwareCryptoCaps`, `Zeroizing<T>` / `SecretKey<N>` / `mlock`, PyCA `UnsupportedAlgorithm` / `_Reasons` / `InvalidTag` / `InvalidSignature` / `InvalidToken` (`E7001..E7010`), `ConstantTime` (`bytes_eq`), `Fernet` / `MultiFernet`, FIPS 140-3 `KAT`, HSM `PKCS#11`, TPM `2.0`, `$stmac: crypto_cipher_session_fsm` |
| **2** | [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md) | `math`, `rng`, `secrets` | `CtBigUint<LIMBS>` (Montgomery CIOS, Barrett, `pow_mod` ladder, Bernstein–Yang `divstep`), `PrimeField<P>`, `Fp2`/`Fp6`/`Fp12`, `Gf2mPoly`, `NttPlan`, `PrimeGen` (`generate_safe_prime`/`next_prime`/`gcd_ct`/`mod_exp_crt`); `OsCsprng`, NIST SP 800-90A `CtrDrbgAes256` / `HmacDrbgSha512`, `ChaCha20Rng`, SP 800-90B `EntropyHealthMonitor`, Python `Secrets` parity |
| **3** | [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md) | `hash`, `mac`, `kdf`, `twofactor` | Complete PyCA `Hash` / `XOFHash` / `HashAlgorithm` (`SHA1`..`SHA512_256`, `SHA3_*`, `SHAKE128/256`, `BLAKE2b/s`, `SM3`, `MD5`), `Hashlib` (`file_digest`/`pbkdf2_hmac`), **`BLAKE3`**, `Poseidon2Hash`, `MerkleTree`; `HMAC`, `CMAC`, `Poly1305`, `Kmac128/256`, `GHASH`, `SipHash24`; `PBKDF2HMAC`, `Scrypt`, `Argon2id`, `HKDF`, `HKDFExpand`, `ConcatKDFHash`/`HMAC`, `KBKDFHMAC`/`CMAC`, `X963KDF`, `BcryptKdf`, `BalloonHash`, `ShamirSecretShare`; **`HOTP` & `TOTP`** |
| **4** | [`std-crypto-symmetric-library.md`](std-crypto-symmetric-library.md) | `cipher`, `fernet`, `padding`, `keywrap` | `Fernet`/`MultiFernet`, streaming PyCA `Cipher` / `CipherContext` / `AEADCipherContext`, algorithms (`AES`, `AES128`, `AES256`, `Camellia`, `ChaCha20`, `SM4`, `TripleDES`, decrepit `CAST5`/`SEED`/`Blowfish`/`ARC4`/`IDEA`), modes (`CBC`/`CTR`/`OFB`/`CFB`/`CFB8`/`GCM`/`XTS`/`ECB`), one-shot AEADs (`AESGCM`, `AESGCMSIV`, `AESOCB3`, `AESSIV`, `AESCCM`, `ChaCha20Poly1305`, `XChaCha20Poly1305`, `Ascon128a`), `PKCS7`/`ANSIX923`, `aes_key_wrap*`, `AesXts`, `FpeFf1`, `NonceGuard`, `CiphertextEnvelope` |
| **5** | [`std-crypto-dh-ecc-library.md`](std-crypto-dh-ecc-library.md) | `dh`, `ecc`, `asymmetric::utils` | PyCA `dh` (`generate_parameters`/`DHParameters`/`DHPrivateKey`/`DHPublicKey`/Numbers), `FfdheGroup`, `HpkeContext`; PyCA `ec` (all 18 named curves `SECP192R1..521R1`, `SECP256K1`, `SECT*`, `BrainpoolP*`, `ECDSA`, `ECDH`, `EllipticCurvePrivateKey`/`PublicKey`), `Prehashed`, `encode_dss_signature`/`decode_dss_signature`; `Ed25519PrivateKey`/`448`, `X25519PrivateKey`/`448`; `Ristretto255`, `Bls12_381`, `Bn254`, `MuSig2`, `FrostThreshold`, `EcVrf` |
| **6** | [`std-crypto-pq-protocols-library.md`](std-crypto-pq-protocols-library.md) | `pq`, `rsa`, `dsa`, `padding`, `protocols` | PyCA `RSAPrivateKey`/`RSAPublicKey`/`RSAPrivateNumbers`/`RSAPublicNumbers`/`rsa_crt_*`/`rsa_recover_prime_factors`, `DSAParameters`/`DSAPrivateKey`/`DSAPublicKey`, `AsymmetricPadding` (`PKCS1v15`/`PSS`/`OAEP`/`MGF1`); NIST PQ `MlKem` (`512/768/1024`), `MlDsa` (`44/65/87`), `SlhDsa`, `FnDsa`, `X25519MlKem768`; Noise Protocol (`XX`/`IK`/`NK`), Signal Double Ratchet, TLS 1.3 (`Tls13Session`), `AgeFileVault` |
| **7** | [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md) | `x509`, `pki`, `serialization`, `pkcs12`, `pkcs7` | Complete PyCA `serialization` (`PEM`/`DER`/`OpenSSH`/`Raw`/`X962`/`SMIME`, `SSHCertificate*`, `pkcs12`, `pkcs7`), full `x509` (`Certificate*`, `CSR*`, `CRL*`, OID catalogs, `Name*`, 8 `GeneralName`s, 25+ extensions), CT SCTs, `x509.ocsp`, `x509.verification` (`Store`/`PolicyBuilder`/`ServerVerifier`/`ClientVerifier`), `X509PathValidationStateMachine` |
| **8** | [`std-crypto-zk-mpc-fhe-library.md`](std-crypto-zk-mpc-fhe-library.md) | `zk`, `mpc`, `fhe` | `PedersenCommitment`, `FiatShamirTranscript`, `SchnorrSigmaProof`, `BulletproofRangeProof`, `KzgCommitment`, `Groth16Verifier`, `PlonkCircuitBuilder`, `FriStarkProver`; `YaoGarbledCircuit`, `BaseObliviousTransfer`, `MpcThresholdSigner` (`mpc_threshold_sign_fsm`); `PaillierCipher`, `BfvContext`, `CkksContext`, `TfheBoolGate` |

## 2. Declarative `$pkg` Manifest & Prelude Registration

```vetra
$pkg: {
    $name: "std-crypto",
    $version: "2.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language, Security & Applied Cryptography Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-crypto-math-rng-library.md",
            "std-crypto-hash-kdf-library.md",
            "std-crypto-symmetric-library.md",
            "std-crypto-dh-ecc-library.md",
            "std-crypto-pq-protocols-library.md",
            "std-crypto-x509-pki-library.md",
            "std-crypto-zk-mpc-fhe-library.md"
        ]
    },

    $dependencies: {
        "std-memops":   "$default",
        "std-simd":     "$default",
        "std-linalg":   "$default",
        "std-advmath":  "$default",
        "std-numerics": "$default",
        "std-errors":   "$default",
        "std-io":       "$default",
        "std-fs":       "$default",
        "std-net":      "$default"
    },

    $features: {
        "default":   ["hw", "secure_mem", "math", "rng", "secrets", "hash", "mac", "kdf", "twofactor", "cipher", "fernet", "padding", "keywrap", "dh", "ecc", "rsa", "dsa", "pq", "x509", "serialization", "protocols"],
        "zk_mpc_he": ["zk", "mpc", "fhe"],
        "fips_only": ["sha2", "sha3", "aes_gcm", "ctr_drbg", "ecdsa_p256_p384", "rsa_pss_oaep", "ml_kem", "ml_dsa"]
    }
}

at $env:$path::$default <- "std.crypto" get .
at $env:$path::$default <- "std.crypto.math" get { "CtBigUint", "PrimeField", "NttPlan" }
at $env:$path::$default <- "std.crypto.rng" get { "OsCsprng", "CtrDrbgAes256", "ChaCha20Rng", "Secrets" }
at $env:$path::$default <- "std.crypto.hash" get { "Hash", "XOFHash", "SHA256", "SHA3_256", "Shake256Xof", "Blake3Hasher", "Hashlib", "MerkleTree" }
at $env:$path::$default <- "std.crypto.mac" get { "HMAC", "CMAC", "Poly1305", "Kmac128", "Kmac256" }
at $env:$path::$default <- "std.crypto.kdf" get { "PBKDF2HMAC", "Scrypt", "Argon2id", "HKDF", "KBKDFHMAC", "ConcatKDFHash", "X963KDF", "ShamirSecretShare" }
at $env:$path::$default <- "std.crypto.twofactor" get { "HOTP", "TOTP" }
at $env:$path::$default <- "std.crypto.fernet" get { "Fernet", "MultiFernet" }
at $env:$path::$default <- "std.crypto.cipher" get { "Cipher", "AESGCM", "AESGCMSIV", "AESOCB3", "AESSIV", "ChaCha20Poly1305", "XChaCha20Poly1305", "AesXts", "CiphertextEnvelope" }
at $env:$path::$default <- "std.crypto.dh" get { "DHParameters", "FfdheGroup", "X25519PrivateKey", "X448PrivateKey", "HpkeContext" }
at $env:$path::$default <- "std.crypto.ecc" get { "SECP256R1", "SECP384R1", "SECP256K1", "Ed25519PrivateKey", "Ed448PrivateKey", "Ristretto255", "Bls12_381", "FrostThreshold", "EcVrf" }
at $env:$path::$default <- "std.crypto.rsa" get { "RSAPrivateKey", "RSAPublicKey", "PSS", "OAEP", "MGF1" }
at $env:$path::$default <- "std.crypto.x509" get { "Certificate", "CertificateBuilder", "PolicyBuilder", "ServerVerifier", "OCSPRequestBuilder", "load_pem_x509_certificate" }
at $env:$path::$default <- "std.crypto.serialization" get { "Encoding", "PrivateFormat", "PublicFormat", "load_pem_private_key", "load_pkcs12", "PKCS7SignatureBuilder" }
at $env:$path::$default <- "std.crypto.pq" get { "MlKem", "MlDsa", "SlhDsa", "FnDsa", "X25519MlKem768" }
at $env:$path::$default <- "std.crypto.zk" get { "PedersenCommitment", "BulletproofRangeProof", "KzgCommitment", "Groth16Verifier", "FriStarkProver" }
```

---

# 2. HARDWARE INTRINSICS & CONSTANT-TIME LOCKED MEMORY VAULT (`hw`, `secure_mem`)

`$std::crypto` binds directly to CPU cryptographic instruction extensions and memory-locked `$tier1_secure_sram` / `mlock` pages:

```vetra
$struct: HardwareCryptoCaps {
    bool aes_ni;
    bool vaes_avx512;
    bool sha_ni;
    bool pclmulqdq_or_pmull;
    bool rdrand;
    bool rdseed;
    bool armv8_crypto_ce;

    $fn:"detect"() -> HardwareCryptoCaps;
}

# Locked zero-on-drop wrapper preventing paging to disk or compiler DCE removal ($secure_zero)
$class: "Zeroizing<T>" {
    $field: bool mlocked_in_ram;

    $fn:"new"(T secret_val) -> Zeroizing<T>;
    $fn:"borrow"($self_ref) -> &T;
    $fn:"borrow_mut"(&mut $self) -> &mut T;
    $fn:"zeroize_now"(&mut $self) -> void; # Emits non-elidable $secure_zero fence
}

$struct: SecretKey<const BYTES: u32> {
    Zeroizing<$buf[u8, BYTES]> inner;
}

# Constant-time primitives ($const_time: zero secret branches, zero secret array lookups)
$fn:"constant_time_compare"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;
$fn:"ct_select_u8"[$const_time](u8 mask_all_ones_or_zero, u8 if_one, u8 if_zero) -> u8;
$fn:"ct_conditional_copy"[$const_time](bool flag, &mut $buf[u8] dst, &$buf[u8] src) -> void;
$fn:"secure_random_bytes"(&mut $buf[u8] dest) -> Result[void, string]; # OS CSPRNG + RDSEED mix

# Backward-compatible top-level context handles (full suite in ::cipher & ::hash specs)
$struct: Aes256GcmContext {
    $buf[u8, 32]: key;
    $buf[u8, 12]: iv_nonce;

    $fn:"init"(&$buf[u8, 32] secret_key, &$buf[u8, 12] nonce) -> Aes256GcmContext;
    $fn:"encrypt"(&$buf[u8] plaintext, &$buf[u8] aad, &mut $buf[u8] ciphertext, &mut $buf[u8, 16] auth_tag) -> Result[void, string];
    $fn:"decrypt"(&$buf[u8] ciphertext, &$buf[u8] aad, &$buf[u8, 16] auth_tag, &mut $buf[u8] plaintext) -> Result[void, string];
}

$struct: ChaCha20Poly1305Context {
    $buf[u8, 32]: key;
    $buf[u8, 12]: nonce;

    $fn:"init"(&$buf[u8, 32] secret_key, &$buf[u8, 12] nonce) -> ChaCha20Poly1305Context;
    $fn:"seal"(&$buf[u8] plaintext, &$buf[u8] aad, &mut $buf[u8] ciphertext, &mut $buf[u8, 16] tag) -> Result[void, string];
    $fn:"open"(&$buf[u8] ciphertext, &$buf[u8] aad, &$buf[u8, 16] tag, &mut $buf[u8] plaintext) -> Result[void, string];
}

$struct: Sha256Digest { $buf[u8, 32]: bytes; $fn:"to_hex_string"() -> string; }
$class: "Sha256Hasher" {
    $fn:"new"() -> Sha256Hasher;
    $fn:"update"(&$buf[u8] data) -> void;
    $fn:"finalize"() -> Sha256Digest;
}
```

---

# 3. CIPHER SESSION LIFECYCLE (`$stmac`) & UNIFIED `$export`

- **Strict Invariant**: Every individual state inside `$stmac` MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_cipher_key_initialized { $id: 0; $name: "CIPHER_KEY_INITIALIZED"; }
$struct: $state_cipher_aad_processed   { $id: 1; $name: "CIPHER_AAD_PROCESSED"; }
$struct: $state_cipher_encrypting      { $id: 2; $name: "CIPHER_ENCRYPTING_PAYLOAD"; }
$struct: $state_cipher_tag_computed    { $id: 3; $name: "CIPHER_TAG_COMPUTED"; }
$struct: $state_cipher_keys_zeroed     { $id: 4; $name: "CIPHER_KEYS_SAFELY_ZEROED"; }

$stmac: ($name <- "crypto_cipher_session_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cipher_key_initialized;

    $transition: ($from <- &$state_cipher_key_initialized, $to <- &$state_cipher_aad_processed, $guard <- (aad_fed == true)) {
        $current_state <- &$state_cipher_aad_processed;
    }
    $transition: ($from <- &$state_cipher_aad_processed, $to <- &$state_cipher_encrypting, $guard <- (plaintext_stream_started == true)) {
        $current_state <- &$state_cipher_encrypting;
    }
    $transition: ($from <- &$state_cipher_encrypting, $to <- &$state_cipher_tag_computed, $guard <- (final_block_padded == true)) {
        $current_state <- &$state_cipher_tag_computed;
    }
    $transition: ($from <- &$state_cipher_tag_computed, $to <- &$state_cipher_keys_zeroed, $guard <- (session_destructed == true)) {
        $current_state <- &$state_cipher_keys_zeroed;
    }
}

$export: {
    HardwareCryptoCaps, Zeroizing, SecretKey, constant_time_compare,
    ct_select_u8, ct_conditional_copy, secure_random_bytes, bytes_eq, ConstantTime,
    _Reasons, UnsupportedAlgorithm, AlreadyFinalized, AlreadyUpdated, NotYetFinalized,
    InvalidTag, InvalidSignature, InternalError, InvalidKey, InvalidToken, InvalidUnwrap,
    X509VerificationError, CryptoError,
    Aes256GcmContext, ChaCha20Poly1305Context, Sha256Digest, Sha256Hasher,
    $state_cipher_key_initialized, $state_cipher_aad_processed, $state_cipher_encrypting,
    $state_cipher_tag_computed, $state_cipher_keys_zeroed, crypto_cipher_session_fsm,
    $std::crypto::math, $std::crypto::rng, $std::crypto::hash, $std::crypto::mac,
    $std::crypto::kdf, $std::crypto::twofactor, $std::crypto::cipher, $std::crypto::fernet,
    $std::crypto::dh, $std::crypto::ecc, $std::crypto::pq, $std::crypto::x509,
    $std::crypto::serialization, $std::crypto::protocols, $std::crypto::zk,
    $std::crypto::mpc, $std::crypto::fhe, Fips140SelfTestStatus,
    HsmPkcs11Session, Tpm2EnclaveQuote, $state_cipher_fips_kat_verified, $state_cipher_nonce_exhausted_fault
};
```

---

# 2B. PyCA `cryptography.exceptions` & `ConstantTime` PRIMITIVES (`E7001`–`E7011`)

```vetra
@error_band("E7040..E7069")
$enum: _Reasons {
    UNSUPPORTED_HASH, UNSUPPORTED_CIPHER, UNSUPPORTED_PADDING, UNSUPPORTED_MGF,
    UNSUPPORTED_PUBLIC_KEY_ALGORITHM, UNSUPPORTED_ELLIPTIC_CURVE, UNSUPPORTED_SERIALIZATION,
    UNSUPPORTED_X509, UNSUPPORTED_EXCHANGE_ALGORITHM, UNSUPPORTED_DIFFIE_HELLMAN, UNSUPPORTED_MAC
}

$struct: UnsupportedAlgorithm  { u32 code <- 7001u; str error_id <- "E7001"; _Reasons reason; str message; }
$struct: InvalidTag            { u32 code <- 7002u; str error_id <- "E7002"; str message; }
$struct: InvalidSignature      { u32 code <- 7003u; str error_id <- "E7003"; str message; }
$struct: InvalidToken          { u32 code <- 7004u; str error_id <- "E7004"; str message; }
$struct: InvalidKey            { u32 code <- 7005u; str error_id <- "E7005"; str message; }
$struct: InvalidUnwrap         { u32 code <- 7006u; str error_id <- "E7006"; str message; }
$struct: AlreadyFinalized      { u32 code <- 7007u; str error_id <- "E7007"; str message; }
$struct: AlreadyUpdated        { u32 code <- 7008u; str error_id <- "E7008"; str message; }
$struct: NotYetFinalized       { u32 code <- 7009u; str error_id <- "E7009"; str message; }
$struct: X509VerificationError { u32 code <- 7010u; str error_id <- "E7010"; str message; }
$struct: InternalError         { u32 code <- 7011u; str error_id <- "E7011"; str message; }
@error_band("E7020..E7039")
$enum: CryptoError { UnderlyingError, VerificationFailed }

$fn:"bytes_eq"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;

$cls: "ConstantTime" {
    $static $method: "bytes_eq"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;
}
```

---

# 4. PACKAGE-WIDE END-TO-END CRYPTOGRAPHIC EXAMPLES

## 1. Example 1 — Hybrid Post-Quantum `X25519MLKEM768` Key Exchange + `AES-256-GCM-SIV` Envelope
```vetra
at $env:$path::$default <- "std.crypto" get .

$var: (pq.HybridPk pk_bob, Zeroizing<pq.HybridSk> sk_bob) <-- pq.X25519MlKem768::keygen()?;
$var: (pq.HybridCt ct_kex, Zeroizing<$buf[u8, 32]> shared_alice) <-- pq.X25519MlKem768::encapsulate(&pk_bob)?;
$var: Zeroizing<$buf[u8, 32]> shared_bob <- pq.X25519MlKem768::decapsulate(sk_bob.borrow(), &ct_kex)?;
assert_true(constant_time_compare(shared_alice.borrow(), shared_bob.borrow()));

$var: cipher.CiphertextEnvelope env <- cipher.Aes256GcmSiv::seal_envelope(shared_alice.borrow(), b"msg-v2", b"top-secret")?;
```

## 2. Example 2 — `BLS12-381` Aggregate Signature + `ECVRF` Randomness Beacon
```vetra
at $env:$path::$default <- "std.crypto.ecc" get .

$var: BlsSig agg_sig <- Bls12_381::aggregate_signatures([&sig1, &sig2, &sig3])?;
assert_true(Bls12_381::verify_aggregate(&[pk1, pk2, pk3], &[msg1, msg2, msg3], &agg_sig));

$var: (VrfOutput beta, VrfProof pi) <-- EcVrf::prove(&vrf_sk, b"epoch-4096");
assert_true(EcVrf::verify(&vrf_pk, b"epoch-4096", &beta, &pi));
```

## 3. Example 3 — `Argon2id` Key Derivation + 3-of-5 Shamir Secret Recovery
```vetra
at $env:$path::$default <- "std.crypto.kdf" get .

$var: Zeroizing<$buf[u8, 32]> master_key <- Argon2::derive_key(b"passphrase", &salt_16, mem_kib <- 65536u, iters <- 3u, lanes <- 4u)?;
$var: $list<SecretShare> shares <- ShamirSecretShare::split(master_key.borrow(), threshold_k <- 3u, total_n <- 5u)?;
$var: Zeroizing<$buf[u8]> recovered <- ShamirSecretShare::combine(&shares[0..3])?;
```

## 4. Example 4 — Constant-Time `Bulletproof` Range Proof ($v \in [0, 2^{64})$)
```vetra
at $env:$path::$default <- "std.crypto.zk" get .

$var: (PedersenCommitment com, BulletproofRangeProof proof) <-- BulletproofRangeProof::prove_u64(amount <- 42500u64, &blinding, n_bits <- 64u)?;
assert_true(proof.verify(&com, 64u));
```

---

# 5. FIPS 140-3 POWER-ON SELF-TESTS (`KAT`), HSM PKCS#11 & TPM 2.0 ENCLAVE BINDINGS (`$std::crypto::enclave`)

## 1. Cryptographic Module Integrity & Hardware Security Module (`HSM` / `TPM 2.0`) Isolation
- **FIPS 140-3 Known-Answer Self-Tests (`Fips140SelfTestStatus`)**: Executes mandatory pre-operational Known-Answer Tests (`KAT`) over `AES-256-GCM`, `SHA-256`/`SHA-3`, `HMAC`, `CTR_DRBG`, `ECDSA P-256`, `ML-KEM-768`, and `ML-DSA-65` plus Pairwise Consistency Tests (`PCT`) upon key generation.
- **Non-Exportable Hardware Keys (`HsmPkcs11Session`, `Tpm2EnclaveQuote`)**: Performs signing and KEM decapsulation inside hardware enclaves (`TPM 2.0`, `PKCS#11`, `SGX`/`TDX`/`CCA`) where raw private key bytes never enter host DRAM.

```vetra
$struct: Fips140SelfTestStatus {
    bool sha2_sha3_kat_ok;
    bool aes_gcm_kat_ok;
    bool drbg_sp800_90a_kat_ok;
    bool ml_kem_mldsa_pct_ok;
    u64 verification_timestamp_ns;
}

$struct: $state_cipher_fips_kat_verified {
    $id: 5;
    $name: "CIPHER_FIPS_140_3_KAT_VERIFIED";
    Fips140SelfTestStatus kat_report;
}

$struct: $state_cipher_nonce_exhausted_fault {
    $id: 6;
    $name: "CIPHER_NONCE_LIMIT_EXHAUSTED_FAULT";
    u64 max_invocations_reached;
}

$class: "HsmPkcs11Session" {
    $fn:"open_slot"(string pkcs11_module_path, u32 slot_id, &Zeroizing<string> user_pin) -> Result[HsmPkcs11Session, string];
    $fn:"sign_with_resident_key"(&$self, string key_label, &$buf[u8] digest) -> Result[$buf[u8], string];
}

$class: "Tpm2EnclaveQuote" {
    $fn:"attest_pcr_bank"(u32 pcr_mask, &$buf[u8, 32] qualifying_nonce) -> Result[$buf[u8], string];
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR CATALOG, MEMORY LOCKING, THREAD-SAFETY, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto`)

## 1. Error Catalog & Exception Mapping (`E7001`–`E7011`)

| Code | Struct / Variant | Trigger Condition | Equivalent in Python / Rust / Java |
| :--- | :--- | :--- | :--- |
| **`E7001`** | `UnsupportedAlgorithm` | Requested cipher, hash, curve, KDF, or padding is unavailable in current build profile (e.g. `fips_only` rejects RC4/MD5/SHA-1 signing) | PyCA `UnsupportedAlgorithm`; Java `NoSuchAlgorithmException` |
| **`E7002`** | `InvalidTag` | AEAD authentication tag mismatch; plaintext buffer is zeroed before return | PyCA `InvalidTag`; Rust `aead::Error`; Java `AEADBadTagException` |
| **`E7003`** | `InvalidSignature` | Asymmetric signature verification failed (`RSA`, `ECDSA`, `EdDSA`, `ML-DSA`, `SLH-DSA`) | PyCA `InvalidSignature`; Java `SignatureException` |
| **`E7004`** | `InvalidToken` | Fernet token malformed, bad HMAC, or TTL expired | PyCA `InvalidToken` |
| **`E7005`** | `InvalidKey` | Malformed key bytes, wrong length, or failed curve point validation | PyCA `ValueError` / `InvalidKey`; Java `InvalidKeyException` |
| **`E7006`** | `InvalidUnwrap` | RFC 3394/5649 AES key unwrap integrity check failed | PyCA `InvalidUnwrap` |
| **`E7007`** | `AlreadyFinalized` | `update()` or `finalize()` called on an already-finalized streaming context | PyCA `AlreadyFinalized`; Rust compile-time move |
| **`E7008`** | `AlreadyUpdated` | `authenticate_additional_data()` called after `update()` on AEAD stream | PyCA `AlreadyUpdated` |
| **`E7009`** | `NotYetFinalized` | `tag` read before `finalize()` on AEAD encryptor | PyCA `NotYetFinalized` |
| **`E7010`** | `X509VerificationError` | Certificate chain, signature, hostname, or policy verification failed | PyCA `VerificationError`; Java `CertPathValidatorException` |
| **`E7011`** | `InternalError` | OS CSPRNG failure, `mlock` failure under strict policy, PKCS#11 driver fault, or FIPS KAT failure | PyCA `InternalError`; OpenSSL `ERR_get_error()` |

## 2. Ownership, Thread-Safety, Memory Locking & Complexity

| Type / Primitive | Ownership & Memory Tier | Thread-Safety | Complexity / Cost | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `HardwareCryptoCaps` | Stack value (`Copy`); probed once via `cpuid` / `getauxval` | `Send + Sync`; immutable snapshot | O(1) cached after first call | Also exposes `riscv_zk`, `sm3_sm4_ni` via `has_feature(str name)` |
| `Zeroizing<T>` | Owns `T` in `mlock`-ed `$tier1_secure_sram` or `$tier2_dram` (`MADV_DONTDUMP`); `$secure_zero` on `$drop` | `Send` if `T: Send`; `Sync` if `T: Sync`; `borrow_mut` requires `&mut` | `new`/`drop` O(sizeof(T)) | No `Copy`, no `Display`; `$repr` emits `Zeroizing(<redacted>)` |
| `SecretKey<BYTES>` | Fixed-size `Zeroizing<$buf[u8, BYTES]>` | `Send + Sync` (read-only borrow) | O(BYTES) on drop | Compile-time length checked |
| `Aes256GcmContext` / `ChaCha20Poly1305Context` | Owns expanded key schedule in locked memory; zeroed on `$drop` | `&self` for `encrypt`/`decrypt` with distinct nonces; **not** safe to reuse `(key, nonce)` | O(n) payload + O(1) key expansion | Prefer `AESGCM`/`ChaCha20Poly1305` in `::cipher` for new code |
| `Sha256Hasher` | Owns 104-byte compression state on stack | `&mut self` for `update` | O(n) | `finalize()` consumes or resets state |
| `HsmPkcs11Session` | Owns native PKCS#11 session handle; logs out & closes on `$drop` | Synchronized per session handle (`&mut self` or internal mutex) | IPC / USB / PCIe latency | Private key material never enters host DRAM |
| `Tpm2EnclaveQuote` | Stateless wrapper over `/dev/tpmrm0` or TBS handle | Thread-safe per command | ~5–50 ms hardware TPM round-trip | Attests PCR bank with 32-byte nonce |

## 3. Additional Core Vault APIs

```vetra
$fn:"fips_mode_enabled"() -> bool;
$fn:"fips_run_kat"() -> Result[Fips140SelfTestStatus, InternalError];
$fn:"ct_select_u64"[$const_time](u64 mask_all_ones_or_zero, u64 if_one, u64 if_zero) -> u64;
$fn:"secure_zero_slice"(&mut $buf[u8] target) -> void; # Non-elidable memory barrier + volatile wipe
```

## 4. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `constant_time_compare(a, b)` with `a.len() != b.len()` | Returns `false` immediately; length mismatch is public metadata, **contents** of same-length slices are compared in constant time |
| `constant_time_compare(&[], &[])` | Returns `true` |
| `Zeroizing::new(val)` when `RLIMIT_MEMLOCK` is exhausted | Under `fips_only` profile returns `Err(InternalError)`; under `default` profile emits `$warn` and falls back to unlocked DRAM with `MADV_DONTDUMP` + `$secure_zero` on `$drop` (`mlocked_in_ram == false`) |
| Calling `zeroize_now()` multiple times | Idempotent; subsequent `$drop` performs a second safe wipe |
| `fips_only` feature active | Attempting to instantiate `MD5`, `SHA1` (signing), `ARC4`, `Blowfish`, `CAST5`, `ECB`, or unauthenticated `CBC` returns `Err(UnsupportedAlgorithm { reason: UNSUPPORTED_CIPHER / UNSUPPORTED_HASH })` |
| `Aes256GcmContext::decrypt` with invalid tag | Zeroes `plaintext` output buffer before returning `Err` |
| `HsmPkcs11Session` token removed mid-session | Returns `Err` (`CKR_DEVICE_REMOVED`) and transitions session to closed; does not panic |

## 5. Cross-Language Equivalence Map

| Concept | Vetra (`$std::crypto`) | C (`OpenSSL 3` / `libsodium`) | C++ (`Botan` / `Crypto++`) | Python (`cryptography` / `secrets`) | Rust (`ring` / `zeroize` / `subtle`) | Java (`JCA` / `javax.crypto`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Locked zero-on-drop | `Zeroizing<T>` | `OPENSSL_cleanse` / `sodium_malloc` | `Botan::secure_vector<u8>` | `bytearray` (no mlock) | `zeroize::Zeroizing<T>` | `Arrays.fill` / `Destroyable` |
| Constant-time eq | `constant_time_compare` / `ConstantTime::bytes_eq` | `CRYPTO_memcmp` / `sodium_memcmp` | `Botan::constant_time_compare` | `hmac.compare_digest` / `constant_time.bytes_eq` | `subtle::ConstantTimeEq` | `MessageDigest.isEqual` |
| OS CSPRNG | `secure_random_bytes` | `RAND_bytes` / `randombytes_buf` | `System_RNG` | `os.urandom` / `secrets.token_bytes` | `getrandom::getrandom` | `SecureRandom.getInstanceStrong()` |
| CPU feature probe | `HardwareCryptoCaps::detect()` | `OPENSSL_ia32cap` | `CPUID::check` | N/A | `is_x86_feature_detected!` | `HotSpotIntrinsicCandidate` |
| FIPS self-test | `fips_run_kat()` | `EVP_default_properties_is_fips_enabled` | `self_tests()` | OpenSSL FIPS provider | FIPS validated module | `Provider` FIPS mode |

## 6. Platform Notes & Test / Benchmark Guidance

- **Linux**: `secure_random_bytes` uses `getrandom(2)` (no FD exhaustion); `Zeroizing<T>` uses `mlock(2)` + `madvise(MADV_DONTDUMP)` to exclude secrets from core dumps.
- **Windows**: uses `BCryptGenRandom(BCRYPT_USE_SYSTEM_PREFERRED_RNG)` and `VirtualLock`; `RtlSecureZeroMemory` semantics for `$secure_zero`.
- **macOS / BSD**: uses `SecRandomCopyBytes` / `arc4random_buf` and `mlock(2)`.
- **Testing & Benchmarking**:
  - Run FIPS 140-3 KATs and constant-time Dudect-style timing checks inside `$test` blocks; never use `==` on secret tags or keys.

```vetra
$test: "constant_time_compare_and_zeroizing" {
    $var: Zeroizing<$buf[u8, 32]> key <- Zeroizing::new([0xA5u8; 32]);
    $var: $buf[u8, 32] other <- [0xA5u8; 32];
    assert_true(constant_time_compare(key.borrow(), &other));
    key.zeroize_now();
    assert_false(constant_time_compare(key.borrow(), &other));
}

$bench: "aes256_gcm_1mib_throughput" {
    $var: $buf[u8, 32] k <- [0x11u8; 32];
    $var: $buf[u8, 12] n <- [0x22u8; 12];
    $var: Aes256GcmContext ctx <- Aes256GcmContext::init(&k, &n);
    $var: $buf[u8] pt <- [0u8; 1048576];
    $var: $buf[u8] ct <- [0u8; 1048576];
    $var: $buf[u8, 16] tag <- [0u8; 16];
    ctx.encrypt(&pt, b"", &mut ct, &mut tag)?;
}
```
