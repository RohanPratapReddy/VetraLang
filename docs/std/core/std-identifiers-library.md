# IDENTIFIERS LIBRARY ($std::identifiers)

- **NOTE**: Covers Python `uuid` (public constants, functions, classes only): RFC 9562 versions one, three, four, five, six, seven, eight, the namespace constants and the `UUID` class. 
- **NOTE**: Snake_case, no dunder names. Generation is `COMPUTE`; entropy/clock/node reads are `SYNC-GATE` through the dependencies.

## 1. Purpose and dependencies

| Dependency | Use |
| :--- | :--- |
| `std-hash-library.md` | md5 (version three), sha1 (version five) |
| the crypto and random library (`crypto_math_rng`) | OS random bytes (version four, six/seven random part, version eight helpers) |
| `std-time-library.md` | wall clock (versions one, six, seven), monotonic clock (sequence guard) |
| the networking library (`std-net`) | `get_node` hardware address read |

## 2. Python-to-Vetra mapping

### 2.1 Constants

| Python | Vetra | Value / notes |
| :--- | :--- | :--- |
| `NAMESPACE_DNS` | `$const NAMESPACE_DNS: Uuid` | `6ba7b810-9dad-11d1-80b4-00c04fd430c8` |
| `NAMESPACE_URL` | `NAMESPACE_URL` | `6ba7b811-9dad-11d1-80b4-00c04fd430c8` |
| `NAMESPACE_OID` | `NAMESPACE_OID` | `6ba7b812-9dad-11d1-80b4-00c04fd430c8` |
| `NAMESPACE_X500` | `NAMESPACE_X500` | `6ba7b814-9dad-11d1-80b4-00c04fd430c8` |
| `RESERVED_NCS`, `RFC_4122`, `RESERVED_MICROSOFT`, `RESERVED_FUTURE` | `UuidVariant` enum: `ReservedNcs`, `Rfc`, `ReservedMicrosoft`, `ReservedFuture` | variant strings returned by `UUID.variant` become enum values |
| `NIL` | `NIL_UUID` | all zero (Python 3.14) |
| `MAX` | `MAX_UUID` | all ones (Python 3.14) |
| `SafeUUID` | `SafeUuid` enum: `Safe`, `Unsafe`, `Unknown` | `is_safe` attribute |

### 2.2 Functions

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `uuid1(node, clock_seq)` | `uuid_v_time(Option[uint64] node, Option[uint16] clock_seq) -> Result[Uuid, UuidError]` | Gregorian 100 ns time; monotonic guard |
| `uuid3(namespace, name)` | `uuid_v_md(&Uuid namespace, str name) -> Uuid` | md5, name hashed as UTF-8 |
| `uuid4()` | `uuid_v_random() -> Result[Uuid, UuidError]` | 122 random bits |
| `uuid5(namespace, name)` | `uuid_v_sha(&Uuid namespace, str name) -> Uuid` | sha1 truncated |
| `uuid6(node, clock_seq)` | `uuid_v_time_ordered(Option[uint64] node, Option[uint16] clock_seq) -> Result[Uuid, UuidError]` | field-reordered version one |
| `uuid7()` | `uuid_v_unix_ordered() -> Result[Uuid, UuidError]` | 48-bit unix ms + counter + random; monotonic within process |
| `uuid8(a, b, c)` | `uuid_v_custom(Option[uint64] a, Option[uint64] b, Option[uint64] c) -> Uuid` | 48/12/62 bit custom fields |
| `getnode()` | `get_node() -> uint64` | hardware address or random multicast-bit node when unavailable |
| `main()` (CLI) | out of scope | CLI front end |

Names use `v_*` suffix words, not digits, per the naming rule; documented aliases `uuid_v_one` ... are not provided. Python spelling aliases for porting (`uuid_one`, `uuid_three`, `uuid_four`, `uuid_five`, `uuid_six`, `uuid_seven`, `uuid_eight`) are exported as thin wrappers.

### 2.3 Class UUID

```vetra
$class: "Uuid" {                       # 16 bytes, Copy, Ord, Hash
    $fn:"from_hex"(str hex) -> Result[Uuid, UuidError];            # UUID(hex=...), braces/urn:uuid:/hyphens tolerated
    $fn:"from_bytes"(&[uint8] b) -> Result[Uuid, UuidError];       # UUID(bytes=...), exactly 16
    $fn:"from_bytes_le"(&[uint8] b) -> Result[Uuid, UuidError];    # UUID(bytes_le=...)
    $fn:"from_fields"(uint32 time_low, uint16 time_mid, uint16 time_hi_version, uint8 clock_seq_hi_variant, uint8 clock_seq_low, uint64 node) -> Result[Uuid, UuidError];
    $fn:"from_int"(uint128 value) -> Result[Uuid, UuidError];
    $fn:"new_with_version"(&[uint8] b, Option[uint8] version) -> Result[Uuid, UuidError];   # version override sets bits
    $method: "bytes"() -> [uint8; 16];
    $method: "bytes_le"() -> [uint8; 16];
    $method: "hex"() -> str;               # 32 lowercase digits
    $method: "urn"() -> str;               # urn:uuid:...
    $method: "to_str"() -> str;            # canonical 8-4-4-4-12 (Display)
    $method: "int"() -> uint128;           # Python .int
    $method: "fields"() -> (uint32, uint16, uint16, uint8, uint8, uint64);
    $method: "time_low"() -> uint32;
    $method: "time_mid"() -> uint16;
    $method: "time_hi_version"() -> uint16;
    $method: "clock_seq_hi_variant"() -> uint8;
    $method: "clock_seq_low"() -> uint8;
    $method: "time"() -> uint64;           # 60-bit timestamp (versions one/six), unix ms for seven
    $method: "clock_seq"() -> uint16;
    $method: "node"() -> uint64;
    $method: "variant"() -> UuidVariant;
    $method: "version"() -> Option[uint8];   # None unless variant is Rfc
    $method: "is_safe"() -> SafeUuid;
    $method: "is_nil"() -> bool;
    $method: "is_max"() -> bool;
    # eq/ord/hash by the 128-bit value; immutable
}
```

## 3. Error band

Band `UuidError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_UUID_BAD_HEX` | not 32 hex digits after stripping |
| `ERR_UUID_BAD_LENGTH` | byte slice not 16 |
| `ERR_UUID_FIELD_RANGE` | a field exceeds its bit width / int above 128 bits |
| `ERR_UUID_BAD_VERSION` | version outside one..eight |
| `ERR_UUID_ENTROPY_UNAVAILABLE` | OS random source failed |
| `ERR_UUID_CLOCK_UNAVAILABLE` | wall clock unreadable |

## 4. Decisions

| Item | Decision |
| :--- | :--- |
| `uuid.main` CLI | out of scope |
| `_uuid` C accelerator, `_load_system_functions`, `_generate_time_safe`, `_UuidCreate` | internal, not exposed; `is_safe` reports `Unknown` |
| `get_node` without a hardware address | random 48-bit node with the multicast bit set (RFC behaviour) |
| uuid seven monotonicity | per-process counter guarantees strictly increasing values within one millisecond; across processes ordering is by timestamp only |
| uuid three/five on `bytes` names | accepted as `&[uint8]` overloads |
| float use | none |

## 5. Examples

```vetra
$var: Uuid u <- uuid_v_sha(&NAMESPACE_DNS, "example.com");
assert_eq(u.to_str(), "cfbff0d1-9375-5685-968c-48ce8b15ae17");
$var: Uuid id <- uuid_v_unix_ordered().unwrap();
assert_eq(id.version(), Some(7u8));
assert_eq(Uuid::from_hex(id.hex()).unwrap(), id);
```

## 6. Tests

1. Known answers: version three and five over the four namespaces; `NIL_UUID`/`MAX_UUID` text.
2. Parse/format round trip for all accepted input forms; rejection of bad hex and bad length.
3. `fields`/`from_fields`/`bytes_le` round trip; `variant` and `version` bits for every version.
4. Version four: 10000 values unique, version and variant bits set.
5. Version seven: 10000 sequential values strictly increasing; embedded timestamp within clock bounds.
6. Version one/six: `time` monotonic; version six sorts by time; `clock_seq` collision guard.
7. Ordering and hashing consistent with the integer value.

# 7. COMPACT IDENTIFIERS (part of $std::identifiers)

- **NOTE (merged document)**: this part was the document `std-compact-ids-library.md`; its sections keep their order and are numbered here as former number + 7 (its former section k is section 7+k of this document); a textual "Section k" inside this part means section 7+k.

- **NOTE**: One function module for short, URL-safe and time-ordered identifier strings. Source libraries merged here: ulid-py and the Rust and JavaScript ULID libraries (26 character time ordered ids), shortuuid (UUID in a 57 character alphabet), nanoid (random pool ids), plus the base conversion helpers of base-n libraries. It builds on `std-uuid-ids-library.md` (the 128 bit value comes from there) and `std-crypto-primitives-library.md` (random bytes); the module itself is pure `COMPUTE`.
- **NOTE**: Snake_case, no brand names in identifiers. Entropy and the clock are inputs, never read here.

## 8. Purpose and internals
ULID: 48 bit millisecond timestamp followed by 80 random bits, written as 26 Crockford base 32 characters (alphabet `0123456789ABCDEFGHJKMNPQRSTVWXYZ`, first character 3 bits so the value never exceeds 128 bits); decoding is case insensitive and reads `I`, `L` as `1` and `O` as `0`; lexicographic order equals time order. shortuuid: the UUID integer is written in base 57 with divmod producing the least significant digit first, padded with the first alphabet character to 22 and reversed. nanoid: take pool bytes, `index = byte & mask` where `mask` is the smallest `2^k - 1` not below `alphabet_len - 1`, skip indexes outside the alphabet (rejection sampling avoids modulo bias) until `size` characters exist. The 128 bit arithmetic is long division over four 32 bit limbs.

## 9. Mapping
| Source | Vetra |
| :--- | :--- |
| ULID `ULID()`, `from_timestamp`, `ulid.new()`, Rust `Ulid::new/from_parts/to_string`, JS `ulid()` | `ulid_encode(ms, rand_hi16, rand_lo64, out)` (timestamp and randomness are arguments) |
| ULID `from_str`, `parse`, `timestamp()`, `randomness()`, `Ulid::from_string`, `datetime()` | `ulid_decode(text, &ms, &rand_hi, &rand_lo)` |
| ULID monotonic factory (`monotonic()`, `generate_monotonic`) | stub: increments the 80 bit random part within one millisecond; needs state (two lines over `ulid_encode`) |
| ULID to and from UUID (`to_uuid`, `from_uuid`) | the 128 bit halves of the uuid parts (`hi`, `lo`) feed `cid_encode128` |
| shortuuid `encode(uuid)`, `decode`, `uuid()`, `random(length)`, `ShortUUID(alphabet)`, `get_alphabet`, `set_alphabet`, `encoded_length` | `cid_encode128(hi, lo, alphabet, 22, ...)`, `cid_decode128`, alphabet is an argument; `random` = `cid_pool_id` |
| nanoid `generate(alphabet, size)`, `customAlphabet`, `nanoid()` default 21 characters of `A-Za-z0-9_-` | `cid_pool_id(pool, alphabet, size, out, &used)` |
| base conversion helpers (`base58`, `base62`, `base32` libraries, Go `strconv.FormatInt(.., base)` for 128 bit) | `cid_encode128` and `cid_decode128` with any alphabet of 2 to 256 symbols |
| KSUID, Snowflake, CUID, TypeID, UUID v6/v7 time ordered ids | uuid versions six and seven in the uuid parts; the others are stubs (listed in GAPS.md) |
## 10. Error band
`ERR_CID_FULL` 7, `_BAD_CHAR` 8, `_BAD_LENGTH` 9, `_OVERFLOW` 10, `_ENTROPY` 11, `_ALPHABET` 12 (the uuid parts take 1 to 6; registry assigns).
## 11. Design in Vetra code format
```vetra
$fn:"ulid_encode"(uint64 ms, uint64 rand_hi, uint64 rand_lo, &[uint8] out) -> int64;
$fn:"cid_encode128"(uint64 hi, uint64 lo, &[uint8] alphabet, uint64 min_len, &[uint8] out, &uint64 len) -> int64;
$fn:"cid_pool_id"(&[uint8] pool, &[uint8] alphabet, uint64 size, &[uint8] out, &uint64 used) -> int64;
```
## 12. Edge cases and notes
A first ULID character above `7` overflows 128 bits and is rejected. Alphabet symbols must be distinct (not checked; duplicates make decoding ambiguous). Random ids must come from a cryptographic source; the pool is consumed byte by byte and the caller learns how much was used so a pool can be refilled. Time ordered ids reveal creation time.
## 13. Test plan
`tests/stdlib/misc_modules/compact_ids_basic`, oracle: an independent big integer model of the published algorithms (the libraries themselves were not installed): encode and decode round trips, case folding, all error statuses, binary alphabet, pool rejection. Later: 10000 random round trips, order property (`ulid_encode` text order equals `(ms, random)` order).
