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
    $fn:"keygen"(MlKemLevel level, &mut OsCsprng rng) -> Result<($buf[u8], Zeroizing<$buf[u8]>), string>; # (ek, dk)
    $fn:"encapsulate"(MlKemLevel level, &$buf[u8] ek, &mut OsCsprng rng) -> Result<($buf[u8], Zeroizing<$buf[u8, 32]>), string>;
    $fn:"decapsulate"[$const_time](MlKemLevel level, &$buf[u8] dk, &$buf[u8] ciphertext) -> Result<Zeroizing<$buf[u8, 32]>, string>;
}

$class: "MlDsa" {
    # NIST FIPS 204 Module-Lattice Digital Signature (hedged & deterministic)
    $fn:"keygen"(MlDsaLevel level, &mut OsCsprng rng) -> Result<($buf[u8], Zeroizing<$buf[u8]>), string>;
    $fn:"sign"(MlDsaLevel level, &$buf[u8] sk, &$buf[u8] msg, &$buf[u8] context) -> Result<$buf[u8], string>;
    $fn:"verify"(MlDsaLevel level, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;
}

$class: "SlhDsa" {
    # NIST FIPS 205 Stateless Hash-Based Signatures
    $fn:"sign"(SlhDsaParam param, &$buf[u8] sk, &$buf[u8] msg) -> Result<$buf[u8], string>;
    $fn:"verify"(SlhDsaParam param, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] sig) -> bool;
}

$struct: HybridPk { $buf[u8, 32]: x25519_pk; $buf[u8, 1184]: mlkem768_ek; }
$struct: HybridSk { Zeroizing<$buf[u8, 32]> x25519_sk; Zeroizing<$buf[u8, 2400]> mlkem768_dk; }
$struct: HybridCt { $buf[u8, 32]: x25519_ephem; $buf[u8, 1088]: mlkem768_ct; }

$class: "X25519MlKem768" {
    $fn:"keygen"() -> Result<(HybridPk, Zeroizing<HybridSk>), string>;
    $fn:"encapsulate"(&HybridPk pk) -> Result<(HybridCt, Zeroizing<$buf[u8, 32]>), string>;
    $fn:"decapsulate"(&HybridSk sk, &HybridCt ct) -> Result<Zeroizing<$buf[u8, 32]>, string>;
}

$class: "RsaPssOaep" {
    $fn:"sign_pss_sha256"(&$buf[u8] pkcs8_der, &$buf[u8] msg) -> Result<$buf[u8], string>; # Verifies signature after CRT to prevent Bellcore faults
    $fn:"verify_pss_sha256"(&$buf[u8] spki_der, &$buf[u8] msg, &$buf[u8] sig) -> bool;
    $fn:"encrypt_oaep_sha256"(&$buf[u8] spki_der, &$buf[u8] plaintext, &$buf[u8] label) -> Result<$buf[u8], string>;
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
    $fn:"create_self_signed_ed25519"(X509CertSpec spec) -> Result<(string, Zeroizing<string>), string>; # (cert_pem, key_pem)
    $fn:"verify_chain"(string leaf_pem, $list<string> intermediates_pem, string trust_root_pem, string dns_hostname, u64 now_unix) -> Result<void, string>;
    $fn:"verify_ocsp_staple"(&$buf[u8] ocsp_der, string issuer_pem, u64 now_unix) -> Result<void, string>;
}
```

---

# 3. NOISE PROTOCOL, SIGNAL DOUBLE RATCHET & TLS 1.3 (`$std::crypto::protocols`)

```vetra
$enum: NoisePattern { XX_25519_ChaChaPoly_Sha256, IK_25519_ChaChaPoly_Sha256, NK_25519_AesGcm_Sha256 }

$class: "NoiseHandshake" {
    $fn:"initiator"(NoisePattern pattern, &$buf[u8] s_priv, &$buf[u8] rs_pub) -> NoiseHandshake;
    $fn:"responder"(NoisePattern pattern, &$buf[u8] s_priv) -> NoiseHandshake;
    $fn:"write_message"(&mut $self, &$buf[u8] payload) -> Result<$buf[u8], string>;
    $fn:"read_message"(&mut $self, &$buf[u8] msg) -> Result<$buf[u8], string>;
    $fn:"into_transport"($self) -> Result<(CipherState, CipherState), string>; # (send_cs, recv_cs)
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
    $fn:"ratchet_encrypt"(&mut $self, &$buf[u8] plaintext, &$buf[u8] ad) -> Result<$buf[u8], string>;
    $fn:"ratchet_decrypt"(&mut $self, &$buf[u8] msg_wire, &$buf[u8] ad) -> Result<Zeroizing<$buf[u8]>, string>;
}

$class: "AgeFileVault" {
    $fn:"encrypt_to_recipients"(&$list<string> recipient_x25519_or_pq_pks, &$buf[u8] pt) -> Result<$buf[u8], string>;
    $fn:"decrypt_with_identity"(&$buf[u8] identity_sk, &$buf[u8] ciphertext) -> Result<Zeroizing<$buf[u8]>, string>;
}

$test: "crypto_pq_mlkem_mldsa_smoke" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: ($buf[u8] ek, Zeroizing<$buf[u8]> dk) <-- MlKem::keygen(MlKemLevel::MlKem768, &mut rng)?;
    $var: ($buf[u8] ct, Zeroizing<$buf[u8, 32]> ss1) <-- MlKem::encapsulate(MlKemLevel::MlKem768, &ek, &mut rng)?;
    $var: Zeroizing<$buf[u8, 32]> ss2 <- MlKem::decapsulate(MlKemLevel::MlKem768, dk.borrow(), &ct)?;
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
// ==========================================
// A. PyCA Asymmetric Padding & Key Unions (asymmetric.padding / types)
// ==========================================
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
    $static $method: "new"(&MGF1 mgf, &dyn HashAlgorithm algorithm, Option<Vec<u8>> label <- None) -> OAEP;
    $mtd:"name"() -> str { $ret "EME-OAEP"; }
    $mtd:"algorithm"(&self) -> &dyn HashAlgorithm;
    $mtd:"label"(&self) -> Option<Vec<u8>>;
}

$fn:"calculate_max_pss_salt_length"(&RSAPublicKey key, &dyn HashAlgorithm hash_algorithm) -> usize;

$enum: PrivateKeyTypes { DHPrivateKey, ED25519PrivateKey, ED448PrivateKey, RSAPrivateKey, DSAPrivateKey, ECPrivateKey, X25519PrivateKey, X448PrivateKey }
$enum: PublicKeyTypes  { DHPublicKey, ED25519PublicKey, ED448PublicKey, RSAPublicKey, DSAPublicKey, ECPublicKey, X25519PublicKey, X448PublicKey }

// ==========================================
// B. PyCA Complete RSA (asymmetric.rsa)
// ==========================================
$cls: "RSAPublicNumbers" {
    $static $method: "new"(Vec<u8> e, Vec<u8> n) -> Result<RSAPublicNumbers, InvalidKey>;
    $mtd:"public_key"(&self) -> RSAPublicKey;
}

$cls: "RSAPrivateNumbers" {
    $static $method: "new"(Vec<u8> p, Vec<u8> q, Vec<u8> d, Vec<u8> dmp1, Vec<u8> dmq1, Vec<u8> iqmp, &RSAPublicNumbers public_numbers) -> Result<RSAPrivateNumbers, InvalidKey>;
    $mtd:"private_key"(&self) -> RSAPrivateKey;
}

$cls: "RSAPublicKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"encrypt"(&self, &$buf[u8] plaintext, &dyn AsymmetricPadding padding) -> Result<Vec<u8>, InvalidKey>;
    $mtd:"verify"(&self, &$buf[u8] signature, &$buf[u8] data, &dyn AsymmetricPadding padding, &dyn HashAlgorithm algorithm) -> Result<void, InvalidSignature>;
    $mtd:"recover_data_from_signature"(&self, &$buf[u8] signature, &dyn AsymmetricPadding padding, Option<&dyn HashAlgorithm> algorithm) -> Result<Vec<u8>, InvalidSignature>;
    $mtd:"public_numbers"(&self) -> RSAPublicNumbers;
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec<u8>;
}

$cls: "RSAPrivateKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"public_key"(&self) -> RSAPublicKey;
    $mtd:"decrypt"[$const_time](&self, &$buf[u8] ciphertext, &dyn AsymmetricPadding padding) -> Result<Vec<u8>, InvalidKey>;
    $mtd:"sign"[$const_time](&self, &$buf[u8] data, &dyn AsymmetricPadding padding, &dyn HashAlgorithm algorithm) -> Result<Vec<u8>, InvalidKey>;
    $mtd:"private_numbers"(&self) -> RSAPrivateNumbers;
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec<u8>;
}

$fn:"rsa_generate_private_key"(u32 public_exponent <- 65537u32, u32 key_size <- 2048u32) -> Result<RSAPrivateKey, InvalidKey>;
$fn:"rsa_crt_iqmp"(Vec<u8> p, Vec<u8> q) -> Vec<u8>;
$fn:"rsa_crt_dmp1"(Vec<u8> private_exponent, Vec<u8> p) -> Vec<u8>;
$fn:"rsa_crt_dmq1"(Vec<u8> private_exponent, Vec<u8> q) -> Vec<u8>;
$fn:"rsa_recover_prime_factors"(Vec<u8> n, Vec<u8> e, Vec<u8> d) -> Result<(Vec<u8>, Vec<u8>), InvalidKey>;
$fn:"rsa_recover_private_exponent"(Vec<u8> e, Vec<u8> p, Vec<u8> q) -> Vec<u8>;

// ==========================================
// C. PyCA Complete DSA (asymmetric.dsa)
// ==========================================
$cls: "DSAParameterNumbers" {
    $static $method: "new"(Vec<u8> p, Vec<u8> q, Vec<u8> g) -> DSAParameterNumbers;
    $mtd:"parameters"(&self) -> DSAParameters;
}

$cls: "DSAPublicNumbers" {
    $static $method: "new"(Vec<u8> y, &DSAParameterNumbers parameter_numbers) -> DSAPublicNumbers;
    $mtd:"public_key"(&self) -> DSAPublicKey;
}

$cls: "DSAPrivateNumbers" {
    $static $method: "new"(Vec<u8> x, &DSAPublicNumbers public_numbers) -> DSAPrivateNumbers;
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
    $mtd:"public_bytes"(&self, Encoding encoding, PublicFormat format) -> Vec<u8>;
    $mtd:"verify"(&self, &$buf[u8] signature, &$buf[u8] data, &dyn HashAlgorithm algorithm) -> Result<void, InvalidSignature>;
}

$cls: "DSAPrivateKey" {
    $mtd:"key_size"(&self) -> usize;
    $mtd:"public_key"(&self) -> DSAPublicKey;
    $mtd:"parameters"(&self) -> DSAParameters;
    $mtd:"sign"[$const_time](&self, &$buf[u8] data, &dyn HashAlgorithm algorithm) -> Result<Vec<u8>, InvalidKey>;
    $mtd:"private_numbers"(&self) -> DSAPrivateNumbers;
    $mtd:"private_bytes"(&self, Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec<u8>;
}

$fn:"dsa_generate_parameters"(u32 key_size) -> Result<DSAParameters, InvalidKey>;
$fn:"dsa_generate_private_key"(u32 key_size) -> Result<DSAPrivateKey, InvalidKey>;

// ==========================================
// D. Post-Quantum FN-DSA (FALCON) & TLS 1.3 Protocol FSM
// ==========================================
$cls: "FnDsa" {
    $static $method: "keygen"(u32 security_bits) -> Result<(Vec<u8>, Vec<u8>), InvalidKey>;
    $static $method: "sign"[$const_time](&$buf[u8] sk, &$buf[u8] msg) -> Vec<u8>;
    $static $method: "verify"(&$buf[u8] pk, &$buf[u8] msg, &$buf[u8] sig) -> Result<void, InvalidSignature>;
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
    $static $method: "connect_with_verifier"(&ServerVerifier verifier, str hostname, bool enable_pq_hybrid <- true) -> Result<Tls13Session, X509VerificationError>;
    $mtd:"encrypt_record"(&mut self, &$buf[u8] plaintext) -> Vec<u8>;
    $mtd:"decrypt_record"(&mut self, &$buf[u8] ciphertext) -> Result<Vec<u8>, InvalidTag>;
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
