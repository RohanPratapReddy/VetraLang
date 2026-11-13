# STANDARD POST-QUANTUM, PKI/X.509 & SECURE CHANNEL PROTOCOLS ($std::crypto::pq, pki, protocols)

- **NOTE**: This specification defines **`$std::crypto::pq`**, **`$std::crypto::pki`**, and **`$std::crypto::protocols`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Covers Classical `RSA-OAEP` / `RSA-PSS` (with CRT fault verification), NIST **Post-Quantum Cryptography Standards** (`FIPS 203` **`MlKem`**, `FIPS 204` **`MlDsa`**, `FIPS 205` **`SlhDsa`** `SPHINCS+`, `FnDsa` `FALCON`, Hybrid **`X25519MlKem768`**), **ASN.1 DER/PEM & X.509 v3 PKI** (CSR, chain verification, OCSP/CT), **Noise Protocol Framework** (`XX`, `IK`, `NK`), **Signal X3DH + Double Ratchet**, **TLS 1.3** handshake FSM, and **`AgeFileVault`** encrypted archives.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. RSA & NIST POST-QUANTUM CRYPTOGRAPHY (`ML-KEM`, `ML-DSA`, `SLH-DSA`, `FN-DSA`) (`$std::crypto::pq`)

```vetra
$enum: MlKemLevel { MlKem512, MlKem768, MlKem1024 }
$enum: MlDsaLevel { MlDsa44, MlDsa65, MlDsa87 }
$enum: SlhDsaParam { Sha2_128s, Sha2_128f, Shake_256f }

$class: "MlKem" {
    # NIST FIPS 203 Module-Lattice Key Encapsulation (IND-CCA2)
    $fn:"keygen"(MlKemLevel level, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8]]), string]; # (ek, dk)
    $fn:"encapsulate"(MlKemLevel level, &$buf[u8] ek, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8, 32]]), string];
    $fn:"decapsulate"[$const_time](MlKemLevel level, &$buf[u8] dk, &$buf[u8] ciphertext) -> Result[Zeroizing[$buf[u8, 32]], string];
}

$class: "MlDsa" {
    # NIST FIPS 204 Module-Lattice Digital Signature (hedged & deterministic)
    $fn:"keygen"(MlDsaLevel level, &mut OsCsprng rng) -> Result[($buf[u8], Zeroizing[$buf[u8]]), string];
    $fn:"sign"(MlDsaLevel level, &$buf[u8] sk, &$buf[u8] msg, &$buf[u8] context) -> Result[$buf[u8], string];
    $fn:"verify"(MlDsaLevel level, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;
}

$class: "SlhDsa" {
    # NIST FIPS 205 Stateless Hash-Based Signatures
    $fn:"sign"(SlhDsaParam param, &$buf[u8] sk, &$buf[u8] msg) -> Result[$buf[u8], string];
    $fn:"verify"(SlhDsaParam param, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] sig) -> bool;
}

$struct: HybridPk { $buf[u8, 32]: x25519_pk; $buf[u8, 1184]: mlkem768_ek; }
$struct: HybridSk { Zeroizing[$buf[u8, 32]] x25519_sk; Zeroizing[$buf[u8, 2400]] mlkem768_dk; }
$struct: HybridCt { $buf[u8, 32]: x25519_ephem; $buf[u8, 1088]: mlkem768_ct; }

$class: "X25519MlKem768" {
    $fn:"keygen"() -> Result[(HybridPk, Zeroizing[HybridSk]), string];
    $fn:"encapsulate"(&HybridPk pk) -> Result[(HybridCt, Zeroizing[$buf[u8, 32]]), string];
    $fn:"decapsulate"(&HybridSk sk, &HybridCt ct) -> Result[Zeroizing[$buf[u8, 32]], string];
}

$class: "RsaPssOaep" {
    $fn:"sign_pss_sha256"(&$buf[u8] pkcs8_der, &$buf[u8] msg) -> Result[$buf[u8], string]; # Verifies signature after CRT to prevent Bellcore faults
    $fn:"verify_pss_sha256"(&$buf[u8] spki_der, &$buf[u8] msg, &$buf[u8] sig) -> bool;
    $fn:"encrypt_oaep_sha256"(&$buf[u8] spki_der, &$buf[u8] plaintext, &$buf[u8] label) -> Result[$buf[u8], string];
}
```

---

# 2. ASN.1 DER/PEM & X.509 v3 PKI (`$std::crypto::pki`)

```vetra
$struct: X509CertSpec {
    string common_name;
    $list<string> san_dns_names;
    $list<string> san_ip_addrs;
    bool is_ca;
    u32 validity_days;
}

$class: "X509CertTool" {
    $fn:"create_self_signed_ed25519"(X509CertSpec spec) -> Result[(string, Zeroizing[string]), string]; # (cert_pem, key_pem)
    $fn:"verify_chain"(string leaf_pem, $list<string> intermediates_pem, string trust_root_pem, string dns_hostname, u64 now_unix) -> Result[void, string];
    $fn:"verify_ocsp_staple"(&$buf[u8] ocsp_der, string issuer_pem, u64 now_unix) -> Result[void, string];
}
```

---

# 3. NOISE PROTOCOL, SIGNAL DOUBLE RATCHET & TLS 1.3 (`$std::crypto::protocols`)

```vetra
$enum: NoisePattern { XX_25519_ChaChaPoly_Sha256, IK_25519_ChaChaPoly_Sha256, NK_25519_AesGcm_Sha256 }

$class: "NoiseHandshake" {
    $fn:"initiator"(NoisePattern pattern, &$buf[u8] s_priv, &$buf[u8] rs_pub) -> NoiseHandshake;
    $fn:"responder"(NoisePattern pattern, &$buf[u8] s_priv) -> NoiseHandshake;
    $fn:"write_message"(&mut $self, &$buf[u8] payload) -> Result[$buf[u8], string];
    $fn:"read_message"(&mut $self, &$buf[u8] msg) -> Result[$buf[u8], string];
    $fn:"into_transport"($self) -> Result[(CipherState, CipherState), string]; # (send_cs, recv_cs)
}

# Signal Double Ratchet Forward & Post-Compromise Security FSM ($stmac)
$struct: $state_dr_init          { $buf[u8, 32]: root_key; }
$struct: $state_dr_send_ratchet  { u32 msg_num_ns; $buf[u8, 32]: send_chain_key; }
$struct: $state_dr_recv_ratchet  { u32 msg_num_nr; $buf[u8, 32]: recv_chain_key; u32 skipped_keys_cached; }
$struct: $state_dr_dh_step       { $buf[u8, 32]: peer_ephemeral_pk; }

$stmac: ($name <- "double_ratchet_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_dr_init, $struct:$state_dr_send_ratchet,
        $struct:$state_dr_recv_ratchet, $struct:$state_dr_dh_step
    ];
    $init: $struct:$state_dr_init;
    $transition: (from: $state_dr_init,         to: $state_dr_send_ratchet, on: x3dh_completed);
    $transition: (from: $state_dr_send_ratchet, to: $state_dr_dh_step,      on: new_peer_dh_key);
    $transition: (from: $state_dr_dh_step,      to: $state_dr_recv_ratchet, on: kdf_rk_updated);
    $transition: (from: $state_dr_recv_ratchet, to: $state_dr_send_ratchet, on: local_reply);
}

$class: "DoubleRatchetSession" {
    $fn:"init_alice_x3dh"(&$buf[u8, 32] shared_sk, &$buf[u8, 32] bob_ratchet_pk) -> DoubleRatchetSession;
    $fn:"ratchet_encrypt"(&mut $self, &$buf[u8] plaintext, &$buf[u8] ad) -> Result[$buf[u8], string];
    $fn:"ratchet_decrypt"(&mut $self, &$buf[u8] msg_wire, &$buf[u8] ad) -> Result[Zeroizing[$buf[u8]], string];
}

$class: "AgeFileVault" {
    $fn:"encrypt_to_recipients"(&$list<string> recipient_x25519_or_pq_pks, &$buf[u8] pt) -> Result[$buf[u8], string];
    $fn:"decrypt_with_identity"(&$buf[u8] identity_sk, &$buf[u8] ciphertext) -> Result[Zeroizing[$buf[u8]], string];
}

$test: "crypto_pq_mlkem_mldsa_smoke" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: ($buf[u8] ek, Zeroizing[$buf[u8]] dk) <-- MlKem::keygen(MlKemLevel::MlKem768, &mut rng)?;
    $var: ($buf[u8] ct, Zeroizing[$buf[u8, 32]] ss1) <-- MlKem::encapsulate(MlKemLevel::MlKem768, &ek, &mut rng)?;
    $var: Zeroizing[$buf[u8, 32]] ss2 <- MlKem::decapsulate(MlKemLevel::MlKem768, dk.borrow(), &ct)?;
    assert_true(constant_time_compare(ss1.borrow(), ss2.borrow()));
}
```

---

# 4. PQXDH / SPQR POST-QUANTUM RATCHET STATES & UNIFIED `$export` MANIFEST

```vetra
$struct: $state_dr_pq_kem_rekey {
    u32 pq_epoch;
    $buf[u8, 1088]: mlkem768_ratchet_ct;
}

$struct: $state_dr_tamper_rejected {
    u32 failed_message_num;
    string error_reason;
}

```

---

## 5. PyCA `RSA`, `DSA`, `AsymmetricPadding` (`PSS`/`OAEP`/`PKCS1v15`), `FN-DSA`, & `TLS 1.3` Session FSM

> Exhaustive PyCA `cryptography.hazmat.primitives.asymmetric.{rsa, dsa, padding, types}` surface alongside NIST FIPS 206 `FN-DSA` (`FALCON`) and `Tls13Session` (layered atop [`$std::ssl`](std-ssl-tls-library.md) and [`$std::openssl`](std-ssl-tls-library.md)). For complete X.509 certificates, CRLs, CSRs, OCSP, PKCS#12/PKCS#7, and RFC 5280 trust verification, see [`std-crypto-x509-pki-library.md`](std-crypto-x509-pki-library.md).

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

# ==========================================
# D. Post-Quantum FN-DSA (FALCON) & TLS 1.3 Protocol FSM
# ==========================================
$cls: "FnDsa" {
    $static $method: "keygen"(u32 security_bits) -> Result[(Vec[u8], Vec[u8]), InvalidKey];
    $static $method: "sign"[$const_time](&$buf[u8] sk, &$buf[u8] msg) -> Vec[u8];
    $static $method: "verify"(&$buf[u8] pk, &$buf[u8] msg, &$buf[u8] sig) -> Result[void, InvalidSignature];
}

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

$cls: "Tls13Session" {
    $static $method: "connect_with_verifier"(&ServerVerifier verifier, str hostname, bool enable_pq_hybrid <- true) -> Result[Tls13Session, X509VerificationError];
    $mtd:"encrypt_record"(&mut self, &$buf[u8] plaintext) -> Vec[u8];
    $mtd:"decrypt_record"(&mut self, &$buf[u8] ciphertext) -> Result[Vec[u8], InvalidTag];
    $mtd:"key_update"(&mut self) -> void;
}

$export: {
    MlKemLevel, MlDsaLevel, SlhDsaParam, MlKem, MlDsa, SlhDsa,
    HybridPk, HybridSk, HybridCt, X25519MlKem768, RsaPssOaep,
    X509CertSpec, X509CertTool, NoisePattern, NoiseHandshake,
    DoubleRatchetSession, AgeFileVault, double_ratchet_fsm,
    AsymmetricPadding, PKCS1v15, MGF1, PSS, OAEP, calculate_max_pss_salt_length,
    PrivateKeyTypes, PublicKeyTypes,
    RSAPublicNumbers, RSAPrivateNumbers, RSAPublicKey, RSAPrivateKey,
    rsa_generate_private_key, rsa_crt_iqmp, rsa_crt_dmp1, rsa_crt_dmq1,
    rsa_recover_prime_factors, rsa_recover_private_exponent,
    DSAParameterNumbers, DSAPublicNumbers, DSAPrivateNumbers, DSAParameters, DSAPublicKey, DSAPrivateKey,
    dsa_generate_parameters, dsa_generate_private_key,
    FnDsa, Tls13Session, crypto_tls13_fsm,
    $state_tls13_start, $state_tls13_client_hello, $state_tls13_server_verified,
    $state_tls13_connected, $state_tls13_closed,
    $state_dr_init, $state_dr_send_ratchet, $state_dr_recv_ratchet,
    $state_dr_dh_step, $state_dr_pq_kem_rekey, $state_dr_tamper_rejected
};
```

---

# 6. SUPPLEMENTAL REFERENCE: ERRORS, FIPS 203/204/205 SIZES, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto::pq`, `rsa`, `dsa`, `protocols`)

## 6.1 Error Taxonomy (`PqProtoError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `PqProtoError` -> `@error_band("E7490..E7509")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7490..E7509")
$enum: PqProtoError : u16 {
    InvalidParamSize      = 7490,   # ek/dk/ct/pk/sk/sig byte length mismatch for selected PQ level
    ContextTooLong        = 7491,   # ML-DSA / SLH-DSA context string > 255 bytes (FIPS 204/205 limit)
    ImplicitReject        = 7492,   # ML-KEM ciphertext failed FO re-encryption check (returns pseudorandom ss)
    RsaKeyTooSmall        = 7493,   # RSA key_size < 2048 or odd/even exponent < 65537 in default profile
    RsaFaultDetected      = 7494,   # RSA-CRT verification caught fault injection (Bellcore defense)
    NoiseStateError       = 7495,   # write_message / read_message called out of turn or post-handshake
    RatchetSkipExceeded   = 7496,   # Double Ratchet skipped-message-key gap > MAX_SKIP (default 1000)
    RatchetReplay         = 7497,   # Duplicate (dh_pk, msg_num) in Double Ratchet
    AgeNoMatchingIdentity = 7498    # None of the provided Age identities decrypted any stanza
}
```

## 6.2 NIST Post-Quantum Parameter Byte Sizes (Normative)

| Algorithm & Level | Public / Encap Key (B) | Secret / Decap Key (B) | Ciphertext / Signature (B) | Shared Secret (B) | Standard |
| :--- | :-: | :-: | :-: | :-: | :--- |
| `MlKem512` | 800 | 1632 | 768 | 32 | FIPS 203 |
| `MlKem768` | 1184 | 2400 | 1088 | 32 | FIPS 203 |
| `MlKem1024` | 1568 | 3168 | 1568 | 32 | FIPS 203 |
| `MlDsa44` | 1312 | 2560 | 2420 | — | FIPS 204 |
| `MlDsa65` | 1952 | 4032 | 3309 | — | FIPS 204 |
| `MlDsa87` | 2592 | 4896 | 4627 | — | FIPS 204 |
| `SlhDsa::Sha2_128s` / `128f` | 32 | 64 | 7856 / 17088 | — | FIPS 205 |
| `SlhDsa::Shake_256f` | 64 | 128 | 49856 | — | FIPS 205 |
| `FnDsa` (512 / 1024 bits) | 897 / 1793 | 1281 / 2305 | <= 666 / <= 1280 | — | FIPS 206 (draft) |

## 6.3 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Zeroization | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `MlKem` / `MlDsa` / `SlhDsa` / `FnDsa` | Stateless static ops; secret keys in `Zeroizing<$buf[u8]>` | `Send + Sync` | ML-KEM/DSA O(k²·N log N) via NTT; SLH-DSA O(h·2^(h/d)) hashes | AVX2/NEON NTT kernels selected at runtime |
| `RSAPrivateKey` / `DSAPrivateKey` | Locked CRT components (`p, q, dmp1, dmq1, iqmp`), zeroed on `$drop` | `&self` for `sign`/`decrypt` (blinding per call) | RSA-2048 sign ~1.2 ms, verify ~0.04 ms | `sign` always re-verifies CRT output against `public_key()` |
| `NoiseHandshake` | Owns symmetric chaining key `ck`, hash `h`, ephemeral keys; zeroed on `into_transport()` | `&mut self` | O(1) per handshake message | `into_transport` consumes handshake state |
| `DoubleRatchetSession` | Owns root key, chain keys, bounded skipped-key cache in locked memory | `&mut self` | O(1) per message + O(skipped) | Evicts oldest skipped keys past `MAX_SKIP` |
| `Tls13Session` | Owns traffic keys + stream cipher state; zeroed on `$drop` | `&mut self` for record encrypt/decrypt | O(len) | Supports `key_update()` without re-handshake |

## 6.4 Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `MlKem::decapsulate` with tampered `ciphertext` | Performs **implicit rejection** (FIPS 203 §7.3): returns pseudorandom `H(z ‖ ct)` in constant time; never leaks validity via timing or error |
| `MlDsa::sign` / `verify` with `context.len() > 255` | Returns `Err` (`ContextTooLong` / `false`) before signing or verifying |
| `RSAPrivateKey::decrypt` with PKCS#1 v1.5 (legacy) | Requires explicit `OAEP` for new protocols; `PKCS1v15` decryption uses constant-time Bleichenbacher countermeasure |
| `rsa_generate_private_key` with `key_size < 2048` | Rejected with `Err(InvalidKey)` unless `$unsafe_legacy` feature enabled |
| `NoiseHandshake::into_transport` called before handshake complete | Returns `Err` (`NoiseStateError`) |
| `DoubleRatchetSession::ratchet_decrypt` with out-of-order `msg_num` > `MAX_SKIP` | Returns `Err` (`RatchetSkipExceeded`) to prevent DoS memory exhaustion |

## 6.5 Cross-Language Equivalence Map

| Concept | Vetra (`$std::crypto::pq`, `rsa`, `protocols`) | C (`OpenSSL 3.5` / `liboqs`) | C++ (`Botan 3`) | Python (`cryptography` / `liboqs`) | Rust (`ml-kem` / `rsa` / `snow`) | Java (`JDK 24` / `BouncyCastle`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| ML-KEM (FIPS 203) | `MlKem` | `EVP_PKEY_ML_KEM_768` / `OQS_KEM` | `ML_KEM` | `oqs.KeyEncapsulation` | `ml_kem::MlKem768` | `KEM.getInstance("ML-KEM")` |
| ML-DSA (FIPS 204) | `MlDsa` | `EVP_PKEY_ML_DSA_65` / `OQS_SIG` | `ML_DSA` | `oqs.Signature` | `ml_dsa::MlDsa65` | `Signature.getInstance("ML-DSA")` |
| RSA-PSS / OAEP | `RSAPrivateKey`, `PSS`, `OAEP` | `EVP_PKEY_RSA` | `RSA_PrivateKey` | `asymmetric.rsa` / `padding` | `rsa::RsaPrivateKey` | `Cipher` (`OAEP`) / `Signature` (`RSASSA-PSS`) |
| Noise Protocol | `NoiseHandshake` | `noise-c` | `Noise` (3rd-party) | `noiseprotocol` | `snow::Builder` | `noise-java` |
| age encryption | `AgeFileVault` | `rage` (FFI) | N/A | `pyrage` | `age::Encryptor` | `age-java` |

## 6.6 Test & Benchmark Guidance

```vetra
$test: "mldsa65_sign_verify_and_context_limit" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: ($buf[u8] pk, Zeroizing[$buf[u8]] sk) <-- MlDsa::keygen(MlDsaLevel::MlDsa65, &mut rng)?;
    $var: $buf[u8] sig <- MlDsa::sign(MlDsaLevel::MlDsa65, sk.borrow(), b"attestation", b"vetra-v1")?;
    assert_true(MlDsa::verify(MlDsaLevel::MlDsa65, &pk, b"attestation", b"vetra-v1", &sig));
    assert_false(MlDsa::verify(MlDsaLevel::MlDsa65, &pk, b"attestation", b"wrong-ctx", &sig));
}

$bench: "x25519_mlkem768_hybrid_encapsulate" {
    $var: (HybridPk pk, Zeroizing[HybridSk] sk) <-- X25519MlKem768::keygen()?;
    $var: (HybridCt ct, Zeroizing[$buf[u8, 32]] ss) <-- X25519MlKem768::encapsulate(&pk)?;
    $var: Zeroizing[$buf[u8, 32]] _ <- X25519MlKem768::decapsulate(sk.borrow(), &ct)?;
}
```
