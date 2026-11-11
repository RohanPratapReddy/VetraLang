# CRYPTOGRAPHIC PRIMITIVES, INTRINSICS & SECURE VAULT PACKAGE ($std::crypto / pkg: std-crypto)

- **NOTE**: This specification defines the **`std-crypto` (`$std::crypto`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.crypto" get .` or `$import: $std::crypto;`).
- **NOTE**: **`std-crypto`** is structured as a modular **7-file Standard Library Package Collection** covering constant-time hardware-accelerated (`AES-NI`, `VAES`, `SHA-NI`, `CLMUL`, `RDSEED`) cryptography, number-theoretic math & NIST CSPRNGs, SHA-2/SHA-3/XOF/BLAKE3/Poseidon hashes & KDFs, AEAD & disk/FPE ciphertext modes, Diffie–Hellman / HPKE & Elliptic Curve Cryptography (including Pairing & FROST), Post-Quantum Cryptography (`ML-KEM`, `ML-DSA`, `SLH-DSA`, `FN-DSA`), PKI/X.509/Noise/Double-Ratchet channels, and Zero-Knowledge Proofs/MPC/FHE.
- **NOTE**: Preserves full backward compatibility with core primitives (`Aes256GcmContext`, `ChaCha20Poly1305Context`, `Sha256Hasher`, `constant_time_compare`, `secure_random_bytes`, `crypto_cipher_session_fsm`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+-------------------------------------------------------------------------------------------------------------+
|  std-crypto Package ($default Scope -> Vault/Intrinsics + 6 Specialized Cryptographic Specs)                |
|                                                                                                             |
|  [std-crypto-library.md]                      Umbrella $pkg: "std-crypto", HardwareCryptoCaps, Zeroizing<T>,|
|   │                                           $const_time/$secure_zero, crypto_cipher_session_fsm, $export  |
|   ├── std-crypto-math-rng-library.md          ::math & ::rng (CtBigUint, F_p/F_p^k/F_2^m, NTT, CSPRNG/DRBG) |
|   ├── std-crypto-hash-kdf-library.md          ::hash/::mac/::kdf (SHA2/SHA3/SHAKE/BLAKE3/Poseidon, Argon2id)|
|   ├── std-crypto-symmetric-library.md         ::cipher (AES-GCM-SIV, XChaCha20, Ascon, XTS, FPE, Envelope)  |
|   ├── std-crypto-dh-ecc-library.md            ::dh & ::ecc (FFDHE/X25519/HPKE, Ed25519/Ristretto/BLS/FROST) |
|   ├── std-crypto-pq-protocols-library.md      ::pq/::pki/::protocols (ML-KEM/ML-DSA, X.509, Noise, Ratchet) |
|   └── std-crypto-zk-mpc-fhe-library.md        ::zk/::mpc/::fhe (Bulletproofs/KZG/STARK, OT/MPC, Paillier/HE)|
+-------------------------------------------------------------------------------------------------------------+
```

## 1. Package File Collection Layout (`std-crypto`)

| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-crypto-library.md`](std-crypto-library.md) | Umbrella (`$std::crypto`), `hw`, `secure_mem` | `$pkg: "std-crypto"`, `HardwareCryptoCaps`, `Zeroizing<T>` / `SecretKey<N>` / `mlock`, `$const_time` (`constant_time_compare`, `ct_select_u8`, `Base64`/`Bech32`), backward-compatible top-level AEAD/SHA/RNG exports, `$stmac: crypto_cipher_session_fsm`, `$export`, 4 examples |
| **2** | [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md) | `math`, `rng` | `CtBigUint<LIMBS>` (Montgomery CIOS, Barrett, `pow_mod` ladder, Bernstein–Yang `divstep`), `PrimeField<P>`, `Fp2`/`Fp6`/`Fp12`, `Gf2mPoly`, `NttPlan`, `BailliePswPrimality`, Tonelli–Shanks; `OsCsprng`, NIST SP 800-90A `CtrDrbgAes256` / `HmacDrbgSha512`, `ChaCha20Rng`, SP 800-90B `EntropyHealthMonitor`, Lemire unbiased sampling & `FisherYatesShuffle` |
| **3** | [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md) | `hash`, `mac`, `kdf` | `SHA-2` (`224/256/384/512/512-256`), `SHA-3` / `Keccak256`, XOFs (`SHAKE128/256`, `cSHAKE`, `KangarooTwelve`), `BLAKE2b/s`, SIMD Merkle **`BLAKE3`**, ZK `Poseidon2` / `MiMC`, `MerkleTree` proofs; `HMAC`, `KMAC`, `Poly1305`, `GHASH`, `AesCmac`, `SipHash24`; `HKDF`, `PBKDF2`, `scrypt`, `Argon2id`, `bcrypt`, `BalloonHash`, `ShamirSecretShare` |
| **4** | [`std-crypto-symmetric-library.md`](std-crypto-symmetric-library.md) | `cipher` | AEAD (`Aes128Gcm`, `Aes256Gcm`, `Aes256GcmSiv`, `ChaCha20Poly1305`, `XChaCha20Poly1305`, `Aes256Ccm`, `Ascon128a`), Ciphertext Modes (`AesCtr`, `AesCbc` constant-time PKCS#7, `AesXts` IEEE 1619 disk encryption, `AesKeyWrap` KW/KWP, `FpeFf1` format-preserving), Stream (`ChaCha20`, `XSalsa20`), `NonceGuard`, `CiphertextEnvelope`, `symmetric_key_rotation_fsm` |
| **5** | [`std-crypto-dh-ecc-library.md`](std-crypto-dh-ecc-library.md) | `dh`, `ecc` | Classical `FfdheGroup` (`2048`/`3072`/`4096`), `ECDH` (`X25519`, `X448`, `P-256`, `P-384`, `secp256k1`), `GroupDh`, `HpkeContext` (RFC 9180); Weierstrass/Montgomery/Edwards/`Ristretto255` & Pairing Curves (`Bls12_381`, `Bn254` Optimal Ate + Pippenger MSM), Hash-to-Curve (`RFC 9380`), `Ecdsa` (RFC 6979), `Ed25519Signer`, `SchnorrBip340`, `MuSig2`, `FrostThreshold`, `BlsAggregateSig`, `EcVrf` |
| **6** | [`std-crypto-pq-protocols-library.md`](std-crypto-pq-protocols-library.md) | `pq`, `pki`, `protocols` | Classical `RsaOaep`/`RsaPss` (CRT check), NIST Post-Quantum `MlKem` (`512`/`768`/`1024`), `MlDsa` (`44`/`65`/`87`), `SlhDsa` (`SPHINCS+`), `FnDsa` (`FALCON`), Hybrid `X25519MlKem768`; `Asn1DerCodec`, `X509CertBuilder` / `X509ChainVerifier` (OCSP/CT); **Noise Protocol** (`XX`/`IK`/`NK`), **Signal X3DH + Double Ratchet** (`double_ratchet_fsm`), **TLS 1.3** (`crypto_tls13_fsm`), `AgeFileVault` |
| **7** | [`std-crypto-zk-mpc-fhe-library.md`](std-crypto-zk-mpc-fhe-library.md) | `zk`, `mpc`, `fhe` | `PedersenCommitment`, `FiatShamirTranscript`, `SchnorrSigmaProof`, `BulletproofRangeProof`, `KzgCommitment`, `Groth16Verifier`, `PlonkCircuitBuilder`, `FriStarkProver`; Yao Garbled Circuits & `BaseObliviousTransfer`, `MpcThresholdSigner` (`mpc_threshold_sign_fsm`); `PaillierCipher`, `BfvContext`, `CkksContext`, `TfheBoolGate` |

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
            "std-crypto-zk-mpc-fhe-library.md"
        ]
    },

    $dependencies: {
        "std-memops":   "$default",
        "std-simd":     "$default",
        "std-linalg":   "$default",
        "std-advmath":  "$default",
        "std-numerics": "$default",
        "std-io":       "$default",
        "std-fs":       "$default",
        "std-net":      "$default"
    },

    $features: {
        "default":   ["hw", "secure_mem", "math", "rng", "hash", "mac", "kdf", "cipher", "dh", "ecc", "pq", "pki", "protocols"],
        "zk_mpc_he": ["zk", "mpc", "fhe"],
        "fips_only": ["sha2", "sha3", "aes_gcm", "ctr_drbg", "ecdsa_p256_p384", "ml_kem", "ml_dsa"]
    }
}

at $env:$path::$default <- "std.crypto" get .
at $env:$path::$default <- "std.crypto.math" get { "CtBigUint", "PrimeField", "NttPlan" }
at $env:$path::$default <- "std.crypto.rng" get { "OsCsprng", "CtrDrbgAes256", "ChaCha20Rng" }
at $env:$path::$default <- "std.crypto.hash" get { "Sha256Hasher", "Sha3_256Hasher", "Blake3Hasher", "Shake256Xof", "MerkleTree" }
at $env:$path::$default <- "std.crypto.kdf" get { "Hkdf", "Argon2", "ShamirSecretShare" }
at $env:$path::$default <- "std.crypto.cipher" get { "Aes256GcmContext", "Aes256GcmSiv", "ChaCha20Poly1305Context", "XChaCha20Poly1305", "AesXts", "CiphertextEnvelope" }
at $env:$path::$default <- "std.crypto.dh" get { "FfdheGroup", "X25519", "X448", "HpkeContext" }
at $env:$path::$default <- "std.crypto.ecc" get { "Ed25519Signer", "Ecdsa", "Ristretto255", "Bls12_381", "FrostThreshold", "EcVrf" }
at $env:$path::$default <- "std.crypto.pq" get { "MlKem", "MlDsa", "SlhDsa", "X25519MlKem768" }
at $env:$path::$default <- "std.crypto.zk" get { "PedersenCommitment", "BulletproofRangeProof", "KzgCommitment", "FriStarkProver" }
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
$fn:"secure_random_bytes"(&mut $buf[u8] dest) -> Result<void, string>; # OS CSPRNG + RDSEED mix

# Backward-compatible top-level context handles (full suite in ::cipher & ::hash specs)
$struct: Aes256GcmContext {
    $buf[u8, 32]: key;
    $buf[u8, 12]: iv_nonce;

    $fn:"init"(&$buf[u8, 32] secret_key, &$buf[u8, 12] nonce) -> Aes256GcmContext;
    $fn:"encrypt"(&$buf[u8] plaintext, &$buf[u8] aad, &mut $buf[u8] ciphertext, &mut $buf[u8, 16] auth_tag) -> Result<void, string>;
    $fn:"decrypt"(&$buf[u8] ciphertext, &$buf[u8] aad, &$buf[u8, 16] auth_tag, &mut $buf[u8] plaintext) -> Result<void, string>;
}

$struct: ChaCha20Poly1305Context {
    $buf[u8, 32]: key;
    $buf[u8, 12]: nonce;

    $fn:"init"(&$buf[u8, 32] secret_key, &$buf[u8, 12] nonce) -> ChaCha20Poly1305Context;
    $fn:"seal"(&$buf[u8] plaintext, &$buf[u8] aad, &mut $buf[u8] ciphertext, &mut $buf[u8, 16] tag) -> Result<void, string>;
    $fn:"open"(&$buf[u8] ciphertext, &$buf[u8] aad, &$buf[u8, 16] tag, &mut $buf[u8] plaintext) -> Result<void, string>;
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
    ct_select_u8, ct_conditional_copy, secure_random_bytes, Aes256GcmContext,
    ChaCha20Poly1305Context, Sha256Digest, Sha256Hasher, $state_cipher_key_initialized,
    $state_cipher_aad_processed, $state_cipher_encrypting, $state_cipher_tag_computed, $state_cipher_keys_zeroed,
    crypto_cipher_session_fsm, $std::crypto::math, $std::crypto::rng, $std::crypto::hash,
    $std::crypto::mac, $std::crypto::kdf, $std::crypto::cipher, $std::crypto::dh,
    $std::crypto::ecc, $std::crypto::pq, $std::crypto::pki, $std::crypto::protocols,
    $std::crypto::zk, $std::crypto::mpc, $std::crypto::fhe, Fips140SelfTestStatus,
    HsmPkcs11Session, Tpm2EnclaveQuote, $state_cipher_fips_kat_verified, $state_cipher_nonce_exhausted_fault
};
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
    $fn:"open_slot"(string pkcs11_module_path, u32 slot_id, &Zeroizing<string> user_pin) -> Result<HsmPkcs11Session, string>;
    $fn:"sign_with_resident_key"(&$self, string key_label, &$buf[u8] digest) -> Result<$buf[u8], string>;
}

$class: "Tpm2EnclaveQuote" {
    $fn:"attest_pcr_bank"(u32 pcr_mask, &$buf[u8, 32] qualifying_nonce) -> Result<$buf[u8], string>;
}
```
