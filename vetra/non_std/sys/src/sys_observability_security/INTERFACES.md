# sys_observability_security: interfaces

Facade `../sys_observability_security.vtra`, parts `errors`, `logic`. Import `$import: $ns::sys_observability_security;` (`--root ns=<vetra>/non_std/sys/src`).

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `SysSecError` enum with payloads | `int64` status, band 10760 .. 10779 | enum payloads |
| `Result[T, SysSecError]` | status `int64`, 0 success | generics |
| traceparent | `sec_traceparent_parse/format` over `TraceContext` | classes |

Functions: `sec_hexval`, `sec_traceparent_parse`, `sec_traceparent_format`, `sec_cert_time_check`, `sec_cardinality_check`, `sec_chain_link`, `sec_triage_next`, `sec_stub_unsupported`, `sys_sec_error_is_security_event`.

Part `rich`/`swim` (language level 9): generic Option and Result enums, traits and closures; importers compile at `--lang 9` (`$lang: 9;` in the unit).
