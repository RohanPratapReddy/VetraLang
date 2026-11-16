# uuid_ids: interfaces

Facade `../uuid_ids.vtra`; import `$import: $sc::uuid_ids;` with extra root `cr=<vetra>/std/crypto/src` (version five uses its sha1). Level 1.

* `Uuid { hi, lo }`; statuses 0 ok, 1 bad hex, 2 bad length, 3 field range, 4 bad version, 5 entropy, 6 clock. Variant codes 0..3 (`UUID_VARIANT_*`).
* `model`: `uuid_nil/max/make`, `uuid_namespace_dns/url/oid/x500`, bytes and `_le`, fields, `uuid_variant`, `uuid_version` (-1 none), `uuid_time`, `uuid_clock_seq`, `uuid_with_version`, `uuid_cmp/eq/hash`.
* `text`: `uuid_hex` (32), `uuid_to_str` (36), `uuid_urn` (45), `uuid_from_hex`.
* `generate`: `uuid_v_md`, `uuid_v_sha`, `uuid_v_random_from`, `uuid_v_time_from`, `uuid_v_time_ordered_from`, `uuid_v_unix_ordered_from`, `uuid_v_custom`; `md5` part.
