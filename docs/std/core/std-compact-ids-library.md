# COMPACT IDENTIFIERS LIBRARY ($std::compact_ids)

- **NOTE**: One function module for short, URL-safe and time-ordered identifier strings. Source libraries merged here: ulid-py and the Rust and JavaScript ULID libraries (26 character time ordered ids), shortuuid (UUID in a 57 character alphabet), nanoid (random pool ids), plus the base conversion helpers of base-n libraries. It builds on `std-uuid-ids-library.md` (the 128 bit value comes from there) and `std-crypto-math-rng-library.md` (random bytes); the module itself is pure `COMPUTE`.
- **NOTE**: Snake_case, no brand names in identifiers. Entropy and the clock are inputs, never read here.

## 1. Purpose and internals
ULID: 48 bit millisecond timestamp followed by 80 random bits, written as 26 Crockford base 32 characters (alphabet `0123456789ABCDEFGHJKMNPQRSTVWXYZ`, first character 3 bits so the value never exceeds 128 bits); decoding is case insensitive and reads `I`, `L` as `1` and `O` as `0`; lexicographic order equals time order. shortuuid: the UUID integer is written in base 57 with divmod producing the least significant digit first, padded with the first alphabet character to 22 and reversed. nanoid: take pool bytes, `index = byte & mask` where `mask` is the smallest `2^k - 1` not below `alphabet_len - 1`, skip indexes outside the alphabet (rejection sampling avoids modulo bias) until `size` characters exist. The 128 bit arithmetic is long division over four 32 bit limbs.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| ULID `ULID()`, `from_timestamp`, `ulid.new()`, Rust `Ulid::new/from_parts/to_string`, JS `ulid()` | `ulid_encode(ms, rand_hi16, rand_lo64, out)` (timestamp and randomness are arguments) |
| ULID `from_str`, `parse`, `timestamp()`, `randomness()`, `Ulid::from_string`, `datetime()` | `ulid_decode(text, &ms, &rand_hi, &rand_lo)` |
| ULID monotonic factory (`monotonic()`, `generate_monotonic`) | stub: increments the 80 bit random part within one millisecond; needs state (two lines over `ulid_encode`) |
| ULID to and from UUID (`to_uuid`, `from_uuid`) | the 128 bit halves of `uuid_ids` (`hi`, `lo`) feed `cid_encode128` |
| shortuuid `encode(uuid)`, `decode`, `uuid()`, `random(length)`, `ShortUUID(alphabet)`, `get_alphabet`, `set_alphabet`, `encoded_length` | `cid_encode128(hi, lo, alphabet, 22, ...)`, `cid_decode128`, alphabet is an argument; `random` = `cid_pool_id` |
| nanoid `generate(alphabet, size)`, `customAlphabet`, `nanoid()` default 21 characters of `A-Za-z0-9_-` | `cid_pool_id(pool, alphabet, size, out, &used)` |
| base conversion helpers (`base58`, `base62`, `base32` libraries, Go `strconv.FormatInt(.., base)` for 128 bit) | `cid_encode128` and `cid_decode128` with any alphabet of 2 to 256 symbols |
| KSUID, Snowflake, CUID, TypeID, UUID v6/v7 time ordered ids | uuid versions six and seven in `uuid_ids`; the others are stubs (listed in GAPS.md) |
## 3. Error band
`ERR_CID_FULL` 1, `_BAD_CHAR` 2, `_BAD_LENGTH` 3, `_OVERFLOW` 4, `_ENTROPY` 5, `_ALPHABET` 6.
## 4. Design in Vetra code format
```vetra
$fn:"ulid_encode"(uint64 ms, uint64 rand_hi, uint64 rand_lo, &[uint8] out) -> int64;
$fn:"cid_encode128"(uint64 hi, uint64 lo, &[uint8] alphabet, uint64 min_len, &[uint8] out, &uint64 len) -> int64;
$fn:"cid_pool_id"(&[uint8] pool, &[uint8] alphabet, uint64 size, &[uint8] out, &uint64 used) -> int64;
```
## 5. Edge cases and notes
A first ULID character above `7` overflows 128 bits and is rejected. Alphabet symbols must be distinct (not checked; duplicates make decoding ambiguous). Random ids must come from a cryptographic source; the pool is consumed byte by byte and the caller learns how much was used so a pool can be refilled. Time ordered ids reveal creation time.
## 6. Test plan
`tests/stdlib/misc_modules/compact_ids_basic`, oracle: an independent big integer model of the published algorithms (the libraries themselves were not installed): encode and decode round trips, case folding, all error statuses, binary alphabet, pool rejection. Later: 10000 random round trips, order property (`ulid_encode` text order equals `(ms, random)` order).
