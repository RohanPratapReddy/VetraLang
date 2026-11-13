# STANDARD HASHES, XOFs, MACs, MERKLE TREES & KDFs LIBRARY ($std::crypto::hash, mac, kdf)

- **NOTE**: This specification defines **`$std::crypto::hash`**, **`$std::crypto::mac`**, and **`$std::crypto::kdf`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**). (For high-speed non-cryptographic hashing like `XxHash3`, `Crc32c`, and Bloom/HLL sketches, see [`$std::hash`](../core/std-hash-library.md).)
- **NOTE**: Provides **SHA-2** (`224/256/384/512/512-256`), legacy `Sha1` (HMAC-only), **SHA-3 / Keccak256**, **XOFs** (`SHAKE128`, `SHAKE256`, `cSHAKE`, `KangarooTwelve`, `TupleHash`), **`BLAKE2b/s`**, parallel SIMD Merkle-tree **`BLAKE3`** (+ verified Bao slice streaming), algebraic ZK hashes **`Poseidon2` & `MiMC`**, **`MerkleTree`** inclusion & RFC 6962 consistency proofs, **MACs** (`HMAC`, `KMAC128/256`, `Poly1305`, `GHASH`, `AesCmac`, `SipHash24`), **KDFs & Password Hashers** (`HKDF`, `PBKDF2`, `scrypt`, `Argon2id`/`2i`/`2d`, `bcrypt`, `BalloonHash`), and **`ShamirSecretShare`**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model)**: Vetra is Hyper-Async. Execution classes: **`COMPUTE`** (pure arithmetic on in-memory operands: all hashes, MACs and KDFs below the cooperative-yield threshold), **`ASYNC`** (returns `$handle[T]`, completes through `$intr`/`$intr_cycle`: far-tier streaming, file digests, tree/leaf-parallel hashing, and every memory-hard password KDF `*_async`) and **`SYNC-GATE`** (only constant-time zeroization of internal state and key material, and the capability trap). No function here performs a blocking system call.
- **NOTE (memory tiers)**: keys, PRKs and password-KDF matrices live in locked `$tier1_secure_sram` when available, else `mlock`-ed `$tier2_dram`; message bodies and leaves may be in any of the six tiers (`$tier0_cache` .. `$tier5_storage`). Shared rules: [`std-crypto-library.md`](std-crypto-library.md) §1.3, §2.2-2.4.
- **NOTE (error type)**: `Result[T, HashKdfError]` in earlier drafts was shorthand; all fallible APIs return `HashKdfError` (§6.1) or the PyCA error structs (`InvalidKey`, `InvalidSignature`, `InvalidToken`, `AlreadyFinalized`, `UnsupportedAlgorithm`) from [`std-crypto-library.md`](std-crypto-library.md) §4.
> **PENDING CONVENTION (R2-F5-01)**: trait objects (`&dyn Trait`, `$own dyn Trait`), the `$self_ref` receiver and angle-form `Zeroizing<T>`/`Option<T>` are kept in the dominant existing spelling; see R2-F3-04, R2-F4-01 (`$own dyn Trait` owned form, adopted here) and R2-A3-25.

---

# 1. CRYPTOGRAPHIC HASHES, XOFs, ZK HASHES & MERKLE TREES (`$std::crypto::hash`)

## 1.0 Core classes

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
    $fn:"prove_inclusion"($self_ref, u64 leaf_idx) -> Result[MerkleProof, HashKdfError];
    $fn:"verify_inclusion"(HashAlg alg, &$buf[u8, 32] root, &$buf[u8] leaf, &MerkleProof proof) -> bool;
}
```


## 1.1 Execution classes of the hash module

| API | Class | Notes |
| :-- | :-- | :-- |
| `StreamingHash::update/finalize/oneshot` on in-memory data | COMPUTE | O(n) arithmetic, never blocks; `oneshot` of buffers larger than 64 MiB should use the `_async` forms so a scheduler worker is not monopolised |
| `oneshot_async`, `HashReader::file_digest`, `digest_reader` | ASYNC | `$handle[Result[...]]`; reads far tiers (`$tier3_cxl` .. `$tier5_storage`) in 1 MiB windows, double-buffered |
| `Blake3Hasher::update_rayon` | ASYNC | fans 1 KiB chunks over the worker pool; the returned handle resolves when the subtree chaining values are merged (name kept from the Rust crate; Vetra schedules on `$routine` workers) |
| `MerkleTree::build` (> 4096 leaves) | ASYNC via `build_async`; COMPUTE below that | |
| `finalize` internal-state wipe | SYNC-GATE | constant-time zeroization of the sponge/compression state |

## 1.2 Algorithm parameter table

| `HashAlg` / class | Digest bytes | Block/rate bytes | Standard | Security (collision) | Status |
| :-- | --: | --: | :-- | --: | :-- |
| `Sha1Legacy` / `SHA1` | 20 | 64 | FIPS 180-4 | broken (SHAttered, chosen-prefix 2019/2020) | HMAC/legacy only; plain use needs `usedforsecurity <- false` |
| `Sha224` | 28 | 64 | FIPS 180-4 | 112 | ok |
| `Sha256` | 32 | 64 | FIPS 180-4 | 128 | default |
| `Sha384` | 48 | 128 | FIPS 180-4 | 192 | ok |
| `Sha512` | 64 | 128 | FIPS 180-4 | 256 | ok |
| `Sha512_256` / `SHA512_224` | 32 / 28 | 128 | FIPS 180-4 | 128 / 112 | length-extension-resistant truncation |
| `Sha3_224/256/384/512` | 28/32/48/64 | 144/136/104/72 | FIPS 202 | 112/128/192/256 | ok |
| `Keccak256` | 32 | 136 | original Keccak padding `0x01` (Ethereum) | 128 | interop only; distinct from `Sha3_256` (padding `0x06`) |
| `Blake2s_256` | 32 (1..32 configurable) | 64 | RFC 7693 | 128 | ok |
| `Blake2b_512` | 64 (1..64 configurable) | 128 | RFC 7693 | 256 | ok |
| `Blake3_256` | 32 (XOF, any length) | 64 B block, 1024 B chunk | BLAKE3 spec | 128 | ok, tree-parallel |
| `SM3` | 32 | 64 | GB/T 32905-2016, RFC draft | 128 | national-standard profile |
| `Ripemd160` | 20 | 64 | ISO/IEC 10118-3 | 80 | legacy (Bitcoin address hashing), `$cap_crypto_legacy` |
| `MD5` | 16 | 64 | RFC 1321 | broken | legacy checksums only; `usedforsecurity <- false` required |

Padding/endianness: SHA-1/2 are Merkle-Damgard with big-endian length; SHA-3 is a sponge over Keccak-f[1600] (24 rounds); BLAKE2/BLAKE3 little-endian words. Output of every `oneshot` equals the NIST/RFC vector (CAVP/SHAVS "short/long message" and "Monte Carlo" sets are mandatory tests).

```vetra
$class: "StreamingHashExt" {
    $static $fn:"oneshot_async"(HashAlg alg, &$buf[u8] far_data) -> $handle[$buf[u8]];                 # ASYNC
    $fn:"clone"(&self) -> StreamingHash;                                                                # COMPUTE; O(1) state copy
    $fn:"reset"(&mut $self) -> void;
    $fn:"digest_size"(&self) -> usize;
    $fn:"block_size"(&self) -> usize;
    $static $fn:"digest_size_of"(HashAlg alg) -> usize;
    $static $fn:"is_legacy"(HashAlg alg) -> bool;
}
$class: "Ripemd160" {
    $static $fn:"oneshot"(&$buf[u8] data) -> $buf[u8, 20];                                              # requires $cap_crypto_legacy
}
```

## 1.3 SHA-3 family, cSHAKE, KMAC, TupleHash, ParallelHash, KangarooTwelve (SP 800-185)

```vetra
$class: "Shake128Xof" {
    $static $fn:"new"() -> Shake128Xof;
    $static $fn:"cshake"(&$buf[u8] func_name_N, &$buf[u8] custom_S) -> Shake128Xof;       # N,S both empty => plain SHAKE128
    $fn:"absorb"(&mut $self, &$buf[u8] data) -> void;
    $fn:"squeeze"(&mut $self, &mut $buf[u8] out) -> void;                                  # may be called repeatedly; after the first squeeze absorb is an error (ReusedAfterFinal)
    $fn:"squeeze_async"(&mut $self, &mut $buf[u8] far_out) -> $handle[$void];              # ASYNC for far-tier output
}
$class: "TupleHash" {
    $static $fn:"tuple_hash_128"(&$list<$buf[u8]> items, usize out_len, &$buf[u8] custom_S) -> $buf[u8];     # unambiguous encoding of the tuple (encode_string per item)
    $static $fn:"tuple_hash_256"(&$list<$buf[u8]> items, usize out_len, &$buf[u8] custom_S) -> $buf[u8];
    $static $fn:"tuple_hash_xof_256"(&$list<$buf[u8]> items, &$buf[u8] custom_S) -> Shake256Xof;                 # XOF variant: output length not bound into the hash
}
$class: "ParallelHash" {
    $static $fn:"parallel_hash_128"(&$buf[u8] data, usize block_bytes, usize out_len, &$buf[u8] custom_S) -> $buf[u8];
    $static $fn:"parallel_hash_256"(&$buf[u8] data, usize block_bytes, usize out_len, &$buf[u8] custom_S) -> $buf[u8];
    $static $fn:"parallel_hash_256_async"(&$buf[u8] far_data, usize block_bytes, usize out_len, &$buf[u8] custom_S) -> $handle[$buf[u8]];   # ASYNC: blocks hashed on workers
}
$class: "KangarooTwelve" {
    # Keccak-p[1600, 12 rounds], 8192-byte leaves, 256-bit capacity
    $static $fn:"hash"(&$buf[u8] msg, &$buf[u8] customization, usize out_len) -> $buf[u8];
    $static $fn:"hash_async"(&$buf[u8] far_msg, &$buf[u8] customization, usize out_len) -> $handle[$buf[u8]];     # ASYNC leaf parallelism
}
$class: "TurboShake" {
    $static $fn:"turboshake128"(&$buf[u8] msg, u8 domain_sep_01_to_7f, usize out_len) -> Result[$buf[u8], HashKdfError];
    $static $fn:"turboshake256"(&$buf[u8] msg, u8 domain_sep_01_to_7f, usize out_len) -> Result[$buf[u8], HashKdfError];
}
```
`Kmac128`/`Kmac256` follow SP 800-185: `KMAC(K, X, L, S) = cSHAKE(bytepad(encode_string(K), rate) || X || right_encode(L), L, "KMAC", S)`; `KMACXOF` uses `right_encode(0)` so the output length is not bound. Key length must be >= 16 bytes (KMAC128) or 32 bytes (KMAC256) in the default policy (shorter => `KeyLengthInvalid`). Domain-separation bytes: SHA3 `0x06`, SHAKE `0x1F`, cSHAKE `0x04`, Keccak `0x01`.

## 1.4 BLAKE2 (keyed, salted, personalised, tree) and BLAKE3 (keyed, derive_key, XOF, seek, Bao)

```vetra
$struct: Blake2Params {
    usize digest_size;                 # 1..64 (b) / 1..32 (s)
    $buf[u8] key;                      # 0..64 (b) / 0..32 (s) bytes; non-empty => keyed mode (a MAC)
    $buf[u8] salt;                     # exactly 16 (b) / 8 (s) bytes or empty
    $buf[u8] personal;                 # exactly 16 (b) / 8 (s) bytes or empty
    u8 fanout; u8 depth; u32 leaf_length; u64 node_offset; u8 node_depth; u8 inner_length; bool last_node;   # tree hashing parameters (sequential default: fanout=1, depth=1)
}
$class: "Blake2bParam" {
    $static $fn:"new_param"(&Blake2Params p) -> Result[StreamingHash, HashKdfError];                       # KeyLengthInvalid / DigestSizeInvalid
}
$class: "Blake3Ext" {
    $fn:"finalize_xof_reader"(&self) -> Blake3Reader;                          # unbounded XOF stream
    $fn:"reset"(&mut $self) -> void;
}
$class: "Blake3Reader" {
    $fn:"fill"(&mut $self, &mut $buf[u8] out) -> void;
    $fn:"seek"(&mut $self, u64 offset) -> Result[$void, HashKdfError];         # SeekOutOfRange beyond 2^64 - 1
    $fn:"position"(&self) -> u64;
}
$class: "Bao" {
    # Verified streaming (BLAKE3 tree = Merkle tree): encode with outboard or combined layout
    $static $fn:"encode_outboard_async"(&$buf[u8] far_data) -> $handle[($buf[u8, 32], $buf[u8])];            # ASYNC: (root hash, outboard tree)
    $static $fn:"decode_slice"(&$buf[u8, 32] root, u64 slice_start, u64 slice_len, &$buf[u8] slice_encoding) -> Result[$buf[u8], HashKdfError];   # BaoVerificationFailed on mismatch
    $static $fn:"extract_slice"(&$buf[u8] combined_encoding, u64 slice_start, u64 slice_len) -> Result[$buf[u8], HashKdfError];
}
```
BLAKE3 `derive_key` context strings must be hard-coded application-unique strings (`"vetra-example 2026-11-13 session v1"` style: application name, date, purpose); the library rejects contexts containing a NUL byte or longer than 4 KiB. Keyed mode needs exactly 32 bytes.

## 1.5 ZK-friendly hashes: Poseidon2, MiMC, Rescue-Prime

`Poseidon2Hash` instantiates `t` (state width) in {2, 3, 4, 8, 12, 16} with S-box `x^5` (BN254 / BLS12-381 scalar fields; the S-box exponent is the smallest `d` with `gcd(d, p-1) = 1`: `x^5` for BN254/BLS12-381, `x^7` for Goldilocks and BabyBear, `x^3` for KoalaBear), `R_F = 8` external full rounds and `R_P` internal partial rounds from the reference parameter generator (BN254 t=3: `R_P = 56`; BLS12-381 t=3: `R_P = 56`; Goldilocks t=12: `R_P = 22`). MDS: external circulant, internal diagonal matrix `M_I = 1 + diag(mu)`. `MiMC` is `x^3` Feistel/sponge over the field (91 rounds on BN254, `ceil(log_3(p))`), provided for legacy circuits; `RescuePrime` (alpha = 5, alpha^-1 power map) for STARK-friendly use. All three are COMPUTE and constant-time over secret field elements (they hash witnesses). Sponge: rate `t-1`, capacity 1 element, 10*1 field padding.

```vetra
$enum: ZkField { Bn254Fr, Bls12_381Fr, Goldilocks, BabyBear, KoalaBear }
$class: "ZkHash" {
    $static $fn:"poseidon2"(ZkField f, &$list<$buf[u8, 32]> inputs, usize width_t) -> Result[$buf[u8, 32], HashKdfError];
    $static $fn:"mimc_sponge"(ZkField f, &$list<$buf[u8, 32]> inputs, usize outputs) -> Result[$list<$buf[u8, 32]>, HashKdfError];
    $static $fn:"rescue_prime"(ZkField f, &$list<$buf[u8, 32]> inputs, usize outputs) -> Result[$list<$buf[u8, 32]>, HashKdfError];
}
```

## 1.6 Merkle trees: RFC 6962 / RFC 9162 inclusion and consistency, append-only logs

```vetra
$struct: ConsistencyProof { u64 old_size; u64 new_size; $list<$buf[u8, 32]> path; }

$class: "MerkleTreeExt" {
    $fn:"len"(&self) -> u64;
    $fn:"append"(&mut $self, &$buf[u8] leaf) -> u64;                                                    # returns index; O(log n) amortised via frontier
    $fn:"root_at"(&self, u64 size) -> Result[$buf[u8, 32], HashKdfError];                                 # historic root (TreeIndexOutOfRange)
    $fn:"prove_consistency"(&self, u64 old_size, u64 new_size) -> Result[ConsistencyProof, HashKdfError];
    $static $fn:"verify_consistency"(HashAlg alg, &$buf[u8, 32] old_root, &$buf[u8, 32] new_root, &ConsistencyProof proof) -> bool;   # RFC 9162 §2.1.4.2
    $static $fn:"leaf_hash"(HashAlg alg, &$buf[u8] leaf) -> $buf[u8, 32];                               # H(0x00 || leaf)
    $static $fn:"node_hash"(HashAlg alg, &$buf[u8, 32] left, &$buf[u8, 32] right) -> $buf[u8, 32];     # H(0x01 || l || r)
    $static $fn:"build_async"(HashAlg alg, &$list<$buf[u8]> leaves) -> $handle[MerkleTree];             # ASYNC for > 4096 leaves: level-parallel
}
```
Structure: `MTH({}) = H("")`; `MTH({d0}) = H(0x00 || d0)`; for `n > 1`, `k` = the largest power of two strictly less than `n`, `MTH(D[n]) = H(0x01 || MTH(D[0:k]) || MTH(D[k:n]))`. Inclusion proof length is `ceil(log2 n)` hashes at most. A proof whose length does not match the position-implied length returns `false` from `verify_inclusion` (extra or missing hashes are rejected, preventing second-preimage tricks). Odd levels do not duplicate the last node (unlike Bitcoin's tree; `BitcoinMerkle::root` is a separate legacy function showing CVE-2012-2459 mitigation: it rejects duplicate adjacent hashes).

## 1.7 Worked example: tamper-evident log with checkpoints

```vetra
at $env:$path::$default <- "std.crypto" get .

$async $fn:"publish_checkpoint"(&mut MerkleTree log, &$list<$buf[u8]> new_entries, &$buf[u8, 32] last_root, u64 last_size) -> Result[($buf[u8, 32], ConsistencyProof), HashKdfError] {
    for (e in new_entries) { MerkleTreeExt::append(log, e); }
    $var: u64 new_size <- MerkleTreeExt::len(log);
    $var: $buf[u8, 32] new_root <- log.root_hash();
    $var: ConsistencyProof proof <- MerkleTreeExt::prove_consistency(log, last_size, new_size)?;
    $if (!MerkleTreeExt::verify_consistency(HashAlg::Sha256, last_root, &new_root, &proof)) {
        $ret Err(HashKdfError::ConsistencyProofInvalid);
    }
    $ret Ok((new_root, proof));
}

$test: "merkle_consistency_catches_rewritten_history" {
    $var: MerkleTree good <- MerkleTree::build(HashAlg::Sha256, &[b"a", b"b", b"c"]);
    $var: $buf[u8, 32] old_root <- good.root_hash();
    $var: MerkleTree evil <- MerkleTree::build(HashAlg::Sha256, &[b"a", b"X", b"c", b"d"]);
    $var: ConsistencyProof p <- MerkleTreeExt::prove_consistency(&evil, 3u64, 4u64)?;
    assert_false(MerkleTreeExt::verify_consistency(HashAlg::Sha256, &old_root, &evil.root_hash(), &p));
}
```

---

# 2. MESSAGE AUTHENTICATION CODES (`$std::crypto::mac`)

## 2.0 Core classes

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


## 2.1 MAC execution classes, key rules and parameter table

All MAC calls on in-memory data are COMPUTE; `*_async` forms (`Hmac::compute_async`, `Kmac256::mac_async`, `AesCmac::compute_async`) stream far-tier messages and are ASYNC. Tag verification (`verify_ct`) is `[$const_time]` in the tag and key.

| MAC | Key | Tag | Standard | Notes |
| :-- | :-- | --: | :-- | :-- |
| `Hmac` (`SHA-1/2/3`, `BLAKE2`) | any length (keys longer than the block are hashed; keys shorter than the digest size emit `$warn` and fail `fips_only`) | digest size (truncation allowed >= max(8 B, digest/2) per SP 800-107) | RFC 2104, FIPS 198-1 | HMAC-SHA-1 is acceptable (no collision dependence) |
| `Kmac128`/`Kmac256` (`Kmac*Xof`) | >= 16 / 32 B | any (`L` bound into the MAC unless XOF) | SP 800-185 | native keyed sponge; preferred over HMAC-SHA3 |
| `Poly1305` | 32 B one-time (r clamped, s) | 16 | RFC 8439 | key MUST NOT be reused: `Poly1305::one_time_mac` consumes `Zeroizing` key by value |
| `AesCmac` / `CMAC` | 16/24/32 B | 16 | RFC 4493, SP 800-38B | messages that are an exact multiple of the block use `K1`, others `K2` + 10*0 padding |
| `Gmac` / `GHASH` | 16 B hash subkey `H = E_K(0)` | 16 | SP 800-38D | nonce reuse is catastrophic; public only through AEAD or `Gmac` with a counter-checked 96-bit IV |
| `SipHash24` / `SipHash13` / `SipHash128` | 16 B | 8 / 8 / 16 | Aumasson-Bernstein | not a cryptographic MAC for long-term authentication; hash-table DoS defence only |
| `Blake2Mac` / `Blake3Keyed` | <= 64 / 32 B | up to 64 / any | RFC 7693, BLAKE3 | keyed modes, no HMAC wrapper needed |

```vetra
$class: "MacExt" {
    $static $fn:"hmac_async"(HashAlg alg, &$buf[u8] key, &$buf[u8] far_msg) -> $handle[$buf[u8]];                  # ASYNC
    $static $fn:"gmac"[$const_time](&$buf[u8] key, &$buf[u8, 12] iv, &$buf[u8] aad) -> $buf[u8, 16];
    $static $fn:"siphash13"(&$buf[u8, 16] key, &$buf[u8] msg) -> u64;
    $static $fn:"siphash24_128"(&$buf[u8, 16] key, &$buf[u8] msg) -> $buf[u8, 16];
    $static $fn:"blake2b_mac"(&$buf[u8] key, &$buf[u8] msg, usize tag_len) -> Result[$buf[u8], HashKdfError];
    $static $fn:"truncate_tag"(&$buf[u8] tag, u32 bytes) -> Result[$buf[u8], HashKdfError];
    $static $fn:"hmac_verify_multi"[$const_time](HashAlg alg, &$list<$buf[u8]> keys, &$buf[u8] msg, &$buf[u8] tag) -> bool;   # key-rotation verify: evaluates ALL keys (no early exit)
}
```
`hmac_verify_multi` runs every candidate key to keep timing independent of which key matched (key-rotation windows). Test vectors: RFC 4231 (HMAC-SHA-2), RFC 2202 (HMAC-SHA-1/MD5), RFC 4493 (CMAC), RFC 8439 A.3 (Poly1305), NIST SP 800-185 sample files (KMAC), SipHash reference vectors (64 inputs).

> **PENDING CONVENTION (R2-F5-03)**: `$buf[u8]::from_list` (build a buffer from a `$list<u8>`) is not defined in conventions; proposed. C: memcpy into a sized array; C++: `std::vector<uint8_t>(first, last)`; Java: `Arrays.copyOf`; Python: `bytes(list)`; Rust: `Vec<u8>` / `.into_boxed_slice()`. Range indexing `buf[a..b]` follows the usage in std-crypto-library §5.3.

## 2.2 Worked example: rotating-key signed cookie

```vetra
$fn:"seal_cookie"(&$buf[u8] current_key, &$buf[u8] payload) -> $buf[u8] {
    $var: $buf[u8] tag <- Hmac::compute(HashAlg::Sha256, current_key, payload);
    $var: $list<u8> out <- [];
    for (b in payload) { out.push(b); }
    for (b in &tag) { out.push(b); }
    $ret $buf[u8]::from_list(&out);
}

$fn:"open_cookie"(&$list<$buf[u8]> accepted_keys, &$buf[u8] cookie) -> Option[$buf[u8]] {
    $if (cookie.len() < 32usize) { $ret None; }
    $var: usize split <- cookie.len() - 32usize;
    $var: $buf[u8] payload <- cookie[0..split];
    $var: $buf[u8] tag     <- cookie[split..cookie.len()];
    $if (MacExt::hmac_verify_multi(HashAlg::Sha256, accepted_keys, &payload, &tag)) { $ret Some(payload); }
    $ret None;
}
```

---

# 3. KEY DERIVATION, MEMORY-HARD PASSWORD HASHING & SHAMIR SECRET SHARING (`$std::crypto::kdf`)

## 3.0 Core classes

```vetra
$class: "Hkdf" {
    # RFC 5869 Extract-then-Expand
    $fn:"extract"(HashAlg alg, &$buf[u8] salt, &$buf[u8] ikm) -> Zeroizing[$buf[u8]];
    $fn:"expand"(HashAlg alg, &$buf[u8] prk, &$buf[u8] info, u32 okm_len) -> Zeroizing[$buf[u8]];
    $fn:"derive"(HashAlg alg, &$buf[u8] salt, &$buf[u8] ikm, &$buf[u8] info, u32 okm_len) -> Zeroizing[$buf[u8]];
}

$enum: Argon2Variant { Argon2d, Argon2i, Argon2id }

$class: "Argon2" {
    # RFC 9106 memory-hard password & key derivation
    $fn:"hash_encoded"(Argon2Variant v, &$buf[u8] pwd, u32 mem_kib, u32 iters, u32 parallelism) -> Result[string, HashKdfError];
    $fn:"verify_encoded"[$const_time](&$buf[u8] pwd, string phc_hash) -> bool;
    $fn:"derive_key"(&$buf[u8] pwd, &$buf[u8] salt, u32 mem_kib, u32 iters, u32 lanes) -> Result[Zeroizing[$buf[u8, 32]], HashKdfError];
}

$class: "Pbkdf2" {
    $fn:"derive"(HashAlg alg, &$buf[u8] pwd, &$buf[u8] salt, u32 iterations, u32 out_len) -> Zeroizing[$buf[u8]];
}

$class: "Scrypt" {
    $fn:"derive"(&$buf[u8] pwd, &$buf[u8] salt, u32 log_n, u32 r, u32 p, u32 out_len) -> Result[Zeroizing[$buf[u8]], HashKdfError];
}

# Finite-Field GF(256) Threshold Secret Sharing (Shamir)
$struct: SecretShare { u8 share_index_x; $buf[u8] y_bytes; }

$class: "ShamirSecretShare" {
    $fn:"split"(&$buf[u8] secret, u8 threshold_k, u8 total_n) -> Result[$list<SecretShare>, HashKdfError];
    $fn:"combine"(&$list<SecretShare> k_shares) -> Result[Zeroizing[$buf[u8]], HashKdfError];
}

$test: "crypto_hash_merkle_and_hkdf_smoke" {
    $var: MerkleTree mt <- MerkleTree::build(HashAlg::Sha256, &[b"tx0", b"tx1", b"tx2", b"tx3"]);
    $var: MerkleProof pf <- mt.prove_inclusion(2u64)?;
    assert_true(MerkleTree::verify_inclusion(HashAlg::Sha256, &mt.root_hash(), b"tx2", &pf));

    $var: Zeroizing[$buf[u8]] key <- Hkdf::derive(HashAlg::Sha256, b"salt", b"ikm", b"session-key", 32u);
    assert_eq(key.borrow().len(), 32u);
}
```


## 3.1 KDF execution classes

| API | Class | Notes |
| :-- | :-- | :-- |
| `Hkdf::*`, `X963KDF`, `ConcatKDF*`, `KBKDF*` | COMPUTE | O(out_len / digest) hash calls |
| `Pbkdf2`, `Scrypt`, `Argon2`, `BcryptKdf`, `BalloonHash` sync `derive` | COMPUTE (cooperative) | runs to completion on the calling worker with a `$yield` checkpoint at every Argon2 slice / scrypt BlockMix batch / 4096 PBKDF2 iterations, so other tasks on the worker are not starved; wall time is 10 ms to seconds |
| `*_async` (`Argon2::derive_key_async`, `Scrypt::derive_async`, `Pbkdf2::derive_async`, `PasswordHasher::*_async`) | ASYNC | `$handle[Result[...]]`; the work and its `$tier2_dram` matrix run on the crypto worker pool; completion via `$intr_cycle`; preferred in servers (login hot path) |
| working-memory wipe at completion | SYNC-GATE | constant-time zeroization of the Argon2 matrix / scrypt `V` array |

## 3.2 HKDF, TLS 1.3 key schedule helpers, SP 800-108

```vetra
$class: "HkdfExt" {
    $static $fn:"expand_label"(HashAlg alg, &$buf[u8] secret, &$buf[u8] label, &$buf[u8] context, u16 length) -> Result[Zeroizing[$buf[u8]], HashKdfError];     # TLS 1.3 HKDF-Expand-Label ("tls13 " prefix)
    $static $fn:"derive_secret"(HashAlg alg, &$buf[u8] secret, &$buf[u8] label, &$buf[u8] transcript_hash) -> Result[Zeroizing[$buf[u8]], HashKdfError];
    $static $fn:"extract_then_expand_async"(HashAlg alg, &$buf[u8] salt, &$buf[u8] ikm, &$buf[u8] info, u32 okm_len) -> $handle[Result[Zeroizing[$buf[u8]], HashKdfError]];
}
$enum: KbkdfMode { Counter, Feedback, DoublePipeline }
$class: "Kbkdf" {
    # NIST SP 800-108r1 with HMAC or CMAC PRF; counter/feedback/double-pipeline; fixed-input layout configurable
    $static $fn:"derive_hmac"(KbkdfMode mode, HashAlg prf, &$buf[u8] kin, &$buf[u8] label, &$buf[u8] context, u32 l_bits, u8 r_bits, Option[&$buf[u8]] iv) -> Result[Zeroizing[$buf[u8]], HashKdfError];
    $static $fn:"derive_cmac"(KbkdfMode mode, &$buf[u8] kin, &$buf[u8] label, &$buf[u8] context, u32 l_bits, u8 r_bits, Option[&$buf[u8]] iv) -> Result[Zeroizing[$buf[u8]], HashKdfError];
}
```
`expand_label` returns `OutputTooLong` for `length > 255 * hash_len`. `HKDF-Extract` with an absent salt uses `HashLen` zero bytes; `HKDF-Expand` with an empty `info` is valid; `okm_len = 0` returns an empty buffer. Using a non-uniform secret directly as `prk` in `expand` is only valid for already-uniform keys (document: do not call `expand` on a Diffie-Hellman output; call `extract` first).

## 3.3 Password hashing: Argon2, scrypt, bcrypt, PBKDF2, Balloon

| Function | Parameters and bounds | Output | Memory | Notes |
| :-- | :-- | :-- | :-- | :-- |
| `Argon2` (`Argon2id` default) | `m` KiB >= `8p` (max 2^32-1), `t` >= 1, `p` 1..2^24-1, version 0x13 (0x10 accepted for verification only), salt >= 8 B (16 recommended), tag 4..2^32-1 B, optional secret (pepper) and associated data | PHC `$argon2id$v=19$m=..,t=..,p=..$salt$hash` | `m` KiB in locked `$tier2_dram` | RFC 9106 first recommended: `m = 2 GiB, t = 1, p = 4`; second: `m = 64 MiB, t = 3, p = 4` (memory-constrained); OWASP floor `m = 19 MiB, t = 2, p = 1` |
| `Scrypt` | `N = 2^log_n` (`N >= 2`, power of two), `r >= 1`, `p >= 1`, `r*p < 2^30`, `N < 2^(128*r/8)` | raw or `$scrypt$ln=17,r=8,p=1$..` | `128*N*r` bytes | OWASP: `N = 2^17, r = 8, p = 1`; memory over `max_memory` => `InvalidParams` before allocation |
| `BcryptKdf`/`Bcrypt` | cost 4..31 (2^cost rounds), 16 B salt, password 1..72 bytes (NUL-terminated in `$2b$`; longer passwords are rejected with `PasswordTooLong` rather than silently truncated) | `$2b$12$` + 22 chars salt + 31 chars hash (60 B); `BcryptKdf` (OpenSSH `bcrypt_pbkdf`) raw | 4 KiB | prehash via `Bcrypt::hash_prehashed` (HMAC-SHA-256 -> base64, 44 B) to lift the 72-byte limit |
| `Pbkdf2` | iterations >= 1; OWASP floors: HMAC-SHA-256 600 000, HMAC-SHA-512 210 000, HMAC-SHA-1 1 300 000 | any length (`<= (2^32-1)*hLen`) | O(1) | not memory-hard; needed for FIPS and WPA2 (4096 x HMAC-SHA1) |
| `BalloonHash` | `s_cost` blocks, `t_cost` rounds, `delta` = 3 | any | `s_cost * digest` | provably memory-hard; password-hashing-competition finalist, rarely deployed |

```vetra
$struct: Argon2Policy { u32 min_mem_kib; u32 min_iters; u32 min_lanes; u32 target_ms; }
$class: "Argon2Policy" {
    $static $fn:"owasp_min"() -> Argon2Policy;                           # 19 MiB, t=2, p=1
    $static $fn:"rfc9106_low_memory"() -> Argon2Policy;                  # 64 MiB, t=3, p=4
    $static $fn:"rfc9106_high_memory"() -> Argon2Policy;                 # 2 GiB, t=1, p=4
    $static $fn:"unsafe_override"(u32 mem, u32 t, u32 p) -> Argon2Policy;
    $static $fn:"calibrate_async"(u32 target_ms, u32 max_mem_kib) -> $handle[Argon2Policy];   # ASYNC: benchmark on this host, picks m, t for target latency
}
$class: "Argon2Ext" {
    $static $fn:"derive_key_async"(&$buf[u8] pwd, &$buf[u8] salt, u32 mem_kib, u32 iters, u32 lanes) -> $handle[Result[Zeroizing[$buf[u8, 32]], HashKdfError]];   # ASYNC
    $static $fn:"derive_with_secret"(Argon2Variant v, &$buf[u8] pwd, &$buf[u8] salt, &$buf[u8] secret, &$buf[u8] ad, u32 mem_kib, u32 iters, u32 lanes, usize out_len) -> Result[Zeroizing[$buf[u8]], HashKdfError];
}
$class: "ScryptExt" {
    $static $fn:"derive_async"(&$buf[u8] pwd, &$buf[u8] salt, u32 log_n, u32 r, u32 p, u32 out_len) -> $handle[Result[Zeroizing[$buf[u8]], HashKdfError]];   # ASYNC
    $static $fn:"memory_required"(u32 log_n, u32 r, u32 p) -> u64;                                                                                              # 128*N*r (+ 128*r*p)
}
$class: "Bcrypt" {
    $static $fn:"hash"(&$buf[u8] password, u8 cost, &mut OsCsprng rng) -> Result[string, HashKdfError];                        # $2b$
    $static $fn:"hash_prehashed"(&$buf[u8] password, u8 cost, &mut OsCsprng rng) -> Result[string, HashKdfError];
    $static $fn:"verify"[$const_time](&$buf[u8] password, &string hash) -> Result[bool, HashKdfError];                        # accepts $2a$/$2b$/$2y$
}
$class: "Pbkdf2Ext" {
    $static $fn:"derive_async"(HashAlg alg, &$buf[u8] pwd, &$buf[u8] salt, u32 iterations, u32 out_len) -> $handle[Zeroizing[$buf[u8]]];   # ASYNC
}
```
Not provided: `PBKDF1` (RFC 8018 legacy), `yescrypt`, `md5-crypt`/`sha256-crypt`/`sha512-crypt` (crypt(3)), `Catena`, `Lyra2`, `Makwa`: see 6.8. Verification of PHC strings always re-derives with the *stored* parameters, then compares in constant time; unknown algorithm identifiers return `PhcParse`.

## 3.4 Shamir secret sharing details

`ShamirSecretShare` works byte-wise over GF(2^8) with the AES polynomial `x^8 + x^4 + x^3 + x + 1` (0x11B); x-coordinates are `1..n` (never 0), the secret is the polynomial constant term; random coefficients come from `OsCsprng` (one fresh `k-1` coefficient set per secret byte). Share wire format: `x || y[0..len]`; with the optional integrity extension (`split_with_digest`, SLIP-39 style) a 4-byte `HMAC-SHA-256` digest of the secret is embedded as a pseudo-share so that `combine` detects wrong or mixed shares (`ShareInconsistent`) instead of returning garbage. Limits: `2 <= k <= n <= 255`; `k = 1` returns `ThresholdInvalid` (it would copy the secret). Interpolation is constant-time in the share *values* (table-free GF multiplication using bitmasks); the x-coordinates are public. Plain Shamir is information-theoretically hiding but not verifiable: use Feldman/Pedersen VSS ([`std-crypto-zk-mpc-fhe-library.md`](std-crypto-zk-mpc-fhe-library.md)) when dealers may cheat.

```vetra
$class: "ShamirExt" {
    $static $fn:"split_with_digest"(&$buf[u8] secret, u8 k, u8 n, &mut OsCsprng rng) -> Result[$list<SecretShare>, HashKdfError];
    $static $fn:"combine_verified"(&$list<SecretShare> shares) -> Result[Zeroizing[$buf[u8]], HashKdfError];
    $static $fn:"refresh_shares"(&$list<SecretShare> shares, &mut OsCsprng rng) -> Result[$list<SecretShare>, HashKdfError];     # proactive resharing: adds a zero-secret sharing, same secret
}
```

## 3.5 Worked example: login with transparent parameter upgrade

```vetra
at $env:$path::$default <- "std.crypto" get .

$async $fn:"login"(&$buf[u8] password, &string stored_phc, &Argon2Policy policy, &mut OsCsprng rng) -> Result[Option[string], HashKdfError] {
    $var: bool ok <- $await PasswordHasher::verify_async(password, stored_phc)?;
    $if (!ok) { $ret Ok(None); }
    $var: PhcString parsed <- PhcString::parse(stored_phc)?;
    $if (parsed.needs_rehash(policy)) {
        $var: string upgraded <- $await PasswordHasher::hash_argon2id_async(password, policy, rng)?;
        $ret Ok(Some(upgraded));
    }
    $ret Ok(None);
}
```

---

# 4. SPONGE / MERKLE / ARGON2ID STATE MACHINE (`$stmac`)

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
    $transition: (from: $state_hash_absorbing_blocks,     to: $state_hash_finalized_zeroized,    on: md_padding_and_final_block);
    $transition: (from: $state_hash_finalized_zeroized,   to: $state_hash_sponge_uninitialized,  on: reset_or_rekey);
}
```

---

# 5. PyCA `cryptography.hazmat.primitives.hashes`, `Hashlib` (`hashlib` Parity), `MAC`, `KDF` & `twofactor`

> Exhaustive standard library surface aligning `$std::crypto::hash`, `$std::crypto::mac`, `$std::crypto::kdf`, and `$std::crypto::twofactor` with Python's `cryptography` (`PyCA`) and `hashlib`. Note: `Poly1305` (`mac`) and `Scrypt` (`kdf`) are defined in Sections 2–3 above and satisfy the MAC and `KeyDerivationFunction` contracts below.

```vetra
# ==========================================
# A. PyCA HashAlgorithm Traits & Concrete Hash Classes (hashes)
# ==========================================
$trait: HashAlgorithm {
    $fn:"name"(&self) -> str;
    $fn:"digest_size"(&self) -> usize;
    $fn:"block_size"(&self) -> Option[usize];
}

$trait: ExtendableOutputFunction {
    $fn:"name"(&self) -> str;
}

$trait: HashContext {
    $fn:"algorithm"(&self) -> &dyn HashAlgorithm;
    $fn:"update"(&mut self, &$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $fn:"update_into"(&mut self, &$buf[u8] data, &mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];
    $fn:"finalize"(&mut self) -> Result[Vec[u8], AlreadyFinalized];
    $fn:"copy"(&self) -> Result[$own dyn HashContext, AlreadyFinalized];
}

$cls: "SHA1"       $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha1"; }       $mtd:"digest_size"() -> usize { $ret 20usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(64usize); } }
$cls: "SHA224"     $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha224"; }     $mtd:"digest_size"() -> usize { $ret 28usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(64usize); } }
$cls: "SHA256"     $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha256"; }     $mtd:"digest_size"() -> usize { $ret 32usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(64usize); } }
$cls: "SHA384"     $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha384"; }     $mtd:"digest_size"() -> usize { $ret 48usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(128usize); } }
$cls: "SHA512"     $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha512"; }     $mtd:"digest_size"() -> usize { $ret 64usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(128usize); } }
$cls: "SHA512_224" $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha512-224"; } $mtd:"digest_size"() -> usize { $ret 28usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(128usize); } }
$cls: "SHA512_256" $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha512-256"; } $mtd:"digest_size"() -> usize { $ret 32usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(128usize); } }
$cls: "SHA3_224"   $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha3-224"; }   $mtd:"digest_size"() -> usize { $ret 28usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(144usize); } }
$cls: "SHA3_256"   $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha3-256"; }   $mtd:"digest_size"() -> usize { $ret 32usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(136usize); } }
$cls: "SHA3_384"   $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha3-384"; }   $mtd:"digest_size"() -> usize { $ret 48usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(104usize); } }
$cls: "SHA3_512"   $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sha3-512"; }   $mtd:"digest_size"() -> usize { $ret 64usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(72usize); } }
$cls: "SM3"        $impl HashAlgorithm { $mtd:"name"() -> str { $ret "sm3"; }        $mtd:"digest_size"() -> usize { $ret 32usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(64usize); } }
$cls: "MD5"        $impl HashAlgorithm { $mtd:"name"() -> str { $ret "md5"; }        $mtd:"digest_size"() -> usize { $ret 16usize; } $mtd:"block_size"() -> Option[usize] { $ret Some(64usize); } }

$cls: "BLAKE2b" $impl HashAlgorithm {
    usize digest_size;
    $static $method: "new"(usize digest_size <- 64usize) -> Result[BLAKE2b, InvalidKey];
    $mtd:"name"() -> str { $ret "blake2b"; }
    $mtd:"digest_size"() -> usize { $ret self.digest_size; }
    $mtd:"block_size"() -> Option[usize] { $ret Some(128usize); }
}

$cls: "BLAKE2s" $impl HashAlgorithm {
    usize digest_size;
    $static $method: "new"(usize digest_size <- 32usize) -> Result[BLAKE2s, InvalidKey];
    $mtd:"name"() -> str { $ret "blake2s"; }
    $mtd:"digest_size"() -> usize { $ret self.digest_size; }
    $mtd:"block_size"() -> Option[usize] { $ret Some(64usize); }
}

$cls: "SHAKE128" $impl HashAlgorithm, ExtendableOutputFunction {
    usize digest_size;
    $static $method: "new"(usize digest_size) -> SHAKE128;
    $mtd:"name"() -> str { $ret "shake128"; }
    $mtd:"digest_size"() -> usize { $ret self.digest_size; }
    $mtd:"block_size"() -> Option[usize] { $ret Some(168usize); }
}

$cls: "SHAKE256" $impl HashAlgorithm, ExtendableOutputFunction {
    usize digest_size;
    $static $method: "new"(usize digest_size) -> SHAKE256;
    $mtd:"name"() -> str { $ret "shake256"; }
    $mtd:"digest_size"() -> usize { $ret self.digest_size; }
    $mtd:"block_size"() -> Option[usize] { $ret Some(136usize); }
}

$cls: "Hash" $impl HashContext {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> Result[Hash, UnsupportedAlgorithm];
    $mtd:"algorithm"(&self) -> &dyn HashAlgorithm;
    $mtd:"update"(&mut self, &$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $mtd:"update_into"(&mut self, &$buf[u8] data, &mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];
    $mtd:"finalize"(&mut self) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"copy"(&self) -> Result[Hash, AlreadyFinalized];
}

$cls: "XOFHash" {
    $static $method: "new"(&dyn ExtendableOutputFunction algorithm) -> Result[XOFHash, UnsupportedAlgorithm];
    $mtd:"algorithm"(&self) -> &dyn ExtendableOutputFunction;
    $mtd:"update"(&mut self, &$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $mtd:"squeeze"(&mut self, usize length) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"copy"(&self) -> Result[XOFHash, AlreadyFinalized];
}

# ==========================================
# B. Python hashlib Standard-Library Parity
# ==========================================
$cls: "Hashlib" {
    $static $method: "algorithms_guaranteed"() -> Vec[str];
    $static $method: "algorithms_available"() -> Vec[str];
    $static $method: "new"(str name, &$buf[u8] data <- b"") -> Result[Hash, UnsupportedAlgorithm];
    $static $method: "file_digest"(str path, str digest <- "sha256") -> Result[Vec[u8], UnsupportedAlgorithm];
    $static $method: "pbkdf2_hmac"[$const_time](str hash_name, &$buf[u8] password, &$buf[u8] salt, u32 iterations, Option[usize] dklen <- None) -> Result[Vec[u8], UnsupportedAlgorithm];
    $static $method: "scrypt"[$const_time](&$buf[u8] password, &$buf[u8] salt, u32 n, u32 r, u32 p, u64 maxmem <- 33554432u64, usize dklen <- 64usize) -> Result[Vec[u8], InvalidKey];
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

# ==========================================
# C. PyCA Streaming MACs (HMAC, CMAC, KMAC-128)
# ==========================================
$cls: "HMAC" {
    $static $method: "new"[$const_time](&$buf[u8] key, &dyn HashAlgorithm algorithm) -> Result[HMAC, UnsupportedAlgorithm];
    $mtd:"algorithm"(&self) -> &dyn HashAlgorithm;
    $mtd:"update"(&mut self, &$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $mtd:"copy"(&self) -> Result[HMAC, AlreadyFinalized];
    $mtd:"finalize"[$const_time](&mut self) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] signature) -> Result[$void, InvalidSignature];
}

$cls: "CMAC" {
    $static $method: "new"[$const_time](&dyn HashAlgorithm algorithm) -> Result[CMAC, UnsupportedAlgorithm];
    $static $method: "from_block_cipher"[$const_time](str cipher_name, &$buf[u8] key) -> Result[CMAC, InvalidKey];
    $mtd:"update"(&mut self, &$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $mtd:"copy"(&self) -> Result[CMAC, AlreadyFinalized];
    $mtd:"finalize"[$const_time](&mut self) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] signature) -> Result[$void, InvalidSignature];
}

$cls: "Kmac128" {
    $static $method: "derive"[$const_time](&$buf[u8] key, &$buf[u8] custom_str, &$buf[u8] msg, usize out_len) -> Vec[u8];
    $static $method: "verify"[$const_time](&$buf[u8] key, &$buf[u8] custom_str, &$buf[u8] msg, &$buf[u8] mac) -> Result[$void, InvalidSignature];
}

# ==========================================
# D. PyCA Complete KDF Suite (kdf.*)
# ==========================================
$trait: KeyDerivationFunction {
    $fn:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $fn:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "PBKDF2HMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, &$buf[u8] salt, u32 iterations) -> Result[PBKDF2HMAC, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "Argon2id" $impl KeyDerivationFunction {
    $static $method: "new"(Option[Vec[u8]] salt, usize length, u32 iterations, u32 lanes, u32 memory_cost, Option[Vec[u8]] ad <- None, Option[Vec[u8]] secret <- None) -> Result[Argon2id, InvalidKey];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
    $mtd:"derive_phc_encoded"[$const_time](&mut self, &$buf[u8] key_material) -> Result[str, AlreadyFinalized];
    $static $method: "verify_phc_encoded"[$const_time](&$buf[u8] key_material, str phc_encoded, Option[Vec[u8]] secret <- None) -> Result[$void, InvalidKey];
}

$cls: "HKDF" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] salt, Option[Vec[u8]] info) -> Result[HKDF, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
    $static $method: "extract"[$const_time](&dyn HashAlgorithm algorithm, Option[Vec[u8]] salt, &$buf[u8] key_material) -> Vec[u8];
}

$cls: "HKDFExpand" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] info) -> Result[HKDFExpand, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "ConcatKDFHash" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] otherinfo) -> Result[ConcatKDFHash, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "ConcatKDFHMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] salt, Option[Vec[u8]] otherinfo) -> Result[ConcatKDFHMAC, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$enum: Mode { CounterMode }
$enum: CounterLocation { BeforeFixed, AfterFixed, MiddleFixed }

$cls: "KBKDFHMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, Mode mode, usize length, u32 rlen, Option[u32] llen, CounterLocation location, Option[Vec[u8]] label, Option[Vec[u8]] context, Option[Vec[u8]] fixed, u32 break_location <- 0u32) -> Result[KBKDFHMAC, InvalidKey];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "KBKDFCMAC" $impl KeyDerivationFunction {
    $static $method: "new"(str cipher_algorithm, Mode mode, usize length, u32 rlen, Option[u32] llen, CounterLocation location, Option[Vec[u8]] label, Option[Vec[u8]] context, Option[Vec[u8]] fixed, u32 break_location <- 0u32) -> Result[KBKDFCMAC, InvalidKey];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "X963KDF" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] sharedinfo) -> Result[X963KDF, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "BcryptKdf" $impl KeyDerivationFunction {
    $static $method: "new"(u32 rounds, &$buf[u8] salt, usize length) -> Result[BcryptKdf, InvalidKey];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "BalloonHash" $impl KeyDerivationFunction {
    $static $method: "new"(u64 space_cost, u32 time_cost, u32 delta <- 3u32, &$buf[u8] salt, usize length) -> Result[BalloonHash, InvalidKey];
    $mtd:"derive"[$const_time](&mut self, &$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&mut self, &$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

# ==========================================
# E. PyCA Two-Factor Authentication (HOTP & TOTP)
# ==========================================
$cls: "HOTP" {
    $static $method: "new"(&$buf[u8] key, usize length, &dyn HashAlgorithm algorithm, bool enforce_key_length <- false) -> Result[HOTP, InvalidKey];
    $mtd:"generate"[$const_time](&self, u64 counter) -> Vec[u8];
    $mtd:"verify"[$const_time](&self, &$buf[u8] hotp, u64 counter) -> Result[$void, InvalidToken];
    $mtd:"get_provisioning_uri"(&self, str account_name, u64 counter, Option[str] issuer) -> str;
}

$cls: "TOTP" {
    $static $method: "new"(&$buf[u8] key, usize length, &dyn HashAlgorithm algorithm, u64 time_step, bool enforce_key_length <- false) -> Result[TOTP, InvalidKey];
    $mtd:"generate"[$const_time](&self, i64 time) -> Vec[u8];
    $mtd:"verify"[$const_time](&self, &$buf[u8] totp, i64 time) -> Result[$void, InvalidToken];
    $mtd:"get_provisioning_uri"(&self, str account_name, Option[str] issuer) -> str;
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
    StreamingHashExt, Ripemd160, Shake128Xof, TupleHash, ParallelHash, KangarooTwelve, TurboShake,
    Blake2Params, Blake2bParam, Blake3Ext, Blake3Reader, Bao, ZkField, ZkHash,
    ConsistencyProof, MerkleTreeExt, MacExt, HkdfExt, KbkdfMode, Kbkdf,
    Argon2Policy, Argon2Ext, ScryptExt, Bcrypt, Pbkdf2Ext, ShamirExt,
    $state_hash_sponge_uninitialized, $state_hash_absorbing_blocks,
    $state_hash_merkle_tree_reducing, $state_hash_xof_squeezing,
    $state_hash_argon2_memory_filling, $state_hash_finalized_zeroized,
    CryptoHashKdfStateMachine
};
```

---

# 6. SUPPLEMENTAL REFERENCE: ERRORS, ADDITIONAL HASH/MAC/KDF APIs, PARAMETER POLICY, CROSS-LANGUAGE MAP & KAT/BENCH GUIDANCE (`$std::crypto::hash`, `mac`, `kdf`)

## 6.1 Error Taxonomy (`HashKdfError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `HashKdfError` -> `@error_band("E7450..E7469")` (fully allocated: 20 of 20). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7450..E7469")
$enum: HashKdfError : u16 {
    OutputTooLong      = 7450,   # HKDF-Expand > 255*HashLen; XOF reader past configured cap
    OutputTooShort     = 7451,   # truncated tag below policy minimum (< 8 bytes MAC, < 16 bytes KDF key)
    InvalidParams      = 7452,   # Argon2 m < 8*p, t == 0, scrypt N not power of two, PBKDF2 iterations == 0
    SaltTooShort       = 7453,   # salt < 8 bytes for password KDFs (RFC 9106 recommends 16)
    VerifyFailed       = 7454,   # constant-time tag / PHC-string mismatch
    PhcParse           = 7455,   # malformed `$argon2id$v=19$m=...` string
    ThresholdInvalid   = 7456,   # Shamir: k == 0, k > n, n > 255
    ShareInconsistent  = 7457,   # Shamir: duplicate x-coordinate or length mismatch
    ProofInvalid       = 7458,   # Merkle inclusion/consistency proof does not reconstruct root
    ReusedAfterFinal   = 7459,   # update() after finalize() on a one-shot hasher
    KeyLengthInvalid   = 7460,   # BLAKE2/BLAKE3/KMAC key outside the allowed length for the variant
    DigestSizeInvalid  = 7461,   # configurable digest size outside the variant's range
    DomainTagInvalid   = 7462,   # TurboSHAKE domain byte outside 0x01..0x7F, NUL byte in BLAKE3 context
    ConsistencyProofInvalid = 7463, # Merkle consistency proof fails or sizes not monotone
    TreeIndexOutOfRange = 7464,  # leaf index or historic tree size beyond the log
    PasswordTooLong    = 7465,   # bcrypt password > 72 bytes without prehash
    PolicyViolation    = 7466,   # parameters below the active Argon2Policy/PBKDF2 floor and unsafe_override not set
    WeakAlgorithmDisabled = 7467, # MD5/SHA-1/RIPEMD-160 used without usedforsecurity <- false or $cap_crypto_legacy; or disabled by fips_only
    SeekOutOfRange     = 7468,   # BLAKE3 reader/Bao slice beyond the content length
    BaoVerificationFailed = 7469 # Bao slice or outboard encoding does not verify against the root hash
}
```

## 6.2 Ownership, Thread-Safety & Complexity

| Type family | Ownership | Thread-safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Streaming hashers (`Sha256`, `Sha3_256`, `Blake3`, ...) | Owns fixed internal state (≤ 1.6 KiB); `finalize(self)` **consumes** the hasher (cannot be reused: compile error, not runtime) | `&mut self` exclusive; `clone()` is O(1) state copy | O(n); SHA-NI/ARMv8-SHA2/AVX2/AVX-512 selected at startup | `Blake3::update_rayon` splits ≥ 128 KiB inputs across `$routine` workers |
| MAC (`Hmac<H>`, `Poly1305`, `Cmac`, `Kmac`) | Key copied into locked memory, zeroed on `$drop` | `&mut self` | O(n) | `verify` is `[$const_time]` |
| `Argon2id` / `Scrypt` / `Pbkdf2` | Allocates `m` KiB working memory in `$vmem.$tier2_dram` (non-swappable, zeroed on release) | Stateless; `p` lanes run as parallel `$routine` | Time `O(t·m)`; memory `O(m)` | Allocation failure → `Err(InvalidParams)` before any work |
| `MerkleTree` | Heap nodes; append-only | Reads `&self` concurrently; append `&mut self` | Append O(log n), proof O(log n) | RFC 6962 domain-separation (`0x00` leaf, `0x01` node) mandatory |

## 6.3 Parameter Policy & Edge Cases

| Case | Behavior |
| :--- | :--- |
| Empty input hash | Valid; returns the standard empty-message digest (SHA-256 = `e3b0c442…b855`) |
| `hkdf_expand(len = 0)` | Returns empty buffer (not an error) |
| `hkdf_extract` with empty salt | Uses `HashLen` zero bytes per RFC 5869 §2.2 |
| Argon2id minimum policy | `m >= 19 MiB, t >= 2, p = 1` (OWASP floor) via `Argon2Policy::owasp_min()`; weaker params require `Argon2Policy::unsafe_override()` and emit `$warn` |
| PBKDF2 floor | `iterations >= 600_000` for HMAC-SHA256 (OWASP 2023); lower is `PolicyViolation` unless `unsafe_override` |
| Tag comparison | Always through `constant_time_eq`; `==` on `$buf[u8]` tags is a **lint error** `@deny(non_ct_secret_compare)` |
| Hash length extension | Raw `Sha256(key‖msg)` as MAC is not offered; use `Hmac`/`Kmac`/`Blake3::keyed` |
| `Shamir::split` secret length 0 | `Err(ThresholdInvalid)` |

## 6.4 Additional APIs

```vetra
$class: "PhcString" {
    # PHC string format (Python passlib / argon2-cffi, Rust password-hash, Java Spring Security)
    $static $fn:"parse"(&string s) -> Result[PhcString, HashKdfError];
    $fn:"algorithm"(&$self) -> string;                 # "argon2id" | "scrypt" | "pbkdf2-sha256"
    $fn:"params"(&$self) -> $map[string, HashKdfError];
    $fn:"needs_rehash"(&$self, &Argon2Policy policy) -> bool;    # upgrade-on-login workflow
}

$class: "PasswordHasher" {
    $static $fn:"hash_argon2id"(&$buf[u8] password, &Argon2Policy policy, &mut OsCsprng rng) -> Result[string, HashKdfError];
    $static $fn:"verify"(&$buf[u8] password, &string phc) -> Result[bool, HashKdfError];   # dispatches on PHC algorithm id; COMPUTE (cooperative)
    $static $fn:"verify_async"(&$buf[u8] password, &string phc) -> $handle[Result[bool, HashKdfError]];                                  # ASYNC
    $static $fn:"hash_argon2id_async"(&$buf[u8] password, &Argon2Policy policy, &mut OsCsprng rng) -> $handle[Result[string, HashKdfError]];  # ASYNC
}

$class: "HashReader" {
    # std::io::Read analogue / Java DigestInputStream / Python hashlib file_digest
    $static $fn:"file_digest"(&string path, HashAlg algorithm) -> $handle[Result[$buf[u8], IoError]];                       # ASYNC (reads via $std::fs in 1 MiB double-buffered windows); unknown names are mapped to HashAlg by Hashlib::new
    $static $fn:"digest_reader"(&mut Reader r, HashAlg algorithm, u64 chunk) -> $handle[Result[$buf[u8], IoError]];          # ASYNC
}

$class: "TruncatedMac" {
    $static $fn:"truncate"(&$buf[u8] tag, u32 bytes) -> Result[$buf[u8], HashKdfError];  # enforces >= 8 bytes (NIST SP 800-107)
}
```

## 6.5 Cross-Language Mapping

| Vetra | C (OpenSSL/libsodium) | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Sha256::update/finalize` | `SHA256_Update/Final`, `EVP_Digest*` | Crypto++/Botan `SHA256` | `hashlib.sha256` | `sha2::Sha256` (`Digest`) | `MessageDigest.getInstance("SHA-256")` |
| `Hmac<H>` | `HMAC()` | Botan `HMAC` | `hmac.new` | `hmac::Hmac` | `javax.crypto.Mac` |
| `HashReader::file_digest` | — | — | `hashlib.file_digest` (3.11) | `io::copy` into hasher | `DigestInputStream` |
| `Argon2id` | `crypto_pwhash` | — | `argon2-cffi` | `argon2` crate | Bouncy Castle `Argon2BytesGenerator` |
| `PhcString` | — | — | `passlib`, `argon2.PasswordHasher` | `password-hash` | Spring `Argon2PasswordEncoder` |
| `Shamir` | `ssss` (CLI) | — | `secretsharing` | `vsss-rs` | `com.codahale.shamir` |
| `Blake3Hasher` / `Bao` | `blake3` C impl | — | `blake3` (PyPI) | `blake3`, `bao` crates | `blake3-jni` |
| `KangarooTwelve`, `TupleHash`, `ParallelHash`, cSHAKE | OpenSSL 3.2 KMAC/cSHAKE; XKCP | XKCP, Botan | `pycryptodome` (`cSHAKE`, `KMAC`, `TupleHash`, `KangarooTwelve`) | `tiny-keccak`, `k12` | Bouncy Castle `CSHAKEDigest`, `TupleHash`, `ParallelHash`, `KangarooTwelve` |
| `Scrypt` | `EVP_PBE_scrypt`, `crypto_pwhash_scryptsalsa208sha256` | Botan `Scrypt` | `hashlib.scrypt` | `scrypt` crate | BC `SCrypt`, `Scrypt` (Spring) |
| `Bcrypt` | `crypt_blowfish` (`$2b$`) | Botan `bcrypt` | `bcrypt` | `bcrypt` crate | `jBCrypt`, Spring `BCryptPasswordEncoder` |
| `Pbkdf2` | `PKCS5_PBKDF2_HMAC` | Botan `PBKDF2` | `hashlib.pbkdf2_hmac` | `pbkdf2` crate | `SecretKeyFactory("PBKDF2WithHmacSHA256")` |
| `Hkdf` / `HkdfExt::expand_label` | `EVP_KDF("HKDF")` | Botan `HKDF` | `cryptography ... HKDF` | `hkdf` crate | BC `HKDFBytesGenerator`; JDK 21 `javax.crypto.KDF` |
| `Kbkdf` | `EVP_KDF("KBKDF")` | Botan `SP800_108_*` | `KBKDFHMAC` | `kbkdf` crate | BC `KDFCounterBytesGenerator` |
| `Poseidon2Hash`, `MiMC` | -- | -- | `poseidon-hash` | `poseidon2` (zkhash), `arkworks-crypto-primitives` | `iden3 java-poseidon` |
| RFC 6962/9162 trees | `certificate-transparency` C++ | CT C++ | `pymerkle`, `trillian` client | `merkle-log`, `rs_merkle` | `trillian` Java |

## 6.6 KAT, Property & Benchmark Guidance

```vetra
$test: "hash_kdf_rfc_vectors" {
    assert_eq(Sha256::digest(b"abc").to_hex(), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
    # RFC 5869 A.1
    $var: $buf[u8] prk <- Hkdf::extract_sha256(&hex("000102030405060708090a0b0c"), &hex("0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b"));
    $var: $buf[u8] okm <- Hkdf::expand_sha256(&prk, &hex("f0f1f2f3f4f5f6f7f8f9"), 42u32)?;
    assert_eq(okm.to_hex(), "3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865");
}

$test: "password_hash_roundtrip_and_rehash" {
    $var: OsCsprng rng <- OsCsprng::default();
    $var: string phc <- PasswordHasher::hash_argon2id(b"correct horse", &Argon2Policy::owasp_min(), &mut rng)?;
    assert(PasswordHasher::verify(b"correct horse", &phc)?);
    assert(!PasswordHasher::verify(b"wrong", &phc)?);
    assert(!PhcString::parse(&phc)?.needs_rehash(&Argon2Policy::owasp_min()));
}

$bench: "blake3_1mib"(iterations: 20_000, warmup: 500) {
    $measure: [ "cycles_per_byte", "ipc" ];
    black_box(Blake3::digest(&bench_1mib));
}
```

- Run NIST CAVP/SHAVS and Project Wycheproof vectors as `$test` loops (GAP-SD-03).
- Argon2 benchmarks must pin `m` and `t` and record memory bandwidth (`$measure: ["dram_gbps"]`); never tune parameters from a debug build.
- Platform notes: SHA-1/SHA-256 use Intel SHA-NI (`sha256rnds2`) or ARMv8 `SHA256H/SHA256H2`; SHA-512 uses AVX2/AVX-512 message schedules or ARMv8.2 `SHA512H`; Keccak-f[1600] uses AVX-512 (`vprolq`/`vpternlogq`) or ARMv8.2 SHA3 `EOR3/RAX1/XAR/BCAX`; BLAKE3 runs 4/8/16 chunk lanes with SSE4.1/AVX2/AVX-512/NEON. Argon2 fills its matrix with the `BlaMka` G-function using AVX2/NEON. All implementations must produce byte-identical output; the portable code is the oracle in `$test`. No GPU path is used for secret-bearing input; Merkle `build_async` over public leaves may use `$tier1_vram` kernels.
- Determinism: hashes, MACs and KDFs are bit-exact on every target; `OsCsprng`-fed functions (`Bcrypt::hash`, `split`, `hash_argon2id`) differ only in the random salt/coefficients.
- Required KAT sets: NIST CAVP SHAVS (SHA-1/2/3, SHAKE variable-output), HMACVS, KMAC/cSHAKE/TupleHash/ParallelHash sample files, RFC 5869 (all 7), RFC 7914 (scrypt), RFC 9106 (Argon2d/i/id), RFC 6070/7914 PBKDF2, BLAKE2 `blake2-kat.json`, BLAKE3 `test_vectors.json`, RFC 6962/9162 CT vectors, OpenBSD bcrypt vectors, SLIP-39 vectors.
- See also: [`std-crypto-math-rng-library.md`](std-crypto-math-rng-library.md), [`std-crypto-symmetric-library.md`](std-crypto-symmetric-library.md), [`std-crypto-library.md`](std-crypto-library.md).

```vetra
$export: { HashKdfError, PhcString, PasswordHasher, HashReader, TruncatedMac };
```

```vetra
$test: "kmac_cshake_tuplehash_are_domain_separated" {
    $var: $buf[u8] a <- TupleHash::tuple_hash_128(&[b"ab", b"c"], 32usize, b"");
    $var: $buf[u8] b <- TupleHash::tuple_hash_128(&[b"a", b"bc"], 32usize, b"");
    assert_true(a != b);                       # concatenation ambiguity removed
    $var: $buf[u8] k1 <- Kmac256::mac(&[0x42u8; 32], b"S1", b"m", 32u32);
    $var: $buf[u8] k2 <- Kmac256::mac(&[0x42u8; 32], b"S2", b"m", 32u32);
    assert_true(k1 != k2);
}

$test: "shamir_threshold_and_digest" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: $list<SecretShare> sh <- ShamirExt::split_with_digest(b"top secret", 3u8, 5u8, &mut rng)?;
    $var: Zeroizing[$buf[u8]] ok <- ShamirExt::combine_verified(&sh[0..3])?;
    assert_true(constant_time_compare(ok.borrow(), b"top secret"));
    assert_true(ShamirExt::combine_verified(&sh[0..2]).is_err());     # below threshold
}

$test: "argon2_floor_is_enforced" {
    $var: Result[Zeroizing[$buf[u8, 32]], HashKdfError] r <- Argon2::derive_key(b"pw", b"0123456789abcdef", 8u32, 1u32, 1u32);
    assert_true(r.is_err());                  # PolicyViolation: below owasp_min without unsafe_override
}

$bench: "argon2id_owasp_min_async"(iterations: 50, warmup: 3) {
    $measure: [ "wall_ms", "dram_gbps" ];
    black_box($await Argon2Ext::derive_key_async(b"pw", b"0123456789abcdef", 19456u32, 2u32, 1u32));
}
```

## 6.7 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source API | Vetra |
| :-- | :-- |
| C `SHA256_Init/Update/Final`, `EVP_Digest*` | `StreamingHash::new(HashAlg::Sha256)` / `update` / `finalize` |
| C `HMAC(EVP_sha256(), ...)` | `Hmac::compute(HashAlg::Sha256, ..)` |
| C `PKCS5_PBKDF2_HMAC`, `EVP_PBE_scrypt` | `Pbkdf2::derive`, `Scrypt::derive` (`*_async` on servers) |
| C libsodium `crypto_pwhash` | `Argon2::hash_encoded` (`Argon2id`) |
| C libsodium `crypto_generichash` | `Blake2bParam::new_param` |
| C++ `std::hash` (non-crypto) | [`$std::hash`](../core/std-hash-library.md), not this module |
| C++ Botan `PasswordHash::create("Argon2id")` | `Argon2` + `Argon2Policy` |
| Java `MessageDigest.getInstance("SHA3-256")` | `StreamingHash::new(HashAlg::Sha3_256)` |
| Java `Mac.getInstance("HmacSHA256")` | `HMAC::new` / `Hmac::compute` |
| Java `SecretKeyFactory PBKDF2WithHmacSHA256` | `PBKDF2HMAC` |
| Java Spring `PasswordEncoder` | `PasswordHasher` + `PhcString` |
| Python `hashlib.sha256()`, `hashlib.file_digest` | `Hashlib::sha256`, `HashReader::file_digest` |
| Python `hmac.compare_digest` | `ConstantTime::bytes_eq` / `Hmac::verify_ct` |
| Python `hashlib.scrypt` / `argon2.PasswordHasher` | `Scrypt` / `PasswordHasher` |
| Python `secrets` + `shamir-mnemonic` | `ShamirSecretShare`, `ShamirExt::split_with_digest` |
| Rust `sha2::Digest` / `blake3::Hasher` | `StreamingHash` / `Blake3Hasher` |
| Rust `hkdf::Hkdf::<Sha256>::new(salt, ikm).expand(info, &mut okm)` | `Hkdf::derive` |
| Rust `password_hash::PasswordHash` | `PhcString` |
| Rust `subtle::ConstantTimeEq` on tags | `Hmac::verify_ct` (compiler lint rejects `==`) |

## 6.8 Not provided

| Upstream | Reason |
| :-- | :-- |
| `PBKDF1`, `crypt(3)` md5/sha-crypt, `yescrypt`, `Catena`, `Lyra2`, `Makwa` | legacy or niche; Argon2id/scrypt/bcrypt/PBKDF2 cover every interoperability need (WPA2: PBKDF2; OpenSSH: `BcryptKdf`) |
| Whirlpool, GOST Streebog, Skein, Groestl, JH (SHA-3 finalists/regional) | no mainstream protocol demands; add as separate `$std::crypto::hash_legacy` if required |
| MurmurHash/xxHash/CRC/FNV | non-cryptographic: [`$std::hash`](../core/std-hash-library.md) |
| UMAC/VMAC/HMAC-MD5 for new designs | superseded; HMAC-MD5 accepted only by `Hashlib::new("md5")` for legacy verification with `usedforsecurity <- false` |
| OpenSSL `EVP_MD_CTX` provider property strings | algorithms are typed (`HashAlg`), not strings |
| Java `MessageDigest.clone()` CloneNotSupported | `StreamingHashExt::clone` is always available |
| Rust `digest::DynDigest` boxed trait objects | covered by `HashContext`/`Hash`; `&dyn` PENDING (R2-F5-01) |
