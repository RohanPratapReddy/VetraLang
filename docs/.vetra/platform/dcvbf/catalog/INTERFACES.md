# dcvbf_catalog: interfaces and conventions

Facade `../catalog/vpi.vtra` (import `$dcv::catalog`), part identify; level one; docs/platform/vbf/31 and docs/platform/dcvbf/22. Needs `--root vbf=<vetra>/platform/vbf --root dcv=<vetra>/platform/dcvbf --root sc=<vetra>/std/core`.

identify: `dcv_catalog_load`, `dcv_catalog_identify`, `dcv_catalog_alternatives`, `dcv_catalog_alternative_source`, `dcv_catalog_derivative`. Status values are those of `$vbf::function_catalog` (`ERR_VBF_CATALOG_*`); the sections are decoded by `dcv_alt_decode` and `dcv_der_decode` (strict, bounded: 64 rows, 32 KiB of text). Payloads above 64 KiB are refused.
