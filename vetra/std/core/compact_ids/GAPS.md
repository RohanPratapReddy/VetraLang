# compact_ids: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| ULID encode, decode, timestamp, randomness | functions | built | `ulid_encode`, `ulid_decode` |
| ULID monotonic generation, `ULID()` constructor that reads clock and entropy | functions | stub | needs state, clock and entropy gates |
| shortuuid `encode`, `decode`, `random`, alphabet get and set, `encoded_length` | functions | built | `cid_encode128`, `cid_decode128`, `cid_pool_id` |
| `ShortUUID` class | class | stub | record of an alphabet; arguments cover it |
| nanoid `generate`, `customAlphabet`, `urlAlphabet` | functions | built | `cid_pool_id` |
| KSUID, Snowflake, CUID, TypeID | functions | stub | encodings over the same helpers, not written |
| standard alphabets (base58, base62, Crockford) as named constants | vars | stub | strings passed by the caller |
