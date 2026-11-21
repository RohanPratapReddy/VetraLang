# identifiers: interfaces

Facade `vpi.vtra`; import `$import: $sc::identifiers;`. Level 1. The uuid parts (former `uuid_ids`) and the compact id part (former `compact_ids`) share one status namespace: 1 to 6 uuid, 7 to 12 compact ids.

## Uuid parts

Facade `../uuid_ids.vtra`; import `$import: $sc::uuid_ids;` with extra root `cr=<vetra>/std/crypto` (version five uses its sha1). Level 1.

* `Uuid { hi, lo }`; statuses 0 ok, 1 bad hex, 2 bad length, 3 field range, 4 bad version, 5 entropy, 6 clock. Variant codes 0..3 (`UUID_VARIANT_*`).
* `model`: `uuid_nil/max/make`, `uuid_namespace_dns/url/oid/x500`, bytes and `_le`, fields, `uuid_variant`, `uuid_version` (-1 none), `uuid_time`, `uuid_clock_seq`, `uuid_with_version`, `uuid_cmp/eq/hash`.
* `text`: `uuid_hex` (32), `uuid_to_str` (36), `uuid_urn` (45), `uuid_from_hex`.
* `generate`: `uuid_v_md`, `uuid_v_sha`, `uuid_v_random_from`, `uuid_v_time_from`, `uuid_v_time_ordered_from`, `uuid_v_unix_ordered_from`, `uuid_v_custom`; `md5` part.

## Compact id part

Facade `vpi.vtra`; import `$import: $sc::compact_ids;`. Level 1, no allocation. 128 bit values are `(hi, lo)` uint64 pairs; time, entropy and alphabets are arguments.

* Statuses: 0 ok, 1 `ERR_CID_FULL`, 2 `_BAD_CHAR`, 3 `_BAD_LENGTH`, 4 `_OVERFLOW`, 5 `_ENTROPY`, 6 `_ALPHABET`.
* `encode`: `ulid_encode`, `ulid_decode`, `cid_encode128`, `cid_decode128`, `cid_pool_id`; constant `CID_ULID_LEN`.
