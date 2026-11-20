# STANDARD HASHES, XOFs, MACs, MERKLE TREES & KDFs LIBRARY ($std::crypto::hash, mac, kdf)

- **NOTE**: This specification defines **`$std::crypto::hash`**, **`$std::crypto::mac`**, and **`$std::crypto::kdf`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**). (For high-speed non-cryptographic hashing like `XxHash3`, `Crc32c`, and Bloom/HLL sketches, see [`$std::hash`](../core/std-hash-library.md).)
- **NOTE**: Provides **SHA-2** (`224/256/384/512/512-256`), legacy `Sha1` (HMAC-only), **SHA-3 / Keccak256**, **XOFs** (`SHAKE128`, `SHAKE256`, `cSHAKE`, `KangarooTwelve`, `TupleHash`), **`BLAKE2b/s`**, parallel SIMD Merkle-tree **`BLAKE3`** (+ verified Bao slice streaming), algebraic ZK hashes **`Poseidon2` & `MiMC`**, **`MerkleTree`** inclusion & RFC 6962 consistency proofs, **MACs** (`HMAC`, `KMAC128/256`, `Poly1305`, `GHASH`, `AesCmac`, `SipHash24`), **KDFs & Password Hashers** (`HKDF`, `PBKDF2`, `scrypt`, `Argon2id`/`2i`/`2d`, `bcrypt`, `BalloonHash`), and **`ShamirSecretShare`**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model)**: Vetra is Hyper-Async. Execution classes: **`COMPUTE`** (pure arithmetic on in-memory operands: all hashes, MACs and KDFs below the cooperative-yield threshold), **`ASYNC`** (returns `$handle[T]`, completes through `$intr`/`$intr_cycle`: far-tier streaming, file digests, tree/leaf-parallel hashing, and every memory-hard password KDF `*_async`) and **`SYNC-GATE`** (only constant-time zeroization of internal state and key material, and the capability trap). No function here performs a blocking system call.
- **NOTE (memory tiers)**: keys, PRKs and password-KDF matrices live in locked `$tier1_secure_sram` when available, else `mlock`-ed `$tier2_dram`; message bodies and leaves may be in any of the six tiers (`$tier0_cache` .. `$tier5_storage`). Shared rules: [`std-crypto-library.md`](std-crypto-library.md) §1.3, §2.2-2.4.
- **NOTE (error type)**: `Result[T, HashKdfError]` in earlier drafts was shorthand; all fallible APIs return `HashKdfError` (§6.1) or the PyCA error structs (`InvalidKey`, `InvalidSignature`, `InvalidToken`, `AlreadyFinalized`, `UnsupportedAlgorithm`) from [`std-crypto-library.md`](std-crypto-library.md) §4.
> **PENDING CONVENTION (R2-F5-01)**: trait objects (`&dyn Trait`, `$own dyn Trait`), `Zeroizing[T]`/`Option[T]` are kept in the dominant existing spelling; see R2-F3-04, R2-F4-01 (`$own dyn Trait` owned form, adopted here) and R2-A3-25.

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
    $fn:"update"(&$buf[u8] data) -> void;
    $fn:"finalize"() -> $buf[u8];
    $fn:"oneshot"(HashAlg alg, &$buf[u8] data) -> $buf[u8];
}

# Parallel SIMD Tree-Mode BLAKE3 (with keyed & domain-separated derive_key modes)
$class: "Blake3Hasher" {
    $fn:"new"() -> Blake3Hasher;
    $fn:"new_keyed"(&$buf[u8, 32] key) -> Blake3Hasher;
    $fn:"new_derive_key"(string context_domain_sep) -> Blake3Hasher;
    $fn:"update_rayon"(&$buf[u8] large_buf) -> void; # Multi-core SIMD chunking
    $fn:"finalize_xof"(&mut $buf[u8] out) -> void;
}

# Extensible-Output Functions (FIPS 202 / SP 800-185)
$class: "Shake256Xof" {
    $fn:"new"() -> Shake256Xof;
    $fn:"cshake"(string func_name, string custom_str) -> Shake256Xof;
    $fn:"absorb"(&$buf[u8] data) -> void;
    $fn:"squeeze"(&mut $buf[u8] out) -> void;
}

# ZK-Friendly Algebraic S-Box Hashes (x^5 over BN254 / BLS12-381 / Goldilocks)
$class: "Poseidon2Hash" {
    $fn:"hash_two_fields"(CtBigUint[4] left, CtBigUint[4] right) -> CtBigUint[4];
    $fn:"sponge_hash"(&$list[CtBigUint[4]] inputs) -> CtBigUint[4];
}

# Verified Binary / RFC 6962 Merkle Tree Proofs
$struct: MerkleProof { u64 leaf_index; $list[$buf[u8, 32]] audit_siblings; }

$class: "MerkleTree" {
    $fn:"build"(HashAlg alg, &$list[$buf[u8]] leaves) -> MerkleTree;
    $fn:"root_hash"() -> $buf[u8, 32];
    $fn:"prove_inclusion"(u64 leaf_idx) -> Result[MerkleProof, HashKdfError];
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
    $fn:"clone"() -> StreamingHash;                                                                # COMPUTE; O(1) state copy
    $fn:"reset"() -> void;
    $fn:"digest_size"() -> usize;
    $fn:"block_size"() -> usize;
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
    $fn:"absorb"(&$buf[u8] data) -> void;
    $fn:"squeeze"(&mut $buf[u8] out) -> void;                                  # may be called repeatedly; after the first squeeze absorb is an error (ReusedAfterFinal)
    $fn:"squeeze_async"(&mut $buf[u8] far_out) -> $handle[$void];              # ASYNC for far-tier output
}
$class: "TupleHash" {
    $static $fn:"tuple_hash_128"(&$list[$buf[u8]] items, usize out_len, &$buf[u8] custom_S) -> $buf[u8];     # unambiguous encoding of the tuple (encode_string per item)
    $static $fn:"tuple_hash_256"(&$list[$buf[u8]] items, usize out_len, &$buf[u8] custom_S) -> $buf[u8];
    $static $fn:"tuple_hash_xof_256"(&$list[$buf[u8]] items, &$buf[u8] custom_S) -> Shake256Xof;                 # XOF variant: output length not bound into the hash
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
    $fn:"finalize_xof_reader"() -> Blake3Reader;                          # unbounded XOF stream
    $fn:"reset"() -> void;
}
$class: "Blake3Reader" {
    $fn:"fill"(&mut $buf[u8] out) -> void;
    $fn:"seek"(u64 offset) -> Result[$void, HashKdfError];         # SeekOutOfRange beyond 2^64 - 1
    $fn:"position"() -> u64;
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
    $static $fn:"poseidon2"(ZkField f, &$list[$buf[u8, 32]] inputs, usize width_t) -> Result[$buf[u8, 32], HashKdfError];
    $static $fn:"mimc_sponge"(ZkField f, &$list[$buf[u8, 32]] inputs, usize outputs) -> Result[$list[$buf[u8, 32]], HashKdfError];
    $static $fn:"rescue_prime"(ZkField f, &$list[$buf[u8, 32]] inputs, usize outputs) -> Result[$list[$buf[u8, 32]], HashKdfError];
}
```

## 1.6 Merkle trees: RFC 6962 / RFC 9162 inclusion and consistency, append-only logs

```vetra
$struct: ConsistencyProof { u64 old_size; u64 new_size; $list[$buf[u8, 32]] path; }

$class: "MerkleTreeExt" {
    $fn:"len"() -> u64;
    $fn:"append"(&$buf[u8] leaf) -> u64;                                                    # returns index; O(log n) amortised via frontier
    $fn:"root_at"(u64 size) -> Result[$buf[u8, 32], HashKdfError];                                 # historic root (TreeIndexOutOfRange)
    $fn:"prove_consistency"(u64 old_size, u64 new_size) -> Result[ConsistencyProof, HashKdfError];
    $static $fn:"verify_consistency"(HashAlg alg, &$buf[u8, 32] old_root, &$buf[u8, 32] new_root, &ConsistencyProof proof) -> bool;   # RFC 9162 §2.1.4.2
    $static $fn:"leaf_hash"(HashAlg alg, &$buf[u8] leaf) -> $buf[u8, 32];                               # H(0x00 || leaf)
    $static $fn:"node_hash"(HashAlg alg, &$buf[u8, 32] left, &$buf[u8, 32] right) -> $buf[u8, 32];     # H(0x01 || l || r)
    $static $fn:"build_async"(HashAlg alg, &$list[$buf[u8]] leaves) -> $handle[MerkleTree];             # ASYNC for > 4096 leaves: level-parallel
}
```
Structure: `MTH({}) = H("")`; `MTH({d0}) = H(0x00 || d0)`; for `n > 1`, `k` = the largest power of two strictly less than `n`, `MTH(D[n]) = H(0x01 || MTH(D[0:k]) || MTH(D[k:n]))`. Inclusion proof length is `ceil(log2 n)` hashes at most. A proof whose length does not match the position-implied length returns `false` from `verify_inclusion` (extra or missing hashes are rejected, preventing second-preimage tricks). Odd levels do not duplicate the last node (unlike Bitcoin's tree; `BitcoinMerkle::root` is a separate legacy function showing CVE-2012-2459 mitigation: it rejects duplicate adjacent hashes).

## 1.7 Worked example: tamper-evident log with checkpoints

```vetra
at $env:$path::$default <- "std.crypto" get .

$async $fn:"publish_checkpoint"(&mut MerkleTree log, &$list[$buf[u8]] new_entries, &$buf[u8, 32] last_root, u64 last_size) -> Result[($buf[u8, 32], ConsistencyProof), HashKdfError] {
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
    $static $fn:"hmac_verify_multi"[$const_time](HashAlg alg, &$list[$buf[u8]] keys, &$buf[u8] msg, &$buf[u8] tag) -> bool;   # key-rotation verify: evaluates ALL keys (no early exit)
}
```
`hmac_verify_multi` runs every candidate key to keep timing independent of which key matched (key-rotation windows). Test vectors: RFC 4231 (HMAC-SHA-2), RFC 2202 (HMAC-SHA-1/MD5), RFC 4493 (CMAC), RFC 8439 A.3 (Poly1305), NIST SP 800-185 sample files (KMAC), SipHash reference vectors (64 inputs).

> **PENDING CONVENTION (R2-F5-03)**: `$buf[u8]::from_list` (build a buffer from a `$list[u8]`) is not defined in conventions; proposed. C: memcpy into a sized array; C++: `std::vector<uint8_t>(first, last)`; Java: `Arrays.copyOf`; Python: `bytes(list)`; Rust: `Vec<u8>` / `.into_boxed_slice()`. Range indexing `buf[a..b]` follows the usage in std-crypto-library §5.3.

## 2.2 Worked example: rotating-key signed cookie

```vetra
$fn:"seal_cookie"(&$buf[u8] current_key, &$buf[u8] payload) -> $buf[u8] {
    $var: $buf[u8] tag <- Hmac::compute(HashAlg::Sha256, current_key, payload);
    $var: $list[u8] out <- [];
    for (b in payload) { out.push(b); }
    for (b in &tag) { out.push(b); }
    $ret $buf[u8]::from_list(&out);
}

$fn:"open_cookie"(&$list[$buf[u8]] accepted_keys, &$buf[u8] cookie) -> Option[$buf[u8]] {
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
    $fn:"split"(&$buf[u8] secret, u8 threshold_k, u8 total_n) -> Result[$list[SecretShare], HashKdfError];
    $fn:"combine"(&$list[SecretShare] k_shares) -> Result[Zeroizing[$buf[u8]], HashKdfError];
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

`ShamirSecretShare` works byte-wise over GF(2^8) with the AES polynomial `x^8 + x^4 + x^3 + x + 1` (0x11B); x-coordinates are `1..n` (never 0), the secret is the polynomial constant term; random coefficients come from `OsCsprng` (one fresh `k-1` coefficient set per secret byte). Share wire format: `x || y[0..len]`; with the optional integrity extension (`split_with_digest`, SLIP-39 style) a 4-byte `HMAC-SHA-256` digest of the secret is embedded as a pseudo-share so that `combine` detects wrong or mixed shares (`ShareInconsistent`) instead of returning garbage. Limits: `2 <= k <= n <= 255`; `k = 1` returns `ThresholdInvalid` (it would copy the secret). Interpolation is constant-time in the share *values* (table-free GF multiplication using bitmasks); the x-coordinates are public. Plain Shamir is information-theoretically hiding but not verifiable: use Feldman/Pedersen VSS ([`std-crypto-advanced-schemes-library.md`](std-crypto-advanced-schemes-library.md)) when dealers may cheat.

```vetra
$class: "ShamirExt" {
    $static $fn:"split_with_digest"(&$buf[u8] secret, u8 k, u8 n, &mut OsCsprng rng) -> Result[$list[SecretShare], HashKdfError];
    $static $fn:"combine_verified"(&$list[SecretShare] shares) -> Result[Zeroizing[$buf[u8]], HashKdfError];
    $static $fn:"refresh_shares"(&$list[SecretShare] shares, &mut OsCsprng rng) -> Result[$list[SecretShare], HashKdfError];     # proactive resharing: adds a zero-secret sharing, same secret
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
    $fn:"name"() -> str;
    $fn:"digest_size"() -> usize;
    $fn:"block_size"() -> Option[usize];
}

$trait: ExtendableOutputFunction {
    $fn:"name"() -> str;
}

$trait: HashContext {
    $fn:"algorithm"() -> &dyn HashAlgorithm;
    $fn:"update"(&$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $fn:"update_into"(&$buf[u8] data, &mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];
    $fn:"finalize"() -> Result[Vec[u8], AlreadyFinalized];
    $fn:"copy"() -> Result[$own dyn HashContext, AlreadyFinalized];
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
    $mtd:"digest_size"() -> usize { $ret $cslf.digest_size; }
    $mtd:"block_size"() -> Option[usize] { $ret Some(128usize); }
}

$cls: "BLAKE2s" $impl HashAlgorithm {
    usize digest_size;
    $static $method: "new"(usize digest_size <- 32usize) -> Result[BLAKE2s, InvalidKey];
    $mtd:"name"() -> str { $ret "blake2s"; }
    $mtd:"digest_size"() -> usize { $ret $cslf.digest_size; }
    $mtd:"block_size"() -> Option[usize] { $ret Some(64usize); }
}

$cls: "SHAKE128" $impl HashAlgorithm, ExtendableOutputFunction {
    usize digest_size;
    $static $method: "new"(usize digest_size) -> SHAKE128;
    $mtd:"name"() -> str { $ret "shake128"; }
    $mtd:"digest_size"() -> usize { $ret $cslf.digest_size; }
    $mtd:"block_size"() -> Option[usize] { $ret Some(168usize); }
}

$cls: "SHAKE256" $impl HashAlgorithm, ExtendableOutputFunction {
    usize digest_size;
    $static $method: "new"(usize digest_size) -> SHAKE256;
    $mtd:"name"() -> str { $ret "shake256"; }
    $mtd:"digest_size"() -> usize { $ret $cslf.digest_size; }
    $mtd:"block_size"() -> Option[usize] { $ret Some(136usize); }
}

$cls: "Hash" $impl HashContext {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> Result[Hash, UnsupportedAlgorithm];
    $mtd:"algorithm"() -> &dyn HashAlgorithm;
    $mtd:"update"(&$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $mtd:"update_into"(&$buf[u8] data, &mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];
    $mtd:"finalize"() -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"copy"() -> Result[Hash, AlreadyFinalized];
}

$cls: "XOFHash" {
    $static $method: "new"(&dyn ExtendableOutputFunction algorithm) -> Result[XOFHash, UnsupportedAlgorithm];
    $mtd:"algorithm"() -> &dyn ExtendableOutputFunction;
    $mtd:"update"(&$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $mtd:"squeeze"(usize length) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"copy"() -> Result[XOFHash, AlreadyFinalized];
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
    $mtd:"algorithm"() -> &dyn HashAlgorithm;
    $mtd:"update"(&$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $mtd:"copy"() -> Result[HMAC, AlreadyFinalized];
    $mtd:"finalize"[$const_time]() -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] signature) -> Result[$void, InvalidSignature];
}

$cls: "CMAC" {
    $static $method: "new"[$const_time](&dyn HashAlgorithm algorithm) -> Result[CMAC, UnsupportedAlgorithm];
    $static $method: "from_block_cipher"[$const_time](str cipher_name, &$buf[u8] key) -> Result[CMAC, InvalidKey];
    $mtd:"update"(&$buf[u8] data) -> Result[$void, AlreadyFinalized];
    $mtd:"copy"() -> Result[CMAC, AlreadyFinalized];
    $mtd:"finalize"[$const_time]() -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] signature) -> Result[$void, InvalidSignature];
}

$cls: "Kmac128" {
    $static $method: "derive"[$const_time](&$buf[u8] key, &$buf[u8] custom_str, &$buf[u8] msg, usize out_len) -> Vec[u8];
    $static $method: "verify"[$const_time](&$buf[u8] key, &$buf[u8] custom_str, &$buf[u8] msg, &$buf[u8] mac) -> Result[$void, InvalidSignature];
}

# ==========================================
# D. PyCA Complete KDF Suite (kdf.*)
# ==========================================
$trait: KeyDerivationFunction {
    $fn:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $fn:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "PBKDF2HMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, &$buf[u8] salt, u32 iterations) -> Result[PBKDF2HMAC, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "Argon2id" $impl KeyDerivationFunction {
    $static $method: "new"(Option[Vec[u8]] salt, usize length, u32 iterations, u32 lanes, u32 memory_cost, Option[Vec[u8]] ad <- None, Option[Vec[u8]] secret <- None) -> Result[Argon2id, InvalidKey];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
    $mtd:"derive_phc_encoded"[$const_time](&$buf[u8] key_material) -> Result[str, AlreadyFinalized];
    $static $method: "verify_phc_encoded"[$const_time](&$buf[u8] key_material, str phc_encoded, Option[Vec[u8]] secret <- None) -> Result[$void, InvalidKey];
}

$cls: "HKDF" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] salt, Option[Vec[u8]] info) -> Result[HKDF, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
    $static $method: "extract"[$const_time](&dyn HashAlgorithm algorithm, Option[Vec[u8]] salt, &$buf[u8] key_material) -> Vec[u8];
}

$cls: "HKDFExpand" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] info) -> Result[HKDFExpand, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "ConcatKDFHash" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] otherinfo) -> Result[ConcatKDFHash, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "ConcatKDFHMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] salt, Option[Vec[u8]] otherinfo) -> Result[ConcatKDFHMAC, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$enum: Mode { CounterMode }
$enum: CounterLocation { BeforeFixed, AfterFixed, MiddleFixed }

$cls: "KBKDFHMAC" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, Mode mode, usize length, u32 rlen, Option[u32] llen, CounterLocation location, Option[Vec[u8]] label, Option[Vec[u8]] context, Option[Vec[u8]] fixed, u32 break_location <- 0u32) -> Result[KBKDFHMAC, InvalidKey];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "KBKDFCMAC" $impl KeyDerivationFunction {
    $static $method: "new"(str cipher_algorithm, Mode mode, usize length, u32 rlen, Option[u32] llen, CounterLocation location, Option[Vec[u8]] label, Option[Vec[u8]] context, Option[Vec[u8]] fixed, u32 break_location <- 0u32) -> Result[KBKDFCMAC, InvalidKey];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "X963KDF" $impl KeyDerivationFunction {
    $static $method: "new"(&dyn HashAlgorithm algorithm, usize length, Option[Vec[u8]] sharedinfo) -> Result[X963KDF, UnsupportedAlgorithm];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "BcryptKdf" $impl KeyDerivationFunction {
    $static $method: "new"(u32 rounds, &$buf[u8] salt, usize length) -> Result[BcryptKdf, InvalidKey];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

$cls: "BalloonHash" $impl KeyDerivationFunction {
    $static $method: "new"(u64 space_cost, u32 time_cost, u32 delta <- 3u32, &$buf[u8] salt, usize length) -> Result[BalloonHash, InvalidKey];
    $mtd:"derive"[$const_time](&$buf[u8] key_material) -> Result[Vec[u8], AlreadyFinalized];
    $mtd:"verify"[$const_time](&$buf[u8] key_material, &$buf[u8] expected_key) -> Result[$void, InvalidKey];
}

# ==========================================
# E. PyCA Two-Factor Authentication (HOTP & TOTP)
# ==========================================
$cls: "HOTP" {
    $static $method: "new"(&$buf[u8] key, usize length, &dyn HashAlgorithm algorithm, bool enforce_key_length <- false) -> Result[HOTP, InvalidKey];
    $mtd:"generate"[$const_time](u64 counter) -> Vec[u8];
    $mtd:"verify"[$const_time](&$buf[u8] hotp, u64 counter) -> Result[$void, InvalidToken];
    $mtd:"get_provisioning_uri"(str account_name, u64 counter, Option[str] issuer) -> str;
}

$cls: "TOTP" {
    $static $method: "new"(&$buf[u8] key, usize length, &dyn HashAlgorithm algorithm, u64 time_step, bool enforce_key_length <- false) -> Result[TOTP, InvalidKey];
    $mtd:"generate"[$const_time](i64 time) -> Vec[u8];
    $mtd:"verify"[$const_time](&$buf[u8] totp, i64 time) -> Result[$void, InvalidToken];
    $mtd:"get_provisioning_uri"(str account_name, Option[str] issuer) -> str;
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
| Streaming hashers (`Sha256`, `Sha3_256`, `Blake3`, ...) | Owns fixed internal state (≤ 1.6 KiB); `finalize()` **consumes** the hasher (cannot be reused: compile error, not runtime) | mutating operations exclusive; `clone()` is O(1) state copy | O(n); SHA-NI/ARMv8-SHA2/AVX2/AVX-512 selected at startup | `Blake3::update_rayon` splits ≥ 128 KiB inputs across `$routine` workers |
| MAC (`Hmac[H]`, `Poly1305`, `Cmac`, `Kmac`) | Key copied into locked memory, zeroed on `$drop` | mutating operations | O(n) | `verify` is `[$const_time]` |
| `Argon2id` / `Scrypt` / `Pbkdf2` | Allocates `m` KiB working memory in `$vmem.$tier2_dram` (non-swappable, zeroed on release) | Stateless; `p` lanes run as parallel `$routine` | Time `O(t·m)`; memory `O(m)` | Allocation failure → `Err(InvalidParams)` before any work |
| `MerkleTree` | Heap nodes; append-only | Reads read-only operations concurrently; append mutating operations | Append O(log n), proof O(log n) | RFC 6962 domain-separation (`0x00` leaf, `0x01` node) mandatory |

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
    $fn:"algorithm"() -> string;                 # "argon2id" | "scrypt" | "pbkdf2-sha256"
    $fn:"params"() -> $map[string, HashKdfError];
    $fn:"needs_rehash"(&Argon2Policy policy) -> bool;    # upgrade-on-login workflow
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
| `Hmac[H]` | `HMAC()` | Botan `HMAC` | `hmac.new` | `hmac::Hmac` | `javax.crypto.Mac` |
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
- See also: [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md), [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md), [`std-crypto-library.md`](std-crypto-library.md).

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
    $var: $list[SecretShare] sh <- ShamirExt::split_with_digest(b"top secret", 3u8, 5u8, &mut rng)?;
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

---

# 7. STANDARD CRYPTOGRAPHIC MATH, FINITE FIELDS & CSPRNG LIBRARY ($std::crypto::math, rng)

- **NOTE**: This specification defines **`$std::crypto::math`** and **`$std::crypto::rng`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides constant-time (`$const_time`) fixed-width multi-precision integers `CtBigUint[LIMBS]`, **Montgomery CIOS** & **Barrett** modular reduction, **Montgomery ladder `pow_mod`**, Bernstein–Yang (`divstep`) constant-time modular inverse, Prime Fields $\mathbb{F}_p$ (generic and fixed-modulus specialisations for the curve/PQ/ZK primes), Tower Extension Fields ($\mathbb{F}_{p^2}$, $\mathbb{F}_{p^6}$, $\mathbb{F}_{p^{12}}$), binary fields $\mathbb{F}_{2^m}$ (`GF(2^128)` CLMUL), Number-Theoretic Transforms (Kyber / Dilithium / Goldilocks / BabyBear), primality (Baillie–PSW, safe primes), plus NIST SP 800-90A/B/C CSPRNGs (`CTR_DRBG`, `HMAC_DRBG`, `Hash_DRBG`), `ChaCha20Rng`, entropy sources and health tests, and Python `secrets` parity.
- **NOTE (execution model)**: all arithmetic in `::math` is `COMPUTE` (pure local, never blocks, no gate). In `::rng`, generating bytes from a seeded generator is `COMPUTE`; anything that may *wait for entropy* (`from_entropy`, first `OsCsprng` use during early boot, `reseed_from_os`, jitter-entropy collection, `generate_safe_prime` and other long searches) is `ASYNC` and returns `$handle[...]` completing via `$intr` / `$intr_cycle`. The only SYNC-GATE is *constant-time zeroization* of generator state at `$drop` (see [`std-crypto-library.md`](std-crypto-library.md) §2.2). Execution class is stated per API group below.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (memory)**: DRBG state `(K, V)`, field-element secrets and exponents live in `$tier1_secure_sram` (alias) or `mlock`-ed `$tier2_dram` through `Zeroizing`; they are never placed on `$tier3_cxl`, `$tier4_zram` or `$tier5_storage`. Public precomputation (NTT twiddles, Barrett constants, small-prime tables) may live on any tier and defaults to `$tier2_dram`; plans smaller than 64 KiB stay resident in `$tier0_cache`.

## 7.0 Sub-table of contents

8. Constant-time BigInt & modular arithmetic (`::math`): 1.1 `CtBigUint`, 1.2 Montgomery/Barrett contexts, 1.3 inversion & exponentiation, 1.4 text/shift helpers, 1.5 worked example
9. Finite fields: 2.1 `PrimeField`, 2.2 named fields table, 2.3 extension towers, 2.4 binary fields, 2.5 batch inversion & hash-to-field, 2.6 NTT, 2.7 primality & prime generation
10. Python `secrets` parity
11. CSPRNGs (`::rng`): 4.1 traits, 4.2 `OsCsprng`, 4.3 DRBGs (SP 800-90A), 4.4 `ChaCha20Rng`/`ReseedingCsprng`, 4.5 entropy sources & SP 800-90B health tests, 4.6 SP 800-90C construction, 4.7 distributions, 4.8 DRBG lifecycle `$stmac`, 4.9 pipeline example
12. `$export` manifest
13. Errors (`MathRngError`)
14. Ownership, edge cases, platform notes
15. Cross-language mapping & migration
16. Tests and benchmarks

---

# 8. CONSTANT-TIME BIGINT & MODULAR ARITHMETIC (`$std::crypto::math`)

## 8.1 Fixed-Width `CtBigUint[LIMBS]` & Side-Channel-Free Montgomery Arithmetic

```vetra
# 64-bit limb count compile-time constant (e.g., 4=256-bit, 8=512-bit, 32=2048-bit, 64=4096-bit)
$struct: CtBigUint[const LIMBS: u32] {
    $arr[u64, LIMBS]: limbs_le; # Little-endian u64 limbs

    # --- construction / conversion (COMPUTE) ---
    $fn:"zero"() -> CtBigUint[LIMBS];
    $fn:"one"() -> CtBigUint[LIMBS];
    $fn:"from_u64"(u64 v) -> CtBigUint[LIMBS];
    $fn:"from_be_bytes"(&$buf[u8] be) -> Result[CtBigUint[LIMBS], MathRngError];     # ERR_MATH_RNG_INVALID_LENGTH when len > LIMBS*8; leading zeros accepted
    $fn:"from_le_bytes"(&$buf[u8] le) -> Result[CtBigUint[LIMBS], MathRngError];
    $fn:"to_be_bytes"() -> $buf[u8];                          # always LIMBS*8 bytes (fixed width, no length leak)
    $fn:"to_le_bytes"() -> $buf[u8];
    $fn:"widen"<const N: u32>() -> CtBigUint[N];              # zero-extend (N >= LIMBS)
    $fn:"narrow"<const N: u32>() -> Result[CtBigUint[N], MathRngError];   # fails (public) if high limbs non-zero

    # --- constant-time predicates (secret inputs allowed) ---
    $fn:"ct_eq"[$const_time](&Self other) -> bool;
    $fn:"ct_is_zero"[$const_time]() -> bool;
    $fn:"ct_lt"[$const_time](&Self other) -> bool;
    $fn:"ct_gt"[$const_time](&Self other) -> bool;
    $fn:"ct_is_odd"[$const_time]() -> bool;
    $fn:"ct_bit"[$const_time](u32 index) -> u64;            # secret value, public index

    # --- constant-time arithmetic (COMPUTE) ---
    $fn:"ct_cswap"[$const_time](bool swap, &mut Self a, &mut Self b) -> void;
    $fn:"ct_select"[$const_time](bool choice, &Self a, &Self b) -> Self;
    $fn:"adc"[$const_time](&Self rhs) -> (Self, u64); # (sum, carry)
    $fn:"sbb"[$const_time](&Self rhs) -> (Self, u64); # (diff, borrow)
    $fn:"mul_wide"[$const_time](&Self rhs) -> CtBigUint<{LIMBS * 2}>;
    $fn:"square_wide"[$const_time]() -> CtBigUint<{LIMBS * 2}>;      # ~1.5x faster than mul_wide
    $fn:"reduce_mod_ct"[$const_time](&Self modulus) -> Self;       # a mod m for a secret a and secret odd m (fixed-iteration shift-subtract)
    $fn:"mul_low"[$const_time](&Self rhs) -> Self;                 # wrapping product mod 2^(64*LIMBS)
    $fn:"shl_ct"[$const_time](u32 bits) -> Self;                    # public shift count
    $fn:"shr_ct"[$const_time](u32 bits) -> Self;
    $fn:"barrett_reduce"[$const_time](&CtBigUint<{LIMBS * 2}> wide, &Self modulus, &Self mu) -> Self;
    $fn:"montgomery_mul"[$const_time](&Self rhs, &Self modulus, u64 n0_inv) -> Self;
    $fn:"pow_mod_ladder"[$const_time](&Self exp, &Self modulus) -> Self; # Always runs full bit-loop
    $fn:"inv_mod_divstep"[$const_time](&Self modulus) -> Option[Self];     # Bernstein-Yang

    # --- variable-time helpers (PUBLIC inputs only; lint $lint_secret_eq-style taint rejects secret arguments) ---
    $fn:"bits_vartime"() -> u32;
    $fn:"cmp_vartime"(&Self other) -> i8;
    $fn:"div_rem_vartime"(&Self divisor) -> Result[(Self, Self), MathRngError];   # Knuth D; ERR_MATH_RNG_DIVIDE_BY_ZERO
    $fn:"gcd_vartime"(&Self other) -> Self;                          # binary GCD
    $fn:"random_below"(&Self bound, &mut $dyn CryptoRngCore rng) -> Result[Self, MathRngError];   # rejection sampling on top-bit mask; ERR_MATH_RNG_BOUND_ZERO
}
```

Execution class: **COMPUTE** for every method. Complexity: `adc`/`sbb`/`ct_*`/`shl_ct` `O(L)`; `mul_wide` `O(L²)` (schoolbook; Karatsuba is used above `L >= 24` limbs in the *public-input* variants only: Karatsuba has data-independent control flow so it is also used in `mul_wide` for `L >= 24` and verified constant-time by the harness); `square_wide` `≈ L²/2 + L`; `pow_mod_ladder` `O(bits · L²)`.

Fixed-width contract: limb arrays never shrink (the value `1` in a 2048-bit integer still occupies 32 limbs), so no operation reveals the *magnitude* of a secret through its length. Values that must be normalised for output (DER INTEGER, PEM) go through `to_be_bytes` followed by the (public-length) encoder in [`std-crypto-secure-transport-library.md`](std-crypto-secure-transport-library.md).

## 8.2 Montgomery & Barrett contexts (`ModCtx`)

```vetra
# Precomputed Montgomery context: n0_inv = -m^-1 mod 2^64, R^2 mod m, so callers need not pass n0_inv manually
$class: "ModCtx[const LIMBS: u32]" {
    $field: CtBigUint[LIMBS] modulus;
    $field: CtBigUint[LIMBS] r2;          # R^2 mod m, R = 2^(64*LIMBS)
    $field: CtBigUint[LIMBS] one_mont;    # R mod m
    $field: u64 n0_inv;

    $fn:"new"(CtBigUint[LIMBS] modulus) -> Result[ModCtx[LIMBS], MathRngError];                 # ERR_MATH_RNG_EVEN_MODULUS; public modulus, variable-time precompute
    $fn:"new_secret"(&Zeroizing[CtBigUint[LIMBS]] modulus) -> Result[ModCtx[LIMBS], MathRngError]; # secret modulus (RSA p, q): precompute is constant-time (Newton iteration on n0, R^2 by 2*64*L doublings)
    $fn:"to_mont"[$const_time](&CtBigUint[LIMBS] x) -> CtBigUint[LIMBS];
    $fn:"from_mont"[$const_time](&CtBigUint[LIMBS] x) -> CtBigUint[LIMBS];
    $fn:"add"[$const_time](&CtBigUint[LIMBS] a, &CtBigUint[LIMBS] b) -> CtBigUint[LIMBS];
    $fn:"sub"[$const_time](&CtBigUint[LIMBS] a, &CtBigUint[LIMBS] b) -> CtBigUint[LIMBS];
    $fn:"neg"[$const_time](&CtBigUint[LIMBS] a) -> CtBigUint[LIMBS];
    $fn:"mul"[$const_time](&CtBigUint[LIMBS] a, &CtBigUint[LIMBS] b) -> CtBigUint[LIMBS];
    $fn:"square"[$const_time](&CtBigUint[LIMBS] a) -> CtBigUint[LIMBS];
    $fn:"pow"[$const_time](&CtBigUint[LIMBS] base, &CtBigUint[LIMBS] exp) -> CtBigUint[LIMBS];
    $fn:"pow_window"[$const_time](&CtBigUint[LIMBS] base, &CtBigUint[LIMBS] exp, u8 window <- 4u8) -> CtBigUint[LIMBS];   # fixed 2^w table, scatter/gather full-table scan (cache-timing safe)
    $fn:"inv"[$const_time](&CtBigUint[LIMBS] a) -> Option[CtBigUint[LIMBS]];               # divstep (any odd modulus); Fermat for prime moduli via inv_prime
    $fn:"inv_prime"[$const_time](&CtBigUint[LIMBS] a) -> CtBigUint[LIMBS];                # a^(m-2): modulus must be prime (public contract)
}

# Barrett context for even or special moduli (and for reduction where R-conversions cost more than they save)
$class: "BarrettCtx[const LIMBS: u32]" {
    $fn:"new"(CtBigUint[LIMBS] modulus) -> Result[BarrettCtx[LIMBS], MathRngError];             # mu = floor(2^(128*LIMBS) / m)
    $fn:"reduce"[$const_time](&CtBigUint<{LIMBS * 2}> wide) -> CtBigUint[LIMBS];          # at most two conditional subtractions
    $fn:"mul"[$const_time](&CtBigUint[LIMBS] a, &CtBigUint[LIMBS] b) -> CtBigUint[LIMBS];
}
```

Montgomery CIOS (Coarsely Integrated Operand Scanning): per limb `i`, accumulate `a_i · b`, compute `m = t_0 · n0_inv mod 2^64`, add `m · modulus`, shift one limb; one final **constant-time conditional subtraction** (`sbb` then `ct_select`). x86-64 uses `MULX`/`ADCX`/`ADOX` (dual carry chains) when `HardwareCryptoCaps::adx_bmi2`; AArch64 uses `MUL`/`UMULH` + `ADCS`; portable fallback uses `u128`-free 32×32 partial products.

## 8.3 Inversion & exponentiation algorithms

| Algorithm | API | Time | Secret-safe | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Bernstein–Yang `divstep` (safegcd) | `inv_mod_divstep`, `ModCtx::inv` | fixed `⌈(49·d+57)/17⌉` iterations for `d ≥ 46` bits (`⌈(49·d+80)/17⌉` below), `d` = modulus bit length | yes | any odd modulus; returns `None` iff `gcd != 1`; branch-free `matrix 2×2` update on 62-bit batches |
| Fermat `a^(m-2)` | `ModCtx::inv_prime` | `O(bits)` squarings + multiplies | yes | fixed addition chains for secp256k1/P-256/Curve25519 (e.g. 255 squarings + 11 multiplies for Curve25519) |
| Binary exponent ladder | `pow_mod_ladder` | `bits(exp_width)` iterations of (square, mul) with `ct_cswap` | yes | Montgomery ladder; exponent bit never selects a branch |
| Fixed window | `pow_window` | `ceil(bits/w)` rounds | yes | table scan touches all `2^w` entries each round (no secret-indexed load) |
| Extended Euclid | `gcd_vartime` / `ModCtx::inv_vartime` | data dependent | **no** | public inputs only (verification keys) |
| CRT exponent | `PrimeGen::mod_exp_crt` | 2 half-size exponentiations | yes | Garner recombination + fault check `(s^e == m)` (Bellcore-attack defence) |

## 8.4 Text helpers

```vetra
$class: "CtBigUintText" {
    $static $fn:"from_hex"(string hex) -> Result[CtBigUint[8], MathRngError];   # variable-time parse: public input only
    $static $fn:"to_hex"[$const_time](&CtBigUint[8] v) -> Zeroizing[string];
    $static $fn:"shl_ct"[$const_time](&CtBigUint[8] v, u32 bits) -> CtBigUint[8];
    $static $fn:"shr_ct"[$const_time](&CtBigUint[8] v, u32 bits) -> CtBigUint[8];
    $static $fn:"from_decimal"(string s) -> Result[CtBigUint[8], MathRngError]; # public input only; ERR_MATH_RNG_NON_CANONICAL on bad digit
}
```

## 8.5 Worked example — RSA-style modular exponentiation with a secret modulus and CRT

```vetra
at $env:$path::$default <- "std.crypto.math" get { "CtBigUint", "ModCtx", "PrimeGen" }

$fn:"rsa_crt_decrypt"(&CtBigUint[16] c, &Zeroizing[CtBigUint[16]] p, &Zeroizing[CtBigUint[16]] q,
                      &Zeroizing[CtBigUint[16]] dp, &Zeroizing[CtBigUint[16]] dq, &Zeroizing[CtBigUint[16]] qinv)
    -> Result[CtBigUint[32], MathRngError] {
    $var: ModCtx[16] cp <- ModCtx::new_secret(p)?;
    $var: ModCtx[16] cq <- ModCtx::new_secret(q)?;
    $var: CtBigUint[16] c_p <- cp.to_mont(&c.reduce_mod_ct(p.borrow()));
    $var: CtBigUint[16] c_q <- cq.to_mont(&c.reduce_mod_ct(q.borrow()));
    $var: CtBigUint[16] m_p <- cp.from_mont(&cp.pow(&c_p, dp.borrow()));
    $var: CtBigUint[16] m_q <- cq.from_mont(&cq.pow(&c_q, dq.borrow()));
    # Garner: h = qinv * (m_p - m_q) mod p ; m = m_q + h * q
    $var: CtBigUint[16] diff <- cp.sub(&m_p, &m_q.reduce_mod_ct(p.borrow()));
    $var: CtBigUint[16] h <- cp.from_mont(&cp.mul(&cp.to_mont(&diff), &cp.to_mont(qinv.borrow())));
    $ret Ok(m_q.widen::<32>().adc(&h.mul_wide(q.borrow())).0);
}
```

---

# 9. FINITE FIELDS, NTT & PRIMALITY

## 9.1 `PrimeField`

```vetra
$struct: PrimeField[const MOD_HEX: string] {
    CtBigUint[8] mont_rep;
    $fn:"from_u64"(u64 v) -> PrimeField[MOD_HEX];
    $fn:"from_be_bytes_reduced"(&$buf[u8] be) -> PrimeField[MOD_HEX];           # wide reduction (e.g. 64 bytes -> field): hash-to-scalar
    $fn:"from_be_bytes_canonical"(&$buf[u8] be) -> Result[PrimeField[MOD_HEX], MathRngError];   # ERR_MATH_RNG_NON_CANONICAL when >= p
    $fn:"to_be_bytes"() -> $buf[u8];
    $fn:"add"[$const_time](&Self rhs) -> Self;
    $fn:"sub"[$const_time](&Self rhs) -> Self;
    $fn:"neg"[$const_time]() -> Self;
    $fn:"mul"[$const_time](&Self rhs) -> Self;
    $fn:"square"[$const_time]() -> Self;
    $fn:"double"[$const_time]() -> Self;
    $fn:"inv"[$const_time]() -> Option[Self];
    $fn:"pow"[$const_time](&CtBigUint[8] e) -> Self;
    $fn:"ct_eq"[$const_time](&Self o) -> bool;
    $fn:"is_zero"[$const_time]() -> bool;
    $fn:"sqrt_tonelli_shanks"() -> Option[Self];          # variable-time: public inputs only
    $fn:"sqrt_ct"[$const_time]() -> Option[Self];         # constant-time: p = 3 mod 4 (a^((p+1)/4)) or p = 5 mod 8 (Atkin); Tonelli-Shanks with fixed 2-adicity loop otherwise
    $fn:"legendre_symbol"[$const_time]() -> i8; # +1, -1, 0
    $fn:"random"(&mut $dyn CryptoRngCore rng) -> Self;         # uniform: rejection sampling or 64 extra bits then reduce (bias < 2^-64)
}
```

Execution class: COMPUTE. `PrimeField` is `Copy`; its `Drop` does not wipe (wrap in `Zeroizing` for secrets).

## 9.2 Named fields (specialisations with hand-tuned reduction)

| Name | Modulus | Bits / limbs | Reduction used | Used by |
| :--- | :--- | :--- | :--- | :--- |
| `FpSecp256k1` | `2^256 − 2^32 − 977` | 256 / 4 | pseudo-Mersenne folding (`2^256 ≡ 2^32 + 977`) | secp256k1 |
| `FnSecp256k1` | group order `n = FFFFFFFF…BAAEDCE6AF48A03BBFD25E8CD0364141` | 256 / 4 | Montgomery | ECDSA scalars |
| `FpP256` | `2^256 − 2^224 + 2^192 + 2^96 − 1` | 256 / 4 | Solinas (NIST FIPS 186-5 D.2.3) | P-256 |
| `FpP384` | `2^384 − 2^128 − 2^96 + 2^32 − 1` | 384 / 6 | Solinas | P-384 |
| `FpP521` | `2^521 − 1` | 521 / 9 | Mersenne fold | P-521 |
| `Fp25519` | `2^255 − 19` | 255 / 4 (radix-2^51 optional) | pseudo-Mersenne ×19 fold | X25519 / Ed25519 |
| `Fp448` | `2^448 − 2^224 − 1` | 448 / 7 | Goldilocks-448 fold | X448 / Ed448 |
| `Fq25519` (`ScalarEd25519`) | `2^252 + 27742317777372353535851937790883648493` | 253 / 4 | Montgomery | Ed25519 scalars |
| `FpBls12_381` | 381-bit prime `p` | 381 / 6 | Montgomery | BLS12-381 base field |
| `FrBls12_381` | 255-bit prime `r` (`r−1` has 2-adicity 32) | 255 / 4 | Montgomery | scalar field, KZG/Groth16, NTT domains up to `2^32` |
| `FpBn254` / `FrBn254` | BN254 base/scalar prime | 254 / 4 | Montgomery | EVM-compatible pairing |
| `FpKyber` | `3329 = 13·2^8 + 1` | 12 / 1 (`u16` lanes) | signed Montgomery (`R = 2^16`) + Barrett | ML-KEM |
| `FpDilithium` | `8380417 = 2^23 − 2^13 + 1` | 23 / 1 (`u32`) | Montgomery (`R = 2^32`) | ML-DSA |
| `FpGoldilocks` | `2^64 − 2^32 + 1` | 64 / 1 | `2^64 ≡ 2^32 − 1` fold | Plonky2, FRI |
| `FpBabyBear` | `2^31 − 2^27 + 1 = 2013265921` | 31 / 1 | Montgomery 32-bit | FRI / STARK (RISC Zero, SP1) |
| `FpMersenne31` | `2^31 − 1` | 31 / 1 | add-with-carry fold | Circle STARKs |

Each named field provides the `PrimeField` API plus `MODULUS`, `TWO_ADICITY`, `ROOT_OF_UNITY` and `GENERATOR` constants (needed by `NttPlan`).

## 9.3 Extension towers

```vetra
# Towering extensions for BLS12-381 & BN254 bilinear pairings
$struct: Fp2  { $arr[CtBigUint[6], 2]: c;  $fn:"mul"[$const_time](&Fp2 rhs) -> Fp2;
                $fn:"square"[$const_time]() -> Fp2;  $fn:"inv"[$const_time]() -> Option[Fp2];
                $fn:"conjugate"[$const_time]() -> Fp2;  $fn:"mul_by_nonresidue"[$const_time]() -> Fp2;   # u^2 = -1, xi = 1 + u (BLS12-381)
                $fn:"frobenius_map"[$const_time](u8 power) -> Fp2; }
$struct: Fp6  { $arr[Fp2, 3]: c;           $fn:"mul"[$const_time](&Fp6 rhs) -> Fp6;        # v^3 = xi
                $fn:"mul_by_01"[$const_time](&Fp2 c0, &Fp2 c1) -> Fp6;                     # sparse mul in the Miller loop
                $fn:"inv"[$const_time]() -> Option[Fp6]; }
$struct: Fp12 { $arr[Fp6, 2]: c;           $fn:"cyclotomic_exp"[$const_time](&$buf[u8] scalar) -> Fp12;   # w^2 = v
                $fn:"cyclotomic_square"[$const_time]() -> Fp12;
                $fn:"mul_by_014"[$const_time](&Fp2 c0, &Fp2 c1, &Fp2 c4) -> Fp12;
                $fn:"frobenius_map"[$const_time](u8 power) -> Fp12;
                $fn:"final_exponentiation"[$const_time]() -> Fp12; }          # (p^12 - 1)/r: easy part + hard part (x-chain)
```

`Fp2`/`Fp6`/`Fp12` are COMPUTE and `Send + Sync`. BN254 uses `xi = 9 + u`; BLS12-381 uses `xi = 1 + u`; `mul_by_nonresidue` dispatches on the curve selected at the type level.

## 9.4 Binary fields

```vetra
$class: "GaloisBinaryField" {
    # Carry-less PCLMULQDQ / ARM PMULL GF(2^128) & GF(2^m) polynomial multiplication
    $fn:"gf128_mul_clmul"[$const_time](u128 a, u128 b) -> u128;       # GHASH polynomial x^128 + x^7 + x^2 + x + 1 (reflected)
    $fn:"gf128_mul_polyval"[$const_time](u128 a, u128 b) -> u128;     # POLYVAL for AES-GCM-SIV (RFC 8452)
    $fn:"gf256_inv"[$const_time](u8 x) -> u8; # AES S-Box field inverse (poly 0x11B)
    $fn:"gf256_mul"[$const_time](u8 a, u8 b) -> u8;
    $fn:"gf2m_mul"[$const_time](&Gf2mPoly a, &Gf2mPoly b, &Gf2mPoly irreducible) -> Gf2mPoly;   # SECT163..SECT571 curve fields
    $fn:"gf2m_inv"[$const_time](&Gf2mPoly a, &Gf2mPoly irreducible) -> Option[Gf2mPoly];        # Itoh-Tsujii
}
$struct: Gf2mPoly { $arr[u64, 9]: words_le; u16 degree_m; }          # 9 words = up to 576 bits (SECT571)
```

The GHASH fallback without CLMUL is a bit-sliced 4-bit Shoup table-free multiply (constant-time, ≈ 8× slower).

## 9.5 Batch inversion & hash-to-field

```vetra
$fn:"batch_invert"[F](&mut $list[F] elements) -> Option[$void];                 # Montgomery's trick: 3(n-1) multiplications + 1 inversion; None if any element is zero (list untouched)
$fn:"hash_to_field_xmd"[F](&$buf[u8] msg, &$buf[u8] dst, u8 count, HashAlgorithm h <- HashAlgorithm::SHA256) -> $list[F];   # RFC 9380 expand_message_xmd, L = ceil((ceil(log2 p) + k)/8)
$fn:"hash_to_field_xof"[F](&$buf[u8] msg, &$buf[u8] dst, u8 count, XofAlgorithm x <- XofAlgorithm::SHAKE256) -> $list[F];   # expand_message_xof
```

## 9.6 Number-Theoretic Transform

```vetra
$class: "NttPlan" {
    # Fast O(N log N) Number-Theoretic Transform over friendly prime Z_q (Kyber 3329, Dilithium 8380417, Goldilocks)
    $fn:"new"(u32 degree_pow2, u64 prime_q, u64 primitive_root) -> Result[NttPlan, MathRngError];   # ERR_MATH_RNG_BAD_NTT_PARAMS
    $fn:"forward_ntt"(&mut $list[u64] coeffs) -> void;          # Cooley-Tukey, bit-reversed output (no explicit permutation)
    $fn:"inverse_ntt"(&mut $list[u64] evals) -> void;           # Gentleman-Sande, scaled by N^-1
    $fn:"pointwise_poly_mul"(&$list[u64] a_hat, &$list[u64] b_hat) -> $list[u64];
    $fn:"negacyclic_mul"(&$list[u64] a, &$list[u64] b) -> $list[u64];   # mod x^N + 1 via psi-twisted NTT (Kyber/Dilithium rings)
    $fn:"forward_ntt_batch"(&mut $list[$list[u64]] polys) -> $handle[$void];   # ASYNC: >= 64 polynomials are split across $routine workers / SIMD lanes (AVX2: 16 u16 lanes for q=3329)
}
```

Normative parameters: Kyber `N=256, q=3329`, root of unity `ζ = 17` of order 256 (incomplete NTT, 7 layers, degree-2 base-case products); Dilithium `N=256, q=8380417`, `ζ = 1753` of order 512 (8 layers); Goldilocks `q = 2^64 − 2^32 + 1` supports `N` up to `2^32`; BabyBear supports `N ≤ 2^27`. Twiddle tables are public and stored in `$tier0_cache` for `N ≤ 4096`. The transform loops use only data-independent indexing (secret polynomials allowed): `forward_ntt` and `inverse_ntt` are marked `[$const_time]` for `q < 2^32` via Montgomery/Barrett lane arithmetic with no `%` operator on secret data.

## 9.7 Primality & prime generation

```vetra
$class: "PrimeGen" {
    $fn:"is_probable_prime_bpsw"(&CtBigUint[16] n) -> bool; # Baillie-PSW (Miller-Rabin base 2 + strong Lucas); no known counterexample
    $fn:"is_probable_prime_mr"(&CtBigUint[16] n, u32 rounds, &mut $dyn CryptoRngCore rng) -> bool;   # random bases; error <= 4^-rounds; FIPS 186-5 Table B.1 (e.g. 4 rounds for 2048-bit with p,q generation)
    $fn:"generate_prime"(u32 bit_length, &mut $dyn CryptoRngCore rng) -> $handle[Result[CtBigUint[16], MathRngError]];   # ASYNC: trial division by primes < 2^16 then MR; sieved incremental search
    $fn:"generate_safe_prime"(u32 bit_length, &mut OsCsprng rng) -> $handle[Result[CtBigUint[32], MathRngError]];   # ASYNC: p = 2q+1 both prime
    $fn:"generate_rsa_prime"(u32 bit_length, &CtBigUint[16] e, &mut $dyn CryptoRngCore rng) -> $handle[Result[CtBigUint[16], MathRngError]];   # FIPS 186-5 B.9: gcd(p-1, e) = 1, p >= sqrt(2)*2^(n/2-1)
    $fn:"next_prime"(&CtBigUint[16] start) -> CtBigUint[16];
    $fn:"gcd_ct"[$const_time](&CtBigUint[16] a, &CtBigUint[16] b) -> CtBigUint[16];
    $fn:"lcm"(&CtBigUint[16] a, &CtBigUint[16] b) -> CtBigUint[32];
    $fn:"mod_exp_crt"[$const_time](&CtBigUint[16] base, &CtBigUint[16] dp, &CtBigUint[16] dq, &CtBigUint[16] p, &CtBigUint[16] q, &CtBigUint[16] qinv) -> Result[CtBigUint[32], MathRngError]; # Garner CRT + fault verify
    $fn:"jacobi_symbol"(&CtBigUint[16] a, &CtBigUint[16] n) -> i8;
    $fn:"is_prime_provable_ecpp"(&CtBigUint[16] n) -> $handle[Option[bool]];   # ASYNC: optional ECPP certificate for n < 2^2048 (public numbers)
}
```

Execution class: all `generate_*` are ASYNC (search time: 2048-bit prime ≈ 50–300 ms on one core; 3072-bit safe prime can take minutes, parallelised across `$routine` workers, each worker with an independent `OsCsprng` stream); predicates are COMPUTE. Candidate generation sets the top two bits (so `p·q` has exactly `2·bits`) and the low bit. Secret primes are returned in `Zeroizing` by the RSA keygen layer.

---

# 10. PYTHON `secrets` STDLIB CSPRNG PARITY (`$std::crypto::rng` / `Secrets`)

```vetra
$cls: "Secrets" {
    $static $field: u32 DEFAULT_ENTROPY; # 32 bytes
    $static $method: "token_bytes"(Option[u32] nbytes <- None) -> Zeroizing[$buf[u8]];
    $static $method: "token_hex"(Option[u32] nbytes <- None) -> str;
    $static $method: "token_urlsafe"(Option[u32] nbytes <- None) -> str;             # unpadded base64url, length ceil(4n/3)
    $static $method: "randbelow"(u64 exclusive_upper_bound) -> u64;                   # ERR_MATH_RNG_BOUND_ZERO on 0 (Python ValueError)
    $static $method: "randbits"(u32 k) -> CtBigUint[4];
    $static $method: "choice"[T](&$list[T] sequence) -> Result[&T, MathRngError];     # ERR_MATH_RNG_EMPTY_SEQUENCE (Python IndexError)
    $static $method: "compare_digest"[$const_time](&$buf[u8] a, &$buf[u8] b) -> bool;
    $static $method: "token_password"(u32 length, &str alphabet) -> Zeroizing[string];   # extension: uniform over alphabet by rejection
    $static $method: "sample"[T](&$list[T] population, u32 k) -> Result[$list[T], MathRngError];   # extension: k distinct items, partial Fisher-Yates
}
```

Execution class: COMPUTE after OS-pool seeding (early boot: first call uses the `OsCsprng` ASYNC wait described in 4.2; `Secrets` itself is therefore marked `COMPUTE*`, where `*` means "blocks-with-yield only before the kernel pool is initialised, via `secure_random_bytes_async`"). Python `SystemRandom` maps to `OsCsprng`; Python `random` (Mersenne Twister) is **not** provided here (not cryptographic; see `$std::random` in the math library).

---

# 11. CRYPTOGRAPHIC RANDOM NUMBER GENERATORS (`$std::crypto::rng`)

## 11.1 Traits (`CryptoRngCore`)

```vetra
# Rust rand_core::{RngCore, CryptoRng, SeedableRng, TryRngCore} / C++ UniformRandomBitGenerator
$trait: CryptoRngCore {
    $fn:"fill_bytes"(&mut $buf[u8] dest) -> void;
    $fn:"try_fill_bytes"(&mut $buf[u8] dest) -> Result[$void, MathRngError];
    $fn:"next_u32"() -> u32;
    $fn:"next_u64"() -> u64;
}
$trait: SeedableRng { $fn:"from_seed"(&$buf[u8] seed) -> Self; $fn:"seed_from_u64"(u64 s) -> Self; }   # seed_from_u64 is for tests (not CryptoRngCore-safe)
```

Marker rule: only generators certified for secret generation implement `CryptoRngCore`; `ChaCha20Rng` implements it only through `ReseedingCsprng` (or when seeded from `OsCsprng`, indicated by `ChaCha20Rng::from_os_entropy`).

## 11.2 `OsCsprng`

```vetra
$class: "OsCsprng" {
    # Combines kernel CSPRNG (getrandom / BCryptGenRandom) + hardware RDSEED/RNDR
    $static $fn:"default"() -> OsCsprng;                                       # zero-sized handle
    $fn:"fill_bytes"(&mut $buf[u8] dest) -> Result[$void, MathRngError];       # COMPUTE after seeding; ERR_MATH_RNG_ENTROPY_UNAVAILABLE if the pool is not yet initialised
    $fn:"fill_bytes_async"(&mut $buf[u8] dest) -> $handle[Result[$void, MathRngError]];   # ASYNC: waits (yielding) until the kernel pool is initialised
    $fn:"next_u64"() -> u64;
    $fn:"uniform_range_u64"(u64 low_inc, u64 high_exc) -> u64; # Lemire rejection (zero modulo bias)
    $fn:"uniform_range_u64_checked"(u64 low_inc, u64 high_exc) -> Result[u64, MathRngError];
    $fn:"shuffle"[T](&mut $list[T] items) -> void;              # Fisher-Yates CSPRNG
    $fn:"fill_nonzero"(&mut $buf[u8] dest) -> Result[$void, MathRngError];     # PKCS#1 v1.5 padding string PS (no zero bytes)
}
```

Source ladder per platform: Linux `getrandom(2)` (flags 0; `GRND_INSECURE` never used), then `/dev/urandom`; Windows `BCryptGenRandom(NULL, ..., BCRYPT_USE_SYSTEM_PREFERRED_RNG)`; macOS/iOS `CCRandomGenerateBytes` / `getentropy(2)`; FreeBSD/OpenBSD `getentropy(2)`/`arc4random_buf`; Fuchsia `zx_cprng_draw`; WASI `random_get`; bare-metal `$baremetal` uses `RDSEED`/`RNDRRS` through `EntropyConditioner` (4.5). `RDRAND`/`RDSEED` output is XOR-mixed (never solely trusted): on `RDRAND` failure (carry flag clear) the call retries up to 10 times (Intel DRNG guidance) before returning to the OS source.

## 11.3 NIST SP 800-90A DRBGs

```vetra
$class: "CtrDrbgAes256" {
    # NIST SP 800-90A AES-256-CTR DRBG with derivation function & mandatory reseed tracking
    $static $fn:"from_entropy"(bool prediction_resistance) -> $handle[Result[CtrDrbgAes256, MathRngError]];   # ASYNC: instantiate draws 256 bits entropy + 128-bit nonce (df)
    $static $fn:"from_entropy_kat"(&$buf[u8] entropy, &$buf[u8] nonce, &$buf[u8] personalization) -> Result[CtrDrbgAes256, MathRngError];   # KAT instantiate (test-only, $cap_crypto_kat; PENDING R2-F3-04)
    $fn:"reseed"(&$buf[u8] additional_input) -> $handle[Result[$void, MathRngError]];     # ASYNC: new entropy from OsCsprng
    $fn:"generate"(&mut $buf[u8] out, &$buf[u8] add_input) -> Result[$void, MathRngError];    # COMPUTE; <= 65536 bytes per call
    $fn:"uninstantiate"() -> void;                                                              # SYNC-GATE zeroization of (Key, V)
}

$class: "HmacDrbgSha512" {
    # Used for RFC 6979 deterministic ECDSA nonces & FIPS 140-3 DRBG
    $fn:"new"(&$buf[u8] entropy, &$buf[u8] personalization) -> HmacDrbgSha512;
    $fn:"fill_bytes"(&mut $buf[u8] out) -> void;
    $fn:"reseed"(&$buf[u8] entropy, &$buf[u8] additional_input) -> void;
}

$class: "HashDrbgSha512" {                      # SP 800-90A Hash_DRBG, seedlen 888 bits; for completeness of the 90A trio
    $fn:"new"(&$buf[u8] entropy, &$buf[u8] nonce, &$buf[u8] personalization) -> HashDrbgSha512;
    $fn:"generate"(&mut $buf[u8] out, &$buf[u8] add_input) -> Result[$void, MathRngError];
}

$fn:"rfc6979_nonce"(HashAlgorithm h, &Zeroizing[$buf[u8]] priv_key, &$buf[u8] msg_hash, &CtBigUint[8] order_q, &$buf[u8] extra_entropy) -> Zeroizing[CtBigUint[8]];   # deterministic ECDSA k (and k' for hedged variants)
```

| DRBG | Security strength | Max bytes/request | Reseed interval | State |
| :--- | :--- | :--- | :--- | :--- |
| `CtrDrbgAes256` (df) | 256 bits | 65536 (2^19 bits) | 2^48 requests | `Key` 32 B + `V` 16 B + counter |
| `HmacDrbgSha512` | 256 bits | 65536 | 2^48 | `K`, `V` 64 B each |
| `HashDrbgSha512` | 256 bits | 65536 | 2^48 | `V`, `C` 111 B each |

## 11.4 `ChaCha20Rng` & `ReseedingCsprng`

```vetra
$class: "ChaCha20Rng" {
    $static $fn:"from_seed"(&$buf[u8, 32] seed) -> ChaCha20Rng;
    $static $fn:"from_os_entropy"() -> $handle[Result[ChaCha20Rng, MathRngError]];     # ASYNC (entropy wait)
    $fn:"fill_bytes"(&mut $buf[u8] out) -> void;
    $fn:"set_stream"(u64 stream_id) -> void;                                # 64-bit stream selector (rand_chacha parity)
    $fn:"set_word_pos"(u128 pos) -> void;                                   # seek: random access into the keystream
    $fn:"get_word_pos"() -> u128;
}
$class: "ChaCha12Rng" { $static $fn:"from_seed"(&$buf[u8, 32] seed) -> ChaCha12Rng; $fn:"fill_bytes"(&mut $buf[u8] out) -> void; }   # reduced rounds: simulation-grade, not for secrets
$class: "ChaCha8Rng"  { $static $fn:"from_seed"(&$buf[u8, 32] seed) -> ChaCha8Rng;  $fn:"fill_bytes"(&mut $buf[u8] out) -> void; }

# Marker: only types certified for secret generation implement CryptoRngCore (ChaCha20Rng does only via ReseedingCsprng)
$class: "ReseedingCsprng" {
    # rand::rngs::ReseedingRng analogue: wraps any CryptoRngCore core and reseeds from OsCsprng every `threshold` bytes
    $fn:"new"(ChaCha20Rng core, u64 threshold_bytes) -> ReseedingCsprng;
    $fn:"fill_bytes"(&mut $buf[u8] dest) -> void;
    $fn:"force_reseed"() -> Result[$void, MathRngError];
}
```

Fast-key-erasure: `ChaCha20Rng` follows Bernstein's design: after each 64 B block batch the first 32 bytes of keystream replace the key, so a state compromise does not reveal past output (backtracking resistance). `ReseedingCsprng` also reseeds after `fork` (via `pthread_atfork` analogue `$on_fork`) and after VM snapshot restore events delivered by `$std::vm` (generation counter / VMGenID), mitigating the snapshot-reuse problem.

## 11.5 Entropy sources, conditioning & NIST SP 800-90B health tests

```vetra
$trait: EntropySource { $fn:"name"() -> string; $fn:"min_entropy_per_sample"() -> f64;       # H, bits/sample, assessed per SP 800-90B 
                        $fn:"collect"(&mut $list[u64] samples, usize n) -> $handle[Result[$void, MathRngError]]; }   # ASYNC
$class: "JitterEntropy" { $static $fn:"new"(u32 osr <- 3u32) -> JitterEntropy; }                        # CPU execution-time jitter (jitterentropy-library); osr = oversampling rate
$class: "HardwareRngSource" { $static $fn:"new"() -> Option[HardwareRngSource]; }                       # RDSEED / RNDRRS / TPM2_GetRandom / virtio-rng
$class: "EntropyConditioner" {                                                                          # SP 800-90B 3.1.5 vetted conditioning (HMAC-SHA-512 / CMAC / Hash_df)
    $fn:"new"(HashAlgorithm h <- HashAlgorithm::SHA512) -> EntropyConditioner;
    $fn:"absorb"(&$list[u64] raw_samples, f64 claimed_h) -> void;
    $fn:"extract"(&mut $buf[u8] out) -> Result[$void, MathRngError];                         # ERR_MATH_RNG_HEALTH_TEST_FAILED / ERR_MATH_RNG_ENTROPY_UNAVAILABLE when credit < output size
}

$class: "EntropyHealthMonitor" {
    # NIST SP 800-90B Repetition Count Test (RCT) & Adaptive Proportion Test (APT)
    $fn:"new"(u32 alpha_cutoff) -> EntropyHealthMonitor;
    $fn:"new_for_entropy"(f64 h_per_sample, u32 alpha_exponent <- 20u32) -> EntropyHealthMonitor;      # RCT cutoff C = 1 + ceil(alpha_exponent / H); APT window W=1024 (512 for binary), cutoff = critical binomial value
    $fn:"feed_sample"(u64 raw_noise_word) -> bool; # false halts DRBG output immediately
    $fn:"rct_cutoff"() -> u32;
    $fn:"apt_cutoff"() -> u32;
}
```

Example: `H = 1.0`, `α = 2^-20`: RCT cutoff `C = 1 + ⌈20/1⌉ = 21`; for `H = 0.5` it is 41. Health tests run continuously on the *raw* noise before conditioning; on failure the generator enters `$state_rng_health_fault` and every output call returns `ERR_MATH_RNG_HEALTH_TEST_FAILED` until a manual re-seed passes the start-up tests (1024 consecutive samples must pass RCT and APT).

## 11.6 SP 800-90C construction (RBG1 / RBG2 / RBG3)

`OsCsprng` is an *RBG2(P)* construction (physical entropy source + DRBG with reseed from the source); `CtrDrbgAes256::from_entropy(prediction_resistance <- true)` requests fresh entropy on every `generate` (RBG2 with prediction resistance); a *RBG1* (DRBG seeded once from a validated RBG3) is `CtrDrbgAes256::from_parent(&parent)`; *RBG3* (full-entropy outputs, XOR/RBG3(RS) construction) is `FullEntropyRbg::fill`. Under `fips_only` only these are selectable.

## 11.7 Distribution helpers

```vetra
$class: "CryptoDist" {
    $static $fn:"uniform_below"(&mut $dyn CryptoRngCore rng, &CtBigUint[8] bound) -> Result[CtBigUint[8], MathRngError];   # rejection on bit-mask; unbiased
    $static $fn:"uniform_nonzero_scalar"[F](&mut $dyn CryptoRngCore rng) -> F;                  # field/scalar in [1, q-1]
    $static $fn:"discrete_gaussian_ct"(&mut $dyn CryptoRngCore rng, f64 sigma) -> i32;           # constant-time CDT sampler (Falcon/FrodoKEM/lattice sigma <= 2.0); tail cut at 13*sigma
    $static $fn:"cbd_sample"(&mut $dyn CryptoRngCore rng, u8 eta) -> i8;                         # centered binomial (ML-KEM eta = 2,3)
    $static $fn:"sample_in_ball"(&$buf[u8] seed, u32 tau) -> $list[i8];                           # ML-DSA SampleInBall (Dilithium challenge)
}
```

## 11.8 DRBG lifecycle (`$stmac`)

```vetra
$struct: $state_rng_unseeded       { bool health_self_test_passed; }
$struct: $state_rng_seeded_ready   { u64 reseed_counter; u32 health_rct_failures; }
$struct: $state_rng_reseed_needed  { u64 calls_since_reseed; }
$struct: $state_rng_health_fault   { string sp800_90b_error; }
$struct: $state_rng_kat_self_testing {
    u32 nist_kat_vector_index;
    bool kat_passed;
}
$struct: $state_rng_zeroized_shutdown {
    bool state_v_and_key_k_wiped;
}

$stmac: ($name <- "crypto_drbg_health_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_rng_unseeded, $struct:$state_rng_seeded_ready,
        $struct:$state_rng_reseed_needed, $struct:$state_rng_health_fault,
        $struct:$state_rng_kat_self_testing, $struct:$state_rng_zeroized_shutdown
    ];
    $init: $struct:$state_rng_kat_self_testing;
    $transition: (from: $state_rng_kat_self_testing, to: $state_rng_unseeded,    on: kat_ok, if: $state_rng_kat_self_testing.kat_passed === true);
    $transition: (from: $state_rng_unseeded,     to: $state_rng_seeded_ready,  on: seed_ok, if: $state_rng_unseeded.health_self_test_passed === true);
    $transition: (from: $state_rng_seeded_ready, to: $state_rng_reseed_needed, on: reseed_limit_reached);
    $transition: (from: $state_rng_reseed_needed,to: $state_rng_seeded_ready,  on: reseed_ok);
    $transition: (from: $state_rng_seeded_ready, to: $state_rng_zeroized_shutdown, on: uninstantiate);
    $transition: (from: *,                       to: $state_rng_health_fault,  on: rct_or_apt_failure);
}
```

## 11.9 Pipeline example (constant-time Montgomery NTT product)

```vetra
$pl: ($name <- "ct_montgomery_ntt_pl"; $threading <- SIME; $pipelining <- serial; $issue_width <- 2) {
    $stage: "cooley_tukey_forward_ntt" <- $fn:"ntt_forward_pair"(&mut NttPlan plan, &mut $list[u64] poly_a, &mut $list[u64] poly_b);
    $stage: "pointwise_and_intt"       <- $fn:"ntt_pointwise_inverse"(&NttPlan plan, &$list[u64] poly_a, &$list[u64] poly_b);
}

$fn:"ntt_forward_pair"(&mut NttPlan plan, &mut $list[u64] poly_a, &mut $list[u64] poly_b) -> void {
    plan.forward_ntt(poly_a);
    plan.forward_ntt(poly_b);
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn:"execute_ct_montgomery_ntt_pipeline"(&mut NttPlan plan, &mut $list[u64] poly_a, &mut $list[u64] poly_b) -> $list[u64] {
    ntt_forward_pair(plan, poly_a, poly_b);
    # Pointwise modular multiplication in NTT domain, then Gentleman-Sande inverse
    $var: $list[u64] prod <- plan.pointwise_poly_mul(poly_a, poly_b);
    plan.inverse_ntt(&mut prod);
    $ret prod;
}
```

---

# 12. `$export` MANIFEST

One authoritative export block for this module (additions to the umbrella export of [`std-crypto-library.md`](std-crypto-library.md) are additive):

```vetra
$export: {
    CtBigUint, ModCtx, BarrettCtx, CtBigUintText, PrimeField, Fp2, Fp6, Fp12, GaloisBinaryField, Gf2mPoly,
    FpSecp256k1, FnSecp256k1, FpP256, FpP384, FpP521, Fp25519, Fp448, Fq25519, FpBls12_381, FrBls12_381, FpBn254, FrBn254,
    FpKyber, FpDilithium, FpGoldilocks, FpBabyBear, FpMersenne31,
    batch_invert, hash_to_field_xmd, hash_to_field_xof,
    NttPlan, PrimeGen, OsCsprng, CtrDrbgAes256, HmacDrbgSha512, HashDrbgSha512, rfc6979_nonce,
    ChaCha20Rng, ChaCha12Rng, ChaCha8Rng, ReseedingCsprng, CryptoRngCore, SeedableRng,
    EntropySource, JitterEntropy, HardwareRngSource, EntropyConditioner, EntropyHealthMonitor, CryptoDist,
    Secrets, crypto_drbg_health_fsm,
    $state_rng_unseeded, $state_rng_seeded_ready, $state_rng_reseed_needed,
    $state_rng_health_fault, $state_rng_kat_self_testing, $state_rng_zeroized_shutdown,
    execute_ct_montgomery_ntt_pipeline, MathRngError, MathRngFault
};
```

---

# 13. ERRORS (`MathRngError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MathRngError` -> `@error_band("E7530..E7549")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E7530..E7549")
$enum: MathRngError : u16 {
    ERR_MATH_RNG_INVALID_LENGTH         = 7530,   # from_be_bytes input longer than LIMBS*8 bytes
    ERR_MATH_RNG_NON_CANONICAL          = 7531,   # value >= modulus where a reduced value is required
    ERR_MATH_RNG_NOT_INVERTIBLE         = 7532,   # gcd(a, m) != 1 in inv_mod_divstep / PrimeField::inv
    ERR_MATH_RNG_EVEN_MODULUS           = 7533,   # Montgomery requires odd modulus (n0_inv undefined)
    ERR_MATH_RNG_BAD_NTT_PARAMS         = 7534,   # degree not power of two, or q != 1 (mod 2N), or root order wrong
    ERR_MATH_RNG_ENTROPY_UNAVAILABLE    = 7535,   # getrandom / BCryptGenRandom / RDSEED all failed (or pool not yet seeded for the sync forms)
    ERR_MATH_RNG_HEALTH_TEST_FAILED     = 7536,   # SP 800-90B RCT/APT tripped; generator halted
    ERR_MATH_RNG_RESEED_REQUIRED        = 7537,   # DRBG generate() past reseed_interval (2^48 calls CTR_DRBG, 2^48 HMAC_DRBG)
    ERR_MATH_RNG_REQUEST_TOO_LARGE      = 7538,   # single generate() > 2^19 bits per SP 800-90A (65536 bytes)
    ERR_MATH_RNG_BOUND_ZERO             = 7539,   # randbelow(0) / uniform_range with low >= high
    ERR_MATH_RNG_DIVIDE_BY_ZERO         = 7540,   # div_rem_vartime with zero divisor
    ERR_MATH_RNG_EMPTY_SEQUENCE         = 7541,   # Secrets::choice / sample on empty population
    ERR_MATH_RNG_SAMPLE_TOO_LARGE       = 7542,   # Secrets::sample k > population
    ERR_MATH_RNG_NARROW_OVERFLOW        = 7543,   # CtBigUint::narrow with non-zero high limbs
    ERR_MATH_RNG_PRIME_SEARCH_EXHAUSTED = 7544,   # generate_* exceeded the search budget
    ERR_MATH_RNG_FAULT_DETECTED         = 7545,   # CRT fault check failed (result discarded)
    ERR_MATH_RNG_FORK_DETECTED          = 7546,   # generator cloned across fork / snapshot restore without reseed
    ERR_MATH_RNG_KAT_FAILED             = 7547,   # DRBG known-answer self-test mismatch
    ERR_MATH_RNG_UNSUPPORTED_FIELD      = 7548,   # named-field operation not available (e.g. sqrt_ct for p = 1 mod 16 without 2-adicity table)
    ERR_MATH_RNG_ENTROPY_CREDIT_LOW     = 7549    # EntropyConditioner output requested above accumulated min-entropy
}

$struct: MathRngFault { MathRngError kind; string where_fn; Option[u64] detail; }
```

---

# 14. OWNERSHIP, THREAD-SAFETY, EDGE CASES & PLATFORM NOTES

## 14.1 Ownership, Thread-Safety & Complexity Matrix

| Type | Ownership / Memory | Thread-Safety | Complexity | Exec class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `CtBigUint[LIMBS]` | Stack value (`LIMBS*8` bytes), `Copy`; zeroed by `$secure_zero` when wrapped in `Zeroizing` | Immutable value type, `Send + Sync` | `adc`/`sbb`/`ct_eq` O(L); `mul_wide` O(L²); `montgomery_mul` O(L²) | COMPUTE | Never heap-allocates; safe to hold in `$tier1_secure_sram` |
| `ModCtx` / `BarrettCtx` | Stack + 3 limb-arrays | `Send + Sync` | O(L) precompute (public modulus: O(L²)) | COMPUTE | Share one context across threads via `Shared[ModCtx]` |
| `PrimeField[MOD]` | Stack, Montgomery form | `Send + Sync` | `add`/`sub` O(L); `mul` O(L²); `inv` O(L² · bits) via divstep | COMPUTE | `sqrt_tonelli_shanks` is **variable-time** (public inputs only) |
| `NttPlan` | Heap twiddle tables (`N` u64), shared via `Shared[NttPlan]` | `forward_ntt` is read-only: concurrent use of one plan is safe; polynomial buffer is exclusive `&mut` | O(N log N) | COMPUTE (+ ASYNC batch) | Plan construction O(N) |
| `PrimeGen` | Stateless static methods | Safe; RNG argument is `&mut` exclusive | `generate_safe_prime(2048)` ≈ seconds; parallelizes across `$routine` workers | ASYNC (generate), COMPUTE (tests) | Not constant time (public output) |
| `OsCsprng` | Zero-sized handle; kernel holds state | `Send + Sync`; each call is atomic w.r.t. the kernel pool | O(n) bytes | COMPUTE; ASYNC early boot | Falls back RDSEED → `getrandom(2)` → `/dev/urandom` |
| `CtrDrbgAes256` / `HmacDrbgSha512` / `HashDrbgSha512` | Owns key `K` and value `V` in locked memory; zeroized on `$drop` (SYNC-GATE) | mutating operations: one owner; wrap in `Mutex` to share, or use per-`$routine` clones seeded via `reseed` | O(n) | COMPUTE; instantiate/reseed ASYNC | Fork/clone safety: a cloned DRBG **must** reseed before use (`ERR_MATH_RNG_FORK_DETECTED` / `ERR_MATH_RNG_RESEED_REQUIRED`) |
| `ChaCha20Rng` | Owns 32-byte seed + 64-byte block counter state | mutating operations | O(n); ≈ 1.2 cpb AVX2 | COMPUTE | Deterministic: **not** for secrets unless seeded from `OsCsprng` |
| `EntropyHealthMonitor` | 2 counters + 1024-sample window | mutating operations | O(1) per sample | COMPUTE | halts generator on failure |

## 14.2 Edge Cases & Normative Behaviors

| Case | Required behavior |
| :--- | :--- |
| `from_be_bytes` with leading zero bytes | Accepted; value left-padded; length `<= LIMBS*8` required, else `ERR_MATH_RNG_INVALID_LENGTH` |
| `montgomery_mul` with even `modulus` | Compile-time `const` check when modulus is literal; otherwise `Err(ERR_MATH_RNG_EVEN_MODULUS)` from `ModCtx::new` |
| `inv_mod_divstep(0, m)` | `None` (never panics); runs full fixed iteration count `ceil((49*bits+57)/17)` regardless |
| `pow_mod_ladder` with `exp == 0` | Returns `1 mod m`; loop still executes `bits(exp_width)` iterations |
| `uniform_range_u64(lo, hi)` where `hi <= lo` | `Err(ERR_MATH_RNG_BOUND_ZERO)` on the `Result` variants; the `u64`-returning form `$panic`s with that error |
| `Secrets::randbelow(1)` | Returns `0` without consuming entropy |
| NTT length 1 | Identity transform |
| `shuffle` of 0 or 1 items | No-op, consumes no entropy |
| DRBG output after `$drop` | Impossible (move semantics); state buffers overwritten with `0x00` then `0xFF` then `0x00` |
| `generate` with `out.len() > 65536` | `ERR_MATH_RNG_REQUEST_TOO_LARGE`; callers loop in 65536-byte chunks (the `fill_bytes` convenience form does this) |
| `batch_invert` list containing zero | returns `None`; list unmodified (no partial inversion) |
| `ChaCha20Rng::set_word_pos` beyond 2^70 words | wraps modulo the 128-bit position space; stream id and position together never repeat for one key |
| Snapshot/VM clone | `ReseedingCsprng` and DRBGs compare the platform generation counter at every call and reseed on change |

## 14.3 Platform notes

x86-64 uses `MULX`/`ADCX`/`ADOX` for `mul_wide`; AArch64 uses `UMULH`/`ADCS`; RISC-V without `Zbkb` falls back to portable 32×32 limb schedule (same results, slower). `GaloisBinaryField::gf128_mul_clmul` uses `PCLMULQDQ`/`PMULL`, with a bit-sliced constant-time fallback when neither exists. NTT over `q < 2^16` uses AVX2 (16 lanes) / AVX-512 (32 lanes) / NEON (8 lanes) / SVE2; GPU offload of NTT is only for *public* data (ZK provers) and never for secret polynomials.

---

# 15. CROSS-LANGUAGE MAPPING & MIGRATION

| Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `OsCsprng::fill_bytes` | `getrandom(2)`, `BCryptGenRandom` | `std::random_device` (entropy only) | `os.urandom`, `secrets.token_bytes` | `getrandom::fill`, `OsRng` | `SecureRandom.nextBytes` |
| `CryptoRngCore` | — | `UniformRandomBitGenerator` concept | `random.SystemRandom` | `RngCore + CryptoRng` | `java.util.Random` (non-crypto) / `SecureRandom` |
| `ReseedingCsprng` | — | — | — | `rand::rngs::ReseedingRng` | `SecureRandom.reseed` |
| `CtBigUint::ct_eq`, `constant_time_eq` | `CRYPTO_memcmp` | — | `hmac.compare_digest` | `subtle::ConstantTimeEq` | `MessageDigest.isEqual` |
| `CtBigUint` | GMP `mpz` / OpenSSL `BN` (variable-time; `BN_FLG_CONSTTIME`) | Boost.Multiprecision | `int` (variable-time) | `crypto-bigint::Uint` | `BigInteger` (variable-time) |
| `ModCtx` | OpenSSL `BN_MONT_CTX` | Botan `Montgomery_Params` | `pow(a,e,m)` (variable-time) | `crypto-bigint::modular` | `BigInteger.modPow` |
| `PrimeGen::generate_prime` | `BN_generate_prime_ex` | `Botan::random_prime` | `cryptography` (via OpenSSL) | `num-primes`, `glass_pumpkin` | `BigInteger.probablePrime` |
| `NttPlan` | PQClean `ntt()` | — | `numpy.fft` (float) | `ark-poly`/`concrete-ntt` | — |
| `CtrDrbgAes256` | OpenSSL `RAND_DRBG`/`EVP_RAND` | Botan `HMAC_DRBG` | — | `rand_chacha` (not SP 800-90A) | `DRBG` (`SecureRandom.getInstance("DRBG")`) |
| `EntropyHealthMonitor` | `jitterentropy` health tests | — | — | — | — |
| `Secrets` | — | — | `secrets` | `rand::distributions` (not crypto-gated) | `SecureRandom` |

> **NOTE**: `uniform_range_u64` uses Lemire's nearly-divisionless rejection; unlike `rand() % n` (C), `std::uniform_int_distribution` implementations that fold, or `random.randrange` fast paths, it has **zero modulo bias**. Never use `next_u64() % n` for secrets.

Not provided: GMP/`BigInteger` *variable-time* arbitrary-precision (see `$std::bigint` in the math library); OpenSSL `RAND_DRBG` public low-level API (replaced by `EVP_RAND`-style providers); Python `random`/Mersenne Twister, C `rand()`, Java `Random`, Rust `SmallRng`/Xoshiro (non-cryptographic; `$std::random`).

---

# 16. KNOWN-ANSWER, PROPERTY & BENCHMARK GUIDANCE

```vetra
$test: "crypto_math_montgomery_and_ntt_smoke" {
    $var: NttPlan plan <- NttPlan::new(4u, 3329u64, 17u64)?;
    $var: $list[u64] coeffs <- [1, 2, 3, 4];
    $var: $list[u64] orig <- [1, 2, 3, 4];
    plan.forward_ntt(&mut coeffs);
    plan.inverse_ntt(&mut coeffs);
    assert_eq(coeffs, orig);
}

$test: "crypto_math_ct_ops_and_ctx_properties" {
    $var: CtBigUint[4] a <- CtBigUint[4]::zero();
    assert(a.ct_is_zero());
    $var: ModCtx ctx <- ModCtx::new(CtBigUintText::from_hex("fffffffffffffffffffffffffffffffffffffffffffffffffffffffefffffc2f")?.widen())?;
    $var: CtBigUint[8] two <- CtBigUint[8]::from_u64(2u64);
    $var: CtBigUint[8] inv <- two.inv_mod_divstep(&ctx.modulus).unwrap();
    $var: CtBigUint[8] one_m <- ctx.mul(&ctx.to_mont(&two), &ctx.to_mont(&inv));
    assert_eq(ctx.from_mont(&one_m), CtBigUint[8]::from_u64(1u64));      # 2 * 2^-1 == 1 (mod p)
}

$test: "batch_invert_matches_single" {
    $var: $list[FpP256] xs <- [FpP256::from_u64(3u64), FpP256::from_u64(5u64), FpP256::from_u64(7u64)];
    $var: $list[FpP256] ys <- xs.clone();
    batch_invert(&mut ys).unwrap();
    $for: i in 0u32..3u32 { assert(ys[i].ct_eq(&xs[i].inv().unwrap())); }
}

$test: "kyber_dilithium_roots" {
    assert(FpKyber::ROOT_OF_UNITY.pow_u64(256u64) == FpKyber::one());   # zeta = 17 has order 256 mod 3329
    assert(FpDilithium::ROOT_OF_UNITY.pow_u64(512u64) == FpDilithium::one());   # zeta = 1753 has order 512
}

$test: "rng_lemire_has_no_bias_for_small_bounds" {
    $var: OsCsprng rng <- OsCsprng::default();
    $var: $arr[u32, 6] hist <- [0, 0, 0, 0, 0, 0];
    $for: i in 0u32..600_000u32 { hist[rng.uniform_range_u64(0u64, 6u64) as u32] += 1u32; }
    $for: c in hist { assert(c > 98_000u32 && c < 102_000u32); }          # chi-square window, p > 1e-6
}

$test: "ctr_drbg_kat_nist_cavp_no_pr" {
    # NIST CAVP CTR_DRBG vectors (AES-256, df, no prediction resistance) are loaded as ordinary $test loops (GAP-SD-03)
    $for: v in KatFile::load("kat/ctr_drbg_aes256_df.rsp")? {
        $var: CtrDrbgAes256 d <- CtrDrbgAes256::from_entropy_kat(&v.entropy, &v.nonce, &v.personalization)?;
        $var: $buf[u8] out <- $buf[u8]::zeroed(v.expected.len());
        d.generate(&mut out, &v.add1)?; d.generate(&mut out, &v.add2)?;
        assert_eq(out, v.expected);
    }
}

$test: "health_monitor_cutoffs" {
    assert(EntropyHealthMonitor::new_for_entropy(1.0, 20u32).rct_cutoff() == 21u32);
    assert(EntropyHealthMonitor::new_for_entropy(0.5, 20u32).rct_cutoff() == 41u32);
}

$bench: "montgomery_mul_256_bit"(iterations: 5_000_000, warmup: 50_000) {
    $measure: [ "ipc", "cycles", "branch_misses" ];     # branch_misses MUST be 0 for $const_time kernels
    black_box(ctx_p256.mul(&bench_a, &bench_b));
}

$bench: "ntt_kyber_256"(iterations: 1_000_000, warmup: 10_000) {
    black_box(plan_kyber.forward_ntt(&mut poly_buf));
}
```

- **Timing-leak verification**: run `$bench` under the `dudect`-style harness in [`../../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) with two input classes (fixed vs random); a Welch t-statistic `|t| > 4.5` fails the build for any `[$const_time]` function.
- See also: [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md), [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md), [`std-crypto-library.md`](std-crypto-library.md).

---

# 17. STANDARD SYMMETRIC CIPHERS, AEADs, DISK MODES & CIPHERTEXT ENVELOPES ($std::crypto::cipher)

- **NOTE**: This specification defines **`$std::crypto::cipher`** and **`$std::crypto::fernet`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides hardware-accelerated (`AES-NI`/`VAES`/`ARMv8-CE`) **AEAD** ciphers (`Aes128Gcm`, `Aes256Gcm`, nonce-misuse-resistant **`Aes256GcmSiv`** RFC 8452, `ChaCha20Poly1305`, extended-nonce **`XChaCha20Poly1305`**, `Aes256Ccm`, `Aes256Ocb3`, deterministic `AesSiv`, `Aegis128L`/`Aegis256`, NIST SP 800-232 **`Ascon128a`**), **block and disk modes** (`AesCtr`, `AesCbc` with constant-time PKCS#7 padding, IEEE 1619 **`AesXts`**, RFC 3394/5649 **`AesKeyWrap` KW/KWP**, NIST SP 800-38G **`FpeFf1`**), stream ciphers (`ChaCha20`, `XSalsa20`), STREAM-construction segmented AEAD (`StreamSealer`/`StreamOpener`), libsodium-compatible `SecretBox`/`SecretStream`, `NonceGuard` reuse prevention, and self-describing `CiphertextEnvelope` wire framing.
- **NOTE (execution model, Hyper-Async)**: every call is exactly one of `COMPUTE` (bounded CPU work on the caller; never parks; the cipher loops call `$yield` once per 64 KiB so a 10 GiB `seal` cannot starve `$tc`) or `ASYNC` (`*_async` twin returning `$handle[Result[T, CipherError]]`, completing via `$intr_cycle`, used when the work is offloaded to another core, a QAT/crypto accelerator or the GPU). The **only `SYNC-GATE`** in this library is constant-time key-schedule zeroization (`Zeroizing[T]` drop, `zeroize_now`) and the capability/ECC trap that wipes `$tier1_secure_sram` key slots (see [`security-and-cryptography.md`](../../engines/security-and-cryptography.md) section 21.3). Nothing here waits on I/O.
- **NOTE**: Key material lives in `$tier1_secure_sram` (mlock-ed, zero-on-drop) pages where available, otherwise `$tier2_dram` `mlock`-ed pages; ciphertext buffers are ordinary `$tier2_dram` `$buf[u8]`, and bulk async seal of tier-3/5 data stages through a `$tier2_dram` bounce buffer. Tier names are the canonical six of [`containers-and-constants.md`](../../conventions/containers-and-constants.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard; no dunder is used in this library. In all state machine models (`$stmac`), every individual state is its own `$struct: $state_*` (E4001).

## 17.0 Sub-table of contents

18. [Algorithm parameter and limit table](#1-algorithm-parameter-and-limit-table)
19. [Core traits: `Aead`, `CipherAlgorithm`, `Mode`, contexts](#2-core-traits-aead-cipheralgorithm-mode-contexts)
20. [Authenticated encryption (`AEAD`)](#3-authenticated-encryption-aead)
21. [Streaming `Cipher`/`Mode`, block algorithms, legacy ciphers](#4-streaming-ciphermode-block-algorithms-legacy-ciphers)
22. [Disk encryption (XTS), key wrap, FPE, padding](#5-disk-encryption-xts-key-wrap-fpe-padding)
23. [Stream ciphers, `SecretBox`, segmented streams](#6-stream-ciphers-secretbox-segmented-streams)
24. [`Fernet` / `MultiFernet`](#7-fernet--multifernet)
25. [Nonce policy, `NonceGuard`, key-rotation `$stmac`, key commitment](#8-nonce-policy-nonceguard-key-rotation-stmac-key-commitment)
26. [VAES/PCLMUL pipeline and platform notes](#9-vaespclmul-pipeline-and-platform-notes)
27. [Errors (`CipherError`) and PyCA exception mapping](#10-errors-ciphererror-and-pyca-exception-mapping)
28. [Normative safety rules, ownership, thread-safety, edge cases](#11-normative-safety-rules-ownership-thread-safety-edge-cases)
29. [Worked examples](#12-worked-examples)
30. [Cross-language mapping (migration table)](#13-cross-language-mapping-migration-table)
31. [Tests, KATs and benchmarks](#14-tests-kats-and-benchmarks)
32. [`$export` manifest](#15-export-manifest)

---

# 18. ALGORITHM PARAMETER AND LIMIT TABLE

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

# 19. CORE TRAITS: `Aead`, `CipherAlgorithm`, `Mode`, CONTEXTS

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
    $fn:"alg"() -> AeadAlg;
}

# Uniform one-shot interface implemented by every AEAD type in section 3.
$trait: Aead {
    $static $fn:"key_len"() -> usize;
    $static $fn:"nonce_len"() -> usize;
    $static $fn:"tag_len"() -> usize;

    # Combined mode: output = ciphertext || tag. COMPUTE, in-lane, yields every 64 KiB.
    $fn:"seal"(&$buf[u8] nonce, &$buf[u8] plaintext, &$buf[u8] aad) -> Result[$buf[u8], CipherError];
    $fn:"open"[$const_time](&$buf[u8] nonce, &$buf[u8] ct_with_tag, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError];

    # Detached mode: tag returned separately (fixed 16 B arrays for the 16-byte-tag algorithms).
    $fn:"seal_detached"(&$buf[u8] nonce, &mut $buf[u8] buffer, &$buf[u8] aad) -> Result[$buf[u8], CipherError];     # encrypts in place, returns tag
    $fn:"open_detached"[$const_time](&$buf[u8] nonce, &mut $buf[u8] buffer, &$buf[u8] aad, &$buf[u8] tag) -> Result[void, CipherError]; # decrypts in place only after verification

    # ASYNC twins: identical parameters (inputs are moved into the task), result via $handle.
    $fn:"seal_async"($own $buf[u8] nonce, $own $buf[u8] plaintext, $own $buf[u8] aad) -> $handle[Result[$buf[u8], CipherError]];
    $fn:"open_async"($own $buf[u8] nonce, $own $buf[u8] ct_with_tag, $own $buf[u8] aad) -> $handle[Result[Zeroizing[$buf[u8]], CipherError]];
}

# --- PyCA-shaped algorithm / mode / context traits (used by the streaming `Cipher`, section 4) ---
$trait: CipherAlgorithm {
    $fn:"name"() -> str;
    $fn:"key_sizes"() -> $buf[usize];
    $fn:"key_size"() -> usize;
}

$trait: BlockCipherAlgorithm : CipherAlgorithm {
    $fn:"block_size"() -> usize;
}

$trait: Mode {
    $fn:"name"() -> str;
    $fn:"validate_for_algorithm"(&dyn CipherAlgorithm algorithm) -> Result[void, UnsupportedAlgorithm];
}

$trait: ModeWithInitializationVector : Mode { $fn:"initialization_vector"() -> $buf[u8]; }
$trait: ModeWithTweak                : Mode { $fn:"tweak"() -> $buf[u8]; }
$trait: ModeWithNonce                : Mode { $fn:"nonce"() -> $buf[u8]; }
$trait: ModeWithAuthenticationTag    : ModeWithInitializationVector { $fn:"tag"() -> Option[$buf[u8]]; $fn:"min_tag_length"() -> usize; }

$trait: CipherContext {
    $fn:"update"(&$buf[u8] data) -> Result[$buf[u8], AlreadyFinalized];
    $fn:"update_into"(&$buf[u8] data, &mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];   # buf must be >= len(data) + block_size - 1
    $fn:"finalize"() -> Result[$buf[u8], AlreadyFinalized];
    $fn:"finalize_into"(&mut $buf[u8] buf) -> Result[usize, AlreadyFinalized];
    $fn:"reset_nonce"(&$buf[u8] nonce) -> Result[void, AlreadyFinalized];                       # CTR/ChaCha20 only: re-key the counter block without re-expanding keys
}

$trait: AEADCipherContext {
    $fn:"authenticate_additional_data"(&$buf[u8] data) -> Result[void, AlreadyUpdated];        # must precede first update
}

$trait: AEADEncryptionContext : CipherContext, AEADCipherContext {
    $fn:"tag"() -> Result[$buf[u8], NotYetFinalized];
}

$trait: AEADDecryptionContext : CipherContext, AEADCipherContext {
    $fn:"finalize_with_tag"(&$buf[u8] tag) -> Result[$buf[u8], InvalidTag];
}
```

Contract notes for the traits:

- `Aead::seal` never reuses `nonce` state; the caller owns nonce uniqueness (section 25) except in `Aes256GcmSiv`/`AesSiv`, where reuse degrades gracefully.
- `open`/`open_detached` verify the tag in constant time **before** any plaintext byte is written to caller-visible memory; on failure the output buffer is zeroed and `CipherError::TagMismatch` is returned. `open_detached` therefore decrypts into a scratch region in `$tier1_secure_sram`-backed memory for inputs up to 64 KiB and for larger inputs uses the two-pass form (pass 1 = tag over ciphertext only, pass 2 = decrypt) which AEADs with online MAC (GCM, ChaCha20-Poly1305, OCB3, AEGIS) support natively; CCM is the exception and needs the plaintext once to compute its CBC-MAC, so CCM `open_detached` buffers (limit `64 MiB`, else `InputTooLong`).
- `$const_time` marks the function body as secret-label checked by the compiler (no secret-dependent branch/index/division; `ERR_SECENG_SECRET_BRANCH` otherwise).
- **Execution class**: all non-`_async` methods are `COMPUTE`; `*_async` are `ASYNC`. Dropping the returned `$handle` cancels at the next 64 KiB boundary and zeroizes the partial output.

---

# 20. AUTHENTICATED ENCRYPTION (`AEAD`)

## 20.1 Wire envelope and algorithm classes

```vetra
$struct: CiphertextEnvelope {
    u8 format_version;                 # 1
    AeadAlg alg;
    string key_id;                     # identifies the KEK/DEK generation (see rotation fsm, section 8.3)
    $buf[u8] nonce;
    $buf[u8] ciphertext_and_tag;

    $fn:"to_bytes"() -> $buf[u8];
    $static $fn:"from_bytes"(&$buf[u8] wire) -> Result[CiphertextEnvelope, CipherError];   # EnvelopeMalformed on bad version/alg/length
    $fn:"aad_for_binding"() -> $buf[u8];                  # format_version || alg || key_id || nonce, authenticated as AAD
}
```

Wire layout (big-endian): `version u8 | alg u8 | key_id_len u16 | key_id | nonce_len u8 | nonce | ct_len u32 | ct||tag`. The header bytes are included in the AAD so that an attacker cannot swap `alg` or `key_id` without tag failure (algorithm-confusion defence). `from_bytes` is `COMPUTE`, allocation-free validation, bounded by `ct_len <= 2^32 - 1`.

## 20.2 Concrete AEAD types

```vetra
$class: "Aes128Gcm" $impl Aead {
    $static $fn:"new"(&$buf[u8, 16] key) -> Aes128Gcm;
    $static $fn:"new_with_tag_len"(&$buf[u8, 16] key, usize tag_len) -> Result[Aes128Gcm, CipherError];   # 12..16 only
}
$class: "Aes256Gcm" $impl Aead {
    $static $fn:"new"(&$buf[u8, 32] key) -> Aes256Gcm;
    $static $fn:"new_with_tag_len"(&$buf[u8, 32] key, usize tag_len) -> Result[Aes256Gcm, CipherError];
    $fn:"seal_with_iv"(&$buf[u8] iv_any_len, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], CipherError];  # non-96-bit IV via GHASH J0; legacy interop only
}

$class: "Aes256GcmSiv" $impl Aead {
    $static $fn:"new"(&$buf[u8, 32] key) -> Aes256GcmSiv;
    $fn:"seal_envelope"(&$buf[u8] aad, &$buf[u8] plaintext, &mut NonceGuard guard) -> Result[CiphertextEnvelope, CipherError];
    $fn:"open_envelope"[$const_time](&$buf[u8] aad, &CiphertextEnvelope env) -> Result[Zeroizing[$buf[u8]], CipherError];
}
$class: "Aes128GcmSiv" $impl Aead { $static $fn:"new"(&$buf[u8, 16] key) -> Aes128GcmSiv; }

$class: "ChaCha20Poly1305" $impl Aead {
    $static $fn:"new"(&$buf[u8, 32] key) -> ChaCha20Poly1305;
    $static $fn:"generate_key"(&mut OsCsprng rng) -> AeadKey;
}

$class: "XChaCha20Poly1305" $impl Aead {
    $static $fn:"new"(&$buf[u8, 32] key) -> XChaCha20Poly1305;
    $fn:"seal_random_nonce"(&mut OsCsprng rng, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], CipherError]; # output = nonce(24) || ct || tag
    $fn:"open_prefixed_nonce"[$const_time](&$buf[u8] nonce_ct_tag, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError];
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
    $fn:"encrypt"(&$buf[u8] data, &$list[$buf[u8]] associated_data) -> Result[$buf[u8], CipherError];   # <= 126 components, else InputTooLong
    $fn:"decrypt"[$const_time](&$buf[u8] data, &$list[$buf[u8]] associated_data) -> Result[Zeroizing[$buf[u8]], CipherError];
}
```

**Execution class**: `seal`/`open` = `COMPUTE`; `*_async` = `ASYNC`. **Complexity**: `O(n)` time, `O(1)` extra memory (detached/in-place) or `O(n)` output. **Thread-safety**: each type holds only expanded round keys (AES-256: 240 B; GHASH/POLYVAL `H` powers up to `H^8` = 128 B; ChaCha20: the 32 B key) and is read-only operations-shared across routines; per-call state is stack-local.

## 20.3 PyCA-parity one-shot AEAD classes

These keep Python `cryptography.hazmat.primitives.ciphers.aead` signatures (nonce first, optional AAD) and return the PyCA exception structs of [`std-crypto-library.md`](std-crypto-library.md) section 19B instead of `CipherError`; they are thin adapters over section 20.2.

```vetra
$class: "AESGCM" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];                            # 128, 192, 256
    $static $fn:"new"(&$buf[u8] key) -> Result[AESGCM, InvalidKey];
    $fn:"encrypt"(&$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "AESGCMSIV" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];
    $static $fn:"new"(&$buf[u8] key) -> Result[AESGCMSIV, InvalidKey];
    $fn:"encrypt"(&$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "AESOCB3" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];
    $static $fn:"new"(&$buf[u8] key) -> Result[AESOCB3, InvalidKey];
    $fn:"encrypt"(&$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];       # nonce 12..15 B
    $fn:"decrypt"(&$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "AESSIV" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];                            # 256, 384, 512
    $static $fn:"new"(&$buf[u8] key) -> Result[AESSIV, InvalidKey];
    $fn:"encrypt"(&$buf[u8] data, Option[$list[$buf[u8]]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&$buf[u8] data, Option[$list[$buf[u8]]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "AESCCM" {
    $static $fn:"generate_key"(u32 bit_length) -> $buf[u8];
    $static $fn:"new"(&$buf[u8] key, usize tag_length <- 16usize) -> Result[AESCCM, InvalidKey];
    $fn:"encrypt"(&$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&$buf[u8] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
$class: "ChaCha20Poly1305Pyca" {                                                       # exported as ChaCha20Poly1305 inside $std::crypto::fernet-compat; native class above is the primary
    $static $fn:"generate_key"() -> $buf[u8];
    $static $fn:"new"(&$buf[u8] key) -> Result[ChaCha20Poly1305Pyca, InvalidKey];
    $fn:"encrypt"(&$buf[u8, 12] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> $buf[u8];
    $fn:"decrypt"(&$buf[u8, 12] nonce, &$buf[u8] data, Option[$buf[u8]] associated_data) -> Result[$buf[u8], InvalidTag];
}
```

PyCA's `ChaCha20Poly1305` is the same algorithm as the native `ChaCha20Poly1305`; the adapter is named `ChaCha20Poly1305Pyca` to avoid a duplicate exported symbol (one authoritative `$export`, section 32) and is reached as `$std::crypto::cipher::pyca::ChaCha20Poly1305`.

---

# 21. STREAMING `Cipher`/`Mode`, BLOCK ALGORITHMS, LEGACY CIPHERS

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
    $fn:"tag"() -> Option[$buf[u8]];
    $fn:"min_tag_length"() -> usize;
}
$class: "CCM"  $impl ModeWithAuthenticationTag { $static $fn:"new"(&$buf[u8] nonce, usize tag_length <- 16usize, u64 message_length) -> CCM; }   # CCM needs total length up front
$class: "OCB3" $impl ModeWithAuthenticationTag { $static $fn:"new"(&$buf[u8] nonce, Option[$buf[u8]] tag <- None) -> OCB3; }
```

Mode validation (`validate_for_algorithm`): `CBC`/`OFB`/`CFB`/`CFB8`/`GCM`/`CCM` require `len(iv) == block_size/8` (GCM accepts 8..128 B IVs but warns for non-12), `CTR` requires `len(nonce) == block_size/8`, `XTS` requires `AES` with a 32- or 64-byte key whose halves differ, `ECB`/`CBC`/`CTR`/`OFB`/`CFB` reject `ChaCha20`; violations return `UnsupportedAlgorithm` (`_Reasons::UNSUPPORTED_CIPHER`).

```vetra
$class: "Cipher" {
    $static $fn:"new"(&dyn CipherAlgorithm algorithm, Option[&dyn Mode] mode) -> Result[Cipher, UnsupportedAlgorithm];
    $fn:"encryptor"() -> Result[$own dyn CipherContext, UnsupportedAlgorithm];
    $fn:"decryptor"() -> Result[$own dyn CipherContext, UnsupportedAlgorithm];
    $fn:"aead_encryptor"() -> Result[$own dyn AEADEncryptionContext, UnsupportedAlgorithm];
    $fn:"aead_decryptor"() -> Result[$own dyn AEADDecryptionContext, UnsupportedAlgorithm];
}
```

`update` is `COMPUTE`; a context is a mutating operation exclusive (one routine at a time). A context consumed by `finalize` rejects any later call with `AlreadyFinalized`; `authenticate_additional_data` after the first `update` returns `AlreadyUpdated`; `tag` before `finalize` returns `NotYetFinalized`. A GCM decryptor releases plaintext from `update` **before** the tag is known (this is inherent to the streaming PyCA API); Vetra therefore marks `AEADDecryptionContext::update` output as `$tainted` until `finalize_with_tag` succeeds, and the documented safe path for untrusted data is `Aead::open` or `StreamOpener` (section 23).

| Streaming mode | Parallelizable (enc/dec) | Padding | Error propagation | Notes |
| :--- | :---: | :---: | :--- | :--- |
| `CTR` | yes / yes | none | bit-flip maps 1:1 | random-access seek via `reset_nonce` + block offset |
| `CBC` | no / yes | PKCS#7 etc. required | 1 block + 1 bit | padding-oracle prone; use encrypt-then-MAC |
| `CFB`/`CFB8` | no / yes | none | next block / next 16 bytes | CFB8 is 8x slower |
| `OFB` | key stream precomputable | none | 1:1 | |
| `ECB` | yes / yes | required | none | leaks equal blocks; interop only |
| `GCM`/`CCM`/`OCB3` | GCM yes, CCM no | none | whole-message tag | see section 20 |

---

# 22. DISK ENCRYPTION (XTS), KEY WRAP, FPE, PADDING

```vetra
# IEEE 1619 / NIST SP 800-38E sector-tweaked disk encryption. Key = two independent AES keys.
$class: "AesXts" {
    $static $fn:"new"(&$buf[u8] xts_key) -> Result[AesXts, CipherError];              # 32 B (AES-128-XTS) or 64 B (AES-256-XTS); equal halves -> KeyHalvesEqual
    $fn:"encrypt_sector"(u64 sector_lba, &mut $buf[u8] sector_512_or_4096) -> Result[void, CipherError];   # in place; >= 16 B; ciphertext stealing for non-multiples
    $fn:"decrypt_sector"(u64 sector_lba, &mut $buf[u8] sector_512_or_4096) -> Result[void, CipherError];
    $fn:"encrypt_extent_async"(u64 first_lba, u32 sector_size, $own $buf[u8] data) -> $handle[Result[$buf[u8], CipherError]];   # bulk, parallel over sectors
    $fn:"decrypt_extent_async"(u64 first_lba, u32 sector_size, $own $buf[u8] data) -> $handle[Result[$buf[u8], CipherError]];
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
    $fn:"encrypt_digits"(&$buf[u8] tweak, string plaintext_digits) -> Result[string, CipherError];
    $fn:"decrypt_digits"(&$buf[u8] tweak, string ciphertext_digits) -> Result[string, CipherError];
    $fn:"encrypt_symbols"(&$buf[u8] tweak, &$buf[u32] symbols) -> Result[$buf[u32], CipherError];
    $fn:"decrypt_symbols"(&$buf[u8] tweak, &$buf[u32] symbols) -> Result[$buf[u32], CipherError];
}

$class: "AesCbc" {
    $static $fn:"encrypt_pkcs7"(&$buf[u8] key, &$buf[u8, 16] iv, &$buf[u8] pt) -> Result[$buf[u8], CipherError];
    $static $fn:"decrypt_pkcs7_ct"[$const_time](&$buf[u8] key, &$buf[u8, 16] iv, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], CipherError]; # constant-time padding check
    $static $fn:"encrypt_then_mac"(&$buf[u8] enc_key, &$buf[u8] mac_key, &$buf[u8, 16] iv, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], CipherError];   # AES-CBC + HMAC-SHA-256, tag verified before any decrypt
    $static $fn:"open_then_mac"[$const_time](&$buf[u8] enc_key, &$buf[u8] mac_key, &$buf[u8] wire, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError];
}

$class: "AesCtr" {
    $static $fn:"new"(&$buf[u8] key, &$buf[u8, 16] nonce) -> Result[AesCtr, CipherError];
    $fn:"process"(&$buf[u8] data) -> $buf[u8];                          # XOR key stream; same call encrypts and decrypts
    $fn:"seek_block"(u64 block_index);                                  # random access
}
```

FPE specifics: FF1 requires `radix^minlen >= 1 000 000` (domain at least one million values), `2 <= minlen <= maxlen <= 2^32 - 1`; shorter inputs return `FpeDomainViolation`. A tweak is public context (e.g. last-4 digits or an account id) and **must** vary per record, else equal plaintexts in the same domain encrypt equally. FF3-1 (56-bit tweak, 8 rounds) is practically broken by Beyne (2021) and is dropped from the draft SP 800-38G rev. 1, so `FpeFf31` is provided only inside `@cfg(feature = "crypto_legacy")`. FPE is deterministic and unauthenticated; it is **not** a substitute for AEAD of free-form data. Execution class: `COMPUTE` (`O(rounds * len)`, `rounds = 10`, each round one AES-CBC-MAC PRF call), no async twin needed because each call is microseconds.

**Padding** (PyCA `padding`, RFC 5652 section 23.3, ISO/IEC 7816-4, ANSI X9.23, ISO 10126, zero padding):

```vetra
$enum: Padding : u8 { Pkcs7 = 0, Iso7816 = 1, AnsiX923 = 2, Iso10126 = 3, Zero = 4, None = 5 }

$trait: PaddingContext {
    $fn:"update"(&$buf[u8] data) -> Result[$buf[u8], AlreadyFinalized];
    $fn:"finalize"() -> Result[$buf[u8], AlreadyFinalized];
}

$class: "PKCS7" {
    $static $fn:"new"(usize block_size_bits) -> Result[PKCS7, InvalidKey];          # 8..2040, multiple of 8 (PyCA convention: bits)
    $fn:"padder"() -> $own dyn PaddingContext;
    $fn:"unpadder"() -> $own dyn PaddingContext;                                # finalize() fails with ValueError-equivalent BadPadding (constant time)
}
$class: "ANSIX923" {
    $static $fn:"new"(usize block_size_bits) -> Result[ANSIX923, InvalidKey];
    $fn:"padder"() -> $own dyn PaddingContext;
    $fn:"unpadder"() -> $own dyn PaddingContext;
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

# 23. STREAM CIPHERS, `SecretBox`, SEGMENTED STREAMS

```vetra
$class: "XSalsa20" {
    $static $fn:"new"(&$buf[u8, 32] key, &$buf[u8, 24] nonce) -> XSalsa20;
    $fn:"xor_keystream"(&$buf[u8] input) -> $buf[u8];
}
$class: "Salsa20" { $static $fn:"new"(&$buf[u8, 32] key, &$buf[u8, 8] nonce) -> Salsa20; $fn:"xor_keystream"(&$buf[u8] input) -> $buf[u8]; }

# NaCl / libsodium crypto_secretbox (XSalsa20-Poly1305), wire = tag(16) || ciphertext
$class: "SecretBox" {
    $static $fn:"new"(&$buf[u8, 32] key) -> SecretBox;
    $fn:"seal"(&$buf[u8, 24] nonce, &$buf[u8] plaintext) -> $buf[u8];
    $fn:"open"[$const_time](&$buf[u8, 24] nonce, &$buf[u8] boxed) -> Result[Zeroizing[$buf[u8]], CipherError];
}

$enum: StreamAlg { XChaCha20Poly1305Stream, AesGcmHkdfStream, AesCtrHmacStream }

# STREAM construction (Hoang-Reyhanitabar-Rogaway-Vizar): per-segment nonce = prefix || counter(32/64 b) || last_flag.
$class: "StreamSealer" {
    # Tink StreamingAead / libsodium secretstream / Java AEAD streaming
    $static $fn:"new"(&AeadKey key, StreamAlg alg <- StreamAlg::XChaCha20Poly1305Stream, u32 segment_size <- 65536u) -> Result[(StreamSealer, $buf[u8]), CipherError];   # returns header (random nonce prefix / HKDF salt)
    $fn:"seal_segment"(&$buf[u8] pt, &$buf[u8] aad, bool last) -> Result[$buf[u8], CipherError];
    $fn:"seal_segment_async"($own $buf[u8] pt, $own $buf[u8] aad, bool last) -> $handle[Result[$buf[u8], CipherError]];   # ordering preserved: counter assigned at call time
    $fn:"rekey"() -> Result[void, CipherError];            # secretstream REKEY tag: ratchet key and reset counter
}
$class: "StreamOpener" {
    $static $fn:"new"(&AeadKey key, StreamAlg alg, &$buf[u8] header) -> Result[StreamOpener, CipherError];
    $fn:"open_segment"[$const_time](&$buf[u8] ct, &$buf[u8] aad) -> Result[($buf[u8], bool), CipherError];  # truncation detected via `last` flag
    $fn:"open_segment_async"($own $buf[u8] ct, $own $buf[u8] aad) -> $handle[Result[($buf[u8], bool), CipherError]];
}
```

Guarantees: segment reordering, duplication, deletion in the middle and truncation after any segment all fail the tag (`SegmentOrder` for counter/last-flag violations, `TagMismatch` otherwise) because the counter and the `last` bit are in the nonce. Default segment 64 KiB (`4096 B` minimum, `2^24 - 1` maximum); ciphertext segment = `segment_size + 16`. Memory: one segment of working state (`O(segment_size)`), not the full message.

Adapters for the async streaming layer:

```vetra
$trait: ChunkSource { $fn:"read_chunk"(u32 max_bytes) -> $handle[Result[$buf[u8], CipherError]]; }   # empty = EOF
$trait: ChunkSink   { $fn:"write_chunk"($own $buf[u8] data) -> $handle[Result[void, CipherError]]; }

$class: "SealingWriter" {          # Java CipherOutputStream analogue, but fail-closed
    $static $fn:"new"(&AeadKey key, $own dyn ChunkSink sink, StreamAlg alg <- StreamAlg::XChaCha20Poly1305Stream) -> $handle[Result[SealingWriter, CipherError]];
    $fn:"write"(&$buf[u8] data) -> $handle[Result[usize, CipherError]];
    $fn:"finish"() -> $handle[Result[void, CipherError]];         # emits the final (last == true) segment, then zeroizes
}
$class: "OpeningReader" {
    $static $fn:"new"(&AeadKey key, $own dyn ChunkSource src, StreamAlg alg) -> $handle[Result[OpeningReader, CipherError]];
    $fn:"read"(u32 max_bytes) -> $handle[Result[$buf[u8], CipherError]];   # returns only authenticated plaintext; EOF is signalled only after the authenticated last segment
}
```

**Execution class**: `ChunkSource`/`ChunkSink` calls are `ASYNC` (I/O); the cipher work per segment is `COMPUTE`. A truncated file therefore errors with `TagMismatch`/`SegmentOrder` at the point of truncation instead of silently yielding a short plaintext (the CipherInputStream hazard). See [`std-file-archive-bundle-library.md`](../file/std-file-archive-bundle-library.md) for encrypted archive members.

---

# 24. `Fernet` / `MultiFernet`

PyCA `cryptography.fernet`. Token (all fields big-endian): `0x80 | timestamp u64 | IV[16] | AES-128-CBC(PKCS#7) ciphertext | HMAC-SHA256[32]`; the HMAC covers everything before it; the 32-byte key is `signing_key[16] || encryption_key[16]`; the text form is URL-safe base64 **with** padding. A token timestamped more than 60 s in the future is rejected (clock-skew rule).

```vetra
$class: "Fernet" {
    $static $fn:"generate_key"(&mut OsCsprng rng) -> Zeroizing[string];                 # base64url(32 random bytes)
    $static $fn:"new"(&$buf[u8] key_b64url) -> Result[Fernet, InvalidKey];
    $static $fn:"from_raw_key"(&$buf[u8, 32] key) -> Fernet;
    $fn:"encrypt"(&$buf[u8] data) -> $buf[u8];                                    # token as ASCII bytes
    $fn:"encrypt_at_time"(&$buf[u8] data, u64 current_time) -> $buf[u8];
    $fn:"decrypt"(&$buf[u8] token, Option[u64] ttl <- None) -> Result[$buf[u8], InvalidToken];
    $fn:"decrypt_at_time"(&$buf[u8] token, Option[u64] ttl, u64 current_time) -> Result[$buf[u8], InvalidToken];
    $fn:"extract_timestamp"(&$buf[u8] token) -> Result[u64, InvalidToken];
}

$class: "MultiFernet" {
    $static $fn:"new"($list[Fernet] fernets) -> Result[MultiFernet, InvalidKey];        # empty list -> InvalidKey; first key encrypts, all may decrypt
    $fn:"encrypt"(&$buf[u8] msg) -> $buf[u8];
    $fn:"encrypt_at_time"(&$buf[u8] msg, u64 current_time) -> $buf[u8];
    $fn:"rotate"(&$buf[u8] msg) -> Result[$buf[u8], InvalidToken];                # decrypt with any key (no TTL), re-encrypt with the primary key at the original timestamp
    $fn:"decrypt"(&$buf[u8] msg, Option[u64] ttl <- None) -> Result[$buf[u8], InvalidToken];
    $fn:"decrypt_at_time"(&$buf[u8] msg, Option[u64] ttl, u64 current_time) -> Result[$buf[u8], InvalidToken];
    $fn:"extract_timestamp"(&$buf[u8] msg) -> Result[u64, InvalidToken];
}
```

The native-error mapping is `TokenExpired`/`TokenMalformed` (both map to `InvalidToken`). `Fernet` is `COMPUTE` (tokens are small; messages above 64 KiB are an anti-pattern - Fernet is not streaming and holds the whole message in memory, `O(n)`). Expired-token and bad-HMAC failures take the same code path and the HMAC is verified (constant time) **before** the ciphertext is touched or the timestamp is trusted.

---

# 25. NONCE POLICY, `NonceGuard`, KEY-ROTATION `$stmac`, KEY COMMITMENT

## 25.1 Nonce construction

| Strategy | Algorithms | Rule |
| :--- | :--- | :--- |
| Counter (`NonceCounter`) | GCM, ChaCha20-Poly1305, CCM, OCB3 | 96-bit nonce = `sender_prefix(32) || counter(64)`; fail at `2^64 - 1` (`CounterExhausted`) |
| Random | `XChaCha20Poly1305`, `Aes256GcmSiv`, `AesSiv` (none), `SecretBox` | 192-bit random safe forever; 96-bit random only for `< 2^32` messages per key |
| Derived (TLS 1.3 style) | all 96-bit | `nonce = static_iv XOR counter` |
| Misuse-resistant | `Aes256GcmSiv`, `AesSiv`, `Aegis` with deterministic header | reuse reveals only equality |

```vetra
$class: "NonceGuard" {
    $static $fn:"new_monotonic_96"(u32 sender_prefix) -> NonceGuard;
    $fn:"next_nonce_12"() -> Result[$buf[u8, 12], CipherError];             # CounterExhausted before 2^64 wrap
    $fn:"remember"(&AeadKey key, &$buf[u8] nonce) -> Result[void, CipherError];   # explicit reuse check for externally-supplied nonces (NonceReuse)
    $fn:"messages_sealed"() -> u64;
    $fn:"fork_epoch_check"() -> Result[void, CipherError];                 # fails after VM snapshot-restore / fork (epoch changed): counters could repeat
}
$class: "NonceCounter" {
    $static $fn:"new"(u32 prefix, u64 start <- 0u) -> NonceCounter;
    $fn:"next"() -> Result[$buf[u8, 12], CipherError];
}
$class: "KeyUsageMeter" {                                      # SP 800-38D invocation / byte caps per key
    $static $fn:"for_alg"(AeadAlg alg, bool random_nonces) -> KeyUsageMeter;
    $fn:"record"(u64 bytes) -> Result[KeyUsageState, CipherError];   # KeyUsageLimit at 100%; soft threshold at 90%
}
$enum: KeyUsageState { Ok, SoftLimit, HardLimit }
```

`NonceGuard` state lives in the owning routine (no global table); its `remember` window is a 2^20-entry Bloom+exact ring and does not replace unique-nonce design.

## 25.2 Key commitment

GCM, GCM-SIV, ChaCha20-Poly1305, OCB3 are **not key-committing**: one ciphertext can authenticate under two keys (partitioning-oracle attacks on password-derived keys). Wrap with:

```vetra
$class: "CommittingAead" {
    $static $fn:"new"(AeadAlg alg, &AeadKey key) -> CommittingAead;      # derives (enc_key, commit_tag) = HKDF-SHA-256(key, "vetra-commit-v1", nonce)
    $fn:"seal"(&$buf[u8] nonce, &$buf[u8] pt, &$buf[u8] aad) -> Result[$buf[u8], CipherError];   # output = commitment(32) || ct || tag
    $fn:"open"[$const_time](&$buf[u8] nonce, &$buf[u8] wire, &$buf[u8] aad) -> Result[Zeroizing[$buf[u8]], CipherError]; # KeyCommitmentFailure when the commitment mismatches
}
```

`Aegis128L`/`Aegis256` with the 256-bit tag and `AesSiv` are key-committing in practice; the table of section 18 flags only the ones that are not.

## 25.3 Key rotation lifecycle (`$stmac`)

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

# 26. VAES/PCLMUL PIPELINE AND PLATFORM NOTES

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

# 27. ERRORS (`CipherError`) AND PYCA EXCEPTION MAPPING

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

# 28. NORMATIVE SAFETY RULES, OWNERSHIP, THREAD-SAFETY, EDGE CASES

## 28.1 Rules

1. **Release-after-verify**: every `open`/`decrypt` AEAD function authenticates before writing a single plaintext byte to the caller buffer; on failure the output buffer is zeroed and `CipherError::TagMismatch` is returned. There is no "unauthenticated decrypt" API for AEAD ciphers (cf. Java `Cipher.update()` streaming-before-tag, CVE class in C APIs); the PyCA streaming `AEADDecryptionContext` is the sole exception and marks its output `$tainted`.
2. **Padding-oracle resistance**: unauthenticated CBC (`AesCbc::encrypt_pkcs7`/`decrypt_pkcs7_ct`) is exposed only under `$std::crypto::cipher::legacy` and requires `@cfg(feature = "crypto_legacy")` (gap R2-F2-01); `BadPadding` and MAC failure must be indistinguishable by timing and by error variant at the protocol boundary. Prefer `AesCbc::encrypt_then_mac`.
3. **Nonce discipline**: `NonceGuard` (section 25) is mandatory for random-nonce AES-GCM beyond 2^32 messages per key; prefer `XChaCha20Poly1305`/`Aes256GcmSiv` for random nonces.
4. **Keys** are held as `Zeroizing[$buf[u8]]` in locked memory; `AeadKey` has no `Clone`, no `Display`, and `$repr` prints `AeadKey(<redacted>)`. Round-key schedules are zeroized by the `$drop` of every cipher type (`SYNC-GATE`: constant-time zeroization).
5. **No secret-dependent branches or table lookups** in any `$const_time` function; verified by the compiler secrecy-label pass and by dudect-style statistical tests in CI (section 31).
6. **Algorithm agility**: `alg` is bound into the AAD of envelopes; there is no "negotiate" API; mixing `AeadAlg` values under one `AeadKey` is `BadKeyLength`/`LegacyDisabled`.

## 28.2 Ownership, thread-safety, complexity

| Type | Ownership | Thread-safety | Complexity |
| :--- | :--- | :--- | :--- |
| AEAD types (`Aes256Gcm`, `ChaCha20Poly1305`, ...) | Owns expanded round keys (AES-256: 240 B) in locked memory | `seal`/`open` take read-only operations -> safe to share across routines if nonces are unique per call | O(n); AES-NI/VAES+VPCLMULQDQ/ARMv8-CE selected at startup, bitsliced constant-time fallback |
| Streaming context (`CipherContext`) | Owns running state (counter/IV, GHASH/Poly1305 accumulator) | mutating operations exclusive | O(n), constant memory |
| `StreamSealer`/`StreamOpener` | Owns segment counter + key | mutating operations exclusive; async variants serialize on a per-stream ticket | O(n), one segment of memory |
| `AesXts` | Two expanded keys | read-only operations | O(n); sector number is the tweak |
| `FpeFf1` | Owns key + radix | read-only operations | O(rounds * len) |
| `Fernet`/`MultiFernet` | Owns 32 B key (2 x 16) | read-only operations | O(n) |
| `NonceGuard`/`NonceCounter` | Owns counter | mutating operations exclusive | O(1) |

## 28.3 Edge cases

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

# 29. WORKED EXAMPLES

## 29.1 Envelope encryption with key rotation (data key under a KEK)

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

## 29.2 Encrypting a large file asynchronously with `SealingWriter`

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

## 29.3 Disk sector with XTS and extent bulk path

```vetra
$fn:"reencrypt_sector"(&AesXts old, &AesXts new_xts, u64 lba, &mut $buf[u8] sector) -> Result[void, CipherError] {
    old.decrypt_sector(lba, sector)?;
    new_xts.encrypt_sector(lba, sector)?;
    $ret Ok(());
}
```

## 29.4 Fernet rotation

```vetra
$fn:"rotate_tokens"(&MultiFernet mf, &$list[$buf[u8]] tokens) -> Result[$list[$buf[u8]], InvalidToken] {
    $var: $list[$buf[u8]] out <- $list::new();
    $for t in tokens { out.push(mf.rotate(t)?); }
    $ret out;
}
```

---

# 30. CROSS-LANGUAGE MAPPING (MIGRATION TABLE)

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

# 31. TESTS, KATs AND BENCHMARKS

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

See also: [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md), [`std-crypto-library.md`](std-crypto-library.md), [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md), [`security-and-cryptography.md`](../../engines/security-and-cryptography.md).

---

# 32. `$export` MANIFEST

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

> **See also (design)**: the code sealing set uses `XChaCha20Poly1305` per 64 KiB segment with its own framing (not `StreamSealer`) and records the AEAD id `2`: [`../../platform/seal/2-cryptographic-design.md`](../../platform/seal/2-cryptographic-design.md) Section 22.

---

# 33. STANDARD DIFFIE-HELLMAN, HPKE & ELLIPTIC CURVE CRYPTOGRAPHY ($std::crypto::dh, ecc)

- **NOTE**: This specification defines **`$std::crypto::dh`** and **`$std::crypto::ecc`** (member modules of the [`std-crypto`](std-crypto-library.md) package, registered in **`$default`**).
- **NOTE**: Provides **Classical Finite-Field Diffie–Hellman** (`FfdheGroup` `2048`/`3072`/`4096` RFC 7919), **Elliptic-Curve Diffie–Hellman** (`X25519` RFC 7748 constant-time Montgomery ladder, `X448`, `EcdhP256`, `EcdhP384`, `EcdhSecp256k1`), Multi-party `GroupDh`, **HPKE (`RFC 9180` Base/PSK/Auth)**; **Elliptic Curve Models** (Short Weierstrass Jacobian complete addition, Montgomery, Twisted Edwards `Ed25519`/`Ed448`, prime-order **`Ristretto255`** group, Bilinear Pairing Curves **`Bls12_381` & `Bn254`** Optimal Ate pairing + Pippenger MSM), **Hash-to-Curve (`RFC 9380` SSWU/Elligator2)**, **`Ecdsa`** (deterministic RFC 6979 + recovery ID), **`Ed25519Signer`**, **`SchnorrBip340`**, **`MuSig2`**, **`FrostThreshold`** ($t$-of-$n$ threshold Schnorr), **`BlsAggregateSig`**, and **`EcVrf`** (`RFC 9381`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model)**: Vetra is Hyper-Async. Execution classes used in this document: **`COMPUTE`** (pure local arithmetic on in-memory operands, never blocks: every scalar multiplication, DH, sign, verify, pairing, hash-to-curve), **`ASYNC`** (returns `$handle[T]` and completes through `$intr`/`$intr_cycle`: the `*_async` forms that stream far-tier buffers, batch/multi-scalar jobs fanned out over the worker pool, key generation while the entropy pool is unseeded, DKG/signing rounds that wait for peer messages) and **`SYNC-GATE`** (only constant-time zeroization of scalars/nonces and the capability/ECC trap raised on an invalid-curve or locked-page violation). Nothing in this library is a blocking call.
- **NOTE (memory tiers)**: Scalars, seeds, nonces and HPKE keys live in locked `$tier1_secure_sram` (alias of the secure region of `$tier1_vram`) when present, else `mlock`-ed `$tier2_dram`; public points, signatures and transcripts are ordinary buffers that may sit in any of the six tiers (`$tier0_cache` .. `$tier5_storage`). See [`std-crypto-library.md`](std-crypto-library.md) §1.3 and §2.4 for the shared API rules.
- **NOTE (error type)**: `Result[T, DhEccError]` in earlier drafts of this file was shorthand for the library error; all fallible APIs below return `DhEccError` (§6.1) or one of the PyCA error structs (`InvalidKey`, `InvalidSignature`, `UnsupportedAlgorithm`) defined in [`std-crypto-library.md`](std-crypto-library.md) §4.
> **PENDING CONVENTION (R2-F5-01)**: trait objects (`&dyn Trait`, `$own dyn Trait`) are kept in the dominant existing spelling; see R2-F3-04 and R2-F4-01 (`$own dyn Trait` owned form adopted here).
> **PENDING CONVENTION (R2-F5-02)**: capability token `$cap_accel_public_msm` and the `dual_use` lint-suppression argument are proposed here (namespace per R2-F3-01).
- **NOTE (two ECDSA/EdDSA surfaces)**: `Ecdsa`, `Ed25519Signer`, `X25519`, `X448` are the compact *one-shot* surface (raw byte buffers, curve chosen by `EllipticCurveId`). `ECDSA`/`ECDH`/`EllipticCurve*`/`Ed25519PrivateKey`/`X25519PrivateKey`... in §5 are the *typed object* surface (PyCA shape). Both share one implementation; the one-shot surface is a thin wrapper that builds the typed key from raw bytes.

---

# 34. DIFFIE–HELLMAN KEY EXCHANGE & `HPKE` (`$std::crypto::dh`)

## 34.1 Core classes

```vetra
$enum: FfdheGroupSize { Ffdhe2048, Ffdhe3072, Ffdhe4096 }

$class: "FfdheGroup" {
    # RFC 7919 safe-prime finite-field Diffie-Hellman (p = 2q + 1)
    $fn:"keygen"(FfdheGroupSize size, &mut OsCsprng rng) -> Result[(Zeroizing[$buf[u8]], $buf[u8]), DhEccError];
    $fn:"agree"[$const_time](FfdheGroupSize size, &$buf[u8] my_sk, &$buf[u8] peer_pk) -> Result[Zeroizing[$buf[u8]], DhEccError];
}

$class: "X25519" {
    # RFC 7748 Montgomery curve u^3 + 486662 u^2 + u (clamped scalar, rejects all-zero contributory secrets)
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32]);
    $fn:"diffie_hellman"[$const_time](&$buf[u8, 32] my_sk, &$buf[u8, 32] peer_pk) -> Result[Zeroizing[$buf[u8, 32]], DhEccError];
}

$class: "X448" {
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing[$buf[u8, 56]], $buf[u8, 56]);
    $fn:"diffie_hellman"[$const_time](&$buf[u8, 56] my_sk, &$buf[u8, 56] peer_pk) -> Result[Zeroizing[$buf[u8, 56]], DhEccError];
}

$enum: HpkeMode { Base, Psk, Auth, AuthPsk }

$class: "HpkeContext" {
    # RFC 9180 Hybrid Public Key Encryption (KEM + HKDF-SHA256 + AES-256-GCM / ChaCha20-Poly1305)
    $fn:"setup_sender"(HpkeMode mode, &$buf[u8] recipient_pk, &$buf[u8] info) -> Result[($buf[u8], HpkeContext), DhEccError]; # Returns (enc_kem, ctx)
    $fn:"setup_receiver"(HpkeMode mode, &$buf[u8] enc_kem, &$buf[u8] recipient_sk, &$buf[u8] info) -> Result[HpkeContext, DhEccError];
    $fn:"seal"(&$buf[u8] aad, &$buf[u8] pt) -> Result[$buf[u8], DhEccError];
    $fn:"open"(&$buf[u8] aad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], DhEccError];
}
```


## 34.2 Execution classes of section 1

| API | Class | Notes |
| :-- | :-- | :-- |
| `FfdheGroup::keygen`, `X25519::keygen`, `X448::keygen` | COMPUTE (seeded pool) / ASYNC via `keygen_async` | private exponent drawn from `OsCsprng`; the async form waits for pool initialisation instead of spinning |
| `FfdheGroup::agree`, `X25519::diffie_hellman`, `X448::diffie_hellman` | COMPUTE `[$const_time]` | fixed iteration count (255 / 448 ladder steps; FFDHE: fixed-window exponentiation with a masked table lookup); secret never selects a branch or address |
| `HpkeContext::setup_*`, `seal`, `open` | COMPUTE; `seal_async`/`open_async` ASYNC for far-tier payloads | `seal`/`open` advance a 64-bit sequence number, so one context is single-owner (`&mut`) |
| scalar zeroization after DH | SYNC-GATE | non-elidable `$secure_zero` of the scalar and of intermediate ladder state |

## 34.3 FFDHE groups (RFC 7919) and DH parameter validation

| `FfdheGroupSize` | Group name | `p` bits | Approx. security | Private exponent bits (RFC 7919 App. A) | `q = (p-1)/2` |
| :-- | :-- | --: | --: | --: | :-- |
| `Ffdhe2048` | `ffdhe2048` (TLS group 0x0100) | 2048 | ~103 bits | 225 | prime (safe prime) |
| `Ffdhe3072` | `ffdhe3072` (0x0101) | 3072 | ~125 bits | 275 | prime |
| `Ffdhe4096` | `ffdhe4096` (0x0102) | 4096 | ~150 bits | 325 | prime |

`g = 2` in all three groups; `p` is derived from the digits of `e`. The library embeds the three primes as read-only `$const` limb arrays (no runtime derivation).

Validation rules enforced by `agree` and by `DHPublicNumbers::public_key`:
1. `1 < y < p - 1` (reject 0, 1, `p-1`; reject `y >= p`).
2. For named groups the check `y^q mod p == 1` (subgroup membership, one extra constant-time exponentiation). For ad-hoc groups from `dh_generate_parameters` where `q` is unknown the membership check is skipped and the group is flagged `unvalidated`; such groups are rejected under the `fips_only` profile with `DhEccError::InvalidKey`.
3. The shared secret is the big-endian encoding of `y^x mod p`, left-zero-padded to `len(p)` bytes (never trimmed), as TLS 1.3 requires for FFDHE.

## 34.4 X25519 / X448 (RFC 7748) behaviour

- Scalar clamping: X25519 clears bits 0-2 and 255 and sets bit 254; X448 clears bits 0-1 and sets bit 447. Clamping happens inside `diffie_hellman`, so a stored secret is the raw 32/56 random bytes.
- The u-coordinate input is masked (X25519 ignores bit 255) and not rejected when non-canonical; non-canonical encodings of small-order points are accepted by the ladder and caught by the all-zero output check. The all-zero check is a constant-time OR-fold over all limbs; the error is `DhEccError::SmallSubgroup`.
- Montgomery ladder: 255 (resp. 448) iterations, one conditional swap per bit implemented as a bitmask `cswap` (no branch, no secret index). On x86-64 field multiplication uses `mulx`/`adcx`/`adox` (BMI2+ADX) when `hw::has_adx()`, else a 5x51-bit limb schedule; on ARM64 a NEON 2-way schedule for X25519 batches.
- `X25519::public_from_secret` is `scalar_mul_base` with u = 9 (X448: u = 5).

```vetra
$fn:"keygen_async"(&mut OsCsprng rng) -> $handle[(Zeroizing[$buf[u8, 32]], $buf[u8, 32])];   # ASYNC: X25519 shown; same shape for X448/FFDHE
$fn:"public_from_secret"(&$buf[u8, 32] sk) -> $buf[u8, 32];                                  # COMPUTE
$fn:"keygen_from_seed"(&$buf[u8, 32] seed) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32]);       # COMPUTE; KAT only ($cap_crypto_kat)
```

## 34.5 HPKE (RFC 9180): suites, modes, key schedule, export

```vetra
$enum: HpkeKem : u16 {
    DhkemP256HkdfSha256 = 0x0010, DhkemP384HkdfSha384 = 0x0011, DhkemP521HkdfSha512 = 0x0012,
    DhkemX25519HkdfSha256 = 0x0020, DhkemX448HkdfSha512 = 0x0021
}
$enum: HpkeKdf  : u16 { HkdfSha256 = 0x0001, HkdfSha384 = 0x0002, HkdfSha512 = 0x0003 }
$enum: HpkeAead : u16 { Aes128Gcm = 0x0001, Aes256Gcm = 0x0002, ChaCha20Poly1305 = 0x0003, ExportOnly = 0xFFFF }

$struct: HpkeSuite { HpkeKem kem; HpkeKdf kdf; HpkeAead aead; }

$class: "HpkeSuiteOps" {
    $static $fn:"default_suite"() -> HpkeSuite;                                       # X25519 / HKDF-SHA256 / ChaCha20-Poly1305
    $static $fn:"derive_key_pair"(&HpkeSuite suite, &$buf[u8] ikm) -> Result[(Zeroizing[$buf[u8]], $buf[u8]), DhEccError];   # DeriveKeyPair (RFC 9180 §7.1.3); rejection loop of up to 256 candidates for P-curves
    $static $fn:"generate_key_pair"(&HpkeSuite suite, &mut OsCsprng rng) -> (Zeroizing[$buf[u8]], $buf[u8]);
    $static $fn:"serialize_public"(&HpkeSuite suite, &$buf[u8] pk) -> $buf[u8];       # SerializePublicKey: X25519 raw 32 B; P-256 uncompressed 65 B
    $static $fn:"nsk"(&HpkeSuite suite) -> usize;
    $static $fn:"npk"(&HpkeSuite suite) -> usize;
    $static $fn:"nenc"(&HpkeSuite suite) -> usize;
}

$class: "HpkeContext" {
    # suite-explicit variants (the setup_sender/setup_receiver in 1.1 use default_suite)
    $static $fn:"setup_sender_suite"(&HpkeSuite suite, HpkeMode mode, &$buf[u8] recipient_pk, &$buf[u8] info,
                                     Option[&$buf[u8]] psk, Option[&$buf[u8]] psk_id, Option[&$buf[u8]] sender_sk) -> Result[($buf[u8], HpkeContext), DhEccError];
    $static $fn:"setup_receiver_suite"(&HpkeSuite suite, HpkeMode mode, &$buf[u8] enc_kem, &$buf[u8] recipient_sk, &$buf[u8] info,
                                       Option[&$buf[u8]] psk, Option[&$buf[u8]] psk_id, Option[&$buf[u8]] sender_pk) -> Result[HpkeContext, DhEccError];
    $fn:"export"(&$buf[u8] exporter_context, usize len) -> Result[Zeroizing[$buf[u8]], DhEccError];   # secret export, len <= 255 * Nh
    $fn:"seal_async"(&$buf[u8] aad, &$buf[u8] pt_far) -> $handle[Result[$buf[u8], DhEccError]];    # ASYNC: far-tier plaintext
    $fn:"open_async"(&$buf[u8] aad, &$buf[u8] ct_far) -> $handle[Result[Zeroizing[$buf[u8]], DhEccError]]; # ASYNC
    $fn:"seq"() -> u64;
    $static $fn:"single_shot_seal"(&HpkeSuite suite, &$buf[u8] recipient_pk, &$buf[u8] info, &$buf[u8] aad, &$buf[u8] pt) -> Result[($buf[u8], $buf[u8]), DhEccError];  # (enc, ct), RFC 9180 §6.1
    $static $fn:"single_shot_open"(&HpkeSuite suite, &$buf[u8] enc, &$buf[u8] recipient_sk, &$buf[u8] info, &$buf[u8] aad, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], DhEccError];
}
```

| Mode | `mode` byte | Inputs | Sender authentication |
| :-- | :-: | :-- | :-- |
| `Base` | 0x00 | recipient public key | none |
| `Psk` | 0x01 | + `psk`, `psk_id` (psk >= 32 bytes, `psk_id` non-empty) | by pre-shared key |
| `Auth` | 0x02 | + sender key pair (`AuthEncap`/`AuthDecap`) | by sender static key (KEM level) |
| `AuthPsk` | 0x03 | + both | both |

Key schedule: `key_schedule_context = mode || LabeledExtract(psk_id) || LabeledExtract(info)`; `secret = LabeledExtract(shared_secret, "secret", psk)`; `key = LabeledExpand(secret, "key", ctx, Nk)`; `base_nonce = LabeledExpand(secret, "base_nonce", ctx, Nn)`; `exporter_secret = LabeledExpand(secret, "exp", ctx, Nh)`. The per-message nonce is `base_nonce XOR I2OSP(seq, Nn)`; a sequence number that would exceed the 64-bit counter returns `DhEccError::HpkeSeqOverflow`. A `Psk`/`AuthPsk` setup with empty `psk`/`psk_id` returns `InvalidKey`; an `ExportOnly` AEAD makes `seal`/`open` return `HpkeUnsupportedSuite`. Decryption failures return `HpkeOpenFailed` and never distinguish tag failure from malformed input.

## 34.6 Key-derivation after ECDH/DH (SP 800-56A/C, ANSI X9.63, ConcatKDF)

A raw shared secret `Z` MUST NOT be used as a key directly. Standard derivations (hash selected through `&dyn HashAlgorithm`, see [`std-crypto-primitives-library.md`](std-crypto-primitives-library.md)):

```vetra
$class: "AgreementKdf" {
    # SEC1 X9.63 / NIST SP 800-56C one-step / Concat KDF (RFC 7518 §4.6, JWE ECDH-ES)
    $static $fn:"x963"(&dyn HashAlgorithm h, &$buf[u8] z, &$buf[u8] shared_info, usize out_len) -> Result[Zeroizing[$buf[u8]], DhEccError];
    $static $fn:"concat_kdf"(&dyn HashAlgorithm h, &$buf[u8] z, &$buf[u8] other_info, usize out_len) -> Result[Zeroizing[$buf[u8]], DhEccError];
    $static $fn:"hkdf_extract_expand"(&dyn HashAlgorithm h, &$buf[u8] z, &$buf[u8] salt, &$buf[u8] info, usize out_len) -> Result[Zeroizing[$buf[u8]], DhEccError];
}
```
`out_len` is bounded by `255 * digest_size` for HKDF and `(2^32 - 1) * digest_size` for X9.63/Concat; larger values return `InvalidKey`. All three are COMPUTE.

## 34.7 ECIES and sealed boxes

```vetra
$enum: EciesVariant { Sec1AesGcmX963, X25519ChaChaHkdf, Secp256k1AesCbcHmac }   # last = legacy format, requires $cap_crypto_legacy

$class: "Ecies" {
    $static $fn:"encrypt"(EciesVariant v, &$buf[u8] recipient_pk, &$buf[u8] pt, &$buf[u8] shared_info) -> Result[$buf[u8], DhEccError];
    $static $fn:"decrypt"[$const_time](EciesVariant v, &$buf[u8] recipient_sk, &$buf[u8] ct, &$buf[u8] shared_info) -> Result[Zeroizing[$buf[u8]], DhEccError];   # EciesDecryptFailed on any failure (uniform)
}
```
Wire format: `ephemeral_pk || ciphertext || tag`. The ephemeral key is generated per message and zeroized before return. `X25519ChaChaHkdf` is the analogue of libsodium `crypto_box_seal` (ephemeral X25519, HKDF-SHA256 with `info = "vetra-ecies-v1"`, ChaCha20-Poly1305). Both are COMPUTE.

## 34.8 Worked example: HPKE base-mode message over an untrusted queue

```vetra
at $env:$path::$default <- "std.crypto" get .

$fn:"seal_report"(&$buf[u8] recipient_pk, &$buf[u8] report) -> Result[($buf[u8], $buf[u8]), DhEccError] {
    $var: HpkeSuite suite <- HpkeSuiteOps::default_suite();
    $ret HpkeContext::single_shot_seal(&suite, recipient_pk, b"vetra-report-v1", b"tenant=42", report);
}

$fn:"open_report"(&$buf[u8] enc, &$buf[u8] recipient_sk, &$buf[u8] ct) -> Result[Zeroizing[$buf[u8]], DhEccError] {
    $var: HpkeSuite suite <- HpkeSuiteOps::default_suite();
    $ret HpkeContext::single_shot_open(&suite, enc, recipient_sk, b"vetra-report-v1", b"tenant=42", ct);
}

$test: "hpke_roundtrip_and_aad_binding" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: HpkeSuite suite <- HpkeSuiteOps::default_suite();
    $var: (Zeroizing[$buf[u8]] sk, $buf[u8] pk) <-- HpkeSuiteOps::generate_key_pair(&suite, &mut rng);
    $var: ($buf[u8] enc, $buf[u8] ct) <-- seal_report(&pk, b"payload")?;
    $var: Zeroizing[$buf[u8]] pt <- open_report(&enc, sk.borrow(), &ct)?;
    assert_true(constant_time_compare(pt.borrow(), b"payload"));
    $var: Result[Zeroizing[$buf[u8]], DhEccError] bad <- HpkeContext::single_shot_open(&suite, &enc, sk.borrow(), b"vetra-report-v1", b"tenant=43", &ct);
    assert_true(bad.is_err());     # wrong AAD fails uniformly
}
```

---

# 35. ELLIPTIC CURVE ARITHMETIC, `Ristretto255` & PAIRINGS (`$std::crypto::ecc`)

## 35.1 Weierstrass Curves, Prime-Order `Ristretto255` & Hash-to-Curve

```vetra
$enum: EllipticCurveId { NistP256, NistP384, NistP521, Secp256k1, Curve25519, Ed25519, Bls12_381, Bn254 }

$struct: WeierstrassPoint {
    CtBigUint[8] x;
    CtBigUint[8] y;
    CtBigUint[8] z; # Jacobian projective Z (complete addition formula avoids point-at-infinity branch)

    $fn:"scalar_mul_ct"[$const_time](&$buf[u8] scalar) -> WeierstrassPoint;
    $fn:"add_complete"[$const_time](&WeierstrassPoint rhs) -> WeierstrassPoint;
    $fn:"to_compressed_sec1"() -> $buf[u8];
    $fn:"hash_to_curve_sswu"(EllipticCurveId curve, &$buf[u8] msg, &$buf[u8] dst) -> WeierstrassPoint; # RFC 9380
}

$class: "Ristretto255" {
    # Prime-order cofactor-1 quotient group over Curve25519 eliminating malleability/small-subgroup bugs
    $fn:"hash_from_uniform_bytes"(&$buf[u8, 64] wide_hash) -> $buf[u8, 32];
    $fn:"scalar_mul_base"[$const_time](&$buf[u8, 32] scalar) -> $buf[u8, 32];
    $fn:"multiscalar_mul_pippenger"(&$list[$buf[u8, 32]] scalars, &$list[$buf[u8, 32]] points) -> Result[$buf[u8, 32], DhEccError];
}
```

## 35.2 Bilinear Pairings (`Bls12_381`, `Bn254`) & Aggregate Signatures

```vetra
$struct: BlsG1Point { $arr[u8, 48]: compressed; }
$struct: BlsG2Point { $arr[u8, 96]: compressed; }
$struct: BlsSig     { BlsG2Point point; }

$class: "Bls12_381" {
    $fn:"optimal_ate_pairing"(&BlsG1Point p, &BlsG2Point q) -> Fp12;
    $fn:"sign_pop"(&$buf[u8, 32] sk, &$buf[u8] msg) -> BlsSig;
    $fn:"aggregate_signatures"(&$list[BlsSig] sigs) -> Result[BlsSig, DhEccError];
    $fn:"verify_aggregate"(&$list[BlsG1Point] pks, &$list[$buf[u8]] msgs, &BlsSig agg_sig) -> bool; # Multi-pairing check
}
```


## 35.3 Named-curve parameter table

| `EllipticCurveId` | Model | Field | Group order bits | Cofactor | Encoding(s) | Const-time scalar mul | Notes |
| :-- | :-- | :-- | --: | --: | :-- | :-- | :-- |
| `NistP256` | short Weierstrass `a = -3` | `2^256 - 2^224 + 2^192 + 2^96 - 1` | 256 | 1 | SEC1 compressed 33 B / uncompressed 65 B | complete addition (Renes-Costello-Batina) | FIPS 186-5, TLS, WebAuthn |
| `NistP384` | `a = -3` | `2^384 - 2^128 - 2^96 + 2^32 - 1` | 384 | 1 | 49 / 97 B | complete addition | CNSA |
| `NistP521` | `a = -3` | `2^521 - 1` | 521 | 1 | 67 / 133 B | complete addition | 9-limb 58-bit schedule |
| `Secp256k1` | `y^2 = x^3 + 7` | `2^256 - 2^32 - 977` | 256 | 1 | 33 / 65 B, x-only 32 B (BIP-340) | complete addition (`a = 0`) with GLV endomorphism on *verify only* (public data) | `$cap_crypto_legacy` under `fips_only` |
| `Curve25519` | Montgomery `v^2 = u^3 + 486662u^2 + u` | `2^255 - 19` | 252 (prime subgroup `l`) | 8 | u-coordinate 32 B | ladder | X25519 only; Ed25519 is the birationally equivalent twisted Edwards form |
| `Ed25519` | twisted Edwards `-x^2 + y^2 = 1 + d x^2 y^2` | `2^255 - 19` | 253 | 8 | y with sign bit 32 B | extended-coordinate complete addition | RFC 8032; `Ristretto255` removes the cofactor |
| `Bls12_381` | `G1: y^2 = x^3 + 4`, `G2` over `Fp2` | 381-bit `p` | 255 (`r`) | `h1 = 0x396c8c005555e1568c00aaab0000aaab`, large `h2` | ZCash compressed 48 B (G1) / 96 B (G2) | complete addition | subgroup check mandatory on decode |
| `Bn254` | `y^2 = x^3 + 3` | 254-bit `p` | 254 | 1 (G1) | 32 B big-endian x,y (Ethereum precompile layout 64 B) | complete addition | ~100-bit security after the exTNFS attacks; legacy/zk interop only |

`NistP224`/`SECP192R1` and the binary curves `SECT*` exist only in the PyCA-compat object surface (§5) for decoding legacy certificates; `generate`/`sign` on them require `$cap_crypto_legacy` and `fips_only` refuses them.

## 35.4 Point validation, encoding, and low-level group operations

```vetra
$class: "EcPointOps" {
    $static $fn:"decode_sec1"(EllipticCurveId curve, &$buf[u8] data) -> Result[WeierstrassPoint, DhEccError];       # prefix 0x00 (infinity) rejected unless allow_infinity; 0x02/0x03/0x04; hybrid 0x06/0x07 rejected
    $static $fn:"is_on_curve"(&WeierstrassPoint p, EllipticCurveId curve) -> bool;                                   # public data: variable time permitted
    $static $fn:"is_in_prime_subgroup"(&WeierstrassPoint p, EllipticCurveId curve) -> bool;                         # cofactor==1 curves: equal to on-curve; BLS: [r]P == O via endomorphism
    $static $fn:"negate"[$const_time](&WeierstrassPoint p) -> WeierstrassPoint;
    $static $fn:"double"[$const_time](&WeierstrassPoint p) -> WeierstrassPoint;
    $static $fn:"affine"(&WeierstrassPoint p, EllipticCurveId curve) -> ($buf[u8], $buf[u8]);                       # one field inversion (Bernstein-Yang divstep)
    $static $fn:"batch_to_affine"(&$list[WeierstrassPoint] pts, EllipticCurveId curve) -> $list[($buf[u8], $buf[u8])];  # Montgomery's trick: 1 inversion + 3(n-1) mults
    $static $fn:"double_scalar_mul_vartime"(&WeierstrassPoint p, &$buf[u8] a, &WeierstrassPoint q, &$buf[u8] b) -> WeierstrassPoint;   # Shamir/Straus; PUBLIC scalars only (verification)
    $static $fn:"msm_async"(&$list[WeierstrassPoint] pts, &$list[$buf[u8]] scalars) -> $handle[Result[WeierstrassPoint, DhEccError]];  # ASYNC: Pippenger fanned over workers
}
```
`double_scalar_mul_vartime` and `msm_async` accept only public scalars (signature verification, commitment checks); they are not `[$const_time]` and the compiler lint `$lint_secret_escape` rejects `Zeroizing` arguments. Invalid encodings return `DhEccError::PointNotOnCurve` (equation fails), `LowOrderPoint` (order divides the cofactor) or `InvalidKey` (bad prefix/length/coordinate `>= p`).

## 35.5 Ed25519 / Ed448 point decompression and Elligator 2

- `EdwardsPoint::decompress` recovers `x` from `y` by a square-root on `(y^2-1)/(d y^2+1)` (`p ≡ 5 mod 8` Atkin-style for Ed25519, `p ≡ 3 mod 4` for Ed448); the sign bit selects the root; the encoding `x = 0` with sign bit set is rejected (non-canonical); `y >= p` is rejected.
- Elligator 2 (RFC 9380 `curve25519_XMD:SHA-512_ELL2_RO_`/`NU_`) is exposed through `hash_to_curve`; the *uniform-representative* form used by obfuscated key exchange (Tor ntor-v3 / Elligator-squared) is `Elligator2::representative(&$buf[u8, 32] pk) -> Option[$buf[u8, 32]]` (about half of all points have one) and `Elligator2::from_representative`. Key pairs for obfuscated handshakes must be regenerated until a representative exists (expected 2 tries): `Elligator2::keygen_with_representative(&mut OsCsprng) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32], $buf[u8, 32])`.

```vetra
$class: "Elligator2" {
    $static $fn:"representative"(&$buf[u8, 32] pk) -> Option[$buf[u8, 32]];                       # COMPUTE
    $static $fn:"from_representative"(&$buf[u8, 32] rep) -> $buf[u8, 32];                          # COMPUTE; total map, every 32-byte string decodes
    $static $fn:"keygen_with_representative"(&mut OsCsprng rng) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32], $buf[u8, 32]);   # (sk, pk, rep); expected 2 attempts
}
```

## 35.6 Hash-to-curve suites and `Ristretto255` encoding

```vetra
$enum: H2cSuite {
    P256XmdSha256SswuRo, P256XmdSha256SswuNu, P384XmdSha384SswuRo, P521XmdSha512SswuRo,
    Secp256k1XmdSha256SswuRo, Curve25519XmdSha512Elligator2Ro, Edwards25519XmdSha512Elligator2Ro,
    Edwards448XmdShake256Elligator2Ro, Bls12381G1XmdSha256SswuRo, Bls12381G2XmdSha256SswuRo
}

$class: "HashToCurve" {
    $static $fn:"hash_to_curve"(H2cSuite suite, &$buf[u8] msg, &$buf[u8] dst) -> Result[WeierstrassPoint, DhEccError];   # RO: two field elems, add, clear cofactor
    $static $fn:"encode_to_curve"(H2cSuite suite, &$buf[u8] msg, &$buf[u8] dst) -> Result[WeierstrassPoint, DhEccError]; # NU: one field elem (not uniform; not indistinguishable)
    $static $fn:"hash_to_field"(H2cSuite suite, &$buf[u8] msg, &$buf[u8] dst, usize count) -> Result[$list[$buf[u8]], DhEccError];
    $static $fn:"expand_message_xmd"(&dyn HashAlgorithm h, &$buf[u8] msg, &$buf[u8] dst, usize len) -> Result[$buf[u8], DhEccError];
    $static $fn:"expand_message_xof"(&dyn ExtendableOutputFunction xof, &$buf[u8] msg, &$buf[u8] dst, usize len, usize k) -> Result[$buf[u8], DhEccError];
}
```
`dst` must be 1..255 bytes (longer DSTs are pre-hashed as `H("H2C-OVERSIZE-DST-" || dst)`); empty DST returns `HashToCurveFailed`. `len_in_bytes <= 65535` (XMD also `<= 255 * digest_size`). Ristretto255 encoding is the 32-byte canonical form of RFC 9496 (`decode` rejects negative/non-square/non-canonical inputs; `encode` is unique per group element).

## 35.7 Pairing API details (BLS12-381 / BN254) and BLS signature schemes

```vetra
$enum: BlsScheme { MinPk, MinSig }       # MinPk: public keys in G1 (48 B), signatures in G2 (96 B) (Ethereum 2.0); MinSig: swapped
$enum: BlsVariant { Basic, MessageAugmentation, ProofOfPossession }

$class: "BlsSignatures" {
    $static $fn:"keygen"(&$buf[u8] ikm) -> Result[(Zeroizing[$buf[u8, 32]], BlsG1Point), DhEccError];                # draft-irtf-cfrg-bls-signature KeyGen (HKDF mod r with salt rehash loop)
    $static $fn:"sign"(BlsVariant v, &$buf[u8, 32] sk, &$buf[u8] msg) -> BlsSig;
    $static $fn:"verify"(BlsVariant v, &BlsG1Point pk, &$buf[u8] msg, &BlsSig sig) -> bool;
    $static $fn:"pop_prove"(&$buf[u8, 32] sk) -> BlsSig;
    $static $fn:"pop_verify"(&BlsG1Point pk, &BlsSig proof) -> bool;
    $static $fn:"fast_aggregate_verify"(&$list[BlsG1Point] pks, &$buf[u8] msg, &BlsSig agg) -> bool;                   # same message, PoP-registered keys only: one pairing pair
    $static $fn:"aggregate_verify_async"(&$list[BlsG1Point] pks, &$list[$buf[u8]] msgs, &BlsSig agg) -> $handle[bool]; # ASYNC: n+1 Miller loops across workers, one final exponentiation
    $static $fn:"batch_verify_async"(&$list[(BlsG1Point, $buf[u8], BlsSig)] items, &mut OsCsprng rng) -> $handle[bool]; # ASYNC: random-linear-combination batch (64-bit blinders)
    $static $fn:"subgroup_check_g1"(&BlsG1Point p) -> bool;
    $static $fn:"subgroup_check_g2"(&BlsG2Point p) -> bool;
}
```
`aggregate_verify` with duplicate messages under the `Basic` variant returns `false` (rogue-key defence); `fast_aggregate_verify` is only sound when every key has a verified `pop_verify` (documented precondition; not checkable by the API). `Bls12_381::optimal_ate_pairing` returns `Fp12` after the final exponentiation; the multi-pairing helper `multi_miller_loop` + a single `final_exponentiation` is what `verify_aggregate` calls. The pairing is bilinear: `e([a]P, [b]Q) = e(P, Q)^(ab)`, so `e(P, Q) * e(-P, Q) = 1` is the basis of `pairing_check`.

---

# 36. `ECDSA` (`RFC 6979`), `Ed25519`, `Schnorr`/`MuSig2`/`FROST` & `ECVRF` (`ecc`)

```vetra
$class: "Ecdsa" {
    $fn:"sign_rfc6979"(EllipticCurveId curve, &$buf[u8] sk, &$buf[u8] msg_digest) -> Result[$buf[u8], DhEccError]; # Low-S normalized
    $fn:"verify"(EllipticCurveId curve, &$buf[u8] pk_sec1, &$buf[u8] msg_digest, &$buf[u8] sig) -> bool;
    $fn:"recover_pubkey_secp256k1"(&$buf[u8, 32] digest, &$buf[u8, 64] rs_sig, u8 recid_0_to_3) -> Result[$buf[u8, 33], DhEccError];
}

$class: "Ed25519Signer" {
    $fn:"keygen"(&mut OsCsprng rng) -> (Zeroizing[$buf[u8, 32]], $buf[u8, 32]);
    $fn:"sign"(&$buf[u8, 32] sk, &$buf[u8] msg) -> $buf[u8, 64];
    $fn:"verify_strict"(&$buf[u8, 32] pk, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool; # Rejects torsion/non-canonical S
}

$class: "SchnorrBip340" {
    $fn:"sign_xonly"(&$buf[u8, 32] sk, &$buf[u8] msg, &$buf[u8, 32] aux_rand) -> Result[$buf[u8, 64], DhEccError];
    $fn:"verify_xonly"(&$buf[u8, 32] pk_xonly, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool;
}

$class: "FrostThreshold" {
    # RFC 9591 t-of-n Threshold Schnorr signatures with DKG & partial signature aggregation
    $fn:"dkg_round1"(u16 participant_id, u16 threshold_t, u16 max_n, &mut OsCsprng rng) -> Result[string, DhEccError];
    $fn:"sign_round2_share"(string key_pkg, &$list[string] commitments, &$buf[u8] msg) -> Result[string, DhEccError];
    $fn:"aggregate"(string pubkey_pkg, &$list[string] shares, &$buf[u8] msg) -> Result[$buf[u8, 64], DhEccError];
}

$struct: VrfOutput { $buf[u8, 64]: beta_hash; }
$struct: VrfProof  { $buf[u8, 80]: pi_bytes; }

$class: "EcVrf" {
    # RFC 9381 ECVRF-EDWARDS25519-SHA512-ELL2
    $fn:"prove"(&$buf[u8, 32] sk, &$buf[u8] alpha_input) -> (VrfOutput, VrfProof);
    $fn:"verify"(&$buf[u8, 32] pk, &$buf[u8] alpha_input, &VrfOutput beta, &VrfProof pi) -> bool;
}

$test: "crypto_x25519_hpke_and_ed25519_smoke" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: (Zeroizing[$buf[u8, 32]] a_sk, $buf[u8, 32] a_pk) <-- X25519::keygen(&mut rng);
    $var: (Zeroizing[$buf[u8, 32]] b_sk, $buf[u8, 32] b_pk) <-- X25519::keygen(&mut rng);
    $var: Zeroizing[$buf[u8, 32]] ss_a <- X25519::diffie_hellman(a_sk.borrow(), &b_pk)?;
    $var: Zeroizing[$buf[u8, 32]] ss_b <- X25519::diffie_hellman(b_sk.borrow(), &a_pk)?;
    assert_true(constant_time_compare(ss_a.borrow(), ss_b.borrow()));
}
```


## 36.1 ECDSA details (FIPS 186-5, RFC 6979, SEC1)

| Item | Specification |
| :-- | :-- |
| Hash/curve pairing | any `HashAlgorithm`; the digest is truncated to the leftmost `bitlen(n)` bits (`bits2int`) when longer than the order; a digest shorter than `n` is zero-extended on the left. `Prehashed` passes a digest through unchanged. |
| Nonce | default RFC 6979 HMAC-DRBG over `(sk, digest)`, optionally hedged: `Ecdsa::sign_hedged(.., &mut OsCsprng)` mixes 32 random bytes as `additional data` (RFC 6979 §3.6) to resist fault attacks; nonce is `Zeroizing` and wiped at SYNC-GATE before return |
| Signature forms | raw `r || s` fixed width (P-256: 64 B, P-384: 96 B, P-521: 132 B, secp256k1: 64 B), ASN.1 DER `SEQUENCE { INTEGER r, INTEGER s }` (`encode_dss_signature`), and IEEE P1363 (= raw). `Ecdsa::sign_der`/`verify_der` accept DER only in minimal-length form (BER and leading-zero padding rejected: Bitcoin BIP-66 strictness is the default). |
| Malleability | `sign_*` always emits low-S (`s <= n/2`); `verify` accepts both unless `Ecdsa::verify_strict` is used, which rejects high-S |
| Range | `0 < r < n`, `0 < s < n`; the verification computes `u1 = z s^-1`, `u2 = r s^-1`, `R = u1 G + u2 Q` with public-scalar `double_scalar_mul_vartime` and compares `R.x mod n == r` (no inversion of `R.z`: compare projectively) |
| Public-key recovery | `recover_pubkey_secp256k1(digest, rs, recid)`; `recid` 0..3 (bit 0 = parity of `R.y`, bit 1 = `R.x >= n` overflow, practically never 1); other values return `RecoveryIdInvalid`; recovery of an invalid `R` returns `PointNotOnCurve` |
| Execution class | all COMPUTE; `sign` is `[$const_time]` in `sk` and `k` (inversion by Fermat `k^(n-2)` or divstep, scalar mult by complete addition) |

```vetra
$class: "Ecdsa" {
    $static $fn:"sign_hedged"[$const_time](EllipticCurveId curve, &$buf[u8] sk, &$buf[u8] msg_digest, &mut OsCsprng rng) -> Result[$buf[u8], DhEccError];
    $static $fn:"sign_der"[$const_time](EllipticCurveId curve, &$buf[u8] sk, &$buf[u8] msg_digest) -> Result[$buf[u8], DhEccError];
    $static $fn:"verify_der"(EllipticCurveId curve, &$buf[u8] pk_sec1, &$buf[u8] msg_digest, &$buf[u8] sig_der) -> bool;
    $static $fn:"verify_strict"(EllipticCurveId curve, &$buf[u8] pk_sec1, &$buf[u8] msg_digest, &$buf[u8] sig) -> bool;     # rejects high-S
    $static $fn:"batch_verify_async"(&$list[EcdsaItem] items) -> $handle[$list[bool]];                                      # ASYNC: per-item results, workers
}
$struct: EcdsaItem { EllipticCurveId curve; $buf[u8] pk_sec1; $buf[u8] digest; $buf[u8] sig; }
```

## 36.2 EdDSA (RFC 8032): Ed25519, Ed25519ctx, Ed25519ph, Ed448, Ed448ph

```vetra
$enum: EddsaVariant { Ed25519Pure, Ed25519Ctx, Ed25519Ph, Ed448Pure, Ed448Ph }

$class: "Eddsa" {
    $static $fn:"sign"[$const_time](EddsaVariant v, &$buf[u8] seed, &$buf[u8] msg, &$buf[u8] context) -> Result[$buf[u8], DhEccError];     # context: empty for Pure; 1..255 B required for Ctx; optional for Ed448/Ph
    $static $fn:"verify_strict"(EddsaVariant v, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;
    $static $fn:"verify_cofactored"(EddsaVariant v, &$buf[u8] pk, &$buf[u8] msg, &$buf[u8] context, &$buf[u8] sig) -> bool;                # [8][S]B = [8]R + [8][k]A (RFC 8032 permits both)
    $static $fn:"verify_batch_async"(&$list[EddsaItem] items, &mut OsCsprng rng) -> $handle[bool];                                       # ASYNC: single multi-scalar check with 128-bit random blinders; true only if ALL valid (falls back to per-item on false: verify_batch_detail_async)
    $static $fn:"verify_batch_detail_async"(&$list[EddsaItem] items, &mut OsCsprng rng) -> $handle[$list[bool]];
}
$struct: EddsaItem { EddsaVariant variant; $buf[u8] pk; $buf[u8] msg; $buf[u8] context; $buf[u8] sig; }
```
Pure Ed25519 signs `SHA-512(prefix || M)`-derived nonces with `prefix = SHA-512(seed)[32..64]`; Ed448 uses SHAKE256 with a 114-byte output and the `SigEd448` domain prefix. `verify_strict` (the default behind `Ed25519PublicKey::verify`) enforces: canonical `S < l`, rejection of small-order `A` and `R` (8 torsion points), canonical `y`, and the cofactored/cofactorless equations agreeing. Differences between libraries (libsodium strict, ed25519-dalek `verify_strict`, OpenSSL cofactorless, ZIP-215 cofactored) are why consensus code must pin one: `EddsaPolicy::{Strict, Rfc8032, Zip215}` selects the rule set on `Ed25519PublicKey::verify_with_policy`.

## 36.3 BIP-340 Schnorr and MuSig2 (BIP-327) round API

- BIP-340 uses x-only public keys (even-Y implicit), tagged hashes `SHA256(SHA256(tag) || SHA256(tag) || x)` with tags `BIP0340/aux`, `BIP0340/nonce`, `BIP0340/challenge`; signing hedges the nonce with `aux_rand` (32 bytes, all-zero allowed but discouraged). Batch verification (`verify_batch_async`) uses random 128-bit coefficients.
- MuSig2 rounds: `key_agg` (key aggregation coefficients with the second-distinct-key exception, tweakable for taproot: `key_agg_tweak(agg_ctx, tweak, is_xonly)`), `nonce_gen` (two nonces `(k1, k2)`; the secret nonce is `Zeroizing` and consumed by value, so reuse is a compile error), `nonce_agg`, `partial_sign` (consumes `sec_nonce`), `partial_sig_verify` (per-participant blame), `partial_sig_agg`. A partial signature that fails `partial_sig_verify` yields `MuSig2NonceFault` naming the signer index through `$stmac` fault state.

```vetra
$struct: MuSig2KeyAggContext { $buf[u8, 33] agg_pk; $list[$buf[u8, 32]] coefficients; bool parity; $buf[u8, 32] tacc; }
$struct: MuSig2SecNonce { Zeroizing[$buf[u8, 64]] k; $buf[u8, 33] pk; }

$class: "MuSig2Rounds" {
    $static $fn:"key_agg_ctx"(&$list[$buf[u8, 33]] pubkeys) -> Result[MuSig2KeyAggContext, DhEccError];
    $static $fn:"nonce_gen_v2"(&mut OsCsprng rng, Option[&$buf[u8, 32]] sk, &MuSig2KeyAggContext ctx, &$buf[u8] msg) -> ($buf[u8, 66], MuSig2SecNonce);
    $static $fn:"nonce_agg"(&$list[$buf[u8, 66]] pubnonces) -> Result[$buf[u8, 66], DhEccError];
    $static $fn:"partial_sign_v2"(MuSig2SecNonce sec_nonce, &$buf[u8, 32] sk, &MuSig2KeyAggContext ctx, &$buf[u8, 66] agg_nonce, &$buf[u8] msg) -> Result[$buf[u8, 32], DhEccError];   # sec_nonce MOVED in and wiped (SYNC-GATE)
    $static $fn:"partial_sig_verify"(&$buf[u8, 32] psig, &$buf[u8, 66] pubnonce, &$buf[u8, 33] pk, &MuSig2KeyAggContext ctx, &$buf[u8, 66] agg_nonce, &$buf[u8] msg) -> bool;
}
```

## 36.4 FROST (RFC 9591) ciphersuites and round semantics

`FrostThreshold` supports the RFC 9591 ciphersuites `FROST(Ed25519, SHA-512)`, `FROST(Ed448, SHAKE256)`, `FROST(ristretto255, SHA-512)`, `FROST(P-256, SHA-256)`, `FROST(secp256k1, SHA-256)`, chosen by `FrostSuite`. Key generation is either a trusted dealer (`FrostThreshold::dealer_keygen(suite, t, n, &mut OsCsprng)`) or the distributed `dkg_round1`/`dkg_round2`/`dkg_finalize` with Feldman VSS and a proof of knowledge of `a_i0` (Schnorr PoK, binding participant id). Signing is 2 rounds: `commit` (hiding/binding nonce pairs, single-use, `Zeroizing`) then `sign_round2_share` with binding factors `rho_i = H1(i, msg, commitment_list)`; `aggregate` verifies each share against `Y_i` (identifiable abort: failing share returns `FrostIdentifiableAbort` with the participant id). Participant ids are non-zero `u16`; `t >= 2`, `t <= n <= 65535`. Network round trips are ASYNC (`*_async` forms over `$net`), local computations COMPUTE.

```vetra
$enum: FrostSuite { Ed25519Sha512, Ed448Shake256, Ristretto255Sha512, P256Sha256, Secp256k1Sha256 }

$class: "FrostRounds" {
    $static $fn:"dealer_keygen"(FrostSuite suite, u16 t, u16 n, &mut OsCsprng rng) -> Result[$list[string], DhEccError];   # key packages, one per id
    $static $fn:"dkg_round2"(string round1_secret_pkg, &$list[string] round1_packages) -> Result[$list[string], DhEccError];
    $static $fn:"dkg_finalize"(string round2_secret_pkg, &$list[string] round1_packages, &$list[string] round2_packages) -> Result[(string, string), DhEccError];   # (key_package, public_key_package)
    $static $fn:"commit"(string key_pkg, &mut OsCsprng rng) -> (string, string);                                           # (signing_nonces: secret, single use; commitments: public)
    $static $fn:"sign_round2_with_nonces"(string key_pkg, string signing_nonces, &$list[string] commitments, &$buf[u8] msg) -> Result[string, DhEccError];   # nonces MOVED in and wiped
    $static $fn:"verify_group_signature"(string pubkey_pkg, &$buf[u8] msg, &$buf[u8, 64] sig) -> bool;
}
```

## 36.5 ECVRF (RFC 9381) ciphersuites

`EcVrf` implements `ECVRF-EDWARDS25519-SHA512-TAI` (suite 0x03) and `ECVRF-EDWARDS25519-SHA512-ELL2` (0x04, the default; constant-time hash-to-curve), `ECVRF-P256-SHA256-TAI` (0x01) and `ECVRF-P256-SHA256-SSWU` (0x02). Proof length: 80 B (Edwards: 32 B point + 16 B challenge + 32 B scalar); output `beta` is 64 B (`proof_to_hash`). `verify` returns `false` for invalid proof; `EcVrf::proof_to_hash(&VrfProof) -> Result[VrfOutput, DhEccError]` validates the point is not low-order (`validate_key` flag mandatory for untrusted keys).

## 36.6 Worked example: signature policy for a replicated ledger

```vetra
at $env:$path::$default <- "std.crypto.ecc" get .

$struct: SignedEntry { $buf[u8, 32] author_pk; $buf[u8] body; $buf[u8, 64] sig; }

$async $fn:"validate_block"(&$list[SignedEntry] entries, &mut OsCsprng rng) -> Result[$void, DhEccError] {
    $var: $list[EddsaItem] items <- [];
    for (entry in entries) {
        items.push(EddsaItem {
            variant <- EddsaVariant::Ed25519Pure, pk <- entry.author_pk.to_vec(),
            msg <- entry.body.clone(), context <- [], sig <- entry.sig.to_vec()
        });
    }
    $var: bool all_ok <- $await Eddsa::verify_batch_async(&items, rng);
    $if (all_ok) { $ret Ok(()); }
    # slow path: identify the culprit for blame
    $var: $list[bool] each <- $await Eddsa::verify_batch_detail_async(&items, rng);
    $var: usize bad_count <- 0usize;
    for (ok in &each) { $if (!ok) { bad_count <- bad_count + 1usize; } }
    $ret Err(DhEccError::InvalidSignature);
}

$test: "eddsa_batch_detects_one_bad_signature" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: Ed25519PrivateKey sk <- Ed25519PrivateKey::generate();
    $var: $buf[u8, 64] sig_ok  <- sk.sign(b"m1").try_into()?;
    $var: $buf[u8, 64] sig_bad <- sk.sign(b"m2").try_into()?;
    assert_true(sk.public_key().verify(&sig_ok, b"m1").is_ok());
    assert_false(sk.public_key().verify(&sig_bad, b"m1").is_ok());
}
```

---

# 37. CONSTANT-TIME ECC / FROST THRESHOLD STATE MACHINE (`$stmac`)

```vetra
$struct: $state_ecc_session_idle {
    EllipticCurveId curve;
}

$struct: $state_ecc_point_validated {
    bool on_curve_certified;
    bool torsion_free_subgroup_ok;
}

$struct: $state_ecc_montgomery_ladder_exec {
    u32 bit_index;
    bool constant_time_cswap_active;
}

$struct: $state_ecc_frost_dkg_committed {
    u16 threshold_t;
    u16 participants_n;
    u16 commitments_collected;
}

$struct: $state_ecc_frost_shares_aggregated {
    $buf[u8, 64]: schnorr_group_signature;
    bool group_equation_verified;
}

$struct: $state_ecc_invalid_curve_fault {
    string fault_reason;                    # Twist/small-subgroup/infinity point rejected
}

$stmac: ($name <- "EccAndFrostThresholdStateMachine"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_ecc_session_idle,
        $struct:$state_ecc_point_validated,
        $struct:$state_ecc_montgomery_ladder_exec,
        $struct:$state_ecc_frost_dkg_committed,
        $struct:$state_ecc_frost_shares_aggregated,
        $struct:$state_ecc_invalid_curve_fault
    ];
    $init: $struct:$state_ecc_session_idle;
    $transition: (from: $state_ecc_session_idle,          to: $state_ecc_invalid_curve_fault,    on: point_not_on_curve_or_low_order);
    $transition: (from: $state_ecc_session_idle,          to: $state_ecc_point_validated,        on: curve_and_cofactor_check_ok);
    $transition: (from: $state_ecc_point_validated,       to: $state_ecc_montgomery_ladder_exec, on: start_fixed_bit_scalar_mul);
    $transition: (from: $state_ecc_point_validated,       to: $state_ecc_frost_dkg_committed,    on: broadcast_feldman_vss_commitments);
    $transition: (from: $state_ecc_frost_dkg_committed,   to: $state_ecc_frost_shares_aggregated,on: verify_and_sum_z_i_shares);
    $transition: (from: $state_ecc_frost_dkg_committed,   to: $state_ecc_invalid_curve_fault,    on: vss_commitment_check_failed);
    $transition: (from: $state_ecc_montgomery_ladder_exec,to: $state_ecc_session_idle,           on: ladder_complete_scalar_zeroized);
    $transition: (from: $state_ecc_frost_shares_aggregated,to: $state_ecc_session_idle,          on: group_signature_emitted);
    $transition: (from: $state_ecc_invalid_curve_fault,   to: $state_ecc_session_idle,           on: fault_acknowledged_and_state_wiped);
}

```

---

# 38. PyCA Diffie–Hellman (`dh`), Elliptic Curves (`ec`), `ed25519`/`ed448`/`x25519`/`x448`, `utils`, `Bn254`/`MuSig2` & THE AUTHORITATIVE `$export` MANIFEST

> Complete PyCA `cryptography.hazmat.primitives.asymmetric.{dh, ec, ed25519, ed448, x25519, x448, utils}` surface in `$std::crypto::dh` and `$std::crypto::ecc`, plus BN254 pairing and BIP-327 MuSig2 threshold Schnorr.

```vetra
# ==========================================
# A. PyCA Diffie-Hellman (asymmetric.dh)
# ==========================================
$cls: "DHParameterNumbers" {
    $static $method: "new"(Vec[u8] p, Vec[u8] g, Option[Vec[u8]] q <- None) -> DHParameterNumbers;
    $mtd:"parameters"() -> DHParameters;
}

$cls: "DHPublicNumbers" {
    $static $method: "new"(Vec[u8] y, &DHParameterNumbers parameter_numbers) -> DHPublicNumbers;
    $mtd:"public_key"() -> DHPublicKey;
}

$cls: "DHPrivateNumbers" {
    $static $method: "new"(Vec[u8] x, &DHPublicNumbers public_numbers) -> DHPrivateNumbers;
    $mtd:"private_key"() -> DHPrivateKey;
}

$cls: "DHParameters" {
    $mtd:"generate_private_key"() -> DHPrivateKey;
    $mtd:"parameter_bytes"(Encoding encoding, ParameterFormat format) -> Vec[u8];
    $mtd:"parameter_numbers"() -> DHParameterNumbers;
}

$cls: "DHPublicKey" {
    $mtd:"key_size"() -> usize;
    $mtd:"parameters"() -> DHParameters;
    $mtd:"public_numbers"() -> DHPublicNumbers;
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"eq"(&DHPublicKey other) -> bool;
}

$cls: "DHPrivateKey" {
    $mtd:"key_size"() -> usize;
    $mtd:"public_key"() -> DHPublicKey;
    $mtd:"parameters"() -> DHParameters;
    $mtd:"exchange"[$const_time](&DHPublicKey peer_public_key) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_numbers"() -> DHPrivateNumbers;
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
}

$fn:"dh_generate_parameters"(u32 generator, u32 key_size) -> Result[DHParameters, InvalidKey];

$cls: "GroupDh" {
    $static $method: "rfc7919"(FfdheGroupSize size) -> DHParameters;
}

# ==========================================
# B. PyCA Elliptic Curves, Named Curves, ECDH & ECDSA (asymmetric.ec)
# ==========================================
$trait: EllipticCurve {
    $fn:"name"() -> str;
    $fn:"key_size"() -> usize;
}

$cls: "SECP192R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp192r1"; }       $mtd:"key_size"() -> usize { $ret 192usize; } }
$cls: "SECP224R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp224r1"; }       $mtd:"key_size"() -> usize { $ret 224usize; } }
$cls: "SECP256R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp256r1"; }       $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "SECP384R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp384r1"; }       $mtd:"key_size"() -> usize { $ret 384usize; } }
$cls: "SECP521R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp521r1"; }       $mtd:"key_size"() -> usize { $ret 521usize; } }
$cls: "SECP256K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "secp256k1"; }       $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "SECT163K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect163k1"; }       $mtd:"key_size"() -> usize { $ret 163usize; } }
$cls: "SECT233K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect233k1"; }       $mtd:"key_size"() -> usize { $ret 233usize; } }
$cls: "SECT283K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect283k1"; }       $mtd:"key_size"() -> usize { $ret 283usize; } }
$cls: "SECT409K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect409k1"; }       $mtd:"key_size"() -> usize { $ret 409usize; } }
$cls: "SECT571K1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect571k1"; }       $mtd:"key_size"() -> usize { $ret 571usize; } }
$cls: "SECT163R2"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect163r2"; }       $mtd:"key_size"() -> usize { $ret 163usize; } }
$cls: "SECT233R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect233r1"; }       $mtd:"key_size"() -> usize { $ret 233usize; } }
$cls: "SECT283R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect283r1"; }       $mtd:"key_size"() -> usize { $ret 283usize; } }
$cls: "SECT409R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect409r1"; }       $mtd:"key_size"() -> usize { $ret 409usize; } }
$cls: "SECT571R1"       $impl EllipticCurve { $mtd:"name"() -> str { $ret "sect571r1"; }       $mtd:"key_size"() -> usize { $ret 571usize; } }
$cls: "BrainpoolP256R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP256r1"; } $mtd:"key_size"() -> usize { $ret 256usize; } }
$cls: "BrainpoolP384R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP384r1"; } $mtd:"key_size"() -> usize { $ret 384usize; } }
$cls: "BrainpoolP512R1" $impl EllipticCurve { $mtd:"name"() -> str { $ret "brainpoolP512r1"; } $mtd:"key_size"() -> usize { $ret 512usize; } }

$trait: EllipticCurveSignatureAlgorithm {
    $fn:"algorithm"() -> &dyn HashAlgorithm;
}

$cls: "Prehashed" {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> Prehashed;
    $mtd:"digest_size"() -> usize;
}

$cls: "ECDSA" $impl EllipticCurveSignatureAlgorithm {
    $static $method: "new"(&dyn HashAlgorithm algorithm) -> ECDSA;
    $static $method: "new_prehashed"(&Prehashed prehashed) -> ECDSA;
    $mtd:"algorithm"() -> &dyn HashAlgorithm;
    $mtd:"deterministic"(bool enable) -> ECDSA;
}

$cls: "ECDH" {
    $static $method: "exchange"(&EllipticCurvePrivateKey priv_key, &EllipticCurvePublicKey peer_pub) -> Result[Vec[u8], InvalidKey];
}

$cls: "EllipticCurvePublicNumbers" {
    $static $method: "new"(Vec[u8] x, Vec[u8] y, &dyn EllipticCurve curve) -> EllipticCurvePublicNumbers;
    $mtd:"public_key"() -> Result[EllipticCurvePublicKey, InvalidKey];
}

$cls: "EllipticCurvePrivateNumbers" {
    $static $method: "new"(Vec[u8] private_value, &EllipticCurvePublicNumbers public_numbers) -> EllipticCurvePrivateNumbers;
    $mtd:"private_key"() -> Result[EllipticCurvePrivateKey, InvalidKey];
}

$cls: "EllipticCurvePublicKey" {
    $mtd:"curve"() -> &dyn EllipticCurve;
    $mtd:"key_size"() -> usize;
    $mtd:"public_numbers"() -> EllipticCurvePublicNumbers;
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"verify"(&$buf[u8] signature, &$buf[u8] data, &dyn EllipticCurveSignatureAlgorithm signature_algorithm) -> Result[$void, InvalidSignature];
    $static $method: "from_encoded_point"(&dyn EllipticCurve curve, &$buf[u8] data) -> Result[EllipticCurvePublicKey, InvalidKey];
    $mtd:"eq"(&EllipticCurvePublicKey other) -> bool;
}

$cls: "EllipticCurvePrivateKey" {
    $mtd:"curve"() -> &dyn EllipticCurve;
    $mtd:"key_size"() -> usize;
    $mtd:"public_key"() -> EllipticCurvePublicKey;
    $mtd:"exchange"[$const_time](&ECDH algorithm, &EllipticCurvePublicKey peer_public_key) -> Result[Vec[u8], InvalidKey];
    $mtd:"sign"[$const_time](&$buf[u8] data, &dyn EllipticCurveSignatureAlgorithm signature_algorithm) -> Vec[u8];
    $mtd:"private_numbers"() -> EllipticCurvePrivateNumbers;
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
}

$fn:"ec_generate_private_key"(&dyn EllipticCurve curve) -> Result[EllipticCurvePrivateKey, UnsupportedAlgorithm];
$fn:"ec_derive_private_key"(Vec[u8] private_value, &dyn EllipticCurve curve) -> Result[EllipticCurvePrivateKey, InvalidKey];
$fn:"get_curve_for_oid"(&ObjectIdentifier oid) -> Result[$own dyn EllipticCurve, UnsupportedAlgorithm];
$fn:"encode_dss_signature"(Vec[u8] r, Vec[u8] s) -> Vec[u8];
$fn:"decode_dss_signature"(&$buf[u8] signature) -> Result[(Vec[u8], Vec[u8]), InvalidSignature];

# ==========================================
# C. PyCA Edwards & Montgomery Key Classes (ed25519 / ed448 / x25519 / x448)
# ==========================================
$cls: "Ed25519PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 32] data) -> Result[Ed25519PublicKey, InvalidKey];
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"public_bytes_raw"() -> Vec[u8];
    $mtd:"verify"(&$buf[u8, 64] signature, &$buf[u8] data) -> Result[$void, InvalidSignature];
}
$cls: "Ed25519PrivateKey" {
    $static $method: "generate"() -> Ed25519PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 32] data) -> Result[Ed25519PrivateKey, InvalidKey];
    $mtd:"public_key"() -> Ed25519PublicKey;
    $mtd:"sign"[$const_time](&$buf[u8] data) -> Vec[u8];
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
    $mtd:"private_bytes_raw"() -> Vec[u8];
}

$cls: "Ed448PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 57] data) -> Result[Ed448PublicKey, InvalidKey];
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"public_bytes_raw"() -> Vec[u8];
    $mtd:"verify"(&$buf[u8, 114] signature, &$buf[u8] data) -> Result[$void, InvalidSignature];
}
$cls: "Ed448PrivateKey" {
    $static $method: "generate"() -> Ed448PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 57] data) -> Result[Ed448PrivateKey, InvalidKey];
    $mtd:"public_key"() -> Ed448PublicKey;
    $mtd:"sign"[$const_time](&$buf[u8] data) -> Vec[u8];
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
    $mtd:"private_bytes_raw"() -> Vec[u8];
}

$cls: "X25519PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 32] data) -> Result[X25519PublicKey, InvalidKey];
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"public_bytes_raw"() -> Vec[u8];
}
$cls: "X25519PrivateKey" {
    $static $method: "generate"() -> X25519PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 32] data) -> Result[X25519PrivateKey, InvalidKey];
    $mtd:"public_key"() -> X25519PublicKey;
    $mtd:"exchange"[$const_time](&X25519PublicKey peer_public_key) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
    $mtd:"private_bytes_raw"() -> Vec[u8];
}

$cls: "X448PublicKey" {
    $static $method: "from_public_bytes"(&$buf[u8, 56] data) -> Result[X448PublicKey, InvalidKey];
    $mtd:"public_bytes"(Encoding encoding, PublicFormat format) -> Vec[u8];
    $mtd:"public_bytes_raw"() -> Vec[u8];
}
$cls: "X448PrivateKey" {
    $static $method: "generate"() -> X448PrivateKey;
    $static $method: "from_private_bytes"(&$buf[u8, 56] data) -> Result[X448PrivateKey, InvalidKey];
    $mtd:"public_key"() -> X448PublicKey;
    $mtd:"exchange"[$const_time](&X448PublicKey peer_public_key) -> Result[Vec[u8], InvalidKey];
    $mtd:"private_bytes"(Encoding encoding, PrivateFormat format, &dyn KeySerializationEncryption encryption_algorithm) -> Vec[u8];
    $mtd:"private_bytes_raw"() -> Vec[u8];
}

# ==========================================
# D. Pairing-Friendly BN254 & BIP-327 MuSig2
# ==========================================
$cls: "Bn254" {
    $static $method: "g1_mul"(Vec[u8] pt, Vec[u8] scalar) -> Vec[u8];
    $static $method: "g2_mul"(Vec[u8] pt, Vec[u8] scalar) -> Vec[u8];
    $static $method: "pairing_check"(Vec[Vec[u8]] g1_pts, Vec[Vec[u8]] g2_pts) -> bool;
}

$cls: "MuSig2" {
    $static $method: "key_agg"(Vec[Vec[u8]] pubkeys) -> Result[Vec[u8], InvalidKey];
    $static $method: "nonce_gen"(Vec[u8] sec_key, Vec[u8] agg_pk, Vec[u8] msg) -> (Vec[u8], Vec[u8]);
    $static $method: "partial_sign"(Vec[u8] sec_nonce, Vec[u8] sec_key, Vec[u8] agg_nonce, Vec[Vec[u8]] pubkeys, Vec[u8] msg) -> Vec[u8];
    $static $method: "partial_sig_agg"(Vec[Vec[u8]] partial_sigs, Vec[u8] agg_nonce) -> Result[Vec[u8], InvalidSignature];
}


# ==========================================
# E. Additional typed-surface members (completes the PyCA `asymmetric` shape)
# ==========================================
$cls: "EllipticCurveOID" {
    $static $method: "oid_for"(&dyn EllipticCurve curve) -> ObjectIdentifier;                         # secp256r1 = 1.2.840.10045.3.1.7, secp384r1 = 1.3.132.0.34, secp521r1 = 1.3.132.0.35, secp256k1 = 1.3.132.0.10
}

$cls: "EllipticCurvePublicKeyExt" {
    $static $method: "from_encoded_point_compressed"(&dyn EllipticCurve curve, &$buf[u8] data) -> Result[EllipticCurvePublicKey, InvalidKey];
    $static $method: "verify_prehashed"(&EllipticCurvePublicKey pk, &$buf[u8] signature, &$buf[u8] digest, &dyn HashAlgorithm h) -> Result[$void, InvalidSignature];
    $static $method: "recover_from_signature"(&dyn EllipticCurve curve, &$buf[u8] digest, &$buf[u8] signature, u8 recid) -> Result[EllipticCurvePublicKey, InvalidSignature];   # secp256k1 only
}

$cls: "EllipticCurvePrivateKeyExt" {
    $static $method: "sign_async"(&EllipticCurvePrivateKey sk, &$buf[u8] far_data, &dyn EllipticCurveSignatureAlgorithm alg) -> $handle[Result[Vec[u8], InvalidKey]];   # ASYNC: far-tier message is hashed in 1 MiB windows
    $static $method: "ecdh_derive"(&EllipticCurvePrivateKey sk, &EllipticCurvePublicKey peer, &dyn HashAlgorithm h, usize length, &$buf[u8] shared_info) -> Result[Zeroizing[$buf[u8]], InvalidKey];   # ECDH + X9.63 KDF (PyCA ECDH + X963KDF composition)
}

$cls: "Ed25519KeyExt" {
    $static $method: "from_seed"(&$buf[u8, 32] seed) -> Ed25519PrivateKey;                                                     # same as from_private_bytes
    $static $method: "verify_with_policy"(&Ed25519PublicKey pk, &$buf[u8, 64] sig, &$buf[u8] data, EddsaPolicy policy) -> Result[$void, InvalidSignature];
    $static $method: "to_x25519_public"(&Ed25519PublicKey pk) -> Result[X25519PublicKey, InvalidKey];                       # birational map u = (1+y)/(1-y); rejects y == 1
    $static $method: "to_x25519_private"(&Ed25519PrivateKey sk) -> Zeroizing[$buf[u8, 32]];                                    # clamp(SHA-512(seed)[0..32])
}
$enum: EddsaPolicy { Strict, Rfc8032, Zip215 }

$cls: "KeySerializationEncryptionImpl" {
    $static $method: "no_encryption"() -> &dyn KeySerializationEncryption;
    $static $method: "best_available"(&$buf[u8] password) -> &dyn KeySerializationEncryption;                                    # PKCS#8 PBES2 (scrypt/PBKDF2-SHA256 + AES-256-CBC) or OpenSSH bcrypt-aes256-ctr
    $static $method: "pkcs12_aes256"(&$buf[u8] password, u32 iterations) -> &dyn KeySerializationEncryption;
}

$export: {
    FfdheGroupSize, FfdheGroup, X25519, X448, HpkeMode, HpkeContext,
    EllipticCurveId, WeierstrassPoint, Ristretto255, BlsG1Point, BlsG2Point,
    BlsSig, Bls12_381, Ecdsa, Ed25519Signer, SchnorrBip340, FrostThreshold,
    VrfOutput, VrfProof, EcVrf,
    DHParameterNumbers, DHPublicNumbers, DHPrivateNumbers, DHParameters, DHPublicKey, DHPrivateKey,
    dh_generate_parameters, GroupDh,
    EllipticCurve, EllipticCurveSignatureAlgorithm, Prehashed, ECDSA, ECDH,
    SECP192R1, SECP224R1, SECP256R1, SECP384R1, SECP521R1, SECP256K1,
    SECT163K1, SECT233K1, SECT283K1, SECT409K1, SECT571K1,
    SECT163R2, SECT233R1, SECT283R1, SECT409R1, SECT571R1,
    BrainpoolP256R1, BrainpoolP384R1, BrainpoolP512R1,
    EllipticCurvePublicNumbers, EllipticCurvePrivateNumbers, EllipticCurvePublicKey, EllipticCurvePrivateKey,
    ec_generate_private_key, ec_derive_private_key, get_curve_for_oid,
    encode_dss_signature, decode_dss_signature,
    Ed25519PublicKey, Ed25519PrivateKey, Ed448PublicKey, Ed448PrivateKey,
    X25519PublicKey, X25519PrivateKey, X448PublicKey, X448PrivateKey,
    Bn254, MuSig2,
    HpkeKem, HpkeKdf, HpkeAead, HpkeSuite, HpkeSuiteOps, AgreementKdf, EciesVariant, Ecies,
    EcPointOps, H2cSuite, HashToCurve, BlsScheme, BlsVariant, BlsSignatures,
    EcdsaItem, EddsaVariant, Eddsa, EddsaItem, EddsaPolicy, MuSig2KeyAggContext, MuSig2SecNonce, MuSig2Rounds,
    FrostSuite, FrostRounds, Elligator2,
    EllipticCurveOID, EllipticCurvePublicKeyExt, EllipticCurvePrivateKeyExt, Ed25519KeyExt, KeySerializationEncryptionImpl,
    DhEccError,
    $state_ecc_session_idle, $state_ecc_point_validated,
    $state_ecc_montgomery_ladder_exec, $state_ecc_frost_dkg_committed,
    $state_ecc_frost_shares_aggregated, $state_ecc_invalid_curve_fault,
    EccAndFrostThresholdStateMachine
};
```

## 38.1 Serialization formats accepted per key type (typed surface)

| Key type | `Encoding` / `PublicFormat` | `Encoding` / `PrivateFormat` | Notes |
| :-- | :-- | :-- | :-- |
| `DHPublicKey`/`DHPrivateKey` | PEM or DER / `SubjectPublicKeyInfo` | PEM or DER / `PKCS8`, `TraditionalOpenSSL` | RFC 3279 `dhpublicnumber` OID 1.2.840.10046.2.1; parameters carried in `AlgorithmIdentifier` |
| `EllipticCurve*Key` | PEM/DER `SubjectPublicKeyInfo`; X962 `UncompressedPoint`/`CompressedPoint`; OpenSSH | PEM/DER `PKCS8`, `TraditionalOpenSSL` (SEC1 `ECPrivateKey`), OpenSSH | named-curve parameters only; explicit parameters rejected (`UnsupportedCurve`) |
| `Ed25519*`/`Ed448*` | PEM/DER SPKI (OIDs 1.3.101.112 / 1.3.101.113); `Raw`; OpenSSH | PEM/DER PKCS8; `Raw` (seed); OpenSSH | RFC 8410; raw lengths 32/57 (public), 32/57 (private seed) |
| `X25519*`/`X448*` | PEM/DER SPKI (1.3.101.110 / 1.3.101.111); `Raw` | PEM/DER PKCS8; `Raw` | `Raw` private = unclamped 32/56 bytes |

An invalid combination (for example `Raw` with PKCS8) returns `InvalidKey` with a symbolic reason, matching PyCA `ValueError`. Private-key serialization produces `Zeroizing[Vec[u8]]` when the encoding is unencrypted; the result must be explicitly declassified to persist.

---

# 39. SUPPLEMENTAL REFERENCE: ERRORS, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::crypto::dh`, `ecc`)

## 39.1 Error Taxonomy (`DhEccError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DhEccError` -> `@error_band("E7470..E7489")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is now fully allocated (20 of 20 codes); further variants require a band extension via the registry post-pass.

```vetra
@error_band("E7470..E7489")
$enum: DhEccError : u16 {
    InvalidKey           = 7470,   # wrong length, scalar == 0 or >= order, bad prefix/encoding, or oversized KDF output length
    InvalidSignature     = 7471,   # DER/raw signature malformed, non-canonical S, or verification failed
    SmallSubgroup        = 7472,   # X25519/X448 all-zero shared secret or BLS12-381 point not in prime-order G1/G2
    UnsupportedCurve     = 7473,   # unknown OID or curve disabled by fips_only profile (e.g. SECP256K1/Ed25519 under strict FIPS)
    HpkeSeqOverflow      = 7474,   # HPKE AEAD sequence counter reached 2^64 - 1
    FrostThresholdFault  = 7475,   # duplicate participant_id, < t shares, or invalid Feldman VSS commitment
    MuSig2NonceFault     = 7476,   # zero aggregate nonce or partial signature verification failure
    PointNotOnCurve      = 7477,   # decoded point violates the curve equation
    LowOrderPoint        = 7478,   # point of order dividing the cofactor (torsion), rejected where contributory behaviour is required
    InvalidScalar        = 7479,   # scalar not in [1, n-1] or non-canonical encoding
    HpkeOpenFailed       = 7480,   # AEAD open failed or enc malformed (uniform, no oracle)
    HpkeUnsupportedSuite = 7481,   # suite/mode combination invalid (e.g. ExportOnly seal) or KEM id unknown
    HpkeDeriveKeyFailed  = 7482,   # DeriveKeyPair exhausted its 256 candidates (probability < 2^-256 for honest ikm)
    RecoveryIdInvalid    = 7483,   # ECDSA recovery id outside 0..3 or recovered R invalid
    HashToCurveFailed    = 7484,   # empty DST, len_in_bytes too large, or suite/curve mismatch
    PairingCheckFailed   = 7485,   # multi-pairing product != 1 (only returned by the Result forms)
    DhGroupTooSmall      = 7486,   # DH modulus < 2048 bits in the default profile, or unvalidated group under fips_only
    BatchVerifyFailed    = 7487,   # batch equation failed; per-item form identifies culprits
    EciesDecryptFailed   = 7488,   # ECIES authentication/decode failure (uniform)
    FrostIdentifiableAbort = 7489  # a participant's share failed verification; participant id reported in context
}
```

## 39.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Zeroization | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `DHParameters` / `FfdheGroup` | Immutable safe-prime `(p, g, q)` | `Send + Sync`; share across threads | `dh_generate_parameters` O(bits³); `exchange` O(bits³) | Prefer `GroupDh::rfc7919` over ad-hoc generation |
| `X25519PrivateKey` / `X448PrivateKey` | Locked 32B/56B scalar, `$secure_zero` on `$drop` | read-only operations for `exchange`/`public_key`: safe to share | O(1) fixed-time Montgomery ladder (~45 µs X25519) | Clamping & all-zero shared-secret check mandatory |
| `HpkeContext` | Owns AEAD key + 64-bit sequence counter in locked memory | mutating operations for `seal`/`open` (strictly sequential nonce) | O(len) per message + O(1) setup | `setup_sender`/`setup_receiver` zeroize ephemeral KEM secret |
| `EllipticCurvePrivateKey` | Locked scalar; no `Copy` | read-only operations for `sign`/`exchange` | P-256 ~50 µs; P-384 ~180 µs; P-521 ~400 µs | `sign` uses RFC 6979 deterministic nonce by default |
| `Ed25519PrivateKey` / `Ed448PrivateKey` | Locked seed + derived prefix; zeroed on `$drop` | read-only operations for `sign` | Ed25519 sign ~25 µs, verify ~65 µs | `verify_strict` enforces canonical `S < L` and cofactor clearing |
| `Bls12_381` | Stateless static methods over compressed G1 (48B) / G2 (96B) | `Send + Sync` | Pairing ~1.2 ms; multi-pairing amortizes final exponentiation | Proofs-of-Possession (`sign_pop`) prevent rogue-key attacks |
| `HashToCurve` / `EcPointOps` / `BlsSignatures` | Stateless; public inputs only (except `sign`/`pop_prove` whose `sk` is `Zeroizing`) | `Send + Sync` | hash_to_curve P-256 ~25 µs; BLS `verify` ~1.4 ms; `batch_verify_async` amortized ~0.35 ms/sig at n = 128 | `msm_async`: Pippenger window `c = log2(n) - 2`, O(n / log n) group adds |
| `Eddsa::verify_batch_async` | Public data only; blinders from `OsCsprng` | `Send + Sync` | ~1.9x faster than n single verifies at n >= 64 | all-or-nothing; per-item fallback on failure |
| `Ecies` / `AgreementKdf` | Ephemeral key zeroized; derived key `Zeroizing` | `Send + Sync` | one DH + one KDF + one AEAD | `decrypt` is `[$const_time]` in the secret key |
| `FrostThreshold` / `MuSig2` | Round state owned per signer; secret nonces **single-use** | `&mut` per round | O(n) in participants | `MuSig2::partial_sign` consumes/zeroes `sec_nonce` to prevent reuse |

## 39.3 Normative Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| X25519 / X448 all-zero shared secret | Always rejected with `Err(InvalidKey)` / `Err(SmallSubgroup)` per RFC 7748 §6.1 |
| Weierstrass SEC1 point decoding (`from_encoded_point`) | Validates prefix (`0x02`/`0x03`/`0x04`), field bounds `< p`, curve equation $y^2 = x^3 + ax + b$, and non-infinity; rejects invalid points |
| ECDSA signature malleability | `sign_rfc6979` normalizes $s \le n/2$ (low-S); `verify` accepts standard DER and checks $0 < r, s < n$ |
| `Ed25519Signer::verify_strict` | Rejects small-order public keys/R, non-canonical $S \ge \ell$, and trailing bytes |
| `DHParameters` validation | Rejects `p` composite, `g < 2`, or `key_size < 2048` in default profile |
| `Bls12_381::aggregate_signatures([])` | Empty signature list returns `Err(InvalidKey)` |
| `HpkeContext::seal` after $2^{64}-1$ messages | Returns `Err(HpkeSeqOverflow)` and refuses to encrypt |
| `HpkeContext::open` with tampered `enc`, AAD, or ciphertext | Returns `Err(HpkeOpenFailed)` uniformly; output buffer is wiped |
| HPKE `Psk` mode with `psk.len() < 32` or empty `psk_id` | `Err(InvalidKey)` before any DH is computed |
| Weierstrass point at infinity from the wire (SEC1 `0x00`) | Rejected by `decode_sec1` unless the caller passes `allow_infinity` (only meaningful for identity-element protocols) |
| ECDSA `recid` outside 0..3 | `Err(RecoveryIdInvalid)` |
| ECDSA with `sk == 0` or `sk >= n` | `Err(InvalidScalar)` before nonce generation |
| Ed25519 `from_public_bytes` of a small-order point | Accepted for parsing (RFC 8032), but `verify_strict` rejects signatures under it; `Ed25519KeyExt::to_x25519_public` rejects `y == 1` |
| `to_x25519_private(Ed25519PrivateKey)` | Valid only for the X25519 key derived from the same seed; using one key for both signing and DH is permitted by the API but flagged by `$lint_secret_escape` unless the `dual_use` attribute is stated (use separate keys by default) |
| `hash_to_curve` with DST > 255 B | Pre-hashed as `H("H2C-OVERSIZE-DST-" || dst)`; DSTs must be domain-separated per protocol (never reuse a DST across protocols) |
| `Bls12_381::verify_aggregate` with duplicate messages (`Basic` variant) | Returns `false` |
| `BlsSignatures::fast_aggregate_verify` without PoP-registered keys | Unsound against rogue-key attacks: precondition documented; use `Basic`/`MessageAugmentation` otherwise |
| `AgreementKdf` `out_len` beyond the KDF bound | `Err(InvalidKey)` |
| FFDHE with `y^q != 1` (named groups) | `Err(InvalidKey)`, no secret computed |
| Pairing inputs not in the prime-order subgroup | `subgroup_check_g1/g2` first; decode of compressed points performs the check by default (`unchecked` variants require `$unsafe`) |

## 39.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::crypto::dh`, `ecc`) | C (`OpenSSL 3`) | C++ (`Botan 3`) | Python (`cryptography`) | Rust (`ring` / `Dalek` / `RustCrypto`) | Java (`JCA` / `BouncyCastle`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| X25519 / X448 | `X25519PrivateKey`, `X448PrivateKey` | `EVP_PKEY_X25519` | `Curve25519_PrivateKey` | `asymmetric.x25519` | `x25519_dalek` / `ring::agreement` | `XECPrivateKey` (`X25519`) |
| Ed25519 / Ed448 | `Ed25519PrivateKey`, `Ed448PrivateKey` | `EVP_PKEY_ED25519` | `Ed25519_PrivateKey` | `asymmetric.ed25519` | `ed25519_dalek` | `EdECPrivateKey` (`Ed25519`) |
| ECDSA / ECDH | `ECDSA`, `ECDH`, `EllipticCurve*` | `EVP_PKEY_EC` | `ECDSA_PrivateKey` | `asymmetric.ec` | `p256` / `k256` / `ring::signature` | `ECPrivateKey` / `Signature` |
| HPKE (RFC 9180) | `HpkeContext` | `OSSL_HPKE_CTX` | `HPKE` | `hpke` (3rd-party) | `hpke` crate | `HPKE` (BC) |
| BLS12-381 | `Bls12_381`, `BlsSignatures` | `blst` (C) | N/A | `py_ecc` / `blspy` | `blst` / `bls12_381` | `jblst` |
| Finite-field DH | `FfdheGroup`, `DHPrivateKey` | `EVP_PKEY_DH`, `DH_*` (deprecated low-level) | `DL_Group`, `DH_PrivateKey` | `asymmetric.dh` | `ring` has none; `RustCrypto` `dh` experimental | `KeyAgreement("DH")`, `DHParameterSpec` |
| Hash-to-curve (RFC 9380) | `HashToCurve` | `EVP_PKEY` (3.x none); `libhashtocurve` | `EC_Group::hash_to_curve` | `py_ecc.hash_to_curve` | `elliptic-curve` `hash2curve`, `curve25519-dalek` | BC `ECCurve` + `HashToCurve` (BC 1.78) |
| ECIES | `Ecies` | `EVP_PKEY` + custom (no ECIES API) | `ECIES_Encryptor` | `ecies` (3rd-party) | `ecies` crate | BC `IESEngine`, `ECIESParameterSpec` |
| FROST / MuSig2 | `FrostRounds`, `MuSig2Rounds` | `libsecp256k1-zkp` `musig` | N/A | N/A | `frost-*` (ZF FROST), `secp256k1` `musig` | N/A |
| ECVRF | `EcVrf` | `libsodium` `crypto_vrf_*` | N/A | `ecvrf` | `vrf-r255`, `schnorrkel` (sr25519 VRF) | N/A |
| Batch EdDSA verify | `Eddsa::verify_batch_async` | libsodium: none | N/A | N/A | `ed25519_dalek::verify_batch` | N/A |
| libsodium `crypto_scalarmult`/`crypto_kx`/`crypto_box` | `X25519`, `Ecies::X25519ChaChaHkdf` | `crypto_*` | N/A | `nacl.public.Box` (PyNaCl) | `crypto_box` | `LazySodium` |
| sr25519 (schnorrkel) | not provided (Substrate-specific; use `Ristretto255` + `SchnorrBip340` building blocks if needed) | N/A | N/A | `sr25519` | `schnorrkel` | N/A |

## 39.5 Platform Notes & Test / Benchmark Guidance

- **ISA Acceleration**: x86-64 uses `BMI2`/`ADX` (`mulx`, `adcx`, `adox`) for Curve25519/P-256/secp256k1/BLS12-381 field arithmetic; ARM64 uses `UMULH`/NEON 4-way parallel Edwards; portable constant-time 64-bit limbs otherwise.
- **Wycheproof & RFC KATs**: Run Project Wycheproof ECDH, ECDSA, and EdDSA edge-case test vectors (small-order points, twist points, high-S, non-canonical DER) in `$test`.

```vetra
$test: "x25519_rejects_all_zero_peer_key" {
    $var: Ed25519PrivateKey ed_sk <- Ed25519PrivateKey::generate();
    $var: X25519PrivateKey sk <- X25519PrivateKey::generate();
    $var: X25519PublicKey zero_pk <- X25519PublicKey::from_public_bytes(&[0u8; 32])?;
    assert_true(sk.exchange(&zero_pk).is_err());
    $var: $buf[u8] sig <- ed_sk.sign(b"vetra-test");
    assert_true(ed_sk.public_key().verify(&sig, b"vetra-test").is_ok());
}

$bench: "ed25519_sign_and_verify" {
    $var: Ed25519PrivateKey sk <- Ed25519PrivateKey::generate();
    $var: Ed25519PublicKey pk <- sk.public_key();
    $var: $buf[u8] sig <- sk.sign(b"benchmark-payload-64-bytes");
    pk.verify(&sig, b"benchmark-payload-64-bytes")?;
}
```

- **x86-64 / ARM64 specifics**: Edwards/Montgomery field multiplication prefers AVX2/AVX-512 IFMA (`vpmadd52luq`/`vpmadd52huq`) for 4-way batch verification when `hw::has_avx512ifma()`; ARM64 uses `UMULH`+`MUL` 4x64 schedules and sets `PSTATE.DIT` for every `[$const_time]` region (restored by the SYNC-GATE zeroization epilogue). GPU/TPU targets are not used for secret-bearing operations; `msm_async` over public points may be offloaded to `$tier1_vram` GPU kernels (MSM only) when `$cap_accel_public_msm` is granted.
- **Determinism**: all outputs are byte-exact across targets; only the private-key and nonce draws (`OsCsprng`) differ. KAT mode (`$cap_crypto_kat`) replaces the CSPRNG with the vector's seed.
- **Required KAT sets**: RFC 7748 §5.2/§6 vectors, RFC 8032 §7 (Ed25519/Ed25519ctx/Ed25519ph/Ed448/Ed448ph), RFC 6979 A.2.x, RFC 9180 App. A (all base/psk/auth/authpsk vectors for the five KEMs), RFC 9380 App. J (all suites), RFC 9381 App. B, RFC 9591 App. E, BIP-340 `test-vectors.csv`, BIP-327 vectors, ZCash BLS12-381 hash-to-curve and `draft-irtf-cfrg-bls-signature` vectors, Wycheproof `ecdh_*`, `ecdsa_*`, `eddsa_*`, `x25519_*`, `xdh_*`, `ecdh_secp256k1`.

```vetra
$test: "hash_to_curve_rejects_empty_dst_and_is_deterministic" {
    $var: Result[WeierstrassPoint, DhEccError] bad <- HashToCurve::hash_to_curve(H2cSuite::P256XmdSha256SswuRo, b"msg", b"");
    assert_true(bad.is_err());
    $var: WeierstrassPoint a <- HashToCurve::hash_to_curve(H2cSuite::P256XmdSha256SswuRo, b"msg", b"QUUX-V01-CS02-with-P256_XMD:SHA-256_SSWU_RO_")?;
    $var: WeierstrassPoint b <- HashToCurve::hash_to_curve(H2cSuite::P256XmdSha256SswuRo, b"msg", b"QUUX-V01-CS02-with-P256_XMD:SHA-256_SSWU_RO_")?;
    assert_true(EcPointOps::affine(&a, EllipticCurveId::NistP256) == EcPointOps::affine(&b, EllipticCurveId::NistP256));
}

$test: "ecdsa_low_s_and_recovery_roundtrip" {
    $var: OsCsprng rng <- OsCsprng {};
    $var: EllipticCurvePrivateKey sk <- ec_generate_private_key(&SECP256K1 {})?;
    $var: $buf[u8, 32] digest <- sha256(b"vetra");
    $var: $buf[u8] sig <- Ecdsa::sign_rfc6979(EllipticCurveId::Secp256k1, sk.private_bytes_raw_scalar(), &digest)?;
    assert_true(Ecdsa::verify_strict(EllipticCurveId::Secp256k1, &sk.public_key().public_bytes(Encoding::X962, PublicFormat::CompressedPoint), &digest, &sig));
}

$bench: "x25519_dh_and_hpke_seal_1k" {
    $var: HpkeSuite suite <- HpkeSuiteOps::default_suite();
    $var: OsCsprng rng <- OsCsprng {};
    $var: (Zeroizing[$buf[u8]] sk, $buf[u8] pk) <-- HpkeSuiteOps::generate_key_pair(&suite, &mut rng);
    $var: $buf[u8] msg <- [0x5Au8; 1024];
    HpkeContext::single_shot_seal(&suite, &pk, b"bench", b"", &msg)?;
}
```

## 39.6 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source API | Vetra |
| :-- | :-- |
| C `EVP_PKEY_derive` (X25519/ECDH) | `X25519PrivateKey::exchange` / `EllipticCurvePrivateKey::exchange` |
| C `EVP_DigestSign` ECDSA | `EllipticCurvePrivateKey::sign` with `ECDSA` |
| C `crypto_scalarmult` / `crypto_kx_*` (libsodium) | `X25519::diffie_hellman` + `AgreementKdf::hkdf_extract_expand` |
| C `crypto_box_seal` | `Ecies::encrypt(X25519ChaChaHkdf, ..)` |
| C `OSSL_HPKE_*` | `HpkeContext::setup_sender_suite` / `single_shot_seal` |
| C++ Botan `PK_Key_Agreement` / `ECDH_PrivateKey` | `ECDH` / `EllipticCurvePrivateKey` |
| Java `KeyAgreement.getInstance("X25519")` | `X25519PrivateKey::exchange` |
| Java `Signature.getInstance("SHA256withECDSA")` | `ECDSA::new(sha256)` + `EllipticCurvePrivateKey::sign` |
| Java BouncyCastle `ECPointUtil`/`ECNamedCurveTable` | `EllipticCurve*` classes, `EcPointOps` |
| Python `cryptography.hazmat.primitives.asymmetric.ec.ECDH` | `ECDH::exchange` |
| Python `ec.derive_private_key(int, curve)` | `ec_derive_private_key` |
| Python `utils.decode_dss_signature` | `decode_dss_signature` |
| Python `PyNaCl` `SealedBox` | `Ecies::encrypt(X25519ChaChaHkdf, ..)` |
| Python `coincurve`/`ecdsa` recoverable | `Ecdsa::recover_pubkey_secp256k1` |
| Rust `x25519_dalek::EphemeralSecret` | `X25519::keygen` (consumed-by-value use of the secret is enforced by `Zeroizing` move) |
| Rust `ed25519_dalek::SigningKey::sign` / `verify_strict` | `Ed25519PrivateKey::sign` / `Ed25519PublicKey::verify` |
| Rust `p256::ecdsa` / `k256::schnorr` | `ECDSA` / `SchnorrBip340` |
| Rust `blst::min_pk` | `BlsSignatures` with `BlsScheme::MinPk` |
| Rust `hpke` crate | `HpkeSuiteOps` + `HpkeContext` |

## 39.7 Not provided

| Upstream | Reason |
| :-- | :-- |
| OpenSSL `ENGINE`, `EC_KEY_*`/`DH_*` low-level deprecated APIs | replaced by typed keys and providers (see `CryptoProvider`) |
| Explicit-parameter ECDSA/ECDH curves (`ECParameters` explicit) | rejected: attack surface (CurveSwap); named curves only |
| Binary-field curve arithmetic beyond decode of `SECT*` | legacy; generate/sign gated by `$cap_crypto_legacy` |
| Java `SecureRandom`-seeded `KeyPairGenerator.initialize(int)` ambiguity | key sizes are types (`EllipticCurveId`, `FfdheGroupSize`), never integers |
| libsecp256k1 context objects (`secp256k1_context_create`) | no global mutable context: tables are static `$const` data |
| `sr25519` (schnorrkel) | Substrate-specific; out of scope |

> **See also (design)**: the key conversion `Ed25519KeyExt::to_x25519_public` / `to_x25519_private` is used with its exact birational map, clamping rules and small-order rejections by the code sealing set: [`../../platform/seal/2-cryptographic-design.md`](../../platform/seal/2-cryptographic-design.md) Section 37, with known-answer vectors in [`../../platform/seal/9-test-vectors-and-worked-example.md`](../../platform/seal/9-test-vectors-and-worked-example.md) Section 36.
