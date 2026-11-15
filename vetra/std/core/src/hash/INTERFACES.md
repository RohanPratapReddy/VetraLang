# Hash module: interfaces and conventions

Facade `../hash.vtra`, parts in this folder. Import `$import: $sc::hash;` (compile with `--root sc=<vetra>/std/core/src`; the import root name `std` is rejected by the bootstrap compiler, so the root is called `sc`). Every part also imports on its own, for example `$import: $sc::hash::crc;`.

## Conventions of the concrete subset (until generics, results and traits exist)

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `&$buf[u8]` input | `&[uint8]` (a string literal converts to it) | none, same type |
| `u32`, `u16`, `u8` results | `uint64` holding the value (the result is below 2^32 for 32 bit hashers) | when the narrow types return unchanged through the compiler ABI |
| `u64`, `u128` | `uint64`, `Hash128 { low64, high64 }` | `Hash128` stays |
| `Result[T, HashError]` | status `int64` (0 success) plus out parameter `&T` | payload enums and generics |
| `HashError` codes | statuses 1 = `ERR_HASH_INVALID_PARAMS` (E14240), 2 = `ERR_HASH_MERGE_MISMATCH` (E14241), 3 = `ERR_HASH_INVALID_SERIALIZED` (E14247) | the registered enum |
| classes with methods | functions named `hash_<family>_<method>` and a record for state | classes |
| `f64` parameters (sizing from a false positive rate, `decay`) | not provided; callers give bit counts and dimensions | float rung |

## Names of the exported functions

`bytes`: `hash_load_le32/le64/be32/be64`, `hash_store_le32/le64/be32/be64`, `hash_rotl32/rotr32/rotl64/rotr64`, `hash_mul128`, `Hash128`, `hash128_make/to_bytes_be/from_bytes_be/to_hex`.
`simple`: `hash_simple_fnv32[_update|_init]`, `hash_simple_fnv64[_update|_init]`.
`murmur`: `hash_murmur_fmix32/fmix64/hash32/hash128_x64/hash128_x86`.
`siphash`: `SipState`, `hash_siphash_init/write/finish/finish128`, `hash_siphash13`, `hash_siphash24`, `hash_siphash24_128`.
`xxhash`: `hash_xxh3_hash64[_seed|_secret]`, `hash_xxh3_hash128[_seed]`, `hash_xxh3_derive_secret`.
`crc`: `CrcModel`, `hash_crc_new/compute/update/combine/catalogue`, `hash_crc_crc32[_update|_combine]`, `hash_crc_crc32c[...]`, `hash_crc_crc64[...]`, `hash_crc_crc16_hqx`, `hash_adler32[_update|_combine]`, the `HASH_CRC_*` catalogue ids.
`consistent`: `hash_consistent_jump`, `hash_consistent_try_jump`, `hash_consistent_rendezvous`, `hash_consistent_ring_build`, `hash_consistent_ring_lookup`.
`filters`: `BloomFilter`, `CountingBloom`, `CountMin` and their `hash_bloom_*`, `hash_cbloom_*`, `hash_cms_*` functions.
`traits`: `hash_traits_combine/splitmix64/ordered/unordered`, `hash_traits_sip_write_*`.
`sketch`: `TopK`, `MinHash`, `hash_topk_*`, `hash_minhash_*`, `hash_simhash_*`.
`digest_sha256`, `digest_sha512`: `Sha256`, `Sha512`, `hash_sha256_*`, `hash_sha512_*`, `hash_sha384_*`.

All functions are pure computation on caller storage: nothing allocates, nothing calls the operating system. Offsets and slices are bounds checked by the language; a hash function never traps on any input.

## What this module expects from others

Nothing: the hash module has no dependency on `mem`, `errors` or `strings_format`. The encoding module imports `hash::crc` for `crc32` and `crc_hqx` (doc section 4.2 of the encoding document).

## Relation to the seed library

`bootstrap/lib/hash.vtra` (names `hash_fnv1a64`, `hash_fnv1a32`, `hash_sha256`) stays untouched because the compiler tests depend on it. This module uses distinct names (`hash_simple_*`, `hash_sha256_*`) so both can be imported into one program.
