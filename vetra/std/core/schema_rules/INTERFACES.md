# schema_rules: interfaces

Facade `vpi.vtra`; import `$import: $sc::schema_rules;`. Level 1, no allocation. Records are `&[SchemaValue]` indexed by field id; rules are `&[SchemaRule]`.

* Statuses: 0 ok, 1 `ERR_SCHEMA_INVALID`, 2 `_FULL`, 3 `_BAD_RULE`.
* `rules`: `schema_value_int/text/missing`, `schema_validate`, `schema_coerce_int`; kinds `SCHEMA_REQUIRED` to `SCHEMA_ALPHANUM`.
