# STANDARD HASHING & PROBABILISTIC DATA STRUCTURES LIBRARY ($std::hash)

- **NOTE**: This specification defines the complete Standard Hashing & Probabilistic Data Structures Library (`$std::hash`, aliased as `$std::digest`). It provides the hashing *traits* (`Hasher`, `BuildHasher`, `HashStable`), high-speed non-cryptographic hashers (xxHash3, MurmurHash3, CityHash, FNV-1a, wyhash, SipHash-1-3/2-4, FoldHasher), checksums (CRC-8/16/32/32C/64 families, Adler-32), hash combination, consistent hashing (jump hash, rendezvous, Maglev, hash ring), and probabilistic structures (Bloom, blocked Bloom, counting Bloom, Cuckoo, XOR filter, HyperLogLog, Count-Min Sketch, Space-Saving top-k, MinHash, SimHash). For cryptographic collision/preimage-resistant hashes (`SHA-2`, `SHA-3`/`SHAKE`, `BLAKE3`, `Poseidon2`), MACs, Merkle proofs, and `HKDF`/`Argon2id`, see [`$std::crypto::hash`](../crypto/std-crypto-hash-kdf-library.md).
- **NOTE (execution model)**: every function in this document is pure-local `COMPUTE` (no blocking, no SYNC-GATE; the hardware `CRC32`/`PCLMULQDQ`/`PMULL` instructions are ordinary arithmetic, not gates). The only `ASYNC` operations are the `*_async` bulk forms that read from a `$tier3_cxl` / `$tier4_zram` / `$tier5_storage` backed buffer or file (`hash_file_async`, `bulk_build_async`, `reserve_async`): they return `$handle[...]` and complete via `$intr` / `$intr_cycle`. Errors use `HashError` (band `E14240..E14259`, Section 9.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code (engine-only dunders are in the closed registry of [`dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md)).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (receivers)**: stateful types in this document write explicit `&self` / `&mut self` receivers (the dominant existing form in this file); the owner has not yet chosen the final receiver notation (see `R2-A3-09`).

## TABLE OF CONTENTS

1. Architecture & Sub-Namespace Layout
2. Hashing Traits: `Hasher`, `BuildHasher`, `HashStable`, `hash_combine`
3. High-Speed Non-Cryptographic Hashers (xxHash3, MurmurHash3, CityHash, FNV-1a, wyhash, SipHash, FoldHasher)
4. Checksums: CRC-8/16/32/32C/64 families, Adler-32
5. Consistent Hashing & Partition Routing (jump hash, rendezvous, Maglev, hash ring)
6. Probabilistic Membership Structures (Bloom, Blocked Bloom, Counting Bloom, Cuckoo, XOR filter)
7. Cardinality, Frequency & Similarity Sketches (HyperLogLog, Count-Min, Space-Saving, MinHash, SimHash)
8. Formal State Machine: Bloom Filter Lifecycle (`$stmac`)
9. Extended API Reference: Streaming, Bounds, Errors, Thread-Safety
10. Export Declarations (`$export`)
11. Worked Examples
12. Parity & Migration Tables
13. Tests & Benchmarks (`$test:` / `$bench:`)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::hash` provides line-rate non-cryptographic hashing and sub-linear probabilistic approximations:

| Sub-Namespace | Algorithmic Scope | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::hash::traits`** | `Hasher`, `BuildHasher`, `HashStable`, `Hash128`, `hash_combine`, `DefaultBuildHasher` | none (value-level) |
| **`$std::hash::xxh3`** | xxHash3 64-bit and 128-bit hashing operating at RAM bandwidth (15 GB/s) | `$vmem.$tier0_cache` |
| **`$std::hash::murmur`** | MurmurHash3 32-bit and 128-bit distribution algorithms | `$vmem.$tier0_cache` |
| **`$std::hash::city`** | CityHash32/64/128 (v1.1) | `$vmem.$tier0_cache` |
| **`$std::hash::simple`** | FNV-1a 32/64, wyhash, `FoldHasher` (fast, seeded, hash-table grade) | `$vmem.$tier0_cache` |
| **`$std::hash::siphash`** | SipHash-1-3 (default for tables) and SipHash-2-4 (keyed PRF for adversarial input) | `$vmem.$tier0_cache` |
| **`$std::hash::crc`** | Hardware instruction set CRC32-C (SSE4.2/ARMv8), CRC-32 (IEEE), CRC-64 family, CRC-16/CRC-8 families, Adler-32 | CPU Hardware Pipeline |
| **`$std::hash::consistent`** | `jump_hash`, `RendezvousHasher`, `MaglevTable`, `HashRing` | `$vmem.$tier2_dram` |
| **`$std::hash::bloom`** | Bloom, Blocked Bloom, Counting Bloom (space-efficient set membership approximation) | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::hash::cuckoo`** | Cuckoo Filter (probabilistic set filter supporting item deletions) | `$vmem.$tier2_dram` |
| **`$std::hash::xorfilter`** | Static XOR / binary-fuse filter (immutable, smaller than Bloom) | `$vmem.$tier2_dram` |
| **`$std::hash::hll`** | HyperLogLog++ (cardinality estimation of distinct elements) | `$vmem.$tier0_cache` (Register bank) |
| **`$std::hash::sketch`** | Count-Min Sketch, Space-Saving top-k, MinHash, SimHash (frequency / similarity estimation) | `$vmem.$tier2_dram` |

`$vmem` has six canonical tiers (`$tier0_cache` .. `$tier5_storage`); tier aliases resolve per [`containers-and-constants.md`](../../conventions/containers-and-constants.md). Structures larger than the working set of `$tier0_cache` (a Bloom filter of `> 256 KiB`, a CMS of `> 1 MiB`) allocate on `$tier2_dram`; `BloomFilter.place(tier)` may later migrate the slab to `$tier3_cxl` (ASYNC, logical addresses unchanged).

### 1.1 Which hasher for which job

| Need | Use | Why | Do not use |
| :--- | :--- | :--- | :--- |
| Hash table key, attacker-controlled keys | `SipHasher13` (the `DefaultBuildHasher`) | keyed, random seed per table, HashDoS-resistant | `XxHash3`, `Fnv1a` (seed recoverable) |
| Hash table key, trusted keys | `FoldHasher` or `XxHash3` | 1-2 cycles/byte short keys | `Crc32c` (poor avalanche) |
| Bulk integrity of data in flight | `Crc32c`, `Crc64Nvme` | hardware assisted, detects burst errors | any hash that is not CRC-class (CRCs give burst-error guarantees) |
| Fingerprint for dedup (non-adversarial) | `XxHash3.hash128` | 128-bit, `2^-64` birthday threshold at `2^64` items | `Crc32c` |
| Anything adversarial or security relevant | [`$std::crypto::hash`](../crypto/std-crypto-hash-kdf-library.md) | collision/preimage resistance | everything in this file |
| Stable on-disk / wire format ids | any hasher with the `HashStable` marker (Section 2.3) | output frozen across versions | `DefaultBuildHasher` (randomized) |

---

# 2. HASHING TRAITS: `Hasher`, `BuildHasher`, `HashStable`, `hash_combine`

## 2.1 `Hasher` and `BuildHasher`

`Hasher` is the streaming interface implemented by every incremental hash in the library; `BuildHasher` constructs fresh hashers (carrying the seed/key) and is what container type parameters such as `HashMap[K, V, H]` (see [`std-collections-library.md`](std-collections-library.md)) accept.

```vetra
$trait: Hasher {
    $fn:"write"(&mut self, &$buf[u8] bytes) -> void;
    $fn:"write_u8"(&mut self, u8 v) -> void { self.write(&v.to_le_bytes()); }
    $fn:"write_u16"(&mut self, u16 v) -> void { self.write(&v.to_le_bytes()); }
    $fn:"write_u32"(&mut self, u32 v) -> void { self.write(&v.to_le_bytes()); }
    $fn:"write_u64"(&mut self, u64 v) -> void { self.write(&v.to_le_bytes()); }
    $fn:"write_u128"(&mut self, u128 v) -> void { self.write(&v.to_le_bytes()); }
    $fn:"write_usize"(&mut self, u64 v) -> void { self.write_u64(v); }       # always 8 bytes: layout-independent
    $fn:"write_str"(&mut self, &str s) -> void { self.write(s.as_bytes()); self.write_u8(0xFFu8); }   # prefix-free
    $fn:"finish"(&self) -> u64;                                              # does not consume: may be called repeatedly
}

$trait: BuildHasher {
    $type: Hasher_: Hasher;
    $fn:"build_hasher"(&self) -> Self::Hasher_;
    $fn:"hash_one"[T: Hashable](&self, &T value) -> u64 {
        $var: Self::Hasher_ h <- self.build_hasher();
        value.hash(&mut h);
        $ret h.finish();
    }
}

$trait: HashStable: Hasher { }      # marker: finish() output is frozen for a given (algorithm, seed): safe to persist
```

| Rule | Behaviour |
| :--- | :--- |
| Multi-byte writes are little-endian | identical output on x86-64, ARM64 and big-endian targets (a deliberate deviation from C++ `std::hash`, whose output is implementation-defined) |
| `write_str` appends `0xFF` | `("ab","c")` and `("a","bc")` hash differently (the byte `0xFF` never occurs in valid UTF-8); mirrors Rust `Hasher::write_str` |
| Length prefixing | slices/`$list`/`$buf` of `T` write `len as u64` first, then each element; an `Option[T]` writes the discriminant `u8` first |
| `finish(&self)` is idempotent | calling it twice returns the same value; further `write*` calls continue the stream (Rust `Hasher` semantics) |
| `HashStable` hashers | `XxHash3Stream`, `MurmurHash3`, `CityHash`, `Fnv1a*`, `Wyhash`, `SipHasher13/24` *when constructed with an explicit key*, and all CRCs. `DefaultBuildHasher` and `FoldHasher::randomized()` are NOT stable |
| `Hashable` contract | `a == b` implies `hash(a) == hash(b)` for any `Hasher`; floats hash their canonicalized bit pattern (`-0.0` and `+0.0` both hash as `+0.0`, all NaN payloads hash as the quiet NaN `0x7FF8000000000000`) and are not `Equatable`-total, so `f64` is `Hashable` only through `OrderedFloat` |

```vetra
$class: "DefaultBuildHasher" {                  # SipHash-1-3, per-instance random 128-bit key from the OS CSPRNG
    $fn:"new"() -> DefaultBuildHasher;          # draws key via $std::random::os_entropy (one-time; no SYNC-GATE after init)
    $fn:"with_key"(u64 k0, u64 k1) -> DefaultBuildHasher;     # deterministic (tests, reproducible builds)
}
```

`DefaultBuildHasher` is the Vetra analogue of Rust's `RandomState` and Python's per-process `PYTHONHASHSEED` randomization: each table created with `new()` has its own key, so an attacker cannot precompute colliding keys offline. Under `--deterministic` (reproducible builds, see the CLI docs) the key is derived from the build seed instead.

## 2.2 `hash_combine` and ordered/unordered aggregates

```vetra
$fn:"hash_combine"(u64 seed, u64 h) -> u64;                   # boost-style 64-bit mix: seed ^ (h + 0x9E3779B97F4A7C15 + (seed << 12) + (seed >> 4))
$fn:"hash_ordered"[I: Iterator[Item: u64]](I hashes) -> u64;   # sequence-sensitive fold over hash_combine
$fn:"hash_unordered"[I: Iterator[Item: u64]](I hashes) -> u64; # commutative: wrapping sum of splitmix64(h); used for sets/maps
```

`hash_unordered` makes `HashSet[T]: Hashable` possible without sorting (the sum is order independent and each element is first scrambled so `{1,2}` and `{0,3}` do not collide through additive structure). Complexity `O(n)`, zero allocation.

## 2.3 Stability levels

| Level | Meaning | Examples |
| :--- | :--- | :--- |
| **frozen** | identical output forever for identical input and parameters; covered by known-answer tests in the stdlib test-suite | `XxHash3`, `MurmurHash3`, `CityHash`, `Crc*`, `Adler32`, `Fnv1a*`, `Wyhash` (final v4.2 constants), keyed `SipHasher*` |
| **stable-within-major** | may change in a new major library version | `FoldHasher` (fixed-seed form) |
| **unstable** | per-process random | `DefaultBuildHasher::new()`, `FoldHasher::randomized()` |

---

# 3. HIGH-SPEED NON-CRYPTOGRAPHIC HASHERS ($std::hash::*)

## 3.1 xxHash3 Engine (`XxHash3`)
State-of-the-art vector hash algorithm designed for modern SIMD architectures. Input sizes are handled by length class: `0..16 B` (branch-free overlapping loads), `17..128 B`, `129..240 B`, and `> 240 B` (the 1024-byte stripe loop over a 192-byte default secret using AVX-512 / AVX2 / NEON lanes, falling back to 64-bit SWAR):

```vetra
$struct: Hash128 {
    u64 low64;
    u64 high64;

    $fn:"to_bytes_be"(&self) -> $arr[u8, 16];       # canonical big-endian (high64 first), as printed by xxh128sum
    $fn:"from_bytes_be"(&$arr[u8, 16] b) -> Hash128;
    $fn:"to_hex"(&self) -> string;                  # 32 lowercase hex chars
}

$class: "XxHash3" {
    $fn:"hash64"(&$buf[u8] input) -> u64;
    $fn:"hash64_with_seed"(&$buf[u8] input, u64 seed) -> u64;
    $fn:"hash64_with_secret"(&$buf[u8] input, &$buf[u8] secret) -> Result[u64, HashError];    # secret >= 136 B (XXH3_SECRET_SIZE_MIN)
    $fn:"hash128"(&$buf[u8] input) -> Hash128;
    $fn:"hash128_with_seed"(&$buf[u8] input, u64 seed) -> Hash128;
    $fn:"derive_secret"(u64 seed) -> $arr[u8, 192];  # same as XXH3_generateSecret_fromSeed
    $fn:"hash64_async"(&$buf[u8] input_far, u64 seed <- 0u) -> $handle[u64];   # ASYNC: input lives on a far tier; streams 64 KiB windows
}
```

Properties: `hash64(&[]) == 0x2D06800538D394C2`. The 64-bit and 128-bit variants use different finalizers and are independent of each other; never truncate a `hash128` result to obtain a `hash64`. Memory: zero heap, `< 1 KiB` stack. Complexity `O(n)`; bulk throughput ~ memory bandwidth (15 GB/s measured per core on a 5 GHz AVX-512 core, 6-10 GB/s on AVX2/NEON).

## 3.2 MurmurHash3 32/128-Bit Non-Cryptographic Hasher (`$std::hash::murmur`)
Implements the `$std::hash::murmur` sub-namespace promised in Section 1 for bloom filters, distributed partition routing, and hash tables:

```vetra
$class: "MurmurHash3" {
    $fn:"hash32"(&$buf[u8] input, u32 seed) -> u32;                  # MurmurHash3_x86_32
    $fn:"hash128_x86"(&$buf[u8] input, u32 seed) -> $arr[u32, 4];    # MurmurHash3_x86_128 (x86-compatible, 32-bit friendly)
    $fn:"hash128_x64"(&$buf[u8] input, u32 seed) -> Hash128;         # MurmurHash3_x64_128
    $fn:"fmix32"(u32 h) -> u32;                                      # finalizer exposed: integer scrambling
    $fn:"fmix64"(u64 k) -> u64;
}
```

Bit-exact with the reference SMHasher implementation on little-endian and big-endian (reads are explicit LE). `hash32(&[], 0) == 0`, `hash32(&[], 1) == 0x514E28B7`. `fmix64` is a bijection on `u64`, so it is also the recommended integer-key mixer when the keys are already unique.

## 3.3 CityHash (`$std::hash::city`)
Google CityHash v1.1 for table keys and fingerprints (not security relevant, no seed-independence guarantee):

```vetra
$obj: CityHash {
    $fn:"hash32"(&$buf[u8] data) -> u32;
    $fn:"hash64"(&$buf[u8] data) -> u64;
    $fn:"hash64_with_seed"(&$buf[u8] data, u64 seed) -> u64;
    $fn:"hash64_with_seeds"(&$buf[u8] data, u64 seed0, u64 seed1) -> u64;
    $fn:"hash128"(&$buf[u8] data) -> Hash128;
    $fn:"hash128_with_seed"(&$buf[u8] data, Hash128 seed) -> Hash128;
    $fn:"fingerprint64"(&$buf[u8] data) -> u64;          # frozen: stable across versions and platforms (CityHash64 v1.1)
}
```

## 3.4 FNV-1a, wyhash and FoldHasher (`$std::hash::simple`)

```vetra
$class: "Fnv1a32" { $fn:"hash"(&$buf[u8] data) -> u32; $fn:"new"() -> Fnv1a32; }   # implements Hasher + HashStable
   # offset 0x811C9DC5, prime 0x01000193
$class: "Fnv1a64" { $fn:"hash"(&$buf[u8] data) -> u64; $fn:"new"() -> Fnv1a64; }   # implements Hasher + HashStable
   # offset 0xCBF29CE484222325, prime 0x100000001B3
$class: "Wyhash"  {                                     # wyhash final v4.2
    $fn:"hash"(&$buf[u8] data, u64 seed <- 0u) -> u64;
    $fn:"hash_u64"(u64 a, u64 b) -> u64;                # the 128-bit multiply-fold primitive (mum)
}
$class: "FoldHasher" {                                  # multiply-fold hasher tuned for 8..32 byte keys
    $fn:"fixed"(u64 seed) -> FoldHasher;                # deterministic
    $fn:"randomized"() -> FoldHasher;                   # seed from OS entropy once per instance
}
```

Notes: FNV-1a is byte-at-a-time (~1 B/cycle) and kept for interop with external formats (e.g. FNV-hashed identifiers in file formats, DNS cache keys) rather than for speed; `Fnv1a32("a") == 0xE40C292C`, `Fnv1a64("a") == 0xAF63DC4C8601EC8C`. `Fnv1a*` has poor low-bit avalanche for short numeric keys: do not use as the only mix before `hash & (cap - 1)` table indexing; fold with `fmix64`.

## 3.5 SipHash (`$std::hash::siphash`)

```vetra
$class: "SipHasher13" {                       # c = 1 compression round, d = 3 finalization rounds: default table hash
    $fn:"new_with_key"(u64 k0, u64 k1) -> SipHasher13;
    $fn:"hash"(&$buf[u8] data, u64 k0, u64 k1) -> u64;
    # implements Hasher + HashStable (keyed)
}
$class: "SipHasher24" {                       # reference SipHash-2-4: keyed PRF / MAC-grade for short inputs
    $fn:"new_with_key"(u64 k0, u64 k1) -> SipHasher24;
    $fn:"hash"(&$buf[u8] data, u64 k0, u64 k1) -> u64;
    $fn:"hash128"(&$buf[u8] data, u64 k0, u64 k1) -> Hash128;     # SipHash-2-4-128 variant
    # implements Hasher + HashStable (keyed)
}
```

SipHash is **not** a collision-resistant hash and not a general MAC; it is a PRF for short, hash-table-style inputs. KAT: key `00 01 .. 0F`, empty message, SipHash-2-4 = `0x726FDB47DD0E0E31`.

---

# 4. CHECKSUMS: CRC FAMILIES & ADLER-32 ($std::hash::crc)

## 4.1 Hardware CRC32-C Accelerator (`Crc32c`)
Executes dedicated single-cycle CPU instructions (`crc32q` on x86-64 SSE4.2, `crc32cx` on AArch64). Large buffers use three interleaved 3-way streams combined with carry-less multiply (`PCLMULQDQ` / `PMULL`) to hide the 3-cycle instruction latency, reaching ~30 GB/s/core on modern x86-64; scalar targets use slicing-by-8 tables:

```vetra
$class: "Crc32c" {
    $fn:"compute"(&$buf[u8] data) -> u32;
    $fn:"update"(u32 previous_crc, &$buf[u8] data) -> u32;               # previous_crc is a finalized value; update re-enters the stream
    $fn:"combine"(u32 crc_a, u32 crc_b, u64 len_b) -> u32;               # CRC(A || B) from CRC(A), CRC(B), |B|: O(log len_b) (zlib crc32_combine analogue)
    $fn:"hardware_available"() -> bool;
}
```

## 4.2 The CRC catalogue

One parameterized engine implements every CRC in the Rocksoft model (`width`, `poly`, `init`, `refin`, `refout`, `xorout`); the named classes below are preset instances with a frozen parameter set and known-answer check value over the ASCII bytes `"123456789"`:

| Class | Width | Poly | Init | RefIn/Out | XorOut | Check | Used by |
| :--- | :-: | :--- | :--- | :-: | :--- | :--- | :--- |
| `Crc32` (IEEE 802.3) | 32 | `0x04C11DB7` | `0xFFFFFFFF` | yes | `0xFFFFFFFF` | `0xCBF43926` | zlib, gzip, PNG, Ethernet |
| `Crc32c` (Castagnoli) | 32 | `0x1EDC6F41` | `0xFFFFFFFF` | yes | `0xFFFFFFFF` | `0xE3069283` | iSCSI, ext4, SCTP, Btrfs, RocksDB |
| `Crc64Xz` | 64 | `0x42F0E1EBA9EA3693` | `0xFFFF...` | yes | `0xFFFF...` | `0x995DC9BBDF1939FA` | xz, Redis |
| `Crc64Ecma182` | 64 | `0x42F0E1EBA9EA3693` | `0` | no | `0` | `0x6C40DF5F0B497347` | ECMA-182 / DLT-1 tape |
| `Crc64Nvme` | 64 | `0xAD93D23594C93659` | `0xFFFF...` | yes | `0xFFFF...` | `0xAE8B14860A799888` | NVMe end-to-end protection |
| `Crc16Arc` | 16 | `0x8005` | `0` | yes | `0` | `0xBB3D` | Modbus-like framing, LHA |
| `Crc16CcittFalse` | 16 | `0x1021` | `0xFFFF` | no | `0` | `0x29B1` | X.25 variants, Bluetooth |
| `Crc16Xmodem` | 16 | `0x1021` | `0` | no | `0` | `0x31C3` | XMODEM, `binascii.crc_hqx` init=0 |
| `Crc8` | 8 | `0x07` | `0` | no | `0` | `0xF4` | SMBus PEC |
| `Crc8Maxim` | 8 | `0x31` | `0` | yes | `0` | `0xA1` | 1-Wire |

```vetra
$class: "Crc32" { $fn:"compute"(&$buf[u8] d) -> u32; $fn:"update"(u32 prev, &$buf[u8] d) -> u32; $fn:"combine"(u32 a, u32 b, u64 len_b) -> u32; }
$class: "Crc64" {                                        # ECMA-182 / NVMe CRC64 selector via Crc64Variant
    $fn:"compute"(&$buf[u8] data) -> u64;                # Crc64Variant::Nvme (default)
    $fn:"compute_variant"(Crc64Variant v, &$buf[u8] data) -> u64;
    $fn:"update"(u64 prev_crc, &$buf[u8] data) -> u64;
    $fn:"combine"(u64 a, u64 b, u64 len_b) -> u64;
}
$enum: Crc64Variant : u8 { Nvme = 0, Xz = 1, Ecma182 = 2 }
$class: "CrcCustom" {                                    # arbitrary Rocksoft-model CRC (widths 1..64)
    $fn:"new"(u8 width, u64 poly, u64 init, bool refin, bool refout, u64 xorout) -> Result[CrcCustom, HashError];
    $fn:"compute"(&self, &$buf[u8] data) -> u64;
    $fn:"table"(&self) -> &$arr[u64, 256];               # generated at construction, O(256 * width/8)
}
$class: "Adler32" {                                       # RFC 1950: a = 1 + sum(bytes) mod 65521, b = sum(a) mod 65521
    $fn:"compute"(&$buf[u8] data) -> u32;                 # Adler32("Wikipedia") == 0x11E60398
    $fn:"update"(u32 prev, &$buf[u8] data) -> u32;        # defers the modulo every 5552 bytes (NMAX) -> SIMD friendly
    $fn:"combine"(u32 a, u32 b, u64 len_b) -> u32;
}
```

`Crc16Xmodem.compute` is the `binascii.crc_hqx(data, 0)` equivalent; `$std::encoding::HexCodec.crc32` delegates to `Crc32`. A CRC detects all single-bit errors, all double-bit errors within the generator period, every odd number of bit errors for polynomials divisible by `(x + 1)`, and every burst up to `width` bits; it is **not** tamper-evident.

---

# 5. CONSISTENT HASHING & PARTITION ROUTING ($std::hash::consistent)

| Algorithm | Space | Lookup | On node add/remove | Supports weights / arbitrary removal | Reference |
| :--- | :-: | :-: | :--- | :-: | :--- |
| `jump_hash(key, buckets)` | `O(1)` | `O(ln n)` | moves `1/(n+1)` of keys, only append/pop-last bucket | no | Lamping and Veach 2014 |
| `RendezvousHasher` (HRW) | `O(n)` ids | `O(n)` | minimal movement, any node | yes (weighted: `-w / ln(h)`) | Thaler and Ravishankar 1998 |
| `MaglevTable` | `O(M)`, prime `M >= 100 n` | `O(1)` | near-minimal, equal load (`<= 1.1x`) | weights | Google Maglev 2016 |
| `HashRing` (Ketama style) | `O(n * v)` | `O(log(n v))` | minimal | weights via virtual nodes `v` | Karger et al. 1997 |

```vetra
$fn:"jump_hash"(u64 key, u32 num_buckets) -> u32;                       # num_buckets == 0 is a contract violation ($panic); checked form: try_jump_hash -> Result[u32, HashError] (ERR_HASH_INVALID_PARAMS)
$fn:"try_jump_hash"(u64 key, u32 num_buckets) -> Result[u32, HashError];

$class: "RendezvousHasher"[N: Hashable] {
    $fn:"new"() -> RendezvousHasher[N];
    $fn:"add_node"(&mut self, N node, f64 weight <- 1.0) -> void;
    $fn:"remove_node"(&mut self, &N node) -> bool;
    $fn:"pick"(&self, &$buf[u8] key) -> Option[&N];
    $fn:"pick_n"(&self, &$buf[u8] key, u32 n) -> $list[&N];             # top-n scores: replica placement
}

$class: "MaglevTable"[N: Hashable] {
    $fn:"build"($list[N] nodes, u32 table_size <- 65537u) -> Result[MaglevTable[N], HashError];   # table_size must be prime
    $fn:"lookup"(&self, &$buf[u8] key) -> &N;
    $fn:"rebuild_async"(&self, $list[N] new_nodes) -> $handle[Result[MaglevTable[N], HashError]];  # ASYNC for very large M
}

$class: "HashRing"[N: Hashable] {
    $fn:"new"(u32 vnodes_per_weight <- 160u) -> HashRing[N];
    $fn:"add"(&mut self, N node, u32 weight <- 1u) -> void;
    $fn:"remove"(&mut self, &N node) -> bool;
    $fn:"locate"(&self, &$buf[u8] key) -> Option[&N];
    $fn:"locate_n"(&self, &$buf[u8] key, u32 n) -> $list[&N];           # n distinct physical nodes clockwise
}
```

All four hash keys with `XxHash3.hash64_with_seed`; the seed is part of the routing contract (two services routing the same keys must agree on it). These structures are the placement primitives used by the sharding code in [`std-dataloader-and-tensordata-library.md`](../ml-dl/std-dataloader-and-tensordata-library.md) and the swarm/hub docs.

---

# 6. PROBABILISTIC MEMBERSHIP STRUCTURES ($std::hash::bloom, cuckoo, xorfilter)

## 6.1 Space-Efficient Bloom Filter (`BloomFilter`)
Determines whether an element definitely is not in a set or might be in a set. Sizing: `m = ceil(-n ln p / (ln 2)^2)` bits, `k = round((m / n) ln 2)`; the `k` probe positions are produced by double hashing `g_i(x) = h1(x) + i * h2(x) mod m` from one `XxHash3.hash128` evaluation (Kirsch-Mitzenmacher), so insert/query cost is one hash plus `k` bit probes:

```vetra
$class: "BloomFilter"[T: Hashable] {
    $field: $buf[u64]: bitset;
    $field: u64 bit_count;
    $field: u32 num_hash_functions;
    $field: u64 seed;
    $field: u64 inserted;                     # approximate count (items inserted, duplicates counted)

    $fn:"new"(u64 expected_elements, f64 false_positive_rate) -> Result[BloomFilter[T], HashError];
    $fn:"with_bits"(u64 bit_count, u32 k) -> Result[BloomFilter[T], HashError];
    $fn:"insert"(&mut self, &T item) -> bool;                       # returns true if any bit changed (item was definitely new)
    $fn:"contains"(&self, &T item) -> bool;
    $fn:"insert_batch"(&mut self, &$buf[T] items) -> u64;           # prefetches probe lines; returns number of newly set items
    $fn:"contains_batch"(&self, &$buf[T] items, &mut $buf[bool] out) -> void;
    $fn:"clear"(&mut self) -> void;
    $fn:"union_with"(&mut self, &BloomFilter[T] other) -> Result[$void, HashError];       # bitwise OR (same m, k, seed)
    $fn:"intersect_with"(&mut self, &BloomFilter[T] other) -> Result[$void, HashError];   # bitwise AND: upper-bounds true intersection
    $fn:"estimated_items"(&self) -> f64;                            # -(m/k) ln(1 - X/m), X = popcount
    $fn:"estimated_fpp"(&self) -> f64;                              # (X/m)^k
    $fn:"fill_ratio"(&self) -> f64;
    $fn:"to_bytes"(&self) -> $buf[u8];                              # versioned wire format (magic "VBF1", m, k, seed, words LE)
    $fn:"from_bytes"(&$buf[u8] b) -> Result[BloomFilter[T], HashError];
    $fn:"place"(&mut self, $vmem_tier tier) -> $handle[Result[$void, HashError]];            # ASYNC tier migration
}
```

Sizing table (`p` = false-positive probability):

| `p` | bits per element `m/n` | `k` | 1M elements |
| :-: | :-: | :-: | :-: |
| `0.1` | 4.79 | 3 | 0.57 MiB |
| `0.01` | 9.59 | 7 | 1.14 MiB |
| `0.001` | 14.38 | 10 | 1.71 MiB |
| `1e-6` | 28.76 | 20 | 3.43 MiB |

## 6.2 Blocked Bloom Filter (`BlockedBloomFilter`)
One cache-line (512-bit) block is selected by the first hash, then all `k` bits are set inside that block: one cache miss per operation instead of `k`, SIMD-parallel probe with a single `AVX-512` compare, at the price of ~1.2-1.5x more bits for the same `p`.

```vetra
$class: "BlockedBloomFilter"[T: Hashable] {
    $fn:"new"(u64 expected_elements, f64 false_positive_rate) -> Result[BlockedBloomFilter[T], HashError];
    $fn:"insert"(&mut self, &T item) -> bool;
    $fn:"contains"(&self, &T item) -> bool;
    $fn:"union_with"(&mut self, &BlockedBloomFilter[T] other) -> Result[$void, HashError];
    $fn:"block_count"(&self) -> u64;
}
```

## 6.3 Counting Bloom Filter (`CountingBloomFilter`)
4-bit saturating counters per slot (nibble-packed, 16 slots per `u64`) provide `remove`. A counter that saturates at 15 is *sticky*: it is never decremented (preventing false negatives), and `saturated_slots()` reports how many exist.

```vetra
$class: "CountingBloomFilter"[T: Hashable] {
    $fn:"new"(u64 expected_elements, f64 false_positive_rate) -> Result[CountingBloomFilter[T], HashError];
    $fn:"insert"(&mut self, &T item) -> void;
    $fn:"remove"(&mut self, &T item) -> bool;               # false if any of the k counters was already 0 (item cannot be present)
    $fn:"contains"(&self, &T item) -> bool;
    $fn:"saturated_slots"(&self) -> u64;
}
```

## 6.4 Dynamic Cuckoo Filter (`CuckooFilter`)
Supports insertions, lookups, and explicit deletions of items using partial-key cuckoo hashing (Fan et al. 2014): buckets of 4 slots, 16-bit fingerprints by default, alternate bucket `i2 = i1 xor hash(fingerprint)`, load factor up to ~95%, false-positive rate `~ 2b / 2^f = 8 / 65536 = 1.2e-4` for `f = 16`, `b = 4`:

```vetra
$class: "CuckooFilter"[T: Hashable] {
    $fn:"new"(u64 capacity) -> CuckooFilter[T];             # capacity rounded up to power-of-two buckets; fingerprint 16 bit
    $fn:"with_fingerprint_bits"(u64 capacity, u8 bits) -> Result[CuckooFilter[T], HashError];     # bits in 4..=32
    $fn:"insert"(&mut self, &T item) -> bool;               # false when the 500-kick relocation chain is exhausted (filter must grow; state unchanged)
    $fn:"contains"(&self, &T item) -> bool;
    $fn:"delete"(&mut self, &T item) -> bool;               # only items previously inserted may be deleted (otherwise false negatives for others)
    $fn:"count"(&self) -> u64;
    $fn:"load_factor"(&self) -> f64;
    $fn:"grow"(&mut self) -> Result[$void, HashError];      # doubles buckets; rebuilds from fingerprints (stash re-inserted)
}
```

## 6.5 XOR / Binary-Fuse Filter (`XorFilter`, `BinaryFuseFilter`)
Immutable, constructed from a complete key set in `O(n)` expected time by hypergraph peeling; `8.5 * n` bits (`XorFilter8`, `p ~ 2^-8`) / `~9.1 n` bits (`BinaryFuse8`) or `1.23 f n` for fingerprint width `f` -- about 30% smaller than a Bloom filter at the same `p`, with exactly three memory probes per query.

```vetra
$class: "BinaryFuseFilter"[T: Hashable] {
    $fn:"build"(&$buf[T] keys, u8 fingerprint_bits <- 8u) -> Result[BinaryFuseFilter[T], HashError];   # duplicates must be removed first (dedup_sorted helper); peeling failure retries 10 seeds
    $fn:"bulk_build_async"(&$buf[T] keys_far, u8 fingerprint_bits <- 8u) -> $handle[Result[BinaryFuseFilter[T], HashError]];   # ASYNC (large sets)
    $fn:"contains"(&self, &T item) -> bool;
    $fn:"size_in_bytes"(&self) -> u64;
}
```
`ERR_HASH_FILTER_CONSTRUCTION_FAILED` is returned when 10 successive seeds fail to peel (almost always duplicate keys).

---

# 7. CARDINALITY, FREQUENCY & SIMILARITY SKETCHES ($std::hash::hll, sketch)

## 7.1 HyperLogLog++ Distinct Cardinality Estimator (`HyperLogLog`)
Estimates the number of distinct elements. Precision parameter `p` (4..=18) selects `m = 2^p` registers; relative standard error `1.04 / sqrt(m)`: `p = 14` gives `m = 16384` registers, **0.81%** error. Registers hold a 6-bit rank (0..=64-p+1), so the dense form is packed (`12 KiB` for `p = 14`; an unpacked `u8` layout would take 16 KiB and is available as `HllLayout::Unpacked` for SIMD merge speed). Below ~`m * 5 / 4` distinct items the sparse representation (sorted 32-bit `(index, rank)` encodings, 25-bit precision) is used, as in Google's HyperLogLog++; estimator bias is corrected with the empirical tables for `p = 4..18` and LinearCounting below the threshold:

```vetra
$enum: HllLayout : u8 { Packed6 = 0, Unpacked = 1 }

$class: "HyperLogLog" {
    $field: $buf[u8]: registers;               # dense layout; empty while sparse
    $field: u8 precision;                      # p

    $fn:"new"() -> HyperLogLog;                                     # p = 14, packed, sparse start
    $fn:"with_precision"(u8 p, HllLayout layout <- HllLayout::Packed6) -> Result[HyperLogLog, HashError];
    $fn:"add"[T: Hashable](&mut self, &T item) -> void;             # XxHash3.hash64 then rank of the trailing bits
    $fn:"add_hash"(&mut self, u64 h) -> void;                       # caller-supplied 64-bit hash
    $fn:"estimate_cardinality"(&self) -> u64;
    $fn:"standard_error"(&self) -> f64;
    $fn:"merge"(&mut self, &HyperLogLog other) -> Result[$void, HashError];   # max per register; different p: the higher p is folded down
    $fn:"intersect_estimate"(&self, &HyperLogLog other) -> u64;              # inclusion-exclusion; error grows as the overlap shrinks
    $fn:"clear"(&mut self) -> void;
    $fn:"to_bytes"(&self) -> $buf[u8];  $fn:"from_bytes"(&$buf[u8] b) -> Result[HyperLogLog, HashError];
}
```

## 7.2 Count-Min Sketch Heavy-Hitter Frequency Estimator (`$std::hash::sketch`)
Implements the `CountMinSketch` heavy-hitter frequency estimation matrix. The estimate never undercounts; with probability `>= 1 - delta` it overcounts by at most `eps * N` where `N` is the total inserted weight. `w = ceil(e / eps)`, `d = ceil(ln(1 / delta))`; e.g. `eps = 0.001`, `delta = 0.01` gives `w = 2719`, `d = 5` (13,595 counters, 106 KiB at 8 B/counter):

```vetra
$enum: CmsCounter : u8 { U16 = 0, U32 = 1, U64 = 2 }

$class: "CountMinSketch" {
    $field: $buf[u64] counter_matrix;
    $field: u32 depth_rows;
    $field: u32 width_cols;
    $field: u64 total_weight;

    $fn:"new"(f64 epsilon, f64 delta) -> Result[CountMinSketch, HashError];
    $fn:"with_dims"(u32 depth, u32 width, CmsCounter counter <- CmsCounter::U64) -> Result[CountMinSketch, HashError];
    $fn:"add"(&mut self, &$buf[u8] item, u64 count) -> void;               # saturating add (ERR_HASH_COUNTER_OVERFLOW reported via saturated_cells())
    $fn:"add_conservative"(&mut self, &$buf[u8] item, u64 count) -> void;  # conservative update: only raises counters equal to the current minimum (tighter overestimate)
    $fn:"estimate_frequency"(&self, &$buf[u8] item) -> u64;
    $fn:"merge"(&mut self, &CountMinSketch other) -> Result[$void, HashError];
    $fn:"decay"(&mut self, f64 factor) -> void;                            # multiply all counters (sliding-window approximations)
    $fn:"saturated_cells"(&self) -> u64;
    $fn:"inner_product"(&self, &CountMinSketch other) -> Result[u64, HashError];   # join-size estimate
}
```

## 7.3 Space-Saving Top-K (`TopK`)
Metwally et al. stream-summary: `k` counters (hash map plus min-heap, or the bucket-list `O(1)` form), deterministic guarantee that every item with true frequency `> N / k` is reported; each counter carries an `error` bound:

```vetra
$struct: TopKEntry[T] { T item; u64 count; u64 error; }
$class: "TopK"[T: Hashable + Equatable] {
    $fn:"new"(u32 k) -> Result[TopK[T], HashError];
    $fn:"offer"(&mut self, T item, u64 weight <- 1u) -> Option[T];          # returns the evicted item if one was replaced
    $fn:"top"(&self, u32 n) -> $list[TopKEntry[T]];                         # descending by count
    $fn:"merge"(&mut self, &TopK[T] other) -> void;                         # Agarwal et al. mergeable summaries
}
```

## 7.4 MinHash and SimHash (similarity)

```vetra
$class: "MinHash" {                                          # estimates Jaccard similarity with error ~ 1/sqrt(num_perm)
    $fn:"new"(u32 num_perm <- 128u, u64 seed <- 1u) -> MinHash;
    $fn:"update"(&mut self, &$buf[u8] token) -> void;
    $fn:"jaccard"(&self, &MinHash other) -> Result[f64, HashError];
    $fn:"merge"(&mut self, &MinHash other) -> Result[$void, HashError];     # union signature (elementwise min)
    $fn:"lsh_bands"(&self, u32 bands) -> Result[$list[u64], HashError];     # band hashes for LSH bucketing; bands * rows == num_perm
}
$class: "SimHash64" {                                        # Charikar fingerprint: similar documents differ in few bits
    $fn:"fingerprint"[I: Iterator[Item: (&$buf[u8], i32)]](I weighted_features) -> u64;
    $fn:"distance"(u64 a, u64 b) -> u32 { $ret (a ^ b).count_ones(); }       # Hamming distance
}
```

---

# 8. FORMAL STATE MACHINE: BLOOM FILTER LIFECYCLE ($stmac)

The allocation, population, and saturation lifecycle of a Bloom filter is modeled by **`bloom_filter_lifecycle_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.
- The FSM is advisory/diagnostic (it drives `W_HASH_BLOOM_SATURATED` telemetry through the `$decorators` hooks of [`std-decorators-library.md`](std-decorators-library.md)); the data path does not branch on it.

```vetra
# Definition of individual state structs
$struct: $state_bloom_uninit {
    $id: 0;
    $name: "BLOOM_UNINITIALIZED";
    $desc: "Filter parameters and false-positive target unassigned";
}

$struct: $state_bloom_bitset_allocated {
    $id: 1;
    $name: "BITSET_ALLOCATED";
    $desc: "Optimal bit array and hash function count computed and allocated";
}

$struct: $state_bloom_inserting {
    $id: 2;
    $name: "ITEM_INSERTING";
    $desc: "Computing $k$ hash digests and setting corresponding bits";
}

$struct: $state_bloom_querying {
    $id: 3;
    $name: "MEMBERSHIP_QUERYING";
    $desc: "Checking bits at $k$ hash positions for set containment";
}

$struct: $state_bloom_saturation_warning {
    $id: 4;
    $name: "SATURATION_WARNING";
    $desc: "Inserted elements exceeded expected count; false positive rate degraded";
}

$struct: $state_bloom_cleared_reset {
    $id: 5;
    $name: "BLOOM_BITSET_ZERO_RESET";
    $desc: "Bitset zeroed via SIMD AVX-512 store for next epoch window";
}

# State machine declaration
$stmac: ($name <- "bloom_filter_lifecycle_fsm"; $model <- "probabilistic-filter") {
    $current_state: &$state_bloom_uninit;

    $transition: ($from <- &$state_bloom_uninit, $to <- &$state_bloom_bitset_allocated, $guard <- (allocated == true)) {
        $current_state <- &$state_bloom_bitset_allocated;
    }

    $transition: ($from <- &$state_bloom_bitset_allocated, $to <- &$state_bloom_inserting, $guard <- (insert_called == true)) {
        $current_state <- &$state_bloom_inserting;
    }

    $transition: ($from <- &$state_bloom_inserting, $to <- &$state_bloom_inserting, $guard <- (has_more_items == true)) {
        $current_state <- &$state_bloom_inserting;
    }

    $transition: ($from <- &$state_bloom_inserting, $to <- &$state_bloom_querying, $guard <- (query_called == true)) {
        $current_state <- &$state_bloom_querying;
    }

    $transition: ($from <- &$state_bloom_inserting, $to <- &$state_bloom_saturation_warning, $guard <- (element_count_exceeded == true)) {
        $current_state <- &$state_bloom_saturation_warning;
    }

    $transition: ($from <- &$state_bloom_saturation_warning, $to <- &$state_bloom_cleared_reset, $guard <- (epoch_rotated == true)) {
        $current_state <- &$state_bloom_cleared_reset;
    }
}
```

> **Cryptographic Hashing & `hashlib` Parity**: `std-hash-library.md` provides fast non-cryptographic hashes (`XxHash3`, `MurmurHash3`, `CityHash`, `Crc32c`) and probabilistic sketches. For cryptographic digests (`SHA-2`, `SHA-3`, `BLAKE2`, `BLAKE3`, `SM3`), XOFs (`SHAKE128`/`256`), Python `hashlib` parity (`Hashlib`), streaming PyCA `Hash` / `XOFHash`, MACs, KDFs, and `HOTP`/`TOTP`, see [`std-crypto-hash-kdf-library.md`](../crypto/std-crypto-hash-kdf-library.md) (`$std::crypto::hash`).

---

# 9. EXTENDED API REFERENCE: STREAMING, BOUNDS, ERRORS & PARITY (`$std::hash`)

## 9.1 Streaming `XxHash3Stream`, `Crc64` and file hashing

```vetra
$class: "XxHash3Stream" {
    $fn:"new"(u64 seed <- 0u) -> XxHash3Stream;
    $fn:"new_with_secret"(&$buf[u8] secret) -> Result[XxHash3Stream, HashError];   # ERR_HASH_UNSUPPORTED_SEED_LENGTH if secret < 136 B
    $fn:"update"(&mut self, &$buf[u8] chunk) -> void;
    $fn:"digest64"(&self) -> u64;
    $fn:"digest128"(&self) -> Hash128;
    $fn:"reset"(&mut self) -> void;
}

$fn:"hash_file_async"(&str path, HashAlgo algo, u64 seed <- 0u) -> $handle[Result[HashDigest, HashError]];   # ASYNC: streams 1 MiB windows from $tier5_storage
$enum: HashAlgo : u8 { Xxh3_64, Xxh3_128, Murmur3_x64_128, City64, City128, Crc32, Crc32c, Crc64Nvme, Adler32 }
$enum: HashDigest { D32(u32), D64(u64), D128(Hash128) }
```

`XxHash3Stream` buffers up to one 256-byte stripe-set internally (`< 600 B` of state); chunking never changes the result (`digest(update(a) ++ update(b)) == hash(a ++ b)` for every split point; verified by the property test in Section 13).

## 9.2 Probabilistic Sizing Formulas, Complexity & Edge Cases

| Structure | Space Formula | Time (Insert / Query) | Mergeable? | Edge Cases |
| :--- | :--- | :-: | :-: | :--- |
| `BloomFilter` | `m = ceil(-n * ln(p) / (ln 2)^2)` bits; `k = round((m/n) * ln 2)` | O(k) | Yes (bitwise OR, same `m, k, seed`) | `n == 0` or `p <= 0.0` / `p >= 1.0` returns `ERR_HASH_INVALID_PARAMS`; zero false negatives; `k` clamped to `1..=32`; `m` rounded up to a multiple of 512 |
| `BlockedBloomFilter` | as Bloom x ~1.3 | O(1) cache lines | Yes | block count rounded to power of two |
| `CountingBloomFilter` | `4 m` bits | O(k) | Yes (saturating add) | removing an absent item may fail silently when counters collide: only remove what was inserted |
| `CuckooFilter` | `capacity` rounded up to power-of-two 4-slot buckets; `f` bits per slot | O(1) worst-case query, O(1) amort insert | No | `insert` returns `false` when relocation chain exceeds 500 kicks; never `delete` an uninserted item; inserting the same item more than `2b = 8` times fails |
| `BinaryFuseFilter` | `~1.13 f n` bits | O(1) (3 probes) | No | immutable; duplicate keys fail construction |
| `HyperLogLog` | `p = 14`: 12 KiB packed (16 KiB unpacked), sparse below `~5m/4` items | O(1) | Yes (`max` per register) | Uses sparse encoding then LinearCounting below `2.5 * m` and bias tables to `5 * m`; 64-bit hash makes the large-range correction of the 32-bit paper unnecessary |
| `CountMinSketch` | `w = ceil(e / eps)`, `d = ceil(ln(1 / delta))` (`8*w*d` B at U64) | O(d) | Yes (`+` per cell, same dims and seeds) | `eps <= 0` or `delta <= 0` or `delta >= 1` returns `ERR_HASH_INVALID_PARAMS`; `merge` dimension mismatch returns `ERR_HASH_MERGE_MISMATCH` |
| `TopK` | `k` counters | O(1) amortised | Yes | guarantee only for items with frequency `> N/k` |
| `MinHash` | `num_perm` x u64 | O(num_perm) per token | Yes | Jaccard error `~ 1/sqrt(num_perm)` |

## 9.3 Error Codes: the `HashError` enum

The legacy ordinal ids `ERR_HASH_001`..`ERR_HASH_006` are now the named variants of one registered enum. Per error doc §8.9 the old ordinals are names only, kept in the mapping column.

```vetra
@error_band("E14240..E14259")
$enum: HashError : u16 {
    ERR_HASH_INVALID_PARAMS             = 14240,   # legacy ERR_HASH_001
    ERR_HASH_MERGE_MISMATCH             = 14241,   # legacy ERR_HASH_002
    ERR_HASH_CUCKOO_TABLE_FULL          = 14242,   # legacy ERR_HASH_003
    ERR_HASH_ALLOCATION_FAILED          = 14243,   # legacy ERR_HASH_004
    ERR_HASH_COUNTER_OVERFLOW           = 14244,   # legacy ERR_HASH_005
    ERR_HASH_UNSUPPORTED_SEED_LENGTH    = 14245,   # legacy ERR_HASH_006
    ERR_HASH_FILTER_CONSTRUCTION_FAILED = 14246,   # BinaryFuse/XOR peeling failed after 10 seeds
    ERR_HASH_INVALID_SERIALIZED         = 14247    # from_bytes: bad magic/version/length/checksum
}
```

| Legacy | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_HASH_001` | `ERR_HASH_INVALID_PARAMS` | `false_positive_rate` not in `(0, 1)`, `epsilon <= 0`, `delta <= 0`, `expected_elements == 0`, `p` outside `4..=18`, `num_buckets == 0`, non-prime Maglev size, CRC width outside `1..=64` |
| `ERR_HASH_002` | `ERR_HASH_MERGE_MISMATCH` | `CountMinSketch.merge`, Bloom union/intersection, `MinHash.merge` with differing dimensions/seeds/`num_perm` |
| `ERR_HASH_003` | `ERR_HASH_CUCKOO_TABLE_FULL` | `CuckooFilter` relocation limit (500 kicks) exceeded in `grow()` re-insertion |
| `ERR_HASH_004` | `ERR_HASH_ALLOCATION_FAILED` | `$vmem.$tier2_dram` allocation failed for oversized bitset/matrix (`try_` forms return it, infallible `new` forms `$panic`) |
| `ERR_HASH_005` | `ERR_HASH_COUNTER_OVERFLOW` | reported by checked sketch variants (`add_checked`) when a cell would exceed the counter width; the unchecked forms saturate |
| `ERR_HASH_006` | `ERR_HASH_UNSUPPORTED_SEED_LENGTH` | secret/seed buffer length invalid for seeded streaming variant (xxh3 secret `< 136 B`) |

Legacy tolerance: `CuckooFilter.insert` returns `bool` (not `Result`) because failure is an expected capacity signal; `grow()` and bulk builders return `HashError`.

## 9.4 Thread-Safety, Hardware Notes & Parity

- **Stateless hashers** (`XxHash3`, `MurmurHash3`, `CityHash`, `Crc*`, `Adler32`, `Wyhash`, `jump_hash`) are pure, wait-free, and `Send + Sync`. `XxHash3Stream` and probabilistic structures (`BloomFilter`, `CuckooFilter`, `HyperLogLog`, `CountMinSketch`, ...) are `Send` and `Sync` for `&self` queries; concurrent writes require `$std::sync::RwLock` or thread-local sketches combined via `merge()`. `AtomicBloomFilter[T]` (the same bit array with `fetch_or(Relaxed)` inserts) is lock-free for concurrent `insert`/`contains` because bit-setting is monotone.
- **Hardware acceleration**: `Crc32c` lowers to `crc32q` (x86-64 SSE4.2) / `crc32cx` (AArch64); `Crc64*` use `PCLMULQDQ` (x86-64) / `PMULL` (AArch64) 128-byte folding; `XxHash3` lowers to AVX2/AVX-512/NEON vector lanes for inputs `> 240 B`; bit counts use `POPCNT` / `CNT`. ISA detection happens once at program start through the capability table; output is bit-identical on every path (verified by the dispatch-equivalence test in Section 13).
- **Determinism / numerics**: every frozen hasher defines results for any input length and alignment (unaligned loads are explicit-LE reads); estimators (`estimated_items`, HLL, CMS) use `f64` with the operation order fixed in the spec (no fused-multiply-add contraction in the estimator formulas), so estimates are bit-reproducible across x86-64 and ARM64.
- **Security note**: all `$std::hash` functions are **non-cryptographic**; use `$std::crypto::hash` (`BLAKE3`, `SHA-256`) or the keyed `SipHasher13` (default `HashMap` hasher) for adversarial/HashDoS inputs.
- **Memory**: no hasher allocates; structures allocate exactly once (`new`) plus once per `grow()`; `to_bytes` allocates the output buffer.

---

# 10. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        XxHash3,
        XxHash3Stream,
        MurmurHash3,
        CityHash,
        Fnv1a32,
        Fnv1a64,
        Wyhash,
        FoldHasher,
        SipHasher13,
        SipHasher24,
        DefaultBuildHasher,
        Crc32,
        Crc32c,
        Crc64,
        CrcCustom,
        Adler32,
        RendezvousHasher,
        MaglevTable,
        HashRing,
        BloomFilter,
        BlockedBloomFilter,
        CountingBloomFilter,
        CuckooFilter,
        BinaryFuseFilter,
        HyperLogLog,
        CountMinSketch,
        TopK,
        MinHash,
        SimHash64
    };
    $trait: { Hasher, BuildHasher, HashStable };
    $fn: { hash_combine, hash_ordered, hash_unordered, jump_hash, try_jump_hash, hash_file_async };
    $struct: {
        Hash128,
        TopKEntry,
        $state_bloom_uninit,
        $state_bloom_bitset_allocated,
        $state_bloom_inserting,
        $state_bloom_querying,
        $state_bloom_saturation_warning,
        $state_bloom_cleared_reset
    };
    $enum: { HashError, HashAlgo, HashDigest, Crc64Variant, HllLayout, CmsCounter };
    $stmac: {
        bloom_filter_lifecycle_fsm
    }
}
```

---

# 11. WORKED EXAMPLES

## 11.1 High-Performance Distinct Unique Visitor Counting (HyperLogLog)
```vetra
at $env:$path::$default <- "std.hash" get { "HyperLogLog" }

$fn:"count_daily_active_users"($list[string] user_identifiers) -> void {
    $var: HyperLogLog hll <- HyperLogLog.new();

    for (uid in user_identifiers) {
        hll.add(&uid);
    }

    u64 distinct_users <- hll.estimate_cardinality();
    $std::io::println("Estimated unique users: {distinct_users} (Standard Error < 1%)");
}
```

## 11.2 Sharded rollups: per-shard HLL, merged centrally
```vetra
at $env:$path::$default <- "std.hash" get { "HyperLogLog", "HashError", "XxHash3" }

$fn:"merge_shards"(&$list[HyperLogLog] shards) -> Result[u64, HashError] {
    $var: HyperLogLog total <- HyperLogLog.new();
    for (s in shards) { total.merge(s)?; }          # max per register: order independent, idempotent
    $ret Ok(total.estimate_cardinality());
}
```

## 11.3 Cache admission with a Bloom filter ("seen twice" rule) and a stable on-disk digest
```vetra
at $env:$path::$default <- "std.hash" get { "BloomFilter", "Crc32c", "HashError" }

$struct: AdmissionGate { BloomFilter[u64] seen; u64 admitted; }

$fn:"make_gate"() -> Result[AdmissionGate, HashError] {
    $ret Ok(AdmissionGate { seen: BloomFilter[u64].new(2_000_000u, 0.001)?, admitted: 0u });
}

# Returns true when the key was already (probably) seen once: admit it into the cache.
$fn:"should_admit"(&mut AdmissionGate g, u64 key) -> bool {
    $if (g.seen.contains(&key)) { g.admitted <- g.admitted + 1u; $ret true; }
    g.seen.insert(&key);
    $ret false;
}

$fn:"page_checksum"(&$buf[u8] page) -> u32 { $ret Crc32c.compute(page); }   # on-disk frozen format: HashStable
```

## 11.4 Heavy hitters with Count-Min plus Space-Saving
```vetra
at $env:$path::$default <- "std.hash" get { "CountMinSketch", "TopK", "HashError" }

$fn:"top_talkers"(&$list[string] flows) -> Result[$list[TopKEntry[string]], HashError] {
    $var: TopK[string] tk <- TopK[string].new(32u)?;
    $var: CountMinSketch cms <- CountMinSketch.new(0.001, 0.01)?;
    for (f in flows) {
        cms.add_conservative(f.as_bytes(), 1u);
        tk.offer(f.clone(), 1u);
    }
    $ret Ok(tk.top(10u));
}
```

---

# 12. PARITY & MIGRATION TABLES

| Feature | C / C++ | Python | Rust | Java | Vetra (`$std::hash`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Fast hash | `xxHash` / `absl::Hash` / `std::hash` | `zlib.crc32`, built-in `hash()` | `xxhash-rust`, `twox-hash`, `ahash`, `rustc-hash` | Guava `Hashing.murmur3_*`, `Objects.hash` | `XxHash3`, `MurmurHash3`, `CityHash`, `Wyhash`, `FoldHasher`, `Fnv1a*` |
| Hasher trait | `std::hash<T>` specialisation | `__hash__` | `Hash` / `Hasher` / `BuildHasher` | `hashCode()` | `Hashable` / `Hasher` / `BuildHasher` |
| Randomised table hash | `-` (libstdc++ identity) | `PYTHONHASHSEED` SipHash-1-3 | `RandomState` (SipHash-1-3) | `HashMap` tree-bins | `DefaultBuildHasher` (SipHash-1-3, per-instance key) |
| Checksums | `zlib crc32/adler32`, `crc32c` | `zlib.crc32/adler32`, `binascii.crc_hqx` | `crc32fast`, `crc`, `adler` | `java.util.zip.CRC32/CRC32C/Adler32` | `Crc32`, `Crc32c`, `Crc64`, `CrcCustom`, `Adler32`, `Crc16*` |
| Bloom / Cuckoo | `-` | `pybloom` (3rd-party) | `bloomfilter`, `cuckoofilter` | Guava `BloomFilter` | `BloomFilter`, `BlockedBloomFilter`, `CountingBloomFilter`, `CuckooFilter`, `BinaryFuseFilter` |
| Cardinality / Sketch | `-` | `datasketch` | `hyperloglog`, `streaming_algorithms` | Apache DataSketches, stream-lib | `HyperLogLog`, `CountMinSketch`, `TopK`, `MinHash`, `SimHash64` |
| Consistent hashing | `-` | `uhashring` | `hashring`, `jump-consistent-hash` | Guava `Hashing.consistentHash` | `jump_hash`, `HashRing`, `RendezvousHasher`, `MaglevTable` |
| Crypto hashes | OpenSSL `EVP_Digest*` | `hashlib` | `sha2`, `blake3` | `MessageDigest` | [`$std::crypto::hash`](../crypto/std-crypto-hash-kdf-library.md) |

Not provided (by design): Python's `hash()` identity semantics for `int`/`str` (replaced by `Hashable`), Java's `hashCode()` contract of 32-bit values (hashes are 64-bit), C++ `std::hash` implementation-defined output (output is specified), a GIL-style global hash seed (seeds are per instance).

---

# 13. TESTS & BENCHMARKS (`$test:` / `$bench:`)

- **Distribution & avalanche tests**: verify `XxHash3` and `MurmurHash3` pass SMHasher avalanche (`~50%` bit flip per 1-bit input change) and `HyperLogLog` stays within `3σ` (`< 2.5%` at `p = 14`) across `10^2`..`10^7` distinct keys.
- **Known-answer tests**: every row of the CRC catalogue (Section 4.2) against `"123456789"`; SipHash-2-4 reference vector; `Adler32("Wikipedia")`; `Fnv1a32("a")`; `Fnv1a64("a")`; `MurmurHash3.hash32(&[], 1)`.
- **Dispatch equivalence**: run each hasher with `--isa=scalar`, `avx2`, `avx512`, `neon` and assert identical output on 0..4096-byte inputs at every alignment 0..63.
- **Streaming equivalence**: for random split points, `XxHash3Stream` equals one-shot `hash64`; `Crc32c.update` chaining equals `compute`; `Crc32c.combine(crc(a), crc(b), len(b)) == crc(a ++ b)`.

```vetra
at $env:$path::$default <- "std.hash" get { "BloomFilter", "XxHash3", "Crc32c", "Crc64", "Crc64Variant", "Adler32", "Fnv1a32", "SipHasher24", "HyperLogLog", "CountMinSketch" }

$fn:"verify_bloom_no_false_negatives"(&$list[string] keys) -> bool {
    $var: BloomFilter[string] bf <- BloomFilter[string].new(keys.len() + 1u, 0.01).unwrap();
    for (k in keys) { bf.insert(&k); }
    for (k in keys) { if (!bf.contains(&k)) { $ret false; } }
    $ret true;
}

$test: "crc_catalogue_check_values" {
    $var: &$buf[u8] s <- "123456789".as_bytes();
    $assert(Crc32c.compute(s) == 0xE3069283u32);
    $assert(Crc64.compute_variant(Crc64Variant::Xz, s) == 0x995DC9BBDF1939FAu64);
    $assert(Crc64.compute_variant(Crc64Variant::Nvme, s) == 0xAE8B14860A799888u64);
    $assert(Adler32.compute("Wikipedia".as_bytes()) == 0x11E60398u32);
    $assert(Fnv1a32.hash("a".as_bytes()) == 0xE40C292Cu32);
}

$test: "siphash24_reference_vector_empty" {
    $assert(SipHasher24.hash(&[], 0x0706050403020100u64, 0x0F0E0D0C0B0A0908u64) == 0x726FDB47DD0E0E31u64);
}

$test: "cms_never_undercounts" {
    $var: CountMinSketch c <- CountMinSketch.new(0.01, 0.01).unwrap();
    for (i in 0..1000u64) { c.add(&i.to_le_bytes(), 3u); }
    for (i in 0..1000u64) { $assert(c.estimate_frequency(&i.to_le_bytes()) >= 3u); }
}

$test: "hll_within_three_sigma_1e6" {
    $var: HyperLogLog h <- HyperLogLog.new();
    for (i in 0..1_000_000u64) { h.add(&i); }
    $var: f64 err <- (h.estimate_cardinality() as f64 - 1.0e6).abs() / 1.0e6;
    $assert(err < 0.025);
}

$bench: "xxh3_hash64_short_64B"(iterations: 100, warmup: 10) {
    $var: $buf[u8] b <- $buf[u8].filled(64u, 0xA5u8);
    black_box(XxHash3.hash64(&b));
}

$bench: "crc32c_bulk_64KiB"(iterations: 50, warmup: 5) {
    $var: $buf[u8] b <- $buf[u8].filled(65536u, 0x5Au8);
    black_box(Crc32c.compute(&b));
}
```
