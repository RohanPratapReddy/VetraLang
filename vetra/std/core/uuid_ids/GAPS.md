# uuid_ids: status

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 2.1 constants | done | as functions (no struct constants) |
| 2.2 uuid3, uuid5, uuid8 | done | known answers match Python |
| 2.2 uuid1, uuid6, uuid7 | subset | `*_from` take clock and random parts; `uuid_v_time/_time_ordered/_unix_ordered` return `ERR_UUID_CLOCK_UNAVAILABLE`; no monotonic guard |
| 2.2 uuid4 | subset | `uuid_v_random_from` (caller entropy); `uuid_v_random` returns `ERR_UUID_ENTROPY_UNAVAILABLE` |
| 2.2 get_node | stub | fixed multicast node, no hardware read |
| 2.3 class Uuid | subset | `from_int`/`int` (128 bit) as hi/lo halves; `is_safe` always Unknown |

Rigorous tests later: all four namespaces, bytes_le vectors, RFC 9562 vectors for 6/7/8, hex parse edge cases.
