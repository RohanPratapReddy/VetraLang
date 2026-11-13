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
    $fn:"from_bytes"(&$buf[u8] wire) -> Result[CiphertextEnvelope, string];
}

$class: "Aes256GcmSiv" {
    $fn:"seal_envelope"(&$buf[u8, 32] key, &$buf[u8] aad, &$buf[u8] plaintext) -> Result[CiphertextEnvelope, string];
    $fn:"open_envelope"(&$buf[u8, 32] key, &$buf[u8] aad, &CiphertextEnvelope env) -> Result[Zeroizing<$buf[u8]>, string];
}

$class: "XChaCha20Poly1305" {
    $fn:"seal"(&$buf[u8, 32] key, &$buf[u8, 24] nonce192, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], string];
    $fn:"open"[$const_time](&$buf[u8, 32] key, &$buf[u8, 24] nonce192, &$buf[u8] ct_with_tag, &$buf[u8] aad) -> Result[Zeroizing<$buf[u8]>, string];
}

$class: "Ascon128a" {
    $fn:"seal"(&$buf[u8, 16] key, &$buf[u8, 16] nonce, &$buf[u8] pt, &$buf[u8] aad) -> $buf[u8];
    $fn:"open"[$const_time](&$buf[u8, 16] key, &$buf[u8, 16] nonce, &$buf[u8] ct_tag, &$buf[u8] aad) -> Result[Zeroizing<$buf[u8]>, string];
}
```

---

# 2. SYMMETRIC CIPHERTEXT MODES, DISK ENCRYPTION (`XTS`), KEY WRAP & `FPE`

```vetra
# IEEE 1619 Sector-Tweaked Disk Encryption (uses two independent 256-bit keys)
$class: "AesXts" {
    $fn:"encrypt_sector"(&$buf[u8, 64] xts_key_512, u64 sector_lba, &mut $buf[u8] sector_512_or_4096) -> Result[void, string];
    $fn:"decrypt_sector"(&$buf[u8, 64] xts_key_512, u64 sector_lba, &mut $buf[u8] sector_512_or_4096) -> Result[void, string];
}

# RFC 3394 / RFC 5649 AES Key Wrap with Integrity Padding (KWP)
$class: "AesKeyWrap" {
    $fn:"wrap_kwp"(&$buf[u8, 32] kek, &$buf[u8] raw_key_material) -> Result[$buf[u8], string];
    $fn:"unwrap_kwp"[$const_time](&$buf[u8, 32] kek, &$buf[u8] wrapped) -> Result[Zeroizing<$buf[u8]>, string];
}

# NIST SP 800-38G Format-Preserving Encryption (preserves radix/length e.g. 16-digit PAN)
$class: "FpeFf1" {
    $fn:"encrypt_digits"(u32 radix, &$buf[u8, 32] key, &$buf[u8] tweak, string plaintext_digits) -> Result[string, string];
    $fn:"decrypt_digits"(u32 radix, &$buf[u8, 32] key, &$buf[u8] tweak, string ciphertext_digits) -> Result[string, string];
}

$class: "AesCbc" {
    $fn:"encrypt_pkcs7"(&$buf[u8, 32] key, &$buf[u8, 16] iv, &$buf[u8] pt) -> $buf[u8];
    $fn:"decrypt_pkcs7_ct"[$const_time](&$buf[u8, 32] key, &$buf[u8, 16] iv, &$buf[u8] ct) -> Result[Zeroizing<$buf[u8]>, string]; # Constant-time padding oracle defense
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
    $fn:"next_nonce_12"(&mut $self) -> Result[$buf[u8, 12], string]; # Fails cleanly before 2^64 wrap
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
$fn: "seal_vaes_pclmul_pipeline"(&$buf[u8, 32] key, &$buf[u8] aad, &$buf[u8] plaintext) -> Result[CiphertextEnvelope, string] {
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

```

---

## 5. PyCA `Fernet`, Streaming `Cipher` / `Mode`, Full AEAD Suite, `Padding` & `KeyWrap`

> Complete Python `cryptography` (`fernet`, `hazmat.primitives.ciphers`, `ciphers.aead`, `ciphers.modes`, `padding`, `keywrap`, and `decrepit.ciphers`) surface in `$std::crypto::fernet` and `$std::crypto::cipher`. Note: `XChaCha20Poly1305` and `AesXts` / `AesKeyWrap` / `AesCbc` in Sections 1–2 complement the PyCA streaming and one-shot types below.

```vetra
# ==========================================
# A. High-Level Symmetric Authenticated Encryption (Fernet & MultiFernet)
# ==========================================
$cls: "Fernet" {
    $static $method: "generate_key"() -> Vec<u8>;
    $static $method: "new"(&$buf[u8] key) -> Result[Fernet, InvalidKey];
    $mtd:"encrypt"(&self, &$buf[u8] data) -> Vec<u8>;
    $mtd:"encrypt_at_time"(&self, &$buf[u8] data, u64 current_time) -> Vec<u8>;
    $mtd:"decrypt"(&self, &$buf[u8] token, Option<u64> ttl <- None) -> Result[Vec<u8>, InvalidToken];
    $mtd:"decrypt_at_time"(&self, &$buf[u8] token, Option<u64> ttl, u64 current_time) -> Result[Vec<u8>, InvalidToken];
    $mtd:"extract_timestamp"(&self, &$buf[u8] token) -> Result[u64, InvalidToken];
}

$cls: "MultiFernet" {
    $static $method: "new"(Vec<Fernet> fernets) -> Result[MultiFernet, InvalidKey];
    $mtd:"encrypt"(&self, &$buf[u8] msg) -> Vec<u8>;
    $mtd:"encrypt_at_time"(&self, &$buf[u8] msg, u64 current_time) -> Vec<u8>;
    $mtd:"rotate"(&self, &$buf[u8] msg) -> Result[Vec<u8>, InvalidToken];
    $mtd:"decrypt"(&self, &$buf[u8] msg, Option<u64> ttl <- None) -> Result[Vec<u8>, InvalidToken];
    $mtd:"decrypt_at_time"(&self, &$buf[u8] msg, Option<u64> ttl, u64 current_time) -> Result[Vec<u8>, InvalidToken];
    $mtd:"extract_timestamp"(&self, &$buf[u8] msg) -> Result[u64, InvalidToken];
}

# ==========================================
# B. PyCA Cipher Traits, Algorithms & Modes (ciphers / ciphers.modes)
# ==========================================
$trait: CipherAlgorithm {
    $fn:"name"(&self) -> str;
    $fn:"key_sizes"(&self) -> Vec<usize>;
    $fn:"key_size"(&self) -> usize;
}

$trait: BlockCipherAlgorithm : CipherAlgorithm {
    $fn:"block_size"(&self) -> usize;
}

$trait: Mode {
    $fn:"name"(&self) -> str;
    $fn:"validate_for_algorithm"(&self, &dyn CipherAlgorithm algorithm) -> Result[void, UnsupportedAlgorithm];
}

$trait: ModeWithInitializationVector : Mode { $fn:"initialization_vector"(&self) -> Vec<u8>; }
$trait: ModeWithTweak                : Mode { $fn:"tweak"(&self) -> Vec<u8>; }
$trait: ModeWithNonce                : Mode { $fn:"nonce"(&self) -> Vec<u8>; }
$trait: ModeWithAuthenticationTag    : ModeWithInitializationVector { $fn:"tag"(&self) -> Option<Vec<u8>>; $fn:"min_tag_length"(&self) -> usize; }

$trait: CipherContext {
    $fn:"update"(&mut self, &$buf[u8] data) -> Result[Vec<u8>, AlreadyFinalized];
    $fn:"update_into"(&mut self, &$buf[u8] data, &mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];
    $fn:"finalize"(&mut self) -> Result[Vec<u8>, AlreadyFinalized];
}

$trait: AEADCipherContext {
    $fn:"authenticate_additional_data"(&mut self, &$buf[u8] data) -> Result[void, AlreadyUpdated];
}

$trait: AEADEncryptionContext : CipherContext, AEADCipherContext {
    $fn:"tag"(&self) -> Result[Vec<u8>, NotYetFinalized];
}

$trait: AEADDecryptionContext : CipherContext, AEADCipherContext {
    $fn:"finalize_with_tag"(&mut self, &$buf[u8] tag) -> Result[Vec<u8>, InvalidTag];
}

$cls: "AES"       $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[AES, InvalidKey];       $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
$cls: "AES128"    $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[AES128, InvalidKey];    $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
$cls: "AES256"    $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[AES256, InvalidKey];    $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
$cls: "Camellia"  $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[Camellia, InvalidKey];  $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
$cls: "ChaCha20"  $impl CipherAlgorithm      { $static $method: "new"(&$buf[u8] key, &$buf[u8, 16] nonce) -> Result[ChaCha20, InvalidKey]; $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"nonce"() -> Vec<u8>; }
$cls: "SM4"       $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[SM4, InvalidKey];       $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
$cls: "TripleDES" $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[TripleDES, InvalidKey]; $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
# Decrepit / legacy ciphers (hazmat.decrepit.ciphers.algorithms) — retain strictly for legacy protocol interop
$cls: "CAST5"     $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[CAST5, InvalidKey];     $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
$cls: "SEED"      $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[SEED, InvalidKey];      $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
$cls: "Blowfish"  $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[Blowfish, InvalidKey];  $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }
$cls: "ARC4"      $impl CipherAlgorithm      { $static $method: "new"(&$buf[u8] key) -> Result[ARC4, InvalidKey];      $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; }
$cls: "IDEA"      $impl BlockCipherAlgorithm { $static $method: "new"(&$buf[u8] key) -> Result[IDEA, InvalidKey];      $mtd:"name"() -> str; $mtd:"key_sizes"() -> Vec<usize>; $mtd:"key_size"() -> usize; $mtd:"block_size"() -> usize; }

$cls: "CBC"  $impl ModeWithInitializationVector { $static $method: "new"(&$buf[u8] iv) -> CBC;  $mtd:"name"() -> str; $mtd:"initialization_vector"() -> Vec<u8>; $mtd:"validate_for_algorithm"(&&dyn CipherAlgorithm a) -> Result[void, UnsupportedAlgorithm]; }
$cls: "CTR"  $impl ModeWithNonce                { $static $method: "new"(&$buf[u8] nonce) -> CTR; $mtd:"name"() -> str; $mtd:"nonce"() -> Vec<u8>; $mtd:"validate_for_algorithm"(&&dyn CipherAlgorithm a) -> Result[void, UnsupportedAlgorithm]; }
$cls: "OFB"  $impl ModeWithInitializationVector { $static $method: "new"(&$buf[u8] iv) -> OFB;  $mtd:"name"() -> str; $mtd:"initialization_vector"() -> Vec<u8>; $mtd:"validate_for_algorithm"(&&dyn CipherAlgorithm a) -> Result[void, UnsupportedAlgorithm]; }
$cls: "CFB"  $impl ModeWithInitializationVector { $static $method: "new"(&$buf[u8] iv) -> CFB;  $mtd:"name"() -> str; $mtd:"initialization_vector"() -> Vec<u8>; $mtd:"validate_for_algorithm"(&&dyn CipherAlgorithm a) -> Result[void, UnsupportedAlgorithm]; }
$cls: "CFB8" $impl ModeWithInitializationVector { $static $method: "new"(&$buf[u8] iv) -> CFB8; $mtd:"name"() -> str; $mtd:"initialization_vector"() -> Vec<u8>; $mtd:"validate_for_algorithm"(&&dyn CipherAlgorithm a) -> Result[void, UnsupportedAlgorithm]; }
$cls: "XTS"  $impl ModeWithTweak                { $static $method: "new"(&$buf[u8, 16] tweak) -> XTS; $mtd:"name"() -> str; $mtd:"tweak"() -> Vec<u8>; $mtd:"validate_for_algorithm"(&&dyn CipherAlgorithm a) -> Result[void, UnsupportedAlgorithm]; }
$cls: "ECB"  $impl Mode                         { $static $method: "new"() -> ECB; $mtd:"name"() -> str; $mtd:"validate_for_algorithm"(&&dyn CipherAlgorithm a) -> Result[void, UnsupportedAlgorithm]; }
$cls: "GCM"  $impl ModeWithAuthenticationTag {
    $static $method: "new"(&$buf[u8] iv, Option<Vec<u8>> tag <- None, usize min_tag_length <- 16usize) -> GCM;
    $mtd:"name"() -> str;
    $mtd:"initialization_vector"() -> Vec<u8>;
    $mtd:"tag"() -> Option<Vec<u8>>;
    $mtd:"min_tag_length"() -> usize;
    $mtd:"validate_for_algorithm"(&&dyn CipherAlgorithm a) -> Result[void, UnsupportedAlgorithm];
}

$cls: "Cipher" {
    $static $method: "new"(&dyn CipherAlgorithm algorithm, Option<&dyn Mode> mode) -> Result[Cipher, UnsupportedAlgorithm];
    $mtd:"encryptor"(&self) -> Result[Box<dyn CipherContext>, UnsupportedAlgorithm];
    $mtd:"decryptor"(&self) -> Result[Box<dyn CipherContext>, UnsupportedAlgorithm];
    $mtd:"aead_encryptor"(&self) -> Result[Box<dyn AEADEncryptionContext>, UnsupportedAlgorithm];
    $mtd:"aead_decryptor"(&self) -> Result[Box<dyn AEADDecryptionContext>, UnsupportedAlgorithm];
}

# ==========================================
# C. One-Shot AEAD Suite (ciphers.aead + Stream Primitives)
# ==========================================
$cls: "AESGCM" {
    $static $method: "generate_key"(u32 bit_length) -> Vec<u8>;
    $static $method: "new"(&$buf[u8] key) -> Result[AESGCM, InvalidKey];
    $mtd:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Vec<u8>;
    $mtd:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Result[Vec<u8>, InvalidTag];
}

$cls: "AESGCMSIV" {
    $static $method: "generate_key"(u32 bit_length) -> Vec<u8>;
    $static $method: "new"(&$buf[u8] key) -> Result[AESGCMSIV, InvalidKey];
    $mtd:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Vec<u8>;
    $mtd:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Result[Vec<u8>, InvalidTag];
}

$cls: "AESOCB3" {
    $static $method: "generate_key"(u32 bit_length) -> Vec<u8>;
    $static $method: "new"(&$buf[u8] key) -> Result[AESOCB3, InvalidKey];
    $mtd:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Vec<u8>;
    $mtd:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Result[Vec<u8>, InvalidTag];
}

$cls: "AESSIV" {
    $static $method: "generate_key"(u32 bit_length) -> Vec<u8>;
    $static $method: "new"(&$buf[u8] key) -> Result[AESSIV, InvalidKey];
    $mtd:"encrypt"(&self, &$buf[u8] data, Option<Vec<Vec<u8>>> associated_data) -> Vec<u8>;
    $mtd:"decrypt"(&self, &$buf[u8] data, Option<Vec<Vec<u8>>> associated_data) -> Result[Vec<u8>, InvalidTag];
}

$cls: "AESCCM" {
    $static $method: "generate_key"(u32 bit_length) -> Vec<u8>;
    $static $method: "new"(&$buf[u8] key, usize tag_length <- 16usize) -> Result[AESCCM, InvalidKey];
    $mtd:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Vec<u8>;
    $mtd:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Result[Vec<u8>, InvalidTag];
}

$cls: "ChaCha20Poly1305" {
    $static $method: "generate_key"() -> Vec<u8>;
    $static $method: "new"(&$buf[u8] key) -> Result[ChaCha20Poly1305, InvalidKey];
    $mtd:"encrypt"(&self, &$buf[u8, 12] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Vec<u8>;
    $mtd:"decrypt"(&self, &$buf[u8, 12] nonce, &$buf[u8] data, Option<Vec<u8>> associated_data) -> Result[Vec<u8>, InvalidTag];
}

$cls: "XSalsa20" {
    $static $method: "new"(&$buf[u8, 32] key, &$buf[u8, 24] nonce) -> XSalsa20;
    $mtd:"xor_keystream"(&mut self, &$buf[u8] input) -> Vec<u8>;
}

$cls: "AesCtr"     { $static $method: "new"(&$buf[u8] key, &$buf[u8, 16] nonce) -> Result[AesCtr, InvalidKey]; $mtd:"process"(&mut self, &$buf[u8] data) -> Vec<u8>; }
$cls: "Aes128Gcm"  { $static $method: "new"(&$buf[u8, 16] key) -> Aes128Gcm; $mtd:"encrypt"(&self, &$buf[u8, 12] nonce, &$buf[u8] pt, &$buf[u8] aad) -> Vec<u8>; $mtd:"decrypt"(&self, &$buf[u8, 12] nonce, &$buf[u8] ct, &$buf[u8] aad) -> Result[Vec<u8>, InvalidTag]; }
$cls: "Aes256Gcm"  { $static $method: "new"(&$buf[u8, 32] key) -> Aes256Gcm; $mtd:"encrypt"(&self, &$buf[u8, 12] nonce, &$buf[u8] pt, &$buf[u8] aad) -> Vec<u8>; $mtd:"decrypt"(&self, &$buf[u8, 12] nonce, &$buf[u8] ct, &$buf[u8] aad) -> Result[Vec<u8>, InvalidTag]; }
$cls: "Aes256Ccm"  { $static $method: "new"(&$buf[u8, 32] key, usize tag_len <- 16usize) -> Aes256Ccm; $mtd:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] pt, &$buf[u8] aad) -> Vec<u8>; $mtd:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] ct, &$buf[u8] aad) -> Result[Vec<u8>, InvalidTag]; }

# ==========================================
# D. Symmetric Padding & RFC 3394 / 5649 KeyWrap
# ==========================================
$trait: PaddingContext {
    $fn:"update"(&mut self, &$buf[u8] data) -> Result[Vec<u8>, AlreadyFinalized];
    $fn:"finalize"(&mut self) -> Result[Vec<u8>, AlreadyFinalized];
}

$cls: "PKCS7" {
    $static $method: "new"(usize block_size) -> Result[PKCS7, InvalidKey];
    $mtd:"padder"(&self) -> Box<dyn PaddingContext>;
    $mtd:"unpadder"(&self) -> Box<dyn PaddingContext>;
}

$cls: "ANSIX923" {
    $static $method: "new"(usize block_size) -> Result[ANSIX923, InvalidKey];
    $mtd:"padder"(&self) -> Box<dyn PaddingContext>;
    $mtd:"unpadder"(&self) -> Box<dyn PaddingContext>;
}

$fn:"aes_key_wrap"(&$buf[u8] wrapping_key, &$buf[u8] key_to_wrap) -> Result[Vec<u8>, InvalidKey];
$fn:"aes_key_unwrap"(&$buf[u8] wrapping_key, &$buf[u8] wrapped_key) -> Result[Vec<u8>, InvalidUnwrap];
$fn:"aes_key_wrap_with_padding"(&$buf[u8] wrapping_key, &$buf[u8] key_to_wrap) -> Result[Vec<u8>, InvalidKey];
$fn:"aes_key_unwrap_with_padding"(&$buf[u8] wrapping_key, &$buf[u8] wrapped_key) -> Result[Vec<u8>, InvalidUnwrap];

$export: {
    AeadAlg, CiphertextEnvelope, Aes256GcmSiv, XChaCha20Poly1305, Ascon128a,
    AesXts, AesKeyWrap, FpeFf1, AesCbc, NonceGuard, symmetric_key_rotation_fsm,
    Fernet, MultiFernet,
    CipherAlgorithm, BlockCipherAlgorithm, Mode, ModeWithInitializationVector,
    ModeWithTweak, ModeWithNonce, ModeWithAuthenticationTag,
    CipherContext, AEADCipherContext, AEADEncryptionContext, AEADDecryptionContext,
    AES, AES128, AES256, Camellia, ChaCha20, SM4, TripleDES,
    CAST5, SEED, Blowfish, ARC4, IDEA,
    CBC, CTR, OFB, CFB, CFB8, XTS, ECB, GCM, Cipher,
    AESGCM, AESGCMSIV, AESOCB3, AESSIV, AESCCM, ChaCha20Poly1305,
    XSalsa20, AesCtr, Aes128Gcm, Aes256Gcm, Aes256Ccm,
    PaddingContext, PKCS7, ANSIX923,
    aes_key_wrap, aes_key_unwrap, aes_key_wrap_with_padding, aes_key_unwrap_with_padding,
    $state_sym_key_active, $state_sym_soft_limit, $state_sym_rotating,
    $state_sym_decrypt_only, $state_sym_shredded, $state_sym_tag_tamper_fault,
    seal_vaes_pclmul_pipeline
};
```

---

# 5. SUPPLEMENTAL REFERENCE: ERRORS, NONCE POLICY, PADDING MODES, FERNET/SIV APIs, CROSS-LANGUAGE MAP & KAT/BENCH GUIDANCE (`$std::crypto::cipher`)

## 1. Error Taxonomy (`CipherError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CipherError` -> `@error_band("E7420..E7449")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7420..E7449")
$enum: CipherError : u16 {
    BadKeyLength        = 7420,   # not 16/24/32 (AES) or 32 (ChaCha20) bytes
    BadNonceLength      = 7421,   # GCM 12 B (other lengths only via GHASH path), XChaCha 24 B, CCM 7..13 B
    TagMismatch         = 7422,   # AEAD authentication failure: NO plaintext is released
    NonceReuse          = 7423,   # NonceGuard detected repeated (key, nonce) pair
    CounterExhausted    = 7424,   # GCM 2^32-2 blocks per nonce / ChaCha20 2^32 blocks exceeded
    InputTooLong        = 7425,   # GCM plaintext > 2^36-32 bytes; CCM length field overflow
    BadPadding          = 7426,   # PKCS#7/ISO 7816-4/ANSI X9.23 invalid (returned as TagMismatch-equivalent on the wire)
    BlockMisaligned     = 7427,   # ECB/CBC/XTS input not multiple of block size (XTS needs >= 16 B)
    KeyWrapIntegrity    = 7428,   # RFC 3394 IV check failed
    FpeDomainViolation  = 7429,   # symbol outside radix, or length outside [min,max]
    TokenExpired        = 7430,  # Fernet TTL exceeded
    TokenMalformed      = 7431
}
```

## 2. Normative Safety Rules

1. **Release-after-verify**: every `open`/`decrypt` AEAD function authenticates before writing a single plaintext byte to the caller buffer; on failure the output buffer is zeroed and `CipherError::TagMismatch` is returned. There is no "unauthenticated decrypt" API for AEAD ciphers (cf. Java `Cipher.update()` streaming-before-tag, CVE class in C APIs).
2. **Padding-oracle resistance**: unauthenticated CBC (`AesCbc`) is exposed only under `$std::crypto::cipher::legacy` and requires `$unsafe_legacy`; `BadPadding` and MAC failure must be indistinguishable by timing and by error variant at the protocol boundary.
3. **Nonce discipline**: `NonceGuard` (see §3) is mandatory for random-nonce AES-GCM beyond 2^32 messages per key; prefer `XChaCha20Poly1305`/`AesGcmSiv` for random nonces.
4. **Keys** are held as `Zeroizing[$buf[u8]]` in locked memory; `AeadKey` has no `Clone`, no `Display`, and `$repr` prints `AeadKey(<redacted>)`.

## 3. Ownership, Thread-Safety & Complexity

| Type | Ownership | Thread-safety | Complexity |
| :--- | :--- | :--- | :--- |
| AEAD context (`AesGcm`, `ChaCha20Poly1305`, ...) | Owns expanded round keys (AES-256: 240 B) in locked memory | `seal`/`open` take `&self` → safe to share across routines if nonces are unique per call | O(n); AES-NI/VAES+VPCLMULQDQ/ARMv8-CE selected at startup, bitsliced constant-time fallback |
| Streaming sealer (`StreamSealer`) | Owns running GHASH/Poly1305 state | `&mut self` exclusive | O(n), constant memory |
| `AesXts` | Two expanded keys | `&self` | O(n); sector number is the tweak |
| `Fpe` (FF1/FF3-1) | Owns key + radix | `&self` | O(rounds · len) |

## 4. Additional APIs

```vetra
$enum: Padding : u8 { Pkcs7 = 0, Iso7816 = 1, AnsiX923 = 2, None = 3 }

$class: "PaddingScheme" {
    # Python cryptography.hazmat.primitives.padding / Java PKCS5Padding / C++ Crypto++ BlockPaddingScheme
    $static $fn:"pad"(Padding mode, &$buf[u8] data, u32 block) -> $buf[u8];
    $static $fn:"unpad"[$const_time](Padding mode, &$buf[u8] data, u32 block) -> Result[$buf[u8], CipherError];
}

$class: "Fernet" {
    # Python cryptography.fernet: AES-128-CBC + HMAC-SHA256, urlsafe-base64 token with timestamp
    $static $fn:"generate_key"(&mut OsCsprng rng) -> Zeroizing[string];
    $fn:"new"(&string key_b64) -> Result[Fernet, CipherError];
    $fn:"encrypt"(&$self, &$buf[u8] plaintext) -> string;
    $fn:"encrypt_at_time"(&$self, &$buf[u8] plaintext, u64 unix_seconds) -> string;
    $fn:"decrypt"(&$self, &string token, Option[u64] ttl_seconds <- None) -> Result[$buf[u8], CipherError];
    $fn:"extract_timestamp"(&$self, &string token) -> Result[u64, CipherError];
}
$class: "MultiFernet" {
    $fn:"new"($list[Fernet] fernets) -> MultiFernet;           # first key encrypts; all keys may decrypt
    $fn:"rotate"(&$self, &string token) -> Result[string, CipherError];
}

$class: "StreamSealer" {
    # Tink / libsodium secretstream / Java AEAD streaming
    $static $fn:"new"(&AeadKey key, u32 segment_size) -> (StreamSealer, $buf[u8]);   # returns header (nonce prefix)
    $fn:"seal_segment"(&mut $self, &$buf[u8] pt, &$buf[u8] aad, bool last) -> Result[$buf[u8], CipherError];
}
$class: "StreamOpener" {
    $static $fn:"new"(&AeadKey key, &$buf[u8] header) -> Result[StreamOpener, CipherError];
    $fn:"open_segment"(&mut $self, &$buf[u8] ct, &$buf[u8] aad) -> Result[($buf[u8], bool), CipherError];  # truncation detected via `last` flag
}
```

## 5. Edge Cases

| Case | Behavior |
| :--- | :--- |
| Empty plaintext AEAD | Valid; output is exactly the tag (16 B) |
| Ciphertext shorter than tag | `TagMismatch` (not a panic, no length oracle) |
| AAD only (empty plaintext) | Valid (GMAC / Poly1305-only authentication) |
| GCM with 96-bit nonce reused | `NonceGuard` returns `NonceReuse` on the second `seal` for the same key within the guard's window; the guard is per-process and does not replace unique-nonce design |
| `AesXts` data unit < 16 B | `BlockMisaligned`; ciphertext stealing handles non-multiples ≥ 16 B |
| Key wrap input not multiple of 8 | RFC 3394: `BlockMisaligned`; use `KeyWrapPadded` (RFC 5649) |
| Stream truncation | `open_segment` never returns `last == true` without an authenticated final segment; callers must check |

## 6. Cross-Language Mapping

| Vetra | C (OpenSSL/libsodium) | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `AesGcm::seal/open` | `EVP_aead_*`, `crypto_aead_aes256gcm_*` | Botan `AEAD_Mode` | `AESGCM.encrypt` | `aes-gcm::Aead` | `Cipher("AES/GCM/NoPadding")` |
| `XChaCha20Poly1305` | `crypto_aead_xchacha20poly1305_ietf_*` | — | `ChaCha20Poly1305` (12 B) / PyNaCl `SecretBox` | `chacha20poly1305::XChaCha20Poly1305` | Bouncy Castle |
| `Fernet` | — | — | `cryptography.fernet.Fernet` | `fernet` crate | `com.macasaet.fernet` |
| `StreamSealer` | `crypto_secretstream_xchacha20poly1305` | — | PyNaCl | `aead::stream` | Tink `StreamingAead` |
| `PaddingScheme` | `EVP_PKCS7` | Crypto++ | `padding.PKCS7` | `block-padding` | `PKCS5Padding` |

## 7. KAT, Property & Benchmark Guidance

```vetra
$test: "aead_roundtrip_tamper_and_empty" {
    $var: AeadKey key <- AeadKey::generate(&mut OsCsprng::default());
    $var: ChaCha20Poly1305 c <- ChaCha20Poly1305::new(&key);
    $var: $buf[u8] nonce <- OsCsprng::default().bytes(12u32);
    $var: $buf[u8] ct <- c.seal(&nonce, b"", b"hdr")?;
    assert_eq(ct.len(), 16u32);                                  # empty plaintext → tag only
    ct[0] ^= 1u8;
    assert_eq(c.open(&nonce, &ct, b"hdr").unwrap_err(), CipherError::TagMismatch);
}

$test: "fernet_ttl_and_rotation" {
    $var: Fernet f1 <- Fernet::new(&Fernet::generate_key(&mut OsCsprng::default()))?;
    $var: string tok <- f1.encrypt_at_time(b"x", 1_000u64);
    assert_eq(f1.decrypt(&tok, Some(10u64)).unwrap_err(), CipherError::TokenExpired);
}

$bench: "aes256_gcm_seal_16kib"(iterations: 200_000, warmup: 2_000) {
    $measure: [ "cycles_per_byte", "ipc" ];
    black_box(gcm.seal(&bench_nonce, &bench_16kib, b""));
}
```

- Validate against NIST CAVP (GCM, CCM, XTS), RFC 8439, RFC 8452 (GCM-SIV), RFC 3394/5649 vectors and Project Wycheproof (invalid-tag/edge-IV cases) as `$test` loops (GAP-SD-03).
- See also: [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md), [`std-crypto-library.md`](std-crypto-library.md), [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md).

```vetra
$export: { CipherError, Padding, PaddingScheme, Fernet, MultiFernet, StreamSealer, StreamOpener };
```
