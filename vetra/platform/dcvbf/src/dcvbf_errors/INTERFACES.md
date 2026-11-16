# dcvbf_errors: interfaces and conventions

Facade `../dcvbf_errors.vtra`, parts in this folder. Import: `$import: $dcv::dcvbf_errors;` with `--root dcv=<vetra>/platform/dcvbf/src --root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, DcvError]` | `int64` status, 0 success, else the band number 7680 to 7699, with out parameters | payload enums and generics (compiler request in `tests/tools/compiler_requests.table`) |

## Exports

`codes`: `ERR_DCV_*` (the twenty codes of doc 12), `dcv_error_name`.
