# dcvbf_errors: interfaces and conventions

Facade `../dcvbf_errors.vtra`, parts in this folder. Import: `$import: $dcv::dcvbf_errors;` with `--root dcv=<vetra>/platform/dcvbf/src --root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, DcvError]` | `Result[T, int64]` (generics level) in `dcv_from_status`, authorize and strip results; the older functions keep the int64 status with out parameters | none: both forms are kept |

## Exports

`codes`: `ERR_DCV_*` (the twenty codes of doc 12), `dcv_error_name`.
`result` (level 8 part): `dcv_in_band`, `dcv_from_status`, `dcv_exit_code`. Roots that import dcvbf modules compile at `$lang: 8;`.
