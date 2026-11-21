# schema_rules: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| required, min, max, min_length, max_length, enum, prefix, suffix, contains, equals, type, non-empty, alphanumeric | functions | built | rule kinds |
| validation run with all errors | function | built | `schema_validate` |
| lax integer coercion | function | built | `schema_coerce_int` |
| pattern, format validators (email, uri, uuid, date-time, ip) | functions | stub | regex and the format modules |
| nested models, lists, unions, optional with default, discriminated unions | functions | stub | generics rung |
| custom validator callbacks, `field_validator`, `model_validator`, pre and post hooks | functions | stub | closures rung |
| `BaseModel`, `Schema`, `Validator` (cerberus), `Schema` (zod, yup, joi), `DataFrameSchema` (pandera) | classes | stub | |
| JSON Schema document loading (ajv, typebox) | functions | stub | json module tree |
| data quality suites (great-expectations, soda-core), structured output retries (instructor) | classes | out-of-scope | application layer over rules and the llm client |
