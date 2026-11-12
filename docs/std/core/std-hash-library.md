# STANDARD HASHING & PROBABILISTIC DATA STRUCTURES LIBRARY ($std::hash)

- **NOTE**: This specification defines the complete Standard Hashing & Probabilistic Data Structures Library (`$std::hash`, aliased as `$std::digest`). It provides high-speed non-cryptographic hashing (xxHash3, MurmurHash3, CityHash, hardware CRC32-C) and probabilistic structures (Bloom Filter, Cuckoo Filter, Count-Min Sketch, HyperLogLog). For cryptographic collision/preimage-resistant hashes (`SHA-2`, `SHA-3`/`SHAKE`, `BLAKE3`, `Poseidon2`), MACs, Merkle proofs, and `HKDF`/`Argon2id`, see [`$std::crypto::hash`](../crypto/std-crypto-hash-kdf-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::hash` provides line-rate non-cryptographic hashing and sub-linear probabilistic approximations:

| Sub-Namespace | Algorithmic Scope | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::hash::xxh3`** | xxHash3 64-bit and 128-bit hashing operating at RAM bandwidth (15 GB/s) | `$vmem.$tier0_cache` |
| **`$std::hash::murmur`** | MurmurHash3 32-bit and 128-bit distribution algorithms | `$vmem.$tier0_cache` |
| **`$std::hash::crc`** | Hardware instruction set CRC32-C (SSE4.2/ARMv8) and CRC64 | CPU Hardware Pipeline |
| **`$std::hash::bloom`** | Bloom Filter (space-efficient set membership approximation) | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::hash::cuckoo`** | Cuckoo Filter (probabilistic set filter supporting item deletions) | `$vmem.$tier2_dram` |
| **`$std::hash::hll`** | HyperLogLog (cardinality estimation of distinct elements) | `$vmem.$tier0_cache` (Register bank) |
| **`$std::hash::sketch`** | Count-Min Sketch (frequency estimation of stream tokens) | `$vmem.$tier2_dram` |

---

# 2. HIGH-SPEED NON-CRYPTOGRAPHIC HASHERS ($std::hash::*)

## 1. xxHash3 Engine (`XxHash3`)
State-of-the-art vector hash algorithm designed for modern SIMD architectures:
```vetra
$struct: Hash128 {
    u64 low64;
    u64 high64;
}

$class: "XxHash3" {
    $fn:"hash64"(&$buf[u8] input) -> u64;
    $fn:"hash64_with_seed"(&$buf[u8] input, u64 seed) -> u64;
    $fn:"hash128"(&$buf[u8] input) -> Hash128;
    $fn:"hash128_with_seed"(&$buf[u8] input, u64 seed) -> Hash128;
}
```

## 1B. MurmurHash3 32/128-Bit Non-Cryptographic Hasher (`$std::hash::murmur`)
Implements the `$std::hash::murmur` sub-namespace promised in Section 1 for bloom filters, distributed partition routing, and hash tables:
```vetra
$class: "MurmurHash3" {
    $fn:"hash32"(&$buf[u8] input, u32 seed) -> u32;
    $fn:"hash128_x64"(&$buf[u8] input, u32 seed) -> Hash128;
}
```

## 2. Hardware CRC32-C Accelerator (`Crc32c`)
Executes dedicated single-cycle CPU instructions (`CRC32` on x86/ARM):
```vetra
$class: "Crc32c" {
    $fn:"compute"(&$buf[u8] data) -> u32;
    $fn:"update"(u32 previous_crc, &$buf[u8] data) -> u32;
}
```

---

# 3. PROBABILISTIC DATA STRUCTURES ($std::hash::bloom, cuckoo & hll)

## 1. Space-Efficient Bloom Filter (`BloomFilter`)
Determines whether an element definitely is not in a set or might be in a set:
```vetra
$class: "BloomFilter"[T: Hashable] {
    $field: $buf[u64]: bitset;
    $field: u64 bit_count;
    $field: u32 num_hash_functions;

    $fn:"new"(u64 expected_elements, f64 false_positive_rate) -> BloomFilter[T];
    $fn:"insert"(&T item) -> void;
    $fn:"contains"(&T item) -> bool;
    $fn:"clear"() -> void;
}
```

## 2. Dynamic Cuckoo Filter (`CuckooFilter`)
Supports insertions, lookups, and explicit deletions of items using partial-key cuckoo hashing:
```vetra
$class: "CuckooFilter"[T: Hashable] {
    $fn:"new"(u64 capacity) -> CuckooFilter[T];
    $fn:"insert"(&T item) -> bool;
    $fn:"contains"(&T item) -> bool;
    $fn:"delete"(&T item) -> bool;
}
```

## 3. HyperLogLog Distinct Cardinality Estimator (`HyperLogLog`)
Estimates the number of distinct elements with standard error $< 1\%$ using $12$ KB of memory:
```vetra
$class: "HyperLogLog" {
    $field: $arr[u8, 16384]: registers; # 2^14 registers = 16KB

    $fn:"new"() -> HyperLogLog;
    $fn:"add"[T: Hashable](&T item) -> void;
    $fn:"estimate_cardinality"() -> u64;
    $fn:"merge"(&HyperLogLog other) -> void;
}
```

---

## 4. Count-Min Sketch Heavy-Hitter Frequency Estimator (`$std::hash::sketch`)
Implements the `CountMinSketch` heavy-hitter frequency estimation matrix promised in Section 1:
```vetra
$class: "CountMinSketch" {
    $field: $buf[u64] counter_matrix;
    $field: u32 depth_rows;
    $field: u32 width_cols;

    $fn:"new"(f64 epsilon, f64 delta) -> CountMinSketch;
    $fn:"add"(&$buf[u8] item, u64 count) -> void;
    $fn:"estimate_frequency"(&$buf[u8] item) -> u64;
    $fn:"merge"(&CountMinSketch other) -> Result<void, string>;
}
```

---

# 4. FORMAL STATE MACHINE: BLOOM FILTER LIFECYCLE ($stmac)

The allocation, population, and saturation lifecycle of a Bloom filter is modeled by **`bloom_filter_lifecycle_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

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

$obj: CityHash {
    $fn:"hash32"(&$buf[u8] data) -> u32;
    $fn:"hash64"(&$buf[u8] data) -> u64;
    $fn:"hash64_with_seed"(&$buf[u8] data, u64 seed) -> u64;
    $fn:"hash128"(&$buf[u8] data) -> Hash128;
    $fn:"hash128_with_seed"(&$buf[u8] data, Hash128 seed) -> Hash128;
}
```

> **Cryptographic Hashing & `hashlib` Parity**: `std-hash-library.md` provides fast non-cryptographic hashes (`XxHash3`, `MurmurHash3`, `CityHash`, `Crc32c`) and probabilistic sketches. For cryptographic digests (`SHA-2`, `SHA-3`, `BLAKE2`, `BLAKE3`, `SM3`), XOFs (`SHAKE128`/`256`), Python `hashlib` parity (`Hashlib`), streaming PyCA `Hash` / `XOFHash`, MACs, KDFs, and `HOTP`/`TOTP`, see [`std-crypto-hash-kdf-library.md`](../crypto/std-crypto-hash-kdf-library.md) (`$std::crypto::hash`).

---

# 5. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        XxHash3,
        MurmurHash3,
        CityHash,
        Crc32c,
        BloomFilter,
        CuckooFilter,
        HyperLogLog,
        CountMinSketch
    };
    $struct: {
        Hash128,
        $state_bloom_uninit,
        $state_bloom_bitset_allocated,
        $state_bloom_inserting,
        $state_bloom_querying,
        $state_bloom_saturation_warning,
        $state_bloom_cleared_reset
    };
    $stmac: {
        bloom_filter_lifecycle_fsm
    }
}
```

---

# 6. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. High-Performance Distinct Unique Visitor Counting (HyperLogLog)
```vetra
at $env:$path::$default <- "std.hash" get { "HyperLogLog" }

$fn:"count_daily_active_users"($list<string> user_identifiers) -> void {
    $var: HyperLogLog hll <- HyperLogLog.new();

    for (uid in user_identifiers) {
        hll.add(uid);
    }

    u64 distinct_users <- hll.estimate_cardinality();
    $std::io::println("Estimated unique users: {distinct_users} (Standard Error < 1%)");
}
```
