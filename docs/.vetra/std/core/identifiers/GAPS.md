# identifiers: status

## std-identifiers-library.md sections 1 to 6 (uuid parts)

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 2.1 constants | done | as functions (no struct constants) |
| 2.2 uuid3, uuid5, uuid8 | done | known answers match Python |
| 2.2 uuid1, uuid6, uuid7 | done | `*_from` take caller parts; `uuid_v_time`, `uuid_v_time_ordered`, `uuid_v_unix_ordered` read the realtime clock and getrandom, with a strictly increasing guard (clock sequence change on a backwards clock, 12 bit counter for version seven) |
| 2.2 uuid4 | done | `uuid_v_random` reads getrandom (retry on interruption); `uuid_v_random_from` takes caller entropy |
| 2.2 get_node | done | random 48 bit node with the multicast bit set, drawn once per process (RFC 9562 6.10); no hardware address read |
| 2.3 class Uuid | done | `from_int`/`int` as hi/lo halves; `is_safe` is a field set by the process-state generators (unsafe), unknown for built values |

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
