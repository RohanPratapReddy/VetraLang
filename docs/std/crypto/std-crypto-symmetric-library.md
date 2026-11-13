# STANDARD SYMMETRIC CIPHERS, AEADs, DISK MODES & CIPHERTEXT ENVELOPES ($std::crypto::cipher)

- **NOTE**: This specification defines **`$std::crypto::cipher`** and **`$std::crypto::fernet`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides hardware-accelerated (`AES-NI`/`VAES`/`ARMv8-CE`) **AEAD** ciphers (`Aes128Gcm`, `Aes256Gcm`, nonce-misuse-resistant **`Aes256GcmSiv`** RFC 8452, `ChaCha20Poly1305`, extended-nonce **`XChaCha20Poly1305`**, `Aes256Ccm`, `Aes256Ocb3`, deterministic `AesSiv`, `Aegis128L`/`Aegis256`, NIST SP 800-232 **`Ascon128a`**), **block and disk modes** (`AesCtr`, `AesCbc` with constant-time PKCS#7 padding, IEEE 1619 **`AesXts`**, RFC 3394/5649 **`AesKeyWrap` KW/KWP**, NIST SP 800-38G **`FpeFf1`**), stream ciphers (`ChaCha20`, `XSalsa20`), STREAM-construction segmented AEAD (`StreamSealer`/`StreamOpener`), libsodium-compatible `SecretBox`/`SecretStream`, `NonceGuard` reuse prevention, and self-describing `CiphertextEnvelope` wire framing.
- **NOTE (execution model, Hyper-Async)**: every call is exactly one of `COMPUTE` (bounded CPU work on the caller; never parks; the cipher loops call `$yield` once per 64 KiB so a 10 GiB `seal` cannot starve `$tc`) or `ASYNC` (`*_async` twin returning `$handle[Result[T, CipherError]]`, completing via `$intr_cycle`, used when the work is offloaded to another core, a QAT/crypto accelerator or the GPU). The **only `SYNC-GATE`** in this library is constant-time key-schedule zeroization (`Zeroizing[T]` drop, `zeroize_now`) and the capability/ECC trap that wipes `$tier1_secure_sram` key slots (see [`security-and-cryptography.md`](../../engines/security-and-cryptography.md) section 4.3). Nothing here waits on I/O.
- **NOTE**: Key material lives in `$tier1_secure_sram` (mlock-ed, zero-on-drop) pages where available, otherwise `$tier2_dram` `mlock`-ed pages; ciphertext buffers are ordinary `$tier2_dram` `$buf[u8]`, and bulk async seal of tier-3/5 data stages through a `$tier2_dram` bounce buffer. Tier names are the canonical six of [`containers-and-constants.md`](../../conventions/containers-and-constants.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; no dunder is used in this library. In all state machine models (`$stmac`), every individual state is its own `$struct: $state_*` (E4001).

## TABLE OF CONTENTS

1. [Algorithm parameter and limit table](#1-algorithm-parameter-and-limit-table)
2. [Core traits: `Aead`, `CipherAlgorithm`, `Mode`, contexts](#2-core-traits-aead-cipheralgorithm-mode-contexts)
3. [Authenticated encryption (`AEAD`)](#3-authenticated-encryption-aead)
4. [Streaming `Cipher`/`Mode`, block algorithms, legacy ciphers](#4-streaming-ciphermode-block-algorithms-legacy-ciphers)
5. [Disk encryption (XTS), key wrap, FPE, padding](#5-disk-encryption-xts-key-wrap-fpe-padding)
6. [Stream ciphers, `SecretBox`, segmented streams](#6-stream-ciphers-secretbox-segmented-streams)
7. [`Fernet` / `MultiFernet`](#7-fernet--multifernet)
8. [Nonce policy, `NonceGuard`, key-rotation `$stmac`, key commitment](#8-nonce-policy-nonceguard-key-rotation-stmac-key-commitment)
9. [VAES/PCLMUL pipeline and platform notes](#9-vaespclmul-pipeline-and-platform-notes)
10. [Errors (`CipherError`) and PyCA exception mapping](#10-errors-ciphererror-and-pyca-exception-mapping)
11. [Normative safety rules, ownership, thread-safety, edge cases](#11-normative-safety-rules-ownership-thread-safety-edge-cases)
12. [Worked examples](#12-worked-examples)
13. [Cross-language mapping (migration table)](#13-cross-language-mapping-migration-table)
14. [Tests, KATs and benchmarks](#14-tests-kats-and-benchmarks)
15. [`$export` manifest](#15-export-manifest)

---

# 1. ALGORITHM PARAMETER AND LIMIT TABLE

| Algorithm | Standard | Key (B) | Nonce/IV (B) | Tag (B) | Max plaintext per (key, nonce) | Max invocations per key | Misuse behaviour on nonce reuse |
| :--- | :--- | :---: | :---: | :---: | :--- | :--- | :--- |
| `Aes128Gcm` / `Aes256Gcm` | NIST SP 800-38D | 16 / 32 | 12 (other lengths via GHASH-derived `J0`, discouraged) | 16 (12/13/14/15 only for legacy interop) | `2^36 - 32` bytes | `2^32` with random 96-bit nonces | catastrophic (key-stream and GHASH key leak) |
| `Aes256GcmSiv` / `Aes128GcmSiv` | RFC 8452 | 32 / 16 | 12 | 16 | `2^36` bytes | `2^48` per derived key (per-nonce key derivation) | only reveals equality of `(AAD, plaintext)` |
| `ChaCha20Poly1305` | RFC 8439 | 32 | 12 | 16 | `2^38 - 64` bytes (`274 877 906 880`) | `2^32` random nonces | catastrophic |
| `XChaCha20Poly1305` | draft-irtf-cfrg-xchacha | 32 | 24 (HChaCha20 subkey from first 16 B) | 16 | `2^38 - 64` bytes | `2^80`-ish random-safe | catastrophic but random-nonce safe |
| `Aes128Ccm` / `Aes256Ccm` | SP 800-38C, RFC 3610 | 16 / 32 | 7..13 (`L = 15 - n`) | 4,6,8,10,12,14,16 | `2^(8L) - 1` bytes | nonce uniqueness required | catastrophic; two-pass, not online |
| `Aes128Ocb3` / `Aes256Ocb3` | RFC 7253 | 16 / 32 | 1..15 (12 recommended) | up to 16 | `2^48` blocks | nonce uniqueness required | catastrophic |
| `AesSiv` (CMAC-SIV) | RFC 5297 | 32 / 48 / 64 (two keys) | none; up to 126 AAD components | 16 (synthetic IV) | `2^64` bits | unlimited | deterministic; leaks equality only |
| `Aegis128L` / `Aegis256` | draft-irtf-cfrg-aegis-aead | 16 / 32 | 16 / 32 | 16 or 32 | `2^61` bytes | `2^48` (128L) / `2^64` (256) | catastrophic |
| `Ascon128a` (`AsconAead128`) | NIST SP 800-232 | 16 | 16 | 16 | `2^64` bytes (practical) | `2^64` | catastrophic |
| `AesCtr` | SP 800-38A | 16 / 24 / 32 | 16 (128-bit counter block) | none | `2^128` blocks | n/a | key-stream reuse |
| `AesCbc` | SP 800-38A | 16 / 24 / 32 | 16 | none | multiple of 16 | n/a | leaks common prefix |
| `AesXts` | IEEE 1619 / SP 800-38E | 32 (AES-128) / 64 (AES-256) | 16 (tweak = sector number LE) | none | `2^20` blocks (16 MiB) per data unit | n/a | per-sector deterministic |
| `AesKeyWrap` KW / KWP | RFC 3394 / 5649, SP 800-38F | 16 / 24 / 32 | fixed ICV `A6A6A6A6A6A6A6A6` / `A65959A6 || len` | 8 (ICV) | KW: 16 B..2^48, multiple of 8; KWP: 1..2^32-1 | n/a | deterministic |
| `FpeFf1` | SP 800-38G | 16 / 24 / 32 | tweak 0..2^32 B | none | radix `2..65536`, `radix^len >= 1 000 000` | n/a | deterministic per tweak |
| `SecretBox` (XSalsa20-Poly1305) | NaCl / libsodium | 32 | 24 | 16 (prefix) | `2^64` bytes | random-safe | catastrophic |

> **PENDING CONVENTION (R2-F2-01)**: `@cfg(feature = "crypto_legacy")` is used as the gate for weak/legacy algorithms (replacing the undefined `$unsafe_legacy` flag of the earlier draft); the conventions define `@cfg(feature = "...")` predicates but no registry of crypto feature names. Proposed: package feature `crypto_legacy` of `std-crypto`, off by default, never enabled by any profile.

Tag lengths below 12 B are `ERR_CIPHER_BAD_TAG_LENGTH` unless the call is made under `@cfg(feature = "crypto_legacy")` (see gap R2-F2-01).

---

# 2. CORE TRAITS: `Aead`, `CipherAlgorithm`, `Mode`, CONTEXTS

```vetra
$enum: AeadAlg {
    Aes128Gcm,
    Aes256Gcm,
    Aes128GcmSiv,
    Aes256GcmSiv,      # RFC 8452: immune to catastrophic nonce reuse
    ChaCha20Poly1305,
    XChaCha20Poly1305, # 192-bit (24-byte) random-safe nonce
    Aes128Ccm,
    Aes256Ccm,
    Aes128Ocb3,
    Aes256Ocb3,
    Aegis128L,
    Aegis256,
    Ascon128a          # NIST SP 800-232 lightweight IoT/firmware AEAD (Ascon-AEAD128)
}

# Typed key. No Clone, no Display; $repr prints AeadKey(<redacted>). Memory is Zeroizing[...] in locked pages.
$struct: AeadKey {
    AeadAlg alg;
    Zeroizing[$buf[u8]] bytes;

    $static $fn:"generate"(AeadAlg alg, &mut OsCsprng rng) -> AeadKey;                # COMPUTE; fills key_len(alg) random bytes
    $static $fn:"from_bytes"(AeadAlg alg, &$buf[u8] raw) -> Result[AeadKey, CipherError];  # BadKeyLength on size mismatch
    $fn:"alg"(&self) -> AeadAlg;
}

# Uniform one-shot interface implemented by every AEAD type in section 3.
$trait: Aead {
    $static $fn:"key_len"() -> usize;
    $static $fn:"nonce_len"() -> usize;
    $static $fn:"tag_len"() -> usize;

    # Combined mode: output = ciphertext || tag. COMPUTE, in-lane, yields every 64 KiB.
    $fn:"seal"(&self, &$buf[u8] nonce, &$buf[u8] plaintext, &$buf[u8] aad) -> Result[$buf[u8], CipherError];
    $fn:"open"[$const_time](&self, &$buf[u8] nonce, &$buf[u8] ct_with_tag, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError];

    # Detached mode: tag returned separately (fixed 16 B arrays for the 16-byte-tag algorithms).
    $fn:"seal_detached"(&self, &$buf[u8] nonce, &mut $buf[u8] buffer, &$buf[u8] aad) -> Result[$buf[u8], CipherError];     # encrypts in place, returns tag
    $fn:"open_detached"[$const_time](&self, &$buf[u8] nonce, &mut $buf[u8] buffer, &$buf[u8] aad, &$buf[u8] tag) -> Result[void, CipherError]; # decrypts in place only after verification

    # ASYNC twins: identical parameters (inputs are moved into the task), result via $handle.
    $fn:"seal_async"(&self, $own $buf[u8] nonce, $own $buf[u8] plaintext, $own $buf[u8] aad) -> $handle[Result[$buf[u8], CipherError]];
    $fn:"open_async"(&self, $own $buf[u8] nonce, $own $buf[u8] ct_with_tag, $own $buf[u8] aad) -> $handle[Result[Zeroizing[$buf[u8]], CipherError]];
}

# --- PyCA-shaped algorithm / mode / context traits (used by the streaming `Cipher`, section 4) ---
$trait: CipherAlgorithm {
    $fn:"name"(&self) -> str;
    $fn:"key_sizes"(&self) -> $buf[usize];
    $fn:"key_size"(&self) -> usize;
}

$trait: BlockCipherAlgorithm : CipherAlgorithm {
    $fn:"block_size"(&self) -> usize;
}

$trait: Mode {
    $fn:"name"(&self) -> str;
    $fn:"validate_for_algorithm"(&self, &dyn CipherAlgorithm algorithm) -> Result[void, UnsupportedAlgorithm];
}

$trait: ModeWithInitializationVector : Mode { $fn:"initialization_vector"(&self) -> $buf[u8]; }
$trait: ModeWithTweak                : Mode { $fn:"tweak"(&self) -> $buf[u8]; }
$trait: ModeWithNonce                : Mode { $fn:"nonce"(&self) -> $buf[u8]; }
$trait: ModeWithAuthenticationTag    : ModeWithInitializationVector { $fn:"tag"(&self) -> Option[$buf[u8]]; $fn:"min_tag_length"(&self) -> usize; }

$trait: CipherContext {
    $fn:"update"(&mut self, &$buf[u8] data) -> Result[$buf[u8], AlreadyFinalized];
    $fn:"update_into"(&mut self, &$buf[u8] data, &mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];   # buf must be >= len(data) + block_size - 1
    $fn:"finalize"(&mut self) -> Result[$buf[u8], AlreadyFinalized];
    $fn:"finalize_into"(&mut self, &mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];
    $fn:"reset_nonce"(&mut self, &$buf[u8] nonce) -> Result[void, AlreadyFinalized];                       # CTR/ChaCha20 only: re-key the counter block without re-expanding keys
}

$trait: AEADCipherContext {
    $fn:"authenticate_additional_data"(&mut self, &$buf[u8] data) -> Result[void, AlreadyUpdated];        # must precede first update
}

$trait: AEADEncryptionContext : CipherContext, AEADCipherContext {
    $fn:"tag"(&self) -> Result[$buf[u8], NotYetFinalized];
}

$trait: AEADDecryptionContext : CipherContext, AEADCipherContext {
    $fn:"finalize_with_tag"(&mut self, &$buf[u8] tag) -> Result[$buf[u8], InvalidTag];
}
```

Contract notes for the traits:

- `Aead::seal` never reuses `nonce` state; the caller owns nonce uniqueness (section 8) except in `Aes256GcmSiv`/`AesSiv`, where reuse degrades gracefully.
- `open`/`open_detached` verify the tag in constant time **before** any plaintext byte is written to caller-visible memory; on failure the output buffer is zeroed and `CipherError::TagMismatch` is returned. `open_detached` therefore decrypts into a scratch region in `$tier1_secure_sram`-backed memory for inputs up to 64 KiB and for larger inputs uses the two-pass form (pass 1 = tag over ciphertext only, pass 2 = decrypt) which AEADs with online MAC (GCM, ChaCha20-Poly1305, OCB3, AEGIS) support natively; CCM is the exception and needs the plaintext once to compute its CBC-MAC, so CCM `open_detached` buffers (limit `64 MiB`, else `InputTooLong`).
- `$const_time` marks the function body as secret-label checked by the compiler (no secret-dependent branch/index/division; `ERR_SECENG_SECRET_BRANCH` otherwise).
- **Execution class**: all non-`_async` methods are `COMPUTE`; `*_async` are `ASYNC`. Dropping the returned `$handle` cancels at the next 64 KiB boundary and zeroizes the partial output.

---

# 3. AUTHENTICATED ENCRYPTION (`AEAD`)

## 3.1 Wire envelope and algorithm classes

```vetra
$struct: CiphertextEnvelope {
    u8 format_version;                 # 1
    AeadAlg alg;
    string key_id;                     # identifies the KEK/DEK generation (see rotation fsm, section 8.3)
    $buf[u8] nonce;
    $buf[u8] ciphertext_and_tag;

    $fn:"to_bytes"(&self) -> $buf[u8];
    $static $fn:"from_bytes"(&$buf[u8] wire) -> Result[CiphertextEnvelope, CipherError];   # EnvelopeMalformed on bad version/alg/length
    $fn:"aad_for_binding"(&self) -> $buf[u8];                  # format_version || alg || key_id || nonce, authenticated as AAD
}
```

Wire layout (big-endian): `version u8 | alg u8 | key_id_len u16 | key_id | nonce_len u8 | nonce | ct_len u32 | ct||tag`. The header bytes are included in the AAD so that an attacker cannot swap `alg` or `key_id` without tag failure (algorithm-confusion defence). `from_bytes` is `COMPUTE`, allocation-free validation, bounded by `ct_len <= 2^32 - 1`.

## 3.2 Concrete AEAD types

```vetra
$class: "Aes128Gcm" $impl Aead {
    $static $fn:"new"(&$buf[u8, 16] key) -> Aes128Gcm;
    $static $fn:"new_with_tag_len"(&$buf[u8, 16] key, usize tag_len) -> Result[Aes128Gcm, CipherError];   # 12..16 only
}
$class: "Aes256Gcm" $impl Aead {
    $static $fn:"new"(&$buf[u8, 32] key) -> Aes256Gcm;
    $static $fn:"new_with_tag_len"(&$buf[u8, 32] key, usize tag_len) -> Result[Aes256Gcm, CipherError];
    $fn:"seal_with_iv"(&self, &$buf[u8] iv_any_len, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], CipherError];  # non-96-bit IV via GHASH J0; legacy interop only
}

$class: "Aes256GcmSiv" $impl Aead {
    $static $fn:"new"(&$buf[u8, 32] key) -> Aes256GcmSiv;
    $fn:"seal_envelope"(&self, &$buf[u8] aad, &$buf[u8] plaintext, &mut NonceGuard guard) -> Result[CiphertextEnvelope, CipherError];
    $fn:"open_envelope"[$const_time](&self, &$buf[u8] aad, &CiphertextEnvelope env) -> Result[Zeroizing[$buf[u8]], CipherError];
}
$class: "Aes128GcmSiv" $impl Aead { $static $fn:"new"(&$buf[u8, 16] key) -> Aes128GcmSiv; }

$class: "ChaCha20Poly1305" $impl Aead {
    $static $fn:"new"(&$buf[u8, 32] key) -> ChaCha20Poly1305;
    $static $fn:"generate_key"(&mut OsCsprng rng) -> AeadKey;
}

$class: "XChaCha20Poly1305" $impl Aead {
    $static $fn:"new"(&$buf[u8, 32] key) -> XChaCha20Poly1305;
    $fn:"seal_random_nonce"(&self, &mut OsCsprng rng, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], CipherError]; # output = nonce(24) || ct || tag
    $fn:"open_prefixed_nonce"[$const_time](&self, &$buf[u8] nonce_ct_tag, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError];
}

$class: "Aes128Ccm" $impl Aead { $static $fn:"new"(&$buf[u8, 16] key, usize tag_len <- 16usize) -> Result[Aes128Ccm, CipherError]; }
$class: "Aes256Ccm" $impl Aead { $static $fn:"new"(&$buf[u8, 32] key, usize tag_len <- 16usize) -> Result[Aes256Ccm, CipherError]; }   # nonce_len in 7..13, set per call by len(nonce)

$class: "Aes128Ocb3" $impl Aead { $static $fn:"new"(&$buf[u8, 16] key, usize tag_len <- 16usize) -> Result[Aes128Ocb3, CipherError]; }
$class: "Aes256Ocb3" $impl Aead { $static $fn:"new"(&$buf[u8, 32] key, usize tag_len <- 16usize) -> Result[Aes256Ocb3, CipherError]; }

$class: "Aegis128L" $impl Aead { $static $fn:"new"(&$buf[u8, 16] key, usize tag_len <- 16usize) -> Result[Aegis128L, CipherError]; }   # tag_len 16 or 32
$class: "Aegis256"  $impl Aead { $static $fn:"new"(&$buf[u8, 32] key, usize tag_len <- 16usize) -> Result[Aegis256, CipherError]; }

$class: "Ascon128a" $impl Aead {
    $static $fn:"new"(&$buf[u8, 16] key) -> Ascon128a;
    # Convenience keeping the original fixed-size signatures:
    $static $fn:"seal_fixed"(&$buf[u8, 16] key, &$buf[u8, 16] nonce, &$buf[u8] pt, &$buf[u8] aad) -> $buf[u8];
    $static $fn:"open_fixed"[$const_time](&$buf[u8, 16] key, &$buf[u8, 16] nonce, &$buf[u8] ct_tag, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError];
}

# Deterministic AEAD (RFC 5297): no nonce; AAD is a vector of components; same input -> same output.
$class: "AesSiv" {
    $static $fn:"new"(&$buf[u8] key) -> Result[AesSiv, CipherError];                 # 32, 48 or 64 bytes (two AES keys)
    $static $fn:"generate_key"(u32 bit_length, &mut OsCsprng rng) -> AeadKey;       # 256, 384 or 512
    $fn:"encrypt"(&self, &$buf[u8] data, &$list<$buf[u8]> associated_data) -> Result[$buf[u8], CipherError];   # <= 126 components, else InputTooLong
    $fn:"decrypt"[$const_time](&self, &$buf[u8] data, &$list<$buf[u8]> associated_data) -> Result[Zeroizing[$buf[u8]], CipherError];
}
```

**Execution class**: `seal`/`open` = `COMPUTE`; `*_async` = `ASYNC`. **Complexity**: `O(n)` time, `O(1)` extra memory (detached/in-place) or `O(n)` output. **Thread-safety**: each type holds only expanded round keys (AES-256: 240 B; GHASH/POLYVAL `H` powers up to `H^8` = 128 B; ChaCha20: the 32 B key) and is `&self`-shared across routines; per-call state is stack-local.

## 3.3 PyCA-parity one-shot AEAD classes

These keep Python `cryptography.hazmat.primitives.ciphers.aead` signatures (nonce first, optional AAD) and return the PyCA exception structs of [`std-crypto-library.md`](std-crypto-library.md) section 2B instead of `CipherError`; they are thin adapters over section 3.2.

```vetra
$class: "AESGCM" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];                            # 128, 192, 256
    $static $fn:"new"(&$buf[u8] key) -> Result[AESGCM, InvalidKey];
    $fn:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "AESGCMSIV" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];
    $static $fn:"new"(&$buf[u8] key) -> Result[AESGCMSIV, InvalidKey];
    $fn:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "AESOCB3" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];
    $static $fn:"new"(&$buf[u8] key) -> Result[AESOCB3, InvalidKey];
    $fn:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];       # nonce 12..15 B
    $fn:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "AESSIV" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];                            # 256, 384, 512
    $static $fn:"new"(&$buf[u8] key) -> Result[AESSIV, InvalidKey];
    $fn:"encrypt"(&self, &$buf[u8] data, Option[$list<$buf[u8]>] associated_data) -> $buf[u8];
    $fn:"decrypt"(&self, &$buf[u8] data, Option[$list<$buf[u8]>] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "AESCCM" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];
    $static $fn:"new"(&$buf[u8] key, usize tag_length <- 16usize) -> Result[AESCCM, InvalidKey];
    $fn:"encrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&self, &$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "ChaCha20Poly1305Pyca" {                                                       # exported as ChaCha20Poly1305 inside $std::crypto::fernet-compat; native class above is the primary
    $static $fn:"generate_key"() -> $buf[u8];
    $static $fn:"new"(&$buf[u8] key) -> Result[ChaCha20Poly1305Pyca, InvalidKey];
    $fn:"encrypt"(&self, &$buf[u8, 12] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&self, &$buf[u8, 12] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
```

PyCA's `ChaCha20Poly1305` is the same algorithm as the native `ChaCha20Poly1305`; the adapter is named `ChaCha20Poly1305Pyca` to avoid a duplicate exported symbol (one authoritative `$export`, section 15) and is reached as `$std::crypto::cipher::pyca::ChaCha20Poly1305`.

---

# 4. STREAMING `Cipher`/`Mode`, BLOCK ALGORITHMS, LEGACY CIPHERS

```vetra
$class: "AES"       $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[AES, InvalidKey]; }          # 16/24/32-byte key chooses AES-128/192/256
$class: "AES128"    $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[AES128, InvalidKey]; }
$class: "AES256"    $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[AES256, InvalidKey]; }
$class: "Camellia"  $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[Camellia, InvalidKey]; }     # RFC 3713, 16/24/32
$class: "ARIA"      $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[ARIA, InvalidKey]; }         # RFC 5794 (KR), 16/24/32
$class: "SM4"       $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[SM4, InvalidKey]; }          # GB/T 32907, 16
$class: "TripleDES" $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[TripleDES, InvalidKey]; }    # 8/16/24, 64-bit block: Sweet32 limit 2^20 blocks/key (enforced)
$class: "ChaCha20"  $impl CipherAlgorithm      { $static $fn:"new"(&$buf[u8] key, &$buf[u8, 16] nonce) -> Result[ChaCha20, InvalidKey]; }   # PyCA nonce = 4-byte LE counter || 12-byte nonce
$class: "ChaCha12"  $impl CipherAlgorithm      { $static $fn:"new"(&$buf[u8] key, &$buf[u8, 16] nonce) -> Result[ChaCha12, InvalidKey]; }   # reduced-round, used by the CSPRNG
```

Each class implements `name`, `key_sizes`, `key_size` (and `block_size` for block ciphers) per the traits; the repeated one-line bodies of the earlier draft are replaced by this table of constants:

| Class | `name()` | `key_sizes()` (bytes) | `block_size()` (bits) |
| :--- | :--- | :--- | :---: |
| `AES` | `"AES"` | 16, 24, 32 | 128 |
| `AES128` / `AES256` | `"AES"` | 16 / 32 | 128 |
| `Camellia` | `"camellia"` | 16, 24, 32 | 128 |
| `ARIA` | `"ARIA"` | 16, 24, 32 | 128 |
| `SM4` | `"sm4"` | 16 | 128 |
| `TripleDES` | `"3DES"` | 8, 16, 24 | 64 |
| `ChaCha20` / `ChaCha12` | `"ChaCha20"` / `"ChaCha12"` | 32 | stream |

**Decrepit / legacy ciphers** (PyCA `hazmat.decrepit.ciphers.algorithms`): `CAST5` (RFC 2144, 5..16 B key, 64-bit block), `SEED` (RFC 4269, 16 B, 128-bit block), `Blowfish` (4..56 B, 64-bit block), `ARC4` (RC4: 5..32 B; stream; biased keystream), `IDEA` (16 B, 64-bit block), plus `RC2`/`DES` for PKCS#12 and legacy SSH/ZIP interop. They exist only for protocol interop: construction requires `@cfg(feature = "crypto_legacy")` (gap R2-F2-01); without it `new` returns `UnsupportedAlgorithm` with `_Reasons::UNSUPPORTED_CIPHER`, and with it every call logs a `$lint` deprecation. 64-bit-block ciphers are limited to `2^20` blocks per key (birthday bound) and `RC4`/`ARC4` is never offered in an AEAD or TLS mode. ECB, CBC without MAC, CFB, OFB are `$deprecated`-tagged security-wise but kept (needed for FIPS vectors and file-format interop).

```vetra
$class: "CAST5"    $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[CAST5, InvalidKey]; }
$class: "SEED"     $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[SEED, InvalidKey]; }
$class: "Blowfish" $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[Blowfish, InvalidKey]; }
$class: "ARC4"     $impl CipherAlgorithm      { $static $fn:"new"(&$buf[u8] key) -> Result[ARC4, InvalidKey]; }
$class: "IDEA"     $impl BlockCipherAlgorithm { $static $fn:"new"(&$buf[u8] key) -> Result[IDEA, InvalidKey]; }

# --- Modes ---
$class: "CBC"  $impl ModeWithInitializationVector { $static $fn:"new"(&$buf[u8] iv) -> CBC; }
$class: "CTR"  $impl ModeWithNonce                { $static $fn:"new"(&$buf[u8] nonce) -> CTR; }      # full 16-byte counter block, big-endian increment of the whole block
$class: "OFB"  $impl ModeWithInitializationVector { $static $fn:"new"(&$buf[u8] iv) -> OFB; }
$class: "CFB"  $impl ModeWithInitializationVector { $static $fn:"new"(&$buf[u8] iv) -> CFB; }        # CFB128
$class: "CFB8" $impl ModeWithInitializationVector { $static $fn:"new"(&$buf[u8] iv) -> CFB8; }
$class: "XTS"  $impl ModeWithTweak                { $static $fn:"new"(&$buf[u8, 16] tweak) -> XTS; }  # algorithm key must be 2x key size (AES-256: 64 B)
$class: "ECB"  $impl Mode                         { $static $fn:"new"() -> ECB; }
$class: "GCM"  $impl ModeWithAuthenticationTag {
    $static $fn:"new"(&$buf[u8] iv, Option[$buf[u8]] tag <- None, usize min_tag_length <- 16usize) -> GCM;   # tag required for decryption, None for encryption
    $fn:"tag"(&self) -> Option[$buf[u8]];
    $fn:"min_tag_length"(&self) -> usize;
}
$class: "CCM"  $impl ModeWithAuthenticationTag { $static $fn:"new"(&$buf[u8] nonce, usize tag_length <- 16usize, u64 message_length) -> CCM; }   # CCM needs total length up front
$class: "OCB3" $impl ModeWithAuthenticationTag { $static $fn:"new"(&$buf[u8] nonce, Option[$buf[u8]] tag <- None) -> OCB3; }
```

Mode validation (`validate_for_algorithm`): `CBC`/`OFB`/`CFB`/`CFB8`/`GCM`/`CCM` require `len(iv) == block_size/8` (GCM accepts 8..128 B IVs but warns for non-12), `CTR` requires `len(nonce) == block_size/8`, `XTS` requires `AES` with a 32- or 64-byte key whose halves differ, `ECB`/`CBC`/`CTR`/`OFB`/`CFB` reject `ChaCha20`; violations return `UnsupportedAlgorithm` (`_Reasons::UNSUPPORTED_CIPHER`).

```vetra
$class: "Cipher" {
    $static $fn:"new"(&dyn CipherAlgorithm algorithm, Option[&dyn Mode] mode) -> Result[Cipher, UnsupportedAlgorithm];
    $fn:"encryptor"(&self) -> Result[$own dyn CipherContext, UnsupportedAlgorithm];
    $fn:"decryptor"(&self) -> Result[$own dyn CipherContext, UnsupportedAlgorithm];
    $fn:"aead_encryptor"(&self) -> Result[$own dyn AEADEncryptionContext, UnsupportedAlgorithm];
    $fn:"aead_decryptor"(&self) -> Result[$own dyn AEADDecryptionContext, UnsupportedAlgorithm];
}
```

`update` is `COMPUTE`; a context is `&mut self` exclusive (one routine at a time). A context consumed by `finalize` rejects any later call with `AlreadyFinalized`; `authenticate_additional_data` after the first `update` returns `AlreadyUpdated`; `tag` before `finalize` returns `NotYetFinalized`. A GCM decryptor releases plaintext from `update` **before** the tag is known (this is inherent to the streaming PyCA API); Vetra therefore marks `AEADDecryptionContext::update` output as `$tainted` until `finalize_with_tag` succeeds, and the documented safe path for untrusted data is `Aead::open` or `StreamOpener` (section 6).

| Streaming mode | Parallelizable (enc/dec) | Padding | Error propagation | Notes |
| :--- | :---: | :---: | :--- | :--- |
| `CTR` | yes / yes | none | bit-flip maps 1:1 | random-access seek via `reset_nonce` + block offset |
| `CBC` | no / yes | PKCS#7 etc. required | 1 block + 1 bit | padding-oracle prone; use encrypt-then-MAC |
| `CFB`/`CFB8` | no / yes | none | next block / next 16 bytes | CFB8 is 8x slower |
| `OFB` | key stream precomputable | none | 1:1 | |
| `ECB` | yes / yes | required | none | leaks equal blocks; interop only |
| `GCM`/`CCM`/`OCB3` | GCM yes, CCM no | none | whole-message tag | see section 3 |

---

# 5. DISK ENCRYPTION (XTS), KEY WRAP, FPE, PADDING

```vetra
# IEEE 1619 / NIST SP 800-38E sector-tweaked disk encryption. Key = two independent AES keys.
$class: "AesXts" {
    $static $fn:"new"(&$buf[u8] xts_key) -> Result[AesXts, CipherError];              # 32 B (AES-128-XTS) or 64 B (AES-256-XTS); equal halves -> KeyHalvesEqual
    $fn:"encrypt_sector"(&self, u64 sector_lba, &mut $buf[u8] sector_512_or_4096) -> Result[void, CipherError];   # in place; >= 16 B; ciphertext stealing for non-multiples
    $fn:"decrypt_sector"(&self, u64 sector_lba, &mut $buf[u8] sector_512_or_4096) -> Result[void, CipherError];
    $fn:"encrypt_extent_async"(&self, u64 first_lba, u32 sector_size, $own $buf[u8] data) -> $handle[Result[$buf[u8], CipherError]];   # bulk, parallel over sectors
    $fn:"decrypt_extent_async"(&self, u64 first_lba, u32 sector_size, $own $buf[u8] data) -> $handle[Result[$buf[u8], CipherError]];
}
```

XTS has no integrity: a flipped ciphertext bit randomizes one 16-byte block of plaintext. Use it for at-rest block devices only; for authenticated storage use per-extent AEAD with the extent index in AAD. The sector number is encoded little-endian into the 128-bit tweak; data units larger than `2^20` blocks (16 MiB) return `InputTooLong`. XTS decrypt of N sectors parallelizes perfectly (`$tc` fan-out), which is why the extent API is `ASYNC`.

```vetra
# RFC 3394 (KW) / RFC 5649 (KWP) / NIST SP 800-38F
$class: "AesKeyWrap" {
    $static $fn:"wrap"(&$buf[u8] kek, &$buf[u8] raw_key_material) -> Result[$buf[u8], CipherError];                # KW: input >= 16 B and multiple of 8
    $static $fn:"unwrap"[$const_time](&$buf[u8] kek, &$buf[u8] wrapped) -> Result[Zeroizing[$buf[u8]], CipherError];
    $static $fn:"wrap_kwp"(&$buf[u8] kek, &$buf[u8] raw_key_material) -> Result[$buf[u8], CipherError];            # KWP: any length 1..2^32-1
    $static $fn:"unwrap_kwp"[$const_time](&$buf[u8] kek, &$buf[u8] wrapped) -> Result[Zeroizing[$buf[u8]], CipherError];
}

# NIST SP 800-38G format-preserving encryption. FF1 (10 Feistel rounds). FF3-1 only under crypto_legacy (see below).
$class: "FpeFf1" {
    $static $fn:"new"(&$buf[u8] key, u32 radix) -> Result[FpeFf1, CipherError];            # radix 2..65536; key 16/24/32 B
    $fn:"encrypt_digits"(&self, &$buf[u8] tweak, string plaintext_digits) -> Result[string, CipherError];
    $fn:"decrypt_digits"(&self, &$buf[u8] tweak, string ciphertext_digits) -> Result[string, CipherError];
    $fn:"encrypt_symbols"(&self, &$buf[u8] tweak, &$buf[u32] symbols) -> Result[$buf[u32], CipherError];
    $fn:"decrypt_symbols"(&self, &$buf[u8] tweak, &$buf[u32] symbols) -> Result[$buf[u32], CipherError];
}

$class: "AesCbc" {
    $static $fn:"encrypt_pkcs7"(&$buf[u8] key, &$buf[u8, 16] iv, &$buf[u8] pt) -> Result[$buf[u8], CipherError];
    $static $fn:"decrypt_pkcs7_ct"[$const_time](&$buf[u8] key, &$buf[u8, 16] iv, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], CipherError]; # constant-time padding check
    $static $fn:"encrypt_then_mac"(&$buf[u8] enc_key, &$buf[u8] mac_key, &$buf[u8, 16] iv, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], CipherError];   # AES-CBC + HMAC-SHA-256, tag verified before any decrypt
    $static $fn:"open_then_mac"[$const_time](&$buf[u8] enc_key, &$buf[u8] mac_key, &$buf[u8] wire, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError];
}

$class: "AesCtr" {
    $static $fn:"new"(&$buf[u8] key, &$buf[u8, 16] nonce) -> Result[AesCtr, CipherError];
    $fn:"process"(&mut self, &$buf[u8] data) -> $buf[u8];                          # XOR key stream; same call encrypts and decrypts
    $fn:"seek_block"(&mut self, u64 block_index);                                  # random access
}
```

FPE specifics: FF1 requires `radix^minlen >= 1 000 000` (domain at least one million values), `2 <= minlen <= maxlen <= 2^32 - 1`; shorter inputs return `FpeDomainViolation`. A tweak is public context (e.g. last-4 digits or an account id) and **must** vary per record, else equal plaintexts in the same domain encrypt equally. FF3-1 (56-bit tweak, 8 rounds) is practically broken by Beyne (2021) and is dropped from the draft SP 800-38G rev. 1, so `FpeFf31` is provided only inside `@cfg(feature = "crypto_legacy")`. FPE is deterministic and unauthenticated; it is **not** a substitute for AEAD of free-form data. Execution class: `COMPUTE` (`O(rounds * len)`, `rounds = 10`, each round one AES-CBC-MAC PRF call), no async twin needed because each call is microseconds.

**Padding** (PyCA `padding`, RFC 5652 section 6.3, ISO/IEC 7816-4, ANSI X9.23, ISO 10126, zero padding):

```vetra
$enum: Padding : u8 { Pkcs7 = 0, Iso7816 = 1, AnsiX923 = 2, Iso10126 = 3, Zero = 4, None = 5 }

$trait: PaddingContext {
    $fn:"update"(&mut self, &$buf[u8] data) -> Result[$buf[u8], AlreadyFinalized];
    $fn:"finalize"(&mut self) -> Result[$buf[u8], AlreadyFinalized];
}

$class: "PKCS7" {
    $static $fn:"new"(usize block_size_bits) -> Result[PKCS7, InvalidKey];          # 8..2040, multiple of 8 (PyCA convention: bits)
    $fn:"padder"(&self) -> $own dyn PaddingContext;
    $fn:"unpadder"(&self) -> $own dyn PaddingContext;                                # finalize() fails with ValueError-equivalent BadPadding (constant time)
}
$class: "ANSIX923" {
    $static $fn:"new"(usize block_size_bits) -> Result[ANSIX923, InvalidKey];
    $fn:"padder"(&self) -> $own dyn PaddingContext;
    $fn:"unpadder"(&self) -> $own dyn PaddingContext;
}

$class: "PaddingScheme" {
    $static $fn:"pad"(Padding mode, &$buf[u8] data, u32 block_bytes) -> $buf[u8];
    $static $fn:"unpad"[$const_time](Padding mode, &$buf[u8] data, u32 block_bytes) -> Result[$buf[u8], CipherError];   # BadPadding; no length oracle
}
```

PKCS#7 always adds 1..block bytes (a full block when the input is already aligned), value of each pad byte = pad length. `unpad` inspects all trailing `block` bytes with masked arithmetic so the loop count never depends on the pad value.

**Key wrap functions** (PyCA `keywrap`; keys in bytes, KEK 16/24/32):

```vetra
$fn:"aes_key_wrap"(&$buf[u8] wrapping_key, &$buf[u8] key_to_wrap) -> Result[$buf[u8], InvalidKey];
$fn:"aes_key_unwrap"(&$buf[u8] wrapping_key, &$buf[u8] wrapped_key) -> Result[$buf[u8], InvalidUnwrap];
$fn:"aes_key_wrap_with_padding"(&$buf[u8] wrapping_key, &$buf[u8] key_to_wrap) -> Result[$buf[u8], InvalidKey];
$fn:"aes_key_unwrap_with_padding"(&$buf[u8] wrapping_key, &$buf[u8] wrapped_key) -> Result[$buf[u8], InvalidUnwrap];
```

All are `COMPUTE` (`O(6 * n/8)` AES invocations for KW). `unwrap` on ICV mismatch returns `KeyWrapIntegrity`/`InvalidUnwrap` and zeroizes the scratch.

---

# 6. STREAM CIPHERS, `SecretBox`, SEGMENTED STREAMS

```vetra
$class: "XSalsa20" {
    $static $fn:"new"(&$buf[u8, 32] key, &$buf[u8, 24] nonce) -> XSalsa20;
    $fn:"xor_keystream"(&mut self, &$buf[u8] input) -> $buf[u8];
}
$class: "Salsa20" { $static $fn:"new"(&$buf[u8, 32] key, &$buf[u8, 8] nonce) -> Salsa20; $fn:"xor_keystream"(&mut self, &$buf[u8] input) -> $buf[u8]; }

# NaCl / libsodium crypto_secretbox (XSalsa20-Poly1305), wire = tag(16) || ciphertext
$class: "SecretBox" {
    $static $fn:"new"(&$buf[u8, 32] key) -> SecretBox;
    $fn:"seal"(&self, &$buf[u8, 24] nonce, &$buf[u8] plaintext) -> $buf[u8];
    $fn:"open"[$const_time](&self, &$buf[u8, 24] nonce, &$buf[u8] boxed) -> Result[Zeroizing[$buf[u8]], CipherError];
}

$enum: StreamAlg { XChaCha20Poly1305Stream, AesGcmHkdfStream, AesCtrHmacStream }

# STREAM construction (Hoang-Reyhanitabar-Rogaway-Vizar): per-segment nonce = prefix || counter(32/64 b) || last_flag.
$class: "StreamSealer" {
    # Tink StreamingAead / libsodium secretstream / Java AEAD streaming
    $static $fn:"new"(&AeadKey key, StreamAlg alg <- StreamAlg::XChaCha20Poly1305Stream, u32 segment_size <- 65536u) -> Result[(StreamSealer, $buf[u8]), CipherError];   # returns header (random nonce prefix / HKDF salt)
    $fn:"seal_segment"(&mut self, &$buf[u8] pt, &$buf[u8] aad, bool last) -> Result[$buf[u8], CipherError];
    $fn:"seal_segment_async"(&mut self, $own $buf[u8] pt, $own $buf[u8] aad, bool last) -> $handle[Result[$buf[u8], CipherError]];   # ordering preserved: counter assigned at call time
    $fn:"rekey"(&mut self) -> Result[void, CipherError];            # secretstream REKEY tag: ratchet key and reset counter
}
$class: "StreamOpener" {
    $static $fn:"new"(&AeadKey key, StreamAlg alg, &$buf[u8] header) -> Result[StreamOpener, CipherError];
    $fn:"open_segment"[$const_time](&mut self, &$buf[u8] ct, &$buf[u8] aad) -> Result[($buf[u8], bool), CipherError];  # truncation detected via `last` flag
    $fn:"open_segment_async"(&mut self, $own $buf[u8] ct, $own $buf[u8] aad) -> $handle[Result[($buf[u8], bool), CipherError]];
}
```

Guarantees: segment reordering, duplication, deletion in the middle and truncation after any segment all fail the tag (`SegmentOrder` for counter/last-flag violations, `TagMismatch` otherwise) because the counter and the `last` bit are in the nonce. Default segment 64 KiB (`4096 B` minimum, `2^24 - 1` maximum); ciphertext segment = `segment_size + 16`. Memory: one segment of working state (`O(segment_size)`), not the full message.

Adapters for the async streaming layer:

```vetra
$trait: ChunkSource { $fn:"read_chunk"(&mut self, u32 max_bytes) -> $handle[Result[$buf[u8], CipherError]]; }   # empty = EOF
$trait: ChunkSink   { $fn:"write_chunk"(&mut self, $own $buf[u8] data) -> $handle[Result[void, CipherError]]; }

$class: "SealingWriter" {          # Java CipherOutputStream analogue, but fail-closed
    $static $fn:"new"(&AeadKey key, $own dyn ChunkSink sink, StreamAlg alg <- StreamAlg::XChaCha20Poly1305Stream) -> $handle[Result[SealingWriter, CipherError]];
    $fn:"write"(&mut self, &$buf[u8] data) -> $handle[Result[usize, CipherError]];
    $fn:"finish"(&mut self) -> $handle[Result[void, CipherError]];         # emits the final (last == true) segment, then zeroizes
}
$class: "OpeningReader" {
    $static $fn:"new"(&AeadKey key, $own dyn ChunkSource src, StreamAlg alg) -> $handle[Result[OpeningReader, CipherError]];
    $fn:"read"(&mut self, u32 max_bytes) -> $handle[Result[$buf[u8], CipherError]];   # returns only authenticated plaintext; EOF is signalled only after the authenticated last segment
}
```

**Execution class**: `ChunkSource`/`ChunkSink` calls are `ASYNC` (I/O); the cipher work per segment is `COMPUTE`. A truncated file therefore errors with `TagMismatch`/`SegmentOrder` at the point of truncation instead of silently yielding a short plaintext (the CipherInputStream hazard). See [`std-file-archive-bundle-library.md`](../file/std-file-archive-bundle-library.md) for encrypted archive members.

---

# 7. `Fernet` / `MultiFernet`

PyCA `cryptography.fernet`. Token (all fields big-endian): `0x80 | timestamp u64 | IV[16] | AES-128-CBC(PKCS#7) ciphertext | HMAC-SHA256[32]`; the HMAC covers everything before it; the 32-byte key is `signing_key[16] || encryption_key[16]`; the text form is URL-safe base64 **with** padding. A token timestamped more than 60 s in the future is rejected (clock-skew rule).

```vetra
$class: "Fernet" {
    $static $fn:"generate_key"(&mut OsCsprng rng) -> Zeroizing[string];                 # base64url(32 random bytes)
    $static $fn:"new"(&$buf[u8] key_b64url) -> Result[Fernet, InvalidKey];
    $static $fn:"from_raw_key"(&$buf[u8, 32] key) -> Fernet;
    $fn:"encrypt"(&self, &$buf[u8] data) -> $buf[u8];                                    # token as ASCII bytes
    $fn:"encrypt_at_time"(&self, &$buf[u8] data, u64 current_time) -> $buf[u8];
    $fn:"decrypt"(&self, &$buf[u8] token, Option[u64] ttl <- None) -> Result[$buf[u8], InvalidToken];
    $fn:"decrypt_at_time"(&self, &$buf[u8] token, Option[u64] ttl, u64 current_time) -> Result[$buf[u8], InvalidToken];
    $fn:"extract_timestamp"(&self, &$buf[u8] token) -> Result[u64, InvalidToken];
}

$class: "MultiFernet" {
    $static $fn:"new"($list[Fernet] fernets) -> Result[MultiFernet, InvalidKey];        # empty list -> InvalidKey; first key encrypts, all may decrypt
    $fn:"encrypt"(&self, &$buf[u8] msg) -> $buf[u8];
    $fn:"encrypt_at_time"(&self, &$buf[u8] msg, u64 current_time) -> $buf[u8];
    $fn:"rotate"(&self, &$buf[u8] msg) -> Result[$buf[u8], InvalidToken];                # decrypt with any key (no TTL), re-encrypt with the primary key at the original timestamp
    $fn:"decrypt"(&self, &$buf[u8] msg, Option[u64] ttl <- None) -> Result[$buf[u8], InvalidToken];
    $fn:"decrypt_at_time"(&self, &$buf[u8] msg, Option[u64] ttl, u64 current_time) -> Result[$buf[u8], InvalidToken];
    $fn:"extract_timestamp"(&self, &$buf[u8] msg) -> Result[u64, InvalidToken];
}
```

The native-error mapping is `TokenExpired`/`TokenMalformed` (both map to `InvalidToken`). `Fernet` is `COMPUTE` (tokens are small; messages above 64 KiB are an anti-pattern - Fernet is not streaming and holds the whole message in memory, `O(n)`). Expired-token and bad-HMAC failures take the same code path and the HMAC is verified (constant time) **before** the ciphertext is touched or the timestamp is trusted.

---

# 8. NONCE POLICY, `NonceGuard`, KEY-ROTATION `$stmac`, KEY COMMITMENT

## 8.1 Nonce construction

| Strategy | Algorithms | Rule |
| :--- | :--- | :--- |
| Counter (`NonceCounter`) | GCM, ChaCha20-Poly1305, CCM, OCB3 | 96-bit nonce = `sender_prefix(32) || counter(64)`; fail at `2^64 - 1` (`CounterExhausted`) |
| Random | `XChaCha20Poly1305`, `Aes256GcmSiv`, `AesSiv` (none), `SecretBox` | 192-bit random safe forever; 96-bit random only for `< 2^32` messages per key |
| Derived (TLS 1.3 style) | all 96-bit | `nonce = static_iv XOR counter` |
| Misuse-resistant | `Aes256GcmSiv`, `AesSiv`, `Aegis` with deterministic header | reuse reveals only equality |

```vetra
$class: "NonceGuard" {
    $static $fn:"new_monotonic_96"(u32 sender_prefix) -> NonceGuard;
    $fn:"next_nonce_12"(&mut self) -> Result[$buf[u8, 12], CipherError];             # CounterExhausted before 2^64 wrap
    $fn:"remember"(&mut self, &AeadKey key, &$buf[u8] nonce) -> Result[void, CipherError];   # explicit reuse check for externally-supplied nonces (NonceReuse)
    $fn:"messages_sealed"(&self) -> u64;
    $fn:"fork_epoch_check"(&mut self) -> Result[void, CipherError];                 # fails after VM snapshot-restore / fork (epoch changed): counters could repeat
}
$class: "NonceCounter" {
    $static $fn:"new"(u32 prefix, u64 start <- 0u) -> NonceCounter;
    $fn:"next"(&mut self) -> Result[$buf[u8, 12], CipherError];
}
$class: "KeyUsageMeter" {                                      # SP 800-38D invocation / byte caps per key
    $static $fn:"for_alg"(AeadAlg alg, bool random_nonces) -> KeyUsageMeter;
    $fn:"record"(&mut self, u64 bytes) -> Result[KeyUsageState, CipherError];   # KeyUsageLimit at 100%; soft threshold at 90%
}
$enum: KeyUsageState { Ok, SoftLimit, HardLimit }
```

`NonceGuard` state lives in the owning routine (no global table); its `remember` window is a 2^20-entry Bloom+exact ring and does not replace unique-nonce design.

## 8.2 Key commitment

GCM, GCM-SIV, ChaCha20-Poly1305, OCB3 are **not key-committing**: one ciphertext can authenticate under two keys (partitioning-oracle attacks on password-derived keys). Wrap with:

```vetra
$class: "CommittingAead" {
    $static $fn:"new"(AeadAlg alg, &AeadKey key) -> CommittingAead;      # derives (enc_key, commit_tag) = HKDF-SHA-256(key, "vetra-commit-v1", nonce)
    $fn:"seal"(&self, &$buf[u8] nonce, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], CipherError];   # output = commitment(32) || ct || tag
    $fn:"open"[$const_time](&self, &$buf[u8] nonce, &$buf[u8] wire, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError]; # KeyCommitmentFailure when the commitment mismatches
}
```

`Aegis128L`/`Aegis256` with the 256-bit tag and `AesSiv` are key-committing in practice; the table of section 1 flags only the ones that are not.

## 8.3 Key rotation lifecycle (`$stmac`)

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
```

Events `threshold_90pct` is raised by `KeyUsageMeter::record` returning `KeyUsageState::SoftLimit`; `grace_expired` triggers `zeroize_now` (the only SYNC-GATE of the lifecycle). Encryption is refused (`KeyUsageLimit`) in every state except `$state_sym_key_active` and `$state_sym_soft_limit`; `decrypt_only` still opens old envelopes by `key_id`.

---

# 9. VAES/PCLMUL PIPELINE AND PLATFORM NOTES

```vetra
$struct: $state_sym_tag_tamper_fault {
    string key_id;
    u64 rejected_ciphertexts_count;
    bool zeroed_output_buffer;
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "seal_vaes_pclmul_pipeline"(&$buf[u8, 32] key, &$buf[u8] aad, &$buf[u8] plaintext, &mut NonceGuard guard) -> Result[CiphertextEnvelope, CipherError] {
    $pl: (serial, SIME) {
        $stage: "expand_aes256_round_keys_and_polyval_h" {
            # Hardware AESKEYGENASSIST + POLYVAL key setup
        }
        $stage: "vaes_4block_parallel_ctr_and_ghash" {
            # Interleaved 4-block VAES + VPCLMULQDQ Karatsuba reduction
        }
    }
    $ret Aes256GcmSiv::new(key).seal_envelope(aad, plaintext, guard);
}
```

| Platform | Selected implementation | Notes |
| :--- | :--- | :--- |
| x86-64 + AES-NI + PCLMULQDQ | 4-way (8-way with VAES-256, 16-way VAES-512) interleaved AES-CTR + aggregated-reduction GHASH | detected once by `HardwareCryptoCaps::detect` |
| ARM64 + FEAT_AES/PMULL | `AESE/AESMC` pairs fused, `PMULL/PMULL2` GHASH; SVE2-AES on Neoverse V2+ | |
| ChaCha20 | AVX-512 (16 blocks), AVX2 (8), NEON (4), scalar | Poly1305 in 26-bit limbs or 44-bit with `MULX` |
| Fallback | bitsliced (BS-AES, 8 blocks in 128-bit lanes) constant-time AES, `CLMUL`-free table-less GHASH (Karatsuba on 64x64 via `$const_time` multiply) | T-table AES is never used (cache timing) |
| GPU/TPU | none for secret keys by default; `seal_async` may use QAT/GPU **only** with an explicit `AccelPolicy::AllowDevice` for non-secret-sized batches | keys never leave `$tier1_secure_sram` otherwise |
| Ascon | 64-bit and bit-interleaved 32-bit; tiny code size for MCU targets | |

The tier hint `vmem_tier($tier0_cache)` pins the round-key schedule and `H` powers in the L1-resident working set; they are never spilled outside `$tier1_secure_sram`/locked pages (secret stack arena wipes spills).

---

# 10. ERRORS (`CipherError`) AND PYCA EXCEPTION MAPPING

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CipherError` -> `@error_band("E7420..E7449")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7420..E7449")
$enum: CipherError : u16 {
    BadKeyLength        = 7420,   # ERR_CIPHER_BAD_KEY_LENGTH: not 16/24/32 (AES) or 32 (ChaCha20) bytes
    BadNonceLength      = 7421,   # ERR_CIPHER_BAD_NONCE_LENGTH: GCM 12 B (other lengths only via GHASH path), XChaCha 24 B, CCM 7..13 B
    TagMismatch         = 7422,   # ERR_CIPHER_TAG_MISMATCH: AEAD authentication failure: NO plaintext is released
    NonceReuse          = 7423,   # ERR_CIPHER_NONCE_REUSE: NonceGuard detected repeated (key, nonce) pair
    CounterExhausted    = 7424,   # ERR_CIPHER_COUNTER_EXHAUSTED: GCM 2^32-2 blocks per nonce / ChaCha20 2^32 blocks exceeded
    InputTooLong        = 7425,   # ERR_CIPHER_INPUT_TOO_LONG: GCM plaintext > 2^36-32 bytes; CCM length field overflow
    BadPadding          = 7426,   # ERR_CIPHER_BAD_PADDING: PKCS#7/ISO 7816-4/ANSI X9.23 invalid (returned as TagMismatch-equivalent on the wire)
    BlockMisaligned     = 7427,   # ERR_CIPHER_BLOCK_MISALIGNED: ECB/CBC/XTS input not multiple of block size (XTS needs >= 16 B)
    KeyWrapIntegrity    = 7428,   # ERR_CIPHER_KEY_WRAP_INTEGRITY: RFC 3394 IV check failed
    FpeDomainViolation  = 7429,   # ERR_CIPHER_FPE_DOMAIN_VIOLATION: symbol outside radix, or length outside [min,max]
    TokenExpired        = 7430,   # ERR_CIPHER_TOKEN_EXPIRED: Fernet TTL exceeded
    TokenMalformed      = 7431,   # ERR_CIPHER_TOKEN_MALFORMED
    BadTagLength        = 7432,   # ERR_CIPHER_BAD_TAG_LENGTH: tag length not allowed for the algorithm (GCM 12..16, CCM even 4..16, ...)
    KeyCommitmentFailure = 7433,  # ERR_CIPHER_KEY_COMMITMENT_FAILURE: CommittingAead commitment mismatch
    LegacyDisabled      = 7434,   # ERR_CIPHER_LEGACY_DISABLED: legacy cipher/mode without feature crypto_legacy
    SegmentOrder        = 7435,   # ERR_CIPHER_SEGMENT_ORDER: STREAM segment counter / last-flag violation (reorder, truncation)
    KeyHalvesEqual      = 7436,   # ERR_CIPHER_KEY_HALVES_EQUAL: XTS key halves identical (SP 800-38E)
    KeyUsageLimit       = 7437,   # ERR_CIPHER_KEY_USAGE_LIMIT: per-key invocation/byte cap reached; rotate
    EnvelopeMalformed   = 7438,   # ERR_CIPHER_ENVELOPE_MALFORMED: unknown version/alg, bad lengths
    ForkEpochChanged    = 7439,   # ERR_CIPHER_FORK_EPOCH_CHANGED: process forked / VM restored; counters may repeat
    Cancelled           = 7440    # ERR_CIPHER_CANCELLED: async seal/open handle dropped or cancelled
}
```

| `CipherError` | PyCA exception returned by the PyCA-parity classes | Code |
| :--- | :--- | :---: |
| `BadKeyLength`, `KeyHalvesEqual` | `InvalidKey` | E7005 |
| `TagMismatch`, `KeyCommitmentFailure` | `InvalidTag` | E7002 |
| `TokenExpired`, `TokenMalformed` | `InvalidToken` | E7004 |
| `KeyWrapIntegrity` | `InvalidUnwrap` | E7006 |
| `LegacyDisabled`, unsupported mode combination | `UnsupportedAlgorithm` (`_Reasons::UNSUPPORTED_CIPHER`) | E7001 |
| context reuse after `finalize` | `AlreadyFinalized` | E7007 |
| `authenticate_additional_data` after `update` | `AlreadyUpdated` | E7008 |
| `tag` before `finalize` | `NotYetFinalized` | E7009 |

Newly added variants in this revision: `BadTagLength`..`Cancelled` (7432-7440); the band `E7420..E7449` still has 9 free codes.

---

# 11. NORMATIVE SAFETY RULES, OWNERSHIP, THREAD-SAFETY, EDGE CASES

## 11.1 Rules

1. **Release-after-verify**: every `open`/`decrypt` AEAD function authenticates before writing a single plaintext byte to the caller buffer; on failure the output buffer is zeroed and `CipherError::TagMismatch` is returned. There is no "unauthenticated decrypt" API for AEAD ciphers (cf. Java `Cipher.update()` streaming-before-tag, CVE class in C APIs); the PyCA streaming `AEADDecryptionContext` is the sole exception and marks its output `$tainted`.
2. **Padding-oracle resistance**: unauthenticated CBC (`AesCbc::encrypt_pkcs7`/`decrypt_pkcs7_ct`) is exposed only under `$std::crypto::cipher::legacy` and requires `@cfg(feature = "crypto_legacy")` (gap R2-F2-01); `BadPadding` and MAC failure must be indistinguishable by timing and by error variant at the protocol boundary. Prefer `AesCbc::encrypt_then_mac`.
3. **Nonce discipline**: `NonceGuard` (section 8) is mandatory for random-nonce AES-GCM beyond 2^32 messages per key; prefer `XChaCha20Poly1305`/`Aes256GcmSiv` for random nonces.
4. **Keys** are held as `Zeroizing[$buf[u8]]` in locked memory; `AeadKey` has no `Clone`, no `Display`, and `$repr` prints `AeadKey(<redacted>)`. Round-key schedules are zeroized by the `$drop` of every cipher type (`SYNC-GATE`: constant-time zeroization).
5. **No secret-dependent branches or table lookups** in any `$const_time` function; verified by the compiler secrecy-label pass and by dudect-style statistical tests in CI (section 14).
6. **Algorithm agility**: `alg` is bound into the AAD of envelopes; there is no "negotiate" API; mixing `AeadAlg` values under one `AeadKey` is `BadKeyLength`/`LegacyDisabled`.

## 11.2 Ownership, thread-safety, complexity

| Type | Ownership | Thread-safety | Complexity |
| :--- | :--- | :--- | :--- |
| AEAD types (`Aes256Gcm`, `ChaCha20Poly1305`, ...) | Owns expanded round keys (AES-256: 240 B) in locked memory | `seal`/`open` take `&self` -> safe to share across routines if nonces are unique per call | O(n); AES-NI/VAES+VPCLMULQDQ/ARMv8-CE selected at startup, bitsliced constant-time fallback |
| Streaming context (`CipherContext`) | Owns running state (counter/IV, GHASH/Poly1305 accumulator) | `&mut self` exclusive | O(n), constant memory |
| `StreamSealer`/`StreamOpener` | Owns segment counter + key | `&mut self` exclusive; async variants serialize on a per-stream ticket | O(n), one segment of memory |
| `AesXts` | Two expanded keys | `&self` | O(n); sector number is the tweak |
| `FpeFf1` | Owns key + radix | `&self` | O(rounds * len) |
| `Fernet`/`MultiFernet` | Owns 32 B key (2 x 16) | `&self` | O(n) |
| `NonceGuard`/`NonceCounter` | Owns counter | `&mut self` exclusive | O(1) |

## 11.3 Edge cases

| Case | Behavior |
| :--- | :--- |
| Empty plaintext AEAD | Valid; output is exactly the tag (16 B) |
| Ciphertext shorter than tag | `TagMismatch` (not a panic, no length oracle) |
| AAD only (empty plaintext) | Valid (GMAC / Poly1305-only authentication) |
| GCM with 96-bit nonce reused | `NonceGuard` returns `NonceReuse` on the second `seal` for the same key within the guard's window; the guard is per-process and does not replace unique-nonce design |
| `AesXts` data unit < 16 B | `BlockMisaligned`; ciphertext stealing handles non-multiples >= 16 B |
| Key wrap input not multiple of 8 | RFC 3394: `BlockMisaligned`; use `wrap_kwp` (RFC 5649) |
| Stream truncation | `open_segment` never returns `last == true` without an authenticated final segment; callers must check; `OpeningReader` converts premature EOF to `SegmentOrder` |
| Output buffer aliasing input (`seal_detached`/`open_detached` in place) | Exact aliasing (same pointer) is supported; partial overlap is rejected with `BlockMisaligned` |
| GCM `iv` of length 0 | `BadNonceLength` |
| CCM nonce outside 7..13 | `BadNonceLength`; `L = 15 - n` too small for message -> `InputTooLong` |
| Async handle dropped mid-seal | `Cancelled`; partial ciphertext zeroized; `NonceGuard` counter is **not** rolled back (a nonce is burned) |
| Cipher used after fork/VM restore | `ForkEpochChanged` from `NonceGuard::fork_epoch_check` and `StreamSealer::seal_segment` |
| 64-bit block cipher past 2^20 blocks | `KeyUsageLimit` |

---

# 12. WORKED EXAMPLES

## 12.1 Envelope encryption with key rotation (data key under a KEK)

```vetra
$fn:"seal_record"(&AeadKey dek, &mut NonceGuard guard, &$buf[u8] record, &$buf[u8] tenant_id) -> Result[$buf[u8], CipherError] {
    $var: Aes256GcmSiv c <- Aes256GcmSiv::new(dek.bytes.borrow_as_array_32());
    $var: CiphertextEnvelope env <- c.seal_envelope(tenant_id, record, &mut guard)?;
    $ret env.to_bytes();
}

$fn:"open_record"(&AeadKey dek, &$buf[u8] wire, &$buf[u8] tenant_id) -> Result[Zeroizing[$buf[u8]], CipherError] {
    $var: CiphertextEnvelope env <- CiphertextEnvelope::from_bytes(wire)?;
    $var: Aes256GcmSiv c <- Aes256GcmSiv::new(dek.bytes.borrow_as_array_32());
    $ret c.open_envelope(tenant_id, &env);                 # tenant id is AAD: a record cannot be replayed under another tenant
}
```

## 12.2 Encrypting a large file asynchronously with `SealingWriter`

```vetra
$async $fn:"encrypt_file"($own dyn ChunkSource src, $own dyn ChunkSink sink, &AeadKey key) -> Result[void, CipherError] {
    $var: SealingWriter w <- SealingWriter::new(key, sink).await?;
    $while true {
        $var: $buf[u8] chunk <- src.read_chunk(1_048_576u32).await?;
        $if chunk.len() == 0u { $break; }
        w.write(&chunk).await?;                             # 64 KiB segments, 16 B tag each, async I/O
    }
    w.finish().await?;                                      # authenticated last segment
    $ret Ok(());
}
```

## 12.3 Disk sector with XTS and extent bulk path

```vetra
$fn:"reencrypt_sector"(&AesXts old, &AesXts new_xts, u64 lba, &mut $buf[u8] sector) -> Result[void, CipherError] {
    old.decrypt_sector(lba, sector)?;
    new_xts.encrypt_sector(lba, sector)?;
    $ret Ok(());
}
```

## 12.4 Fernet rotation

```vetra
$fn:"rotate_tokens"(&MultiFernet mf, &$list<$buf[u8]> tokens) -> Result[$list<$buf[u8]>, InvalidToken] {
    $var: $list<$buf[u8]> out <- $list::new();
    $for t in tokens { out.push(mf.rotate(t)?); }
    $ret out;
}
```

---

# 13. CROSS-LANGUAGE MAPPING (MIGRATION TABLE)

| Vetra | C (OpenSSL/libsodium) | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Aes256Gcm::seal/open` | `EVP_aead_*`, `EVP_EncryptInit_ex(EVP_aes_256_gcm)`, `crypto_aead_aes256gcm_*` | Botan `AEAD_Mode`, Crypto++ `GCM<AES>` | `AESGCM.encrypt` | `aes-gcm::Aead` | `Cipher("AES/GCM/NoPadding")` + `GCMParameterSpec` |
| `XChaCha20Poly1305` | `crypto_aead_xchacha20poly1305_ietf_*` | Crypto++ `XChaCha20Poly1305` | PyNaCl `Aead` | `chacha20poly1305::XChaCha20Poly1305` | Bouncy Castle, Tink `XChaCha20Poly1305` |
| `Aes256GcmSiv` | `libsodium` none; `EVP` OpenSSL 3.2+ none | libgcrypt none | `AESGCMSIV` | `aes-gcm-siv` | Tink `AesGcmSiv` |
| `AesSiv` | none (OpenSSL provider) | Crypto++ `SIV` | `AESSIV` | `aes-siv` | Tink `DeterministicAead` |
| `Aes128Ocb3` | `EVP_aes_128_ocb` | Botan `OCB_Mode` | `AESOCB3` | `ocb3` | Bouncy Castle `OCBBlockCipher` |
| `Aegis128L` | `crypto_aead_aegis128l_*` | none | none | `aegis` | none |
| `Ascon128a` | `ascon-c` | none | none | `ascon-aead` | Bouncy Castle `AsconEngine` |
| `Cipher`/`CBC`/`CTR` | `EVP_CIPHER_CTX_*` | Crypto++ `CBC_Mode` | `Cipher(algorithms.AES(k), modes.CBC(iv))` | `cbc`/`ctr` + `cipher` | `Cipher("AES/CBC/PKCS5Padding")` |
| `AesXts` | `EVP_aes_256_xts`, `dm-crypt` | Botan `XTS_Mode` | `modes.XTS` | `xts-mode` | none (Bouncy Castle) |
| `AesKeyWrap` | `EVP_aes_256_wrap` | Botan `nist_key_wrap` | `keywrap.aes_key_wrap` | `aes-kw` | `Cipher("AESWrap")` |
| `FpeFf1` | `OpenSSL FPE` none | Botan `FPE_FE1` | `ff3` (3rd party) | `fpe` | Bouncy Castle `FPEFF1Engine` |
| `Fernet`/`MultiFernet` | - | - | `cryptography.fernet` | `fernet` crate | `com.macasaet.fernet` |
| `SecretBox` | `crypto_secretbox_easy` | - | PyNaCl `SecretBox` | `crypto_secretbox` / `dryoc` | LazySodium |
| `StreamSealer` | `crypto_secretstream_xchacha20poly1305` | - | PyNaCl | `aead::stream::EncryptorBE32` | Tink `StreamingAead` |
| `PaddingScheme`/`PKCS7` | `EVP_CIPHER_CTX_set_padding` | Crypto++ `BlockPaddingScheme` | `padding.PKCS7` | `block-padding` | `PKCS5Padding` |
| `NonceGuard` | none | none | none | `aead::stream` counter | none (Tink `KeysetHandle` handles nonces) |
| `CommittingAead` | none | none | none | `ctr`-based committing wrappers (3rd party) | none |
| Not provided | `EVP_*` `RC5`/`DES-X`, `crypto_secretbox` deprecated 128-bit variants | `CBC-CTS` outside XTS | `Fernet(key=bytes)` raw 32 B form is `from_raw_key` | `cipher::StreamCipherSeek` types (use `seek_block`) | `SealedObject` (Java serialization: out of scope) |

---

# 14. TESTS, KATs AND BENCHMARKS

```vetra
$test: "aes_fips197_block_kat" {
    # FIPS-197 Appendix C.1: AES-128, ECB, one block
    $var: $buf[u8] key <- HexCodec::decode("000102030405060708090a0b0c0d0e0f")?;
    $var: $buf[u8] pt  <- HexCodec::decode("00112233445566778899aabbccddeeff")?;
    $var: Cipher c <- Cipher::new(&AES128::new(&key)?, Some(&ECB::new()))?;
    $var: $own dyn CipherContext e <- c.encryptor()?;
    $var: $buf[u8] ct <- e.update(&pt)?;
    assert_eq(HexCodec::encode(&ct), "69c4e0d86a7b0430d8cdb78070b4c55a");
}

$test: "gcm_spec_test_cases_1_and_2" {
    # GCM spec test case 1 (empty) and 2 (one zero block), K = 0^128, IV = 0^96
    $var: $buf[u8, 16] key <- [0u8; 16];
    $var: $buf[u8] iv <- [0u8; 12];
    $var: Aes128Gcm g <- Aes128Gcm::new(&key);
    assert_eq(HexCodec::encode(&g.seal(&iv, b"", b"")?), "58e2fccefa7e3061367f1d57a4e7455a");
    $var: $buf[u8] ct <- g.seal(&iv, &[0u8; 16], b"")?;
    assert_eq(HexCodec::encode(&ct), "0388dace60b6a392f328c2b971b2fe78ab6e47d42cec13bdf53a67b21257bddf");
}

$test: "rfc3394_wrap_128_with_128" {
    $var: $buf[u8] kek <- HexCodec::decode("000102030405060708090a0b0c0d0e0f")?;
    $var: $buf[u8] key <- HexCodec::decode("00112233445566778899aabbccddeeff")?;
    assert_eq(HexCodec::encode(&aes_key_wrap(&kek, &key)?), "1fa68b0a8112b447aef34bd8fb5a7b829d3e862371d2cfe5");
}

$test: "crypto_xts_kwp_and_fpe_smoke" {
    $var: $buf[u8, 32] kek <- [0x42u8; 32];
    $var: $buf[u8] wrapped <- AesKeyWrap::wrap_kwp(&kek, b"session-dek-32bytes-secret-key!!")?;
    $var: Zeroizing[$buf[u8]] unwrapped <- AesKeyWrap::unwrap_kwp(&kek, &wrapped)?;
    assert_true(constant_time_compare(unwrapped.borrow(), b"session-dek-32bytes-secret-key!!"));

    $var: FpeFf1 fpe_ctx <- FpeFf1::new(&kek, 10u32)?;
    $var: string fpe <- fpe_ctx.encrypt_digits(b"tweak", "4111111111111111")?;
    assert_eq(fpe.len(), 16u);
    assert_eq(fpe_ctx.decrypt_digits(b"tweak", &fpe)?, "4111111111111111");
}

$test: "aead_roundtrip_tamper_and_empty" {
    $var: AeadKey key <- AeadKey::generate(AeadAlg::ChaCha20Poly1305, &mut OsCsprng::default());
    $var: ChaCha20Poly1305 c <- ChaCha20Poly1305::new(key.bytes.borrow_as_array_32());
    $var: $buf[u8] nonce <- OsCsprng::default().bytes(12u32);
    $var: $buf[u8] ct <- c.seal(&nonce, b"", b"hdr")?;
    assert_eq(ct.len(), 16u32);                                  # empty plaintext -> tag only
    ct[0] ^= 1u8;
    assert_eq(c.open(&nonce, &ct, b"hdr").unwrap_err(), CipherError::TagMismatch);
}

$test: "stream_truncation_detected" {
    $var: AeadKey key <- AeadKey::generate(AeadAlg::XChaCha20Poly1305, &mut OsCsprng::default());
    $var: (StreamSealer, $buf[u8]) pair <- StreamSealer::new(&key)?;
    $var: $buf[u8] s0 <- pair.0.seal_segment(b"a", b"", false)?;
    $var: $buf[u8] s1 <- pair.0.seal_segment(b"b", b"", true)?;
    $var: StreamOpener o <- StreamOpener::new(&key, StreamAlg::XChaCha20Poly1305Stream, &pair.1)?;
    assert_eq(o.open_segment(&s0, b"")?.1, false);
    $var: StreamOpener o2 <- StreamOpener::new(&key, StreamAlg::XChaCha20Poly1305Stream, &pair.1)?;
    assert_eq(o2.open_segment(&s1, b"").unwrap_err(), CipherError::TagMismatch);   # skipped segment 0 -> counter mismatch
}

$test: "fernet_ttl_and_rotation" {
    $var: Fernet f1 <- Fernet::new(Fernet::generate_key(&mut OsCsprng::default()).borrow().as_bytes())?;
    $var: $buf[u8] tok <- f1.encrypt_at_time(b"x", 1_000u64);
    assert_true(f1.decrypt_at_time(&tok, Some(10u64), 2_000u64).is_err());
}

$bench: "aes256_gcm_seal_16kib"(iterations: 200_000, warmup: 2_000) {
    $measure: [ "cycles_per_byte", "ipc" ];
    black_box(gcm.seal(&bench_nonce, &bench_16kib, b""));
}
```

Validation corpora (all as `$test` loops over vector files): NIST CAVP (GCM, CCM, XTS, KW/KWP, FF1), RFC 8439 (ChaCha20-Poly1305), RFC 8452 (GCM-SIV), RFC 5297 (SIV), RFC 7253 (OCB3), AEGIS draft vectors, NIST SP 800-232 Ascon KATs, RFC 3394/5649 vectors and Project Wycheproof (invalid-tag, edge-IV, truncated-tag cases). Constant-time check: dudect-style two-class timing test on `open` for `TagMismatch` vs success, `BadPadding` vs MAC failure (p < 10^-5 over 10^7 samples must not reject the null). Expected throughput on a 3 GHz x86-64 core with VAES-512: AES-256-GCM about 0.35 cycles/byte (16 KiB), ChaCha20-Poly1305 AVX2 about 0.9 cycles/byte, AES-GCM-SIV about 0.6 cycles/byte; these are design targets, not measured.

See also: [`std-crypto-hash-kdf-library.md`](std-crypto-hash-kdf-library.md), [`std-crypto-library.md`](std-crypto-library.md), [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md), [`security-and-cryptography.md`](../../engines/security-and-cryptography.md).

---

# 15. `$export` MANIFEST

```vetra
$export: {
    AeadAlg, AeadKey, Aead, CiphertextEnvelope,
    Aes128Gcm, Aes256Gcm, Aes128GcmSiv, Aes256GcmSiv, ChaCha20Poly1305, XChaCha20Poly1305,
    Aes128Ccm, Aes256Ccm, Aes128Ocb3, Aes256Ocb3, Aegis128L, Aegis256, Ascon128a, AesSiv,
    AESGCM, AESGCMSIV, AESOCB3, AESSIV, AESCCM, ChaCha20Poly1305Pyca,
    CipherAlgorithm, BlockCipherAlgorithm, Mode, ModeWithInitializationVector,
    ModeWithTweak, ModeWithNonce, ModeWithAuthenticationTag,
    CipherContext, AEADCipherContext, AEADEncryptionContext, AEADDecryptionContext,
    AES, AES128, AES256, Camellia, ARIA, ChaCha20, ChaCha12, SM4, TripleDES,
    CAST5, SEED, Blowfish, ARC4, IDEA,
    CBC, CTR, OFB, CFB, CFB8, XTS, ECB, GCM, CCM, OCB3, Cipher,
    AesXts, AesKeyWrap, FpeFf1, AesCbc, AesCtr,
    Padding, PaddingContext, PaddingScheme, PKCS7, ANSIX923,
    aes_key_wrap, aes_key_unwrap, aes_key_wrap_with_padding, aes_key_unwrap_with_padding,
    XSalsa20, Salsa20, SecretBox, StreamAlg, StreamSealer, StreamOpener,
    ChunkSource, ChunkSink, SealingWriter, OpeningReader,
    Fernet, MultiFernet,
    NonceGuard, NonceCounter, KeyUsageMeter, KeyUsageState, CommittingAead,
    CipherError,
    symmetric_key_rotation_fsm,
    $state_sym_key_active, $state_sym_soft_limit, $state_sym_rotating,
    $state_sym_decrypt_only, $state_sym_shredded, $state_sym_tag_tamper_fault,
    seal_vaes_pclmul_pipeline
};
```
