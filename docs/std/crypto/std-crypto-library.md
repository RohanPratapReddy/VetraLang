# CRYPTOGRAPHIC PRIMITIVES, INTRINSICS & SECURE VAULT PACKAGE ($std::crypto / pkg: std-crypto)

- **NOTE**: This specification defines the **`std-crypto` (`$std::crypto`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.crypto" get .` or `$import: $std::crypto;`).
- **NOTE**: **`std-crypto`** is structured as a modular **8-file Standard Library Package Collection** providing complete end-to-end parity with Python's **`cryptography` (PyCA)** and stdlib **`secrets`/`hashlib`/`hmac`** alongside constant-time hardware-accelerated (`AES-NI`, `VAES`, `SHA-NI`, `CLMUL`, `RDSEED`) cryptography, number-theoretic math & NIST CSPRNGs, SHA-2/SHA-3/XOF/BLAKE3/Poseidon hashes, KDFs & `HOTP`/`TOTP`, Fernet & AEAD/block/padding/keywrap modes, Diffie–Hellman / HPKE & Elliptic Curve Cryptography (all 18 named curves + Pairing & FROST), RSA/DSA & Post-Quantum (`ML-KEM`, `ML-DSA`, `SLH-DSA`, `FN-DSA`), full X.509 v3 PKI / OCSP / CT / Serialization (`PEM`/`DER`/`OpenSSH`/`PKCS12`/`PKCS7`), Noise/Double-Ratchet channels, and Zero-Knowledge Proofs/MPC/FHE. This umbrella file additionally absorbs the vault/utility surfaces of libsodium (`sodium_malloc`, `sodium_memzero`, `sodium_compare`, `sodium_pad`), Rust `zeroize`/`subtle`/`secrecy`, Go `crypto/subtle`, OpenSSL `CRYPTO_memcmp`/`OPENSSL_cleanse`/secure heap, Java `Destroyable`/`SecureRandom`/`KeyStore`/`Provider`, PKCS#11 (Cryptoki) and TPM 2.0.
- **NOTE (execution model)**: Vetra is Hyper-Async. Every function in this document carries one of three execution classes: **`COMPUTE`** (pure local arithmetic, never blocks, no gate: all constant-time primitives, hashing of in-memory buffers), **`ASYNC`** (returns `$handle[T]`, completes via `$intr` / `$intr_cycle`: anything that talks to an HSM, TPM, OS keyring, entropy device, or reads a far-tier buffer) and **`SYNC-GATE`** (only the minimal Vetra-internal gates). In this document the only SYNC-GATEs are (1) *constant-time zeroization* (`secure_zero_slice`, `Zeroizing::zeroize_now`, `$drop` wipe: a non-elidable wipe that must not be interleaved with other tasks touching the same pages) and (2) the *capability/ECC trap* raised when a locked-page or `$cap` check fails. Everything else that looks blocking (HSM login, TPM quote, `getrandom` on an unseeded early-boot kernel) is `ASYNC`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$const_time`, `$secure_zero`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (memory tiers)**: secrets live in `$tier1_secure_sram` (documented alias of the secure region of `$tier1_vram`, see [`containers-and-constants.md`](../../conventions/containers-and-constants.md)) when the platform provides it and otherwise in `mlock`-ed `$tier2_dram`. Large public inputs (message bodies, file digests) may live in `$tier3_cxl`, `$tier4_zram` or `$tier5_storage`; the `*_async` forms stream them in windows. Secrets are never placed on `$tier3_cxl`, `$tier4_zram` or `$tier5_storage` (compressed/persistent tiers could retain them): `Zeroizing::new` fails with `ERR_CRYPTO_TIER_FORBIDDEN` if asked to.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+-------------------------------------------------------------------------------------------------------------+
|  std-crypto Package ($default Scope -> Vault/Intrinsics + 7 Specialized Cryptographic Specs = 8 Files)      |
|                                                                                                             |
|  [std-crypto-library.md]                      Umbrella $pkg: "std-crypto", HardwareCryptoCaps, Zeroizing[T],|
|   │                                           PyCA exceptions, ConstantTime, Fernet, crypto_cipher_session  |
|   ├── std-crypto-primitives-library.md          ::math & ::rng (CtBigUint, F_p, NTT, DRBGs, Secrets)          |
|   ├── std-crypto-primitives-library.md          ::hash/::mac/::kdf/::twofactor (PyCA Hash/XOF, HMAC/CMAC, TOTP)|
|   ├── std-crypto-primitives-library.md         ::cipher/::fernet (Cipher/Modes/AEADs, Padding, KeyWrap, FPE) |
|   ├── std-crypto-primitives-library.md            ::dh & ::ecc (DH/ECDH/Curves/Ed25519/448/X25519/448/BLS/FROST)|
|   ├── std-crypto-advanced-schemes-library.md      ::pq/::rsa/::dsa/::protocols (RSA/DSA/Padding, ML-KEM/DSA,TLS)|
|   ├── std-crypto-secure-transport-library.md          ::x509/::pki/::serialization (PEM/DER/SSH/PKCS12/PKCS7/OCSP)  |
|   └── std-crypto-advanced-schemes-library.md        ::zk/::mpc/::fhe (Bulletproofs/KZG/Groth16/STARK, OT, BFV/TFHE)|
+-------------------------------------------------------------------------------------------------------------+
```

Related documents outside the package: socket TLS/DTLS in [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md); sockets and addresses in [`../net/std-net-library.md`](../net/std-net-library.md); the security engine (capabilities, sandboxing, memory-safety) in [`../../engines/security-and-cryptography.md`](../../engines/security-and-cryptography.md); the generic (non-secret) hashers in [`../core/std-hash-library.md`](../core/std-hash-library.md); the error registry in [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 1.1 Package File Collection Layout (`std-crypto`)

| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-crypto-library.md`](std-crypto-library.md) | Umbrella (`$std::crypto`), `hw`, `secure_mem`, `ct`, `exceptions`, `enclave` | `$pkg: "std-crypto"`, `HardwareCryptoCaps`, `Zeroizing[T]` / `SecretKey[N]` / `SecretBox` / `mlock`, `SecureAlloc` (guard pages), PyCA `UnsupportedAlgorithm` / `_Reasons` / `InvalidTag` / `InvalidSignature` / `InvalidToken` (`E7001..E7010`), `ConstantTime` (`bytes_eq`) + `Choice`/`CtOption`, `Fernet` / `MultiFernet`, FIPS 140-3 `KAT`, HSM `PKCS#11`, TPM `2.0`, OS key stores, `$stmac: crypto_cipher_session_fsm` |
| **2** | [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) | `math`, `rng`, `secrets` | `CtBigUint[LIMBS]` (Montgomery CIOS, Barrett, `pow_mod` ladder, Bernstein–Yang `divstep`), `PrimeField<P>`, `Fp2`/`Fp6`/`Fp12`, `Gf2mPoly`, `NttPlan`, `PrimeGen` (`generate_safe_prime`/`next_prime`/`gcd_ct`/`mod_exp_crt`); `OsCsprng`, NIST SP 800-90A `CtrDrbgAes256` / `HmacDrbgSha512`, `ChaCha20Rng`, SP 800-90B `EntropyHealthMonitor`, Python `Secrets` parity |
| **3** | [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) | `hash`, `mac`, `kdf`, `twofactor` | Complete PyCA `Hash` / `XOFHash` / `HashAlgorithm` (`SHA1`..`SHA512_256`, `SHA3_*`, `SHAKE128/256`, `BLAKE2b/s`, `SM3`, `MD5`), `Hashlib` (`file_digest`/`pbkdf2_hmac`), **`BLAKE3`**, `Poseidon2Hash`, `MerkleTree`; `HMAC`, `CMAC`, `Poly1305`, `Kmac128/256`, `GHASH`, `SipHash24`; `PBKDF2HMAC`, `Scrypt`, `Argon2id`, `HKDF`, `HKDFExpand`, `ConcatKDFHash`/`HMAC`, `KBKDFHMAC`/`CMAC`, `X963KDF`, `BcryptKdf`, `BalloonHash`, `ShamirSecretShare`; **`HOTP` & `TOTP`** |
| **4** | [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) | `cipher`, `fernet`, `padding`, `keywrap` | `Fernet`/`MultiFernet`, streaming PyCA `Cipher` / `CipherContext` / `AEADCipherContext`, algorithms (`AES`, `AES128`, `AES256`, `Camellia`, `ChaCha20`, `SM4`, `TripleDES`, decrepit `CAST5`/`SEED`/`Blowfish`/`ARC4`/`IDEA`), modes (`CBC`/`CTR`/`OFB`/`CFB`/`CFB8`/`GCM`/`XTS`/`ECB`), one-shot AEADs (`AESGCM`, `AESGCMSIV`, `AESOCB3`, `AESSIV`, `AESCCM`, `ChaCha20Poly1305`, `XChaCha20Poly1305`, `Ascon128a`), `PKCS7`/`ANSIX923`, `aes_key_wrap*`, `AesXts`, `FpeFf1`, `NonceGuard`, `CiphertextEnvelope` |
| **5** | [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md) | `dh`, `ecc`, `asymmetric::utils` | PyCA `dh` (`generate_parameters`/`DHParameters`/`DHPrivateKey`/`DHPublicKey`/Numbers), `FfdheGroup`, `HpkeContext`; PyCA `ec` (all 18 named curves `SECP192R1..521R1`, `SECP256K1`, `SECT*`, `BrainpoolP*`, `ECDSA`, `ECDH`, `EllipticCurvePrivateKey`/`PublicKey`), `Prehashed`, `encode_dss_signature`/`decode_dss_signature`; `Ed25519PrivateKey`/`448`, `X25519PrivateKey`/`448`; `Ristretto255`, `Bls12_381`, `Bn254`, `MuSig2`, `FrostThreshold`, `EcVrf` |
| **6** | [`std-crypto-advanced-schemes-library.md`](std-crypto-advanced-schemes-library.md) | `pq`, `rsa`, `dsa`, `padding`, `protocols` | PyCA `RSAPrivateKey`/`RSAPublicKey`/`RSAPrivateNumbers`/`RSAPublicNumbers`/`rsa_crt_*`/`rsa_recover_prime_factors`, `DSAParameters`/`DSAPrivateKey`/`DSAPublicKey`, `AsymmetricPadding` (`PKCS1v15`/`PSS`/`OAEP`/`MGF1`); NIST PQ `MlKem` (`512/768/1024`), `MlDsa` (`44/65/87`), `SlhDsa`, `FnDsa`, `X25519MlKem768`; Noise Protocol (`XX`/`IK`/`NK`), Signal Double Ratchet, TLS 1.3 (`Tls13Session`), `AgeFileVault` |
| **7** | [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md) | `x509`, `pki`, `serialization`, `pkcs12`, `pkcs7` | Complete PyCA `serialization` (`PEM`/`DER`/`OpenSSH`/`Raw`/`X962`/`SMIME`, `SSHCertificate*`, `pkcs12`, `pkcs7`), full `x509` (`Certificate*`, `CSR*`, `CRL*`, OID catalogs, `Name*`, 8 `GeneralName`s, 25+ extensions), CT SCTs, `x509.ocsp`, `x509.verification` (`Store`/`PolicyBuilder`/`ServerVerifier`/`ClientVerifier`), `X509PathValidationStateMachine` |
| **8** | [`std-crypto-advanced-schemes-library.md`](std-crypto-advanced-schemes-library.md) | `zk`, `mpc`, `fhe` | `PedersenCommitment`, `FiatShamirTranscript`, `SchnorrSigmaProof`, `BulletproofRangeProof`, `KzgCommitment`, `Groth16Verifier`, `PlonkCircuitBuilder`, `FriStarkProver`; `YaoGarbledCircuit`, `BaseObliviousTransfer`, `MpcThresholdSigner` (`mpc_threshold_sign_fsm`); `PaillierCipher`, `BfvContext`, `CkksContext`, `TfheBoolGate` |

## 1.2 Declarative `$pkg` Manifest & Prelude Registration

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
            "std-crypto-primitives-library.md",
            "std-crypto-primitives-library.md",
            "std-crypto-primitives-library.md",
            "std-crypto-primitives-library.md",
            "std-crypto-advanced-schemes-library.md",
            "std-crypto-secure-transport-library.md",
            "std-crypto-advanced-schemes-library.md"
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
        "default":   ["hw", "secure_mem", "ct", "math", "rng", "secrets", "hash", "mac", "kdf", "twofactor", "cipher", "fernet", "padding", "keywrap", "dh", "ecc", "rsa", "dsa", "pq", "x509", "serialization", "protocols"],
        "zk_mpc_he": ["zk", "mpc", "fhe"],
        "enclave":   ["pkcs11", "tpm2", "keystore", "tee_attest"],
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
at $env:$path::$default <- "std.crypto.enclave" get { "HsmPkcs11Session", "Tpm2Context", "KeyStore", "TeeEvidence" }
```

## 1.3 Crypto API design rules (apply to all 8 files)

| Rule | Statement |
| :--- | :--- |
| Secrets are typed | key material is `Zeroizing[...]` / `SecretKey[N]` / `SecretBox[T]`; public functions never return secrets as plain `$buf[u8]` |
| No `==` on secrets | the compiler lint `$lint_secret_eq` (error under `$release`) rejects `==`/`!=` where either operand is `Zeroizing`/`SecretKey` or carries the `$secret` taint; use `ConstantTime::bytes_eq` |
| Constant-time marking | `[$const_time]` functions have no secret-dependent branch, no secret-indexed load/store, no variable-latency instruction on secret operands (no `div` on x86-64 with secret divisor; `mul` allowed; on ARM64 `DIT` is set for the duration) |
| Fail closed | verification APIs return `Err(...)` or `false`, never a partial plaintext; AEAD `open` wipes the output buffer on failure |
| One-shot vs streaming | one-shot calls are `COMPUTE` on in-memory data; streaming contexts are mutating and single-owner; `*_async` forms stream from far tiers |
| Algorithm agility | algorithms are `$enum`/types, never strings, except in PyCA-compat shims (`Hashlib::new("sha256")`) which return `ERR_REASONS_UNSUPPORTED_HASH` on unknown names |
| Provider selection | a process-wide `CryptoProvider` picks backends (portable / hw / FIPS / HSM-backed); see 2.7 |

---

# 2. HARDWARE INTRINSICS, CONSTANT-TIME PRIMITIVES & LOCKED MEMORY VAULT (`hw`, `ct`, `secure_mem`)

`$std::crypto` binds directly to CPU cryptographic instruction extensions and memory-locked `$tier1_secure_sram` / `mlock` pages.

## 2.1 Hardware capability probing (`hw`)

```vetra
$struct: HardwareCryptoCaps {
    bool aes_ni;                 # x86 AESENC/AESDEC; ARM64 AESE/AESD (FEAT_AES)
    bool vaes_avx512;            # VAES + AVX-512 (4 blocks per instruction)
    bool vaes_avx2;              # VAES on 256-bit registers (Zen3+, Alder Lake)
    bool sha_ni;                 # x86 SHA-1/SHA-256 extensions; ARM64 FEAT_SHA1/SHA256
    bool sha512_hw;              # ARM64 FEAT_SHA512 / x86 SHA512 (Arrow Lake+)
    bool sha3_hw;                # ARM64 FEAT_SHA3 (EOR3/RAX1/XAR/BCAX)
    bool pclmulqdq_or_pmull;     # CLMUL for GHASH/POLYVAL/CRC
    bool vpclmulqdq;             # 256/512-bit carry-less multiply
    bool gfni;                   # GF(2^8) affine (SM4/AES S-box/Reed-Solomon)
    bool rdrand;
    bool rdseed;
    bool armv8_crypto_ce;        # ARMv8 Crypto Extensions summary bit
    bool arm_rndr;               # FEAT_RNG (RNDR/RNDRRS)
    bool arm_dit;                # FEAT_DIT: data-independent timing
    bool sm3_sm4_hw;             # ARM64 FEAT_SM3/FEAT_SM4, x86 SM3/SM4 (Arrow Lake+)
    bool riscv_zk;               # RISC-V Zk scalar crypto (Zkn/Zks)
    bool adx_bmi2;               # MULX/ADCX/ADOX for bignum
    bool cet_ibt_shstk;          # control-flow protection available

    $fn:"detect"() -> HardwareCryptoCaps;                                        # COMPUTE; cached after first call (cpuid / getauxval(AT_HWCAP*) / IsProcessorFeaturePresent)
    $fn:"has_feature"(&str name) -> bool;                                 # COMPUTE; names are the field names above plus "avx512ifma", "neon", "sve2_aes"
    $fn:"summary"() -> string;                                              # COMPUTE; e.g. "x86-64: aes_ni vaes_avx512 sha_ni vpclmulqdq gfni rdseed adx_bmi2"
}

$enum: CryptoBackend : u8 { PORTABLE = 0, X86_AESNI = 1, X86_VAES = 2, ARM64_CE = 3, GPU_OFFLOAD = 4, HSM = 5, FIPS_MODULE = 6 }

$fn:"selected_backend"(&str primitive) -> CryptoBackend;                         # COMPUTE; primitive e.g. "aes-gcm", "sha256", "x25519"
$fn:"force_backend"(&str primitive, CryptoBackend b) -> Result[$void, CryptoError];   # COMPUTE; test hook; ERR_CRYPTO_BACKEND_UNAVAILABLE if the CPU lacks it
```

Rules: backend choice never changes output bits (every backend must pass the same KATs); `PORTABLE` code is bit-sliced or table-free for AES so it is constant-time on every target; `GPU_OFFLOAD` is only used for public-data bulk hashing (SHA-2/BLAKE3/Merkle) on `$tier1_vram` and is *never* selected for secret-keyed primitives.

## 2.2 Zero-on-drop secret containers

```vetra
# Locked zero-on-drop wrapper preventing paging to disk or compiler DCE removal ($secure_zero)
$class: "Zeroizing[T]" {
    $field: bool mlocked_in_ram;

    $fn:"new"(T secret_val) -> Zeroizing[T];                       # COMPUTE; locks pages (mlock/VirtualLock); under default profile falls back with $warn, under fips_only returns/aborts per 2.9
    $fn:"try_new"(T secret_val) -> Result[Zeroizing[T], CryptoError];   # COMPUTE; ERR_CRYPTO_MLOCK_FAILED / ERR_CRYPTO_TIER_FORBIDDEN
    $fn:"borrow"() -> &T;
    $fn:"borrow_mut"() -> &mut T;
    $fn:"zeroize_now"() -> void;                          # SYNC-GATE (constant-time zeroization): non-elidable $secure_zero fence
    $fn:"into_inner_unlocked"() -> T;                          # explicit escape hatch, flagged by lint $lint_secret_escape
}

$struct: SecretKey[const BYTES: u32] {
    Zeroizing[$buf[u8, BYTES]] inner;
    $fn:"generate"() -> SecretKey[BYTES];                          # COMPUTE; OS CSPRNG
    $fn:"from_slice"(&$buf[u8] s) -> Result[SecretKey[BYTES], CryptoError];   # ERR_CRYPTO_INVALID_LENGTH
}

# Opaque secret holder: no Debug/Display/Serialize, only explicit exposure (Rust secrecy::SecretBox/ExposeSecret)
$class: "SecretBox[T]" {
    $fn:"new"(T v) -> SecretBox[T];
    $fn:"expose_secret"() -> &T;                              # grep-able call site; audited by $lint_secret_escape
    $fn:"expose_secret_mut"() -> &mut T;
}

# Marker trait: types whose $drop wipes owned memory (Rust ZeroizeOnDrop); derive with $derive(ZeroizeOnDrop)
$trait: Zeroize { $fn:"zeroize"() -> void; }              # SYNC-GATE
$trait: ZeroizeOnDrop { }

$fn:"secure_zero_slice"(&mut $buf[u8] target) -> void;             # SYNC-GATE; non-elidable memory barrier + volatile wipe (OPENSSL_cleanse / sodium_memzero / explicit_bzero / SecureZeroMemory / memset_s)
$fn:"secure_zero_array"[T](&mut $buf[T] target) -> void;           # SYNC-GATE; typed element wipe (e.g. limbs of CtBigUint)
```

Design notes: `Zeroizing[T]` is not `Clone` (copying a secret creates an unwiped copy); `clone_secret() -> Zeroizing[T]` is explicit and logs a `$trace` audit event. `$repr`/`$str` emit `Zeroizing(<redacted>)`; `$serde` derive on a field of `Zeroizing[T]` is a compile error unless `#[serde(expose_secret)]` is spelled 

> **PENDING CONVENTION (R2-F3-03)**: field-level opt-in attribute `#[serde(expose_secret)]` is Rust-style and not defined in conventions; proposed Vetra form `$@serialize(expose_secret)`.

> **PENDING CONVENTION (R2-F3-01)**: secret-taint lints (`$lint_secret_eq`, `$lint_secret_escape`), the `$ctgrind` taint harness, `$trap_cap`, `$cap_crypto_legacy` capability token and `assert_trap_cap` are proposed names (conventions define no lint/capability-token/trap-assert namespace); see gap log.

> **PENDING CONVENTION (R2-F3-02)**: `[$const_time]` is used as an existing attribute spelling in this file; its guarantees (no secret branches/indexing, DIT) are specified here and need ratification in conventions (`$secure_zero`/`$const_time` appear only in this package)..

## 2.3 Constant-time primitives (`ct`)

```vetra
$fn:"constant_time_compare"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;                       # COMPUTE
$fn:"ct_select_u8"[$const_time](u8 mask_all_ones_or_zero, u8 if_one, u8 if_zero) -> u8;
$fn:"ct_select_u64"[$const_time](u64 mask_all_ones_or_zero, u64 if_one, u64 if_zero) -> u64;
$fn:"ct_conditional_copy"[$const_time](bool flag, &mut $buf[u8] dst, &$buf[u8] src) -> void;
$fn:"ct_conditional_swap"[$const_time](bool flag, &mut $buf[u8] a, &mut $buf[u8] b) -> void;

# Go crypto/subtle + libsodium + Rust subtle
$fn:"ct_eq_u8"[$const_time](u8 x, u8 y) -> u8;                      # 1 if equal else 0 (ConstantTimeByteEq)
$fn:"ct_eq_i32"[$const_time](i32 x, i32 y) -> u8;                   # ConstantTimeEq
$fn:"ct_less_or_eq_i32"[$const_time](i32 x, i32 y) -> u8;           # ConstantTimeLessOrEq
$fn:"ct_is_zero"[$const_time](&$buf[u8] a) -> bool;                 # sodium_is_zero
$fn:"ct_compare"[$const_time](&$buf[u8] a, &$buf[u8] b) -> i8;      # sodium_compare: -1/0/1, little-endian numeric order, equal lengths required
$fn:"ct_increment_le"[$const_time](&mut $buf[u8] n) -> void;        # sodium_increment (nonce counters), wraps
$fn:"ct_add_le"[$const_time](&mut $buf[u8] a, &$buf[u8] b) -> void; # sodium_add
$fn:"ct_sub_le"[$const_time](&mut $buf[u8] a, &$buf[u8] b) -> void; # sodium_sub
$fn:"ct_xor_bytes"[$const_time](&mut $buf[u8] dst, &$buf[u8] a, &$buf[u8] b) -> usize;   # Go subtle.XORBytes; returns min(len)

# Choice / CtOption (Rust subtle): a secret-dependent boolean that cannot be branched on by accident
$struct: Choice { u8 v; $fn:"from_u8"[$const_time](u8 b) -> Choice; $fn:"unwrap_u8"() -> u8; $fn:"not"[$const_time]() -> Choice; $fn:"and"[$const_time](Choice o) -> Choice; $fn:"or"[$const_time](Choice o) -> Choice; }
$struct: CtOption[T] { T value; Choice is_some;
    $fn:"new"[$const_time](T v, Choice is_some) -> CtOption[T];
    $fn:"unwrap_or"[$const_time](T default) -> T;
    $fn:"into_option"() -> Option[T];          # declassifies: the branch happens here, outside the CT region
}
$trait: ConditionallySelectable { $fn:"conditional_select"[$const_time](&Self a, &Self b, Choice c) -> Self; $fn:"conditional_assign"[$const_time](&Self o, Choice c) -> void; }
$trait: ConstantTimeEq { $fn:"ct_eq"[$const_time](&Self o) -> Choice; }
$trait: ConstantTimeGreater { $fn:"ct_gt"[$const_time](&Self o) -> Choice; }
$trait: ConstantTimeLess { $fn:"ct_lt"[$const_time](&Self o) -> Choice; }

$fn:"bytes_eq"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;       # PyCA constant_time.bytes_eq
$cls: "ConstantTime" {
    $static $method: "bytes_eq"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;
}

# Declassification: the only sanctioned way to turn a secret-dependent value into a public one
$fn:"declassify"[T](T secret_derived) -> T;       # COMPUTE; emits a compiler-visible barrier and an audit tag; used after a verified MAC/signature check
```

Normative behaviour: `ct_*` operations on slices of different length return the *public* length-mismatch result without reading contents (length is metadata). The compiler must not turn a `[$const_time]` function into branches, `cmov` is allowed, `setcc`-then-branch is not; the register allocator is forbidden from spilling secret values to non-`$tier1_secure_sram` stack slots in such functions (they use a locked "secure stack" frame which is wiped at `$ret`). On ARM64 `PSTATE.DIT` is set on entry and restored on exit; on x86-64 the `DOITM` bit (Intel) is set when available. A `$test` hook `ct_verify` replays the function with two secret inputs under a dudect-style statistical timing harness and a `valgrind-memcheck`-style secret-taint check (`$ctgrind`) and fails on any secret-dependent branch/address.

## 2.4 Locked secure memory pages (`secure_mem`)

```vetra
# libsodium sodium_malloc / Windows VirtualLock + guard pages / Linux memfd_secret
$class: "SecureAlloc" {
    $fn:"alloc"(usize size, SecureAllocOpts opts <- SecureAllocOpts::default()) -> Result[SecureRegion, CryptoError];   # COMPUTE (page-table setup; no blocking)
}
$struct: SecureAllocOpts {
    bool guard_pages        <- true;   # PROT_NONE page before and after (sodium_malloc layout), canary word before the payload
    bool dont_dump          <- true;   # MADV_DONTDUMP / WER exclusion
    bool wipe_on_fork       <- true;   # MADV_WIPEONFORK: child sees zeros
    bool no_swap            <- true;   # mlock(2) / VirtualLock
    bool secret_mem_fd      <- false;  # Linux memfd_secret(2): pages removed from the kernel direct map
    bool seal_after_init    <- false;  # mseal(2)-style: mapping may not be remapped or unmapped by later syscalls
}
$class: "SecureRegion" {
    $fn:"as_slice"() -> &$buf[u8];
    $fn:"as_mut_slice"() -> &mut $buf[u8];
    $fn:"protect_noaccess"() -> void;      # sodium_mprotect_noaccess: PROT_NONE until needed
    $fn:"protect_readonly"() -> void;      # sodium_mprotect_readonly
    $fn:"protect_readwrite"() -> void;     # sodium_mprotect_readwrite
    $fn:"len"() -> usize;
}
```

`SecureRegion::$drop` verifies the canary (a modified canary means a buffer overrun happened: it raises the `$trap_cap` capability trap and aborts the process, as libsodium does), wipes the payload (SYNC-GATE), unlocks and unmaps. Accessing a `protect_noaccess` region without re-enabling it raises the page-fault trap (capability trap) rather than returning garbage. Tier mapping: `$tier1_secure_sram` when present (the hardware enforces no-swap, no-dump); otherwise `$tier2_dram` with the flags above. `RLIMIT_MEMLOCK` is checked up front; the per-process locked budget is available as `SecureAlloc::locked_bytes_available() -> usize`.

## 2.5 Randomness shortcuts, padding and constant-time codecs

```vetra
$fn:"secure_random_bytes"(&mut $buf[u8] dest) -> Result[$void, CryptoError];     # COMPUTE if the pool is seeded; the early-boot "wait for entropy" case is the ASYNC form below. OS CSPRNG + RDSEED mix
$fn:"secure_random_bytes_async"(&mut $buf[u8] dest) -> $handle[Result[$void, CryptoError]];   # ASYNC: completes when the kernel pool is initialised (getrandom blocking semantics, never busy-waits)
$fn:"random_u32_uniform"(u32 upper_bound) -> u32;                                 # libsodium randombytes_uniform / Java nextInt(bound): unbiased (rejection sampling), COMPUTE
$fn:"random_u64"() -> u64;
$fn:"random_bytes_deterministic"(&mut $buf[u8] dest, &SecretKey[32] seed) -> void;   # randombytes_buf_deterministic: ChaCha20 keystream for tests/derivations only

# ISO/IEC 7816-4 padding (sodium_pad / sodium_unpad): constant-time w.r.t. the unpadded length
$fn:"pad_iso7816"[$const_time](&mut $list[u8] buf, usize block_size) -> Result[usize, CryptoError];
$fn:"unpad_iso7816"[$const_time](&$buf[u8] padded, usize block_size) -> Result[usize, CryptoError];   # ERR_CRYPTO_INVALID_PADDING

# Constant-time hex / base64 (sodium_bin2hex, sodium_bin2base64 variants ORIGINAL/URLSAFE, with/without padding)
$fn:"ct_hex_encode"[$const_time](&$buf[u8] src, &mut $list[u8] dst) -> void;
$fn:"ct_hex_decode"[$const_time](&$buf[u8] src, &mut $list[u8] dst) -> Result[usize, CryptoError];
$fn:"ct_base64_encode"[$const_time](&$buf[u8] src, Base64Variant v, &mut $list[u8] dst) -> void;
$fn:"ct_base64_decode"[$const_time](&$buf[u8] src, Base64Variant v, &mut $list[u8] dst) -> Result[usize, CryptoError];
$enum: Base64Variant : u8 { ORIGINAL = 1, ORIGINAL_NO_PADDING = 3, URLSAFE = 5, URLSAFE_NO_PADDING = 7 }   # libsodium numeric values
```

## 2.6 Backward-compatible top-level context handles

```vetra
# Backward-compatible top-level context handles (full suite in ::cipher & ::hash specs)
$struct: Aes256GcmContext {
    $buf[u8, 32]: key;
    $buf[u8, 12]: iv_nonce;

    $fn:"init"(&$buf[u8, 32] secret_key, &$buf[u8, 12] nonce) -> Aes256GcmContext;
    $fn:"encrypt"(&$buf[u8] plaintext, &$buf[u8] aad, &mut $buf[u8] ciphertext, &mut $buf[u8, 16] auth_tag) -> Result[$void, CryptoError];    # COMPUTE
    $fn:"decrypt"(&$buf[u8] ciphertext, &$buf[u8] aad, &$buf[u8, 16] auth_tag, &mut $buf[u8] plaintext) -> Result[$void, CryptoError];     # COMPUTE; ERR_CRYPTO_VERIFICATION_FAILED, plaintext zeroed
    $fn:"encrypt_async"(&$buf[u8] plaintext_far, &$buf[u8] aad, &mut $buf[u8] ciphertext_far, &mut $buf[u8, 16] auth_tag) -> $handle[Result[$void, CryptoError]];   # ASYNC: far-tier bodies, 1 MiB windows
}

$struct: ChaCha20Poly1305Context {
    $buf[u8, 32]: key;
    $buf[u8, 12]: nonce;

    $fn:"init"(&$buf[u8, 32] secret_key, &$buf[u8, 12] nonce) -> ChaCha20Poly1305Context;
    $fn:"seal"(&$buf[u8] plaintext, &$buf[u8] aad, &mut $buf[u8] ciphertext, &mut $buf[u8, 16] tag) -> Result[$void, CryptoError];
    $fn:"open"(&$buf[u8] ciphertext, &$buf[u8] aad, &$buf[u8, 16] tag, &mut $buf[u8] plaintext) -> Result[$void, CryptoError];
}

$struct: Sha256Digest { $buf[u8, 32]: bytes; $fn:"to_hex_string"() -> string; }
$class: "Sha256Hasher" {
    $fn:"new"() -> Sha256Hasher;
    $fn:"update"(&$buf[u8] data) -> void;
    $fn:"finalize"() -> Sha256Digest;
}
```

## 2.7 Provider registry (`CryptoProvider`)

Models OpenSSL 3 providers (`OSSL_PROVIDER_load`, property queries `"fips=yes"`), Java `java.security.Provider`/`Security.addProvider` and Go's `GOFIPS140`. One process-wide registry maps algorithm names to implementations.

```vetra
$enum: ProviderKind : u8 { DEFAULT = 0, FIPS = 1, HW_ACCEL = 2, HSM = 3, LEGACY = 4 }    # LEGACY gates MD5/RC4/DES etc.; off by default

$struct: ProviderInfo { string name; ProviderKind kind; string version; bool self_tests_ok; }

$class: "CryptoProvider" {
    $static $fn:"list"() -> $list[ProviderInfo];                                              # COMPUTE
    $static $fn:"load"(ProviderKind k) -> Result[$void, CryptoError];                         # COMPUTE; LEGACY requires $cap_crypto_legacy; FIPS runs the KAT suite first (ASYNC variant below)
    $static $fn:"load_async"(ProviderKind k) -> $handle[Result[$void, CryptoError]];          # ASYNC: HSM provider performs a PKCS#11 handshake
    $static $fn:"set_default_properties"(&str query) -> Result[$void, CryptoError];           # OpenSSL-style property query "fips=yes,provider!=legacy"
    $static $fn:"is_fips"() -> bool;
}
```

## 2.8 Hash-and-sign entry points used by the umbrella

The umbrella re-exports the thin high-level helpers below (full APIs in the member files):

| Helper | Meaning | Defined in |
| :--- | :--- | :--- |
| `crypto::sha256(&$buf[u8]) -> Sha256Digest` | one-shot | `::hash` |
| `crypto::hmac_sha256(&$buf[u8] key, &$buf[u8] msg) -> $buf[u8, 32]` | one-shot MAC | `::mac` |
| `crypto::seal(&SecretKey[32], &$buf[u8] plaintext, &$buf[u8] aad) -> $list[u8]` | XChaCha20-Poly1305 with random 24-byte nonce prefix (libsodium `crypto_secretbox_easy`/AEAD) | `::cipher` |
| `crypto::open(&SecretKey[32], &$buf[u8] sealed, &$buf[u8] aad) -> Result[Zeroizing[$list[u8]], CryptoError]` | inverse | `::cipher` |
| `crypto::sign(&Ed25519PrivateKey, &$buf[u8]) -> $buf[u8, 64]` / `crypto::verify` | libsodium `crypto_sign_detached` | `::ecc` |
| `crypto::box_seal(&X25519PublicKey, &$buf[u8]) -> $list[u8]` | sealed box (`crypto_box_seal`): ephemeral X25519 + XSalsa20-Poly1305/XChaCha20 | `::dh` |
| `crypto::kx_client_session_keys` / `kx_server_session_keys` | libsodium `crypto_kx` | `::dh` |
| `crypto::secretstream_*` | libsodium `crypto_secretstream_xchacha20poly1305` chunked authenticated stream with rekeying and TAG_{MESSAGE,PUSH,REKEY,FINAL} | `::cipher` |
| `crypto::pwhash_str(&Zeroizing[string] pw) -> string` / `pwhash_verify` | libsodium `crypto_pwhash_str` (Argon2id, encoded `$argon2id$...`) | `::kdf` |
| `crypto::shorthash(&$buf[u8], &SecretKey[16]) -> u64` | SipHash-2-4 (`crypto_shorthash`) | `::mac` |
| `crypto::auth(&SecretKey[32], &$buf[u8]) -> $buf[u8, 32]` / `auth_verify` | HMAC-SHA-512-256 (`crypto_auth`) | `::mac` |

---

# 3. CIPHER SESSION LIFECYCLE (`$stmac`) & UNIFIED `$export`

- **Strict Invariant**: Every individual state inside `$stmac` MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_cipher_key_initialized { $id: 0; $name: "CIPHER_KEY_INITIALIZED"; }
$struct: $state_cipher_aad_processed   { $id: 1; $name: "CIPHER_AAD_PROCESSED"; }
$struct: $state_cipher_encrypting      { $id: 2; $name: "CIPHER_ENCRYPTING_PAYLOAD"; }
$struct: $state_cipher_tag_computed    { $id: 3; $name: "CIPHER_TAG_COMPUTED"; }
$struct: $state_cipher_keys_zeroed     { $id: 4; $name: "CIPHER_KEYS_SAFELY_ZEROED"; }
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
    # FIPS power-on gate: a session may only start after the module KATs passed
    $transition: ($from <- &$state_cipher_fips_kat_verified, $to <- &$state_cipher_key_initialized, $guard <- (kat_report_ok == true)) {
        $current_state <- &$state_cipher_key_initialized;
    }
    # AEAD invocation counter (2^32 random-nonce GCM limit, SP 800-38D 8.3) -> fault, then forced wipe
    $transition: ($from <- &$state_cipher_encrypting, $to <- &$state_cipher_nonce_exhausted_fault, $guard <- (invocations >= max_invocations)) {
        $current_state <- &$state_cipher_nonce_exhausted_fault;
    }
    $transition: ($from <- &$state_cipher_nonce_exhausted_fault, $to <- &$state_cipher_keys_zeroed, $guard <- (session_destructed == true)) {
        $current_state <- &$state_cipher_keys_zeroed;
    }
}
```

Illegal transitions (e.g. `encrypt` after `$state_cipher_keys_zeroed`) surface as `ERR_CRYPTO_BAD_STATE` (E7027).

**One authoritative `$export` block** (additional `$export` blocks live in the member files and are additive):

```vetra
$export: {
    HardwareCryptoCaps, CryptoBackend, selected_backend, force_backend,
    Zeroizing, SecretKey, SecretBox, Zeroize, ZeroizeOnDrop, secure_zero_slice, secure_zero_array,
    SecureAlloc, SecureAllocOpts, SecureRegion,
    constant_time_compare, ct_select_u8, ct_select_u64, ct_conditional_copy, ct_conditional_swap,
    ct_eq_u8, ct_eq_i32, ct_less_or_eq_i32, ct_is_zero, ct_compare, ct_increment_le, ct_add_le, ct_sub_le, ct_xor_bytes,
    Choice, CtOption, ConditionallySelectable, ConstantTimeEq, ConstantTimeGreater, ConstantTimeLess, declassify,
    secure_random_bytes, secure_random_bytes_async, random_u32_uniform, random_u64, random_bytes_deterministic,
    pad_iso7816, unpad_iso7816, ct_hex_encode, ct_hex_decode, ct_base64_encode, ct_base64_decode, Base64Variant,
    bytes_eq, ConstantTime,
    CryptoProvider, ProviderKind, ProviderInfo,
    _Reasons, UnsupportedAlgorithm, AlreadyFinalized, AlreadyUpdated, NotYetFinalized,
    InvalidTag, InvalidSignature, InternalError, InvalidKey, InvalidToken, InvalidUnwrap,
    X509VerificationError, CryptoError, CryptoEnclaveError,
    Aes256GcmContext, ChaCha20Poly1305Context, Sha256Digest, Sha256Hasher,
    $state_cipher_key_initialized, $state_cipher_aad_processed, $state_cipher_encrypting,
    $state_cipher_tag_computed, $state_cipher_keys_zeroed, crypto_cipher_session_fsm,
    $std::crypto::math, $std::crypto::rng, $std::crypto::hash, $std::crypto::mac,
    $std::crypto::kdf, $std::crypto::twofactor, $std::crypto::cipher, $std::crypto::fernet,
    $std::crypto::dh, $std::crypto::ecc, $std::crypto::pq, $std::crypto::x509,
    $std::crypto::serialization, $std::crypto::protocols, $std::crypto::zk,
    $std::crypto::mpc, $std::crypto::fhe, Fips140SelfTestStatus, fips_mode_enabled, fips_run_kat,
    HsmPkcs11Session, Pkcs11Module, Pkcs11SlotInfo, Pkcs11KeyHandle, Tpm2Context, Tpm2EnclaveQuote, KeyStore, KeyStoreEntry, TeeEvidence,
    $state_cipher_fips_kat_verified, $state_cipher_nonce_exhausted_fault
};
```

---

# 4. PyCA `cryptography.exceptions`, `CryptoError`, `CryptoEnclaveError` (`E7001`–`E7099`)

The eleven PyCA exception classes keep their legacy struct form (reserved legacy set `E7001`–`E7011`); `CryptoError` (`E7020..E7039`), `_Reasons` (`E7040..E7069`) and `CryptoEnclaveError` (`E7070..E7099`) are band enums.

```vetra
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

@error_band("E7040..E7069")
$enum: _Reasons : u16 {
    ERR_REASONS_UNSUPPORTED_HASH                 = 7040,
    ERR_REASONS_UNSUPPORTED_CIPHER               = 7041,
    ERR_REASONS_UNSUPPORTED_PADDING              = 7042,
    ERR_REASONS_UNSUPPORTED_MGF                  = 7043,
    ERR_REASONS_UNSUPPORTED_PUBLIC_KEY_ALGORITHM = 7044,
    ERR_REASONS_UNSUPPORTED_ELLIPTIC_CURVE       = 7045,
    ERR_REASONS_UNSUPPORTED_SERIALIZATION        = 7046,
    ERR_REASONS_UNSUPPORTED_X509                 = 7047,
    ERR_REASONS_UNSUPPORTED_EXCHANGE_ALGORITHM   = 7048,
    ERR_REASONS_UNSUPPORTED_DIFFIE_HELLMAN       = 7049,
    ERR_REASONS_UNSUPPORTED_MAC                  = 7050,
    ERR_REASONS_UNSUPPORTED_KDF                  = 7051,   # added: PyCA 44+ KDF probes (Argon2, Scrypt on LibreSSL)
    ERR_REASONS_UNSUPPORTED_AEAD_MODE            = 7052,   # added: AES-SIV/OCB3 absent from a FIPS provider
    ERR_REASONS_UNSUPPORTED_PQ_ALGORITHM         = 7053,   # added: ML-KEM/ML-DSA/SLH-DSA/FN-DSA parameter set absent
    ERR_REASONS_FIPS_REJECTED                    = 7054    # added: algorithm exists but fips_only profile forbids it
}

@error_band("E7020..E7039")
$enum: CryptoError : u16 {
    ERR_CRYPTO_UNDERLYING_ERROR       = 7020,   # wraps a lower-level OS/driver error (payload in the Diagnostic)
    ERR_CRYPTO_VERIFICATION_FAILED    = 7021,   # MAC/AEAD/signature mismatch (output wiped)
    ERR_CRYPTO_INVALID_LENGTH         = 7022,   # key/nonce/tag/IV length not accepted by the algorithm
    ERR_CRYPTO_MLOCK_FAILED           = 7023,   # RLIMIT_MEMLOCK exhausted / VirtualLock failed under strict policy
    ERR_CRYPTO_TIER_FORBIDDEN         = 7024,   # secret requested on $tier3_cxl / $tier4_zram / $tier5_storage
    ERR_CRYPTO_ENTROPY_FAILURE        = 7025,   # CSPRNG/health-test failure (SP 800-90B), RDSEED underflow after retry budget
    ERR_CRYPTO_BACKEND_UNAVAILABLE    = 7026,   # force_backend to a feature the CPU lacks
    ERR_CRYPTO_BAD_STATE              = 7027,   # $stmac transition illegal (use after finalize/zeroize)
    ERR_CRYPTO_INVALID_PADDING        = 7028,   # ISO 7816-4 / PKCS#7 padding malformed (uniform failure, no oracle)
    ERR_CRYPTO_INVALID_ENCODING       = 7029,   # ct_hex/base64 decode of non-alphabet character
    ERR_CRYPTO_FIPS_KAT_FAILED        = 7030,   # power-on or conditional self-test failed: module enters error state
    ERR_CRYPTO_FIPS_NOT_APPROVED      = 7031,   # non-approved algorithm requested under fips_only
    ERR_CRYPTO_NONCE_EXHAUSTED        = 7032,   # AEAD invocation counter limit reached
    ERR_CRYPTO_PROVIDER_NOT_FOUND     = 7033,   # CryptoProvider::load of an absent provider
    ERR_CRYPTO_CAPABILITY_DENIED      = 7034,   # missing $cap_crypto_* (e.g. legacy algorithms, key export)
    ERR_CRYPTO_CANARY_CORRUPTED       = 7035    # SecureRegion canary changed (buffer overflow detected)
}

@error_band("E7070..E7099")
$enum: CryptoEnclaveError : u16 {
    ERR_CRYPTO_ENCLAVE_MODULE_LOAD_FAILED    = 7070,   # PKCS#11 module dlopen / C_Initialize failure
    ERR_CRYPTO_ENCLAVE_NO_SLOT               = 7071,   # CKR_SLOT_ID_INVALID / no token present
    ERR_CRYPTO_ENCLAVE_TOKEN_REMOVED         = 7072,   # CKR_DEVICE_REMOVED / CKR_TOKEN_NOT_PRESENT mid-session
    ERR_CRYPTO_ENCLAVE_LOGIN_FAILED          = 7073,   # CKR_PIN_INCORRECT / CKR_PIN_LOCKED
    ERR_CRYPTO_ENCLAVE_KEY_NOT_FOUND         = 7074,   # C_FindObjects returned empty / TPM handle absent
    ERR_CRYPTO_ENCLAVE_KEY_NOT_USABLE        = 7075,   # CKA_SIGN false, policy not satisfied
    ERR_CRYPTO_ENCLAVE_MECHANISM_UNSUPPORTED = 7076,   # CKR_MECHANISM_INVALID / TPM2_RC_SCHEME
    ERR_CRYPTO_ENCLAVE_SESSION_CLOSED        = 7077,
    ERR_CRYPTO_ENCLAVE_TPM_RC                = 7078,   # TPM2 response code != success (payload: rc)
    ERR_CRYPTO_ENCLAVE_TPM_POLICY_FAILED     = 7079,   # TPM2_RC_POLICY_FAIL / PCR mismatch
    ERR_CRYPTO_ENCLAVE_TPM_LOCKOUT           = 7080,   # dictionary-attack lockout active
    ERR_CRYPTO_ENCLAVE_QUOTE_INVALID         = 7081,   # quote signature/nonce/PCR digest mismatch on verify
    ERR_CRYPTO_ENCLAVE_TEE_EVIDENCE_INVALID  = 7082,   # SGX/TDX/SEV-SNP/CCA evidence failed verification
    ERR_CRYPTO_ENCLAVE_KEYSTORE_LOCKED       = 7083,   # OS keyring locked / Keychain denied
    ERR_CRYPTO_ENCLAVE_KEYSTORE_NO_ENTRY     = 7084,
    ERR_CRYPTO_ENCLAVE_KEY_NOT_EXTRACTABLE   = 7085,   # CKA_EXTRACTABLE=false / non-exportable TPM key export attempt
    ERR_CRYPTO_ENCLAVE_DEVICE_BUSY           = 7086,   # TPM resource manager busy / HSM session limit reached
    ERR_CRYPTO_ENCLAVE_TIMEOUT               = 7087    # device did not answer within the configured deadline
}
```

---

# 5. PACKAGE-WIDE END-TO-END CRYPTOGRAPHIC EXAMPLES

## 5.1 Example 1 — Hybrid Post-Quantum `X25519MLKEM768` Key Exchange + `AES-256-GCM-SIV` Envelope
```vetra
at $env:$path::$default <- "std.crypto" get .

$var: (pq.HybridPk pk_bob, Zeroizing[pq.HybridSk] sk_bob) <-- pq.X25519MlKem768::keygen()?;
$var: (pq.HybridCt ct_kex, Zeroizing[$buf[u8, 32]] shared_alice) <-- pq.X25519MlKem768::encapsulate(&pk_bob)?;
$var: Zeroizing[$buf[u8, 32]] shared_bob <- pq.X25519MlKem768::decapsulate(sk_bob.borrow(), &ct_kex)?;
assert_true(constant_time_compare(shared_alice.borrow(), shared_bob.borrow()));

$var: cipher.CiphertextEnvelope env <- cipher.Aes256GcmSiv::seal_envelope(shared_alice.borrow(), b"msg-v2", b"top-secret")?;
```

## 5.2 Example 2 — `BLS12-381` Aggregate Signature + `ECVRF` Randomness Beacon
```vetra
at $env:$path::$default <- "std.crypto.ecc" get .

$var: BlsSig agg_sig <- Bls12_381::aggregate_signatures([&sig1, &sig2, &sig3])?;
assert_true(Bls12_381::verify_aggregate(&[pk1, pk2, pk3], &[msg1, msg2, msg3], &agg_sig));

$var: (VrfOutput beta, VrfProof pi) <-- EcVrf::prove(&vrf_sk, b"epoch-4096");
assert_true(EcVrf::verify(&vrf_pk, b"epoch-4096", &beta, &pi));
```

## 5.3 Example 3 — `Argon2id` Key Derivation + 3-of-5 Shamir Secret Recovery
```vetra
at $env:$path::$default <- "std.crypto.kdf" get .

$var: Zeroizing[$buf[u8, 32]] master_key <- Argon2::derive_key(b"passphrase", &salt_16, mem_kib <- 65536u, iters <- 3u, lanes <- 4u)?;
$var: $list[SecretShare] shares <- ShamirSecretShare::split(master_key.borrow(), threshold_k <- 3u, total_n <- 5u)?;
$var: Zeroizing[$buf[u8]] recovered <- ShamirSecretShare::combine(&shares[0..3])?;
```

## 5.4 Example 4 — Constant-Time `Bulletproof` Range Proof ($v \in [0, 2^{64})$)
```vetra
at $env:$path::$default <- "std.crypto.zk" get .

$var: (PedersenCommitment com, BulletproofRangeProof proof) <-- BulletproofRangeProof::prove_u64(amount <- 42500u64, &blinding, n_bits <- 64u)?;
assert_true(proof.verify(&com, 64u));
```

## 5.5 Example 5 — Guard-paged secret, constant-time token check, declassified after verification
```vetra
at $env:$path::$default <- "std.crypto" get .

$fn:"check_api_token"(&$buf[u8] presented, &SecureRegion stored_hash) -> Result[bool, CryptoError] {
    $var: Zeroizing[$buf[u8, 32]] h <- Zeroizing::try_new(hmac_sha256(b"tok-v1", presented))?;
    $var: bool ok <- ConstantTime::bytes_eq(h.borrow(), stored_hash.as_slice());   # no == on secrets
    h.zeroize_now();                                                               # SYNC-GATE
    $ret declassify(ok);                                                           # public after the CT region
}

$fn:"main"() -> Result[$void, CryptoError] {
    $var: SecureRegion region <- SecureAlloc::alloc(32, SecureAllocOpts { guard_pages <- true, seal_after_init <- true })?;
    secure_random_bytes(region.as_mut_slice())?;
    region.protect_readonly();                         # any write now raises the capability trap
    $ret Ok(());
}
```

## 5.6 Example 6 — Non-exportable signing key in an HSM, async end to end
```vetra
at $env:$path::$default <- "std.crypto.enclave" get .

$async $fn:"sign_release"(&$buf[u8] digest) -> Result[$buf[u8], CryptoEnclaveError] {
    $var: Pkcs11Module m <- $await Pkcs11Module::load("/usr/lib/softhsm/libsofthsm2.so")?;
    $var: HsmPkcs11Session s <- $await HsmPkcs11Session::open_slot_async(&m, 0u32, &pin)?;
    $var: $buf[u8] sig <- $await s.sign_with_resident_key_async("release-key", Pkcs11Mechanism::ECDSA_SHA256, digest)?;
    $await s.logout_async()?;
    $ret Ok(sig);
}
```

---

# 6. FIPS 140-3 SELF-TESTS (`KAT`), HSM PKCS#11, TPM 2.0, OS KEY STORES & TEE EVIDENCE (`$std::crypto::enclave`)

## 6.1 Cryptographic module integrity & FIPS 140-3 self-tests
- **FIPS 140-3 Known-Answer Self-Tests (`Fips140SelfTestStatus`)**: Executes mandatory pre-operational Known-Answer Tests (`KAT`) over `AES-256-GCM`, `SHA-256`/`SHA-3`, `HMAC`, `CTR_DRBG`, `ECDSA P-256`, `ML-KEM-768`, and `ML-DSA-65` plus Pairwise Consistency Tests (`PCT`) upon key generation. Per ISO 19790/IG 10.3.A the *integrity test* of the module image (HMAC-SHA-256 over the loaded code pages) runs first; a failure moves the module to the *error state* in which every service returns `ERR_CRYPTO_FIPS_KAT_FAILED`.
- **Conditional self-tests**: PCT (sign/verify or encaps/decaps round trip) on every generated asymmetric key; continuous RNG test (repeat-detection on consecutive outputs) and the SP 800-90B health tests on every entropy sample batch; manual key-entry test; software-load test.

```vetra
$struct: Fips140SelfTestStatus {
    bool integrity_hmac_ok;
    bool sha2_sha3_kat_ok;
    bool aes_gcm_kat_ok;
    bool hmac_kat_ok;
    bool drbg_sp800_90a_kat_ok;
    bool ecdsa_p256_kat_ok;
    bool ml_kem_mldsa_pct_ok;
    u64 verification_timestamp_ns;
}

$fn:"fips_mode_enabled"() -> bool;                                       # COMPUTE
$fn:"fips_run_kat"() -> $handle[Result[Fips140SelfTestStatus, CryptoError]];   # ASYNC (about 5-40 ms of compute off-thread; never blocks a scheduler worker). ERR_CRYPTO_FIPS_KAT_FAILED
$fn:"fips_service_indicator"() -> u8;                                    # COMPUTE; 1 if the last operation used an approved algorithm/key size (FIPS 140-3 service indicator, OpenSSL EVP_..._get_params "fips-indicator")
```

## 6.2 PKCS#11 / Cryptoki (`HsmPkcs11Session`)

Models PKCS#11 v3.0/3.1: modules (`C_GetFunctionList`), slots/tokens, sessions (`C_OpenSession`, RO/RW), login (`C_Login` USER/SO/CONTEXT_SPECIFIC), object search (`C_FindObjectsInit/FindObjects/Final`), attributes (`C_GetAttributeValue`), signing (`C_SignInit/Sign`, `C_VerifyInit`), decryption/encryption, key generation (`C_GenerateKey/C_GenerateKeyPair`), wrapping (`C_WrapKey/UnwrapKey`), derivation (`C_DeriveKey`) and RNG (`C_GenerateRandom`). Private-key attributes `CKA_SENSITIVE=true`, `CKA_EXTRACTABLE=false` are the defaults for keys generated through this API. **All operations are `ASYNC`** (USB/PCIe/network latency); each session handle serialises its commands (one in-flight command per session, as Cryptoki requires), additional sessions run concurrently up to the token's `ulMaxSessionCount`.

```vetra
$struct: Pkcs11SlotInfo { u32 slot_id; string description; string token_label; string manufacturer; string model; string serial; bool token_present; bool user_pin_initialized; u32 max_sessions; u32 session_count; u32 free_private_memory; }
$enum: Pkcs11Mechanism : u32 {
    RSA_PKCS = 0x1, RSA_PKCS_PSS = 0xD, RSA_PKCS_OAEP = 0x9, SHA256_RSA_PKCS = 0x40, SHA256_RSA_PKCS_PSS = 0x43,
    ECDSA = 0x1041, ECDSA_SHA256 = 0x1044, ECDSA_SHA384 = 0x1045, EDDSA = 0x1057,
    AES_GCM = 0x1087, AES_CBC_PAD = 0x1085, AES_KEY_WRAP = 0x2109, AES_KEY_GEN = 0x1080, EC_KEY_PAIR_GEN = 0x1040, ECDH1_DERIVE = 0x1050, SHA256_HMAC = 0x251
}   # CKM_* values (PKCS#11 v3.0)
$struct: Pkcs11KeyHandle { u64 object_handle; string label; $buf[u8] id; bool private; bool extractable; }

$class: "Pkcs11Module" {
    $static $fn:"load"(&str module_path) -> $handle[Result[Pkcs11Module, CryptoEnclaveError]];       # ASYNC (dlopen + C_Initialize); ERR_CRYPTO_ENCLAVE_MODULE_LOAD_FAILED
    $fn:"slots"(bool token_present_only <- true) -> $handle[Result[$list[Pkcs11SlotInfo], CryptoEnclaveError]];   # ASYNC (C_GetSlotList + C_GetTokenInfo)
    $fn:"mechanisms"(u32 slot_id) -> $handle[Result[$list[Pkcs11Mechanism], CryptoEnclaveError]];            # ASYNC (C_GetMechanismList)
    $fn:"finalize"() -> $handle[Result[$void, CryptoEnclaveError]];                              # ASYNC (C_Finalize)
}

$class: "HsmPkcs11Session" {
    $static $fn:"open_slot"(string pkcs11_module_path, u32 slot_id, &Zeroizing[string] user_pin) -> $handle[Result[HsmPkcs11Session, CryptoEnclaveError]];   # ASYNC (legacy one-call form)
    $static $fn:"open_slot_async"(&Pkcs11Module m, u32 slot_id, &Zeroizing[string] user_pin) -> $handle[Result[HsmPkcs11Session, CryptoEnclaveError]];       # ASYNC; ERR_CRYPTO_ENCLAVE_LOGIN_FAILED
    $fn:"find_key"(&str label) -> $handle[Result[Pkcs11KeyHandle, CryptoEnclaveError]];                       # ASYNC; ERR_CRYPTO_ENCLAVE_KEY_NOT_FOUND
    $fn:"sign_with_resident_key"(string key_label, &$buf[u8] digest) -> $handle[Result[$buf[u8], CryptoEnclaveError]];    # ASYNC (legacy form, mechanism chosen from key type)
    $fn:"sign_with_resident_key_async"(&str key_label, Pkcs11Mechanism mech, &$buf[u8] data) -> $handle[Result[$buf[u8], CryptoEnclaveError]];   # ASYNC; ERR_CRYPTO_ENCLAVE_KEY_NOT_USABLE
    $fn:"decrypt"(&Pkcs11KeyHandle k, Pkcs11Mechanism mech, &$buf[u8] ct) -> $handle[Result[Zeroizing[$buf[u8]], CryptoEnclaveError]];   # ASYNC
    $fn:"generate_keypair"(&str label, Pkcs11Mechanism gen_mech, &$buf[u8] params) -> $handle[Result[(Pkcs11KeyHandle, Pkcs11KeyHandle), CryptoEnclaveError]];   # ASYNC; private half non-extractable
    $fn:"wrap_key"(&Pkcs11KeyHandle wrapping, &Pkcs11KeyHandle target) -> $handle[Result[$buf[u8], CryptoEnclaveError]];   # ASYNC; ERR_CRYPTO_ENCLAVE_KEY_NOT_EXTRACTABLE unless CKA_EXTRACTABLE
    $fn:"derive_ecdh"(&Pkcs11KeyHandle priv, &$buf[u8] peer_public) -> $handle[Result[Pkcs11KeyHandle, CryptoEnclaveError]];   # ASYNC; derived key stays inside token
    $fn:"generate_random"(usize n) -> $handle[Result[$buf[u8], CryptoEnclaveError]];                          # ASYNC (C_GenerateRandom)
    $fn:"logout_async"() -> $handle[Result[$void, CryptoEnclaveError]];                                      # ASYNC
}
```

Token removed mid-session: every pending handle resolves with `ERR_CRYPTO_ENCLAVE_TOKEN_REMOVED` (`CKR_DEVICE_REMOVED`), the session transitions to closed; no panic. Using `fips_only`: only mechanisms flagged `CKF_...` FIPS-approved by the module are accepted.

## 6.3 TPM 2.0 (`Tpm2Context`, `Tpm2EnclaveQuote`)

Models the TCG TPM 2.0 library spec command set through `/dev/tpmrm0` (kernel resource manager), TBS (Windows) or a `swtpm` socket: `TPM2_GetRandom`, `TPM2_PCR_Read/Extend`, `TPM2_CreatePrimary`, `TPM2_Create`, `TPM2_Load`, `TPM2_Sign`, `TPM2_RSA_Decrypt`, `TPM2_Quote`, `TPM2_Certify`, `TPM2_Unseal`/seal via `Create` with `sensitive.data`, NV (`NV_DefineSpace/Write/Read`), policy sessions (`StartAuthSession`, `PolicyPCR`, `PolicyAuthorize`, `PolicyCommandCode`, `PolicyOR`), HMAC and parameter-encryption sessions (salted+bound, AES-CFB `sessionAttributes.encrypt`). All commands are `ASYNC` (about 5–50 ms hardware latency).

```vetra
$struct: Tpm2PcrSelection { u16 hash_alg; u32 pcr_mask; }       # TPM_ALG_SHA256 = 0x000B, SHA384 = 0x000C
$struct: Tpm2Quote { $buf[u8] attest; $buf[u8] signature; $buf[u8, 32] qualifying_nonce; $list[$buf[u8, 32]] pcr_digests; }

$class: "Tpm2Context" {
    $static $fn:"open"(&str device <- "/dev/tpmrm0") -> $handle[Result[Tpm2Context, CryptoEnclaveError]];
    $fn:"get_random"(usize n) -> $handle[Result[$buf[u8], CryptoEnclaveError]];
    $fn:"pcr_read"(&Tpm2PcrSelection sel) -> $handle[Result[$list[$buf[u8, 32]], CryptoEnclaveError]];
    $fn:"create_primary_ecc"(Hierarchy h <- Hierarchy::OWNER) -> $handle[Result[Tpm2KeyHandle, CryptoEnclaveError]];       # SRK-style P-256 primary, restricted decrypt
    $fn:"create_signing_key"(&Tpm2KeyHandle parent, &Tpm2Policy policy) -> $handle[Result[Tpm2KeyHandle, CryptoEnclaveError]];   # private area wrapped by parent; fixedTPM|fixedParent|sensitiveDataOrigin
    $fn:"sign"(&Tpm2KeyHandle k, &$buf[u8, 32] digest) -> $handle[Result[$buf[u8], CryptoEnclaveError]];
    $fn:"seal"(&Tpm2KeyHandle parent, &Zeroizing[$buf[u8]] secret, &Tpm2Policy policy) -> $handle[Result[$buf[u8], CryptoEnclaveError]];
    $fn:"unseal"(&Tpm2KeyHandle parent, &$buf[u8] blob) -> $handle[Result[Zeroizing[$buf[u8]], CryptoEnclaveError]];       # ERR_CRYPTO_ENCLAVE_TPM_POLICY_FAILED when PCRs differ
    $fn:"quote"(&Tpm2KeyHandle ak, &Tpm2PcrSelection sel, &$buf[u8, 32] qualifying_nonce) -> $handle[Result[Tpm2Quote, CryptoEnclaveError]];
    $fn:"nv_write"(u32 nv_index, &$buf[u8] data) -> $handle[Result[$void, CryptoEnclaveError]];
}

$class: "Tpm2EnclaveQuote" {
    $static $fn:"attest_pcr_bank"(u32 pcr_mask, &$buf[u8, 32] qualifying_nonce) -> $handle[Result[$buf[u8], CryptoEnclaveError]];      # ASYNC (legacy one-call form: opens tpmrm0, uses a transient AK)
    $static $fn:"verify_quote"(&Tpm2Quote q, &$buf[u8] ak_public, &$list[$buf[u8, 32]] expected_pcrs) -> Result[$void, CryptoEnclaveError];  # COMPUTE; ERR_CRYPTO_ENCLAVE_QUOTE_INVALID
}
$enum: Hierarchy : u8 { OWNER = 0, ENDORSEMENT = 1, PLATFORM = 2, NULL_H = 3 }
```

## 6.4 OS key stores (`KeyStore`, Java `KeyStore` / DPAPI / Keychain / Secret Service / kernel keyring)

```vetra
$enum: KeyStoreKind : u8 { LINUX_KEYRING = 0, SECRET_SERVICE = 1, MACOS_KEYCHAIN = 2, MACOS_SECURE_ENCLAVE = 3, WINDOWS_DPAPI = 4, WINDOWS_CNG_NCRYPT = 5, PKCS12_FILE = 6, ENCRYPTED_FILE_VAULT = 7 }
$struct: KeyStoreEntry { string alias; string kind; u64 created_ns; bool hardware_backed; }
$class: "KeyStore" {
    $static $fn:"open"(KeyStoreKind k, &str location) -> $handle[Result[KeyStore, CryptoEnclaveError]];       # ASYNC (may prompt / unlock)
    $fn:"put_secret"(&str alias, &Zeroizing[$buf[u8]] secret) -> $handle[Result[$void, CryptoEnclaveError]];
    $fn:"get_secret"(&str alias) -> $handle[Result[Zeroizing[$buf[u8]], CryptoEnclaveError]];            # ERR_CRYPTO_ENCLAVE_KEYSTORE_NO_ENTRY / _LOCKED
    $fn:"aliases"() -> $handle[Result[$list[KeyStoreEntry], CryptoEnclaveError]];
    $fn:"delete"(&str alias) -> $handle[Result[$void, CryptoEnclaveError]];
}
```
Linux backend: kernel keyring (`add_key`, `keyctl_read`, user/session/persistent keyrings) uses `KEY_SPEC_USER_KEYRING`, keys never swap; Secret Service via D-Bus; Windows DPAPI `CryptProtectData` (user/machine scope) and CNG `NCryptCreatePersistedKey` with `MS_PLATFORM_CRYPTO_PROVIDER` (TPM-backed); macOS `SecItemAdd` with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` and, for `MACOS_SECURE_ENCLAVE`, P-256 keys generated inside the Secure Enclave (non-exportable).

## 6.5 TEE attestation evidence (`TeeEvidence`)

Evidence formats are produced/verified for Intel SGX DCAP quotes, Intel TDX quotes, AMD SEV-SNP attestation reports (VCEK chain), and Arm CCA tokens (EAT/CWT). Hardware mechanics live in [`../../non-std/`](../../non-std/) (enclave docs); this library only parses and verifies the evidence.

```vetra
$enum: TeeKind : u8 { SGX = 0, TDX = 1, SEV_SNP = 2, ARM_CCA = 3 }
$struct: TeeEvidence { TeeKind kind; $buf[u8] raw; $buf[u8, 64] report_data; $buf[u8] measurement; $list[$buf[u8]] cert_chain; }
$fn:"tee_verify_evidence"(&TeeEvidence e, &$buf[u8, 64] expected_report_data, &$list[$buf[u8]] trust_anchors) -> $handle[Result[$void, CryptoEnclaveError]];   # ASYNC: fetches collateral (PCK CRLs/TCB info) if cache is cold; ERR_CRYPTO_ENCLAVE_TEE_EVIDENCE_INVALID
```

---

# 7. REFERENCE: ERROR CATALOG, THREAD-SAFETY, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto`)

## 7.1 Error Catalog & Exception Mapping (`E7001`–`E7099`)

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
| `E7020`–`E7035` | `CryptoError` | see enum in Section 4 (verification, length, mlock, tier, entropy, backend, state, padding, encoding, FIPS, nonce, provider, capability, canary) | `ring::error::Unspecified`; Java `GeneralSecurityException`; libsodium `-1` returns |
| `E7040`–`E7054` | `_Reasons` | `UnsupportedAlgorithm.reason` values (PyCA `_Reasons`) plus KDF/AEAD/PQ/FIPS | PyCA `_Reasons` |
| `E7070`–`E7087` | `CryptoEnclaveError` | PKCS#11 `CKR_*`, TPM `TPM2_RC_*`, key-store, TEE-evidence failures | PKCS#11 `CK_RV`; tpm2-tss `TSS2_RC`; Java `KeyStoreException` |

## 7.2 Ownership, Thread-Safety, Memory Locking & Complexity

| Type / Primitive | Ownership & Memory Tier | Thread-Safety | Complexity / Cost | Exec class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `HardwareCryptoCaps` | Stack value (`Copy`); probed once via `cpuid` / `getauxval` | `Send + Sync`; immutable snapshot | O(1) cached after first call | COMPUTE | Also exposes `riscv_zk`, `sm3_sm4_hw` via `has_feature(str name)` |
| `Zeroizing[T]` | Owns `T` in `mlock`-ed `$tier1_secure_sram` or `$tier2_dram` (`MADV_DONTDUMP`); `$secure_zero` on `$drop` | `Send` if `T: Send`; `Sync` if `T: Sync`; `borrow_mut` requires `&mut` | `new`/`drop` O(sizeof(T)) | COMPUTE; wipe = SYNC-GATE | No `Copy`, no `Display`; `$repr` emits `Zeroizing(<redacted>)` |
| `SecretKey[BYTES]` | Fixed-size `Zeroizing[$buf[u8, BYTES]]` | `Send + Sync` (read-only borrow) | O(BYTES) on drop | COMPUTE | Compile-time length checked |
| `SecretBox[T]` | like `Zeroizing[T]` plus no-format guarantee | same | O(1) | COMPUTE | `expose_secret` is lint-audited |
| `SecureRegion` | guard-paged, locked mapping | `Send`; not `Sync` (protection flags are per mapping) | mmap + 2 guard pages; page-aligned | COMPUTE; wipe SYNC-GATE | 3 pages minimum footprint (12 KiB at 4 KiB pages) |
| `Choice`, `CtOption[T]` | stack values | `Send + Sync` | O(1) | COMPUTE | converting to `bool` requires `declassify` |
| `Aes256GcmContext` / `ChaCha20Poly1305Context` | Owns expanded key schedule in locked memory; zeroed on `$drop` | read-only operations for `encrypt`/`decrypt` with distinct nonces; **not** safe to reuse `(key, nonce)` | O(n) payload + O(1) key expansion | COMPUTE (+ ASYNC `_async`) | Prefer `AESGCM`/`ChaCha20Poly1305` in `::cipher` for new code |
| `Sha256Hasher` | Owns 104-byte compression state on stack | mutating operations for `update` | O(n) | COMPUTE | `finalize()` consumes state |
| `Pkcs11Module` | Owns dlopen handle and `CK_FUNCTION_LIST` | `Send + Sync` (Cryptoki `CKF_OS_LOCKING_OK`) | load ~ms | ASYNC | one `C_Initialize` per process; refcounted |
| `HsmPkcs11Session` | Owns native PKCS#11 session handle; logs out & closes on `$drop` | one in-flight command per session (internal queue) | IPC / USB / PCIe latency (0.2–50 ms per op) | ASYNC | Private key material never enters host DRAM |
| `Tpm2Context` / `Tpm2EnclaveQuote` | Handle to `/dev/tpmrm0` or TBS | Thread-safe per command (resource manager serialises) | ~5–50 ms hardware TPM round-trip (ECC sign ~30 ms) | ASYNC | Attests PCR bank with 32-byte nonce |
| `KeyStore` | OS-owned secret storage | `Send + Sync` | OS-dependent | ASYNC | secrets returned as `Zeroizing` |

## 7.3 Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `constant_time_compare(a, b)` with `a.len() != b.len()` | Returns `false` immediately; length mismatch is public metadata, **contents** of same-length slices are compared in constant time |
| `constant_time_compare(&[], &[])` | Returns `true` |
| `Zeroizing::new(val)` when `RLIMIT_MEMLOCK` is exhausted | Under `fips_only` profile `try_new` returns `Err(ERR_CRYPTO_MLOCK_FAILED)` (`new` aborts); under `default` profile emits `$warn` and falls back to unlocked DRAM with `MADV_DONTDUMP` + `$secure_zero` on `$drop` (`mlocked_in_ram == false`) |
| Calling `zeroize_now()` multiple times | Idempotent; subsequent `$drop` performs a second safe wipe |
| `fips_only` feature active | Attempting to instantiate `MD5`, `SHA1` (signing), `ARC4`, `Blowfish`, `CAST5`, `ECB`, or unauthenticated `CBC` returns `Err(UnsupportedAlgorithm { reason: ERR_REASONS_FIPS_REJECTED })` |
| `Aes256GcmContext::decrypt` with invalid tag | Zeroes `plaintext` output buffer before returning `Err(ERR_CRYPTO_VERIFICATION_FAILED)` |
| `HsmPkcs11Session` token removed mid-session | Pending handles resolve `Err(ERR_CRYPTO_ENCLAVE_TOKEN_REMOVED)` (`CKR_DEVICE_REMOVED`) and the session transitions to closed; does not panic |
| `ct_increment_le` on all-`0xFF` | wraps to zero; callers using it as an AEAD counter must check `ERR_CRYPTO_NONCE_EXHAUSTED` themselves (the `NonceGuard` in `::cipher` does) |
| `random_u32_uniform(0)` / `(1)` | `0` returns `0` after debug assert; `1` returns `0` without consuming randomness |
| `secure_random_bytes` before the kernel pool is seeded | the sync form returns `ERR_CRYPTO_ENTROPY_FAILURE` (never weak bytes); use the `_async` form to wait |
| Fork with live `SecureRegion` | `wipe_on_fork` zeroes the child copy; the child must re-key |
| `SecureRegion` write while `protect_readonly` | capability/ECC trap (SYNC-GATE class) terminates the task with `ERR_CRYPTO_CAPABILITY_DENIED` diagnostics |

## 7.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::crypto`) | C (`OpenSSL 3` / `libsodium`) | C++ (`Botan` / `Crypto++`) | Python (`cryptography` / `secrets`) | Rust (`ring` / `zeroize` / `subtle`) | Java (`JCA` / `javax.crypto`) | Go (`crypto/*`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Locked zero-on-drop | `Zeroizing[T]` | `OPENSSL_cleanse` / `sodium_malloc` / `OPENSSL_secure_malloc` | `Botan::secure_vector<u8>` | `bytearray` (no mlock) | `zeroize::Zeroizing[T]` | `Arrays.fill` / `Destroyable` | none (GC) |
| Guard pages | `SecureAlloc`/`SecureRegion` | `sodium_malloc`/`sodium_mprotect_*` | `Botan::Locking_Allocator` | N/A | `memsec`/`secrets` crate | N/A | N/A |
| Constant-time eq | `constant_time_compare` / `ConstantTime::bytes_eq` | `CRYPTO_memcmp` / `sodium_memcmp` | `Botan::constant_time_compare` | `hmac.compare_digest` / `constant_time.bytes_eq` | `subtle::ConstantTimeEq` | `MessageDigest.isEqual` | `subtle.ConstantTimeCompare` |
| CT select/copy | `ct_select_*`, `ct_conditional_copy` | `constant_time_select` (OpenSSL internal) | `CT::Mask` | N/A | `ConditionallySelectable` | N/A | `subtle.ConstantTimeSelect`/`ConstantTimeCopy` |
| Numeric CT ops | `ct_compare`, `ct_add_le` | `sodium_compare`, `sodium_add` | `CT::Mask::is_lt` | N/A | `ConstantTimeGreater/Less` | N/A | `ConstantTimeLessOrEq` |
| OS CSPRNG | `secure_random_bytes` | `RAND_bytes` / `randombytes_buf` | `System_RNG` | `os.urandom` / `secrets.token_bytes` | `getrandom::getrandom` | `SecureRandom.getInstanceStrong()` | `crypto/rand.Read` |
| Unbiased bounded int | `random_u32_uniform` | `randombytes_uniform` | `RandomNumberGenerator::next_byte` loop | `secrets.randbelow` | `rand::Rng::gen_range` | `SecureRandom.nextInt(bound)` | `rand.Int` |
| CPU feature probe | `HardwareCryptoCaps::detect()` | `OPENSSL_ia32cap` / `sodium_runtime_has_*` | `CPUID::check` | N/A | `is_x86_feature_detected!` | `HotSpotIntrinsicCandidate` | `cpu.X86.HasAES` |
| FIPS self-test | `fips_run_kat()` | `EVP_default_properties_is_fips_enabled` / `OSSL_PROVIDER_self_test` | `self_tests()` | OpenSSL FIPS provider | FIPS validated module | `Provider` FIPS mode | `crypto/fips140` |
| Provider selection | `CryptoProvider` | `OSSL_PROVIDER_load` | `Botan::Algo_Registry` | `cryptography.hazmat.backends` | feature flags | `Security.addProvider` | `GODEBUG=fips140` |
| PKCS#11 | `HsmPkcs11Session` | `libp11`/`C_*` | `Botan::PKCS11` | `python-pkcs11` | `cryptoki` crate | `SunPKCS11` | `miekg/pkcs11` (3rd party) |
| TPM 2.0 | `Tpm2Context` | `tpm2-tss` / `tpm2-openssl` | `Botan::TPM2` | `tpm2-pytss` | `tss-esapi` crate | `TSS.Java` | `go-tpm` |
| Key store | `KeyStore` | `keyctl`/`libsecret` | N/A | `keyring` | `keyring` crate | `java.security.KeyStore` | `99designs/keyring` |
| Padding | `pad_iso7816` | `sodium_pad` | `Botan::PaddingMode` | `cryptography.hazmat.primitives.padding` | `block-padding` | `Cipher` `PKCS5Padding` | N/A |

Not provided (consciously): Python GIL-related `hmac` caching, OpenSSL `ENGINE` API (deprecated in 3.0 in favour of providers: `CryptoProvider`), Java `SecurityManager`-based provider signing, libsodium `sodium_init` (initialisation is implicit and thread-safe at first use), Windows CAPI (legacy; CNG only).

## 7.5 Platform Notes & Test / Benchmark Guidance

- **Linux**: `secure_random_bytes` uses `getrandom(2)` (no FD exhaustion); `Zeroizing[T]` uses `mlock(2)` + `madvise(MADV_DONTDUMP)` to exclude secrets from core dumps; `SecureAlloc` uses `memfd_secret(2)` when `secret_mem_fd` is set (kernel 5.14+) and `mseal(2)` (6.10+) for `seal_after_init`.
- **Windows**: uses `BCryptGenRandom(BCRYPT_USE_SYSTEM_PREFERRED_RNG)` and `VirtualLock`; `RtlSecureZeroMemory` semantics for `$secure_zero`; WER dump exclusion via `WerRegisterExcludedMemoryBlock`.
- **macOS / BSD**: uses `SecRandomCopyBytes` / `arc4random_buf` and `mlock(2)`; `memset_s` for wipe; FreeBSD `MADV_NOCORE`.
- **x86-64 / ARM64**: on x86-64 `rdrand`/`rdseed` are *mixed in* but never the sole source (SP 800-90C); on ARM64 `RNDRRS` likewise. DIT/DOITM discipline in 2.3.
- **Testing & Benchmarking**:
  - Run FIPS 140-3 KATs and constant-time Dudect-style timing checks inside `$test` blocks; never use `==` on secret tags or keys.

```vetra
$test: "constant_time_compare_and_zeroizing" {
    $var: Zeroizing[$buf[u8, 32]] key <- Zeroizing::new([0xA5u8; 32]);
    $var: $buf[u8, 32] other <- [0xA5u8; 32];
    assert_true(constant_time_compare(key.borrow(), &other));
    key.zeroize_now();
    assert_false(constant_time_compare(key.borrow(), &other));
}

$test: "sodium_compat_vectors" {
    $var: $buf[u8, 4] n <- [0xFFu8, 0xFFu8, 0xFFu8, 0xFFu8];
    ct_increment_le(&mut n);
    assert_true(ct_is_zero(&n));
    $var: $buf[u8, 4] a <- [1u8, 0u8, 0u8, 0u8];
    $var: $buf[u8, 4] b <- [2u8, 0u8, 0u8, 0u8];
    assert_true(ct_compare(&a, &b) == -1i8);
    assert_true(ct_eq_u8(7u8, 7u8) == 1u8);
}

$test: "iso7816_pad_roundtrip" {
    $var: $list[u8] buf <- $list[u8]::from_slice(b"abc");
    $var: usize padded <- pad_iso7816(&mut buf, 16u)?;
    assert_true(padded == 16u);
    assert_true(unpad_iso7816(&buf.as_slice(), 16u)? == 3u);
}

$test: "secure_region_guard_traps" {
    $var: SecureRegion r <- SecureAlloc::alloc(64, SecureAllocOpts::default())?;
    r.protect_readonly();
    assert_trap_cap($lambda: r.as_mut_slice()[0] <- 1u8);       # capability trap, not UB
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

$bench: "ct_compare_32b" {
    $var: $buf[u8, 32] a <- [0x5Au8; 32];
    $var: $buf[u8, 32] b <- [0x5Au8; 32];
    black_box(constant_time_compare(&a, &b));
}
```

## 7.6 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source idiom | Vetra |
| :--- | :--- |
| C `memset(key,0,n)` (may be elided) | `secure_zero_slice(&mut key)` |
| C `if (memcmp(tag, exp, 16) == 0)` | `ConstantTime::bytes_eq(&tag, &exp)` |
| C `sodium_malloc(n)` / `sodium_free` | `SecureAlloc::alloc(n)` / `$drop` |
| C `RAND_bytes(buf, n)` | `secure_random_bytes(&mut buf)?` |
| C++ `std::vector<uint8_t>` for keys | `Zeroizing[$list[u8]]` |
| Java `byte[] key; ... Arrays.fill(key,0)` | `SecretKey[N]` (auto-wipe) |
| Java `KeyStore.getInstance("PKCS12")` | `KeyStore::open(KeyStoreKind::PKCS12_FILE, path)` |
| Python `hmac.compare_digest(a,b)` | `ConstantTime::bytes_eq(&a, &b)` |
| Python `secrets.randbelow(n)` | `random_u32_uniform(n)` |
| Rust `Zeroizing[Vec[u8]]` | `Zeroizing[$list[u8]]` |
| Rust `subtle::Choice` | `Choice` |
| Rust `secrecy::SecretBox` | `SecretBox[T]` |

> **See also (design)**: the Vetra code sealing set [`../../platform/seal/1-overview-goals-and-threat-model.md`](../../platform/seal/1-overview-goals-and-threat-model.md) is a consumer of this package: it uses Ed25519 signatures, X25519 key agreement, HKDF-SHA256, XChaCha20-Poly1305, `KeyStore`/`Tpm2Context` key stores and the `CryptoError`/`CryptoEnclaveError` enums, and proposes a `$std::crypto::seal` module ([`../../platform/seal/2-cryptographic-design.md`](../../platform/seal/2-cryptographic-design.md) Section 11, R7-SEAL-13).
