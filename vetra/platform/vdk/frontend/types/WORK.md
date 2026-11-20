# types: work items

Corpus histogram groups (tests/platform/vdk/frontend/convert.sh, 12245 files, 1296 convert): counts are files whose first failure is the reason. Interfaces: ../INTERFACES.md. Add handlers through ../handlers.table.

- Layouts: struct, enum, tuple, array, slice (pointer + length pair), str, buffer, pointer: parameter type groups pointer 1220, slice 639, str 448, named 425, float 88, generic 43, array 19, function 8; result groups str 190, slice 158, named 100, float 34, pointer 29.
- Declaration type groups: named 758, array 358, pointer 164, str 137, function 42, float 38, slice 21, generic 12.
- Generic instantiation records, trait and impl tables, closure environments, dtypes and containers.
- Float scalar types in the listing table (kind 3).
- Done: enums (integer underlying type, members in cv_em_tok and cv_em_val), pair struct for slice and str results (cv_pair_lt), `cv_size_of` and `cv_align_of` (natural layout). Open: payload enums, floats, tuples, array parameters.

- Done: payload enums as listing structs (`payload.vtra`: tag uint32, payload at byte 8, size 8 + 8k), multi pass struct and enum scan. Open: tuples, generic types, function types.
