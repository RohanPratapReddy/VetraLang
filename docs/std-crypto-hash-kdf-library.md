# STANDARD HASHES, XOFs, MACs, MERKLE TREES & KDFs LIBRARY ($std::crypto::hash, mac, kdf)

- **NOTE**: This specification defines **`$std::crypto::hash`**, **`$std::crypto::mac`**, and **`$std::crypto::kdf`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**). (For high-speed non-cryptographic hashing like `XxHash3`, `Crc32c`, and Bloom/HLL sketches, see [`$std::hash`](std-hash-library.md).)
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

$export: {
    HashAlg, StreamingHash, Blake3Hasher, Shake256Xof, Poseidon2Hash,
    MerkleProof, MerkleTree, Hmac, Kmac256, Poly1305, AesCmac,
    SipHash24, Hkdf, Argon2Variant, Argon2, Pbkdf2, Scrypt,
    SecretShare, ShamirSecretShare,
    $state_hash_sponge_uninitialized, $state_hash_absorbing_blocks,
    $state_hash_merkle_tree_reducing, $state_hash_xof_squeezing,
    $state_hash_argon2_memory_filling, $state_hash_finalized_zeroized,
    CryptoHashKdfStateMachine
};
```
