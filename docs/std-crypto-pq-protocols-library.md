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

$export: {
    MlKemLevel, MlDsaLevel, SlhDsaParam, MlKem, MlDsa, SlhDsa,
    HybridPk, HybridSk, HybridCt, X25519MlKem768, RsaPssOaep,
    X509CertSpec, X509CertTool, NoisePattern, NoiseHandshake,
    DoubleRatchetSession, AgeFileVault, double_ratchet_fsm,
    $state_dr_init, $state_dr_send_ratchet, $state_dr_recv_ratchet,
    $state_dr_dh_step, $state_dr_pq_kem_rekey, $state_dr_tamper_rejected
};
```
