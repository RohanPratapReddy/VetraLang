# SCHEMA RULES LIBRARY ($std::schema_rules)

- **NOTE**: One function module for declarative data validation. Source libraries merged: pydantic, marshmallow, cerberus, pandera, great-expectations and soda-core checks, attrs validators, voluptuous-style rule sets (Python); zod, valibot, yup, joi, ajv, typebox, arktype, io-ts (JavaScript and TypeScript); instructor (structured output validation); Go validator tags; Rust `validator`; Java Bean Validation. Typed model classes with automatic parsing belong to the language type system and `std-backend-api-library.md`; this module is the rule engine under them.
- **NOTE**: Snake_case, no brand names in identifiers. Pure `COMPUTE`.

## 1. Purpose and internals
All the libraries share one model: a schema is a set of rules, each addressing a field; validation runs every rule and collects all violations (pydantic `ValidationError.errors()`, marshmallow `ValidationError.messages`, cerberus `errors`, ajv `errors`, zod `issues`) instead of stopping at the first. A missing optional field satisfies every rule except `required`. Coercion (lax mode) turns text into numbers before the rules run (pydantic lax mode, marshmallow `fields.Integer`). Internals of the reference engines: pydantic v2 compiles the schema to a validator tree in Rust (pydantic-core); ajv compiles a JSON Schema to a function; cerberus walks a dict of rules; the order of reported errors follows rule order.

## 2. Mapping
| Source library keyword | Vetra rule kind |
| :--- | :--- |
| pydantic `Field(required)`, marshmallow `required=True`, cerberus `required`, zod non-optional, ajv `required`, joi `required()` | `SCHEMA_REQUIRED` |
| `ge`, `min_value`, zod `.min`, ajv `minimum`, joi `min`, cerberus `min` (numbers) | `SCHEMA_MIN` |
| `le`, `max_value`, zod `.max`, ajv `maximum`, cerberus `max` | `SCHEMA_MAX` |
| `min_length`, marshmallow `Length(min=)`, zod `.min` (strings), ajv `minLength`, yup `min` | `SCHEMA_MIN_LEN` |
| `max_length`, `Length(max=)`, ajv `maxLength` | `SCHEMA_MAX_LEN` |
| `Literal[...]`, `OneOf`, `enum`, zod `.enum`, ajv `enum`, cerberus `allowed` | `SCHEMA_ONE_OF` (integer range or comma list) |
| `startswith`, `endsWith`, `includes`, ajv `const`, `Equal` | `SCHEMA_PREFIX`, `SCHEMA_SUFFIX`, `SCHEMA_CONTAINS`, `SCHEMA_EQUALS` |
| non-empty string, `strict`, `isalnum` checks | `SCHEMA_NOT_EMPTY`, `SCHEMA_ALPHANUM` |
| type checks `int`, `str`, ajv `type`, zod `z.number`, `z.string`, cerberus `type` | `SCHEMA_IS_INT`, `SCHEMA_IS_TEXT` |
| validation run, error list | `schema_validate(rules, values, bad_field, bad_rule, &count)` |
| lax coercion of strings to int | `schema_coerce_int(text, &out)` |
| `pattern` / regex, `format` (email, uri, uuid, date-time), custom validators, nested models, lists, unions, defaults, `Optional`, dataframe column checks (pandera), data quality expectations (great-expectations, soda-core), structured output retries (instructor) | stubs: regex via `std-regex-library.md`, formats via `url_tools`/`uuid_ids`/`time`, nested and list shapes need generics; see GAPS.md |
## 3. Error band
`ERR_SCHEMA_INVALID` 1, `ERR_SCHEMA_FULL` 2, `ERR_SCHEMA_BAD_RULE` 3.
## 4. Design in Vetra code format
```vetra
$struct:SchemaRule { uint64 field; uint64 kind; int64 a; int64 b; &[uint8] text; }
$fn:"schema_validate"(&[SchemaRule] rules, &[SchemaValue] values, &[uint64] bad_field, &[uint64] bad_rule, &uint64 count) -> int64;
```
Later form: `$trait Validator[T]` composed from rules, with `Result[T, ValidationErrors]`.
## 5. Edge cases and notes
Rule order decides the order of violations. A text rule applied to a number (or the reverse) fails, as a type error does. Coercion rejects more than 18 digits and any non digit. Security: validation must run before any value is used; the error list never echoes input, only field and rule ids.
## 6. Test plan
`tests/stdlib/misc_modules/schema_rules_basic`: valid record, four simultaneous violations with exact field/rule ids, missing required, full buffer, bad rule, type mismatch, coercion. Later: all rule kinds on boundaries, 10000 random records against a table model.
