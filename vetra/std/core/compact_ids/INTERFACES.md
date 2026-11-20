# compact_ids: interfaces

Facade `vpi.vtra`; import `$import: $sc::compact_ids;`. Level 1, no allocation. 128 bit values are `(hi, lo)` uint64 pairs; time, entropy and alphabets are arguments.

* Statuses: 0 ok, 1 `ERR_CID_FULL`, 2 `_BAD_CHAR`, 3 `_BAD_LENGTH`, 4 `_OVERFLOW`, 5 `_ENTROPY`, 6 `_ALPHABET`.
* `encode`: `ulid_encode`, `ulid_decode`, `cid_encode128`, `cid_decode128`, `cid_pool_id`; constant `CID_ULID_LEN`.
