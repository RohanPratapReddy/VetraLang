# STANDARD HASHES, XOFs, MACs, MERKLE TREES & KDFs LIBRARY ($std::crypto::hash, mac, kdf)

- **NOTE**: This specification defines **`$std::crypto::hash`**, **`$std::crypto::mac`**, and **`$std::crypto::kdf`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**). (For high-speed non-cryptographic hashing like `XxHash3`, `Crc32c`, and Bloom/HLL sketches, see [`$std::hash`](../core/std-hash-library.md).)
- **NOTE**: Provides **SHA-2** (`224/256/384/512/512-256`), legacy `Sha1` (HMAC-only), **SHA-3 / Keccak256**, **XOFs** (`SHAKE128`, `SHAKE256`, `cSHAKE`, `KangarooTwelve`, `TupleHash`), **`BLAKE2b/s`**, parallel SIMD Merkle-tree **`BLAKE3`** (+ verified Bao slice streaming), algebraic ZK hashes **`Poseidon2` & `MiMC`**, **`MerkleTree`** inclusion & RFC 6962 consistency proofs, **MACs** (`HMAC`, `KMAC128/256`, `Poly1305`, `GHASH`, `AesCmac`, `SipHash24`), **KDFs & Password Hashers** (`HKDF`, `PBKDF2`, `scrypt`, `Argon2id`/`2i`/`2d`, `bcrypt`, `BalloonHash`), and **`ShamirSecretShare`**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. CRYPTOGRAPHIC HASHES, XOFs, ZK HASHES & MERKLE TREES (`$std::crypto::hash`)

```vetra
$enum: HashAlg {
    Sha1Legacy,
    Sha224, Sha256, Sha384, Sha512, Sha512_256,
    Sha3_224, Sha3_256, Sha3_384, Sha3_512, Keccak256,
    Blake2s_256, Blake2b_512, Blake3_256
}

$class: "StreamingHash" {
    $fn:"new"(HashAlg alg) -> StreamingHash;
    $fn:"update"(&mut $self, &$buf[u8] data) -> void;
    $fn:"finalize"($self) -> $buf[u8];
    $fn:"oneshot"(HashAlg alg, &$buf[u8] data) -> $buf[u8];
}

# Parallel SIMD Tree-Mode BLAKE3 (with keyed & domain-separated derive_key modes)
$class: "Blake3Hasher" {
    $fn:"new"() -> Blake3Hasher;
    $fn:"new_keyed"(&$buf[u8, 32] key) -> Blake3Hasher;
    $fn:"new_derive_key"(string context_domain_sep) -> Blake3Hasher;
    $fn:"update_rayon"(&mut $self, &$buf[u8] large_buf) -> void; # Multi-core SIMD chunking
    $fn:"finalize_xof"(&$self, &mut $buf[u8] out) -> void;
}

# Extensible-Output Functions (FIPS 202 / SP 800-185)
$class: "Shake256Xof" {
    $fn:"new"() -> Shake256Xof;
    $fn:"cshake"(string func_name, string custom_str) -> Shake256Xof;
    $fn:"absorb"(&mut $self, &$buf[u8] data) -> void;
    $fn:"squeeze"(&mut $self, &mut $buf[u8] out) -> void;
}

# ZK-Friendly Algebraic S-Box Hashes (x^5 over BN254 / BLS12-381 / Goldilocks)
$class: "Poseidon2Hash" {
    $fn:"hash_two_fields"(CtBigUint<4> left, CtBigUint<4> right) -> CtBigUint<4>;
    $fn:"sponge_hash"(&$list<CtBigUint<4>> inputs) -> CtBigUint<4>;
}

# Verified Binary / RFC 6962 Merkle Tree Proofs
$struct: MerkleProof { u64 leaf_index; $list<$buf[u8, 32]> audit_siblings; }

$class: "MerkleTree" {
    $fn:"build"(HashAlg alg, &$list<$buf[u8]> leaves) -> MerkleTree;
    $fn:"root_hash"($self_ref) -> $buf[u8, 32];
    $fn:"prove_inclusion"($self_ref, u64 leaf_idx) -> Result<MerkleProof, string>;
    $fn:"verify_inclusion"(HashAlg alg, &$buf[u8, 32] root, &$buf[u8] leaf, &MerkleProof proof) -> bool;
}
```

---

# 2. MESSAGE AUTHENTICATION CODES (`$std::crypto::mac`)

```vetra
$class: "Hmac" {
    $fn:"compute"(HashAlg alg, &$buf[u8] key, &$buf[u8] msg) -> $buf[u8];
    $fn:"verify_ct"[$const_time](HashAlg alg, &$buf[u8] key, &$buf[u8] msg, &$buf[u8] tag) -> bool;
}

$class: "Kmac256" {
    $fn:"mac"(&$buf[u8] key, &$buf[u8] customization, &$buf[u8] msg, u32 out_len_bytes) -> $buf[u8];
}

$class: "Poly1305" {
    $fn:"one_time_mac"(&$buf[u8, 32] otk, &$buf[u8] msg) -> $buf[u8, 16];
}

$class: "AesCmac" {
    $fn:"compute"(&$buf[u8, 16] key, &$buf[u8] msg) -> $buf[u8, 16]; # RFC 4493
}

$class: "SipHash24" {
    $fn:"hash_keyed"(&$buf[u8, 16] key, &$buf[u8] msg) -> u64; # Hash-table DoS defense
}
```

---

# 3. KEY DERIVATION, MEMORY-HARD PASSWORD HASHING & SHAMIR SECRET SHARING (`$std::crypto::kdf`)

```vetra
$class: "Hkdf" {
    # RFC 5869 Extract-then-Expand
    $fn:"extract"(HashAlg alg, &$buf[u8] salt, &$buf[u8] ikm) -> Zeroizing<$buf[u8]>;
    $fn:"expand"(HashAlg alg, &$buf[u8] prk, &$buf[u8] info, u32 okm_len) -> Zeroizing<$buf[u8]>;
    $fn:"derive"(HashAlg alg, &$buf[u8] salt, &$buf[u8] ikm, &$buf[u8] info, u32 okm_len) -> Zeroizing<$buf[u8]>;
}

$enum: Argon2Variant { Argon2d, Argon2i, Argon2id }

$class: "Argon2" {
    # RFC 9106 memory-hard password & key derivation
    $fn:"hash_encoded"(Argon2Variant v, &$buf[u8] pwd, u32 mem_kib, u32 iters, u32 parallelism) -> Result<string, string>;
    $fn:"verify_encoded"[$const_time](&$buf[u8] pwd, string phc_hash) -> bool;
    $fn:"derive_key"(&$buf[u8] pwd, &$buf[u8] salt, u32 mem_kib, u32 iters, u32 lanes) -> Result<Zeroizing<$buf[u8, 32]>, string>;
}

$class: "Pbkdf2" {
    $fn:"derive"(HashAlg alg, &$buf[u8] pwd, &$buf[u8] salt, u32 iterations, u32 out_len) -> Zeroizing<$buf[u8]>;
}

$class: "Scrypt" {
    $fn:"derive"(&$buf[u8] pwd, &$buf[u8] salt, u32 log_n, u32 r, u32 p, u32 out_len) -> Result<Zeroizing<$buf[u8]>, string>;
}

# Finite-Field GF(256) Threshold Secret Sharing (Shamir)
$struct: SecretShare { u8 share_index_x; $buf[u8] y_bytes; }

$class: "ShamirSecretShare" {
    $fn:"split"(&$buf[u8] secret, u8 threshold_k, u8 total_n) -> Result<$list<SecretShare>, string>;
    $fn:"combine"(&$list<SecretShare> k_shares) -> Result<Zeroizing<$buf[u8]>, string>;
}

$test: "crypto_hash_merkle_and_hkdf_smoke" {
    $var: MerkleTree mt <- MerkleTree::build(HashAlg::Sha256, &[b"tx0", b"tx1", b"tx2", b"tx3"]);
    $var: MerkleProof pf <- mt.prove_inclusion(2u64)?;
    assert_true(MerkleTree::verify_inclusion(HashAlg::Sha256, &mt.root_hash(), b"tx2", &pf));

    $var: Zeroizing<$buf[u8]> key <- Hkdf::derive(HashAlg::Sha256, b"salt", b"ikm", b"session-key", 32u);
    assert_eq(key.borrow().len(), 32u);
}
```

---

# 4. SPONGE / MERKLE / ARGON2ID STATE MACHINE (`$stmac`), HARDWARE PIPELINE & `$export` MANIFEST

```vetra
$struct: $state_hash_sponge_uninitialized {
    HashAlg algorithm;
}

$struct: $state_hash_absorbing_blocks {
    u64 bytes_absorbed;
    u32 rate_bytes;
}

$struct: $state_hash_merkle_tree_reducing {
    u32 tree_depth;
    u64 active_chunk_nodes;
}

$struct: $state_hash_xof_squeezing {
    u64 bytes_squeezed;
    bool domain_separated;
}

$struct: $state_hash_argon2_memory_filling {
    u32 current_pass;
    u32 current_lane;
    u32 current_slice;
}

$struct: $state_hash_finalized_zeroized {
    u32 digest_len_bytes;
    bool internal_state_wiped;
}

$stmac: ($name <- "CryptoHashKdfStateMachine"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_hash_sponge_uninitialized,
        $struct:$state_hash_absorbing_blocks,
        $struct:$state_hash_merkle_tree_reducing,
        $struct:$state_hash_xof_squeezing,
        $struct:$state_hash_argon2_memory_filling,
        $struct:$state_hash_finalized_zeroized
    ];
    $init: $struct:$state_hash_sponge_uninitialized;
    $transition: (from: $state_hash_sponge_uninitialized, to: $state_hash_absorbing_blocks,      on: init_domain_iv);
    $transition: (from: $state_hash_absorbing_blocks,     to: $state_hash_merkle_tree_reducing,  on: simd_chunk_full);
    $transition: (from: $state_hash_merkle_tree_reducing, to: $state_hash_finalized_zeroized,    on: root_cv_finalized);
    $transition: (from: $state_hash_absorbing_blocks,     to: $state_hash_xof_squeezing,         on: pad_10star1_keccak_f1600);
    $transition: (from: $state_hash_xof_squeezing,        to: $state_hash_finalized_zeroized,    on: zeroize_sponge);
    $transition: (from: $state_hash_sponge_uninitialized, to: $state_hash_argon2_memory_filling, on: allocate_argon2id_matrix);
    $transition: (from: $state_hash_argon2_memory_filling,to: $state_hash_finalized_zeroized,    on: blake2b_final_extract_and_wipe);
}
```

---

## 5. PyCA `cryptography.hazmat.primitives.hashes`, `Hashlib` (`hashlib` Parity), `MAC`, `KDF` & `twofactor`

> Exhaustive standard library surface aligning `$std::crypto::hash`, `$std::crypto::mac`, `$std::crypto::kdf`, and `$std::crypto::twofactor` with Python's `cryptography` (`PyCA`) and `hashlib`. Note: `Poly1305` (`mac`) and `Scrypt` (`kdf`) are defined in Sections 2–3 above and satisfy the MAC and `KeyDerivationFunction` contracts below.

```vetra
// ==========================================
// A. PyCA HashAlgorithm Traits & Concrete Hash Classes (hashes)
// ==========================================
$trait: HashAlgorithm {
    $fn:"name"(&self) -> str;
    $fn:"digest_size"(&self) -> usize;
    $fn:"block_size"(&self) -> Option<usize>;
}

$trait: ExtendableOutputFunction {
    $fn:"name"(&self) -> str;
}

$trait: HashContext {
    $fn:"algorithm"(&self) -> &dyn HashAlgorithm;
    $fn:"update"(&mut self, &$buf[u8] data) -> Result<void, AlreadyFinalized>;
    $fn:"update_into"(&mut self, &$buf[u8] data, &mut $buf[u8] buf) -> Result<usize, AlreadyFinalized>;
    $fn:"finalize"(&mut self) -> Result<Vec<u8>, AlreadyFinalized>;
    $fn:"copy"(&self) -> Result<Box<dyn HashContext>, AlreadyFinalized>;
}

$cls: "SHA1"       $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha1"; }       $mtd:"digest_size"() -> usize { $ret 20usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(64usize); } }
$cls: "SHA224"     $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha224"; }     $mtd:"digest_size"() -> usize { $ret 28usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(64usize); } }
$cls: "SHA256"     $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha256"; }     $mtd:"digest_size"() -> usize { $ret 32usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(64usize); } }
$cls: "SHA384"     $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha384"; }     $mtd:"digest_size"() -> usize { $ret 48usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(128usize); } }
$cls: "SHA512"     $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha512"; }     $mtd:"digest_size"() -> usize { $ret 64usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(128usize); } }
$cls: "SHA512_224" $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha512-224"; } $mtd:"digest_size"() -> usize { $ret 28usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(128usize); } }
$cls: "SHA512_256" $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha512-256"; } $mtd:"digest_size"() -> usize { $ret 32usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(128usize); } }
$cls: "SHA3_224"   $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha3-224"; }   $mtd:"digest_size"() -> usize { $ret 28usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(144usize); } }
$cls: "SHA3_256"   $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha3-256"; }   $mtd:"digest_size"() -> usize { $ret 32usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(136usize); } }
$cls: "SHA3_384"   $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha3-384"; }   $mtd:"digest_size"() -> usize { $ret 48usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(104usize); } }
$cls: "SHA3_512"   $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha3-512"; }   $mtd:"digest_size"() -> usize { $ret 64usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(72usize); } }
$cls: "SM3"        $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sm3"; }        $mtd:"digest_size"() -> usize { $ret 32usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(64usize); } }
$cls: "MD5"        $impl HashAlgorithm { $mtd:"name"() -> str { $ret "md5"; }        $mtd:"digest_size"() -> usize { $ret 16usize; } $mtd:"block_size"() -> Option<usize> { $ret Some(64usize); } }

$cls: "BLAKE2b" $impl HashAlgorithm {
    usize digest_size;
    $static $method: "new"(usize digest_size <- 64usize) -> Result<BLAKE2b, InvalidKey>;
    $mtd:"name"() -> str { $ret "blake2b"; }
    $mtd:"digest_size"() -> usize { $ret self.digest_size; }
    $mtd:"block_size"() -> Option<usize> { $ret Some(128usize); }
}

$cls: "BLAKE2s" $impl HashAlgorithm {
    usize digest_size;
    $static $method: "new"(usize digest_size <- 32usize) -> Result<BLAKE2s, InvalidKey>;
    $mtd:"name"() -> str { $ret "blake2s"; }
    $mtd:"digest_size"() -> usize { $ret self.digest_size; }
    $mtd:"block_size"() -> Option<usize> { $ret Some(64usize); }
}

$cls: "SHAKE128" $impl HashAlgorithm, ExtendableOutputFunction {
    usize digest_size;
    $static $method: "new"(usize digest_size) -> SHAKE128;
    $mtd:"name"() -> str { $ret "shake128"; }
    $mtd:"digest_size"() -> usize { $ret self.digest_size; }
    $mtd:"block_size"() -> Option<usize> { $ret Some(168usize); }
}

$cls: "SHAKE256" $impl HashAlgorithm, ExtendableOutputFunction {
    usize digest_size;
    $static $method: "new"(usize digest_size) -> SHAKE256;
    $mtd:"name"() -> str { $ret "shake256"; }
    $mtd:"digest_size"() -> usize { $ret self.digest_size; }
    $mtd:"block_size"() -> Option<usize> { $ret Some(136usize); }
}

$cls: "Hash" $impl HashContext {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> Result<Hash, UnsupportedAlgorithm>;
    $mtd:"algorithm"(&self) -> &dyn HashAlgorithm;
    $mtd:"update"(&mut self, &$buf[u8] data) -> Result<void, AlreadyFinalized>;
    $mtd:"update_into"(&mut self, &$buf[u8] data, &mut $buf[u8] buf) -> Result<usize, AlreadyFinalized>;
    $mtd:"finalize"(&mut self) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"copy"(&self) -> Result<Hash, AlreadyFinalized>;
}

$cls: "XOFHash" {
    $static $method: "new"(&dyn ExtendableOutputFunction algorithm) -> Result<XOFHash, UnsupportedAlgorithm>;
    $mtd:"algorithm"(&self) -> &dyn ExtendableOutputFunction;
    $mtd:"update"(&mut self, &$buf[u8] data) -> Result<void, AlreadyFinalized>;
    $mtd:"squeeze"(&mut self, usize length) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"copy"(&self) -> Result<XOFHash, AlreadyFinalized>;
}

// ==========================================
// B. Python hashlib Standard-Library Parity
// ==========================================
$cls: "Hashlib" {
    $static $method: "algorithms_guaranteed"() -> Vec<str>;
    $static $method: "algorithms_available"() -> Vec<str>;
    $static $method: "new"(str name, &$buf[u8] data <- b"") -> Result<Hash, UnsupportedAlgorithm>;
    $static $method: "file_digest"(str path, str digest <- "sha256") -> Result<Vec<u8>, UnsupportedAlgorithm>;
    $static $method: "pbkdf2_hmac"[$const_time](str hash_name, &$buf[u8] password, &$buf[u8] salt, u32 iterations, Option<usize> dklen <- None) -> Result<Vec<u8>, UnsupportedAlgorithm>;
    $static $method: "scrypt"[$const_time](&$buf[u8] password, &$buf[u8] salt, u32 n, u32 r, u32 p, u64 maxmem <- 33554432u64, usize dklen <- 64usize) -> Result<Vec<u8>, InvalidKey>;
    $static $method: "md5"(&$buf[u8] data <- b"", bool usedforsecurity <- true) -> Hash;
    $static $method: "sha1"(&$buf[u8] data <- b"", bool usedforsecurity <- true) -> Hash;
    $static $method: "sha224"(&$buf[u8] data <- b"", bool usedforsecurity <- true) -> Hash;
    $static $method: "sha256"(&$buf[u8] data <- b"", bool usedforsecurity <- true) -> Hash;
    $static $method: "sha384"(&$buf[u8] data <- b"", bool usedforsecurity <- true) -> Hash;
    $static $method: "sha512"(&$buf[u8] data <- b"", bool usedforsecurity <- true) -> Hash;
    $static $method: "sha3_256"(&$buf[u8] data <- b"", bool usedforsecurity <- true) -> Hash;
    $static $method: "sha3_512"(&$buf[u8] data <- b"", bool usedforsecurity <- true) -> Hash;
    $static $method: "blake2b"(&$buf[u8] data <- b"", usize digest_size <- 64usize) -> Hash;
    $static $method: "blake2s"(&$buf[u8] data <- b"", usize digest_size <- 32usize) -> Hash;
    $static $method: "shake_128"(&$buf[u8] data <- b"") -> XOFHash;
    $static $method: "shake_256"(&$buf[u8] data <- b"") -> XOFHash;
}

// ==========================================
// C. PyCA Streaming MACs (HMAC, CMAC, KMAC-128)
// ==========================================
$cls: "HMAC" {
    $static $method: "new"[$const_time](&$buf[u8] key, &dyn HashAlgorithm algorithm) -> Result<HMAC, UnsupportedAlgorithm>;
    $mtd:"algorithm"(&self) -> &dyn HashAlgorithm;
    $mtd:"update"(&mut self, &$buf[u8] data) -> Result<void, AlreadyFinalized>;
    $mtd:"copy"(&self) -> Result<HMAC, AlreadyFinalized>;
    $mtd:"finalize"[$const_time](&mut self) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] signature) -> Result<void, InvalidSignature>;
}

$cls: "CMAC" {
    $static $method: "new"[$const_time](&dyn HashAlgorithm algorithm) -> Result<CMAC, UnsupportedAlgorithm>;
    $static $method: "from_block_cipher"[$const_time](str cipher_name, &$buf[u8] key) -> Result<CMAC, InvalidKey>;
    $mtd:"update"(&mut self, &$buf[u8] data) -> Result<void, AlreadyFinalized>;
    $mtd:"copy"(&self) -> Result<CMAC, AlreadyFinalized>;
    $mtd:"finalize"[$const_time](&mut self) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] signature) -> Result<void, InvalidSignature>;
}

$cls: "Kmac128" {
    $static $method: "derive"[$const_time](&$buf[u8] key, &$buf[u8] custom_str, &$buf[u8] msg, usize out_len) -> Vec<u8>;
    $static $method: "verify"[$const_time](&$buf[u8] key, &$buf[u8] custom_str, &$buf[u8] msg, &$buf[u8] mac) -> Result<void, InvalidSignature>;
}

// ==========================================
// D. PyCA Complete KDF Suite (kdf.*)
// ==========================================
$trait: KeyDerivationFunction {
    $fn:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $fn:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$cls: "PBKDF2HMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, &$buf[u8] salt, u32 iterations) -> Result<PBKDF2HMAC, UnsupportedAlgorithm>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$cls: "Argon2id" $impl KeyDerivationFunction {
    $static $method: "new"(Option<Vec<u8>> salt, usize length, u32 iterations, u32 lanes, u32 memory_cost, Option<Vec<u8>> ad <- None, Option<Vec<u8>> secret <- None) -> Result<Argon2id, InvalidKey>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
    $mtd:"derive_phc_encoded"[$const_time](&mut self, &$buf[u8] key_material) -> Result<str, AlreadyFinalized>;
    $static $method: "verify_phc_encoded"[$const_time](&$buf[u8] key_material, str phc_encoded, Option<Vec<u8>> secret <- None) -> Result<void, InvalidKey>;
}

$cls: "HKDF" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option<Vec<u8>> salt, Option<Vec<u8>> info) -> Result<HKDF, UnsupportedAlgorithm>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
    $static $method: "extract"[$const_time](&dyn HashAlgorithm algorithm, Option<Vec<u8>> salt, &$buf[u8] key_material) -> Vec<u8>;
}

$cls: "HKDFExpand" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option<Vec<u8>> info) -> Result<HKDFExpand, UnsupportedAlgorithm>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$cls: "ConcatKDFHash" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option<Vec<u8>> otherinfo) -> Result<ConcatKDFHash, UnsupportedAlgorithm>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$cls: "ConcatKDFHMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option<Vec<u8>> salt, Option<Vec<u8>> otherinfo) -> Result<ConcatKDFHMAC, UnsupportedAlgorithm>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$enum: Mode { CounterMode }
$enum: CounterLocation { BeforeFixed, AfterFixed, MiddleFixed }

$cls: "KBKDFHMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, Mode mode, usize length, u32 rlen, Option<u32> llen, CounterLocation location, Option<Vec<u8>> label, Option<Vec<u8>> context, Option<Vec<u8>> fixed, u32 break_location <- 0u32) -> Result<KBKDFHMAC, InvalidKey>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$cls: "KBKDFCMAC" $impl KeyDerivationFunction {
    $static $method: "new"(str cipher_algorithm, Mode mode, usize length, u32 rlen, Option<u32> llen, CounterLocation location, Option<Vec<u8>> label, Option<Vec<u8>> context, Option<Vec<u8>> fixed, u32 break_location <- 0u32) -> Result<KBKDFCMAC, InvalidKey>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$cls: "X963KDF" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option<Vec<u8>> sharedinfo) -> Result<X963KDF, UnsupportedAlgorithm>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$cls: "BcryptKdf" $impl KeyDerivationFunction {
    $static $method: "new"(u32 rounds, &$buf[u8] salt, usize length) -> Result<BcryptKdf, InvalidKey>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

$cls: "BalloonHash" $impl KeyDerivationFunction {
    $static $method: "new"(u64 space_cost, u32 time_cost, u32 delta <- 3u32, &$buf[u8] salt, usize length) -> Result<BalloonHash, InvalidKey>;
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result<Vec<u8>, AlreadyFinalized>;
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result<void, InvalidKey>;
}

// ==========================================
// E. PyCA Two-Factor Authentication (HOTP & TOTP)
// ==========================================
$cls: "HOTP" {
    $static $method: "new"(&$buf[u8] key, usize length, &dyn HashAlgorithm algorithm, bool enforce_key_length <- false) -> Result<HOTP, InvalidKey>;
    $mtd:"generate"[$const_time](&self, u64 counter) -> Vec<u8>;
    $mtd:"verify"[$const_time](&self, &$buf[u8] hotp, u64 counter) -> Result<void, InvalidToken>;
    $mtd:"get_provisioning_uri"(&self, str account_name, u64 counter, Option<str> issuer) -> str;
}

$cls: "TOTP" {
    $static $method: "new"(&$buf[u8] key, usize length, &dyn HashAlgorithm algorithm, u64 time_step, bool enforce_key_length <- false) -> Result<TOTP, InvalidKey>;
    $mtd:"generate"[$const_time](&self, i64 time) -> Vec<u8>;
    $mtd:"verify"[$const_time](&self, &$buf[u8] totp, i64 time) -> Result<void, InvalidToken>;
    $mtd:"get_provisioning_uri"(&self, str account_name, Option<str> issuer) -> str;
}

$export: {
    HashAlg, StreamingHash, Blake3Hasher, Shake256Xof, Poseidon2Hash,
    MerkleProof, MerkleTree, Hmac, Kmac256, Poly1305, AesCmac,
    SipHash24, Hkdf, Argon2Variant, Argon2, Pbkdf2, Scrypt,
    SecretShare, ShamirSecretShare,
    HashAlgorithm, ExtendableOutputFunction, HashContext, Hash, XOFHash,
    SHA1, SHA224, SHA256, SHA384, SHA512, SHA512_224, SHA512_256,
    SHA3_224, SHA3_256, SHA3_384, SHA3_512, SHAKE128, SHAKE256,
    BLAKE2b, BLAKE2s, SM3, MD5, Hashlib,
    HMAC, CMAC, Kmac128,
    KeyDerivationFunction, PBKDF2HMAC, Argon2id, HKDF, HKDFExpand,
    ConcatKDFHash, ConcatKDFHMAC, Mode, CounterLocation,
    KBKDFHMAC, KBKDFCMAC, X963KDF, BcryptKdf, BalloonHash,
    HOTP, TOTP,
    $state_hash_sponge_uninitialized, $state_hash_absorbing_blocks,
    $state_hash_merkle_tree_reducing, $state_hash_xof_squeezing,
    $state_hash_argon2_memory_filling, $state_hash_finalized_zeroized,
    CryptoHashKdfStateMachine
};
```
