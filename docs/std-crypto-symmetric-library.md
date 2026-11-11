# STANDARD SYMMETRIC CIPHERS, AEADs, DISK MODES & CIPHERTEXT ENVELOPES ($std::crypto::cipher)

- **NOTE**: This specification defines **`$std::crypto::cipher`** (a member module of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides hardware-accelerated (`AES-NI`/`VAES`/`NEON`) **AEAD** ciphers (`Aes128Gcm`, `Aes256Gcm`, nonce-misuse-resistant **`Aes256GcmSiv`** RFC 8452, `ChaCha20Poly1305`, extended-nonce **`XChaCha20Poly1305`**, `Aes256Ccm`, NIST SP 800-232 **`Ascon128a`**), **Ciphertext Block & Disk Modes** (`AesCtr`, `AesCbc` with constant-time PKCS#7 padding, IEEE 1619 **`AesXts`** sector disk encryption, RFC 3394/5649 **`AesKeyWrap` KW/KWP**, NIST SP 800-38G **`FpeFf1`** format-preserving encryption), stream ciphers (`ChaCha20`, `XSalsa20`), `NonceGuard` reuse prevention, and self-describing `CiphertextEnvelope` wire framing.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. AUTHENTICATED ENCRYPTION (`AEAD`: `GCM-SIV`, `XChaCha20`, `Ascon`, `GCM`, `CCM`)

```vetra
$enum: AeadAlg {
    Aes128Gcm,
    Aes256Gcm,
    Aes256GcmSiv,      # RFC 8452: immune to catastrophic nonce reuse
    ChaCha20Poly1305,
    XChaCha20Poly1305, # 192-bit (24-byte) random-safe nonce
    Aes256Ccm,
    Ascon128a          # NIST SP 800-232 lightweight IoT/firmware AEAD
}

$struct: CiphertextEnvelope {
    u8 format_version;
    AeadAlg alg;
    string key_id;
    $buf[u8] nonce;
    $buf[u8] ciphertext_and_tag;

    $fn:"to_bytes"($self_ref) -> $buf[u8];
    $fn:"from_bytes"(&$buf[u8] wire) -> Result<CiphertextEnvelope, string>;
}

$class: "Aes256GcmSiv" {
    $fn:"seal_envelope"(&$buf[u8, 32] key, &$buf[u8] aad, &$buf[u8] plaintext) -> Result<CiphertextEnvelope, string>;
    $fn:"open_envelope"(&$buf[u8, 32] key, &$buf[u8] aad, &CiphertextEnvelope env) -> Result<Zeroizing<$buf[u8]>, string>;
}

$class: "XChaCha20Poly1305" {
    $fn:"seal"(&$buf[u8, 32] key, &$buf[u8, 24] nonce192, &$buf[u8] pt, &$buf[u8] aad) -> Result<$buf[u8], string>;
    $fn:"open"[$const_time](&$buf[u8, 32] key, &$buf[u8, 24] nonce192, &$buf[u8] ct_with_tag, &$buf[u8] aad) -> Result<Zeroizing<$buf[u8]>, string>;
}

$class: "Ascon128a" {
    $fn:"seal"(&$buf[u8, 16] key, &$buf[u8, 16] nonce, &$buf[u8] pt, &$buf[u8] aad) -> $buf[u8];
    $fn:"open"[$const_time](&$buf[u8, 16] key, &$buf[u8, 16] nonce, &$buf[u8] ct_tag, &$buf[u8] aad) -> Result<Zeroizing<$buf[u8]>, string>;
}
```

---

# 2. SYMMETRIC CIPHERTEXT MODES, DISK ENCRYPTION (`XTS`), KEY WRAP & `FPE`

```vetra
# IEEE 1619 Sector-Tweaked Disk Encryption (uses two independent 256-bit keys)
$class: "AesXts" {
    $fn:"encrypt_sector"(&$buf[u8, 64] xts_key_512, u64 sector_lba, &mut $buf[u8] sector_512_or_4096) -> Result<void, string>;
    $fn:"decrypt_sector"(&$buf[u8, 64] xts_key_512, u64 sector_lba, &mut $buf[u8] sector_512_or_4096) -> Result<void, string>;
}

# RFC 3394 / RFC 5649 AES Key Wrap with Integrity Padding (KWP)
$class: "AesKeyWrap" {
    $fn:"wrap_kwp"(&$buf[u8, 32] kek, &$buf[u8] raw_key_material) -> Result<$buf[u8], string>;
    $fn:"unwrap_kwp"[$const_time](&$buf[u8, 32] kek, &$buf[u8] wrapped) -> Result<Zeroizing<$buf[u8]>, string>;
}

# NIST SP 800-38G Format-Preserving Encryption (preserves radix/length e.g. 16-digit PAN)
$class: "FpeFf1" {
    $fn:"encrypt_digits"(u32 radix, &$buf[u8, 32] key, &$buf[u8] tweak, string plaintext_digits) -> Result<string, string>;
    $fn:"decrypt_digits"(u32 radix, &$buf[u8, 32] key, &$buf[u8] tweak, string ciphertext_digits) -> Result<string, string>;
}

$class: "AesCbc" {
    $fn:"encrypt_pkcs7"(&$buf[u8, 32] key, &$buf[u8, 16] iv, &$buf[u8] pt) -> $buf[u8];
    $fn:"decrypt_pkcs7_ct"[$const_time](&$buf[u8, 32] key, &$buf[u8, 16] iv, &$buf[u8] ct) -> Result<Zeroizing<$buf[u8]>, string>; # Constant-time padding oracle defense
}
```

---

# 3. NONCE GUARD & KEY ROTATION LIFECYCLE (`$stmac`)

```vetra
$struct: $state_sym_key_active   { string key_id; u64 messages_sealed; u64 bytes_encrypted; }
$struct: $state_sym_soft_limit   { string key_id; u64 messages_remaining; }
$struct: $state_sym_rotating     { string old_key_id; string new_key_id; }
$struct: $state_sym_decrypt_only { string retired_key_id; u64 grace_until_unix; }
$struct: $state_sym_shredded     { string key_id; }

$stmac: ($name <- "symmetric_key_rotation_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_sym_key_active, $struct:$state_sym_soft_limit,
        $struct:$state_sym_rotating, $struct:$state_sym_decrypt_only,
        $struct:$state_sym_shredded
    ];
    $init: $struct:$state_sym_key_active;
    # Enforce NIST SP 800-38D AES-GCM invocation cap (e.g. 2^32 messages under random nonce)
    $transition: (from: $state_sym_key_active,   to: $state_sym_soft_limit,   on: threshold_90pct);
    $transition: (from: $state_sym_soft_limit,   to: $state_sym_rotating,     on: rotate_trigger);
    $transition: (from: $state_sym_rotating,     to: $state_sym_decrypt_only, on: new_key_promoted);
    $transition: (from: $state_sym_decrypt_only, to: $state_sym_shredded,     on: grace_expired);
}

$class: "NonceGuard" {
    $fn:"new_monotonic_96"(u32 sender_prefix) -> NonceGuard;
    $fn:"next_nonce_12"(&mut $self) -> Result<$buf[u8, 12], string>; # Fails cleanly before 2^64 wrap
}

$test: "crypto_xts_kwp_and_fpe_smoke" {
    $var: $buf[u8, 32] kek <- [0x42u8; 32];
    $var: $buf[u8] wrapped <- AesKeyWrap::wrap_kwp(&kek, b"session-dek-32bytes-secret-key!!")?;
    $var: Zeroizing<$buf[u8]> unwrapped <- AesKeyWrap::unwrap_kwp(&kek, &wrapped)?;
    assert_true(constant_time_compare(unwrapped.borrow(), b"session-dek-32bytes-secret-key!!"));

    $var: string fpe <- FpeFf1::encrypt_digits(10u, &kek, b"tweak", "4111111111111111")?;
    assert_eq(fpe.len(), 16u);
    assert_eq(FpeFf1::decrypt_digits(10u, &kek, b"tweak", fpe)?, "4111111111111111");
}
```

---

# 4. AEAD AUTHENTICATION TAMPER FAULT STATE, VAES PIPELINE & `$export` MANIFEST

```vetra
$struct: $state_sym_tag_tamper_fault {
    string key_id;
    u64 rejected_ciphertexts_count;
    bool zeroed_output_buffer;
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "seal_vaes_pclmul_pipeline"(&$buf[u8, 32] key, &$buf[u8] aad, &$buf[u8] plaintext) -> Result<CiphertextEnvelope, string> {
    $pl: (serial, SIME) {
        $stage: "expand_aes256_round_keys_and_polyval_h" {
            # Hardware AESKEYGENASSIST + POLYVAL key setup
        }
        $stage: "vaes_4block_parallel_ctr_and_ghash" {
            # Interleaved 4-block VAES + VPCLMULQDQ Karatsuba reduction
        }
    }
    $ret Aes256GcmSiv::seal_envelope(key, aad, plaintext);
}

$export: {
    AeadAlg, CiphertextEnvelope, Aes256GcmSiv, XChaCha20Poly1305, Ascon128a,
    AesXts, AesKeyWrap, FpeFf1, AesCbc, NonceGuard, symmetric_key_rotation_fsm,
    $state_sym_key_active, $state_sym_soft_limit, $state_sym_rotating,
    $state_sym_decrypt_only, $state_sym_shredded, $state_sym_tag_tamper_fault,
    seal_vaes_pclmul_pipeline
};
```
