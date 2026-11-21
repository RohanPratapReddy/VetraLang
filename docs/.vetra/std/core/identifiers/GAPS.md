# identifiers: status

## std-identifiers-library.md sections 1 to 6 (uuid parts)

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 2.1 constants | done | as functions (no struct constants) |
| 2.2 uuid3, uuid5, uuid8 | done | known answers match Python |
| 2.2 uuid1, uuid6, uuid7 | subset | `*_from` take clock and random parts; `uuid_v_time/_time_ordered/_unix_ordered` return `ERR_UUID_CLOCK_UNAVAILABLE`; no monotonic guard |
| 2.2 uuid4 | subset | `uuid_v_random_from` (caller entropy); `uuid_v_random` returns `ERR_UUID_ENTROPY_UNAVAILABLE` |
| 2.2 get_node | stub | fixed multicast node, no hardware read |
| 2.3 class Uuid | subset | `from_int`/`int` (128 bit) as hi/lo halves; `is_safe` always Unknown |

Rigorous tests later: all four namespaces, bytes_le vectors, RFC 9562 vectors for 6/7/8, hex parse edge cases.

## std-identifiers-library.md sections 7 and up (compact id part, former section k is 7 + k)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| ULID encode, decode, timestamp, randomness | functions | built | `ulid_encode`, `ulid_decode` |
| ULID monotonic generation, `ULID()` constructor that reads clock and entropy | functions | stub | needs state, clock and entropy gates |
| shortuuid `encode`, `decode`, `random`, alphabet get and set, `encoded_length` | functions | built | `cid_encode128`, `cid_decode128`, `cid_pool_id` |
| `ShortUUID` class | class | stub | record of an alphabet; arguments cover it |
| nanoid `generate`, `customAlphabet`, `urlAlphabet` | functions | built | `cid_pool_id` |
| KSUID, Snowflake, CUID, TypeID | functions | stub | encodings over the same helpers, not written |
| standard alphabets (base58, base62, Crockford) as named constants | vars | stub | strings passed by the caller |
